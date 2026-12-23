//! Compare layouts of bounding volume hierarchies. See README.md.
#[path = "../../../tests/common/mod.rs"]
mod common;
mod meshes;
mod trees;

use bytemuck::cast_slice;
use meshes::V;
use nibe_gpu::plan::{SortKey, SortOptions, SortPlan};
use std::{collections::HashMap, env, path::Path};
use wesl::Mangler;
use wgpu::util::DeviceExt;

const GROUP: u32 = 64;
const STRIDE: u64 = 256;
const FIT_LEVELS: u32 = 64;
/// More than the depth of any four-child tree tested here. Checked after each build.
const MERGE_PASSES: usize = 40;

struct Gpu {
    device: wgpu::Device,
    queue: wgpu::Queue,
    stamps: wgpu::QuerySet,
    resolve: wgpu::Buffer,
}

enum Groups {
    Fixed(u32),
    Indirect(wgpu::Buffer),
}

/// One timed compute pass.
struct Pass(Vec<(wgpu::ComputePipeline, wgpu::BindGroup, Groups)>);

impl Gpu {
    fn open() -> Self {
        let instance =
            wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle_from_env());
        let adapter = pollster::block_on(instance.request_adapter(&wgpu::RequestAdapterOptions {
            power_preference: wgpu::PowerPreference::HighPerformance,
            ..Default::default()
        }))
        .unwrap();
        let info = adapter.get_info();
        eprintln!(
            "{} ({:?}, {} {})",
            info.name, info.backend, info.driver, info.driver_info
        );
        if let Ok(name) = env::var("REQUIRE_GPU") {
            assert!(info.name.contains(&name), "wrong GPU: {}", info.name);
        }
        let (device, queue) = pollster::block_on(adapter.request_device(&wgpu::DeviceDescriptor {
            required_features: wgpu::Features::TIMESTAMP_QUERY,
            ..Default::default()
        }))
        .unwrap();
        let stamps = device.create_query_set(&wgpu::QuerySetDescriptor {
            label: None,
            ty: wgpu::QueryType::Timestamp,
            count: 64,
        });
        let resolve = device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: 512,
            usage: wgpu::BufferUsages::QUERY_RESOLVE | wgpu::BufferUsages::COPY_SRC,
            mapped_at_creation: false,
        });
        Self {
            device,
            queue,
            stamps,
            resolve,
        }
    }

    fn pipeline(
        &self,
        file: &str,
        entry: &str,
        flags: &[&str],
        constants: &[(&str, f64)],
    ) -> wgpu::ComputePipeline {
        let root = Path::new(env!("CARGO_MANIFEST_DIR"));
        let resolver = common::resolver::library_resolver(
            &root.join("../../../shaders"),
            &root.join("shaders"),
        );
        let mut compiler = wesl::Compiler::new_with_resolver(Default::default(), resolver);
        for flag in ["w2", "w4", "w8", "sorted", "before", "next", "subgroups"] {
            let on = flags.contains(&flag);
            compiler
                .options
                .features
                .flags
                .insert(flag.into(), on.into());
        }
        let source = compiler
            .compile_module(&format!("package::{file}").parse().unwrap())
            .unwrap_or_else(|e| panic!("{e}"))
            .syntax
            .to_string();
        let module = self
            .device
            .create_shader_module(wgpu::ShaderModuleDescriptor {
                label: Some(file),
                source: wgpu::ShaderSource::Wgsl(source.into()),
            });
        self.device
            .create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
                label: Some(entry),
                layout: None,
                module: &module,
                entry_point: Some(entry),
                compilation_options: wgpu::PipelineCompilationOptions {
                    constants,
                    ..Default::default()
                },
                cache: None,
            })
    }

    fn storage(&self, words: &[u32]) -> wgpu::Buffer {
        self.device
            .create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: None,
                contents: cast_slice(words),
                usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC,
            })
    }

    fn empty(&self, words: usize) -> wgpu::Buffer {
        self.storage(&vec![0xdeadbeef; words])
    }

    /// Uniform records spaced `STRIDE` bytes apart.
    fn uniforms(&self, records: &[Vec<u32>]) -> wgpu::Buffer {
        let mut bytes = vec![0u8; records.len() * STRIDE as usize];
        for (r, to) in records.iter().zip(bytes.chunks_mut(STRIDE as usize)) {
            to[..r.len() * 4].copy_from_slice(cast_slice(r));
        }
        self.device
            .create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: None,
                contents: &bytes,
                usage: wgpu::BufferUsages::UNIFORM,
            })
    }

    fn bind(
        &self,
        pipeline: &wgpu::ComputePipeline,
        (uniform, record): (&wgpu::Buffer, usize),
        buffers: &[(u32, &wgpu::Buffer)],
    ) -> wgpu::BindGroup {
        let mut entries = vec![wgpu::BindGroupEntry {
            binding: 0,
            resource: wgpu::BindingResource::Buffer(wgpu::BufferBinding {
                buffer: uniform,
                offset: record as u64 * STRIDE,
                size: wgpu::BufferSize::new(64),
            }),
        }];
        entries.extend(buffers.iter().map(|&(binding, b)| wgpu::BindGroupEntry {
            binding,
            resource: b.as_entire_binding(),
        }));
        self.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &pipeline.get_bind_group_layout(0),
            entries: &entries,
        })
    }

    fn bind_plain(
        &self,
        pipeline: &wgpu::ComputePipeline,
        buffers: &[(u32, &wgpu::Buffer)],
    ) -> wgpu::BindGroup {
        let entries: Vec<_> = buffers
            .iter()
            .map(|&(binding, b)| wgpu::BindGroupEntry {
                binding,
                resource: b.as_entire_binding(),
            })
            .collect();
        self.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &pipeline.get_bind_group_layout(0),
            entries: &entries,
        })
    }

    /// Runs the passes in one submission and returns GPU milliseconds for each.
    fn run(&self, passes: &[Pass]) -> Vec<f64> {
        let mut encoder = self.device.create_command_encoder(&Default::default());
        for (i, p) in passes.iter().enumerate() {
            let mut pass = encoder.begin_compute_pass(&wgpu::ComputePassDescriptor {
                label: None,
                timestamp_writes: Some(wgpu::ComputePassTimestampWrites {
                    query_set: &self.stamps,
                    beginning_of_pass_write_index: Some(2 * i as u32),
                    end_of_pass_write_index: Some(2 * i as u32 + 1),
                }),
            });
            for (pipeline, group, count) in &p.0 {
                pass.set_pipeline(pipeline);
                pass.set_bind_group(0, group, &[]);
                match count {
                    Groups::Fixed(n) => pass.dispatch_workgroups(*n, 1, 1),
                    Groups::Indirect(b) => pass.dispatch_workgroups_indirect(b, 0),
                }
            }
        }
        encoder.resolve_query_set(&self.stamps, 0..2 * passes.len() as u32, &self.resolve, 0);
        self.queue.submit([encoder.finish()]);
        let words = self.read(&self.resolve);
        let stamp = |i: usize| u64::from(words[2 * i]) | (u64::from(words[2 * i + 1]) << 32);
        let ms = f64::from(self.queue.get_timestamp_period()) * 1e-6;
        (0..passes.len())
            .map(|i| stamp(2 * i + 1).saturating_sub(stamp(2 * i)) as f64 * ms)
            .collect()
    }

    fn read(&self, buffer: &wgpu::Buffer) -> Vec<u32> {
        common::read_words(&self.device, &self.queue, buffer)
    }
}

fn median(samples: &mut [f64]) -> f64 {
    samples.sort_by(f64::total_cmp);
    samples[samples.len() / 2]
}

/// A mesh on the GPU with its triangles sorted by position.
struct Mesh {
    name: &'static str,
    count: u32,
    scene: (V, V),
    triangles: wgpu::Buffer,
    sorted_triangles: wgpu::Buffer,
    unsorted_items: wgpu::Buffer,
    order_buffer: wgpu::Buffer,
    /// Stands in for `order_buffer` when leaves hold triangle indices.
    identity: wgpu::Buffer,
    order: Vec<u32>,
    keys: Vec<u32>,
    boxes: Vec<(V, V)>,
    prepare: Vec<Pass>,
}

struct Builders {
    boxes: wgpu::ComputePipeline,
    sort: wgpu::ComputePipeline,
    arrange: wgpu::ComputePipeline,
    link: wgpu::ComputePipeline,
    fit: wgpu::ComputePipeline,
    wide: HashMap<u32, wgpu::ComputePipeline>,
    /// Begin, advance and merge.
    merge: [wgpu::ComputePipeline; 3],
}

impl Builders {
    fn new(gpu: &Gpu) -> Self {
        let build = |entry| gpu.pipeline("build", entry, &["w2"], &[]);
        let lanes = wesl::mangler::EscapeMangler
            .mangle(&"workgroup::context".parse().unwrap(), "WORKGROUP_SIZE");
        Self {
            boxes: build("boxes"),
            sort: gpu.pipeline("sort", "sort_indices", &[], &[(&lanes, 256.0)]),
            arrange: build("arrange"),
            link: build("link"),
            fit: build("fit"),
            wide: [2, 4, 8]
                .map(|w| {
                    (
                        w,
                        gpu.pipeline("build", "wide_level", &[&format!("w{w}")], &[]),
                    )
                })
                .into(),
            merge: ["merge_begin", "merge_advance", "merge"]
                .map(|entry| gpu.pipeline("build", entry, &["w4"], &[])),
        }
    }
}

fn build_params(m: (u32, (V, V)), run: u32, rest: [u32; 6]) -> Vec<u32> {
    let (count, (low, high)) = m;
    let mut out: Vec<u32> = low.iter().map(|x| x.to_bits()).collect();
    out.push(count);
    out.extend(high.iter().map(|x| x.to_bits()));
    out.push(run);
    out.extend(rest);
    out
}

impl Mesh {
    fn new(gpu: &Gpu, b: &Builders, name: &'static str, tris: &[[V; 3]]) -> Self {
        let count = tris.len() as u32;
        let scene = meshes::bounds(tris);
        let pack = |order: &mut dyn Iterator<Item = usize>| {
            let mut words = Vec::with_capacity(12 * tris.len());
            for i in order {
                for p in tris[i] {
                    words.extend(p.map(f32::to_bits));
                    words.push(0);
                }
            }
            gpu.storage(&words)
        };
        let triangles = pack(&mut (0..tris.len()));
        let unsorted_items = gpu.empty(8 * tris.len());
        let key_buffer = gpu.empty(tris.len());

        // Position keys are at most 30 bits.
        let plan = SortPlan::new(
            count,
            256,
            SortOptions {
                keys: &[SortKey {
                    offset: 0,
                    bits: 30,
                }],
                ..Default::default()
            },
        )
        .unwrap();
        let order_buffer = gpu.empty(plan.index_binding_bytes() as usize / 4);
        let workspace = gpu.empty(plan.workspace_bytes() as usize / 4);
        let records = gpu
            .device
            .create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: None,
                contents: plan.parameters(),
                usage: wgpu::BufferUsages::UNIFORM,
            });
        let params = gpu.uniforms(&[build_params((count, scene), 1, [0; 6])]);
        let boxes_group = gpu.bind(
            &b.boxes,
            (&params, 0),
            &[(1, &triangles), (2, &unsorted_items), (3, &key_buffer)],
        );
        let sort = plan
            .dispatches()
            .iter()
            .map(|d| {
                assert_eq!(&d.workgroups[1..], &[1, 1]);
                let record = u64::from(d.parameter_offset) / STRIDE;
                let group = gpu.bind(
                    &b.sort,
                    (&records, record as usize),
                    &[(1, &key_buffer), (2, &order_buffer), (3, &workspace)],
                );
                (b.sort.clone(), group, Groups::Fixed(d.workgroups[0]))
            })
            .collect();
        let prepare = vec![
            Pass(vec![(
                b.boxes.clone(),
                boxes_group,
                Groups::Fixed(count.div_ceil(GROUP)),
            )]),
            Pass(sort),
        ];
        gpu.run(&prepare);

        // Check the sort, then keep CPU copies in sorted order.
        let order = gpu.read(&order_buffer)[..tris.len()].to_vec();
        let raw = gpu.read(&key_buffer);
        let mut expected: Vec<u32> = (0..count).collect();
        expected.sort_by_key(|&i| raw[i as usize]);
        assert!(order == expected, "{name}: sort is wrong");
        let keys = order.iter().map(|&i| raw[i as usize]).collect();
        let boxes = order
            .iter()
            .map(|&i| meshes::bounds(&tris[i as usize..=i as usize]))
            .collect();
        let sorted_triangles = pack(&mut order.iter().map(|&i| i as usize));
        Self {
            name,
            count,
            scene,
            triangles,
            sorted_triangles,
            unsorted_items,
            order_buffer,
            identity: gpu.storage(&(0..count).collect::<Vec<_>>()),
            order,
            keys,
            boxes,
            prepare,
        }
    }
}

/// A GPU build to time, after the boxes and sort that all builds share.
struct Build {
    name: String,
    passes: Vec<Pass>,
    output: wgpu::Buffer,
    expected: Vec<u32>,
    /// Bytes of items and plan, needed only while building.
    temporary: usize,
}

impl Build {
    /// Nibe's binary builder over runs of `run` sorted triangles.
    fn binary(gpu: &Gpu, b: &Builders, m: &Mesh, run: u32) -> Self {
        let units = m.count.div_ceil(run);
        let nodes = units - 1;
        let items = gpu.empty(8 * units as usize);
        let plan = gpu.empty(4 * nodes as usize);
        let output = gpu.empty(16 * nodes as usize);
        let records: Vec<_> = (0..FIT_LEVELS)
            .map(|level| build_params((m.count, m.scene), run, [units, level, 0, 0, 0, 0]))
            .collect();
        let params = gpu.uniforms(&records);
        let groups = units.div_ceil(GROUP);
        let arrange = gpu.bind(
            &b.arrange,
            (&params, 0),
            &[(2, &items), (4, &m.order_buffer), (5, &m.unsorted_items)],
        );
        let link = gpu.bind(&b.link, (&params, 0), &[(5, &items), (6, &plan)]);
        let fit = (0..FIT_LEVELS as usize)
            .map(|level| {
                let buffers = [(5, &items), (7, &plan), (8, &output)];
                (
                    b.fit.clone(),
                    gpu.bind(&b.fit, (&params, level), &buffers),
                    Groups::Fixed(groups),
                )
            })
            .collect();
        let tree = trees::binary(&m.keys, &m.boxes, run as usize);
        let ids = (run == 1).then_some(&m.order[..]);
        Self {
            name: format!("binary-run{run}"),
            passes: vec![
                Pass(vec![(b.arrange.clone(), arrange, Groups::Fixed(groups))]),
                Pass(vec![(b.link.clone(), link, Groups::Fixed(groups))]),
                Pass(fit),
            ],
            output,
            expected: tree.nibe(ids, Some(run)),
            temporary: 32 * units as usize + 16 * nodes as usize,
        }
    }

    /// Nibe's binary build followed by merging it into nodes of four children.
    /// Also returns the buffer that receives the node count in its third word.
    fn merged(gpu: &Gpu, b: &Builders, m: &Mesh) -> (Self, wgpu::Buffer) {
        let mut build = Self::binary(gpu, b, m, 1);
        // Leaves name sorted positions in the other wide trees, but the
        // triangle itself here.
        let capacity = (2 * m.count as usize).div_ceil(3) + 1;
        let output = gpu.empty(32 * capacity);
        let origins = gpu.empty(4 * capacity);
        let counters = gpu.empty(3);
        let dispatch = gpu.device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: 12,
            usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::INDIRECT,
            mapped_at_creation: false,
        });
        let entries: [&[(u32, &wgpu::Buffer)]; 3] = [
            &[(11, &origins), (12, &counters), (13, &dispatch)],
            &[(12, &counters), (13, &dispatch)],
            &[
                (9, &output),
                (10, &build.output),
                (11, &origins),
                (12, &counters),
            ],
        ];
        let step = |i: usize, groups| {
            (
                b.merge[i].clone(),
                gpu.bind_plain(&b.merge[i], entries[i]),
                groups,
            )
        };
        let mut steps = vec![step(0, Groups::Fixed(1))];
        for _ in 0..MERGE_PASSES {
            steps.push(step(2, Groups::Indirect(dispatch.clone())));
            steps.push(step(1, Groups::Fixed(1)));
        }
        build.passes.push(Pass(steps));
        build.name = "merged4".into();
        build.temporary += 4 * build.expected.len() + 16 * capacity;
        build.output = output;
        build.expected = trees::binary(&m.keys, &m.boxes, 1).wide(4).0;
        (build, counters)
    }

    /// A tree of `width` consecutive inputs per node, needing no links.
    fn implicit(gpu: &Gpu, b: &Builders, m: &Mesh, run: u32, width: u32) -> Self {
        let levels = trees::levels(m.count.div_ceil(run), width);
        let last = levels.last().unwrap();
        let output = gpu.empty(((last.first + 1) * width * 8) as usize);
        let records: Vec<_> = levels
            .iter()
            .enumerate()
            .map(|(i, l)| {
                let up = l.first + l.count;
                let rest = [l.count, i as u32, l.first, l.input_first, l.inputs, up];
                build_params((m.count, m.scene), run, rest)
            })
            .collect();
        let params = gpu.uniforms(&records);
        let pipeline = &b.wide[&width];
        let buffers = [(4, &m.order_buffer), (5, &m.unsorted_items), (9, &output)];
        let dispatches = levels
            .iter()
            .enumerate()
            .map(|(i, l)| {
                let group = gpu.bind(pipeline, (&params, i), &buffers);
                (
                    pipeline.clone(),
                    group,
                    Groups::Fixed(l.count.div_ceil(GROUP)),
                )
            })
            .collect();
        Self {
            name: format!("implicit{width}-run{run}"),
            passes: vec![Pass(dispatches)],
            output,
            expected: trees::implicit(&m.boxes, run as usize, width as usize),
            temporary: 0,
        }
    }
}

/// A tree to search and the shader that searches it.
struct Search {
    name: String,
    entry: &'static str,
    width: u32,
    nodes: wgpu::Buffer,
    binding: u32,
    count: u32,
    root: u32,
    /// Leaves hold sorted positions, so triangles can be stored in leaf order.
    runs: bool,
}

/// Builds the benchmark cases. Set `library` to compare Nibe searches on one tree.
fn searches(gpu: &Gpu, m: &Mesh, merged: wgpu::Buffer, library: bool) -> Vec<Search> {
    let mut out = vec![];
    let mut add = |name: String, entry, width, words: &[u32], binding, count, root, runs| {
        out.push(Search {
            name,
            entry,
            width,
            nodes: gpu.storage(words),
            binding,
            count,
            root,
            runs,
        });
    };
    let units = |run: u32| m.count.div_ceil(run);
    let binary = |run: u32| trees::binary(&m.keys, &m.boxes, run as usize);
    let leaves = |t: &trees::Tree| t.0.iter().filter(|n| n.kids.is_empty()).count() as u32;

    // Compare both versions of `step` and `next` on the same binary tree.
    let plain = binary(1).nibe(Some(&m.order), Some(1));
    if library {
        for (name, entry) in [
            ("before-step", "library+before"),
            ("stack-step", "library"),
            ("before-next", "library+before+next"),
            ("stack-next", "library+next"),
        ] {
            add(name.into(), entry, 2, &plain, 5, m.count, 0, false);
        }
        return out;
    }

    // Compare individual triangles, groups of consecutive triangles and folded subtrees.
    add("binary-1".into(), "binary", 2, &plain, 5, m.count, 0, false);
    let coded = binary(1).nibe(None, Some(1));
    add(
        "binary-1-coded".into(),
        "binary_runs",
        2,
        &coded,
        5,
        m.count,
        0,
        true,
    );
    add(
        "binary-1-stack".into(),
        "binary_stack",
        2,
        &coded,
        5,
        m.count,
        0,
        true,
    );
    for run in [2, 4, 8] {
        let words = binary(run).nibe(None, Some(run));
        add(
            format!("binary-run{run}"),
            "binary_runs",
            2,
            &words,
            5,
            units(run),
            0,
            true,
        );
        // Count only leaves still reachable from the root after folding.
        let (tree, kept) = pruned(binary(1).fold(run));
        assert_eq!(leaves(&tree), kept);
        let words = tree.nibe(None, None);
        add(
            format!("binary-fold{run}"),
            "binary_runs",
            2,
            &words,
            5,
            kept,
            0,
            true,
        );
        add(
            format!("binary-fold{run}-stack"),
            "binary_stack",
            2,
            &words,
            5,
            kept,
            0,
            true,
        );
    }
    // Compare parent links and a stack on trees with up to eight children per node.
    for width in [2u32, 4, 8] {
        for run in [1, 4] {
            let (tree, _) = pruned(if run == 1 {
                binary(1)
            } else {
                binary(1).fold(run)
            });
            let (words, waiting) = tree.wide(width as usize);
            let kind = if run == 1 {
                "1".into()
            } else {
                format!("fold{run}")
            };
            let count = words.len() as u32 / (8 * width);
            // Use specialized shaders for four children to avoid the general loop.
            let (climb, stack) = if width == 4 {
                ("climb4", "stack4")
            } else {
                ("wide", "stack")
            };
            add(
                format!("wide{width}-{kind}"),
                climb,
                width,
                &words,
                6,
                count,
                0,
                true,
            );
            if width == 4 && run == 1 {
                add(
                    "wide4-1-loops".into(),
                    "wide",
                    width,
                    &words,
                    6,
                    count,
                    0,
                    true,
                );
            }
            eprintln!("{} wide{width}-{kind}: at most {waiting} waiting", m.name);
            if waiting <= 64 {
                add(
                    format!("stack{width}-{kind}"),
                    stack,
                    width,
                    &words,
                    6,
                    count,
                    0,
                    true,
                );
            } else {
                eprintln!(
                    "{} stack{width}-{kind}: skipped, needs {waiting} entries",
                    m.name
                );
            }
        }
        // Group consecutive inputs into nodes of the selected width.
        for run in [1, 4] {
            let words = trees::implicit(&m.boxes, run, width as usize);
            let count = words.len() as u32 / (8 * width);
            let climb = if width == 4 { "climb4" } else { "wide" };
            add(
                format!("implicit{width}-run{run}"),
                climb,
                width,
                &words,
                6,
                count,
                count - 1,
                true,
            );
        }
    }
    // The GPU builds a four-way tree with different node indices from `wide4-1`.
    for (name, entry) in [("merged4", "climb4"), ("merged4-stack", "stack4")] {
        let (nodes, count) = (merged.clone(), merged.size() as u32 / 128);
        out.push(Search {
            name: name.into(),
            entry,
            width: 4,
            nodes,
            binding: 6,
            count,
            root: 0,
            runs: false,
        });
    }
    let mut add = |name: String, entry, width, words: &[u32], binding, count, root, runs| {
        let nodes = gpu.storage(words);
        out.push(Search {
            name,
            entry,
            width,
            nodes,
            binding,
            count,
            root,
            runs,
        });
    };
    for run in [1, 4] {
        let (tree, _) = pruned(binary(1).fold(run));
        let words = tree.skip();
        let count = words.len() as u32 / 8;
        add(
            format!("skip-fold{run}"),
            "skip",
            2,
            &words,
            7,
            count,
            0,
            true,
        );
    }
    out
}

/// Drops nodes that folding made unreachable. Also returns the leaf count.
fn pruned(tree: trees::Tree) -> (trees::Tree, u32) {
    let mut keep = vec![0usize];
    let mut at = 0;
    let mut leaves = 0;
    while at < keep.len() {
        let kids = &tree.0[keep[at]].kids;
        leaves += u32::from(kids.is_empty());
        keep.extend(kids);
        at += 1;
    }
    let index: HashMap<usize, usize> = keep.iter().enumerate().map(|(i, &k)| (k, i)).collect();
    let mut old: Vec<Option<trees::Node>> = tree.0.into_iter().map(Some).collect();
    let nodes = keep
        .iter()
        .map(|&k| {
            let mut n = old[k].take().unwrap();
            n.kids = n.kids.iter().map(|k| index[k]).collect();
            n
        })
        .collect();
    (trees::Tree(nodes), leaves)
}

fn main() {
    let setting = |name: &str, default: &str| env::var(name).unwrap_or(default.into());
    let rounds: usize = setting("ROUNDS", "9").parse().unwrap();
    let query_count: usize = setting("QUERIES", "262144").parse().unwrap();
    let only = setting("MESHES", "");
    let variants = setting("TREES", "");
    let library = !setting("LIBRARY", "").is_empty();
    let chosen = |list: &str, name: &str| list.is_empty() || list.split(',').any(|x| x == name);
    let gpu = Gpu::open();
    let builders = Builders::new(&gpu);

    let big = 262_144;
    let small = 2_048;
    let mut inputs: Vec<(&'static str, Box<dyn Fn() -> Vec<[V; 3]>>)> = vec![
        ("uniform", Box::new(move || meshes::uniform(big))),
        ("uneven", Box::new(move || meshes::uneven(big))),
        ("terrain", Box::new(move || meshes::terrain(big))),
        ("uniform-small", Box::new(move || meshes::uniform(small))),
        ("uneven-small", Box::new(move || meshes::uneven(small))),
        ("deep", Box::new(|| meshes::deep(65_536))),
    ];
    if let Ok(path) = env::var("LINDEN") {
        inputs.insert(0, ("linden", Box::new(move || meshes::load(&path))));
    }

    let mut pipelines: HashMap<(String, u32, bool, bool), wgpu::ComputePipeline> = HashMap::new();
    println!("kind,mesh,triangles,queries,tree,sorted,ms,low_ms,node_bytes,steps,tests,wrong");
    for (name, make) in inputs {
        if !chosen(&only, name) {
            continue;
        }
        let tris = make();
        let m = Mesh::new(&gpu, &builders, name, &tris);
        let merged = time_builds(&gpu, &builders, &m, rounds);
        let trees: Vec<_> = searches(&gpu, &m, merged, library)
            .into_iter()
            .filter(|s| chosen(&variants, &s.name))
            .collect();
        // A single box can cover most of this mesh. Limit queries per dispatch.
        let query_count = if name == "deep" { 1024 } else { query_count };
        for (set, queries) in meshes::queries(&tris, &m.order, query_count) {
            for exact in [false, true] {
                if exact && !set.starts_with("box") || set.starts_with("near") && !library {
                    continue;
                }
                time_searches(
                    &gpu,
                    &m,
                    &trees,
                    &mut pipelines,
                    (set, &queries, exact),
                    rounds,
                );
            }
        }
    }
}

/// Prints build times and returns the finished four-child tree.
fn time_builds(gpu: &Gpu, b: &Builders, m: &Mesh, rounds: usize) -> wgpu::Buffer {
    let mut builds = vec![];
    for run in [1, 2, 4] {
        builds.push(Build::binary(gpu, b, m, run));
    }
    for (width, run) in [(4, 1), (4, 4), (8, 1), (8, 4)] {
        builds.push(Build::implicit(gpu, b, m, run, width));
    }
    let (merged, counters) = Build::merged(gpu, b, m);
    builds.push(merged);
    let mut shared = vec![vec![]; 2];
    let mut times: Vec<Vec<Vec<f64>>> = builds
        .iter()
        .map(|b| vec![vec![]; b.passes.len()])
        .collect();
    for round in 0..=rounds {
        let first = gpu.run(&m.prepare);
        for k in 0..builds.len() {
            let i = (k + round) % builds.len();
            let ms = gpu.run(&builds[i].passes);
            // The first round only warms up.
            if round > 0 {
                times[i].iter_mut().zip(ms).for_each(|(t, x)| t.push(x));
            }
        }
        if round > 0 {
            shared.iter_mut().zip(first).for_each(|(t, x)| t.push(x));
        }
    }
    let line =
        |tree: &str, stage: &str, t: &mut [f64], bytes: usize, extra: usize, wrong: usize| {
            let ms = median(t);
            println!(
                "build,{},{},{stage},{tree},,{ms:.4},{:.4},{bytes},{extra},,{wrong}",
                m.name, m.count, t[0]
            );
        };
    line("shared", "boxes", &mut shared[0], 0, 0, 0);
    line("shared", "sort", &mut shared[1], 0, 0, 0);
    for (b, times) in builds.iter().zip(&mut times) {
        // Every word of the GPU's tree must match the CPU's.
        let mut got = gpu.read(&b.output);
        let mut expected = b.expected.clone();
        if b.name == "merged4" {
            // The GPU numbers nodes in any order, so compare counts and
            // boxes as sets. Searching the tree checks its links.
            let [first, end, next] = gpu.read(&counters)[..] else {
                unreachable!()
            };
            assert!(
                first == end && end == next,
                "{}: merging stopped early",
                m.name
            );
            assert_eq!(next as usize * 32, expected.len());
            got.truncate(expected.len());
            let boxes = |w: &[u32]| {
                let mut b: Vec<_> = w
                    .chunks(8)
                    .map(|c| [c[0], c[1], c[2], c[4], c[5], c[6]])
                    .collect();
                b.sort();
                b.concat()
            };
            (got, expected) = (boxes(&got), boxes(&expected));
        }
        assert_eq!(got.len(), expected.len());
        let wrong = got.iter().zip(&expected).filter(|(a, b)| a != b).count();
        let bytes = 4 * b.expected.len();
        let stages: &[&str] = if times.len() == 1 {
            &["levels"]
        } else {
            &["arrange", "link", "fit", "merge"]
        };
        let mut total: Vec<f64> = (0..times[0].len())
            .map(|i| times.iter().map(|t| t[i]).sum())
            .collect();
        for (stage, t) in stages.iter().zip(times.iter_mut()) {
            line(&b.name, stage, t, bytes, b.temporary, wrong);
        }
        line(&b.name, "total", &mut total, bytes, b.temporary, wrong);
    }
    builds.pop().unwrap().output
}

fn time_searches(
    gpu: &Gpu,
    m: &Mesh,
    trees: &[Search],
    pipelines: &mut HashMap<(String, u32, bool, bool), wgpu::ComputePipeline>,
    (set, queries, exact): (&str, &[meshes::Query], bool),
    rounds: usize,
) {
    let kind = if set.starts_with("ray") {
        "ray"
    } else if set.starts_with("near") {
        "nearest"
    } else {
        "overlap"
    };
    let mut pipeline = |suffix: &str, width: u32, sorted: bool| {
        // In `library+before+next`, `before` and `next` are shader flags.
        let mut parts = suffix.split('+');
        let first = parts.next().unwrap();
        let library = first == "library" || kind == "nearest";
        let entry = format!("{kind}_{first}");
        let key = (format!("{kind}_{suffix}"), width, sorted, exact);
        if library {
            let flags: Vec<_> = parts.collect();
            return pipelines
                .entry(key)
                .or_insert_with(|| {
                    let start = std::time::Instant::now();
                    let constants = [("EXACT", f64::from(exact))];
                    let made = gpu.pipeline("library", &entry, &flags, &constants);
                    let ms = start.elapsed().as_secs_f64() * 1e3;
                    eprintln!("compile {entry} {flags:?} {exact}: {ms:.0} ms");
                    made
                })
                .clone();
        }
        pipelines
            .entry(key)
            .or_insert_with(|| {
                let width = format!("w{width}");
                let flags = if sorted {
                    vec![&width[..], "sorted"]
                } else {
                    vec![&width[..]]
                };
                gpu.pipeline("search", &entry, &flags, &[("EXACT", f64::from(exact))])
            })
            .clone()
    };
    let n = queries.len() as u32;
    let query_buffer = gpu.storage(cast_slice(queries));

    // Test every triangle for a sample of the queries, in short dispatches.
    let every = (queries.len() / 1024).max(1);
    let sample: Vec<_> = queries.iter().copied().step_by(every).collect();
    let sample_buffer = gpu.storage(cast_slice(&sample));
    let sample_results = gpu.empty(4 * sample.len());
    let all = pipeline("all", 2, false);
    let step = 16_384;
    for first in (0..m.count).step_by(step as usize) {
        let params = gpu.uniforms(&[vec![
            0,
            sample.len() as u32,
            0,
            first,
            (first + step).min(m.count),
        ]]);
        let mut buffers = vec![(1, &m.triangles), (3, &sample_buffer), (4, &sample_results)];
        if kind != "nearest" {
            buffers.push((2, &m.order_buffer));
        }
        let group = gpu.bind(&all, (&params, 0), &buffers);
        let groups = (sample.len() as u32).div_ceil(GROUP);
        gpu.run(&[Pass(vec![(all.clone(), group, Groups::Fixed(groups))])]);
    }
    let truth = gpu.read(&sample_results);
    let explain = |i: usize, tree: &[u32]| {
        // How far the exhaustive hit lies outside its triangle's own box.
        let (id, t) = (truth[4 * i], f64::from(f32::from_bits(truth[4 * i + 1])));
        let Some(at) = m.order.iter().position(|&x| x == id) else {
            return eprintln!("{} {set} query {i}: only the tree hits", m.name);
        };
        let (low, high) = m.boxes[at];
        let outside = (0..3)
            .map(|k| {
                let p = f64::from(sample[i][k]) + t * f64::from(sample[i][4 + k]);
                (f64::from(low[k]) - p).max(p - f64::from(high[k])).max(0.0)
            })
            .fold(0.0, f64::max);
        let size = (0..3).map(|k| high[k] - low[k]).fold(0.0, f32::max);
        eprintln!(
            "{} {set} query {i}: exhaustive test hits {id} at {t}, {outside:.3e} outside its box of size {size:.3e}; tree hits {} at {}",
            m.name,
            tree[0] as i32,
            f32::from_bits(tree[1]),
        );
    };

    // One run per tree, and another with triangles stored in leaf order.
    let mut runs = vec![];
    for t in trees {
        for sorted in [false, true] {
            if sorted && !t.runs {
                continue;
            }
            let p = pipeline(t.entry, t.width, sorted);
            let params = gpu.uniforms(&[vec![t.count, n, t.root, 0, 0]]);
            let results = gpu.empty(4 * queries.len());
            let triangles = if sorted {
                &m.sorted_triangles
            } else {
                &m.triangles
            };
            let mut buffers = vec![
                (1, triangles),
                (3, &query_buffer),
                (4, &results),
                (t.binding, &t.nodes),
            ];
            if !t.entry.starts_with("library") {
                buffers.push((2, if t.runs { &m.order_buffer } else { &m.identity }));
            }
            let group = gpu.bind(&p, (&params, 0), &buffers);
            let pass = Pass(vec![(p, group, Groups::Fixed(n.div_ceil(GROUP)))]);
            runs.push((t, sorted, [pass], results, vec![]));
        }
    }
    let count = runs.len();
    for round in 0..=rounds {
        for k in 0..count {
            let run = &mut runs[(k + round * 7) % count];
            let ms = gpu.run(&run.2)[0];
            if round > 0 {
                run.4.push(ms);
            }
        }
    }

    // Compare the answers with today's tree, and with the exhaustive test.
    let reference = gpu.read(&runs[0].3);
    if kind == "ray" {
        for i in 0..sample.len() {
            let tree = &reference[4 * i * every..][..4];
            if tree[..2] != truth[4 * i..][..2] {
                explain(i, tree);
            }
        }
    }
    let set = if exact {
        format!("{set}-exact")
    } else {
        set.into()
    };
    let differ = |a: &[u32], b: &[u32]| a[..2] != b[..2];
    for (t, sorted, _, results, times) in &mut runs {
        let got = gpu.read(results);
        let rows = || got.chunks_exact(4);
        let wrong = rows()
            .zip(reference.chunks_exact(4))
            .filter(|(a, b)| differ(a, b))
            .count();
        let missed = rows()
            .step_by(every)
            .zip(truth.chunks_exact(4))
            .filter(|(a, b)| differ(a, b))
            .count();
        let mean = |k: usize| rows().map(|r| f64::from(r[k])).sum::<f64>() / f64::from(n);
        let ms = median(times);
        println!(
            "search,{},{},{set},{},{sorted},{ms:.4},{:.4},{},{:.2},{:.2},{wrong}/{missed}",
            m.name,
            m.count,
            t.name,
            times[0],
            t.nodes.size(),
            mean(2),
            mean(3),
        );
    }
}

//! Time the public consumer fixtures with the same wgpu fork as niffer.
#[path = "../../../tests/common/mod.rs"]
mod common;

use nibe_gpu::plan::{
    Reduction, SegmentPlan, SegmentScan, SegmentSortOptions, SegmentSortPlan, SortKey,
};
use std::{env, path::Path, time::Instant};
use wesl::Mangler;
use wgpu::util::DeviceExt;

#[derive(Clone, Copy, PartialEq)]
enum Operation {
    Reduce,
    Scan,
    Sort(u32),
}

fn pipeline(
    device: &wgpu::Device,
    library: &Path,
    op: Operation,
    lanes: u32,
    subgroups: bool,
) -> wgpu::ComputePipeline {
    let (file, entry) = match op {
        Operation::Reduce => ("device_segments", "rows"),
        Operation::Scan => ("device_segments", "prefixes"),
        Operation::Sort(_) => ("device_segment_sort", "sort_rows"),
    };
    let root = Path::new(env!("CARGO_MANIFEST_DIR")).join("../../..");
    let resolver = common::resolver::library_resolver(library, &root.join("tests/shaders"));
    let mut compiler = wesl::Compiler::new_with_resolver(Default::default(), resolver);
    compiler
        .options
        .features
        .flags
        .insert("subgroups".into(), subgroups.into());
    let source = compiler
        .compile_module(&format!("package::{file}").parse().unwrap())
        .unwrap()
        .syntax
        .to_string();
    let module = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: Some(file),
        source: wgpu::ShaderSource::Wgsl(source.into()),
    });
    let size = wesl::mangler::EscapeMangler
        .mangle(&"workgroup::context".parse().unwrap(), "WORKGROUP_SIZE");
    device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some(entry),
        module: &module,
        entry_point: Some(entry),
        layout: None,
        compilation_options: wgpu::PipelineCompilationOptions {
            constants: &[(&size, lanes.into())],
            ..Default::default()
        },
        cache: None,
    })
}

struct Case {
    offsets: Vec<u32>,
    input: Vec<u32>,
    expected: Vec<u32>,
}
impl Case {
    fn new(op: Operation, lengths: &[u32]) -> Self {
        let mut offsets = vec![0u32];
        let mut input = Vec::new();
        let mut expected = Vec::new();
        for &len in lengths {
            let first = input.len() as u32;
            let mut sum = 0u32;
            for j in 0..len {
                let value = (first + j).wrapping_mul(2654435761) >> 27;
                input.push(match op {
                    Operation::Reduce => (value as f32).to_bits(),
                    Operation::Scan => value,
                    Operation::Sort(_) => ((first + j) % 4093).wrapping_mul(2654435761),
                });
                sum += value;
                if op == Operation::Scan {
                    expected.push(sum);
                }
            }
            match op {
                Operation::Reduce => expected.extend([(sum as f32).to_bits(), 0]),
                Operation::Scan => (),
                Operation::Sort(bits) => {
                    let mask = u32::MAX >> (32 - bits);
                    let mut ids = (first..first + len).collect::<Vec<_>>();
                    ids.sort_by_key(|&i| input[i as usize] & mask);
                    expected.extend(ids);
                }
            }
            offsets.push(first + len);
        }
        Self {
            offsets,
            input,
            expected,
        }
    }
}

struct Run {
    pipeline: wgpu::ComputePipeline,
    bindings: wgpu::BindGroup,
    output: wgpu::Buffer,
    groups: u32,
}
impl Run {
    fn new(
        device: &wgpu::Device,
        pipeline: &wgpu::ComputePipeline,
        op: Operation,
        case: &Case,
        lanes: u32,
        baseline: bool,
    ) -> Self {
        let groups = case.offsets.len() as u32 - 1;
        let n = case.input.len() as u32;
        let init = |words: &[u32], usage| {
            device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: None,
                usage,
                contents: bytemuck::cast_slice(words),
            })
        };
        let storage = wgpu::BufferUsages::STORAGE;
        let record = |bytes: &[u8], grid: [u32; 3], size: usize| {
            let buffer = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: None,
                usage: wgpu::BufferUsages::UNIFORM,
                contents: &bytes[..size],
            });
            assert_eq!(&grid[1..], &[1, 1]);
            (buffer, if baseline { groups } else { grid[0] })
        };
        let (params, groups) = match op {
            Operation::Reduce | Operation::Scan => {
                let plan = if op == Operation::Reduce {
                    SegmentPlan::reduce(n, groups, lanes, Reduction::Sum)
                } else {
                    SegmentPlan::scan(n, groups, lanes, SegmentScan::InclusiveSum)
                }
                .unwrap();
                record(plan.parameters(), plan.dispatches()[0].workgroups, 16)
            }
            Operation::Sort(bits) => {
                let options = SegmentSortOptions {
                    keys: &[SortKey { offset: 0, bits }],
                    ..Default::default()
                };
                let plan = SegmentSortPlan::new(n, groups, lanes, options).unwrap();
                record(plan.parameters(), plan.dispatches()[0].workgroups, 32)
            }
        };
        let input = init(&case.input, storage);
        let offsets = init(&case.offsets, storage);
        let output = init(
            &vec![u32::MAX; case.expected.len()],
            storage | wgpu::BufferUsages::COPY_SRC,
        );
        let scratch = init(&vec![u32::MAX; case.input.len()], storage);
        let mut buffers = vec![(0, &params), (1, &offsets), (3, &output)];
        buffers.push((if op == Operation::Scan { 4 } else { 2 }, &input));
        if matches!(op, Operation::Sort(_)) {
            buffers.push((4, &scratch));
        }
        let entries = buffers
            .iter()
            .map(|&(binding, b)| wgpu::BindGroupEntry {
                binding,
                resource: b.as_entire_binding(),
            })
            .collect::<Vec<_>>();
        let bindings = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &pipeline.get_bind_group_layout(0),
            entries: &entries,
        });
        Self {
            pipeline: pipeline.clone(),
            bindings,
            output,
            groups,
        }
    }
    fn time(&self, device: &wgpu::Device, queue: &wgpu::Queue, repeats: u32) -> f64 {
        let mut encoder = device.create_command_encoder(&Default::default());
        {
            let mut pass = encoder.begin_compute_pass(&Default::default());
            pass.set_pipeline(&self.pipeline);
            pass.set_bind_group(0, &self.bindings, &[]);
            for _ in 0..repeats {
                pass.dispatch_workgroups(self.groups, 1, 1);
            }
        }
        let command = encoder.finish();
        let start = Instant::now();
        let submission = queue.submit([command]);
        device
            .poll(wgpu::PollType::Wait {
                submission_index: submission,
                timeout: None,
            })
            .unwrap();
        start.elapsed().as_secs_f64() * 1e6 / f64::from(repeats)
    }
}

fn main() {
    let paths = env::args().skip(1).collect::<Vec<_>>();
    assert!(
        !paths.is_empty(),
        "Pass one or more generated shader directories"
    );
    let instance =
        wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle_from_env());
    let adapter = pollster::block_on(instance.request_adapter(&Default::default())).unwrap();
    let features = adapter.features() & wgpu::Features::SUBGROUP;
    let (device, queue) = pollster::block_on(adapter.request_device(&wgpu::DeviceDescriptor {
        required_features: features,
        ..Default::default()
    }))
    .unwrap();
    eprintln!(
        "{:?}, microseconds per dispatch, libraries: {paths:?}",
        adapter.get_info()
    );
    let cases = [
        ("short", (0..32768).map(|i| i % 9).collect()),
        (
            "mixed",
            (0..32768)
                .map(|i| if i % 256 == 0 { 1024 } else { i % 9 })
                .collect(),
        ),
        (
            "skew",
            (0..32768)
                .map(|i| if i == 17003 { 131072 } else { i % 9 })
                .collect(),
        ),
        (
            "cluster",
            (0..32768)
                .map(|i| {
                    if (500..508).contains(&i) {
                        16384
                    } else {
                        i % 9
                    }
                })
                .collect(),
        ),
        ("medium", vec![32; 8192]),
        ("wide", vec![128; 2048]),
        ("long", vec![4096; 64]),
        ("rows256", vec![256; 1024]),
        ("rows512", vec![512; 512]),
        ("rows1024", vec![1024; 256]),
    ];
    let bits = env::var("SORT_BITS").map_or(32, |s| s.parse().unwrap());
    assert!((1..=32).contains(&bits));
    eprintln!("sort key bits: {bits}");
    let lanes = env::var("LANES").map_or(64, |s| s.parse().unwrap());
    for subgroups in [false, true] {
        if subgroups && features.is_empty() {
            continue;
        }
        for (op, name) in [
            (Operation::Reduce, "reduce"),
            (Operation::Scan, "scan"),
            (Operation::Sort(bits), "sort"),
        ] {
            if env::var("OP").is_ok_and(|s| s != name) {
                continue;
            }
            let pipelines = paths
                .iter()
                .map(|p| pipeline(&device, Path::new(p), op, lanes, subgroups))
                .collect::<Vec<_>>();
            for (shape, lengths) in &cases {
                if env::var("SHAPES").is_ok_and(|s| !s.split(',').any(|item| item == *shape)) {
                    continue;
                }
                let case = Case::new(op, lengths);
                let runs = pipelines
                    .iter()
                    .enumerate()
                    .map(|(i, p)| Run::new(&device, p, op, &case, lanes, i == 0 && paths.len() > 1))
                    .collect::<Vec<_>>();
                let mut timings = vec![vec![]; runs.len()];
                for run in &runs {
                    run.time(&device, &queue, 2);
                    let got = common::read_words(&device, &queue, &run.output);
                    if let Some(i) = got.iter().zip(&case.expected).position(|(a, b)| a != b) {
                        panic!(
                            "{shape} {name} at {i}: got {}, expected {}",
                            got[i], case.expected[i]
                        );
                    }
                }
                for round in 0..7 {
                    for i in 0..runs.len() {
                        let j = (round + i) % runs.len();
                        timings[j].push(runs[j].time(
                            &device,
                            &queue,
                            if matches!(op, Operation::Sort(_)) {
                                3
                            } else {
                                12
                            },
                        ));
                    }
                }
                print!("{lanes} {subgroups} {name} {shape}");
                for mut samples in timings {
                    samples.sort_by(f64::total_cmp);
                    print!(" {:.2}", samples[3]);
                }
                println!();
            }
        }
    }
}

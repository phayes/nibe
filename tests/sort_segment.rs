//! GPU tests for `collectives::sort::sort_segment_u32` that the shader-test
//! harness can't express: many workgroups sorting rows of mixed lengths in one
//! dispatch, with random keys checked against a CPU sort. Run through the
//! `tests/shaders/sort_segment.wesl` fixture. Run-boundary lengths, duplicates
//! across runs, `0xffffffffu` keys, scratch reuse, nesting and exhaustion are
//! covered by the shader tests in `src/shaders/collectives/sort.test.wesl.j2`.

use std::{path::Path, sync::mpsc};
use wesl::{
    Mangler,
    resolver::{FileResolver, Router},
};

/// Words written around every segment; the sort never produces them by chance
/// because no test input contains them.
const UNTOUCHED: u32 = 0xdead_beef;
/// Offset of each row's `dst` segment from its `src` segment.
const DST_SHIFT: u32 = 3;

/// Rows per dispatch.
const ROWS: usize = 120;
/// Longest random row, past MOPMesh's edge rows of about 1,000 keys.
const LONGEST: u32 = 1100;

/// A small deterministic generator, so failures reproduce.
struct Lcg(u64);

impl Lcg {
    fn next(&mut self) -> u32 {
        self.0 = self
            .0
            .wrapping_mul(6_364_136_223_846_793_005)
            .wrapping_add(1_442_695_040_888_963_407);
        (self.0 >> 32) as u32
    }
}

/// Returns `ROWS` rows of random length, none containing `UNTOUCHED`. Empty and
/// tiny rows sit between long ones, so neighbouring workgroups do very
/// different amounts of work.
fn rows(random: &mut Lcg) -> Vec<Vec<u32>> {
    (0..ROWS)
        .map(|r| {
            let length = match r % 4 {
                0 => random.next() % 3,
                1 => random.next() % 70,
                _ => random.next() % (LONGEST + 1),
            };
            let n = length as usize;
            let mut row: Vec<u32> = match r % 3 {
                // Random keys, including the extremes.
                0 => (0..n)
                    .map(|i| match i % 97 {
                        0 => 0,
                        1 => u32::MAX,
                        _ => random.next(),
                    })
                    .collect(),
                // Few distinct keys, so most keys have duplicates in other runs.
                1 => (0..n).map(|_| random.next() % 4).collect(),
                // Distinct IDs in random order, as MOPMesh passes.
                _ => {
                    let mut ids: Vec<u32> = (0..length).map(|i| i * 7 + 11).collect();
                    for i in (1..n).rev() {
                        ids.swap(i, random.next() as usize % (i + 1));
                    }
                    ids
                }
            };
            for key in row.iter_mut().filter(|key| **key == UNTOUCHED) {
                *key = UNTOUCHED - 1;
            }
            row
        })
        .collect()
}

/// Compiles the fixture once per subgroup mode and runs `check` with each.
fn with_fixture(check: impl Fn(&wgpu::Device, &wgpu::Queue, &wgpu::ShaderModule, bool)) {
    pollster::block_on(async {
        let instance =
            wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle_from_env());
        let adapter = instance.request_adapter(&Default::default()).await.unwrap();
        let subgroups = adapter.features() & wgpu::Features::SUBGROUP;
        let (device, queue) = adapter
            .request_device(&wgpu::DeviceDescriptor {
                required_features: subgroups,
                ..Default::default()
            })
            .await
            .unwrap();
        for enable_subgroups in [false, true] {
            if enable_subgroups && subgroups.is_empty() {
                continue;
            }
            let root = Path::new(env!("CARGO_MANIFEST_DIR"));
            let mut resolver = Router::new();
            resolver.mount_resolver(
                "nibe_gpu".parse().unwrap(),
                FileResolver::new(root.join("shaders")),
            );
            resolver.mount_resolver(
                "package".parse().unwrap(),
                FileResolver::new(root.join("tests/shaders")),
            );
            let mut compiler = wesl::Compiler::new_with_resolver(Default::default(), resolver);
            let flags = &mut compiler.options.features.flags;
            flags.insert("unrestricted_pointer_parameters".into(), true.into());
            flags.insert("subgroups".into(), enable_subgroups.into());
            let source = compiler
                .compile_module(&"package::sort_segment".parse().unwrap())
                .unwrap()
                .syntax
                .to_string();
            let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
                label: Some("sort_segment fixture"),
                source: wgpu::ShaderSource::Wgsl(source.into()),
            });
            check(&device, &queue, &shader, enable_subgroups);
        }
    });
}

/// What one dispatch of the fixture left in its buffers.
struct Outcome {
    src: Vec<u32>,
    dst: Vec<u32>,
    /// Per row: the scratch shortfall.
    missing: Vec<u32>,
}

/// Runs one workgroup per row at `workgroup_size` lanes, with default scratch.
fn dispatch(
    device: &wgpu::Device,
    queue: &wgpu::Queue,
    shader: &wgpu::ShaderModule,
    workgroup_size: u32,
    rows: &[Vec<u32>],
) -> Outcome {
    // Lay rows out back to back, and leave room for the shifted `dst` segments.
    let mut offsets = vec![0u32];
    let mut src: Vec<u32> = Vec::new();
    for row in rows {
        src.extend(row);
        offsets.push(src.len() as u32);
    }
    let dst = vec![UNTOUCHED; src.len() + 2 * DST_SHIFT as usize];
    let missing = vec![UNTOUCHED; rows.len()];

    let storage = |label: &str, words: &[u32]| {
        let buffer = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some(label),
            size: (words.len().max(1) * 4) as u64,
            usage: wgpu::BufferUsages::STORAGE
                | wgpu::BufferUsages::COPY_SRC
                | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let bytes: Vec<_> = words.iter().copied().flat_map(u32::to_le_bytes).collect();
        queue.write_buffer(&buffer, 0, &bytes);
        buffer
    };
    let buffers = [
        storage("offsets", &offsets),
        storage("src", &src),
        storage("dst", &dst),
        storage("missing", &missing),
    ];

    let workgroup_size_name = wesl::mangler::EscapeMangler.mangle(
        &"nibe_gpu::workgroup::context".parse().unwrap(),
        "WORKGROUP_SIZE",
    );
    let constants: Vec<_> = [
        (workgroup_size_name, f64::from(workgroup_size)),
        ("DST_SHIFT".to_owned(), f64::from(DST_SHIFT)),
    ]
    .into_iter()
    .collect();
    let constants: Vec<_> = constants
        .iter()
        .map(|(name, value)| (name.as_str(), *value))
        .collect();
    let pipeline = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("sort_segment"),
        layout: None,
        module: shader,
        entry_point: Some("main"),
        compilation_options: wgpu::PipelineCompilationOptions {
            constants: &constants,
            ..Default::default()
        },
        cache: None,
    });
    let entries: Vec<_> = buffers
        .iter()
        .enumerate()
        .map(|(binding, buffer)| wgpu::BindGroupEntry {
            binding: binding as u32,
            resource: buffer.as_entire_binding(),
        })
        .collect();
    let bindings = device.create_bind_group(&wgpu::BindGroupDescriptor {
        label: None,
        layout: &pipeline.get_bind_group_layout(0),
        entries: &entries,
    });

    let mut encoder = device.create_command_encoder(&Default::default());
    {
        let mut pass = encoder.begin_compute_pass(&Default::default());
        pass.set_pipeline(&pipeline);
        pass.set_bind_group(0, &bindings, &[]);
        pass.dispatch_workgroups(rows.len() as u32, 1, 1);
    }
    let read = |encoder: &mut wgpu::CommandEncoder, buffer: &wgpu::Buffer| {
        let readback = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("readback"),
            size: buffer.size(),
            usage: wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::MAP_READ,
            mapped_at_creation: false,
        });
        encoder.copy_buffer_to_buffer(buffer, 0, &readback, 0, buffer.size());
        readback
    };
    let readbacks = [
        read(&mut encoder, &buffers[1]),
        read(&mut encoder, &buffers[2]),
        read(&mut encoder, &buffers[3]),
    ];
    let submission = queue.submit([encoder.finish()]);

    let words: Vec<Vec<u32>> = readbacks
        .iter()
        .zip([src.len(), dst.len(), missing.len()])
        .map(|(readback, len)| {
            let (send, receive) = mpsc::channel();
            readback.map_async(wgpu::MapMode::Read, .., move |result| {
                send.send(result).unwrap();
            });
            device
                .poll(wgpu::PollType::Wait {
                    submission_index: submission.clone(),
                    timeout: None,
                })
                .unwrap();
            receive.recv().unwrap().unwrap();
            let bytes = readback.get_mapped_range(..).unwrap();
            let all: Vec<_> = bytes
                .as_chunks::<4>()
                .0
                .iter()
                .map(|word| u32::from_le_bytes(*word))
                .collect();
            all[..len].to_vec()
        })
        .collect();
    let [src, dst, missing] = <[Vec<u32>; 3]>::try_from(words).unwrap();
    Outcome { src, dst, missing }
}

#[test]
fn many_workgroups_sort_random_rows_of_mixed_lengths() {
    with_fixture(|device, queue, shader, subgroups| {
        let limit = device.limits().max_compute_invocations_per_workgroup;
        for workgroup_size in [1, 7, 32, 64, 128].into_iter().filter(|&w| w <= limit) {
            let mut random = Lcg(u64::from(workgroup_size));
            let rows = rows(&mut random);
            let outcome = dispatch(device, queue, shader, workgroup_size, &rows);

            // Every row is sorted into its shifted segment, with nothing written outside.
            let mut expected_dst = vec![UNTOUCHED; DST_SHIFT as usize];
            let mut expected_src_sorted = Vec::new();
            for row in &rows {
                let mut sorted = row.clone();
                sorted.sort_unstable();
                expected_dst.extend(&sorted);
                expected_src_sorted.extend(sorted);
            }
            expected_dst.extend([UNTOUCHED; DST_SHIFT as usize]);
            let context = format!("workgroup_size={workgroup_size} subgroups={subgroups}");
            assert_eq!(outcome.dst, expected_dst, "{context}");

            // Each `src` segment keeps the same keys.
            let mut start = 0;
            let mut src_sorted = Vec::new();
            for row in &rows {
                let mut segment = outcome.src[start..start + row.len()].to_vec();
                segment.sort_unstable();
                src_sorted.extend(segment);
                start += row.len();
            }
            assert_eq!(src_sorted, expected_src_sorted, "{context}");

            // Every workgroup ran with enough scratch.
            assert!(
                outcome.missing.iter().all(|&word| word == 0),
                "{context}: {:?}",
                outcome.missing
            );
        }
    });
}

//! Benchmark: MOPMesh's `sort_rows` against `collectives::sort::sort_segment_u32`.
//!
//! Each workgroup sorts one row of distinct IDs from `src` into `dst`. The
//! MOPMesh kernel counts smaller keys through 64-word workgroup tiles; the Nibe
//! kernel sorts `WORKGROUP_SIZE`-key tiles in place, then places each key by
//! binary search into the other tiles. Every kernel is checked against a CPU
//! sort before it is timed.
//!
//! Copy this directory to `examples/sort_bench/` at the repository root, then
//! run `cargo run --release --example sort_bench`. Set `WGPU_BACKEND` or
//! `WGPU_POWER_PREF` to choose the adapter, as for `nibe test`.

use anyhow::{Context, Result, ensure};
use std::path::Path;
use std::time::{Duration, Instant};
use wesl::{
    Mangler,
    resolver::{FileResolver, Router},
};

/// Patches in a 2.1 M-face mesh at MOPMesh's default patch size of 512.
const PATCHES: usize = 4100;
/// Timed single-dispatch submissions per measurement; the median is reported.
const SAMPLES: usize = 15;

/// A small deterministic generator, so runs are comparable.
struct Lcg(u64);

impl Lcg {
    fn next(&mut self) -> u32 {
        self.0 = self
            .0
            .wrapping_mul(6_364_136_223_846_793_005)
            .wrapping_add(1_442_695_040_888_963_407);
        (self.0 >> 32) as u32
    }

    /// Returns a value in `[low, high]`.
    fn between(&mut self, low: u32, high: u32) -> u32 {
        low + self.next() % (high - low + 1)
    }
}

/// Rows of distinct IDs in random order, one per entry of `lengths`.
fn rows(lengths: &[u32], random: &mut Lcg) -> Vec<Vec<u32>> {
    lengths
        .iter()
        .map(|&length| {
            let mut ids: Vec<u32> = (0..length).map(|i| i * 3 + random.next() % 3).collect();
            for i in (1..ids.len()).rev() {
                ids.swap(i, random.next() as usize % (i + 1));
            }
            ids
        })
        .collect()
}

/// A row-length mix resembling MOPMesh patch rows at patch size 512: per patch,
/// a face row of about 670 (512 faces plus the ribbon), an edge row of about
/// 1000 and a vertex row of about 340.
fn patch_lengths(random: &mut Lcg) -> Vec<u32> {
    (0..PATCHES)
        .flat_map(|_| {
            [
                random.between(600, 740),
                random.between(900, 1100),
                random.between(300, 380),
            ]
        })
        .collect()
}

struct Gpu {
    device: wgpu::Device,
    queue: wgpu::Queue,
    info: wgpu::AdapterInfo,
}

impl Gpu {
    async fn new() -> Result<Self> {
        let instance =
            wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle_from_env());
        let adapter = instance
            .request_adapter(&Default::default())
            .await
            .context("no adapter")?;
        let info = adapter.get_info();
        let (device, queue) = adapter.request_device(&Default::default()).await?;
        Ok(Self {
            device,
            queue,
            info,
        })
    }

    fn storage(&self, words: &[u32]) -> wgpu::Buffer {
        let buffer = self.device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: (words.len().max(1) * 4) as u64,
            usage: wgpu::BufferUsages::STORAGE
                | wgpu::BufferUsages::COPY_SRC
                | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let bytes: Vec<_> = words.iter().copied().flat_map(u32::to_le_bytes).collect();
        self.queue.write_buffer(&buffer, 0, &bytes);
        buffer
    }

    fn read(&self, buffer: &wgpu::Buffer) -> Result<Vec<u32>> {
        let readback = self.device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: buffer.size(),
            usage: wgpu::BufferUsages::MAP_READ | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let mut encoder = self.device.create_command_encoder(&Default::default());
        encoder.copy_buffer_to_buffer(buffer, 0, &readback, 0, buffer.size());
        let submission = self.queue.submit([encoder.finish()]);
        let (sender, receiver) = std::sync::mpsc::channel();
        readback.map_async(wgpu::MapMode::Read, .., move |result| {
            let _ = sender.send(result);
        });
        self.device.poll(wgpu::PollType::Wait {
            submission_index: submission,
            timeout: None,
        })?;
        receiver.recv()??;
        let bytes = readback.get_mapped_range(..)?;
        Ok(bytes
            .as_chunks::<4>()
            .0
            .iter()
            .map(|word| u32::from_le_bytes(*word))
            .collect())
    }

    /// Copies `from` over `to` and waits, so the next timed dispatch starts from
    /// the same input.
    fn restore(&self, from: &wgpu::Buffer, to: &wgpu::Buffer) -> Result<()> {
        let mut encoder = self.device.create_command_encoder(&Default::default());
        encoder.copy_buffer_to_buffer(from, 0, to, 0, from.size());
        let submission = self.queue.submit([encoder.finish()]);
        self.device.poll(wgpu::PollType::Wait {
            submission_index: submission,
            timeout: None,
        })?;
        Ok(())
    }

    /// Times one dispatch of `groups` workgroups, from submit to completion.
    fn run(
        &self,
        pipeline: &wgpu::ComputePipeline,
        bindings: &wgpu::BindGroup,
        groups: u32,
    ) -> Result<Duration> {
        let mut encoder = self.device.create_command_encoder(&Default::default());
        {
            let mut pass = encoder.begin_compute_pass(&Default::default());
            pass.set_pipeline(pipeline);
            pass.set_bind_group(0, bindings, &[]);
            pass.dispatch_workgroups(groups, 1, 1);
        }
        let start = Instant::now();
        let submission = self.queue.submit([encoder.finish()]);
        self.device.poll(wgpu::PollType::Wait {
            submission_index: submission,
            timeout: None,
        })?;
        Ok(start.elapsed())
    }
}

/// One kernel to compare: a fixture module and its workgroup size override.
#[derive(Clone, Copy)]
struct Kernel {
    name: &'static str,
    module: &'static str,
    /// `None` for MOPMesh's fixed 64-lane kernel.
    workgroup_size: Option<u32>,
}

const KERNELS: [Kernel; 3] = [
    Kernel {
        name: "mopmesh sort_rows (64 lanes)",
        module: "mopmesh",
        workgroup_size: None,
    },
    Kernel {
        name: "nibe sort_segment_u32 (64 lanes)",
        module: "nibe",
        workgroup_size: Some(64),
    },
    Kernel {
        name: "nibe sort_segment_u32 (128 lanes)",
        module: "nibe",
        workgroup_size: Some(128),
    },
];

fn pipeline(gpu: &Gpu, kernel: Kernel) -> Result<wgpu::ComputePipeline> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let mut resolver = Router::new();
    resolver.mount_resolver(
        "nibe_gpu".parse()?,
        FileResolver::new(root.join("shaders")),
    );
    resolver.mount_resolver(
        "package".parse()?,
        FileResolver::new(root.join("examples/sort_bench")),
    );
    let mut compiler = wesl::Compiler::new_with_resolver(Default::default(), resolver);
    compiler
        .options
        .features
        .flags
        .insert("unrestricted_pointer_parameters".into(), true.into());
    let source = compiler
        .compile_module(&format!("package::{}", kernel.module).parse()?)?
        .syntax
        .to_string();
    let shader = gpu
        .device
        .create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some(kernel.name),
            source: wgpu::ShaderSource::Wgsl(source.into()),
        });
    let name = wesl::mangler::EscapeMangler
        .mangle(&"nibe_gpu::workgroup::context".parse()?, "WORKGROUP_SIZE");
    let constants: Vec<(&str, f64)> = kernel
        .workgroup_size
        .map(|size| vec![(name.as_str(), f64::from(size))])
        .unwrap_or_default();
    Ok(gpu
        .device
        .create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
            label: Some(kernel.name),
            layout: None,
            module: &shader,
            entry_point: Some("main"),
            compilation_options: wgpu::PipelineCompilationOptions {
                constants: &constants,
                ..Default::default()
            },
            cache: None,
        }))
}

/// Checks every kernel on `rows`, then prints each one's median time.
fn compare(gpu: &Gpu, label: &str, rows: &[Vec<u32>]) -> Result<()> {
    let mut offsets = vec![0u32];
    let mut src = Vec::new();
    for row in rows {
        src.extend(row);
        offsets.push(src.len() as u32);
    }
    let mut expected = Vec::new();
    for row in rows {
        let mut sorted = row.clone();
        sorted.sort_unstable();
        expected.extend(sorted);
    }
    println!(
        "\n{label}: {} rows, {} keys, mean row {:.0}",
        rows.len(),
        src.len(),
        src.len() as f64 / rows.len() as f64
    );

    // The shuffled input, copied over `src` before every dispatch: the Nibe
    // kernel leaves `src` reordered.
    let pristine = gpu.storage(&src);
    let mut baseline = None;
    for kernel in KERNELS {
        let pipeline = pipeline(gpu, kernel)?;
        let buffers = [
            gpu.storage(&offsets),
            gpu.storage(&src),
            gpu.storage(&vec![0u32; src.len()]),
        ];
        let entries: Vec<_> = buffers
            .iter()
            .enumerate()
            .map(|(binding, buffer)| wgpu::BindGroupEntry {
                binding: binding as u32,
                resource: buffer.as_entire_binding(),
            })
            .collect();
        let bindings = gpu.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &pipeline.get_bind_group_layout(0),
            entries: &entries,
        });
        let groups = rows.len() as u32;

        // Check, warm up, then time. Every dispatch starts from the shuffled
        // input; restoring it is not timed.
        let mut timed = |gpu: &Gpu| -> Result<Duration> {
            gpu.restore(&pristine, &buffers[1])?;
            gpu.run(&pipeline, &bindings, groups)
        };
        timed(gpu)?;
        ensure!(
            gpu.read(&buffers[2])? == expected,
            "{} sorted incorrectly",
            kernel.name
        );
        timed(gpu)?;
        let mut samples: Vec<Duration> = (0..SAMPLES)
            .map(|_| timed(gpu))
            .collect::<Result<_>>()?;
        samples.sort();
        let ms = samples[SAMPLES / 2].as_secs_f64() * 1000.0;
        let relative = baseline.map_or(String::new(), |base: f64| format!("  {:.2}x", ms / base));
        baseline.get_or_insert(ms);
        println!("  {:<36} {ms:8.3} ms{relative}", kernel.name);
    }
    Ok(())
}

fn main() -> Result<()> {
    pollster::block_on(async {
        let gpu = Gpu::new().await?;
        println!(
            "Adapter: {} ({:?}); median of {SAMPLES} single-dispatch samples, \
             ms per dispatch from submit to completion, relative to MOPMesh",
            gpu.info.name, gpu.info.backend
        );
        let mut random = Lcg(7);
        let lengths = patch_lengths(&mut random);
        compare(&gpu, "MOPMesh patch rows", &rows(&lengths, &mut random))?;
        for length in [64, 128, 256, 512, 1024, 2048, 4096] {
            // About as many keys as the patch rows, within the 65535-workgroup limit.
            let count = (3 * PATCHES * 670 / length as usize).clamp(64, 65535);
            compare(
                &gpu,
                &format!("Rows of {length}"),
                &rows(&vec![length; count], &mut random),
            )?;
        }
        Ok(())
    })
}

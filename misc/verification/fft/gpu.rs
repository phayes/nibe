//! Opens the GPU, links a benchmark shader against Nibe and times dispatches.
#[path = "../../../tests/common/mod.rs"]
mod common;

use std::{
    env,
    path::Path,
    time::{Duration, Instant},
};
use wesl::Mangler;
use wgpu::util::DeviceExt;

/// Reads a whole number from an environment variable.
pub fn setting(name: &str, default: usize) -> usize {
    env::var(name).map_or(default, |s| s.parse().unwrap())
}

/// Repeatable noise in [-1, 1), different for every `seed`.
pub fn noise(count: usize, seed: u64) -> Vec<f32> {
    let mut state = seed;
    (0..count)
        .map(|_| {
            state = state
                .wrapping_mul(6364136223846793005)
                .wrapping_add(1442695040888963407);
            (state >> 41) as f32 / (1u64 << 22) as f32 - 1.0
        })
        .collect()
}

pub struct Gpu {
    device: wgpu::Device,
    queue: wgpu::Queue,
    module: wgpu::ShaderModule,
    lanes_name: String,
    stamps: wgpu::QuerySet,
    resolve: wgpu::Buffer,
    period: f64,
}

pub struct Run {
    pipeline: wgpu::ComputePipeline,
    bindings: wgpu::BindGroup,
    groups: u32,
    /// Dispatches in one timed pass.
    repeats: u32,
}

impl Gpu {
    /// Opens the high-performance GPU and compiles `shaders/<shader>.wesl`.
    ///
    /// Panics unless the GPU's name contains `REQUIRE_GPU`, if that is set.
    pub fn open(shader: &str, subgroups: bool) -> Self {
        let instance =
            wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle_from_env());
        let adapter = pollster::block_on(instance.request_adapter(&wgpu::RequestAdapterOptions {
            power_preference: wgpu::PowerPreference::HighPerformance,
            ..Default::default()
        }))
        .unwrap();
        let info = adapter.get_info();
        eprintln!(
            "{} ({:?}, {} {}), subgroups: {subgroups}",
            info.name, info.backend, info.driver, info.driver_info
        );
        if let Ok(name) = env::var("REQUIRE_GPU") {
            assert!(info.name.contains(&name), "wrong GPU: {}", info.name);
        }
        let mut features = wgpu::Features::TIMESTAMP_QUERY;
        features.set(wgpu::Features::SUBGROUP, subgroups);
        let (device, queue) = pollster::block_on(adapter.request_device(&wgpu::DeviceDescriptor {
            required_features: features,
            // Allow workgroups above the default limit of 256 lanes.
            required_limits: adapter.limits(),
            ..Default::default()
        }))
        .unwrap();

        // Link the shader against the generated library.
        let root = Path::new(env!("CARGO_MANIFEST_DIR"));
        let resolver = common::resolver::library_resolver(
            &root.join("../../../shaders"),
            &root.join("shaders"),
        );
        let mut compiler = wesl::Compiler::new_with_resolver(Default::default(), resolver);
        compiler
            .options
            .features
            .flags
            .insert("subgroups".into(), subgroups.into());
        let source = compiler
            .compile_module(&format!("package::{shader}").parse().unwrap())
            .unwrap_or_else(|e| panic!("{e}"))
            .syntax
            .to_string();
        let module = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(source.into()),
        });

        let stamps = device.create_query_set(&wgpu::QuerySetDescriptor {
            label: None,
            ty: wgpu::QueryType::Timestamp,
            count: 2,
        });
        let resolve = device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: 256,
            usage: wgpu::BufferUsages::QUERY_RESOLVE | wgpu::BufferUsages::COPY_SRC,
            mapped_at_creation: false,
        });
        Self {
            lanes_name: wesl::mangler::EscapeMangler
                .mangle(&"workgroup::context".parse().unwrap(), "WORKGROUP_SIZE"),
            period: queue.get_timestamp_period().into(),
            device,
            queue,
            module,
            stamps,
            resolve,
        }
    }

    /// Creates a storage buffer that holds `contents`.
    pub fn storage(&self, contents: &[f32]) -> wgpu::Buffer {
        self.device
            .create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: None,
                contents: bytemuck::cast_slice(contents),
                usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC,
            })
    }

    /// Builds a dispatch of `groups` workgroups of `lanes` lanes. `constants`
    /// sets the other overrides that `entry` uses, and `buffers` lists each
    /// binding in group 0 with its buffer.
    pub fn prepare(
        &self,
        entry: &str,
        lanes: usize,
        constants: &[(&str, f64)],
        buffers: &[(u32, &wgpu::Buffer)],
        groups: usize,
        repeats: u32,
    ) -> Run {
        let mut constants = constants.to_vec();
        constants.push((self.lanes_name.as_str(), lanes as f64));
        let pipeline = self
            .device
            .create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
                label: Some(entry),
                layout: None,
                module: &self.module,
                entry_point: Some(entry),
                compilation_options: wgpu::PipelineCompilationOptions {
                    constants: &constants,
                    ..Default::default()
                },
                cache: None,
            });
        let entries: Vec<_> = buffers
            .iter()
            .map(|&(binding, buffer)| wgpu::BindGroupEntry {
                binding,
                resource: buffer.as_entire_binding(),
            })
            .collect();
        let bindings = self.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &pipeline.get_bind_group_layout(0),
            entries: &entries,
        });
        Run {
            pipeline,
            bindings,
            groups: groups as u32,
            repeats,
        }
    }

    /// Returns the GPU time of one dispatch in milliseconds.
    pub fn time(&self, run: &Run) -> f64 {
        let mut encoder = self.device.create_command_encoder(&Default::default());
        {
            let mut pass = encoder.begin_compute_pass(&wgpu::ComputePassDescriptor {
                label: None,
                timestamp_writes: Some(wgpu::ComputePassTimestampWrites {
                    query_set: &self.stamps,
                    beginning_of_pass_write_index: Some(0),
                    end_of_pass_write_index: Some(1),
                }),
            });
            pass.set_pipeline(&run.pipeline);
            pass.set_bind_group(0, &run.bindings, &[]);
            for _ in 0..run.repeats {
                pass.dispatch_workgroups(run.groups, 1, 1);
            }
        }
        encoder.resolve_query_set(&self.stamps, 0..2, &self.resolve, 0);
        self.queue.submit([encoder.finish()]);
        let words = common::read_words(&self.device, &self.queue, &self.resolve);
        let stamp = |i: usize| u64::from(words[2 * i]) | u64::from(words[2 * i + 1]) << 32;
        (stamp(1) - stamp(0)) as f64 * self.period * 1e-6 / f64::from(run.repeats)
    }

    /// Times every run `rounds` times and returns each run's times in rising
    /// order. The order of the runs rotates between rounds.
    pub fn compare(&self, runs: &[&Run], rounds: usize) -> Vec<Vec<f64>> {
        // A GPU that has rested can run far slower at first. Keep it busy
        // until its clocks have risen.
        let start = Instant::now();
        while start.elapsed() < Duration::from_millis(setting("WARM_MS", 1000) as u64) {
            for run in runs {
                self.time(run);
            }
        }

        let mut times = vec![vec![]; runs.len()];
        for round in 0..rounds {
            for i in 0..runs.len() {
                let v = (round + i) % runs.len();
                times[v].push(self.time(runs[v]));
            }
        }
        times.iter_mut().for_each(|t| t.sort_by(f64::total_cmp));
        times
    }

    /// Reads back a buffer from [`Gpu::storage`].
    pub fn floats(&self, buffer: &wgpu::Buffer) -> Vec<f32> {
        common::read_words(&self.device, &self.queue, buffer)
            .into_iter()
            .map(f32::from_bits)
            .collect()
    }
}

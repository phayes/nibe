//! Compares Nibe's packed real transform with the complex one on the same
//! real samples: GPU time, and error against a double-precision transform.
#[path = "../../../tests/common/mod.rs"]
mod common;

use std::{
    collections::HashMap,
    env,
    f64::consts::TAU,
    path::Path,
    time::{Duration, Instant},
};
use wesl::Mangler;
use wgpu::util::DeviceExt;

/// Real samples per timed dispatch.
const SAMPLES: usize = 1 << 21;

fn setting(name: &str, default: usize) -> usize {
    env::var(name).map_or(default, |s| s.parse().unwrap())
}

/// Repeatable noise in [-1, 1), different for every `seed`.
fn noise(count: usize, seed: u64) -> Vec<f32> {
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

/// Complex samples of one `kind`, in blocks of `points`. Every block differs.
fn samples(kind: &str, blocks: usize, points: usize) -> Vec<[f32; 2]> {
    let mut values = noise(2 * blocks * points, points as u64)
        .as_chunks::<2>()
        .0
        .to_vec();
    for (block, x) in values.chunks_mut(points).enumerate() {
        match kind {
            "noise" => {}
            "positive" => x
                .as_flattened_mut()
                .iter_mut()
                .for_each(|v| *v = 0.5 * *v + 0.5),
            // One frequency, with a different phase in each block.
            "tone" => {
                let cycles = (block * 37 + 1) % points;
                for (s, v) in x.iter_mut().enumerate() {
                    let turns = (cycles * s % points) as f64 / points as f64;
                    let (sin, cos) = (TAU * turns + block as f64).sin_cos();
                    *v = [cos as f32, sin as f32];
                }
            }
            "impulse" => {
                x.fill([0.0; 2]);
                x[(block * 37 + 1) % points] = [1.0, -0.5];
            }
            _ => unreachable!(),
        }
    }
    values
}

/// Forward transform in double precision.
fn transform(x: &[[f64; 2]]) -> Vec<[f64; 2]> {
    let n = x.len();
    if n == 1 {
        return x.to_vec();
    }
    let half = |offset| {
        transform(
            &x.iter()
                .skip(offset)
                .step_by(2)
                .copied()
                .collect::<Vec<_>>(),
        )
    };
    let (even, odd) = (half(0), half(1));
    (0..n)
        .map(|f| {
            let (s, c) = (-TAU * f as f64 / n as f64).sin_cos();
            let ([a, b], [p, q]) = (even[f % (n / 2)], odd[f % (n / 2)]);
            [a + c * p - s * q, b + c * q + s * p]
        })
        .collect()
}

struct Gpu {
    device: wgpu::Device,
    queue: wgpu::Queue,
    module: wgpu::ShaderModule,
    lanes_name: String,
    stamps: wgpu::QuerySet,
    resolve: wgpu::Buffer,
    period: f64,
}

struct Run {
    pipeline: wgpu::ComputePipeline,
    bindings: wgpu::BindGroup,
    output: wgpu::Buffer,
    groups: u32,
    /// Dispatches in one timed pass.
    repeats: u32,
}

impl Gpu {
    fn open(subgroups: bool) -> Self {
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
            .compile_module(&"package::bench".parse().unwrap())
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

    fn prepare(
        &self,
        entry: &str,
        lanes: usize,
        points: usize,
        pairs: usize,
        input: &[f32],
    ) -> Run {
        let mut constants = vec![
            (self.lanes_name.as_str(), lanes as f64),
            ("POINTS", points as f64),
        ];
        if entry.ends_with("pairs") {
            constants.push(("PAIRS", pairs as f64));
        }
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
        let storage = |contents: &[f32]| {
            self.device
                .create_buffer_init(&wgpu::util::BufferInitDescriptor {
                    label: None,
                    contents: bytemuck::cast_slice(contents),
                    usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC,
                })
        };
        let (source, output) = (storage(input), storage(&vec![0.0; input.len()]));
        let bindings = self.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &pipeline.get_bind_group_layout(0),
            entries: &[
                wgpu::BindGroupEntry {
                    binding: 0,
                    resource: source.as_entire_binding(),
                },
                wgpu::BindGroupEntry {
                    binding: 1,
                    resource: output.as_entire_binding(),
                },
            ],
        });
        let values_per_lane = if entry == "complex_pairs" { 4 } else { 8 };
        let groups = (input.len() / (values_per_lane * lanes)) as u32;
        Run {
            pipeline,
            bindings,
            output,
            groups,
            // Repeat short passes so that each measurement lasts long enough.
            repeats: if pairs == 1 { 16 } else { 1 },
        }
    }

    /// Returns the GPU time of one dispatch in milliseconds.
    fn time(&self, run: &Run) -> f64 {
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

    fn floats(&self, run: &Run) -> Vec<f32> {
        common::read_words(&self.device, &self.queue, &run.output)
            .into_iter()
            .map(f32::from_bits)
            .collect()
    }
}

/// Prints the error of each transform on one kind of samples, in units of 2^-20:
///
/// - `of_norm`: the largest error, divided by the square root of the sum of
///   squared inputs in its block. The inverse is also multiplied by `points`.
/// - `of_peak`: the largest error, divided by the largest magnitude in its
///   block of the exact result.
/// - `rms`: the root-mean-square error, scaled like `of_norm`.
///
/// `complex` transforms complex samples. `zero_imag` gives the complex
/// transform only their real parts, the same input as `packed`.
fn errors(gpu: &Gpu, lanes: usize, kind: &str) {
    println!("points samples transform of_norm of_peak rms (units of 2^-20)");
    let mut points = 8;
    while points <= 8 * lanes {
        let blocks = (8 * lanes / points) * 16;
        let samples = samples(kind, blocks, points);
        let pack = |x: &[[f64; 2]]| -> Vec<f64> {
            let mut values = vec![x[0][0], x[points / 2][0]];
            values.extend(x[1..points / 2].iter().flatten());
            values
        };

        for (name, entry) in [
            ("complex_forward", "complex_forward"),
            ("zero_imag_forward", "complex_forward"),
            ("packed_forward", "packed_forward"),
            ("complex_inverse", "complex_inverse"),
            ("zero_imag_inverse", "complex_inverse"),
            ("packed_inverse", "packed_inverse"),
        ] {
            let packed = entry.starts_with("packed");
            let imaginary = if name.starts_with("complex") {
                1.0
            } else {
                0.0
            };
            if !packed && points > 4 * lanes {
                continue;
            }
            // The inverse starts from the exact spectrum rounded to f32.
            let mut cases: Vec<(Vec<f64>, Vec<f64>)> = samples
                .chunks(points)
                .map(|x| {
                    let x: Vec<[f64; 2]> = x
                        .iter()
                        .map(|v| [v[0].into(), f64::from(v[1]) * imaginary])
                        .collect();
                    let spectrum = transform(&x);
                    match packed {
                        true => (x.iter().map(|v| v[0]).collect(), pack(&spectrum)),
                        false => (x.as_flattened().to_vec(), spectrum.as_flattened().to_vec()),
                    }
                })
                .collect();
            let inverse = entry.ends_with("inverse");
            if inverse {
                cases.iter_mut().for_each(|(a, b)| std::mem::swap(a, b));
            }

            let input: Vec<f32> = cases.iter().flat_map(|c| &c.0).map(|&v| v as f32).collect();
            let run = gpu.prepare(entry, lanes, points, 0, &input);
            gpu.time(&run);
            let output = gpu.floats(&run);
            let (mut of_norm, mut of_peak, mut squares) = (0.0f64, 0.0f64, 0.0);
            for ((input, expected), got) in cases.iter().zip(output.chunks(cases[0].1.len())) {
                let size = input.iter().map(|v| v * v).sum::<f64>().sqrt();
                let unit = 2f64.powi(-20) * size / if inverse { points as f64 } else { 1.0 };
                // Samples stand alone. Other results are complex numbers.
                let width = if packed && inverse { 1 } else { 2 };
                let peak = expected
                    .chunks(width)
                    .map(|v| v.iter().map(|v| v * v).sum::<f64>().sqrt())
                    .fold(0.0, f64::max);
                for (e, &g) in expected.iter().zip(got) {
                    let error = (f64::from(g) - e).abs();
                    of_norm = of_norm.max(error / unit);
                    of_peak = of_peak.max(error / peak * 2f64.powi(20));
                    squares += (error / unit).powi(2);
                }
            }
            println!(
                "{points} {kind} {name} {of_norm:.3} {of_peak:.3} {:.4}",
                (squares / output.len() as f64).sqrt()
            );
        }
        points *= 2;
    }
}

fn timings(gpu: &Gpu, lanes: usize) {
    let rounds = setting("ROUNDS", 15);
    let input = noise(SAMPLES, 1);
    println!(
        "points pairs variant lanes median_ms low_ms quartile1_ms quartile3_ms high_ms speedup"
    );
    for points in [64, 256, 512, 1024, 2048] {
        for pairs in [1, 16] {
            // Let the GPU rest between bursts.
            std::thread::sleep(Duration::from_millis(setting("REST_MS", 0) as u64));

            // The packed transform needs half the lanes for the same size, so
            // also time it in a workgroup half as wide. Widen the workgroup
            // when a complex transform would not fit.
            let variants: Vec<(&str, usize, Run)> = [
                ("complex_pairs", lanes.max(points / 4)),
                ("packed_pairs", lanes),
                ("packed_pairs", lanes / 2),
            ]
            .into_iter()
            .filter(|&(entry, l)| entry == "complex_pairs" || points <= 8 * l)
            .map(|(entry, l)| (entry, l, gpu.prepare(entry, l, points, pairs, &input)))
            .collect();

            // One untimed round, which also checks the round trip. Then rotate the order.
            for (entry, _, run) in &variants {
                gpu.time(run);
                for (i, (got, want)) in gpu.floats(run).iter().zip(&input).enumerate() {
                    assert!(
                        (got - want).abs() < 1e-4,
                        "{entry} {points} at {i}: {got}, not {want}"
                    );
                }
            }

            // A GPU that has rested can run far slower at first. Keep it busy
            // until its clocks have risen.
            let start = Instant::now();
            while start.elapsed() < Duration::from_millis(setting("WARM_MS", 1000) as u64) {
                for (_, _, run) in &variants {
                    gpu.time(run);
                }
            }

            let mut times: HashMap<usize, Vec<f64>> = HashMap::new();
            for round in 0..rounds {
                for i in 0..variants.len() {
                    let v = (round + i) % variants.len();
                    times.entry(v).or_default().push(gpu.time(&variants[v].2));
                }
            }
            times.values_mut().for_each(|t| t.sort_by(f64::total_cmp));
            let baseline = times[&0][rounds / 2];
            for (v, (entry, l, _)) in variants.iter().enumerate() {
                let t = &times[&v];
                let median = t[rounds / 2];
                println!(
                    "{points} {pairs} {entry} {l} {median:.3} {:.3} {:.3} {:.3} {:.3} {:.2}",
                    t[0],
                    t[rounds / 4],
                    t[rounds * 3 / 4],
                    t[rounds - 1],
                    baseline / median
                );
            }
        }
    }
}

fn main() {
    // The benchmark shaders have no check for leftover lanes. The narrowest
    // packed workgroup, `LANES / 2`, must also fit the smallest block.
    let lanes = setting("LANES", 256);
    assert!(
        lanes.is_power_of_two() && lanes >= 16,
        "LANES must be a power of two of at least 16, not {lanes}"
    );
    let gpu = Gpu::open(setting("SUBGROUPS", 0) == 1);
    let only = env::var("ONLY").unwrap_or_default();
    if only != "time" {
        for kind in ["noise", "positive", "tone", "impulse"] {
            errors(&gpu, lanes, kind);
        }
    }
    if only != "error" {
        timings(&gpu, lanes);
    }
}

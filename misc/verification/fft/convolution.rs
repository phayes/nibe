//! Compares Nibe's Fourier convolution with the direct one on the same signal
//! and kernel: GPU time, and error against double-precision sums.
mod gpu;

use gpu::{Gpu, Run, noise, setting};
use std::{env, f64::consts::TAU, time::Duration};

/// Samples in the timed signal.
const SAMPLES: usize = 1 << 21;

/// Buffers for one signal and one kernel.
struct Case<'a> {
    gpu: &'a Gpu,
    length: usize,
    taps: usize,
    samples: wgpu::Buffer,
    weights: wgpu::Buffer,
}

impl<'a> Case<'a> {
    fn new(gpu: &'a Gpu, samples: &[f32], weights: &[f32]) -> Self {
        Self {
            gpu,
            length: samples.len(),
            taps: weights.len(),
            samples: gpu.storage(samples),
            weights: gpu.storage(weights),
        }
    }

    fn direct(&self, lanes: usize, repeats: u32) -> (Run, wgpu::Buffer) {
        let output = self.gpu.storage(&vec![0.0; self.length]);
        let run = self.gpu.prepare(
            "direct",
            lanes,
            &[("TAPS", self.taps as f64)],
            &[(0, &self.samples), (1, &self.weights), (3, &output)],
            self.length.div_ceil(lanes),
            repeats,
        );
        (run, output)
    }

    /// Computes the kernel's spectrum, then prepares the filter.
    fn fourier(&self, lanes: usize, points: usize, repeats: u32) -> (Run, wgpu::Buffer) {
        let constants = [("TAPS", self.taps as f64), ("POINTS", points as f64)];
        let spectrum = self.gpu.storage(&vec![0.0; points]);
        self.gpu.time(&self.gpu.prepare(
            "prepare",
            lanes,
            &constants,
            &[(1, &self.weights), (4, &spectrum)],
            1,
            1,
        ));

        let output = self.gpu.storage(&vec![0.0; self.length]);
        let blocks = self.length.div_ceil(points - self.taps + 1);
        let run = self.gpu.prepare(
            "fourier",
            lanes,
            &constants,
            &[(0, &self.samples), (2, &spectrum), (3, &output)],
            blocks.div_ceil(8 * lanes / points),
            repeats,
        );
        (run, output)
    }
}

/// Prints the largest error of both versions in units of 2^-20 times the
/// largest sample times the sum of the weights' magnitudes.
fn errors(gpu: &Gpu, lanes: usize) {
    println!("points taps samples weights direct fourier (units of 2^-20)");
    let mut points = 8;
    while points <= 8 * lanes {
        let length = 4 * points + 3;
        for taps in [1, 5, points / 4 + 1, points / 2 + 1, points] {
            if taps > points {
                continue;
            }
            for kind in ["noise", "positive", "tone", "impulse"] {
                let mut samples = noise(length, points as u64);
                for (i, v) in samples.iter_mut().enumerate() {
                    match kind {
                        "positive" => *v = 0.5 * *v + 0.5,
                        "tone" => *v = (TAU * 0.123456 * i as f64).cos() as f32,
                        "impulse" => *v = f32::from(i % points == 5),
                        _ => {}
                    }
                }
                for shape in ["noise", "equal", "difference"] {
                    let weights = match shape {
                        "equal" => vec![1.0 / taps as f32; taps],
                        // Removes a constant and passes everything else.
                        "difference" => {
                            let mut w = vec![-1.0 / taps as f32; taps];
                            w[taps / 2] += 1.0;
                            w
                        }
                        _ => noise(taps, 7),
                    };
                    let case = Case::new(gpu, &samples, &weights);
                    let peak = samples.iter().fold(0.0, |m, v| v.abs().max(m));
                    let total: f64 = weights.iter().map(|&w| f64::from(w).abs()).sum();
                    let unit = f64::from(peak) * total * 2f64.powi(-20);
                    if unit == 0.0 {
                        continue;
                    }
                    let largest = |(run, output): (Run, wgpu::Buffer)| {
                        gpu.time(&run);
                        gpu.floats(&output)
                            .iter()
                            .enumerate()
                            .map(|(i, &got)| {
                                let want: f64 = weights
                                    .iter()
                                    .enumerate()
                                    .filter_map(|(j, &w)| {
                                        let s = (i + taps / 2).checked_sub(j)?;
                                        Some(f64::from(w) * f64::from(*samples.get(s)?))
                                    })
                                    .sum();
                                (f64::from(got) - want).abs() / unit
                            })
                            .fold(0.0, f64::max)
                    };
                    println!(
                        "{points} {taps} {kind} {shape} {:.3} {:.3}",
                        largest(case.direct(64, 1)),
                        largest(case.fourier(lanes, points, 1))
                    );
                }
            }
        }
        points *= 2;
    }
}

fn timings(gpu: &Gpu) {
    let rounds = setting("ROUNDS", 15);
    let samples = noise(SAMPLES, 1);
    println!(
        "taps variant lanes points median_ms low_ms quartile1_ms quartile3_ms high_ms speedup"
    );
    let lengths = env::var("TAPS").unwrap_or("9,13,17,21,25,29,33,49,65,129,257,513,1025".into());
    for taps in lengths.split(',').map(|s| s.parse::<usize>().unwrap()) {
        // Let the GPU rest between bursts.
        std::thread::sleep(Duration::from_millis(setting("REST_MS", 0) as u64));

        // Scale the weights so that outputs have about the size of the samples.
        let mut weights = noise(taps, 2);
        let size = weights.iter().map(|w| w * w).sum::<f32>().sqrt();
        weights.iter_mut().for_each(|w| *w /= size);
        let case = Case::new(gpu, &samples, &weights);

        let mut variants = vec![
            ("direct", 64, 0, case.direct(64, 4)),
            ("direct", 256, 0, case.direct(256, 4)),
        ];
        for lanes in [64, 128, 256] {
            for points in [256, 512, 1024, 2048] {
                // Skip sizes that waste more than half of each block.
                if points <= 8 * lanes && 2 * (taps - 1) <= points {
                    variants.push(("fourier", lanes, points, case.fourier(lanes, points, 4)));
                }
            }
        }

        // One untimed round, which also compares the results.
        let mut want = vec![];
        for (name, lanes, points, (run, output)) in &variants {
            gpu.time(run);
            let got = gpu.floats(output);
            if want.is_empty() {
                want = got;
                continue;
            }
            let error = got
                .iter()
                .zip(&want)
                .fold(0.0, |m: f32, (a, b)| m.max((a - b).abs()));
            assert!(error < 1e-4, "{name} {lanes} {points}: off by {error}");
        }

        let runs: Vec<&Run> = variants.iter().map(|v| &v.3.0).collect();
        let times = gpu.compare(&runs, rounds);
        let baseline = times[0][rounds / 2].min(times[1][rounds / 2]);
        for ((name, lanes, points, _), t) in variants.iter().zip(&times) {
            println!(
                "{taps} {name} {lanes} {points} {:.3} {:.3} {:.3} {:.3} {:.3} {:.2}",
                t[rounds / 2],
                t[0],
                t[rounds / 4],
                t[rounds * 3 / 4],
                t[rounds - 1],
                baseline / t[rounds / 2]
            );
        }
    }
}

fn main() {
    // The benchmark shaders have no check for leftover lanes.
    let lanes = setting("LANES", 256);
    assert!(
        lanes.is_power_of_two(),
        "LANES must be a power of two, not {lanes}"
    );
    let gpu = Gpu::open("convolution", setting("SUBGROUPS", 0) == 1);
    let only = env::var("ONLY").unwrap_or_default();
    if only != "time" {
        errors(&gpu, lanes);
    }
    if only != "error" {
        timings(&gpu);
    }
}

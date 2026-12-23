//! Compares Nibe's packed real transform with the complex one on the same
//! real samples: GPU time, and error against a double-precision transform.
mod gpu;

use gpu::{Gpu, Run, noise, setting};
use std::{env, f64::consts::TAU, time::Duration};

/// Real samples per timed dispatch.
const SAMPLES: usize = 1 << 21;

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

/// Prepares a benchmark entry point and returns it with its output buffer.
fn prepare(
    gpu: &Gpu,
    entry: &str,
    lanes: usize,
    points: usize,
    pairs: usize,
    input: &[f32],
) -> (Run, wgpu::Buffer) {
    let mut constants = vec![("POINTS", points as f64)];
    if entry.ends_with("pairs") {
        constants.push(("PAIRS", pairs as f64));
    }
    let (source, output) = (gpu.storage(input), gpu.storage(&vec![0.0; input.len()]));
    let values_per_lane = if entry == "complex_pairs" { 4 } else { 8 };
    let run = gpu.prepare(
        entry,
        lanes,
        &constants,
        &[(0, &source), (1, &output)],
        input.len() / (values_per_lane * lanes),
        // Repeat short passes so that each measurement lasts long enough.
        if pairs == 1 { 16 } else { 1 },
    );
    (run, output)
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
            let (run, output) = prepare(gpu, entry, lanes, points, 0, &input);
            gpu.time(&run);
            let output = gpu.floats(&output);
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
            let variants: Vec<(&str, usize, (Run, wgpu::Buffer))> = [
                ("complex_pairs", lanes.max(points / 4)),
                ("packed_pairs", lanes),
                ("packed_pairs", lanes / 2),
            ]
            .into_iter()
            .filter(|&(entry, l)| entry == "complex_pairs" || points <= 8 * l)
            .map(|(entry, l)| (entry, l, prepare(gpu, entry, l, points, pairs, &input)))
            .collect();

            // One untimed round, which also checks the round trip.
            for (entry, _, (run, output)) in &variants {
                gpu.time(run);
                for (i, (got, want)) in gpu.floats(output).iter().zip(&input).enumerate() {
                    assert!(
                        (got - want).abs() < 1e-4,
                        "{entry} {points} at {i}: {got}, not {want}"
                    );
                }
            }

            let runs: Vec<&Run> = variants.iter().map(|v| &v.2.0).collect();
            let times = gpu.compare(&runs, rounds);
            let baseline = times[0][rounds / 2];
            for ((entry, l, _), t) in variants.iter().zip(&times) {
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
    let gpu = Gpu::open("bench", setting("SUBGROUPS", 0) == 1);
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

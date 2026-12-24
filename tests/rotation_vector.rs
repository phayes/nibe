//! Tests `quat_to_rotation_vector` and `quat_rotation_vector_between` when a
//! shader calls them in a loop.
//!
//! With fast math, Metal compiled an earlier version of the first function,
//! which the second one calls, into code that gave wrong lengths for small
//! turns, but only in a loop. Comparing the result inside the shader hides the
//! error, so these tests compare it on the host.

mod common;

use common::{dispatch, link_fixture, open_device, read_words};
use wgpu::{BufferUsages, util::DeviceExt};

/// Three angles in radians for each run. The function uses a series up to about
/// 0.49 radians and `atan` above that.
const ANGLES: [[f64; 3]; 6] = [
    [0.4373378917478839, 0.1993373049823241, 0.0199993333733307],
    [0.48, 0.3, 0.1],
    [0.01, 0.35, 0.2],
    [0.0001, 0.00002, 0.000003],
    [0.25, 1.5, 0.4],
    [3.0, 0.1, 2.0],
];

/// The quaternion, as `xyzw`, of a turn about (2, -1, 2) / 3.
fn turn(angle: f64) -> [f64; 4] {
    let (sine, cosine) = (angle / 2.0).sin_cos();
    [2.0 * sine / 3.0, -sine / 3.0, 2.0 * sine / 3.0, cosine]
}

/// The quaternion that rotates by `b` first, then by `a`.
fn product(a: [f64; 4], b: [f64; 4]) -> [f64; 4] {
    [
        a[3] * b[0] + a[0] * b[3] + a[1] * b[2] - a[2] * b[1],
        a[3] * b[1] - a[0] * b[2] + a[1] * b[3] + a[2] * b[0],
        a[3] * b[2] + a[0] * b[1] - a[1] * b[0] + a[2] * b[3],
        a[3] * b[3] - a[0] * b[0] - a[1] * b[1] - a[2] * b[2],
    ]
}

/// Runs `entry` once for each row of [`ANGLES`], with the quaternions that
/// `inputs` returns bound at `binding`, and checks the largest angle it reports.
/// Below 0.49 radians the angle may be off by `1e-6 * expected + rounding`.
fn check_largest_angle(
    entry: &str,
    binding: u32,
    rounding: f64,
    inputs: impl Fn([f64; 3]) -> Vec<[f64; 4]>,
) {
    pollster::block_on(async {
        let (device, queue, _) = open_device().await;
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(link_fixture("rotation_vector_loop", false).into()),
        });

        for angles in ANGLES {
            let quaternions: Vec<u8> = inputs(angles)
                .into_iter()
                .flatten()
                .flat_map(|component| (component as f32).to_le_bytes())
                .collect();
            let quaternions = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: None,
                contents: &quaternions,
                usage: BufferUsages::STORAGE,
            });
            let largest = device.create_buffer(&wgpu::BufferDescriptor {
                label: None,
                size: 4,
                usage: BufferUsages::STORAGE | BufferUsages::COPY_SRC,
                mapped_at_creation: false,
            });

            dispatch(
                &device,
                &queue,
                &shader,
                entry,
                &[
                    (binding, quaternions.as_entire_binding()),
                    (1, largest.as_entire_binding()),
                ],
                [1, 1],
            );
            let got = f64::from(f32::from_bits(read_words(&device, &queue, &largest)[0]));

            // The series is accurate to a few ULP. Above it, WGSL's bound for
            // `atan` allows 5e-4 radians.
            let expected = angles.into_iter().fold(0.0, f64::max);
            let tolerance = if expected < 0.49 {
                1e-6 * expected + rounding
            } else {
                5e-4
            };
            assert!(
                (got - expected).abs() <= tolerance,
                "{entry}, angles {angles:?}: got {got}, expected {expected}"
            );
        }
    });
}

#[test]
fn small_turns_in_a_loop_keep_their_angle() {
    check_largest_angle("main", 0, 0.0, |angles| angles.map(turn).to_vec());
}

#[test]
fn small_differences_in_a_loop_keep_their_angle() {
    // Rounding the two orientations to `f32` can change the angle between them
    // by about 2.5e-7 radians.
    let start = [0.1, -0.1, 0.7, 0.7];
    check_largest_angle("between", 2, 2.5e-7, |angles| {
        let mut orientations = vec![start];
        orientations.extend(angles.map(|angle| product(turn(angle), start)));
        orientations
    });
}

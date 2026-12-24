//! Tests `quat_to_rotation_vector` when a shader calls it in a loop.
//!
//! With fast math, Metal compiled an earlier version of the function into code
//! that gave wrong lengths for small turns, but only in a loop. Comparing the
//! result inside the shader hides the error, so these tests compare it on the
//! host.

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

#[test]
fn small_turns_in_a_loop_keep_their_angle() {
    pollster::block_on(async {
        let (device, queue, _) = open_device().await;
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(link_fixture("rotation_vector_loop", false).into()),
        });

        for angles in ANGLES {
            // Turn about (2, -1, 2) / 3.
            let turns: Vec<u8> = angles
                .iter()
                .flat_map(|angle| {
                    let (sine, cosine) = (angle / 2.0).sin_cos();
                    [2.0 * sine / 3.0, -sine / 3.0, 2.0 * sine / 3.0, cosine]
                })
                .flat_map(|component| (component as f32).to_le_bytes())
                .collect();
            let turns = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
                label: None,
                contents: &turns,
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
                "main",
                &[
                    (0, turns.as_entire_binding()),
                    (1, largest.as_entire_binding()),
                ],
                [1, 1],
            );
            let got = f64::from(f32::from_bits(read_words(&device, &queue, &largest)[0]));

            // The series is accurate to a few ULP. Above it, WGSL's bound for
            // `atan` allows 5e-4 radians.
            let expected = angles.into_iter().fold(0.0, f64::max);
            let tolerance = if expected < 0.49 {
                1e-6 * expected
            } else {
                5e-4
            };
            assert!(
                (got - expected).abs() <= tolerance,
                "angles {angles:?}: got {got}, expected {expected}"
            );
        }
    });
}

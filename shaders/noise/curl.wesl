// Generated from src/shaders/noise/curl.wesl.j2. Do not edit.
//! Use curl noise to move particles through a smooth, pseudo-random flow
//! in 2D or 3D. Sample the velocity at each particle's position to make it
//! swirl like smoke or dust.
//!
//! Using noise directly as velocity can make particles gather in clumps or
//! leave gaps. Curl noise has zero divergence, which means as much flows
//! into any region as flows out. The flow preserves the area of a patch
//! in 2D or the volume of a cloud in 3D.
//!
//! Choose how many cells the flow spans before it repeats along each axis.
//! The copies join seamlessly, so you can scroll through the flow indefinitely
//! by wrapping the sampling position back into the same tile.
//!
//! ```wesl
//! import nibe_gpu::noise::curl::curl_noise_periodic_3d;
//!
//! // Each cell spans 2 metres, so 16 cells give a 32-metre repeat distance.
//! const eddy_metres = 2.0;
//! const cells = vec3i(16);
//!
//! // Returns a velocity in metres per second. `speed` sets the approximate
//! // speed of the flow. Individual particles can move faster or slower.
//! fn turbulence(position_metres: vec3f, speed: f32, seed: u32) -> vec3f {
//!     return speed * curl_noise_periodic_3d(position_metres / eddy_metres, cells, seed);
//! }
//! ```
//!
//! ### Scaling the position
//!
//! To change the size of the swirls, scale every coordinate by the same
//! factor, as in the example. This keeps the divergence zero.
//!
//! If you scale each coordinate by a different factor, divide each velocity
//! component by the same factor you used for its coordinate. For example,
//! doubling the x coordinate halves the width of the swirls. Halve the x
//! velocity as well to keep the divergence zero. These adjustments change
//! the typical speeds given below.

// Taking the curl of gradient noise makes the mixed second derivatives
// cancel in the divergence. The noise functions give the derivatives
// directly, so there is no need to sample neighbouring points.

import nibe_gpu::hash::integer::pcg3d;
import nibe_gpu::noise::gradient::{
    gradient_noise_periodic_grad_2d,
    gradient_noise_periodic_grad_3d
};

/// Returns the 2D velocity at `position`. Use `seed` to choose a flow
/// pattern. Swirls are about one cell across.
///
/// The flow follows lines of constant value in
/// [`gradient_noise_periodic_2d`](nibe_gpu::noise::gradient::gradient_noise_periodic_2d)
/// with the same arguments. With y pointing up, higher values lie to your
/// left as you move with the flow.
///
/// Speed never exceeds 2.1. The root mean square speed (the square root
/// of the average squared speed) is typically about 0.9. It varies more
/// from seed to seed when the tile is only a few cells across.
///
/// Measure `position` in cells. Each component must be strictly between
/// the minimum and maximum `i32` values. Each component of `period` must
/// be at least 1 and gives the number of cells before the flow repeats
/// along that axis.
///
/// The velocity and its first derivatives are continuous, including where
/// tiles meet. The flow has zero divergence.
///
/// Wrap `position` by whole periods to keep it near the origin. Farther
/// away, `f32` values are spaced farther apart and fine detail disappears.
/// At 2^16, the step to the next larger value is already 2^-7 of a cell.
///
/// @family curl_noise_periodic
/// @variant dim=2d
@must_use public fn curl_noise_periodic_2d(position: vec2f, period: vec2i, seed: u32) -> vec2f {
    let stream = gradient_noise_periodic_grad_2d(position, period, seed);
    return vec2f(stream.z, -stream.y);
}

/// Returns the 3D velocity at `position`. Use `seed` to choose a flow
/// pattern. Swirls are about one cell across.
///
/// Speeds rarely exceed 3. The root mean square speed (the square root
/// of the average squared speed) is typically about 1.2. It varies more
/// from seed to seed when the tile is only a few cells across.
///
/// One sample costs about as much as three samples of 3D gradient noise.
///
/// Measure `position` in cells. Each component must be strictly between
/// the minimum and maximum `i32` values. Each component of `period` must
/// be at least 1 and gives the number of cells before the flow repeats
/// along that axis.
///
/// The velocity and its first derivatives are continuous, including where
/// tiles meet. The flow has zero divergence.
///
/// Wrap `position` by whole periods to keep it near the origin. Farther
/// away, `f32` values are spaced farther apart and fine detail disappears.
/// At 2^16, the step to the next larger value is already 2^-7 of a cell.
///
/// @family curl_noise_periodic
/// @variant dim=3d
@must_use public fn curl_noise_periodic_3d(position: vec3f, period: vec3i, seed: u32) -> vec3f {
    // Each component of the vector potential is a noise field. Hash the
    // seed to avoid systematically reusing a field for neighbouring seeds.
    // Each sample stores the value in `x` and its derivatives in `yzw`.
    let seeds = pcg3d(vec3u(seed, 0u, 0xc0291ed5u));
    let x = gradient_noise_periodic_grad_3d(position, period, seeds.x);
    let y = gradient_noise_periodic_grad_3d(position, period, seeds.y);
    let z = gradient_noise_periodic_grad_3d(position, period, seeds.z);

    return vec3f(z.z - y.w, x.w - z.y, y.y - x.z);
}

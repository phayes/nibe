// Generated from src/shaders/noise/value.wesl.j2. Do not edit.
//! Value noise in 1D, 2D and 3D, with analytic gradients.
//!
//! [Value noise](https://en.wikipedia.org/wiki/Value_noise) gives smoothly varying [pseudo-random](https://en.wikipedia.org/wiki/Pseudorandom_number_generator) values: every integer
//! lattice point gets a pseudo-random value from `seed`, from `-1` to just
//! below `1`, and the noise blends smoothly between them. It's cheaper than
//! [gradient noise](https://en.wikipedia.org/wiki/Gradient_noise) from `nibe_gpu::noise::gradient`, but its features line up
//! more visibly with the lattice. Features are about one cell across, so scale
//! the position to choose their size.
//!
//! - [`value_noise`] takes an `f32` position. It's convenient near the
//!   origin, but loses detail as the position grows.
//! - [`value_noise_split`] takes a split coordinate from
//!   `nibe_gpu::noise::split`, and keeps full detail at any distance from the
//!   origin. It's available in 2D and 3D only.
//! - The `_periodic` versions repeat every whole number of cells you choose
//!   along each axis, for textures that tile seamlessly.
//! - The `_grad` versions also return the [gradient](https://en.wikipedia.org/wiki/Gradient),
//!   or in 1D the derivative.
//! - [`value_noise_second_derivative`] and
//!   [`value_noise_periodic_second_derivative`] give the second derivative
//!   in 1D, which tells you how quickly the slope changes.
//!
//! ```wesl
//! import nibe_gpu::noise::value::value_noise_grad_3d;
//!
//! // Returns a density from 0 to 1 at `position`, varying over about 8 units,
//! // and the direction in which it increases fastest.
//! fn density(position: vec3f, seed: u32) -> vec4f {
//!     let sample = value_noise_grad_3d(position / 8.0, seed);
//!     return vec4f(0.5 + 0.5 * sample.x, 0.5 * sample.yzw / 8.0);
//! }
//! ```
//!
//! The same position and seed give the same result on every device, up to
//! `f32` rounding. Different seeds give unrelated noise.

// Provenance: original Nibe code. The blend and its derivatives follow Inigo
// Quilez's analytic-derivative formulation of value noise.
//
// Lattice values: `hash_to_signed_unit(hash_cell(cell, seed).x)`, blended with
// the quintic fade. Every blend weight is from 0 to 1 and they sum to 1, so the
// result lies between the smallest and largest corner value. In 1D, with no
// scalar `hash_cell`, the lattice hash is `pcg2d((cell, seed)).x`, so 1D noise
// is unrelated to any row of the 2D noise.

import nibe_gpu::hash::float::hash_to_signed_unit_f32;
import nibe_gpu::hash::vector::{hash_cell_2d, hash_cell_3d, pcg2d};
import nibe_gpu::math::smoothing::{
    fade_quintic_derivative_f32,
    fade_quintic_derivative_vec2f,
    fade_quintic_derivative_vec3f,
    fade_quintic_f32,
    fade_quintic_second_derivative_f32,
    fade_quintic_vec2f,
    fade_quintic_vec3f
};
import nibe_gpu::math::integer::division::{rem_euclid_i32, rem_euclid_vec2i, rem_euclid_vec3i};
import nibe_gpu::noise::split::{Split_2d, Split_3d, split_from_2d, split_from_3d};

fn lattice_value_f32(cell: i32, seed: u32) -> f32 {
    return hash_to_signed_unit_f32(pcg2d(vec2u(bitcast<u32>(cell), seed)).x);
}

fn lattice_value_vec2f(cell: vec2i, seed: u32) -> f32 {
    return hash_to_signed_unit_f32(hash_cell_2d(cell, seed).x);
}

fn lattice_value_vec3f(cell: vec3i, seed: u32) -> f32 {
    return hash_to_signed_unit_f32(hash_cell_3d(cell, seed).x);
}

// The blend coefficients of a 2D cell whose near corner is lattice point `near`
// and whose far corner is `far`, so that the noise is
// `k.x + k.y u.x + k.z u.y + k.w u.x u.y`. `far` is `near + 1`, or for periodic
// noise that wrapped to the period.
fn coefficients_vec2f(near: vec2i, far: vec2i, seed: u32) -> vec4f {
    let a = lattice_value_vec2f(near, seed);
    let b = lattice_value_vec2f(vec2i(far.x, near.y), seed);
    let c = lattice_value_vec2f(vec2i(near.x, far.y), seed);
    let d = lattice_value_vec2f(far, seed);
    return vec4f(a, b - a, c - a, a - b - c + d);
}

// The blend coefficients of a 3D cell whose near corner is lattice point `near`
// and whose far corner is `far`, so that the noise is
// `k.x + k.y u.x + k.z u.y + k.w u.z + j.x u.x u.y + j.y u.y u.z + j.z u.z u.x
// + j.w u.x u.y u.z`. Returned as columns `k` and `j`.
fn coefficients_vec3f(near: vec3i, far: vec3i, seed: u32) -> mat2x4f {
    // Corners a to h: (0,0,0), (1,0,0), (0,1,0), (1,1,0), then the same at z + 1.
    let n = near;
    let a = lattice_value_vec3f(n, seed);
    let b = lattice_value_vec3f(vec3i(far.x, n.y, n.z), seed);
    let c = lattice_value_vec3f(vec3i(n.x, far.y, n.z), seed);
    let d = lattice_value_vec3f(vec3i(far.x, far.y, n.z), seed);
    let e = lattice_value_vec3f(vec3i(n.x, n.y, far.z), seed);
    let f = lattice_value_vec3f(vec3i(far.x, n.y, far.z), seed);
    let g = lattice_value_vec3f(vec3i(n.x, far.y, far.z), seed);
    let h = lattice_value_vec3f(far, seed);
    return mat2x4f(
            vec4f(a, b - a, c - a, e - a),
            vec4f(a - b - c + d, a - c - e + g, a - b - e + f, -a + b + c - d + e - f - g + h),
        );
}

// 2D value noise at fraction `f` of a cell with blend coefficients `k`.
fn blend_vec2f(k: vec4f, f: vec2f) -> f32 {
    let u = fade_quintic_vec2f(f);
    return k.x + k.y * u.x + k.z * u.y + k.w * u.x * u.y;
}

// The same, with its gradient: `(value, d/dx, d/dy)`.
fn blend_grad_vec2f(k: vec4f, f: vec2f) -> vec3f {
    let u = fade_quintic_vec2f(f);
    let du = fade_quintic_derivative_vec2f(f);
    let value = k.x + k.y * u.x + k.z * u.y + k.w * u.x * u.y;
    return vec3f(value, du * (k.yz + k.w * u.yx));
}

// 3D value noise at fraction `f` of a cell with blend coefficients `c`.
fn blend_vec3f(c: mat2x4f, f: vec3f) -> f32 {
    let k = c[0];
    let j = c[1];
    let u = fade_quintic_vec3f(f);
    return k.x + k.y * u.x + k.z * u.y + k.w * u.z + j.x * u.x * u.y + j.y * u.y * u.z
        + j.z * u.z * u.x + j.w * u.x * u.y * u.z;
}

// The same, with its gradient: `(value, d/dx, d/dy, d/dz)`.
fn blend_grad_vec3f(c: mat2x4f, f: vec3f) -> vec4f {
    let k = c[0];
    let j = c[1];
    let u = fade_quintic_vec3f(f);
    let du = fade_quintic_derivative_vec3f(f);
    let value =
        k.x + k.y * u.x + k.z * u.y + k.w * u.z + j.x * u.x * u.y + j.y * u.y * u.z
        + j.z * u.z * u.x + j.w * u.x * u.y * u.z;
    let gradient = du * vec3f(
            k.y + j.x * u.y + j.z * u.z + j.w * u.y * u.z,
            k.z + j.y * u.z + j.x * u.x + j.w * u.z * u.x,
            k.w + j.z * u.x + j.y * u.y + j.w * u.x * u.y,
        );
    return vec4f(value, gradient);
}

// The cell holding `position` and the blend coefficients there, so that the
// noise is `k.x + k.y u` with `u` the fade of `k.z`, the fraction. The fraction
// is from 0 to 1: it can round to exactly 1 just below a lattice point, which
// still gives that lattice point's value and a zero derivative.
fn coefficients_f32(position: f32, seed: u32) -> vec3f {
    let whole = floor(position);
    let cell = i32(whole);
    let a = lattice_value_f32(cell, seed);
    let b = lattice_value_f32(cell + 1i, seed);
    return vec3f(a, b - a, position - whole);
}

// The same, for noise that repeats every `period` cells, which must be at
// least 1: the cell is taken modulo `period`, and its far end one cell on wraps
// back to 0 at the period, so `cell + 1` is never formed.
fn coefficients_periodic_f32(position: f32, period: i32, seed: u32) -> vec3f {
    let whole = floor(position);
    let near = rem_euclid_i32(i32(whole), period);
    let far = select(near + 1i, 0i, near + 1i == period);
    let a = lattice_value_f32(near, seed);
    let b = lattice_value_f32(far, seed);
    return vec3f(a, b - a, position - whole);
}

/// Returns 1D value noise at `position` for `seed`.
///
/// The result is from `-1` to below `1`, up to rounding, and equals the lattice
/// value at each lattice point. It has continuous first and second derivatives.
///
/// Requires `position` above the `i32` minimum and below the `i32`
/// maximum. Detail fades far from the origin, as `f32` spacing grows: at 2^16
/// the position is already rounded to 2^-7 of a cell.
///
/// @family value_noise
/// @variant dim=1d
@must_use public fn value_noise_1d(position: f32, seed: u32) -> f32 {
    let k = coefficients_f32(position, seed);
    return k.x + k.y * fade_quintic_f32(k.z);
}

/// Returns 1D value noise at `position` for `seed`, with its derivative:
/// `(value, d/dx)`.
///
/// The value is the same as [`value_noise`] gives, up to rounding. The
/// derivative is the rate of change per cell, and is zero at lattice points.
/// For noise sampled at `position * k`, multiply the derivative by `k`.
///
/// Requires `position` above the `i32` minimum and below the `i32`
/// maximum. Detail fades far from the origin, as `f32` spacing grows: at 2^16
/// the position is already rounded to 2^-7 of a cell.
///
/// @family value_noise_grad
/// @variant dim=1d
@must_use public fn value_noise_grad_1d(position: f32, seed: u32) -> vec2f {
    let k = coefficients_f32(position, seed);
    return vec2f(k.x + k.y * fade_quintic_f32(k.z), k.y * fade_quintic_derivative_f32(k.z));
}

/// Returns the second derivative of [`value_noise_1d`] with respect to
/// `position` for the given `seed`.
///
/// The second derivative measures how quickly the slope changes. Its units
/// are noise units per cell squared, and its magnitude is below `11.55`.
/// If you sample at `position * k`, multiply the result by `k * k` to get
/// the second derivative with respect to `position`.
///
/// The second derivative is continuous everywhere and zero at every integer
/// position (a lattice point). Its slope generally jumps at these points,
/// so the third derivative generally does not exist there.
///
/// Requires `position` above the `i32` minimum and below the `i32`
/// maximum. Detail fades far from the origin, as `f32` spacing grows: at 2^16
/// the position is already rounded to 2^-7 of a cell.
@must_use public fn value_noise_second_derivative(position: f32, seed: u32) -> f32 {
    let k = coefficients_f32(position, seed);
    return k.y * fade_quintic_second_derivative_f32(k.z);
}

/// Returns 2D value noise at split coordinate `p` for `seed`.
///
/// The result is from `-1` to below `1`, up to rounding, and equals the lattice
/// value at each lattice point. It has continuous first and second derivatives.
///
/// Requires every `p.cell` component below the `i32` maximum, so the cell's
/// far corner can be addressed.
///
/// @family value_noise_split
/// @variant dim=2d
@must_use public fn value_noise_split_2d(p: Split_2d, seed: u32) -> f32 {
    return blend_vec2f(coefficients_vec2f(p.cell, p.cell + 1i, seed), p.fraction);
}

/// Returns 2D value noise at split coordinate `p` for `seed`, with its
/// gradient: `(value, d/dx, d/dy)`.
///
/// The value is the same as [`value_noise_split`] gives, up to rounding. The
/// gradient is the rate of change per cell, along each axis, and is zero at
/// lattice points.
///
/// Requires every `p.cell` component below the `i32` maximum, so the cell's
/// far corner can be addressed.
///
/// @family value_noise_split_grad
/// @variant dim=2d
@must_use public fn value_noise_split_grad_2d(p: Split_2d, seed: u32) -> vec3f {
    return blend_grad_vec2f(coefficients_vec2f(p.cell, p.cell + 1i, seed), p.fraction);
}

/// Returns 2D value noise at `position` for `seed`.
///
/// The same as [`value_noise_split`] at
/// [`split_from(position)`](nibe_gpu::noise::split::split_from).
///
/// Requires `position` with every component above the `i32` minimum and
/// below the `i32` maximum. Detail fades far from the origin, as `f32` spacing
/// grows: at 2^16 the position is already rounded to 2^-7 of a cell. Use the
/// split version there.
///
/// @family value_noise
/// @variant dim=2d
@must_use public fn value_noise_2d(position: vec2f, seed: u32) -> f32 {
    return value_noise_split_2d(split_from_2d(position), seed);
}

/// Returns 2D value noise at `position` for `seed`, with its gradient:
/// `(value, d/dx, d/dy)`.
///
/// The same as [`value_noise_split_grad`] at
/// [`split_from(position)`](nibe_gpu::noise::split::split_from).
///
/// Requires `position` with every component above the `i32` minimum and
/// below the `i32` maximum. Detail fades far from the origin, as `f32` spacing
/// grows: at 2^16 the position is already rounded to 2^-7 of a cell. Use the
/// split version there.
///
/// @family value_noise_grad
/// @variant dim=2d
@must_use public fn value_noise_grad_2d(position: vec2f, seed: u32) -> vec3f {
    return value_noise_split_grad_2d(split_from_2d(position), seed);
}

/// Returns 3D value noise at split coordinate `p` for `seed`.
///
/// The result is from `-1` to below `1`, up to rounding, and equals the lattice
/// value at each lattice point. It has continuous first and second derivatives.
///
/// Requires every `p.cell` component below the `i32` maximum, so the cell's
/// far corners can be addressed.
///
/// @family value_noise_split
/// @variant dim=3d
@must_use public fn value_noise_split_3d(p: Split_3d, seed: u32) -> f32 {
    return blend_vec3f(coefficients_vec3f(p.cell, p.cell + 1i, seed), p.fraction);
}

/// Returns 3D value noise at split coordinate `p` for `seed`, with its
/// gradient: `(value, d/dx, d/dy, d/dz)`.
///
/// The value is the same as [`value_noise_split`] gives, up to rounding. The
/// gradient is the rate of change per cell, along each axis, and is zero at
/// lattice points.
///
/// Requires every `p.cell` component below the `i32` maximum, so the cell's
/// far corners can be addressed.
///
/// @family value_noise_split_grad
/// @variant dim=3d
@must_use public fn value_noise_split_grad_3d(p: Split_3d, seed: u32) -> vec4f {
    return blend_grad_vec3f(coefficients_vec3f(p.cell, p.cell + 1i, seed), p.fraction);
}

/// Returns 3D value noise at `position` for `seed`.
///
/// The same as [`value_noise_split`] at
/// [`split_from(position)`](nibe_gpu::noise::split::split_from).
///
/// Requires `position` with every component above the `i32` minimum and
/// below the `i32` maximum. Detail fades far from the origin, as `f32` spacing
/// grows: at 2^16 the position is already rounded to 2^-7 of a cell. Use the
/// split version there.
///
/// @family value_noise
/// @variant dim=3d
@must_use public fn value_noise_3d(position: vec3f, seed: u32) -> f32 {
    return value_noise_split_3d(split_from_3d(position), seed);
}

/// Returns 3D value noise at `position` for `seed`, with its gradient:
/// `(value, d/dx, d/dy, d/dz)`.
///
/// The same as [`value_noise_split_grad`] at
/// [`split_from(position)`](nibe_gpu::noise::split::split_from).
///
/// Requires `position` with every component above the `i32` minimum and
/// below the `i32` maximum. Detail fades far from the origin, as `f32` spacing
/// grows: at 2^16 the position is already rounded to 2^-7 of a cell. Use the
/// split version there.
///
/// @family value_noise_grad
/// @variant dim=3d
@must_use public fn value_noise_grad_3d(position: vec3f, seed: u32) -> vec4f {
    return value_noise_split_grad_3d(split_from_3d(position), seed);
}

/// Returns 1D value noise at `position` for `seed`, repeating every `period`
/// units.
///
/// The noise takes the same value and derivative at `position` and at
/// `position` moved by any whole number of periods, so it tiles seamlessly, and
/// its derivative stays continuous across the seam. Within one period it's the
/// same kind of noise as [`value_noise`], and equal to it from `0` to
/// `period - 1`. With a period of `1` the noise is constant.
///
/// The result is from `-1` to below `1`, up to rounding, and equals the lattice
/// value at each lattice point. It has continuous first and second derivatives.
///
/// Requires `period` to be at least `1`.
///
/// Requires `position` above the `i32` minimum and below the `i32`
/// maximum. Detail fades far from the origin, as `f32` spacing grows: at 2^16
/// the position is already rounded to 2^-7 of a cell.
///
/// @family value_noise_periodic
/// @variant dim=1d
@must_use public fn value_noise_periodic_1d(position: f32, period: i32, seed: u32) -> f32 {
    let k = coefficients_periodic_f32(position, period, seed);
    return k.x + k.y * fade_quintic_f32(k.z);
}

/// Returns 1D value noise at `position` for `seed`, repeating every `period`
/// units, with its derivative: `(value, d/dx)`.
///
/// The value is the same as [`value_noise_periodic`] gives, up to rounding. The
/// derivative is the rate of change per cell, and is zero at lattice points.
/// For noise sampled at `position * k`, multiply the derivative by `k`.
///
/// Requires `period` to be at least `1`.
///
/// Requires `position` above the `i32` minimum and below the `i32`
/// maximum. Detail fades far from the origin, as `f32` spacing grows: at 2^16
/// the position is already rounded to 2^-7 of a cell.
///
/// @family value_noise_periodic_grad
/// @variant dim=1d
@must_use public fn value_noise_periodic_grad_1d(position: f32, period: i32, seed: u32) -> vec2f {
    let k = coefficients_periodic_f32(position, period, seed);
    return vec2f(k.x + k.y * fade_quintic_f32(k.z), k.y * fade_quintic_derivative_f32(k.z));
}

/// Returns the second derivative of [`value_noise_periodic_1d`] with
/// respect to `position` for the given `seed`.
///
/// Like the noise, the second derivative repeats every `period` cells.
/// It stays continuous where the pattern repeats. A period of `1` makes
/// the noise constant, so the second derivative is zero everywhere.
///
/// The second derivative measures how quickly the slope changes. Its units
/// are noise units per cell squared, and its magnitude is below `11.55`.
/// If you sample at `position * k`, multiply the result by `k * k` to get
/// the second derivative with respect to `position`.
///
/// The second derivative is continuous everywhere and zero at every integer
/// position (a lattice point). Its slope generally jumps at these points,
/// so the third derivative generally does not exist there.
///
/// `period` must be at least `1`.
///
/// Requires `position` above the `i32` minimum and below the `i32`
/// maximum. Detail fades far from the origin, as `f32` spacing grows: at 2^16
/// the position is already rounded to 2^-7 of a cell.
@must_use
public fn value_noise_periodic_second_derivative(position: f32, period: i32, seed: u32) -> f32 {
    let k = coefficients_periodic_f32(position, period, seed);
    return k.y * fade_quintic_second_derivative_f32(k.z);
}

// The blend coefficients of the cell holding `cell` in 2D noise
// that repeats every `period` cells: the near corner is taken modulo `period`,
// and the far corner one cell on wraps back to 0 at the period, so `cell + 1`
// is never formed.
fn coefficients_periodic_vec2f(cell: vec2i, period: vec2i, seed: u32) -> vec4f {
    let near = rem_euclid_vec2i(cell, period);
    let far = select(near + 1i, vec2i(0i), near + 1i == period);
    return coefficients_vec2f(near, far, seed);
}

/// Returns 2D value noise at split coordinate `p` for `seed`,
/// repeating every `period` cells.
///
/// The result is from `-1` to below `1`, up to rounding, and equals the lattice
/// value at each lattice point. It has continuous first and second derivatives.
///
/// The noise repeats every `period` cells along each axis: it takes the same
/// value and gradient at `p` and at `p` moved by any whole number of periods,
/// so it tiles seamlessly, and its gradient stays continuous across the seam.
/// Within one period it's the same kind of noise as [`value_noise_split`], and
/// equal to it where the whole cell, far corner included, lies from `0` to
/// `period - 1`. Along an axis with a period of `1` the noise is constant.
///
/// Requires every `period` component to be at least `1`. Every `i32` cell is
/// accepted.
///
/// @family value_noise_periodic_split
/// @variant dim=2d
@must_use public fn value_noise_periodic_split_2d(p: Split_2d, period: vec2i, seed: u32) -> f32 {
    return blend_vec2f(coefficients_periodic_vec2f(p.cell, period, seed), p.fraction);
}

/// Returns 2D value noise at split coordinate `p` for `seed`,
/// repeating every `period` cells, with its gradient: `(value, d/dx, d/dy)`.
///
/// The value is the same as [`value_noise_periodic_split`] gives, up to
/// rounding. The gradient is the rate of change per cell, along each axis, and
/// is zero at lattice points.
///
/// The noise repeats every `period` cells along each axis: it takes the same
/// value and gradient at `p` and at `p` moved by any whole number of periods,
/// so it tiles seamlessly, and its gradient stays continuous across the seam.
/// Within one period it's the same kind of noise as [`value_noise_split`], and
/// equal to it where the whole cell, far corner included, lies from `0` to
/// `period - 1`. Along an axis with a period of `1` the noise is constant.
///
/// Requires every `period` component to be at least `1`. Every `i32` cell is
/// accepted.
///
/// @family value_noise_periodic_split_grad
/// @variant dim=2d
@must_use
public fn value_noise_periodic_split_grad_2d(p: Split_2d, period: vec2i, seed: u32) -> vec3f {
    return blend_grad_vec2f(coefficients_periodic_vec2f(p.cell, period, seed), p.fraction);
}

/// Returns 2D value noise at `position` for `seed`, repeating every
/// `period` units along each axis.
///
/// The same as [`value_noise_periodic_split`] at
/// [`split_from(position)`](nibe_gpu::noise::split::split_from).
/// Requires every `period` component to be at least `1`.
///
/// Requires `position` with every component above the `i32` minimum and
/// below the `i32` maximum. Detail fades far from the origin, as `f32` spacing
/// grows: at 2^16 the position is already rounded to 2^-7 of a cell. Use the
/// split version there.
///
/// @family value_noise_periodic
/// @variant dim=2d
@must_use public fn value_noise_periodic_2d(position: vec2f, period: vec2i, seed: u32) -> f32 {
    return value_noise_periodic_split_2d(split_from_2d(position), period, seed);
}

/// Returns 2D value noise at `position` for `seed`, repeating every
/// `period` units along each axis, with its gradient: `(value, d/dx, d/dy)`.
///
/// The same as [`value_noise_periodic_split_grad`] at
/// [`split_from(position)`](nibe_gpu::noise::split::split_from).
/// Requires every `period` component to be at least `1`.
///
/// Requires `position` with every component above the `i32` minimum and
/// below the `i32` maximum. Detail fades far from the origin, as `f32` spacing
/// grows: at 2^16 the position is already rounded to 2^-7 of a cell. Use the
/// split version there.
///
/// @family value_noise_periodic_grad
/// @variant dim=2d
@must_use
public fn value_noise_periodic_grad_2d(position: vec2f, period: vec2i, seed: u32) -> vec3f {
    return value_noise_periodic_split_grad_2d(split_from_2d(position), period, seed);
}

// The blend coefficients of the cell holding `cell` in 3D noise
// that repeats every `period` cells: the near corner is taken modulo `period`,
// and the far corner one cell on wraps back to 0 at the period, so `cell + 1`
// is never formed.
fn coefficients_periodic_vec3f(cell: vec3i, period: vec3i, seed: u32) -> mat2x4f {
    let near = rem_euclid_vec3i(cell, period);
    let far = select(near + 1i, vec3i(0i), near + 1i == period);
    return coefficients_vec3f(near, far, seed);
}

/// Returns 3D value noise at split coordinate `p` for `seed`,
/// repeating every `period` cells.
///
/// The result is from `-1` to below `1`, up to rounding, and equals the lattice
/// value at each lattice point. It has continuous first and second derivatives.
///
/// The noise repeats every `period` cells along each axis: it takes the same
/// value and gradient at `p` and at `p` moved by any whole number of periods,
/// so it tiles seamlessly, and its gradient stays continuous across the seam.
/// Within one period it's the same kind of noise as [`value_noise_split`], and
/// equal to it where the whole cell, far corner included, lies from `0` to
/// `period - 1`. Along an axis with a period of `1` the noise is constant.
///
/// Requires every `period` component to be at least `1`. Every `i32` cell is
/// accepted.
///
/// @family value_noise_periodic_split
/// @variant dim=3d
@must_use public fn value_noise_periodic_split_3d(p: Split_3d, period: vec3i, seed: u32) -> f32 {
    return blend_vec3f(coefficients_periodic_vec3f(p.cell, period, seed), p.fraction);
}

/// Returns 3D value noise at split coordinate `p` for `seed`,
/// repeating every `period` cells, with its gradient: `(value, d/dx, d/dy, d/dz)`.
///
/// The value is the same as [`value_noise_periodic_split`] gives, up to
/// rounding. The gradient is the rate of change per cell, along each axis, and
/// is zero at lattice points.
///
/// The noise repeats every `period` cells along each axis: it takes the same
/// value and gradient at `p` and at `p` moved by any whole number of periods,
/// so it tiles seamlessly, and its gradient stays continuous across the seam.
/// Within one period it's the same kind of noise as [`value_noise_split`], and
/// equal to it where the whole cell, far corner included, lies from `0` to
/// `period - 1`. Along an axis with a period of `1` the noise is constant.
///
/// Requires every `period` component to be at least `1`. Every `i32` cell is
/// accepted.
///
/// @family value_noise_periodic_split_grad
/// @variant dim=3d
@must_use
public fn value_noise_periodic_split_grad_3d(p: Split_3d, period: vec3i, seed: u32) -> vec4f {
    return blend_grad_vec3f(coefficients_periodic_vec3f(p.cell, period, seed), p.fraction);
}

/// Returns 3D value noise at `position` for `seed`, repeating every
/// `period` units along each axis.
///
/// The same as [`value_noise_periodic_split`] at
/// [`split_from(position)`](nibe_gpu::noise::split::split_from).
/// Requires every `period` component to be at least `1`.
///
/// Requires `position` with every component above the `i32` minimum and
/// below the `i32` maximum. Detail fades far from the origin, as `f32` spacing
/// grows: at 2^16 the position is already rounded to 2^-7 of a cell. Use the
/// split version there.
///
/// @family value_noise_periodic
/// @variant dim=3d
@must_use public fn value_noise_periodic_3d(position: vec3f, period: vec3i, seed: u32) -> f32 {
    return value_noise_periodic_split_3d(split_from_3d(position), period, seed);
}

/// Returns 3D value noise at `position` for `seed`, repeating every
/// `period` units along each axis, with its gradient: `(value, d/dx, d/dy, d/dz)`.
///
/// The same as [`value_noise_periodic_split_grad`] at
/// [`split_from(position)`](nibe_gpu::noise::split::split_from).
/// Requires every `period` component to be at least `1`.
///
/// Requires `position` with every component above the `i32` minimum and
/// below the `i32` maximum. Detail fades far from the origin, as `f32` spacing
/// grows: at 2^16 the position is already rounded to 2^-7 of a cell. Use the
/// split version there.
///
/// @family value_noise_periodic_grad
/// @variant dim=3d
@must_use
public fn value_noise_periodic_grad_3d(position: vec3f, period: vec3i, seed: u32) -> vec4f {
    return value_noise_periodic_split_grad_3d(split_from_3d(position), period, seed);
}

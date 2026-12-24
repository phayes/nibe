// Generated from src/shaders/noise/fractal.wesl.j2. Do not edit.
//! Fractal sums of noise ([fBm](https://en.wikipedia.org/wiki/Fractional_Brownian_motion)): several octaves of noise at doubling
//! frequencies and shrinking amplitudes, for detail at many scales.
//!
//! - [`fbm_gradient_split`] sums 2D or 3D [gradient noise](https://en.wikipedia.org/wiki/Gradient_noise) from
//!   `nibe_gpu::noise::gradient` at a split coordinate, doubling the frequency
//!   exactly each octave, so detail doesn't fade far from the origin.
//! - [`fbm_gradient`] sums 2D or 3D gradient noise at an `f32` position, with
//!   any [lacunarity](https://en.wikipedia.org/wiki/Lacunarity) (frequency ratio) and a rotation between octaves.
//! - [`ridged_gradient_split`] turns each octave's zero crossings into sharp
//!   crests, for mountain ridges; [`turbulence_gradient_split`] sums each
//!   octave's magnitude, for billowing clouds and fire.
//! - [`eroded_gradient_split`] damps each octave where the octaves below it
//!   are steep, for terrain with smooth slopes and detailed valleys and
//!   crests. It is 2D only.
//! - [`weighted_gradient_split`] adds more fine detail on peaks than in
//!   valleys, giving you rough peaks and smooth valleys.
//! - [`ping_pong_gradient_split`] creates bands and ripples by reversing
//!   the direction of each octave whenever its value reaches `-1` or `1`.
//! - [`warp_gradient_split`] samples fBm at a position moved by more fBm, for
//!   swirling, folded patterns.
//! - The `_grad` versions also return the [gradient](https://en.wikipedia.org/wiki/Gradient).
//! - [`fractal_octave_seed`] and [`fractal_octave_offset`] give each octave
//!   its own seed and a shift of up to one cell, so octaves don't line up. Use
//!   them to sum any other noise the same way:
//!
//! ```wesl
//! import nibe_gpu::noise::fractal::{fractal_octave_offset_2d, fractal_octave_seed};
//! import nibe_gpu::noise::split::{Split_2d, split_double_2d, split_translate_2d};
//! import nibe_gpu::noise::value::value_noise_split_2d;
//!
//! // Returns five octaves of value noise at `p`, each half the amplitude of the
//! // one before, scaled back to the range of a single octave.
//! fn value_fbm(p: Split_2d, seed: u32) -> f32 {
//!     var running = p;
//!     var sum = 0.0;
//!     var amplitude = 1.0;
//!     var total = 0.0;
//!     for (var i = 0u; i < 5u; i++) {
//!         if (i > 0u) {
//!             running = split_double_2d(running);
//!         }
//!         let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
//!         sum += amplitude * value_noise_split_2d(q, fractal_octave_seed(seed, i));
//!         total += amplitude;
//!         amplitude *= 0.5;
//!     }
//!     return sum / total;
//! }
//! ```
//!
//! Each sum is divided by the total amplitude. For fBm, turbulence, eroded
//! noise and weighted noise, the magnitude stays within the bound for one
//! octave of gradient noise. That's `sqrt(2) / 2` (about `0.7071`) in 2D and
//! `sqrt(3) / 2` (about `0.8660`) in 3D. Ridged noise ranges from `0` to `1`.
//! Ping-pong noise ranges from `-1` to `1`.

// Provenance: original Nibe code. `fractal_octave_seed` is procgena's
// `derive_seed` (`procgena_terrain::hash`, MIT): the first word of
// `pcg3d(seed, octave, 0x7e44a1d5)`. Ridged noise follows procgena's `ridged`,
// with its weighting by the octave below (after Game-Heightmap-Generator, MIT)
// made a parameter. Eroded noise follows procgena's `fbm` with erosion, after
// Inigo Quilez's derivative-damped fBm; its analytic gradient follows
// procgena's `fbm_slope`.
//
// Eroded domain: over every choice of corner gradients, on a 1/24 grid of each
// cell, 2D gradient noise's gradient reaches 2.07 in magnitude and its Hessian
// 9.18 in norm. So `|S|` is below 2.1 times the sum of at most 24 amplitudes,
// about 51, and `|bend|` below 9.2 times the sum of `2^k` for 24 octaves,
// below 2^28. The largest product in the gradient, `2 * erosion * bend * S` in
// any association, then stays below 2^124 for `erosion` up to 2^90, and
// `erosion * |S|^2` below 2^102.

import nibe_gpu::hash::float::{hash_to_unit_vec2f, hash_to_unit_vec3f};
import nibe_gpu::hash::integer::pcg3d;
import nibe_gpu::math::consts::{sqrt_2, sqrt_3};
import nibe_gpu::noise::gradient::{
    gradient_noise_2d,
    gradient_noise_3d,
    gradient_noise_grad_2d,
    gradient_noise_grad_3d,
    gradient_noise_split_2d,
    gradient_noise_split_3d,
    gradient_noise_split_grad_2d,
    gradient_noise_split_grad_3d,
    gradient_noise_split_hessian
};
import nibe_gpu::noise::split::{
    Split_2d,
    Split_3d,
    split_double_2d,
    split_double_3d,
    split_translate_2d,
    split_translate_3d
};

// The most octaves a sum takes. With lacunarity 2, the 24th octave's frequency
// is 2^23, where a split fraction's 24 bits are used up.
const max_octaves = 24u;

// A 3D octave has magnitude at most `sqrt(3) / 2`. Multiply by its reciprocal
// to scale the octave to the range `-1` to `1`. In 2D, use `sqrt_2`.
const two_over_sqrt_3 = 2.0 / sqrt_3;

// Returns `(folded, slope)` for a triangle wave with period `4`. The wave
// equals `x` from `-1` to `1` and turns at every odd integer. The slope is
// `1` on rising segments and `-1` on falling segments. At a turn, use the
// slope of the segment that starts there.
fn ping_pong(x: f32) -> vec2f {
    // Shift the trough at `-1` to phase `0`. The wave rises to its peak at
    // phase `2`, then falls to the next trough at phase `4`.
    let shifted = x + 1.0;
    let phase = shifted - 4.0 * floor(0.25 * shifted);
    return vec2f(1.0 - abs(phase - 2.0), select(-1.0, 1.0, phase < 2.0));
}

/// Returns the seed for octave `octave` of a fractal sum with seed `seed`.
///
/// Different octaves, and different seeds, give unrelated octave seeds.
@must_use public fn fractal_octave_seed(seed: u32, octave: u32) -> u32 {
    return pcg3d(vec3u(seed, octave, 0x7e44a1d5u)).x;
}

/// Returns a pseudo-random shift for octave `octave` of a fractal sum with seed
/// `seed`, at least `0` and below `1` in every component.
///
/// Sample each octave at its own shift, in its own cells, so the lattices of
/// different octaves don't line up. The 2D shift is the first two components
/// of the 3D one.
///
/// @family fractal_octave_offset
/// @variant dim=2d
@must_use public fn fractal_octave_offset_2d(seed: u32, octave: u32) -> vec2f {
    return hash_to_unit_vec2f(pcg3d(vec3u(seed, octave, 0x000ff5e7u)).xy);
}

/// Returns a pseudo-random shift for octave `octave` of a fractal sum with seed
/// `seed`, at least `0` and below `1` in every component.
///
/// Sample each octave at its own shift, in its own cells, so the lattices of
/// different octaves don't line up.
///
/// @family fractal_octave_offset
/// @variant dim=3d
@must_use public fn fractal_octave_offset_3d(seed: u32, octave: u32) -> vec3f {
    return hash_to_unit_vec3f(pcg3d(vec3u(seed, octave, 0x000ff5e7u)));
}

// The split fBm and its gradient, `(value, d/dx, d/dy)`. Octave `i`
// samples gradient noise at `2^i p` shifted by its offset, with its own seed.
fn fbm_split_sum_vec2f(p: Split_2d, seed: u32, octaves: u32, gain: f32) -> vec3f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec3f(0.0);
    }
    var running = p;
    var sum = vec3f(0.0);
    var amplitude = 1.0;
    var total = 0.0;
    var frequency = 1.0;
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_2d(running);
            frequency *= 2.0;
        }
        let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
        let n = gradient_noise_split_grad_2d(q, fractal_octave_seed(seed, i));
        sum += amplitude * vec3f(n.x, frequency * n.yz);
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns fractal 2D gradient noise at split coordinate `p` for `seed`.
///
/// Octave `i`, from `0`, samples
/// [`gradient_noise_split`](nibe_gpu::noise::gradient::gradient_noise_split)
/// at `2^i p` shifted by
/// [`fractal_octave_offset(seed, i)`](nibe_gpu::noise::fractal::fractal_octave_offset),
/// with seed
/// [`fractal_octave_seed(seed, i)`](nibe_gpu::noise::fractal::fractal_octave_seed),
/// and amplitude `gain^i`. Doubling is exact, so every octave keeps full detail
/// at any distance from the origin.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
/// The sum is divided by the total amplitude, so it is at most
/// `sqrt(2) / 2`, about `0.7071`, in magnitude, up to rounding.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family fbm_gradient_split
/// @variant dim=2d
@must_use public fn fbm_gradient_split_2d(p: Split_2d, seed: u32, octaves: u32, gain: f32) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return 0.0;
    }
    var running = p;
    var sum = 0.0;
    var amplitude = 1.0;
    var total = 0.0;
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_2d(running);
        }
        let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
        sum += amplitude * gradient_noise_split_2d(q, fractal_octave_seed(seed, i));
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns fractal 2D gradient noise at split coordinate `p` for `seed`, with
/// its gradient: `(value, d/dx, d/dy)`.
///
/// The value is the same as [`fbm_gradient_split`] gives, up to rounding. The
/// gradient is the rate of change per cell of `p`, along each axis.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
/// The sum is divided by the total amplitude, so it is at most
/// `sqrt(2) / 2`, about `0.7071`, in magnitude, up to rounding.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family fbm_gradient_split_grad
/// @variant dim=2d
@must_use
public fn fbm_gradient_split_grad_2d(p: Split_2d, seed: u32, octaves: u32, gain: f32) -> vec3f {
    return fbm_split_sum_vec2f(p, seed, octaves, gain);
}

// The split fBm and its gradient, `(value, d/dx, d/dy, d/dz)`. Octave `i`
// samples gradient noise at `2^i p` shifted by its offset, with its own seed.
fn fbm_split_sum_vec3f(p: Split_3d, seed: u32, octaves: u32, gain: f32) -> vec4f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec4f(0.0);
    }
    var running = p;
    var sum = vec4f(0.0);
    var amplitude = 1.0;
    var total = 0.0;
    var frequency = 1.0;
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_3d(running);
            frequency *= 2.0;
        }
        let q = split_translate_3d(running, fractal_octave_offset_3d(seed, i));
        let n = gradient_noise_split_grad_3d(q, fractal_octave_seed(seed, i));
        sum += amplitude * vec4f(n.x, frequency * n.yzw);
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns fractal 3D gradient noise at split coordinate `p` for `seed`.
///
/// Octave `i`, from `0`, samples
/// [`gradient_noise_split`](nibe_gpu::noise::gradient::gradient_noise_split)
/// at `2^i p` shifted by
/// [`fractal_octave_offset(seed, i)`](nibe_gpu::noise::fractal::fractal_octave_offset),
/// with seed
/// [`fractal_octave_seed(seed, i)`](nibe_gpu::noise::fractal::fractal_octave_seed),
/// and amplitude `gain^i`. Doubling is exact, so every octave keeps full detail
/// at any distance from the origin.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
/// The sum is divided by the total amplitude, so it is at most
/// `sqrt(3) / 2`, about `0.8660`, in magnitude, up to rounding.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family fbm_gradient_split
/// @variant dim=3d
@must_use public fn fbm_gradient_split_3d(p: Split_3d, seed: u32, octaves: u32, gain: f32) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return 0.0;
    }
    var running = p;
    var sum = 0.0;
    var amplitude = 1.0;
    var total = 0.0;
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_3d(running);
        }
        let q = split_translate_3d(running, fractal_octave_offset_3d(seed, i));
        sum += amplitude * gradient_noise_split_3d(q, fractal_octave_seed(seed, i));
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns fractal 3D gradient noise at split coordinate `p` for `seed`, with
/// its gradient: `(value, d/dx, d/dy, d/dz)`.
///
/// The value is the same as [`fbm_gradient_split`] gives, up to rounding. The
/// gradient is the rate of change per cell of `p`, along each axis.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
/// The sum is divided by the total amplitude, so it is at most
/// `sqrt(3) / 2`, about `0.8660`, in magnitude, up to rounding.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family fbm_gradient_split_grad
/// @variant dim=3d
@must_use
public fn fbm_gradient_split_grad_3d(p: Split_3d, seed: u32, octaves: u32, gain: f32) -> vec4f {
    return fbm_split_sum_vec3f(p, seed, octaves, gain);
}

// The `f32` fBm and its gradient, `(value, d/dx, d/dy)`. Octave `i`
// samples gradient noise at `M_i position` shifted by its offset, with
// `M_i = (lacunarity * rotation)^i`; its gradient by `position` is
// `transpose(M_i)` times the noise's own gradient.
fn fbm_sum_vec2f(
    position: vec2f,
    seed: u32,
    octaves: u32,
    lacunarity: f32,
    gain: f32,
    rotation: mat2x2f,
) -> vec3f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec3f(0.0);
    }
    let step = lacunarity * rotation;
    var m = mat2x2f(
            vec2f(1.0, 0.0),
            vec2f(0.0, 1.0),
        );
    var sum = vec3f(0.0);
    var amplitude = 1.0;
    var total = 0.0;
    for(var i = 0u; i < count; i++) {
        let q = m * position + fractal_octave_offset_2d(seed, i);
        let n = gradient_noise_grad_2d(q, fractal_octave_seed(seed, i));
        sum += amplitude * vec3f(n.x, transpose(m) * n.yz);
        total += amplitude;
        amplitude *= gain;
        m = step * m;
    }
    return sum / total;
}

/// Returns fractal 2D gradient noise at `position` for `seed`.
///
/// Octave `i`, from `0`, samples
/// [`gradient_noise`](nibe_gpu::noise::gradient::gradient_noise) at
/// `(lacunarity * rotation)^i * position` shifted by
/// [`fractal_octave_offset(seed, i)`](nibe_gpu::noise::fractal::fractal_octave_offset),
/// with seed
/// [`fractal_octave_seed(seed, i)`](nibe_gpu::noise::fractal::fractal_octave_seed),
/// and amplitude `gain^i`.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
/// The sum is divided by the total amplitude, so it is at most
/// `sqrt(2) / 2`, about `0.7071`, in magnitude, up to rounding.
///
/// `lacunarity` is each octave's frequency relative to the one before, at least
/// `1`; values just off `2`, such as `2.03`, keep octave lattices from lining up.
/// `rotation` turns each octave relative to the one before.
///
/// Requires, where `n` is the number of octaves summed:
/// - `rotation` to be a rotation matrix (orthonormal), so it doesn't stretch
///   the noise;
/// - `lacunarity^(n - 1)` at most 2^30;
/// - `position` with `|position| * lacunarity^(n - 1)` below 2^30, so
///   every octave's position is within
///   [`gradient_noise`](nibe_gpu::noise::gradient::gradient_noise)'s domain.
///
/// Detail fades far from the origin, as `f32` spacing grows: an octave
/// position of 2^16 is already rounded to 2^-7 of a cell. Use
/// [`fbm_gradient_split`] there.
///
/// @family fbm_gradient
/// @variant dim=2d
@must_use
public fn fbm_gradient_2d(
    position: vec2f,
    seed: u32,
    octaves: u32,
    lacunarity: f32,
    gain: f32,
    rotation: mat2x2f,
) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return 0.0;
    }
    let step = lacunarity * rotation;
    var m = mat2x2f(
            vec2f(1.0, 0.0),
            vec2f(0.0, 1.0),
        );
    var sum = 0.0;
    var amplitude = 1.0;
    var total = 0.0;
    for(var i = 0u; i < count; i++) {
        sum += amplitude * gradient_noise_2d(
                m * position + fractal_octave_offset_2d(seed, i),
                fractal_octave_seed(seed, i),
            );
        total += amplitude;
        amplitude *= gain;
        m = step * m;
    }
    return sum / total;
}

/// Returns fractal 2D gradient noise at `position` for `seed`, with its
/// gradient: `(value, d/dx, d/dy)`.
///
/// The value is the same as [`fbm_gradient`] gives, up to rounding. The
/// gradient is the rate of change per unit of `position`, along each axis.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
/// The sum is divided by the total amplitude, so it is at most
/// `sqrt(2) / 2`, about `0.7071`, in magnitude, up to rounding.
///
/// `lacunarity` is each octave's frequency relative to the one before, at least
/// `1`; values just off `2`, such as `2.03`, keep octave lattices from lining up.
/// `rotation` turns each octave relative to the one before.
///
/// Requires, where `n` is the number of octaves summed:
/// - `rotation` to be a rotation matrix (orthonormal), so it doesn't stretch
///   the noise;
/// - `lacunarity^(n - 1)` at most 2^30;
/// - `position` with `|position| * lacunarity^(n - 1)` below 2^30, so
///   every octave's position is within
///   [`gradient_noise`](nibe_gpu::noise::gradient::gradient_noise)'s domain.
///
/// Detail fades far from the origin, as `f32` spacing grows: an octave
/// position of 2^16 is already rounded to 2^-7 of a cell. Use
/// [`fbm_gradient_split`] there.
///
/// @family fbm_gradient_grad
/// @variant dim=2d
@must_use
public fn fbm_gradient_grad_2d(
    position: vec2f,
    seed: u32,
    octaves: u32,
    lacunarity: f32,
    gain: f32,
    rotation: mat2x2f,
) -> vec3f {
    return fbm_sum_vec2f(position, seed, octaves, lacunarity, gain, rotation);
}

// The `f32` fBm and its gradient, `(value, d/dx, d/dy, d/dz)`. Octave `i`
// samples gradient noise at `M_i position` shifted by its offset, with
// `M_i = (lacunarity * rotation)^i`; its gradient by `position` is
// `transpose(M_i)` times the noise's own gradient.
fn fbm_sum_vec3f(
    position: vec3f,
    seed: u32,
    octaves: u32,
    lacunarity: f32,
    gain: f32,
    rotation: mat3x3f,
) -> vec4f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec4f(0.0);
    }
    let step = lacunarity * rotation;
    var m = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    var sum = vec4f(0.0);
    var amplitude = 1.0;
    var total = 0.0;
    for(var i = 0u; i < count; i++) {
        let q = m * position + fractal_octave_offset_3d(seed, i);
        let n = gradient_noise_grad_3d(q, fractal_octave_seed(seed, i));
        sum += amplitude * vec4f(n.x, transpose(m) * n.yzw);
        total += amplitude;
        amplitude *= gain;
        m = step * m;
    }
    return sum / total;
}

/// Returns fractal 3D gradient noise at `position` for `seed`.
///
/// Octave `i`, from `0`, samples
/// [`gradient_noise`](nibe_gpu::noise::gradient::gradient_noise) at
/// `(lacunarity * rotation)^i * position` shifted by
/// [`fractal_octave_offset(seed, i)`](nibe_gpu::noise::fractal::fractal_octave_offset),
/// with seed
/// [`fractal_octave_seed(seed, i)`](nibe_gpu::noise::fractal::fractal_octave_seed),
/// and amplitude `gain^i`.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
/// The sum is divided by the total amplitude, so it is at most
/// `sqrt(3) / 2`, about `0.8660`, in magnitude, up to rounding.
///
/// `lacunarity` is each octave's frequency relative to the one before, at least
/// `1`; values just off `2`, such as `2.03`, keep octave lattices from lining up.
/// `rotation` turns each octave relative to the one before.
///
/// A ready-made `rotation` is a turn of 60 degrees about the `(1, 1, 1)`
/// diagonal, given by columns:
/// `(1.0 / 3.0) * mat3x3f(vec3f(2.0, 2.0, -1.0), vec3f(-1.0, 2.0, 2.0), vec3f(2.0, -1.0, 2.0))`.
///
/// Requires, where `n` is the number of octaves summed:
/// - `rotation` to be a rotation matrix (orthonormal), so it doesn't stretch
///   the noise;
/// - `lacunarity^(n - 1)` at most 2^30;
/// - `position` with `|position| * lacunarity^(n - 1)` below 2^30, so
///   every octave's position is within
///   [`gradient_noise`](nibe_gpu::noise::gradient::gradient_noise)'s domain.
///
/// Detail fades far from the origin, as `f32` spacing grows: an octave
/// position of 2^16 is already rounded to 2^-7 of a cell. Use
/// [`fbm_gradient_split`] there.
///
/// @family fbm_gradient
/// @variant dim=3d
@must_use
public fn fbm_gradient_3d(
    position: vec3f,
    seed: u32,
    octaves: u32,
    lacunarity: f32,
    gain: f32,
    rotation: mat3x3f,
) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return 0.0;
    }
    let step = lacunarity * rotation;
    var m = mat3x3f(
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 1.0, 0.0),
            vec3f(0.0, 0.0, 1.0),
        );
    var sum = 0.0;
    var amplitude = 1.0;
    var total = 0.0;
    for(var i = 0u; i < count; i++) {
        sum += amplitude * gradient_noise_3d(
                m * position + fractal_octave_offset_3d(seed, i),
                fractal_octave_seed(seed, i),
            );
        total += amplitude;
        amplitude *= gain;
        m = step * m;
    }
    return sum / total;
}

/// Returns fractal 3D gradient noise at `position` for `seed`, with its
/// gradient: `(value, d/dx, d/dy, d/dz)`.
///
/// The value is the same as [`fbm_gradient`] gives, up to rounding. The
/// gradient is the rate of change per unit of `position`, along each axis.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
/// The sum is divided by the total amplitude, so it is at most
/// `sqrt(3) / 2`, about `0.8660`, in magnitude, up to rounding.
///
/// `lacunarity` is each octave's frequency relative to the one before, at least
/// `1`; values just off `2`, such as `2.03`, keep octave lattices from lining up.
/// `rotation` turns each octave relative to the one before.
///
/// A ready-made `rotation` is a turn of 60 degrees about the `(1, 1, 1)`
/// diagonal, given by columns:
/// `(1.0 / 3.0) * mat3x3f(vec3f(2.0, 2.0, -1.0), vec3f(-1.0, 2.0, 2.0), vec3f(2.0, -1.0, 2.0))`.
///
/// Requires, where `n` is the number of octaves summed:
/// - `rotation` to be a rotation matrix (orthonormal), so it doesn't stretch
///   the noise;
/// - `lacunarity^(n - 1)` at most 2^30;
/// - `position` with `|position| * lacunarity^(n - 1)` below 2^30, so
///   every octave's position is within
///   [`gradient_noise`](nibe_gpu::noise::gradient::gradient_noise)'s domain.
///
/// Detail fades far from the origin, as `f32` spacing grows: an octave
/// position of 2^16 is already rounded to 2^-7 of a cell. Use
/// [`fbm_gradient_split`] there.
///
/// @family fbm_gradient_grad
/// @variant dim=3d
@must_use
public fn fbm_gradient_grad_3d(
    position: vec3f,
    seed: u32,
    octaves: u32,
    lacunarity: f32,
    gain: f32,
    rotation: mat3x3f,
) -> vec4f {
    return fbm_sum_vec3f(position, seed, octaves, lacunarity, gain, rotation);
}

/// Returns ridged fractal 2D gradient noise at split coordinate `p` for
/// `seed`.
///
/// Each octave `n`, sampled as in [`fbm_gradient_split`], becomes the crest
/// `r = max(1 - sqrt(2) |n|, 0)^2`: `1` where `n` crosses zero, falling to `0`
/// at the noise's largest magnitude. Each crest is weighted by the one below
/// it, `w = (1 - feedback) + feedback * r_previous`, with `w = 1` for the first
/// octave, so higher octaves add detail along ridges and less in valleys. The
/// result is the sum of `gain^i * r * w`, divided by the total amplitude, from
/// `0` to `1`, up to rounding.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, and `feedback` how strongly each crest is weighted by the one below;
/// both from `0` to `1`.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family ridged_gradient_split
/// @variant dim=2d
@must_use
public fn ridged_gradient_split_2d(
    p: Split_2d,
    seed: u32,
    octaves: u32,
    gain: f32,
    feedback: f32,
) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return f32(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var weight = 1.0;
    var sum = 0.0;
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_2d(running);
        }
        let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
        let n = gradient_noise_split_2d(q, fractal_octave_seed(seed, i));

        // The crest, weighted by the octave below.
        let crest = max(1.0 - sqrt_2 * abs(n), 0.0);
        let r = crest * crest;
        sum += amplitude * r * weight;
        weight = (1.0 - feedback) + feedback * r;
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns ridged fractal 2D gradient noise at split coordinate `p` for
/// `seed`, with its gradient: `(value, d/dx, d/dy)`.
///
/// Each octave `n`, sampled as in [`fbm_gradient_split`], becomes the crest
/// `r = max(1 - sqrt(2) |n|, 0)^2`: `1` where `n` crosses zero, falling to `0`
/// at the noise's largest magnitude. Each crest is weighted by the one below
/// it, `w = (1 - feedback) + feedback * r_previous`, with `w = 1` for the first
/// octave, so higher octaves add detail along ridges and less in valleys. The
/// result is the sum of `gain^i * r * w`, divided by the total amplitude, from
/// `0` to `1`, up to rounding.
///
/// The value is the same as [`ridged_gradient_split`] gives, up to rounding.
/// The gradient is the rate of change per cell of `p`. On a crest, where an
/// octave's noise is exactly `0`, the result has no gradient; there the
/// function leaves out that octave's slope.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, and `feedback` how strongly each crest is weighted by the one below;
/// both from `0` to `1`.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family ridged_gradient_split_grad
/// @variant dim=2d
@must_use
public fn ridged_gradient_split_grad_2d(
    p: Split_2d,
    seed: u32,
    octaves: u32,
    gain: f32,
    feedback: f32,
) -> vec3f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec3f(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var weight = 1.0;
    var sum = 0.0;
    var frequency = 1.0;
    var gradient = vec2f(0.0);
    var weight_slope = vec2f(0.0);
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_2d(running);
            frequency *= 2.0;
        }
        let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
        // This octave's noise, and its gradient per cell of `p`.
        let octave = gradient_noise_split_grad_2d(q, fractal_octave_seed(seed, i));
        let n = octave.x;
        let dn = frequency * octave.yz;

        // The crest, weighted by the octave below.
        let crest = max(1.0 - sqrt_2 * abs(n), 0.0);
        let r = crest * crest;
        sum += amplitude * r * weight;
        // `r` has slope `2 crest * -sqrt(2) sign(n) dn` where `crest > 0`, and
        // is flat elsewhere.
        let r_slope = select(vec2f(0.0), (-2.0 * sqrt_2 * crest * sign(n)) * dn, crest > 0.0);
        gradient += amplitude * (r_slope * weight + r * weight_slope);
        weight_slope = feedback * r_slope;
        weight = (1.0 - feedback) + feedback * r;
        total += amplitude;
        amplitude *= gain;
    }
    return vec3f(sum, gradient) / total;
}

/// Returns ridged fractal 3D gradient noise at split coordinate `p` for
/// `seed`.
///
/// Each octave `n`, sampled as in [`fbm_gradient_split`], becomes the crest
/// `r = max(1 - sqrt(2) |n|, 0)^2`, the same as in 2D: `1` where `n` crosses
/// zero, falling to `0` where `|n|` reaches `sqrt(2) / 2`, about `0.7071`, and
/// `0` beyond. Each crest is weighted by the one below it,
/// `w = (1 - feedback) + feedback * r_previous`, with `w = 1` for the first
/// octave, so higher octaves add detail along ridges and less in valleys. The
/// result is the sum of `gain^i * r * w`, divided by the total amplitude, from
/// `0` to `1`, up to rounding.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, and `feedback` how strongly each crest is weighted by the one below;
/// both from `0` to `1`.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family ridged_gradient_split
/// @variant dim=3d
@must_use
public fn ridged_gradient_split_3d(
    p: Split_3d,
    seed: u32,
    octaves: u32,
    gain: f32,
    feedback: f32,
) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return f32(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var weight = 1.0;
    var sum = 0.0;
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_3d(running);
        }
        let q = split_translate_3d(running, fractal_octave_offset_3d(seed, i));
        let n = gradient_noise_split_3d(q, fractal_octave_seed(seed, i));

        // The crest, weighted by the octave below.
        let crest = max(1.0 - sqrt_2 * abs(n), 0.0);
        let r = crest * crest;
        sum += amplitude * r * weight;
        weight = (1.0 - feedback) + feedback * r;
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns ridged fractal 3D gradient noise at split coordinate `p` for
/// `seed`, with its gradient: `(value, d/dx, d/dy, d/dz)`.
///
/// Each octave `n`, sampled as in [`fbm_gradient_split`], becomes the crest
/// `r = max(1 - sqrt(2) |n|, 0)^2`, the same as in 2D: `1` where `n` crosses
/// zero, falling to `0` where `|n|` reaches `sqrt(2) / 2`, about `0.7071`, and
/// `0` beyond. Each crest is weighted by the one below it,
/// `w = (1 - feedback) + feedback * r_previous`, with `w = 1` for the first
/// octave, so higher octaves add detail along ridges and less in valleys. The
/// result is the sum of `gain^i * r * w`, divided by the total amplitude, from
/// `0` to `1`, up to rounding.
///
/// The value is the same as [`ridged_gradient_split`] gives, up to rounding.
/// The gradient is the rate of change per cell of `p`. On a crest, where an
/// octave's noise is exactly `0`, the result has no gradient; there the
/// function leaves out that octave's slope.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, and `feedback` how strongly each crest is weighted by the one below;
/// both from `0` to `1`.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family ridged_gradient_split_grad
/// @variant dim=3d
@must_use
public fn ridged_gradient_split_grad_3d(
    p: Split_3d,
    seed: u32,
    octaves: u32,
    gain: f32,
    feedback: f32,
) -> vec4f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec4f(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var weight = 1.0;
    var sum = 0.0;
    var frequency = 1.0;
    var gradient = vec3f(0.0);
    var weight_slope = vec3f(0.0);
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_3d(running);
            frequency *= 2.0;
        }
        let q = split_translate_3d(running, fractal_octave_offset_3d(seed, i));
        // This octave's noise, and its gradient per cell of `p`.
        let octave = gradient_noise_split_grad_3d(q, fractal_octave_seed(seed, i));
        let n = octave.x;
        let dn = frequency * octave.yzw;

        // The crest, weighted by the octave below.
        let crest = max(1.0 - sqrt_2 * abs(n), 0.0);
        let r = crest * crest;
        sum += amplitude * r * weight;
        // `r` has slope `2 crest * -sqrt(2) sign(n) dn` where `crest > 0`, and
        // is flat elsewhere.
        let r_slope = select(vec3f(0.0), (-2.0 * sqrt_2 * crest * sign(n)) * dn, crest > 0.0);
        gradient += amplitude * (r_slope * weight + r * weight_slope);
        weight_slope = feedback * r_slope;
        weight = (1.0 - feedback) + feedback * r;
        total += amplitude;
        amplitude *= gain;
    }
    return vec4f(sum, gradient) / total;
}

/// Returns turbulence from 2D gradient noise at split coordinate `p` for
/// `seed`.
///
/// Each octave is sampled as in [`fbm_gradient_split`], and its magnitude
/// `|n|` is summed with amplitude `gain^i`. The sum is divided by the total
/// amplitude, so the result is from `0` to `sqrt(2) / 2`, about `0.7071`, up to
/// rounding.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family turbulence_gradient_split
/// @variant dim=2d
@must_use
public fn turbulence_gradient_split_2d(p: Split_2d, seed: u32, octaves: u32, gain: f32) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return f32(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var sum = 0.0;
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_2d(running);
        }
        let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
        let n = gradient_noise_split_2d(q, fractal_octave_seed(seed, i));

        sum += amplitude * abs(n);
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns turbulence from 2D gradient noise at split coordinate `p` for
/// `seed`, with its gradient: `(value, d/dx, d/dy)`.
///
/// Each octave is sampled as in [`fbm_gradient_split`], and its magnitude
/// `|n|` is summed with amplitude `gain^i`. The sum is divided by the total
/// amplitude, so the result is from `0` to `sqrt(2) / 2`, about `0.7071`, up to
/// rounding.
///
/// The value is the same as [`turbulence_gradient_split`] gives, up to
/// rounding. The gradient is the rate of change per cell of `p`. Where an
/// octave's noise is exactly `0`, the result has no gradient; there the
/// function leaves out that octave's slope.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family turbulence_gradient_split_grad
/// @variant dim=2d
@must_use
public fn turbulence_gradient_split_grad_2d(
    p: Split_2d,
    seed: u32,
    octaves: u32,
    gain: f32,
) -> vec3f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec3f(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var sum = 0.0;
    var frequency = 1.0;
    var gradient = vec2f(0.0);
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_2d(running);
            frequency *= 2.0;
        }
        let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
        // This octave's noise, and its gradient per cell of `p`.
        let octave = gradient_noise_split_grad_2d(q, fractal_octave_seed(seed, i));
        let n = octave.x;
        let dn = frequency * octave.yz;

        sum += amplitude * abs(n);
        gradient += amplitude * sign(n) * dn;
        total += amplitude;
        amplitude *= gain;
    }
    return vec3f(sum, gradient) / total;
}

/// Returns turbulence from 3D gradient noise at split coordinate `p` for
/// `seed`.
///
/// Each octave is sampled as in [`fbm_gradient_split`], and its magnitude
/// `|n|` is summed with amplitude `gain^i`. The sum is divided by the total
/// amplitude, so the result is from `0` to `sqrt(3) / 2`, about `0.8660`, up to
/// rounding.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family turbulence_gradient_split
/// @variant dim=3d
@must_use
public fn turbulence_gradient_split_3d(p: Split_3d, seed: u32, octaves: u32, gain: f32) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return f32(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var sum = 0.0;
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_3d(running);
        }
        let q = split_translate_3d(running, fractal_octave_offset_3d(seed, i));
        let n = gradient_noise_split_3d(q, fractal_octave_seed(seed, i));

        sum += amplitude * abs(n);
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns turbulence from 3D gradient noise at split coordinate `p` for
/// `seed`, with its gradient: `(value, d/dx, d/dy, d/dz)`.
///
/// Each octave is sampled as in [`fbm_gradient_split`], and its magnitude
/// `|n|` is summed with amplitude `gain^i`. The sum is divided by the total
/// amplitude, so the result is from `0` to `sqrt(3) / 2`, about `0.8660`, up to
/// rounding.
///
/// The value is the same as [`turbulence_gradient_split`] gives, up to
/// rounding. The gradient is the rate of change per cell of `p`. Where an
/// octave's noise is exactly `0`, the result has no gradient; there the
/// function leaves out that octave's slope.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family turbulence_gradient_split_grad
/// @variant dim=3d
@must_use
public fn turbulence_gradient_split_grad_3d(
    p: Split_3d,
    seed: u32,
    octaves: u32,
    gain: f32,
) -> vec4f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec4f(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var sum = 0.0;
    var frequency = 1.0;
    var gradient = vec3f(0.0);
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_3d(running);
            frequency *= 2.0;
        }
        let q = split_translate_3d(running, fractal_octave_offset_3d(seed, i));
        // This octave's noise, and its gradient per cell of `p`.
        let octave = gradient_noise_split_grad_3d(q, fractal_octave_seed(seed, i));
        let n = octave.x;
        let dn = frequency * octave.yzw;

        sum += amplitude * abs(n);
        gradient += amplitude * sign(n) * dn;
        total += amplitude;
        amplitude *= gain;
    }
    return vec4f(sum, gradient) / total;
}

/// Returns derivative-damped ("eroded") fractal 2D gradient noise at split
/// coordinate `p` for `seed`.
///
/// Each octave is sampled as in [`fbm_gradient_split`], and damped where the
/// octaves up to it are steep: octave `i` adds `gain^i * n / (1 + erosion * |S|^2)`,
/// where `S` sums `gain^k` times each octave's own gradient, in that octave's
/// cells, for octaves `k` up to `i`. Slopes stay smooth while valleys and
/// crests keep their detail, as on eroded terrain. The sum is divided by the
/// total amplitude, so it is at most `sqrt(2) / 2`, about `0.7071`, in
/// magnitude, up to rounding. Damping lowers the typical amplitude; `erosion`
/// of `0` gives the same noise as `fbm_gradient_split`, up to rounding.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
/// `erosion` is the strength of the damping and must be nonnegative.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
@must_use
public fn eroded_gradient_split(
    p: Split_2d,
    seed: u32,
    octaves: u32,
    gain: f32,
    erosion: f32,
) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return f32(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var sum = 0.0;
    var slope = vec2f(0.0);
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_2d(running);
        }
        let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
        let octave_seed = fractal_octave_seed(seed, i);
        let octave = gradient_noise_split_grad_2d(q, octave_seed);

        // Damp this octave by the slope of the octaves up to it, measured in
        // each octave's own cells.
        slope += amplitude * octave.yz;
        let inverse_damping = 1.0 / (1.0 + erosion * dot(slope, slope));
        sum += amplitude * octave.x * inverse_damping;
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns derivative-damped ("eroded") fractal 2D gradient noise at split
/// coordinate `p` for `seed`, with its gradient: `(value, d/dx, d/dy)`.
///
/// Each octave is sampled as in [`fbm_gradient_split`], and damped where the
/// octaves up to it are steep: octave `i` adds `gain^i * n / (1 + erosion * |S|^2)`,
/// where `S` sums `gain^k` times each octave's own gradient, in that octave's
/// cells, for octaves `k` up to `i`. Slopes stay smooth while valleys and
/// crests keep their detail, as on eroded terrain. The sum is divided by the
/// total amplitude, so it is at most `sqrt(2) / 2`, about `0.7071`, in
/// magnitude, up to rounding. Damping lowers the typical amplitude; `erosion`
/// of `0` gives the same noise as `fbm_gradient_split`, up to rounding.
///
/// The value is the same as [`eroded_gradient_split`] gives, up to rounding.
/// The gradient is the full analytic derivative, per cell of `p`: it includes
/// the damping's own rate of change, from each octave's second derivatives.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
/// `erosion` is the strength of the damping and must be nonnegative.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
@must_use
public fn eroded_gradient_split_grad(
    p: Split_2d,
    seed: u32,
    octaves: u32,
    gain: f32,
    erosion: f32,
) -> vec3f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec3f(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var sum = 0.0;
    var slope = vec2f(0.0);
    var frequency = 1.0;
    var gradient = vec2f(0.0);
    // The rate of change of `slope` per cell of `p`, a symmetric matrix held
    // as `(xx, xy, yy)`.
    var bend = vec3f(0.0);
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_2d(running);
            frequency *= 2.0;
        }
        let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
        let octave_seed = fractal_octave_seed(seed, i);
        let octave = gradient_noise_split_grad_2d(q, octave_seed);

        // Damp this octave by the slope of the octaves up to it, measured in
        // each octave's own cells.
        slope += amplitude * octave.yz;
        let inverse_damping = 1.0 / (1.0 + erosion * dot(slope, slope));
        sum += amplitude * octave.x * inverse_damping;

        // The octave's own gradient per cell of `p`, plus the damping's rate
        // of change: `d/dp (1 / D) = -2 erosion (bend * slope) / D^2`.
        // `erosion * inverse_damping` stays finite however large `erosion` is.
        bend += amplitude * frequency * gradient_noise_split_hessian(q, octave_seed);
        let bend_slope = vec2f(
                bend.x * slope.x + bend.y * slope.y,
                bend.y * slope.x + bend.z * slope.y,
            );
        let damping_slope = (-2.0 * erosion * inverse_damping) * inverse_damping * bend_slope;
        gradient += amplitude
            * (frequency * octave.yz * inverse_damping + octave.x * damping_slope);
        total += amplitude;
        amplitude *= gain;
    }
    return vec3f(sum, gradient) / total;
}

/// Returns weighted 2D fractal gradient noise at split coordinate `p`
/// for `seed`.
///
/// Each octave adds fine detail where earlier octaves have high values.
/// This keeps peaks rough and valleys smooth.
///
/// Octave `i` uses the same sample `n` as [`fbm_gradient_split`] and adds
/// `gain^i * w * n` to the sum. The weight `w` starts at `1`. Each sample
/// sets a height `h` from `0` at the lowest possible value to `1` at the
/// highest. After each octave, multiplying `w` by
/// `(1 - weighting) + weighting * h` reduces later detail most in valleys.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Choose `weighting` between `0` and `1`. At `0`, the result matches
/// `fbm_gradient_split` up to rounding. Higher values smooth the valleys
/// and reduce detail across the whole pattern.
///
/// The weighted sum is divided by the total unweighted amplitude.
///
/// The value's magnitude is at most `sqrt(2) / 2`, about `0.7071`, up to rounding.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family weighted_gradient_split
/// @variant dim=2d
@must_use
public fn weighted_gradient_split_2d(
    p: Split_2d,
    seed: u32,
    octaves: u32,
    gain: f32,
    weighting: f32,
) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return f32(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var weight = 1.0;
    var sum = 0.0;
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_2d(running);
        }
        let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
        let n = gradient_noise_split_2d(q, fractal_octave_seed(seed, i));

        sum += amplitude * weight * n;

        // Map this sample to a height from `0` to `1` to adjust all later weights.
        let height = 0.5 + 0.5 * sqrt_2 * n;
        let fade = (1.0 - weighting) + weighting * height;
        weight *= fade;
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns weighted 2D fractal gradient noise at split coordinate `p`
/// for `seed`, with its gradient as `(value, d/dx, d/dy)`.
///
/// Each octave adds fine detail where earlier octaves have high values.
/// This keeps peaks rough and valleys smooth.
///
/// Octave `i` uses the same sample `n` as [`fbm_gradient_split`] and adds
/// `gain^i * w * n` to the sum. The weight `w` starts at `1`. Each sample
/// sets a height `h` from `0` at the lowest possible value to `1` at the
/// highest. After each octave, multiplying `w` by
/// `(1 - weighting) + weighting * h` reduces later detail most in valleys.
///
/// The value matches [`weighted_gradient_split`] up to rounding.
/// The analytic gradient measures change per cell of `p`. It accounts
/// for changes in both the samples and their weights. It exists and is
/// continuous everywhere.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Choose `weighting` between `0` and `1`. At `0`, the result matches
/// `fbm_gradient_split` up to rounding. Higher values smooth the valleys
/// and reduce detail across the whole pattern.
///
/// The weighted sum is divided by the total unweighted amplitude.
///
/// The value's magnitude is at most `sqrt(2) / 2`, about `0.7071`, up to rounding.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family weighted_gradient_split_grad
/// @variant dim=2d
@must_use
public fn weighted_gradient_split_grad_2d(
    p: Split_2d,
    seed: u32,
    octaves: u32,
    gain: f32,
    weighting: f32,
) -> vec3f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec3f(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var weight = 1.0;
    var sum = 0.0;
    var frequency = 1.0;
    var gradient = vec2f(0.0);
    var weight_slope = vec2f(0.0);
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_2d(running);
            frequency *= 2.0;
        }
        let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
        // This octave's noise, and its gradient per cell of `p`.
        let octave = gradient_noise_split_grad_2d(q, fractal_octave_seed(seed, i));
        let n = octave.x;
        let dn = frequency * octave.yz;

        sum += amplitude * weight * n;
        gradient += amplitude * (weight * dn + n * weight_slope);

        // Map this sample to a height from `0` to `1` to adjust all later weights.
        let height = 0.5 + 0.5 * sqrt_2 * n;
        let fade = (1.0 - weighting) + weighting * height;
        let fade_slope = (0.5 * sqrt_2 * weighting) * dn;
        weight_slope = weight_slope * fade + weight * fade_slope;
        weight *= fade;
        total += amplitude;
        amplitude *= gain;
    }
    return vec3f(sum, gradient) / total;
}

/// Returns weighted 3D fractal gradient noise at split coordinate `p`
/// for `seed`.
///
/// Each octave adds fine detail where earlier octaves have high values.
/// This keeps peaks rough and valleys smooth.
///
/// Octave `i` uses the same sample `n` as [`fbm_gradient_split`] and adds
/// `gain^i * w * n` to the sum. The weight `w` starts at `1`. Each sample
/// sets a height `h` from `0` at the lowest possible value to `1` at the
/// highest. After each octave, multiplying `w` by
/// `(1 - weighting) + weighting * h` reduces later detail most in valleys.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Choose `weighting` between `0` and `1`. At `0`, the result matches
/// `fbm_gradient_split` up to rounding. Higher values smooth the valleys
/// and reduce detail across the whole pattern.
///
/// The weighted sum is divided by the total unweighted amplitude.
///
/// The value's magnitude is at most `sqrt(3) / 2`, about `0.8660`, up to rounding.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family weighted_gradient_split
/// @variant dim=3d
@must_use
public fn weighted_gradient_split_3d(
    p: Split_3d,
    seed: u32,
    octaves: u32,
    gain: f32,
    weighting: f32,
) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return f32(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var weight = 1.0;
    var sum = 0.0;
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_3d(running);
        }
        let q = split_translate_3d(running, fractal_octave_offset_3d(seed, i));
        let n = gradient_noise_split_3d(q, fractal_octave_seed(seed, i));

        sum += amplitude * weight * n;

        // Map this sample to a height from `0` to `1` to adjust all later weights.
        let height = 0.5 + 0.5 * two_over_sqrt_3 * n;
        let fade = (1.0 - weighting) + weighting * height;
        weight *= fade;
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns weighted 3D fractal gradient noise at split coordinate `p`
/// for `seed`, with its gradient as `(value, d/dx, d/dy, d/dz)`.
///
/// Each octave adds fine detail where earlier octaves have high values.
/// This keeps peaks rough and valleys smooth.
///
/// Octave `i` uses the same sample `n` as [`fbm_gradient_split`] and adds
/// `gain^i * w * n` to the sum. The weight `w` starts at `1`. Each sample
/// sets a height `h` from `0` at the lowest possible value to `1` at the
/// highest. After each octave, multiplying `w` by
/// `(1 - weighting) + weighting * h` reduces later detail most in valleys.
///
/// The value matches [`weighted_gradient_split`] up to rounding.
/// The analytic gradient measures change per cell of `p`. It accounts
/// for changes in both the samples and their weights. It exists and is
/// continuous everywhere.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Choose `weighting` between `0` and `1`. At `0`, the result matches
/// `fbm_gradient_split` up to rounding. Higher values smooth the valleys
/// and reduce detail across the whole pattern.
///
/// The weighted sum is divided by the total unweighted amplitude.
///
/// The value's magnitude is at most `sqrt(3) / 2`, about `0.8660`, up to rounding.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family weighted_gradient_split_grad
/// @variant dim=3d
@must_use
public fn weighted_gradient_split_grad_3d(
    p: Split_3d,
    seed: u32,
    octaves: u32,
    gain: f32,
    weighting: f32,
) -> vec4f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec4f(0.0);
    }
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var weight = 1.0;
    var sum = 0.0;
    var frequency = 1.0;
    var gradient = vec3f(0.0);
    var weight_slope = vec3f(0.0);
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_3d(running);
            frequency *= 2.0;
        }
        let q = split_translate_3d(running, fractal_octave_offset_3d(seed, i));
        // This octave's noise, and its gradient per cell of `p`.
        let octave = gradient_noise_split_grad_3d(q, fractal_octave_seed(seed, i));
        let n = octave.x;
        let dn = frequency * octave.yzw;

        sum += amplitude * weight * n;
        gradient += amplitude * (weight * dn + n * weight_slope);

        // Map this sample to a height from `0` to `1` to adjust all later weights.
        let height = 0.5 + 0.5 * two_over_sqrt_3 * n;
        let fade = (1.0 - weighting) + weighting * height;
        let fade_slope = (0.5 * two_over_sqrt_3 * weighting) * dn;
        weight_slope = weight_slope * fade + weight * fade_slope;
        weight *= fade;
        total += amplitude;
        amplitude *= gain;
    }
    return vec4f(sum, gradient) / total;
}

/// Returns ping-pong 2D fractal gradient noise at split coordinate `p`
/// for `seed`.
///
/// Each octave takes the same sample as [`fbm_gradient_split`], scales it
/// to a maximum magnitude of `strength`, then adds `phase`. The result
/// folds back down at `1` and back up at `-1`, forming bands. Octave `i`
/// contributes its folded value times `gain^i`. Dividing the sum by the
/// total amplitude keeps the value between `-1` and `1`, up to rounding.
///
/// When `phase` is `0` and `strength` is at most `1`, no sample folds.
/// The result is `fbm_gradient_split` multiplied by `strength / b`, where
/// `b` is the maximum magnitude of a single octave.
///
/// The bound `b` is `sqrt(2) / 2`, about `0.7071`.
///
/// Increasing `strength` above `1` produces more, narrower bands. At its
/// largest possible magnitude, an octave has folded about `strength / 2`
/// times.
///
/// A `phase` of `0` leaves the bands unshifted. Each octave then contributes
/// zero wherever its sample is zero. Vary `phase` over time to move the
/// bands without changing their spacing. The pattern repeats every `4`
/// units of `phase`. Adding `2` to `phase` flips the sign of the result.
///
/// The value stays continuous across folds. A fold occurs when an octave's
/// scaled value reaches an odd integer, creating a sharp crease.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Use `strength` from `0` to `1024` and `phase` from `-1024` to `1024`.
/// Rounding error in each octave grows in proportion to `strength`.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family ping_pong_gradient_split
/// @variant dim=2d
@must_use
public fn ping_pong_gradient_split_2d(
    p: Split_2d,
    seed: u32,
    octaves: u32,
    gain: f32,
    strength: f32,
    phase: f32,
) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return f32(0.0);
    }
    let scale = sqrt_2 * strength;
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var sum = 0.0;
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_2d(running);
        }
        let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
        let n = gradient_noise_split_2d(q, fractal_octave_seed(seed, i));

        let folded = ping_pong(scale * n + phase);
        sum += amplitude * folded.x;
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns ping-pong 2D fractal gradient noise at split coordinate `p`
/// for `seed`, with its gradient as `(value, d/dx, d/dy)`.
///
/// Each octave takes the same sample as [`fbm_gradient_split`], scales it
/// to a maximum magnitude of `strength`, then adds `phase`. The result
/// folds back down at `1` and back up at `-1`, forming bands. Octave `i`
/// contributes its folded value times `gain^i`. Dividing the sum by the
/// total amplitude keeps the value between `-1` and `1`, up to rounding.
///
/// When `phase` is `0` and `strength` is at most `1`, no sample folds.
/// The result is `fbm_gradient_split` multiplied by `strength / b`, where
/// `b` is the maximum magnitude of a single octave.
///
/// The bound `b` is `sqrt(2) / 2`, about `0.7071`.
///
/// Increasing `strength` above `1` produces more, narrower bands. At its
/// largest possible magnitude, an octave has folded about `strength / 2`
/// times.
///
/// A `phase` of `0` leaves the bands unshifted. Each octave then contributes
/// zero wherever its sample is zero. Vary `phase` over time to move the
/// bands without changing their spacing. The pattern repeats every `4`
/// units of `phase`. Adding `2` to `phase` flips the sign of the result.
///
/// The value matches [`ping_pong_gradient_split`] up to rounding.
/// The gradient measures change per cell of `p`.
///
/// The value stays continuous across folds. A fold occurs when an octave's
/// scaled value reaches an odd integer, creating a sharp crease.
///
/// The gradient is undefined at a crease. The function returns the
/// gradient from one side of the crease.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Use `strength` from `0` to `1024` and `phase` from `-1024` to `1024`.
/// Rounding error in each octave grows in proportion to `strength`.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family ping_pong_gradient_split_grad
/// @variant dim=2d
@must_use
public fn ping_pong_gradient_split_grad_2d(
    p: Split_2d,
    seed: u32,
    octaves: u32,
    gain: f32,
    strength: f32,
    phase: f32,
) -> vec3f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec3f(0.0);
    }
    let scale = sqrt_2 * strength;
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var sum = 0.0;
    var frequency = 1.0;
    var gradient = vec2f(0.0);
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_2d(running);
            frequency *= 2.0;
        }
        let q = split_translate_2d(running, fractal_octave_offset_2d(seed, i));
        // This octave's noise, and its gradient per cell of `p`.
        let octave = gradient_noise_split_grad_2d(q, fractal_octave_seed(seed, i));
        let n = octave.x;
        let dn = frequency * octave.yz;

        let folded = ping_pong(scale * n + phase);
        sum += amplitude * folded.x;
        gradient += (amplitude * folded.y * scale) * dn;
        total += amplitude;
        amplitude *= gain;
    }
    return vec3f(sum, gradient) / total;
}

/// Returns ping-pong 3D fractal gradient noise at split coordinate `p`
/// for `seed`.
///
/// Each octave takes the same sample as [`fbm_gradient_split`], scales it
/// to a maximum magnitude of `strength`, then adds `phase`. The result
/// folds back down at `1` and back up at `-1`, forming bands. Octave `i`
/// contributes its folded value times `gain^i`. Dividing the sum by the
/// total amplitude keeps the value between `-1` and `1`, up to rounding.
///
/// When `phase` is `0` and `strength` is at most `1`, no sample folds.
/// The result is `fbm_gradient_split` multiplied by `strength / b`, where
/// `b` is the maximum magnitude of a single octave.
///
/// The bound `b` is `sqrt(3) / 2`, about `0.8660`.
///
/// Increasing `strength` above `1` produces more, narrower bands. At its
/// largest possible magnitude, an octave has folded about `strength / 2`
/// times.
///
/// A `phase` of `0` leaves the bands unshifted. Each octave then contributes
/// zero wherever its sample is zero. Vary `phase` over time to move the
/// bands without changing their spacing. The pattern repeats every `4`
/// units of `phase`. Adding `2` to `phase` flips the sign of the result.
///
/// The value stays continuous across folds. A fold occurs when an octave's
/// scaled value reaches an odd integer, creating a sharp crease.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Use `strength` from `0` to `1024` and `phase` from `-1024` to `1024`.
/// Rounding error in each octave grows in proportion to `strength`.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family ping_pong_gradient_split
/// @variant dim=3d
@must_use
public fn ping_pong_gradient_split_3d(
    p: Split_3d,
    seed: u32,
    octaves: u32,
    gain: f32,
    strength: f32,
    phase: f32,
) -> f32 {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return f32(0.0);
    }
    let scale = two_over_sqrt_3 * strength;
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var sum = 0.0;
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_3d(running);
        }
        let q = split_translate_3d(running, fractal_octave_offset_3d(seed, i));
        let n = gradient_noise_split_3d(q, fractal_octave_seed(seed, i));

        let folded = ping_pong(scale * n + phase);
        sum += amplitude * folded.x;
        total += amplitude;
        amplitude *= gain;
    }
    return sum / total;
}

/// Returns ping-pong 3D fractal gradient noise at split coordinate `p`
/// for `seed`, with its gradient as `(value, d/dx, d/dy, d/dz)`.
///
/// Each octave takes the same sample as [`fbm_gradient_split`], scales it
/// to a maximum magnitude of `strength`, then adds `phase`. The result
/// folds back down at `1` and back up at `-1`, forming bands. Octave `i`
/// contributes its folded value times `gain^i`. Dividing the sum by the
/// total amplitude keeps the value between `-1` and `1`, up to rounding.
///
/// When `phase` is `0` and `strength` is at most `1`, no sample folds.
/// The result is `fbm_gradient_split` multiplied by `strength / b`, where
/// `b` is the maximum magnitude of a single octave.
///
/// The bound `b` is `sqrt(3) / 2`, about `0.8660`.
///
/// Increasing `strength` above `1` produces more, narrower bands. At its
/// largest possible magnitude, an octave has folded about `strength / 2`
/// times.
///
/// A `phase` of `0` leaves the bands unshifted. Each octave then contributes
/// zero wherever its sample is zero. Vary `phase` over time to move the
/// bands without changing their spacing. The pattern repeats every `4`
/// units of `phase`. Adding `2` to `phase` flips the sign of the result.
///
/// The value matches [`ping_pong_gradient_split`] up to rounding.
/// The gradient measures change per cell of `p`.
///
/// The value stays continuous across folds. A fold occurs when an octave's
/// scaled value reaches an odd integer, creating a sharp crease.
///
/// The gradient is undefined at a crease. The function returns the
/// gradient from one side of the crease.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Use `strength` from `0` to `1024` and `phase` from `-1024` to `1024`.
/// Rounding error in each octave grows in proportion to `strength`.
///
/// Requires every `p.cell` component from `-2^(31 - n)` to `2^(31 - n) - 1`,
/// where `n` is the number of octaves summed, so every octave's cells stay in
/// the `i32` range. For 8 octaves that is `-2^23` to `2^23 - 1`.
///
/// @family ping_pong_gradient_split_grad
/// @variant dim=3d
@must_use
public fn ping_pong_gradient_split_grad_3d(
    p: Split_3d,
    seed: u32,
    octaves: u32,
    gain: f32,
    strength: f32,
    phase: f32,
) -> vec4f {
    let count = min(octaves, max_octaves);
    if count == 0u {
        return vec4f(0.0);
    }
    let scale = two_over_sqrt_3 * strength;
    var running = p;
    var amplitude = 1.0;
    var total = 0.0;
    var sum = 0.0;
    var frequency = 1.0;
    var gradient = vec3f(0.0);
    for(var i = 0u; i < count; i++) {
        // Double before each octave after the first, so the last isn't doubled.
        if i > 0u {
            running = split_double_3d(running);
            frequency *= 2.0;
        }
        let q = split_translate_3d(running, fractal_octave_offset_3d(seed, i));
        // This octave's noise, and its gradient per cell of `p`.
        let octave = gradient_noise_split_grad_3d(q, fractal_octave_seed(seed, i));
        let n = octave.x;
        let dn = frequency * octave.yzw;

        let folded = ping_pong(scale * n + phase);
        sum += amplitude * folded.x;
        gradient += (amplitude * folded.y * scale) * dn;
        total += amplitude;
        amplitude *= gain;
    }
    return vec4f(sum, gradient) / total;
}

/// Returns domain-warped fractal 2D gradient noise at split coordinate `p` for
/// `seed`: fBm sampled at a position moved by more fBm, for swirling, folded
/// patterns such as marble, smoke or eroded rock.
///
/// The position is first moved by `strength` times two fBm samples: one at `p`
/// shifted by `offset_x`, for the x displacement, and one at `p` shifted by
/// `offset_y`, for the y displacement. The result is [`fbm_gradient_split`]
/// at the moved position. All three samples use `seed`, `octaves` and `gain`;
/// pick offsets several cells apart, such as `(5.2, 1.3)` and `(-17.7, 9.2)`,
/// so the samples are unrelated. `strength` is in cells: each displacement is
/// at most `0.7071 * |strength|`. The result is at most `sqrt(2) / 2`, about
/// `0.7071`, in magnitude, up to rounding.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Requires, where `n` is the number of octaves summed:
/// - `|strength|` at most 2^20;
/// - every `p.cell` component, moved by up to `|offset_x| + 1`, by up to
///   `|offset_y| + 1`, and by up to `|strength| + 1`, still from `-2^(31 - n)`
///   to `2^(31 - n) - 1`, so every sample is within `fbm_gradient_split`'s
///   domain.
///
/// @family warp_gradient_split
/// @variant dim=2d
@must_use
public fn warp_gradient_split_2d(
    p: Split_2d,
    seed: u32,
    octaves: u32,
    gain: f32,
    strength: f32,
    offset_x: vec2f,
    offset_y: vec2f,
) -> f32 {
    let warp_x = fbm_gradient_split_2d(split_translate_2d(p, offset_x), seed, octaves, gain);
    let warp_y = fbm_gradient_split_2d(split_translate_2d(p, offset_y), seed, octaves, gain);
    return fbm_gradient_split_2d(
            split_translate_2d(p, strength * vec2f(warp_x, warp_y)),
            seed,
            octaves,
            gain,
        );
}

/// Returns domain-warped fractal 2D gradient noise at split coordinate `p` for
/// `seed`, with its gradient: `(value, d/dx, d/dy)`.
///
/// The value is the same as [`warp_gradient_split`] gives, up to rounding. The
/// gradient is the full analytic derivative per cell of `p`, by the chain
/// rule: it includes how the displacement changes with `p`.
///
/// The position is first moved by `strength` times two fBm samples: one at `p`
/// shifted by `offset_x`, for the x displacement, and one at `p` shifted by
/// `offset_y`, for the y displacement. The result is [`fbm_gradient_split`]
/// at the moved position. All three samples use `seed`, `octaves` and `gain`;
/// pick offsets several cells apart, such as `(5.2, 1.3)` and `(-17.7, 9.2)`,
/// so the samples are unrelated. `strength` is in cells: each displacement is
/// at most `0.7071 * |strength|`. The result is at most `sqrt(2) / 2`, about
/// `0.7071`, in magnitude, up to rounding.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Requires, where `n` is the number of octaves summed:
/// - `|strength|` at most 2^20;
/// - every `p.cell` component, moved by up to `|offset_x| + 1`, by up to
///   `|offset_y| + 1`, and by up to `|strength| + 1`, still from `-2^(31 - n)`
///   to `2^(31 - n) - 1`, so every sample is within `fbm_gradient_split`'s
///   domain.
///
/// @family warp_gradient_split_grad
/// @variant dim=2d
@must_use
public fn warp_gradient_split_grad_2d(
    p: Split_2d,
    seed: u32,
    octaves: u32,
    gain: f32,
    strength: f32,
    offset_x: vec2f,
    offset_y: vec2f,
) -> vec3f {
    let warp_x = fbm_split_sum_vec2f(split_translate_2d(p, offset_x), seed, octaves, gain);
    let warp_y = fbm_split_sum_vec2f(split_translate_2d(p, offset_y), seed, octaves, gain);
    let f = fbm_split_sum_vec2f(
            split_translate_2d(p, strength * vec2f(warp_x.x, warp_y.x)),
            seed,
            octaves,
            gain,
        );

    // The moved position is `p + strength * (warp_x, warp_y)`, so the gradient
    // by `p` is `f`'s own gradient plus `strength` times each displacement's
    // gradient, weighted by `f`'s rate of change along that displacement.
    return vec3f(f.x, f.yz + strength * (f.y * warp_x.yz + f.z * warp_y.yz));
}

/// Returns domain-warped fractal 3D gradient noise at split coordinate `p` for
/// `seed`: fBm sampled at a position moved by more fBm, for swirling, folded
/// patterns such as marble, smoke or eroded rock.
///
/// The position is first moved by `strength` times three fBm samples: at `p`
/// shifted by `offset_x`, `offset_y` and `offset_z`, for the x, y and z
/// displacements. The result is [`fbm_gradient_split`] at the moved
/// position.
/// All four samples use `seed`, `octaves` and `gain`; pick offsets several
/// cells apart, such as `(5.2, 1.3, 2.8)`, `(-17.7, 9.2, 4.1)` and
/// `(8.3, -2.8, -11.4)`, so the samples are unrelated. `strength` is in cells:
/// each displacement is at most `0.8660 * |strength|`. The result is at most
/// `sqrt(3) / 2`, about `0.8660`, in magnitude, up to rounding.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Requires, where `n` is the number of octaves summed:
/// - `|strength|` at most 2^20;
/// - every `p.cell` component, moved by up to `|offset_x| + 1`, by up to
///   `|offset_y| + 1`, by up to `|offset_z| + 1`, and by up to
///   `|strength| + 1`, still from `-2^(31 - n)` to `2^(31 - n) - 1`, so every
///   sample is within `fbm_gradient_split`'s domain.
///
/// @family warp_gradient_split
/// @variant dim=3d
@must_use
public fn warp_gradient_split_3d(
    p: Split_3d,
    seed: u32,
    octaves: u32,
    gain: f32,
    strength: f32,
    offset_x: vec3f,
    offset_y: vec3f,
    offset_z: vec3f,
) -> f32 {
    let warp_x = fbm_gradient_split_3d(split_translate_3d(p, offset_x), seed, octaves, gain);
    let warp_y = fbm_gradient_split_3d(split_translate_3d(p, offset_y), seed, octaves, gain);
    let warp_z = fbm_gradient_split_3d(split_translate_3d(p, offset_z), seed, octaves, gain);
    return fbm_gradient_split_3d(
            split_translate_3d(p, strength * vec3f(warp_x, warp_y, warp_z)),
            seed,
            octaves,
            gain,
        );
}

/// Returns domain-warped fractal 3D gradient noise at split coordinate `p` for
/// `seed`, with its gradient: `(value, d/dx, d/dy, d/dz)`.
///
/// The value is the same as [`warp_gradient_split`] gives, up to rounding. The
/// gradient is the full analytic derivative per cell of `p`, by the chain
/// rule: it includes how the displacement changes with `p`.
///
/// The position is first moved by `strength` times three fBm samples: at `p`
/// shifted by `offset_x`, `offset_y` and `offset_z`, for the x, y and z
/// displacements. The result is [`fbm_gradient_split`] at the moved
/// position.
/// All four samples use `seed`, `octaves` and `gain`; pick offsets several
/// cells apart, such as `(5.2, 1.3, 2.8)`, `(-17.7, 9.2, 4.1)` and
/// `(8.3, -2.8, -11.4)`, so the samples are unrelated. `strength` is in cells:
/// each displacement is at most `0.8660 * |strength|`. The result is at most
/// `sqrt(3) / 2`, about `0.8660`, in magnitude, up to rounding.
///
/// `octaves` sets how many octaves to sum: `0` gives `0`, and values above 24
/// count as 24. `gain` is the amplitude of each octave relative to the one
/// before, from `0` to `1`. It sets the Hurst exponent `H` by
/// `gain = 2^-H`: the usual `0.5` is `H = 1`, and larger `gain` is rougher.
///
/// Requires, where `n` is the number of octaves summed:
/// - `|strength|` at most 2^20;
/// - every `p.cell` component, moved by up to `|offset_x| + 1`, by up to
///   `|offset_y| + 1`, by up to `|offset_z| + 1`, and by up to
///   `|strength| + 1`, still from `-2^(31 - n)` to `2^(31 - n) - 1`, so every
///   sample is within `fbm_gradient_split`'s domain.
///
/// @family warp_gradient_split_grad
/// @variant dim=3d
@must_use
public fn warp_gradient_split_grad_3d(
    p: Split_3d,
    seed: u32,
    octaves: u32,
    gain: f32,
    strength: f32,
    offset_x: vec3f,
    offset_y: vec3f,
    offset_z: vec3f,
) -> vec4f {
    let warp_x = fbm_split_sum_vec3f(split_translate_3d(p, offset_x), seed, octaves, gain);
    let warp_y = fbm_split_sum_vec3f(split_translate_3d(p, offset_y), seed, octaves, gain);
    let warp_z = fbm_split_sum_vec3f(split_translate_3d(p, offset_z), seed, octaves, gain);
    let f = fbm_split_sum_vec3f(
            split_translate_3d(p, strength * vec3f(warp_x.x, warp_y.x, warp_z.x)),
            seed,
            octaves,
            gain,
        );

    // The moved position is `p + strength * (warp_x, warp_y, warp_z)`, so the
    // gradient by `p` is `f`'s own gradient plus `strength` times each
    // displacement's gradient, weighted by `f`'s rate of change along that
    // displacement.
    return vec4f(f.x, f.yzw + strength * (f.y * warp_x.yzw + f.z * warp_y.yzw + f.w * warp_z.yzw));
}

// Generated from src/shaders/math/complex.wesl.j2. Do not edit.
//! [Complex numbers](https://en.wikipedia.org/wiki/Complex_number) stored as `vec2f`: `x` is the real part and `y` the
//! imaginary part, so `vec2f(3.0, 4.0)` is 3 + 4i.
//!
//! A `mat2x2f`, `mat3x2f` or `mat4x2f` holds two, three or four complex numbers,
//! one per column, so `m[i]` is the number at index `i`. The
//! [`conj`](nibe_gpu::math::complex::complex_conj),
//! [`mul`](nibe_gpu::math::complex::complex_mul),
//! [`div`](nibe_gpu::math::complex::complex_div)
//! and [`abs`](nibe_gpu::math::complex::complex_abs) families work on each
//! column separately, [`complex_scale`]
//! multiplies every column by one complex number, and [`complex_dot`] is the
//! [Hermitian inner product](https://en.wikipedia.org/wiki/Sesquilinear_form) of two such matrices.
//!
//!  Beware that `a * b` on two `vec2f` values multiplies component by component, and on two matrices is a
//! real matrix product; use [`complex_mul`] for complex products. `dot(z, z)` is |z|².
//!
//! Angles are in [radians](https://en.wikipedia.org/wiki/Radian). [`complex_arg`] returns an angle from -π to π, and
//! [`complex_log`], [`complex_sqrt`] and [`complex_pow`] return [principal values](https://en.wikipedia.org/wiki/Principal_value), with
//! the [branch cut](https://en.wikipedia.org/wiki/Branch_point#Branch_cuts) along the negative real axis.
//!
//! [`complex_root_of_unity`] gives the [twiddle factors](https://en.wikipedia.org/wiki/Twiddle_factor) of a [Fourier transform](https://en.wikipedia.org/wiki/Discrete_Fourier_transform).
//! For powers of two, [`complex_root_of_unity_pow2`] gives faster, more accurate rotations.
//!
//! ```wesl
//! import nibe_gpu::math::complex::{complex_conj_vec2f, complex_mul_vec2f, complex_root_of_unity};
//!
//! // One term of a forward discrete Fourier transform of size `n`:
//! // sample `x` at index `j`, weighted for output bin `k`.
//! fn dft_term(x: vec2f, j: u32, k: u32, n: u32) -> vec2f {
//!     // `j * k` may wrap past 2^32; for a power-of-two `n` that leaves the
//!     // twiddle factor unchanged.
//!     let twiddle = complex_conj_vec2f(complex_root_of_unity(j * k, n));
//!     return complex_mul_vec2f(x, twiddle);
//! }
//! ```

import nibe_gpu::math::consts::{frac_1_sqrt_2, pi};
import nibe_gpu::math::float::stable::{hypot_f32, hypot_vec2f, hypot_vec3f, hypot_vec4f, log1p_f32};
import nibe_gpu::math::integer::division::div_floor_u32;

// The smallest normal `f32`, 2^-126.
const min_normal = 1.1754943508222875e-38;

// 2^126, the largest divisor for which WGSL bounds the accuracy of division.
const max_divisor = 85070591730234615865843651857942052864.0;

/// Returns the complex conjugate: the imaginary part negated.
///
/// @family complex_conj
/// @variant type=vec2f
@must_use public fn complex_conj_vec2f(z: vec2f) -> vec2f {
    let z_re = z.x;
    let z_im = z.y;
    return vec2f(z_re, -z_im);
}

/// Returns the complex conjugate: the imaginary part negated.
///
/// Works on each column separately; every requirement and bound applies to
/// each column.
///
/// @family complex_conj
/// @variant type=mat2x2f
@must_use public fn complex_conj_mat2x2f(z: mat2x2f) -> mat2x2f {
    let z_parts = transpose(z);
    let z_re = z_parts[0];
    let z_im = z_parts[1];
    return transpose(
            mat2x2f(
                z_re,
                -z_im,
            ),
        );
}

/// Returns the complex conjugate: the imaginary part negated.
///
/// Works on each column separately; every requirement and bound applies to
/// each column.
///
/// @family complex_conj
/// @variant type=mat3x2f
@must_use public fn complex_conj_mat3x2f(z: mat3x2f) -> mat3x2f {
    let z_parts = transpose(z);
    let z_re = z_parts[0];
    let z_im = z_parts[1];
    return transpose(mat2x3f(z_re, -z_im));
}

/// Returns the complex conjugate: the imaginary part negated.
///
/// Works on each column separately; every requirement and bound applies to
/// each column.
///
/// @family complex_conj
/// @variant type=mat4x2f
@must_use public fn complex_conj_mat4x2f(z: mat4x2f) -> mat4x2f {
    let z_parts = transpose(z);
    let z_re = z_parts[0];
    let z_im = z_parts[1];
    return transpose(mat2x4f(z_re, -z_im));
}

/// Returns the complex product `a * b`.
///
/// Each component of the result is within a few [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) of the larger of its two
/// products. When those products nearly cancel, the relative error of that
/// component can be large.
///
/// @family complex_mul
/// @variant type=vec2f
@must_use public fn complex_mul_vec2f(a: vec2f, b: vec2f) -> vec2f {
    let a_re = a.x;
    let a_im = a.y;

    let b_re = b.x;
    let b_im = b.y;
    return vec2f(a_re * b_re - a_im * b_im, a_re * b_im + a_im * b_re);
}

/// Returns the complex product `a * b`.
///
/// Works on each column separately; every requirement and bound applies to
/// each column.
///
/// Each component of the result is within a few [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) of the larger of its two
/// products. When those products nearly cancel, the relative error of that
/// component can be large.
///
/// @family complex_mul
/// @variant type=mat2x2f
@must_use public fn complex_mul_mat2x2f(a: mat2x2f, b: mat2x2f) -> mat2x2f {
    let a_parts = transpose(a);
    let a_re = a_parts[0];
    let a_im = a_parts[1];

    let b_parts = transpose(b);
    let b_re = b_parts[0];
    let b_im = b_parts[1];
    return transpose(
            mat2x2f(
                a_re * b_re - a_im * b_im,
                a_re * b_im + a_im * b_re,
            ),
        );
}

/// Returns the complex product `a * b`.
///
/// Works on each column separately; every requirement and bound applies to
/// each column.
///
/// Each component of the result is within a few [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) of the larger of its two
/// products. When those products nearly cancel, the relative error of that
/// component can be large.
///
/// @family complex_mul
/// @variant type=mat3x2f
@must_use public fn complex_mul_mat3x2f(a: mat3x2f, b: mat3x2f) -> mat3x2f {
    let a_parts = transpose(a);
    let a_re = a_parts[0];
    let a_im = a_parts[1];

    let b_parts = transpose(b);
    let b_re = b_parts[0];
    let b_im = b_parts[1];
    return transpose(mat2x3f(a_re * b_re - a_im * b_im, a_re * b_im + a_im * b_re));
}

/// Returns the complex product `a * b`.
///
/// Works on each column separately; every requirement and bound applies to
/// each column.
///
/// Each component of the result is within a few [ULP](https://en.wikipedia.org/wiki/Unit_in_the_last_place) of the larger of its two
/// products. When those products nearly cancel, the relative error of that
/// component can be large.
///
/// @family complex_mul
/// @variant type=mat4x2f
@must_use public fn complex_mul_mat4x2f(a: mat4x2f, b: mat4x2f) -> mat4x2f {
    let a_parts = transpose(a);
    let a_re = a_parts[0];
    let a_im = a_parts[1];

    let b_parts = transpose(b);
    let b_re = b_parts[0];
    let b_im = b_parts[1];
    return transpose(mat2x4f(a_re * b_re - a_im * b_im, a_re * b_im + a_im * b_re));
}

/// Returns the complex quotient `a / b`.
///
/// Avoids the overflow and underflow of the textbook formula, which divides by
/// |b|²: dividing by values near 1e20 or 1e-20 works.
///
/// Requires nonzero `b` whose larger component magnitude is at most 2^124,
/// components of `a` below 2^126 in magnitude,
/// and a quotient whose components are finite.
///
/// Each component of the result is within a few ULP of |a| / |b| of the exact
/// value when the larger component magnitude of `a` is zero or at least
/// 2^-100, and that of `b` is at least 2^-100. Below that, underflow
/// can add error.
///
/// @family complex_div
/// @variant type=vec2f
@must_use public fn complex_div_vec2f(a: vec2f, b: vec2f) -> vec2f {
    let a_re = a.x;
    let a_im = a.y;

    let b_re = b.x;
    let b_im = b.y;

    // Divide through by the larger component of `b`, so the ratio of the
    // smaller to the larger is at most 1 in magnitude (Smith's algorithm).
    let swap = abs(b_im) > abs(b_re);
    let larger = select(b_re, b_im, swap);
    let smaller = select(b_im, b_re, swap);
    let ratio = smaller / larger;
    let scaled_denominator = larger + smaller * ratio;

    // With the parts of `a` swapped to match, both cases share one formula;
    // the imaginary part changes sign where `b`'s parts were swapped.
    let p_re = select(a_re, a_im, swap);
    let p_im = select(a_im, a_re, swap);
    let real = (p_re + p_im * ratio) / scaled_denominator;
    let imaginary = (p_im - p_re * ratio) / scaled_denominator;
    return vec2f(real, select(imaginary, -imaginary, swap));
}

/// Returns the complex quotient `a / b`.
///
/// Works on each column separately; every requirement and bound applies to
/// each column.
///
/// Avoids the overflow and underflow of the textbook formula, which divides by
/// |b|²: dividing by values near 1e20 or 1e-20 works.
///
/// Requires nonzero `b` whose larger component magnitude is at most 2^124,
/// components of `a` below 2^126 in magnitude,
/// and a quotient whose components are finite.
///
/// Each component of the result is within a few ULP of |a| / |b| of the exact
/// value when the larger component magnitude of `a` is zero or at least
/// 2^-100, and that of `b` is at least 2^-100. Below that, underflow
/// can add error.
///
/// @family complex_div
/// @variant type=mat2x2f
@must_use public fn complex_div_mat2x2f(a: mat2x2f, b: mat2x2f) -> mat2x2f {
    let a_parts = transpose(a);
    let a_re = a_parts[0];
    let a_im = a_parts[1];

    let b_parts = transpose(b);
    let b_re = b_parts[0];
    let b_im = b_parts[1];

    // Divide through by the larger component of `b`, so the ratio of the
    // smaller to the larger is at most 1 in magnitude (Smith's algorithm).
    let swap = abs(b_im) > abs(b_re);
    let larger = select(b_re, b_im, swap);
    let smaller = select(b_im, b_re, swap);
    let ratio = smaller / larger;
    let scaled_denominator = larger + smaller * ratio;

    // With the parts of `a` swapped to match, both cases share one formula;
    // the imaginary part changes sign where `b`'s parts were swapped.
    let p_re = select(a_re, a_im, swap);
    let p_im = select(a_im, a_re, swap);
    let real = (p_re + p_im * ratio) / scaled_denominator;
    let imaginary = (p_im - p_re * ratio) / scaled_denominator;
    return transpose(
            mat2x2f(
                real,
                select(imaginary, -imaginary, swap),
            ),
        );
}

/// Returns the complex quotient `a / b`.
///
/// Works on each column separately; every requirement and bound applies to
/// each column.
///
/// Avoids the overflow and underflow of the textbook formula, which divides by
/// |b|²: dividing by values near 1e20 or 1e-20 works.
///
/// Requires nonzero `b` whose larger component magnitude is at most 2^124,
/// components of `a` below 2^126 in magnitude,
/// and a quotient whose components are finite.
///
/// Each component of the result is within a few ULP of |a| / |b| of the exact
/// value when the larger component magnitude of `a` is zero or at least
/// 2^-100, and that of `b` is at least 2^-100. Below that, underflow
/// can add error.
///
/// @family complex_div
/// @variant type=mat3x2f
@must_use public fn complex_div_mat3x2f(a: mat3x2f, b: mat3x2f) -> mat3x2f {
    let a_parts = transpose(a);
    let a_re = a_parts[0];
    let a_im = a_parts[1];

    let b_parts = transpose(b);
    let b_re = b_parts[0];
    let b_im = b_parts[1];

    // Divide through by the larger component of `b`, so the ratio of the
    // smaller to the larger is at most 1 in magnitude (Smith's algorithm).
    let swap = abs(b_im) > abs(b_re);
    let larger = select(b_re, b_im, swap);
    let smaller = select(b_im, b_re, swap);
    let ratio = smaller / larger;
    let scaled_denominator = larger + smaller * ratio;

    // With the parts of `a` swapped to match, both cases share one formula;
    // the imaginary part changes sign where `b`'s parts were swapped.
    let p_re = select(a_re, a_im, swap);
    let p_im = select(a_im, a_re, swap);
    let real = (p_re + p_im * ratio) / scaled_denominator;
    let imaginary = (p_im - p_re * ratio) / scaled_denominator;
    return transpose(mat2x3f(real, select(imaginary, -imaginary, swap)));
}

/// Returns the complex quotient `a / b`.
///
/// Works on each column separately; every requirement and bound applies to
/// each column.
///
/// Avoids the overflow and underflow of the textbook formula, which divides by
/// |b|²: dividing by values near 1e20 or 1e-20 works.
///
/// Requires nonzero `b` whose larger component magnitude is at most 2^124,
/// components of `a` below 2^126 in magnitude,
/// and a quotient whose components are finite.
///
/// Each component of the result is within a few ULP of |a| / |b| of the exact
/// value when the larger component magnitude of `a` is zero or at least
/// 2^-100, and that of `b` is at least 2^-100. Below that, underflow
/// can add error.
///
/// @family complex_div
/// @variant type=mat4x2f
@must_use public fn complex_div_mat4x2f(a: mat4x2f, b: mat4x2f) -> mat4x2f {
    let a_parts = transpose(a);
    let a_re = a_parts[0];
    let a_im = a_parts[1];

    let b_parts = transpose(b);
    let b_re = b_parts[0];
    let b_im = b_parts[1];

    // Divide through by the larger component of `b`, so the ratio of the
    // smaller to the larger is at most 1 in magnitude (Smith's algorithm).
    let swap = abs(b_im) > abs(b_re);
    let larger = select(b_re, b_im, swap);
    let smaller = select(b_im, b_re, swap);
    let ratio = smaller / larger;
    let scaled_denominator = larger + smaller * ratio;

    // With the parts of `a` swapped to match, both cases share one formula;
    // the imaginary part changes sign where `b`'s parts were swapped.
    let p_re = select(a_re, a_im, swap);
    let p_im = select(a_im, a_re, swap);
    let real = (p_re + p_im * ratio) / scaled_denominator;
    let imaginary = (p_im - p_re * ratio) / scaled_denominator;
    return transpose(mat2x4f(real, select(imaginary, -imaginary, swap)));
}

/// Returns |z|, the distance of `z` from zero.
///
/// Not the same as WGSL's `abs(z)`, which returns the absolute value of each
/// component separately.
///
/// Avoids overflow and underflow from squaring very large or
/// very small components. This is
/// [`hypot`](nibe_gpu::math::float::stable::hypot) from
/// `nibe_gpu::math::float::stable` applied to the real and imaginary parts; its requirements, accuracy and
/// known issue apply.
///
/// @family complex_abs
/// @variant type=vec2f
@must_use public fn complex_abs_vec2f(z: vec2f) -> f32 {
    let z_re = z.x;
    let z_im = z.y;
    return hypot_f32(z_re, z_im);
}

/// Returns |z|, the distance of `z` from zero, for each column.
///
/// Avoids overflow and underflow from squaring very large or
/// very small components. This is
/// [`hypot`](nibe_gpu::math::float::stable::hypot) from
/// `nibe_gpu::math::float::stable` applied to the real and imaginary parts; its requirements, accuracy and
/// known issue apply.
///
/// @family complex_abs
/// @variant type=mat2x2f
@must_use public fn complex_abs_mat2x2f(z: mat2x2f) -> vec2f {
    let z_parts = transpose(z);
    let z_re = z_parts[0];
    let z_im = z_parts[1];
    return hypot_vec2f(z_re, z_im);
}

/// Returns |z|, the distance of `z` from zero, for each column.
///
/// Avoids overflow and underflow from squaring very large or
/// very small components. This is
/// [`hypot`](nibe_gpu::math::float::stable::hypot) from
/// `nibe_gpu::math::float::stable` applied to the real and imaginary parts; its requirements, accuracy and
/// known issue apply.
///
/// @family complex_abs
/// @variant type=mat3x2f
@must_use public fn complex_abs_mat3x2f(z: mat3x2f) -> vec3f {
    let z_parts = transpose(z);
    let z_re = z_parts[0];
    let z_im = z_parts[1];
    return hypot_vec3f(z_re, z_im);
}

/// Returns |z|, the distance of `z` from zero, for each column.
///
/// Avoids overflow and underflow from squaring very large or
/// very small components. This is
/// [`hypot`](nibe_gpu::math::float::stable::hypot) from
/// `nibe_gpu::math::float::stable` applied to the real and imaginary parts; its requirements, accuracy and
/// known issue apply.
///
/// @family complex_abs
/// @variant type=mat4x2f
@must_use public fn complex_abs_mat4x2f(z: mat4x2f) -> vec4f {
    let z_parts = transpose(z);
    let z_re = z_parts[0];
    let z_im = z_parts[1];
    return hypot_vec4f(z_re, z_im);
}

/// Returns every column of `m` multiplied by the complex number `w`.
///
/// Each component of the result is within a few ULP of the larger of its two
/// products. When those products nearly cancel, the relative error of that
/// component can be large.
///
/// @family complex_scale
/// @variant type=mat2x2f
@must_use public fn complex_scale_mat2x2f(m: mat2x2f, w: vec2f) -> mat2x2f {
    return complex_to_real_matrix(w) * m;
}

/// Returns every column of `m` multiplied by the complex number `w`.
///
/// Each component of the result is within a few ULP of the larger of its two
/// products. When those products nearly cancel, the relative error of that
/// component can be large.
///
/// @family complex_scale
/// @variant type=mat3x2f
@must_use public fn complex_scale_mat3x2f(m: mat3x2f, w: vec2f) -> mat3x2f {
    return complex_to_real_matrix(w) * m;
}

/// Returns every column of `m` multiplied by the complex number `w`.
///
/// Each component of the result is within a few ULP of the larger of its two
/// products. When those products nearly cancel, the relative error of that
/// component can be large.
///
/// @family complex_scale
/// @variant type=mat4x2f
@must_use public fn complex_scale_mat4x2f(m: mat4x2f, w: vec2f) -> mat4x2f {
    return complex_to_real_matrix(w) * m;
}

/// Returns the Hermitian inner product of `a` and `b`: the sum over columns of
/// [`complex_conj_vec2f(a[i])`](nibe_gpu::math::complex::complex_conj_vec2f)
/// times `b[i]`.
///
/// `complex_dot` of a matrix with itself is, mathematically, the sum of the
/// squared magnitudes of its columns, with a zero imaginary part. The computed
/// imaginary part may differ from zero by the rounding error below.
///
/// Each component of the result is within a few ULP of the sum of the
/// magnitudes of the products it adds. When those products nearly cancel, the
/// relative error can be large.
///
/// @family complex_dot
/// @variant type=mat2x2f
@must_use public fn complex_dot_mat2x2f(a: mat2x2f, b: mat2x2f) -> vec2f {
    let a_parts = transpose(a);
    let a_re = a_parts[0];
    let a_im = a_parts[1];

    let b_parts = transpose(b);
    let b_re = b_parts[0];
    let b_im = b_parts[1];
    return vec2f(dot(a_re, b_re) + dot(a_im, b_im), dot(a_re, b_im) - dot(a_im, b_re));
}

/// Returns the Hermitian inner product of `a` and `b`: the sum over columns of
/// [`complex_conj_vec2f(a[i])`](nibe_gpu::math::complex::complex_conj_vec2f)
/// times `b[i]`.
///
/// `complex_dot` of a matrix with itself is, mathematically, the sum of the
/// squared magnitudes of its columns, with a zero imaginary part. The computed
/// imaginary part may differ from zero by the rounding error below.
///
/// Each component of the result is within a few ULP of the sum of the
/// magnitudes of the products it adds. When those products nearly cancel, the
/// relative error can be large.
///
/// @family complex_dot
/// @variant type=mat3x2f
@must_use public fn complex_dot_mat3x2f(a: mat3x2f, b: mat3x2f) -> vec2f {
    let a_parts = transpose(a);
    let a_re = a_parts[0];
    let a_im = a_parts[1];

    let b_parts = transpose(b);
    let b_re = b_parts[0];
    let b_im = b_parts[1];
    return vec2f(dot(a_re, b_re) + dot(a_im, b_im), dot(a_re, b_im) - dot(a_im, b_re));
}

/// Returns the Hermitian inner product of `a` and `b`: the sum over columns of
/// [`complex_conj_vec2f(a[i])`](nibe_gpu::math::complex::complex_conj_vec2f)
/// times `b[i]`.
///
/// `complex_dot` of a matrix with itself is, mathematically, the sum of the
/// squared magnitudes of its columns, with a zero imaginary part. The computed
/// imaginary part may differ from zero by the rounding error below.
///
/// Each component of the result is within a few ULP of the sum of the
/// magnitudes of the products it adds. When those products nearly cancel, the
/// relative error can be large.
///
/// @family complex_dot
/// @variant type=mat4x2f
@must_use public fn complex_dot_mat4x2f(a: mat4x2f, b: mat4x2f) -> vec2f {
    let a_parts = transpose(a);
    let a_re = a_parts[0];
    let a_im = a_parts[1];

    let b_parts = transpose(b);
    let b_re = b_parts[0];
    let b_im = b_parts[1];
    return vec2f(dot(a_re, b_re) + dot(a_im, b_im), dot(a_re, b_im) - dot(a_im, b_re));
}

/// Returns the complex reciprocal `1 / z`.
///
/// Requires `z` whose larger component magnitude is from 2^-100 to 2^124.
/// Each component of the result is within a few ULP
/// of 1 / |z| of the exact value.
@must_use public fn complex_recip(z: vec2f) -> vec2f {
    return complex_div_vec2f(vec2f(1.0, 0.0), z);
}

/// Returns the argument of `z`, its angle from the positive real axis, in
/// radians from -π to π.
///
/// A negative real `z` returns π or -π: an imaginary part of zero may be
/// treated as either sign.
///
/// The error is at most 4096 ULP of the angle between `z` and the nearest axis
/// (at most π/4), which is the bound WGSL gives `atan`, plus a few multiples of
/// 2^-24 radians. That is at most about 2.5e-4 radians.
@must_use public fn complex_arg(z: vec2f) -> f32 {
    // Reduce to `atan` of a ratio in [0, 1]. WGSL bounds the accuracy of `atan`
    // for every input.
    let ax = abs(z.x);
    let ay = abs(z.y);
    let larger = max(ax, ay);
    let usable = larger >= min_normal;

    // Scale very large inputs by 1/4, exactly, so the divisor stays in the
    // range where WGSL bounds the accuracy of division.
    let scale = select(1.0, 0.25, larger > max_divisor);
    let ratio = (min(ax, ay) * scale) / select(1.0, larger * scale, usable);
    let reduced = atan(ratio);

    // Map the reduced angle to the first quadrant, then to the quadrant of `z`.
    let first_quadrant = select(0.5 * pi - reduced, reduced, ay <= ax);
    let upper_half = select(first_quadrant, pi - first_quadrant, z.x < 0.0);
    let angle = select(upper_half, -upper_half, z.y < 0.0);
    return select(0.0, angle, usable);
}

/// Returns the unit complex number at `angle` radians, `vec2f(cos(angle),
/// sin(angle))`.
///
/// WGSL bounds the error of `sin` and `cos` to 2^-11 for angles
/// from -π to π, and gives no bound outside that range.
/// For the angles of a Fourier transform, [`complex_root_of_unity`]
/// gives each component to within about 2^-21 of its exact value.
@must_use public fn complex_from_angle(angle: f32) -> vec2f {
    return vec2f(cos(angle), sin(angle));
}

/// Returns the complex number with magnitude `r` at `angle` radians,
/// `r * vec2f(cos(angle), sin(angle))`.
///
/// A negative `r` points the opposite way.
///
/// Requires an `angle` from -π to π for the accuracy bound: each component is
/// within about 2^-11 times |r| of the exact value, from WGSL's bound for `sin`
/// and `cos`.
@must_use public fn complex_from_polar(r: f32, angle: f32) -> vec2f {
    return r * complex_from_angle(angle);
}

/// Returns `z` as a 2×2 real matrix, with columns `(z.x, z.y)` and
/// `(-z.y, z.x)`.
///
/// Multiplying the matrix by a `vec2f` gives
/// [`complex_mul_vec2f(z, v)`](nibe_gpu::math::complex::complex_mul_vec2f), and
/// multiplying it by a matrix of complex numbers gives
/// [`complex_scale(m, z)`](nibe_gpu::math::complex::complex_scale).
/// For a unit `z` it is the rotation matrix for the angle
/// [`complex_arg(z)`](nibe_gpu::math::complex::complex_arg).
@must_use public fn complex_to_real_matrix(z: vec2f) -> mat2x2f {
    return mat2x2f(
            z,
            vec2f(-z.y, z.x),
        );
}

/// Returns [`e`](nibe_gpu::math::consts::e) raised to the complex power `z`:
/// `exp(z.x)` times the unit complex number at `z.y` radians.
///
/// Requires `z.x` no larger than 88, so that `exp(z.x)` stays finite. For
/// `z.x` from -87 to 88 and `z.y` from -π to π, each component is within about
/// 2^-10 times `exp(z.x)` of the exact value, from WGSL's bounds for `exp`,
/// `sin` and `cos`; outside those ranges there is no bound.
@must_use public fn complex_exp(z: vec2f) -> vec2f {
    return exp(z.x) * complex_from_angle(z.y);
}

/// Returns the principal natural logarithm of `z`: `log(|z|)` as the real part
/// and [`complex_arg(z)`](nibe_gpu::math::complex::complex_arg) as the
/// imaginary part.
///
/// Requires a nonzero `z`.
///
/// Accuracy:
///
/// - The imaginary part has the accuracy of [`complex_arg`], under the same
///   conditions.
/// - For |z| from 0.5 to 2, the real part's absolute error is at most about
///   2^-20.
/// - In that range, when the larger component magnitude is at least 1, the
///   real part also has a relative error of at most about 2^-19. A real part
///   below 2^-100 in magnitude may lose that accuracy or be flushed to zero.
/// - For other |z|, the real part's relative error is at most about 2^-19.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled. The compiler may fuse or reorder the arithmetic, so the documented
/// accuracy is not guaranteed. See
/// [known issues](../known_issues.md#fast-math-on-metal).
@must_use public fn complex_log(z: vec2f) -> vec2f {
    let magnitude = complex_abs_vec2f(z);

    // Near the unit circle, `log(|z|)` loses the digits of a result close to
    // zero. Take half of `log1p(|z|² - 1)` instead, with `|z|² - 1` formed as
    // `(m - 1)(m + 1) + s²` from the larger and smaller component magnitudes.
    // Clamp them to keep this finite even when its result is not selected.
    let ax = abs(z.x);
    let ay = abs(z.y);
    let larger = min(max(ax, ay), 2.0);
    let smaller = min(min(ax, ay), 2.0);
    let squared_minus_one = (larger - 1.0) * (larger + 1.0) + smaller * smaller;
    let near_real = 0.5 * log1p_f32(max(squared_minus_one, -0.75));

    // Elsewhere the logarithm of the magnitude is accurate.
    let far_real = log(max(magnitude, min_normal));
    let is_near = (magnitude >= 0.5) & (magnitude <= 2.0);
    return vec2f(select(far_real, near_real, is_near), complex_arg(z));
}

/// Returns the principal square root of `z`, the root whose real part is not
/// negative. Returns zero for zero.
///
/// On the negative real axis the result is +i·sqrt(|z.x|), for either sign of
/// a zero imaginary part.
///
/// Each component of the result is within a relative error of about 2^-19 of
/// the magnitude of the result.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled. The compiler may fuse or reorder the arithmetic, so the documented
/// accuracy is not guaranteed. See
/// [known issues](../known_issues.md#fast-math-on-metal).
@must_use public fn complex_sqrt(z: vec2f) -> vec2f {
    // `t` is the larger component of the root, in magnitude: the real part for
    // `z.x >= 0`, otherwise the imaginary part. Halving each term before adding
    // keeps the sum finite.
    let t = sqrt(0.5 * abs(z.x) + 0.5 * complex_abs_vec2f(z));
    let other = abs(z.y) / (2.0 * max(t, min_normal));

    // The imaginary part takes the sign of `z.y`.
    let right_half = vec2f(t, select(other, -other, z.y < 0.0));
    let left_half = vec2f(other, select(t, -t, z.y < 0.0));
    let root = select(right_half, left_half, z.x < 0.0);
    return select(root, vec2f(0.0), t == 0.0);
}

/// Returns the principal value of `z` raised to the real power `p`,
/// [`complex_exp(p * complex_log(z))`](nibe_gpu::math::complex::complex_exp).
///
/// Returns zero for zero `z` with positive `p`. Otherwise requires the input
/// domain of [`complex_log`], and both components of `p * complex_log(z)` to be
/// finite, with the real part no larger than 88.
///
/// The error grows with |p|: relative to |z|^p, each component is within about
/// 2^-10 plus |p| times the absolute error of `complex_log(z)`. The bound
/// requires the real part of `p * complex_log(z)` to be at least -87, and
/// |p · complex_arg(z)| to be at most π.
///
/// Known issue: on Metal through wgpu, shaders are compiled with fast math
/// enabled. The compiler may fuse or reorder the arithmetic, so the documented
/// accuracy is not guaranteed. See
/// [known issues](../known_issues.md#fast-math-on-metal).
@must_use public fn complex_pow(z: vec2f, p: f32) -> vec2f {
    // Substitute 1 for zero so the logarithm stays finite, then return zero.
    let is_zero = all(z == vec2f(0.0));
    let safe = select(z, vec2f(1.0, 0.0), is_zero);
    let power = complex_exp(p * complex_log(safe));
    return select(power, vec2f(0.0), is_zero);
}

/// Returns the complex number that rotates a value counterclockwise by
/// `k` steps when you multiply by it. A full turn has `n` equal steps,
/// so the angle is $`2\pi k / n`$ radians.
///
/// Choose `n` from 1 to 2^29. Any `k` is valid. Steps wrap modulo `n`.
/// For a forward Fourier transform, use [`complex_conj_vec2f`] on the
/// result to rotate clockwise.
///
/// At multiples of a quarter turn, each component is exactly 0, 1 or -1.
/// Otherwise each component is within about 2^-21 of its exact value.
///
/// For powers of two, [`complex_root_of_unity_pow2`] is faster and
/// slightly more accurate.
@must_use public fn complex_root_of_unity(k: u32, n: u32) -> vec2f {
    // Discard whole turns, then find which eighth of the circle contains
    // the angle. Using `div_floor_u32` avoids a division bug on Apple Silicon.
    let wrapped = k - div_floor_u32(k, n) * n;
    let eighths = 8u * wrapped;
    let octant = div_floor_u32(eighths, n);
    let remainder = eighths - octant * n;

    // Measure from the nearest axis, counting backwards in odd octants.
    // Set the endpoints exactly before rounding can affect the quotient.
    let steps = select(remainder, n - remainder, (octant & 1u) == 1u);
    let at_end = steps == 0u || steps == n;
    let fraction = select(f32(steps) / f32(n), f32(steps != 0u), at_end);
    return unit_in_octant(octant, fraction);
}

/// Returns the complex number for a counterclockwise rotation of `k`
/// equal steps around the unit circle. Pass the exponent `log2_n` from
/// 0 to 31. A full turn has $`N = 2^{\mathtt{log2\_n}}`$ steps, so the
/// angle is $`2\pi k / N`$ radians. Any `k` is valid and wraps modulo $`N`$.
///
/// This is a faster version of [`complex_root_of_unity`] for powers of two.
/// For a 1024-point transform, use `complex_root_of_unity_pow2(k, 10u)`.
/// Take the [conjugate](nibe_gpu::math::complex::complex_conj_vec2f) for
/// the forward direction.
///
/// At multiples of a quarter turn, each component is exactly 0, 1 or -1.
/// Otherwise each component is within about 2^-22 of its exact value.
@must_use public fn complex_root_of_unity_pow2(k: u32, log2_n: u32) -> vec2f {
    // Encode a full turn as 2^32 steps so whole turns wrap away. Split
    // the shift to avoid shifting by 32 when `log2_n` is zero.
    let turn = (k << (31u - log2_n)) << 1u;
    let octant = turn >> 29u;
    let remainder = turn & 0x1fffffffu;

    // Count from the nearest axis. Each octant spans 2^29 steps, so
    // multiplying by 2^-29 gives the fraction of the octant travelled.
    let steps = select(remainder, 0x20000000u - remainder, (octant & 1u) == 1u);
    return unit_in_octant(octant, f32(steps) * 1.862645149230957e-9);
}

// Returns a point on the unit circle in octant 0 through 7. Each octant
// covers an eighth of a turn. Its `fraction` runs from 0 on the axis to
// 1 on the diagonal.
@must_use fn unit_in_octant(octant: u32, fraction: f32) -> vec2f {
    // Approximate cosine and sine for angles from 0 to π/4. Over this
    // interval the first omitted Taylor terms are smaller than 2^-28.
    const q = 0.25 * pi;
    const q2 = q * q;
    let square = fraction * fraction;
    let cosine = 1.0
        + square
        * (-q2 / 2.0
            + square
            * (q2 * q2 / 24.0
                + square
                * (-q2 * q2 * q2 / 720.0
                    + square
                    * (q2 * q2 * q2 * q2 / 40320.0
                        + square * (-q2 * q2 * q2 * q2 * q2 / 3628800.0)))));
    let sine = fraction
        * (q
            + square
            * (-q * q2 / 6.0
                + square
                * (q * q2 * q2 / 120.0
                    + square
                    * (-q * q2 * q2 * q2 / 5040.0 + square * (q * q2 * q2 * q2 * q2 / 362880.0)))));
    let in_octant = select(vec2f(cosine, sine), vec2f(frac_1_sqrt_2), fraction == 1.0);

    // Reflect across the diagonal to reach the second half of a quadrant.
    let in_quarter = select(in_octant, in_octant.yx, (octant & 1u) == 1u);

    // Rotate into the requested quadrant by adding whole quarter turns.
    let quarter = octant >> 1u;
    let turned_once = select(in_quarter, vec2f(-in_quarter.y, in_quarter.x), (quarter & 1u) == 1u);
    return select(turned_once, -turned_once, quarter >= 2u);
}

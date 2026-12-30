// Generated from src/shaders/math/polynomial.wesl.j2. Do not edit.
//! Real roots of quadratic and cubic polynomials.
//!
//! [`quadratic_roots`] and [`cubic_roots`] return how many real roots there are,
//! and the roots in ascending order. The leading coefficient can be zero, so the
//! same call also solves polynomials of lower degree.
//!
//! ```wesl
//! import nibe_gpu::math::polynomial::quadratic_roots;
//!
//! // The first time at or after zero when an object thrown upwards from
//! // `height` at `speed` hits the ground, or -1 if it never does.
//! fn landing_time(height: f32, speed: f32, gravity: f32) -> f32 {
//!     let hits = quadratic_roots(-0.5 * gravity, speed, height);
//!     for (var i = 0u; i < hits.count; i++) {
//!         if (hits.roots[i] >= 0.0) {
//!             return hits.roots[i];
//!         }
//!     }
//!     return -1.0;
//! }
//! ```
//!
//! ### Repeated roots
//!
//! A root that occurs twice is counted and returned twice, and a triple root
//! three times. A quadratic whose curve just touches zero therefore has a
//! `count` of `2`.
//!
//! Rounding a coefficient can split a repeated root into nearby roots, or remove
//! it. The functions favour keeping it: when a change of a few ULP to the
//! coefficients would give a repeated root, they may return one, even if the
//! exact polynomial has no real root there. In the same way, roots that are
//! distinct but very close can come back as equal ones.
//!
//! ### Accuracy
//!
//! Each returned root is an exact root of a polynomial whose coefficients differ
//! from yours by a few ULP: at most about 3 ULP for a quadratic, and 12 for a
//! cubic with nearly equal roots. These figures are measured with a CPU model of
//! the `f32` arithmetic, not proven.
//!
//! For well-separated roots, that is an error near the last few bits. Such small
//! changes move close roots much further: by up to about 2^-8 of their size when
//! two nearly coincide, and 2^-6 when three do.

// Provenance: original Nibe code. The method for cubics follows W. Kahan, "To
// Solve a Real Cubic Equation", lecture notes, 1986,
// https://people.eecs.berkeley.edu/~wkahan/Math128/Cubic.pdf. From there come
// the starting point for Newton's method, with its factor of 1.3247, and the
// choice of formulas for dividing out the first root. No code was copied. The
// scaling, the iteration measured from the mean of the roots, and the allowance
// for repeated roots are Nibe's own.

// 2^-22 and 2^-19. A quadratic's discriminant within this fraction of its
// larger term counts as zero. The cubic's allowance is wider because its
// quadratic factor is itself rounded.
const quadratic_double_tolerance = 0.0000002384185791015625;
const cubic_double_tolerance = 0.0000019073486328125;

// Even when `b²` and `4ac` are equal, the GPU may round only one product. The
// resulting discriminant can be as large as 2^-24 times `b²`.
const quadratic_rounding = 0.000000059604644775390625;

// 2^-19. Three roots count as equal when the cubic's value and slope at their
// mean are within this fraction of the cube and square of the mean.
const triple_tolerance = 0.0000019073486328125;

/// The real roots of a polynomial of degree two or less.
public struct QuadraticRoots {
    /// Number of real roots, from `0` to `2`. A double root counts twice.
    count: u32,

    /// The roots in ascending order. Only the first `count` components are
    /// roots; the others are zero.
    roots: vec2f,
}

/// The real roots of a polynomial of degree three or less.
public struct CubicRoots {
    /// Number of real roots, from `0` to `3`. A double root counts twice, and
    /// a triple root three times.
    count: u32,

    /// The roots in ascending order. Only the first `count` components are
    /// roots; the others are zero.
    roots: vec3f,
}

/// Returns the real roots of `a x² + b x + c`.
///
/// - When `a` is zero, solves `b x + c` instead and returns at most one root.
/// - When `a` and `b` are both zero, `count` is `0`. This includes the case
///   where `c` is zero too and every `x` is a root.
/// - When `a` is not zero, `count` is `0` or `2`. A double root is returned twice.
///
/// A nonzero `a` in the supported range, down to 2^-60, is never treated as
/// zero. When it is tiny compared with `b`, one of the roots is very large, and
/// the other stays accurate. Smaller values can make a root overflow, so pass
/// zero instead when `a` is only rounding error.
///
/// For a quadratic, the function returns a repeated root when the `f32`
/// discriminant $`b^2 - 4ac`$ rounds to zero or lies close to it. It treats
/// values up to 2^-22 times $`b^2`$ below zero or 2^-24 times $`b^2`$ above
/// zero as zero.
///
/// Two distinct roots can therefore appear equal if they differ by less than
/// about 2^-10 of their magnitude. They stay distinct for integer coefficients
/// when $`b^2`$ is below 2^24.
@must_use public fn quadratic_roots(a: f32, b: f32, c: f32) -> QuadraticRoots {
    if a == 0.0 {
        if b == 0.0 {
            return QuadraticRoots(0u, vec2f());
        }
        return QuadraticRoots(1u, vec2f(-c / b, 0.0));
    }

    let square = b * b;
    let discriminant = square - 4.0 * a * c;
    if discriminant < -quadratic_double_tolerance * square {
        return QuadraticRoots(0u, vec2f());
    }
    if discriminant <= quadratic_rounding * square {
        return QuadraticRoots(2u, vec2f(-0.5 * b / a));
    }

    // Take the root that adds magnitudes, then get the other from the product
    // of the roots, `c / a`. This avoids cancellation when `4ac` is small.
    let root = sqrt(discriminant);
    let q = -0.5 * (b + select(root, -root, b < 0.0));
    let first = q / a;
    let second = c / q;
    return QuadraticRoots(2u, vec2f(min(first, second), max(first, second)));
}

// Returns 2^exponent, for exponents from -126 to 127.
fn power_of_two(exponent: i32) -> f32 {
    return bitcast<f32>(u32(exponent + 127i) << 23u);
}

// Returns the smallest `e` with `|value| < 2^e`, or -126 for zero.
fn exponent_above(value: f32) -> i32 {
    return select(frexp(value).exp, -126i, value == 0.0);
}

// Returns `x³ + b x² + c x + d` and its derivative.
fn monic_cubic(b: f32, c: f32, d: f32, x: f32) -> vec2f {
    return vec2f(((x + b) * x + c) * x + d, (3.0 * x + 2.0 * b) * x + c);
}

// Returns the two real roots of `x² + p x + q`, where `other` is the remaining
// root of the cubic this quadratic was divided out of.
fn remaining_roots(p: f32, q: f32, other: f32) -> QuadraticRoots {
    // Substitute `x = 2^e z`, so that the larger coefficient is near one and
    // its square cannot overflow or underflow.
    let e = clamp(max(exponent_above(p), (exponent_above(q) + 1i) >> 1u), -62i, 126i);
    let shrink = power_of_two(-e);
    let middle = -0.5 * p * shrink;
    let square = middle * middle;
    let discriminant = square - q * shrink * shrink;

    // Rounding `other` moves these roots more the closer it is to them, so
    // widen the allowance for a double root to match.
    if discriminant < 0.0 {
        let mean = -0.5 * p;
        let gap = abs(other - mean) / max(abs(other), abs(mean));
        if -discriminant * gap > cubic_double_tolerance * square {
            return QuadraticRoots(0u, vec2f());
        }
        return QuadraticRoots(2u, vec2f(mean));
    }

    // As in `quadratic_roots`, add magnitudes and divide for the other root.
    let root = sqrt(discriminant);
    let first = (middle + select(root, -root, middle < 0.0)) * power_of_two(e);
    if first == 0.0 {
        return QuadraticRoots(2u, vec2f());
    }
    return QuadraticRoots(2u, vec2f(first, q / first));
}

// Returns `values` in ascending order.
fn sort_three(values: vec3f) -> vec3f {
    let low = min(values.x, values.y);
    let high = max(values.x, values.y);
    return vec3f(min(low, values.z), max(low, min(high, values.z)), max(high, values.z));
}

/// Returns the real roots of `a x³ + b x² + c x + d`.
///
/// - When `a` is zero, returns the roots of `b x² + c x + d`, as
///   [`quadratic_roots`] does. `count` is `0` when all four coefficients are
///   zero, although every `x` is then a root.
/// - When `a` is not zero, `count` is `1` or `3`. A double root is returned twice
///   and a triple root three times.
///
/// A nonzero `a` in the supported range, down to 2^-60, is never treated as
/// zero. When it is tiny compared with the other coefficients, at least one of
/// the roots is very large, and the smaller ones stay accurate. Smaller values
/// can make every root invalid, so pass zero instead when `a` is only rounding
/// error.
///
/// When roots are equal to within rounding, `count` can be `3` even if the exact
/// polynomial has only one real root, and distinct roots can come back as equal
/// ones. See the module introduction.
///
/// This costs several times as much as [`quadratic_roots`]. When you know `a` is
/// zero, call that instead.
@must_use public fn cubic_roots(a: f32, b: f32, c: f32, d: f32) -> CubicRoots {
    if a == 0.0 {
        let lower = quadratic_roots(b, c, d);
        return CubicRoots(lower.count, vec3f(lower.roots, 0.0));
    }

    // Without a constant term, zero is a root and the rest is a quadratic.
    if d == 0.0 {
        let lower = quadratic_roots(a, b, c);
        if lower.count == 0u {
            return CubicRoots(1u, vec3f());
        }
        return CubicRoots(3u, sort_three(vec3f(lower.roots, 0.0)));
    }

    // Divide by `a` and substitute `x = 2^e y`, which brings every coefficient
    // to at most one. The largest root, real or complex, is then of order one.
    // Coefficients that underflow are too small to affect it.
    let b1 = b / a;
    let c1 = c / a;
    let d1 = d / a;
    let e_b = exponent_above(b1);
    let e_c = (exponent_above(c1) + 1i) >> 1u;
    let e_d = (exponent_above(d1) + 383i) / 3i - 127i;
    let e = clamp(max(e_b, max(e_c, e_d)), -126i, 126i);
    let shrink = power_of_two(-e);
    let bs = b1 * shrink;
    let cs = c1 * shrink * shrink;
    let ds = d1 * shrink * shrink * shrink;

    // Look at the mean of the three roots. If the value and slope there are both
    // zero to within rounding, all three roots are equal to it.
    let mean = bs * -0.3333333333333333;
    let centre = monic_cubic(bs, cs, ds, mean);
    let mean2 = mean * mean;
    if abs(centre.y) <= triple_tolerance * mean2
        && abs(centre.x) <= triple_tolerance * mean2 * abs(mean) {
        return CubicRoots(3u, vec3f(b1 * -0.3333333333333333));
    }

    // The sign of the value at the mean tells which side has an outer root that
    // is not part of a close pair. That root is at most 1.3248 times this
    // distance from the mean: start just beyond it, where Newton's method
    // closes in from one side. In CPU trials, five steps were always enough.
    //
    // Measured from the mean, the cubic is `t³ + centre.y t + centre.x`. Its
    // rounding errors stay small even when the roots nearly coincide.
    let size = abs(centre.x);
    let cube_root = select(0.0, pow(size, 0.3333333333333333), size > 0.0);
    let reach = 1.325 * max(sqrt(max(-centre.y, 0.0)), cube_root);
    var t = select(reach, -reach, centre.x > 0.0);
    for(var i = 0u; i < 6u; i++) {
        let slope = 3.0 * t * t + centre.y;
        if slope > 0.0 {
            t -= ((t * t + centre.y) * t + centre.x) / slope;
        }
    }

    // Adding the mean back can cancel when the root is small. Two steps on the
    // original cubic restore the lost digits.
    var y = mean + t;
    if abs(t) > 0.5 * abs(mean) {
        for(var i = 0u; i < 2u; i++) {
            let at = monic_cubic(bs, cs, ds, y);
            if at.y > 0.0 {
                y -= at.x / at.y;
            }
        }
    }

    // A root this small is decided by the last two terms alone. Using them
    // directly also covers a constant term that underflowed when scaled.
    var isolated = y * power_of_two(e);
    if abs(y) < 9.094947017729282e-13 {
        // 2^-40
        isolated = -d / c;
    }

    // Divide out that root to leave `x² + p x + q`. Start from the end of the
    // polynomial whose terms are smaller, so that rounding errors shrink.
    var p = b1 + isolated;
    var q = c1 + p * isolated;
    if abs(y * y * y) > abs(ds) {
        q = -d1 / isolated;
        p = (q - c1) / isolated;
    }
    let pair = remaining_roots(p, q, isolated);
    if pair.count == 0u {
        return CubicRoots(1u, vec3f(isolated, 0.0, 0.0));
    }
    return CubicRoots(3u, sort_three(vec3f(pair.roots, isolated)));
}

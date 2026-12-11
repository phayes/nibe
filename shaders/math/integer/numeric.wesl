// Generated from src/shaders/math/integer/numeric.wesl.j2. Do not edit.
//! [Common divisors](https://en.wikipedia.org/wiki/Greatest_common_divisor) and [multiples](https://en.wikipedia.org/wiki/Least_common_multiple) ([`gcd`], [`lcm`]), [square roots rounded down](https://en.wikipedia.org/wiki/Integer_square_root)
//! ([`isqrt`]), whole-number powers ([`ipow`]), and decimal logarithms rounded down
//! ([`ilog10`]) for integers.
//!
//! These functions use integer arithmetic, avoiding the loss of precision from
//! converting large integers to floating point.

import nibe_gpu::math::integer::arith::unsigned_abs_i32;

import nibe_gpu::math::integer::arith::unsigned_abs_vec2i;

import nibe_gpu::math::integer::arith::unsigned_abs_vec3i;

import nibe_gpu::math::integer::arith::unsigned_abs_vec4i;

import nibe_gpu::math::integer::division::div_floor_u32;

import nibe_gpu::math::integer::division::div_floor_vec2u;

import nibe_gpu::math::integer::division::div_floor_vec3u;

import nibe_gpu::math::integer::division::div_floor_vec4u;

/// Returns the greatest common divisor of `a` and `b`.
///
/// If either input is `0`, returns the magnitude of the other.
/// Returns `0` when both inputs are `0`.
///
/// Ignores input signs and returns an unsigned result.
///
/// @family gcd
/// @variant type=i32
@must_use public fn gcd_i32(a: i32, b: i32) -> u32 {
    return gcd_u32(unsigned_abs_i32(a), unsigned_abs_i32(b));
}

/// Returns the greatest common divisor of `a` and `b`.
///
/// If either input is `0`, returns the magnitude of the other.
/// Returns `0` when both inputs are `0`.
///
/// Known issue: Metal on Apple Silicon can miscompile unsigned remainder,
/// which this function uses. No incorrect result has been observed for this function.
/// See [known issues](../known_issues.md#unsigned-division-and-remainder-on-apple-silicon).
///
/// @family gcd
/// @variant type=u32
@must_use public fn gcd_u32(a: u32, b: u32) -> u32 {
    var larger = a;
    var smaller = b;

    // Replacing the pair with the second value and the remainder preserves
    // their common divisors. When the remainder reaches zero, the other value
    // is the answer. At most 46 steps are needed for any pair of 32-bit inputs.
    //
    // This remainder uses plain `%`. No
    // wrong result from this function has been observed, probably because the
    // dividend is a loop variable. The workaround would add
    // several operations to each of up to 46 steps. Route it through
    // `div_floor` if a failure is ever observed. See
    // docs/dev/issues/metal-u32-divmod/ for the investigation.
    for(var iteration = 0u; iteration < 46u && smaller != 0u; iteration++) {
        let remainder = larger % smaller;
        larger = smaller;
        smaller = remainder;
    }
    return larger;
}

/// Returns the greatest common divisor of `a` and `b`.
///
/// Works on each component separately.
///
/// If either input is `0`, returns the magnitude of the other.
/// Returns `0` when both inputs are `0`.
///
/// Ignores input signs and returns an unsigned result.
///
/// @family gcd
/// @variant type=vec2i
@must_use public fn gcd_vec2i(a: vec2i, b: vec2i) -> vec2u {
    return gcd_vec2u(unsigned_abs_vec2i(a), unsigned_abs_vec2i(b));
}

/// Returns the greatest common divisor of `a` and `b`.
///
/// Works on each component separately.
///
/// If either input is `0`, returns the magnitude of the other.
/// Returns `0` when both inputs are `0`.
///
/// Known issue: Metal on Apple Silicon can miscompile unsigned remainder,
/// which this function uses. No incorrect result has been observed for this function.
/// See [known issues](../known_issues.md#unsigned-division-and-remainder-on-apple-silicon).
///
/// @family gcd
/// @variant type=vec2u
@must_use public fn gcd_vec2u(a: vec2u, b: vec2u) -> vec2u {
    return vec2u(gcd_u32(a.x, b.x), gcd_u32(a.y, b.y));
}

/// Returns the greatest common divisor of `a` and `b`.
///
/// Works on each component separately.
///
/// If either input is `0`, returns the magnitude of the other.
/// Returns `0` when both inputs are `0`.
///
/// Ignores input signs and returns an unsigned result.
///
/// @family gcd
/// @variant type=vec3i
@must_use public fn gcd_vec3i(a: vec3i, b: vec3i) -> vec3u {
    return gcd_vec3u(unsigned_abs_vec3i(a), unsigned_abs_vec3i(b));
}

/// Returns the greatest common divisor of `a` and `b`.
///
/// Works on each component separately.
///
/// If either input is `0`, returns the magnitude of the other.
/// Returns `0` when both inputs are `0`.
///
/// Known issue: Metal on Apple Silicon can miscompile unsigned remainder,
/// which this function uses. No incorrect result has been observed for this function.
/// See [known issues](../known_issues.md#unsigned-division-and-remainder-on-apple-silicon).
///
/// @family gcd
/// @variant type=vec3u
@must_use public fn gcd_vec3u(a: vec3u, b: vec3u) -> vec3u {
    return vec3u(gcd_u32(a.x, b.x), gcd_u32(a.y, b.y), gcd_u32(a.z, b.z));
}

/// Returns the greatest common divisor of `a` and `b`.
///
/// Works on each component separately.
///
/// If either input is `0`, returns the magnitude of the other.
/// Returns `0` when both inputs are `0`.
///
/// Ignores input signs and returns an unsigned result.
///
/// @family gcd
/// @variant type=vec4i
@must_use public fn gcd_vec4i(a: vec4i, b: vec4i) -> vec4u {
    return gcd_vec4u(unsigned_abs_vec4i(a), unsigned_abs_vec4i(b));
}

/// Returns the greatest common divisor of `a` and `b`.
///
/// Works on each component separately.
///
/// If either input is `0`, returns the magnitude of the other.
/// Returns `0` when both inputs are `0`.
///
/// Known issue: Metal on Apple Silicon can miscompile unsigned remainder,
/// which this function uses. No incorrect result has been observed for this function.
/// See [known issues](../known_issues.md#unsigned-division-and-remainder-on-apple-silicon).
///
/// @family gcd
/// @variant type=vec4u
@must_use public fn gcd_vec4u(a: vec4u, b: vec4u) -> vec4u {
    return vec4u(gcd_u32(a.x, b.x), gcd_u32(a.y, b.y), gcd_u32(a.z, b.z), gcd_u32(a.w, b.w));
}

/// Returns the least common multiple of `a` and `b`.
///
/// If either input is `0`, returns `0`.
///
/// Wraps on overflow.
///
/// Ignores input signs and returns an unsigned result.
///
/// @family lcm
/// @variant type=i32
@must_use public fn lcm_i32(a: i32, b: i32) -> u32 {
    return lcm_u32(unsigned_abs_i32(a), unsigned_abs_i32(b));
}

/// Returns the least common multiple of `a` and `b`.
///
/// If either input is `0`, returns `0`.
///
/// Wraps on overflow.
///
/// @family lcm
/// @variant type=u32
@must_use public fn lcm_u32(a: u32, b: u32) -> u32 {
    // The gcd call takes at most 46 steps per component.
    // Divide out the common factor before multiplying to avoid overflow in
    // the intermediate value. When both inputs are zero, use a divisor of one
    // to avoid division by zero; the product still gives the required zero.
    //
    // `div_floor` works around an Apple Metal compiler defect
    // with a constant `a`; see `floor_quotient` in `math::integer::division`.
    return div_floor_u32(a, max(gcd_u32(a, b), 1u)) * b;
}

/// Returns the least common multiple of `a` and `b`.
///
/// Works on each component separately.
///
/// If either input is `0`, returns `0`.
///
/// Wraps on overflow.
///
/// Ignores input signs and returns an unsigned result.
///
/// @family lcm
/// @variant type=vec2i
@must_use public fn lcm_vec2i(a: vec2i, b: vec2i) -> vec2u {
    return lcm_vec2u(unsigned_abs_vec2i(a), unsigned_abs_vec2i(b));
}

/// Returns the least common multiple of `a` and `b`.
///
/// Works on each component separately.
///
/// If either input is `0`, returns `0`.
///
/// Wraps on overflow.
///
/// @family lcm
/// @variant type=vec2u
@must_use public fn lcm_vec2u(a: vec2u, b: vec2u) -> vec2u {
    // The gcd call takes at most 46 steps per component.
    // Divide out the common factor before multiplying to avoid overflow in
    // the intermediate value. When both inputs are zero, use a divisor of one
    // to avoid division by zero; the product still gives the required zero.
    //
    // `div_floor` works around an Apple Metal compiler defect
    // with a constant `a`; see `floor_quotient` in `math::integer::division`.
    return div_floor_vec2u(a, max(gcd_vec2u(a, b), vec2u(1u))) * b;
}

/// Returns the least common multiple of `a` and `b`.
///
/// Works on each component separately.
///
/// If either input is `0`, returns `0`.
///
/// Wraps on overflow.
///
/// Ignores input signs and returns an unsigned result.
///
/// @family lcm
/// @variant type=vec3i
@must_use public fn lcm_vec3i(a: vec3i, b: vec3i) -> vec3u {
    return lcm_vec3u(unsigned_abs_vec3i(a), unsigned_abs_vec3i(b));
}

/// Returns the least common multiple of `a` and `b`.
///
/// Works on each component separately.
///
/// If either input is `0`, returns `0`.
///
/// Wraps on overflow.
///
/// @family lcm
/// @variant type=vec3u
@must_use public fn lcm_vec3u(a: vec3u, b: vec3u) -> vec3u {
    // The gcd call takes at most 46 steps per component.
    // Divide out the common factor before multiplying to avoid overflow in
    // the intermediate value. When both inputs are zero, use a divisor of one
    // to avoid division by zero; the product still gives the required zero.
    //
    // `div_floor` works around an Apple Metal compiler defect
    // with a constant `a`; see `floor_quotient` in `math::integer::division`.
    return div_floor_vec3u(a, max(gcd_vec3u(a, b), vec3u(1u))) * b;
}

/// Returns the least common multiple of `a` and `b`.
///
/// Works on each component separately.
///
/// If either input is `0`, returns `0`.
///
/// Wraps on overflow.
///
/// Ignores input signs and returns an unsigned result.
///
/// @family lcm
/// @variant type=vec4i
@must_use public fn lcm_vec4i(a: vec4i, b: vec4i) -> vec4u {
    return lcm_vec4u(unsigned_abs_vec4i(a), unsigned_abs_vec4i(b));
}

/// Returns the least common multiple of `a` and `b`.
///
/// Works on each component separately.
///
/// If either input is `0`, returns `0`.
///
/// Wraps on overflow.
///
/// @family lcm
/// @variant type=vec4u
@must_use public fn lcm_vec4u(a: vec4u, b: vec4u) -> vec4u {
    // The gcd call takes at most 46 steps per component.
    // Divide out the common factor before multiplying to avoid overflow in
    // the intermediate value. When both inputs are zero, use a divisor of one
    // to avoid division by zero; the product still gives the required zero.
    //
    // `div_floor` works around an Apple Metal compiler defect
    // with a constant `a`; see `floor_quotient` in `math::integer::division`.
    return div_floor_vec4u(a, max(gcd_vec4u(a, b), vec4u(1u))) * b;
}

/// Returns the square root of `n` rounded down to an integer.
///
/// Requires `n >= 0`.
///
/// @family isqrt
/// @variant type=i32
@must_use public fn isqrt_i32(n: i32) -> i32 {
    return bitcast<i32>(isqrt_u32(bitcast<u32>(n)));
}

/// Returns the square root of `n` rounded down to an integer.
///
/// @family isqrt
/// @variant type=u32
@must_use public fn isqrt_u32(n: u32) -> u32 {
    var remainder = n;
    var root = 0u;

    // Build the square root one binary digit at a time, from highest to lowest.
    // Keep each digit only if the remainder covers its contribution to the
    // square. The 32-bit input needs exactly 16 such steps.
    for(var bit = 1u << 30u; bit != 0u; bit >>= 2u) {
        let place = u32(bit);
        let trial = root + place;
        let keep = remainder >= trial;
        remainder -= select(0u, trial, keep);
        root = (root >> 1u) + select(0u, place, keep);
    }
    return root;
}

/// Returns the square root of `n` rounded down to an integer.
///
/// Works on each component separately.
///
/// Requires `n >= 0` in every component.
///
/// @family isqrt
/// @variant type=vec2i
@must_use public fn isqrt_vec2i(n: vec2i) -> vec2i {
    return bitcast<vec2i>(isqrt_vec2u(bitcast<vec2u>(n)));
}

/// Returns the square root of `n` rounded down to an integer.
///
/// Works on each component separately.
///
/// @family isqrt
/// @variant type=vec2u
@must_use public fn isqrt_vec2u(n: vec2u) -> vec2u {
    var remainder = n;
    var root = vec2u(0u);

    // Build the square root one binary digit at a time, from highest to lowest.
    // Keep each digit only if the remainder covers its contribution to the
    // square. The 32-bit input needs exactly 16 such steps.
    for(var bit = 1u << 30u; bit != 0u; bit >>= 2u) {
        let place = vec2u(bit);
        let trial = root + place;
        let keep = remainder >= trial;
        remainder -= select(vec2u(0u), trial, keep);
        root = (root >> vec2u(1u)) + select(vec2u(0u), place, keep);
    }
    return root;
}

/// Returns the square root of `n` rounded down to an integer.
///
/// Works on each component separately.
///
/// Requires `n >= 0` in every component.
///
/// @family isqrt
/// @variant type=vec3i
@must_use public fn isqrt_vec3i(n: vec3i) -> vec3i {
    return bitcast<vec3i>(isqrt_vec3u(bitcast<vec3u>(n)));
}

/// Returns the square root of `n` rounded down to an integer.
///
/// Works on each component separately.
///
/// @family isqrt
/// @variant type=vec3u
@must_use public fn isqrt_vec3u(n: vec3u) -> vec3u {
    var remainder = n;
    var root = vec3u(0u);

    // Build the square root one binary digit at a time, from highest to lowest.
    // Keep each digit only if the remainder covers its contribution to the
    // square. The 32-bit input needs exactly 16 such steps.
    for(var bit = 1u << 30u; bit != 0u; bit >>= 2u) {
        let place = vec3u(bit);
        let trial = root + place;
        let keep = remainder >= trial;
        remainder -= select(vec3u(0u), trial, keep);
        root = (root >> vec3u(1u)) + select(vec3u(0u), place, keep);
    }
    return root;
}

/// Returns the square root of `n` rounded down to an integer.
///
/// Works on each component separately.
///
/// Requires `n >= 0` in every component.
///
/// @family isqrt
/// @variant type=vec4i
@must_use public fn isqrt_vec4i(n: vec4i) -> vec4i {
    return bitcast<vec4i>(isqrt_vec4u(bitcast<vec4u>(n)));
}

/// Returns the square root of `n` rounded down to an integer.
///
/// Works on each component separately.
///
/// @family isqrt
/// @variant type=vec4u
@must_use public fn isqrt_vec4u(n: vec4u) -> vec4u {
    var remainder = n;
    var root = vec4u(0u);

    // Build the square root one binary digit at a time, from highest to lowest.
    // Keep each digit only if the remainder covers its contribution to the
    // square. The 32-bit input needs exactly 16 such steps.
    for(var bit = 1u << 30u; bit != 0u; bit >>= 2u) {
        let place = vec4u(bit);
        let trial = root + place;
        let keep = remainder >= trial;
        remainder -= select(vec4u(0u), trial, keep);
        root = (root >> vec4u(1u)) + select(vec4u(0u), place, keep);
    }
    return root;
}

/// Returns `base` raised to `exponent`.
///
/// Returns `1` when `exponent` is `0`, including when `base` is also `0`.
///
/// Wraps on overflow.
///
/// @family ipow
/// @variant type=i32
@must_use public fn ipow_i32(base: i32, exponent: u32) -> i32 {
    // Compute with unsigned bits to preserve wrapping, then interpret the
    // result as signed. Multiplication keeps the same low 32 bits either way.
    return bitcast<i32>(ipow_u32(bitcast<u32>(base), exponent));
}

/// Returns `base` raised to `exponent`.
///
/// Returns `1` when `exponent` is `0`, including when `base` is also `0`.
///
/// Wraps on overflow.
///
/// @family ipow
/// @variant type=u32
@must_use public fn ipow_u32(base: u32, exponent: u32) -> u32 {
    var result = 1u;
    var factor = base;
    var remaining = exponent;

    // Read one exponent bit per step. Multiply by the current factor when
    // that bit is set, then square the factor for the next bit. This takes
    // at most 32 steps, one for each bit of the unsigned exponent.
    while remaining != 0u {
        if (remaining & 1u) != 0u {
            result *= factor;
        }
        factor *= factor;
        remaining >>= 1u;
    }
    return result;
}

/// Returns `base` raised to `exponent`.
///
/// Raises each component of `base` to the matching component of `exponent`.
///
/// Returns `1` when `exponent` is `0`, including when `base` is also `0`.
///
/// Wraps on overflow.
///
/// @family ipow
/// @variant type=vec2i
@must_use public fn ipow_vec2i(base: vec2i, exponent: vec2u) -> vec2i {
    // Compute with unsigned bits to preserve wrapping, then interpret the
    // result as signed. Multiplication keeps the same low 32 bits either way.
    return bitcast<vec2i>(ipow_vec2u(bitcast<vec2u>(base), exponent));
}

/// Returns `base` raised to `exponent`.
///
/// Raises each component of `base` to the matching component of `exponent`.
///
/// Returns `1` when `exponent` is `0`, including when `base` is also `0`.
///
/// Wraps on overflow.
///
/// @family ipow
/// @variant type=vec2u
@must_use public fn ipow_vec2u(base: vec2u, exponent: vec2u) -> vec2u {
    return vec2u(ipow_u32(base.x, exponent.x), ipow_u32(base.y, exponent.y));
}

/// Returns `base` raised to `exponent`.
///
/// Raises each component of `base` to the matching component of `exponent`.
///
/// Returns `1` when `exponent` is `0`, including when `base` is also `0`.
///
/// Wraps on overflow.
///
/// @family ipow
/// @variant type=vec3i
@must_use public fn ipow_vec3i(base: vec3i, exponent: vec3u) -> vec3i {
    // Compute with unsigned bits to preserve wrapping, then interpret the
    // result as signed. Multiplication keeps the same low 32 bits either way.
    return bitcast<vec3i>(ipow_vec3u(bitcast<vec3u>(base), exponent));
}

/// Returns `base` raised to `exponent`.
///
/// Raises each component of `base` to the matching component of `exponent`.
///
/// Returns `1` when `exponent` is `0`, including when `base` is also `0`.
///
/// Wraps on overflow.
///
/// @family ipow
/// @variant type=vec3u
@must_use public fn ipow_vec3u(base: vec3u, exponent: vec3u) -> vec3u {
    return vec3u(
            ipow_u32(base.x, exponent.x),
            ipow_u32(base.y, exponent.y),
            ipow_u32(base.z, exponent.z),
        );
}

/// Returns `base` raised to `exponent`.
///
/// Raises each component of `base` to the matching component of `exponent`.
///
/// Returns `1` when `exponent` is `0`, including when `base` is also `0`.
///
/// Wraps on overflow.
///
/// @family ipow
/// @variant type=vec4i
@must_use public fn ipow_vec4i(base: vec4i, exponent: vec4u) -> vec4i {
    // Compute with unsigned bits to preserve wrapping, then interpret the
    // result as signed. Multiplication keeps the same low 32 bits either way.
    return bitcast<vec4i>(ipow_vec4u(bitcast<vec4u>(base), exponent));
}

/// Returns `base` raised to `exponent`.
///
/// Raises each component of `base` to the matching component of `exponent`.
///
/// Returns `1` when `exponent` is `0`, including when `base` is also `0`.
///
/// Wraps on overflow.
///
/// @family ipow
/// @variant type=vec4u
@must_use public fn ipow_vec4u(base: vec4u, exponent: vec4u) -> vec4u {
    return vec4u(
            ipow_u32(base.x, exponent.x),
            ipow_u32(base.y, exponent.y),
            ipow_u32(base.z, exponent.z),
            ipow_u32(base.w, exponent.w),
        );
}

/// Returns the base-10 logarithm of positive `n`, rounded down.
///
/// Returns `0` for `n <= 0`.
///
/// @family ilog10
/// @variant type=i32
@must_use public fn ilog10_i32(n: i32) -> i32 {
    // Each threshold adds one for another decimal digit beyond the first.
    // Zero and negative inputs meet no thresholds, so their result is zero.
    return select(0i, 1i, n >= 10i) + select(0i, 1i, n >= 100i) + select(0i, 1i, n >= 1000i)
        + select(0i, 1i, n >= 10000i) + select(0i, 1i, n >= 100000i) + select(0i, 1i, n >= 1000000i)
        + select(0i, 1i, n >= 10000000i) + select(0i, 1i, n >= 100000000i)
        + select(0i, 1i, n >= 1000000000i);
}

/// Returns the base-10 logarithm of positive `n`, rounded down.
///
/// Returns `0` for `n == 0`.
///
/// @family ilog10
/// @variant type=u32
@must_use public fn ilog10_u32(n: u32) -> u32 {
    // Each threshold adds one for another decimal digit beyond the first.
    // Zero and negative inputs meet no thresholds, so their result is zero.
    return select(0u, 1u, n >= 10u) + select(0u, 1u, n >= 100u) + select(0u, 1u, n >= 1000u)
        + select(0u, 1u, n >= 10000u) + select(0u, 1u, n >= 100000u) + select(0u, 1u, n >= 1000000u)
        + select(0u, 1u, n >= 10000000u) + select(0u, 1u, n >= 100000000u)
        + select(0u, 1u, n >= 1000000000u);
}

/// Returns the base-10 logarithm of positive `n`, rounded down.
///
/// Works on each component separately.
///
/// Returns `0` for `n <= 0`.
///
/// @family ilog10
/// @variant type=vec2i
@must_use public fn ilog10_vec2i(n: vec2i) -> vec2i {
    // Each threshold adds one for another decimal digit beyond the first.
    // Zero and negative inputs meet no thresholds, so their result is zero.
    return select(vec2i(0i), vec2i(1i), n >= vec2i(10i))
        + select(vec2i(0i), vec2i(1i), n >= vec2i(100i))
        + select(vec2i(0i), vec2i(1i), n >= vec2i(1000i))
        + select(vec2i(0i), vec2i(1i), n >= vec2i(10000i))
        + select(vec2i(0i), vec2i(1i), n >= vec2i(100000i))
        + select(vec2i(0i), vec2i(1i), n >= vec2i(1000000i))
        + select(vec2i(0i), vec2i(1i), n >= vec2i(10000000i))
        + select(vec2i(0i), vec2i(1i), n >= vec2i(100000000i))
        + select(vec2i(0i), vec2i(1i), n >= vec2i(1000000000i));
}

/// Returns the base-10 logarithm of positive `n`, rounded down.
///
/// Works on each component separately.
///
/// Returns `0` for `n == 0`.
///
/// @family ilog10
/// @variant type=vec2u
@must_use public fn ilog10_vec2u(n: vec2u) -> vec2u {
    // Each threshold adds one for another decimal digit beyond the first.
    // Zero and negative inputs meet no thresholds, so their result is zero.
    return select(vec2u(0u), vec2u(1u), n >= vec2u(10u))
        + select(vec2u(0u), vec2u(1u), n >= vec2u(100u))
        + select(vec2u(0u), vec2u(1u), n >= vec2u(1000u))
        + select(vec2u(0u), vec2u(1u), n >= vec2u(10000u))
        + select(vec2u(0u), vec2u(1u), n >= vec2u(100000u))
        + select(vec2u(0u), vec2u(1u), n >= vec2u(1000000u))
        + select(vec2u(0u), vec2u(1u), n >= vec2u(10000000u))
        + select(vec2u(0u), vec2u(1u), n >= vec2u(100000000u))
        + select(vec2u(0u), vec2u(1u), n >= vec2u(1000000000u));
}

/// Returns the base-10 logarithm of positive `n`, rounded down.
///
/// Works on each component separately.
///
/// Returns `0` for `n <= 0`.
///
/// @family ilog10
/// @variant type=vec3i
@must_use public fn ilog10_vec3i(n: vec3i) -> vec3i {
    // Each threshold adds one for another decimal digit beyond the first.
    // Zero and negative inputs meet no thresholds, so their result is zero.
    return select(vec3i(0i), vec3i(1i), n >= vec3i(10i))
        + select(vec3i(0i), vec3i(1i), n >= vec3i(100i))
        + select(vec3i(0i), vec3i(1i), n >= vec3i(1000i))
        + select(vec3i(0i), vec3i(1i), n >= vec3i(10000i))
        + select(vec3i(0i), vec3i(1i), n >= vec3i(100000i))
        + select(vec3i(0i), vec3i(1i), n >= vec3i(1000000i))
        + select(vec3i(0i), vec3i(1i), n >= vec3i(10000000i))
        + select(vec3i(0i), vec3i(1i), n >= vec3i(100000000i))
        + select(vec3i(0i), vec3i(1i), n >= vec3i(1000000000i));
}

/// Returns the base-10 logarithm of positive `n`, rounded down.
///
/// Works on each component separately.
///
/// Returns `0` for `n == 0`.
///
/// @family ilog10
/// @variant type=vec3u
@must_use public fn ilog10_vec3u(n: vec3u) -> vec3u {
    // Each threshold adds one for another decimal digit beyond the first.
    // Zero and negative inputs meet no thresholds, so their result is zero.
    return select(vec3u(0u), vec3u(1u), n >= vec3u(10u))
        + select(vec3u(0u), vec3u(1u), n >= vec3u(100u))
        + select(vec3u(0u), vec3u(1u), n >= vec3u(1000u))
        + select(vec3u(0u), vec3u(1u), n >= vec3u(10000u))
        + select(vec3u(0u), vec3u(1u), n >= vec3u(100000u))
        + select(vec3u(0u), vec3u(1u), n >= vec3u(1000000u))
        + select(vec3u(0u), vec3u(1u), n >= vec3u(10000000u))
        + select(vec3u(0u), vec3u(1u), n >= vec3u(100000000u))
        + select(vec3u(0u), vec3u(1u), n >= vec3u(1000000000u));
}

/// Returns the base-10 logarithm of positive `n`, rounded down.
///
/// Works on each component separately.
///
/// Returns `0` for `n <= 0`.
///
/// @family ilog10
/// @variant type=vec4i
@must_use public fn ilog10_vec4i(n: vec4i) -> vec4i {
    // Each threshold adds one for another decimal digit beyond the first.
    // Zero and negative inputs meet no thresholds, so their result is zero.
    return select(vec4i(0i), vec4i(1i), n >= vec4i(10i))
        + select(vec4i(0i), vec4i(1i), n >= vec4i(100i))
        + select(vec4i(0i), vec4i(1i), n >= vec4i(1000i))
        + select(vec4i(0i), vec4i(1i), n >= vec4i(10000i))
        + select(vec4i(0i), vec4i(1i), n >= vec4i(100000i))
        + select(vec4i(0i), vec4i(1i), n >= vec4i(1000000i))
        + select(vec4i(0i), vec4i(1i), n >= vec4i(10000000i))
        + select(vec4i(0i), vec4i(1i), n >= vec4i(100000000i))
        + select(vec4i(0i), vec4i(1i), n >= vec4i(1000000000i));
}

/// Returns the base-10 logarithm of positive `n`, rounded down.
///
/// Works on each component separately.
///
/// Returns `0` for `n == 0`.
///
/// @family ilog10
/// @variant type=vec4u
@must_use public fn ilog10_vec4u(n: vec4u) -> vec4u {
    // Each threshold adds one for another decimal digit beyond the first.
    // Zero and negative inputs meet no thresholds, so their result is zero.
    return select(vec4u(0u), vec4u(1u), n >= vec4u(10u))
        + select(vec4u(0u), vec4u(1u), n >= vec4u(100u))
        + select(vec4u(0u), vec4u(1u), n >= vec4u(1000u))
        + select(vec4u(0u), vec4u(1u), n >= vec4u(10000u))
        + select(vec4u(0u), vec4u(1u), n >= vec4u(100000u))
        + select(vec4u(0u), vec4u(1u), n >= vec4u(1000000u))
        + select(vec4u(0u), vec4u(1u), n >= vec4u(10000000u))
        + select(vec4u(0u), vec4u(1u), n >= vec4u(100000000u))
        + select(vec4u(0u), vec4u(1u), n >= vec4u(1000000000u));
}

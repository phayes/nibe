// Generated from src/shaders/numerics/quadrature.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_rel_f32};
import nibe_gpu::numerics::quadrature::{
    gauss_legendre_16,
    gauss_legendre_2,
    gauss_legendre_3,
    gauss_legendre_4,
    gauss_legendre_5,
    gauss_legendre_8
};

fn power(x: f32, exponent: u32) -> f32 {
    var product = 1.0;
    for(var i = 0u; i < exponent; i++) {
        product *= x;
    }
    return product;
}

// Returns the Legendre polynomials of degree `n - 1` and `n` at `t`, for `n` of at
// least 1.
fn legendre_pair(n: u32, t: f32) -> vec2f {
    var pair = vec2f(1.0, t);
    for(var k = 2u; k <= n; k++) {
        let degree = f32(k);
        pair = vec2f(
                pair.y,
                ((2.0 * degree - 1.0) * t * pair.y - (degree - 1.0) * pair.x) / degree,
            );
    }
    return pair;
}

// 2 points.

// The highest exact degree is 3: the integral of x^3 from 0 to 1 is
// 1/4. The tolerance is about 40 ULP: raising a point to that power
// multiplies its relative rounding error by 3.
@expects(true)
fn test_gauss_legendre_2_highest_degree_monomial() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 2u; i++) {
        let point = gauss_legendre_2(i, 0.0, 1.0);
        sum += point.weight * power(point.x, 3u);
    }
    return approx_eq_rel_f32(sum, 1.0 / 4.0, 0.000005);
}

// On [2, 6], with t = (x - 4) / 2 from -1 to 1 and P the Legendre polynomial of
// degree 1, (1 + t) P(t)^2 has degree 3. Its integral is
// 2 * 2/3, since the odd part cancels.
@expects(true)
fn test_gauss_legendre_2_highest_degree_mapped() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 2u; i++) {
        let point = gauss_legendre_2(i, 2.0, 6.0);
        let t = 0.5 * (point.x - 4.0);
        let p = legendre_pair(2u, t).x;
        sum += point.weight * (1.0 + t) * p * p;
    }
    return approx_eq_rel_f32(sum, 4.0 / 3.0, 0.00001);
}

// One degree higher, the square of the Legendre polynomial of degree 2 is zero
// at every point, so the rule returns 0 where the integral is
// 2 * 2/5.
@expects(true)
fn test_gauss_legendre_2_misses_next_degree() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 2u; i++) {
        let point = gauss_legendre_2(i, 2.0, 6.0);
        let p = legendre_pair(2u, 0.5 * (point.x - 4.0)).y;
        sum += point.weight * p * p;
    }
    return approx_eq_abs_f32(sum, 0.0, 0.000001);
}

// The integral of x^4 from 0 to 1 is 1/5. The rule falls short of it by
// its known error, (n!)^4 / ((2n + 1) ((2n)!)^2), which is at least five times
// this tolerance.
@expects(true)
fn test_gauss_legendre_2_known_error() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 2u; i++) {
        let point = gauss_legendre_2(i, 0.0, 1.0);
        sum += point.weight * power(point.x, 4u);
    }
    return approx_eq_abs_f32(sum, 0.19444444444444444, 0.00000025);
}

// From 7 down to 3, the points run downward strictly inside the interval and the
// integral of x is -20.
@expects(vec2<bool>(true))
fn test_gauss_legendre_2_reversed() -> vec2<bool> {
    var sum = 0.0;
    var previous = 7.0;
    var ordered = true;
    for(var i = 0u; i < 2u; i++) {
        let point = gauss_legendre_2(i, 7.0, 3.0);
        sum += point.weight * point.x;
        ordered = ordered && point.x < previous;
        previous = point.x;
    }
    return vec2(ordered && previous > 3.0, approx_eq_rel_f32(sum, -20.0, 0.000002));
}

@expects(true)
fn test_gauss_legendre_2_empty_interval() -> bool {
    var clean = true;
    for(var i = 0u; i < 2u; i++) {
        let point = gauss_legendre_2(i, 1.5, 1.5);
        clean = clean && point.x == 1.5 && point.weight == 0.0;
    }
    return clean;
}

// 3 points.

// The highest exact degree is 5: the integral of x^5 from 0 to 1 is
// 1/6. The tolerance is about 40 ULP: raising a point to that power
// multiplies its relative rounding error by 5.
@expects(true)
fn test_gauss_legendre_3_highest_degree_monomial() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 3u; i++) {
        let point = gauss_legendre_3(i, 0.0, 1.0);
        sum += point.weight * power(point.x, 5u);
    }
    return approx_eq_rel_f32(sum, 1.0 / 6.0, 0.000005);
}

// On [2, 6], with t = (x - 4) / 2 from -1 to 1 and P the Legendre polynomial of
// degree 2, (1 + t) P(t)^2 has degree 5. Its integral is
// 2 * 2/5, since the odd part cancels.
@expects(true)
fn test_gauss_legendre_3_highest_degree_mapped() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 3u; i++) {
        let point = gauss_legendre_3(i, 2.0, 6.0);
        let t = 0.5 * (point.x - 4.0);
        let p = legendre_pair(3u, t).x;
        sum += point.weight * (1.0 + t) * p * p;
    }
    return approx_eq_rel_f32(sum, 4.0 / 5.0, 0.00001);
}

// One degree higher, the square of the Legendre polynomial of degree 3 is zero
// at every point, so the rule returns 0 where the integral is
// 2 * 2/7.
@expects(true)
fn test_gauss_legendre_3_misses_next_degree() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 3u; i++) {
        let point = gauss_legendre_3(i, 2.0, 6.0);
        let p = legendre_pair(3u, 0.5 * (point.x - 4.0)).y;
        sum += point.weight * p * p;
    }
    return approx_eq_abs_f32(sum, 0.0, 0.000001);
}

// The integral of x^6 from 0 to 1 is 1/7. The rule falls short of it by
// its known error, (n!)^4 / ((2n + 1) ((2n)!)^2), which is at least five times
// this tolerance.
@expects(true)
fn test_gauss_legendre_3_known_error() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 3u; i++) {
        let point = gauss_legendre_3(i, 0.0, 1.0);
        sum += point.weight * power(point.x, 6u);
    }
    return approx_eq_abs_f32(sum, 0.1425, 0.00000025);
}

// From 7 down to 3, the points run downward strictly inside the interval and the
// integral of x is -20.
@expects(vec2<bool>(true))
fn test_gauss_legendre_3_reversed() -> vec2<bool> {
    var sum = 0.0;
    var previous = 7.0;
    var ordered = true;
    for(var i = 0u; i < 3u; i++) {
        let point = gauss_legendre_3(i, 7.0, 3.0);
        sum += point.weight * point.x;
        ordered = ordered && point.x < previous;
        previous = point.x;
    }
    return vec2(ordered && previous > 3.0, approx_eq_rel_f32(sum, -20.0, 0.000002));
}

@expects(true)
fn test_gauss_legendre_3_empty_interval() -> bool {
    var clean = true;
    for(var i = 0u; i < 3u; i++) {
        let point = gauss_legendre_3(i, 1.5, 1.5);
        clean = clean && point.x == 1.5 && point.weight == 0.0;
    }
    return clean;
}

// 4 points.

// The highest exact degree is 7: the integral of x^7 from 0 to 1 is
// 1/8. The tolerance is about 40 ULP: raising a point to that power
// multiplies its relative rounding error by 7.
@expects(true)
fn test_gauss_legendre_4_highest_degree_monomial() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 4u; i++) {
        let point = gauss_legendre_4(i, 0.0, 1.0);
        sum += point.weight * power(point.x, 7u);
    }
    return approx_eq_rel_f32(sum, 1.0 / 8.0, 0.000005);
}

// On [2, 6], with t = (x - 4) / 2 from -1 to 1 and P the Legendre polynomial of
// degree 3, (1 + t) P(t)^2 has degree 7. Its integral is
// 2 * 2/7, since the odd part cancels.
@expects(true)
fn test_gauss_legendre_4_highest_degree_mapped() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 4u; i++) {
        let point = gauss_legendre_4(i, 2.0, 6.0);
        let t = 0.5 * (point.x - 4.0);
        let p = legendre_pair(4u, t).x;
        sum += point.weight * (1.0 + t) * p * p;
    }
    return approx_eq_rel_f32(sum, 4.0 / 7.0, 0.00001);
}

// One degree higher, the square of the Legendre polynomial of degree 4 is zero
// at every point, so the rule returns 0 where the integral is
// 2 * 2/9.
@expects(true)
fn test_gauss_legendre_4_misses_next_degree() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 4u; i++) {
        let point = gauss_legendre_4(i, 2.0, 6.0);
        let p = legendre_pair(4u, 0.5 * (point.x - 4.0)).y;
        sum += point.weight * p * p;
    }
    return approx_eq_abs_f32(sum, 0.0, 0.000001);
}

// The integral of x^8 from 0 to 1 is 1/9. The rule falls short of it by
// its known error, (n!)^4 / ((2n + 1) ((2n)!)^2), which is at least five times
// this tolerance.
@expects(true)
fn test_gauss_legendre_4_known_error() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 4u; i++) {
        let point = gauss_legendre_4(i, 0.0, 1.0);
        sum += point.weight * power(point.x, 8u);
    }
    return approx_eq_abs_f32(sum, 0.11108843537414966, 0.00000025);
}

// From 7 down to 3, the points run downward strictly inside the interval and the
// integral of x is -20.
@expects(vec2<bool>(true))
fn test_gauss_legendre_4_reversed() -> vec2<bool> {
    var sum = 0.0;
    var previous = 7.0;
    var ordered = true;
    for(var i = 0u; i < 4u; i++) {
        let point = gauss_legendre_4(i, 7.0, 3.0);
        sum += point.weight * point.x;
        ordered = ordered && point.x < previous;
        previous = point.x;
    }
    return vec2(ordered && previous > 3.0, approx_eq_rel_f32(sum, -20.0, 0.000002));
}

@expects(true)
fn test_gauss_legendre_4_empty_interval() -> bool {
    var clean = true;
    for(var i = 0u; i < 4u; i++) {
        let point = gauss_legendre_4(i, 1.5, 1.5);
        clean = clean && point.x == 1.5 && point.weight == 0.0;
    }
    return clean;
}

// 5 points.

// The highest exact degree is 9: the integral of x^9 from 0 to 1 is
// 1/10. The tolerance is about 40 ULP: raising a point to that power
// multiplies its relative rounding error by 9.
@expects(true)
fn test_gauss_legendre_5_highest_degree_monomial() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 5u; i++) {
        let point = gauss_legendre_5(i, 0.0, 1.0);
        sum += point.weight * power(point.x, 9u);
    }
    return approx_eq_rel_f32(sum, 1.0 / 10.0, 0.000005);
}

// On [2, 6], with t = (x - 4) / 2 from -1 to 1 and P the Legendre polynomial of
// degree 4, (1 + t) P(t)^2 has degree 9. Its integral is
// 2 * 2/9, since the odd part cancels.
@expects(true)
fn test_gauss_legendre_5_highest_degree_mapped() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 5u; i++) {
        let point = gauss_legendre_5(i, 2.0, 6.0);
        let t = 0.5 * (point.x - 4.0);
        let p = legendre_pair(5u, t).x;
        sum += point.weight * (1.0 + t) * p * p;
    }
    return approx_eq_rel_f32(sum, 4.0 / 9.0, 0.00001);
}

// One degree higher, the square of the Legendre polynomial of degree 5 is zero
// at every point, so the rule returns 0 where the integral is
// 2 * 2/11.
@expects(true)
fn test_gauss_legendre_5_misses_next_degree() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 5u; i++) {
        let point = gauss_legendre_5(i, 2.0, 6.0);
        let p = legendre_pair(5u, 0.5 * (point.x - 4.0)).y;
        sum += point.weight * p * p;
    }
    return approx_eq_abs_f32(sum, 0.0, 0.000001);
}

// The integral of x^10 from 0 to 1 is 1/11. The rule falls short of it by
// its known error, (n!)^4 / ((2n + 1) ((2n)!)^2), which is at least five times
// this tolerance.
@expects(true)
fn test_gauss_legendre_5_known_error() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 5u; i++) {
        let point = gauss_legendre_5(i, 0.0, 1.0);
        sum += point.weight * power(point.x, 10u);
    }
    return approx_eq_abs_f32(sum, 0.09090765936004033, 0.00000025);
}

// From 7 down to 3, the points run downward strictly inside the interval and the
// integral of x is -20.
@expects(vec2<bool>(true))
fn test_gauss_legendre_5_reversed() -> vec2<bool> {
    var sum = 0.0;
    var previous = 7.0;
    var ordered = true;
    for(var i = 0u; i < 5u; i++) {
        let point = gauss_legendre_5(i, 7.0, 3.0);
        sum += point.weight * point.x;
        ordered = ordered && point.x < previous;
        previous = point.x;
    }
    return vec2(ordered && previous > 3.0, approx_eq_rel_f32(sum, -20.0, 0.000002));
}

@expects(true)
fn test_gauss_legendre_5_empty_interval() -> bool {
    var clean = true;
    for(var i = 0u; i < 5u; i++) {
        let point = gauss_legendre_5(i, 1.5, 1.5);
        clean = clean && point.x == 1.5 && point.weight == 0.0;
    }
    return clean;
}

// 8 points.

// The highest exact degree is 15: the integral of x^15 from 0 to 1 is
// 1/16. The tolerance is about 40 ULP: raising a point to that power
// multiplies its relative rounding error by 15.
@expects(true)
fn test_gauss_legendre_8_highest_degree_monomial() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 8u; i++) {
        let point = gauss_legendre_8(i, 0.0, 1.0);
        sum += point.weight * power(point.x, 15u);
    }
    return approx_eq_rel_f32(sum, 1.0 / 16.0, 0.000005);
}

// On [2, 6], with t = (x - 4) / 2 from -1 to 1 and P the Legendre polynomial of
// degree 7, (1 + t) P(t)^2 has degree 15. Its integral is
// 2 * 2/15, since the odd part cancels.
@expects(true)
fn test_gauss_legendre_8_highest_degree_mapped() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 8u; i++) {
        let point = gauss_legendre_8(i, 2.0, 6.0);
        let t = 0.5 * (point.x - 4.0);
        let p = legendre_pair(8u, t).x;
        sum += point.weight * (1.0 + t) * p * p;
    }
    return approx_eq_rel_f32(sum, 4.0 / 15.0, 0.00001);
}

// One degree higher, the square of the Legendre polynomial of degree 8 is zero
// at every point, so the rule returns 0 where the integral is
// 2 * 2/17.
@expects(true)
fn test_gauss_legendre_8_misses_next_degree() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 8u; i++) {
        let point = gauss_legendre_8(i, 2.0, 6.0);
        let p = legendre_pair(8u, 0.5 * (point.x - 4.0)).y;
        sum += point.weight * p * p;
    }
    return approx_eq_abs_f32(sum, 0.0, 0.000001);
}

// From 7 down to 3, the points run downward strictly inside the interval and the
// integral of x is -20.
@expects(vec2<bool>(true))
fn test_gauss_legendre_8_reversed() -> vec2<bool> {
    var sum = 0.0;
    var previous = 7.0;
    var ordered = true;
    for(var i = 0u; i < 8u; i++) {
        let point = gauss_legendre_8(i, 7.0, 3.0);
        sum += point.weight * point.x;
        ordered = ordered && point.x < previous;
        previous = point.x;
    }
    return vec2(ordered && previous > 3.0, approx_eq_rel_f32(sum, -20.0, 0.000002));
}

@expects(true)
fn test_gauss_legendre_8_empty_interval() -> bool {
    var clean = true;
    for(var i = 0u; i < 8u; i++) {
        let point = gauss_legendre_8(i, 1.5, 1.5);
        clean = clean && point.x == 1.5 && point.weight == 0.0;
    }
    return clean;
}

// 16 points.

// The highest exact degree is 31: the integral of x^31 from 0 to 1 is
// 1/32. The tolerance is about 40 ULP: raising a point to that power
// multiplies its relative rounding error by 31.
@expects(true)
fn test_gauss_legendre_16_highest_degree_monomial() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 16u; i++) {
        let point = gauss_legendre_16(i, 0.0, 1.0);
        sum += point.weight * power(point.x, 31u);
    }
    return approx_eq_rel_f32(sum, 1.0 / 32.0, 0.000005);
}

// On [2, 6], with t = (x - 4) / 2 from -1 to 1 and P the Legendre polynomial of
// degree 15, (1 + t) P(t)^2 has degree 31. Its integral is
// 2 * 2/31, since the odd part cancels.
@expects(true)
fn test_gauss_legendre_16_highest_degree_mapped() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 16u; i++) {
        let point = gauss_legendre_16(i, 2.0, 6.0);
        let t = 0.5 * (point.x - 4.0);
        let p = legendre_pair(16u, t).x;
        sum += point.weight * (1.0 + t) * p * p;
    }
    return approx_eq_rel_f32(sum, 4.0 / 31.0, 0.00001);
}

// One degree higher, the square of the Legendre polynomial of degree 16 is zero
// at every point, so the rule returns 0 where the integral is
// 2 * 2/33.
@expects(true)
fn test_gauss_legendre_16_misses_next_degree() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 16u; i++) {
        let point = gauss_legendre_16(i, 2.0, 6.0);
        let p = legendre_pair(16u, 0.5 * (point.x - 4.0)).y;
        sum += point.weight * p * p;
    }
    return approx_eq_abs_f32(sum, 0.0, 0.000001);
}

// From 7 down to 3, the points run downward strictly inside the interval and the
// integral of x is -20.
@expects(vec2<bool>(true))
fn test_gauss_legendre_16_reversed() -> vec2<bool> {
    var sum = 0.0;
    var previous = 7.0;
    var ordered = true;
    for(var i = 0u; i < 16u; i++) {
        let point = gauss_legendre_16(i, 7.0, 3.0);
        sum += point.weight * point.x;
        ordered = ordered && point.x < previous;
        previous = point.x;
    }
    return vec2(ordered && previous > 3.0, approx_eq_rel_f32(sum, -20.0, 0.000002));
}

@expects(true)
fn test_gauss_legendre_16_empty_interval() -> bool {
    var clean = true;
    for(var i = 0u; i < 16u; i++) {
        let point = gauss_legendre_16(i, 1.5, 1.5);
        clean = clean && point.x == 1.5 && point.weight == 0.0;
    }
    return clean;
}

// The largest wave count the module introduction gives for each rule. The
// integral of cos(2 pi m (x - 1/2)) from 0 to 1 is sin(pi m) / (pi m), and by
// symmetry this phase has the largest error. The tolerance is the documented
// 0.001 plus 2^-11, which WGSL allows for `cos`.

@expects(true)
fn test_gauss_legendre_2_documented_cycles() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 2u; i++) {
        let point = gauss_legendre_2(i, 0.0, 1.0);
        sum += point.weight * cos(6.283185307179586 * 0.2 * (point.x - 0.5));
    }
    return approx_eq_abs_f32(sum, 0.93548928378863903, 0.0015);
}

@expects(true)
fn test_gauss_legendre_3_documented_cycles() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 3u; i++) {
        let point = gauss_legendre_3(i, 0.0, 1.0);
        sum += point.weight * cos(6.283185307179586 * 0.5 * (point.x - 0.5));
    }
    return approx_eq_abs_f32(sum, 0.63661977236758134, 0.0015);
}

@expects(true)
fn test_gauss_legendre_4_documented_cycles() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 4u; i++) {
        let point = gauss_legendre_4(i, 0.0, 1.0);
        sum += point.weight * cos(6.283185307179586 * 0.9 * (point.x - 0.5));
    }
    return approx_eq_abs_f32(sum, 0.10929240478705181, 0.0015);
}

@expects(true)
fn test_gauss_legendre_5_documented_cycles() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 5u; i++) {
        let point = gauss_legendre_5(i, 0.0, 1.0);
        sum += point.weight * cos(6.283185307179586 * 1.4 * (point.x - 0.5));
    }
    return approx_eq_abs_f32(sum, -0.21623620818304484, 0.0015);
}

@expects(true)
fn test_gauss_legendre_8_documented_cycles() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 8u; i++) {
        let point = gauss_legendre_8(i, 0.0, 1.0);
        sum += point.weight * cos(6.283185307179586 * 2.9 * (point.x - 0.5));
    }
    return approx_eq_abs_f32(sum, 0.033918332520119554, 0.0015);
}

@expects(true)
fn test_gauss_legendre_16_documented_cycles() -> bool {
    var sum = 0.0;
    for(var i = 0u; i < 16u; i++) {
        let point = gauss_legendre_16(i, 0.0, 1.0);
        sum += point.weight * cos(6.283185307179586 * 7.3 * (point.x - 0.5));
    }
    return approx_eq_abs_f32(sum, -0.03527645306852623, 0.0015);
}

// The example in the module introduction, and the advice on splitting.

fn integrate_bell(a: f32, b: f32) -> f32 {
    var sum = 0.0;
    for(var i = 0u; i < 4u; i++) {
        let point = gauss_legendre_4(i, a, b);
        sum += point.weight * exp(-point.x * point.x);
    }
    return sum;
}

@expects(true)
fn test_integrate_bell_example() -> bool {
    // sqrt(pi)/2 erf(1). The rule's own error is 3.4e-7, and `exp` adds a few ULP.
    return approx_eq_abs_f32(integrate_bell(0.0, 1.0), 0.74682413281242703, 0.000001);
}

@expects(true)
fn test_split_at_corner() -> bool {
    // The integral of |x - 1/4| from 0 to 1 is (1/16 + 9/16) / 2. Each side of
    // the corner is linear, so two points per piece are exact.
    var sum = 0.0;
    for(var i = 0u; i < 2u; i++) {
        let low = gauss_legendre_2(i, 0.0, 0.25);
        let high = gauss_legendre_2(i, 0.25, 1.0);
        sum += low.weight * abs(low.x - 0.25) + high.weight * abs(high.x - 0.25);
    }
    return approx_eq_abs_f32(sum, 0.3125, 0.0000002);
}

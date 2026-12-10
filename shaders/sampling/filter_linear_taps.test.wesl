// Generated from src/shaders/sampling/filter_linear_taps.test.wesl.j2. Do not edit.
import nibe_gpu::sampling::filter_weights::{
    catmull_rom_linear_taps_1d,
    catmull_rom_linear_taps_2d,
    catmull_rom_linear_taps_3d,
    cubic_bspline_derivative_linear_taps_1d,
    cubic_bspline_derivative_linear_taps_2d,
    cubic_bspline_derivative_linear_taps_3d,
    cubic_bspline_linear_taps_1d,
    cubic_bspline_linear_taps_2d,
    cubic_bspline_linear_taps_3d,
    cubic_bspline_second_derivative_weights
};
import nibe_gpu::math::interpolation::{bilinear_f32, trilinear_f32};
import nibe_gpu::math::float::comparison::{approx_eq_f32, approx_eq_vec3f, approx_eq_vec4f};

// Texel values that follow no low-degree polynomial: a parabola plus a jump
// on odd texels, with the axes mixed so that the 2D and 3D data aren't
// separable.
fn texel_1d(i: i32) -> f32 {
    let x = f32(i);
    return 0.5 * x * x - 3.0 * x + select(0.0, 2.0, (i & 1i) == 1i);
}

fn texel_2d(i: vec2i) -> f32 {
    return texel_1d(i.x) + 2.0 * texel_1d(i.y) + 0.25 * f32(i.x * i.y);
}

fn texel_3d(i: vec3i) -> f32 {
    return texel_2d(i.xy) - texel_1d(i.z) + 0.125 * f32(i.x * i.z - i.y * i.z);
}

// The cubic weights of taps `base - 1` to `base + 2`, written as polynomials
// in `t` independently of the library.
fn expected_bspline_weights(t: f32) -> vec4f {
    let t2 = t * t;
    let t3 = t2 * t;
    return vec4f(
            (1.0 - 3.0 * t + 3.0 * t2 - t3) / 6.0,
            (4.0 - 6.0 * t2 + 3.0 * t3) / 6.0,
            (1.0 + 3.0 * t + 3.0 * t2 - 3.0 * t3) / 6.0,
            t3 / 6.0,
        );
}

fn expected_catmull_rom_weights(t: f32) -> vec4f {
    let t2 = t * t;
    let t3 = t2 * t;
    return vec4f(
            (-t3 + 2.0 * t2 - t) / 2.0,
            (3.0 * t3 - 5.0 * t2 + 2.0) / 2.0,
            (-3.0 * t3 + 4.0 * t2 + t) / 2.0,
            (t3 - t2) / 2.0,
        );
}

// What a linear sampler returns at a continuous texel coordinate, without
// the hardware's rounding of the position.
fn linear_sample_1d(x: f32) -> f32 {
    let base = floor(x - 0.5);
    let i = i32(base);
    return mix(texel_1d(i), texel_1d(i + 1i), x - 0.5 - base);
}

fn linear_sample_2d(p: vec2f) -> f32 {
    let base = floor(p - 0.5);
    let i = vec2i(base);
    return bilinear_f32(
            texel_2d(i),
            texel_2d(i + vec2i(1i, 0i)),
            texel_2d(i + vec2i(0i, 1i)),
            texel_2d(i + vec2i(1i, 1i)),
            p - 0.5 - base,
        );
}

fn linear_sample_3d(p: vec3f) -> f32 {
    let base = floor(p - 0.5);
    let i = vec3i(base);
    return trilinear_f32(
            texel_3d(i),
            texel_3d(i + vec3i(1i, 0i, 0i)),
            texel_3d(i + vec3i(0i, 1i, 0i)),
            texel_3d(i + vec3i(1i, 1i, 0i)),
            texel_3d(i + vec3i(0i, 0i, 1i)),
            texel_3d(i + vec3i(1i, 0i, 1i)),
            texel_3d(i + vec3i(0i, 1i, 1i)),
            texel_3d(i + vec3i(1i, 1i, 1i)),
            p - 0.5 - base,
        );
}

// A cubic filter as a weighted sum of all the texels it reads, with the
// weights of each axis for texels `base - 1` to `base + 2`.
fn full_sum_1d(x: f32, wx: vec4f) -> f32 {
    let base = i32(floor(x - 0.5));
    var sum = 0.0;
    for(var k = 0i; k < 4i; k++) {
        sum += wx[k] * texel_1d(base - 1i + k);
    }
    return sum;
}

fn full_sum_2d(p: vec2f, wx: vec4f, wy: vec4f) -> f32 {
    let base = vec2i(floor(p - 0.5));
    var sum = 0.0;
    for(var j = 0i; j < 4i; j++) {
        for(var k = 0i; k < 4i; k++) {
            sum += wx[k] * wy[j] * texel_2d(base + vec2i(k - 1i, j - 1i));
        }
    }
    return sum;
}

fn full_sum_3d(p: vec3f, wx: vec4f, wy: vec4f, wz: vec4f) -> f32 {
    let base = vec3i(floor(p - 0.5));
    var sum = 0.0;
    for(var l = 0i; l < 4i; l++) {
        for(var j = 0i; j < 4i; j++) {
            for(var k = 0i; k < 4i; k++) {
                sum += wx[k] * wy[j] * wz[l] * texel_3d(base + vec3i(k - 1i, j - 1i, l - 1i));
            }
        }
    }
    return sum;
}

fn fraction_of(x: f32) -> f32 {
    return x - 0.5 - floor(x - 0.5);
}

// Both sides of each comparison below sum up to 64 rounded products of texel
// values below a few hundred, each with a relative error of about 6e-8.
fn filters_agree(a: f32, b: f32) -> bool {
    return approx_eq_f32(a, b, 1e-5, 1e-5);
}

// The two B-spline samples per axis, blended at `fraction`, match the full
// filter.
fn bspline_taps_match_1d(x: f32) -> bool {
    let taps = cubic_bspline_linear_taps_1d(x);
    let blended = mix(linear_sample_1d(taps.low), linear_sample_1d(taps.high), taps.fraction);
    return filters_agree(blended, full_sum_1d(x, expected_bspline_weights(fraction_of(x))));
}

fn bspline_taps_match_2d(p: vec2f) -> bool {
    let taps = cubic_bspline_linear_taps_2d(p);
    let blended = bilinear_f32(
            linear_sample_2d(taps.low),
            linear_sample_2d(vec2f(taps.high.x, taps.low.y)),
            linear_sample_2d(vec2f(taps.low.x, taps.high.y)),
            linear_sample_2d(taps.high),
            taps.fraction,
        );
    let full = full_sum_2d(
            p,
            expected_bspline_weights(fraction_of(p.x)),
            expected_bspline_weights(fraction_of(p.y)),
        );
    return filters_agree(blended, full);
}

fn bspline_taps_match_3d(p: vec3f) -> bool {
    let taps = cubic_bspline_linear_taps_3d(p);
    let blended = trilinear_f32(
            linear_sample_3d(taps.low),
            linear_sample_3d(vec3f(taps.high.x, taps.low.y, taps.low.z)),
            linear_sample_3d(vec3f(taps.low.x, taps.high.y, taps.low.z)),
            linear_sample_3d(vec3f(taps.high.x, taps.high.y, taps.low.z)),
            linear_sample_3d(vec3f(taps.low.x, taps.low.y, taps.high.z)),
            linear_sample_3d(vec3f(taps.high.x, taps.low.y, taps.high.z)),
            linear_sample_3d(vec3f(taps.low.x, taps.high.y, taps.high.z)),
            linear_sample_3d(taps.high),
            taps.fraction,
        );
    let full = full_sum_3d(
            p,
            expected_bspline_weights(fraction_of(p.x)),
            expected_bspline_weights(fraction_of(p.y)),
            expected_bspline_weights(fraction_of(p.z)),
        );
    return filters_agree(blended, full);
}

// The three Catmull–Rom samples per axis, weighted by the products of their
// axes' weights, match the full filter.
fn catmull_rom_taps_match_1d(x: f32) -> bool {
    let taps = catmull_rom_linear_taps_1d(x);
    let weighted =
        taps.low_weight * linear_sample_1d(taps.low)
        + taps.middle_weight * linear_sample_1d(taps.middle)
        + taps.high_weight * linear_sample_1d(taps.high);
    return filters_agree(weighted, full_sum_1d(x, expected_catmull_rom_weights(fraction_of(x))));
}

fn catmull_rom_taps_match_2d(p: vec2f) -> bool {
    let taps = catmull_rom_linear_taps_2d(p);
    let xs = vec3f(taps.low.x, taps.middle.x, taps.high.x);
    let ys = vec3f(taps.low.y, taps.middle.y, taps.high.y);
    let wx = vec3f(taps.low_weight.x, taps.middle_weight.x, taps.high_weight.x);
    let wy = vec3f(taps.low_weight.y, taps.middle_weight.y, taps.high_weight.y);
    var weighted = 0.0;
    for(var j = 0i; j < 3i; j++) {
        for(var k = 0i; k < 3i; k++) {
            weighted += wx[k] * wy[j] * linear_sample_2d(vec2f(xs[k], ys[j]));
        }
    }
    let full = full_sum_2d(
            p,
            expected_catmull_rom_weights(fraction_of(p.x)),
            expected_catmull_rom_weights(fraction_of(p.y)),
        );
    return filters_agree(weighted, full);
}

fn catmull_rom_taps_match_3d(p: vec3f) -> bool {
    let taps = catmull_rom_linear_taps_3d(p);
    let xs = vec3f(taps.low.x, taps.middle.x, taps.high.x);
    let ys = vec3f(taps.low.y, taps.middle.y, taps.high.y);
    let zs = vec3f(taps.low.z, taps.middle.z, taps.high.z);
    let wx = vec3f(taps.low_weight.x, taps.middle_weight.x, taps.high_weight.x);
    let wy = vec3f(taps.low_weight.y, taps.middle_weight.y, taps.high_weight.y);
    let wz = vec3f(taps.low_weight.z, taps.middle_weight.z, taps.high_weight.z);
    var weighted = 0.0;
    for(var l = 0i; l < 3i; l++) {
        for(var j = 0i; j < 3i; j++) {
            for(var k = 0i; k < 3i; k++) {
                weighted += wx[k] * wy[j] * wz[l] * linear_sample_3d(vec3f(xs[k], ys[j], zs[l]));
            }
        }
    }
    let full = full_sum_3d(
            p,
            expected_catmull_rom_weights(fraction_of(p.x)),
            expected_catmull_rom_weights(fraction_of(p.y)),
            expected_catmull_rom_weights(fraction_of(p.z)),
        );
    return filters_agree(weighted, full);
}

// What a linear sampler returns at `x` from a texture that is one at texel
// `at` and zero elsewhere, without the hardware's rounding of the position.
fn impulse_sample(x: f32, at: i32) -> f32 {
    let base = floor(x - 0.5);
    let fraction = x - 0.5 - base;
    let i = i32(base);
    return select(0.0, 1.0 - fraction, i == at) + select(0.0, fraction, i + 1i == at);
}

// The weight the B-spline samples give texel `at`.
fn bspline_impulse(x: f32, at: i32) -> f32 {
    let taps = cubic_bspline_linear_taps_1d(x);
    return mix(impulse_sample(taps.low, at), impulse_sample(taps.high, at), taps.fraction);
}

// The weights the B-spline samples give texels `base - 1` to `base + 1`.
fn bspline_impulses(x: f32) -> vec3f {
    let base = i32(floor(x - 0.5));
    return vec3f(
            bspline_impulse(x, base - 1i),
            bspline_impulse(x, base),
            bspline_impulse(x, base + 1i),
        );
}

// The weights the Catmull–Rom samples give texels `base - 1` to `base + 2`.
fn catmull_rom_impulses(x: f32) -> vec4f {
    let taps = catmull_rom_linear_taps_1d(x);
    let base = i32(floor(x - 0.5));
    var weights = vec4f(0.0);
    for(var k = 0i; k < 4i; k++) {
        let at = base - 1i + k;
        weights[k] =
            taps.low_weight * impulse_sample(taps.low, at)
            + taps.middle_weight * impulse_sample(taps.middle, at)
            + taps.high_weight * impulse_sample(taps.high, at);
    }
    return weights;
}

// At a texel centre the low sample sits 0.8 of the way from texel 1 to
// texel 2, the high sample on texel 3, and the high sample weighs 1/6.
@expects(true)
fn test_cubic_bspline_linear_taps_at_centre() -> bool {
    let taps = cubic_bspline_linear_taps_1d(2.5);
    return approx_eq_vec3f(
            vec3f(taps.low, taps.high, taps.fraction),
            vec3f(2.3, 3.5, 0.16666667),
            3e-7,
            3e-7,
        );
}

// Fractions at both ends, where one pair's weight is smallest, and between,
// including coordinates below zero.
@expects(vec4<bool>(true))
fn test_cubic_bspline_linear_taps_1d_matches_filter() -> vec4<bool> {
    return vec4(
            bspline_taps_match_1d(4.5),
            bspline_taps_match_1d(5.4990234),
            bspline_taps_match_1d(1.875),
            bspline_taps_match_1d(-2.3),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_linear_taps_2d_matches_filter() -> vec4<bool> {
    return vec4(
            bspline_taps_match_2d(vec2f(3.5, 6.25)),
            bspline_taps_match_2d(vec2f(-1.7, 2.9)),
            bspline_taps_match_2d(vec2f(0.6, 5.4990234)),
            bspline_taps_match_2d(vec2f(7.125, -0.375)),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_linear_taps_3d_matches_filter() -> vec4<bool> {
    return vec4(
            bspline_taps_match_3d(vec3f(3.5, 6.25, 1.0)),
            bspline_taps_match_3d(vec3f(-1.7, 2.9, 4.4990234)),
            bspline_taps_match_3d(vec3f(0.6, 5.5, -2.125)),
            bspline_taps_match_3d(vec3f(7.125, -0.375, 2.75)),
        );
}

// At the edges of the supported range the sample positions round to 2^-10 of
// a texel, which moves at most 2^-10 of each sample's weight, below 2e-3.
// Larger rounding there would move a visible share of the weight.
@expects(vec2<bool>(true))
fn test_cubic_bspline_linear_taps_range_ends() -> vec2<bool> {
    let expected = vec3f(0.16666667, 0.6666667, 0.16666667);
    return vec2(
            approx_eq_vec3f(bspline_impulses(32767.5), expected, 2e-3, 0.0),
            approx_eq_vec3f(bspline_impulses(-32767.5), expected, 2e-3, 0.0),
        );
}

// At a texel centre only the middle sample has weight, on that texel; halfway
// between centres the middle sample sits halfway too.
@expects(vec2<bool>(true))
fn test_catmull_rom_linear_taps_examples() -> vec2<bool> {
    let centre = catmull_rom_linear_taps_1d(2.5);
    let halfway = catmull_rom_linear_taps_1d(3.0);
    return vec2(
            approx_eq_vec3f(
                vec3f(centre.low, centre.middle, centre.high),
                vec3f(1.5, 2.5, 4.5),
                0.0,
                0.0,
            ) && approx_eq_vec3f(
                vec3f(centre.low_weight, centre.middle_weight, centre.high_weight),
                vec3f(0.0, 1.0, 0.0),
                3e-7,
                0.0,
            ),
            approx_eq_vec3f(
                vec3f(halfway.low, halfway.middle, halfway.high),
                vec3f(1.5, 3.0, 4.5),
                3e-7,
                0.0,
            ) && approx_eq_vec3f(
                vec3f(halfway.low_weight, halfway.middle_weight, halfway.high_weight),
                vec3f(-0.0625, 1.125, -0.0625),
                3e-7,
                0.0,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_catmull_rom_linear_taps_1d_matches_filter() -> vec4<bool> {
    return vec4(
            catmull_rom_taps_match_1d(4.5),
            catmull_rom_taps_match_1d(5.4990234),
            catmull_rom_taps_match_1d(1.875),
            catmull_rom_taps_match_1d(-2.3),
        );
}

@expects(vec4<bool>(true))
fn test_catmull_rom_linear_taps_2d_matches_filter() -> vec4<bool> {
    return vec4(
            catmull_rom_taps_match_2d(vec2f(3.5, 6.25)),
            catmull_rom_taps_match_2d(vec2f(-1.7, 2.9)),
            catmull_rom_taps_match_2d(vec2f(0.6, 5.4990234)),
            catmull_rom_taps_match_2d(vec2f(7.125, -0.375)),
        );
}

@expects(vec4<bool>(true))
fn test_catmull_rom_linear_taps_3d_matches_filter() -> vec4<bool> {
    return vec4(
            catmull_rom_taps_match_3d(vec3f(3.5, 6.25, 1.0)),
            catmull_rom_taps_match_3d(vec3f(-1.7, 2.9, 4.4990234)),
            catmull_rom_taps_match_3d(vec3f(0.6, 5.5, -2.125)),
            catmull_rom_taps_match_3d(vec3f(7.125, -0.375, 2.75)),
        );
}

// As for the B-spline, at a fraction of 0.25 where the middle sample sits
// between texel centres. The middle sample weighs about 1.09, so rounding
// its position moves at most 1.1e-3 of weight.
@expects(vec2<bool>(true))
fn test_catmull_rom_linear_taps_range_ends() -> vec2<bool> {
    let expected = vec4f(-0.0703125, 0.8671875, 0.2265625, -0.0234375);
    return vec2(
            approx_eq_vec4f(catmull_rom_impulses(32766.75), expected, 2e-3, 0.0),
            approx_eq_vec4f(catmull_rom_impulses(-32767.25), expected, 2e-3, 0.0),
        );
}

// The derivatives of `expected_bspline_weights`, written as polynomials in
// `t` independently of the library.
fn expected_bspline_derivative_weights(t: f32) -> vec4f {
    let t2 = t * t;
    return vec4f(
            (-3.0 + 6.0 * t - 3.0 * t2) / 6.0,
            (-12.0 * t + 9.0 * t2) / 6.0,
            (3.0 + 6.0 * t - 9.0 * t2) / 6.0,
            3.0 * t2 / 6.0,
        );
}

// Each slope below is the difference of blended linear samples, compared with
// a sum of up to 64 products. Texel values stay below about 150 and the
// magnitudes of the slope weights sum to at most 3/2 on each axis, so both
// sides take a few roundings of values up to a few hundred, about 1e-4 in
// all. Neighbouring 1D texels differ by at least 1/2, so moving a sample by
// 1/100 of a texel changes a 1D slope by more than 3/4 * 1/2 * 1/100, about
// 4e-3.
fn slopes_agree(a: f32, b: f32) -> bool {
    return approx_eq_f32(a, b, 5e-4, 0.0);
}

// The difference of the two samples, weighed by `weight`, matches the full
// derivative filter.
fn bspline_slope_taps_match_1d(x: f32) -> bool {
    let taps = cubic_bspline_derivative_linear_taps_1d(x);
    let slope = taps.weight * (linear_sample_1d(taps.high) - linear_sample_1d(taps.low));
    return slopes_agree(slope, full_sum_1d(x, expected_bspline_derivative_weights(fraction_of(x))));
}

// Each component samples the derivative taps on its own axis and the value
// taps on the other, blended at the value taps' `fraction`.
fn bspline_slope_taps_match_2d(p: vec2f) -> vec2<bool> {
    let slope = cubic_bspline_derivative_linear_taps_2d(p);
    let value = cubic_bspline_linear_taps_2d(p);
    let along_x = slope.weight.x * mix(
            linear_sample_2d(vec2f(slope.high.x, value.low.y))
            - linear_sample_2d(vec2f(slope.low.x, value.low.y)),
            linear_sample_2d(vec2f(slope.high.x, value.high.y))
            - linear_sample_2d(vec2f(slope.low.x, value.high.y)),
            value.fraction.y,
        );
    let along_y = slope.weight.y * mix(
            linear_sample_2d(vec2f(value.low.x, slope.high.y))
            - linear_sample_2d(vec2f(value.low.x, slope.low.y)),
            linear_sample_2d(vec2f(value.high.x, slope.high.y))
            - linear_sample_2d(vec2f(value.high.x, slope.low.y)),
            value.fraction.x,
        );
    let wx = expected_bspline_weights(fraction_of(p.x));
    let wy = expected_bspline_weights(fraction_of(p.y));
    let dx = expected_bspline_derivative_weights(fraction_of(p.x));
    let dy = expected_bspline_derivative_weights(fraction_of(p.y));
    return vec2(
            slopes_agree(along_x, full_sum_2d(p, dx, wy)),
            slopes_agree(along_y, full_sum_2d(p, wx, dy)),
        );
}

// The slope along axis `axis` (0 for `x`, 1 for `y`, 2 for `z`) of the 3D
// texels at `p`, from the derivative taps on that axis and the value taps on
// the other two, `u` and `v`.
fn bspline_slope_3d(p: vec3f, axis: i32) -> f32 {
    let slope = cubic_bspline_derivative_linear_taps_3d(p);
    let value = cubic_bspline_linear_taps_3d(p);
    let u = (axis + 1i) % 3i;
    let v = (axis + 2i) % 3i;
    var blended = vec2f(0.0);
    for(var side = 0i; side < 2i; side++) {
        var corners = vec4f(0.0);
        for(var corner = 0i; corner < 4i; corner++) {
            var at = vec3f(0.0);
            at[axis] = select(slope.low[axis], slope.high[axis], side == 1i);
            at[u] = select(value.low[u], value.high[u], (corner & 1i) == 1i);
            at[v] = select(value.low[v], value.high[v], (corner & 2i) == 2i);
            corners[corner] = linear_sample_3d(at);
        }
        blended[side] = bilinear_f32(
                corners.x,
                corners.y,
                corners.z,
                corners.w,
                vec2f(value.fraction[u], value.fraction[v]),
            );
    }
    return slope.weight[axis] * (blended.y - blended.x);
}

fn bspline_slope_taps_match_3d(p: vec3f) -> vec3<bool> {
    let wx = expected_bspline_weights(fraction_of(p.x));
    let wy = expected_bspline_weights(fraction_of(p.y));
    let wz = expected_bspline_weights(fraction_of(p.z));
    let dx = expected_bspline_derivative_weights(fraction_of(p.x));
    let dy = expected_bspline_derivative_weights(fraction_of(p.y));
    let dz = expected_bspline_derivative_weights(fraction_of(p.z));
    return vec3(
            slopes_agree(bspline_slope_3d(p, 0i), full_sum_3d(p, dx, wy, wz)),
            slopes_agree(bspline_slope_3d(p, 1i), full_sum_3d(p, wx, dy, wz)),
            slopes_agree(bspline_slope_3d(p, 2i), full_sum_3d(p, wx, wy, dz)),
        );
}

// The slope weights the two samples give texels `base - 1` to `base + 2`.
fn bspline_slope_impulses(x: f32) -> vec4f {
    let taps = cubic_bspline_derivative_linear_taps_1d(x);
    let base = i32(floor(x - 0.5));
    var weights = vec4f(0.0);
    for(var k = 0i; k < 4i; k++) {
        let at = base - 1i + k;
        weights[k] = taps.weight * (impulse_sample(taps.high, at) - impulse_sample(taps.low, at));
    }
    return weights;
}

// At a texel centre the samples sit on the centres either side, a central
// difference; halfway between centres they sit a third of a texel inside
// their pairs, towards the coordinate, and the difference weighs 3/4.
@expects(vec2<bool>(true))
fn test_cubic_bspline_derivative_linear_taps_examples() -> vec2<bool> {
    let centre = cubic_bspline_derivative_linear_taps_1d(2.5);
    let halfway = cubic_bspline_derivative_linear_taps_1d(3.0);
    return vec2(
            approx_eq_vec3f(
                vec3f(centre.low, centre.high, centre.weight),
                vec3f(1.5, 3.5, 0.5),
                3e-7,
                0.0,
            ),
            approx_eq_vec3f(
                vec3f(halfway.low, halfway.high, halfway.weight),
                vec3f(2.3333333, 3.6666667, 0.75),
                5e-7,
                0.0,
            ),
        );
}

// The weights each texel gets from the two samples are the derivative
// weights, at fractions near both ends and between. The positions near 3
// round to about 2.4e-7 of a texel, which moves at most that much weight.
@expects(vec4<bool>(true))
fn test_cubic_bspline_derivative_linear_taps_impulses() -> vec4<bool> {
    return vec4(
            approx_eq_vec4f(
                bspline_slope_impulses(2.5),
                expected_bspline_derivative_weights(0.0),
                1e-6,
                0.0,
            ),
            approx_eq_vec4f(
                bspline_slope_impulses(2.75),
                expected_bspline_derivative_weights(0.25),
                1e-6,
                0.0,
            ),
            approx_eq_vec4f(
                bspline_slope_impulses(3.4),
                expected_bspline_derivative_weights(fraction_of(3.4)),
                1e-6,
                0.0,
            ),
            approx_eq_vec4f(
                bspline_slope_impulses(3.4990234),
                expected_bspline_derivative_weights(fraction_of(3.4990234)),
                1e-6,
                0.0,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_derivative_linear_taps_1d_matches_filter() -> vec4<bool> {
    return vec4(
            bspline_slope_taps_match_1d(4.5),
            bspline_slope_taps_match_1d(5.4990234),
            bspline_slope_taps_match_1d(1.875),
            bspline_slope_taps_match_1d(-2.3),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_derivative_linear_taps_2d_matches_filter() -> vec4<bool> {
    return vec4(
            all(bspline_slope_taps_match_2d(vec2f(3.5, 6.25))),
            all(bspline_slope_taps_match_2d(vec2f(-1.7, 2.9))),
            all(bspline_slope_taps_match_2d(vec2f(0.6, 5.4990234))),
            all(bspline_slope_taps_match_2d(vec2f(7.125, -0.375))),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_derivative_linear_taps_3d_matches_filter() -> vec4<bool> {
    return vec4(
            all(bspline_slope_taps_match_3d(vec3f(3.5, 6.25, 1.0))),
            all(bspline_slope_taps_match_3d(vec3f(-1.7, 2.9, 4.4990234))),
            all(bspline_slope_taps_match_3d(vec3f(0.6, 5.5, -2.125))),
            all(bspline_slope_taps_match_3d(vec3f(7.125, -0.375, 2.75))),
        );
}

// At the edges of the supported range, at a fraction of 0.5 where both
// samples sit between texel centres, the sample positions round to 2^-10 of
// a texel. That moves at most 2^-10 of each sample's weight of 3/4, below
// 1e-3. Larger rounding there would move a visible share of the weight.
@expects(vec2<bool>(true))
fn test_cubic_bspline_derivative_linear_taps_range_ends() -> vec2<bool> {
    let expected = vec4f(-0.125, -0.625, 0.625, 0.125);
    return vec2(
            approx_eq_vec4f(bspline_slope_impulses(32767.0), expected, 2e-3, 0.0),
            approx_eq_vec4f(bspline_slope_impulses(-32767.0), expected, 2e-3, 0.0),
        );
}

// The mixed Hessian entry from the derivative taps on two axes, against the
// full sum with derivative weights on both. The weights multiply to at most
// 9/16 and the four samples stay below about 150, so the same tolerance as
// for slopes holds.
fn bspline_mixed_taps_match_2d(p: vec2f) -> bool {
    let slope = cubic_bspline_derivative_linear_taps_2d(p);
    let mixed = slope.weight.x * slope.weight.y
        * (linear_sample_2d(slope.high) - linear_sample_2d(vec2f(slope.high.x, slope.low.y))
            - linear_sample_2d(vec2f(slope.low.x, slope.high.y)) + linear_sample_2d(slope.low));
    let dx = expected_bspline_derivative_weights(fraction_of(p.x));
    let dy = expected_bspline_derivative_weights(fraction_of(p.y));
    return slopes_agree(mixed, full_sum_2d(p, dx, dy));
}

// The `x`-`y` entry in 3D, with the pairs along `z` blended at the value
// taps' `fraction`.
fn bspline_mixed_taps_match_3d(p: vec3f) -> bool {
    let slope = cubic_bspline_derivative_linear_taps_3d(p);
    let value = cubic_bspline_linear_taps_3d(p);
    var corners = vec4f(0.0);
    for(var corner = 0i; corner < 4i; corner++) {
        let x = select(slope.low.x, slope.high.x, (corner & 1i) == 1i);
        let y = select(slope.low.y, slope.high.y, (corner & 2i) == 2i);
        corners[corner] = mix(
                linear_sample_3d(vec3f(x, y, value.low.z)),
                linear_sample_3d(vec3f(x, y, value.high.z)),
                value.fraction.z,
            );
    }
    let mixed = slope.weight.x * slope.weight.y * (corners.w - corners.y - corners.z + corners.x);
    let dx = expected_bspline_derivative_weights(fraction_of(p.x));
    let dy = expected_bspline_derivative_weights(fraction_of(p.y));
    let wz = expected_bspline_weights(fraction_of(p.z));
    return slopes_agree(mixed, full_sum_3d(p, dx, dy, wz));
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_derivative_linear_taps_2d_mixed_entry() -> vec4<bool> {
    return vec4(
            bspline_mixed_taps_match_2d(vec2f(3.5, 6.25)),
            bspline_mixed_taps_match_2d(vec2f(-1.7, 2.9)),
            bspline_mixed_taps_match_2d(vec2f(0.6, 5.4990234)),
            bspline_mixed_taps_match_2d(vec2f(7.125, -0.375)),
        );
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_derivative_linear_taps_3d_mixed_entry() -> vec4<bool> {
    return vec4(
            bspline_mixed_taps_match_3d(vec3f(3.5, 6.25, 1.0)),
            bspline_mixed_taps_match_3d(vec3f(-1.7, 2.9, 4.4990234)),
            bspline_mixed_taps_match_3d(vec3f(0.6, 5.5, -2.125)),
            bspline_mixed_taps_match_3d(vec3f(7.125, -0.375, 2.75)),
        );
}

// The curvature from three linear samples one texel apart, as
// `cubic_bspline_second_derivative_weights` describes, matches the full sum
// with those weights. The weights' magnitudes sum to at most 4 and the
// samples stay below about 150, so a few roundings of values up to 600 leave
// errors near 1e-4, as for slopes.
fn three_sample_curvature_matches_1d(x: f32) -> bool {
    let curvature = linear_sample_1d(x - 1.0) - 2.0 * linear_sample_1d(x)
        + linear_sample_1d(x + 1.0);
    return slopes_agree(
            curvature,
            full_sum_1d(x, cubic_bspline_second_derivative_weights(fraction_of(x))),
        );
}

// In 2D the samples shift along `x` only, and the value taps filter `y`.
fn three_sample_curvature_matches_2d(p: vec2f) -> bool {
    let value = cubic_bspline_linear_taps_2d(p);
    var rows = vec2f(0.0);
    for(var j = 0i; j < 2i; j++) {
        let y = select(value.low.y, value.high.y, j == 1i);
        rows[j] = linear_sample_2d(vec2f(p.x - 1.0, y)) - 2.0 * linear_sample_2d(vec2f(p.x, y))
            + linear_sample_2d(vec2f(p.x + 1.0, y));
    }
    let curvature = mix(rows.x, rows.y, value.fraction.y);
    let cx = cubic_bspline_second_derivative_weights(fraction_of(p.x));
    let wy = expected_bspline_weights(fraction_of(p.y));
    return slopes_agree(curvature, full_sum_2d(p, cx, wy));
}

@expects(vec4<bool>(true))
fn test_cubic_bspline_second_derivative_weights_three_samples() -> vec4<bool> {
    return vec4(
            three_sample_curvature_matches_1d(4.5) && three_sample_curvature_matches_1d(5.4990234),
            three_sample_curvature_matches_1d(1.875) && three_sample_curvature_matches_1d(-2.3),
            three_sample_curvature_matches_2d(vec2f(3.5, 6.25))
            && three_sample_curvature_matches_2d(vec2f(-1.7, 2.9)),
            three_sample_curvature_matches_2d(vec2f(0.6, 5.4990234))
            && three_sample_curvature_matches_2d(vec2f(7.125, -0.375)),
        );
}

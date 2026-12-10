// Generated from src/shaders/filtering/dither.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::dither::{
    bayer_threshold,
    dither_f32,
    dither_vec2f,
    dither_vec3f,
    dither_vec4f
};
import nibe_gpu::math::float::comparison::{
    approx_eq_each_f32,
    approx_eq_each_vec2f,
    approx_eq_each_vec3f
};

// Results other than the end levels may be off by 2.5 ULP; this relative
// tolerance allows 4 ULP.
const rel_tol = 4.8e-7;

// The largest `f32` below 1.
const below_one = 0.99999994;

// Returns the sum of the level numbers `value` dithers to over one
// `size` × `size` Bayer tile.
fn tile_level_sum(value: f32, size: u32, levels: u32) -> u32 {
    let top = f32(levels - 1u);
    var sum = 0u;
    for(var i = 0u; i < size * size; i++) {
        let threshold = bayer_threshold(vec2u(i % size, i / size), size);
        sum += u32(round(dither_f32(value, threshold, levels) * top));
    }
    return sum;
}

// Returns whether the tile average is right for every value
// `i * half_step` in [0, 1], where `half_step` must be
// `1 / (2 * (levels - 1) * size * size)`, a power of two so that every
// value and sum inside `dither` is exact. Value `i * half_step` is `i / 2`
// fine steps, so the level sum over the tile must be `i / 2` rounded to the
// nearest whole number, halves up: `(i + 1) / 2` in integer division.
fn tile_averages_match(size: u32, levels: u32, half_step: f32) -> bool {
    let count = 2u * (levels - 1u) * size * size;
    var ok = true;
    for(var i = 0u; i <= count; i++) {
        ok = ok && tile_level_sum(f32(i) * half_step, size, levels) == (i + 1u) / 2u;
    }
    return ok;
}

// Over a whole tile, every multiple of half a fine step averages to the
// nearest fine step, at two tile sizes and three level counts.
@expects(vec4<bool>(true))
fn test_dither_tile_average() -> vec4<bool> {
    return vec4(
            tile_averages_match(4u, 2u, 1.0 / 32.0),
            tile_averages_match(4u, 5u, 1.0 / 128.0),
            tile_averages_match(8u, 2u, 1.0 / 128.0),
            tile_averages_match(8u, 17u, 1.0 / 2048.0),
        );
}

// 0.2 at 2 levels is 0.8 of the four pixels of a 2×2 tile, which rounds to
// one pixel at 1.0.
@expects(1u)
fn test_dither_rounds_to_nearest() -> u32 {
    return tile_level_sum(0.2, 2u, 2u);
}

// A fraction of exactly `1 - threshold` past a level rounds up; less rounds
// down. With 3 levels, 0.25 is half way from 0 to 0.5.
@expects(vec2<bool>(true))
fn test_dither_rounding_point() -> vec2<bool> {
    return vec2(
            approx_eq_each_f32(dither_f32(0.25, 0.5, 3u), 0.5, 0.0, rel_tol),
            dither_f32(0.25, 0.25, 3u) == 0.0,
        );
}

// Values on a level stay there with a threshold of 0 and with 63.5 / 64, the
// largest 8×8 Bayer threshold, including both ends.
@expects(vec4<bool>(true))
fn test_dither_on_level() -> vec4<bool> {
    let high = 63.5 / 64.0;
    return vec4(
            dither_f32(0.0, high, 3u) == 0.0,
            approx_eq_each_f32(dither_f32(0.5, 0.0, 3u), 0.5, 0.0, rel_tol),
            approx_eq_each_f32(dither_f32(0.5, high, 3u), 0.5, 0.0, rel_tol),
            dither_f32(1.0, high, 3u) == 1.0,
        );
}

// The end levels are exact even with the largest threshold below 1: 1.0 must
// not round up past the top level, and 0.0 must not round up at all.
@expects(vec4f(1.0, 0.0, 1.0, 1.0))
fn test_dither_end_levels() -> vec4f {
    return vec4f(
            dither_f32(1.0, below_one, 256u),
            dither_f32(0.0, below_one, 256u),
            dither_f32(1.0, below_one, 65536u),
            dither_f32(1.0, below_one, 2u),
        );
}

// At the most levels, 65536, 0.5 lies half way between levels 32767 and 32768.
@expects(vec2<bool>(true))
fn test_dither_most_levels() -> vec2<bool> {
    return vec2(
            approx_eq_each_f32(dither_f32(0.5, 0.0, 65536u), 32767.0 / 65535.0, 0.0, rel_tol),
            approx_eq_each_f32(dither_f32(0.5, 0.5, 65536u), 32768.0 / 65535.0, 0.0, rel_tol),
        );
}

// Each component uses its own threshold and level count: 0.75 + 0.25 reaches
// the top of two levels, and 0.6 at three levels is 1.2 steps, which 0.1 does
// not round up.
@expects(vec2<bool>(true))
fn test_dither_vec2f() -> vec2<bool> {
    let result = dither_vec2f(vec2f(0.75, 0.6), vec2f(0.25, 0.1), vec2u(2u, 3u));
    return vec2(result.x == 1.0, approx_eq_each_f32(result.y, 0.5, 0.0, rel_tol));
}

// A 5-6-5 colour: 0.5 is 15.5 steps of 31 and 31.5 steps of 63. Only the
// green threshold, 0.5, rounds up.
@expects(vec3<bool>(true))
fn test_dither_vec3f() -> vec3<bool> {
    let result = dither_vec3f(vec3f(0.5), vec3f(0.0, 0.5, 0.25), vec3u(32u, 64u, 32u));
    return approx_eq_each_vec3f(result, vec3f(15.0 / 31.0, 32.0 / 63.0, 15.0 / 31.0), 0.0, rel_tol);
}

// Exact end levels and the 3-level middle, per component.
@expects(vec4<bool>(true))
fn test_dither_vec4f() -> vec4<bool> {
    let result = dither_vec4f(
            vec4f(0.0, 1.0, 0.5, 0.25),
            vec4f(below_one, below_one, 0.0, 0.5),
            vec4u(256u, 256u, 3u, 3u),
        );
    let middle = approx_eq_each_vec2f(result.zw, vec2f(0.5), 0.0, rel_tol);
    return vec4(result.x == 0.0, result.y == 1.0, middle);
}

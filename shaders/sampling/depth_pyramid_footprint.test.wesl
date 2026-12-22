// Generated from src/shaders/sampling/depth_pyramid_footprint.test.wesl.j2. Do not edit.
import nibe_gpu::geom::box::{Box_2d_f32, Box_2d_u32};
import nibe_gpu::sampling::depth_pyramid::{depth_pyramid_footprint, depth_pyramid_source_texels};

// Returns a footprint as (level, low x, high x, low y, high y, on screen).
fn footprint_words(uv_box: Box_2d_f32, dims: vec2u) -> array<u32, 6> {
    let f = depth_pyramid_footprint(uv_box, dims);
    return array<u32, 6>(
            f.level,
            f.texels.low.x,
            f.texels.high.x,
            f.texels.low.y,
            f.texels.high.y,
            u32(f.on_screen),
        );
}

@expects(array<u32, 6>(0u, 2u, 2u, 3u, 3u, 1u))
fn test_depth_pyramid_footprint_inside_one_texel() -> array<u32, 6> {
    let low = vec2f(0.28125, 0.40625);
    let high = vec2f(0.34375, 0.46875);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(0u, 2u, 3u, 3u, 4u, 1u))
fn test_depth_pyramid_footprint_two_texels_stay_at_level_zero() -> array<u32, 6> {
    let low = vec2f(0.28125, 0.40625);
    let high = vec2f(0.46875, 0.59375);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(1u, 1u, 2u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_three_texels_go_up_one_level() -> array<u32, 6> {
    let low = vec2f(0.28125, 0.03125);
    let high = vec2f(0.59375, 0.09375);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(1u, 1u, 2u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_three_texels_starting_odd() -> array<u32, 6> {
    let low = vec2f(0.40625, 0.03125);
    let high = vec2f(0.71875, 0.09375);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(2u, 0u, 1u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_four_texels_starting_odd_go_up_two() -> array<u32, 6> {
    let low = vec2f(0.15625, 0.03125);
    let high = vec2f(0.59375, 0.09375);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(2u, 0u, 0u, 0u, 1u, 1u))
fn test_depth_pyramid_footprint_tall_axis_sets_the_level() -> array<u32, 6> {
    let low = vec2f(0.03125, 0.15625);
    let high = vec2f(0.09375, 0.59375);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(3u, 0u, 1u, 0u, 1u, 1u))
fn test_depth_pyramid_footprint_whole_power_of_two() -> array<u32, 6> {
    let low = vec2f(0.0, 0.0);
    let high = vec2f(1.0, 1.0);
    return footprint_words(Box_2d_f32(low, high), vec2u(16u, 16u));
}

@expects(array<u32, 6>(3u, 0u, 0u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_whole_fifteen_needs_the_top() -> array<u32, 6> {
    let low = vec2f(0.0, 0.0);
    let high = vec2f(1.0, 1.0);
    return footprint_words(Box_2d_f32(low, high), vec2u(15u, 15u));
}

@expects(array<u32, 6>(1u, 1u, 2u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_wide_last_texel_saves_a_level() -> array<u32, 6> {
    let low = vec2f(0.32142857142857145, 0.25);
    let high = vec2f(0.9642857142857143, 0.75);
    return footprint_words(Box_2d_f32(low, high), vec2u(7u, 1u));
}

@expects(array<u32, 6>(2u, 0u, 1u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_wide_last_texel_saves_two_levels() -> array<u32, 6> {
    let low = vec2f(0.0, 0.0);
    let high = vec2f(1.0, 1.0);
    return footprint_words(Box_2d_f32(low, high), vec2u(10u, 1u));
}

@expects(array<u32, 6>(1u, 0u, 0u, 2u, 2u, 1u))
fn test_depth_pyramid_footprint_one_texel_wide() -> array<u32, 6> {
    let low = vec2f(0.0, 0.6071428571428571);
    let high = vec2f(1.0, 0.9642857142857143);
    return footprint_words(Box_2d_f32(low, high), vec2u(1u, 7u));
}

@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_single_texel_pyramid() -> array<u32, 6> {
    let low = vec2f(0.0, 0.0);
    let high = vec2f(1.0, 1.0);
    return footprint_words(Box_2d_f32(low, high), vec2u(1u, 1u));
}

@expects(array<u32, 6>(0u, 0u, 0u, 0u, 1u, 1u))
fn test_depth_pyramid_footprint_cut_at_low_corner() -> array<u32, 6> {
    let low = vec2f(-1.125, -1.125);
    let high = vec2f(0.0625, 0.1875);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(0u, 6u, 7u, 7u, 7u, 1u))
fn test_depth_pyramid_footprint_cut_at_high_corner() -> array<u32, 6> {
    let low = vec2f(0.8125, 0.9375);
    let high = vec2f(12.375, 12.375);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(2u, 0u, 1u, 0u, 1u, 1u))
fn test_depth_pyramid_footprint_surrounds_the_screen() -> array<u32, 6> {
    let low = vec2f(-1.125, -1.125);
    let high = vec2f(12.375, 12.375);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(0u, 2u, 2u, 3u, 3u, 1u))
fn test_depth_pyramid_footprint_point() -> array<u32, 6> {
    let low = vec2f(0.3125, 0.4375);
    let high = vec2f(0.3125, 0.4375);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(0u, 2u, 3u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_line_counts_both_neighbours() -> array<u32, 6> {
    let low = vec2f(0.375, 0.0625);
    let high = vec2f(0.375, 0.0625);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(0u, 1u, 2u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_low_edge_counts_the_touched_texel() -> array<u32, 6> {
    let low = vec2f(0.5, 0.5);
    let high = vec2f(0.625, 0.5);
    return footprint_words(Box_2d_f32(low, high), vec2u(4u, 1u));
}

@expects(array<u32, 6>(0u, 0u, 1u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_high_edge_counts_the_touched_texel() -> array<u32, 6> {
    let low = vec2f(0.125, 0.5);
    let high = vec2f(0.25, 0.5);
    return footprint_words(Box_2d_f32(low, high), vec2u(4u, 1u));
}

@expects(array<u32, 6>(9u, 0u, 1u, 0u, 1u, 1u))
fn test_depth_pyramid_footprint_tile_on_texel_lines() -> array<u32, 6> {
    let low = vec2f(0.25, 0.25);
    let high = vec2f(0.5, 0.5);
    return footprint_words(Box_2d_f32(low, high), vec2u(1024u, 1024u));
}

@expects(array<u32, 6>(7u, 2u, 3u, 2u, 3u, 1u))
fn test_depth_pyramid_footprint_tile_inset_by_a_quarter() -> array<u32, 6> {
    let low = vec2f(0.250244140625, 0.250244140625);
    let high = vec2f(0.499755859375, 0.499755859375);
    return footprint_words(Box_2d_f32(low, high), vec2u(1024u, 1024u));
}

@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_touches_low_edge() -> array<u32, 6> {
    let low = vec2f(-0.125, 0.03125);
    let high = vec2f(0.0, 0.09375);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(0u, 7u, 7u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_touches_high_edge() -> array<u32, 6> {
    let low = vec2f(1.0, 0.03125);
    let high = vec2f(1.125, 0.09375);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(10u, 0u, 0u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_odd_screen_whole() -> array<u32, 6> {
    let low = vec2f(0.0, 0.0);
    let high = vec2f(1.0, 1.0);
    return footprint_words(Box_2d_f32(low, high), vec2u(1921u, 1081u));
}

@expects(array<u32, 6>(9u, 0u, 1u, 1u, 1u, 1u))
fn test_depth_pyramid_footprint_odd_screen_part() -> array<u32, 6> {
    let low = vec2f(0.052316501821967724, 0.5);
    let high = vec2f(0.3183237896928683, 0.6480111008325624);
    return footprint_words(Box_2d_f32(low, high), vec2u(1921u, 1081u));
}

@expects(array<u32, 6>(23u, 0u, 1u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_widest_supported_axis() -> array<u32, 6> {
    let low = vec2f(0.0, 0.0);
    let high = vec2f(1.0, 1.0);
    return footprint_words(Box_2d_f32(low, high), vec2u(16777216u, 1u));
}

@expects(array<u32, 6>(0u, 16777215u, 16777215u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_last_texel_of_widest_axis() -> array<u32, 6> {
    let low = vec2f(1.0, 0.0);
    let high = vec2f(1.0, 1.0);
    return footprint_words(Box_2d_f32(low, high), vec2u(16777216u, 1u));
}

@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 0u))
fn test_depth_pyramid_footprint_off_left() -> array<u32, 6> {
    let low = vec2f(-0.375, 0.125);
    let high = vec2f(-0.0625, 0.25);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 0u))
fn test_depth_pyramid_footprint_off_right() -> array<u32, 6> {
    let low = vec2f(1.0625, 0.125);
    let high = vec2f(1.1875, 0.25);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 0u))
fn test_depth_pyramid_footprint_off_top() -> array<u32, 6> {
    let low = vec2f(0.125, -0.375);
    let high = vec2f(0.25, -0.0625);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 0u))
fn test_depth_pyramid_footprint_off_bottom() -> array<u32, 6> {
    let low = vec2f(0.125, 1.0625);
    let high = vec2f(0.25, 1.1875);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 0u))
fn test_depth_pyramid_footprint_empty() -> array<u32, 6> {
    let low = vec2f(0.625, 0.125);
    let high = vec2f(0.5, 0.25);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 0u))
fn test_depth_pyramid_footprint_empty_beyond_the_screen() -> array<u32, 6> {
    let low = vec2f(5.0, 0.125);
    let high = vec2f(4.0, 0.25);
    return footprint_words(Box_2d_f32(low, high), vec2u(8u, 8u));
}

// The `f32` nearest 5/6 is just below it, so this rectangle starts inside texel
// 4 of 6. Its product with 6 rounds up to exactly 5, which alone would skip
// texel 4.
@expects(vec3u(0u, 4u, 5u))
fn test_depth_pyramid_footprint_product_rounds_past_edge() -> vec3u {
    let uv_box = Box_2d_f32(vec2f(0.8333333134651184, 0.0), vec2f(1.0));
    let f = depth_pyramid_footprint(uv_box, vec2u(6u, 1u));
    return vec3u(f.level, f.texels.low.x, f.texels.high.x);
}

// The high edge is one ULP below 0.5, inside texel 511 of 1024. Its product is
// exact, so texel 512 is not counted.
@expects(vec3u(7u, 2u, 3u))
fn test_depth_pyramid_footprint_high_edge_is_not_widened() -> vec3u {
    let uv_box = Box_2d_f32(vec2f(0.2509765625, 0.0), vec2f(0.4999999701976776, 1.0));
    let f = depth_pyramid_footprint(uv_box, vec2u(1024u, 1u));
    return vec3u(f.level, f.texels.low.x, f.texels.high.x);
}

@group(1) @binding(0)
var<storage, read_write> line_uvs: array<u32>;

// Stores the bits of a UV within rounding of `line / size`, for sizes below 256.
// A separate dispatch keeps the compiler from merging this division with the
// arithmetic under test.
fn store_line_uvs() {
    for(var size = 2u; size < 256u; size++) {
        for(var line = 1u; line < size; line++) {
            line_uvs[256u * size + line] = bitcast<u32>(f32(line) / f32(size));
        }
    }
}

// Uses each stored UV and its two neighbouring `f32` values as a low and as a
// high edge. Compares the texels with the ones found from the UV's bits in
// integers. Returns how many low edges miss a texel they touch, how many high
// edges differ from the last texel they touch or the one after, and how many
// UVs it checks.
@buffer(line_uvs, 65536u, 0u)
@expects(vec3u(0u, 0u, 97155u))
@setup(store_line_uvs)
fn test_depth_pyramid_footprint_uvs_next_to_texel_lines() -> vec3u {
    var low_wrong = 0u;
    var high_wrong = 0u;
    var checked = 0u;
    for(var i = 0u; i < 65536u; i++) {
        let size = i >> 8u;
        if line_uvs[i] == 0u {
            continue;
        }
        for(var step = 0u; step < 3u; step++) {
            let bits = line_uvs[i] + step - 1u;
            let uv = bitcast<f32>(bits);

            // `uv * size` is exactly `product / 2^shift`.
            let product = ((bits & 0x7fffffu) | 0x800000u) * size;
            let shift = 150u - (bits >> 23u);
            let whole = product >> shift;
            let on_line = (product & ((1u << shift) - 1u)) == 0u;
            let first = whole - select(0u, 1u, on_line);

            // Give both edges the same UV, so level 0 always fits.
            let f = depth_pyramid_footprint(
                    Box_2d_f32(vec2f(uv, 0.5), vec2f(uv, 0.5)),
                    vec2u(size, 1u),
                );
            low_wrong += u32(f.level != 0u || f.texels.low.x > first);
            high_wrong += u32(f.texels.high.x < whole || f.texels.high.x > whole + 1u);
            checked++;
        }
    }
    return vec3u(low_wrong, high_wrong, checked);
}

// Odd axes give their last texel three source texels, even axes give two, and
// an axis of one texel gives one.
fn source_words(texel: vec2u, dims: vec2u) -> vec4u {
    let box = depth_pyramid_source_texels(texel, dims);
    return vec4u(box.low, box.high);
}

@expects(vec4u(6u, 2u, 7u, 3u))
fn test_depth_pyramid_source_texels_even() -> vec4u {
    return source_words(vec2u(3u, 1u), vec2u(8u, 4u));
}

@expects(vec4u(2u, 0u, 3u, 1u))
fn test_depth_pyramid_source_texels_odd_interior() -> vec4u {
    return source_words(vec2u(1u, 0u), vec2u(7u, 5u));
}

@expects(vec4u(4u, 2u, 6u, 4u))
fn test_depth_pyramid_source_texels_odd_last() -> vec4u {
    return source_words(vec2u(2u, 1u), vec2u(7u, 5u));
}

@expects(vec4u(0u, 0u, 2u, 1u))
fn test_depth_pyramid_source_texels_three_to_one() -> vec4u {
    return source_words(vec2u(0u, 0u), vec2u(3u, 2u));
}

@expects(vec4u(0u, 2u, 0u, 4u))
fn test_depth_pyramid_source_texels_one_wide() -> vec4u {
    return source_words(vec2u(0u, 1u), vec2u(1u, 5u));
}

@expects(vec4u(2u, 0u, 3u, 0u))
fn test_depth_pyramid_source_texels_one_tall() -> vec4u {
    return source_words(vec2u(1u, 0u), vec2u(4u, 1u));
}

// Returns the first texel that a rectangle touches when its low edge is at
// `edge / 2^bits` texels. An edge on the line between two texels touches both.
fn first_touched(edge: vec2u, bits: u32) -> vec2u {
    let rounded_up = (edge + (1u << bits) - 1u) >> vec2u(bits);
    return max(rounded_up, vec2u(1u)) - 1u;
}

// Returns the last texel that a rectangle touches when its high edge is at
// `edge / 2^bits` texels.
fn last_touched(edge: vec2u, bits: u32, dims: vec2u) -> vec2u {
    return min(edge >> vec2u(bits), dims - 1u);
}

// Checks rectangles with every pair of corners on a grid of sixteenths of the
// screen, from one step outside it to one step outside the far side. These UVs
// are exact, so integers give the texels each rectangle overlaps or touches.
// Returns how many read too many texels, how many read outside the chain, how
// many miss a texel they overlap or touch, and the most texels any of them
// reads.
fn check_all_rectangles(dims: vec2u) -> vec4u {
    var too_many = 0u;
    var outside = 0u;
    var missed = 0u;
    var most = 0u;
    for(var y0 = -1i; y0 <= 16i; y0++) {
        for(var y1 = max(y0, 0i); y1 <= 17i; y1++) {
            for(var x0 = -1i; x0 <= 16i; x0++) {
                for(var x1 = max(x0, 0i); x1 <= 17i; x1++) {
                    let uv_box = Box_2d_f32(
                            vec2f(vec2i(x0, y0)) * 0.0625,
                            vec2f(vec2i(x1, y1)) * 0.0625,
                        );
                    let f = depth_pyramid_footprint(uv_box, dims);
                    let last = max(dims >> vec2u(f.level), vec2u(1u)) - 1u;
                    let count = f.texels.high - f.texels.low + 1u;
                    let reads = count.x * count.y;
                    most = max(most, reads);
                    too_many += u32(any(count > vec2u(2u)));
                    let past_top = max(dims.x, dims.y) >> f.level == 0u;
                    outside += u32(past_top || any(f.texels.high > last) || !f.on_screen);

                    let first = first_touched(vec2u(max(vec2i(x0, y0), vec2i(0i))) * dims, 4u);
                    let final_texel = last_touched(vec2u(vec2i(x1, y1)) * dims, 4u, dims);
                    let need_low = min(first >> vec2u(f.level), last);
                    let need_high = min(final_texel >> vec2u(f.level), last);
                    missed += u32(any(f.texels.low > need_low) || any(f.texels.high < need_high));
                }
            }
        }
    }
    return vec4u(too_many, outside, missed, most);
}

@expects(vec4u(0u, 0u, 0u, 1u))
fn test_depth_pyramid_footprint_every_rectangle_1x1() -> vec4u {
    return check_all_rectangles(vec2u(1u, 1u));
}

@expects(vec4u(0u, 0u, 0u, 4u))
fn test_depth_pyramid_footprint_every_rectangle_2x3() -> vec4u {
    return check_all_rectangles(vec2u(2u, 3u));
}

@expects(vec4u(0u, 0u, 0u, 4u))
fn test_depth_pyramid_footprint_every_rectangle_5x3() -> vec4u {
    return check_all_rectangles(vec2u(5u, 3u));
}

@expects(vec4u(0u, 0u, 0u, 4u))
fn test_depth_pyramid_footprint_every_rectangle_7x5() -> vec4u {
    return check_all_rectangles(vec2u(7u, 5u));
}

@expects(vec4u(0u, 0u, 0u, 4u))
fn test_depth_pyramid_footprint_every_rectangle_6x7() -> vec4u {
    return check_all_rectangles(vec2u(6u, 7u));
}

@expects(vec4u(0u, 0u, 0u, 2u))
fn test_depth_pyramid_footprint_every_rectangle_1x13() -> vec4u {
    return check_all_rectangles(vec2u(1u, 13u));
}

@expects(vec4u(0u, 0u, 0u, 2u))
fn test_depth_pyramid_footprint_every_rectangle_15x1() -> vec4u {
    return check_all_rectangles(vec2u(15u, 1u));
}

@expects(vec4u(0u, 0u, 0u, 4u))
fn test_depth_pyramid_footprint_every_rectangle_10x4() -> vec4u {
    return check_all_rectangles(vec2u(10u, 4u));
}

@expects(vec4u(0u, 0u, 0u, 4u))
fn test_depth_pyramid_footprint_every_rectangle_8x8() -> vec4u {
    return check_all_rectangles(vec2u(8u, 8u));
}

fn scramble(i: u32) -> u32 {
    let bits = (i + 1u) * 2654435769u;
    return (bits ^ (bits >> 15u)) * 2246822519u;
}

// Checks 4096 scattered rectangles, from a few texels wide to the whole screen.
// Corners are whole multiples of 2^-16, so UVs are exact and integers give the
// texels touched. Returns how many:
// - read too many texels or read outside the chain;
// - miss a texel they overlap or touch;
// - use a level coarser than their size calls for.
fn check_scattered_rectangles(dims: vec2u) -> vec3u {
    var invalid = 0u;
    var missed = 0u;
    var too_coarse = 0u;
    for(var i = 0u; i < 4096u; i++) {
        // Vary the largest width from 2^7 to 2^16 steps, about 4 to 2000 texels.
        let start = scramble(2u * i);
        let extent = scramble(2u * i + 1u) >> (9u - i % 10u);
        let low = vec2u(start & 0xffffu, start >> 16u);
        let high = min(
                low + (vec2u(extent & 0xffffu, extent >> 16u) >> vec2u(i % 3u)),
                vec2u(65536u),
            );
        let f = depth_pyramid_footprint(
                Box_2d_f32(vec2f(low) / 65536.0, vec2f(high) / 65536.0),
                dims,
            );

        let last = max(dims >> vec2u(f.level), vec2u(1u)) - 1u;
        let past_top = max(dims.x, dims.y) >> f.level == 0u;
        invalid += u32(
                past_top || any(f.texels.high > last)
                || any(f.texels.high - f.texels.low > vec2u(1u)),
            );

        let first = first_touched(low * dims, 16u);
        let final_texel = last_touched(high * dims, 16u, dims);
        let need_low = min(first >> vec2u(f.level), last);
        let need_high = min(final_texel >> vec2u(f.level), last);
        missed += u32(any(f.texels.low > need_low) || any(f.texels.high < need_high));

        // `2^level` texels always span the rectangle once it is at least as long
        // as the distance from its first texel to its last. Rounding can add one
        // texel at each end.
        let reach = max(final_texel.x - first.x, final_texel.y - first.y) + 2u;
        too_coarse += u32(f.level > 0u && (1u << (f.level - 1u)) >= reach);
    }
    return vec3u(invalid, missed, too_coarse);
}

@expects(vec3u(0u))
fn test_depth_pyramid_footprint_scattered_rectangles_1921x1081() -> vec3u {
    return check_scattered_rectangles(vec2u(1921u, 1081u));
}

@expects(vec3u(0u))
fn test_depth_pyramid_footprint_scattered_rectangles_1366x767() -> vec3u {
    return check_scattered_rectangles(vec2u(1366u, 767u));
}

@expects(vec3u(0u))
fn test_depth_pyramid_footprint_scattered_rectangles_1080x2341() -> vec3u {
    return check_scattered_rectangles(vec2u(1080u, 2341u));
}

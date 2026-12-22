// Generated from src/shaders/sampling/depth_pyramid.test.wesl.j2. Do not edit.
import nibe_gpu::geom::box::Box_2d_f32;
import nibe_gpu::sampling::depth_pyramid::{
    depth_pyramid_footprint,
    depth_pyramid_hidden,
    depth_pyramid_hidden_reversed,
    depth_pyramid_source_texels
};

// A pyramid stored level after level, each in rows, standing in for a buffer
// the caller owns.
var<private> pyramid: array<f32, 256>;

fn level_size(dims: vec2u, level: u32) -> vec2u {
    return max(dims >> vec2u(level), vec2u(1u));
}

fn pyramid_index(dims: vec2u, level: u32, texel: vec2u) -> u32 {
    var start = 0u;
    for(var i = 0u; i < level; i++) {
        let size = level_size(dims, i);
        start += size.x * size.y;
    }
    return start + texel.y * level_size(dims, level).x + texel.x;
}

// The level with one texel on both axes.
fn top_level(dims: vec2u) -> u32 {
    var level = 0u;
    while any(level_size(dims, level) > vec2u(1u)) {
        level++;
    }
    return level;
}

// Fills every level above zero from the one below.
fn build(dims: vec2u) {
    for(var level = 1u; level <= top_level(dims); level++) {
        let size = level_size(dims, level);
        for(var i = 0u; i < size.x * size.y; i++) {
            let texel = vec2u(i % size.x, i / size.x);
            let texels = depth_pyramid_source_texels(texel, level_size(dims, level - 1u));
            var depth = pyramid[pyramid_index(dims, level - 1u, texels.low)];
            for(var y = texels.low.y; y <= texels.high.y; y++) {
                for(var x = texels.low.x; x <= texels.high.x; x++) {
                    depth = max(depth, pyramid[pyramid_index(dims, level - 1u, vec2u(x, y))]);
                }
            }
            pyramid[pyramid_index(dims, level, texel)] = depth;
        }
    }
}

fn hidden_in_buffer(uv_box: Box_2d_f32, nearest_depth: f32, dims: vec2u) -> bool {
    let footprint = depth_pyramid_footprint(uv_box, dims);
    let low = footprint.texels.low;
    let high = footprint.texels.high;
    let depths = vec4f(
            pyramid[pyramid_index(dims, footprint.level, low)],
            pyramid[pyramid_index(dims, footprint.level, vec2u(high.x, low.y))],
            pyramid[pyramid_index(dims, footprint.level, vec2u(low.x, high.y))],
            pyramid[pyramid_index(dims, footprint.level, high)],
        );
    return depth_pyramid_hidden(footprint, depths, nearest_depth);
}

// Fills every level above zero from the one below.
fn build_reversed(dims: vec2u) {
    for(var level = 1u; level <= top_level(dims); level++) {
        let size = level_size(dims, level);
        for(var i = 0u; i < size.x * size.y; i++) {
            let texel = vec2u(i % size.x, i / size.x);
            let texels = depth_pyramid_source_texels(texel, level_size(dims, level - 1u));
            var depth = pyramid[pyramid_index(dims, level - 1u, texels.low)];
            for(var y = texels.low.y; y <= texels.high.y; y++) {
                for(var x = texels.low.x; x <= texels.high.x; x++) {
                    depth = min(depth, pyramid[pyramid_index(dims, level - 1u, vec2u(x, y))]);
                }
            }
            pyramid[pyramid_index(dims, level, texel)] = depth;
        }
    }
}

fn hidden_in_buffer_reversed(uv_box: Box_2d_f32, nearest_depth: f32, dims: vec2u) -> bool {
    let footprint = depth_pyramid_footprint(uv_box, dims);
    let low = footprint.texels.low;
    let high = footprint.texels.high;
    let depths = vec4f(
            pyramid[pyramid_index(dims, footprint.level, low)],
            pyramid[pyramid_index(dims, footprint.level, vec2u(high.x, low.y))],
            pyramid[pyramid_index(dims, footprint.level, vec2u(low.x, high.y))],
            pyramid[pyramid_index(dims, footprint.level, high)],
        );
    return depth_pyramid_hidden_reversed(footprint, depths, nearest_depth);
}

// Puts one far texel at each full-resolution position in turn. At every coarser
// level, exactly the texel that covers that position must be far. Returns the
// number of coarse texels that are wrong, and the number checked.
fn check_every_source_texel(dims: vec2u) -> vec2u {
    let count = dims.x * dims.y;
    var wrong = 0u;
    var checked = 0u;
    for(var far = 0u; far < count; far++) {
        for(var i = 0u; i < count; i++) {
            pyramid[i] = select(0.75, 0.25, i == far);
        }
        build_reversed(dims);
        let source = vec2u(far % dims.x, far / dims.x);
        for(var level = 1u; level <= top_level(dims); level++) {
            let size = level_size(dims, level);
            let owner = min(source >> vec2u(level), size - 1u);
            for(var i = 0u; i < size.x * size.y; i++) {
                let texel = vec2u(i % size.x, i / size.x);
                let expected = select(0.75, 0.25, all(texel == owner));
                wrong += u32(pyramid[pyramid_index(dims, level, texel)] != expected);
                checked++;
            }
        }
    }
    return vec2u(wrong, checked);
}

@expects(vec2u(0u, 4u))
fn test_depth_pyramid_every_source_texel_reaches_every_level_2x2() -> vec2u {
    return check_every_source_texel(vec2u(2u, 2u));
}

@expects(vec2u(0u, 9u))
fn test_depth_pyramid_every_source_texel_reaches_every_level_3x3() -> vec2u {
    return check_every_source_texel(vec2u(3u, 3u));
}

@expects(vec2u(0u, 45u))
fn test_depth_pyramid_every_source_texel_reaches_every_level_5x3() -> vec2u {
    return check_every_source_texel(vec2u(5u, 3u));
}

@expects(vec2u(0u, 245u))
fn test_depth_pyramid_every_source_texel_reaches_every_level_7x5() -> vec2u {
    return check_every_source_texel(vec2u(7u, 5u));
}

@expects(vec2u(0u, 420u))
fn test_depth_pyramid_every_source_texel_reaches_every_level_6x7() -> vec2u {
    return check_every_source_texel(vec2u(6u, 7u));
}

@expects(vec2u(0u, 130u))
fn test_depth_pyramid_every_source_texel_reaches_every_level_1x13() -> vec2u {
    return check_every_source_texel(vec2u(1u, 13u));
}

@expects(vec2u(0u, 165u))
fn test_depth_pyramid_every_source_texel_reaches_every_level_15x1() -> vec2u {
    return check_every_source_texel(vec2u(15u, 1u));
}

// Returns a repeatable depth from 0.25 to just below 0.75 for texel `i`.
fn scattered_depth(i: u32, seed: u32) -> f32 {
    var bits = (i + 1u) * 2654435769u + seed * 1640531527u;
    bits = (bits ^ (bits >> 15u)) * 2246822519u;
    return 0.25 + f32(bits >> 23u) / 1024.0;
}

// Tests rectangles with every pair of corners on a grid of sixteenths of the
// screen, some of them partly off screen, against scattered depths. These UVs
// are exact. Returns how many are:
// - wrongly hidden when the object is as far as the farthest full-resolution
//   texel the rectangle overlaps or touches, where it is still visible;
// - wrongly visible when the object is behind every depth.
fn check_against_brute_force(dims: vec2u, seed: u32) -> vec2u {
    for(var i = 0u; i < dims.x * dims.y; i++) {
        pyramid[i] = scattered_depth(i, seed);
    }
    build(dims);

    var unsafe_count = 0u;
    var missed_count = 0u;
    for(var y0 = -1i; y0 <= 16i; y0++) {
        for(var y1 = max(y0, 0i); y1 <= 17i; y1++) {
            for(var x0 = -1i; x0 <= 16i; x0++) {
                for(var x1 = max(x0, 0i); x1 <= 17i; x1++) {
                    // Read every texel that shares a point with the rectangle.
                    // In sixteenths of a texel, texel `p` runs from `16p` to
                    // `16p + 16`.
                    let low = vec2i(x0, y0) * vec2i(dims);
                    let high = vec2i(x1, y1) * vec2i(dims);
                    var farthest = 0.0;
                    for(var y = 0i; y < i32(dims.y); y++) {
                        for(var x = 0i; x < i32(dims.x); x++) {
                            let texel = 16i * vec2i(x, y);
                            if all(texel <= high) && all(texel + 16i >= low) {
                                farthest = max(farthest, pyramid[u32(y) * dims.x + u32(x)]);
                            }
                        }
                    }

                    let uv_box = Box_2d_f32(
                            vec2f(vec2i(x0, y0)) * 0.0625,
                            vec2f(vec2i(x1, y1)) * 0.0625,
                        );
                    unsafe_count += u32(hidden_in_buffer(uv_box, farthest, dims));
                    missed_count += u32(!hidden_in_buffer(uv_box, 0.875, dims));
                }
            }
        }
    }
    return vec2u(unsafe_count, missed_count);
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_matches_brute_force_1x1() -> vec4u {
    let dims = vec2u(1u, 1u);
    return vec4u(check_against_brute_force(dims, 1u), check_against_brute_force(dims, 2u));
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_matches_brute_force_4x4() -> vec4u {
    let dims = vec2u(4u, 4u);
    return vec4u(check_against_brute_force(dims, 1u), check_against_brute_force(dims, 2u));
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_matches_brute_force_2x3() -> vec4u {
    let dims = vec2u(2u, 3u);
    return vec4u(check_against_brute_force(dims, 1u), check_against_brute_force(dims, 2u));
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_matches_brute_force_5x3() -> vec4u {
    let dims = vec2u(5u, 3u);
    return vec4u(check_against_brute_force(dims, 1u), check_against_brute_force(dims, 2u));
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_matches_brute_force_7x5() -> vec4u {
    let dims = vec2u(7u, 5u);
    return vec4u(check_against_brute_force(dims, 1u), check_against_brute_force(dims, 2u));
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_matches_brute_force_6x7() -> vec4u {
    let dims = vec2u(6u, 7u);
    return vec4u(check_against_brute_force(dims, 1u), check_against_brute_force(dims, 2u));
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_matches_brute_force_1x13() -> vec4u {
    let dims = vec2u(1u, 13u);
    return vec4u(check_against_brute_force(dims, 1u), check_against_brute_force(dims, 2u));
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_matches_brute_force_15x1() -> vec4u {
    let dims = vec2u(15u, 1u);
    return vec4u(check_against_brute_force(dims, 1u), check_against_brute_force(dims, 2u));
}

// Tests rectangles with every pair of corners on a grid of sixteenths of the
// screen, some of them partly off screen, against scattered depths. These UVs
// are exact. Returns how many are:
// - wrongly hidden when the object is as far as the farthest full-resolution
//   texel the rectangle overlaps or touches, where it is still visible;
// - wrongly visible when the object is behind every depth.
fn check_against_brute_force_reversed(dims: vec2u, seed: u32) -> vec2u {
    for(var i = 0u; i < dims.x * dims.y; i++) {
        pyramid[i] = scattered_depth(i, seed);
    }
    build_reversed(dims);

    var unsafe_count = 0u;
    var missed_count = 0u;
    for(var y0 = -1i; y0 <= 16i; y0++) {
        for(var y1 = max(y0, 0i); y1 <= 17i; y1++) {
            for(var x0 = -1i; x0 <= 16i; x0++) {
                for(var x1 = max(x0, 0i); x1 <= 17i; x1++) {
                    // Read every texel that shares a point with the rectangle.
                    // In sixteenths of a texel, texel `p` runs from `16p` to
                    // `16p + 16`.
                    let low = vec2i(x0, y0) * vec2i(dims);
                    let high = vec2i(x1, y1) * vec2i(dims);
                    var farthest = 1.0;
                    for(var y = 0i; y < i32(dims.y); y++) {
                        for(var x = 0i; x < i32(dims.x); x++) {
                            let texel = 16i * vec2i(x, y);
                            if all(texel <= high) && all(texel + 16i >= low) {
                                farthest = min(farthest, pyramid[u32(y) * dims.x + u32(x)]);
                            }
                        }
                    }

                    let uv_box = Box_2d_f32(
                            vec2f(vec2i(x0, y0)) * 0.0625,
                            vec2f(vec2i(x1, y1)) * 0.0625,
                        );
                    unsafe_count += u32(hidden_in_buffer_reversed(uv_box, farthest, dims));
                    missed_count += u32(!hidden_in_buffer_reversed(uv_box, 0.125, dims));
                }
            }
        }
    }
    return vec2u(unsafe_count, missed_count);
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_reversed_matches_brute_force_1x1() -> vec4u {
    let dims = vec2u(1u, 1u);
    return vec4u(
            check_against_brute_force_reversed(dims, 1u),
            check_against_brute_force_reversed(dims, 2u),
        );
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_reversed_matches_brute_force_4x4() -> vec4u {
    let dims = vec2u(4u, 4u);
    return vec4u(
            check_against_brute_force_reversed(dims, 1u),
            check_against_brute_force_reversed(dims, 2u),
        );
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_reversed_matches_brute_force_2x3() -> vec4u {
    let dims = vec2u(2u, 3u);
    return vec4u(
            check_against_brute_force_reversed(dims, 1u),
            check_against_brute_force_reversed(dims, 2u),
        );
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_reversed_matches_brute_force_5x3() -> vec4u {
    let dims = vec2u(5u, 3u);
    return vec4u(
            check_against_brute_force_reversed(dims, 1u),
            check_against_brute_force_reversed(dims, 2u),
        );
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_reversed_matches_brute_force_7x5() -> vec4u {
    let dims = vec2u(7u, 5u);
    return vec4u(
            check_against_brute_force_reversed(dims, 1u),
            check_against_brute_force_reversed(dims, 2u),
        );
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_reversed_matches_brute_force_6x7() -> vec4u {
    let dims = vec2u(6u, 7u);
    return vec4u(
            check_against_brute_force_reversed(dims, 1u),
            check_against_brute_force_reversed(dims, 2u),
        );
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_reversed_matches_brute_force_1x13() -> vec4u {
    let dims = vec2u(1u, 13u);
    return vec4u(
            check_against_brute_force_reversed(dims, 1u),
            check_against_brute_force_reversed(dims, 2u),
        );
}

@expects(vec4u(0u))
fn test_depth_pyramid_hidden_reversed_matches_brute_force_15x1() -> vec4u {
    let dims = vec2u(15u, 1u);
    return vec4u(
            check_against_brute_force_reversed(dims, 1u),
            check_against_brute_force_reversed(dims, 2u),
        );
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_touches_low_x_edge() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.5, 0.3), vec2f(0.625, 0.4));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build(dims);
    let solid = hidden_in_buffer(uv_box, 0.75, dims);

    pyramid[5] = 1.0;
    build(dims);
    return vec2(solid, hidden_in_buffer(uv_box, 0.75, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_reversed_touches_low_x_edge() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.5, 0.3), vec2f(0.625, 0.4));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build_reversed(dims);
    let solid = hidden_in_buffer_reversed(uv_box, 0.25, dims);

    pyramid[5] = 0.0;
    build_reversed(dims);
    return vec2(solid, hidden_in_buffer_reversed(uv_box, 0.25, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_touches_high_x_edge() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.375, 0.3), vec2f(0.5, 0.4));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build(dims);
    let solid = hidden_in_buffer(uv_box, 0.75, dims);

    pyramid[6] = 1.0;
    build(dims);
    return vec2(solid, hidden_in_buffer(uv_box, 0.75, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_reversed_touches_high_x_edge() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.375, 0.3), vec2f(0.5, 0.4));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build_reversed(dims);
    let solid = hidden_in_buffer_reversed(uv_box, 0.25, dims);

    pyramid[6] = 0.0;
    build_reversed(dims);
    return vec2(solid, hidden_in_buffer_reversed(uv_box, 0.25, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_touches_low_y_edge() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.3, 0.5), vec2f(0.4, 0.625));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build(dims);
    let solid = hidden_in_buffer(uv_box, 0.75, dims);

    pyramid[5] = 1.0;
    build(dims);
    return vec2(solid, hidden_in_buffer(uv_box, 0.75, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_reversed_touches_low_y_edge() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.3, 0.5), vec2f(0.4, 0.625));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build_reversed(dims);
    let solid = hidden_in_buffer_reversed(uv_box, 0.25, dims);

    pyramid[5] = 0.0;
    build_reversed(dims);
    return vec2(solid, hidden_in_buffer_reversed(uv_box, 0.25, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_touches_high_y_edge() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.3, 0.375), vec2f(0.4, 0.5));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build(dims);
    let solid = hidden_in_buffer(uv_box, 0.75, dims);

    pyramid[9] = 1.0;
    build(dims);
    return vec2(solid, hidden_in_buffer(uv_box, 0.75, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_reversed_touches_high_y_edge() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.3, 0.375), vec2f(0.4, 0.5));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build_reversed(dims);
    let solid = hidden_in_buffer_reversed(uv_box, 0.25, dims);

    pyramid[9] = 0.0;
    build_reversed(dims);
    return vec2(solid, hidden_in_buffer_reversed(uv_box, 0.25, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_touches_vertical_line_left() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.5, 0.3), vec2f(0.5, 0.4));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build(dims);
    let solid = hidden_in_buffer(uv_box, 0.75, dims);

    pyramid[5] = 1.0;
    build(dims);
    return vec2(solid, hidden_in_buffer(uv_box, 0.75, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_reversed_touches_vertical_line_left() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.5, 0.3), vec2f(0.5, 0.4));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build_reversed(dims);
    let solid = hidden_in_buffer_reversed(uv_box, 0.25, dims);

    pyramid[5] = 0.0;
    build_reversed(dims);
    return vec2(solid, hidden_in_buffer_reversed(uv_box, 0.25, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_touches_vertical_line_right() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.5, 0.3), vec2f(0.5, 0.4));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build(dims);
    let solid = hidden_in_buffer(uv_box, 0.75, dims);

    pyramid[6] = 1.0;
    build(dims);
    return vec2(solid, hidden_in_buffer(uv_box, 0.75, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_reversed_touches_vertical_line_right() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.5, 0.3), vec2f(0.5, 0.4));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build_reversed(dims);
    let solid = hidden_in_buffer_reversed(uv_box, 0.25, dims);

    pyramid[6] = 0.0;
    build_reversed(dims);
    return vec2(solid, hidden_in_buffer_reversed(uv_box, 0.25, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_touches_horizontal_line_above() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.3, 0.5), vec2f(0.4, 0.5));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build(dims);
    let solid = hidden_in_buffer(uv_box, 0.75, dims);

    pyramid[5] = 1.0;
    build(dims);
    return vec2(solid, hidden_in_buffer(uv_box, 0.75, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_reversed_touches_horizontal_line_above() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.3, 0.5), vec2f(0.4, 0.5));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build_reversed(dims);
    let solid = hidden_in_buffer_reversed(uv_box, 0.25, dims);

    pyramid[5] = 0.0;
    build_reversed(dims);
    return vec2(solid, hidden_in_buffer_reversed(uv_box, 0.25, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_touches_horizontal_line_below() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.3, 0.5), vec2f(0.4, 0.5));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build(dims);
    let solid = hidden_in_buffer(uv_box, 0.75, dims);

    pyramid[9] = 1.0;
    build(dims);
    return vec2(solid, hidden_in_buffer(uv_box, 0.75, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_reversed_touches_horizontal_line_below() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.3, 0.5), vec2f(0.4, 0.5));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build_reversed(dims);
    let solid = hidden_in_buffer_reversed(uv_box, 0.25, dims);

    pyramid[9] = 0.0;
    build_reversed(dims);
    return vec2(solid, hidden_in_buffer_reversed(uv_box, 0.25, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_touches_low_corner() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.5, 0.5), vec2f(0.625, 0.625));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build(dims);
    let solid = hidden_in_buffer(uv_box, 0.75, dims);

    pyramid[5] = 1.0;
    build(dims);
    return vec2(solid, hidden_in_buffer(uv_box, 0.75, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_reversed_touches_low_corner() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.5, 0.5), vec2f(0.625, 0.625));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build_reversed(dims);
    let solid = hidden_in_buffer_reversed(uv_box, 0.25, dims);

    pyramid[5] = 0.0;
    build_reversed(dims);
    return vec2(solid, hidden_in_buffer_reversed(uv_box, 0.25, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_touches_high_corner() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.375, 0.375), vec2f(0.5, 0.5));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build(dims);
    let solid = hidden_in_buffer(uv_box, 0.75, dims);

    pyramid[10] = 1.0;
    build(dims);
    return vec2(solid, hidden_in_buffer(uv_box, 0.75, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_reversed_touches_high_corner() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.375, 0.375), vec2f(0.5, 0.5));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build_reversed(dims);
    let solid = hidden_in_buffer_reversed(uv_box, 0.25, dims);

    pyramid[10] = 0.0;
    build_reversed(dims);
    return vec2(solid, hidden_in_buffer_reversed(uv_box, 0.25, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_touches_point_on_a_corner() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.5, 0.5), vec2f(0.5, 0.5));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build(dims);
    let solid = hidden_in_buffer(uv_box, 0.75, dims);

    pyramid[9] = 1.0;
    build(dims);
    return vec2(solid, hidden_in_buffer(uv_box, 0.75, dims));
}

// Hidden behind a solid wall, and visible through the touched texel.
@expects(vec2<bool>(true, false))
fn test_depth_pyramid_hidden_reversed_touches_point_on_a_corner() -> vec2<bool> {
    let dims = vec2u(4u);
    let uv_box = Box_2d_f32(vec2f(0.5, 0.5), vec2f(0.5, 0.5));
    for(var i = 0u; i < 16u; i++) {
        pyramid[i] = 0.5;
    }
    build_reversed(dims);
    let solid = hidden_in_buffer_reversed(uv_box, 0.25, dims);

    pyramid[9] = 0.0;
    build_reversed(dims);
    return vec2(solid, hidden_in_buffer_reversed(uv_box, 0.25, dims));
}

// An 8x8 wall at depth 0.5 with one gap at texel (5, 4). A rectangle over
// texels 2 to 5 reads level 1. It is hidden just behind the wall only when the
// gap is filled, and never at the wall's own depth.

fn wall(gap: f32) {
    for(var i = 0u; i < 64u; i++) {
        pyramid[i] = select(0.5, gap, i == 37u);
    }
    build(vec2u(8u));
}

@expects(array<u32, 7>(1u, 0u, 0u, 0u, 1u, 0u, 0u))
fn test_depth_pyramid_hidden_wall() -> array<u32, 7> {
    let dims = vec2u(8u);
    let over_gap = Box_2d_f32(vec2f(0.28125), vec2f(0.71875));
    let beside_gap = Box_2d_f32(vec2f(0.03125), vec2f(0.46875));
    let off_screen = Box_2d_f32(vec2f(1.25), vec2f(1.5));
    let empty = Box_2d_f32(vec2f(0.5), vec2f(0.25));

    wall(0.5);
    let solid = hidden_in_buffer(over_gap, 0.625, dims);
    let equal = hidden_in_buffer(over_gap, 0.5, dims);
    let in_front = hidden_in_buffer(over_gap, 0.375, dims);

    wall(1.0);
    return array<u32, 7>(
            u32(solid),
            u32(equal),
            u32(in_front),
            u32(hidden_in_buffer(over_gap, 0.625, dims)),
            u32(hidden_in_buffer(beside_gap, 0.625, dims)),
            u32(hidden_in_buffer(off_screen, 0.625, dims)),
            u32(hidden_in_buffer(empty, 0.625, dims)),
        );
}

fn wall_reversed(gap: f32) {
    for(var i = 0u; i < 64u; i++) {
        pyramid[i] = select(0.5, gap, i == 37u);
    }
    build_reversed(vec2u(8u));
}

@expects(array<u32, 7>(1u, 0u, 0u, 0u, 1u, 0u, 0u))
fn test_depth_pyramid_hidden_reversed_wall() -> array<u32, 7> {
    let dims = vec2u(8u);
    let over_gap = Box_2d_f32(vec2f(0.28125), vec2f(0.71875));
    let beside_gap = Box_2d_f32(vec2f(0.03125), vec2f(0.46875));
    let off_screen = Box_2d_f32(vec2f(1.25), vec2f(1.5));
    let empty = Box_2d_f32(vec2f(0.5), vec2f(0.25));

    wall_reversed(0.5);
    let solid = hidden_in_buffer_reversed(over_gap, 0.375, dims);
    let equal = hidden_in_buffer_reversed(over_gap, 0.5, dims);
    let in_front = hidden_in_buffer_reversed(over_gap, 0.625, dims);

    wall_reversed(0.0);
    return array<u32, 7>(
            u32(solid),
            u32(equal),
            u32(in_front),
            u32(hidden_in_buffer_reversed(over_gap, 0.375, dims)),
            u32(hidden_in_buffer_reversed(beside_gap, 0.375, dims)),
            u32(hidden_in_buffer_reversed(off_screen, 0.375, dims)),
            u32(hidden_in_buffer_reversed(empty, 0.375, dims)),
        );
}

// Each of the four depths can keep the object visible on its own.
@expects(vec4<bool>(false))
fn test_depth_pyramid_hidden_reversed_uses_each_depth() -> vec4<bool> {
    let f = depth_pyramid_footprint(Box_2d_f32(vec2f(0.0), vec2f(1.0)), vec2u(2u));
    return vec4(
            depth_pyramid_hidden_reversed(f, vec4f(0.1, 0.9, 0.9, 0.9), 0.5),
            depth_pyramid_hidden_reversed(f, vec4f(0.9, 0.1, 0.9, 0.9), 0.5),
            depth_pyramid_hidden_reversed(f, vec4f(0.9, 0.9, 0.1, 0.9), 0.5),
            depth_pyramid_hidden_reversed(f, vec4f(0.9, 0.9, 0.9, 0.1), 0.5),
        );
}

@expects(vec4<bool>(false))
fn test_depth_pyramid_hidden_uses_each_depth() -> vec4<bool> {
    let f = depth_pyramid_footprint(Box_2d_f32(vec2f(0.0), vec2f(1.0)), vec2u(2u));
    return vec4(
            depth_pyramid_hidden(f, vec4f(0.9, 0.1, 0.1, 0.1), 0.5),
            depth_pyramid_hidden(f, vec4f(0.1, 0.9, 0.1, 0.1), 0.5),
            depth_pyramid_hidden(f, vec4f(0.1, 0.1, 0.9, 0.1), 0.5),
            depth_pyramid_hidden(f, vec4f(0.1, 0.1, 0.1, 0.9), 0.5),
        );
}

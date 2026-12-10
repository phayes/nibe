// Generated from src/shaders/sampling/filter_taps.test.wesl.j2. Do not edit.
import nibe_gpu::sampling::filter_weights::{filter_taps_1d, filter_taps_2d, filter_taps_3d};
import nibe_gpu::math::interpolation::{bilinear_f32, trilinear_f32};
import nibe_gpu::memory::stride::{clamp_index_2d, wrap_index_3d};

// A texel centre gives that texel with no fraction; coordinates below a centre
// give the texel before it. Dyadic inputs keep every result exact.
@expects(vec4<bool>(true))
fn test_filter_taps_1d_cases() -> vec4<bool> {
    let centre = filter_taps_1d(2.5);
    let below_first_centre = filter_taps_1d(0.25);
    let between = filter_taps_1d(3.875);
    let negative = filter_taps_1d(-1.25);
    return vec4(
            centre.base == 2i && centre.fraction == 0.0,
            below_first_centre.base == -1i && below_first_centre.fraction == 0.75,
            between.base == 3i && between.fraction == 0.375,
            negative.base == -2i && negative.fraction == 0.25,
        );
}

// Distinct values per axis catch swapped components.
@expects(vec2<bool>(true))
fn test_filter_taps_2d_cases() -> vec2<bool> {
    let taps = filter_taps_2d(vec2f(0.25, 7.0));
    return vec2(all(taps.base == vec2i(-1i, 6i)), all(taps.fraction == vec2f(0.75, 0.5)));
}

@expects(vec2<bool>(true))
fn test_filter_taps_3d_cases() -> vec2<bool> {
    let taps = filter_taps_3d(vec3f(2.5, -0.5, 10.125));
    return vec2(all(taps.base == vec3i(2i, -1i, 9i)), all(taps.fraction == vec3f(0.0, 0.0, 0.625)));
}

// The texel centres nearest the ends of the supported range, where an `f32`
// still holds the half texel exactly.
@expects(vec4<bool>(true))
fn test_filter_taps_range_ends() -> vec4<bool> {
    let top = filter_taps_1d(8388607.5);
    let bottom = filter_taps_1d(-8388607.5);
    return vec4(
            top.base == 8388607i,
            top.fraction == 0.0,
            bottom.base == -8388608i,
            bottom.fraction == 0.0,
        );
}

// Taps beyond the edges become texels inside the grid through the index
// modes: `0.25` gives `base` `-1`, which clamps to `0`, and its cubic tap
// `base - 1` of `-2` wraps to `2` in a grid four texels wide.
@expects(vec4u(0u, 6u, 0u, 6u))
fn test_filter_taps_2d_clamp_index() -> vec4u {
    let taps = filter_taps_2d(vec2f(0.25, 6.75));
    let dims = vec2u(4u, 7u);
    return vec4u(clamp_index_2d(taps.base, dims), clamp_index_2d(taps.base + vec2i(1i), dims));
}

@expects(vec3u(2u, 2u, 3u))
fn test_filter_taps_3d_wrap_index() -> vec3u {
    let taps = filter_taps_3d(vec3f(0.25, 3.9, 1.0));
    return wrap_index_3d(taps.base - vec3i(1i), vec3u(4u));
}

fn plane_2d(texel: vec2i) -> f32 {
    return 3.0 * f32(texel.x) - 2.0 * f32(texel.y) + 1.0;
}

// Linear filtering of texels that follow a plane gives the plane's value at
// the coordinate, measured from texel centres: `3x - 2y + 1` at
// `(1.75, -0.25) - 0.5`.
@expects(6.25)
fn test_filter_taps_2d_bilinear_plane() -> f32 {
    let taps = filter_taps_2d(vec2f(1.75, -0.25));
    return bilinear_f32(
            plane_2d(taps.base),
            plane_2d(taps.base + vec2i(1i, 0i)),
            plane_2d(taps.base + vec2i(0i, 1i)),
            plane_2d(taps.base + vec2i(1i, 1i)),
            taps.fraction,
        );
}

fn plane_3d(texel: vec3i) -> f32 {
    return f32(texel.x) + 4.0 * f32(texel.y) - 8.0 * f32(texel.z);
}

// `x + 4y - 8z` at `(0.125, 2.0, 5.75) - 0.5` is `-0.375 + 6 - 42`.
@expects(-36.375)
fn test_filter_taps_3d_trilinear_plane() -> f32 {
    let taps = filter_taps_3d(vec3f(0.125, 2.0, 5.75));
    return trilinear_f32(
            plane_3d(taps.base),
            plane_3d(taps.base + vec3i(1i, 0i, 0i)),
            plane_3d(taps.base + vec3i(0i, 1i, 0i)),
            plane_3d(taps.base + vec3i(1i, 1i, 0i)),
            plane_3d(taps.base + vec3i(0i, 0i, 1i)),
            plane_3d(taps.base + vec3i(1i, 0i, 1i)),
            plane_3d(taps.base + vec3i(0i, 1i, 1i)),
            plane_3d(taps.base + vec3i(1i, 1i, 1i)),
            taps.fraction,
        );
}

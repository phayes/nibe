// Generated from src/shaders/geom/sphere_reduce.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    SCRATCH_SIZE,
    scratch,
    scratch_acquire,
    scratch_max_missing,
    scratch_release
};
import workgroup::arena::allocation_ok;
import nibe_gpu::geom::box::{
    Box_3d_f32,
    box_empty_3d_f32,
    box_expand_3d_f32,
    box_from_point_3d_f32
};
import nibe_gpu::geom::sphere_reduce::reduce_enclosing_sphere;

@expects(vec4f(0.0, 0.0, 0.0, -1.0))
fn test_empty(ctx: WorkgroupContext) -> vec4f {
    return reduce_enclosing_sphere(box_empty_3d_f32(), ctx);
}

@expects(vec2<bool>(true))
fn test_single_and_repeated_point(ctx: WorkgroupContext) -> vec2<bool> {
    var bounds = Box_3d_f32(vec3f(1.0, -99.0, -99.0), vec3f(0.0, 99.0, 99.0));
    if ctx.index == WORKGROUP_SIZE - 1u {
        bounds = box_from_point_3d_f32(vec3f(7.0, -2.0, 8.0));
    }
    let single = reduce_enclosing_sphere(bounds, ctx);
    let repeated = reduce_enclosing_sphere(box_from_point_3d_f32(vec3f(-3.0)), ctx);
    return vec2(
            all(single == vec4f(7.0, -2.0, 8.0, 0.0)),
            all(repeated == vec4f(-3.0, -3.0, -3.0, 0.0)),
        );
}

// Half-extents (2, 3, 6) give a corner distance of 7. The final
// point alone sets the upper z bound, even at the largest test size.
fn point_bounds(lane: u32, reverse: bool) -> Box_3d_f32 {
    var bounds = box_empty_3d_f32();
    for(var i = lane; i < 1031u; i += WORKGROUP_SIZE) {
        let j = select(i, 1030u - i, reverse);
        var point = vec3f(5.0, -1.0, 2.0);
        if j == 0u {
            point = vec3f(3.0, -4.0, -4.0);
        }
        if j == 19u {
            point.x = 7.0;
        }
        if j == 502u {
            point.y = 2.0;
        }
        if j == 1030u {
            point.z = 8.0;
        }
        bounds = box_expand_3d_f32(bounds, point);
    }
    return bounds;
}

fn matches_points(s: vec4f) -> bool {
    return all(s.xyz == vec3f(5.0, -1.0, 2.0)) && s.w > 7.000015 && s.w < 7.00004;
}

@expects(vec2<bool>(true))
fn test_striped_points(ctx: WorkgroupContext) -> vec2<bool> {
    let forward = reduce_enclosing_sphere(point_bounds(ctx.index, false), ctx);
    let backward = reduce_enclosing_sphere(point_bounds(ctx.index, true), ctx);
    return vec2(matches_points(forward), all(forward == backward));
}

@expects(true)
fn test_unoccupied_corners(ctx: WorkgroupContext) -> bool {
    // The six axis endpoints lie on the unit sphere. All eight corners
    // of their box are farther away, at sqrt(3) before the margin.
    var bounds = box_empty_3d_f32();
    for(var i = ctx.index; i < 6u; i += WORKGROUP_SIZE) {
        var point = vec3f(0.0);
        point[i / 2u] = select(-1.0, 1.0, i % 2u == 1u);
        bounds = box_expand_3d_f32(bounds, point);
    }
    let s = reduce_enclosing_sphere(bounds, ctx);
    // sqrt(3) * (1 + 2^-18) is about 1.7320574.
    return all(s.xyz == vec3f(0.0)) && s.w > 1.732054 && s.w < 1.732061;
}

@expects(true)
fn test_adjacent_coordinates(ctx: WorkgroupContext) -> bool {
    // Half the span would miss one endpoint whichever way the midpoint rounds.
    let bounds = Box_3d_f32(vec3f(16777216.0, 0.0, 0.0), vec3f(16777218.0, 0.0, 0.0));
    let s = reduce_enclosing_sphere(bounds, ctx);
    return (all(s.xyz == bounds.low) || all(s.xyz == bounds.high)) && s.w >= 2.0 && s.w < 2.00002;
}

@expects(true)
fn test_three_adjacent_axes(ctx: WorkgroupContext) -> bool {
    // Every rounded midpoint is a corner. Its opposite is sqrt(12) away.
    let low = vec3f(16777216.0, -16777218.0, 16777218.0);
    let high = vec3f(16777218.0, -16777216.0, 16777220.0);
    let s = reduce_enclosing_sphere(Box_3d_f32(low, high), ctx);
    return all((s.xyz == low) | (s.xyz == high)) && s.w > 3.464108 && s.w < 3.464122;
}

@expects(vec2<bool>(true))
fn test_tiny_segment(ctx: WorkgroupContext) -> vec2<bool> {
    let span = bitcast<f32>(0x21800000u); // 2^-60
    let s = reduce_enclosing_sphere(Box_3d_f32(vec3f(0.0), vec3f(0.0, span, 0.0)), ctx);
    return vec2(
            all(s.xyz == vec3f(0.0, 0.5 * span, 0.0)),
            s.w >= 0.5 * span && s.w < 0.500005 * span,
        );
}

@expects(vec2<bool>(true))
fn test_large_segment(ctx: WorkgroupContext) -> vec2<bool> {
    let span = bitcast<f32>(0x5d800000u); // 2^60
    let s = reduce_enclosing_sphere(Box_3d_f32(vec3f(0.0), vec3f(0.0, span, 0.0)), ctx);
    return vec2(
            all(s.xyz == vec3f(0.0, 0.5 * span, 0.0)),
            s.w >= 0.5 * span && s.w < 0.500005 * span,
        );
}

@expects(true)
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_nested_reuse(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var round_index = 0u; round_index < 2u; round_index++) {
        let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
        if !allocation_ok(parent) {
            return false;
        }
        scratch[parent.first + ctx.index] = 11u + ctx.index + round_index;
        workgroupBarrier();
        let s = reduce_enclosing_sphere(point_bounds(ctx.index, round_index == 1u), ctx);
        let other = (ctx.index + 1u) % WORKGROUP_SIZE;
        let kept = scratch[parent.first + other] == 11u + other + round_index;
        let released = scratch_release(parent, ctx);
        ok &= kept && released && matches_points(s);
    }
    let missing = scratch_max_missing(ctx);
    return ok && missing == 0u;
}

@expects(vec3<bool>(true))
fn test_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let parent = scratch_acquire(1u, ctx);
    if !allocation_ok(parent) {
        return vec3(false);
    }
    if ctx.index == 0u {
        scratch[parent.first] = 12345u;
    }
    workgroupBarrier();
    let bounds = point_bounds(ctx.index, false);
    reduce_enclosing_sphere(bounds, ctx);
    let kept = scratch[parent.first] == 12345u;
    let released = scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    let after = reduce_enclosing_sphere(bounds, ctx);
    return vec3(kept && released, missing == 1u, matches_points(after));
}

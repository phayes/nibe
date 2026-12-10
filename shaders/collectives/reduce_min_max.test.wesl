// Generated from src/shaders/collectives/reduce_min_max.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    SCRATCH_SIZE,
    scratch,
    scratch_acquire,
    scratch_max_missing,
    scratch_release
};
import workgroup::arena::allocation_ok;
import nibe_gpu::collectives::reduce::reduce_sum_u32;

import nibe_gpu::collectives::reduce::reduce_min_max_f32;

import nibe_gpu::collectives::reduce::reduce_min_max_i32;

import nibe_gpu::collectives::reduce::reduce_min_max_u32;

import nibe_gpu::collectives::reduce::reduce_min_max_vec2f;

import nibe_gpu::collectives::reduce::reduce_min_max_vec2i;

import nibe_gpu::collectives::reduce::reduce_min_max_vec2u;

import nibe_gpu::collectives::reduce::reduce_min_max_vec3f;

import nibe_gpu::collectives::reduce::reduce_min_max_vec3i;

import nibe_gpu::collectives::reduce::reduce_min_max_vec3u;

import nibe_gpu::collectives::reduce::reduce_min_max_vec4f;

import nibe_gpu::collectives::reduce::reduce_min_max_vec4i;

import nibe_gpu::collectives::reduce::reduce_min_max_vec4u;

// Expected values are closed forms in `u32`. Every value stays below 2^24 at
// the largest tested size of 1024 lanes, so the same values are exact in `f32`.

@expects(vec4<bool>(true))
fn test_reduce_min_max_opposite_ends_and_reuse_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_min_max_f32(f32(-f32(lane + 100u)), f32(-f32(lane + 0u)), ctx);
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_f32(f32(-f32(lane + 107u)), f32(-f32(lane + 7u)), ctx);
    return vec4(
            all(first.min == f32(-f32(WORKGROUP_SIZE - 1u + 100u))),
            all(first.max == f32(-f32(0u))),
            all(second.min == f32(-f32(WORKGROUP_SIZE - 1u + 107u))),
            all(second.max == f32(-f32(7u))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_identity_lanes_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass the minimum's identity as
    // `low` and the maximum's as `high`, which must not win any component.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let low = select(f32(bitcast<f32>(0x7f7fffffu)), f32(-f32(lane + 100u)), contributes);
    let high = select(f32(-bitcast<f32>(0x7f7fffffu)), f32(-f32(lane + 0u)), contributes);
    let partial = reduce_min_max_f32(low, high, ctx);
    // When every lane passes the identities, they are the result.
    let empty = reduce_min_max_f32(
            f32(bitcast<f32>(0x7f7fffffu)),
            f32(-bitcast<f32>(0x7f7fffffu)),
            ctx,
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return vec4(
            all(partial.min == f32(-f32(live - 1u + 100u))) | none,
            all(partial.max == f32(-f32(0u))) | none,
            all(empty.min == f32(bitcast<f32>(0x7f7fffffu))),
            all(empty.max == f32(-bitcast<f32>(0x7f7fffffu))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_single_contributor_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    // A lane with one value passes it as both `low` and `high`.
    let value = f32(-f32(lane + 103u));
    let once = reduce_min_max_f32(
            select(f32(bitcast<f32>(0x7f7fffffu)), value, lane == last),
            select(f32(-bitcast<f32>(0x7f7fffffu)), value, lane == last),
            ctx,
        );
    let expected = f32(-f32(last + 103u));
    // The type's own extremes, as `low` and `high`, beat every identity.
    let extremes = reduce_min_max_f32(
            select(f32(bitcast<f32>(0x7f7fffffu)), f32(-bitcast<f32>(0x7f7fffffu)), lane == last),
            select(f32(-bitcast<f32>(0x7f7fffffu)), f32(bitcast<f32>(0x7f7fffffu)), lane == last),
            ctx,
        );
    return vec4(
            all(once.min == expected),
            all(once.max == expected),
            all(extremes.min == f32(-bitcast<f32>(0x7f7fffffu))),
            all(extremes.max == f32(bitcast<f32>(0x7f7fffffu))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_keeps_parent_scratch_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let bounds = reduce_min_max_f32(f32(-f32(lane + 100u)), f32(-f32(lane + 0u)), ctx);
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            all(bounds.min == f32(-f32(WORKGROUP_SIZE - 1u + 100u))),
            all(bounds.max == f32(-f32(0u))),
            kept & allocation_ok(parent),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_exhaustion_under_a_parent_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs. The call must
    // fail without changing any scratch word, in the parent or beyond it.

    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 2u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_min_max_f32(f32(-f32(lane + 100u)), f32(-f32(lane + 0u)), ctx);
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_min_max_f32(f32(-f32(lane + 100u)), f32(-f32(lane + 0u)), ctx);
    return vec4(
            kept,
            missing == 1u,
            all(after.min == f32(-f32(WORKGROUP_SIZE - 1u + 100u))),
            all(after.max == f32(-f32(0u))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_opposite_ends_and_reuse_i32(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_min_max_i32(i32(-i32(lane + 100u)), i32(-i32(lane + 0u)), ctx);
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_i32(i32(-i32(lane + 107u)), i32(-i32(lane + 7u)), ctx);
    return vec4(
            all(first.min == i32(-i32(WORKGROUP_SIZE - 1u + 100u))),
            all(first.max == i32(-i32(0u))),
            all(second.min == i32(-i32(WORKGROUP_SIZE - 1u + 107u))),
            all(second.max == i32(-i32(7u))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_identity_lanes_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass the minimum's identity as
    // `low` and the maximum's as `high`, which must not win any component.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let low = select(2147483647i, i32(-i32(lane + 100u)), contributes);
    let high = select((-2147483647i - 1i), i32(-i32(lane + 0u)), contributes);
    let partial = reduce_min_max_i32(low, high, ctx);
    // When every lane passes the identities, they are the result.
    let empty = reduce_min_max_i32(2147483647i, (-2147483647i - 1i), ctx);
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return vec4(
            all(partial.min == i32(-i32(live - 1u + 100u))) | none,
            all(partial.max == i32(-i32(0u))) | none,
            all(empty.min == 2147483647i),
            all(empty.max == (-2147483647i - 1i)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_single_contributor_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    // A lane with one value passes it as both `low` and `high`.
    let value = i32(-i32(lane + 103u));
    let once = reduce_min_max_i32(
            select(2147483647i, value, lane == last),
            select((-2147483647i - 1i), value, lane == last),
            ctx,
        );
    let expected = i32(-i32(last + 103u));
    // The type's own extremes, as `low` and `high`, beat every identity.
    let extremes = reduce_min_max_i32(
            select(2147483647i, (-2147483647i - 1i), lane == last),
            select((-2147483647i - 1i), 2147483647i, lane == last),
            ctx,
        );
    return vec4(
            all(once.min == expected),
            all(once.max == expected),
            all(extremes.min == (-2147483647i - 1i)),
            all(extremes.max == 2147483647i),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_keeps_parent_scratch_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let bounds = reduce_min_max_i32(i32(-i32(lane + 100u)), i32(-i32(lane + 0u)), ctx);
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            all(bounds.min == i32(-i32(WORKGROUP_SIZE - 1u + 100u))),
            all(bounds.max == i32(-i32(0u))),
            kept & allocation_ok(parent),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_exhaustion_under_a_parent_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs. The call must
    // fail without changing any scratch word, in the parent or beyond it.

    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 2u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_min_max_i32(i32(-i32(lane + 100u)), i32(-i32(lane + 0u)), ctx);
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_min_max_i32(i32(-i32(lane + 100u)), i32(-i32(lane + 0u)), ctx);
    return vec4(
            kept,
            missing == 1u,
            all(after.min == i32(-i32(WORKGROUP_SIZE - 1u + 100u))),
            all(after.max == i32(-i32(0u))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_opposite_ends_and_reuse_u32(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_min_max_u32(u32(u32(lane + 0u)), u32(u32(lane + 100u)), ctx);
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_u32(u32(u32(lane + 7u)), u32(u32(lane + 107u)), ctx);
    return vec4(
            all(first.min == u32(u32(0u))),
            all(first.max == u32(u32(WORKGROUP_SIZE - 1u + 100u))),
            all(second.min == u32(u32(7u))),
            all(second.max == u32(u32(WORKGROUP_SIZE - 1u + 107u))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_identity_lanes_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass the minimum's identity as
    // `low` and the maximum's as `high`, which must not win any component.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let low = select(4294967295u, u32(u32(lane + 0u)), contributes);
    let high = select(0u, u32(u32(lane + 100u)), contributes);
    let partial = reduce_min_max_u32(low, high, ctx);
    // When every lane passes the identities, they are the result.
    let empty = reduce_min_max_u32(4294967295u, 0u, ctx);
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return vec4(
            all(partial.min == u32(u32(0u))) | none,
            all(partial.max == u32(u32(live - 1u + 100u))) | none,
            all(empty.min == 4294967295u),
            all(empty.max == 0u),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_single_contributor_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    // A lane with one value passes it as both `low` and `high`.
    let value = u32(u32(lane + 3u));
    let once = reduce_min_max_u32(
            select(4294967295u, value, lane == last),
            select(0u, value, lane == last),
            ctx,
        );
    let expected = u32(u32(last + 3u));
    // The type's own extremes, as `low` and `high`, beat every identity.
    let extremes = reduce_min_max_u32(
            select(4294967295u, 0u, lane == last),
            select(0u, 4294967295u, lane == last),
            ctx,
        );
    return vec4(
            all(once.min == expected),
            all(once.max == expected),
            all(extremes.min == 0u),
            all(extremes.max == 4294967295u),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_keeps_parent_scratch_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let bounds = reduce_min_max_u32(u32(u32(lane + 0u)), u32(u32(lane + 100u)), ctx);
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            all(bounds.min == u32(u32(0u))),
            all(bounds.max == u32(u32(WORKGROUP_SIZE - 1u + 100u))),
            kept & allocation_ok(parent),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_exhaustion_under_a_parent_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs. The call must
    // fail without changing any scratch word, in the parent or beyond it.

    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 2u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_min_max_u32(u32(u32(lane + 0u)), u32(u32(lane + 100u)), ctx);
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_min_max_u32(u32(u32(lane + 0u)), u32(u32(lane + 100u)), ctx);
    return vec4(
            kept,
            missing == 1u,
            all(after.min == u32(u32(0u))),
            all(after.max == u32(u32(WORKGROUP_SIZE - 1u + 100u))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_opposite_ends_and_reuse_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_min_max_vec2f(
            vec2f(f32(lane + 0u), -f32(WORKGROUP_SIZE - 1u - lane + 110u)),
            vec2f(f32(lane + 100u), -f32(WORKGROUP_SIZE - 1u - lane + 10u)),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec2f(
            vec2f(f32(lane + 7u), -f32(WORKGROUP_SIZE - 1u - lane + 117u)),
            vec2f(f32(lane + 107u), -f32(WORKGROUP_SIZE - 1u - lane + 17u)),
            ctx,
        );
    return vec4(
            all(first.min == vec2f(f32(0u), -f32(WORKGROUP_SIZE - 1u + 110u))),
            all(first.max == vec2f(f32(WORKGROUP_SIZE - 1u + 100u), -f32(10u))),
            all(second.min == vec2f(f32(7u), -f32(WORKGROUP_SIZE - 1u + 117u))),
            all(second.max == vec2f(f32(WORKGROUP_SIZE - 1u + 107u), -f32(17u))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_identity_lanes_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass the minimum's identity as
    // `low` and the maximum's as `high`, which must not win any component.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let low = select(
            vec2f(bitcast<f32>(0x7f7fffffu)),
            vec2f(f32(lane + 0u), -f32(live - 1u - lane + 110u)),
            contributes,
        );
    let high = select(
            vec2f(-bitcast<f32>(0x7f7fffffu)),
            vec2f(f32(lane + 100u), -f32(live - 1u - lane + 10u)),
            contributes,
        );
    let partial = reduce_min_max_vec2f(low, high, ctx);
    // When every lane passes the identities, they are the result.
    let empty = reduce_min_max_vec2f(
            vec2f(bitcast<f32>(0x7f7fffffu)),
            vec2f(-bitcast<f32>(0x7f7fffffu)),
            ctx,
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return vec4(
            all(partial.min == vec2f(f32(0u), -f32(live - 1u + 110u))) | none,
            all(partial.max == vec2f(f32(live - 1u + 100u), -f32(10u))) | none,
            all(empty.min == vec2f(bitcast<f32>(0x7f7fffffu))),
            all(empty.max == vec2f(-bitcast<f32>(0x7f7fffffu))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_single_contributor_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    // A lane with one value passes it as both `low` and `high`.
    let value = vec2f(f32(lane + 3u), -f32(WORKGROUP_SIZE - 1u - lane + 113u));
    let once = reduce_min_max_vec2f(
            select(vec2f(bitcast<f32>(0x7f7fffffu)), value, lane == last),
            select(vec2f(-bitcast<f32>(0x7f7fffffu)), value, lane == last),
            ctx,
        );
    let expected = vec2f(f32(last + 3u), -f32(WORKGROUP_SIZE - 1u - last + 113u));
    // The type's own extremes, as `low` and `high`, beat every identity.
    let extremes = reduce_min_max_vec2f(
            select(
                vec2f(bitcast<f32>(0x7f7fffffu)),
                vec2f(-bitcast<f32>(0x7f7fffffu)),
                lane == last,
            ),
            select(
                vec2f(-bitcast<f32>(0x7f7fffffu)),
                vec2f(bitcast<f32>(0x7f7fffffu)),
                lane == last,
            ),
            ctx,
        );
    return vec4(
            all(once.min == expected),
            all(once.max == expected),
            all(extremes.min == vec2f(-bitcast<f32>(0x7f7fffffu))),
            all(extremes.max == vec2f(bitcast<f32>(0x7f7fffffu))),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_keeps_parent_scratch_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let bounds = reduce_min_max_vec2f(
            vec2f(f32(lane + 0u), -f32(WORKGROUP_SIZE - 1u - lane + 110u)),
            vec2f(f32(lane + 100u), -f32(WORKGROUP_SIZE - 1u - lane + 10u)),
            ctx,
        );
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            all(bounds.min == vec2f(f32(0u), -f32(WORKGROUP_SIZE - 1u + 110u))),
            all(bounds.max == vec2f(f32(WORKGROUP_SIZE - 1u + 100u), -f32(10u))),
            kept & allocation_ok(parent),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_exhaustion_under_a_parent_vec2f(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs. The call must
    // fail without changing any scratch word, in the parent or beyond it.

    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 4u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_min_max_vec2f(
        vec2f(f32(lane + 0u), -f32(WORKGROUP_SIZE - 1u - lane + 110u)),
        vec2f(f32(lane + 100u), -f32(WORKGROUP_SIZE - 1u - lane + 10u)),
        ctx,
    );
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_min_max_vec2f(
            vec2f(f32(lane + 0u), -f32(WORKGROUP_SIZE - 1u - lane + 110u)),
            vec2f(f32(lane + 100u), -f32(WORKGROUP_SIZE - 1u - lane + 10u)),
            ctx,
        );
    return vec4(
            kept,
            missing == 1u,
            all(after.min == vec2f(f32(0u), -f32(WORKGROUP_SIZE - 1u + 110u))),
            all(after.max == vec2f(f32(WORKGROUP_SIZE - 1u + 100u), -f32(10u))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_opposite_ends_and_reuse_vec2i(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_min_max_vec2i(
            vec2i(i32(lane + 0u), -i32(WORKGROUP_SIZE - 1u - lane + 110u)),
            vec2i(i32(lane + 100u), -i32(WORKGROUP_SIZE - 1u - lane + 10u)),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec2i(
            vec2i(i32(lane + 7u), -i32(WORKGROUP_SIZE - 1u - lane + 117u)),
            vec2i(i32(lane + 107u), -i32(WORKGROUP_SIZE - 1u - lane + 17u)),
            ctx,
        );
    return vec4(
            all(first.min == vec2i(i32(0u), -i32(WORKGROUP_SIZE - 1u + 110u))),
            all(first.max == vec2i(i32(WORKGROUP_SIZE - 1u + 100u), -i32(10u))),
            all(second.min == vec2i(i32(7u), -i32(WORKGROUP_SIZE - 1u + 117u))),
            all(second.max == vec2i(i32(WORKGROUP_SIZE - 1u + 107u), -i32(17u))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_identity_lanes_vec2i(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass the minimum's identity as
    // `low` and the maximum's as `high`, which must not win any component.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let low = select(
            vec2i(2147483647i),
            vec2i(i32(lane + 0u), -i32(live - 1u - lane + 110u)),
            contributes,
        );
    let high = select(
            vec2i((-2147483647i - 1i)),
            vec2i(i32(lane + 100u), -i32(live - 1u - lane + 10u)),
            contributes,
        );
    let partial = reduce_min_max_vec2i(low, high, ctx);
    // When every lane passes the identities, they are the result.
    let empty = reduce_min_max_vec2i(vec2i(2147483647i), vec2i((-2147483647i - 1i)), ctx);
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return vec4(
            all(partial.min == vec2i(i32(0u), -i32(live - 1u + 110u))) | none,
            all(partial.max == vec2i(i32(live - 1u + 100u), -i32(10u))) | none,
            all(empty.min == vec2i(2147483647i)),
            all(empty.max == vec2i((-2147483647i - 1i))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_single_contributor_vec2i(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    // A lane with one value passes it as both `low` and `high`.
    let value = vec2i(i32(lane + 3u), -i32(WORKGROUP_SIZE - 1u - lane + 113u));
    let once = reduce_min_max_vec2i(
            select(vec2i(2147483647i), value, lane == last),
            select(vec2i((-2147483647i - 1i)), value, lane == last),
            ctx,
        );
    let expected = vec2i(i32(last + 3u), -i32(WORKGROUP_SIZE - 1u - last + 113u));
    // The type's own extremes, as `low` and `high`, beat every identity.
    let extremes = reduce_min_max_vec2i(
            select(vec2i(2147483647i), vec2i((-2147483647i - 1i)), lane == last),
            select(vec2i((-2147483647i - 1i)), vec2i(2147483647i), lane == last),
            ctx,
        );
    return vec4(
            all(once.min == expected),
            all(once.max == expected),
            all(extremes.min == vec2i((-2147483647i - 1i))),
            all(extremes.max == vec2i(2147483647i)),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_keeps_parent_scratch_vec2i(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let bounds = reduce_min_max_vec2i(
            vec2i(i32(lane + 0u), -i32(WORKGROUP_SIZE - 1u - lane + 110u)),
            vec2i(i32(lane + 100u), -i32(WORKGROUP_SIZE - 1u - lane + 10u)),
            ctx,
        );
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            all(bounds.min == vec2i(i32(0u), -i32(WORKGROUP_SIZE - 1u + 110u))),
            all(bounds.max == vec2i(i32(WORKGROUP_SIZE - 1u + 100u), -i32(10u))),
            kept & allocation_ok(parent),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_exhaustion_under_a_parent_vec2i(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs. The call must
    // fail without changing any scratch word, in the parent or beyond it.

    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 4u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_min_max_vec2i(
        vec2i(i32(lane + 0u), -i32(WORKGROUP_SIZE - 1u - lane + 110u)),
        vec2i(i32(lane + 100u), -i32(WORKGROUP_SIZE - 1u - lane + 10u)),
        ctx,
    );
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_min_max_vec2i(
            vec2i(i32(lane + 0u), -i32(WORKGROUP_SIZE - 1u - lane + 110u)),
            vec2i(i32(lane + 100u), -i32(WORKGROUP_SIZE - 1u - lane + 10u)),
            ctx,
        );
    return vec4(
            kept,
            missing == 1u,
            all(after.min == vec2i(i32(0u), -i32(WORKGROUP_SIZE - 1u + 110u))),
            all(after.max == vec2i(i32(WORKGROUP_SIZE - 1u + 100u), -i32(10u))),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_opposite_ends_and_reuse_vec2u(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_min_max_vec2u(
            vec2u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u)),
            vec2u(u32(lane + 100u), u32(WORKGROUP_SIZE - 1u - lane + 110u)),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec2u(
            vec2u(u32(lane + 7u), u32(WORKGROUP_SIZE - 1u - lane + 17u)),
            vec2u(u32(lane + 107u), u32(WORKGROUP_SIZE - 1u - lane + 117u)),
            ctx,
        );
    return vec4(
            all(first.min == vec2u(u32(0u), u32(10u))),
            all(
                first.max
                == vec2u(u32(WORKGROUP_SIZE - 1u + 100u), u32(WORKGROUP_SIZE - 1u + 110u)),
            ),
            all(second.min == vec2u(u32(7u), u32(17u))),
            all(
                second.max
                == vec2u(u32(WORKGROUP_SIZE - 1u + 107u), u32(WORKGROUP_SIZE - 1u + 117u)),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_identity_lanes_vec2u(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass the minimum's identity as
    // `low` and the maximum's as `high`, which must not win any component.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let low = select(
            vec2u(4294967295u),
            vec2u(u32(lane + 0u), u32(live - 1u - lane + 10u)),
            contributes,
        );
    let high = select(
            vec2u(0u),
            vec2u(u32(lane + 100u), u32(live - 1u - lane + 110u)),
            contributes,
        );
    let partial = reduce_min_max_vec2u(low, high, ctx);
    // When every lane passes the identities, they are the result.
    let empty = reduce_min_max_vec2u(vec2u(4294967295u), vec2u(0u), ctx);
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return vec4(
            all(partial.min == vec2u(u32(0u), u32(10u))) | none,
            all(partial.max == vec2u(u32(live - 1u + 100u), u32(live - 1u + 110u))) | none,
            all(empty.min == vec2u(4294967295u)),
            all(empty.max == vec2u(0u)),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_single_contributor_vec2u(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    // A lane with one value passes it as both `low` and `high`.
    let value = vec2u(u32(lane + 3u), u32(WORKGROUP_SIZE - 1u - lane + 13u));
    let once = reduce_min_max_vec2u(
            select(vec2u(4294967295u), value, lane == last),
            select(vec2u(0u), value, lane == last),
            ctx,
        );
    let expected = vec2u(u32(last + 3u), u32(WORKGROUP_SIZE - 1u - last + 13u));
    // The type's own extremes, as `low` and `high`, beat every identity.
    let extremes = reduce_min_max_vec2u(
            select(vec2u(4294967295u), vec2u(0u), lane == last),
            select(vec2u(0u), vec2u(4294967295u), lane == last),
            ctx,
        );
    return vec4(
            all(once.min == expected),
            all(once.max == expected),
            all(extremes.min == vec2u(0u)),
            all(extremes.max == vec2u(4294967295u)),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_keeps_parent_scratch_vec2u(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let bounds = reduce_min_max_vec2u(
            vec2u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u)),
            vec2u(u32(lane + 100u), u32(WORKGROUP_SIZE - 1u - lane + 110u)),
            ctx,
        );
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            all(bounds.min == vec2u(u32(0u), u32(10u))),
            all(
                bounds.max
                == vec2u(u32(WORKGROUP_SIZE - 1u + 100u), u32(WORKGROUP_SIZE - 1u + 110u)),
            ),
            kept & allocation_ok(parent),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_exhaustion_under_a_parent_vec2u(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs. The call must
    // fail without changing any scratch word, in the parent or beyond it.

    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 4u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_min_max_vec2u(
        vec2u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u)),
        vec2u(u32(lane + 100u), u32(WORKGROUP_SIZE - 1u - lane + 110u)),
        ctx,
    );
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_min_max_vec2u(
            vec2u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u)),
            vec2u(u32(lane + 100u), u32(WORKGROUP_SIZE - 1u - lane + 110u)),
            ctx,
        );
    return vec4(
            kept,
            missing == 1u,
            all(after.min == vec2u(u32(0u), u32(10u))),
            all(
                after.max
                == vec2u(u32(WORKGROUP_SIZE - 1u + 100u), u32(WORKGROUP_SIZE - 1u + 110u)),
            ),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_opposite_ends_and_reuse_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_min_max_vec3f(
            vec3f(f32(lane + 0u), f32(WORKGROUP_SIZE - 1u - lane + 10u), -f32(lane + 120u)),
            vec3f(f32(lane + 100u), f32(WORKGROUP_SIZE - 1u - lane + 110u), -f32(lane + 20u)),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec3f(
            vec3f(f32(lane + 7u), f32(WORKGROUP_SIZE - 1u - lane + 17u), -f32(lane + 127u)),
            vec3f(f32(lane + 107u), f32(WORKGROUP_SIZE - 1u - lane + 117u), -f32(lane + 27u)),
            ctx,
        );
    return vec4(
            all(first.min == vec3f(f32(0u), f32(10u), -f32(WORKGROUP_SIZE - 1u + 120u))),
            all(
                first.max == vec3f(
                    f32(WORKGROUP_SIZE - 1u + 100u),
                    f32(WORKGROUP_SIZE - 1u + 110u),
                    -f32(20u),
                ),
            ),
            all(second.min == vec3f(f32(7u), f32(17u), -f32(WORKGROUP_SIZE - 1u + 127u))),
            all(
                second.max == vec3f(
                    f32(WORKGROUP_SIZE - 1u + 107u),
                    f32(WORKGROUP_SIZE - 1u + 117u),
                    -f32(27u),
                ),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_two_passes_at_default_scratch_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    // The default `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE` words cannot hold the
    // single pass, so the call makes two passes. It must return the same
    // result and record no shortfall.
    let lane = ctx.index;
    let first = reduce_min_max_vec3f(
            vec3f(f32(lane + 0u), f32(WORKGROUP_SIZE - 1u - lane + 10u), -f32(lane + 120u)),
            vec3f(f32(lane + 100u), f32(WORKGROUP_SIZE - 1u - lane + 110u), -f32(lane + 20u)),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec3f(
            vec3f(f32(lane + 7u), f32(WORKGROUP_SIZE - 1u - lane + 17u), -f32(lane + 127u)),
            vec3f(f32(lane + 107u), f32(WORKGROUP_SIZE - 1u - lane + 117u), -f32(lane + 27u)),
            ctx,
        );
    return vec4(
            all(first.min == vec3f(f32(0u), f32(10u), -f32(WORKGROUP_SIZE - 1u + 120u))) & all(
                first.max == vec3f(
                    f32(WORKGROUP_SIZE - 1u + 100u),
                    f32(WORKGROUP_SIZE - 1u + 110u),
                    -f32(20u),
                ),
            ),
            all(second.min == vec3f(f32(7u), f32(17u), -f32(WORKGROUP_SIZE - 1u + 127u))),
            all(
                second.max == vec3f(
                    f32(WORKGROUP_SIZE - 1u + 107u),
                    f32(WORKGROUP_SIZE - 1u + 117u),
                    -f32(27u),
                ),
            ),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_identity_lanes_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass the minimum's identity as
    // `low` and the maximum's as `high`, which must not win any component.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let low = select(
            vec3f(bitcast<f32>(0x7f7fffffu)),
            vec3f(f32(lane + 0u), f32(live - 1u - lane + 10u), -f32(lane + 120u)),
            contributes,
        );
    let high = select(
            vec3f(-bitcast<f32>(0x7f7fffffu)),
            vec3f(f32(lane + 100u), f32(live - 1u - lane + 110u), -f32(lane + 20u)),
            contributes,
        );
    let partial = reduce_min_max_vec3f(low, high, ctx);
    // When every lane passes the identities, they are the result.
    let empty = reduce_min_max_vec3f(
            vec3f(bitcast<f32>(0x7f7fffffu)),
            vec3f(-bitcast<f32>(0x7f7fffffu)),
            ctx,
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return vec4(
            all(partial.min == vec3f(f32(0u), f32(10u), -f32(live - 1u + 120u))) | none,
            all(partial.max == vec3f(f32(live - 1u + 100u), f32(live - 1u + 110u), -f32(20u)))
            | none,
            all(empty.min == vec3f(bitcast<f32>(0x7f7fffffu))),
            all(empty.max == vec3f(-bitcast<f32>(0x7f7fffffu))),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_single_contributor_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    // A lane with one value passes it as both `low` and `high`.
    let value = vec3f(f32(lane + 3u), f32(WORKGROUP_SIZE - 1u - lane + 13u), -f32(lane + 123u));
    let once = reduce_min_max_vec3f(
            select(vec3f(bitcast<f32>(0x7f7fffffu)), value, lane == last),
            select(vec3f(-bitcast<f32>(0x7f7fffffu)), value, lane == last),
            ctx,
        );
    let expected = vec3f(f32(last + 3u), f32(WORKGROUP_SIZE - 1u - last + 13u), -f32(last + 123u));
    // The type's own extremes, as `low` and `high`, beat every identity.
    let extremes = reduce_min_max_vec3f(
            select(
                vec3f(bitcast<f32>(0x7f7fffffu)),
                vec3f(-bitcast<f32>(0x7f7fffffu)),
                lane == last,
            ),
            select(
                vec3f(-bitcast<f32>(0x7f7fffffu)),
                vec3f(bitcast<f32>(0x7f7fffffu)),
                lane == last,
            ),
            ctx,
        );
    return vec4(
            all(once.min == expected),
            all(once.max == expected),
            all(extremes.min == vec3f(-bitcast<f32>(0x7f7fffffu))),
            all(extremes.max == vec3f(bitcast<f32>(0x7f7fffffu))),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_keeps_parent_scratch_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let bounds = reduce_min_max_vec3f(
            vec3f(f32(lane + 0u), f32(WORKGROUP_SIZE - 1u - lane + 10u), -f32(lane + 120u)),
            vec3f(f32(lane + 100u), f32(WORKGROUP_SIZE - 1u - lane + 110u), -f32(lane + 20u)),
            ctx,
        );
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            all(bounds.min == vec3f(f32(0u), f32(10u), -f32(WORKGROUP_SIZE - 1u + 120u))),
            all(
                bounds.max == vec3f(
                    f32(WORKGROUP_SIZE - 1u + 100u),
                    f32(WORKGROUP_SIZE - 1u + 110u),
                    -f32(20u),
                ),
            ),
            kept & allocation_ok(parent),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_exhaustion_under_a_parent_vec3f(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs for two passes. The call must
    // fail without changing any scratch word, in the parent or beyond it,

    // and record only that one missing word: the single pass it could not
    // attempt records nothing.

    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 4u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_min_max_vec3f(
        vec3f(f32(lane + 0u), f32(WORKGROUP_SIZE - 1u - lane + 10u), -f32(lane + 120u)),
        vec3f(f32(lane + 100u), f32(WORKGROUP_SIZE - 1u - lane + 110u), -f32(lane + 20u)),
        ctx,
    );
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_min_max_vec3f(
            vec3f(f32(lane + 0u), f32(WORKGROUP_SIZE - 1u - lane + 10u), -f32(lane + 120u)),
            vec3f(f32(lane + 100u), f32(WORKGROUP_SIZE - 1u - lane + 110u), -f32(lane + 20u)),
            ctx,
        );
    return vec4(
            kept,
            missing == 1u,
            all(after.min == vec3f(f32(0u), f32(10u), -f32(WORKGROUP_SIZE - 1u + 120u))),
            all(
                after.max == vec3f(
                    f32(WORKGROUP_SIZE - 1u + 100u),
                    f32(WORKGROUP_SIZE - 1u + 110u),
                    -f32(20u),
                ),
            ),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_opposite_ends_and_reuse_vec3i(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_min_max_vec3i(
            vec3i(i32(lane + 0u), i32(WORKGROUP_SIZE - 1u - lane + 10u), -i32(lane + 120u)),
            vec3i(i32(lane + 100u), i32(WORKGROUP_SIZE - 1u - lane + 110u), -i32(lane + 20u)),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec3i(
            vec3i(i32(lane + 7u), i32(WORKGROUP_SIZE - 1u - lane + 17u), -i32(lane + 127u)),
            vec3i(i32(lane + 107u), i32(WORKGROUP_SIZE - 1u - lane + 117u), -i32(lane + 27u)),
            ctx,
        );
    return vec4(
            all(first.min == vec3i(i32(0u), i32(10u), -i32(WORKGROUP_SIZE - 1u + 120u))),
            all(
                first.max == vec3i(
                    i32(WORKGROUP_SIZE - 1u + 100u),
                    i32(WORKGROUP_SIZE - 1u + 110u),
                    -i32(20u),
                ),
            ),
            all(second.min == vec3i(i32(7u), i32(17u), -i32(WORKGROUP_SIZE - 1u + 127u))),
            all(
                second.max == vec3i(
                    i32(WORKGROUP_SIZE - 1u + 107u),
                    i32(WORKGROUP_SIZE - 1u + 117u),
                    -i32(27u),
                ),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_two_passes_at_default_scratch_vec3i(ctx: WorkgroupContext) -> vec4<bool> {
    // The default `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE` words cannot hold the
    // single pass, so the call makes two passes. It must return the same
    // result and record no shortfall.
    let lane = ctx.index;
    let first = reduce_min_max_vec3i(
            vec3i(i32(lane + 0u), i32(WORKGROUP_SIZE - 1u - lane + 10u), -i32(lane + 120u)),
            vec3i(i32(lane + 100u), i32(WORKGROUP_SIZE - 1u - lane + 110u), -i32(lane + 20u)),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec3i(
            vec3i(i32(lane + 7u), i32(WORKGROUP_SIZE - 1u - lane + 17u), -i32(lane + 127u)),
            vec3i(i32(lane + 107u), i32(WORKGROUP_SIZE - 1u - lane + 117u), -i32(lane + 27u)),
            ctx,
        );
    return vec4(
            all(first.min == vec3i(i32(0u), i32(10u), -i32(WORKGROUP_SIZE - 1u + 120u))) & all(
                first.max == vec3i(
                    i32(WORKGROUP_SIZE - 1u + 100u),
                    i32(WORKGROUP_SIZE - 1u + 110u),
                    -i32(20u),
                ),
            ),
            all(second.min == vec3i(i32(7u), i32(17u), -i32(WORKGROUP_SIZE - 1u + 127u))),
            all(
                second.max == vec3i(
                    i32(WORKGROUP_SIZE - 1u + 107u),
                    i32(WORKGROUP_SIZE - 1u + 117u),
                    -i32(27u),
                ),
            ),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_identity_lanes_vec3i(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass the minimum's identity as
    // `low` and the maximum's as `high`, which must not win any component.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let low = select(
            vec3i(2147483647i),
            vec3i(i32(lane + 0u), i32(live - 1u - lane + 10u), -i32(lane + 120u)),
            contributes,
        );
    let high = select(
            vec3i((-2147483647i - 1i)),
            vec3i(i32(lane + 100u), i32(live - 1u - lane + 110u), -i32(lane + 20u)),
            contributes,
        );
    let partial = reduce_min_max_vec3i(low, high, ctx);
    // When every lane passes the identities, they are the result.
    let empty = reduce_min_max_vec3i(vec3i(2147483647i), vec3i((-2147483647i - 1i)), ctx);
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return vec4(
            all(partial.min == vec3i(i32(0u), i32(10u), -i32(live - 1u + 120u))) | none,
            all(partial.max == vec3i(i32(live - 1u + 100u), i32(live - 1u + 110u), -i32(20u)))
            | none,
            all(empty.min == vec3i(2147483647i)),
            all(empty.max == vec3i((-2147483647i - 1i))),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_single_contributor_vec3i(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    // A lane with one value passes it as both `low` and `high`.
    let value = vec3i(i32(lane + 3u), i32(WORKGROUP_SIZE - 1u - lane + 13u), -i32(lane + 123u));
    let once = reduce_min_max_vec3i(
            select(vec3i(2147483647i), value, lane == last),
            select(vec3i((-2147483647i - 1i)), value, lane == last),
            ctx,
        );
    let expected = vec3i(i32(last + 3u), i32(WORKGROUP_SIZE - 1u - last + 13u), -i32(last + 123u));
    // The type's own extremes, as `low` and `high`, beat every identity.
    let extremes = reduce_min_max_vec3i(
            select(vec3i(2147483647i), vec3i((-2147483647i - 1i)), lane == last),
            select(vec3i((-2147483647i - 1i)), vec3i(2147483647i), lane == last),
            ctx,
        );
    return vec4(
            all(once.min == expected),
            all(once.max == expected),
            all(extremes.min == vec3i((-2147483647i - 1i))),
            all(extremes.max == vec3i(2147483647i)),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_keeps_parent_scratch_vec3i(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let bounds = reduce_min_max_vec3i(
            vec3i(i32(lane + 0u), i32(WORKGROUP_SIZE - 1u - lane + 10u), -i32(lane + 120u)),
            vec3i(i32(lane + 100u), i32(WORKGROUP_SIZE - 1u - lane + 110u), -i32(lane + 20u)),
            ctx,
        );
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            all(bounds.min == vec3i(i32(0u), i32(10u), -i32(WORKGROUP_SIZE - 1u + 120u))),
            all(
                bounds.max == vec3i(
                    i32(WORKGROUP_SIZE - 1u + 100u),
                    i32(WORKGROUP_SIZE - 1u + 110u),
                    -i32(20u),
                ),
            ),
            kept & allocation_ok(parent),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_exhaustion_under_a_parent_vec3i(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs for two passes. The call must
    // fail without changing any scratch word, in the parent or beyond it,

    // and record only that one missing word: the single pass it could not
    // attempt records nothing.

    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 4u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_min_max_vec3i(
        vec3i(i32(lane + 0u), i32(WORKGROUP_SIZE - 1u - lane + 10u), -i32(lane + 120u)),
        vec3i(i32(lane + 100u), i32(WORKGROUP_SIZE - 1u - lane + 110u), -i32(lane + 20u)),
        ctx,
    );
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_min_max_vec3i(
            vec3i(i32(lane + 0u), i32(WORKGROUP_SIZE - 1u - lane + 10u), -i32(lane + 120u)),
            vec3i(i32(lane + 100u), i32(WORKGROUP_SIZE - 1u - lane + 110u), -i32(lane + 20u)),
            ctx,
        );
    return vec4(
            kept,
            missing == 1u,
            all(after.min == vec3i(i32(0u), i32(10u), -i32(WORKGROUP_SIZE - 1u + 120u))),
            all(
                after.max == vec3i(
                    i32(WORKGROUP_SIZE - 1u + 100u),
                    i32(WORKGROUP_SIZE - 1u + 110u),
                    -i32(20u),
                ),
            ),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_opposite_ends_and_reuse_vec3u(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_min_max_vec3u(
            vec3u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u), u32(lane + 20u)),
            vec3u(u32(lane + 100u), u32(WORKGROUP_SIZE - 1u - lane + 110u), u32(lane + 120u)),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec3u(
            vec3u(u32(lane + 7u), u32(WORKGROUP_SIZE - 1u - lane + 17u), u32(lane + 27u)),
            vec3u(u32(lane + 107u), u32(WORKGROUP_SIZE - 1u - lane + 117u), u32(lane + 127u)),
            ctx,
        );
    return vec4(
            all(first.min == vec3u(u32(0u), u32(10u), u32(20u))),
            all(
                first.max == vec3u(
                    u32(WORKGROUP_SIZE - 1u + 100u),
                    u32(WORKGROUP_SIZE - 1u + 110u),
                    u32(WORKGROUP_SIZE - 1u + 120u),
                ),
            ),
            all(second.min == vec3u(u32(7u), u32(17u), u32(27u))),
            all(
                second.max == vec3u(
                    u32(WORKGROUP_SIZE - 1u + 107u),
                    u32(WORKGROUP_SIZE - 1u + 117u),
                    u32(WORKGROUP_SIZE - 1u + 127u),
                ),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_two_passes_at_default_scratch_vec3u(ctx: WorkgroupContext) -> vec4<bool> {
    // The default `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE` words cannot hold the
    // single pass, so the call makes two passes. It must return the same
    // result and record no shortfall.
    let lane = ctx.index;
    let first = reduce_min_max_vec3u(
            vec3u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u), u32(lane + 20u)),
            vec3u(u32(lane + 100u), u32(WORKGROUP_SIZE - 1u - lane + 110u), u32(lane + 120u)),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec3u(
            vec3u(u32(lane + 7u), u32(WORKGROUP_SIZE - 1u - lane + 17u), u32(lane + 27u)),
            vec3u(u32(lane + 107u), u32(WORKGROUP_SIZE - 1u - lane + 117u), u32(lane + 127u)),
            ctx,
        );
    return vec4(
            all(first.min == vec3u(u32(0u), u32(10u), u32(20u))) & all(
                first.max == vec3u(
                    u32(WORKGROUP_SIZE - 1u + 100u),
                    u32(WORKGROUP_SIZE - 1u + 110u),
                    u32(WORKGROUP_SIZE - 1u + 120u),
                ),
            ),
            all(second.min == vec3u(u32(7u), u32(17u), u32(27u))),
            all(
                second.max == vec3u(
                    u32(WORKGROUP_SIZE - 1u + 107u),
                    u32(WORKGROUP_SIZE - 1u + 117u),
                    u32(WORKGROUP_SIZE - 1u + 127u),
                ),
            ),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_identity_lanes_vec3u(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass the minimum's identity as
    // `low` and the maximum's as `high`, which must not win any component.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let low = select(
            vec3u(4294967295u),
            vec3u(u32(lane + 0u), u32(live - 1u - lane + 10u), u32(lane + 20u)),
            contributes,
        );
    let high = select(
            vec3u(0u),
            vec3u(u32(lane + 100u), u32(live - 1u - lane + 110u), u32(lane + 120u)),
            contributes,
        );
    let partial = reduce_min_max_vec3u(low, high, ctx);
    // When every lane passes the identities, they are the result.
    let empty = reduce_min_max_vec3u(vec3u(4294967295u), vec3u(0u), ctx);
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return vec4(
            all(partial.min == vec3u(u32(0u), u32(10u), u32(20u))) | none,
            all(
                partial.max
                == vec3u(u32(live - 1u + 100u), u32(live - 1u + 110u), u32(live - 1u + 120u)),
            ) | none,
            all(empty.min == vec3u(4294967295u)),
            all(empty.max == vec3u(0u)),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_single_contributor_vec3u(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    // A lane with one value passes it as both `low` and `high`.
    let value = vec3u(u32(lane + 3u), u32(WORKGROUP_SIZE - 1u - lane + 13u), u32(lane + 23u));
    let once = reduce_min_max_vec3u(
            select(vec3u(4294967295u), value, lane == last),
            select(vec3u(0u), value, lane == last),
            ctx,
        );
    let expected = vec3u(u32(last + 3u), u32(WORKGROUP_SIZE - 1u - last + 13u), u32(last + 23u));
    // The type's own extremes, as `low` and `high`, beat every identity.
    let extremes = reduce_min_max_vec3u(
            select(vec3u(4294967295u), vec3u(0u), lane == last),
            select(vec3u(0u), vec3u(4294967295u), lane == last),
            ctx,
        );
    return vec4(
            all(once.min == expected),
            all(once.max == expected),
            all(extremes.min == vec3u(0u)),
            all(extremes.max == vec3u(4294967295u)),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_keeps_parent_scratch_vec3u(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let bounds = reduce_min_max_vec3u(
            vec3u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u), u32(lane + 20u)),
            vec3u(u32(lane + 100u), u32(WORKGROUP_SIZE - 1u - lane + 110u), u32(lane + 120u)),
            ctx,
        );
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            all(bounds.min == vec3u(u32(0u), u32(10u), u32(20u))),
            all(
                bounds.max == vec3u(
                    u32(WORKGROUP_SIZE - 1u + 100u),
                    u32(WORKGROUP_SIZE - 1u + 110u),
                    u32(WORKGROUP_SIZE - 1u + 120u),
                ),
            ),
            kept & allocation_ok(parent),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_exhaustion_under_a_parent_vec3u(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs for two passes. The call must
    // fail without changing any scratch word, in the parent or beyond it,

    // and record only that one missing word: the single pass it could not
    // attempt records nothing.

    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 4u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_min_max_vec3u(
        vec3u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u), u32(lane + 20u)),
        vec3u(u32(lane + 100u), u32(WORKGROUP_SIZE - 1u - lane + 110u), u32(lane + 120u)),
        ctx,
    );
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_min_max_vec3u(
            vec3u(u32(lane + 0u), u32(WORKGROUP_SIZE - 1u - lane + 10u), u32(lane + 20u)),
            vec3u(u32(lane + 100u), u32(WORKGROUP_SIZE - 1u - lane + 110u), u32(lane + 120u)),
            ctx,
        );
    return vec4(
            kept,
            missing == 1u,
            all(after.min == vec3u(u32(0u), u32(10u), u32(20u))),
            all(
                after.max == vec3u(
                    u32(WORKGROUP_SIZE - 1u + 100u),
                    u32(WORKGROUP_SIZE - 1u + 110u),
                    u32(WORKGROUP_SIZE - 1u + 120u),
                ),
            ),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_opposite_ends_and_reuse_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_min_max_vec4f(
            vec4f(
                f32(lane + 0u),
                f32(WORKGROUP_SIZE - 1u - lane + 10u),
                f32(lane + 20u),
                -f32(WORKGROUP_SIZE - 1u - lane + 130u),
            ),
            vec4f(
                f32(lane + 100u),
                f32(WORKGROUP_SIZE - 1u - lane + 110u),
                f32(lane + 120u),
                -f32(WORKGROUP_SIZE - 1u - lane + 30u),
            ),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec4f(
            vec4f(
                f32(lane + 7u),
                f32(WORKGROUP_SIZE - 1u - lane + 17u),
                f32(lane + 27u),
                -f32(WORKGROUP_SIZE - 1u - lane + 137u),
            ),
            vec4f(
                f32(lane + 107u),
                f32(WORKGROUP_SIZE - 1u - lane + 117u),
                f32(lane + 127u),
                -f32(WORKGROUP_SIZE - 1u - lane + 37u),
            ),
            ctx,
        );
    return vec4(
            all(first.min == vec4f(f32(0u), f32(10u), f32(20u), -f32(WORKGROUP_SIZE - 1u + 130u))),
            all(
                first.max == vec4f(
                    f32(WORKGROUP_SIZE - 1u + 100u),
                    f32(WORKGROUP_SIZE - 1u + 110u),
                    f32(WORKGROUP_SIZE - 1u + 120u),
                    -f32(30u),
                ),
            ),
            all(second.min == vec4f(f32(7u), f32(17u), f32(27u), -f32(WORKGROUP_SIZE - 1u + 137u))),
            all(
                second.max == vec4f(
                    f32(WORKGROUP_SIZE - 1u + 107u),
                    f32(WORKGROUP_SIZE - 1u + 117u),
                    f32(WORKGROUP_SIZE - 1u + 127u),
                    -f32(37u),
                ),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_two_passes_at_default_scratch_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    // The default `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE` words cannot hold the
    // single pass, so the call makes two passes. It must return the same
    // result and record no shortfall.
    let lane = ctx.index;
    let first = reduce_min_max_vec4f(
            vec4f(
                f32(lane + 0u),
                f32(WORKGROUP_SIZE - 1u - lane + 10u),
                f32(lane + 20u),
                -f32(WORKGROUP_SIZE - 1u - lane + 130u),
            ),
            vec4f(
                f32(lane + 100u),
                f32(WORKGROUP_SIZE - 1u - lane + 110u),
                f32(lane + 120u),
                -f32(WORKGROUP_SIZE - 1u - lane + 30u),
            ),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec4f(
            vec4f(
                f32(lane + 7u),
                f32(WORKGROUP_SIZE - 1u - lane + 17u),
                f32(lane + 27u),
                -f32(WORKGROUP_SIZE - 1u - lane + 137u),
            ),
            vec4f(
                f32(lane + 107u),
                f32(WORKGROUP_SIZE - 1u - lane + 117u),
                f32(lane + 127u),
                -f32(WORKGROUP_SIZE - 1u - lane + 37u),
            ),
            ctx,
        );
    return vec4(
            all(first.min == vec4f(f32(0u), f32(10u), f32(20u), -f32(WORKGROUP_SIZE - 1u + 130u)))
            & all(
                first.max == vec4f(
                    f32(WORKGROUP_SIZE - 1u + 100u),
                    f32(WORKGROUP_SIZE - 1u + 110u),
                    f32(WORKGROUP_SIZE - 1u + 120u),
                    -f32(30u),
                ),
            ),
            all(second.min == vec4f(f32(7u), f32(17u), f32(27u), -f32(WORKGROUP_SIZE - 1u + 137u))),
            all(
                second.max == vec4f(
                    f32(WORKGROUP_SIZE - 1u + 107u),
                    f32(WORKGROUP_SIZE - 1u + 117u),
                    f32(WORKGROUP_SIZE - 1u + 127u),
                    -f32(37u),
                ),
            ),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_identity_lanes_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass the minimum's identity as
    // `low` and the maximum's as `high`, which must not win any component.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let low = select(
            vec4f(bitcast<f32>(0x7f7fffffu)),
            vec4f(
                f32(lane + 0u),
                f32(live - 1u - lane + 10u),
                f32(lane + 20u),
                -f32(live - 1u - lane + 130u),
            ),
            contributes,
        );
    let high = select(
            vec4f(-bitcast<f32>(0x7f7fffffu)),
            vec4f(
                f32(lane + 100u),
                f32(live - 1u - lane + 110u),
                f32(lane + 120u),
                -f32(live - 1u - lane + 30u),
            ),
            contributes,
        );
    let partial = reduce_min_max_vec4f(low, high, ctx);
    // When every lane passes the identities, they are the result.
    let empty = reduce_min_max_vec4f(
            vec4f(bitcast<f32>(0x7f7fffffu)),
            vec4f(-bitcast<f32>(0x7f7fffffu)),
            ctx,
        );
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return vec4(
            all(partial.min == vec4f(f32(0u), f32(10u), f32(20u), -f32(live - 1u + 130u))) | none,
            all(
                partial.max == vec4f(
                    f32(live - 1u + 100u),
                    f32(live - 1u + 110u),
                    f32(live - 1u + 120u),
                    -f32(30u),
                ),
            ) | none,
            all(empty.min == vec4f(bitcast<f32>(0x7f7fffffu))),
            all(empty.max == vec4f(-bitcast<f32>(0x7f7fffffu))),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_single_contributor_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    // A lane with one value passes it as both `low` and `high`.
    let value = vec4f(
            f32(lane + 3u),
            f32(WORKGROUP_SIZE - 1u - lane + 13u),
            f32(lane + 23u),
            -f32(WORKGROUP_SIZE - 1u - lane + 133u),
        );
    let once = reduce_min_max_vec4f(
            select(vec4f(bitcast<f32>(0x7f7fffffu)), value, lane == last),
            select(vec4f(-bitcast<f32>(0x7f7fffffu)), value, lane == last),
            ctx,
        );
    let expected = vec4f(
            f32(last + 3u),
            f32(WORKGROUP_SIZE - 1u - last + 13u),
            f32(last + 23u),
            -f32(WORKGROUP_SIZE - 1u - last + 133u),
        );
    // The type's own extremes, as `low` and `high`, beat every identity.
    let extremes = reduce_min_max_vec4f(
            select(
                vec4f(bitcast<f32>(0x7f7fffffu)),
                vec4f(-bitcast<f32>(0x7f7fffffu)),
                lane == last,
            ),
            select(
                vec4f(-bitcast<f32>(0x7f7fffffu)),
                vec4f(bitcast<f32>(0x7f7fffffu)),
                lane == last,
            ),
            ctx,
        );
    return vec4(
            all(once.min == expected),
            all(once.max == expected),
            all(extremes.min == vec4f(-bitcast<f32>(0x7f7fffffu))),
            all(extremes.max == vec4f(bitcast<f32>(0x7f7fffffu))),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_keeps_parent_scratch_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let bounds = reduce_min_max_vec4f(
            vec4f(
                f32(lane + 0u),
                f32(WORKGROUP_SIZE - 1u - lane + 10u),
                f32(lane + 20u),
                -f32(WORKGROUP_SIZE - 1u - lane + 130u),
            ),
            vec4f(
                f32(lane + 100u),
                f32(WORKGROUP_SIZE - 1u - lane + 110u),
                f32(lane + 120u),
                -f32(WORKGROUP_SIZE - 1u - lane + 30u),
            ),
            ctx,
        );
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            all(bounds.min == vec4f(f32(0u), f32(10u), f32(20u), -f32(WORKGROUP_SIZE - 1u + 130u))),
            all(
                bounds.max == vec4f(
                    f32(WORKGROUP_SIZE - 1u + 100u),
                    f32(WORKGROUP_SIZE - 1u + 110u),
                    f32(WORKGROUP_SIZE - 1u + 120u),
                    -f32(30u),
                ),
            ),
            kept & allocation_ok(parent),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_exhaustion_under_a_parent_vec4f(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs for two passes. The call must
    // fail without changing any scratch word, in the parent or beyond it,

    // and record only that one missing word: the single pass it could not
    // attempt records nothing.

    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 4u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_min_max_vec4f(
        vec4f(
            f32(lane + 0u),
            f32(WORKGROUP_SIZE - 1u - lane + 10u),
            f32(lane + 20u),
            -f32(WORKGROUP_SIZE - 1u - lane + 130u),
        ),
        vec4f(
            f32(lane + 100u),
            f32(WORKGROUP_SIZE - 1u - lane + 110u),
            f32(lane + 120u),
            -f32(WORKGROUP_SIZE - 1u - lane + 30u),
        ),
        ctx,
    );
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_min_max_vec4f(
            vec4f(
                f32(lane + 0u),
                f32(WORKGROUP_SIZE - 1u - lane + 10u),
                f32(lane + 20u),
                -f32(WORKGROUP_SIZE - 1u - lane + 130u),
            ),
            vec4f(
                f32(lane + 100u),
                f32(WORKGROUP_SIZE - 1u - lane + 110u),
                f32(lane + 120u),
                -f32(WORKGROUP_SIZE - 1u - lane + 30u),
            ),
            ctx,
        );
    return vec4(
            kept,
            missing == 1u,
            all(after.min == vec4f(f32(0u), f32(10u), f32(20u), -f32(WORKGROUP_SIZE - 1u + 130u))),
            all(
                after.max == vec4f(
                    f32(WORKGROUP_SIZE - 1u + 100u),
                    f32(WORKGROUP_SIZE - 1u + 110u),
                    f32(WORKGROUP_SIZE - 1u + 120u),
                    -f32(30u),
                ),
            ),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_opposite_ends_and_reuse_vec4i(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_min_max_vec4i(
            vec4i(
                i32(lane + 0u),
                i32(WORKGROUP_SIZE - 1u - lane + 10u),
                i32(lane + 20u),
                -i32(WORKGROUP_SIZE - 1u - lane + 130u),
            ),
            vec4i(
                i32(lane + 100u),
                i32(WORKGROUP_SIZE - 1u - lane + 110u),
                i32(lane + 120u),
                -i32(WORKGROUP_SIZE - 1u - lane + 30u),
            ),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec4i(
            vec4i(
                i32(lane + 7u),
                i32(WORKGROUP_SIZE - 1u - lane + 17u),
                i32(lane + 27u),
                -i32(WORKGROUP_SIZE - 1u - lane + 137u),
            ),
            vec4i(
                i32(lane + 107u),
                i32(WORKGROUP_SIZE - 1u - lane + 117u),
                i32(lane + 127u),
                -i32(WORKGROUP_SIZE - 1u - lane + 37u),
            ),
            ctx,
        );
    return vec4(
            all(first.min == vec4i(i32(0u), i32(10u), i32(20u), -i32(WORKGROUP_SIZE - 1u + 130u))),
            all(
                first.max == vec4i(
                    i32(WORKGROUP_SIZE - 1u + 100u),
                    i32(WORKGROUP_SIZE - 1u + 110u),
                    i32(WORKGROUP_SIZE - 1u + 120u),
                    -i32(30u),
                ),
            ),
            all(second.min == vec4i(i32(7u), i32(17u), i32(27u), -i32(WORKGROUP_SIZE - 1u + 137u))),
            all(
                second.max == vec4i(
                    i32(WORKGROUP_SIZE - 1u + 107u),
                    i32(WORKGROUP_SIZE - 1u + 117u),
                    i32(WORKGROUP_SIZE - 1u + 127u),
                    -i32(37u),
                ),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_two_passes_at_default_scratch_vec4i(ctx: WorkgroupContext) -> vec4<bool> {
    // The default `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE` words cannot hold the
    // single pass, so the call makes two passes. It must return the same
    // result and record no shortfall.
    let lane = ctx.index;
    let first = reduce_min_max_vec4i(
            vec4i(
                i32(lane + 0u),
                i32(WORKGROUP_SIZE - 1u - lane + 10u),
                i32(lane + 20u),
                -i32(WORKGROUP_SIZE - 1u - lane + 130u),
            ),
            vec4i(
                i32(lane + 100u),
                i32(WORKGROUP_SIZE - 1u - lane + 110u),
                i32(lane + 120u),
                -i32(WORKGROUP_SIZE - 1u - lane + 30u),
            ),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec4i(
            vec4i(
                i32(lane + 7u),
                i32(WORKGROUP_SIZE - 1u - lane + 17u),
                i32(lane + 27u),
                -i32(WORKGROUP_SIZE - 1u - lane + 137u),
            ),
            vec4i(
                i32(lane + 107u),
                i32(WORKGROUP_SIZE - 1u - lane + 117u),
                i32(lane + 127u),
                -i32(WORKGROUP_SIZE - 1u - lane + 37u),
            ),
            ctx,
        );
    return vec4(
            all(first.min == vec4i(i32(0u), i32(10u), i32(20u), -i32(WORKGROUP_SIZE - 1u + 130u)))
            & all(
                first.max == vec4i(
                    i32(WORKGROUP_SIZE - 1u + 100u),
                    i32(WORKGROUP_SIZE - 1u + 110u),
                    i32(WORKGROUP_SIZE - 1u + 120u),
                    -i32(30u),
                ),
            ),
            all(second.min == vec4i(i32(7u), i32(17u), i32(27u), -i32(WORKGROUP_SIZE - 1u + 137u))),
            all(
                second.max == vec4i(
                    i32(WORKGROUP_SIZE - 1u + 107u),
                    i32(WORKGROUP_SIZE - 1u + 117u),
                    i32(WORKGROUP_SIZE - 1u + 127u),
                    -i32(37u),
                ),
            ),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_identity_lanes_vec4i(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass the minimum's identity as
    // `low` and the maximum's as `high`, which must not win any component.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let low = select(
            vec4i(2147483647i),
            vec4i(
                i32(lane + 0u),
                i32(live - 1u - lane + 10u),
                i32(lane + 20u),
                -i32(live - 1u - lane + 130u),
            ),
            contributes,
        );
    let high = select(
            vec4i((-2147483647i - 1i)),
            vec4i(
                i32(lane + 100u),
                i32(live - 1u - lane + 110u),
                i32(lane + 120u),
                -i32(live - 1u - lane + 30u),
            ),
            contributes,
        );
    let partial = reduce_min_max_vec4i(low, high, ctx);
    // When every lane passes the identities, they are the result.
    let empty = reduce_min_max_vec4i(vec4i(2147483647i), vec4i((-2147483647i - 1i)), ctx);
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return vec4(
            all(partial.min == vec4i(i32(0u), i32(10u), i32(20u), -i32(live - 1u + 130u))) | none,
            all(
                partial.max == vec4i(
                    i32(live - 1u + 100u),
                    i32(live - 1u + 110u),
                    i32(live - 1u + 120u),
                    -i32(30u),
                ),
            ) | none,
            all(empty.min == vec4i(2147483647i)),
            all(empty.max == vec4i((-2147483647i - 1i))),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_single_contributor_vec4i(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    // A lane with one value passes it as both `low` and `high`.
    let value = vec4i(
            i32(lane + 3u),
            i32(WORKGROUP_SIZE - 1u - lane + 13u),
            i32(lane + 23u),
            -i32(WORKGROUP_SIZE - 1u - lane + 133u),
        );
    let once = reduce_min_max_vec4i(
            select(vec4i(2147483647i), value, lane == last),
            select(vec4i((-2147483647i - 1i)), value, lane == last),
            ctx,
        );
    let expected = vec4i(
            i32(last + 3u),
            i32(WORKGROUP_SIZE - 1u - last + 13u),
            i32(last + 23u),
            -i32(WORKGROUP_SIZE - 1u - last + 133u),
        );
    // The type's own extremes, as `low` and `high`, beat every identity.
    let extremes = reduce_min_max_vec4i(
            select(vec4i(2147483647i), vec4i((-2147483647i - 1i)), lane == last),
            select(vec4i((-2147483647i - 1i)), vec4i(2147483647i), lane == last),
            ctx,
        );
    return vec4(
            all(once.min == expected),
            all(once.max == expected),
            all(extremes.min == vec4i((-2147483647i - 1i))),
            all(extremes.max == vec4i(2147483647i)),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_keeps_parent_scratch_vec4i(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let bounds = reduce_min_max_vec4i(
            vec4i(
                i32(lane + 0u),
                i32(WORKGROUP_SIZE - 1u - lane + 10u),
                i32(lane + 20u),
                -i32(WORKGROUP_SIZE - 1u - lane + 130u),
            ),
            vec4i(
                i32(lane + 100u),
                i32(WORKGROUP_SIZE - 1u - lane + 110u),
                i32(lane + 120u),
                -i32(WORKGROUP_SIZE - 1u - lane + 30u),
            ),
            ctx,
        );
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            all(bounds.min == vec4i(i32(0u), i32(10u), i32(20u), -i32(WORKGROUP_SIZE - 1u + 130u))),
            all(
                bounds.max == vec4i(
                    i32(WORKGROUP_SIZE - 1u + 100u),
                    i32(WORKGROUP_SIZE - 1u + 110u),
                    i32(WORKGROUP_SIZE - 1u + 120u),
                    -i32(30u),
                ),
            ),
            kept & allocation_ok(parent),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_exhaustion_under_a_parent_vec4i(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs for two passes. The call must
    // fail without changing any scratch word, in the parent or beyond it,

    // and record only that one missing word: the single pass it could not
    // attempt records nothing.

    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 4u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_min_max_vec4i(
        vec4i(
            i32(lane + 0u),
            i32(WORKGROUP_SIZE - 1u - lane + 10u),
            i32(lane + 20u),
            -i32(WORKGROUP_SIZE - 1u - lane + 130u),
        ),
        vec4i(
            i32(lane + 100u),
            i32(WORKGROUP_SIZE - 1u - lane + 110u),
            i32(lane + 120u),
            -i32(WORKGROUP_SIZE - 1u - lane + 30u),
        ),
        ctx,
    );
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_min_max_vec4i(
            vec4i(
                i32(lane + 0u),
                i32(WORKGROUP_SIZE - 1u - lane + 10u),
                i32(lane + 20u),
                -i32(WORKGROUP_SIZE - 1u - lane + 130u),
            ),
            vec4i(
                i32(lane + 100u),
                i32(WORKGROUP_SIZE - 1u - lane + 110u),
                i32(lane + 120u),
                -i32(WORKGROUP_SIZE - 1u - lane + 30u),
            ),
            ctx,
        );
    return vec4(
            kept,
            missing == 1u,
            all(after.min == vec4i(i32(0u), i32(10u), i32(20u), -i32(WORKGROUP_SIZE - 1u + 130u))),
            all(
                after.max == vec4i(
                    i32(WORKGROUP_SIZE - 1u + 100u),
                    i32(WORKGROUP_SIZE - 1u + 110u),
                    i32(WORKGROUP_SIZE - 1u + 120u),
                    -i32(30u),
                ),
            ),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_opposite_ends_and_reuse_vec4u(ctx: WorkgroupContext) -> vec4<bool> {
    let lane = ctx.index;
    let first = reduce_min_max_vec4u(
            vec4u(
                u32(lane + 0u),
                u32(WORKGROUP_SIZE - 1u - lane + 10u),
                u32(lane + 20u),
                u32(WORKGROUP_SIZE - 1u - lane + 30u),
            ),
            vec4u(
                u32(lane + 100u),
                u32(WORKGROUP_SIZE - 1u - lane + 110u),
                u32(lane + 120u),
                u32(WORKGROUP_SIZE - 1u - lane + 130u),
            ),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec4u(
            vec4u(
                u32(lane + 7u),
                u32(WORKGROUP_SIZE - 1u - lane + 17u),
                u32(lane + 27u),
                u32(WORKGROUP_SIZE - 1u - lane + 37u),
            ),
            vec4u(
                u32(lane + 107u),
                u32(WORKGROUP_SIZE - 1u - lane + 117u),
                u32(lane + 127u),
                u32(WORKGROUP_SIZE - 1u - lane + 137u),
            ),
            ctx,
        );
    return vec4(
            all(first.min == vec4u(u32(0u), u32(10u), u32(20u), u32(30u))),
            all(
                first.max == vec4u(
                    u32(WORKGROUP_SIZE - 1u + 100u),
                    u32(WORKGROUP_SIZE - 1u + 110u),
                    u32(WORKGROUP_SIZE - 1u + 120u),
                    u32(WORKGROUP_SIZE - 1u + 130u),
                ),
            ),
            all(second.min == vec4u(u32(7u), u32(17u), u32(27u), u32(37u))),
            all(
                second.max == vec4u(
                    u32(WORKGROUP_SIZE - 1u + 107u),
                    u32(WORKGROUP_SIZE - 1u + 117u),
                    u32(WORKGROUP_SIZE - 1u + 127u),
                    u32(WORKGROUP_SIZE - 1u + 137u),
                ),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_two_passes_at_default_scratch_vec4u(ctx: WorkgroupContext) -> vec4<bool> {
    // The default `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE` words cannot hold the
    // single pass, so the call makes two passes. It must return the same
    // result and record no shortfall.
    let lane = ctx.index;
    let first = reduce_min_max_vec4u(
            vec4u(
                u32(lane + 0u),
                u32(WORKGROUP_SIZE - 1u - lane + 10u),
                u32(lane + 20u),
                u32(WORKGROUP_SIZE - 1u - lane + 30u),
            ),
            vec4u(
                u32(lane + 100u),
                u32(WORKGROUP_SIZE - 1u - lane + 110u),
                u32(lane + 120u),
                u32(WORKGROUP_SIZE - 1u - lane + 130u),
            ),
            ctx,
        );
    // The second call's inputs are 7 higher, so a stale result from the first fails.
    let second = reduce_min_max_vec4u(
            vec4u(
                u32(lane + 7u),
                u32(WORKGROUP_SIZE - 1u - lane + 17u),
                u32(lane + 27u),
                u32(WORKGROUP_SIZE - 1u - lane + 37u),
            ),
            vec4u(
                u32(lane + 107u),
                u32(WORKGROUP_SIZE - 1u - lane + 117u),
                u32(lane + 127u),
                u32(WORKGROUP_SIZE - 1u - lane + 137u),
            ),
            ctx,
        );
    return vec4(
            all(first.min == vec4u(u32(0u), u32(10u), u32(20u), u32(30u))) & all(
                first.max == vec4u(
                    u32(WORKGROUP_SIZE - 1u + 100u),
                    u32(WORKGROUP_SIZE - 1u + 110u),
                    u32(WORKGROUP_SIZE - 1u + 120u),
                    u32(WORKGROUP_SIZE - 1u + 130u),
                ),
            ),
            all(second.min == vec4u(u32(7u), u32(17u), u32(27u), u32(37u))),
            all(
                second.max == vec4u(
                    u32(WORKGROUP_SIZE - 1u + 107u),
                    u32(WORKGROUP_SIZE - 1u + 117u),
                    u32(WORKGROUP_SIZE - 1u + 127u),
                    u32(WORKGROUP_SIZE - 1u + 137u),
                ),
            ),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_identity_lanes_vec4u(ctx: WorkgroupContext) -> vec4<bool> {
    // The last three lanes have no data: they pass the minimum's identity as
    // `low` and the maximum's as `high`, which must not win any component.
    let lane = ctx.index;
    let live = WORKGROUP_SIZE - min(3u, WORKGROUP_SIZE);
    let contributes = lane < live;
    let low = select(
            vec4u(4294967295u),
            vec4u(
                u32(lane + 0u),
                u32(live - 1u - lane + 10u),
                u32(lane + 20u),
                u32(live - 1u - lane + 30u),
            ),
            contributes,
        );
    let high = select(
            vec4u(0u),
            vec4u(
                u32(lane + 100u),
                u32(live - 1u - lane + 110u),
                u32(lane + 120u),
                u32(live - 1u - lane + 130u),
            ),
            contributes,
        );
    let partial = reduce_min_max_vec4u(low, high, ctx);
    // When every lane passes the identities, they are the result.
    let empty = reduce_min_max_vec4u(vec4u(4294967295u), vec4u(0u), ctx);
    // With three or fewer lanes, nobody contributes.
    let none = live == 0u;
    return vec4(
            all(partial.min == vec4u(u32(0u), u32(10u), u32(20u), u32(30u))) | none,
            all(
                partial.max == vec4u(
                    u32(live - 1u + 100u),
                    u32(live - 1u + 110u),
                    u32(live - 1u + 120u),
                    u32(live - 1u + 130u),
                ),
            ) | none,
            all(empty.min == vec4u(4294967295u)),
            all(empty.max == vec4u(0u)),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_single_contributor_vec4u(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane has data, so partial final subgroups cannot lose it.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    // A lane with one value passes it as both `low` and `high`.
    let value = vec4u(
            u32(lane + 3u),
            u32(WORKGROUP_SIZE - 1u - lane + 13u),
            u32(lane + 23u),
            u32(WORKGROUP_SIZE - 1u - lane + 33u),
        );
    let once = reduce_min_max_vec4u(
            select(vec4u(4294967295u), value, lane == last),
            select(vec4u(0u), value, lane == last),
            ctx,
        );
    let expected = vec4u(
            u32(last + 3u),
            u32(WORKGROUP_SIZE - 1u - last + 13u),
            u32(last + 23u),
            u32(WORKGROUP_SIZE - 1u - last + 33u),
        );
    // The type's own extremes, as `low` and `high`, beat every identity.
    let extremes = reduce_min_max_vec4u(
            select(vec4u(4294967295u), vec4u(0u), lane == last),
            select(vec4u(0u), vec4u(4294967295u), lane == last),
            ctx,
        );
    return vec4(
            all(once.min == expected),
            all(once.max == expected),
            all(extremes.min == vec4u(0u)),
            all(extremes.max == vec4u(4294967295u)),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_keeps_parent_scratch_vec4u(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent region stays live across the call, which must take its scratch
    // after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let bounds = reduce_min_max_vec4u(
            vec4u(
                u32(lane + 0u),
                u32(WORKGROUP_SIZE - 1u - lane + 10u),
                u32(lane + 20u),
                u32(WORKGROUP_SIZE - 1u - lane + 30u),
            ),
            vec4u(
                u32(lane + 100u),
                u32(WORKGROUP_SIZE - 1u - lane + 110u),
                u32(lane + 120u),
                u32(WORKGROUP_SIZE - 1u - lane + 130u),
            ),
            ctx,
        );
    let neighbour = (lane + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + neighbour] == 7u * neighbour + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec4(
            all(bounds.min == vec4u(u32(0u), u32(10u), u32(20u), u32(30u))),
            all(
                bounds.max == vec4u(
                    u32(WORKGROUP_SIZE - 1u + 100u),
                    u32(WORKGROUP_SIZE - 1u + 110u),
                    u32(WORKGROUP_SIZE - 1u + 120u),
                    u32(WORKGROUP_SIZE - 1u + 130u),
                ),
            ),
            kept & allocation_ok(parent),
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec4<bool>(true))
fn test_reduce_min_max_exhaustion_under_a_parent_vec4u(ctx: WorkgroupContext) -> vec4<bool> {
    // A live parent leaves one word fewer than the call needs for two passes. The call must
    // fail without changing any scratch word, in the parent or beyond it,

    // and record only that one missing word: the single pass it could not
    // attempt records nothing.

    let lane = ctx.index;
    let parent_words = SCRATCH_SIZE - 4u * WORKGROUP_SIZE + 1u;
    let parent = scratch_acquire(parent_words, ctx);
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        scratch[slot] = 7u * slot + 3u;
    }
    workgroupBarrier();
    reduce_min_max_vec4u(
        vec4u(
            u32(lane + 0u),
            u32(WORKGROUP_SIZE - 1u - lane + 10u),
            u32(lane + 20u),
            u32(WORKGROUP_SIZE - 1u - lane + 30u),
        ),
        vec4u(
            u32(lane + 100u),
            u32(WORKGROUP_SIZE - 1u - lane + 110u),
            u32(lane + 120u),
            u32(WORKGROUP_SIZE - 1u - lane + 130u),
        ),
        ctx,
    );
    // Check words written by other lanes.
    var kept = parent.first == 0u;
    for(var slot = lane; slot < SCRATCH_SIZE; slot += WORKGROUP_SIZE) {
        let other = (slot + 1u) % SCRATCH_SIZE;
        kept &= scratch[other] == 7u * other + 3u;
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    // With the parent released, the same call succeeds.
    let after = reduce_min_max_vec4u(
            vec4u(
                u32(lane + 0u),
                u32(WORKGROUP_SIZE - 1u - lane + 10u),
                u32(lane + 20u),
                u32(WORKGROUP_SIZE - 1u - lane + 30u),
            ),
            vec4u(
                u32(lane + 100u),
                u32(WORKGROUP_SIZE - 1u - lane + 110u),
                u32(lane + 120u),
                u32(WORKGROUP_SIZE - 1u - lane + 130u),
            ),
            ctx,
        );
    return vec4(
            kept,
            missing == 1u,
            all(after.min == vec4u(u32(0u), u32(10u), u32(20u), u32(30u))),
            all(
                after.max == vec4u(
                    u32(WORKGROUP_SIZE - 1u + 100u),
                    u32(WORKGROUP_SIZE - 1u + 110u),
                    u32(WORKGROUP_SIZE - 1u + 120u),
                    u32(WORKGROUP_SIZE - 1u + 130u),
                ),
            ),
        );
}

@expects(vec4<bool>(true))
@pipeline_override(SCRATCH_SIZE, 5120u)
fn test_reduce_min_max_result_controls_branch_around_collective(
    ctx: WorkgroupContext,
) -> vec4<bool> {
    // Lane indices have minimum `0` and maximum `WORKGROUP_SIZE - 1`. Every
    // lane must take the first branch of each pair and skip the second, for a
    // scalar result and for a vector result.
    let lane = ctx.index;
    let bounds = reduce_min_max_u32(lane, lane, ctx);
    var taken = 0u;
    if bounds.min == 0u {
        taken = reduce_sum_u32(2u, ctx);
    }
    var skipped = 7u;
    if bounds.max == WORKGROUP_SIZE {
        skipped = reduce_sum_u32(2u, ctx);
    }
    let wide = reduce_min_max_vec3u(vec3u(lane, 5u, lane), vec3u(lane, 9u, lane), ctx);
    var wide_taken = 0u;
    if wide.max.y == 9u {
        wide_taken = reduce_sum_u32(3u, ctx);
    }
    var wide_skipped = 7u;
    if wide.min.z == WORKGROUP_SIZE {
        wide_skipped = reduce_sum_u32(3u, ctx);
    }
    return vec4(
            taken == 2u * WORKGROUP_SIZE,
            skipped == 7u,
            wide_taken == 3u * WORKGROUP_SIZE,
            wide_skipped == 7u,
        );
}

@expects(vec2<bool>(true))
fn test_reduce_min_max_signed_zero_f32(ctx: WorkgroupContext) -> vec2<bool> {
    // Lanes alternate between the two zeros, with `low` and `high` opposite
    // in each lane. Either zero is a correct minimum and maximum.
    let odd = ctx.index % 2u == 1u;
    let bounds = reduce_min_max_f32(select(0.0, -0.0, odd), select(-0.0, 0.0, odd), ctx);
    return vec2(bounds.min == 0.0, bounds.max == 0.0);
}

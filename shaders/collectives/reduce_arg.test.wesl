// Generated from src/shaders/collectives/reduce_arg.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::collectives::reduce::{
    ValueIndex_u32,
    reduce_max_vec4u,
    reduce_sum_u32,
    reduce_sum_vec4u
};
import workgroup::scratch::{scratch, scratch_acquire, scratch_max_missing, scratch_release};
import nibe_gpu::hash::integer::lowbias32_u32;

import nibe_gpu::collectives::reduce::{reduce_argmax_f32, reduce_argmin_f32};

import nibe_gpu::collectives::reduce::{reduce_argmax_i32, reduce_argmin_i32};

import nibe_gpu::collectives::reduce::{reduce_argmax_u32, reduce_argmin_u32};

@expects(vec2<bool>(true))
fn test_argmin_interior_winner_f32(ctx: WorkgroupContext) -> vec2<bool> {
    // The min sits only at the middle lane; values move away from it on both sides.
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);

    let value = f32(5u + distance);

    let result = reduce_argmin_f32(value, ctx.index, ctx);
    return vec2(result.value == 5.0, result.index == pivot);
}

@expects(vec2<bool>(true))
fn test_argmin_tie_picks_lowest_index_f32(ctx: WorkgroupContext) -> vec2<bool> {
    // Every lane from the middle up holds the min; the lanes below do not.
    let first_tied = WORKGROUP_SIZE / 2u;
    let result = reduce_argmin_f32(select(9.0, 3.0, ctx.index >= first_tied), ctx.index, ctx);
    return vec2(result.value == 3.0, result.index == first_tied);
}

@expects(vec2<bool>(true))
fn test_argmin_all_equal_f32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmin_f32(7.0, ctx.index, ctx);
    return vec2(result.value == 7.0, result.index == 0u);
}

@expects(vec4<bool>(true))
fn test_argmin_extremes_and_padding_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane is active, holding the type's lowest value.
    let last = WORKGROUP_SIZE - 1u;
    let found = reduce_argmin_f32(
            select(bitcast<f32>(0x7f7fffffu), -bitcast<f32>(0x7f7fffffu), ctx.index == last),
            ctx.index,
            ctx,
        );
    // Every lane passes the identity with its own lane index.
    let empty = reduce_argmin_f32(bitcast<f32>(0x7f7fffffu), ctx.index, ctx);
    return vec4(
            found.value == -bitcast<f32>(0x7f7fffffu),
            found.index == last,
            empty.value == bitcast<f32>(0x7f7fffffu),
            empty.index == 0u,
        );
}

@expects(vec2<bool>(true))
fn test_argmin_negative_values_f32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmin_f32(-f32(ctx.index + 1u), ctx.index, ctx);

    return vec2(result.value == -f32(WORKGROUP_SIZE), result.index == WORKGROUP_SIZE - 1u);
}

@expects(true)
fn test_argmin_result_controls_collective_f32(ctx: WorkgroupContext) -> bool {
    // Branch on both fields around another collective; this compiles only if
    // the result is workgroup-uniform.
    let result = reduce_argmin_f32(f32(ctx.index), ctx.index, ctx);
    let expected_index = 0u;
    var count = 0u;
    if (result.index == expected_index) & (result.value == f32(expected_index)) {
        count = reduce_sum_u32(1u, ctx);
    }
    return count == WORKGROUP_SIZE;
}

@expects(vec2<bool>(true))
fn test_argmin_carries_caller_index_f32(ctx: WorkgroupContext) -> vec2<bool> {
    // The min sits only at the middle lane, whose caller index is neither
    // its lane index nor the lowest caller index.
    let last = WORKGROUP_SIZE - 1u;
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);

    let value = f32(5u + distance);

    let result = reduce_argmin_f32(value, 1000u + 3u * (last - ctx.index), ctx);
    return vec2(result.value == 5.0, result.index == 1000u + 3u * (last - pivot));
}

@expects(vec4<bool>(true))
fn test_argmin_tie_picks_lowest_caller_index_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane from the middle up holds the min; the lanes below do not.
    let last = WORKGROUP_SIZE - 1u;
    let first_tied = WORKGROUP_SIZE / 2u;
    let value = select(9.0, 3.0, ctx.index >= first_tied);
    // Caller indices fall as lanes rise, so the last lane has the lowest one.
    let reversed = reduce_argmin_f32(value, 1000u + (last - ctx.index), ctx);
    // Caller indices grow away from a lane in the middle of the tied lanes.
    let middle = first_tied + (last - first_tied) / 2u;
    let from_middle = select(middle - ctx.index, ctx.index - middle, ctx.index >= middle);
    let centred = reduce_argmin_f32(value, 2000u + from_middle, ctx);
    return vec4(
            reversed.value == 3.0,
            reversed.index == 1000u,
            centred.value == 3.0,
            centred.index == 2000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmin_duplicate_indices_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Pairs of lanes share a caller index, and only odd lanes hold the min.
    // Lane `1` wins and shares index `1000` with lane `0`, which loses.
    let odd = ctx.index % 2u == 1u;
    let paired = reduce_argmin_f32(select(9.0, 3.0, odd), 1000u + ctx.index / 2u, ctx);
    let expected = select(9.0, 3.0, WORKGROUP_SIZE > 1u);
    // Every lane passes the same caller index with a different value.
    let same = reduce_argmin_f32(f32(5u + ctx.index), 42u, ctx);
    return vec4(
            paired.value == expected,
            paired.index == 1000u,
            same.value == 5.0,
            same.index == 42u,
        );
}

@expects(vec4<bool>(true))
fn test_argmin_no_data_index_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    let first_data = WORKGROUP_SIZE / 2u;
    let has_data = ctx.index >= first_data;
    // Lanes from the middle up have data equal to the identity; the lanes
    // below have none and pass the no-data index.
    let tied_identity = reduce_argmin_f32(
            bitcast<f32>(0x7f7fffffu),
            select(0xffffffffu, 1000u + ctx.index, has_data),
            ctx,
        );
    // No lane has data.
    let empty = reduce_argmin_f32(bitcast<f32>(0x7f7fffffu), 0xffffffffu, ctx);
    // Every lane passes the identity with its own caller index.
    let all_identity = reduce_argmin_f32(bitcast<f32>(0x7f7fffffu), 500u + (last - ctx.index), ctx);
    return vec4(
            (tied_identity.value == bitcast<f32>(0x7f7fffffu))
            & (tied_identity.index == 1000u + first_data),
            (empty.value == bitcast<f32>(0x7f7fffffu)) & (empty.index == 0xffffffffu),
            (all_identity.value == bitcast<f32>(0x7f7fffffu)) & (all_identity.index == 500u),
            // Only lanes from the middle up have data, holding the type's
            // lowest value.
            reduce_argmin_f32(
                select(bitcast<f32>(0x7f7fffffu), -bitcast<f32>(0x7f7fffffu), has_data),
                select(0xffffffffu, 1000u + last - ctx.index, has_data),
                ctx,
            ).index == 1000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmin_largest_indices_win_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    // Only the last lane holds the min, with index `0xffffffffu`; the
    // losing lanes pass their small lane indices.
    let alone = reduce_argmin_f32(
            select(9.0, 3.0, ctx.index == last),
            select(ctx.index, 0xffffffffu, ctx.index == last),
            ctx,
        );
    // Every lane from the middle up holds the min. The last lane passes
    // `0xfffffffeu` and the other tied lanes `0xffffffffu`.
    let first_tied = WORKGROUP_SIZE / 2u;
    let tied_index = select(0xffffffffu, 0xfffffffeu, ctx.index == last);
    let near = reduce_argmin_f32(
            select(9.0, 3.0, ctx.index >= first_tied),
            select(ctx.index, tied_index, ctx.index >= first_tied),
            ctx,
        );
    return vec4(
            alone.value == 3.0,
            alone.index == 0xffffffffu,
            near.value == 3.0,
            near.index == 0xfffffffeu,
        );
}

@expects(vec2<bool>(true))
fn test_argmin_ties_meet_at_every_depth_f32(ctx: WorkgroupContext) -> vec2<bool> {
    // Without subgroups, a tree round over `remaining` elements pairs element
    // `0` with element `(remaining + 1) / 2`. For each round, only lanes `0`
    // and that partner hold the min, so the tie is settled in that round.
    // `swapped` gives the partner the lower index, `kept` gives it lane `0`.
    // With `subgroups` the tree runs over subgroups instead, so these ties
    // reach every round only where lanes fill subgroups in `ctx.index` order.
    var swapped = true;
    var kept = true;
    var remaining = WORKGROUP_SIZE;
    while remaining > 1u {
        let partner = (remaining + 1u) / 2u;
        let holds = (ctx.index == 0u) | (ctx.index == partner);
        let value = select(9.0, 3.0, holds);
        let low = select(0xffffffffu, 0xfffffffeu, ctx.index == partner);
        let high = select(0xffffffffu, 0xfffffffeu, ctx.index == 0u);
        let a = reduce_argmin_f32(value, select(ctx.index, low, holds), ctx);
        let b = reduce_argmin_f32(value, select(ctx.index, high, holds), ctx);
        swapped = swapped & (a.value == 3.0) & (a.index == 0xfffffffeu);
        kept = kept & (b.value == 3.0) & (b.index == 0xfffffffeu);
        remaining = partner;
    }
    return vec2(swapped, kept);
}

@expects(vec2<bool>(true))
fn test_argmin_interior_winner_i32(ctx: WorkgroupContext) -> vec2<bool> {
    // The min sits only at the middle lane; values move away from it on both sides.
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);

    let value = i32(5u + distance);

    let result = reduce_argmin_i32(value, ctx.index, ctx);
    return vec2(result.value == 5i, result.index == pivot);
}

@expects(vec2<bool>(true))
fn test_argmin_tie_picks_lowest_index_i32(ctx: WorkgroupContext) -> vec2<bool> {
    // Every lane from the middle up holds the min; the lanes below do not.
    let first_tied = WORKGROUP_SIZE / 2u;
    let result = reduce_argmin_i32(select(9i, 3i, ctx.index >= first_tied), ctx.index, ctx);
    return vec2(result.value == 3i, result.index == first_tied);
}

@expects(vec2<bool>(true))
fn test_argmin_all_equal_i32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmin_i32(7i, ctx.index, ctx);
    return vec2(result.value == 7i, result.index == 0u);
}

@expects(vec4<bool>(true))
fn test_argmin_extremes_and_padding_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane is active, holding the type's lowest value.
    let last = WORKGROUP_SIZE - 1u;
    let found = reduce_argmin_i32(
            select(2147483647i, (-2147483647i - 1i), ctx.index == last),
            ctx.index,
            ctx,
        );
    // Every lane passes the identity with its own lane index.
    let empty = reduce_argmin_i32(2147483647i, ctx.index, ctx);
    return vec4(
            found.value == (-2147483647i - 1i),
            found.index == last,
            empty.value == 2147483647i,
            empty.index == 0u,
        );
}

@expects(vec2<bool>(true))
fn test_argmin_negative_values_i32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmin_i32(-i32(ctx.index + 1u), ctx.index, ctx);

    return vec2(result.value == -i32(WORKGROUP_SIZE), result.index == WORKGROUP_SIZE - 1u);
}

@expects(true)
fn test_argmin_result_controls_collective_i32(ctx: WorkgroupContext) -> bool {
    // Branch on both fields around another collective; this compiles only if
    // the result is workgroup-uniform.
    let result = reduce_argmin_i32(i32(ctx.index), ctx.index, ctx);
    let expected_index = 0u;
    var count = 0u;
    if (result.index == expected_index) & (result.value == i32(expected_index)) {
        count = reduce_sum_u32(1u, ctx);
    }
    return count == WORKGROUP_SIZE;
}

@expects(vec2<bool>(true))
fn test_argmin_carries_caller_index_i32(ctx: WorkgroupContext) -> vec2<bool> {
    // The min sits only at the middle lane, whose caller index is neither
    // its lane index nor the lowest caller index.
    let last = WORKGROUP_SIZE - 1u;
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);

    let value = i32(5u + distance);

    let result = reduce_argmin_i32(value, 1000u + 3u * (last - ctx.index), ctx);
    return vec2(result.value == 5i, result.index == 1000u + 3u * (last - pivot));
}

@expects(vec4<bool>(true))
fn test_argmin_tie_picks_lowest_caller_index_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane from the middle up holds the min; the lanes below do not.
    let last = WORKGROUP_SIZE - 1u;
    let first_tied = WORKGROUP_SIZE / 2u;
    let value = select(9i, 3i, ctx.index >= first_tied);
    // Caller indices fall as lanes rise, so the last lane has the lowest one.
    let reversed = reduce_argmin_i32(value, 1000u + (last - ctx.index), ctx);
    // Caller indices grow away from a lane in the middle of the tied lanes.
    let middle = first_tied + (last - first_tied) / 2u;
    let from_middle = select(middle - ctx.index, ctx.index - middle, ctx.index >= middle);
    let centred = reduce_argmin_i32(value, 2000u + from_middle, ctx);
    return vec4(
            reversed.value == 3i,
            reversed.index == 1000u,
            centred.value == 3i,
            centred.index == 2000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmin_duplicate_indices_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // Pairs of lanes share a caller index, and only odd lanes hold the min.
    // Lane `1` wins and shares index `1000` with lane `0`, which loses.
    let odd = ctx.index % 2u == 1u;
    let paired = reduce_argmin_i32(select(9i, 3i, odd), 1000u + ctx.index / 2u, ctx);
    let expected = select(9i, 3i, WORKGROUP_SIZE > 1u);
    // Every lane passes the same caller index with a different value.
    let same = reduce_argmin_i32(i32(5u + ctx.index), 42u, ctx);
    return vec4(
            paired.value == expected,
            paired.index == 1000u,
            same.value == 5i,
            same.index == 42u,
        );
}

@expects(vec4<bool>(true))
fn test_argmin_no_data_index_i32(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    let first_data = WORKGROUP_SIZE / 2u;
    let has_data = ctx.index >= first_data;
    // Lanes from the middle up have data equal to the identity; the lanes
    // below have none and pass the no-data index.
    let tied_identity = reduce_argmin_i32(
            2147483647i,
            select(0xffffffffu, 1000u + ctx.index, has_data),
            ctx,
        );
    // No lane has data.
    let empty = reduce_argmin_i32(2147483647i, 0xffffffffu, ctx);
    // Every lane passes the identity with its own caller index.
    let all_identity = reduce_argmin_i32(2147483647i, 500u + (last - ctx.index), ctx);
    return vec4(
            (tied_identity.value == 2147483647i) & (tied_identity.index == 1000u + first_data),
            (empty.value == 2147483647i) & (empty.index == 0xffffffffu),
            (all_identity.value == 2147483647i) & (all_identity.index == 500u),
            // Only lanes from the middle up have data, holding the type's
            // lowest value.
            reduce_argmin_i32(
                select(2147483647i, (-2147483647i - 1i), has_data),
                select(0xffffffffu, 1000u + last - ctx.index, has_data),
                ctx,
            ).index == 1000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmin_largest_indices_win_i32(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    // Only the last lane holds the min, with index `0xffffffffu`; the
    // losing lanes pass their small lane indices.
    let alone = reduce_argmin_i32(
            select(9i, 3i, ctx.index == last),
            select(ctx.index, 0xffffffffu, ctx.index == last),
            ctx,
        );
    // Every lane from the middle up holds the min. The last lane passes
    // `0xfffffffeu` and the other tied lanes `0xffffffffu`.
    let first_tied = WORKGROUP_SIZE / 2u;
    let tied_index = select(0xffffffffu, 0xfffffffeu, ctx.index == last);
    let near = reduce_argmin_i32(
            select(9i, 3i, ctx.index >= first_tied),
            select(ctx.index, tied_index, ctx.index >= first_tied),
            ctx,
        );
    return vec4(
            alone.value == 3i,
            alone.index == 0xffffffffu,
            near.value == 3i,
            near.index == 0xfffffffeu,
        );
}

@expects(vec2<bool>(true))
fn test_argmin_ties_meet_at_every_depth_i32(ctx: WorkgroupContext) -> vec2<bool> {
    // Without subgroups, a tree round over `remaining` elements pairs element
    // `0` with element `(remaining + 1) / 2`. For each round, only lanes `0`
    // and that partner hold the min, so the tie is settled in that round.
    // `swapped` gives the partner the lower index, `kept` gives it lane `0`.
    // With `subgroups` the tree runs over subgroups instead, so these ties
    // reach every round only where lanes fill subgroups in `ctx.index` order.
    var swapped = true;
    var kept = true;
    var remaining = WORKGROUP_SIZE;
    while remaining > 1u {
        let partner = (remaining + 1u) / 2u;
        let holds = (ctx.index == 0u) | (ctx.index == partner);
        let value = select(9i, 3i, holds);
        let low = select(0xffffffffu, 0xfffffffeu, ctx.index == partner);
        let high = select(0xffffffffu, 0xfffffffeu, ctx.index == 0u);
        let a = reduce_argmin_i32(value, select(ctx.index, low, holds), ctx);
        let b = reduce_argmin_i32(value, select(ctx.index, high, holds), ctx);
        swapped = swapped & (a.value == 3i) & (a.index == 0xfffffffeu);
        kept = kept & (b.value == 3i) & (b.index == 0xfffffffeu);
        remaining = partner;
    }
    return vec2(swapped, kept);
}

@expects(vec2<bool>(true))
fn test_argmin_interior_winner_u32(ctx: WorkgroupContext) -> vec2<bool> {
    // The min sits only at the middle lane; values move away from it on both sides.
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);

    let value = u32(5u + distance);

    let result = reduce_argmin_u32(value, ctx.index, ctx);
    return vec2(result.value == 5u, result.index == pivot);
}

@expects(vec2<bool>(true))
fn test_argmin_tie_picks_lowest_index_u32(ctx: WorkgroupContext) -> vec2<bool> {
    // Every lane from the middle up holds the min; the lanes below do not.
    let first_tied = WORKGROUP_SIZE / 2u;
    let result = reduce_argmin_u32(select(9u, 3u, ctx.index >= first_tied), ctx.index, ctx);
    return vec2(result.value == 3u, result.index == first_tied);
}

@expects(vec2<bool>(true))
fn test_argmin_all_equal_u32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmin_u32(7u, ctx.index, ctx);
    return vec2(result.value == 7u, result.index == 0u);
}

@expects(vec4<bool>(true))
fn test_argmin_extremes_and_padding_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane is active, holding the type's lowest value.
    let last = WORKGROUP_SIZE - 1u;
    let found = reduce_argmin_u32(select(4294967295u, 0u, ctx.index == last), ctx.index, ctx);
    // Every lane passes the identity with its own lane index.
    let empty = reduce_argmin_u32(4294967295u, ctx.index, ctx);
    return vec4(
            found.value == 0u,
            found.index == last,
            empty.value == 4294967295u,
            empty.index == 0u,
        );
}

@expects(true)
fn test_argmin_result_controls_collective_u32(ctx: WorkgroupContext) -> bool {
    // Branch on both fields around another collective; this compiles only if
    // the result is workgroup-uniform.
    let result = reduce_argmin_u32(u32(ctx.index), ctx.index, ctx);
    let expected_index = 0u;
    var count = 0u;
    if (result.index == expected_index) & (result.value == u32(expected_index)) {
        count = reduce_sum_u32(1u, ctx);
    }
    return count == WORKGROUP_SIZE;
}

@expects(vec2<bool>(true))
fn test_argmin_carries_caller_index_u32(ctx: WorkgroupContext) -> vec2<bool> {
    // The min sits only at the middle lane, whose caller index is neither
    // its lane index nor the lowest caller index.
    let last = WORKGROUP_SIZE - 1u;
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);

    let value = u32(5u + distance);

    let result = reduce_argmin_u32(value, 1000u + 3u * (last - ctx.index), ctx);
    return vec2(result.value == 5u, result.index == 1000u + 3u * (last - pivot));
}

@expects(vec4<bool>(true))
fn test_argmin_tie_picks_lowest_caller_index_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane from the middle up holds the min; the lanes below do not.
    let last = WORKGROUP_SIZE - 1u;
    let first_tied = WORKGROUP_SIZE / 2u;
    let value = select(9u, 3u, ctx.index >= first_tied);
    // Caller indices fall as lanes rise, so the last lane has the lowest one.
    let reversed = reduce_argmin_u32(value, 1000u + (last - ctx.index), ctx);
    // Caller indices grow away from a lane in the middle of the tied lanes.
    let middle = first_tied + (last - first_tied) / 2u;
    let from_middle = select(middle - ctx.index, ctx.index - middle, ctx.index >= middle);
    let centred = reduce_argmin_u32(value, 2000u + from_middle, ctx);
    return vec4(
            reversed.value == 3u,
            reversed.index == 1000u,
            centred.value == 3u,
            centred.index == 2000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmin_duplicate_indices_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // Pairs of lanes share a caller index, and only odd lanes hold the min.
    // Lane `1` wins and shares index `1000` with lane `0`, which loses.
    let odd = ctx.index % 2u == 1u;
    let paired = reduce_argmin_u32(select(9u, 3u, odd), 1000u + ctx.index / 2u, ctx);
    let expected = select(9u, 3u, WORKGROUP_SIZE > 1u);
    // Every lane passes the same caller index with a different value.
    let same = reduce_argmin_u32(u32(5u + ctx.index), 42u, ctx);
    return vec4(
            paired.value == expected,
            paired.index == 1000u,
            same.value == 5u,
            same.index == 42u,
        );
}

@expects(vec4<bool>(true))
fn test_argmin_no_data_index_u32(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    let first_data = WORKGROUP_SIZE / 2u;
    let has_data = ctx.index >= first_data;
    // Lanes from the middle up have data equal to the identity; the lanes
    // below have none and pass the no-data index.
    let tied_identity = reduce_argmin_u32(
            4294967295u,
            select(0xffffffffu, 1000u + ctx.index, has_data),
            ctx,
        );
    // No lane has data.
    let empty = reduce_argmin_u32(4294967295u, 0xffffffffu, ctx);
    // Every lane passes the identity with its own caller index.
    let all_identity = reduce_argmin_u32(4294967295u, 500u + (last - ctx.index), ctx);
    return vec4(
            (tied_identity.value == 4294967295u) & (tied_identity.index == 1000u + first_data),
            (empty.value == 4294967295u) & (empty.index == 0xffffffffu),
            (all_identity.value == 4294967295u) & (all_identity.index == 500u),
            // Only lanes from the middle up have data, holding the type's
            // lowest value.
            reduce_argmin_u32(
                select(4294967295u, 0u, has_data),
                select(0xffffffffu, 1000u + last - ctx.index, has_data),
                ctx,
            ).index == 1000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmin_largest_indices_win_u32(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    // Only the last lane holds the min, with index `0xffffffffu`; the
    // losing lanes pass their small lane indices.
    let alone = reduce_argmin_u32(
            select(9u, 3u, ctx.index == last),
            select(ctx.index, 0xffffffffu, ctx.index == last),
            ctx,
        );
    // Every lane from the middle up holds the min. The last lane passes
    // `0xfffffffeu` and the other tied lanes `0xffffffffu`.
    let first_tied = WORKGROUP_SIZE / 2u;
    let tied_index = select(0xffffffffu, 0xfffffffeu, ctx.index == last);
    let near = reduce_argmin_u32(
            select(9u, 3u, ctx.index >= first_tied),
            select(ctx.index, tied_index, ctx.index >= first_tied),
            ctx,
        );
    return vec4(
            alone.value == 3u,
            alone.index == 0xffffffffu,
            near.value == 3u,
            near.index == 0xfffffffeu,
        );
}

@expects(vec2<bool>(true))
fn test_argmin_ties_meet_at_every_depth_u32(ctx: WorkgroupContext) -> vec2<bool> {
    // Without subgroups, a tree round over `remaining` elements pairs element
    // `0` with element `(remaining + 1) / 2`. For each round, only lanes `0`
    // and that partner hold the min, so the tie is settled in that round.
    // `swapped` gives the partner the lower index, `kept` gives it lane `0`.
    // With `subgroups` the tree runs over subgroups instead, so these ties
    // reach every round only where lanes fill subgroups in `ctx.index` order.
    var swapped = true;
    var kept = true;
    var remaining = WORKGROUP_SIZE;
    while remaining > 1u {
        let partner = (remaining + 1u) / 2u;
        let holds = (ctx.index == 0u) | (ctx.index == partner);
        let value = select(9u, 3u, holds);
        let low = select(0xffffffffu, 0xfffffffeu, ctx.index == partner);
        let high = select(0xffffffffu, 0xfffffffeu, ctx.index == 0u);
        let a = reduce_argmin_u32(value, select(ctx.index, low, holds), ctx);
        let b = reduce_argmin_u32(value, select(ctx.index, high, holds), ctx);
        swapped = swapped & (a.value == 3u) & (a.index == 0xfffffffeu);
        kept = kept & (b.value == 3u) & (b.index == 0xfffffffeu);
        remaining = partner;
    }
    return vec2(swapped, kept);
}

@expects(vec2<bool>(true))
fn test_argmax_interior_winner_f32(ctx: WorkgroupContext) -> vec2<bool> {
    // The max sits only at the middle lane; values move away from it on both sides.
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);

    let value = f32(1000u - distance);

    let result = reduce_argmax_f32(value, ctx.index, ctx);
    return vec2(result.value == 1000.0, result.index == pivot);
}

@expects(vec2<bool>(true))
fn test_argmax_tie_picks_lowest_index_f32(ctx: WorkgroupContext) -> vec2<bool> {
    // Every lane from the middle up holds the max; the lanes below do not.
    let first_tied = WORKGROUP_SIZE / 2u;
    let result = reduce_argmax_f32(select(3.0, 9.0, ctx.index >= first_tied), ctx.index, ctx);
    return vec2(result.value == 9.0, result.index == first_tied);
}

@expects(vec2<bool>(true))
fn test_argmax_all_equal_f32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmax_f32(7.0, ctx.index, ctx);
    return vec2(result.value == 7.0, result.index == 0u);
}

@expects(vec4<bool>(true))
fn test_argmax_extremes_and_padding_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane is active, holding the type's highest value.
    let last = WORKGROUP_SIZE - 1u;
    let found = reduce_argmax_f32(
            select(-bitcast<f32>(0x7f7fffffu), bitcast<f32>(0x7f7fffffu), ctx.index == last),
            ctx.index,
            ctx,
        );
    // Every lane passes the identity with its own lane index.
    let empty = reduce_argmax_f32(-bitcast<f32>(0x7f7fffffu), ctx.index, ctx);
    return vec4(
            found.value == bitcast<f32>(0x7f7fffffu),
            found.index == last,
            empty.value == -bitcast<f32>(0x7f7fffffu),
            empty.index == 0u,
        );
}

@expects(vec2<bool>(true))
fn test_argmax_negative_values_f32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmax_f32(-f32(ctx.index + 1u), ctx.index, ctx);

    return vec2(result.value == -1.0, result.index == 0u);
}

@expects(true)
fn test_argmax_result_controls_collective_f32(ctx: WorkgroupContext) -> bool {
    // Branch on both fields around another collective; this compiles only if
    // the result is workgroup-uniform.
    let result = reduce_argmax_f32(f32(ctx.index), ctx.index, ctx);
    let expected_index = WORKGROUP_SIZE - 1u;
    var count = 0u;
    if (result.index == expected_index) & (result.value == f32(expected_index)) {
        count = reduce_sum_u32(1u, ctx);
    }
    return count == WORKGROUP_SIZE;
}

@expects(vec2<bool>(true))
fn test_argmax_carries_caller_index_f32(ctx: WorkgroupContext) -> vec2<bool> {
    // The max sits only at the middle lane, whose caller index is neither
    // its lane index nor the lowest caller index.
    let last = WORKGROUP_SIZE - 1u;
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);

    let value = f32(1000u - distance);

    let result = reduce_argmax_f32(value, 1000u + 3u * (last - ctx.index), ctx);
    return vec2(result.value == 1000.0, result.index == 1000u + 3u * (last - pivot));
}

@expects(vec4<bool>(true))
fn test_argmax_tie_picks_lowest_caller_index_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane from the middle up holds the max; the lanes below do not.
    let last = WORKGROUP_SIZE - 1u;
    let first_tied = WORKGROUP_SIZE / 2u;
    let value = select(3.0, 9.0, ctx.index >= first_tied);
    // Caller indices fall as lanes rise, so the last lane has the lowest one.
    let reversed = reduce_argmax_f32(value, 1000u + (last - ctx.index), ctx);
    // Caller indices grow away from a lane in the middle of the tied lanes.
    let middle = first_tied + (last - first_tied) / 2u;
    let from_middle = select(middle - ctx.index, ctx.index - middle, ctx.index >= middle);
    let centred = reduce_argmax_f32(value, 2000u + from_middle, ctx);
    return vec4(
            reversed.value == 9.0,
            reversed.index == 1000u,
            centred.value == 9.0,
            centred.index == 2000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmax_duplicate_indices_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Pairs of lanes share a caller index, and only odd lanes hold the max.
    // Lane `1` wins and shares index `1000` with lane `0`, which loses.
    let odd = ctx.index % 2u == 1u;
    let paired = reduce_argmax_f32(select(3.0, 9.0, odd), 1000u + ctx.index / 2u, ctx);
    let expected = select(3.0, 9.0, WORKGROUP_SIZE > 1u);
    // Every lane passes the same caller index with a different value.
    let same = reduce_argmax_f32(f32(2000u - ctx.index), 42u, ctx);
    return vec4(
            paired.value == expected,
            paired.index == 1000u,
            same.value == 2000.0,
            same.index == 42u,
        );
}

@expects(vec4<bool>(true))
fn test_argmax_no_data_index_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    let first_data = WORKGROUP_SIZE / 2u;
    let has_data = ctx.index >= first_data;
    // Lanes from the middle up have data equal to the identity; the lanes
    // below have none and pass the no-data index.
    let tied_identity = reduce_argmax_f32(
            -bitcast<f32>(0x7f7fffffu),
            select(0xffffffffu, 1000u + ctx.index, has_data),
            ctx,
        );
    // No lane has data.
    let empty = reduce_argmax_f32(-bitcast<f32>(0x7f7fffffu), 0xffffffffu, ctx);
    // Every lane passes the identity with its own caller index.
    let all_identity = reduce_argmax_f32(
            -bitcast<f32>(0x7f7fffffu),
            500u + (last - ctx.index),
            ctx,
        );
    return vec4(
            (tied_identity.value == -bitcast<f32>(0x7f7fffffu))
            & (tied_identity.index == 1000u + first_data),
            (empty.value == -bitcast<f32>(0x7f7fffffu)) & (empty.index == 0xffffffffu),
            (all_identity.value == -bitcast<f32>(0x7f7fffffu)) & (all_identity.index == 500u),
            // Only lanes from the middle up have data, holding the type's
            // highest value.
            reduce_argmax_f32(
                select(-bitcast<f32>(0x7f7fffffu), bitcast<f32>(0x7f7fffffu), has_data),
                select(0xffffffffu, 1000u + last - ctx.index, has_data),
                ctx,
            ).index == 1000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmax_largest_indices_win_f32(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    // Only the last lane holds the max, with index `0xffffffffu`; the
    // losing lanes pass their small lane indices.
    let alone = reduce_argmax_f32(
            select(3.0, 9.0, ctx.index == last),
            select(ctx.index, 0xffffffffu, ctx.index == last),
            ctx,
        );
    // Every lane from the middle up holds the max. The last lane passes
    // `0xfffffffeu` and the other tied lanes `0xffffffffu`.
    let first_tied = WORKGROUP_SIZE / 2u;
    let tied_index = select(0xffffffffu, 0xfffffffeu, ctx.index == last);
    let near = reduce_argmax_f32(
            select(3.0, 9.0, ctx.index >= first_tied),
            select(ctx.index, tied_index, ctx.index >= first_tied),
            ctx,
        );
    return vec4(
            alone.value == 9.0,
            alone.index == 0xffffffffu,
            near.value == 9.0,
            near.index == 0xfffffffeu,
        );
}

@expects(vec2<bool>(true))
fn test_argmax_ties_meet_at_every_depth_f32(ctx: WorkgroupContext) -> vec2<bool> {
    // Without subgroups, a tree round over `remaining` elements pairs element
    // `0` with element `(remaining + 1) / 2`. For each round, only lanes `0`
    // and that partner hold the max, so the tie is settled in that round.
    // `swapped` gives the partner the lower index, `kept` gives it lane `0`.
    // With `subgroups` the tree runs over subgroups instead, so these ties
    // reach every round only where lanes fill subgroups in `ctx.index` order.
    var swapped = true;
    var kept = true;
    var remaining = WORKGROUP_SIZE;
    while remaining > 1u {
        let partner = (remaining + 1u) / 2u;
        let holds = (ctx.index == 0u) | (ctx.index == partner);
        let value = select(3.0, 9.0, holds);
        let low = select(0xffffffffu, 0xfffffffeu, ctx.index == partner);
        let high = select(0xffffffffu, 0xfffffffeu, ctx.index == 0u);
        let a = reduce_argmax_f32(value, select(ctx.index, low, holds), ctx);
        let b = reduce_argmax_f32(value, select(ctx.index, high, holds), ctx);
        swapped = swapped & (a.value == 9.0) & (a.index == 0xfffffffeu);
        kept = kept & (b.value == 9.0) & (b.index == 0xfffffffeu);
        remaining = partner;
    }
    return vec2(swapped, kept);
}

@expects(vec2<bool>(true))
fn test_argmax_interior_winner_i32(ctx: WorkgroupContext) -> vec2<bool> {
    // The max sits only at the middle lane; values move away from it on both sides.
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);

    let value = i32(1000u - distance);

    let result = reduce_argmax_i32(value, ctx.index, ctx);
    return vec2(result.value == 1000i, result.index == pivot);
}

@expects(vec2<bool>(true))
fn test_argmax_tie_picks_lowest_index_i32(ctx: WorkgroupContext) -> vec2<bool> {
    // Every lane from the middle up holds the max; the lanes below do not.
    let first_tied = WORKGROUP_SIZE / 2u;
    let result = reduce_argmax_i32(select(3i, 9i, ctx.index >= first_tied), ctx.index, ctx);
    return vec2(result.value == 9i, result.index == first_tied);
}

@expects(vec2<bool>(true))
fn test_argmax_all_equal_i32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmax_i32(7i, ctx.index, ctx);
    return vec2(result.value == 7i, result.index == 0u);
}

@expects(vec4<bool>(true))
fn test_argmax_extremes_and_padding_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane is active, holding the type's highest value.
    let last = WORKGROUP_SIZE - 1u;
    let found = reduce_argmax_i32(
            select((-2147483647i - 1i), 2147483647i, ctx.index == last),
            ctx.index,
            ctx,
        );
    // Every lane passes the identity with its own lane index.
    let empty = reduce_argmax_i32((-2147483647i - 1i), ctx.index, ctx);
    return vec4(
            found.value == 2147483647i,
            found.index == last,
            empty.value == (-2147483647i - 1i),
            empty.index == 0u,
        );
}

@expects(vec2<bool>(true))
fn test_argmax_negative_values_i32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmax_i32(-i32(ctx.index + 1u), ctx.index, ctx);

    return vec2(result.value == -1i, result.index == 0u);
}

@expects(true)
fn test_argmax_result_controls_collective_i32(ctx: WorkgroupContext) -> bool {
    // Branch on both fields around another collective; this compiles only if
    // the result is workgroup-uniform.
    let result = reduce_argmax_i32(i32(ctx.index), ctx.index, ctx);
    let expected_index = WORKGROUP_SIZE - 1u;
    var count = 0u;
    if (result.index == expected_index) & (result.value == i32(expected_index)) {
        count = reduce_sum_u32(1u, ctx);
    }
    return count == WORKGROUP_SIZE;
}

@expects(vec2<bool>(true))
fn test_argmax_carries_caller_index_i32(ctx: WorkgroupContext) -> vec2<bool> {
    // The max sits only at the middle lane, whose caller index is neither
    // its lane index nor the lowest caller index.
    let last = WORKGROUP_SIZE - 1u;
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);

    let value = i32(1000u - distance);

    let result = reduce_argmax_i32(value, 1000u + 3u * (last - ctx.index), ctx);
    return vec2(result.value == 1000i, result.index == 1000u + 3u * (last - pivot));
}

@expects(vec4<bool>(true))
fn test_argmax_tie_picks_lowest_caller_index_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane from the middle up holds the max; the lanes below do not.
    let last = WORKGROUP_SIZE - 1u;
    let first_tied = WORKGROUP_SIZE / 2u;
    let value = select(3i, 9i, ctx.index >= first_tied);
    // Caller indices fall as lanes rise, so the last lane has the lowest one.
    let reversed = reduce_argmax_i32(value, 1000u + (last - ctx.index), ctx);
    // Caller indices grow away from a lane in the middle of the tied lanes.
    let middle = first_tied + (last - first_tied) / 2u;
    let from_middle = select(middle - ctx.index, ctx.index - middle, ctx.index >= middle);
    let centred = reduce_argmax_i32(value, 2000u + from_middle, ctx);
    return vec4(
            reversed.value == 9i,
            reversed.index == 1000u,
            centred.value == 9i,
            centred.index == 2000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmax_duplicate_indices_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // Pairs of lanes share a caller index, and only odd lanes hold the max.
    // Lane `1` wins and shares index `1000` with lane `0`, which loses.
    let odd = ctx.index % 2u == 1u;
    let paired = reduce_argmax_i32(select(3i, 9i, odd), 1000u + ctx.index / 2u, ctx);
    let expected = select(3i, 9i, WORKGROUP_SIZE > 1u);
    // Every lane passes the same caller index with a different value.
    let same = reduce_argmax_i32(i32(2000u - ctx.index), 42u, ctx);
    return vec4(
            paired.value == expected,
            paired.index == 1000u,
            same.value == 2000i,
            same.index == 42u,
        );
}

@expects(vec4<bool>(true))
fn test_argmax_no_data_index_i32(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    let first_data = WORKGROUP_SIZE / 2u;
    let has_data = ctx.index >= first_data;
    // Lanes from the middle up have data equal to the identity; the lanes
    // below have none and pass the no-data index.
    let tied_identity = reduce_argmax_i32(
            (-2147483647i - 1i),
            select(0xffffffffu, 1000u + ctx.index, has_data),
            ctx,
        );
    // No lane has data.
    let empty = reduce_argmax_i32((-2147483647i - 1i), 0xffffffffu, ctx);
    // Every lane passes the identity with its own caller index.
    let all_identity = reduce_argmax_i32((-2147483647i - 1i), 500u + (last - ctx.index), ctx);
    return vec4(
            (tied_identity.value == (-2147483647i - 1i))
            & (tied_identity.index == 1000u + first_data),
            (empty.value == (-2147483647i - 1i)) & (empty.index == 0xffffffffu),
            (all_identity.value == (-2147483647i - 1i)) & (all_identity.index == 500u),
            // Only lanes from the middle up have data, holding the type's
            // highest value.
            reduce_argmax_i32(
                select((-2147483647i - 1i), 2147483647i, has_data),
                select(0xffffffffu, 1000u + last - ctx.index, has_data),
                ctx,
            ).index == 1000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmax_largest_indices_win_i32(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    // Only the last lane holds the max, with index `0xffffffffu`; the
    // losing lanes pass their small lane indices.
    let alone = reduce_argmax_i32(
            select(3i, 9i, ctx.index == last),
            select(ctx.index, 0xffffffffu, ctx.index == last),
            ctx,
        );
    // Every lane from the middle up holds the max. The last lane passes
    // `0xfffffffeu` and the other tied lanes `0xffffffffu`.
    let first_tied = WORKGROUP_SIZE / 2u;
    let tied_index = select(0xffffffffu, 0xfffffffeu, ctx.index == last);
    let near = reduce_argmax_i32(
            select(3i, 9i, ctx.index >= first_tied),
            select(ctx.index, tied_index, ctx.index >= first_tied),
            ctx,
        );
    return vec4(
            alone.value == 9i,
            alone.index == 0xffffffffu,
            near.value == 9i,
            near.index == 0xfffffffeu,
        );
}

@expects(vec2<bool>(true))
fn test_argmax_ties_meet_at_every_depth_i32(ctx: WorkgroupContext) -> vec2<bool> {
    // Without subgroups, a tree round over `remaining` elements pairs element
    // `0` with element `(remaining + 1) / 2`. For each round, only lanes `0`
    // and that partner hold the max, so the tie is settled in that round.
    // `swapped` gives the partner the lower index, `kept` gives it lane `0`.
    // With `subgroups` the tree runs over subgroups instead, so these ties
    // reach every round only where lanes fill subgroups in `ctx.index` order.
    var swapped = true;
    var kept = true;
    var remaining = WORKGROUP_SIZE;
    while remaining > 1u {
        let partner = (remaining + 1u) / 2u;
        let holds = (ctx.index == 0u) | (ctx.index == partner);
        let value = select(3i, 9i, holds);
        let low = select(0xffffffffu, 0xfffffffeu, ctx.index == partner);
        let high = select(0xffffffffu, 0xfffffffeu, ctx.index == 0u);
        let a = reduce_argmax_i32(value, select(ctx.index, low, holds), ctx);
        let b = reduce_argmax_i32(value, select(ctx.index, high, holds), ctx);
        swapped = swapped & (a.value == 9i) & (a.index == 0xfffffffeu);
        kept = kept & (b.value == 9i) & (b.index == 0xfffffffeu);
        remaining = partner;
    }
    return vec2(swapped, kept);
}

@expects(vec2<bool>(true))
fn test_argmax_interior_winner_u32(ctx: WorkgroupContext) -> vec2<bool> {
    // The max sits only at the middle lane; values move away from it on both sides.
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);

    let value = u32(1000u - distance);

    let result = reduce_argmax_u32(value, ctx.index, ctx);
    return vec2(result.value == 1000u, result.index == pivot);
}

@expects(vec2<bool>(true))
fn test_argmax_tie_picks_lowest_index_u32(ctx: WorkgroupContext) -> vec2<bool> {
    // Every lane from the middle up holds the max; the lanes below do not.
    let first_tied = WORKGROUP_SIZE / 2u;
    let result = reduce_argmax_u32(select(3u, 9u, ctx.index >= first_tied), ctx.index, ctx);
    return vec2(result.value == 9u, result.index == first_tied);
}

@expects(vec2<bool>(true))
fn test_argmax_all_equal_u32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmax_u32(7u, ctx.index, ctx);
    return vec2(result.value == 7u, result.index == 0u);
}

@expects(vec4<bool>(true))
fn test_argmax_extremes_and_padding_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // Only the last lane is active, holding the type's highest value.
    let last = WORKGROUP_SIZE - 1u;
    let found = reduce_argmax_u32(select(0u, 4294967295u, ctx.index == last), ctx.index, ctx);
    // Every lane passes the identity with its own lane index.
    let empty = reduce_argmax_u32(0u, ctx.index, ctx);
    return vec4(
            found.value == 4294967295u,
            found.index == last,
            empty.value == 0u,
            empty.index == 0u,
        );
}

@expects(true)
fn test_argmax_result_controls_collective_u32(ctx: WorkgroupContext) -> bool {
    // Branch on both fields around another collective; this compiles only if
    // the result is workgroup-uniform.
    let result = reduce_argmax_u32(u32(ctx.index), ctx.index, ctx);
    let expected_index = WORKGROUP_SIZE - 1u;
    var count = 0u;
    if (result.index == expected_index) & (result.value == u32(expected_index)) {
        count = reduce_sum_u32(1u, ctx);
    }
    return count == WORKGROUP_SIZE;
}

@expects(vec2<bool>(true))
fn test_argmax_carries_caller_index_u32(ctx: WorkgroupContext) -> vec2<bool> {
    // The max sits only at the middle lane, whose caller index is neither
    // its lane index nor the lowest caller index.
    let last = WORKGROUP_SIZE - 1u;
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);

    let value = u32(1000u - distance);

    let result = reduce_argmax_u32(value, 1000u + 3u * (last - ctx.index), ctx);
    return vec2(result.value == 1000u, result.index == 1000u + 3u * (last - pivot));
}

@expects(vec4<bool>(true))
fn test_argmax_tie_picks_lowest_caller_index_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // Every lane from the middle up holds the max; the lanes below do not.
    let last = WORKGROUP_SIZE - 1u;
    let first_tied = WORKGROUP_SIZE / 2u;
    let value = select(3u, 9u, ctx.index >= first_tied);
    // Caller indices fall as lanes rise, so the last lane has the lowest one.
    let reversed = reduce_argmax_u32(value, 1000u + (last - ctx.index), ctx);
    // Caller indices grow away from a lane in the middle of the tied lanes.
    let middle = first_tied + (last - first_tied) / 2u;
    let from_middle = select(middle - ctx.index, ctx.index - middle, ctx.index >= middle);
    let centred = reduce_argmax_u32(value, 2000u + from_middle, ctx);
    return vec4(
            reversed.value == 9u,
            reversed.index == 1000u,
            centred.value == 9u,
            centred.index == 2000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmax_duplicate_indices_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // Pairs of lanes share a caller index, and only odd lanes hold the max.
    // Lane `1` wins and shares index `1000` with lane `0`, which loses.
    let odd = ctx.index % 2u == 1u;
    let paired = reduce_argmax_u32(select(3u, 9u, odd), 1000u + ctx.index / 2u, ctx);
    let expected = select(3u, 9u, WORKGROUP_SIZE > 1u);
    // Every lane passes the same caller index with a different value.
    let same = reduce_argmax_u32(u32(2000u - ctx.index), 42u, ctx);
    return vec4(
            paired.value == expected,
            paired.index == 1000u,
            same.value == 2000u,
            same.index == 42u,
        );
}

@expects(vec4<bool>(true))
fn test_argmax_no_data_index_u32(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    let first_data = WORKGROUP_SIZE / 2u;
    let has_data = ctx.index >= first_data;
    // Lanes from the middle up have data equal to the identity; the lanes
    // below have none and pass the no-data index.
    let tied_identity = reduce_argmax_u32(
            0u,
            select(0xffffffffu, 1000u + ctx.index, has_data),
            ctx,
        );
    // No lane has data.
    let empty = reduce_argmax_u32(0u, 0xffffffffu, ctx);
    // Every lane passes the identity with its own caller index.
    let all_identity = reduce_argmax_u32(0u, 500u + (last - ctx.index), ctx);
    return vec4(
            (tied_identity.value == 0u) & (tied_identity.index == 1000u + first_data),
            (empty.value == 0u) & (empty.index == 0xffffffffu),
            (all_identity.value == 0u) & (all_identity.index == 500u),
            // Only lanes from the middle up have data, holding the type's
            // highest value.
            reduce_argmax_u32(
                select(0u, 4294967295u, has_data),
                select(0xffffffffu, 1000u + last - ctx.index, has_data),
                ctx,
            ).index == 1000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmax_largest_indices_win_u32(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    // Only the last lane holds the max, with index `0xffffffffu`; the
    // losing lanes pass their small lane indices.
    let alone = reduce_argmax_u32(
            select(3u, 9u, ctx.index == last),
            select(ctx.index, 0xffffffffu, ctx.index == last),
            ctx,
        );
    // Every lane from the middle up holds the max. The last lane passes
    // `0xfffffffeu` and the other tied lanes `0xffffffffu`.
    let first_tied = WORKGROUP_SIZE / 2u;
    let tied_index = select(0xffffffffu, 0xfffffffeu, ctx.index == last);
    let near = reduce_argmax_u32(
            select(3u, 9u, ctx.index >= first_tied),
            select(ctx.index, tied_index, ctx.index >= first_tied),
            ctx,
        );
    return vec4(
            alone.value == 9u,
            alone.index == 0xffffffffu,
            near.value == 9u,
            near.index == 0xfffffffeu,
        );
}

@expects(vec2<bool>(true))
fn test_argmax_ties_meet_at_every_depth_u32(ctx: WorkgroupContext) -> vec2<bool> {
    // Without subgroups, a tree round over `remaining` elements pairs element
    // `0` with element `(remaining + 1) / 2`. For each round, only lanes `0`
    // and that partner hold the max, so the tie is settled in that round.
    // `swapped` gives the partner the lower index, `kept` gives it lane `0`.
    // With `subgroups` the tree runs over subgroups instead, so these ties
    // reach every round only where lanes fill subgroups in `ctx.index` order.
    var swapped = true;
    var kept = true;
    var remaining = WORKGROUP_SIZE;
    while remaining > 1u {
        let partner = (remaining + 1u) / 2u;
        let holds = (ctx.index == 0u) | (ctx.index == partner);
        let value = select(3u, 9u, holds);
        let low = select(0xffffffffu, 0xfffffffeu, ctx.index == partner);
        let high = select(0xffffffffu, 0xfffffffeu, ctx.index == 0u);
        let a = reduce_argmax_u32(value, select(ctx.index, low, holds), ctx);
        let b = reduce_argmax_u32(value, select(ctx.index, high, holds), ctx);
        swapped = swapped & (a.value == 9u) & (a.index == 0xfffffffeu);
        kept = kept & (b.value == 9u) & (b.index == 0xfffffffeu);
        remaining = partner;
    }
    return vec2(swapped, kept);
}

@expects(vec4<bool>(true))
fn test_argmin_exhausts_between_one_and_two_words_per_lane(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent claim leaves `2 * WORKGROUP_SIZE - 1` of the default
    // `4 * WORKGROUP_SIZE` words free: enough for the subgroup path, which
    // needs `WORKGROUP_SIZE` and runs with `subgroups` above 256 lanes, but one
    // short of the pair tree's `2 * WORKGROUP_SIZE`.
    var pair_tree = true;
    @if(subgroups) {
        pair_tree = WORKGROUP_SIZE <= 256u;
    }
    let parent = scratch_acquire(2u * WORKGROUP_SIZE + 1u, ctx);
    let first_free = 2u * WORKGROUP_SIZE + 1u;
    // Mark every word of the parent claim and every free word, so a write to
    // either shows up.
    for(var word = ctx.index; word < first_free; word += WORKGROUP_SIZE) {
        scratch[parent.first + word] = 173u;
    }
    for(var word = first_free + ctx.index; word < 4u * WORKGROUP_SIZE; word += WORKGROUP_SIZE) {
        scratch[word] = 0x5eedu;
    }
    workgroupBarrier();
    let result = reduce_argmin_u32(select(9u, 3u, ctx.index == 0u), 7u, ctx);
    let missing = scratch_max_missing(ctx);
    var untouched = true;
    for(var word = first_free; word < 4u * WORKGROUP_SIZE; word++) {
        untouched = untouched & (scratch[word] == 0x5eedu);
    }
    var parent_kept = true;
    for(var word = 0u; word < first_free; word++) {
        parent_kept = parent_kept & (scratch[parent.first + word] == 173u);
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    if pair_tree {
        return vec4(parent.first == 0u, missing == 1u, untouched, parent_kept);
    }
    // This branch runs only above 256 lanes, so lanes other than `0` pass `9u`.
    return vec4(
            parent.first == 0u,
            missing == 0u,
            (result.value == 3u) & (result.index == 7u),
            parent_kept,
        );
}

@expects(vec4<bool>(true))
fn test_argmax_exhausts_between_one_and_two_words_per_lane(ctx: WorkgroupContext) -> vec4<bool> {
    // A parent claim leaves `2 * WORKGROUP_SIZE - 1` of the default
    // `4 * WORKGROUP_SIZE` words free: enough for the subgroup path, which
    // needs `WORKGROUP_SIZE` and runs with `subgroups` above 256 lanes, but one
    // short of the pair tree's `2 * WORKGROUP_SIZE`.
    var pair_tree = true;
    @if(subgroups) {
        pair_tree = WORKGROUP_SIZE <= 256u;
    }
    let parent = scratch_acquire(2u * WORKGROUP_SIZE + 1u, ctx);
    let first_free = 2u * WORKGROUP_SIZE + 1u;
    // Mark every word of the parent claim and every free word, so a write to
    // either shows up.
    for(var word = ctx.index; word < first_free; word += WORKGROUP_SIZE) {
        scratch[parent.first + word] = 173u;
    }
    for(var word = first_free + ctx.index; word < 4u * WORKGROUP_SIZE; word += WORKGROUP_SIZE) {
        scratch[word] = 0x5eedu;
    }
    workgroupBarrier();
    let result = reduce_argmax_u32(select(9u, 3u, ctx.index == 0u), 7u, ctx);
    let missing = scratch_max_missing(ctx);
    var untouched = true;
    for(var word = first_free; word < 4u * WORKGROUP_SIZE; word++) {
        untouched = untouched & (scratch[word] == 0x5eedu);
    }
    var parent_kept = true;
    for(var word = 0u; word < first_free; word++) {
        parent_kept = parent_kept & (scratch[parent.first + word] == 173u);
    }
    workgroupBarrier();
    scratch_release(parent, ctx);
    if pair_tree {
        return vec4(parent.first == 0u, missing == 1u, untouched, parent_kept);
    }
    // This branch runs only above 256 lanes, so lanes other than `0` pass `9u`.
    return vec4(
            parent.first == 0u,
            missing == 0u,
            (result.value == 9u) & (result.index == 7u),
            parent_kept,
        );
}

// Returns the value that lane `lane` passes in the reference-loop tests: one of
// five values, so many lanes tie.
fn sample_value_f32(lane: u32) -> f32 {
    let bits = lowbias32_u32(lane);

    // Zeros take either sign, which must tie.
    let value = f32(i32(bits % 5u) - 2i) * 0.75;
    return select(value, -0.0, (value == 0.0) & ((bits & 0x100u) != 0u));
}

// Returns the value that lane `lane` passes in the reference-loop tests: one of
// five values, so many lanes tie.
fn sample_value_i32(lane: u32) -> i32 {
    let bits = lowbias32_u32(lane);

    return i32(bits % 5u) - 2i;
}

// Returns the value that lane `lane` passes in the reference-loop tests: one of
// five values, so many lanes tie.
fn sample_value_u32(lane: u32) -> u32 {
    let bits = lowbias32_u32(lane);

    return bits % 5u;
}

// Returns the caller index that lane `lane` passes in the reference-loop tests.
// Indices are unordered relative to lanes, and some repeat.
fn sample_index(lane: u32) -> u32 {
    return lowbias32_u32(lane ^ 0x9e3779b9u) % 4096u;
}

@expects(vec2<bool>(true))
fn test_argmin_matches_reference_loop_f32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmin_f32(sample_value_f32(ctx.index), sample_index(ctx.index), ctx);
    // Find the winner by scanning every lane's sample in turn.
    var best_value = sample_value_f32(0u);
    var best_index = sample_index(0u);
    for(var lane = 1u; lane < WORKGROUP_SIZE; lane++) {
        let value = sample_value_f32(lane);
        let index = sample_index(lane);
        if (value < best_value) | ((value == best_value) & (index < best_index)) {
            best_value = value;
            best_index = index;
        }
    }
    return vec2(result.value == best_value, result.index == best_index);
}

@expects(vec2<bool>(true))
fn test_argmin_matches_reference_loop_i32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmin_i32(sample_value_i32(ctx.index), sample_index(ctx.index), ctx);
    // Find the winner by scanning every lane's sample in turn.
    var best_value = sample_value_i32(0u);
    var best_index = sample_index(0u);
    for(var lane = 1u; lane < WORKGROUP_SIZE; lane++) {
        let value = sample_value_i32(lane);
        let index = sample_index(lane);
        if (value < best_value) | ((value == best_value) & (index < best_index)) {
            best_value = value;
            best_index = index;
        }
    }
    return vec2(result.value == best_value, result.index == best_index);
}

@expects(vec2<bool>(true))
fn test_argmin_matches_reference_loop_u32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmin_u32(sample_value_u32(ctx.index), sample_index(ctx.index), ctx);
    // Find the winner by scanning every lane's sample in turn.
    var best_value = sample_value_u32(0u);
    var best_index = sample_index(0u);
    for(var lane = 1u; lane < WORKGROUP_SIZE; lane++) {
        let value = sample_value_u32(lane);
        let index = sample_index(lane);
        if (value < best_value) | ((value == best_value) & (index < best_index)) {
            best_value = value;
            best_index = index;
        }
    }
    return vec2(result.value == best_value, result.index == best_index);
}

@expects(vec2<bool>(true))
fn test_argmax_matches_reference_loop_f32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmax_f32(sample_value_f32(ctx.index), sample_index(ctx.index), ctx);
    // Find the winner by scanning every lane's sample in turn.
    var best_value = sample_value_f32(0u);
    var best_index = sample_index(0u);
    for(var lane = 1u; lane < WORKGROUP_SIZE; lane++) {
        let value = sample_value_f32(lane);
        let index = sample_index(lane);
        if (value > best_value) | ((value == best_value) & (index < best_index)) {
            best_value = value;
            best_index = index;
        }
    }
    return vec2(result.value == best_value, result.index == best_index);
}

@expects(vec2<bool>(true))
fn test_argmax_matches_reference_loop_i32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmax_i32(sample_value_i32(ctx.index), sample_index(ctx.index), ctx);
    // Find the winner by scanning every lane's sample in turn.
    var best_value = sample_value_i32(0u);
    var best_index = sample_index(0u);
    for(var lane = 1u; lane < WORKGROUP_SIZE; lane++) {
        let value = sample_value_i32(lane);
        let index = sample_index(lane);
        if (value > best_value) | ((value == best_value) & (index < best_index)) {
            best_value = value;
            best_index = index;
        }
    }
    return vec2(result.value == best_value, result.index == best_index);
}

@expects(vec2<bool>(true))
fn test_argmax_matches_reference_loop_u32(ctx: WorkgroupContext) -> vec2<bool> {
    let result = reduce_argmax_u32(sample_value_u32(ctx.index), sample_index(ctx.index), ctx);
    // Find the winner by scanning every lane's sample in turn.
    var best_value = sample_value_u32(0u);
    var best_index = sample_index(0u);
    for(var lane = 1u; lane < WORKGROUP_SIZE; lane++) {
        let value = sample_value_u32(lane);
        let index = sample_index(lane);
        if (value > best_value) | ((value == best_value) & (index < best_index)) {
            best_value = value;
            best_index = index;
        }
    }
    return vec2(result.value == best_value, result.index == best_index);
}

@expects(vec4<bool>(true))
fn test_argmin_argmax_reuse_scratch_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Back-to-back calls with another collective on the same scratch bank.
    let last = WORKGROUP_SIZE - 1u;
    let ascending = reduce_argmin_f32(f32(ctx.index), ctx.index, ctx);
    let count = reduce_sum_u32(1u, ctx);
    let largest = reduce_argmax_f32(f32(ctx.index), ctx.index, ctx);
    let descending = reduce_argmin_f32(f32(last - ctx.index), ctx.index, ctx);
    return vec4(
            (ascending.value == 0.0) & (ascending.index == 0u),
            count == WORKGROUP_SIZE,
            (largest.value == f32(last)) & (largest.index == last),
            (descending.value == 0.0) & (descending.index == last),
        );
}

@expects(vec4<bool>(true))
fn test_argmin_argmax_reuse_scratch_i32(ctx: WorkgroupContext) -> vec4<bool> {
    // Back-to-back calls with another collective on the same scratch bank.
    let last = WORKGROUP_SIZE - 1u;
    let ascending = reduce_argmin_i32(i32(ctx.index), ctx.index, ctx);
    let count = reduce_sum_u32(1u, ctx);
    let largest = reduce_argmax_i32(i32(ctx.index), ctx.index, ctx);
    let descending = reduce_argmin_i32(i32(last - ctx.index), ctx.index, ctx);
    return vec4(
            (ascending.value == 0i) & (ascending.index == 0u),
            count == WORKGROUP_SIZE,
            (largest.value == i32(last)) & (largest.index == last),
            (descending.value == 0i) & (descending.index == last),
        );
}

@expects(vec4<bool>(true))
fn test_argmin_argmax_reuse_scratch_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // Back-to-back calls with another collective on the same scratch bank.
    let last = WORKGROUP_SIZE - 1u;
    let ascending = reduce_argmin_u32(u32(ctx.index), ctx.index, ctx);
    let count = reduce_sum_u32(1u, ctx);
    let largest = reduce_argmax_u32(u32(ctx.index), ctx.index, ctx);
    let descending = reduce_argmin_u32(u32(last - ctx.index), ctx.index, ctx);
    return vec4(
            (ascending.value == 0u) & (ascending.index == 0u),
            count == WORKGROUP_SIZE,
            (largest.value == u32(last)) & (largest.index == last),
            (descending.value == 0u) & (descending.index == last),
        );
}

@expects(vec4<bool>(true))
fn test_argmin_argmax_interleaved_with_vector_reductions(ctx: WorkgroupContext) -> vec4<bool> {
    // Vector reductions and argmin/argmax alternate, each with its own
    // distinct result, so a stale or overwritten shared result shows up.
    let lane = ctx.index;
    let last = WORKGROUP_SIZE - 1u;
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - lane, lane - pivot, lane >= pivot);
    let lane_total = WORKGROUP_SIZE * last / 2u;

    let sum = reduce_sum_vec4u(vec4u(lane, 1u, 2u * lane, 7u), ctx);
    let smallest = reduce_argmin_u32(5u + distance, lane, ctx);
    let largest = reduce_max_vec4u(vec4u(lane, last - lane, 3u, 2u * lane), ctx);
    let peak = reduce_argmax_f32(-2.0 - f32(distance), lane, ctx);
    return vec4(
            all(sum == vec4u(lane_total, WORKGROUP_SIZE, 2u * lane_total, 7u * WORKGROUP_SIZE)),
            (smallest.value == 5u) & (smallest.index == pivot),
            all(largest == vec4u(last, last, 3u, 2u * last)),
            (peak.value == -2.0) & (peak.index == pivot),
        );
}

// Calls `reduce_argmin_u32` with more subgroups than fit two scratch words each,
// as when subgroups are sparsely filled. The context claims more subgroups than
// exist; the slots of the missing ones hold `0xffffffffu`, which callers must keep
// from winning as a key or as an index. Up to 256 lanes, the pair tree reads two
// words per claimed subgroup, so the first `2 * WORKGROUP_SIZE` words are filled.
fn argmin_u32_many_subgroups(value: u32, index: u32, ctx: WorkgroupContext) -> ValueIndex_u32 {
    var context = ctx;
    @if(subgroups) {
        context.num_subgroups = max(ctx.num_subgroups, WORKGROUP_SIZE / 2u + 1u);
        scratch[ctx.index] = 0xffffffffu;
        scratch[WORKGROUP_SIZE + ctx.index] = 0xffffffffu;
        workgroupBarrier();
    }
    return reduce_argmin_u32(value, index, context);
}

// Calls `reduce_argmax_u32` with more subgroups than fit two scratch words each,
// as when subgroups are sparsely filled. The context claims more subgroups than
// exist; the slots of the missing ones hold `0x10000u`, which callers must keep
// from winning as a key or as an index. Up to 256 lanes, the pair tree reads two
// words per claimed subgroup, so the first `2 * WORKGROUP_SIZE` words are filled.
fn argmax_u32_many_subgroups(value: u32, index: u32, ctx: WorkgroupContext) -> ValueIndex_u32 {
    var context = ctx;
    @if(subgroups) {
        context.num_subgroups = max(ctx.num_subgroups, WORKGROUP_SIZE / 2u + 1u);
        scratch[ctx.index] = 0x10000u;
        scratch[WORKGROUP_SIZE + ctx.index] = 0x10000u;
        workgroupBarrier();
    }
    return reduce_argmax_u32(value, index, context);
}

@expects(vec4<bool>(true))
fn test_argmin_falls_back_with_many_subgroups(ctx: WorkgroupContext) -> vec4<bool> {
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);
    let interior = argmin_u32_many_subgroups(5u + distance, ctx.index, ctx);
    let tied = argmin_u32_many_subgroups(select(9u, 3u, ctx.index >= pivot), ctx.index, ctx);
    return vec4(
            interior.value == 5u,
            interior.index == pivot,
            tied.value == 3u,
            tied.index == pivot,
        );
}

@expects(vec4<bool>(true))
fn test_argmin_carries_caller_index_with_many_subgroups(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);
    let reversed = 1000u + (last - ctx.index);
    let interior = argmin_u32_many_subgroups(5u + distance, reversed, ctx);
    let tied = argmin_u32_many_subgroups(select(9u, 3u, ctx.index >= pivot), reversed, ctx);
    // No lane has data.
    let empty = argmin_u32_many_subgroups(0xffffffffu, 0xffffffffu, ctx);
    return vec4(
            (interior.value == 5u) & (interior.index == 1000u + (last - pivot)),
            (tied.value == 3u) & (tied.index == 1000u),
            (empty.value == 0xffffffffu) & (empty.index == 0xffffffffu),
            // Lanes from the middle up have data equal to the identity.
            argmin_u32_many_subgroups(
                0xffffffffu,
                select(0xffffffffu, reversed, ctx.index >= pivot),
                ctx,
            ).index == 1000u,
        );
}

@expects(vec4<bool>(true))
fn test_argmin_largest_indices_win_with_many_subgroups(ctx: WorkgroupContext) -> vec4<bool> {
    let last = WORKGROUP_SIZE - 1u;
    // Only the last lane holds the minimum, with index `0xffffffffu`.
    let alone = argmin_u32_many_subgroups(
            select(9u, 3u, ctx.index == last),
            select(ctx.index, 0xffffffffu, ctx.index == last),
            ctx,
        );
    // Every lane from the middle up holds the minimum. The last lane passes
    // `0xfffffffeu` and the other tied lanes `0xffffffffu`.
    let first_tied = WORKGROUP_SIZE / 2u;
    let tied_index = select(0xffffffffu, 0xfffffffeu, ctx.index == last);
    let near = argmin_u32_many_subgroups(
            select(9u, 3u, ctx.index >= first_tied),
            select(ctx.index, tied_index, ctx.index >= first_tied),
            ctx,
        );
    return vec4(
            alone.value == 3u,
            alone.index == 0xffffffffu,
            near.value == 3u,
            near.index == 0xfffffffeu,
        );
}

@expects(vec4<bool>(true))
fn test_argmax_carries_caller_index_with_many_subgroups(ctx: WorkgroupContext) -> vec4<bool> {
    // Values stay above the missing subgroups' `0x10000u` and indices below it.
    let last = WORKGROUP_SIZE - 1u;
    let pivot = WORKGROUP_SIZE / 2u;
    let distance = select(pivot - ctx.index, ctx.index - pivot, ctx.index >= pivot);
    let interior = argmax_u32_many_subgroups(0x20000u - distance, ctx.index, ctx);
    let tied = argmax_u32_many_subgroups(
            select(0x20000u, 0x30000u, ctx.index >= pivot),
            ctx.index,
            ctx,
        );
    let reversed = 1000u + (last - ctx.index);
    let interior_reversed = argmax_u32_many_subgroups(0x20000u - distance, reversed, ctx);
    let tied_reversed = argmax_u32_many_subgroups(
            select(0x20000u, 0x30000u, ctx.index >= pivot),
            reversed,
            ctx,
        );
    return vec4(
            (interior.value == 0x20000u) & (interior.index == pivot),
            (tied.value == 0x30000u) & (tied.index == pivot),
            (interior_reversed.value == 0x20000u)
            & (interior_reversed.index == 1000u + (last - pivot)),
            (tied_reversed.value == 0x30000u) & (tied_reversed.index == 1000u),
        );
}

@expects(vec4<bool>(true))
fn test_argmin_argmax_signed_zeros_tie_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Zeros of both signs alternate, starting with each sign in turn. Either
    // way the lowest lane wins and the value is zero.
    let even = ctx.index % 2u == 0u;
    let positive_first = select(-0.0, 0.0, even);
    let negative_first = select(0.0, -0.0, even);
    let min_a = reduce_argmin_f32(positive_first, ctx.index, ctx);
    let min_b = reduce_argmin_f32(negative_first, ctx.index, ctx);
    let max_a = reduce_argmax_f32(positive_first, ctx.index, ctx);
    let max_b = reduce_argmax_f32(negative_first, ctx.index, ctx);
    return vec4(
            (min_a.value == 0.0) & (min_a.index == 0u),
            (min_b.value == 0.0) & (min_b.index == 0u),
            (max_a.value == 0.0) & (max_a.index == 0u),
            (max_b.value == 0.0) & (max_b.index == 0u),
        );
}

@expects(vec4<bool>(true))
fn test_argmin_argmax_signed_zeros_tie_on_caller_index_f32(ctx: WorkgroupContext) -> vec4<bool> {
    // Zeros of both signs alternate, starting with each sign in turn, and caller
    // indices fall as lanes rise. Either way the last lane's index wins.
    let last = WORKGROUP_SIZE - 1u;
    let even = ctx.index % 2u == 0u;
    let positive_first = select(-0.0, 0.0, even);
    let negative_first = select(0.0, -0.0, even);
    let reversed = 100u + (last - ctx.index);
    let min_a = reduce_argmin_f32(positive_first, reversed, ctx);
    let min_b = reduce_argmin_f32(negative_first, reversed, ctx);
    let max_a = reduce_argmax_f32(positive_first, reversed, ctx);
    let max_b = reduce_argmax_f32(negative_first, reversed, ctx);
    return vec4(
            (min_a.value == 0.0) & (min_a.index == 100u),
            (min_b.value == 0.0) & (min_b.index == 100u),
            (max_a.value == 0.0) & (max_a.index == 100u),
            (max_b.value == 0.0) & (max_b.index == 100u),
        );
}

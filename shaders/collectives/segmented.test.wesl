// Generated from src/shaders/collectives/segmented.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::collectives::reduce::reduce_sum_u32;
import nibe_gpu::collectives::scan::inclusive_scan_sum_u32;
import nibe_gpu::collectives::segmented::segmented_inclusive_scan_sum_total_u32;

import nibe_gpu::collectives::segmented::{
    segmented_exclusive_scan_sum_f32,
    segmented_inclusive_scan_sum_f32,
    segmented_reduce_sum_f32
};

import nibe_gpu::collectives::segmented::{
    segmented_exclusive_scan_min_f32,
    segmented_inclusive_scan_min_f32,
    segmented_reduce_min_f32
};

import nibe_gpu::collectives::segmented::{
    segmented_exclusive_scan_max_f32,
    segmented_inclusive_scan_max_f32,
    segmented_reduce_max_f32
};

import nibe_gpu::collectives::segmented::{
    segmented_exclusive_scan_sum_i32,
    segmented_inclusive_scan_sum_i32,
    segmented_reduce_sum_i32
};

import nibe_gpu::collectives::segmented::{
    segmented_exclusive_scan_min_i32,
    segmented_inclusive_scan_min_i32,
    segmented_reduce_min_i32
};

import nibe_gpu::collectives::segmented::{
    segmented_exclusive_scan_max_i32,
    segmented_inclusive_scan_max_i32,
    segmented_reduce_max_i32
};

import nibe_gpu::collectives::segmented::{
    segmented_exclusive_scan_sum_u32,
    segmented_inclusive_scan_sum_u32,
    segmented_reduce_sum_u32
};

import nibe_gpu::collectives::segmented::{
    segmented_exclusive_scan_min_u32,
    segmented_inclusive_scan_min_u32,
    segmented_reduce_min_u32
};

import nibe_gpu::collectives::segmented::{
    segmented_exclusive_scan_max_u32,
    segmented_inclusive_scan_max_u32,
    segmented_reduce_max_u32
};

// Expected values come from loops over the segment arrangements below. Inputs
// are integers of at most 1024 in magnitude, so every sum
// at up to 1024 lanes stays below 2^24 and is exact in `f32`.

// Segment arrangements:
const ONE_SEGMENT = 0u;
const EVERY_LANE = 1u;
const GROWING = 2u;
const LONG_AND_SINGLE = 3u;
const SUBGROUP_EDGES = 4u;

// Returns the flag that `lane` passes for `arrangement`:
//
// - `ONE_SEGMENT`: every lane passes `false`.
// - `EVERY_LANE`: every lane starts its own segment.
// - `GROWING`: segments of 1, 2, 3, ... lanes, starting at `0`, `1`, `3`, `6`,
//   `10`, ...; lane `0` passes `false`. Long segments cross subgroup boundaries.
// - `LONG_AND_SINGLE`: per 37 lanes, a one-lane segment then a 36-lane segment.
// - `SUBGROUP_EDGES`: starts on multiples of 32 except every fourth one, so
//   segments end just before a 32-lane boundary or run across one, plus a
//   start on the last lane of every 128.
fn starts(arrangement: u32, lane: u32) -> bool {
    switch arrangement {
        case 0u { return false; }
        case 1u { return true; }
        case 2u {
            // Lane `0` passes `false`; it still starts the first segment.
            var first = 1u;
            var length = 2u;
            while first < lane {
                first += length;
                length += 1u;
            }
            return lane != 0u && first == lane;
        }
        case 3u { return lane % 37u <= 1u; }
        default { return (lane % 32u == 0u && (lane / 32u) % 4u != 2u) || lane % 128u == 127u; }
    }
}

// Returns the first lane of `lane`'s segment for `arrangement`.
fn first_lane(arrangement: u32, lane: u32) -> u32 {
    var j = lane;
    while j > 0u && !starts(arrangement, j) {
        j -= 1u;
    }
    return j;
}

// Returns one past the last lane of `lane`'s segment for `arrangement`.
fn end_lane(arrangement: u32, lane: u32) -> u32 {
    var j = lane + 1u;
    while j < WORKGROUP_SIZE && !starts(arrangement, j) {
        j += 1u;
    }
    return j;
}

// Returns true for lanes that pass the identity: three lanes in every seven.
// With `GROWING`, lanes `3` to `5` form a whole segment of them.
fn passes_identity(lane: u32) -> bool {
    let phase = lane % 7u;
    return phase >= 3u && phase <= 5u;
}

// Returns the input of `lane` for `pattern`, before identity lanes are applied:
// `0` ascending, `1` descending, `2` negated ascending.
// Ascending values let a minimum leak in from an earlier segment, and
// descending values a maximum.
fn input_f32(pattern: u32, lane: u32) -> f32 {
    switch pattern {
        case 0u { return f32(lane + 1u); }
        case 2u { return -f32(lane + 1u); }
        default { return f32(WORKGROUP_SIZE - lane); }
    }
}

// Returns the value `lane` passes to the sum functions for `pattern`.
fn value_sum_f32(pattern: u32, lane: u32) -> f32 {
    return select(input_f32(pattern, lane), 0.0, passes_identity(lane));
}

// Returns the sum of the values of lanes `low` up to, but not including,
// `high`, or the identity when the range is empty.
fn expected_sum_f32(pattern: u32, low: u32, high: u32) -> f32 {
    var result = 0.0;
    for(var j = low; j < high; j += 1u) {
        let value = value_sum_f32(pattern, j);

        result += value;
    }
    return result;
}

// Runs the inclusive scan, exclusive scan and reduction for `arrangement` and
// `pattern`, and checks each lane against the loops above. All lanes must call.
fn segmented_sum_matches_f32(arrangement: u32, pattern: u32, ctx: WorkgroupContext) -> vec3<bool> {
    let lane = ctx.index;
    let value = value_sum_f32(pattern, lane);
    let flag = starts(arrangement, lane);
    let inclusive = segmented_inclusive_scan_sum_f32(value, flag, ctx);
    let exclusive = segmented_exclusive_scan_sum_f32(value, flag, ctx);
    let total = segmented_reduce_sum_f32(value, flag, ctx);
    let first = first_lane(arrangement, lane);
    return vec3(
            inclusive == expected_sum_f32(pattern, first, lane + 1u),
            exclusive == expected_sum_f32(pattern, first, lane),
            total == expected_sum_f32(pattern, first, end_lane(arrangement, lane)),
        );
}

// Returns the value `lane` passes to the min functions for `pattern`.
fn value_min_f32(pattern: u32, lane: u32) -> f32 {
    return select(input_f32(pattern, lane), bitcast<f32>(0x7f7fffffu), passes_identity(lane));
}

// Returns the min of the values of lanes `low` up to, but not including,
// `high`, or the identity when the range is empty.
fn expected_min_f32(pattern: u32, low: u32, high: u32) -> f32 {
    var result = bitcast<f32>(0x7f7fffffu);
    for(var j = low; j < high; j += 1u) {
        let value = value_min_f32(pattern, j);

        result = min(result, value);
    }
    return result;
}

// Runs the inclusive scan, exclusive scan and reduction for `arrangement` and
// `pattern`, and checks each lane against the loops above. All lanes must call.
fn segmented_min_matches_f32(arrangement: u32, pattern: u32, ctx: WorkgroupContext) -> vec3<bool> {
    let lane = ctx.index;
    let value = value_min_f32(pattern, lane);
    let flag = starts(arrangement, lane);
    let inclusive = segmented_inclusive_scan_min_f32(value, flag, ctx);
    let exclusive = segmented_exclusive_scan_min_f32(value, flag, ctx);
    let total = segmented_reduce_min_f32(value, flag, ctx);
    let first = first_lane(arrangement, lane);
    return vec3(
            inclusive == expected_min_f32(pattern, first, lane + 1u),
            exclusive == expected_min_f32(pattern, first, lane),
            total == expected_min_f32(pattern, first, end_lane(arrangement, lane)),
        );
}

// Returns the value `lane` passes to the max functions for `pattern`.
fn value_max_f32(pattern: u32, lane: u32) -> f32 {
    return select(input_f32(pattern, lane), -bitcast<f32>(0x7f7fffffu), passes_identity(lane));
}

// Returns the max of the values of lanes `low` up to, but not including,
// `high`, or the identity when the range is empty.
fn expected_max_f32(pattern: u32, low: u32, high: u32) -> f32 {
    var result = -bitcast<f32>(0x7f7fffffu);
    for(var j = low; j < high; j += 1u) {
        let value = value_max_f32(pattern, j);

        result = max(result, value);
    }
    return result;
}

// Runs the inclusive scan, exclusive scan and reduction for `arrangement` and
// `pattern`, and checks each lane against the loops above. All lanes must call.
fn segmented_max_matches_f32(arrangement: u32, pattern: u32, ctx: WorkgroupContext) -> vec3<bool> {
    let lane = ctx.index;
    let value = value_max_f32(pattern, lane);
    let flag = starts(arrangement, lane);
    let inclusive = segmented_inclusive_scan_max_f32(value, flag, ctx);
    let exclusive = segmented_exclusive_scan_max_f32(value, flag, ctx);
    let total = segmented_reduce_max_f32(value, flag, ctx);
    let first = first_lane(arrangement, lane);
    return vec3(
            inclusive == expected_max_f32(pattern, first, lane + 1u),
            exclusive == expected_max_f32(pattern, first, lane),
            total == expected_max_f32(pattern, first, end_lane(arrangement, lane)),
        );
}

// Checks sums, minimums and maximums for `arrangement` with every input pattern.
// Each row is one operation; each column is the inclusive scan, exclusive scan
// and reduction. Every call is made from every lane.
fn segmented_all_match_f32(arrangement: u32, ctx: WorkgroupContext) -> mat3x3f {
    var sums = segmented_sum_matches_f32(arrangement, 0u, ctx);
    var mins = segmented_min_matches_f32(arrangement, 0u, ctx);
    var maxes = segmented_max_matches_f32(arrangement, 1u, ctx);
    // The opposite directions put each segment's extreme on its last lane.
    mins &= segmented_min_matches_f32(arrangement, 1u, ctx);
    maxes &= segmented_max_matches_f32(arrangement, 0u, ctx);

    sums &= segmented_sum_matches_f32(arrangement, 2u, ctx);
    mins &= segmented_min_matches_f32(arrangement, 2u, ctx);
    maxes &= segmented_max_matches_f32(arrangement, 2u, ctx);

    return mat3x3f(
            vec3f(sums),
            vec3f(mins),
            vec3f(maxes),
        );
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_one_segment_f32(ctx: WorkgroupContext) -> mat3x3f {
    // No lane passes `true`, so lane `0` alone starts the only segment and the
    // results match the unsegmented scans and reductions.
    return segmented_all_match_f32(ONE_SEGMENT, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_every_lane_own_segment_f32(ctx: WorkgroupContext) -> mat3x3f {
    // Inclusive scans and reductions return each value unchanged, and
    // exclusive scans return the identity on every lane.
    return segmented_all_match_f32(EVERY_LANE, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_growing_lengths_f32(ctx: WorkgroupContext) -> mat3x3f {
    // Uneven segments, including one made only of identity values.
    return segmented_all_match_f32(GROWING, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_long_and_single_lane_f32(ctx: WorkgroupContext) -> mat3x3f {
    // 36-lane segments cross 32-lane subgroup boundaries next to one-lane
    // segments; a reduction must carry the total back to each first lane.
    return segmented_all_match_f32(LONG_AND_SINGLE, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_subgroup_edges_f32(ctx: WorkgroupContext) -> mat3x3f {
    // Segments that end or start on 32-lane boundaries, and one-lane segments
    // on a 128-lane block's last lane.
    return segmented_all_match_f32(SUBGROUP_EDGES, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_out_of_order_subgroups_use_workgroup_path_f32(ctx: WorkgroupContext) -> mat3x3f {
    // With `subgroups`, report every lane one subgroup later than it is. The
    // functions must detect lanes out of `ctx.index` order and take the
    // workgroup path. Wrapping keeps the shifted IDs distinct and below
    // `WORKGROUP_SIZE`. Later calls with the true context stay on that path.
    let lane = ctx.index;
    var shifted = ctx;
    @if(subgroups) {
        shifted.subgroup_id = (ctx.subgroup_id + 1u) % WORKGROUP_SIZE;
    }
    // A one-lane workgroup returns before touching scratch.
    let workgroup_path = segmented_rewrites_probe(lane, shifted) | (WORKGROUP_SIZE == 1u);
    let forced = segmented_all_match_f32(LONG_AND_SINGLE, shifted);
    let after = segmented_all_match_f32(SUBGROUP_EDGES, ctx);
    // Each entry is `1.0` only when both calls matched and the path was the workgroup's.
    let path = f32(workgroup_path);
    return mat3x3f(
            forced[0] * after[0] * path,
            forced[1] * after[1] * path,
            forced[2] * after[2] * path,
        );
}

// Returns the input of `lane` for `pattern`, before identity lanes are applied:
// `0` ascending, `1` descending, `2` negated ascending.
// Ascending values let a minimum leak in from an earlier segment, and
// descending values a maximum.
fn input_i32(pattern: u32, lane: u32) -> i32 {
    switch pattern {
        case 0u { return i32(lane + 1u); }
        case 2u { return -i32(lane + 1u); }
        default { return i32(WORKGROUP_SIZE - lane); }
    }
}

// Returns the value `lane` passes to the sum functions for `pattern`.
fn value_sum_i32(pattern: u32, lane: u32) -> i32 {
    return select(input_i32(pattern, lane), 0i, passes_identity(lane));
}

// Returns the sum of the values of lanes `low` up to, but not including,
// `high`, or the identity when the range is empty.
fn expected_sum_i32(pattern: u32, low: u32, high: u32) -> i32 {
    var result = 0i;
    for(var j = low; j < high; j += 1u) {
        let value = value_sum_i32(pattern, j);

        result += value;
    }
    return result;
}

// Runs the inclusive scan, exclusive scan and reduction for `arrangement` and
// `pattern`, and checks each lane against the loops above. All lanes must call.
fn segmented_sum_matches_i32(arrangement: u32, pattern: u32, ctx: WorkgroupContext) -> vec3<bool> {
    let lane = ctx.index;
    let value = value_sum_i32(pattern, lane);
    let flag = starts(arrangement, lane);
    let inclusive = segmented_inclusive_scan_sum_i32(value, flag, ctx);
    let exclusive = segmented_exclusive_scan_sum_i32(value, flag, ctx);
    let total = segmented_reduce_sum_i32(value, flag, ctx);
    let first = first_lane(arrangement, lane);
    return vec3(
            inclusive == expected_sum_i32(pattern, first, lane + 1u),
            exclusive == expected_sum_i32(pattern, first, lane),
            total == expected_sum_i32(pattern, first, end_lane(arrangement, lane)),
        );
}

// Returns the value `lane` passes to the min functions for `pattern`.
fn value_min_i32(pattern: u32, lane: u32) -> i32 {
    return select(input_i32(pattern, lane), 2147483647i, passes_identity(lane));
}

// Returns the min of the values of lanes `low` up to, but not including,
// `high`, or the identity when the range is empty.
fn expected_min_i32(pattern: u32, low: u32, high: u32) -> i32 {
    var result = 2147483647i;
    for(var j = low; j < high; j += 1u) {
        let value = value_min_i32(pattern, j);

        result = min(result, value);
    }
    return result;
}

// Runs the inclusive scan, exclusive scan and reduction for `arrangement` and
// `pattern`, and checks each lane against the loops above. All lanes must call.
fn segmented_min_matches_i32(arrangement: u32, pattern: u32, ctx: WorkgroupContext) -> vec3<bool> {
    let lane = ctx.index;
    let value = value_min_i32(pattern, lane);
    let flag = starts(arrangement, lane);
    let inclusive = segmented_inclusive_scan_min_i32(value, flag, ctx);
    let exclusive = segmented_exclusive_scan_min_i32(value, flag, ctx);
    let total = segmented_reduce_min_i32(value, flag, ctx);
    let first = first_lane(arrangement, lane);
    return vec3(
            inclusive == expected_min_i32(pattern, first, lane + 1u),
            exclusive == expected_min_i32(pattern, first, lane),
            total == expected_min_i32(pattern, first, end_lane(arrangement, lane)),
        );
}

// Returns the value `lane` passes to the max functions for `pattern`.
fn value_max_i32(pattern: u32, lane: u32) -> i32 {
    return select(input_i32(pattern, lane), (-2147483647i - 1i), passes_identity(lane));
}

// Returns the max of the values of lanes `low` up to, but not including,
// `high`, or the identity when the range is empty.
fn expected_max_i32(pattern: u32, low: u32, high: u32) -> i32 {
    var result = (-2147483647i - 1i);
    for(var j = low; j < high; j += 1u) {
        let value = value_max_i32(pattern, j);

        result = max(result, value);
    }
    return result;
}

// Runs the inclusive scan, exclusive scan and reduction for `arrangement` and
// `pattern`, and checks each lane against the loops above. All lanes must call.
fn segmented_max_matches_i32(arrangement: u32, pattern: u32, ctx: WorkgroupContext) -> vec3<bool> {
    let lane = ctx.index;
    let value = value_max_i32(pattern, lane);
    let flag = starts(arrangement, lane);
    let inclusive = segmented_inclusive_scan_max_i32(value, flag, ctx);
    let exclusive = segmented_exclusive_scan_max_i32(value, flag, ctx);
    let total = segmented_reduce_max_i32(value, flag, ctx);
    let first = first_lane(arrangement, lane);
    return vec3(
            inclusive == expected_max_i32(pattern, first, lane + 1u),
            exclusive == expected_max_i32(pattern, first, lane),
            total == expected_max_i32(pattern, first, end_lane(arrangement, lane)),
        );
}

// Checks sums, minimums and maximums for `arrangement` with every input pattern.
// Each row is one operation; each column is the inclusive scan, exclusive scan
// and reduction. Every call is made from every lane.
fn segmented_all_match_i32(arrangement: u32, ctx: WorkgroupContext) -> mat3x3f {
    var sums = segmented_sum_matches_i32(arrangement, 0u, ctx);
    var mins = segmented_min_matches_i32(arrangement, 0u, ctx);
    var maxes = segmented_max_matches_i32(arrangement, 1u, ctx);
    // The opposite directions put each segment's extreme on its last lane.
    mins &= segmented_min_matches_i32(arrangement, 1u, ctx);
    maxes &= segmented_max_matches_i32(arrangement, 0u, ctx);

    sums &= segmented_sum_matches_i32(arrangement, 2u, ctx);
    mins &= segmented_min_matches_i32(arrangement, 2u, ctx);
    maxes &= segmented_max_matches_i32(arrangement, 2u, ctx);

    return mat3x3f(
            vec3f(sums),
            vec3f(mins),
            vec3f(maxes),
        );
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_one_segment_i32(ctx: WorkgroupContext) -> mat3x3f {
    // No lane passes `true`, so lane `0` alone starts the only segment and the
    // results match the unsegmented scans and reductions.
    return segmented_all_match_i32(ONE_SEGMENT, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_every_lane_own_segment_i32(ctx: WorkgroupContext) -> mat3x3f {
    // Inclusive scans and reductions return each value unchanged, and
    // exclusive scans return the identity on every lane.
    return segmented_all_match_i32(EVERY_LANE, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_growing_lengths_i32(ctx: WorkgroupContext) -> mat3x3f {
    // Uneven segments, including one made only of identity values.
    return segmented_all_match_i32(GROWING, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_long_and_single_lane_i32(ctx: WorkgroupContext) -> mat3x3f {
    // 36-lane segments cross 32-lane subgroup boundaries next to one-lane
    // segments; a reduction must carry the total back to each first lane.
    return segmented_all_match_i32(LONG_AND_SINGLE, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_subgroup_edges_i32(ctx: WorkgroupContext) -> mat3x3f {
    // Segments that end or start on 32-lane boundaries, and one-lane segments
    // on a 128-lane block's last lane.
    return segmented_all_match_i32(SUBGROUP_EDGES, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_out_of_order_subgroups_use_workgroup_path_i32(ctx: WorkgroupContext) -> mat3x3f {
    // With `subgroups`, report every lane one subgroup later than it is. The
    // functions must detect lanes out of `ctx.index` order and take the
    // workgroup path. Wrapping keeps the shifted IDs distinct and below
    // `WORKGROUP_SIZE`. Later calls with the true context stay on that path.
    let lane = ctx.index;
    var shifted = ctx;
    @if(subgroups) {
        shifted.subgroup_id = (ctx.subgroup_id + 1u) % WORKGROUP_SIZE;
    }
    // A one-lane workgroup returns before touching scratch.
    let workgroup_path = segmented_rewrites_probe(lane, shifted) | (WORKGROUP_SIZE == 1u);
    let forced = segmented_all_match_i32(LONG_AND_SINGLE, shifted);
    let after = segmented_all_match_i32(SUBGROUP_EDGES, ctx);
    // Each entry is `1.0` only when both calls matched and the path was the workgroup's.
    let path = f32(workgroup_path);
    return mat3x3f(
            forced[0] * after[0] * path,
            forced[1] * after[1] * path,
            forced[2] * after[2] * path,
        );
}

// Returns the input of `lane` for `pattern`, before identity lanes are applied:
// `0` ascending, `1` descending.
// Ascending values let a minimum leak in from an earlier segment, and
// descending values a maximum.
fn input_u32(pattern: u32, lane: u32) -> u32 {
    switch pattern {
        case 0u { return u32(lane + 1u); }
        default { return u32(WORKGROUP_SIZE - lane); }
    }
}

// Returns the value `lane` passes to the sum functions for `pattern`.
fn value_sum_u32(pattern: u32, lane: u32) -> u32 {
    return select(input_u32(pattern, lane), 0u, passes_identity(lane));
}

// Returns the sum of the values of lanes `low` up to, but not including,
// `high`, or the identity when the range is empty.
fn expected_sum_u32(pattern: u32, low: u32, high: u32) -> u32 {
    var result = 0u;
    for(var j = low; j < high; j += 1u) {
        let value = value_sum_u32(pattern, j);

        result += value;
    }
    return result;
}

// Runs the inclusive scan, exclusive scan and reduction for `arrangement` and
// `pattern`, and checks each lane against the loops above. All lanes must call.
fn segmented_sum_matches_u32(arrangement: u32, pattern: u32, ctx: WorkgroupContext) -> vec3<bool> {
    let lane = ctx.index;
    let value = value_sum_u32(pattern, lane);
    let flag = starts(arrangement, lane);
    let inclusive = segmented_inclusive_scan_sum_u32(value, flag, ctx);
    let exclusive = segmented_exclusive_scan_sum_u32(value, flag, ctx);
    let total = segmented_reduce_sum_u32(value, flag, ctx);
    let first = first_lane(arrangement, lane);
    return vec3(
            inclusive == expected_sum_u32(pattern, first, lane + 1u),
            exclusive == expected_sum_u32(pattern, first, lane),
            total == expected_sum_u32(pattern, first, end_lane(arrangement, lane)),
        );
}

// Returns the value `lane` passes to the min functions for `pattern`.
fn value_min_u32(pattern: u32, lane: u32) -> u32 {
    return select(input_u32(pattern, lane), 4294967295u, passes_identity(lane));
}

// Returns the min of the values of lanes `low` up to, but not including,
// `high`, or the identity when the range is empty.
fn expected_min_u32(pattern: u32, low: u32, high: u32) -> u32 {
    var result = 4294967295u;
    for(var j = low; j < high; j += 1u) {
        let value = value_min_u32(pattern, j);

        result = min(result, value);
    }
    return result;
}

// Runs the inclusive scan, exclusive scan and reduction for `arrangement` and
// `pattern`, and checks each lane against the loops above. All lanes must call.
fn segmented_min_matches_u32(arrangement: u32, pattern: u32, ctx: WorkgroupContext) -> vec3<bool> {
    let lane = ctx.index;
    let value = value_min_u32(pattern, lane);
    let flag = starts(arrangement, lane);
    let inclusive = segmented_inclusive_scan_min_u32(value, flag, ctx);
    let exclusive = segmented_exclusive_scan_min_u32(value, flag, ctx);
    let total = segmented_reduce_min_u32(value, flag, ctx);
    let first = first_lane(arrangement, lane);
    return vec3(
            inclusive == expected_min_u32(pattern, first, lane + 1u),
            exclusive == expected_min_u32(pattern, first, lane),
            total == expected_min_u32(pattern, first, end_lane(arrangement, lane)),
        );
}

// Returns the value `lane` passes to the max functions for `pattern`.
fn value_max_u32(pattern: u32, lane: u32) -> u32 {
    return select(input_u32(pattern, lane), 0u, passes_identity(lane));
}

// Returns the max of the values of lanes `low` up to, but not including,
// `high`, or the identity when the range is empty.
fn expected_max_u32(pattern: u32, low: u32, high: u32) -> u32 {
    var result = 0u;
    for(var j = low; j < high; j += 1u) {
        let value = value_max_u32(pattern, j);

        result = max(result, value);
    }
    return result;
}

// Runs the inclusive scan, exclusive scan and reduction for `arrangement` and
// `pattern`, and checks each lane against the loops above. All lanes must call.
fn segmented_max_matches_u32(arrangement: u32, pattern: u32, ctx: WorkgroupContext) -> vec3<bool> {
    let lane = ctx.index;
    let value = value_max_u32(pattern, lane);
    let flag = starts(arrangement, lane);
    let inclusive = segmented_inclusive_scan_max_u32(value, flag, ctx);
    let exclusive = segmented_exclusive_scan_max_u32(value, flag, ctx);
    let total = segmented_reduce_max_u32(value, flag, ctx);
    let first = first_lane(arrangement, lane);
    return vec3(
            inclusive == expected_max_u32(pattern, first, lane + 1u),
            exclusive == expected_max_u32(pattern, first, lane),
            total == expected_max_u32(pattern, first, end_lane(arrangement, lane)),
        );
}

// Checks sums, minimums and maximums for `arrangement` with every input pattern.
// Each row is one operation; each column is the inclusive scan, exclusive scan
// and reduction. Every call is made from every lane.
fn segmented_all_match_u32(arrangement: u32, ctx: WorkgroupContext) -> mat3x3f {
    var sums = segmented_sum_matches_u32(arrangement, 0u, ctx);
    var mins = segmented_min_matches_u32(arrangement, 0u, ctx);
    var maxes = segmented_max_matches_u32(arrangement, 1u, ctx);
    // The opposite directions put each segment's extreme on its last lane.
    mins &= segmented_min_matches_u32(arrangement, 1u, ctx);
    maxes &= segmented_max_matches_u32(arrangement, 0u, ctx);

    return mat3x3f(
            vec3f(sums),
            vec3f(mins),
            vec3f(maxes),
        );
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_one_segment_u32(ctx: WorkgroupContext) -> mat3x3f {
    // No lane passes `true`, so lane `0` alone starts the only segment and the
    // results match the unsegmented scans and reductions.
    return segmented_all_match_u32(ONE_SEGMENT, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_every_lane_own_segment_u32(ctx: WorkgroupContext) -> mat3x3f {
    // Inclusive scans and reductions return each value unchanged, and
    // exclusive scans return the identity on every lane.
    return segmented_all_match_u32(EVERY_LANE, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_growing_lengths_u32(ctx: WorkgroupContext) -> mat3x3f {
    // Uneven segments, including one made only of identity values.
    return segmented_all_match_u32(GROWING, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_long_and_single_lane_u32(ctx: WorkgroupContext) -> mat3x3f {
    // 36-lane segments cross 32-lane subgroup boundaries next to one-lane
    // segments; a reduction must carry the total back to each first lane.
    return segmented_all_match_u32(LONG_AND_SINGLE, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_subgroup_edges_u32(ctx: WorkgroupContext) -> mat3x3f {
    // Segments that end or start on 32-lane boundaries, and one-lane segments
    // on a 128-lane block's last lane.
    return segmented_all_match_u32(SUBGROUP_EDGES, ctx);
}

@expects(
    mat3x3f(
        vec3f(1.0),
        vec3f(1.0),
        vec3f(1.0),
    ),
)
fn test_segmented_out_of_order_subgroups_use_workgroup_path_u32(ctx: WorkgroupContext) -> mat3x3f {
    // With `subgroups`, report every lane one subgroup later than it is. The
    // functions must detect lanes out of `ctx.index` order and take the
    // workgroup path. Wrapping keeps the shifted IDs distinct and below
    // `WORKGROUP_SIZE`. Later calls with the true context stay on that path.
    let lane = ctx.index;
    var shifted = ctx;
    @if(subgroups) {
        shifted.subgroup_id = (ctx.subgroup_id + 1u) % WORKGROUP_SIZE;
    }
    // A one-lane workgroup returns before touching scratch.
    let workgroup_path = segmented_rewrites_probe(lane, shifted) | (WORKGROUP_SIZE == 1u);
    let forced = segmented_all_match_u32(LONG_AND_SINGLE, shifted);
    let after = segmented_all_match_u32(SUBGROUP_EDGES, ctx);
    // Each entry is `1.0` only when both calls matched and the path was the workgroup's.
    let path = f32(workgroup_path);
    return mat3x3f(
            forced[0] * after[0] * path,
            forced[1] * after[1] * path,
            forced[2] * after[2] * path,
        );
}

// Fills `ordinary scratch` with a marker, runs `segmented_inclusive_scan_sum_u32`
// with `scan_ctx`, and returns whether slot `ceil(WORKGROUP_SIZE / 4)` changed.
// The scan's results are checked elsewhere.
//
// The workgroup path writes every slot. The subgroup path writes one slot per
// subgroup from slot `0`, and one per subgroup down from the last slot. Lanes in
// `ctx.index` order use at most `ceil(WORKGROUP_SIZE / 4)` subgroups, so the
// probe keeps its marker on the subgroup path in a workgroup of 3 or more lanes.
fn segmented_rewrites_probe(lane: u32, scan_ctx: WorkgroupContext) -> bool {
    let marker = 0xa5a5a5a5u;
    scratch[lane] = marker;
    workgroupBarrier();
    _ = segmented_inclusive_scan_sum_u32(1u, starts(GROWING, lane), scan_ctx);
    let probe = min((WORKGROUP_SIZE + 3u) / 4u, WORKGROUP_SIZE - 1u);
    let rewritten = scratch[probe] != marker;
    workgroupBarrier();
    return rewritten;
}

// The builtins of `WorkgroupContext`, plus each lane's ID within its subgroup,
// which the segmented functions don't read.
struct LayoutContext {
    @builtin(local_invocation_index) index: u32,
    @if(subgroups)
    @builtin(subgroup_id) subgroup_id: u32,
    @if(subgroups)
    @builtin(num_subgroups) num_subgroups: u32,
    @if(subgroups)
    @builtin(subgroup_size) subgroup_size: u32,
    @if(subgroups)
    @builtin(subgroup_invocation_id) subgroup_invocation_id: u32,
}

@expects(true)
fn test_segmented_uses_subgroups_when_lanes_are_in_order(ids: LayoutContext) -> bool {
    // The segmented functions must take the subgroup path exactly when every
    // lane's `subgroup_invocation_id` places it at its `ctx.index`, as on Apple
    // M1 Max, and still return correct results.
    let lane = ids.index;
    @if(!subgroups)
    let ctx = WorkgroupContext(ids.index);
    @if(subgroups)
    let ctx = WorkgroupContext(ids.index, ids.subgroup_id, ids.num_subgroups, ids.subgroup_size);
    var out_of_order = 0u;
    @if(subgroups) {
        let position = ids.subgroup_id * ids.subgroup_size + ids.subgroup_invocation_id;
        out_of_order = select(0u, 1u, position != lane);
    }
    var expect_workgroup_path = WORKGROUP_SIZE > 1u;
    @if(subgroups) {
        expect_workgroup_path = (WORKGROUP_SIZE > 1u) & (reduce_sum_u32(out_of_order, ctx) > 0u);
    }
    let workgroup_path = segmented_rewrites_probe(lane, ctx);
    let matches = segmented_all_match_u32(SUBGROUP_EDGES, ctx);
    let correct = all(matches[0] == vec3f(1.0)) & all(matches[1] == vec3f(1.0))
        & all(matches[2] == vec3f(1.0));
    // With two lanes, the probe can't tell the paths apart.
    return ((workgroup_path == expect_workgroup_path) | (WORKGROUP_SIZE == 2u)) & correct;
}

@expects(vec2<bool>(true))
fn test_segmented_sum_total_u32(ctx: WorkgroupContext) -> vec2<bool> {
    // Segments of 1, 2, 3, ... lanes give each lane its own expected values.
    let lane = ctx.index;
    let value = value_sum_u32(0u, lane);
    let result = segmented_inclusive_scan_sum_total_u32(value, starts(GROWING, lane), ctx);
    let first = first_lane(GROWING, lane);
    return vec2(
            result.through == expected_sum_u32(0u, first, lane + 1u),
            result.total == expected_sum_u32(0u, first, end_lane(GROWING, lane)),
        );
}

@expects(vec4<bool>(true))
fn test_segmented_sequential_calls_reuse_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    // Segmented calls share `ordinary scratch` with other collectives. The second
    // segmented call scans the first call's results.
    let lane = ctx.index;
    let flag = starts(LONG_AND_SINGLE, lane);
    let first = first_lane(LONG_AND_SINGLE, lane);
    let rank = segmented_exclusive_scan_sum_u32(1u, flag, ctx);
    let count = reduce_sum_u32(1u, ctx);
    let lengths = segmented_reduce_sum_u32(rank + 1u, flag, ctx);
    let counted = inclusive_scan_sum_u32(1u, ctx);
    // `lengths` sums `1`, `2`, ... up to the segment's length `n`.
    let n = end_lane(LONG_AND_SINGLE, lane) - first;
    return vec4(
            rank == lane - first,
            count == WORKGROUP_SIZE,
            lengths == n * (n + 1u) / 2u,
            counted == lane + 1u,
        );
}

@expects(vec4<bool>(true))
fn test_segmented_sum_wraps_u32(ctx: WorkgroupContext) -> vec4<bool> {
    // Two-lane segments of `0xffffffff` then `2`, whose sum wraps to `1`. In
    // an odd-sized workgroup the last lane is a segment of its own.
    let lane = ctx.index;
    let second = (lane & 1u) == 1u;
    let alone = !second && lane + 1u == WORKGROUP_SIZE;
    let value = select(4294967295u, 2u, second);
    let inclusive = segmented_inclusive_scan_sum_u32(value, !second, ctx);
    let exclusive = segmented_exclusive_scan_sum_u32(value, !second, ctx);
    let total = segmented_reduce_sum_u32(value, !second, ctx);
    let both = segmented_inclusive_scan_sum_total_u32(value, !second, ctx);
    let expected_through = select(4294967295u, 1u, second);
    let expected_total = select(1u, 4294967295u, alone);
    return vec4(
            inclusive == expected_through,
            exclusive == select(0u, 4294967295u, second),
            total == expected_total,
            (both.through == expected_through) & (both.total == expected_total),
        );
}

@expects(vec3<bool>(true))
fn test_segmented_sum_wraps_i32(ctx: WorkgroupContext) -> vec3<bool> {
    // Two-lane segments that wrap past either end: `2147483647` then `1` gives
    // the smallest `i32`, and the smallest `i32` then `-1` gives the largest.
    // The two kinds alternate. In an odd-sized workgroup the last lane is a
    // segment of its own.
    let lane = ctx.index;
    let second = (lane & 1u) == 1u;
    let alone = !second && lane + 1u == WORKGROUP_SIZE;
    let upward = (lane & 2u) == 0u;
    let first_value = select(-2147483647i - 1i, 2147483647i, upward);
    let value = select(first_value, select(-1i, 1i, upward), second);
    let wrapped = select(2147483647i, -2147483647i - 1i, upward);
    let inclusive = segmented_inclusive_scan_sum_i32(value, !second, ctx);
    let exclusive = segmented_exclusive_scan_sum_i32(value, !second, ctx);
    let total = segmented_reduce_sum_i32(value, !second, ctx);
    return vec3(
            inclusive == select(first_value, wrapped, second),
            exclusive == select(0i, first_value, second),
            total == select(wrapped, first_value, alone),
        );
}

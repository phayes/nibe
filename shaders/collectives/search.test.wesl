// Generated from src/shaders/collectives/search.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    SCRATCH_SIZE,
    scratch,
    scratch_acquire,
    scratch_max_missing,
    scratch_release
};
import workgroup::arena::allocation_ok;
import nibe_gpu::collections::search::{
    sorted_search_begin,
    sorted_search_done,
    sorted_search_result
};
import nibe_gpu::collectives::search::{
    workgroup_search_lower_step_f32,
    workgroup_search_lower_step_i32,
    workgroup_search_lower_step_u32,
    workgroup_search_probe,
    workgroup_search_step,
    workgroup_search_upper_step_f32,
    workgroup_search_upper_step_i32,
    workgroup_search_upper_step_u32
};

// The most rounds a test loop runs, so that a search that never finishes
// produces a bounded test failure. Every search here needs far fewer.
const ROUND_LIMIT = 64u;

// What a search loop saw: its result, how many rounds it took, whether every
// probe on this lane was inside the searched range, and whether it finished
// within `ROUND_LIMIT` rounds.
struct Outcome {
    result: u32,
    rounds: u32,
    in_range: bool,
    finished: bool,
}

// Returns the most rounds the module promises for `count` keys: the number of
// base-`WORKGROUP_SIZE + 1` digits of `count`, the smallest `k` with
// `(WORKGROUP_SIZE + 1)^k > count`.
fn round_bound(count: u32) -> u32 {
    var rest = count;
    var digits = 0u;
    while rest > 0u {
        rest /= WORKGROUP_SIZE + 1u;
        digits++;
    }
    return digits;
}

// Checks an outcome over `count` keys against the expected result: the result
// of a finished search, that every probe stayed in range, and that the round
// count is within the bound and nonzero exactly when there are keys.
fn checked(outcome: Outcome, expected: u32, count: u32) -> vec3<bool> {
    return vec3(
            outcome.finished && outcome.result == expected,
            outcome.in_range,
            outcome.rounds <= round_bound(count) && (outcome.rounds > 0u) == (count > 0u),
        );
}

// Searches the keys `i / 3`, where each value repeats three times, for the
// lower bound of `value` in `[start, end)`.
fn thirds_lower(start: u32, end: u32, value: u32, ctx: WorkgroupContext) -> Outcome {
    var search = sorted_search_begin(start, end);
    var rounds = 0u;
    var in_range = true;
    while !sorted_search_done(search) && rounds < ROUND_LIMIT {
        let at = workgroup_search_probe(search, ctx);
        in_range &= start <= at && at < end;
        search = workgroup_search_lower_step_u32(search, at / 3u, value, ctx);
        rounds++;
    }
    return Outcome(sorted_search_result(search), rounds, in_range, sorted_search_done(search));
}

// Searches the keys `i / 3`, where each value repeats three times, for the
// upper bound of `value` in `[start, end)`.
fn thirds_upper(start: u32, end: u32, value: u32, ctx: WorkgroupContext) -> Outcome {
    var search = sorted_search_begin(start, end);
    var rounds = 0u;
    var in_range = true;
    while !sorted_search_done(search) && rounds < ROUND_LIMIT {
        let at = workgroup_search_probe(search, ctx);
        in_range &= start <= at && at < end;
        search = workgroup_search_upper_step_u32(search, at / 3u, value, ctx);
        rounds++;
    }
    return Outcome(sorted_search_result(search), rounds, in_range, sorted_search_done(search));
}

// Searches the keys `i / width`, where each value repeats `width` times, for
// the lower bound of `value` in `[start, end)`.
fn runs_lower(start: u32, end: u32, width: u32, value: u32, ctx: WorkgroupContext) -> Outcome {
    var search = sorted_search_begin(start, end);
    var rounds = 0u;
    var in_range = true;
    while !sorted_search_done(search) && rounds < ROUND_LIMIT {
        let at = workgroup_search_probe(search, ctx);
        in_range &= start <= at && at < end;
        search = workgroup_search_lower_step_u32(search, at / width, value, ctx);
        rounds++;
    }
    return Outcome(sorted_search_result(search), rounds, in_range, sorted_search_done(search));
}

// Searches the keys `i / width`, where each value repeats `width` times, for
// the upper bound of `value` in `[start, end)`.
fn runs_upper(start: u32, end: u32, width: u32, value: u32, ctx: WorkgroupContext) -> Outcome {
    var search = sorted_search_begin(start, end);
    var rounds = 0u;
    var in_range = true;
    while !sorted_search_done(search) && rounds < ROUND_LIMIT {
        let at = workgroup_search_probe(search, ctx);
        in_range &= start <= at && at < end;
        search = workgroup_search_upper_step_u32(search, at / width, value, ctx);
        rounds++;
    }
    return Outcome(sorted_search_result(search), rounds, in_range, sorted_search_done(search));
}

// Returns the lower bound of `value` among the keys `i / 3` in `[start, end)`:
// the first multiple of three at or after `3 * value`, kept within the range.
// Requires `value <= 1431655764`, so that `3 * value + 3` doesn't overflow.
fn thirds_lower_expected(start: u32, end: u32, value: u32) -> u32 {
    return clamp(3u * value, start, end);
}

// Returns the upper bound of `value` among the keys `i / 3` in `[start, end)`.
fn thirds_upper_expected(start: u32, end: u32, value: u32) -> u32 {
    return clamp(3u * value + 3u, start, end);
}

@expects(vec3<bool>(true))
fn test_workgroup_search_empty_range_returns_start(ctx: WorkgroupContext) -> vec3<bool> {
    // An empty range is finished before any round.
    return checked(thirds_lower(5u, 5u, 1u, ctx), 5u, 0u);
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_workgroup_search_single_key(ctx: WorkgroupContext) -> array<bool, 6> {
    // Index `7` holds key `2`. A lower bound of `2` lands on it, of `3` passes it.
    let at_key = checked(thirds_lower(7u, 8u, 2u, ctx), 7u, 1u);
    let past_key = checked(thirds_lower(7u, 8u, 3u, ctx), 8u, 1u);
    return array(all(at_key), all(past_key), at_key.x, past_key.x, at_key.y, past_key.y);
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_workgroup_search_thirds_one_less_than_workgroup(ctx: WorkgroupContext) -> array<bool, 6> {
    let start = 0u;
    let end = WORKGROUP_SIZE - 1u;
    let count = end - start;
    // The key in the middle of the range, and keys below and above every key.
    let middle = (start + count / 2u) / 3u;
    let below = 0u;
    let above = end / 3u + 1u;
    let lower = checked(
            thirds_lower(start, end, middle, ctx),
            thirds_lower_expected(start, end, middle),
            count,
        );
    let upper = checked(
            thirds_upper(start, end, middle, ctx),
            thirds_upper_expected(start, end, middle),
            count,
        );
    let low = checked(thirds_lower(start, end, below, ctx), start, count);
    let low_upper = checked(
            thirds_upper(start, end, below, ctx),
            thirds_upper_expected(start, end, below),
            count,
        );
    let high = checked(thirds_lower(start, end, above, ctx), end, count);
    let high_upper = checked(thirds_upper(start, end, above, ctx), end, count);
    return array(all(lower), all(upper), all(low), all(low_upper), all(high), all(high_upper));
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_workgroup_search_thirds_workgroup(ctx: WorkgroupContext) -> array<bool, 6> {
    let start = 4u;
    let end = 4u + WORKGROUP_SIZE;
    let count = end - start;
    // The key in the middle of the range, and keys below and above every key.
    let middle = (start + count / 2u) / 3u;
    let below = 0u;
    let above = end / 3u + 1u;
    let lower = checked(
            thirds_lower(start, end, middle, ctx),
            thirds_lower_expected(start, end, middle),
            count,
        );
    let upper = checked(
            thirds_upper(start, end, middle, ctx),
            thirds_upper_expected(start, end, middle),
            count,
        );
    let low = checked(thirds_lower(start, end, below, ctx), start, count);
    let low_upper = checked(
            thirds_upper(start, end, below, ctx),
            thirds_upper_expected(start, end, below),
            count,
        );
    let high = checked(thirds_lower(start, end, above, ctx), end, count);
    let high_upper = checked(thirds_upper(start, end, above, ctx), end, count);
    return array(all(lower), all(upper), all(low), all(low_upper), all(high), all(high_upper));
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_workgroup_search_thirds_one_more_than_workgroup(ctx: WorkgroupContext) -> array<bool, 6> {
    let start = 9u;
    let end = 10u + WORKGROUP_SIZE;
    let count = end - start;
    // The key in the middle of the range, and keys below and above every key.
    let middle = (start + count / 2u) / 3u;
    let below = 0u;
    let above = end / 3u + 1u;
    let lower = checked(
            thirds_lower(start, end, middle, ctx),
            thirds_lower_expected(start, end, middle),
            count,
        );
    let upper = checked(
            thirds_upper(start, end, middle, ctx),
            thirds_upper_expected(start, end, middle),
            count,
        );
    let low = checked(thirds_lower(start, end, below, ctx), start, count);
    let low_upper = checked(
            thirds_upper(start, end, below, ctx),
            thirds_upper_expected(start, end, below),
            count,
        );
    let high = checked(thirds_lower(start, end, above, ctx), end, count);
    let high_upper = checked(thirds_upper(start, end, above, ctx), end, count);
    return array(all(lower), all(upper), all(low), all(low_upper), all(high), all(high_upper));
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_workgroup_search_thirds_two_workgroups_and_three(ctx: WorkgroupContext) -> array<bool, 6> {
    let start = 11u;
    let end = 14u + 2u * WORKGROUP_SIZE;
    let count = end - start;
    // The key in the middle of the range, and keys below and above every key.
    let middle = (start + count / 2u) / 3u;
    let below = 0u;
    let above = end / 3u + 1u;
    let lower = checked(
            thirds_lower(start, end, middle, ctx),
            thirds_lower_expected(start, end, middle),
            count,
        );
    let upper = checked(
            thirds_upper(start, end, middle, ctx),
            thirds_upper_expected(start, end, middle),
            count,
        );
    let low = checked(thirds_lower(start, end, below, ctx), start, count);
    let low_upper = checked(
            thirds_upper(start, end, below, ctx),
            thirds_upper_expected(start, end, below),
            count,
        );
    let high = checked(thirds_lower(start, end, above, ctx), end, count);
    let high_upper = checked(thirds_upper(start, end, above, ctx), end, count);
    return array(all(lower), all(upper), all(low), all(low_upper), all(high), all(high_upper));
}

@expects(array<bool, 6>(true, true, true, true, true, true))
fn test_workgroup_search_thirds_a_million_keys(ctx: WorkgroupContext) -> array<bool, 6> {
    let start = 17u;
    let end = 1000017u;
    let count = end - start;
    // The key in the middle of the range, and keys below and above every key.
    let middle = (start + count / 2u) / 3u;
    let below = 0u;
    let above = end / 3u + 1u;
    let lower = checked(
            thirds_lower(start, end, middle, ctx),
            thirds_lower_expected(start, end, middle),
            count,
        );
    let upper = checked(
            thirds_upper(start, end, middle, ctx),
            thirds_upper_expected(start, end, middle),
            count,
        );
    let low = checked(thirds_lower(start, end, below, ctx), start, count);
    let low_upper = checked(
            thirds_upper(start, end, below, ctx),
            thirds_upper_expected(start, end, below),
            count,
        );
    let high = checked(thirds_lower(start, end, above, ctx), end, count);
    let high_upper = checked(thirds_upper(start, end, above, ctx), end, count);
    return array(all(lower), all(upper), all(low), all(low_upper), all(high), all(high_upper));
}

@expects(vec2<bool>(true))
fn test_workgroup_search_thirds_every_value(ctx: WorkgroupContext) -> vec2<bool> {
    // Search a range of `WORKGROUP_SIZE + 5` keys, which takes two rounds, for
    // every value from below the first key to past the last, with both bounds,
    // back to back.
    let start = 3u;
    let end = 8u + WORKGROUP_SIZE;
    var lower_ok = true;
    var upper_ok = true;
    for(var value = 0u; value <= end / 3u + 1u; value++) {
        lower_ok &= all(
                checked(
                    thirds_lower(start, end, value, ctx),
                    thirds_lower_expected(start, end, value),
                    end - start,
                ),
            );
        upper_ok &= all(
                checked(
                    thirds_upper(start, end, value, ctx),
                    thirds_upper_expected(start, end, value),
                    end - start,
                ),
            );
    }
    return vec2(lower_ok, upper_ok);
}

@expects(array<bool, 4>(true, true, true, true))
fn test_workgroup_search_near_largest_index(ctx: WorkgroupContext) -> array<bool, 4> {
    // The range ends at `4294967295`, the largest possible `end`. Key `i / 3`
    // first reaches `1431654400` at index `4294963200` (`0xfffff000`). The
    // last key, at `4294967294`, is `1431655764`, so a lower bound of
    // `1431655765` and an upper bound of `1431655764` both return `end`.
    let start = 4294901760u;
    let end = 4294967295u;
    let count = 65535u;
    return array(
            all(checked(thirds_lower(start, end, 1431654400u, ctx), 4294963200u, count)),
            all(checked(thirds_upper(start, end, 1431654400u, ctx), 4294963203u, count)),
            all(checked(thirds_lower(start, end, 1431655765u, ctx), end, count)),
            all(checked(thirds_upper(start, end, 1431655764u, ctx), end, count)),
        );
}

@expects(vec2<bool>(true))
fn test_workgroup_search_whole_index_range(ctx: WorkgroupContext) -> vec2<bool> {
    // Every index from `0` to `4294967294`: the widest range, whose window
    // arithmetic is closest to overflowing. Key `i / 3` first reaches
    // `1073741824` at index `3221225472`.
    let end = 4294967295u;
    return vec2(
            all(checked(thirds_lower(0u, end, 1073741824u, ctx), 3221225472u, end)),
            all(checked(thirds_upper(0u, end, 1073741824u, ctx), 3221225475u, end)),
        );
}

@expects(array<bool, 4>(true, true, true, true))
fn test_workgroup_search_long_runs_of_equal_keys(ctx: WorkgroupContext) -> array<bool, 4> {
    // Keys `i / 1000` repeat each value a thousand times, more than a round's
    // window holds, so a run of equal keys spans several probes. Key `500`
    // fills indices `500000` to `500999`.
    let thousands_lower = checked(runs_lower(0u, 1000000u, 1000u, 500u, ctx), 500000u, 1000000u);
    let thousands_upper = checked(runs_upper(0u, 1000000u, 1000u, 500u, ctx), 501000u, 1000000u);
    // Keys `i / 4294967295` are all `0`, so every key equals the value: the
    // lower bound is `start` and the upper bound is `end`.
    let start = 3u;
    let end = 5u + 5u * WORKGROUP_SIZE;
    let equal_lower = checked(runs_lower(start, end, 4294967295u, 0u, ctx), start, end - start);
    let equal_upper = checked(runs_upper(start, end, 4294967295u, 0u, ctx), end, end - start);
    return array(all(thousands_lower), all(thousands_upper), all(equal_lower), all(equal_upper));
}

@expects(vec3<bool>(true))
fn test_workgroup_search_probe_literal_positions(ctx: WorkgroupContext) -> vec3<bool> {
    // Probes for indices `100` to `129` (30 keys) and `40` to `44` (5 keys),
    // written out by hand for 3, 7 and 8 lanes. Other sizes are covered by
    // `test_workgroup_search_probe_layout_*`.
    //
    // - 3 lanes, 30 keys: runs of 7, 7, 7 and 6 around the probes.
    // - 3 lanes, 5 keys: runs of 1, 1, 0 and 0.
    // - 7 lanes, 30 keys: seven runs of 3, then one of 2.
    // - 8 lanes, 30 keys: four runs of 3, then five of 2.
    // - 7 or 8 lanes, 5 keys: each key once, then the last key repeated.
    let lane = ctx.index;
    let wide = workgroup_search_probe(sorted_search_begin(100u, 130u), ctx);
    let narrow = workgroup_search_probe(sorted_search_begin(40u, 45u), ctx);
    var three_wide = array<u32, 3>(107u, 115u, 123u);
    var three_narrow = array<u32, 3>(41u, 43u, 44u);
    var seven_wide = array<u32, 7>(103u, 107u, 111u, 115u, 119u, 123u, 127u);
    var eight_wide = array<u32, 8>(103u, 107u, 111u, 115u, 118u, 121u, 124u, 127u);
    var eight_narrow = array<u32, 8>(40u, 41u, 42u, 43u, 44u, 44u, 44u, 44u);
    let three_ok = wide == three_wide[min(lane, 2u)] && narrow == three_narrow[min(lane, 2u)];
    let seven_ok = wide == seven_wide[min(lane, 6u)] && narrow == eight_narrow[min(lane, 7u)];
    let eight_ok = wide == eight_wide[min(lane, 7u)] && narrow == eight_narrow[min(lane, 7u)];
    return vec3(
            WORKGROUP_SIZE != 3u || three_ok,
            WORKGROUP_SIZE != 7u || seven_ok,
            WORKGROUP_SIZE != 8u || eight_ok,
        );
}

// Returns whether this lane's probe for `[start, end)` meets the documented
// layout. Lanes publish their probes, then check their own against their
// neighbours: probing lanes have increasing indices, the runs of unprobed keys
// before each probe and after the last never grow and differ by at most one,
// and surplus lanes repeat the last probe.
fn probe_layout_ok(start: u32, end: u32, ctx: WorkgroupContext) -> bool {
    let lane = ctx.index;
    let at = workgroup_search_probe(sorted_search_begin(start, end), ctx);
    let region = scratch_acquire(WORKGROUP_SIZE, ctx);
    if !allocation_ok(region) {
        return false;
    }
    let first = region.first;
    scratch[first + lane] = at;
    workgroupBarrier();

    let probes = min(end - start, WORKGROUP_SIZE);
    let last = scratch[first + probes - 1u];
    // The run before probe `k` starts after probe `k - 1`, or at `start`.
    let first_run = scratch[first] - start;
    let previous = max(lane, 1u) - 1u;
    let run_start = select(start, scratch[first + previous] + 1u, lane > 0u);
    let previous_start = select(start, scratch[first + max(previous, 1u) - 1u] + 1u, previous > 0u);
    let previous_run = scratch[first + previous] - previous_start;
    var ok = start <= at && at < end;
    if lane < probes {
        ok &= at >= run_start;
        let run = at - run_start;
        ok &= run <= first_run && first_run - run <= 1u;
        ok &= lane == 0u || run <= previous_run;
        if lane == probes - 1u {
            // The run after the last probe ends at `end`.
            let tail = end - 1u - at;
            ok &= tail <= run && first_run - tail <= 1u;
        }
    } else {
        ok &= at == last;
    }
    workgroupBarrier();
    scratch_release(region, ctx);
    return ok;
}

@expects(true)
fn test_workgroup_search_probe_layout_wide(ctx: WorkgroupContext) -> bool {
    return probe_layout_ok(100u, 105u + 3u * WORKGROUP_SIZE, ctx);
}

@expects(true)
fn test_workgroup_search_probe_layout_narrow(ctx: WorkgroupContext) -> bool {
    return probe_layout_ok(40u, 40u + (WORKGROUP_SIZE + 1u) / 2u, ctx);
}

@expects(true)
fn test_workgroup_search_probe_layout_one_more_than_workgroup(ctx: WorkgroupContext) -> bool {
    return probe_layout_ok(7u, 8u + WORKGROUP_SIZE, ctx);
}

@expects(true)
fn test_workgroup_search_probe_layout_near_largest_index(ctx: WorkgroupContext) -> bool {
    return probe_layout_ok(4294967040u, 4294967295u, ctx);
}

// Searches the `i32` keys `i / 2 - 25` in `[0, 100)` for a bound of `value`.
fn halves_i32(value: i32, upper: bool, ctx: WorkgroupContext) -> u32 {
    var search = sorted_search_begin(0u, 100u);
    var rounds = 0u;
    while !sorted_search_done(search) && rounds < ROUND_LIMIT {
        rounds++;
        let key = i32(workgroup_search_probe(search, ctx) / 2u) - 25i;
        if upper {
            search = workgroup_search_upper_step_i32(search, key, value, ctx);
        } else {
            search = workgroup_search_lower_step_i32(search, key, value, ctx);
        }
    }
    // An unfinished search returns a value no test expects.
    return select(4294967295u, sorted_search_result(search), sorted_search_done(search));
}

@expects(array<u32, 6>(36u, 38u, 0u, 0u, 100u, 100u))
fn test_workgroup_search_i32_bounds(ctx: WorkgroupContext) -> array<u32, 6> {
    // Key `-7` sits at indices `36` and `37`. `-30` is below every key and `30`
    // above every key.
    return array(
            halves_i32(-7i, false, ctx),
            halves_i32(-7i, true, ctx),
            halves_i32(-30i, false, ctx),
            halves_i32(-30i, true, ctx),
            halves_i32(30i, false, ctx),
            halves_i32(30i, true, ctx),
        );
}

// Searches the `f32` keys `(i / 2) * 0.5 - 10` in `[0, 100)` for a bound of
// `value`. Every key is exact.
fn halves_f32(value: f32, upper: bool, ctx: WorkgroupContext) -> u32 {
    var search = sorted_search_begin(0u, 100u);
    var rounds = 0u;
    while !sorted_search_done(search) && rounds < ROUND_LIMIT {
        rounds++;
        let key = f32(workgroup_search_probe(search, ctx) / 2u) * 0.5 - 10.0;
        if upper {
            search = workgroup_search_upper_step_f32(search, key, value, ctx);
        } else {
            search = workgroup_search_lower_step_f32(search, key, value, ctx);
        }
    }
    // An unfinished search returns a value no test expects.
    return select(4294967295u, sorted_search_result(search), sorted_search_done(search));
}

@expects(array<u32, 6>(52u, 54u, 54u, 54u, 40u, 42u))
fn test_workgroup_search_f32_bounds(ctx: WorkgroupContext) -> array<u32, 6> {
    // Key `3.0` sits at indices `52` and `53`; `3.25` falls between keys. Key
    // `0.0` sits at `40` and `41`, and `-0.0` compares equal to it.
    return array(
            halves_f32(3.0, false, ctx),
            halves_f32(3.0, true, ctx),
            halves_f32(3.25, false, ctx),
            halves_f32(3.25, true, ctx),
            halves_f32(-0.0, false, ctx),
            halves_f32(-0.0, true, ctx),
        );
}

// Searches the descending keys `1000 - i / 2` in `[0, 300)` for the first key
// below `value`, or with `or_equal`, the first key at or below it.
fn descending(value: u32, or_equal: bool, ctx: WorkgroupContext) -> u32 {
    var search = sorted_search_begin(0u, 300u);
    var rounds = 0u;
    while !sorted_search_done(search) && rounds < ROUND_LIMIT {
        rounds++;
        let key = 1000u - workgroup_search_probe(search, ctx) / 2u;
        search = workgroup_search_step(search, select(key >= value, key > value, or_equal), ctx);
    }
    // An unfinished search returns a value no test expects.
    return select(4294967295u, sorted_search_result(search), sorted_search_done(search));
}

@expects(array<u32, 4>(20u, 22u, 0u, 300u))
fn test_workgroup_search_custom_descending(ctx: WorkgroupContext) -> array<u32, 4> {
    // Key `990` sits at indices `20` and `21`. Every key is at most `1000`,
    // and none is below `800`.
    return array(
            descending(990u, true, ctx),
            descending(990u, false, ctx),
            descending(1000u, true, ctx),
            descending(800u, false, ctx),
        );
}

@group(1) @binding(0)
var<storage, read_write> squares: array<u32>;

// Fills `squares` with the sorted keys `i * i / 7` for `i` below `2048`.
fn fill_squares(lane: u32) {
    for(var i = lane; i < 2048u; i += WORKGROUP_SIZE) {
        squares[i] = i * i / 7u;
    }
}

// Searches `squares` in `[start, end)` for a bound of `value`, as a caller would.
fn search_squares(start: u32, end: u32, value: u32, upper: bool, ctx: WorkgroupContext) -> u32 {
    var search = sorted_search_begin(start, end);
    var rounds = 0u;
    while !sorted_search_done(search) && rounds < ROUND_LIMIT {
        rounds++;
        let key = squares[workgroup_search_probe(search, ctx)];
        if upper {
            search = workgroup_search_upper_step_u32(search, key, value, ctx);
        } else {
            search = workgroup_search_lower_step_u32(search, key, value, ctx);
        }
    }
    // An unfinished search returns a value no test expects.
    return select(4294967295u, sorted_search_result(search), sorted_search_done(search));
}

@buffer(squares, 2048u, 0u)
@expects(array<u32, 6>(265u, 266u, 3u, 2048u, 300u, 400u))
@setup(fill_squares)
fn test_workgroup_search_storage_keys(ctx: WorkgroupContext) -> array<u32, 6> {
    // Key `10032` (`265 * 265 / 7`) is the first at or above `10000` and the
    // only one equal to `10032`. Keys `0` fill indices `0` to `2`. The largest
    // key is `598601`. In `[300, 400)` every key is above `10000`, and
    // `22857` (`400 * 400 / 7`) is just past the range.
    return array(
            search_squares(0u, 2048u, 10000u, false, ctx),
            search_squares(0u, 2048u, 10032u, true, ctx),
            search_squares(0u, 2048u, 0u, true, ctx),
            search_squares(0u, 2048u, 600000u, false, ctx),
            search_squares(300u, 400u, 10000u, false, ctx),
            search_squares(300u, 400u, 22857u, false, ctx),
        );
}

@expects(vec3<bool>(true))
fn test_workgroup_search_keeps_parent_scratch(ctx: WorkgroupContext) -> vec3<bool> {
    // A parent region stays live across a search of several rounds, which must
    // take its scratch after it. Each lane checks a word another lane wrote.
    let lane = ctx.index;
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + lane] = 7u * lane + 3u;
    workgroupBarrier();
    let found = thirds_lower(17u, 1000017u, 123457u, ctx);
    let other = (lane + 1u) % WORKGROUP_SIZE;
    let parent_kept = allocation_ok(parent) && scratch[parent.first + other] == 7u * other + 3u;
    workgroupBarrier();
    scratch_release(parent, ctx);
    return vec3(
            all(checked(found, 370371u, 1000000u)),
            parent_kept,
            scratch_max_missing(ctx) == 0u,
        );
}

@expects(vec3<bool>(true))
@pipeline_override(SCRATCH_SIZE, 1u)
fn test_workgroup_search_exhaustion_still_ends_in_range(ctx: WorkgroupContext) -> vec3<bool> {
    // One scratch word is enough only for a single lane. Otherwise every round
    // fails to count, and the search must still finish with probes and the
    // result in range, and record the missing words.
    let start = 17u;
    let end = 1000017u;
    var search = sorted_search_begin(start, end);
    var rounds = 0u;
    var in_range = true;
    while !sorted_search_done(search) && rounds < ROUND_LIMIT {
        let at = workgroup_search_probe(search, ctx);
        in_range &= start <= at && at < end;
        search = workgroup_search_lower_step_u32(search, at / 3u, 123457u, ctx);
        rounds++;
    }
    let finished = sorted_search_done(search);
    let result = sorted_search_result(search);
    let single = WORKGROUP_SIZE == 1u;
    return vec3(
            finished && in_range && start <= result && result <= end,
            !single || result == 370371u,
            scratch_max_missing(ctx) == select(WORKGROUP_SIZE - 1u, 0u, single),
        );
}

// Prototype: workgroup reductions that combine several values in one call.
//
// Each function is a workgroup collective with the same contract as the
// `nibe_gpu::collectives::reduce` functions it fuses: call from every lane, in
// workgroup-uniform control flow, passing the entry point's `WorkgroupContext`.
// Every lane receives the same, workgroup-uniform result. On scratch
// exhaustion a function returns a zero result; discard it if
// `scratch_max_missing(ctx)` is nonzero.
//
// The trees pair slot `lane` with slot `lane + remaining` and use the same
// subgroup built-ins as the library, so each component is combined in the same
// order as the separate library call would combine it.
//
// Scratch needed (free ordinary words):
//
// - `reduce_min_max_f32`, `reduce_sum_count_f32`: `2 * WORKGROUP_SIZE`;
// - `reduce_min_max_vec3f`: `6 * WORKGROUP_SIZE`, more than the default
//   `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE`;
// - `reduce_min_max_vec3f_two_trees`: `4 * WORKGROUP_SIZE`.

import nibe_gpu::workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import nibe_gpu::workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::workgroup::arena::ARENA_EXHAUSTED;

/// The minimum and maximum of all lanes' contributions.
struct MinMax_f32 {
    min: f32,
    max: f32,
}

/// The per-component minimum and maximum of all lanes' contributions.
struct MinMax_vec3f {
    min: vec3f,
    max: vec3f,
}

/// The sum of all lanes' values and the sum of their counts.
struct SumCount_f32 {
    sum: f32,
    count: u32,
}

// In workgroups of up to 128 lanes, lane `0` stores the subgroup count here
// for a workgroup-uniform read.
@if(subgroups)
var<workgroup> fused_count: u32;

// In larger workgroups, lane `0` stores a two-word result here (padded to four
// words) for a workgroup-uniform read.
@if(subgroups)
var<workgroup> fused_result: vec4<u32>;

// The same for a six-word result.
@if(subgroups)
var<workgroup> fused_wide_result: array<vec4<u32>, 2>;

// Reads three consecutive scratch words at `at` as a `vec3f`.
fn load_vec3f(at: u32) -> vec3f {
    return bitcast<vec3f>(vec3u(scratch[at], scratch[at + 1u], scratch[at + 2u]));
}

// Stores `v` in three consecutive scratch words at `at`.
fn store_vec3f(at: u32, v: vec3f) {
    let words = bitcast<vec3u>(v);
    scratch[at] = words.x;
    scratch[at + 1u] = words.y;
    scratch[at + 2u] = words.z;
}

// ---------------------------------------------------------------------------
// f32 minimum and maximum in one tree, two words per slot.

/// Returns the minimum and maximum of all lanes' `value` contributions.
/// No single value is neutral for both results, so lanes with no data must
/// pass a value some other lane also contributes.
/// Needs `2 * WORKGROUP_SIZE` free scratch words.
fn reduce_min_max_f32(value: f32, ctx: WorkgroupContext) -> MinMax_f32 {
    let first = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_f32();
    }
    let result = min_max_f32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn min_max_f32_scratch(value: f32, ctx: WorkgroupContext, first: u32) -> MinMax_f32 {
    require_workgroup_config();
    let lane = ctx.index;

    // Large workgroups: every subgroup combines all the partials.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(value);
            let partial_max = subgroupMax(value);
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + 2u * ctx.subgroup_id] = bitcast<u32>(partial_min);
                scratch[first + 2u * ctx.subgroup_id + 1u] = bitcast<u32>(partial_max);
            }
            workgroupBarrier();

            var upper_min = bitcast<f32>(0x7f7fffffu);
            var upper_max = -bitcast<f32>(0x7f7fffffu);
            for (var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                upper_min = min(bitcast<f32>(scratch[first + 2u * slot]), upper_min);
                upper_max = max(bitcast<f32>(scratch[first + 2u * slot + 1u]), upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            if lane == 0u {
                fused_result = vec4u(bitcast<u32>(total_min), bitcast<u32>(total_max), 0u, 0u);
            }
            let published = workgroupUniformLoad(&fused_result);
            workgroupBarrier();
            return MinMax_f32(bitcast<f32>(published.x), bitcast<f32>(published.y));
        }
    }

    // One slot per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(value);
        let partial_max = subgroupMax(value);
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + 2u * ctx.subgroup_id] = bitcast<u32>(partial_min);
            scratch[first + 2u * ctx.subgroup_id + 1u] = bitcast<u32>(partial_max);
        }
        if lane == 0u {
            fused_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + 2u * lane] = bitcast<u32>(value);
        scratch[first + 2u * lane + 1u] = bitcast<u32>(value);
    }

    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&fused_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Pairwise tree: slot `lane` takes slot `lane + remaining`.
    while remaining_count > 1u {
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = first + 2u * lane;
            let upper = first + 2u * (lane + remaining);
            let low_min = bitcast<f32>(scratch[lower]);
            let low_max = bitcast<f32>(scratch[lower + 1u]);
            let up_min = bitcast<f32>(scratch[upper]);
            let up_max = bitcast<f32>(scratch[upper + 1u]);
            scratch[lower] = bitcast<u32>(min(low_min, up_min));
            scratch[lower + 1u] = bitcast<u32>(max(low_max, up_max));
        }
        remaining_count = remaining;
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    let result = MinMax_f32(
        bitcast<f32>(workgroupUniformLoad(&scratch[first])),
        bitcast<f32>(workgroupUniformLoad(&scratch[first + 1u])),
    );
    workgroupBarrier();
    return result;
}

// ---------------------------------------------------------------------------
// vec3f minimum and maximum in one tree, six words per slot.

/// Returns the per-component minimum and maximum of all lanes' `value`
/// contributions. Needs `6 * WORKGROUP_SIZE` free scratch words, so
/// `SCRATCH_SIZE` must be raised above its default.
fn reduce_min_max_vec3f(value: vec3f, ctx: WorkgroupContext) -> MinMax_vec3f {
    let first = scratch_acquire(6u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_vec3f();
    }
    let result = min_max_vec3f_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn min_max_vec3f_scratch(value: vec3f, ctx: WorkgroupContext, first: u32) -> MinMax_vec3f {
    require_workgroup_config();
    let lane = ctx.index;

    // Large workgroups: every subgroup combines all the partials.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(value);
            let partial_max = subgroupMax(value);
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                store_vec3f(first + 6u * ctx.subgroup_id, partial_min);
                store_vec3f(first + 6u * ctx.subgroup_id + 3u, partial_max);
            }
            workgroupBarrier();

            var upper_min = vec3f(bitcast<f32>(0x7f7fffffu));
            var upper_max = vec3f(-bitcast<f32>(0x7f7fffffu));
            for (var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                upper_min = min(load_vec3f(first + 6u * slot), upper_min);
                upper_max = max(load_vec3f(first + 6u * slot + 3u), upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            if lane == 0u {
                fused_wide_result = array<vec4u, 2>(
                    vec4u(bitcast<vec3u>(total_min), 0u),
                    vec4u(bitcast<vec3u>(total_max), 0u),
                );
            }
            let published = workgroupUniformLoad(&fused_wide_result);
            workgroupBarrier();
            return MinMax_vec3f(bitcast<vec3f>(published[0].xyz), bitcast<vec3f>(published[1].xyz));
        }
    }

    // One slot per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(value);
        let partial_max = subgroupMax(value);
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            store_vec3f(first + 6u * ctx.subgroup_id, partial_min);
            store_vec3f(first + 6u * ctx.subgroup_id + 3u, partial_max);
        }
        if lane == 0u {
            fused_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        store_vec3f(first + 6u * lane, value);
        store_vec3f(first + 6u * lane + 3u, value);
    }

    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&fused_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Pairwise tree: slot `lane` takes slot `lane + remaining`.
    while remaining_count > 1u {
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = first + 6u * lane;
            let upper = first + 6u * (lane + remaining);
            let low_min = load_vec3f(lower);
            let low_max = load_vec3f(lower + 3u);
            let up_min = load_vec3f(upper);
            let up_max = load_vec3f(upper + 3u);
            store_vec3f(lower, min(low_min, up_min));
            store_vec3f(lower + 3u, max(low_max, up_max));
        }
        remaining_count = remaining;
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // One uniform load per word, as the library's vector reductions do.
    let result = MinMax_vec3f(
        bitcast<vec3f>(
            vec3u(
                workgroupUniformLoad(&scratch[first]),
                workgroupUniformLoad(&scratch[first + 1u]),
                workgroupUniformLoad(&scratch[first + 2u]),
            ),
        ),
        bitcast<vec3f>(
            vec3u(
                workgroupUniformLoad(&scratch[first + 3u]),
                workgroupUniformLoad(&scratch[first + 4u]),
                workgroupUniformLoad(&scratch[first + 5u]),
            ),
        ),
    );
    workgroupBarrier();
    return result;
}

// ---------------------------------------------------------------------------
// vec3f minimum, then maximum, in one acquired region.

/// Returns the per-component minimum and maximum of all lanes' `value`
/// contributions by running a copy of the library's min tree and then of its
/// max tree in one region. Needs `4 * WORKGROUP_SIZE` free scratch words, as one library
/// vector reduction does.
fn reduce_min_max_vec3f_two_trees(value: vec3f, ctx: WorkgroupContext) -> MinMax_vec3f {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_vec3f();
    }
    // Each tree ends with a barrier after its last read, so the second may
    // overwrite the region at once.
    let low = min_vec3f_scratch(value, ctx, first);
    let high = max_vec3f_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return MinMax_vec3f(low, high);
}

// Stores `v` in four consecutive scratch words at `at`, the fourth zero, as the
// library's vector reductions do.
fn store_vec3f_padded(at: u32, v: vec3f) {
    let words = vec4u(bitcast<vec3u>(v), 0u);
    scratch[at] = words.x;
    scratch[at + 1u] = words.y;
    scratch[at + 2u] = words.z;
    scratch[at + 3u] = words.w;
}

// The body of the library's `reduce_min_vec3f_scratch`, which is not visible
// outside its package.
fn min_vec3f_scratch(value: vec3f, ctx: WorkgroupContext, first: u32) -> vec3f {
    require_workgroup_config();
    let lane = ctx.index;

    // Large workgroups: every subgroup combines all the partials.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                store_vec3f_padded(first + 4u * ctx.subgroup_id, partial);
            }
            workgroupBarrier();

            var upper = vec3f(bitcast<f32>(0x7f7fffffu));
            for (var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = load_vec3f(first + 4u * slot);
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            if lane == 0u {
                fused_result = vec4u(bitcast<vec3u>(total), 0u);
            }
            let published = bitcast<vec3f>(workgroupUniformLoad(&fused_result).xyz);
            workgroupBarrier();
            return published;
        }
    }

    // One slot per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            store_vec3f_padded(first + 4u * ctx.subgroup_id, partial);
        }
        if lane == 0u {
            fused_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        store_vec3f_padded(first + 4u * lane, value);
    }

    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&fused_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Pairwise tree: slot `lane` takes slot `lane + remaining`.
    while remaining_count > 1u {
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = load_vec3f(first + 4u * lane);
            let upper = load_vec3f(first + 4u * (lane + remaining));
            store_vec3f_padded(first + 4u * lane, min(lower, upper));
        }
        remaining_count = remaining;
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    let result = bitcast<vec3f>(
        vec3u(
            workgroupUniformLoad(&scratch[first]),
            workgroupUniformLoad(&scratch[first + 1u]),
            workgroupUniformLoad(&scratch[first + 2u]),
        ),
    );
    workgroupBarrier();
    return result;
}

// The body of the library's `reduce_max_vec3f_scratch`, which is not visible
// outside its package.
fn max_vec3f_scratch(value: vec3f, ctx: WorkgroupContext, first: u32) -> vec3f {
    require_workgroup_config();
    let lane = ctx.index;

    // Large workgroups: every subgroup combines all the partials.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                store_vec3f_padded(first + 4u * ctx.subgroup_id, partial);
            }
            workgroupBarrier();

            var upper = vec3f(-bitcast<f32>(0x7f7fffffu));
            for (var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = load_vec3f(first + 4u * slot);
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            if lane == 0u {
                fused_result = vec4u(bitcast<vec3u>(total), 0u);
            }
            let published = bitcast<vec3f>(workgroupUniformLoad(&fused_result).xyz);
            workgroupBarrier();
            return published;
        }
    }

    // One slot per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            store_vec3f_padded(first + 4u * ctx.subgroup_id, partial);
        }
        if lane == 0u {
            fused_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        store_vec3f_padded(first + 4u * lane, value);
    }

    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&fused_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Pairwise tree: slot `lane` takes slot `lane + remaining`.
    while remaining_count > 1u {
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = load_vec3f(first + 4u * lane);
            let upper = load_vec3f(first + 4u * (lane + remaining));
            store_vec3f_padded(first + 4u * lane, max(lower, upper));
        }
        remaining_count = remaining;
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    let result = bitcast<vec3f>(
        vec3u(
            workgroupUniformLoad(&scratch[first]),
            workgroupUniformLoad(&scratch[first + 1u]),
            workgroupUniformLoad(&scratch[first + 2u]),
        ),
    );
    workgroupBarrier();
    return result;
}

// ---------------------------------------------------------------------------
// f32 sum beside a u32 count in one tree, two words per slot.

/// Returns the sum of all lanes' `value` and the sum of their `count`.
/// Lanes with no data pass `0.0` and `0u`. Needs `2 * WORKGROUP_SIZE` free
/// scratch words.
fn reduce_sum_count_f32(value: f32, count: u32, ctx: WorkgroupContext) -> SumCount_f32 {
    let first = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return SumCount_f32();
    }
    let result = sum_count_f32_scratch(value, count, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn sum_count_f32_scratch(value: f32, count: u32, ctx: WorkgroupContext, first: u32) -> SumCount_f32 {
    require_workgroup_config();
    let lane = ctx.index;

    // Large workgroups: every subgroup combines all the partials.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_sum = subgroupAdd(value);
            let partial_count = subgroupAdd(count);
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + 2u * ctx.subgroup_id] = bitcast<u32>(partial_sum);
                scratch[first + 2u * ctx.subgroup_id + 1u] = partial_count;
            }
            workgroupBarrier();

            var upper_sum = 0.0;
            var upper_count = 0u;
            for (var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                upper_sum = bitcast<f32>(scratch[first + 2u * slot]) + upper_sum;
                upper_count = scratch[first + 2u * slot + 1u] + upper_count;
            }
            let total_sum = subgroupAdd(upper_sum);
            let total_count = subgroupAdd(upper_count);

            if lane == 0u {
                fused_result = vec4u(bitcast<u32>(total_sum), total_count, 0u, 0u);
            }
            let published = workgroupUniformLoad(&fused_result);
            workgroupBarrier();
            return SumCount_f32(bitcast<f32>(published.x), published.y);
        }
    }

    // One slot per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_sum = subgroupAdd(value);
        let partial_count = subgroupAdd(count);
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + 2u * ctx.subgroup_id] = bitcast<u32>(partial_sum);
            scratch[first + 2u * ctx.subgroup_id + 1u] = partial_count;
        }
        if lane == 0u {
            fused_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + 2u * lane] = bitcast<u32>(value);
        scratch[first + 2u * lane + 1u] = count;
    }

    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&fused_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Pairwise tree: slot `lane` takes slot `lane + remaining`.
    while remaining_count > 1u {
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = first + 2u * lane;
            let upper = first + 2u * (lane + remaining);
            let low_sum = bitcast<f32>(scratch[lower]);
            let up_sum = bitcast<f32>(scratch[upper]);
            scratch[lower] = bitcast<u32>(low_sum + up_sum);
            scratch[lower + 1u] = scratch[lower + 1u] + scratch[upper + 1u];
        }
        remaining_count = remaining;
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    let result = SumCount_f32(
        bitcast<f32>(workgroupUniformLoad(&scratch[first])),
        workgroupUniformLoad(&scratch[first + 1u]),
    );
    workgroupBarrier();
    return result;
}

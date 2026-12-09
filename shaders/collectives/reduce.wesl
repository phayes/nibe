// Generated from src/shaders/collectives/reduce.wesl.j2. Do not edit.
//! Combine one number from each invocation (lane) in a workgroup into one result.
//!
//! Sum, product, minimum, and maximum support `f32`, `i32`, and `u32`; bitwise
//! AND, OR, and XOR support `i32` and `u32`. Sum, minimum, and maximum also
//! support vectors of two to four components of these types, combining each
//! component separately. Every lane receives the same
//! result, and WGSL's uniformity analysis accepts it as workgroup-uniform. Use it
//! to control branches or loops that call more collectives, which require all
//! lanes to participate together.
//!
//! `reduce_argmin` and `reduce_argmax` take an index with each value, such as the
//! position of the lane's element in the caller's data, and return the winning
//! value with the lowest index passed alongside it, as a `ValueIndex`.
//!
//! `reduce_min_max` and `reduce_sum_count` combine two values from each lane in
//! one pass over the workgroup, in place of two separate calls.

import nibe_gpu::workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import nibe_gpu::workgroup::scratch::{
    scratch,
    scratch_acquire,
    scratch_release,
    scratch_try_acquire
};
import nibe_gpu::workgroup::arena::ARENA_EXHAUSTED;
import nibe_gpu::bits::float::ordered::{decode_ordered_f32, encode_ordered_f32};

// Lane `0` stores the subgroup count here for a workgroup-uniform read.
@if(subgroups)
var<workgroup> subgroup_count: u32;

// In larger workgroups, lane `0` stores the result bits here for a
// workgroup-uniform read.
@if(subgroups)
var<workgroup> subgroup_result: u32;

// The same for vector results, padded to four words, and for the key and index
// of an argmin or argmax.
// Two scalars reduced together, or the minimum and maximum of two-component
// vectors, share its four words.
@if(subgroups)
var<workgroup> subgroup_vector_result: vec4<u32>;

// The same for the minimum and maximum of three- and four-component vectors,
// each padded to four words.
@if(subgroups)
var<workgroup> subgroup_wide_result: array<vec4<u32>, 2>;

/// Returns the sum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0.0` from lanes with no data to contribute; they must still call.
///
/// Requires finite intermediate sums.
/// Floating-point results are order-dependent and may lose precision;
/// no fixed error bound is promised.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// The `subgroups` feature changes the order in which values are combined, so the
/// result may differ between settings.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_sum
/// @variant type=f32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_f32(value: f32, ctx: WorkgroupContext) -> f32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return f32();
    }
    let result = reduce_sum_f32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_f32_scratch(value: f32, ctx: WorkgroupContext, first: u32) -> f32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAdd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 0.0;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<f32>(scratch[first + slot]);
                upper = lower + upper;
            }
            let total = subgroupAdd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<f32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAdd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<f32>(scratch[first + lane]);
            let upper = bitcast<f32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(lower + upper);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<f32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0i` from lanes with no data to contribute; they must still call.
///
/// Integer sums wrap modulo 2^32.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_sum
/// @variant type=i32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_i32(value: i32, ctx: WorkgroupContext) -> i32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return i32();
    }
    let result = reduce_sum_i32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_i32_scratch(value: i32, ctx: WorkgroupContext, first: u32) -> i32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAdd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 0i;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<i32>(scratch[first + slot]);
                upper = lower + upper;
            }
            let total = subgroupAdd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<i32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAdd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<i32>(scratch[first + lane]);
            let upper = bitcast<i32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(lower + upper);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<i32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0u` from lanes with no data to contribute; they must still call.
///
/// Integer sums wrap modulo 2^32.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_sum
/// @variant type=u32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_u32(value: u32, ctx: WorkgroupContext) -> u32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return u32();
    }
    let result = reduce_sum_u32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_u32_scratch(value: u32, ctx: WorkgroupContext, first: u32) -> u32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAdd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 0u;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<u32>(scratch[first + slot]);
                upper = lower + upper;
            }
            let total = subgroupAdd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<u32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAdd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<u32>(scratch[first + lane]);
            let upper = bitcast<u32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(lower + upper);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<u32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec2f(0.0)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Requires finite intermediate sums.
/// Floating-point results are order-dependent and may lose precision;
/// no fixed error bound is promised.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// The `subgroups` feature changes the order in which values are combined, so the
/// result may differ between settings.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_sum
/// @variant type=vec2f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_vec2f(value: vec2f, ctx: WorkgroupContext) -> vec2f {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec2f();
    }
    let result = reduce_sum_vec2f_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_vec2f_scratch(value: vec2f, ctx: WorkgroupContext, first: u32) -> vec2f {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAdd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec2f(0.0);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec2f>(
                        vec2u(scratch[first + 4u * (slot) + 0u], scratch[first + 4u * (slot) + 1u]),
                    );
                upper = lower + upper;
            }
            let total = subgroupAdd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec2u>(total), 0u, 0u);
            }
            let published = bitcast<vec2f>(workgroupUniformLoad(&subgroup_vector_result).xy);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAdd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec2u>(value), 0u, 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec2f>(
                    vec2u(scratch[first + 4u * (lane) + 0u], scratch[first + 4u * (lane) + 1u]),
                );
            let upper = bitcast<vec2f>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec2u>(lower + upper), 0u, 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec2f>(
            vec2u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec2i(0i)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Integer sums wrap modulo 2^32.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_sum
/// @variant type=vec2i
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_vec2i(value: vec2i, ctx: WorkgroupContext) -> vec2i {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec2i();
    }
    let result = reduce_sum_vec2i_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_vec2i_scratch(value: vec2i, ctx: WorkgroupContext, first: u32) -> vec2i {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAdd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec2i(0i);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec2i>(
                        vec2u(scratch[first + 4u * (slot) + 0u], scratch[first + 4u * (slot) + 1u]),
                    );
                upper = lower + upper;
            }
            let total = subgroupAdd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec2u>(total), 0u, 0u);
            }
            let published = bitcast<vec2i>(workgroupUniformLoad(&subgroup_vector_result).xy);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAdd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec2u>(value), 0u, 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec2i>(
                    vec2u(scratch[first + 4u * (lane) + 0u], scratch[first + 4u * (lane) + 1u]),
                );
            let upper = bitcast<vec2i>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec2u>(lower + upper), 0u, 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec2i>(
            vec2u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec2u(0u)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Integer sums wrap modulo 2^32.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_sum
/// @variant type=vec2u
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_vec2u(value: vec2u, ctx: WorkgroupContext) -> vec2u {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec2u();
    }
    let result = reduce_sum_vec2u_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_vec2u_scratch(value: vec2u, ctx: WorkgroupContext, first: u32) -> vec2u {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAdd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec2u(0u);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec2u>(
                        vec2u(scratch[first + 4u * (slot) + 0u], scratch[first + 4u * (slot) + 1u]),
                    );
                upper = lower + upper;
            }
            let total = subgroupAdd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec2u>(total), 0u, 0u);
            }
            let published = bitcast<vec2u>(workgroupUniformLoad(&subgroup_vector_result).xy);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAdd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec2u>(value), 0u, 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec2u>(
                    vec2u(scratch[first + 4u * (lane) + 0u], scratch[first + 4u * (lane) + 1u]),
                );
            let upper = bitcast<vec2u>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec2u>(lower + upper), 0u, 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec2u>(
            vec2u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec3f(0.0)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Requires finite intermediate sums.
/// Floating-point results are order-dependent and may lose precision;
/// no fixed error bound is promised.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// The `subgroups` feature changes the order in which values are combined, so the
/// result may differ between settings.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_sum
/// @variant type=vec3f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_vec3f(value: vec3f, ctx: WorkgroupContext) -> vec3f {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec3f();
    }
    let result = reduce_sum_vec3f_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_vec3f_scratch(value: vec3f, ctx: WorkgroupContext, first: u32) -> vec3f {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAdd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec3u>(partial), 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec3f(0.0);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec3f>(
                        vec3u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                        ),
                    );
                upper = lower + upper;
            }
            let total = subgroupAdd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec3u>(total), 0u);
            }
            let published = bitcast<vec3f>(workgroupUniformLoad(&subgroup_vector_result).xyz);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAdd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec3u>(partial), 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec3u>(value), 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec3f>(
                    vec3u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                    ),
                );
            let upper = bitcast<vec3f>(
                    vec3u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec3u>(lower + upper), 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec3f>(
            vec3u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec3i(0i)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Integer sums wrap modulo 2^32.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_sum
/// @variant type=vec3i
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_vec3i(value: vec3i, ctx: WorkgroupContext) -> vec3i {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec3i();
    }
    let result = reduce_sum_vec3i_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_vec3i_scratch(value: vec3i, ctx: WorkgroupContext, first: u32) -> vec3i {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAdd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec3u>(partial), 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec3i(0i);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec3i>(
                        vec3u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                        ),
                    );
                upper = lower + upper;
            }
            let total = subgroupAdd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec3u>(total), 0u);
            }
            let published = bitcast<vec3i>(workgroupUniformLoad(&subgroup_vector_result).xyz);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAdd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec3u>(partial), 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec3u>(value), 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec3i>(
                    vec3u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                    ),
                );
            let upper = bitcast<vec3i>(
                    vec3u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec3u>(lower + upper), 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec3i>(
            vec3u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec3u(0u)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Integer sums wrap modulo 2^32.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_sum
/// @variant type=vec3u
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_vec3u(value: vec3u, ctx: WorkgroupContext) -> vec3u {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec3u();
    }
    let result = reduce_sum_vec3u_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_vec3u_scratch(value: vec3u, ctx: WorkgroupContext, first: u32) -> vec3u {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAdd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec3u>(partial), 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec3u(0u);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec3u>(
                        vec3u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                        ),
                    );
                upper = lower + upper;
            }
            let total = subgroupAdd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec3u>(total), 0u);
            }
            let published = bitcast<vec3u>(workgroupUniformLoad(&subgroup_vector_result).xyz);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAdd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec3u>(partial), 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec3u>(value), 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec3u>(
                    vec3u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                    ),
                );
            let upper = bitcast<vec3u>(
                    vec3u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec3u>(lower + upper), 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec3u>(
            vec3u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec4f(0.0)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Requires finite intermediate sums.
/// Floating-point results are order-dependent and may lose precision;
/// no fixed error bound is promised.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// The `subgroups` feature changes the order in which values are combined, so the
/// result may differ between settings.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_sum
/// @variant type=vec4f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_vec4f(value: vec4f, ctx: WorkgroupContext) -> vec4f {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec4f();
    }
    let result = reduce_sum_vec4f_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_vec4f_scratch(value: vec4f, ctx: WorkgroupContext, first: u32) -> vec4f {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAdd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec4u>(partial);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec4f(0.0);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec4f>(
                        vec4u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                            scratch[first + 4u * (slot) + 3u],
                        ),
                    );
                upper = lower + upper;
            }
            let total = subgroupAdd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = bitcast<vec4u>(total);
            }
            let published = bitcast<vec4f>(workgroupUniformLoad(&subgroup_vector_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAdd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec4u>(partial);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec4u>(value);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec4f>(
                    vec4u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                        scratch[first + 4u * (lane) + 3u],
                    ),
                );
            let upper = bitcast<vec4f>(
                    vec4u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                        scratch[first + 4u * (lane + remaining) + 3u],
                    ),
                );

            {
                let words = bitcast<vec4u>(lower + upper);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec4f>(
            vec4u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 3u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec4i(0i)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Integer sums wrap modulo 2^32.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_sum
/// @variant type=vec4i
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_vec4i(value: vec4i, ctx: WorkgroupContext) -> vec4i {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec4i();
    }
    let result = reduce_sum_vec4i_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_vec4i_scratch(value: vec4i, ctx: WorkgroupContext, first: u32) -> vec4i {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAdd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec4u>(partial);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec4i(0i);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec4i>(
                        vec4u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                            scratch[first + 4u * (slot) + 3u],
                        ),
                    );
                upper = lower + upper;
            }
            let total = subgroupAdd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = bitcast<vec4u>(total);
            }
            let published = bitcast<vec4i>(workgroupUniformLoad(&subgroup_vector_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAdd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec4u>(partial);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec4u>(value);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec4i>(
                    vec4u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                        scratch[first + 4u * (lane) + 3u],
                    ),
                );
            let upper = bitcast<vec4i>(
                    vec4u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                        scratch[first + 4u * (lane + remaining) + 3u],
                    ),
                );

            {
                let words = bitcast<vec4u>(lower + upper);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec4i>(
            vec4u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 3u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec4u(0u)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Integer sums wrap modulo 2^32.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_sum
/// @variant type=vec4u
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_vec4u(value: vec4u, ctx: WorkgroupContext) -> vec4u {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec4u();
    }
    let result = reduce_sum_vec4u_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_vec4u_scratch(value: vec4u, ctx: WorkgroupContext, first: u32) -> vec4u {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAdd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec4u>(partial);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec4u(0u);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec4u>(
                        vec4u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                            scratch[first + 4u * (slot) + 3u],
                        ),
                    );
                upper = lower + upper;
            }
            let total = subgroupAdd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = bitcast<vec4u>(total);
            }
            let published = bitcast<vec4u>(workgroupUniformLoad(&subgroup_vector_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAdd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec4u>(partial);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec4u>(value);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec4u>(
                    vec4u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                        scratch[first + 4u * (lane) + 3u],
                    ),
                );
            let upper = bitcast<vec4u>(
                    vec4u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                        scratch[first + 4u * (lane + remaining) + 3u],
                    ),
                );

            {
                let words = bitcast<vec4u>(lower + upper);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec4u>(
            vec4u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 3u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the product of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `1.0` from lanes with no data to contribute; they must still call.
///
/// Requires finite intermediate products.
/// Floating-point results are order-dependent and may lose precision;
/// no fixed error bound is promised.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// The `subgroups` feature changes the order in which values are combined, so the
/// result may differ between settings.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_product
/// @variant type=f32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_product_f32(value: f32, ctx: WorkgroupContext) -> f32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return f32();
    }
    let result = reduce_product_f32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_product_f32_scratch(value: f32, ctx: WorkgroupContext, first: u32) -> f32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMul(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 1.0;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<f32>(scratch[first + slot]);
                upper = lower * upper;
            }
            let total = subgroupMul(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<f32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMul(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<f32>(scratch[first + lane]);
            let upper = bitcast<f32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(lower * upper);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<f32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the product of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `1i` from lanes with no data to contribute; they must still call.
///
/// Integer products wrap modulo 2^32.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_product
/// @variant type=i32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_product_i32(value: i32, ctx: WorkgroupContext) -> i32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return i32();
    }
    let result = reduce_product_i32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_product_i32_scratch(value: i32, ctx: WorkgroupContext, first: u32) -> i32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMul(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 1i;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<i32>(scratch[first + slot]);
                upper = lower * upper;
            }
            let total = subgroupMul(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<i32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMul(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<i32>(scratch[first + lane]);
            let upper = bitcast<i32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(lower * upper);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<i32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the product of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `1u` from lanes with no data to contribute; they must still call.
///
/// Integer products wrap modulo 2^32.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_product
/// @variant type=u32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_product_u32(value: u32, ctx: WorkgroupContext) -> u32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return u32();
    }
    let result = reduce_product_u32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_product_u32_scratch(value: u32, ctx: WorkgroupContext, first: u32) -> u32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMul(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 1u;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<u32>(scratch[first + slot]);
                upper = lower * upper;
            }
            let total = subgroupMul(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<u32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMul(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<u32>(scratch[first + lane]);
            let upper = bitcast<u32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(lower * upper);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<u32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `bitcast<f32>(0x7f7fffffu)` from lanes with no data to contribute; they must still call.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_min
/// @variant type=f32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_f32(value: f32, ctx: WorkgroupContext) -> f32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return f32();
    }
    let result = reduce_min_f32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_f32_scratch(value: f32, ctx: WorkgroupContext, first: u32) -> f32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = bitcast<f32>(0x7f7fffffu);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<f32>(scratch[first + slot]);
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<f32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<f32>(scratch[first + lane]);
            let upper = bitcast<f32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(min(lower, upper));
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<f32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `2147483647i` from lanes with no data to contribute; they must still call.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_min
/// @variant type=i32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_i32(value: i32, ctx: WorkgroupContext) -> i32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return i32();
    }
    let result = reduce_min_i32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_i32_scratch(value: i32, ctx: WorkgroupContext, first: u32) -> i32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 2147483647i;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<i32>(scratch[first + slot]);
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<i32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<i32>(scratch[first + lane]);
            let upper = bitcast<i32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(min(lower, upper));
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<i32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `4294967295u` from lanes with no data to contribute; they must still call.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_min
/// @variant type=u32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_u32(value: u32, ctx: WorkgroupContext) -> u32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return u32();
    }
    let result = reduce_min_u32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_u32_scratch(value: u32, ctx: WorkgroupContext, first: u32) -> u32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 4294967295u;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<u32>(scratch[first + slot]);
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<u32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<u32>(scratch[first + lane]);
            let upper = bitcast<u32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(min(lower, upper));
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<u32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec2f(bitcast<f32>(0x7f7fffffu))` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min
/// @variant type=vec2f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_vec2f(value: vec2f, ctx: WorkgroupContext) -> vec2f {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec2f();
    }
    let result = reduce_min_vec2f_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_vec2f_scratch(value: vec2f, ctx: WorkgroupContext, first: u32) -> vec2f {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec2f(bitcast<f32>(0x7f7fffffu));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec2f>(
                        vec2u(scratch[first + 4u * (slot) + 0u], scratch[first + 4u * (slot) + 1u]),
                    );
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec2u>(total), 0u, 0u);
            }
            let published = bitcast<vec2f>(workgroupUniformLoad(&subgroup_vector_result).xy);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec2u>(value), 0u, 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec2f>(
                    vec2u(scratch[first + 4u * (lane) + 0u], scratch[first + 4u * (lane) + 1u]),
                );
            let upper = bitcast<vec2f>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec2u>(min(lower, upper)), 0u, 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec2f>(
            vec2u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec2i(2147483647i)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min
/// @variant type=vec2i
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_vec2i(value: vec2i, ctx: WorkgroupContext) -> vec2i {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec2i();
    }
    let result = reduce_min_vec2i_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_vec2i_scratch(value: vec2i, ctx: WorkgroupContext, first: u32) -> vec2i {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec2i(2147483647i);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec2i>(
                        vec2u(scratch[first + 4u * (slot) + 0u], scratch[first + 4u * (slot) + 1u]),
                    );
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec2u>(total), 0u, 0u);
            }
            let published = bitcast<vec2i>(workgroupUniformLoad(&subgroup_vector_result).xy);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec2u>(value), 0u, 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec2i>(
                    vec2u(scratch[first + 4u * (lane) + 0u], scratch[first + 4u * (lane) + 1u]),
                );
            let upper = bitcast<vec2i>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec2u>(min(lower, upper)), 0u, 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec2i>(
            vec2u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec2u(4294967295u)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min
/// @variant type=vec2u
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_vec2u(value: vec2u, ctx: WorkgroupContext) -> vec2u {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec2u();
    }
    let result = reduce_min_vec2u_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_vec2u_scratch(value: vec2u, ctx: WorkgroupContext, first: u32) -> vec2u {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec2u(4294967295u);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec2u>(
                        vec2u(scratch[first + 4u * (slot) + 0u], scratch[first + 4u * (slot) + 1u]),
                    );
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec2u>(total), 0u, 0u);
            }
            let published = bitcast<vec2u>(workgroupUniformLoad(&subgroup_vector_result).xy);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec2u>(value), 0u, 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec2u>(
                    vec2u(scratch[first + 4u * (lane) + 0u], scratch[first + 4u * (lane) + 1u]),
                );
            let upper = bitcast<vec2u>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec2u>(min(lower, upper)), 0u, 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec2u>(
            vec2u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec3f(bitcast<f32>(0x7f7fffffu))` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min
/// @variant type=vec3f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_vec3f(value: vec3f, ctx: WorkgroupContext) -> vec3f {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec3f();
    }
    let result = reduce_min_vec3f_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_vec3f_scratch(value: vec3f, ctx: WorkgroupContext, first: u32) -> vec3f {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec3u>(partial), 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec3f(bitcast<f32>(0x7f7fffffu));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec3f>(
                        vec3u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                        ),
                    );
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec3u>(total), 0u);
            }
            let published = bitcast<vec3f>(workgroupUniformLoad(&subgroup_vector_result).xyz);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec3u>(partial), 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec3u>(value), 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec3f>(
                    vec3u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                    ),
                );
            let upper = bitcast<vec3f>(
                    vec3u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec3u>(min(lower, upper)), 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec3f>(
            vec3u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec3i(2147483647i)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min
/// @variant type=vec3i
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_vec3i(value: vec3i, ctx: WorkgroupContext) -> vec3i {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec3i();
    }
    let result = reduce_min_vec3i_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_vec3i_scratch(value: vec3i, ctx: WorkgroupContext, first: u32) -> vec3i {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec3u>(partial), 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec3i(2147483647i);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec3i>(
                        vec3u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                        ),
                    );
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec3u>(total), 0u);
            }
            let published = bitcast<vec3i>(workgroupUniformLoad(&subgroup_vector_result).xyz);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec3u>(partial), 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec3u>(value), 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec3i>(
                    vec3u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                    ),
                );
            let upper = bitcast<vec3i>(
                    vec3u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec3u>(min(lower, upper)), 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec3i>(
            vec3u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec3u(4294967295u)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min
/// @variant type=vec3u
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_vec3u(value: vec3u, ctx: WorkgroupContext) -> vec3u {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec3u();
    }
    let result = reduce_min_vec3u_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_vec3u_scratch(value: vec3u, ctx: WorkgroupContext, first: u32) -> vec3u {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec3u>(partial), 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec3u(4294967295u);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec3u>(
                        vec3u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                        ),
                    );
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec3u>(total), 0u);
            }
            let published = bitcast<vec3u>(workgroupUniformLoad(&subgroup_vector_result).xyz);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec3u>(partial), 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec3u>(value), 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec3u>(
                    vec3u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                    ),
                );
            let upper = bitcast<vec3u>(
                    vec3u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec3u>(min(lower, upper)), 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec3u>(
            vec3u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec4f(bitcast<f32>(0x7f7fffffu))` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min
/// @variant type=vec4f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_vec4f(value: vec4f, ctx: WorkgroupContext) -> vec4f {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec4f();
    }
    let result = reduce_min_vec4f_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_vec4f_scratch(value: vec4f, ctx: WorkgroupContext, first: u32) -> vec4f {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec4u>(partial);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec4f(bitcast<f32>(0x7f7fffffu));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec4f>(
                        vec4u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                            scratch[first + 4u * (slot) + 3u],
                        ),
                    );
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = bitcast<vec4u>(total);
            }
            let published = bitcast<vec4f>(workgroupUniformLoad(&subgroup_vector_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec4u>(partial);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec4u>(value);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec4f>(
                    vec4u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                        scratch[first + 4u * (lane) + 3u],
                    ),
                );
            let upper = bitcast<vec4f>(
                    vec4u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                        scratch[first + 4u * (lane + remaining) + 3u],
                    ),
                );

            {
                let words = bitcast<vec4u>(min(lower, upper));

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec4f>(
            vec4u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 3u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec4i(2147483647i)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min
/// @variant type=vec4i
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_vec4i(value: vec4i, ctx: WorkgroupContext) -> vec4i {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec4i();
    }
    let result = reduce_min_vec4i_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_vec4i_scratch(value: vec4i, ctx: WorkgroupContext, first: u32) -> vec4i {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec4u>(partial);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec4i(2147483647i);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec4i>(
                        vec4u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                            scratch[first + 4u * (slot) + 3u],
                        ),
                    );
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = bitcast<vec4u>(total);
            }
            let published = bitcast<vec4i>(workgroupUniformLoad(&subgroup_vector_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec4u>(partial);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec4u>(value);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec4i>(
                    vec4u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                        scratch[first + 4u * (lane) + 3u],
                    ),
                );
            let upper = bitcast<vec4i>(
                    vec4u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                        scratch[first + 4u * (lane + remaining) + 3u],
                    ),
                );

            {
                let words = bitcast<vec4u>(min(lower, upper));

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec4i>(
            vec4u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 3u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec4u(4294967295u)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min
/// @variant type=vec4u
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_vec4u(value: vec4u, ctx: WorkgroupContext) -> vec4u {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec4u();
    }
    let result = reduce_min_vec4u_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_vec4u_scratch(value: vec4u, ctx: WorkgroupContext, first: u32) -> vec4u {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMin(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec4u>(partial);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec4u(4294967295u);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec4u>(
                        vec4u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                            scratch[first + 4u * (slot) + 3u],
                        ),
                    );
                upper = min(lower, upper);
            }
            let total = subgroupMin(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = bitcast<vec4u>(total);
            }
            let published = bitcast<vec4u>(workgroupUniformLoad(&subgroup_vector_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMin(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec4u>(partial);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec4u>(value);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec4u>(
                    vec4u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                        scratch[first + 4u * (lane) + 3u],
                    ),
                );
            let upper = bitcast<vec4u>(
                    vec4u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                        scratch[first + 4u * (lane + remaining) + 3u],
                    ),
                );

            {
                let words = bitcast<vec4u>(min(lower, upper));

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec4u>(
            vec4u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 3u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the maximum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `-bitcast<f32>(0x7f7fffffu)` from lanes with no data to contribute; they must still call.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_max
/// @variant type=f32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_max_f32(value: f32, ctx: WorkgroupContext) -> f32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return f32();
    }
    let result = reduce_max_f32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_max_f32_scratch(value: f32, ctx: WorkgroupContext, first: u32) -> f32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = -bitcast<f32>(0x7f7fffffu);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<f32>(scratch[first + slot]);
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<f32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<f32>(scratch[first + lane]);
            let upper = bitcast<f32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(max(lower, upper));
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<f32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the maximum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `(-2147483647i - 1i)` from lanes with no data to contribute; they must still call.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_max
/// @variant type=i32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_max_i32(value: i32, ctx: WorkgroupContext) -> i32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return i32();
    }
    let result = reduce_max_i32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_max_i32_scratch(value: i32, ctx: WorkgroupContext, first: u32) -> i32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = (-2147483647i - 1i);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<i32>(scratch[first + slot]);
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<i32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<i32>(scratch[first + lane]);
            let upper = bitcast<i32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(max(lower, upper));
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<i32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the maximum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0u` from lanes with no data to contribute; they must still call.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_max
/// @variant type=u32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_max_u32(value: u32, ctx: WorkgroupContext) -> u32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return u32();
    }
    let result = reduce_max_u32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_max_u32_scratch(value: u32, ctx: WorkgroupContext, first: u32) -> u32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 0u;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<u32>(scratch[first + slot]);
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<u32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<u32>(scratch[first + lane]);
            let upper = bitcast<u32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(max(lower, upper));
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<u32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the maximum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec2f(-bitcast<f32>(0x7f7fffffu))` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_max
/// @variant type=vec2f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_max_vec2f(value: vec2f, ctx: WorkgroupContext) -> vec2f {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec2f();
    }
    let result = reduce_max_vec2f_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_max_vec2f_scratch(value: vec2f, ctx: WorkgroupContext, first: u32) -> vec2f {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec2f(-bitcast<f32>(0x7f7fffffu));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec2f>(
                        vec2u(scratch[first + 4u * (slot) + 0u], scratch[first + 4u * (slot) + 1u]),
                    );
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec2u>(total), 0u, 0u);
            }
            let published = bitcast<vec2f>(workgroupUniformLoad(&subgroup_vector_result).xy);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec2u>(value), 0u, 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec2f>(
                    vec2u(scratch[first + 4u * (lane) + 0u], scratch[first + 4u * (lane) + 1u]),
                );
            let upper = bitcast<vec2f>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec2u>(max(lower, upper)), 0u, 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec2f>(
            vec2u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the maximum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec2i((-2147483647i - 1i))` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_max
/// @variant type=vec2i
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_max_vec2i(value: vec2i, ctx: WorkgroupContext) -> vec2i {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec2i();
    }
    let result = reduce_max_vec2i_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_max_vec2i_scratch(value: vec2i, ctx: WorkgroupContext, first: u32) -> vec2i {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec2i((-2147483647i - 1i));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec2i>(
                        vec2u(scratch[first + 4u * (slot) + 0u], scratch[first + 4u * (slot) + 1u]),
                    );
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec2u>(total), 0u, 0u);
            }
            let published = bitcast<vec2i>(workgroupUniformLoad(&subgroup_vector_result).xy);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec2u>(value), 0u, 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec2i>(
                    vec2u(scratch[first + 4u * (lane) + 0u], scratch[first + 4u * (lane) + 1u]),
                );
            let upper = bitcast<vec2i>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec2u>(max(lower, upper)), 0u, 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec2i>(
            vec2u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the maximum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec2u(0u)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_max
/// @variant type=vec2u
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_max_vec2u(value: vec2u, ctx: WorkgroupContext) -> vec2u {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec2u();
    }
    let result = reduce_max_vec2u_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_max_vec2u_scratch(value: vec2u, ctx: WorkgroupContext, first: u32) -> vec2u {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec2u(0u);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec2u>(
                        vec2u(scratch[first + 4u * (slot) + 0u], scratch[first + 4u * (slot) + 1u]),
                    );
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec2u>(total), 0u, 0u);
            }
            let published = bitcast<vec2u>(workgroupUniformLoad(&subgroup_vector_result).xy);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec2u>(partial), 0u, 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec2u>(value), 0u, 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec2u>(
                    vec2u(scratch[first + 4u * (lane) + 0u], scratch[first + 4u * (lane) + 1u]),
                );
            let upper = bitcast<vec2u>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec2u>(max(lower, upper)), 0u, 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec2u>(
            vec2u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the maximum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec3f(-bitcast<f32>(0x7f7fffffu))` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_max
/// @variant type=vec3f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_max_vec3f(value: vec3f, ctx: WorkgroupContext) -> vec3f {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec3f();
    }
    let result = reduce_max_vec3f_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_max_vec3f_scratch(value: vec3f, ctx: WorkgroupContext, first: u32) -> vec3f {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec3u>(partial), 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec3f(-bitcast<f32>(0x7f7fffffu));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec3f>(
                        vec3u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                        ),
                    );
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec3u>(total), 0u);
            }
            let published = bitcast<vec3f>(workgroupUniformLoad(&subgroup_vector_result).xyz);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec3u>(partial), 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec3u>(value), 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec3f>(
                    vec3u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                    ),
                );
            let upper = bitcast<vec3f>(
                    vec3u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec3u>(max(lower, upper)), 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec3f>(
            vec3u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the maximum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec3i((-2147483647i - 1i))` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_max
/// @variant type=vec3i
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_max_vec3i(value: vec3i, ctx: WorkgroupContext) -> vec3i {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec3i();
    }
    let result = reduce_max_vec3i_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_max_vec3i_scratch(value: vec3i, ctx: WorkgroupContext, first: u32) -> vec3i {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec3u>(partial), 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec3i((-2147483647i - 1i));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec3i>(
                        vec3u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                        ),
                    );
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec3u>(total), 0u);
            }
            let published = bitcast<vec3i>(workgroupUniformLoad(&subgroup_vector_result).xyz);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec3u>(partial), 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec3u>(value), 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec3i>(
                    vec3u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                    ),
                );
            let upper = bitcast<vec3i>(
                    vec3u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec3u>(max(lower, upper)), 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec3i>(
            vec3u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the maximum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec3u(0u)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_max
/// @variant type=vec3u
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_max_vec3u(value: vec3u, ctx: WorkgroupContext) -> vec3u {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec3u();
    }
    let result = reduce_max_vec3u_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_max_vec3u_scratch(value: vec3u, ctx: WorkgroupContext, first: u32) -> vec3u {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = vec4u(bitcast<vec3u>(partial), 0u);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec3u(0u);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec3u>(
                        vec3u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                        ),
                    );
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(bitcast<vec3u>(total), 0u);
            }
            let published = bitcast<vec3u>(workgroupUniformLoad(&subgroup_vector_result).xyz);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = vec4u(bitcast<vec3u>(partial), 0u);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = vec4u(bitcast<vec3u>(value), 0u);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec3u>(
                    vec3u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                    ),
                );
            let upper = bitcast<vec3u>(
                    vec3u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                    ),
                );

            {
                let words = vec4u(bitcast<vec3u>(max(lower, upper)), 0u);

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec3u>(
            vec3u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the maximum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec4f(-bitcast<f32>(0x7f7fffffu))` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_max
/// @variant type=vec4f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_max_vec4f(value: vec4f, ctx: WorkgroupContext) -> vec4f {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec4f();
    }
    let result = reduce_max_vec4f_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_max_vec4f_scratch(value: vec4f, ctx: WorkgroupContext, first: u32) -> vec4f {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec4u>(partial);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec4f(-bitcast<f32>(0x7f7fffffu));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec4f>(
                        vec4u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                            scratch[first + 4u * (slot) + 3u],
                        ),
                    );
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = bitcast<vec4u>(total);
            }
            let published = bitcast<vec4f>(workgroupUniformLoad(&subgroup_vector_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec4u>(partial);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec4u>(value);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec4f>(
                    vec4u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                        scratch[first + 4u * (lane) + 3u],
                    ),
                );
            let upper = bitcast<vec4f>(
                    vec4u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                        scratch[first + 4u * (lane + remaining) + 3u],
                    ),
                );

            {
                let words = bitcast<vec4u>(max(lower, upper));

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec4f>(
            vec4u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 3u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the maximum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec4i((-2147483647i - 1i))` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_max
/// @variant type=vec4i
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_max_vec4i(value: vec4i, ctx: WorkgroupContext) -> vec4i {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec4i();
    }
    let result = reduce_max_vec4i_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_max_vec4i_scratch(value: vec4i, ctx: WorkgroupContext, first: u32) -> vec4i {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec4u>(partial);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec4i((-2147483647i - 1i));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec4i>(
                        vec4u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                            scratch[first + 4u * (slot) + 3u],
                        ),
                    );
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = bitcast<vec4u>(total);
            }
            let published = bitcast<vec4i>(workgroupUniformLoad(&subgroup_vector_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec4u>(partial);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec4u>(value);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec4i>(
                    vec4u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                        scratch[first + 4u * (lane) + 3u],
                    ),
                );
            let upper = bitcast<vec4i>(
                    vec4u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                        scratch[first + 4u * (lane + remaining) + 3u],
                    ),
                );

            {
                let words = bitcast<vec4u>(max(lower, upper));

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec4i>(
            vec4u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 3u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the maximum of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `vec4u(0u)` from lanes with no data to contribute; they must still call.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_max
/// @variant type=vec4u
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_max_vec4u(value: vec4u, ctx: WorkgroupContext) -> vec4u {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return vec4u();
    }
    let result = reduce_max_vec4u_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_max_vec4u_scratch(value: vec4u, ctx: WorkgroupContext, first: u32) -> vec4u {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupMax(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec4u>(partial);

                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = vec4u(0u);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<vec4u>(
                        vec4u(
                            scratch[first + 4u * (slot) + 0u],
                            scratch[first + 4u * (slot) + 1u],
                            scratch[first + 4u * (slot) + 2u],
                            scratch[first + 4u * (slot) + 3u],
                        ),
                    );
                upper = max(lower, upper);
            }
            let total = subgroupMax(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = bitcast<vec4u>(total);
            }
            let published = bitcast<vec4u>(workgroupUniformLoad(&subgroup_vector_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupMax(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec4u>(partial);

                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;

                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;

                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.z;

                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec4u>(value);

            scratch[first + 4u * (lane) + 0u] = words.x;

            scratch[first + 4u * (lane) + 1u] = words.y;

            scratch[first + 4u * (lane) + 2u] = words.z;

            scratch[first + 4u * (lane) + 3u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<vec4u>(
                    vec4u(
                        scratch[first + 4u * (lane) + 0u],
                        scratch[first + 4u * (lane) + 1u],
                        scratch[first + 4u * (lane) + 2u],
                        scratch[first + 4u * (lane) + 3u],
                    ),
                );
            let upper = bitcast<vec4u>(
                    vec4u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                        scratch[first + 4u * (lane + remaining) + 2u],
                        scratch[first + 4u * (lane + remaining) + 3u],
                    ),
                );

            {
                let words = bitcast<vec4u>(max(lower, upper));

                scratch[first + 4u * (lane) + 0u] = words.x;

                scratch[first + 4u * (lane) + 1u] = words.y;

                scratch[first + 4u * (lane) + 2u] = words.z;

                scratch[first + 4u * (lane) + 3u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<vec4u>(
            vec4u(
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
                workgroupUniformLoad(&scratch[first + 4u * (0u) + 3u]),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the bitwise AND of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `-1i` from lanes with no data to contribute; they must still call.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_and
/// @variant type=i32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_and_i32(value: i32, ctx: WorkgroupContext) -> i32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return i32();
    }
    let result = reduce_and_i32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_and_i32_scratch(value: i32, ctx: WorkgroupContext, first: u32) -> i32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAnd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = -1i;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<i32>(scratch[first + slot]);
                upper = lower & upper;
            }
            let total = subgroupAnd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<i32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAnd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<i32>(scratch[first + lane]);
            let upper = bitcast<i32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(lower & upper);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<i32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the bitwise AND of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0xffffffffu` from lanes with no data to contribute; they must still call.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_and
/// @variant type=u32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_and_u32(value: u32, ctx: WorkgroupContext) -> u32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return u32();
    }
    let result = reduce_and_u32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_and_u32_scratch(value: u32, ctx: WorkgroupContext, first: u32) -> u32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupAnd(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 0xffffffffu;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<u32>(scratch[first + slot]);
                upper = lower & upper;
            }
            let total = subgroupAnd(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<u32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupAnd(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<u32>(scratch[first + lane]);
            let upper = bitcast<u32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(lower & upper);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<u32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the bitwise OR of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0i` from lanes with no data to contribute; they must still call.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_or
/// @variant type=i32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_or_i32(value: i32, ctx: WorkgroupContext) -> i32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return i32();
    }
    let result = reduce_or_i32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_or_i32_scratch(value: i32, ctx: WorkgroupContext, first: u32) -> i32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupOr(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 0i;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<i32>(scratch[first + slot]);
                upper = lower | upper;
            }
            let total = subgroupOr(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<i32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupOr(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<i32>(scratch[first + lane]);
            let upper = bitcast<i32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(lower | upper);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<i32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the bitwise OR of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0u` from lanes with no data to contribute; they must still call.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_or
/// @variant type=u32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_or_u32(value: u32, ctx: WorkgroupContext) -> u32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return u32();
    }
    let result = reduce_or_u32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_or_u32_scratch(value: u32, ctx: WorkgroupContext, first: u32) -> u32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupOr(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 0u;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<u32>(scratch[first + slot]);
                upper = lower | upper;
            }
            let total = subgroupOr(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<u32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupOr(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<u32>(scratch[first + lane]);
            let upper = bitcast<u32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(lower | upper);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<u32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the bitwise XOR of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0i` from lanes with no data to contribute; they must still call.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_xor
/// @variant type=i32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_xor_i32(value: i32, ctx: WorkgroupContext) -> i32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return i32();
    }
    let result = reduce_xor_i32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_xor_i32_scratch(value: i32, ctx: WorkgroupContext, first: u32) -> i32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupXor(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 0i;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<i32>(scratch[first + slot]);
                upper = lower ^ upper;
            }
            let total = subgroupXor(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<i32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupXor(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<i32>(scratch[first + lane]);
            let upper = bitcast<i32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(lower ^ upper);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<i32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the bitwise XOR of all lanes' `value` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0u` from lanes with no data to contribute; they must still call.
///
/// The result is workgroup-uniform, so it can control a branch or loop that
/// calls more collectives.
///
/// With `subgroups`, also uses two 4-byte workgroup variables per entry point,
/// which count as 16 bytes each toward the device's workgroup storage limit.
///
/// @family reduce_xor
/// @variant type=u32
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_xor_u32(value: u32, ctx: WorkgroupContext) -> u32 {
    let first = scratch_acquire(WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return u32();
    }
    let result = reduce_xor_u32_scratch(value, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_xor_u32_scratch(value: u32, ctx: WorkgroupContext, first: u32) -> u32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial = subgroupXor(value);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper = 0u;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower = bitcast<u32>(scratch[first + slot]);
                upper = lower ^ upper;
            }
            let total = subgroupXor(upper);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_result = bitcast<u32>(total);
            }
            let published = bitcast<u32>(workgroupUniformLoad(&subgroup_result));
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return published;
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial = subgroupXor(value);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + ctx.subgroup_id] = bitcast<u32>(partial);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + lane] = bitcast<u32>(value);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = bitcast<u32>(scratch[first + lane]);
            let upper = bitcast<u32>(scratch[first + lane + remaining]);

            scratch[first + lane] = bitcast<u32>(lower ^ upper);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = bitcast<u32>(workgroupUniformLoad(&scratch[first + 0u]));
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// A workgroup's minimum or maximum `value` and the index passed with it, from
/// `reduce_argmin` or `reduce_argmax`.
/// @family ValueIndex
/// @variant type=f32
public struct ValueIndex_f32 {
    /// The minimum or maximum of all lanes' `value` contributions.
    value: f32,
    /// The lowest `index` that a lane passed together with `value`.
    index: u32,
}

/// A workgroup's minimum or maximum `value` and the index passed with it, from
/// `reduce_argmin` or `reduce_argmax`.
/// @family ValueIndex
/// @variant type=i32
public struct ValueIndex_i32 {
    /// The minimum or maximum of all lanes' `value` contributions.
    value: i32,
    /// The lowest `index` that a lane passed together with `value`.
    index: u32,
}

/// A workgroup's minimum or maximum `value` and the index passed with it, from
/// `reduce_argmin` or `reduce_argmax`.
/// @family ValueIndex
/// @variant type=u32
public struct ValueIndex_u32 {
    /// The minimum or maximum of all lanes' `value` contributions.
    value: u32,
    /// The lowest `index` that a lane passed together with `value`.
    index: u32,
}

// The winning order key of an argmin or argmax, and the lowest index passed with it.
struct ArgKey {
    key: u32,
    index: u32,
}

// Returns the minimum of every lane's `key` and the lowest `index` passed
// with it. Both fields are workgroup-uniform. Uses the borrowed region; all lanes must call.
fn argmin_key(key: u32, index: u32, ctx: WorkgroupContext) -> ArgKey {
    // With subgroups, each subgroup finds its own winner, then every subgroup
    // combines all the winners itself, so key and index travel together and
    // need no second reduction. On Apple M1 Max, with 32-lane subgroups, this
    // was faster than the pair tree below from 320 lanes up and slower up to 256.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one path.
    @if(subgroups)
    if WORKGROUP_SIZE > 256u {
        let first = scratch_acquire(WORKGROUP_SIZE, ctx);
        if first == ARENA_EXHAUSTED {
            return ArgKey(0x80000000u, 0u);
        }
        let subgroup_key = subgroupMin(key);
        let subgroup_index = subgroupMin(select(0xffffffffu, index, key == subgroup_key));

        // One lane per subgroup stores the key in `scratch[first + subgroup_id]` and
        // the index `num_subgroups` slots later, when both halves fit. Subgroups
        // need not be full, so there can be more than `WORKGROUP_SIZE / 2`.
        let count = ctx.num_subgroups;
        let fits = 2u * count <= WORKGROUP_SIZE;
        let leader = subgroupBroadcastFirst(ctx.index);
        if (ctx.index == leader) & fits {
            scratch[first + ctx.subgroup_id] = subgroup_key;
            scratch[first + count + ctx.subgroup_id] = subgroup_index;
        }
        // Read the count uniformly to choose how to combine the winners; the
        // load's barrier also stores every winner before any lane reads them.
        if ctx.index == 0u {
            subgroup_count = count;
        }
        // Each lane combines every `lanes`-th winner, then its subgroup combines
        // its lanes, so every subgroup holds the overall winner. Lanes without a
        // slot keep the largest index, so they never win a tie with a lower one.
        let rank = subgroupExclusiveAdd(1u);
        let lanes = subgroupAdd(1u);
        var total_key: u32;
        var total_index: u32;
        if 2u * workgroupUniformLoad(&subgroup_count) <= WORKGROUP_SIZE {
            var best_key = 0xffffffffu;
            var best_index = 0xffffffffu;
            for(var slot = rank; slot < count; slot += lanes) {
                let slot_key = scratch[first + slot];
                let slot_index = scratch[first + count + slot];
                let better = (slot_key < best_key)
                    | ((slot_key == best_key) & (slot_index < best_index));
                best_key = select(best_key, slot_key, better);
                best_index = select(best_index, slot_index, better);
            }
            total_key = subgroupMin(best_key);
            total_index = subgroupMin(select(0xffffffffu, best_index, best_key == total_key));
        } else {
            // Too many subgroups for both halves: exchange the keys, then the
            // indices of the subgroups holding the winning key, one word per
            // subgroup each time. No lane has read the borrowed region yet.
            if ctx.index == leader {
                scratch[first + ctx.subgroup_id] = subgroup_key;
            }
            workgroupBarrier();
            var best_key = 0xffffffffu;
            for(var slot = rank; slot < count; slot += lanes) {
                best_key = min(best_key, scratch[first + slot]);
            }
            total_key = subgroupMin(best_key);
            // Every lane reads the keys before they are overwritten.
            workgroupBarrier();
            if ctx.index == leader {
                scratch[first + ctx.subgroup_id] = select(
                        0xffffffffu,
                        subgroup_index,
                        subgroup_key == total_key,
                    );
            }
            workgroupBarrier();
            var best_index = 0xffffffffu;
            for(var slot = rank; slot < count; slot += lanes) {
                best_index = min(best_index, scratch[first + slot]);
            }
            total_index = subgroupMin(best_index);
        }

        // Publish the key and index together through the vector result
        // variable, in `.x` and `.y`, for one workgroup-uniform read. Four
        // words avoid two-word exchanges, which Apple Silicon can corrupt.
        // The previous call's readers finished before its release barrier.
        if ctx.index == 0u {
            subgroup_vector_result = vec4<u32>(total_key, total_index, 0u, 0u);
        }
        let published = workgroupUniformLoad(&subgroup_vector_result);
        // Let every lane finish reading before another call overwrites
        // `subgroup_vector_result`; the load's barrier released the borrowed region.
        workgroupBarrier();
        scratch_release(first, ctx);
        return ArgKey(published.x, published.y);
    }

    // Otherwise reduce (key, index) pairs in one tree. Element `slot` holds its
    // key at `scratch[first + 2 * slot]` and its index in the next word.
    let first = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return ArgKey(0x80000000u, 0u);
    }
    let lane = ctx.index;

    // Store one pair per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_key = subgroupMin(key);
        let partial_index = subgroupMin(select(0xffffffffu, index, key == partial_key));
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + 2u * ctx.subgroup_id] = partial_key;
            scratch[first + 2u * ctx.subgroup_id + 1u] = partial_index;
        }
        // Store the count for a uniform read below, as `ctx.num_subgroups`
        // is not uniform to WGSL's analysis.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + 2u * lane] = key;
        scratch[first + 2u * lane + 1u] = index;
    }

    // Wait for the pairs before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single pair skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine elements pairwise into the lower slots, leaving any unpaired
        // one there. The smaller key wins, and equal keys keep the lower index.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = first + 2u * lane;
            let upper = first + 2u * (lane + remaining);
            let lower_key = scratch[lower];
            let lower_index = scratch[lower + 1u];
            let upper_key = scratch[upper];
            let upper_index = scratch[upper + 1u];
            let better = (upper_key < lower_key)
                | ((upper_key == lower_key) & (upper_index < lower_index));
            scratch[lower] = select(lower_key, upper_key, better);
            scratch[lower + 1u] = select(lower_index, upper_index, better);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = ArgKey(
            workgroupUniformLoad(&scratch[first]),
            workgroupUniformLoad(&scratch[first + 1u]),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    scratch_release(first, ctx);
    return result;
}

// Returns the maximum of every lane's `key` and the lowest `index` passed
// with it. Both fields are workgroup-uniform. Uses the borrowed region; all lanes must call.
fn argmax_key(key: u32, index: u32, ctx: WorkgroupContext) -> ArgKey {
    // With subgroups, each subgroup finds its own winner, then every subgroup
    // combines all the winners itself, so key and index travel together and
    // need no second reduction. On Apple M1 Max, with 32-lane subgroups, this
    // was faster than the pair tree below from 320 lanes up and slower up to 256.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one path.
    @if(subgroups)
    if WORKGROUP_SIZE > 256u {
        let first = scratch_acquire(WORKGROUP_SIZE, ctx);
        if first == ARENA_EXHAUSTED {
            return ArgKey(0x80000000u, 0u);
        }
        let subgroup_key = subgroupMax(key);
        let subgroup_index = subgroupMin(select(0xffffffffu, index, key == subgroup_key));

        // One lane per subgroup stores the key in `scratch[first + subgroup_id]` and
        // the index `num_subgroups` slots later, when both halves fit. Subgroups
        // need not be full, so there can be more than `WORKGROUP_SIZE / 2`.
        let count = ctx.num_subgroups;
        let fits = 2u * count <= WORKGROUP_SIZE;
        let leader = subgroupBroadcastFirst(ctx.index);
        if (ctx.index == leader) & fits {
            scratch[first + ctx.subgroup_id] = subgroup_key;
            scratch[first + count + ctx.subgroup_id] = subgroup_index;
        }
        // Read the count uniformly to choose how to combine the winners; the
        // load's barrier also stores every winner before any lane reads them.
        if ctx.index == 0u {
            subgroup_count = count;
        }
        // Each lane combines every `lanes`-th winner, then its subgroup combines
        // its lanes, so every subgroup holds the overall winner. Lanes without a
        // slot keep the largest index, so they never win a tie with a lower one.
        let rank = subgroupExclusiveAdd(1u);
        let lanes = subgroupAdd(1u);
        var total_key: u32;
        var total_index: u32;
        if 2u * workgroupUniformLoad(&subgroup_count) <= WORKGROUP_SIZE {
            var best_key = 0u;
            var best_index = 0xffffffffu;
            for(var slot = rank; slot < count; slot += lanes) {
                let slot_key = scratch[first + slot];
                let slot_index = scratch[first + count + slot];
                let better = (slot_key > best_key)
                    | ((slot_key == best_key) & (slot_index < best_index));
                best_key = select(best_key, slot_key, better);
                best_index = select(best_index, slot_index, better);
            }
            total_key = subgroupMax(best_key);
            total_index = subgroupMin(select(0xffffffffu, best_index, best_key == total_key));
        } else {
            // Too many subgroups for both halves: exchange the keys, then the
            // indices of the subgroups holding the winning key, one word per
            // subgroup each time. No lane has read the borrowed region yet.
            if ctx.index == leader {
                scratch[first + ctx.subgroup_id] = subgroup_key;
            }
            workgroupBarrier();
            var best_key = 0u;
            for(var slot = rank; slot < count; slot += lanes) {
                best_key = max(best_key, scratch[first + slot]);
            }
            total_key = subgroupMax(best_key);
            // Every lane reads the keys before they are overwritten.
            workgroupBarrier();
            if ctx.index == leader {
                scratch[first + ctx.subgroup_id] = select(
                        0xffffffffu,
                        subgroup_index,
                        subgroup_key == total_key,
                    );
            }
            workgroupBarrier();
            var best_index = 0xffffffffu;
            for(var slot = rank; slot < count; slot += lanes) {
                best_index = min(best_index, scratch[first + slot]);
            }
            total_index = subgroupMin(best_index);
        }

        // Publish the key and index together through the vector result
        // variable, in `.x` and `.y`, for one workgroup-uniform read. Four
        // words avoid two-word exchanges, which Apple Silicon can corrupt.
        // The previous call's readers finished before its release barrier.
        if ctx.index == 0u {
            subgroup_vector_result = vec4<u32>(total_key, total_index, 0u, 0u);
        }
        let published = workgroupUniformLoad(&subgroup_vector_result);
        // Let every lane finish reading before another call overwrites
        // `subgroup_vector_result`; the load's barrier released the borrowed region.
        workgroupBarrier();
        scratch_release(first, ctx);
        return ArgKey(published.x, published.y);
    }

    // Otherwise reduce (key, index) pairs in one tree. Element `slot` holds its
    // key at `scratch[first + 2 * slot]` and its index in the next word.
    let first = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return ArgKey(0x80000000u, 0u);
    }
    let lane = ctx.index;

    // Store one pair per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_key = subgroupMax(key);
        let partial_index = subgroupMin(select(0xffffffffu, index, key == partial_key));
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + 2u * ctx.subgroup_id] = partial_key;
            scratch[first + 2u * ctx.subgroup_id + 1u] = partial_index;
        }
        // Store the count for a uniform read below, as `ctx.num_subgroups`
        // is not uniform to WGSL's analysis.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + 2u * lane] = key;
        scratch[first + 2u * lane + 1u] = index;
    }

    // Wait for the pairs before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single pair skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine elements pairwise into the lower slots, leaving any unpaired
        // one there. The larger key wins, and equal keys keep the lower index.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower = first + 2u * lane;
            let upper = first + 2u * (lane + remaining);
            let lower_key = scratch[lower];
            let lower_index = scratch[lower + 1u];
            let upper_key = scratch[upper];
            let upper_index = scratch[upper + 1u];
            let better = (upper_key > lower_key)
                | ((upper_key == lower_key) & (upper_index < lower_index));
            scratch[lower] = select(lower_key, upper_key, better);
            scratch[lower + 1u] = select(lower_index, upper_index, better);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = ArgKey(
            workgroupUniformLoad(&scratch[first]),
            workgroupUniformLoad(&scratch[first + 1u]),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    scratch_release(first, ctx);
    return result;
}

/// Returns the minimum of all lanes' `value` contributions, and the lowest
/// `index` passed together with it, to every lane.
/// Workgroup collective; compute stage only.
///
/// `index` identifies the lane's `value` for the caller, such as the position of
/// the lane's element in the caller's data. Pass `ctx.index` to get the lowest
/// lane holding the minimum. When you only need the value, `reduce_min` is cheaper.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `bitcast<f32>(0x7f7fffffu)` as `value` from lanes with no data to contribute; they
///   must still call.
///
/// When several lanes pass the minimum, the result's `index` is the lowest
/// `index` among them. Lanes with no data take part in this tie-break with the
/// `index` they pass.
///
/// - When every lane passes `bitcast<f32>(0x7f7fffffu)`, the result's `index` is the lowest `index`
///   any lane passed.
/// - Lanes with no data that pass `0xffffffffu` as `index` lose every tie to a lane
///   with data whose `index` is lower, even when that lane's `value` is `bitcast<f32>(0x7f7fffffu)`.
///   If they all do, a workgroup with no data returns `bitcast<f32>(0x7f7fffffu)` with `index`
///   `0xffffffffu`; keep the indices of lanes with data below `0xffffffffu` to tell
///   this case apart.
///
/// Lanes may pass the same `index`; the result is still the lowest `index` passed
/// with the minimum. To elect a single lane by comparing its own `index`
/// with the result's, every lane must pass a different `index`.
///
/// For `f32`:
///
/// - Zeros of either sign count as equal, so the lowest `index` passed with a zero wins.
/// - A zero result is returned as `0.0`, even if the winning lanes passed `-0.0`.
/// - A normal result keeps the exact bits of the winning lanes' `value`.
/// - A lane's subnormal may count as zero, which can change which `index` wins.
///
/// Zeros and subnormals are subject to the library's
/// [limits on subnormals and the sign of zero](../contributing/contracts.md#subnormals-and-the-sign-of-zero).
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_argmin
/// @variant type=f32
/// Successful computation requires at least `2 * WORKGROUP_SIZE` free ordinary scratch words,
/// or `WORKGROUP_SIZE` with `subgroups` in workgroups of more than 256 lanes.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_argmin_f32(value: f32, index: u32, ctx: WorkgroupContext) -> ValueIndex_f32 {
    // Compare `u32` keys whose unsigned order follows the value's order, so
    // every lane agrees on the winner bit for bit.

    // Map the negative-zero key onto positive zero's so the two tie.
    let encoded = encode_ordered_f32(value);
    let key = select(encoded, 0x80000000u, encoded == 0x7fffffffu);
    let best = argmin_key(key, index, ctx);
    return ValueIndex_f32(decode_ordered_f32(best.key), best.index);
}

/// Returns the minimum of all lanes' `value` contributions, and the lowest
/// `index` passed together with it, to every lane.
/// Workgroup collective; compute stage only.
///
/// `index` identifies the lane's `value` for the caller, such as the position of
/// the lane's element in the caller's data. Pass `ctx.index` to get the lowest
/// lane holding the minimum. When you only need the value, `reduce_min` is cheaper.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `2147483647i` as `value` from lanes with no data to contribute; they
///   must still call.
///
/// When several lanes pass the minimum, the result's `index` is the lowest
/// `index` among them. Lanes with no data take part in this tie-break with the
/// `index` they pass.
///
/// - When every lane passes `2147483647i`, the result's `index` is the lowest `index`
///   any lane passed.
/// - Lanes with no data that pass `0xffffffffu` as `index` lose every tie to a lane
///   with data whose `index` is lower, even when that lane's `value` is `2147483647i`.
///   If they all do, a workgroup with no data returns `2147483647i` with `index`
///   `0xffffffffu`; keep the indices of lanes with data below `0xffffffffu` to tell
///   this case apart.
///
/// Lanes may pass the same `index`; the result is still the lowest `index` passed
/// with the minimum. To elect a single lane by comparing its own `index`
/// with the result's, every lane must pass a different `index`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_argmin
/// @variant type=i32
/// Successful computation requires at least `2 * WORKGROUP_SIZE` free ordinary scratch words,
/// or `WORKGROUP_SIZE` with `subgroups` in workgroups of more than 256 lanes.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_argmin_i32(value: i32, index: u32, ctx: WorkgroupContext) -> ValueIndex_i32 {
    // Compare `u32` keys whose unsigned order follows the value's order, so
    // every lane agrees on the winner bit for bit.

    // Flipping the sign bit maps `i32` order onto `u32` order.
    let best = argmin_key(bitcast<u32>(value) ^ 0x80000000u, index, ctx);
    return ValueIndex_i32(bitcast<i32>(best.key ^ 0x80000000u), best.index);
}

/// Returns the minimum of all lanes' `value` contributions, and the lowest
/// `index` passed together with it, to every lane.
/// Workgroup collective; compute stage only.
///
/// `index` identifies the lane's `value` for the caller, such as the position of
/// the lane's element in the caller's data. Pass `ctx.index` to get the lowest
/// lane holding the minimum. When you only need the value, `reduce_min` is cheaper.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `4294967295u` as `value` from lanes with no data to contribute; they
///   must still call.
///
/// When several lanes pass the minimum, the result's `index` is the lowest
/// `index` among them. Lanes with no data take part in this tie-break with the
/// `index` they pass.
///
/// - When every lane passes `4294967295u`, the result's `index` is the lowest `index`
///   any lane passed.
/// - Lanes with no data that pass `0xffffffffu` as `index` lose every tie to a lane
///   with data whose `index` is lower, even when that lane's `value` is `4294967295u`.
///   If they all do, a workgroup with no data returns `4294967295u` with `index`
///   `0xffffffffu`; keep the indices of lanes with data below `0xffffffffu` to tell
///   this case apart.
///
/// Lanes may pass the same `index`; the result is still the lowest `index` passed
/// with the minimum. To elect a single lane by comparing its own `index`
/// with the result's, every lane must pass a different `index`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_argmin
/// @variant type=u32
/// Successful computation requires at least `2 * WORKGROUP_SIZE` free ordinary scratch words,
/// or `WORKGROUP_SIZE` with `subgroups` in workgroups of more than 256 lanes.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_argmin_u32(value: u32, index: u32, ctx: WorkgroupContext) -> ValueIndex_u32 {
    // Compare `u32` keys whose unsigned order follows the value's order, so
    // every lane agrees on the winner bit for bit.

    let best = argmin_key(value, index, ctx);
    return ValueIndex_u32(best.key, best.index);
}

/// Returns the maximum of all lanes' `value` contributions, and the lowest
/// `index` passed together with it, to every lane.
/// Workgroup collective; compute stage only.
///
/// `index` identifies the lane's `value` for the caller, such as the position of
/// the lane's element in the caller's data. Pass `ctx.index` to get the lowest
/// lane holding the maximum. When you only need the value, `reduce_max` is cheaper.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `-bitcast<f32>(0x7f7fffffu)` as `value` from lanes with no data to contribute; they
///   must still call.
///
/// When several lanes pass the maximum, the result's `index` is the lowest
/// `index` among them. Lanes with no data take part in this tie-break with the
/// `index` they pass.
///
/// - When every lane passes `-bitcast<f32>(0x7f7fffffu)`, the result's `index` is the lowest `index`
///   any lane passed.
/// - Lanes with no data that pass `0xffffffffu` as `index` lose every tie to a lane
///   with data whose `index` is lower, even when that lane's `value` is `-bitcast<f32>(0x7f7fffffu)`.
///   If they all do, a workgroup with no data returns `-bitcast<f32>(0x7f7fffffu)` with `index`
///   `0xffffffffu`; keep the indices of lanes with data below `0xffffffffu` to tell
///   this case apart.
///
/// Lanes may pass the same `index`; the result is still the lowest `index` passed
/// with the maximum. To elect a single lane by comparing its own `index`
/// with the result's, every lane must pass a different `index`.
///
/// For `f32`:
///
/// - Zeros of either sign count as equal, so the lowest `index` passed with a zero wins.
/// - A zero result is returned as `0.0`, even if the winning lanes passed `-0.0`.
/// - A normal result keeps the exact bits of the winning lanes' `value`.
/// - A lane's subnormal may count as zero, which can change which `index` wins.
///
/// Zeros and subnormals are subject to the library's
/// [limits on subnormals and the sign of zero](../contributing/contracts.md#subnormals-and-the-sign-of-zero).
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_argmax
/// @variant type=f32
/// Successful computation requires at least `2 * WORKGROUP_SIZE` free ordinary scratch words,
/// or `WORKGROUP_SIZE` with `subgroups` in workgroups of more than 256 lanes.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_argmax_f32(value: f32, index: u32, ctx: WorkgroupContext) -> ValueIndex_f32 {
    // Compare `u32` keys whose unsigned order follows the value's order, so
    // every lane agrees on the winner bit for bit.

    // Map the negative-zero key onto positive zero's so the two tie.
    let encoded = encode_ordered_f32(value);
    let key = select(encoded, 0x80000000u, encoded == 0x7fffffffu);
    let best = argmax_key(key, index, ctx);
    return ValueIndex_f32(decode_ordered_f32(best.key), best.index);
}

/// Returns the maximum of all lanes' `value` contributions, and the lowest
/// `index` passed together with it, to every lane.
/// Workgroup collective; compute stage only.
///
/// `index` identifies the lane's `value` for the caller, such as the position of
/// the lane's element in the caller's data. Pass `ctx.index` to get the lowest
/// lane holding the maximum. When you only need the value, `reduce_max` is cheaper.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `(-2147483647i - 1i)` as `value` from lanes with no data to contribute; they
///   must still call.
///
/// When several lanes pass the maximum, the result's `index` is the lowest
/// `index` among them. Lanes with no data take part in this tie-break with the
/// `index` they pass.
///
/// - When every lane passes `(-2147483647i - 1i)`, the result's `index` is the lowest `index`
///   any lane passed.
/// - Lanes with no data that pass `0xffffffffu` as `index` lose every tie to a lane
///   with data whose `index` is lower, even when that lane's `value` is `(-2147483647i - 1i)`.
///   If they all do, a workgroup with no data returns `(-2147483647i - 1i)` with `index`
///   `0xffffffffu`; keep the indices of lanes with data below `0xffffffffu` to tell
///   this case apart.
///
/// Lanes may pass the same `index`; the result is still the lowest `index` passed
/// with the maximum. To elect a single lane by comparing its own `index`
/// with the result's, every lane must pass a different `index`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_argmax
/// @variant type=i32
/// Successful computation requires at least `2 * WORKGROUP_SIZE` free ordinary scratch words,
/// or `WORKGROUP_SIZE` with `subgroups` in workgroups of more than 256 lanes.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_argmax_i32(value: i32, index: u32, ctx: WorkgroupContext) -> ValueIndex_i32 {
    // Compare `u32` keys whose unsigned order follows the value's order, so
    // every lane agrees on the winner bit for bit.

    // Flipping the sign bit maps `i32` order onto `u32` order.
    let best = argmax_key(bitcast<u32>(value) ^ 0x80000000u, index, ctx);
    return ValueIndex_i32(bitcast<i32>(best.key ^ 0x80000000u), best.index);
}

/// Returns the maximum of all lanes' `value` contributions, and the lowest
/// `index` passed together with it, to every lane.
/// Workgroup collective; compute stage only.
///
/// `index` identifies the lane's `value` for the caller, such as the position of
/// the lane's element in the caller's data. Pass `ctx.index` to get the lowest
/// lane holding the maximum. When you only need the value, `reduce_max` is cheaper.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0u` as `value` from lanes with no data to contribute; they
///   must still call.
///
/// When several lanes pass the maximum, the result's `index` is the lowest
/// `index` among them. Lanes with no data take part in this tie-break with the
/// `index` they pass.
///
/// - When every lane passes `0u`, the result's `index` is the lowest `index`
///   any lane passed.
/// - Lanes with no data that pass `0xffffffffu` as `index` lose every tie to a lane
///   with data whose `index` is lower, even when that lane's `value` is `0u`.
///   If they all do, a workgroup with no data returns `0u` with `index`
///   `0xffffffffu`; keep the indices of lanes with data below `0xffffffffu` to tell
///   this case apart.
///
/// Lanes may pass the same `index`; the result is still the lowest `index` passed
/// with the maximum. To elect a single lane by comparing its own `index`
/// with the result's, every lane must pass a different `index`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_argmax
/// @variant type=u32
/// Successful computation requires at least `2 * WORKGROUP_SIZE` free ordinary scratch words,
/// or `WORKGROUP_SIZE` with `subgroups` in workgroups of more than 256 lanes.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_argmax_u32(value: u32, index: u32, ctx: WorkgroupContext) -> ValueIndex_u32 {
    // Compare `u32` keys whose unsigned order follows the value's order, so
    // every lane agrees on the winner bit for bit.

    let best = argmax_key(value, index, ctx);
    return ValueIndex_u32(best.key, best.index);
}

/// A workgroup's minimum and maximum, from `reduce_min_max`.
/// @family MinMax
/// @variant type=f32
public struct MinMax_f32 {
    /// The minimum of all lanes' `low` contributions.
    min: f32,
    /// The maximum of all lanes' `high` contributions.
    max: f32,
}

/// A workgroup's minimum and maximum, from `reduce_min_max`.
/// @family MinMax
/// @variant type=i32
public struct MinMax_i32 {
    /// The minimum of all lanes' `low` contributions.
    min: i32,
    /// The maximum of all lanes' `high` contributions.
    max: i32,
}

/// A workgroup's minimum and maximum, from `reduce_min_max`.
/// @family MinMax
/// @variant type=u32
public struct MinMax_u32 {
    /// The minimum of all lanes' `low` contributions.
    min: u32,
    /// The maximum of all lanes' `high` contributions.
    max: u32,
}

/// A workgroup's minimum and maximum, from `reduce_min_max`.
/// @family MinMax
/// @variant type=vec2f
public struct MinMax_vec2f {
    /// The minimum of all lanes' `low` contributions.
    min: vec2f,
    /// The maximum of all lanes' `high` contributions.
    max: vec2f,
}

/// A workgroup's minimum and maximum, from `reduce_min_max`.
/// @family MinMax
/// @variant type=vec2i
public struct MinMax_vec2i {
    /// The minimum of all lanes' `low` contributions.
    min: vec2i,
    /// The maximum of all lanes' `high` contributions.
    max: vec2i,
}

/// A workgroup's minimum and maximum, from `reduce_min_max`.
/// @family MinMax
/// @variant type=vec2u
public struct MinMax_vec2u {
    /// The minimum of all lanes' `low` contributions.
    min: vec2u,
    /// The maximum of all lanes' `high` contributions.
    max: vec2u,
}

/// A workgroup's minimum and maximum, from `reduce_min_max`.
/// @family MinMax
/// @variant type=vec3f
public struct MinMax_vec3f {
    /// The minimum of all lanes' `low` contributions.
    min: vec3f,
    /// The maximum of all lanes' `high` contributions.
    max: vec3f,
}

/// A workgroup's minimum and maximum, from `reduce_min_max`.
/// @family MinMax
/// @variant type=vec3i
public struct MinMax_vec3i {
    /// The minimum of all lanes' `low` contributions.
    min: vec3i,
    /// The maximum of all lanes' `high` contributions.
    max: vec3i,
}

/// A workgroup's minimum and maximum, from `reduce_min_max`.
/// @family MinMax
/// @variant type=vec3u
public struct MinMax_vec3u {
    /// The minimum of all lanes' `low` contributions.
    min: vec3u,
    /// The maximum of all lanes' `high` contributions.
    max: vec3u,
}

/// A workgroup's minimum and maximum, from `reduce_min_max`.
/// @family MinMax
/// @variant type=vec4f
public struct MinMax_vec4f {
    /// The minimum of all lanes' `low` contributions.
    min: vec4f,
    /// The maximum of all lanes' `high` contributions.
    max: vec4f,
}

/// A workgroup's minimum and maximum, from `reduce_min_max`.
/// @family MinMax
/// @variant type=vec4i
public struct MinMax_vec4i {
    /// The minimum of all lanes' `low` contributions.
    min: vec4i,
    /// The maximum of all lanes' `high` contributions.
    max: vec4i,
}

/// A workgroup's minimum and maximum, from `reduce_min_max`.
/// @family MinMax
/// @variant type=vec4u
public struct MinMax_vec4u {
    /// The minimum of all lanes' `low` contributions.
    min: vec4u,
    /// The maximum of all lanes' `high` contributions.
    max: vec4u,
}

/// Returns the minimum of all lanes' `low` contributions and the maximum of all
/// lanes' `high` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces a `reduce_min` call and a `reduce_max` call with a single
/// pass over the workgroup. When you need only one of the two, call that function.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Each lane passes the range of its own data:
///
/// - a lane with one value passes it as both `low` and `high`;
/// - a lane that has already combined several values passes their minimum as
///   `low` and their maximum as `high`;
/// - a lane with no data passes `bitcast<f32>(0x7f7fffffu)` as `low` and `-bitcast<f32>(0x7f7fffffu)` as `high`; it must still call.
///
/// `low` and `high` are combined independently, so `low` may exceed `high`.
///
/// When no lane has data, `min` is `bitcast<f32>(0x7f7fffffu)` and `max` is `-bitcast<f32>(0x7f7fffffu)`.
/// `min` then exceeds `max`, which no data can produce when each lane's
/// `low` is at most its `high`; test for it to detect an empty workgroup.
///
/// `min` combines the lanes' `low` in the same order as `reduce_min`, and `max`
/// combines their `high` in the same order as `reduce_max`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min_max
/// @variant type=f32
/// Successful computation requires at least `2 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_max_f32(low: f32, high: f32, ctx: WorkgroupContext) -> MinMax_f32 {
    let first = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_f32();
    }
    let result = reduce_min_max_f32_scratch(low, high, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_max_f32_scratch(
    low: f32,
    high: f32,
    ctx: WorkgroupContext,
    first: u32,
) -> MinMax_f32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(low);
            let partial_max = subgroupMax(high);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + 2u * (ctx.subgroup_id) + 0u] = bitcast<u32>(partial_min);
                scratch[first + 2u * (ctx.subgroup_id) + 1u] = bitcast<u32>(partial_max);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_min = bitcast<f32>(0x7f7fffffu);
            var upper_max = -bitcast<f32>(0x7f7fffffu);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_min = bitcast<f32>(scratch[first + 2u * (slot) + 0u]);
                upper_min = min(lower_min, upper_min);
                let lower_max = bitcast<f32>(scratch[first + 2u * (slot) + 1u]);
                upper_max = max(lower_max, upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(
                        bitcast<u32>(total_min),
                        bitcast<u32>(total_max),
                        0u,
                        0u,
                    );
            }
            let published = workgroupUniformLoad(&subgroup_vector_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return MinMax_f32(bitcast<f32>(published.x), bitcast<f32>(published.y));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(low);
        let partial_max = subgroupMax(high);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + 2u * (ctx.subgroup_id) + 0u] = bitcast<u32>(partial_min);
            scratch[first + 2u * (ctx.subgroup_id) + 1u] = bitcast<u32>(partial_max);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + 2u * (lane) + 0u] = bitcast<u32>(low);
        scratch[first + 2u * (lane) + 1u] = bitcast<u32>(high);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_min = bitcast<f32>(scratch[first + 2u * (lane) + 0u]);
            let upper_min = bitcast<f32>(scratch[first + 2u * (lane + remaining) + 0u]);
            scratch[first + 2u * (lane) + 0u] = bitcast<u32>(min(lower_min, upper_min));
            let lower_max = bitcast<f32>(scratch[first + 2u * (lane) + 1u]);
            let upper_max = bitcast<f32>(scratch[first + 2u * (lane + remaining) + 1u]);
            scratch[first + 2u * (lane) + 1u] = bitcast<u32>(max(lower_max, upper_max));
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = MinMax_f32(
            bitcast<f32>(workgroupUniformLoad(&scratch[first + 2u * (0u) + 0u])),
            bitcast<f32>(workgroupUniformLoad(&scratch[first + 2u * (0u) + 1u])),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `low` contributions and the maximum of all
/// lanes' `high` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces a `reduce_min` call and a `reduce_max` call with a single
/// pass over the workgroup. When you need only one of the two, call that function.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Each lane passes the range of its own data:
///
/// - a lane with one value passes it as both `low` and `high`;
/// - a lane that has already combined several values passes their minimum as
///   `low` and their maximum as `high`;
/// - a lane with no data passes `2147483647i` as `low` and `(-2147483647i - 1i)` as `high`; it must still call.
///
/// `low` and `high` are combined independently, so `low` may exceed `high`.
///
/// When no lane has data, `min` is `2147483647i` and `max` is `(-2147483647i - 1i)`.
/// `min` then exceeds `max`, which no data can produce when each lane's
/// `low` is at most its `high`; test for it to detect an empty workgroup.
///
/// Compares integers exactly across the full input range.
///
/// `min` is bit-identical to `reduce_min` of `low`, and `max` to `reduce_max` of `high`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min_max
/// @variant type=i32
/// Successful computation requires at least `2 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_max_i32(low: i32, high: i32, ctx: WorkgroupContext) -> MinMax_i32 {
    let first = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_i32();
    }
    let result = reduce_min_max_i32_scratch(low, high, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_max_i32_scratch(
    low: i32,
    high: i32,
    ctx: WorkgroupContext,
    first: u32,
) -> MinMax_i32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(low);
            let partial_max = subgroupMax(high);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + 2u * (ctx.subgroup_id) + 0u] = bitcast<u32>(partial_min);
                scratch[first + 2u * (ctx.subgroup_id) + 1u] = bitcast<u32>(partial_max);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_min = 2147483647i;
            var upper_max = (-2147483647i - 1i);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_min = bitcast<i32>(scratch[first + 2u * (slot) + 0u]);
                upper_min = min(lower_min, upper_min);
                let lower_max = bitcast<i32>(scratch[first + 2u * (slot) + 1u]);
                upper_max = max(lower_max, upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(
                        bitcast<u32>(total_min),
                        bitcast<u32>(total_max),
                        0u,
                        0u,
                    );
            }
            let published = workgroupUniformLoad(&subgroup_vector_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return MinMax_i32(bitcast<i32>(published.x), bitcast<i32>(published.y));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(low);
        let partial_max = subgroupMax(high);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + 2u * (ctx.subgroup_id) + 0u] = bitcast<u32>(partial_min);
            scratch[first + 2u * (ctx.subgroup_id) + 1u] = bitcast<u32>(partial_max);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + 2u * (lane) + 0u] = bitcast<u32>(low);
        scratch[first + 2u * (lane) + 1u] = bitcast<u32>(high);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_min = bitcast<i32>(scratch[first + 2u * (lane) + 0u]);
            let upper_min = bitcast<i32>(scratch[first + 2u * (lane + remaining) + 0u]);
            scratch[first + 2u * (lane) + 0u] = bitcast<u32>(min(lower_min, upper_min));
            let lower_max = bitcast<i32>(scratch[first + 2u * (lane) + 1u]);
            let upper_max = bitcast<i32>(scratch[first + 2u * (lane + remaining) + 1u]);
            scratch[first + 2u * (lane) + 1u] = bitcast<u32>(max(lower_max, upper_max));
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = MinMax_i32(
            bitcast<i32>(workgroupUniformLoad(&scratch[first + 2u * (0u) + 0u])),
            bitcast<i32>(workgroupUniformLoad(&scratch[first + 2u * (0u) + 1u])),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `low` contributions and the maximum of all
/// lanes' `high` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces a `reduce_min` call and a `reduce_max` call with a single
/// pass over the workgroup. When you need only one of the two, call that function.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Each lane passes the range of its own data:
///
/// - a lane with one value passes it as both `low` and `high`;
/// - a lane that has already combined several values passes their minimum as
///   `low` and their maximum as `high`;
/// - a lane with no data passes `4294967295u` as `low` and `0u` as `high`; it must still call.
///
/// `low` and `high` are combined independently, so `low` may exceed `high`.
///
/// When no lane has data, `min` is `4294967295u` and `max` is `0u`.
/// `min` then exceeds `max`, which no data can produce when each lane's
/// `low` is at most its `high`; test for it to detect an empty workgroup.
///
/// Compares integers exactly across the full input range.
///
/// `min` is bit-identical to `reduce_min` of `low`, and `max` to `reduce_max` of `high`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min_max
/// @variant type=u32
/// Successful computation requires at least `2 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_max_u32(low: u32, high: u32, ctx: WorkgroupContext) -> MinMax_u32 {
    let first = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_u32();
    }
    let result = reduce_min_max_u32_scratch(low, high, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_max_u32_scratch(
    low: u32,
    high: u32,
    ctx: WorkgroupContext,
    first: u32,
) -> MinMax_u32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(low);
            let partial_max = subgroupMax(high);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + 2u * (ctx.subgroup_id) + 0u] = bitcast<u32>(partial_min);
                scratch[first + 2u * (ctx.subgroup_id) + 1u] = bitcast<u32>(partial_max);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_min = 4294967295u;
            var upper_max = 0u;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_min = bitcast<u32>(scratch[first + 2u * (slot) + 0u]);
                upper_min = min(lower_min, upper_min);
                let lower_max = bitcast<u32>(scratch[first + 2u * (slot) + 1u]);
                upper_max = max(lower_max, upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(
                        bitcast<u32>(total_min),
                        bitcast<u32>(total_max),
                        0u,
                        0u,
                    );
            }
            let published = workgroupUniformLoad(&subgroup_vector_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return MinMax_u32(bitcast<u32>(published.x), bitcast<u32>(published.y));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(low);
        let partial_max = subgroupMax(high);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + 2u * (ctx.subgroup_id) + 0u] = bitcast<u32>(partial_min);
            scratch[first + 2u * (ctx.subgroup_id) + 1u] = bitcast<u32>(partial_max);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + 2u * (lane) + 0u] = bitcast<u32>(low);
        scratch[first + 2u * (lane) + 1u] = bitcast<u32>(high);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_min = bitcast<u32>(scratch[first + 2u * (lane) + 0u]);
            let upper_min = bitcast<u32>(scratch[first + 2u * (lane + remaining) + 0u]);
            scratch[first + 2u * (lane) + 0u] = bitcast<u32>(min(lower_min, upper_min));
            let lower_max = bitcast<u32>(scratch[first + 2u * (lane) + 1u]);
            let upper_max = bitcast<u32>(scratch[first + 2u * (lane + remaining) + 1u]);
            scratch[first + 2u * (lane) + 1u] = bitcast<u32>(max(lower_max, upper_max));
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = MinMax_u32(
            bitcast<u32>(workgroupUniformLoad(&scratch[first + 2u * (0u) + 0u])),
            bitcast<u32>(workgroupUniformLoad(&scratch[first + 2u * (0u) + 1u])),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `low` contributions and the maximum of all
/// lanes' `high` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces a `reduce_min` call and a `reduce_max` call with a single
/// pass over the workgroup. When you need only one of the two, call that function.
///
/// With `subgroups` in workgroups above 128 lanes, one call may be no faster
/// than the two separate calls.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Each lane passes the range of its own data:
///
/// - a lane with one value passes it as both `low` and `high`;
/// - a lane that has already combined several values passes their minimum as
///   `low` and their maximum as `high`;
/// - a lane with no data passes `vec2f(bitcast<f32>(0x7f7fffffu))` as `low` and `vec2f(-bitcast<f32>(0x7f7fffffu))` as `high`; it must still call.
///
/// `low` and `high` are combined independently, so `low` may exceed `high`.
///
/// When no lane has data, `min` is `vec2f(bitcast<f32>(0x7f7fffffu))` and `max` is `vec2f(-bitcast<f32>(0x7f7fffffu))`.
/// `min` then exceeds `max` in every component, which no data can produce when each lane's
/// `low` is at most its `high`; test for it to detect an empty workgroup.
///
/// Combines each component separately.
///
/// `min` combines the lanes' `low` in the same order as `reduce_min`, and `max`
/// combines their `high` in the same order as `reduce_max`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min_max
/// @variant type=vec2f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_max_vec2f(low: vec2f, high: vec2f, ctx: WorkgroupContext) -> MinMax_vec2f {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_vec2f();
    }
    let result = reduce_min_max_vec2f_scratch(low, high, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_max_vec2f_scratch(
    low: vec2f,
    high: vec2f,
    ctx: WorkgroupContext,
    first: u32,
) -> MinMax_vec2f {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(low);
            let partial_max = subgroupMax(high);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec2u>(partial_min);
                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;
                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;
                }
                {
                    let words = bitcast<vec2u>(partial_max);
                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.x;
                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.y;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_min = vec2f(bitcast<f32>(0x7f7fffffu));
            var upper_max = vec2f(-bitcast<f32>(0x7f7fffffu));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_min = bitcast<vec2f>(
                        vec2u(scratch[first + 4u * (slot) + 0u], scratch[first + 4u * (slot) + 1u]),
                    );
                upper_min = min(lower_min, upper_min);
                let lower_max = bitcast<vec2f>(
                        vec2u(scratch[first + 4u * (slot) + 2u], scratch[first + 4u * (slot) + 3u]),
                    );
                upper_max = max(lower_max, upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(
                        bitcast<vec2u>(total_min),
                        bitcast<vec2u>(total_max),
                    );
            }
            let published = workgroupUniformLoad(&subgroup_vector_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return MinMax_vec2f(bitcast<vec2f>(published.xy), bitcast<vec2f>(published.zw));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(low);
        let partial_max = subgroupMax(high);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec2u>(partial_min);
                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;
                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;
            }
            {
                let words = bitcast<vec2u>(partial_max);
                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.x;
                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.y;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec2u>(low);
            scratch[first + 4u * (lane) + 0u] = words.x;
            scratch[first + 4u * (lane) + 1u] = words.y;
        }
        {
            let words = bitcast<vec2u>(high);
            scratch[first + 4u * (lane) + 2u] = words.x;
            scratch[first + 4u * (lane) + 3u] = words.y;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_min = bitcast<vec2f>(
                    vec2u(scratch[first + 4u * (lane) + 0u], scratch[first + 4u * (lane) + 1u]),
                );
            let upper_min = bitcast<vec2f>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                    ),
                );
            {
                let words = bitcast<vec2u>(min(lower_min, upper_min));
                scratch[first + 4u * (lane) + 0u] = words.x;
                scratch[first + 4u * (lane) + 1u] = words.y;
            }
            let lower_max = bitcast<vec2f>(
                    vec2u(scratch[first + 4u * (lane) + 2u], scratch[first + 4u * (lane) + 3u]),
                );
            let upper_max = bitcast<vec2f>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 2u],
                        scratch[first + 4u * (lane + remaining) + 3u],
                    ),
                );
            {
                let words = bitcast<vec2u>(max(lower_max, upper_max));
                scratch[first + 4u * (lane) + 2u] = words.x;
                scratch[first + 4u * (lane) + 3u] = words.y;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = MinMax_vec2f(
            bitcast<vec2f>(
                vec2u(
                    workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                    workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                ),
            ),
            bitcast<vec2f>(
                vec2u(
                    workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
                    workgroupUniformLoad(&scratch[first + 4u * (0u) + 3u]),
                ),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `low` contributions and the maximum of all
/// lanes' `high` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces a `reduce_min` call and a `reduce_max` call with a single
/// pass over the workgroup. When you need only one of the two, call that function.
///
/// With `subgroups` in workgroups above 128 lanes, one call may be no faster
/// than the two separate calls.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Each lane passes the range of its own data:
///
/// - a lane with one value passes it as both `low` and `high`;
/// - a lane that has already combined several values passes their minimum as
///   `low` and their maximum as `high`;
/// - a lane with no data passes `vec2i(2147483647i)` as `low` and `vec2i((-2147483647i - 1i))` as `high`; it must still call.
///
/// `low` and `high` are combined independently, so `low` may exceed `high`.
///
/// When no lane has data, `min` is `vec2i(2147483647i)` and `max` is `vec2i((-2147483647i - 1i))`.
/// `min` then exceeds `max` in every component, which no data can produce when each lane's
/// `low` is at most its `high`; test for it to detect an empty workgroup.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// `min` is bit-identical to `reduce_min` of `low`, and `max` to `reduce_max` of `high`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min_max
/// @variant type=vec2i
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_max_vec2i(low: vec2i, high: vec2i, ctx: WorkgroupContext) -> MinMax_vec2i {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_vec2i();
    }
    let result = reduce_min_max_vec2i_scratch(low, high, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_max_vec2i_scratch(
    low: vec2i,
    high: vec2i,
    ctx: WorkgroupContext,
    first: u32,
) -> MinMax_vec2i {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(low);
            let partial_max = subgroupMax(high);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec2u>(partial_min);
                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;
                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;
                }
                {
                    let words = bitcast<vec2u>(partial_max);
                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.x;
                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.y;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_min = vec2i(2147483647i);
            var upper_max = vec2i((-2147483647i - 1i));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_min = bitcast<vec2i>(
                        vec2u(scratch[first + 4u * (slot) + 0u], scratch[first + 4u * (slot) + 1u]),
                    );
                upper_min = min(lower_min, upper_min);
                let lower_max = bitcast<vec2i>(
                        vec2u(scratch[first + 4u * (slot) + 2u], scratch[first + 4u * (slot) + 3u]),
                    );
                upper_max = max(lower_max, upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(
                        bitcast<vec2u>(total_min),
                        bitcast<vec2u>(total_max),
                    );
            }
            let published = workgroupUniformLoad(&subgroup_vector_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return MinMax_vec2i(bitcast<vec2i>(published.xy), bitcast<vec2i>(published.zw));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(low);
        let partial_max = subgroupMax(high);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec2u>(partial_min);
                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;
                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;
            }
            {
                let words = bitcast<vec2u>(partial_max);
                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.x;
                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.y;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec2u>(low);
            scratch[first + 4u * (lane) + 0u] = words.x;
            scratch[first + 4u * (lane) + 1u] = words.y;
        }
        {
            let words = bitcast<vec2u>(high);
            scratch[first + 4u * (lane) + 2u] = words.x;
            scratch[first + 4u * (lane) + 3u] = words.y;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_min = bitcast<vec2i>(
                    vec2u(scratch[first + 4u * (lane) + 0u], scratch[first + 4u * (lane) + 1u]),
                );
            let upper_min = bitcast<vec2i>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                    ),
                );
            {
                let words = bitcast<vec2u>(min(lower_min, upper_min));
                scratch[first + 4u * (lane) + 0u] = words.x;
                scratch[first + 4u * (lane) + 1u] = words.y;
            }
            let lower_max = bitcast<vec2i>(
                    vec2u(scratch[first + 4u * (lane) + 2u], scratch[first + 4u * (lane) + 3u]),
                );
            let upper_max = bitcast<vec2i>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 2u],
                        scratch[first + 4u * (lane + remaining) + 3u],
                    ),
                );
            {
                let words = bitcast<vec2u>(max(lower_max, upper_max));
                scratch[first + 4u * (lane) + 2u] = words.x;
                scratch[first + 4u * (lane) + 3u] = words.y;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = MinMax_vec2i(
            bitcast<vec2i>(
                vec2u(
                    workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                    workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                ),
            ),
            bitcast<vec2i>(
                vec2u(
                    workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
                    workgroupUniformLoad(&scratch[first + 4u * (0u) + 3u]),
                ),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `low` contributions and the maximum of all
/// lanes' `high` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces a `reduce_min` call and a `reduce_max` call with a single
/// pass over the workgroup. When you need only one of the two, call that function.
///
/// With `subgroups` in workgroups above 128 lanes, one call may be no faster
/// than the two separate calls.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Each lane passes the range of its own data:
///
/// - a lane with one value passes it as both `low` and `high`;
/// - a lane that has already combined several values passes their minimum as
///   `low` and their maximum as `high`;
/// - a lane with no data passes `vec2u(4294967295u)` as `low` and `vec2u(0u)` as `high`; it must still call.
///
/// `low` and `high` are combined independently, so `low` may exceed `high`.
///
/// When no lane has data, `min` is `vec2u(4294967295u)` and `max` is `vec2u(0u)`.
/// `min` then exceeds `max` in every component, which no data can produce when each lane's
/// `low` is at most its `high`; test for it to detect an empty workgroup.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// `min` is bit-identical to `reduce_min` of `low`, and `max` to `reduce_max` of `high`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_min_max
/// @variant type=vec2u
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_max_vec2u(low: vec2u, high: vec2u, ctx: WorkgroupContext) -> MinMax_vec2u {
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_vec2u();
    }
    let result = reduce_min_max_vec2u_scratch(low, high, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_min_max_vec2u_scratch(
    low: vec2u,
    high: vec2u,
    ctx: WorkgroupContext,
    first: u32,
) -> MinMax_vec2u {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(low);
            let partial_max = subgroupMax(high);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec2u>(partial_min);
                    scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;
                    scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;
                }
                {
                    let words = bitcast<vec2u>(partial_max);
                    scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.x;
                    scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.y;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_min = vec2u(4294967295u);
            var upper_max = vec2u(0u);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_min = bitcast<vec2u>(
                        vec2u(scratch[first + 4u * (slot) + 0u], scratch[first + 4u * (slot) + 1u]),
                    );
                upper_min = min(lower_min, upper_min);
                let lower_max = bitcast<vec2u>(
                        vec2u(scratch[first + 4u * (slot) + 2u], scratch[first + 4u * (slot) + 3u]),
                    );
                upper_max = max(lower_max, upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(
                        bitcast<vec2u>(total_min),
                        bitcast<vec2u>(total_max),
                    );
            }
            let published = workgroupUniformLoad(&subgroup_vector_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return MinMax_vec2u(bitcast<vec2u>(published.xy), bitcast<vec2u>(published.zw));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(low);
        let partial_max = subgroupMax(high);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec2u>(partial_min);
                scratch[first + 4u * (ctx.subgroup_id) + 0u] = words.x;
                scratch[first + 4u * (ctx.subgroup_id) + 1u] = words.y;
            }
            {
                let words = bitcast<vec2u>(partial_max);
                scratch[first + 4u * (ctx.subgroup_id) + 2u] = words.x;
                scratch[first + 4u * (ctx.subgroup_id) + 3u] = words.y;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec2u>(low);
            scratch[first + 4u * (lane) + 0u] = words.x;
            scratch[first + 4u * (lane) + 1u] = words.y;
        }
        {
            let words = bitcast<vec2u>(high);
            scratch[first + 4u * (lane) + 2u] = words.x;
            scratch[first + 4u * (lane) + 3u] = words.y;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_min = bitcast<vec2u>(
                    vec2u(scratch[first + 4u * (lane) + 0u], scratch[first + 4u * (lane) + 1u]),
                );
            let upper_min = bitcast<vec2u>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 0u],
                        scratch[first + 4u * (lane + remaining) + 1u],
                    ),
                );
            {
                let words = bitcast<vec2u>(min(lower_min, upper_min));
                scratch[first + 4u * (lane) + 0u] = words.x;
                scratch[first + 4u * (lane) + 1u] = words.y;
            }
            let lower_max = bitcast<vec2u>(
                    vec2u(scratch[first + 4u * (lane) + 2u], scratch[first + 4u * (lane) + 3u]),
                );
            let upper_max = bitcast<vec2u>(
                    vec2u(
                        scratch[first + 4u * (lane + remaining) + 2u],
                        scratch[first + 4u * (lane + remaining) + 3u],
                    ),
                );
            {
                let words = bitcast<vec2u>(max(lower_max, upper_max));
                scratch[first + 4u * (lane) + 2u] = words.x;
                scratch[first + 4u * (lane) + 3u] = words.y;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = MinMax_vec2u(
            bitcast<vec2u>(
                vec2u(
                    workgroupUniformLoad(&scratch[first + 4u * (0u) + 0u]),
                    workgroupUniformLoad(&scratch[first + 4u * (0u) + 1u]),
                ),
            ),
            bitcast<vec2u>(
                vec2u(
                    workgroupUniformLoad(&scratch[first + 4u * (0u) + 2u]),
                    workgroupUniformLoad(&scratch[first + 4u * (0u) + 3u]),
                ),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `low` contributions and the maximum of all
/// lanes' `high` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces a `reduce_min` call and a `reduce_max` call with a single
/// pass over the workgroup. When you need only one of the two, call that function.
///
/// With `subgroups` in workgroups above 128 lanes, one call may be no faster
/// than the two separate calls.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Each lane passes the range of its own data:
///
/// - a lane with one value passes it as both `low` and `high`;
/// - a lane that has already combined several values passes their minimum as
///   `low` and their maximum as `high`;
/// - a lane with no data passes `vec3f(bitcast<f32>(0x7f7fffffu))` as `low` and `vec3f(-bitcast<f32>(0x7f7fffffu))` as `high`; it must still call.
///
/// `low` and `high` are combined independently, so `low` may exceed `high`.
///
/// When no lane has data, `min` is `vec3f(bitcast<f32>(0x7f7fffffu))` and `max` is `vec3f(-bitcast<f32>(0x7f7fffffu))`.
/// `min` then exceeds `max` in every component, which no data can produce when each lane's
/// `low` is at most its `high`; test for it to detect an empty workgroup.
///
/// Combines each component separately.
///
/// `min` combines the lanes' `low` in the same order as `reduce_min`, and `max`
/// combines their `high` in the same order as `reduce_max`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte, a 16-byte and a 32-byte workgroup
/// variable per entry point, which count as 16, 16 and 32 bytes toward the
/// device's workgroup storage limit.
///
/// The single pass needs `6 * WORKGROUP_SIZE` free scratch words, more than the
/// default `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE` holds. With fewer free words
/// the function makes two passes in `4 * WORKGROUP_SIZE` words, which returns
/// the same result and is no faster than the two separate calls. To get the
/// single pass, set `SCRATCH_SIZE` to at least `6 * WORKGROUP_SIZE`, plus any
/// scratch words already in use when the function is called.
///
/// @family reduce_min_max
/// @variant type=vec3f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_max_vec3f(low: vec3f, high: vec3f, ctx: WorkgroupContext) -> MinMax_vec3f {
    // Reduce both values in one pass when the scratch has room for them.
    let wide = scratch_try_acquire(6u * WORKGROUP_SIZE, ctx);
    if wide != ARENA_EXHAUSTED {
        let result = reduce_min_max_vec3f_scratch(low, high, ctx, wide);
        scratch_release(wide, ctx);
        return result;
    }

    // Otherwise reduce one value after the other in a region that holds one.
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_vec3f();
    }
    let low_min = reduce_min_vec3f_scratch(low, ctx, first);
    let high_max = reduce_max_vec3f_scratch(high, ctx, first);
    scratch_release(first, ctx);
    return MinMax_vec3f(low_min, high_max);
}

fn reduce_min_max_vec3f_scratch(
    low: vec3f,
    high: vec3f,
    ctx: WorkgroupContext,
    first: u32,
) -> MinMax_vec3f {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(low);
            let partial_max = subgroupMax(high);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec3u>(partial_min);
                    scratch[first + 6u * (ctx.subgroup_id) + 0u] = words.x;
                    scratch[first + 6u * (ctx.subgroup_id) + 1u] = words.y;
                    scratch[first + 6u * (ctx.subgroup_id) + 2u] = words.z;
                }
                {
                    let words = bitcast<vec3u>(partial_max);
                    scratch[first + 6u * (ctx.subgroup_id) + 3u] = words.x;
                    scratch[first + 6u * (ctx.subgroup_id) + 4u] = words.y;
                    scratch[first + 6u * (ctx.subgroup_id) + 5u] = words.z;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_min = vec3f(bitcast<f32>(0x7f7fffffu));
            var upper_max = vec3f(-bitcast<f32>(0x7f7fffffu));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_min = bitcast<vec3f>(
                        vec3u(
                            scratch[first + 6u * (slot) + 0u],
                            scratch[first + 6u * (slot) + 1u],
                            scratch[first + 6u * (slot) + 2u],
                        ),
                    );
                upper_min = min(lower_min, upper_min);
                let lower_max = bitcast<vec3f>(
                        vec3u(
                            scratch[first + 6u * (slot) + 3u],
                            scratch[first + 6u * (slot) + 4u],
                            scratch[first + 6u * (slot) + 5u],
                        ),
                    );
                upper_max = max(lower_max, upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_wide_result = array<vec4u, 2>(
                        vec4u(bitcast<vec3u>(total_min), 0u),
                        vec4u(bitcast<vec3u>(total_max), 0u),
                    );
            }
            let published = workgroupUniformLoad(&subgroup_wide_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return MinMax_vec3f(bitcast<vec3f>(published[0].xyz), bitcast<vec3f>(published[1].xyz));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(low);
        let partial_max = subgroupMax(high);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec3u>(partial_min);
                scratch[first + 6u * (ctx.subgroup_id) + 0u] = words.x;
                scratch[first + 6u * (ctx.subgroup_id) + 1u] = words.y;
                scratch[first + 6u * (ctx.subgroup_id) + 2u] = words.z;
            }
            {
                let words = bitcast<vec3u>(partial_max);
                scratch[first + 6u * (ctx.subgroup_id) + 3u] = words.x;
                scratch[first + 6u * (ctx.subgroup_id) + 4u] = words.y;
                scratch[first + 6u * (ctx.subgroup_id) + 5u] = words.z;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec3u>(low);
            scratch[first + 6u * (lane) + 0u] = words.x;
            scratch[first + 6u * (lane) + 1u] = words.y;
            scratch[first + 6u * (lane) + 2u] = words.z;
        }
        {
            let words = bitcast<vec3u>(high);
            scratch[first + 6u * (lane) + 3u] = words.x;
            scratch[first + 6u * (lane) + 4u] = words.y;
            scratch[first + 6u * (lane) + 5u] = words.z;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_min = bitcast<vec3f>(
                    vec3u(
                        scratch[first + 6u * (lane) + 0u],
                        scratch[first + 6u * (lane) + 1u],
                        scratch[first + 6u * (lane) + 2u],
                    ),
                );
            let upper_min = bitcast<vec3f>(
                    vec3u(
                        scratch[first + 6u * (lane + remaining) + 0u],
                        scratch[first + 6u * (lane + remaining) + 1u],
                        scratch[first + 6u * (lane + remaining) + 2u],
                    ),
                );
            {
                let words = bitcast<vec3u>(min(lower_min, upper_min));
                scratch[first + 6u * (lane) + 0u] = words.x;
                scratch[first + 6u * (lane) + 1u] = words.y;
                scratch[first + 6u * (lane) + 2u] = words.z;
            }
            let lower_max = bitcast<vec3f>(
                    vec3u(
                        scratch[first + 6u * (lane) + 3u],
                        scratch[first + 6u * (lane) + 4u],
                        scratch[first + 6u * (lane) + 5u],
                    ),
                );
            let upper_max = bitcast<vec3f>(
                    vec3u(
                        scratch[first + 6u * (lane + remaining) + 3u],
                        scratch[first + 6u * (lane + remaining) + 4u],
                        scratch[first + 6u * (lane + remaining) + 5u],
                    ),
                );
            {
                let words = bitcast<vec3u>(max(lower_max, upper_max));
                scratch[first + 6u * (lane) + 3u] = words.x;
                scratch[first + 6u * (lane) + 4u] = words.y;
                scratch[first + 6u * (lane) + 5u] = words.z;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = MinMax_vec3f(
            bitcast<vec3f>(
                vec3u(
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 0u]),
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 1u]),
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 2u]),
                ),
            ),
            bitcast<vec3f>(
                vec3u(
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 3u]),
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 4u]),
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 5u]),
                ),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `low` contributions and the maximum of all
/// lanes' `high` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces a `reduce_min` call and a `reduce_max` call with a single
/// pass over the workgroup. When you need only one of the two, call that function.
///
/// With `subgroups` in workgroups above 128 lanes, one call may be no faster
/// than the two separate calls.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Each lane passes the range of its own data:
///
/// - a lane with one value passes it as both `low` and `high`;
/// - a lane that has already combined several values passes their minimum as
///   `low` and their maximum as `high`;
/// - a lane with no data passes `vec3i(2147483647i)` as `low` and `vec3i((-2147483647i - 1i))` as `high`; it must still call.
///
/// `low` and `high` are combined independently, so `low` may exceed `high`.
///
/// When no lane has data, `min` is `vec3i(2147483647i)` and `max` is `vec3i((-2147483647i - 1i))`.
/// `min` then exceeds `max` in every component, which no data can produce when each lane's
/// `low` is at most its `high`; test for it to detect an empty workgroup.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// `min` is bit-identical to `reduce_min` of `low`, and `max` to `reduce_max` of `high`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte, a 16-byte and a 32-byte workgroup
/// variable per entry point, which count as 16, 16 and 32 bytes toward the
/// device's workgroup storage limit.
///
/// The single pass needs `6 * WORKGROUP_SIZE` free scratch words, more than the
/// default `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE` holds. With fewer free words
/// the function makes two passes in `4 * WORKGROUP_SIZE` words, which returns
/// the same result and is no faster than the two separate calls. To get the
/// single pass, set `SCRATCH_SIZE` to at least `6 * WORKGROUP_SIZE`, plus any
/// scratch words already in use when the function is called.
///
/// @family reduce_min_max
/// @variant type=vec3i
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_max_vec3i(low: vec3i, high: vec3i, ctx: WorkgroupContext) -> MinMax_vec3i {
    // Reduce both values in one pass when the scratch has room for them.
    let wide = scratch_try_acquire(6u * WORKGROUP_SIZE, ctx);
    if wide != ARENA_EXHAUSTED {
        let result = reduce_min_max_vec3i_scratch(low, high, ctx, wide);
        scratch_release(wide, ctx);
        return result;
    }

    // Otherwise reduce one value after the other in a region that holds one.
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_vec3i();
    }
    let low_min = reduce_min_vec3i_scratch(low, ctx, first);
    let high_max = reduce_max_vec3i_scratch(high, ctx, first);
    scratch_release(first, ctx);
    return MinMax_vec3i(low_min, high_max);
}

fn reduce_min_max_vec3i_scratch(
    low: vec3i,
    high: vec3i,
    ctx: WorkgroupContext,
    first: u32,
) -> MinMax_vec3i {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(low);
            let partial_max = subgroupMax(high);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec3u>(partial_min);
                    scratch[first + 6u * (ctx.subgroup_id) + 0u] = words.x;
                    scratch[first + 6u * (ctx.subgroup_id) + 1u] = words.y;
                    scratch[first + 6u * (ctx.subgroup_id) + 2u] = words.z;
                }
                {
                    let words = bitcast<vec3u>(partial_max);
                    scratch[first + 6u * (ctx.subgroup_id) + 3u] = words.x;
                    scratch[first + 6u * (ctx.subgroup_id) + 4u] = words.y;
                    scratch[first + 6u * (ctx.subgroup_id) + 5u] = words.z;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_min = vec3i(2147483647i);
            var upper_max = vec3i((-2147483647i - 1i));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_min = bitcast<vec3i>(
                        vec3u(
                            scratch[first + 6u * (slot) + 0u],
                            scratch[first + 6u * (slot) + 1u],
                            scratch[first + 6u * (slot) + 2u],
                        ),
                    );
                upper_min = min(lower_min, upper_min);
                let lower_max = bitcast<vec3i>(
                        vec3u(
                            scratch[first + 6u * (slot) + 3u],
                            scratch[first + 6u * (slot) + 4u],
                            scratch[first + 6u * (slot) + 5u],
                        ),
                    );
                upper_max = max(lower_max, upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_wide_result = array<vec4u, 2>(
                        vec4u(bitcast<vec3u>(total_min), 0u),
                        vec4u(bitcast<vec3u>(total_max), 0u),
                    );
            }
            let published = workgroupUniformLoad(&subgroup_wide_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return MinMax_vec3i(bitcast<vec3i>(published[0].xyz), bitcast<vec3i>(published[1].xyz));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(low);
        let partial_max = subgroupMax(high);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec3u>(partial_min);
                scratch[first + 6u * (ctx.subgroup_id) + 0u] = words.x;
                scratch[first + 6u * (ctx.subgroup_id) + 1u] = words.y;
                scratch[first + 6u * (ctx.subgroup_id) + 2u] = words.z;
            }
            {
                let words = bitcast<vec3u>(partial_max);
                scratch[first + 6u * (ctx.subgroup_id) + 3u] = words.x;
                scratch[first + 6u * (ctx.subgroup_id) + 4u] = words.y;
                scratch[first + 6u * (ctx.subgroup_id) + 5u] = words.z;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec3u>(low);
            scratch[first + 6u * (lane) + 0u] = words.x;
            scratch[first + 6u * (lane) + 1u] = words.y;
            scratch[first + 6u * (lane) + 2u] = words.z;
        }
        {
            let words = bitcast<vec3u>(high);
            scratch[first + 6u * (lane) + 3u] = words.x;
            scratch[first + 6u * (lane) + 4u] = words.y;
            scratch[first + 6u * (lane) + 5u] = words.z;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_min = bitcast<vec3i>(
                    vec3u(
                        scratch[first + 6u * (lane) + 0u],
                        scratch[first + 6u * (lane) + 1u],
                        scratch[first + 6u * (lane) + 2u],
                    ),
                );
            let upper_min = bitcast<vec3i>(
                    vec3u(
                        scratch[first + 6u * (lane + remaining) + 0u],
                        scratch[first + 6u * (lane + remaining) + 1u],
                        scratch[first + 6u * (lane + remaining) + 2u],
                    ),
                );
            {
                let words = bitcast<vec3u>(min(lower_min, upper_min));
                scratch[first + 6u * (lane) + 0u] = words.x;
                scratch[first + 6u * (lane) + 1u] = words.y;
                scratch[first + 6u * (lane) + 2u] = words.z;
            }
            let lower_max = bitcast<vec3i>(
                    vec3u(
                        scratch[first + 6u * (lane) + 3u],
                        scratch[first + 6u * (lane) + 4u],
                        scratch[first + 6u * (lane) + 5u],
                    ),
                );
            let upper_max = bitcast<vec3i>(
                    vec3u(
                        scratch[first + 6u * (lane + remaining) + 3u],
                        scratch[first + 6u * (lane + remaining) + 4u],
                        scratch[first + 6u * (lane + remaining) + 5u],
                    ),
                );
            {
                let words = bitcast<vec3u>(max(lower_max, upper_max));
                scratch[first + 6u * (lane) + 3u] = words.x;
                scratch[first + 6u * (lane) + 4u] = words.y;
                scratch[first + 6u * (lane) + 5u] = words.z;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = MinMax_vec3i(
            bitcast<vec3i>(
                vec3u(
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 0u]),
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 1u]),
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 2u]),
                ),
            ),
            bitcast<vec3i>(
                vec3u(
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 3u]),
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 4u]),
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 5u]),
                ),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `low` contributions and the maximum of all
/// lanes' `high` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces a `reduce_min` call and a `reduce_max` call with a single
/// pass over the workgroup. When you need only one of the two, call that function.
///
/// With `subgroups` in workgroups above 128 lanes, one call may be no faster
/// than the two separate calls.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Each lane passes the range of its own data:
///
/// - a lane with one value passes it as both `low` and `high`;
/// - a lane that has already combined several values passes their minimum as
///   `low` and their maximum as `high`;
/// - a lane with no data passes `vec3u(4294967295u)` as `low` and `vec3u(0u)` as `high`; it must still call.
///
/// `low` and `high` are combined independently, so `low` may exceed `high`.
///
/// When no lane has data, `min` is `vec3u(4294967295u)` and `max` is `vec3u(0u)`.
/// `min` then exceeds `max` in every component, which no data can produce when each lane's
/// `low` is at most its `high`; test for it to detect an empty workgroup.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// `min` is bit-identical to `reduce_min` of `low`, and `max` to `reduce_max` of `high`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte, a 16-byte and a 32-byte workgroup
/// variable per entry point, which count as 16, 16 and 32 bytes toward the
/// device's workgroup storage limit.
///
/// The single pass needs `6 * WORKGROUP_SIZE` free scratch words, more than the
/// default `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE` holds. With fewer free words
/// the function makes two passes in `4 * WORKGROUP_SIZE` words, which returns
/// the same result and is no faster than the two separate calls. To get the
/// single pass, set `SCRATCH_SIZE` to at least `6 * WORKGROUP_SIZE`, plus any
/// scratch words already in use when the function is called.
///
/// @family reduce_min_max
/// @variant type=vec3u
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_max_vec3u(low: vec3u, high: vec3u, ctx: WorkgroupContext) -> MinMax_vec3u {
    // Reduce both values in one pass when the scratch has room for them.
    let wide = scratch_try_acquire(6u * WORKGROUP_SIZE, ctx);
    if wide != ARENA_EXHAUSTED {
        let result = reduce_min_max_vec3u_scratch(low, high, ctx, wide);
        scratch_release(wide, ctx);
        return result;
    }

    // Otherwise reduce one value after the other in a region that holds one.
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_vec3u();
    }
    let low_min = reduce_min_vec3u_scratch(low, ctx, first);
    let high_max = reduce_max_vec3u_scratch(high, ctx, first);
    scratch_release(first, ctx);
    return MinMax_vec3u(low_min, high_max);
}

fn reduce_min_max_vec3u_scratch(
    low: vec3u,
    high: vec3u,
    ctx: WorkgroupContext,
    first: u32,
) -> MinMax_vec3u {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(low);
            let partial_max = subgroupMax(high);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec3u>(partial_min);
                    scratch[first + 6u * (ctx.subgroup_id) + 0u] = words.x;
                    scratch[first + 6u * (ctx.subgroup_id) + 1u] = words.y;
                    scratch[first + 6u * (ctx.subgroup_id) + 2u] = words.z;
                }
                {
                    let words = bitcast<vec3u>(partial_max);
                    scratch[first + 6u * (ctx.subgroup_id) + 3u] = words.x;
                    scratch[first + 6u * (ctx.subgroup_id) + 4u] = words.y;
                    scratch[first + 6u * (ctx.subgroup_id) + 5u] = words.z;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_min = vec3u(4294967295u);
            var upper_max = vec3u(0u);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_min = bitcast<vec3u>(
                        vec3u(
                            scratch[first + 6u * (slot) + 0u],
                            scratch[first + 6u * (slot) + 1u],
                            scratch[first + 6u * (slot) + 2u],
                        ),
                    );
                upper_min = min(lower_min, upper_min);
                let lower_max = bitcast<vec3u>(
                        vec3u(
                            scratch[first + 6u * (slot) + 3u],
                            scratch[first + 6u * (slot) + 4u],
                            scratch[first + 6u * (slot) + 5u],
                        ),
                    );
                upper_max = max(lower_max, upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_wide_result = array<vec4u, 2>(
                        vec4u(bitcast<vec3u>(total_min), 0u),
                        vec4u(bitcast<vec3u>(total_max), 0u),
                    );
            }
            let published = workgroupUniformLoad(&subgroup_wide_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return MinMax_vec3u(bitcast<vec3u>(published[0].xyz), bitcast<vec3u>(published[1].xyz));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(low);
        let partial_max = subgroupMax(high);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec3u>(partial_min);
                scratch[first + 6u * (ctx.subgroup_id) + 0u] = words.x;
                scratch[first + 6u * (ctx.subgroup_id) + 1u] = words.y;
                scratch[first + 6u * (ctx.subgroup_id) + 2u] = words.z;
            }
            {
                let words = bitcast<vec3u>(partial_max);
                scratch[first + 6u * (ctx.subgroup_id) + 3u] = words.x;
                scratch[first + 6u * (ctx.subgroup_id) + 4u] = words.y;
                scratch[first + 6u * (ctx.subgroup_id) + 5u] = words.z;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec3u>(low);
            scratch[first + 6u * (lane) + 0u] = words.x;
            scratch[first + 6u * (lane) + 1u] = words.y;
            scratch[first + 6u * (lane) + 2u] = words.z;
        }
        {
            let words = bitcast<vec3u>(high);
            scratch[first + 6u * (lane) + 3u] = words.x;
            scratch[first + 6u * (lane) + 4u] = words.y;
            scratch[first + 6u * (lane) + 5u] = words.z;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_min = bitcast<vec3u>(
                    vec3u(
                        scratch[first + 6u * (lane) + 0u],
                        scratch[first + 6u * (lane) + 1u],
                        scratch[first + 6u * (lane) + 2u],
                    ),
                );
            let upper_min = bitcast<vec3u>(
                    vec3u(
                        scratch[first + 6u * (lane + remaining) + 0u],
                        scratch[first + 6u * (lane + remaining) + 1u],
                        scratch[first + 6u * (lane + remaining) + 2u],
                    ),
                );
            {
                let words = bitcast<vec3u>(min(lower_min, upper_min));
                scratch[first + 6u * (lane) + 0u] = words.x;
                scratch[first + 6u * (lane) + 1u] = words.y;
                scratch[first + 6u * (lane) + 2u] = words.z;
            }
            let lower_max = bitcast<vec3u>(
                    vec3u(
                        scratch[first + 6u * (lane) + 3u],
                        scratch[first + 6u * (lane) + 4u],
                        scratch[first + 6u * (lane) + 5u],
                    ),
                );
            let upper_max = bitcast<vec3u>(
                    vec3u(
                        scratch[first + 6u * (lane + remaining) + 3u],
                        scratch[first + 6u * (lane + remaining) + 4u],
                        scratch[first + 6u * (lane + remaining) + 5u],
                    ),
                );
            {
                let words = bitcast<vec3u>(max(lower_max, upper_max));
                scratch[first + 6u * (lane) + 3u] = words.x;
                scratch[first + 6u * (lane) + 4u] = words.y;
                scratch[first + 6u * (lane) + 5u] = words.z;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = MinMax_vec3u(
            bitcast<vec3u>(
                vec3u(
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 0u]),
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 1u]),
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 2u]),
                ),
            ),
            bitcast<vec3u>(
                vec3u(
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 3u]),
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 4u]),
                    workgroupUniformLoad(&scratch[first + 6u * (0u) + 5u]),
                ),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `low` contributions and the maximum of all
/// lanes' `high` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces a `reduce_min` call and a `reduce_max` call with a single
/// pass over the workgroup. When you need only one of the two, call that function.
///
/// With `subgroups` in workgroups above 128 lanes, one call may be no faster
/// than the two separate calls.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Each lane passes the range of its own data:
///
/// - a lane with one value passes it as both `low` and `high`;
/// - a lane that has already combined several values passes their minimum as
///   `low` and their maximum as `high`;
/// - a lane with no data passes `vec4f(bitcast<f32>(0x7f7fffffu))` as `low` and `vec4f(-bitcast<f32>(0x7f7fffffu))` as `high`; it must still call.
///
/// `low` and `high` are combined independently, so `low` may exceed `high`.
///
/// When no lane has data, `min` is `vec4f(bitcast<f32>(0x7f7fffffu))` and `max` is `vec4f(-bitcast<f32>(0x7f7fffffu))`.
/// `min` then exceeds `max` in every component, which no data can produce when each lane's
/// `low` is at most its `high`; test for it to detect an empty workgroup.
///
/// Combines each component separately.
///
/// `min` combines the lanes' `low` in the same order as `reduce_min`, and `max`
/// combines their `high` in the same order as `reduce_max`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte, a 16-byte and a 32-byte workgroup
/// variable per entry point, which count as 16, 16 and 32 bytes toward the
/// device's workgroup storage limit.
///
/// The single pass needs `8 * WORKGROUP_SIZE` free scratch words, more than the
/// default `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE` holds. With fewer free words
/// the function makes two passes in `4 * WORKGROUP_SIZE` words, which returns
/// the same result and is no faster than the two separate calls. To get the
/// single pass, set `SCRATCH_SIZE` to at least `8 * WORKGROUP_SIZE`, plus any
/// scratch words already in use when the function is called.
///
/// @family reduce_min_max
/// @variant type=vec4f
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_max_vec4f(low: vec4f, high: vec4f, ctx: WorkgroupContext) -> MinMax_vec4f {
    // Reduce both values in one pass when the scratch has room for them.
    let wide = scratch_try_acquire(8u * WORKGROUP_SIZE, ctx);
    if wide != ARENA_EXHAUSTED {
        let result = reduce_min_max_vec4f_scratch(low, high, ctx, wide);
        scratch_release(wide, ctx);
        return result;
    }

    // Otherwise reduce one value after the other in a region that holds one.
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_vec4f();
    }
    let low_min = reduce_min_vec4f_scratch(low, ctx, first);
    let high_max = reduce_max_vec4f_scratch(high, ctx, first);
    scratch_release(first, ctx);
    return MinMax_vec4f(low_min, high_max);
}

fn reduce_min_max_vec4f_scratch(
    low: vec4f,
    high: vec4f,
    ctx: WorkgroupContext,
    first: u32,
) -> MinMax_vec4f {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(low);
            let partial_max = subgroupMax(high);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec4u>(partial_min);
                    scratch[first + 8u * (ctx.subgroup_id) + 0u] = words.x;
                    scratch[first + 8u * (ctx.subgroup_id) + 1u] = words.y;
                    scratch[first + 8u * (ctx.subgroup_id) + 2u] = words.z;
                    scratch[first + 8u * (ctx.subgroup_id) + 3u] = words.w;
                }
                {
                    let words = bitcast<vec4u>(partial_max);
                    scratch[first + 8u * (ctx.subgroup_id) + 4u] = words.x;
                    scratch[first + 8u * (ctx.subgroup_id) + 5u] = words.y;
                    scratch[first + 8u * (ctx.subgroup_id) + 6u] = words.z;
                    scratch[first + 8u * (ctx.subgroup_id) + 7u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_min = vec4f(bitcast<f32>(0x7f7fffffu));
            var upper_max = vec4f(-bitcast<f32>(0x7f7fffffu));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_min = bitcast<vec4f>(
                        vec4u(
                            scratch[first + 8u * (slot) + 0u],
                            scratch[first + 8u * (slot) + 1u],
                            scratch[first + 8u * (slot) + 2u],
                            scratch[first + 8u * (slot) + 3u],
                        ),
                    );
                upper_min = min(lower_min, upper_min);
                let lower_max = bitcast<vec4f>(
                        vec4u(
                            scratch[first + 8u * (slot) + 4u],
                            scratch[first + 8u * (slot) + 5u],
                            scratch[first + 8u * (slot) + 6u],
                            scratch[first + 8u * (slot) + 7u],
                        ),
                    );
                upper_max = max(lower_max, upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_wide_result = array<vec4u, 2>(
                        bitcast<vec4u>(total_min),
                        bitcast<vec4u>(total_max),
                    );
            }
            let published = workgroupUniformLoad(&subgroup_wide_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return MinMax_vec4f(bitcast<vec4f>(published[0]), bitcast<vec4f>(published[1]));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(low);
        let partial_max = subgroupMax(high);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec4u>(partial_min);
                scratch[first + 8u * (ctx.subgroup_id) + 0u] = words.x;
                scratch[first + 8u * (ctx.subgroup_id) + 1u] = words.y;
                scratch[first + 8u * (ctx.subgroup_id) + 2u] = words.z;
                scratch[first + 8u * (ctx.subgroup_id) + 3u] = words.w;
            }
            {
                let words = bitcast<vec4u>(partial_max);
                scratch[first + 8u * (ctx.subgroup_id) + 4u] = words.x;
                scratch[first + 8u * (ctx.subgroup_id) + 5u] = words.y;
                scratch[first + 8u * (ctx.subgroup_id) + 6u] = words.z;
                scratch[first + 8u * (ctx.subgroup_id) + 7u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec4u>(low);
            scratch[first + 8u * (lane) + 0u] = words.x;
            scratch[first + 8u * (lane) + 1u] = words.y;
            scratch[first + 8u * (lane) + 2u] = words.z;
            scratch[first + 8u * (lane) + 3u] = words.w;
        }
        {
            let words = bitcast<vec4u>(high);
            scratch[first + 8u * (lane) + 4u] = words.x;
            scratch[first + 8u * (lane) + 5u] = words.y;
            scratch[first + 8u * (lane) + 6u] = words.z;
            scratch[first + 8u * (lane) + 7u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_min = bitcast<vec4f>(
                    vec4u(
                        scratch[first + 8u * (lane) + 0u],
                        scratch[first + 8u * (lane) + 1u],
                        scratch[first + 8u * (lane) + 2u],
                        scratch[first + 8u * (lane) + 3u],
                    ),
                );
            let upper_min = bitcast<vec4f>(
                    vec4u(
                        scratch[first + 8u * (lane + remaining) + 0u],
                        scratch[first + 8u * (lane + remaining) + 1u],
                        scratch[first + 8u * (lane + remaining) + 2u],
                        scratch[first + 8u * (lane + remaining) + 3u],
                    ),
                );
            {
                let words = bitcast<vec4u>(min(lower_min, upper_min));
                scratch[first + 8u * (lane) + 0u] = words.x;
                scratch[first + 8u * (lane) + 1u] = words.y;
                scratch[first + 8u * (lane) + 2u] = words.z;
                scratch[first + 8u * (lane) + 3u] = words.w;
            }
            let lower_max = bitcast<vec4f>(
                    vec4u(
                        scratch[first + 8u * (lane) + 4u],
                        scratch[first + 8u * (lane) + 5u],
                        scratch[first + 8u * (lane) + 6u],
                        scratch[first + 8u * (lane) + 7u],
                    ),
                );
            let upper_max = bitcast<vec4f>(
                    vec4u(
                        scratch[first + 8u * (lane + remaining) + 4u],
                        scratch[first + 8u * (lane + remaining) + 5u],
                        scratch[first + 8u * (lane + remaining) + 6u],
                        scratch[first + 8u * (lane + remaining) + 7u],
                    ),
                );
            {
                let words = bitcast<vec4u>(max(lower_max, upper_max));
                scratch[first + 8u * (lane) + 4u] = words.x;
                scratch[first + 8u * (lane) + 5u] = words.y;
                scratch[first + 8u * (lane) + 6u] = words.z;
                scratch[first + 8u * (lane) + 7u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = MinMax_vec4f(
            bitcast<vec4f>(
                vec4u(
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 0u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 1u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 2u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 3u]),
                ),
            ),
            bitcast<vec4f>(
                vec4u(
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 4u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 5u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 6u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 7u]),
                ),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `low` contributions and the maximum of all
/// lanes' `high` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces a `reduce_min` call and a `reduce_max` call with a single
/// pass over the workgroup. When you need only one of the two, call that function.
///
/// With `subgroups` in workgroups above 128 lanes, one call may be no faster
/// than the two separate calls.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Each lane passes the range of its own data:
///
/// - a lane with one value passes it as both `low` and `high`;
/// - a lane that has already combined several values passes their minimum as
///   `low` and their maximum as `high`;
/// - a lane with no data passes `vec4i(2147483647i)` as `low` and `vec4i((-2147483647i - 1i))` as `high`; it must still call.
///
/// `low` and `high` are combined independently, so `low` may exceed `high`.
///
/// When no lane has data, `min` is `vec4i(2147483647i)` and `max` is `vec4i((-2147483647i - 1i))`.
/// `min` then exceeds `max` in every component, which no data can produce when each lane's
/// `low` is at most its `high`; test for it to detect an empty workgroup.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// `min` is bit-identical to `reduce_min` of `low`, and `max` to `reduce_max` of `high`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte, a 16-byte and a 32-byte workgroup
/// variable per entry point, which count as 16, 16 and 32 bytes toward the
/// device's workgroup storage limit.
///
/// The single pass needs `8 * WORKGROUP_SIZE` free scratch words, more than the
/// default `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE` holds. With fewer free words
/// the function makes two passes in `4 * WORKGROUP_SIZE` words, which returns
/// the same result and is no faster than the two separate calls. To get the
/// single pass, set `SCRATCH_SIZE` to at least `8 * WORKGROUP_SIZE`, plus any
/// scratch words already in use when the function is called.
///
/// @family reduce_min_max
/// @variant type=vec4i
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_max_vec4i(low: vec4i, high: vec4i, ctx: WorkgroupContext) -> MinMax_vec4i {
    // Reduce both values in one pass when the scratch has room for them.
    let wide = scratch_try_acquire(8u * WORKGROUP_SIZE, ctx);
    if wide != ARENA_EXHAUSTED {
        let result = reduce_min_max_vec4i_scratch(low, high, ctx, wide);
        scratch_release(wide, ctx);
        return result;
    }

    // Otherwise reduce one value after the other in a region that holds one.
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_vec4i();
    }
    let low_min = reduce_min_vec4i_scratch(low, ctx, first);
    let high_max = reduce_max_vec4i_scratch(high, ctx, first);
    scratch_release(first, ctx);
    return MinMax_vec4i(low_min, high_max);
}

fn reduce_min_max_vec4i_scratch(
    low: vec4i,
    high: vec4i,
    ctx: WorkgroupContext,
    first: u32,
) -> MinMax_vec4i {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(low);
            let partial_max = subgroupMax(high);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec4u>(partial_min);
                    scratch[first + 8u * (ctx.subgroup_id) + 0u] = words.x;
                    scratch[first + 8u * (ctx.subgroup_id) + 1u] = words.y;
                    scratch[first + 8u * (ctx.subgroup_id) + 2u] = words.z;
                    scratch[first + 8u * (ctx.subgroup_id) + 3u] = words.w;
                }
                {
                    let words = bitcast<vec4u>(partial_max);
                    scratch[first + 8u * (ctx.subgroup_id) + 4u] = words.x;
                    scratch[first + 8u * (ctx.subgroup_id) + 5u] = words.y;
                    scratch[first + 8u * (ctx.subgroup_id) + 6u] = words.z;
                    scratch[first + 8u * (ctx.subgroup_id) + 7u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_min = vec4i(2147483647i);
            var upper_max = vec4i((-2147483647i - 1i));
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_min = bitcast<vec4i>(
                        vec4u(
                            scratch[first + 8u * (slot) + 0u],
                            scratch[first + 8u * (slot) + 1u],
                            scratch[first + 8u * (slot) + 2u],
                            scratch[first + 8u * (slot) + 3u],
                        ),
                    );
                upper_min = min(lower_min, upper_min);
                let lower_max = bitcast<vec4i>(
                        vec4u(
                            scratch[first + 8u * (slot) + 4u],
                            scratch[first + 8u * (slot) + 5u],
                            scratch[first + 8u * (slot) + 6u],
                            scratch[first + 8u * (slot) + 7u],
                        ),
                    );
                upper_max = max(lower_max, upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_wide_result = array<vec4u, 2>(
                        bitcast<vec4u>(total_min),
                        bitcast<vec4u>(total_max),
                    );
            }
            let published = workgroupUniformLoad(&subgroup_wide_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return MinMax_vec4i(bitcast<vec4i>(published[0]), bitcast<vec4i>(published[1]));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(low);
        let partial_max = subgroupMax(high);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec4u>(partial_min);
                scratch[first + 8u * (ctx.subgroup_id) + 0u] = words.x;
                scratch[first + 8u * (ctx.subgroup_id) + 1u] = words.y;
                scratch[first + 8u * (ctx.subgroup_id) + 2u] = words.z;
                scratch[first + 8u * (ctx.subgroup_id) + 3u] = words.w;
            }
            {
                let words = bitcast<vec4u>(partial_max);
                scratch[first + 8u * (ctx.subgroup_id) + 4u] = words.x;
                scratch[first + 8u * (ctx.subgroup_id) + 5u] = words.y;
                scratch[first + 8u * (ctx.subgroup_id) + 6u] = words.z;
                scratch[first + 8u * (ctx.subgroup_id) + 7u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec4u>(low);
            scratch[first + 8u * (lane) + 0u] = words.x;
            scratch[first + 8u * (lane) + 1u] = words.y;
            scratch[first + 8u * (lane) + 2u] = words.z;
            scratch[first + 8u * (lane) + 3u] = words.w;
        }
        {
            let words = bitcast<vec4u>(high);
            scratch[first + 8u * (lane) + 4u] = words.x;
            scratch[first + 8u * (lane) + 5u] = words.y;
            scratch[first + 8u * (lane) + 6u] = words.z;
            scratch[first + 8u * (lane) + 7u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_min = bitcast<vec4i>(
                    vec4u(
                        scratch[first + 8u * (lane) + 0u],
                        scratch[first + 8u * (lane) + 1u],
                        scratch[first + 8u * (lane) + 2u],
                        scratch[first + 8u * (lane) + 3u],
                    ),
                );
            let upper_min = bitcast<vec4i>(
                    vec4u(
                        scratch[first + 8u * (lane + remaining) + 0u],
                        scratch[first + 8u * (lane + remaining) + 1u],
                        scratch[first + 8u * (lane + remaining) + 2u],
                        scratch[first + 8u * (lane + remaining) + 3u],
                    ),
                );
            {
                let words = bitcast<vec4u>(min(lower_min, upper_min));
                scratch[first + 8u * (lane) + 0u] = words.x;
                scratch[first + 8u * (lane) + 1u] = words.y;
                scratch[first + 8u * (lane) + 2u] = words.z;
                scratch[first + 8u * (lane) + 3u] = words.w;
            }
            let lower_max = bitcast<vec4i>(
                    vec4u(
                        scratch[first + 8u * (lane) + 4u],
                        scratch[first + 8u * (lane) + 5u],
                        scratch[first + 8u * (lane) + 6u],
                        scratch[first + 8u * (lane) + 7u],
                    ),
                );
            let upper_max = bitcast<vec4i>(
                    vec4u(
                        scratch[first + 8u * (lane + remaining) + 4u],
                        scratch[first + 8u * (lane + remaining) + 5u],
                        scratch[first + 8u * (lane + remaining) + 6u],
                        scratch[first + 8u * (lane + remaining) + 7u],
                    ),
                );
            {
                let words = bitcast<vec4u>(max(lower_max, upper_max));
                scratch[first + 8u * (lane) + 4u] = words.x;
                scratch[first + 8u * (lane) + 5u] = words.y;
                scratch[first + 8u * (lane) + 6u] = words.z;
                scratch[first + 8u * (lane) + 7u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = MinMax_vec4i(
            bitcast<vec4i>(
                vec4u(
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 0u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 1u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 2u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 3u]),
                ),
            ),
            bitcast<vec4i>(
                vec4u(
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 4u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 5u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 6u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 7u]),
                ),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the minimum of all lanes' `low` contributions and the maximum of all
/// lanes' `high` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces a `reduce_min` call and a `reduce_max` call with a single
/// pass over the workgroup. When you need only one of the two, call that function.
///
/// With `subgroups` in workgroups above 128 lanes, one call may be no faster
/// than the two separate calls.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`.
///
/// Each lane passes the range of its own data:
///
/// - a lane with one value passes it as both `low` and `high`;
/// - a lane that has already combined several values passes their minimum as
///   `low` and their maximum as `high`;
/// - a lane with no data passes `vec4u(4294967295u)` as `low` and `vec4u(0u)` as `high`; it must still call.
///
/// `low` and `high` are combined independently, so `low` may exceed `high`.
///
/// When no lane has data, `min` is `vec4u(4294967295u)` and `max` is `vec4u(0u)`.
/// `min` then exceeds `max` in every component, which no data can produce when each lane's
/// `low` is at most its `high`; test for it to detect an empty workgroup.
///
/// Combines each component separately.
///
/// Compares integers exactly across the full input range.
///
/// `min` is bit-identical to `reduce_min` of `low`, and `max` to `reduce_max` of `high`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte, a 16-byte and a 32-byte workgroup
/// variable per entry point, which count as 16, 16 and 32 bytes toward the
/// device's workgroup storage limit.
///
/// The single pass needs `8 * WORKGROUP_SIZE` free scratch words, more than the
/// default `SCRATCH_SIZE` of `4 * WORKGROUP_SIZE` holds. With fewer free words
/// the function makes two passes in `4 * WORKGROUP_SIZE` words, which returns
/// the same result and is no faster than the two separate calls. To get the
/// single pass, set `SCRATCH_SIZE` to at least `8 * WORKGROUP_SIZE`, plus any
/// scratch words already in use when the function is called.
///
/// @family reduce_min_max
/// @variant type=vec4u
/// Successful computation requires at least `4 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_min_max_vec4u(low: vec4u, high: vec4u, ctx: WorkgroupContext) -> MinMax_vec4u {
    // Reduce both values in one pass when the scratch has room for them.
    let wide = scratch_try_acquire(8u * WORKGROUP_SIZE, ctx);
    if wide != ARENA_EXHAUSTED {
        let result = reduce_min_max_vec4u_scratch(low, high, ctx, wide);
        scratch_release(wide, ctx);
        return result;
    }

    // Otherwise reduce one value after the other in a region that holds one.
    let first = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return MinMax_vec4u();
    }
    let low_min = reduce_min_vec4u_scratch(low, ctx, first);
    let high_max = reduce_max_vec4u_scratch(high, ctx, first);
    scratch_release(first, ctx);
    return MinMax_vec4u(low_min, high_max);
}

fn reduce_min_max_vec4u_scratch(
    low: vec4u,
    high: vec4u,
    ctx: WorkgroupContext,
    first: u32,
) -> MinMax_vec4u {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_min = subgroupMin(low);
            let partial_max = subgroupMax(high);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                {
                    let words = bitcast<vec4u>(partial_min);
                    scratch[first + 8u * (ctx.subgroup_id) + 0u] = words.x;
                    scratch[first + 8u * (ctx.subgroup_id) + 1u] = words.y;
                    scratch[first + 8u * (ctx.subgroup_id) + 2u] = words.z;
                    scratch[first + 8u * (ctx.subgroup_id) + 3u] = words.w;
                }
                {
                    let words = bitcast<vec4u>(partial_max);
                    scratch[first + 8u * (ctx.subgroup_id) + 4u] = words.x;
                    scratch[first + 8u * (ctx.subgroup_id) + 5u] = words.y;
                    scratch[first + 8u * (ctx.subgroup_id) + 6u] = words.z;
                    scratch[first + 8u * (ctx.subgroup_id) + 7u] = words.w;
                }
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_min = vec4u(4294967295u);
            var upper_max = vec4u(0u);
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_min = bitcast<vec4u>(
                        vec4u(
                            scratch[first + 8u * (slot) + 0u],
                            scratch[first + 8u * (slot) + 1u],
                            scratch[first + 8u * (slot) + 2u],
                            scratch[first + 8u * (slot) + 3u],
                        ),
                    );
                upper_min = min(lower_min, upper_min);
                let lower_max = bitcast<vec4u>(
                        vec4u(
                            scratch[first + 8u * (slot) + 4u],
                            scratch[first + 8u * (slot) + 5u],
                            scratch[first + 8u * (slot) + 6u],
                            scratch[first + 8u * (slot) + 7u],
                        ),
                    );
                upper_max = max(lower_max, upper_max);
            }
            let total_min = subgroupMin(upper_min);
            let total_max = subgroupMax(upper_max);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_wide_result = array<vec4u, 2>(
                        bitcast<vec4u>(total_min),
                        bitcast<vec4u>(total_max),
                    );
            }
            let published = workgroupUniformLoad(&subgroup_wide_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return MinMax_vec4u(bitcast<vec4u>(published[0]), bitcast<vec4u>(published[1]));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_min = subgroupMin(low);
        let partial_max = subgroupMax(high);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            {
                let words = bitcast<vec4u>(partial_min);
                scratch[first + 8u * (ctx.subgroup_id) + 0u] = words.x;
                scratch[first + 8u * (ctx.subgroup_id) + 1u] = words.y;
                scratch[first + 8u * (ctx.subgroup_id) + 2u] = words.z;
                scratch[first + 8u * (ctx.subgroup_id) + 3u] = words.w;
            }
            {
                let words = bitcast<vec4u>(partial_max);
                scratch[first + 8u * (ctx.subgroup_id) + 4u] = words.x;
                scratch[first + 8u * (ctx.subgroup_id) + 5u] = words.y;
                scratch[first + 8u * (ctx.subgroup_id) + 6u] = words.z;
                scratch[first + 8u * (ctx.subgroup_id) + 7u] = words.w;
            }
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        {
            let words = bitcast<vec4u>(low);
            scratch[first + 8u * (lane) + 0u] = words.x;
            scratch[first + 8u * (lane) + 1u] = words.y;
            scratch[first + 8u * (lane) + 2u] = words.z;
            scratch[first + 8u * (lane) + 3u] = words.w;
        }
        {
            let words = bitcast<vec4u>(high);
            scratch[first + 8u * (lane) + 4u] = words.x;
            scratch[first + 8u * (lane) + 5u] = words.y;
            scratch[first + 8u * (lane) + 6u] = words.z;
            scratch[first + 8u * (lane) + 7u] = words.w;
        }
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_min = bitcast<vec4u>(
                    vec4u(
                        scratch[first + 8u * (lane) + 0u],
                        scratch[first + 8u * (lane) + 1u],
                        scratch[first + 8u * (lane) + 2u],
                        scratch[first + 8u * (lane) + 3u],
                    ),
                );
            let upper_min = bitcast<vec4u>(
                    vec4u(
                        scratch[first + 8u * (lane + remaining) + 0u],
                        scratch[first + 8u * (lane + remaining) + 1u],
                        scratch[first + 8u * (lane + remaining) + 2u],
                        scratch[first + 8u * (lane + remaining) + 3u],
                    ),
                );
            {
                let words = bitcast<vec4u>(min(lower_min, upper_min));
                scratch[first + 8u * (lane) + 0u] = words.x;
                scratch[first + 8u * (lane) + 1u] = words.y;
                scratch[first + 8u * (lane) + 2u] = words.z;
                scratch[first + 8u * (lane) + 3u] = words.w;
            }
            let lower_max = bitcast<vec4u>(
                    vec4u(
                        scratch[first + 8u * (lane) + 4u],
                        scratch[first + 8u * (lane) + 5u],
                        scratch[first + 8u * (lane) + 6u],
                        scratch[first + 8u * (lane) + 7u],
                    ),
                );
            let upper_max = bitcast<vec4u>(
                    vec4u(
                        scratch[first + 8u * (lane + remaining) + 4u],
                        scratch[first + 8u * (lane + remaining) + 5u],
                        scratch[first + 8u * (lane + remaining) + 6u],
                        scratch[first + 8u * (lane + remaining) + 7u],
                    ),
                );
            {
                let words = bitcast<vec4u>(max(lower_max, upper_max));
                scratch[first + 8u * (lane) + 4u] = words.x;
                scratch[first + 8u * (lane) + 5u] = words.y;
                scratch[first + 8u * (lane) + 6u] = words.z;
                scratch[first + 8u * (lane) + 7u] = words.w;
            }
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = MinMax_vec4u(
            bitcast<vec4u>(
                vec4u(
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 0u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 1u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 2u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 3u]),
                ),
            ),
            bitcast<vec4u>(
                vec4u(
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 4u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 5u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 6u]),
                    workgroupUniformLoad(&scratch[first + 8u * (0u) + 7u]),
                ),
            ),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// A workgroup's sum beside the sum of its lanes' counts, from `reduce_sum_count`.
/// @family SumCount
/// @variant type=f32
public struct SumCount_f32 {
    /// The sum of all lanes' `value` contributions.
    sum: f32,
    /// The sum of all lanes' `count` contributions.
    count: u32,
}

/// A workgroup's sum beside the sum of its lanes' counts, from `reduce_sum_count`.
/// @family SumCount
/// @variant type=i32
public struct SumCount_i32 {
    /// The sum of all lanes' `value` contributions.
    sum: i32,
    /// The sum of all lanes' `count` contributions.
    count: u32,
}

/// A workgroup's sum beside the sum of its lanes' counts, from `reduce_sum_count`.
/// @family SumCount
/// @variant type=u32
public struct SumCount_u32 {
    /// The sum of all lanes' `value` contributions.
    sum: u32,
    /// The sum of all lanes' `count` contributions.
    count: u32,
}

/// Returns the sum of all lanes' `value` contributions and the sum of all lanes'
/// `count` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces two `reduce_sum` calls, one for `value` and one for `count`,
/// with a single pass over the workgroup. Use it to total the lanes that hold
/// data and count them together, as an average needs.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0.0` as `value` and `0u` as `count` from lanes with no data to
///   contribute; they must still call.
///
/// A lane with one value passes `1u` as `count`. A lane that has already added
/// several values passes their sum and their number.
///
/// Requires finite intermediate sums.
/// Floating-point results are order-dependent and may lose precision;
/// no fixed error bound is promised.
///
/// `sum` combines the lanes' `value` in the same order as `reduce_sum`.
/// `count` wraps modulo 2^32 and is bit-identical to `reduce_sum` of `count`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// The `subgroups` feature changes the order in which values are combined, so
/// `sum` may differ between settings.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_sum_count
/// @variant type=f32
/// Successful computation requires at least `2 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_count_f32(value: f32, count: u32, ctx: WorkgroupContext) -> SumCount_f32 {
    let first = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return SumCount_f32();
    }
    let result = reduce_sum_count_f32_scratch(value, count, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_count_f32_scratch(
    value: f32,
    count: u32,
    ctx: WorkgroupContext,
    first: u32,
) -> SumCount_f32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_sum = subgroupAdd(value);
            let partial_count = subgroupAdd(count);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + 2u * (ctx.subgroup_id) + 0u] = bitcast<u32>(partial_sum);
                scratch[first + 2u * (ctx.subgroup_id) + 1u] = bitcast<u32>(partial_count);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_sum = 0.0;
            var upper_count = 0u;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_sum = bitcast<f32>(scratch[first + 2u * (slot) + 0u]);
                upper_sum = lower_sum + upper_sum;
                let lower_count = bitcast<u32>(scratch[first + 2u * (slot) + 1u]);
                upper_count = lower_count + upper_count;
            }
            let total_sum = subgroupAdd(upper_sum);
            let total_count = subgroupAdd(upper_count);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(
                        bitcast<u32>(total_sum),
                        bitcast<u32>(total_count),
                        0u,
                        0u,
                    );
            }
            let published = workgroupUniformLoad(&subgroup_vector_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return SumCount_f32(bitcast<f32>(published.x), bitcast<u32>(published.y));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_sum = subgroupAdd(value);
        let partial_count = subgroupAdd(count);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + 2u * (ctx.subgroup_id) + 0u] = bitcast<u32>(partial_sum);
            scratch[first + 2u * (ctx.subgroup_id) + 1u] = bitcast<u32>(partial_count);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + 2u * (lane) + 0u] = bitcast<u32>(value);
        scratch[first + 2u * (lane) + 1u] = bitcast<u32>(count);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_sum = bitcast<f32>(scratch[first + 2u * (lane) + 0u]);
            let upper_sum = bitcast<f32>(scratch[first + 2u * (lane + remaining) + 0u]);
            scratch[first + 2u * (lane) + 0u] = bitcast<u32>(lower_sum + upper_sum);
            let lower_count = bitcast<u32>(scratch[first + 2u * (lane) + 1u]);
            let upper_count = bitcast<u32>(scratch[first + 2u * (lane + remaining) + 1u]);
            scratch[first + 2u * (lane) + 1u] = bitcast<u32>(lower_count + upper_count);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = SumCount_f32(
            bitcast<f32>(workgroupUniformLoad(&scratch[first + 2u * (0u) + 0u])),
            bitcast<u32>(workgroupUniformLoad(&scratch[first + 2u * (0u) + 1u])),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions and the sum of all lanes'
/// `count` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces two `reduce_sum` calls, one for `value` and one for `count`,
/// with a single pass over the workgroup. Use it to total the lanes that hold
/// data and count them together, as an average needs.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0i` as `value` and `0u` as `count` from lanes with no data to
///   contribute; they must still call.
///
/// A lane with one value passes `1u` as `count`. A lane that has already added
/// several values passes their sum and their number.
///
/// Integer sums wrap modulo 2^32, as does `count`.
///
/// `sum` and `count` are bit-identical to `reduce_sum` of `value` and of `count`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_sum_count
/// @variant type=i32
/// Successful computation requires at least `2 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_count_i32(value: i32, count: u32, ctx: WorkgroupContext) -> SumCount_i32 {
    let first = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return SumCount_i32();
    }
    let result = reduce_sum_count_i32_scratch(value, count, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_count_i32_scratch(
    value: i32,
    count: u32,
    ctx: WorkgroupContext,
    first: u32,
) -> SumCount_i32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_sum = subgroupAdd(value);
            let partial_count = subgroupAdd(count);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + 2u * (ctx.subgroup_id) + 0u] = bitcast<u32>(partial_sum);
                scratch[first + 2u * (ctx.subgroup_id) + 1u] = bitcast<u32>(partial_count);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_sum = 0i;
            var upper_count = 0u;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_sum = bitcast<i32>(scratch[first + 2u * (slot) + 0u]);
                upper_sum = lower_sum + upper_sum;
                let lower_count = bitcast<u32>(scratch[first + 2u * (slot) + 1u]);
                upper_count = lower_count + upper_count;
            }
            let total_sum = subgroupAdd(upper_sum);
            let total_count = subgroupAdd(upper_count);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(
                        bitcast<u32>(total_sum),
                        bitcast<u32>(total_count),
                        0u,
                        0u,
                    );
            }
            let published = workgroupUniformLoad(&subgroup_vector_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return SumCount_i32(bitcast<i32>(published.x), bitcast<u32>(published.y));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_sum = subgroupAdd(value);
        let partial_count = subgroupAdd(count);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + 2u * (ctx.subgroup_id) + 0u] = bitcast<u32>(partial_sum);
            scratch[first + 2u * (ctx.subgroup_id) + 1u] = bitcast<u32>(partial_count);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + 2u * (lane) + 0u] = bitcast<u32>(value);
        scratch[first + 2u * (lane) + 1u] = bitcast<u32>(count);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_sum = bitcast<i32>(scratch[first + 2u * (lane) + 0u]);
            let upper_sum = bitcast<i32>(scratch[first + 2u * (lane + remaining) + 0u]);
            scratch[first + 2u * (lane) + 0u] = bitcast<u32>(lower_sum + upper_sum);
            let lower_count = bitcast<u32>(scratch[first + 2u * (lane) + 1u]);
            let upper_count = bitcast<u32>(scratch[first + 2u * (lane + remaining) + 1u]);
            scratch[first + 2u * (lane) + 1u] = bitcast<u32>(lower_count + upper_count);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = SumCount_i32(
            bitcast<i32>(workgroupUniformLoad(&scratch[first + 2u * (0u) + 0u])),
            bitcast<u32>(workgroupUniformLoad(&scratch[first + 2u * (0u) + 1u])),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

/// Returns the sum of all lanes' `value` contributions and the sum of all lanes'
/// `count` contributions to every lane.
/// Workgroup collective; compute stage only.
///
/// One call replaces two `reduce_sum` calls, one for `value` and one for `count`,
/// with a single pass over the workgroup. Use it to total the lanes that hold
/// data and count them together, as an average needs.
///
/// The caller must:
///
/// - set `WORKGROUP_SIZE` to the entry point's total invocations (any positive
///   size, including one and sizes that are not powers of two);
/// - call from every lane, in workgroup-uniform control flow and in the same order;
/// - pass the entry point's `WorkgroupContext` unchanged as `ctx`;
/// - pass `0u` as `value` and `0u` as `count` from lanes with no data to
///   contribute; they must still call.
///
/// A lane with one value passes `1u` as `count`. A lane that has already added
/// several values passes their sum and their number.
///
/// Integer sums wrap modulo 2^32, as does `count`.
///
/// `sum` and `count` are bit-identical to `reduce_sum` of `value` and of `count`.
///
/// Both fields of the result are workgroup-uniform, so they can control a branch
/// or loop that calls more collectives.
///
/// With `subgroups`, also uses a 4-byte and a 16-byte workgroup variable per
/// entry point, which count as 16 bytes each toward the device's workgroup
/// storage limit.
///
/// @family reduce_sum_count
/// @variant type=u32
/// Successful computation requires at least `2 * WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
/// @scratch bits
public fn reduce_sum_count_u32(value: u32, count: u32, ctx: WorkgroupContext) -> SumCount_u32 {
    let first = scratch_acquire(2u * WORKGROUP_SIZE, ctx);
    if first == ARENA_EXHAUSTED {
        return SumCount_u32();
    }
    let result = reduce_sum_count_u32_scratch(value, count, ctx, first);
    scratch_release(first, ctx);
    return result;
}

fn reduce_sum_count_u32_scratch(
    value: u32,
    count: u32,
    ctx: WorkgroupContext,
    first: u32,
) -> SumCount_u32 {
    require_workgroup_config();
    let lane = ctx.index;

    // In large workgroups, every subgroup combines all the partials itself
    // instead of halving them over several barrier rounds. On Apple M1 Max, with
    // 32-lane subgroups, this was faster from 256 lanes up and slower up to 128.
    // `WORKGROUP_SIZE` is fixed at pipeline creation, so each pipeline compiles
    // only one of the two stages.
    @if(subgroups) {
        if WORKGROUP_SIZE > 128u {
            let partial_sum = subgroupAdd(value);
            let partial_count = subgroupAdd(count);
            // `rank` is this lane's position among its subgroup's active lanes,
            // and `lanes` their number. Rank `0` writes the partial; this assumes
            // nothing about how lanes map to subgroups.
            let rank = subgroupExclusiveAdd(1u);
            let lanes = subgroupAdd(1u);
            if rank == 0u {
                scratch[first + 2u * (ctx.subgroup_id) + 0u] = bitcast<u32>(partial_sum);
                scratch[first + 2u * (ctx.subgroup_id) + 1u] = bitcast<u32>(partial_count);
            }
            // Every partial is stored before any lane reads them.
            workgroupBarrier();

            // Each lane combines every `lanes`-th partial, then its subgroup
            // combines its lanes, so every subgroup holds the full result.
            var upper_sum = 0u;
            var upper_count = 0u;
            for(var slot = rank; slot < ctx.num_subgroups; slot += lanes) {
                let lower_sum = bitcast<u32>(scratch[first + 2u * (slot) + 0u]);
                upper_sum = lower_sum + upper_sum;
                let lower_count = bitcast<u32>(scratch[first + 2u * (slot) + 1u]);
                upper_count = lower_count + upper_count;
            }
            let total_sum = subgroupAdd(upper_sum);
            let total_count = subgroupAdd(upper_count);

            // The result is the same everywhere but not workgroup-uniform to
            // WGSL's analysis; publish it through a workgroup variable. The
            // previous call's readers finished before its release barrier.
            if lane == 0u {
                subgroup_vector_result = vec4u(
                        bitcast<u32>(total_sum),
                        bitcast<u32>(total_count),
                        0u,
                        0u,
                    );
            }
            let published = workgroupUniformLoad(&subgroup_vector_result);
            // Let every lane finish reading before another collective overwrites
            // the borrowed region or another reduction overwrites the result.
            workgroupBarrier();
            return SumCount_u32(bitcast<u32>(published.x), bitcast<u32>(published.y));
        }
    }

    // Store one contribution per subgroup, or per lane without `subgroups`.
    @if(subgroups) {
        let partial_sum = subgroupAdd(value);
        let partial_count = subgroupAdd(count);
        // Choose one writer per subgroup without assuming how lanes map to subgroups.
        // Naga 30 has no `subgroupElect`, so use the first active lane's index.
        let leader = subgroupBroadcastFirst(lane);
        if lane == leader {
            scratch[first + 2u * (ctx.subgroup_id) + 0u] = bitcast<u32>(partial_sum);
            scratch[first + 2u * (ctx.subgroup_id) + 1u] = bitcast<u32>(partial_count);
        }
        // Uniformity analysis treats `ctx.num_subgroups` as non-uniform because
        // its struct also holds per-lane values. Store it for a uniform read below.
        if lane == 0u {
            subgroup_count = ctx.num_subgroups;
        }
    }
    @if(!subgroups) {
        scratch[first + 2u * (lane) + 0u] = bitcast<u32>(value);
        scratch[first + 2u * (lane) + 1u] = bitcast<u32>(count);
    }

    // Wait for contributions before combining them. `workgroupUniformLoad`
    // supplies this barrier with `subgroups`; otherwise, only multiple lanes
    // need a barrier here. A single contribution skips the combining loop.
    @if(subgroups)
    var remaining_count = workgroupUniformLoad(&subgroup_count);
    @if(!subgroups)
    var remaining_count = WORKGROUP_SIZE;
    @if(!subgroups) {
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    while remaining_count > 1u {
        // Combine pairs into the lower slots, leaving any unpaired value there.
        // Each participating lane reads a separate pair and writes its lower slot.
        let pairs = remaining_count / 2u;
        let remaining = remaining_count - pairs;
        if lane < pairs {
            let lower_sum = bitcast<u32>(scratch[first + 2u * (lane) + 0u]);
            let upper_sum = bitcast<u32>(scratch[first + 2u * (lane + remaining) + 0u]);
            scratch[first + 2u * (lane) + 0u] = bitcast<u32>(lower_sum + upper_sum);
            let lower_count = bitcast<u32>(scratch[first + 2u * (lane) + 1u]);
            let upper_count = bitcast<u32>(scratch[first + 2u * (lane + remaining) + 1u]);
            scratch[first + 2u * (lane) + 1u] = bitcast<u32>(lower_count + upper_count);
        }
        remaining_count = remaining;
        // Finish these writes before the next round reads them. The final round
        // relies on the barrier in `workgroupUniformLoad` below.
        if remaining_count > 1u {
            workgroupBarrier();
        }
    }

    // Wait for the final write and read a workgroup-uniform result.
    let result = SumCount_u32(
            bitcast<u32>(workgroupUniformLoad(&scratch[first + 2u * (0u) + 0u])),
            bitcast<u32>(workgroupUniformLoad(&scratch[first + 2u * (0u) + 1u])),
        );
    // Let every lane finish reading before another collective overwrites the borrowed region.
    workgroupBarrier();
    return result;
}

// Generated from src/shaders/collections/workgroup/id_counter.test.wesl.j2. Do not edit.
import nibe_gpu::collections::workgroup::id_counter::{
    IdCounterGrant,
    WorkgroupIdCounter,
    id_counter_create,
    id_counter_destroy,
    id_counter_next,
    id_counter_none,
    id_counter_ok,
    id_counter_refused,
    id_counter_take,
    id_counter_take_batch,
    id_counter_take_up_to
};

import nibe_gpu::collections::workgroup::id_counter::{
    IdCounterSetGrant_vec2u,
    WorkgroupIdCounterSet_vec2u,
    id_counter_set_create_vec2u,
    id_counter_set_destroy_vec2u,
    id_counter_set_ok_vec2u,
    id_counter_set_take_batch_vec2u,
    id_counter_set_take_up_to_batch_vec2u,
    id_counter_set_take_up_to_vec2u,
    id_counter_set_take_vec2u
};

import nibe_gpu::collections::workgroup::id_counter::{
    IdCounterSetGrant_vec3u,
    WorkgroupIdCounterSet_vec3u,
    id_counter_set_create_vec3u,
    id_counter_set_destroy_vec3u,
    id_counter_set_ok_vec3u,
    id_counter_set_take_batch_vec3u,
    id_counter_set_take_up_to_batch_vec3u,
    id_counter_set_take_up_to_vec3u,
    id_counter_set_take_vec3u
};

import nibe_gpu::collections::workgroup::id_counter::{
    IdCounterSetGrant_vec4u,
    WorkgroupIdCounterSet_vec4u,
    id_counter_set_create_vec4u,
    id_counter_set_destroy_vec4u,
    id_counter_set_ok_vec4u,
    id_counter_set_take_batch_vec4u,
    id_counter_set_take_up_to_batch_vec4u,
    id_counter_set_take_up_to_vec4u,
    id_counter_set_take_vec4u
};

import nibe_gpu::collectives::reduce::reduce_sum_u32;
import workgroup::arena::allocation_ok;
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    ATOMIC_SCRATCH_SIZE,
    SCRATCH_SIZE,
    atomic_scratch,
    atomic_scratch_acquire,
    atomic_scratch_max_missing,
    atomic_scratch_release
};

// With 64 atomic words, pool blocks hold one word. The ordinary buffer leaves
// room for the reductions' `WORKGROUP_SIZE` words at every tested size up to 1024.

// A counter starting at 5 with capacity 12 holds 7 IDs. Every lane asks for
// all 7: one lane gets IDs 5 to 11 and the rest are refused. With nothing
// left, a partial take grants none, and a batch of zero changes nothing.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 64u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_id_counter_default_take_and_report(ctx: WorkgroupContext) -> vec4<bool> {
    let counter: WorkgroupIdCounter = id_counter_create(5u, 12u, ctx);
    var result = vec4<bool>(false);
    if id_counter_ok(counter) {
        let id = id_counter_take(counter, 7u);
        let granted = reduce_sum_u32(u32(id != id_counter_none), ctx);
        workgroupBarrier();
        let losers = WORKGROUP_SIZE - 1u;
        result.x = counter.region.first == 62u && counter.region.length == 2u;
        result.y = granted == 1u && (id == id_counter_none || id == 5u);
        result.z = id_counter_next(counter) == 12u && id_counter_refused(counter) == 7u * losers;
        workgroupBarrier();
        let partial: IdCounterGrant = id_counter_take_up_to(counter, 3u);
        let batch = id_counter_take_batch(counter, 0u, ctx);
        workgroupBarrier();
        result.w = partial.count == 0u && batch == id_counter_none
            && id_counter_refused(counter) == 7u * losers + 3u * WORKGROUP_SIZE;
        workgroupBarrier();
        id_counter_destroy(counter, ctx);
    }
    return result;
}

// A set of three counters takes nine words below a single counter's two, and
// a batch takes one unit of (1, 2, 3) IDs per lane from all three. Creation
// without room fails cleanly; destroyed counters free the whole buffer.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 11u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_id_counter_default_set_layout_batch_and_failure(ctx: WorkgroupContext) -> vec4<bool> {
    let counter: WorkgroupIdCounter = id_counter_create(0u, 10u, ctx);
    let counters = id_counter_set_create_vec3u(vec3u(0u, 10u, 20u), vec3u(4096u), ctx);
    let failed = id_counter_create(0u, 10u, ctx);
    var result = vec4<bool>(false);
    result.x = !id_counter_ok(failed) && atomic_scratch_max_missing(ctx) == 2u;
    if id_counter_ok(counter) && id_counter_set_ok_vec3u(counters) {
        result.y = counters.region.first == 0u && counters.region.length == 9u;
        let grant = id_counter_set_take_batch_vec3u(counters, vec3u(1u, 2u, 3u), 1u, ctx);
        workgroupBarrier();
        let n = WORKGROUP_SIZE;
        result.z =
            grant.units == 1u && grant.first.x < n && grant.first.y >= 10u && grant.first.z >= 20u
            && atomicLoad(&atomic_scratch[0u]) == n
            && atomicLoad(&atomic_scratch[1u]) == 10u + 2u * n
            && atomicLoad(&atomic_scratch[2u]) == 20u + 3u * n;
        workgroupBarrier();
        id_counter_destroy(counter, ctx);
        id_counter_set_destroy_vec3u(counters, ctx);
        let whole = atomic_scratch_acquire(11u, ctx);
        result.w = whole.first == 0u;
        if allocation_ok(whole) {
            atomic_scratch_release(whole, ctx);
        }
    }
    return result;
}

// Two sets of 2 counters, each unit taking (1, ..., 2) IDs. Set `roomy`, created
// first, sits above `tight`. Every lane takes one unit from `roomy` alone,
// then one more in a batch. `tight` holds 5 units: lanes take up to one unit
// alone, then up to one in a batch, until the 5 are gone.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 12u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_id_counter_default_set_take_forms_vec2u(ctx: WorkgroupContext) -> vec4<bool> {
    let per_unit = vec2u(1u, 2u);
    // Room for two units per lane at up to 1024 lanes.
    let roomy: WorkgroupIdCounterSet_vec2u = id_counter_set_create_vec2u(
            vec2u(0u),
            vec2u(8192u),
            ctx,
        );
    let tight = id_counter_set_create_vec2u(vec2u(0u), 5u * per_unit, ctx);
    var result = vec4<bool>(false);
    if id_counter_set_ok_vec2u(roomy) && id_counter_set_ok_vec2u(tight) {
        result.x = roomy.region.first == 6u && tight.region.first == 0u
            && tight.region.length == 6u;
        let single: IdCounterSetGrant_vec2u = id_counter_set_take_vec2u(roomy, per_unit, 1u);
        let batch = id_counter_set_take_batch_vec2u(roomy, per_unit, 1u, ctx);
        let roomy_units = reduce_sum_u32(single.units + batch.units, ctx);

        let partial = id_counter_set_take_up_to_vec2u(tight, per_unit, 1u);
        let partial_units = reduce_sum_u32(partial.units, ctx);
        let rest = id_counter_set_take_up_to_batch_vec2u(tight, per_unit, 1u, ctx);
        let rest_units = reduce_sum_u32(rest.units, ctx);
        workgroupBarrier();

        let n_lanes = WORKGROUP_SIZE;
        let first_units = min(n_lanes, 5u);
        let more_units = min(n_lanes, 5u - first_units);
        var roomy_next = true;
        var tight_next = true;
        for(var k = 0u; k < 2u; k++) {
            roomy_next = roomy_next
                && atomicLoad(&atomic_scratch[roomy.region.first + k])
                == 2u * n_lanes * per_unit[k];
            tight_next = tight_next
                && atomicLoad(&atomic_scratch[tight.region.first + k])
                == (first_units + more_units) * per_unit[k];
        }
        result.y = roomy_units == 2u * n_lanes && roomy_next;
        result.z = partial_units == first_units && rest_units == more_units && tight_next;
        workgroupBarrier();
        id_counter_set_destroy_vec2u(roomy, ctx);
        id_counter_set_destroy_vec2u(tight, ctx);
        let whole = atomic_scratch_acquire(12u, ctx);
        result.w = whole.first == 0u;
        if allocation_ok(whole) {
            atomic_scratch_release(whole, ctx);
        }
    }
    return result;
}

// Two sets of 3 counters, each unit taking (1, ..., 3) IDs. Set `roomy`, created
// first, sits above `tight`. Every lane takes one unit from `roomy` alone,
// then one more in a batch. `tight` holds 5 units: lanes take up to one unit
// alone, then up to one in a batch, until the 5 are gone.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 18u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_id_counter_default_set_take_forms_vec3u(ctx: WorkgroupContext) -> vec4<bool> {
    let per_unit = vec3u(1u, 2u, 3u);
    // Room for two units per lane at up to 1024 lanes.
    let roomy: WorkgroupIdCounterSet_vec3u = id_counter_set_create_vec3u(
            vec3u(0u),
            vec3u(8192u),
            ctx,
        );
    let tight = id_counter_set_create_vec3u(vec3u(0u), 5u * per_unit, ctx);
    var result = vec4<bool>(false);
    if id_counter_set_ok_vec3u(roomy) && id_counter_set_ok_vec3u(tight) {
        result.x = roomy.region.first == 9u && tight.region.first == 0u
            && tight.region.length == 9u;
        let single: IdCounterSetGrant_vec3u = id_counter_set_take_vec3u(roomy, per_unit, 1u);
        let batch = id_counter_set_take_batch_vec3u(roomy, per_unit, 1u, ctx);
        let roomy_units = reduce_sum_u32(single.units + batch.units, ctx);

        let partial = id_counter_set_take_up_to_vec3u(tight, per_unit, 1u);
        let partial_units = reduce_sum_u32(partial.units, ctx);
        let rest = id_counter_set_take_up_to_batch_vec3u(tight, per_unit, 1u, ctx);
        let rest_units = reduce_sum_u32(rest.units, ctx);
        workgroupBarrier();

        let n_lanes = WORKGROUP_SIZE;
        let first_units = min(n_lanes, 5u);
        let more_units = min(n_lanes, 5u - first_units);
        var roomy_next = true;
        var tight_next = true;
        for(var k = 0u; k < 3u; k++) {
            roomy_next = roomy_next
                && atomicLoad(&atomic_scratch[roomy.region.first + k])
                == 2u * n_lanes * per_unit[k];
            tight_next = tight_next
                && atomicLoad(&atomic_scratch[tight.region.first + k])
                == (first_units + more_units) * per_unit[k];
        }
        result.y = roomy_units == 2u * n_lanes && roomy_next;
        result.z = partial_units == first_units && rest_units == more_units && tight_next;
        workgroupBarrier();
        id_counter_set_destroy_vec3u(roomy, ctx);
        id_counter_set_destroy_vec3u(tight, ctx);
        let whole = atomic_scratch_acquire(18u, ctx);
        result.w = whole.first == 0u;
        if allocation_ok(whole) {
            atomic_scratch_release(whole, ctx);
        }
    }
    return result;
}

// Two sets of 4 counters, each unit taking (1, ..., 4) IDs. Set `roomy`, created
// first, sits above `tight`. Every lane takes one unit from `roomy` alone,
// then one more in a batch. `tight` holds 5 units: lanes take up to one unit
// alone, then up to one in a batch, until the 5 are gone.
@expects(vec4<bool>(true))
@pipeline_override(ATOMIC_SCRATCH_SIZE, 24u)
@pipeline_override(SCRATCH_SIZE, 1040u)
fn test_id_counter_default_set_take_forms_vec4u(ctx: WorkgroupContext) -> vec4<bool> {
    let per_unit = vec4u(1u, 2u, 3u, 4u);
    // Room for two units per lane at up to 1024 lanes.
    let roomy: WorkgroupIdCounterSet_vec4u = id_counter_set_create_vec4u(
            vec4u(0u),
            vec4u(8192u),
            ctx,
        );
    let tight = id_counter_set_create_vec4u(vec4u(0u), 5u * per_unit, ctx);
    var result = vec4<bool>(false);
    if id_counter_set_ok_vec4u(roomy) && id_counter_set_ok_vec4u(tight) {
        result.x = roomy.region.first == 12u && tight.region.first == 0u
            && tight.region.length == 12u;
        let single: IdCounterSetGrant_vec4u = id_counter_set_take_vec4u(roomy, per_unit, 1u);
        let batch = id_counter_set_take_batch_vec4u(roomy, per_unit, 1u, ctx);
        let roomy_units = reduce_sum_u32(single.units + batch.units, ctx);

        let partial = id_counter_set_take_up_to_vec4u(tight, per_unit, 1u);
        let partial_units = reduce_sum_u32(partial.units, ctx);
        let rest = id_counter_set_take_up_to_batch_vec4u(tight, per_unit, 1u, ctx);
        let rest_units = reduce_sum_u32(rest.units, ctx);
        workgroupBarrier();

        let n_lanes = WORKGROUP_SIZE;
        let first_units = min(n_lanes, 5u);
        let more_units = min(n_lanes, 5u - first_units);
        var roomy_next = true;
        var tight_next = true;
        for(var k = 0u; k < 4u; k++) {
            roomy_next = roomy_next
                && atomicLoad(&atomic_scratch[roomy.region.first + k])
                == 2u * n_lanes * per_unit[k];
            tight_next = tight_next
                && atomicLoad(&atomic_scratch[tight.region.first + k])
                == (first_units + more_units) * per_unit[k];
        }
        result.y = roomy_units == 2u * n_lanes && roomy_next;
        result.z = partial_units == first_units && rest_units == more_units && tight_next;
        workgroupBarrier();
        id_counter_set_destroy_vec4u(roomy, ctx);
        id_counter_set_destroy_vec4u(tight, ctx);
        let whole = atomic_scratch_acquire(24u, ctx);
        result.w = whole.first == 0u;
        if allocation_ok(whole) {
            atomic_scratch_release(whole, ctx);
        }
    }
    return result;
}

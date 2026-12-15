// Generated from src/shaders/device/compact.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::arena::allocation_ok;
import workgroup::scratch::{
    SCRATCH_SIZE,
    scratch,
    scratch_acquire,
    scratch_max_missing,
    scratch_release
};
import nibe_gpu::device::raw::scan::RawScanStep;
import nibe_gpu::device::compact::{CompactStep, compact_indices, compact_position};
import nibe_gpu::device::raw::compact::compact_indices as raw_compact;
import nibe_gpu::dispatch::linear_invocation_index;

@group(1) @binding(0)
var<storage, read_write> source: array<u32>;
@group(1) @binding(1)
var<storage, read> flags: array<u32>;
@group(1) @binding(2)
var<storage, read_write> ids: array<u32>;
@group(1) @binding(3)
var<storage, read_write> work: array<u32>;

fn size() -> u32 {
    return 4u * WORKGROUP_SIZE + 1u;
}

fn fill(lane: u32) {
    for(var i = lane; i < size(); i += WORKGROUP_SIZE) {
        source[2u + i] = select(0u, 7u, (i & 1u) == 0u);
    }
}

// Five blocks, three extra groups, one lane active in the last live block.
// Selection from separate bindings and partition in a shared arena.

fn select_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = CompactStep(RawScanStep(), size(), 2u, 0u, 0u, 5u, 1u, 2u, WORKGROUP_SIZE);

    compact_indices(p, &flags, &ids, &work, id, grid, ctx);
}

fn select_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = CompactStep(RawScanStep(5u, 4u, 9u, 1u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);

    compact_indices(p, &flags, &ids, &work, id, grid, ctx);
}

fn select_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = CompactStep(RawScanStep(), size(), 2u, 0u, 0u, 5u, 2u, 2u, WORKGROUP_SIZE);

    compact_indices(p, &flags, &ids, &work, id, grid, ctx);
}

@buffer(source, 8221u, 0xdeadbeefu)
@buffer(ids, 4098u, 0xdeadbeefu)
@buffer(work, 11u, 0xdeadbeefu)
@buffer_view(flags, source)
@expects(true)
@setup(fill)
@setup(select_1, 2, 2, 2)
@setup(select_0)
@setup(select_2, 2, 2, 2)
fn test_select_flags(lane: u32) -> bool {
    let n = 2u * WORKGROUP_SIZE + 1u;
    for(var i = lane; i < n; i += WORKGROUP_SIZE) {
        if ids[0u + i] != 2u * i {
            return false;
        }
    }
    for(var i = lane; i < n - 1u; i += WORKGROUP_SIZE) {
        if ids[0u + n + i] != 0xdeadbeefu {
            return false;
        }
    }
    let header = vec4u(work[0], work[1], work[2], work[3]);
    return all(header == vec4u(n, 2u, 2u, 1u)) && ids[0u + size()] == 0xdeadbeefu
        && work[10] == 0xdeadbeefu && source[2] == 7u && source[3] == 0u;
}

fn partition_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = CompactStep(RawScanStep(), size(), 2u, 4105u, 8210u, 5u, 1u, 2u, WORKGROUP_SIZE);

    raw_compact(p, &source, id, grid, ctx);
}

fn partition_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = CompactStep(RawScanStep(5u, 8214u, 8219u, 1u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);

    raw_compact(p, &source, id, grid, ctx);
}

fn partition_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = CompactStep(RawScanStep(), size(), 2u, 4105u, 8210u, 5u, 3u, 2u, WORKGROUP_SIZE);

    raw_compact(p, &source, id, grid, ctx);
}

@buffer(source, 8221u, 0xdeadbeefu)
@expects(true)
@setup(fill)
@setup(partition_1, 2, 2, 2)
@setup(partition_0)
@setup(partition_3, 2, 2, 2)
fn test_partition_flags(lane: u32) -> bool {
    let n = 2u * WORKGROUP_SIZE + 1u;
    for(var i = lane; i < n; i += WORKGROUP_SIZE) {
        if source[4105u + i] != 2u * i {
            return false;
        }
    }
    for(var i = lane; i < n - 1u; i += WORKGROUP_SIZE) {
        if source[4105u + n + i] != 2u * i + 1u {
            return false;
        }
    }
    let header = vec4u(source[8210], source[8211], source[8212], source[8213]);
    return all(header == vec4u(n, 2u, 2u, 1u)) && source[4105u + size()] == 0xdeadbeefu
        && source[8220] == 0xdeadbeefu && source[2] == 7u && source[3] == 0u;
}

// Partition a record stream by a predicate. Write a transformed payload
// directly. Effective length 2W + 1, with W selected odd indices.

fn payload_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = CompactStep(RawScanStep(), 2u * WORKGROUP_SIZE + 1u, 0u, 0u, 0u, 3u, 1u, 65535u, 1u);

    let i = linear_invocation_index(id, grid, ctx.index, WORKGROUP_SIZE);
    let pos = compact_position(p, (i & 1u) == 1u, &work, id, grid, ctx);
    if pos.write_item {
        ids[pos.destination] = 100u + pos.index;
    }
}

fn payload_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = CompactStep(RawScanStep(3u, 4u, 7u, 1u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);

    let i = linear_invocation_index(id, grid, ctx.index, WORKGROUP_SIZE);
    let pos = compact_position(p, (i & 1u) == 1u, &work, id, grid, ctx);
    if pos.write_item {
        ids[pos.destination] = 100u + pos.index;
    }
}

fn payload_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = CompactStep(RawScanStep(), 2u * WORKGROUP_SIZE + 1u, 0u, 0u, 0u, 3u, 3u, 65535u, 1u);

    let i = linear_invocation_index(id, grid, ctx.index, WORKGROUP_SIZE);
    let pos = compact_position(p, (i & 1u) == 1u, &work, id, grid, ctx);
    if pos.write_item {
        ids[pos.destination] = 100u + pos.index;
    }
}

@buffer(ids, 2050u, 0xffffffffu)
@buffer(work, 8u, 0xffffffffu)
@expects(true)
@setup(payload_1, 3, 1, 1)
@setup(payload_0)
@setup(payload_3, 3, 1, 1)
fn test_payload(lane: u32) -> bool {
    return ids[lane] == 101u + 2u * lane && ids[WORKGROUP_SIZE + lane] == 100u + 2u * lane
        && ids[2u * WORKGROUP_SIZE] == 100u + 2u * WORKGROUP_SIZE && work[0] == WORKGROUP_SIZE
        && work[1] == WORKGROUP_SIZE && work[2] == 1u && work[3] == 1u;
}

@buffer(work, 4u, 0xffffffffu)
@expects(true)
@pipeline_override(SCRATCH_SIZE, 1025u)
fn test_empty_none_all_and_reuse(ctx: WorkgroupContext) -> bool {
    let outer = scratch_acquire(1u, ctx);
    if !allocation_ok(outer) {
        return false;
    }
    if ctx.index == 0u {
        scratch[outer.first] = 73u;
    }
    workgroupBarrier();
    var ok = true;
    for(var k = 0u; k < 3u; k++) {
        let n = select(WORKGROUP_SIZE, 0u, k == 0u);
        let p = CompactStep(RawScanStep(), n, 0u, 0u, 0u, 1u, 2u, 65535u, WORKGROUP_SIZE);
        let pos = compact_position(p, k == 2u, &work, vec3u(), vec3u(1u), ctx);
        storageBarrier();
        let header = vec4u(work[0], work[1], work[2], work[3]);
        if k == 2u {
            ok = ok && pos.write_item && pos.destination == ctx.index
                && all(header == vec4u(WORKGROUP_SIZE, 1u, 1u, 1u));
        } else {
            ok = ok && !pos.write_item && all(header == vec4u());
        }
        storageBarrier();
    }
    let saved = scratch[outer.first];
    let released = scratch_release(outer, ctx);
    return ok && saved == 73u && released;
}

@buffer(work, 4u, 0xffffffffu)
@expects(true)
@pipeline_override(SCRATCH_SIZE, 1u)
fn test_compact_exhausted(ctx: WorkgroupContext) -> bool {
    let parent = scratch_acquire(1u, ctx);
    let p = CompactStep(RawScanStep(), 1u, 0u, 0u, 0u, 1u, 2u, 65535u, WORKGROUP_SIZE);
    _ = compact_position(p, ctx.index == 0u, &work, vec3u(), vec3u(1u), ctx);
    let missing = scratch_max_missing(ctx);
    let released = scratch_release(parent, ctx);
    storageBarrier();
    return released && missing == WORKGROUP_SIZE
        && all(vec4u(work[0], work[1], work[2], work[3]) == vec4u());
}

// The middle block is entirely rejected. Even the one-lane case has
// a selected item on either side of that gap.

fn gap_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = CompactStep(RawScanStep(), 2u * WORKGROUP_SIZE + 1u, 0u, 0u, 0u, 3u, 1u, 65535u, 1u);

    let i = linear_invocation_index(id, grid, ctx.index, WORKGROUP_SIZE);
    let pos = compact_position(
            p,
            i < WORKGROUP_SIZE || i == 2u * WORKGROUP_SIZE,
            &work,
            id,
            grid,
            ctx,
        );
    if pos.write_item {
        ids[pos.destination] = pos.index;
    }
}

fn gap_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = CompactStep(RawScanStep(3u, 4u, 7u, 1u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);

    let i = linear_invocation_index(id, grid, ctx.index, WORKGROUP_SIZE);
    let pos = compact_position(
            p,
            i < WORKGROUP_SIZE || i == 2u * WORKGROUP_SIZE,
            &work,
            id,
            grid,
            ctx,
        );
    if pos.write_item {
        ids[pos.destination] = pos.index;
    }
}

fn gap_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = CompactStep(RawScanStep(), 2u * WORKGROUP_SIZE + 1u, 0u, 0u, 0u, 3u, 2u, 65535u, 1u);

    let i = linear_invocation_index(id, grid, ctx.index, WORKGROUP_SIZE);
    let pos = compact_position(
            p,
            i < WORKGROUP_SIZE || i == 2u * WORKGROUP_SIZE,
            &work,
            id,
            grid,
            ctx,
        );
    if pos.write_item {
        ids[pos.destination] = pos.index;
    }
}

@buffer(ids, 2050u, 0xffffffffu)
@buffer(work, 8u, 0xffffffffu)
@expects(true)
@setup(gap_1, 3, 1, 1)
@setup(gap_0)
@setup(gap_2, 3, 1, 1)
fn test_empty_middle(lane: u32) -> bool {
    return work[0] == WORKGROUP_SIZE + 1u && ids[lane] == lane
        && ids[WORKGROUP_SIZE] == 2u * WORKGROUP_SIZE && ids[WORKGROUP_SIZE + 1u] == 0xffffffffu;
}

@buffer(source, 1024u, 0u)
@buffer(ids, 1024u, 0xffffffffu)
@buffer(work, 4u, 0xffffffffu)
@buffer_view(flags, source)
@expects(true)
fn test_all_rejected_partition(ctx: WorkgroupContext) -> bool {
    let p = CompactStep(RawScanStep(), WORKGROUP_SIZE, 0u, 0u, 0u, 1u, 3u, 65535u, 1u);
    compact_indices(p, &flags, &ids, &work, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    return ids[ctx.index] == ctx.index && all(vec4u(work[0], work[1], work[2], work[3]) == vec4u());
}

// Generated from src/shaders/device/scan_dispatch_vec2u.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::device::scan::{ScanStep, exclusive_scan_sum_vec2u, inclusive_scan_sum_vec2u};
import nibe_gpu::device::raw::scan::{
    RawScanStep,
    exclusive_scan_sum_vec2u as raw_exclusive_scan_sum_vec2u,
    inclusive_scan_sum_vec2u as raw_inclusive_scan_sum_vec2u
};

@group(1) @binding(0)
var<storage, read_write> data: array<vec2u>;
@group(1) @binding(1)
var<storage, read_write> workspace: array<vec2u>;

// Four full blocks and seven more elements. A 2 × 2 × 2 grid puts the last
// block on the second Z plane and leaves three groups with no work.
fn count() -> u32 {
    return 32u * WORKGROUP_SIZE + 7u;
}

// Inputs are -1, 0, -3, 0, -5, ... . The first k odd numbers sum to k².

// The second component sums 1 through length independently.

fn prefix(length: u32) -> vec2u {
    let k = (length + 1u) / 2u;

    return vec2u(0u - k * k, length * (length + 1u) / 2u);
}

fn same(a: vec2u, b: vec2u) -> bool {
    return all(a == b);
}

fn fill(lane: u32) {
    for(var i = lane; i < count(); i += WORKGROUP_SIZE) {
        let x = select(0u, 0xffffffffu - i, i % 2u == 0u);
        data[0u + i] = vec2u(x, i + 1u);
    }
}

fn exclusive_reduce(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ScanStep(count(), 0u, 1u, 0u);
    exclusive_scan_sum_vec2u(step, &data, &workspace, id, grid, ctx);
}

fn exclusive_root(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ScanStep(5u, 1u, 0u, 5u);
    exclusive_scan_sum_vec2u(step, &data, &workspace, id, grid, ctx);
}

fn exclusive_propagate(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ScanStep(count(), 0u, 1u, 2u);
    exclusive_scan_sum_vec2u(step, &data, &workspace, id, grid, ctx);
}

// Reserve space for 1024 lanes and a guard after each region.
@buffer(data, 65552u, 0xdeadbeefu)
@buffer(workspace, 14u, 0xdeadbeefu)
@dispatch(5, 1, 1)
@expects(true)
@setup(fill)
@setup(exclusive_reduce, 2, 2, 2)
@setup(exclusive_root)
@setup(exclusive_propagate, 2, 2, 2)
fn test_exclusive_dispatch(@builtin(global_invocation_id) id: vec3u) -> bool {
    for(var i = id.x; i < count(); i += 5u * WORKGROUP_SIZE) {
        if !same(data[0u + i], prefix(i)) {
            return false;
        }
    }
    return same(workspace[0u], prefix(count())) && same(data[0u + count()], vec2u(0xdeadbeefu))
        && same(workspace[6u], vec2u(0xdeadbeefu));
}

// Exercise the single-dispatch path up to and including a full block.
@buffer(data, 16386u, 0xdeadbeefu)
@buffer(workspace, 4u, 0xdeadbeefu)
@expects(true)
fn test_exclusive_boundaries(ctx: WorkgroupContext) -> bool {
    let w = WORKGROUP_SIZE;
    let lengths = array(0u, 1u, w - 1u, w, w + 1u, 8u * w - 1u, 8u * w);
    var ok = true;
    for(var j = 0u; j < 7u; j++) {
        let n = lengths[j];
        for(var i = ctx.index; i < n; i += w) {
            data[0u + i] = vec2u(3u, 5u);
        }
        if ctx.index == 0u {
            data[0u + n] = vec2u(0xdeadbeefu);
            workspace[0u] = vec2u(0xdeadbeefu);
        }
        storageBarrier();
        let step = ScanStep(n, 0u, 0u, 1u);
        exclusive_scan_sum_vec2u(step, &data, &workspace, vec3u(), vec3u(1u), ctx);
        storageBarrier();
        for(var i = ctx.index; i < n; i += w) {
            ok = ok && same(data[0u + i], vec2u(3u, 5u) * (i));
        }
        ok = ok && same(workspace[0u], vec2u(3u, 5u) * n) && same(data[0u + n], vec2u(0xdeadbeefu))
            && same(workspace[1u], vec2u(0xdeadbeefu));
        storageBarrier();
    }
    return ok;
}

fn inclusive_reduce(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ScanStep(count(), 0u, 1u, 0u);
    inclusive_scan_sum_vec2u(step, &data, &workspace, id, grid, ctx);
}

fn inclusive_root(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ScanStep(5u, 1u, 0u, 5u);
    inclusive_scan_sum_vec2u(step, &data, &workspace, id, grid, ctx);
}

fn inclusive_propagate(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = ScanStep(count(), 0u, 1u, 2u);
    inclusive_scan_sum_vec2u(step, &data, &workspace, id, grid, ctx);
}

// Reserve space for 1024 lanes and a guard after each region.
@buffer(data, 65552u, 0xdeadbeefu)
@buffer(workspace, 14u, 0xdeadbeefu)
@dispatch(5, 1, 1)
@expects(true)
@setup(fill)
@setup(inclusive_reduce, 2, 2, 2)
@setup(inclusive_root)
@setup(inclusive_propagate, 2, 2, 2)
fn test_inclusive_dispatch(@builtin(global_invocation_id) id: vec3u) -> bool {
    for(var i = id.x; i < count(); i += 5u * WORKGROUP_SIZE) {
        if !same(data[0u + i], prefix(i + 1u)) {
            return false;
        }
    }
    return same(workspace[0u], prefix(count())) && same(data[0u + count()], vec2u(0xdeadbeefu))
        && same(workspace[6u], vec2u(0xdeadbeefu));
}

// Exercise the single-dispatch path up to and including a full block.
@buffer(data, 16386u, 0xdeadbeefu)
@buffer(workspace, 4u, 0xdeadbeefu)
@expects(true)
fn test_inclusive_boundaries(ctx: WorkgroupContext) -> bool {
    let w = WORKGROUP_SIZE;
    let lengths = array(0u, 1u, w - 1u, w, w + 1u, 8u * w - 1u, 8u * w);
    var ok = true;
    for(var j = 0u; j < 7u; j++) {
        let n = lengths[j];
        for(var i = ctx.index; i < n; i += w) {
            data[0u + i] = vec2u(3u, 5u);
        }
        if ctx.index == 0u {
            data[0u + n] = vec2u(0xdeadbeefu);
            workspace[0u] = vec2u(0xdeadbeefu);
        }
        storageBarrier();
        let step = ScanStep(n, 0u, 0u, 1u);
        inclusive_scan_sum_vec2u(step, &data, &workspace, vec3u(), vec3u(1u), ctx);
        storageBarrier();
        for(var i = ctx.index; i < n; i += w) {
            ok = ok && same(data[0u + i], vec2u(3u, 5u) * (i + 1u));
        }
        ok = ok && same(workspace[0u], vec2u(3u, 5u) * n) && same(data[0u + n], vec2u(0xdeadbeefu))
            && same(workspace[1u], vec2u(0xdeadbeefu));
        storageBarrier();
    }
    return ok;
}

fn raw_fill(lane: u32) {
    for(var i = lane; i < count(); i += WORKGROUP_SIZE) {
        let x = select(0u, 0xffffffffu - i, i % 2u == 0u);
        data[10u + i] = vec2u(x, i + 1u);
    }
}

fn raw_exclusive_reduce(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = RawScanStep(count(), 10u, 4u, 0u);
    raw_exclusive_scan_sum_vec2u(step, &data, id, grid, ctx);
}

fn raw_exclusive_root(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = RawScanStep(5u, 4u, 3u, 5u);
    raw_exclusive_scan_sum_vec2u(step, &data, id, grid, ctx);
}

fn raw_exclusive_propagate(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = RawScanStep(count(), 10u, 4u, 2u);
    raw_exclusive_scan_sum_vec2u(step, &data, id, grid, ctx);
}

// Reserve space for 1024 lanes and a guard after each region.
@buffer(data, 65572u, 0xdeadbeefu)
@dispatch(5, 1, 1)
@expects(true)
@setup(raw_fill)
@setup(raw_exclusive_reduce, 2, 2, 2)
@setup(raw_exclusive_root)
@setup(raw_exclusive_propagate, 2, 2, 2)
fn test_raw_exclusive_dispatch(@builtin(global_invocation_id) id: vec3u) -> bool {
    for(var i = id.x; i < count(); i += 5u * WORKGROUP_SIZE) {
        if !same(data[10u + i], prefix(i)) {
            return false;
        }
    }
    return same(data[3u], prefix(count())) && same(data[10u + count()], vec2u(0xdeadbeefu))
        && same(data[2u], vec2u(0xdeadbeefu)) && same(data[9u], vec2u(0xdeadbeefu));
}

// Exercise the single-dispatch path up to and including a full block.
@buffer(data, 16406u, 0xdeadbeefu)
@expects(true)
fn test_raw_exclusive_boundaries(ctx: WorkgroupContext) -> bool {
    let w = WORKGROUP_SIZE;
    let lengths = array(0u, 1u, w - 1u, w, w + 1u, 8u * w - 1u, 8u * w);
    var ok = true;
    for(var j = 0u; j < 7u; j++) {
        let n = lengths[j];
        for(var i = ctx.index; i < n; i += w) {
            data[10u + i] = vec2u(3u, 5u);
        }
        if ctx.index == 0u {
            data[10u + n] = vec2u(0xdeadbeefu);
            data[3u] = vec2u(0xdeadbeefu);
        }
        storageBarrier();
        let step = RawScanStep(n, 10u, 3u, 1u);
        raw_exclusive_scan_sum_vec2u(step, &data, vec3u(), vec3u(1u), ctx);
        storageBarrier();
        for(var i = ctx.index; i < n; i += w) {
            ok = ok && same(data[10u + i], vec2u(3u, 5u) * (i));
        }
        ok = ok && same(data[3u], vec2u(3u, 5u) * n) && same(data[10u + n], vec2u(0xdeadbeefu))
            && same(data[4u], vec2u(0xdeadbeefu));
        storageBarrier();
    }
    return ok;
}

fn raw_inclusive_reduce(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = RawScanStep(count(), 10u, 4u, 0u);
    raw_inclusive_scan_sum_vec2u(step, &data, id, grid, ctx);
}

fn raw_inclusive_root(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = RawScanStep(5u, 4u, 3u, 5u);
    raw_inclusive_scan_sum_vec2u(step, &data, id, grid, ctx);
}

fn raw_inclusive_propagate(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = RawScanStep(count(), 10u, 4u, 2u);
    raw_inclusive_scan_sum_vec2u(step, &data, id, grid, ctx);
}

// Reserve space for 1024 lanes and a guard after each region.
@buffer(data, 65572u, 0xdeadbeefu)
@dispatch(5, 1, 1)
@expects(true)
@setup(raw_fill)
@setup(raw_inclusive_reduce, 2, 2, 2)
@setup(raw_inclusive_root)
@setup(raw_inclusive_propagate, 2, 2, 2)
fn test_raw_inclusive_dispatch(@builtin(global_invocation_id) id: vec3u) -> bool {
    for(var i = id.x; i < count(); i += 5u * WORKGROUP_SIZE) {
        if !same(data[10u + i], prefix(i + 1u)) {
            return false;
        }
    }
    return same(data[3u], prefix(count())) && same(data[10u + count()], vec2u(0xdeadbeefu))
        && same(data[2u], vec2u(0xdeadbeefu)) && same(data[9u], vec2u(0xdeadbeefu));
}

// Exercise the single-dispatch path up to and including a full block.
@buffer(data, 16406u, 0xdeadbeefu)
@expects(true)
fn test_raw_inclusive_boundaries(ctx: WorkgroupContext) -> bool {
    let w = WORKGROUP_SIZE;
    let lengths = array(0u, 1u, w - 1u, w, w + 1u, 8u * w - 1u, 8u * w);
    var ok = true;
    for(var j = 0u; j < 7u; j++) {
        let n = lengths[j];
        for(var i = ctx.index; i < n; i += w) {
            data[10u + i] = vec2u(3u, 5u);
        }
        if ctx.index == 0u {
            data[10u + n] = vec2u(0xdeadbeefu);
            data[3u] = vec2u(0xdeadbeefu);
        }
        storageBarrier();
        let step = RawScanStep(n, 10u, 3u, 1u);
        raw_inclusive_scan_sum_vec2u(step, &data, vec3u(), vec3u(1u), ctx);
        storageBarrier();
        for(var i = ctx.index; i < n; i += w) {
            ok = ok && same(data[10u + i], vec2u(3u, 5u) * (i + 1u));
        }
        ok = ok && same(data[3u], vec2u(3u, 5u) * n) && same(data[10u + n], vec2u(0xdeadbeefu))
            && same(data[4u], vec2u(0xdeadbeefu));
        storageBarrier();
    }
    return ok;
}

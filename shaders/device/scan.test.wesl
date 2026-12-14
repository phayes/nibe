// Generated from src/shaders/device/scan.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_max_missing, scratch_release};
import nibe_gpu::device::scan::{ScanStep, exclusive_scan_sum_u32};
import nibe_gpu::device::raw::scan::{RawScanStep, inclusive_scan_sum_u32};

@group(1) @binding(0)
var<storage, read_write> values: array<u32>;
@group(1) @binding(1)
var<storage, read_write> totals: array<u32>;

@buffer(values, 1024u, 3u)
@buffer(totals, 1u, 0xffffffffu)
@expects(true)
fn test_device_scan_nested(ctx: WorkgroupContext) -> bool {
    let region = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[region.first + ctx.index] = ctx.index + 7u;
    let params = ScanStep(WORKGROUP_SIZE, 0u, 0u, 1u);
    exclusive_scan_sum_u32(params, &values, &totals, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let ok = values[ctx.index] == 3u * ctx.index && totals[0] == 3u * WORKGROUP_SIZE;
    storageBarrier();
    exclusive_scan_sum_u32(params, &values, &totals, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let neighbor = (ctx.index + 1u) % WORKGROUP_SIZE;
    let intact = scratch[region.first + neighbor] == neighbor + 7u;
    let released = scratch_release(region, ctx);
    return ok && intact && released
        && totals[0] == 3u * WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
}

@buffer(values, 1028u, 0xffffffffu)
@expects(true)
fn test_device_scan_raw(ctx: WorkgroupContext) -> bool {
    let params = RawScanStep(WORKGROUP_SIZE, 2u, 1026u, 1u);
    inclusive_scan_sum_u32(params, &values, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    return values[2u + ctx.index] == 0xffffffffu - ctx.index && values[1026u] == 0u - WORKGROUP_SIZE
        && values[1u] == 0xffffffffu && values[1027u] == 0xffffffffu;
}

@buffer(values, 1024u, 1u)
@buffer(totals, 1u, 0u)
@expects(true)
fn test_device_scan_exhaustion(ctx: WorkgroupContext) -> bool {
    let region = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    exclusive_scan_sum_u32(
        ScanStep(WORKGROUP_SIZE, 0u, 0u, 1u),
        &values,
        &totals,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    let missing = scratch_max_missing(ctx);
    let released = scratch_release(region, ctx);
    return released && missing == WORKGROUP_SIZE;
}

// Simulate a padded group containing global lane 2^29. Multiplying
// that lane by eight wraps to zero and could overwrite the first tile.
@buffer(values, 8u, 3u)
@buffer(totals, 1u, 0xffffffffu)
@expects(true)
fn test_device_scan_padded_group(ctx: WorkgroupContext) -> bool {
    let block = 0x20000000u / WORKGROUP_SIZE;
    let group = vec3u(block % 32768u, block / 32768u, 0u);
    let grid = vec3u(32768u, group.y + 1u, 1u);
    exclusive_scan_sum_u32(ScanStep(8u, 0u, 0u, 1u), &values, &totals, group, grid, ctx);
    storageBarrier();
    return values[0] == 3u && totals[0] == 0xffffffffu;
}

// With one lane, 65 inputs reduce to nine block sums, then two. Even
// for an inclusive scan, both upper levels must produce exclusive offsets.

fn reduce_blocks(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    inclusive_scan_sum_u32(RawScanStep(65u, 0u, 66u, 0u), &values, id, grid, ctx);
}

fn reduce_sums(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    inclusive_scan_sum_u32(RawScanStep(9u, 66u, 75u, 4u), &values, id, grid, ctx);
}

fn scan_root(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    inclusive_scan_sum_u32(RawScanStep(2u, 75u, 65u, 5u), &values, id, grid, ctx);
}

fn scan_sums(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    inclusive_scan_sum_u32(RawScanStep(9u, 66u, 75u, 6u), &values, id, grid, ctx);
}

fn scan_blocks(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    inclusive_scan_sum_u32(RawScanStep(65u, 0u, 66u, 2u), &values, id, grid, ctx);
}

@buffer(values, 78u, 3u)
@expects(true)
@setup(reduce_blocks, 3, 3, 1)
@setup(reduce_sums, 2, 1, 1)
@setup(scan_root)
@setup(scan_sums, 2, 1, 1)
@setup(scan_blocks, 3, 3, 1)
fn test_device_scan_three_levels() -> bool {
    for(var i = 0u; i < 65u; i++) {
        if values[i] != 3u * (i + 1u) {
            return false;
        }
    }
    return values[65u] == 195u && values[77u] == 3u;
}

// Copy four words per vertex. Each cell has four slots in the input.
// The empty second cell contributes no vertices to the packed output.
@group(1) @binding(2)
var<storage, read> vertices: array<vec4u>;
@group(1) @binding(3)
var<storage, read_write> packed: array<vec4u>;
@group(1) @binding(4)
var<storage, read> expected: array<vec4u>;

fn scan_cells(ctx: WorkgroupContext) {
    exclusive_scan_sum_u32(ScanStep(4u, 0u, 0u, 1u), &values, &totals, vec3u(), vec3u(1u), ctx);
}

fn pack_cells(@builtin(global_invocation_id) id: vec3u) {
    let cell = id.x;
    let start = values[cell];
    var end = totals[0];
    if cell + 1u < arrayLength(&values) {
        end = values[cell + 1u];
    }
    for(var i = start; i < end; i++) {
        packed[i] = vertices[4u * cell + (i - start)];
    }
}

@buffer(values, array(3u, 0u, 2u, 4u))
@buffer(totals, 1u, 0u)
@buffer(vertices, fixture(mesh.vertices))
@buffer(packed, 40u, 0xffffffffu)
@buffer(expected, fixture(mesh.packed))
@expects(true)
@setup(scan_cells)
@setup(pack_cells, 4, 1, 1)
fn test_device_scan_pack() -> bool {
    for(var i = 0u; i < 9u; i++) {
        if any(packed[i] != expected[i]) {
            return false;
        }
    }
    return totals[0] == 9u && all(packed[9] == vec4u(0xffffffffu));
}

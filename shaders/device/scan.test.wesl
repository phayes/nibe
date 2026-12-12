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

// A full block and seven more values. Scan the two block totals together
// in one lane, then check every prefix against the sum of 1 through i.
@buffer(values, 8200u, 0xffffffffu)
@buffer(totals, 3u, 0xffffffffu)
@expects(true)
fn test_device_scan_eight_per_lane(ctx: WorkgroupContext) -> bool {
    let count = 8u * WORKGROUP_SIZE + 7u;
    let grid = vec3u(2u, 1u, 1u);
    for(var i = ctx.index; i < count; i += WORKGROUP_SIZE) {
        values[i] = i + 1u;
    }
    storageBarrier();
    for(var block = 0u; block < 2u; block++) {
        exclusive_scan_sum_u32(
            ScanStep(count, 0u, 1u, 0u),
            &values,
            &totals,
            vec3u(block, 0u, 0u),
            grid,
            ctx,
        );
    }
    storageBarrier();
    exclusive_scan_sum_u32(ScanStep(2u, 1u, 0u, 5u), &values, &totals, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    for(var block = 0u; block < 2u; block++) {
        exclusive_scan_sum_u32(
            ScanStep(count, 0u, 1u, 2u),
            &values,
            &totals,
            vec3u(block, 0u, 0u),
            grid,
            ctx,
        );
    }
    storageBarrier();
    for(var i = ctx.index; i < count; i += WORKGROUP_SIZE) {
        if values[i] != i * (i + 1u) / 2u {
            return false;
        }
    }
    return totals[0] == count * (count + 1u) / 2u && values[count] == 0xffffffffu;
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

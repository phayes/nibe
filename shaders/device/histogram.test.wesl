// Generated from src/shaders/device/histogram.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    ATOMIC_SCRATCH_SIZE,
    atomic_scratch,
    atomic_scratch_acquire,
    atomic_scratch_release
};
import nibe_gpu::device::histogram::{HistogramStep, histogram_u32};
import nibe_gpu::device::raw::scan::RawScanStep;
@group(1) @binding(0)
var<storage, read> ids: array<u32>;
@group(1) @binding(1)
var<storage, read_write> counts: array<atomic<u32>>;
@group(1) @binding(3)
var<storage, read> result: array<u32>;
@group(1) @binding(2)
var<storage, read_write> offsets: array<u32>;

fn shared_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(4u, 0u, 4u, 1u), 12u, 4u, 1u, 1u);
    histogram_u32(s, 11u, &ids, &counts, &offsets, id, grid, ctx);
}

fn shared_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(4u, 0u, 4u, 1u), 12u, 4u, 2u, 1u);
    histogram_u32(s, 11u, &ids, &counts, &offsets, id, grid, ctx);
}

fn shared_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(4u, 0u, 4u, 1u), 12u, 4u, 3u, 1u);
    histogram_u32(s, 11u, &ids, &counts, &offsets, id, grid, ctx);
}

fn shared_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(4u, 0u, 4u, 1u), 12u, 4u, 0u, 1u);
    histogram_u32(s, 11u, &ids, &counts, &offsets, id, grid, ctx);
}

@buffer(ids, array(0u, 2u, 2u, 2u, 4u, 0xffffffffu, 3u, 0u, 0u, 2u, 3u, 0u))
@buffer(counts, 5u, 88u)
@buffer(offsets, 6u, 99u)
@buffer_view(result, counts)
@expects(true)
@setup(shared_1, 2, 2, 1)
@setup(shared_2, 2, 1, 1)
@setup(shared_3, 2, 2, 1)
@setup(shared_0)
fn test_shared_bins(lane: u32) -> bool {
    return offsets[0] == 0u && offsets[1] == 3u && offsets[2] == 3u && offsets[3] == 7u
        && offsets[4] == 9u && result[0] == 3u && result[1] == 0u && result[2] == 4u
        && result[3] == 2u && offsets[5] == 99u && result[4] == 88u;
}

fn direct_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(4u, 0u, 4u, 1u), 12u, 4u, 1u, 0u);
    histogram_u32(s, 11u, &ids, &counts, &offsets, id, grid, ctx);
}

fn direct_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(4u, 0u, 4u, 1u), 12u, 4u, 2u, 0u);
    histogram_u32(s, 11u, &ids, &counts, &offsets, id, grid, ctx);
}

fn direct_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(4u, 0u, 4u, 1u), 12u, 4u, 3u, 0u);
    histogram_u32(s, 11u, &ids, &counts, &offsets, id, grid, ctx);
}

fn direct_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(4u, 0u, 4u, 1u), 12u, 4u, 0u, 0u);
    histogram_u32(s, 11u, &ids, &counts, &offsets, id, grid, ctx);
}

@buffer(ids, array(0u, 2u, 2u, 2u, 4u, 0xffffffffu, 3u, 0u, 0u, 2u, 3u, 0u))
@buffer(counts, 5u, 88u)
@buffer(offsets, 6u, 99u)
@buffer_view(result, counts)
@expects(true)
@setup(direct_1, 2, 2, 1)
@setup(direct_2, 2, 1, 1)
@setup(direct_3, 2, 2, 1)
@setup(direct_0)
fn test_direct_bins(lane: u32) -> bool {
    return offsets[0] == 0u && offsets[1] == 3u && offsets[2] == 3u && offsets[3] == 7u
        && offsets[4] == 9u && result[0] == 3u && result[1] == 0u && result[2] == 4u
        && result[3] == 2u && offsets[5] == 99u && result[4] == 88u;
}

fn empty_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(4u, 0u, 4u, 1u), 12u, 4u, 1u, 0u);
    histogram_u32(s, 0u, &ids, &counts, &offsets, id, grid, ctx);
}

fn empty_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(4u, 0u, 4u, 1u), 12u, 4u, 2u, 0u);
    histogram_u32(s, 0u, &ids, &counts, &offsets, id, grid, ctx);
}

fn empty_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(4u, 0u, 4u, 1u), 12u, 4u, 3u, 0u);
    histogram_u32(s, 0u, &ids, &counts, &offsets, id, grid, ctx);
}

fn empty_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(4u, 0u, 4u, 1u), 12u, 4u, 0u, 0u);
    histogram_u32(s, 0u, &ids, &counts, &offsets, id, grid, ctx);
}

@buffer(ids, array(0u, 2u, 2u, 2u, 4u, 0xffffffffu, 3u, 0u, 0u, 2u, 3u, 0u))
@buffer(counts, 5u, 88u)
@buffer(offsets, 6u, 99u)
@buffer_view(result, counts)
@expects(true)
@setup(empty_1, 2, 2, 1)
@setup(empty_2, 2, 1, 1)
@setup(empty_3, 2, 2, 1)
@setup(empty_0)
fn test_empty_bins(lane: u32) -> bool {
    return offsets[0] == 0u && offsets[1] == 0u && offsets[2] == 0u && offsets[3] == 0u
        && offsets[4] == 0u && result[0] == 0u && result[1] == 0u && result[2] == 0u
        && result[3] == 0u && offsets[5] == 99u && result[4] == 88u;
}

fn zero_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(0u, 0u, 0u, 1u), 12u, 0u, 1u, 0u);
    histogram_u32(s, 11u, &ids, &counts, &offsets, id, grid, ctx);
}

fn zero_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(0u, 0u, 0u, 1u), 12u, 0u, 2u, 0u);
    histogram_u32(s, 11u, &ids, &counts, &offsets, id, grid, ctx);
}

fn zero_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(0u, 0u, 0u, 1u), 12u, 0u, 3u, 0u);
    histogram_u32(s, 11u, &ids, &counts, &offsets, id, grid, ctx);
}

fn zero_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = HistogramStep(RawScanStep(0u, 0u, 0u, 1u), 12u, 0u, 0u, 0u);
    histogram_u32(s, 11u, &ids, &counts, &offsets, id, grid, ctx);
}

@buffer(ids, array(0u, 2u, 2u, 2u, 4u, 0xffffffffu, 3u, 0u, 0u, 2u, 3u, 0u))
@buffer(counts, 5u, 88u)
@buffer(offsets, 6u, 99u)
@buffer_view(result, counts)
@expects(true)
@setup(zero_1, 2, 2, 1)
@setup(zero_2, 2, 1, 1)
@setup(zero_3, 2, 2, 1)
@setup(zero_0)
fn test_zero_bins(lane: u32) -> bool {
    return offsets[0] == 0u && offsets[1] == 99u && result[0] == 88u;
}

fn hot_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = HistogramStep(RawScanStep(), 16u * WORKGROUP_SIZE + 1u, 3u, 2u, 1u);
    histogram_u32(step, 0xffffffffu, &ids, &counts, &offsets, id, grid, ctx);
}

@buffer(ids, 16385u, 1u)
@buffer(counts, 3u, 0u)
@buffer(offsets, 4u, 88u)
@buffer_view(result, counts)
@expects(true)
@setup(hot_0, 4, 1, 1)
fn test_hot_0(lane: u32) -> bool {
    return result[0] == 0u && result[1] == 16u * WORKGROUP_SIZE + 1u && result[2] == 0u
        && offsets[0] == 88u;
}

fn hot_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let parent = atomic_scratch_acquire(ATOMIC_SCRATCH_SIZE, ctx);
    if ctx.index == 0u {
        atomicStore(&atomic_scratch[parent.first], 77u);
    }
    workgroupBarrier();

    let step = HistogramStep(RawScanStep(), 16u * WORKGROUP_SIZE + 1u, 3u, 2u, 1u);
    histogram_u32(step, 0xffffffffu, &ids, &counts, &offsets, id, grid, ctx);

    workgroupBarrier();
    if ctx.index == 0u && id.x == 0u {
        offsets[0] = atomicLoad(&atomic_scratch[parent.first]);
    }
    _ = atomic_scratch_release(parent, ctx);
}

@buffer(ids, 16385u, 1u)
@buffer(counts, 3u, 0u)
@buffer(offsets, 4u, 88u)
@buffer_view(result, counts)
@expects(true)
@setup(hot_1, 4, 1, 1)
fn test_hot_1(lane: u32) -> bool {
    return result[0] == 0u && result[1] == 16u * WORKGROUP_SIZE + 1u && result[2] == 0u
        && offsets[0] == 77u;
}

// One bin more than a raw scan block. The last bin gets its prefix
// from the previous block even at the largest tested workgroup size.

fn multilevel_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 8u * WORKGROUP_SIZE + 1u;

    let s = HistogramStep(RawScanStep(), 4u, n, 1u, 0u);

    histogram_u32(s, 4u, &ids, &counts, &offsets, id, grid, ctx);
}

fn multilevel_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 8u * WORKGROUP_SIZE + 1u;

    let s = HistogramStep(RawScanStep(), 4u, n, 2u, 0u);

    histogram_u32(s, 4u, &ids, &counts, &offsets, id, grid, ctx);
}

fn multilevel_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 8u * WORKGROUP_SIZE + 1u;

    let s = HistogramStep(RawScanStep(), 4u, n, 3u, 0u);

    histogram_u32(s, 4u, &ids, &counts, &offsets, id, grid, ctx);
}

fn multilevel_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 8u * WORKGROUP_SIZE + 1u;

    let raw = RawScanStep(n, 0u, n + 1u, 0u);

    let s = HistogramStep(raw, 0u, 0u, 0u, 0u);

    histogram_u32(s, 4u, &ids, &counts, &offsets, id, grid, ctx);
}

fn multilevel_5(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 8u * WORKGROUP_SIZE + 1u;

    let raw = RawScanStep(2u, n + 1u, n, 5u);

    let s = HistogramStep(raw, 0u, 0u, 0u, 0u);

    histogram_u32(s, 4u, &ids, &counts, &offsets, id, grid, ctx);
}

fn multilevel_6(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 8u * WORKGROUP_SIZE + 1u;

    let raw = RawScanStep(n, 0u, n + 1u, 2u);

    let s = HistogramStep(raw, 0u, 0u, 0u, 0u);

    histogram_u32(s, 4u, &ids, &counts, &offsets, id, grid, ctx);
}

@buffer(ids, array(0u, 2u, 7u, 7u))
@buffer(counts, 8193u, 88u)
@buffer(offsets, 8196u, 99u)
@expects(true)
@setup(multilevel_1, 9, 1, 1)
@setup(multilevel_2)
@setup(multilevel_3, 9, 1, 1)
@setup(multilevel_4, 2, 1, 1)
@setup(multilevel_5)
@setup(multilevel_6, 2, 1, 1)
fn test_multilevel(lane: u32) -> bool {
    return offsets[0] == 0u && offsets[2] == 1u && offsets[7] == 2u
        && offsets[8u * WORKGROUP_SIZE] == 4u && offsets[8u * WORKGROUP_SIZE + 1u] == 4u;
}

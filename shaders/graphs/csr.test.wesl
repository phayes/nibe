// Generated from src/shaders/graphs/csr.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::device::raw::scan::RawScanStep;
import nibe_gpu::device::sort::{SortStep, radix_sort_indices};
import nibe_gpu::device::runs::RunLengthStep;
import nibe_gpu::device::by_key::{ReduceByKeyStep, reduce_by_key_indexed_u32};
import nibe_gpu::graphs::csr::{CsrLayout, assemble_csr};

@group(1) @binding(0)
var<storage, read> keys: array<u32>;
@group(1) @binding(1)
var<storage, read> weights: array<u32>;
@group(1) @binding(2)
var<storage, read_write> indices: array<u32>;
@group(1) @binding(3)
var<storage, read> order: array<u32>;
@group(1) @binding(4)
var<storage, read_write> workspace: array<u32>;
@group(1) @binding(5)
var<storage, read_write> data: array<u32>;
@group(1) @binding(6)
var<storage, read> reduced: array<u32>;
@group(1) @binding(7)
var<storage, read_write> csr: array<u32>;

// Capacity eight. Word eight of the index binding holds the live count.
// Sort columns into workspace, then rows into indices.

fn column_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = SortStep(RawScanStep(), 8u, 0u, 0u, 8u, 0u, 3u, 25u, 8u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn column_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = SortStep(RawScanStep(), 8u, 0u, 0u, 8u, 0u, 3u, 26u, 8u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn row_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = SortStep(RawScanStep(), 8u, 0u, 0u, 0u, 0u, 3u, 21u, 8u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn row_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let step = SortStep(RawScanStep(), 8u, 0u, 0u, 0u, 0u, 3u, 22u, 8u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

// Keep both scan levels even when the workgroup could scan in fewer steps.
// At one lane there are 128 histogram words, 16 block sums and two root inputs.

fn scan_blocks(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 16u * ((7u + WORKGROUP_SIZE) / WORKGROUP_SIZE);
    let tile = 8u * WORKGROUP_SIZE;
    let m = (n + tile - 1u) / tile;
    let scan = RawScanStep(n, 8u, 137u, 0u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn scan_totals(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 16u * ((7u + WORKGROUP_SIZE) / WORKGROUP_SIZE);
    let tile = 8u * WORKGROUP_SIZE;
    let m = (n + tile - 1u) / tile;
    let scan = RawScanStep(m, 137u, 153u, 4u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn scan_root(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 16u * ((7u + WORKGROUP_SIZE) / WORKGROUP_SIZE);
    let tile = 8u * WORKGROUP_SIZE;
    let m = (n + tile - 1u) / tile;
    let scan = RawScanStep((m + tile - 1u) / tile, 153u, 136u, 5u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn scan_prefixes(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 16u * ((7u + WORKGROUP_SIZE) / WORKGROUP_SIZE);
    let tile = 8u * WORKGROUP_SIZE;
    let m = (n + tile - 1u) / tile;
    let scan = RawScanStep(m, 137u, 153u, 6u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn scan_scatter(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = 16u * ((7u + WORKGROUP_SIZE) / WORKGROUP_SIZE);
    let tile = 8u * WORKGROUP_SIZE;
    let m = (n + tile - 1u) / tile;
    let scan = RawScanStep(n, 8u, 137u, 2u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn sum_step() -> ReduceByKeyStep {
    let runs = RunLengthStep(RawScanStep(), 8u, 2u, 1u, 0u, 10u, 19u, 0u, 0u);
    return ReduceByKeyStep(runs, 35u, 0u, (7u + WORKGROUP_SIZE) / WORKGROUP_SIZE, 1u);
}

fn reduce_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    var step = sum_step();

    step.aggregate = 0u;
    step.runs.phase = 1u;
    step.runs.scan = RawScanStep(8u, 1u, 9u, 1u);

    reduce_by_key_indexed_u32(step, order[8], &keys, &order, &weights, &data, id, grid, ctx);
}

fn reduce_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    var step = sum_step();

    step.aggregate = 0u;
    step.runs.phase = 0u;
    step.runs.scan = RawScanStep(8u, 1u, 9u, 1u);

    reduce_by_key_indexed_u32(step, order[8], &keys, &order, &weights, &data, id, grid, ctx);
}

fn reduce_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    var step = sum_step();

    step.aggregate = 0u;
    step.runs.phase = 2u;
    step.runs.scan = RawScanStep(8u, 1u, 9u, 1u);

    reduce_by_key_indexed_u32(step, order[8], &keys, &order, &weights, &data, id, grid, ctx);
}

fn reduce_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    var step = sum_step();

    reduce_by_key_indexed_u32(step, order[8], &keys, &order, &weights, &data, id, grid, ctx);
}

fn finish_duplicates(@builtin(global_invocation_id) id: vec3u) {
    assemble_csr(sum_step(), &reduced, CsrLayout(8u, 1u, 11u, 20u), &csr, id.x);
}

// (4,1) sums to 2^32. The zero-weight entry must survive.

@buffer(keys, array(4u, 1u, 6u, 4u, 1u, 4u, 1u, 4u, 6u, 4u, 4u, 1u, 1u, 6u, 4u, 1u))
@buffer(weights, array(61u, 20u, 5u, 0xffffffffu, 13u, 39u, 7u, 1u))
@buffer(indices, 9u, 8u)
@buffer(workspace, 155u, 99u)
@buffer(data, 51u, 99u)
@buffer(csr, 29u, 99u)
@buffer_view(order, indices)
@buffer_view(reduced, data)
@expects(
    array(
        4u,
        1u,
        6u,
        3u,
        7u,
        0u,
        5u,
        2u,
        99u,
        0u,
        0u,
        2u,
        2u,
        2u,
        4u,
        4u,
        5u,
        5u,
        99u,
        1u,
        4u,
        1u,
        6u,
        4u,
        99u,
        99u,
        99u,
        99u,
        13u,
        27u,
        0u,
        100u,
        5u,
        99u,
        99u,
        99u,
        99u,
    ),
)
@setup(column_1, 8, 1, 1)
@setup(scan_blocks, 16, 1, 1)
@setup(scan_totals, 2, 1, 1)
@setup(scan_root)
@setup(scan_prefixes, 2, 1, 1)
@setup(scan_scatter, 16, 1, 1)
@setup(column_2, 8, 1, 1)
@setup(row_1, 8, 1, 1)
@setup(scan_blocks, 16, 1, 1)
@setup(scan_totals, 2, 1, 1)
@setup(scan_root)
@setup(scan_prefixes, 2, 1, 1)
@setup(scan_scatter, 16, 1, 1)
@setup(row_2, 8, 1, 1)
@setup(reduce_1, 8, 1, 1)
@setup(reduce_0)
@setup(reduce_2, 8, 1, 1)
@setup(reduce_3, 8, 1, 1)
@setup(finish_duplicates, 10, 1, 1)
fn test_duplicates(lane: u32) -> array<u32, 37> {
    var actual: array<u32, 37>;

    for(var i = 0u; i < 8u; i++) {
        actual[i] = order[i];
    }

    for(var i = 0u; i < 29u; i++) {
        actual[8u + i] = csr[i];
    }
    return actual;
}

fn finish_dense(@builtin(global_invocation_id) id: vec3u) {
    assemble_csr(sum_step(), &reduced, CsrLayout(3u, 1u, 11u, 20u), &csr, id.x);
}

@buffer(keys, array(2u, 0u, 1u, 2u, 2u, 1u, 0u, 0u, 2u, 1u, 2u, 1u, 0u, 0u, 0u, 2u))
@buffer(weights, array(61u, 20u, 5u, 0xffffffffu, 13u, 39u, 7u, 1u))
@buffer(indices, 9u, 8u)
@buffer(workspace, 155u, 99u)
@buffer(data, 51u, 99u)
@buffer(csr, 29u, 99u)
@buffer_view(order, indices)
@buffer_view(reduced, data)
@expects(
    array(
        6u,
        1u,
        7u,
        5u,
        2u,
        4u,
        3u,
        0u,
        99u,
        0u,
        3u,
        5u,
        8u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        0u,
        1u,
        2u,
        0u,
        2u,
        0u,
        1u,
        2u,
        99u,
        7u,
        20u,
        1u,
        39u,
        5u,
        13u,
        4294967295u,
        61u,
        99u,
    ),
)
@setup(column_1, 8, 1, 1)
@setup(scan_blocks, 16, 1, 1)
@setup(scan_totals, 2, 1, 1)
@setup(scan_root)
@setup(scan_prefixes, 2, 1, 1)
@setup(scan_scatter, 16, 1, 1)
@setup(column_2, 8, 1, 1)
@setup(row_1, 8, 1, 1)
@setup(scan_blocks, 16, 1, 1)
@setup(scan_totals, 2, 1, 1)
@setup(scan_root)
@setup(scan_prefixes, 2, 1, 1)
@setup(scan_scatter, 16, 1, 1)
@setup(row_2, 8, 1, 1)
@setup(reduce_1, 8, 1, 1)
@setup(reduce_0)
@setup(reduce_2, 8, 1, 1)
@setup(reduce_3, 8, 1, 1)
@setup(finish_dense, 10, 1, 1)
fn test_dense(lane: u32) -> array<u32, 37> {
    var actual: array<u32, 37>;

    for(var i = 0u; i < 8u; i++) {
        actual[i] = order[i];
    }

    for(var i = 0u; i < 29u; i++) {
        actual[8u + i] = csr[i];
    }
    return actual;
}

fn finish_partial(@builtin(global_invocation_id) id: vec3u) {
    assemble_csr(sum_step(), &reduced, CsrLayout(3u, 1u, 11u, 20u), &csr, id.x);
}

// Three live copies of (1,7). The tail has earlier keys and more copies.
@buffer(keys, array(1u, 1u, 1u, 0u, 1u, 0u, 1u, 1u, 7u, 7u, 7u, 0u, 7u, 1u, 1u, 7u))
@buffer(weights, array(61u, 20u, 5u, 0xffffffffu, 13u, 39u, 7u, 1u))
@buffer(indices, 9u, 3u)
@buffer(workspace, 155u, 99u)
@buffer(data, 51u, 99u)
@buffer(csr, 29u, 99u)
@buffer_view(order, indices)
@buffer_view(reduced, data)
@expects(
    array(
        0u,
        1u,
        2u,
        99u,
        0u,
        0u,
        1u,
        1u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        7u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        86u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
    ),
)
@setup(column_1, 8, 1, 1)
@setup(scan_blocks, 16, 1, 1)
@setup(scan_totals, 2, 1, 1)
@setup(scan_root)
@setup(scan_prefixes, 2, 1, 1)
@setup(scan_scatter, 16, 1, 1)
@setup(column_2, 8, 1, 1)
@setup(row_1, 8, 1, 1)
@setup(scan_blocks, 16, 1, 1)
@setup(scan_totals, 2, 1, 1)
@setup(scan_root)
@setup(scan_prefixes, 2, 1, 1)
@setup(scan_scatter, 16, 1, 1)
@setup(row_2, 8, 1, 1)
@setup(reduce_1, 8, 1, 1)
@setup(reduce_0)
@setup(reduce_2, 8, 1, 1)
@setup(reduce_3, 8, 1, 1)
@setup(finish_partial, 10, 1, 1)
fn test_partial(lane: u32) -> array<u32, 32> {
    var actual: array<u32, 32>;

    for(var i = 0u; i < 3u; i++) {
        actual[i] = order[i];
    }

    for(var i = 0u; i < 29u; i++) {
        actual[3u + i] = csr[i];
    }
    return actual;
}

fn finish_empty(@builtin(global_invocation_id) id: vec3u) {
    assemble_csr(sum_step(), &reduced, CsrLayout(0u, 1u, 11u, 20u), &csr, id.x);
}

@buffer(keys, array(4u, 1u, 6u, 4u, 1u, 4u, 1u, 4u, 6u, 4u, 4u, 1u, 1u, 6u, 4u, 1u))
@buffer(weights, array(61u, 20u, 5u, 0xffffffffu, 13u, 39u, 7u, 1u))
@buffer(indices, 9u, 0u)
@buffer(workspace, 155u, 99u)
@buffer(data, 51u, 99u)
@buffer(csr, 29u, 99u)
@buffer_view(order, indices)
@buffer_view(reduced, data)
@expects(
    array(
        99u,
        0u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
    ),
)
@setup(column_1, 8, 1, 1)
@setup(scan_blocks, 16, 1, 1)
@setup(scan_totals, 2, 1, 1)
@setup(scan_root)
@setup(scan_prefixes, 2, 1, 1)
@setup(scan_scatter, 16, 1, 1)
@setup(column_2, 8, 1, 1)
@setup(row_1, 8, 1, 1)
@setup(scan_blocks, 16, 1, 1)
@setup(scan_totals, 2, 1, 1)
@setup(scan_root)
@setup(scan_prefixes, 2, 1, 1)
@setup(scan_scatter, 16, 1, 1)
@setup(row_2, 8, 1, 1)
@setup(reduce_1, 8, 1, 1)
@setup(reduce_0)
@setup(reduce_2, 8, 1, 1)
@setup(reduce_3, 8, 1, 1)
@setup(finish_empty, 10, 1, 1)
fn test_empty(lane: u32) -> array<u32, 29> {
    var actual: array<u32, 29>;

    for(var i = 0u; i < 29u; i++) {
        actual[0u + i] = csr[i];
    }
    return actual;
}

fn finish_isolated(@builtin(global_invocation_id) id: vec3u) {
    assemble_csr(sum_step(), &reduced, CsrLayout(5u, 1u, 11u, 20u), &csr, id.x);
}

@buffer(keys, array(4u, 1u, 6u, 4u, 1u, 4u, 1u, 4u, 6u, 4u, 4u, 1u, 1u, 6u, 4u, 1u))
@buffer(weights, array(61u, 20u, 5u, 0xffffffffu, 13u, 39u, 7u, 1u))
@buffer(indices, 9u, 0u)
@buffer(workspace, 155u, 99u)
@buffer(data, 51u, 99u)
@buffer(csr, 29u, 99u)
@buffer_view(order, indices)
@buffer_view(reduced, data)
@expects(
    array(
        99u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
        99u,
    ),
)
@setup(column_1, 8, 1, 1)
@setup(scan_blocks, 16, 1, 1)
@setup(scan_totals, 2, 1, 1)
@setup(scan_root)
@setup(scan_prefixes, 2, 1, 1)
@setup(scan_scatter, 16, 1, 1)
@setup(column_2, 8, 1, 1)
@setup(row_1, 8, 1, 1)
@setup(scan_blocks, 16, 1, 1)
@setup(scan_totals, 2, 1, 1)
@setup(scan_root)
@setup(scan_prefixes, 2, 1, 1)
@setup(scan_scatter, 16, 1, 1)
@setup(row_2, 8, 1, 1)
@setup(reduce_1, 8, 1, 1)
@setup(reduce_0)
@setup(reduce_2, 8, 1, 1)
@setup(reduce_3, 8, 1, 1)
@setup(finish_isolated, 10, 1, 1)
fn test_isolated(lane: u32) -> array<u32, 29> {
    var actual: array<u32, 29>;

    for(var i = 0u; i < 29u; i++) {
        actual[0u + i] = csr[i];
    }
    return actual;
}

// Only the count is stale. A queued dispatch must stay inside both
// two-entry regions even if the reduction failed to publish its count.
fn finish_oversized(@builtin(global_invocation_id) id: vec3u) {
    let runs = RunLengthStep(RawScanStep(), 2u, 2u, 1u, 0u, 4u, 7u, 0u, 0u);
    let step = ReduceByKeyStep(runs, 11u, 0u, 1u, 1u);
    assemble_csr(step, &reduced, CsrLayout(3u, 1u, 6u, 9u), &csr, id.x);
}

@buffer(reduced, array(3u, 1u, 2u, 2u, 0u, 1u, 2u, 0u, 2u, 1u, 0u, 17u, 0u, 23u, 0u))
@buffer(csr, 12u, 99u)
@expects(array(99u, 0u, 1u, 1u, 2u, 99u, 1u, 0u, 99u, 17u, 23u, 99u))
@setup(finish_oversized, 4, 1, 1)
fn test_oversized_count(lane: u32) -> array<u32, 12> {
    var actual: array<u32, 12>;
    for(var i = 0u; i < 12u; i++) {
        actual[i] = csr[i];
    }
    return actual;
}

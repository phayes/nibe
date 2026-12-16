// Generated from src/shaders/graphs/label_propagation.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::device::raw::scan::RawScanStep;
import nibe_gpu::device::sort::{SortStep, radix_sort_indices};
import nibe_gpu::graphs::label_propagation::{admit_labels, propose_labels};

@group(1) @binding(0)
var<storage, read> csr: array<u32>;
@group(1) @binding(1)
var<storage, read> labels: array<u32>;
@group(1) @binding(2)
var<storage, read> weights: array<u32>;
@group(1) @binding(3)
var<storage, read_write> table: array<vec2u>;
@group(1) @binding(4)
var<storage, read_write> loads: array<atomic<u32>>;
@group(1) @binding(5)
var<storage, read> initial: array<u32>;
@group(1) @binding(6)
var<storage, read_write> proposals: array<u32>;
@group(1) @binding(7)
var<storage, read> keys: array<u32>;
@group(1) @binding(8)
var<storage, read_write> indices: array<u32>;
@group(1) @binding(9)
var<storage, read> order: array<u32>;
@group(1) @binding(10)
var<storage, read_write> workspace: array<u32>;
@group(1) @binding(11)
var<storage, read_write> output: array<u32>;

fn propose(@builtin(global_invocation_id) id: vec3u) {
    let n = arrayLength(&labels);
    let starts = vec3u(0u, n + 1u, n + 1u + csr[n]);
    propose_labels(n, starts, &csr, &labels, &weights, &table, &loads, &proposals, &output, id.x);
}

// In the full rounds, gains and parts fit four bits. Each column has
// constant upper bits.

fn gain_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    let step = SortStep(RawScanStep(), n, 0u, 0u, n, 0u, 4u, 9u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn gain_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    let step = SortStep(RawScanStep(), n, 0u, 0u, n, 0u, 4u, 10u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn part_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    let step = SortStep(RawScanStep(), n, 0u, 0u, 0u, 0u, 4u, 5u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn part_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    let step = SortStep(RawScanStep(), n, 0u, 0u, 0u, 0u, 4u, 6u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

// Worst case at one lane on the path. After 257 indices the histogram
// has 4112 words, followed by its total and 514, 65, 9 and 2 block sums.

fn scan_0(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    var count = 16u * ((n + WORKGROUP_SIZE - 1u) / WORKGROUP_SIZE);

    let scan = RawScanStep(count, n, 4370u, 0u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn scan_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    var count = 16u * ((n + WORKGROUP_SIZE - 1u) / WORKGROUP_SIZE);

    let tile = 8u * WORKGROUP_SIZE;
    for(var j = 0u; j < 1u; j++) {
        count = (count + tile - 1u) / tile;
    }

    let scan = RawScanStep(count, 4370u, 4884u, 4u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn scan_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    var count = 16u * ((n + WORKGROUP_SIZE - 1u) / WORKGROUP_SIZE);

    let tile = 8u * WORKGROUP_SIZE;
    for(var j = 0u; j < 2u; j++) {
        count = (count + tile - 1u) / tile;
    }

    let scan = RawScanStep(count, 4884u, 4949u, 4u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn scan_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    var count = 16u * ((n + WORKGROUP_SIZE - 1u) / WORKGROUP_SIZE);

    let tile = 8u * WORKGROUP_SIZE;
    for(var j = 0u; j < 3u; j++) {
        count = (count + tile - 1u) / tile;
    }

    let scan = RawScanStep(count, 4949u, 4958u, 4u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn scan_4(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    var count = 16u * ((n + WORKGROUP_SIZE - 1u) / WORKGROUP_SIZE);

    let tile = 8u * WORKGROUP_SIZE;
    for(var j = 0u; j < 4u; j++) {
        count = (count + tile - 1u) / tile;
    }

    let scan = RawScanStep(count, 4958u, 4369u, 5u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn scan_5(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    var count = 16u * ((n + WORKGROUP_SIZE - 1u) / WORKGROUP_SIZE);

    let tile = 8u * WORKGROUP_SIZE;
    for(var j = 0u; j < 3u; j++) {
        count = (count + tile - 1u) / tile;
    }

    let scan = RawScanStep(count, 4949u, 4958u, 6u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn scan_6(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    var count = 16u * ((n + WORKGROUP_SIZE - 1u) / WORKGROUP_SIZE);

    let tile = 8u * WORKGROUP_SIZE;
    for(var j = 0u; j < 2u; j++) {
        count = (count + tile - 1u) / tile;
    }

    let scan = RawScanStep(count, 4884u, 4949u, 6u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn scan_7(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    var count = 16u * ((n + WORKGROUP_SIZE - 1u) / WORKGROUP_SIZE);

    let tile = 8u * WORKGROUP_SIZE;
    for(var j = 0u; j < 1u; j++) {
        count = (count + tile - 1u) / tile;
    }

    let scan = RawScanStep(count, 4370u, 4884u, 6u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn scan_8(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let n = arrayLength(&indices);
    var count = 16u * ((n + WORKGROUP_SIZE - 1u) / WORKGROUP_SIZE);

    let scan = RawScanStep(count, n, 4370u, 2u);
    let step = SortStep(scan, 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}

fn admit_star(@builtin(global_invocation_id) id: vec3u) {
    admit_labels(8u, 3u, &weights, &initial, &keys, &order, &output, id.x);
}

// Hub 7 leaves for 0. Its old weight still occupies one slot.
@buffer(
    csr,
    array(
        0u,
        1u,
        2u,
        3u,
        4u,
        5u,
        6u,
        7u,
        14u,
        7u,
        7u,
        7u,
        7u,
        7u,
        7u,
        7u,
        0u,
        1u,
        2u,
        3u,
        4u,
        5u,
        6u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
    ),
)
@buffer(labels, array(0u, 1u, 2u, 3u, 4u, 5u, 6u, 7u))
@buffer(weights, 8u, 1u)
@buffer(table, 56u, 91u)
@buffer(loads, 8u, 0u)
@buffer(proposals, 16u, 99u)
@buffer(indices, 8u, 99u)
@buffer(workspace, 4960u, 99u)
@buffer(output, 9u, 99u)
@buffer_view(initial, loads)
@buffer_view(keys, proposals)
@buffer_view(order, indices)
@expects(array(7u, 7u, 2u, 3u, 4u, 5u, 6u, 0u, 99u))
@setup(propose, 9, 1, 1)
@setup(gain_1, 8, 1, 1)
@setup(scan_0, 16, 1, 1)
@setup(scan_1, 2, 1, 1)
@setup(scan_2, 1, 1, 1)
@setup(scan_3, 1, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 1, 1, 1)
@setup(scan_6, 1, 1, 1)
@setup(scan_7, 2, 1, 1)
@setup(scan_8, 16, 1, 1)
@setup(gain_2, 8, 1, 1)
@setup(part_1, 8, 1, 1)
@setup(scan_0, 16, 1, 1)
@setup(scan_1, 2, 1, 1)
@setup(scan_2, 1, 1, 1)
@setup(scan_3, 1, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 1, 1, 1)
@setup(scan_6, 1, 1, 1)
@setup(scan_7, 2, 1, 1)
@setup(scan_8, 16, 1, 1)
@setup(part_2, 8, 1, 1)
@setup(admit_star, 9, 1, 1)
fn test_star(lane: u32) -> array<u32, 9> {
    var result: array<u32, 9>;
    for(var i = 0u; i < 9u; i++) {
        result[i] = output[i];
    }

    return result;
}

fn admit_zero_cap(@builtin(global_invocation_id) id: vec3u) {
    admit_labels(8u, 0u, &weights, &initial, &keys, &order, &output, id.x);
}

// Hub 7 leaves for 0. Its old weight still occupies one slot.
@buffer(
    csr,
    array(
        0u,
        1u,
        2u,
        3u,
        4u,
        5u,
        6u,
        7u,
        14u,
        7u,
        7u,
        7u,
        7u,
        7u,
        7u,
        7u,
        0u,
        1u,
        2u,
        3u,
        4u,
        5u,
        6u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
    ),
)
@buffer(labels, array(0u, 1u, 2u, 3u, 4u, 5u, 6u, 7u))
@buffer(weights, 8u, 0u)
@buffer(table, 56u, 91u)
@buffer(loads, 8u, 0u)
@buffer(proposals, 16u, 99u)
@buffer(indices, 8u, 99u)
@buffer(workspace, 4960u, 99u)
@buffer(output, 9u, 99u)
@buffer_view(initial, loads)
@buffer_view(keys, proposals)
@buffer_view(order, indices)
@expects(array(7u, 7u, 7u, 7u, 7u, 7u, 7u, 0u, 99u))
@setup(propose, 9, 1, 1)
@setup(gain_1, 8, 1, 1)
@setup(scan_0, 16, 1, 1)
@setup(scan_1, 2, 1, 1)
@setup(scan_2, 1, 1, 1)
@setup(scan_3, 1, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 1, 1, 1)
@setup(scan_6, 1, 1, 1)
@setup(scan_7, 2, 1, 1)
@setup(scan_8, 16, 1, 1)
@setup(gain_2, 8, 1, 1)
@setup(part_1, 8, 1, 1)
@setup(scan_0, 16, 1, 1)
@setup(scan_1, 2, 1, 1)
@setup(scan_2, 1, 1, 1)
@setup(scan_3, 1, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 1, 1, 1)
@setup(scan_6, 1, 1, 1)
@setup(scan_7, 2, 1, 1)
@setup(scan_8, 16, 1, 1)
@setup(part_2, 8, 1, 1)
@setup(admit_zero_cap, 9, 1, 1)
fn test_zero_cap(lane: u32) -> array<u32, 9> {
    var result: array<u32, 9>;
    for(var i = 0u; i < 9u; i++) {
        result[i] = output[i];
    }

    return result;
}

fn admit_star_open(@builtin(global_invocation_id) id: vec3u) {
    admit_labels(8u, 8u, &weights, &initial, &keys, &order, &output, id.x);
}

// Hub 7 leaves for 0. Its old weight still occupies one slot.
@buffer(
    csr,
    array(
        0u,
        1u,
        2u,
        3u,
        4u,
        5u,
        6u,
        7u,
        14u,
        7u,
        7u,
        7u,
        7u,
        7u,
        7u,
        7u,
        0u,
        1u,
        2u,
        3u,
        4u,
        5u,
        6u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
    ),
)
@buffer(labels, array(0u, 1u, 2u, 3u, 4u, 5u, 6u, 7u))
@buffer(weights, 8u, 1u)
@buffer(table, 56u, 91u)
@buffer(loads, 8u, 0u)
@buffer(proposals, 16u, 99u)
@buffer(indices, 8u, 99u)
@buffer(workspace, 4960u, 99u)
@buffer(output, 9u, 99u)
@buffer_view(initial, loads)
@buffer_view(keys, proposals)
@buffer_view(order, indices)
@expects(array(7u, 7u, 7u, 7u, 7u, 7u, 7u, 0u, 99u))
@setup(propose, 9, 1, 1)
@setup(gain_1, 8, 1, 1)
@setup(scan_0, 16, 1, 1)
@setup(scan_1, 2, 1, 1)
@setup(scan_2, 1, 1, 1)
@setup(scan_3, 1, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 1, 1, 1)
@setup(scan_6, 1, 1, 1)
@setup(scan_7, 2, 1, 1)
@setup(scan_8, 16, 1, 1)
@setup(gain_2, 8, 1, 1)
@setup(part_1, 8, 1, 1)
@setup(scan_0, 16, 1, 1)
@setup(scan_1, 2, 1, 1)
@setup(scan_2, 1, 1, 1)
@setup(scan_3, 1, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 1, 1, 1)
@setup(scan_6, 1, 1, 1)
@setup(scan_7, 2, 1, 1)
@setup(scan_8, 16, 1, 1)
@setup(part_2, 8, 1, 1)
@setup(admit_star_open, 9, 1, 1)
fn test_star_open(lane: u32) -> array<u32, 9> {
    var result: array<u32, 9>;
    for(var i = 0u; i < 9u; i++) {
        result[i] = output[i];
    }

    return result;
}

fn admit_swap(@builtin(global_invocation_id) id: vec3u) {
    admit_labels(8u, 2u, &weights, &initial, &keys, &order, &output, id.x);
}

// Nodes 0 and 1 exchange labels. The zero-weight edge from 3 to 2
// gives no gain even though the destination ID is smaller. The
// remaining nodes have empty rows.
@buffer(csr, array(0u, 1u, 2u, 2u, 3u, 3u, 3u, 3u, 3u, 1u, 0u, 2u, 1u, 1u, 0u))
@buffer(labels, array(0u, 1u, 2u, 3u, 4u, 5u, 6u, 7u))
@buffer(weights, 8u, 1u)
@buffer(table, 12u, 91u)
@buffer(loads, 8u, 0u)
@buffer(proposals, 16u, 99u)
@buffer(indices, 8u, 99u)
@buffer(workspace, 4960u, 99u)
@buffer(output, 9u, 99u)
@buffer_view(initial, loads)
@buffer_view(keys, proposals)
@buffer_view(order, indices)
@expects(array(1u, 0u, 2u, 3u, 4u, 5u, 6u, 7u, 99u))
@setup(propose, 9, 1, 1)
@setup(gain_1, 8, 1, 1)
@setup(scan_0, 16, 1, 1)
@setup(scan_1, 2, 1, 1)
@setup(scan_2, 1, 1, 1)
@setup(scan_3, 1, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 1, 1, 1)
@setup(scan_6, 1, 1, 1)
@setup(scan_7, 2, 1, 1)
@setup(scan_8, 16, 1, 1)
@setup(gain_2, 8, 1, 1)
@setup(part_1, 8, 1, 1)
@setup(scan_0, 16, 1, 1)
@setup(scan_1, 2, 1, 1)
@setup(scan_2, 1, 1, 1)
@setup(scan_3, 1, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 1, 1, 1)
@setup(scan_6, 1, 1, 1)
@setup(scan_7, 2, 1, 1)
@setup(scan_8, 16, 1, 1)
@setup(part_2, 8, 1, 1)
@setup(admit_swap, 9, 1, 1)
fn test_swap(lane: u32) -> array<u32, 9> {
    var result: array<u32, 9>;
    for(var i = 0u; i < 9u; i++) {
        result[i] = output[i];
    }

    return result;
}

fn admit_clique(@builtin(global_invocation_id) id: vec3u) {
    admit_labels(8u, 5u, &weights, &initial, &keys, &order, &output, id.x);
}

// Singleton parts gain three, the two nodes in part 1 gain only two.
@buffer(
    csr,
    array(
        0u,
        7u,
        14u,
        21u,
        28u,
        35u,
        42u,
        49u,
        56u,
        1u,
        2u,
        3u,
        4u,
        5u,
        6u,
        7u,
        0u,
        2u,
        3u,
        4u,
        5u,
        6u,
        7u,
        0u,
        1u,
        3u,
        4u,
        5u,
        6u,
        7u,
        0u,
        1u,
        2u,
        4u,
        5u,
        6u,
        7u,
        0u,
        1u,
        2u,
        3u,
        5u,
        6u,
        7u,
        0u,
        1u,
        2u,
        3u,
        4u,
        6u,
        7u,
        0u,
        1u,
        2u,
        3u,
        4u,
        5u,
        7u,
        0u,
        1u,
        2u,
        3u,
        4u,
        5u,
        6u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
    ),
)
@buffer(labels, array(0u, 0u, 0u, 1u, 1u, 2u, 3u, 4u))
@buffer(weights, 8u, 1u)
@buffer(table, 224u, 91u)
@buffer(loads, 8u, 0u)
@buffer(proposals, 16u, 99u)
@buffer(indices, 8u, 99u)
@buffer(workspace, 4960u, 99u)
@buffer(output, 9u, 99u)
@buffer_view(initial, loads)
@buffer_view(keys, proposals)
@buffer_view(order, indices)
@expects(array(0u, 0u, 0u, 1u, 1u, 0u, 0u, 4u, 99u))
@setup(propose, 9, 1, 1)
@setup(gain_1, 8, 1, 1)
@setup(scan_0, 16, 1, 1)
@setup(scan_1, 2, 1, 1)
@setup(scan_2, 1, 1, 1)
@setup(scan_3, 1, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 1, 1, 1)
@setup(scan_6, 1, 1, 1)
@setup(scan_7, 2, 1, 1)
@setup(scan_8, 16, 1, 1)
@setup(gain_2, 8, 1, 1)
@setup(part_1, 8, 1, 1)
@setup(scan_0, 16, 1, 1)
@setup(scan_1, 2, 1, 1)
@setup(scan_2, 1, 1, 1)
@setup(scan_3, 1, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 1, 1, 1)
@setup(scan_6, 1, 1, 1)
@setup(scan_7, 2, 1, 1)
@setup(scan_8, 16, 1, 1)
@setup(part_2, 8, 1, 1)
@setup(admit_clique, 9, 1, 1)
fn test_clique(lane: u32) -> array<u32, 9> {
    var result: array<u32, 9>;
    for(var i = 0u; i < 9u; i++) {
        result[i] = output[i];
    }

    return result;
}

fn admit_weighted(@builtin(global_invocation_id) id: vec3u) {
    admit_labels(8u, 4294967295u, &weights, &initial, &keys, &order, &output, id.x);
}

// Node 0 ignores its loop and gains 9 - 6. The order into part 7 is
// 1,2,0,3. Only 1 fits before 2 blocks both lighter followers.
// Node 4 stays on a tie, 5 picks the lower ID seen second, and 6
// prefers two edges into part 0 over a heavier individual edge.
@buffer(
    csr,
    array(
        0u,
        3u,
        4u,
        5u,
        6u,
        8u,
        10u,
        13u,
        13u,
        0u,
        4u,
        7u,
        7u,
        7u,
        7u,
        0u,
        7u,
        1u,
        4u,
        0u,
        4u,
        7u,
        0xffffffffu,
        6u,
        9u,
        5u,
        4u,
        2u,
        3u,
        3u,
        2u,
        2u,
        3u,
        3u,
        5u,
    ),
)
@buffer(labels, array(0u, 1u, 2u, 3u, 0u, 5u, 6u, 7u))
@buffer(weights, array(1u, 2u, 2u, 1u, 1u, 1u, 1u, 4294967292u))
@buffer(table, 52u, 91u)
@buffer(loads, 8u, 0u)
@buffer(proposals, 16u, 99u)
@buffer(indices, 8u, 99u)
@buffer(workspace, 4960u, 99u)
@buffer(output, 9u, 99u)
@buffer_view(initial, loads)
@buffer_view(keys, proposals)
@buffer_view(order, indices)
@expects(array(0u, 7u, 2u, 3u, 0u, 0u, 0u, 7u, 99u))
@setup(propose, 9, 1, 1)
@setup(gain_1, 8, 1, 1)
@setup(scan_0, 16, 1, 1)
@setup(scan_1, 2, 1, 1)
@setup(scan_2, 1, 1, 1)
@setup(scan_3, 1, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 1, 1, 1)
@setup(scan_6, 1, 1, 1)
@setup(scan_7, 2, 1, 1)
@setup(scan_8, 16, 1, 1)
@setup(gain_2, 8, 1, 1)
@setup(part_1, 8, 1, 1)
@setup(scan_0, 16, 1, 1)
@setup(scan_1, 2, 1, 1)
@setup(scan_2, 1, 1, 1)
@setup(scan_3, 1, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 1, 1, 1)
@setup(scan_6, 1, 1, 1)
@setup(scan_7, 2, 1, 1)
@setup(scan_8, 16, 1, 1)
@setup(part_2, 8, 1, 1)
@setup(admit_weighted, 9, 1, 1)
fn test_weighted(lane: u32) -> array<u32, 9> {
    var result: array<u32, 9>;
    for(var i = 0u; i < 9u; i++) {
        result[i] = output[i];
    }

    // Also check rejected proposals, including node 0's self-loop case.
    if keys[8] != ~3u || order[3] != 1u || order[4] != 2u || order[5] != 0u || order[6] != 3u {
        result[8] = 0u;
    }

    return result;
}

fn admit_path(@builtin(global_invocation_id) id: vec3u) {
    admit_labels(257u, 130u, &weights, &initial, &keys, &order, &output, id.x);
}

@group(1) @binding(12)
var<storage, read_write> path: array<u32>;
@group(1) @binding(13)
var<storage, read_write> parity: array<u32>;

fn build_path(@builtin(global_invocation_id) id: vec3u) {
    let i = id.x;
    if i > 256u {
        return;
    }
    parity[i] = i % 2u;
    path[i] = select(2u * i - 1u, 0u, i == 0u);
    if i == 256u {
        path[257] = 512u;
        return;
    }
    // Each edge contributes a right neighbour followed by a left one.
    path[258u + 2u * i] = i + 1u;
    path[259u + 2u * i] = i;
}

@buffer(path, 1282u, 1u)
@buffer(parity, 257u, 99u)
@buffer(weights, 257u, 1u)
@buffer(table, 2048u, 91u)
@buffer(loads, 8u, 0u)
@buffer(proposals, 514u, 99u)
@buffer(indices, 257u, 99u)
@buffer(workspace, 4960u, 99u)
@buffer(output, 258u, 99u)
@buffer_view(csr, path)
@buffer_view(labels, parity)
@buffer_view(initial, loads)
@buffer_view(keys, proposals)
@buffer_view(order, indices)
@expects(true)
@setup(build_path, 257, 1, 1)
@setup(propose, 258, 1, 1)
@setup(gain_1, 257, 1, 1)
@setup(scan_0, 514, 1, 1)
@setup(scan_1, 65, 1, 1)
@setup(scan_2, 9, 1, 1)
@setup(scan_3, 2, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 2, 1, 1)
@setup(scan_6, 9, 1, 1)
@setup(scan_7, 65, 1, 1)
@setup(scan_8, 514, 1, 1)
@setup(gain_2, 257, 1, 1)
@setup(part_1, 257, 1, 1)
@setup(scan_0, 514, 1, 1)
@setup(scan_1, 65, 1, 1)
@setup(scan_2, 9, 1, 1)
@setup(scan_3, 2, 1, 1)
@setup(scan_4, 1, 1, 1)
@setup(scan_5, 2, 1, 1)
@setup(scan_6, 9, 1, 1)
@setup(scan_7, 65, 1, 1)
@setup(scan_8, 514, 1, 1)
@setup(part_2, 257, 1, 1)
@setup(admit_path, 258, 1, 1)
fn test_path(lane: u32) -> bool {
    // Even and odd parts have one and two spaces. Interior nodes
    // outrank endpoints, so only nodes 1, 2 and 4 switch.
    for(var i = lane; i < 257u; i += WORKGROUP_SIZE) {
        let moves = i == 1u || i == 2u || i == 4u;
        if output[i] != ((i % 2u) ^ u32(moves)) {
            return false;
        }
    }
    return output[257] == 99u;
}

// In four slots, part 3 takes slot 3 and part 7 wraps to slot 0.
// Both contributions to part 7 must reach that slot to beat five.
@buffer(csr, array(0u, 3u, 3u, 3u, 3u, 1u, 2u, 3u, 5u, 3u, 4u))
@buffer(labels, array(0u, 3u, 7u, 7u))
@buffer(weights, 4u, 1u)
@buffer(table, 12u, 91u)
@buffer(loads, 8u, 0u)
@buffer(proposals, 8u, 99u)
@buffer(output, 4u, 99u)
@expects(vec2u(7u, 0xfffffff8u))
@setup(propose, 4, 1, 1)
fn test_displaced_part_accumulates(lane: u32) -> vec2u {
    return vec2u(proposals[0], proposals[4]);
}

// Maximum gain encodes as zero. Node 1 has no neighbours and stays.
@buffer(csr, array(0u, 1u, 1u, 1u, 0xffffffffu))
@buffer(labels, array(0u, 1u))
@buffer(weights, 2u, 1u)
@buffer(table, 4u, 91u)
@buffer(loads, 2u, 0u)
@buffer(proposals, 4u, 99u)
@buffer(output, 2u, 99u)
@expects(vec4u(1u, 1u, 0u, 0xffffffffu))
@setup(propose, 2, 1, 1)
fn test_maximum_gain(lane: u32) -> vec4u {
    return vec4u(proposals[0], proposals[1], proposals[2], proposals[3]);
}

@buffer(csr, array(0u, 0u, 0u))
@buffer(labels, array(1u, 0u))
@buffer(weights, 2u, 1u)
@buffer(table, 2u, 91u)
@buffer(loads, 2u, 0u)
@buffer(proposals, 4u, 99u)
@buffer(output, 2u, 99u)
@expects(vec4u(1u, 0u, 0xffffffffu, 0xffffffffu))
@setup(propose, 2, 1, 1)
fn test_edgeless(lane: u32) -> vec4u {
    return vec4u(proposals[0], proposals[1], proposals[2], proposals[3]);
}

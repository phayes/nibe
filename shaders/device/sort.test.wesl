// Generated from src/shaders/device/sort.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::arena::allocation_ok;
import workgroup::scratch::{
    ATOMIC_SCRATCH_SIZE,
    atomic_scratch,
    atomic_scratch_acquire,
    atomic_scratch_max_missing,
    atomic_scratch_release
};
import nibe_gpu::device::raw::scan::RawScanStep;
import nibe_gpu::device::sort::{SortStep, radix_sort_indices};
import nibe_gpu::device::raw::sort::{RawSortStep, radix_sort_indices as raw_sort};

@group(1) @binding(0)
var<storage, read_write> input_keys: array<u32>;
@group(1) @binding(1)
var<storage, read> keys: array<u32>;
@group(1) @binding(2)
var<storage, read_write> indices: array<u32>;
@group(1) @binding(3)
var<storage, read_write> workspace: array<u32>;
@group(1) @binding(4)
var<storage, read_write> arena: array<u32>;

fn length() -> u32 {
    return 2u * WORKGROUP_SIZE + 1u;
}

fn fill(lane: u32) {
    for(var i = lane; i < length(); i += WORKGROUP_SIZE) {
        // Low five bits repeat 1, 15, 17, 31. Ignore the descending high bits.
        input_keys[i] = ((4096u - i) << 5u) | ((i & 2u) << 3u) | select(1u, 15u, i % 2u == 1u);
    }
}

fn reverse_ids(lane: u32) {
    if lane == 0u {
        arena[1] = length();
    }
    for(var i = lane; i < length(); i += WORKGROUP_SIZE) {
        arena[3u + i] = length() - 1u - i;
        arena[3100u + i] = (i << 3u) | (i & 1u);
    }
}

// Three blocks and five padded groups. Force a reduction level even
// when the histogram fits a single group. At one lane the root scans six totals.

fn auto_0_phase_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 0u, 4u, 9u, 1u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn auto_0_phase_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 0u, 4u, 10u, 1u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn auto_1_phase_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 4u, 1u, 5u, 1u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn auto_1_phase_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 4u, 1u, 6u, 1u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn auto_reduce(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let h = 0u + length();

    let p = SortStep(RawScanStep(48u, h, h + 49u, 0u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn auto_root(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let h = 0u + length();

    let n = (6u + WORKGROUP_SIZE - 1u) / WORKGROUP_SIZE;

    let p = SortStep(RawScanStep(n, h + 49u, h + 48u, 5u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn auto_add(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let h = 0u + length();

    let p = SortStep(RawScanStep(48u, h, h + 49u, 2u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

@buffer(input_keys, 2050u, 0xffffffffu)
@buffer(indices, 2050u, 0xdeadbeefu)
@buffer(workspace, 2110u, 0xdeadbeefu)
@buffer_view(keys, input_keys)
@expects(true)
@setup(fill)
@setup(auto_0_phase_1, 2, 2, 2)
@setup(auto_reduce, 6, 1, 1)
@setup(auto_root)
@setup(auto_add, 6, 1, 1)
@setup(auto_0_phase_2, 2, 2, 2)
@setup(auto_1_phase_1, 2, 2, 2)
@setup(auto_reduce, 6, 1, 1)
@setup(auto_root)
@setup(auto_add, 6, 1, 1)
@setup(auto_1_phase_2, 2, 2, 2)
fn test_auto_stable(lane: u32) -> bool {
    let n = length();

    // Every residue class mod four stays in original order.
    var start = 0u;
    for(var r = 0u; r < 4u; r++) {
        let size = (n + 3u - r) / 4u;
        for(var j = lane; j < size; j += WORKGROUP_SIZE) {
            if indices[start + j] != 4u * j + r {
                return false;
            }
        }
        start += size;
    }
    return indices[n] == 0xdeadbeefu && workspace[n + 55u] == 0xdeadbeefu;
}

fn existing_0_phase_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = RawSortStep(RawScanStep(), 3u * WORKGROUP_SIZE, 3u, 6200u, 3100u, 0u, 3u, 17u, 1u);
    raw_sort(p, &arena, id, grid, ctx);
}

fn existing_0_phase_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = RawSortStep(RawScanStep(), 3u * WORKGROUP_SIZE, 3u, 6200u, 3100u, 0u, 3u, 18u, 1u);
    raw_sort(p, &arena, id, grid, ctx);
}

fn existing_0_phase_3(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = RawSortStep(RawScanStep(), 3u * WORKGROUP_SIZE, 3u, 6200u, 3100u, 0u, 3u, 19u, 1u);
    raw_sort(p, &arena, id, grid, ctx);
}

fn existing_reduce(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let h = 6200u + 3u * WORKGROUP_SIZE;

    let p = RawSortStep(RawScanStep(48u, h, h + 49u, 0u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    raw_sort(p, &arena, id, grid, ctx);
}

fn existing_root(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let h = 6200u + 3u * WORKGROUP_SIZE;

    let n = (6u + WORKGROUP_SIZE - 1u) / WORKGROUP_SIZE;

    let p = RawSortStep(RawScanStep(n, h + 49u, h + 48u, 5u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    raw_sort(p, &arena, id, grid, ctx);
}

fn existing_add(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let h = 6200u + 3u * WORKGROUP_SIZE;

    let p = RawSortStep(RawScanStep(48u, h, h + 49u, 2u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u);
    raw_sort(p, &arena, id, grid, ctx);
}

@buffer(arena, 9400u, 0xdeadbeefu)
@expects(true)
@setup(reverse_ids)
@setup(existing_0_phase_1, 2, 2, 2)
@setup(existing_reduce, 6, 1, 1)
@setup(existing_root)
@setup(existing_add, 6, 1, 1)
@setup(existing_0_phase_2, 2, 2, 2)
@setup(existing_0_phase_3, 2, 2, 2)
fn test_existing_stable(lane: u32) -> bool {
    let n = length();

    // Even IDs in decreasing order, then odd IDs in decreasing order.
    for(var i = lane; i < n; i += WORKGROUP_SIZE) {
        let expected = select(
                n - 1u - 2u * i,
                n - 2u - 2u * (i - WORKGROUP_SIZE - 1u),
                i > WORKGROUP_SIZE,
            );
        if arena[3u + i] != expected {
            return false;
        }
    }
    return arena[1] == n && arena[2] == 0xdeadbeefu && arena[3u + n] == 0xdeadbeefu
        && arena[6199] == 0xdeadbeefu && arena[6255u + 3u * WORKGROUP_SIZE] == 0xdeadbeefu;
}

@buffer(arena, 36u, 0xdeadbeefu)
@expects(true)
@pipeline_override(ATOMIC_SCRATCH_SIZE, 514u)
fn test_empty_reuse(ctx: WorkgroupContext) -> bool {
    let parent = atomic_scratch_acquire(2u, ctx);
    if !allocation_ok(parent) {
        return false;
    }
    if ctx.index == 0u {
        atomicStore(&atomic_scratch[parent.first], 77u);
    }
    let p = RawSortStep(RawScanStep(), 0u, 0u, 1u, 0u, 0u, 4u, 9u, 0u);
    for(var i = 0u; i < 2u; i++) {
        raw_sort(p, &arena, vec3u(), vec3u(1u), ctx);
        storageBarrier();
    }
    var ok = arena[0] == 0xdeadbeefu && arena[17] == 0xdeadbeefu;
    for(var j = 1u; j <= 16u; j++) {
        ok = ok && arena[j] == 0u;
    }
    let preserved = atomicLoad(&atomic_scratch[parent.first]);
    let released = atomic_scratch_release(parent, ctx);
    return released && preserved == 77u && ok;
}

@buffer(arena, 36u, 0xdeadbeefu)
@expects(true)
@pipeline_override(ATOMIC_SCRATCH_SIZE, 15u)
fn test_exhaustion(ctx: WorkgroupContext) -> bool {
    let p = RawSortStep(RawScanStep(), 1u, 0u, 1u, 0u, 0u, 4u, 9u, 0u);
    raw_sort(p, &arena, vec3u(), vec3u(1u), ctx);
    let missing = atomic_scratch_max_missing(ctx);
    storageBarrier();
    return arena[2] == 0xdeadbeefu && missing == 16u * ((WORKGROUP_SIZE + 31u) / 32u) - 15u;
}

// Sort a repeating permutation of all 16 high digits. Lower bits initially
// order the classes oppositely. The GPU count deliberately exceeds capacity.
fn fill_wide(lane: u32) {
    if lane == 0u {
        indices[2049] = 0xffffffffu;
    }
    for(var i = lane; i < length(); i += WORKGROUP_SIZE) {
        let d = (i & 15u) ^ 9u;
        input_keys[i] = (d << 28u) | ((15u - d) * 0x1111111u);
    }
}

fn wide_0_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 0u, 4u, 25u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_0_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 0u, 4u, 26u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_1_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 4u, 4u, 21u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_1_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 4u, 4u, 22u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_2_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 8u, 4u, 17u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_2_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 8u, 4u, 18u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_3_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 12u, 4u, 21u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_3_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 12u, 4u, 22u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_4_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 16u, 4u, 17u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_4_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 16u, 4u, 18u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_5_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 20u, 4u, 21u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_5_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 20u, 4u, 22u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_6_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 24u, 4u, 17u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_6_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 24u, 4u, 18u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_7_1(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 28u, 4u, 21u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

fn wide_7_2(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let p = SortStep(RawScanStep(), length(), 0u, 0u, 0u, 28u, 4u, 22u, 2049u);
    radix_sort_indices(p, &keys, &indices, &workspace, id, grid, ctx);
}

@buffer(input_keys, 2050u, 0xffffffffu)
@buffer(indices, 2051u, 0xdeadbeefu)
@buffer(workspace, 2110u, 0xdeadbeefu)
@buffer_view(keys, input_keys)
@expects(true)
@setup(fill_wide)
@setup(wide_0_1, 3, 1, 1)
@setup(auto_reduce, 6, 1, 1)
@setup(auto_root)
@setup(auto_add, 6, 1, 1)
@setup(wide_0_2, 3, 1, 1)
@setup(wide_1_1, 3, 1, 1)
@setup(auto_reduce, 6, 1, 1)
@setup(auto_root)
@setup(auto_add, 6, 1, 1)
@setup(wide_1_2, 3, 1, 1)
@setup(wide_2_1, 3, 1, 1)
@setup(auto_reduce, 6, 1, 1)
@setup(auto_root)
@setup(auto_add, 6, 1, 1)
@setup(wide_2_2, 3, 1, 1)
@setup(wide_3_1, 3, 1, 1)
@setup(auto_reduce, 6, 1, 1)
@setup(auto_root)
@setup(auto_add, 6, 1, 1)
@setup(wide_3_2, 3, 1, 1)
@setup(wide_4_1, 3, 1, 1)
@setup(auto_reduce, 6, 1, 1)
@setup(auto_root)
@setup(auto_add, 6, 1, 1)
@setup(wide_4_2, 3, 1, 1)
@setup(wide_5_1, 3, 1, 1)
@setup(auto_reduce, 6, 1, 1)
@setup(auto_root)
@setup(auto_add, 6, 1, 1)
@setup(wide_5_2, 3, 1, 1)
@setup(wide_6_1, 3, 1, 1)
@setup(auto_reduce, 6, 1, 1)
@setup(auto_root)
@setup(auto_add, 6, 1, 1)
@setup(wide_6_2, 3, 1, 1)
@setup(wide_7_1, 3, 1, 1)
@setup(auto_reduce, 6, 1, 1)
@setup(auto_root)
@setup(auto_add, 6, 1, 1)
@setup(wide_7_2, 3, 1, 1)
fn test_all_digits(lane: u32) -> bool {
    var start = 0u;
    for(var d = 0u; d < 16u; d++) {
        let r = d ^ 9u;
        let size = (length() + 15u - r) / 16u;
        for(var j = lane; j < size; j += WORKGROUP_SIZE) {
            if indices[start + j] != 16u * j + r {
                return false;
            }
        }
        start += size;
    }
    return indices[2049] == 0xffffffffu && indices[2050] == 0xdeadbeefu;
}

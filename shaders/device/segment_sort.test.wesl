// Generated from src/shaders/device/segment_sort.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{scratch, scratch_acquire, scratch_max_missing, scratch_release};
import nibe_gpu::device::segment_sort::{SegmentSortStep, segmented_radix_sort_indices};
@group(1) @binding(0)
var<storage, read> offsets: array<u32>;
@group(1) @binding(1)
var<storage, read> keys: array<u32>;
@group(1) @binding(2)
var<storage, read_write> indices: array<u32>;
@group(1) @binding(3)
var<storage, read_write> workspace: array<u32>;
@group(1) @binding(4)
var<storage, read_write> seed: array<u32>;

fn full(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let s = SegmentSortStep(11u, 4u, 1u, 0u, 32u, 1u, vec2u());
    segmented_radix_sort_indices(s, &offsets, &keys, &indices, &workspace, id, grid, ctx);
}

@buffer(offsets, array(999u, 1u, 5u, 5u, 6u, 10u))
@buffer(
    keys,
    array(11u, 0xffffffffu, 0x7fffffffu, 0xffffffffu, 0x80000000u, 1u, 7u, 1u, 7u, 0u, 20u),
)
@buffer(indices, 11u, 88u)
@buffer(workspace, 11u, 99u)
@expects(true)
@setup(full, 3, 2, 1)
fn test_rows(lane: u32) -> bool {
    let expected = array(88u, 2u, 4u, 1u, 3u, 5u, 9u, 7u, 6u, 8u, 88u);
    for(var i = 0u; i < 11u; i++) {
        if indices[i] != expected[i] {
            return false;
        }
    }
    return workspace[0] == 99u && workspace[10] == 99u;
}

fn primary(ctx: WorkgroupContext) {
    let s = SegmentSortStep(5u, 1u, 0u, 0u, 2u, 0u, vec2u());
    segmented_radix_sort_indices(s, &offsets, &keys, &indices, &workspace, vec3u(), vec3u(1), ctx);
}

fn secondary(ctx: WorkgroupContext) {
    let s = SegmentSortStep(5u, 1u, 0u, 5u, 3u, 1u, vec2u());
    segmented_radix_sort_indices(s, &offsets, &keys, &indices, &workspace, vec3u(), vec3u(1), ctx);
}

fn existing(ctx: WorkgroupContext) {
    let s = SegmentSortStep(5u, 1u, 0u, 0u, 3u, 0u, vec2u());
    segmented_radix_sort_indices(s, &offsets, &keys, &indices, &workspace, vec3u(), vec3u(1), ctx);
}

@buffer(offsets, array(0u, 5u))
@buffer(keys, array(10u, 2u, 9u, 10u, 0u))
@buffer(indices, array(3u, 1u, 0u, 2u, 4u))
@buffer(workspace, 5u, 99u)
@expects(true)
@setup(existing)
fn test_existing_stable(lane: u32) -> bool {
    return indices[0] == 4u && indices[1] == 2u && indices[2] == 3u && indices[3] == 1u
        && indices[4] == 0u;
}

@buffer(offsets, array(0u, 5u))
@buffer(keys, array(1u, 0u, 1u, 1u, 0u, 9u, 3u, 0u, 1u, 2u))
@buffer(indices, 5u, 88u)
@buffer(workspace, 5u, 99u)
@expects(true)
@setup(secondary)
@setup(primary)
fn test_composite(lane: u32) -> bool {
    return indices[0] == 4u && indices[1] == 1u && indices[2] == 2u && indices[3] == 0u
        && indices[4] == 3u;
}

fn alternate(ctx: WorkgroupContext) {
    for(var i = ctx.index; i < 2051u; i += WORKGROUP_SIZE) {
        seed[i] = i;
    }
}

@buffer(offsets, array(0u, 2051u))
@buffer(seed, 2051u, 0u)
@buffer(indices, 2051u, 88u)
@buffer(workspace, 2051u, 99u)
@buffer_view(keys, seed)
@expects(true)
@setup(alternate)
fn test_long(ctx: WorkgroupContext) -> bool {
    let parent = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[parent.first + ctx.index] = 123u + ctx.index;
    let s = SegmentSortStep(2051u, 1u, 0u, 0u, 1u, 1u, vec2u());
    segmented_radix_sort_indices(s, &offsets, &keys, &indices, &workspace, vec3u(), vec3u(1), ctx);
    storageBarrier();
    let saved = scratch[parent.first + ctx.index];
    let released = scratch_release(parent, ctx);
    for(var i = ctx.index; i < 2051u; i += WORKGROUP_SIZE) {
        let expected = select(i * 2u, 2u * (i - 1026u) + 1u, i >= 1026u);
        if indices[i] != expected {
            return false;
        }
    }
    return released && saved == 123u + ctx.index;
}

@buffer(offsets, array(0u, 2u))
@buffer(keys, array(1u, 0u))
@buffer(indices, 2u, 88u)
@buffer(workspace, 2u, 99u)
@expects(true)
fn test_shortfall(ctx: WorkgroupContext) -> bool {
    let parent = scratch_acquire(4u * WORKGROUP_SIZE, ctx);
    let s = SegmentSortStep(2u, 1u, 0u, 0u, 1u, 1u, vec2u());
    segmented_radix_sort_indices(s, &offsets, &keys, &indices, &workspace, vec3u(), vec3u(1), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let released = scratch_release(parent, ctx);
    return released && missing == WORKGROUP_SIZE && indices[0] == 88u && workspace[0] == 99u;
}

// The first two rows straddle the packing cutoff. Use descending high
// bits so that comparing the full word instead of the selected bits fails.

fn seed_generated(ctx: WorkgroupContext) {
    for(var i = ctx.index + 1u; i <= 64u; i += WORKGROUP_SIZE) {
        let pos = select(i - 1u, i - 32u, i >= 32u);
        let id = i;
        seed[id] = ((65u - i) << 16u) | (pos & 3u);
    }
}

fn packed_generated(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let rows = select(12u, 8u, WORKGROUP_SIZE == 1u);
    let step = SegmentSortStep(66u, rows, 1u, 0u, 2u, 1u, vec2u());
    segmented_radix_sort_indices(step, &offsets, &keys, &indices, &workspace, id, grid, ctx);
}

@buffer(offsets, array(999u, 1u, 32u, 64u, 64u, 65u, 65u, 65u, 65u, 65u, 65u, 65u, 65u, 65u))
@buffer(seed, 66u, 0u)
@buffer(indices, 66u, 88u)
@buffer(workspace, 66u, 99u)
@buffer_view(keys, seed)
@expects(true)
@setup(seed_generated)
@setup(packed_generated, 2, 2, 2)
fn test_packed_generated(ctx: WorkgroupContext) -> bool {
    for(var i = ctx.index + 1u; i < 64u; i += WORKGROUP_SIZE) {
        let base = select(1u, 32u, i >= 32u);
        let j = i - base;
        let pos = base + j / 8u + 4u * (j % 8u);
        if indices[i] != pos {
            return false;
        }
    }
    return indices[64] == 64u && indices[0] == 88u && indices[65] == 88u && workspace[0] == 99u
        && workspace[65] == 99u;
}

fn seed_supplied(ctx: WorkgroupContext) {
    for(var i = ctx.index + 1u; i <= 64u; i += WORKGROUP_SIZE) {
        let pos = select(i - 1u, i - 32u, i >= 32u);
        let id = 65u - i;
        seed[id] = ((65u - i) << 16u) | (pos & 3u);

        indices[i] = id;
    }
}

fn packed_supplied(
    ctx: WorkgroupContext,
    @builtin(workgroup_id) id: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let rows = select(12u, 8u, WORKGROUP_SIZE == 1u);
    let step = SegmentSortStep(66u, rows, 1u, 0u, 16u, 0u, vec2u());
    segmented_radix_sort_indices(step, &offsets, &keys, &indices, &workspace, id, grid, ctx);
}

@buffer(offsets, array(999u, 1u, 32u, 64u, 64u, 65u, 65u, 65u, 65u, 65u, 65u, 65u, 65u, 65u))
@buffer(seed, 66u, 0u)
@buffer(indices, 66u, 88u)
@buffer(workspace, 66u, 99u)
@buffer_view(keys, seed)
@expects(true)
@setup(seed_supplied)
@setup(packed_supplied, 2, 2, 2)
fn test_packed_supplied(ctx: WorkgroupContext) -> bool {
    for(var i = ctx.index + 1u; i < 64u; i += WORKGROUP_SIZE) {
        let base = select(1u, 32u, i >= 32u);
        let j = i - base;
        let pos = base + j / 8u + 4u * (j % 8u);
        if indices[i] != 65u - pos {
            return false;
        }
    }
    return indices[64] == 1u && indices[0] == 88u && indices[65] == 88u && workspace[0] == 99u
        && workspace[65] == 99u;
}

// 2,048 distinct IDs per row. A partial final digit, equal keys and
// odd/even pass counts all affect the expected transpose.

@buffer(offsets, array(0u, 2048u))
@buffer(seed, 2051u, 0u)
@buffer(indices, 2048u, 88u)
@buffer(workspace, 2048u, 99u)
@buffer_view(keys, seed)
@expects(true)
@setup(alternate)
fn test_partial_digit_5(ctx: WorkgroupContext) -> bool {
    let s = SegmentSortStep(2048u, 1u, 0u, 0u, 5u, 1u, vec2u());
    segmented_radix_sort_indices(s, &offsets, &keys, &indices, &workspace, vec3u(), vec3u(1), ctx);
    storageBarrier();
    let stride = 1u << 5u;
    let copies = 2048u / stride;
    for(var i = ctx.index; i < 2048u; i += WORKGROUP_SIZE) {
        let expected = (i % copies) * stride + i / copies;
        if indices[i] != expected {
            return false;
        }
    }
    return true;
}

@buffer(offsets, array(0u, 2048u))
@buffer(seed, 2051u, 0u)
@buffer(indices, 2048u, 88u)
@buffer(workspace, 2048u, 99u)
@buffer_view(keys, seed)
@expects(true)
@setup(alternate)
fn test_partial_digit_9(ctx: WorkgroupContext) -> bool {
    let s = SegmentSortStep(2048u, 1u, 0u, 0u, 9u, 1u, vec2u());
    segmented_radix_sort_indices(s, &offsets, &keys, &indices, &workspace, vec3u(), vec3u(1), ctx);
    storageBarrier();
    let stride = 1u << 9u;
    let copies = 2048u / stride;
    for(var i = ctx.index; i < 2048u; i += WORKGROUP_SIZE) {
        let expected = (i % copies) * stride + i / copies;
        if indices[i] != expected {
            return false;
        }
    }
    return true;
}

// Reverse the incoming order. Replace ID 1 with another copy of ID 0,
// and make IDs 0 and 256 tie after masking the high bits.
fn reverse_ids(ctx: WorkgroupContext) {
    for(var i = ctx.index; i < 257u; i += WORKGROUP_SIZE) {
        seed[i] = i;
        indices[i] = select(256u - i, 0u, i == 255u);
    }
}

@buffer(offsets, array(0u, 257u))
@buffer(seed, 257u, 0u)
@buffer(indices, 257u, 88u)
@buffer(workspace, 257u, 99u)
@buffer_view(keys, seed)
@expects(true)
@setup(reverse_ids)
fn test_radix_supplied(ctx: WorkgroupContext) -> bool {
    let s = SegmentSortStep(257u, 1u, 0u, 0u, 8u, 0u, vec2u());
    segmented_radix_sort_indices(s, &offsets, &keys, &indices, &workspace, vec3u(), vec3u(1), ctx);
    storageBarrier();
    for(var i = ctx.index + 3u; i < 257u; i += WORKGROUP_SIZE) {
        if indices[i] != i - 1u {
            return false;
        }
    }
    return indices[0] == 256u && indices[1] == 0u && indices[2] == 0u;
}

// One late bucket after a run of equal keys tests the ten-bit count limit.
// The third bit forces a partial pass through the same histogram.
fn seed_count_limit(lane: u32) {
    if lane == 0u {
        seed[0] = 1u;
        seed[arrayLength(&seed) - 1u] = 4u;
    }
}

@buffer(offsets, array(0u, 1023u))
@buffer(seed, 1023u, 0u)
@buffer(indices, 1023u, 88u)
@buffer(workspace, 1023u, 99u)
@buffer_view(keys, seed)
@expects(true)
@setup(seed_count_limit)
fn test_count_limit_1023(ctx: WorkgroupContext) -> bool {
    let s = SegmentSortStep(1023u, 1u, 0u, 0u, 3u, 1u, vec2u());
    segmented_radix_sort_indices(s, &offsets, &keys, &indices, &workspace, vec3u(), vec3u(1), ctx);
    storageBarrier();
    for(var i = ctx.index; i < 1023u; i += WORKGROUP_SIZE) {
        // The first pass puts ID 0 last. The final pass moves the
        // original last ID past it. Both passes affect the result.
        let expected = select((i + 1u) % 1022u, i, i == 1022u);
        if indices[i] != expected {
            return false;
        }
    }
    return true;
}

@buffer(offsets, array(0u, 1025u))
@buffer(seed, 1025u, 0u)
@buffer(indices, 1025u, 88u)
@buffer(workspace, 1025u, 99u)
@buffer_view(keys, seed)
@expects(true)
@setup(seed_count_limit)
fn test_count_limit_1025(ctx: WorkgroupContext) -> bool {
    let s = SegmentSortStep(1025u, 1u, 0u, 0u, 3u, 1u, vec2u());
    segmented_radix_sort_indices(s, &offsets, &keys, &indices, &workspace, vec3u(), vec3u(1), ctx);
    storageBarrier();
    for(var i = ctx.index; i < 1025u; i += WORKGROUP_SIZE) {
        // The first pass puts ID 0 last. The final pass moves the
        // original last ID past it. Both passes affect the result.
        let expected = select((i + 1u) % 1024u, i, i == 1024u);
        if indices[i] != expected {
            return false;
        }
    }
    return true;
}

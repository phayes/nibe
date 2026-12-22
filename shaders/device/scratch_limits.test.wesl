// Generated from src/shaders/device/scratch_limits.test.wesl.j2. Do not edit.
import workgroup::arena::{Allocation, allocation_ok};
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    SCRATCH_SIZE,
    scratch,
    scratch_acquire,
    scratch_max_missing,
    scratch_release
};
import nibe_gpu::device::by_key::{ReduceByKeyStep, reduce_by_key_u32};
import nibe_gpu::device::histogram::{HistogramStep, histogram_u32};
import nibe_gpu::device::raw::scan::RawScanStep;
import nibe_gpu::device::reduce::{ReduceStep, reduce_u32};
import nibe_gpu::device::runs::{RunLengthStep, run_length_encode};
import nibe_gpu::device::segments::{SegmentStep, segmented_reduce_u32, segmented_scan_u32};

// Start with an empty scratch buffer. All lanes must pass the same
// `free_words` value below `SCRATCH_SIZE`. This leaves that many 4-byte words
// free and marks each reserved word with a distinct value to catch overwrites.
fn hold_scratch_except(free_words: u32, ctx: WorkgroupContext) -> Allocation {
    let held = scratch_acquire(SCRATCH_SIZE - free_words, ctx);
    if allocation_ok(held) {
        for(var i = ctx.index; i < held.length; i += WORKGROUP_SIZE) {
            scratch[held.first + i] = 0x5a000000u + i;
        }
    }
    workgroupBarrier();
    return held;
}

// Each lane checks the words marked by the next lane, then all lanes release
// `held` together. A lane returns `true` only if those words are intact and
// both the reservation and release succeeded.
fn release_held_scratch(held: Allocation, ctx: WorkgroupContext) -> bool {
    workgroupBarrier();
    var intact = allocation_ok(held);
    if intact {
        for(var i = (ctx.index + 1u) % WORKGROUP_SIZE; i < held.length; i += WORKGROUP_SIZE) {
            intact = intact && scratch[held.first + i] == 0x5a000000u + i;
        }
    }
    let released = scratch_release(held, ctx);
    return released && intact;
}

// Each test leaves just enough ordinary scratch for the operation or one
// 4-byte word less. With enough space, check the result and expect no
// shortfall. Otherwise, discard the result and expect one missing word.
// In both cases, check that the caller's scratch is intact and the word
// immediately after the output still holds `99`.

@group(1) @binding(0)
var<storage, read> values: array<u32>;
@group(1) @binding(1)
var<storage, read> rows: array<u32>;
@group(1) @binding(2)
var<storage, read_write> data: array<u32>;
@group(1) @binding(3)
var<storage, read_write> counts: array<atomic<u32>>;

fn scalar_words() -> u32 {
    return WORKGROUP_SIZE;
}

// The device reduction APIs specify two words per lane. A sum uses just
// one. A minimum or maximum uses both because the reduction finds the
// smallest and largest values together.
fn pair_words() -> u32 {
    return 2u * WORKGROUP_SIZE;
}

// Finding the smallest or largest value and its index uses two words per
// lane. With subgroups enabled, workgroups above 256 lanes use just one.
fn index_words() -> u32 {
    @if(subgroups) {
        if WORKGROUP_SIZE > 256u {
            return WORKGROUP_SIZE;
        }
    }
    return 2u * WORKGROUP_SIZE;
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_reduce_sum_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(scalar_words(), ctx);
    reduce_u32(ReduceStep(3u, 0u, 0u, 0u), &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 18u && data[1] == 0u;

    return vec4<bool>(missing == 0u, kept, data[2] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_reduce_sum_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(scalar_words() - 1u, ctx);
    reduce_u32(ReduceStep(3u, 0u, 0u, 0u), &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[2] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_segmented_reduce_sum_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(scalar_words(), ctx);
    segmented_reduce_u32(
        SegmentStep(3u, 1u, 0u, 0u),
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 18u && data[1] == 0u;

    return vec4<bool>(missing == 0u, kept, data[2] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_segmented_reduce_sum_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(scalar_words() - 1u, ctx);
    segmented_reduce_u32(
        SegmentStep(3u, 1u, 0u, 0u),
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[2] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(
    data,
    array(1u, 99u, 99u, 99u, 99u, 0u, 3u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u),
)
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_reduce_by_key_sum_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(scalar_words(), ctx);
    reduce_by_key_u32(
        ReduceByKeyStep(
            RunLengthStep(RawScanStep(), 3u, 1u, 0u, 0u, 5u, 9u, 0u, 0u),
            12u,
            0u,
            1u,
            1u,
        ),
        3u,
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[12] == 18u && data[13] == 0u;

    return vec4<bool>(missing == 0u, kept, data[14] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(
    data,
    array(1u, 99u, 99u, 99u, 99u, 0u, 3u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u),
)
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_reduce_by_key_sum_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(scalar_words() - 1u, ctx);
    reduce_by_key_u32(
        ReduceByKeyStep(
            RunLengthStep(RawScanStep(), 3u, 1u, 0u, 0u, 5u, 9u, 0u, 0u),
            12u,
            0u,
            1u,
            1u,
        ),
        3u,
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[14] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_reduce_min_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(pair_words(), ctx);
    reduce_u32(ReduceStep(3u, 0u, 0u, 1u), &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 2u && data[1] == 0u;

    return vec4<bool>(missing == 0u, kept, data[2] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_reduce_min_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(pair_words() - 1u, ctx);
    reduce_u32(ReduceStep(3u, 0u, 0u, 1u), &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[2] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_segmented_reduce_min_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(pair_words(), ctx);
    segmented_reduce_u32(
        SegmentStep(3u, 1u, 0u, 1u),
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 2u && data[1] == 0u;

    return vec4<bool>(missing == 0u, kept, data[2] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_segmented_reduce_min_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(pair_words() - 1u, ctx);
    segmented_reduce_u32(
        SegmentStep(3u, 1u, 0u, 1u),
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[2] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(
    data,
    array(1u, 99u, 99u, 99u, 99u, 0u, 3u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u),
)
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_reduce_by_key_min_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(pair_words(), ctx);
    reduce_by_key_u32(
        ReduceByKeyStep(
            RunLengthStep(RawScanStep(), 3u, 1u, 0u, 0u, 5u, 9u, 0u, 0u),
            12u,
            1u,
            1u,
            1u,
        ),
        3u,
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[12] == 2u && data[13] == 0u;

    return vec4<bool>(missing == 0u, kept, data[14] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(
    data,
    array(1u, 99u, 99u, 99u, 99u, 0u, 3u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u),
)
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_reduce_by_key_min_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(pair_words() - 1u, ctx);
    reduce_by_key_u32(
        ReduceByKeyStep(
            RunLengthStep(RawScanStep(), 3u, 1u, 0u, 0u, 5u, 9u, 0u, 0u),
            12u,
            1u,
            1u,
            1u,
        ),
        3u,
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[14] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_reduce_max_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(pair_words(), ctx);
    reduce_u32(ReduceStep(3u, 0u, 0u, 2u), &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 9u && data[1] == 0u;

    return vec4<bool>(missing == 0u, kept, data[2] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_reduce_max_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(pair_words() - 1u, ctx);
    reduce_u32(ReduceStep(3u, 0u, 0u, 2u), &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[2] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_segmented_reduce_max_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(pair_words(), ctx);
    segmented_reduce_u32(
        SegmentStep(3u, 1u, 0u, 2u),
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 9u && data[1] == 0u;

    return vec4<bool>(missing == 0u, kept, data[2] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_segmented_reduce_max_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(pair_words() - 1u, ctx);
    segmented_reduce_u32(
        SegmentStep(3u, 1u, 0u, 2u),
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[2] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(
    data,
    array(1u, 99u, 99u, 99u, 99u, 0u, 3u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u),
)
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_reduce_by_key_max_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(pair_words(), ctx);
    reduce_by_key_u32(
        ReduceByKeyStep(
            RunLengthStep(RawScanStep(), 3u, 1u, 0u, 0u, 5u, 9u, 0u, 0u),
            12u,
            2u,
            1u,
            1u,
        ),
        3u,
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[12] == 9u && data[13] == 0u;

    return vec4<bool>(missing == 0u, kept, data[14] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(
    data,
    array(1u, 99u, 99u, 99u, 99u, 0u, 3u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u),
)
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_reduce_by_key_max_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(pair_words() - 1u, ctx);
    reduce_by_key_u32(
        ReduceByKeyStep(
            RunLengthStep(RawScanStep(), 3u, 1u, 0u, 0u, 5u, 9u, 0u, 0u),
            12u,
            2u,
            1u,
            1u,
        ),
        3u,
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[14] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_reduce_bounds_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(pair_words(), ctx);
    reduce_u32(ReduceStep(3u, 0u, 0u, 3u), &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 2u && data[1] == 9u;

    return vec4<bool>(missing == 0u, kept, data[2] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_reduce_bounds_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(pair_words() - 1u, ctx);
    reduce_u32(ReduceStep(3u, 0u, 0u, 3u), &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[2] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_segmented_reduce_bounds_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(pair_words(), ctx);
    segmented_reduce_u32(
        SegmentStep(3u, 1u, 0u, 3u),
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 2u && data[1] == 9u;

    return vec4<bool>(missing == 0u, kept, data[2] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_segmented_reduce_bounds_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(pair_words() - 1u, ctx);
    segmented_reduce_u32(
        SegmentStep(3u, 1u, 0u, 3u),
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[2] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(
    data,
    array(1u, 99u, 99u, 99u, 99u, 0u, 3u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u),
)
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_reduce_by_key_bounds_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(pair_words(), ctx);
    reduce_by_key_u32(
        ReduceByKeyStep(
            RunLengthStep(RawScanStep(), 3u, 1u, 0u, 0u, 5u, 9u, 0u, 0u),
            12u,
            3u,
            1u,
            1u,
        ),
        3u,
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[12] == 2u && data[13] == 9u;

    return vec4<bool>(missing == 0u, kept, data[14] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(
    data,
    array(1u, 99u, 99u, 99u, 99u, 0u, 3u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u),
)
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_reduce_by_key_bounds_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(pair_words() - 1u, ctx);
    reduce_by_key_u32(
        ReduceByKeyStep(
            RunLengthStep(RawScanStep(), 3u, 1u, 0u, 0u, 5u, 9u, 0u, 0u),
            12u,
            3u,
            1u,
            1u,
        ),
        3u,
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[14] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_reduce_argmin_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(index_words(), ctx);
    reduce_u32(ReduceStep(3u, 0u, 0u, 4u), &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 2u && data[1] == 1u;

    return vec4<bool>(missing == 0u, kept, data[2] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_reduce_argmin_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(index_words() - 1u, ctx);
    reduce_u32(ReduceStep(3u, 0u, 0u, 4u), &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[2] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_segmented_reduce_argmin_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(index_words(), ctx);
    segmented_reduce_u32(
        SegmentStep(3u, 1u, 0u, 4u),
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 2u && data[1] == 1u;

    return vec4<bool>(missing == 0u, kept, data[2] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_segmented_reduce_argmin_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(index_words() - 1u, ctx);
    segmented_reduce_u32(
        SegmentStep(3u, 1u, 0u, 4u),
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[2] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(
    data,
    array(1u, 99u, 99u, 99u, 99u, 0u, 3u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u),
)
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_reduce_by_key_argmin_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(index_words(), ctx);
    reduce_by_key_u32(
        ReduceByKeyStep(
            RunLengthStep(RawScanStep(), 3u, 1u, 0u, 0u, 5u, 9u, 0u, 0u),
            12u,
            4u,
            1u,
            1u,
        ),
        3u,
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[12] == 2u && data[13] == 1u;

    return vec4<bool>(missing == 0u, kept, data[14] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(
    data,
    array(1u, 99u, 99u, 99u, 99u, 0u, 3u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u),
)
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_reduce_by_key_argmin_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(index_words() - 1u, ctx);
    reduce_by_key_u32(
        ReduceByKeyStep(
            RunLengthStep(RawScanStep(), 3u, 1u, 0u, 0u, 5u, 9u, 0u, 0u),
            12u,
            4u,
            1u,
            1u,
        ),
        3u,
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[14] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_reduce_argmax_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(index_words(), ctx);
    reduce_u32(ReduceStep(3u, 0u, 0u, 5u), &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 9u && data[1] == 2u;

    return vec4<bool>(missing == 0u, kept, data[2] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_reduce_argmax_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(index_words() - 1u, ctx);
    reduce_u32(ReduceStep(3u, 0u, 0u, 5u), &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[2] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_segmented_reduce_argmax_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(index_words(), ctx);
    segmented_reduce_u32(
        SegmentStep(3u, 1u, 0u, 5u),
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 9u && data[1] == 2u;

    return vec4<bool>(missing == 0u, kept, data[2] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_segmented_reduce_argmax_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(index_words() - 1u, ctx);
    segmented_reduce_u32(
        SegmentStep(3u, 1u, 0u, 5u),
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[2] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(
    data,
    array(1u, 99u, 99u, 99u, 99u, 0u, 3u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u),
)
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_reduce_by_key_argmax_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(index_words(), ctx);
    reduce_by_key_u32(
        ReduceByKeyStep(
            RunLengthStep(RawScanStep(), 3u, 1u, 0u, 0u, 5u, 9u, 0u, 0u),
            12u,
            5u,
            1u,
            1u,
        ),
        3u,
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[12] == 9u && data[13] == 2u;

    return vec4<bool>(missing == 0u, kept, data[14] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(
    data,
    array(1u, 99u, 99u, 99u, 99u, 0u, 3u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u, 99u),
)
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_reduce_by_key_argmax_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(index_words() - 1u, ctx);
    reduce_by_key_u32(
        ReduceByKeyStep(
            RunLengthStep(RawScanStep(), 3u, 1u, 0u, 0u, 5u, 9u, 0u, 0u),
            12u,
            5u,
            1u,
            1u,
        ),
        3u,
        &rows,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[14] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_segmented_scan_sum_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(scalar_words(), ctx);
    segmented_scan_u32(SegmentStep(3u, 1u, 0u, 0u), &rows, &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 7u && data[1] == 9u && data[2] == 18u;

    return vec4<bool>(missing == 0u, kept, data[3] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_segmented_scan_sum_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(scalar_words() - 1u, ctx);
    segmented_scan_u32(SegmentStep(3u, 1u, 0u, 0u), &rows, &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[3] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_segmented_scan_min_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(scalar_words(), ctx);
    segmented_scan_u32(SegmentStep(3u, 1u, 0u, 1u), &rows, &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 7u && data[1] == 2u && data[2] == 2u;

    return vec4<bool>(missing == 0u, kept, data[3] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_segmented_scan_min_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(scalar_words() - 1u, ctx);
    segmented_scan_u32(SegmentStep(3u, 1u, 0u, 1u), &rows, &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[3] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_segmented_scan_max_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(scalar_words(), ctx);
    segmented_scan_u32(SegmentStep(3u, 1u, 0u, 2u), &rows, &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 7u && data[1] == 7u && data[2] == 9u;

    return vec4<bool>(missing == 0u, kept, data[3] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 99u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_segmented_scan_max_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(scalar_words() - 1u, ctx);
    segmented_scan_u32(SegmentStep(3u, 1u, 0u, 2u), &rows, &values, &data, vec3u(), vec3u(1u), ctx);
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[3] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 1u, 0u, 1u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_run_length_encode_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(scalar_words(), ctx);
    run_length_encode(
        RunLengthStep(RawScanStep(3u, 1u, 4u, 1u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u),
        3u,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[1] == 1u && data[2] == 1u && data[3] == 2u && data[4] == 2u;

    return vec4<bool>(missing == 0u, kept, data[5] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(99u, 1u, 0u, 1u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_run_length_encode_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(scalar_words() - 1u, ctx);
    run_length_encode(
        RunLengthStep(RawScanStep(3u, 1u, 4u, 1u), 0u, 0u, 0u, 0u, 0u, 0u, 0u, 0u),
        3u,
        &values,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[5] == 99u);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(2u, 0u, 5u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec4<bool>(true))
fn test_histogram_exact_scratch(ctx: WorkgroupContext) -> vec4<bool> {
    let held = hold_scratch_except(scalar_words(), ctx);
    histogram_u32(
        HistogramStep(RawScanStep(3u, 0u, 3u, 1u), 0u, 0u, 0u, 0u),
        0u,
        &values,
        &counts,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    let correct = data[0] == 0u && data[1] == 2u && data[2] == 2u && data[3] == 7u;

    return vec4<bool>(missing == 0u, kept, data[4] == 99u, correct);
}

@buffer(values, array(7u, 2u, 9u))
@buffer(rows, array(0u, 3u, 3u))
@buffer(data, array(2u, 0u, 5u, 99u, 99u))
@buffer(counts, 1u, 0u)
@expects(vec3<bool>(true))
fn test_histogram_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let held = hold_scratch_except(scalar_words() - 1u, ctx);
    histogram_u32(
        HistogramStep(RawScanStep(3u, 0u, 3u, 1u), 0u, 0u, 0u, 0u),
        0u,
        &values,
        &counts,
        &data,
        vec3u(),
        vec3u(1u),
        ctx,
    );
    storageBarrier();
    let missing = scratch_max_missing(ctx);
    let kept = release_held_scratch(held, ctx);

    return vec3<bool>(missing == 1u, kept, data[4] == 99u);
}

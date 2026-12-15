// Generated from src/shaders/device/raw/compact.wesl.j2. Do not edit.
//! Select or partition indices in a single read-write word array.
//! Use `CompactPlan` with an arena layout and the
//! [same schedule](device.md#module-devicecompact) as for separate buffers.
//! Give the flags, output and workspace disjoint regions. All offsets
//! count words from the start of `arena`. IDs are relative to the flags.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::device::compact::CompactStep;
//! import nibe_gpu::device::raw::compact::compact_indices;
//!
//! @group(0) @binding(0) var<uniform> step: CompactStep;
//! @group(0) @binding(1) var<storage, read_write> arena: array<u32>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn compact(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
//!            @builtin(num_workgroups) grid: vec3u) {
//!     compact_indices(step, &arena, id, grid, ctx);
//! }
//! ```
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::dispatch::linear_invocation_index;
import nibe_gpu::device::compact::{CompactStep, compact_position};

/// Writes the input indices with nonzero flags, in order. In selection
/// mode the unused output tail stays untouched. In partition mode all
/// remaining indices follow, in order. The workspace header reports the
/// selected count and indirect grid even for an empty input.
///
/// Compute only. Follow the module schedule. All lanes call in uniform
/// control flow with the same uniform `step` and unchanged entry-point
/// builtins and context. Reserve `count` words each for immutable flags
/// and output indices and the `CompactPlan` workspace. Keep the regions
/// disjoint and their exclusive ends within the bindings and `u32`.
/// Requires `WORKGROUP_SIZE` free ordinary scratch words and 48 additional
/// workgroup bytes with subgroups. Exhaustion records the shortfall.
/// Discard the result if any group reports nonzero `scratch_max_missing(ctx)`.
public fn compact_indices(
    step: CompactStep,
    arena: ptr<storage, array<u32>, read_write>,
    group: vec3u,
    groups: vec3u,
    ctx: WorkgroupContext,
) {
    let i = linear_invocation_index(group, groups, ctx.index, WORKGROUP_SIZE);
    let keep = i < step.count && (*arena)[step.flags + i] != 0u;
    let pos = compact_position(step, keep, arena, group, groups, ctx);
    if pos.write_item {
        (*arena)[step.indices + pos.destination] = pos.index;
    }
}

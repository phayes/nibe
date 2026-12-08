public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;
public import nibe_gpu::workgroup::scratch::{SCRATCH_SIZE, ATOMIC_SCRATCH_SIZE};
import nibe_gpu::workgroup::context::WorkgroupContext;
import nibe_gpu::workgroup::arena::{Arena, ARENA_EXHAUSTED};
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::arena::{arena_init, arena_acquire, arena_release, arena_max_missing, arena_report_exhaustion};
import nibe_gpu::workgroup::scratch::{scratch_acquire, scratch_release, atomic_scratch_acquire, atomic_scratch_release, scratch_max_missing, atomic_scratch_max_missing};
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::scratch::{scratch_report_exhaustion, atomic_scratch_report_exhaustion};
import nibe_gpu::collectives::reduce::reduce_sum_u32;

public override CUSTOM_CAPACITY: u32 = 5u;
var<workgroup> custom: Arena;

struct Results {
    ordinary_missing: atomic<u32>,
    atomic_missing: atomic<u32>,
    custom_missing: atomic<u32>,
    values: array<u32, 4>,
}
@group(0) @binding(0) var<storage, read_write> results: Results;

// Dispatch exactly four workgroups. Custom claims exercise metadata only;
// applications would also declare an array of CUSTOM_CAPACITY elements.
@if(unrestricted_pointer_parameters)
@compute @workgroup_size(WORKGROUP_SIZE)
fn main(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u) {
    let parent = scratch_acquire(group.x + 1u, ctx);
    let total = reduce_sum_u32(1u, ctx);
    if parent != ARENA_EXHAUSTED { scratch_release(parent, ctx); }

    let atomic_region = atomic_scratch_acquire(3u + 2u * group.x, ctx);
    if atomic_region != ARENA_EXHAUSTED { atomic_scratch_release(atomic_region, ctx); }

    arena_init(&custom, CUSTOM_CAPACITY, 0u, ctx);
    let custom_parent = arena_acquire(&custom, 2u, ctx);
    let custom_child = arena_acquire(&custom, group.x + 4u, ctx);
    if custom_child != ARENA_EXHAUSTED { arena_release(&custom, custom_child, ctx); }
    if custom_parent != ARENA_EXHAUSTED { arena_release(&custom, custom_parent, ctx); }

    let ordinary_missing = scratch_max_missing(ctx);
    let atomic_missing = atomic_scratch_max_missing(ctx);
    let custom_missing = arena_max_missing(&custom, ctx);
    if ctx.index == 0u {
        results.values[group.x] = 999u;
        if ordinary_missing == 0u && atomic_missing == 0u && custom_missing == 0u {
            results.values[group.x] = total + group.x;
        }
    }
    scratch_report_exhaustion(&results.ordinary_missing, ctx);
    atomic_scratch_report_exhaustion(&results.atomic_missing, ctx);
    arena_report_exhaustion(&custom, &results.custom_missing, ctx);
    // Repeating a report must be harmless and must not clear the local value.
    scratch_report_exhaustion(&results.ordinary_missing, ctx);
    atomic_scratch_report_exhaustion(&results.atomic_missing, ctx);
    arena_report_exhaustion(&custom, &results.custom_missing, ctx);
    let retained = vec3u(scratch_max_missing(ctx), atomic_scratch_max_missing(ctx), arena_max_missing(&custom, ctx));
    if ctx.index == 0u && any(retained != vec3u(ordinary_missing, atomic_missing, custom_missing)) {
        results.values[group.x] = 777u;
    }
}

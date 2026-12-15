# Stream compaction

After culling, you have one flag per object. How do you launch the next
pass on just the visible objects, in the order they appeared?

| Object ID | 0 | 1 | 2 | 3 | 4 |
| --- | ---: | ---: | ---: | ---: | ---: |
| Flag | 0 | 7 | 0 | 1 | 1 |

- **Select** writes `[1, 3, 4]`. Any nonzero flag is a match. The last two
  output slots keep their previous contents.
- **Partition** writes `[1, 3, 4, 0, 2]`. Both groups keep their input order.

Both operations leave the flags alone and write a count of three plus the
grid for processing those three matches. The GPU can use it immediately.

## Plan for the input length

```rust,ignore
use nibe_gpu::plan::CompactPlan;
use workgroup::config::WorkgroupConfig;

let plan = CompactPlan::select(1_000_000, 256)?;
let config = WorkgroupConfig::linear(plan.lanes())
    .with_scratch_words(plan.scratch_words());
```

```ts
import { CompactPlan } from "nibe_gpu";
import { WorkgroupConfig } from "workgroup";

const plan = CompactPlan.select(1_000_000, 256);
const config = WorkgroupConfig.linear(plan.lanes)
  .withScratchWords(plan.scratchWords);
```

Use `CompactPlan::partition` or `CompactPlan.partition` to keep both
groups. The bindings, shader and dispatch loop are the same. Supply the
[workgroup configuration](../workgroup.md) as pipeline constants.
Use a [compiler with storage pointer support](../workgroup.md#compiler-support).

## Bind once and dispatch in order

| Binding | Prepare on the host |
| --- | --- |
| 0 | Upload `plan.parameters()` (TypeScript `plan.parameters`). Bind a 48-byte uniform range with dynamic offsets. |
| 1 | Read-only flags. Allow four bytes per input. |
| 2 | Read-write output indices. Reserve four bytes per input even if few items match. |
| 3 | Read-write workspace. Reserve `plan.workspace_bytes()` (TypeScript `plan.workspaceBytes`). Include indirect usage for the next pass. |

Keep all regions disjoint. No clearing is needed. For zero items bind at
least one word per empty array. Still dispatch the plan so it clears the
count and grid. An old count would launch work on stale IDs.

```wesl
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::compact::{CompactStep, compact_indices};

@group(0) @binding(0) var<uniform> step: CompactStep;
@group(0) @binding(1) var<storage, read> flags: array<u32>;
@group(0) @binding(2) var<storage, read_write> indices: array<u32>;
@group(0) @binding(3) var<storage, read_write> workspace: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn compact(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
           @builtin(num_workgroups) grid: vec3u) {
    compact_indices(step, &flags, &indices, &workspace, id, grid, ctx);
}
```

Upload the uniform buffer once, then keep the pipeline and storage bindings
fixed while you step through the plan.

```rust,ignore
pass.set_pipeline(&pipeline);
for step in plan.dispatches() {
    pass.set_bind_group(0, &bindings, &[step.parameter_offset]);
    let [x, y, z] = step.workgroups;
    pass.dispatch_workgroups(x, y, z);
}
```

```ts
pass.setPipeline(pipeline);
for (const step of plan.dispatches) {
  pass.setBindGroup(0, bindings, [step.parameterOffset]);
  pass.dispatchWorkgroups(...step.workgroups);
}
```

Each dispatch selects a 48-byte record in a 256-byte slot. One workgroup
can finish in a single dispatch. A million inputs at 256 lanes use 3,907
blocks. Count each block, [scan](scan.md) those counts in three dispatches,
then scatter. The five dispatches share 15,656 bytes of workspace.

The plan needs one free ordinary scratch word per lane. Add any allocations
held across the call. If any group reports scratch exhaustion, discard the
output and header. The first group clears the header if it runs out of scratch
in the final dispatch. It cannot see failures in other groups or earlier
dispatches. Reserve the full required capacity throughout before using
the grid without a readback.

## Continue on the GPU

The first four workspace words hold `[selected_count, x, y, z]`. The grid
covers the selected prefix, even for partition. With no matches all four
words are zero. The remainder of the workspace can now be reused.

Bind the selected IDs and count for reading in the next pipeline. Switch
away from the writable compaction bindings. With the workspace bound at
byte zero, launch the consumer using the three grid words.

```rust,ignore
pass.set_pipeline(&consumer);
pass.set_bind_group(0, &consumer_bindings, &[]);
pass.dispatch_workgroups_indirect(&workspace, plan.indirect_offset());
```

```ts
pass.setPipeline(consumer);
pass.setBindGroup(0, consumerBindings);
pass.dispatchWorkgroupsIndirect(workspace, plan.indirectOffset);
```

For a binding at a nonzero byte offset add it to `indirect_offset()` and
`count_offset()` (TypeScript `indirectOffset` and `countOffset`).
The consumer should compute its position with
[`linear_invocation_index`](../lib/dispatch.md#dispatch--fn-linear_invocation_index)
and skip positions at or beyond the selected count. Large grids spill
into y and z and the last group can be partial.

By default both pipelines use the same workgroup size. For a 64-lane
consumer set `consumer_lanes: Some(64)` in `CompactOptions` or use
`new CompactPlan(count, lanes, { consumerLanes: 64 })`. The planner
checks that even an all-selected input fits the grid limits.

## Filter records directly

A predicate can select arbitrary payloads without a flags buffer or a
separate gather. Here the fourth component is opacity. Use the selection
plan with one 16-byte `vec4f` per input and per output slot. Check both
binding sizes against your device limits yourself because the planner
sizes the standard four-byte flags and indices.

```wesl
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::compact::{CompactStep, compact_position};
import nibe_gpu::dispatch::linear_invocation_index;

@group(0) @binding(0) var<uniform> step: CompactStep;
@group(0) @binding(1) var<storage, read> samples: array<vec4f>;
@group(0) @binding(2) var<storage, read_write> visible: array<vec4f>;
@group(0) @binding(3) var<storage, read_write> workspace: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn compact_samples(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
                   @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(id, grid, ctx.index, WORKGROUP_SIZE);
    let keep = i < step.count && samples[i].w > 0.5;
    let pos = compact_position(step, keep, &workspace, id, grid, ctx);
    if pos.write_item {
        visible[pos.destination] = samples[pos.index];
    }
}
```

Keep the samples unchanged through all dispatches. For a multi-block input
the shader evaluates the predicate twice per item, once to count and once
to place. A different answer can cause overlapping writes. Materialize
flags first for expensive or changing predicates. Every lane calls
`compact_position`, including lanes without input. Only the final
dispatch returns writable slots.

## Share one arena

For 100 flags starting at word 0, put the output at word 100 and workspace
at word 200. Pass `CompactLayout::Arena { flags: 0, indices: 100, workspace: 200 }`
or `layout: { flags: 0, indices: 100, workspace: 200 }` and use
[the raw shader](../lib/device.md#module-devicerawcompact). Allocate 800
bytes plus the workspace size. The selected count is at byte 800 and
the indirect grid starts at byte 804. Output IDs start at zero relative
to the input region. Use a separate buffer for any writable consumer
output when the arena also supplies indirect arguments.

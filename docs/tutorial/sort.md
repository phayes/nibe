# Stable radix sort on the GPU

Suppose a buffer holds four triangles. You want to visit nearby triangles
together. Give each triangle a Morton key, then sort the **indices**.
The triangle data stays put.

| | First | Second | Third | Fourth |
| --- | ---: | ---: | ---: | ---: |
| Input keys | 8 | 2 | 8 | 3 |
| Output indices | 1 | 3 | 0 | 2 |
| Keys in visit order | 2 | 3 | 8 | 8 |

Triangle 0 still comes before triangle 2. This holds for equal keys anywhere
in the input, even across workgroups. To sort only one workgroup, see
[workgroup sorting](../lib/collectives.md#module-collectivessort).

## 1. Plan once

Choose the number of items and lanes per workgroup. The short constructor
compares all 32 bits of each unsigned key. You can reuse the plan for new
keys of the same shape.

```rust,ignore
use nibe_gpu::plan::SortPlan;
use workgroup::config::WorkgroupConfig;

let plan = SortPlan::u32(1_000_000, 256)?;
let config = WorkgroupConfig::linear(plan.lanes())
    .with_scratch_words(plan.scratch_words())
    .with_atomic_scratch_words(plan.atomic_scratch_words());
```

```ts
import { SortPlan } from "nibe_gpu";
import { WorkgroupConfig } from "workgroup";

const plan = SortPlan.u32(1_000_000, 256);
const config = WorkgroupConfig.linear(plan.lanes)
  .withScratchWords(plan.scratchWords)
  .withAtomicScratchWords(plan.atomicScratchWords);
```

Use the [workgroup configuration](../workgroup.md) for pipeline constants.
At 256 lanes the sort needs 256 free ordinary and 128 free atomic scratch
words. Add any scratch you hold across the call. If either arena reports
exhaustion, discard the result and restore any supplied indices before retrying.

## 2. Bind four buffers

| Binding | Contents for one million keys |
| --- | --- |
| 0 | Upload `plan.parameters()` (TypeScript `plan.parameters`) once. Bind a **48-byte** uniform range with dynamic offsets. |
| 1 | Read-only storage, 4,000,000 bytes of unsigned keys. |
| 2 | Read-write storage, 4,000,000 bytes for the sorted indices. No initialization needed. |
| 3 | Read-write storage, `plan.workspace_bytes()` (TypeScript `plan.workspaceBytes`). No initialization needed. |

Use `plan.index_binding_bytes()` (TypeScript `plan.indexBindingBytes`)
to size the binding holding the result. It includes a GPU count if present.
In arena mode it sizes the entire arena.

Keep the buffers disjoint and the keys unchanged until the sort finishes.
Each element is one four-byte word. An empty sort writes no indices.
Bind at least one word for each empty storage array and still reserve the
reported workspace.

Use this [entry point](https://github.com/phayes/nibe/blob/master/tests/shaders/device_sort.wesl)
for every dispatch. The compiler must support
[storage pointer parameters](../workgroup.md#compiler-support).

```wesl
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::sort::{SortStep, radix_sort_indices};

@group(0) @binding(0) var<uniform> step: SortStep;
@group(0) @binding(1) var<storage, read> keys: array<u32>;
@group(0) @binding(2) var<storage, read_write> indices: array<u32>;
@group(0) @binding(3) var<storage, read_write> workspace: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn sort_indices(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
                @builtin(num_workgroups) grid: vec3u) {
    radix_sort_indices(step, &keys, &indices, &workspace, id, grid, ctx);
}
```

## 3. Record the dispatches

Keep the pipeline and bindings. Change only the uniform offset and grid.
Every dispatch depends on storage writes from the preceding dispatch.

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

The [radix schedule](../lib/device.md#module-devicesort) counts a four-bit
digit, scans the counts, then scatters IDs. A million items at 256 lanes
need 3,907 blocks. The 62,512 histogram words take three scan dispatches,
so a 32-bit sort takes 8 × (1 + 3 + 1) = 40 dispatches. The final IDs
always land in binding 2. The temporary storage can now be reused.

## 4. Use the result

For [BVH construction](bvh.md), save `keys[i] = items[i].key` when
creating the `BvhItem` array. In a later dispatch gather into a distinct
array with `ordered[i] = items[indices[i]]` for each live position.
Build from `ordered`. The item keeps its original object ID.

## Sort several columns

List columns in the order you would compare them, **primary first**.
For 100 triangles, store 100 mesh IDs followed by 100 Morton codes.
Compare the low five bits of the mesh ID, then the low 30 bits of the
Morton code. High bits are ignored, even in a partial four-bit digit.

```rust,ignore
use nibe_gpu::plan::{SortKey, SortOptions, SortPlan};

let plan = SortPlan::new(100, 64, SortOptions {
    keys: &[SortKey { offset: 0, bits: 5 }, SortKey { offset: 100, bits: 30 }],
    ..Default::default()
})?;
```

```ts
const plan = new SortPlan(100, 64, {
  keys: [{ offset: 0, bits: 5 }, { offset: 100, bits: 30 }],
});
```

Supply one to four disjoint columns. Each needs one word per possible ID.
The planner visits the least significant column first so a later stable
pass preserves the ordering of ties.

## Sort a GPU-produced list

For a capacity of 100, put the live count in `indices[100]` and reserve
101 words for binding 2. Pass `count_at: Some(100)` in Rust or `countAt: 100`
in TypeScript. Only the first `min(count, 100)` positions participate.
The tail and count stay unchanged. The plan still covers capacity.

Set `existing_indices: true` or `existingIndices: true` to sort a list
already in binding 2. Each ID must be below capacity. For the opening
example, the input list `[2, 0, 3]` becomes `[3, 2, 0]`. The two equal
keys keep their **list** order. Repeated IDs are allowed.

To keep everything in one array, use
[the arena entry point](../lib/device.md#module-devicerawsort) with
`SortLayout::Arena { indices: 100, workspace: 201 }` or
`layout: { indices: 100, workspace: 201 }`. With one column at word 0
and capacity 100, the count can live at word 200. All offsets are absolute
word indices. Allocate `201 × 4` bytes plus the reported workspace size.

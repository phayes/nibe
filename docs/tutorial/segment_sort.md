# Segmented radix sort

Sort samples by distance within each path. Two paths can have
overlapping distance ranges. A global sort would mix their samples.
Use the [same offsets as segmented scans](segments.md) and keep the
original distance array intact.

| Path | Positions | Distances | Sorted IDs |
| --- | --- | --- | --- |
| 0 | 0..3 | 9, 2, 2 | 1, 2, 0 |
| 1 | 3..3 | empty | |
| 2 | 3..5 | 7, 1 | 4, 3 |

Use offsets `[0, 3, 3, 5]`. The result `[1, 2, 0, 4, 3]` gives absolute
indices. Iterate between the original row offsets and gather payloads
with `payload[indices[i]]`. The two samples at distance 2 stay in order.

```rust,ignore
use nibe_gpu::plan::SegmentSortPlan;
let plan = SegmentSortPlan::u32(5, 3, 64)?;
```

```ts
import { SegmentSortPlan } from "nibe_gpu";
const plan = SegmentSortPlan.u32(5, 3, 64);
```

## Dispatch

The arguments are capacity, number of rows and workgroup width.
Supply one more offset than rows. Keep offsets nondecreasing and at
most capacity. If the first is positive or the last is below capacity,
the outer positions of the index list remain untouched. To read a
table embedded in a larger buffer, set `first` in `SegmentSortOptions`
to the table's word offset. The planner checks sizes. The caller
is responsible for values stored on the GPU.

```wesl
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::segment_sort::{SegmentSortStep, segmented_radix_sort_indices};

@group(0) @binding(0) var<uniform> step: SegmentSortStep;
@group(0) @binding(1) var<storage, read> offsets: array<u32>;
@group(0) @binding(2) var<storage, read> keys: array<u32>;
@group(0) @binding(3) var<storage, read_write> indices: array<u32>;
@group(0) @binding(4) var<storage, read_write> workspace: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn sort_rows(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
             @builtin(num_workgroups) grid: vec3u) {
    segmented_radix_sort_indices(step, &offsets, &keys, &indices,
                                 &workspace, id, grid, ctx);
}
```

| Binding | Resource | Size in this example |
| --- | --- | --- |
| 0 | Dynamic uniform | 32 bytes |
| 1 | Read-only row offsets | 16 bytes |
| 2 | Read-only unsigned keys | 20 bytes |
| 3 | Index list, read-write | 20 bytes |
| 4 | Temporary list, read-write | 20 bytes |

Bind each array separately. The example uses four offsets, five keys
and two five-word read-write buffers. Use `indexBindingBytes` and
`workspaceBytes` for the latter (`index_binding_bytes()` and
`workspace_bytes()` in Rust). Bind at least one word for each empty
array. No clearing is needed. Set `WORKGROUP_SIZE` to 64. Reserve one
ordinary scratch word per lane and 16 extra workgroup bytes with
subgroups. Use `unrestricted_pointer_parameters`.

Set the [pipeline constants](../workgroup.md) with these configurations.
Add capacity for any scratch the caller holds during the sort.

```rust,ignore
use workgroup::config::WorkgroupConfig;
let config = WorkgroupConfig::linear(plan.lanes())
    .with_scratch_words(plan.scratch_words());
```

```ts
import { WorkgroupConfig } from "workgroup";
const config = WorkgroupConfig.linear(plan.lanes)
  .withScratchWords(plan.scratchWords);
```

Upload the parameter buffer once. Bind 32 bytes at each dynamic offset.
Read the IDs after the last dispatch. If any group reports a nonzero
`scratch_max_missing(ctx)`, discard the result. Restore any supplied
list before retrying with more scratch.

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
for (const {workgroups, parameterOffset} of plan.dispatches) {
  pass.setBindGroup(0, bindings, [parameterOffset]);
  pass.dispatchWorkgroups(...workgroups);
}
```

## Multiple columns and existing IDs

For class values in `0..4` and distances in `0..8`, store five classes
followed by five distances. List the primary column first. The plan
sorts the secondary column first and uses stability to retain that
order within each class.

```rust,ignore
use nibe_gpu::plan::{SegmentSortOptions, SegmentSortPlan, SortKey};
let plan = SegmentSortPlan::new(5, 3, 64, SegmentSortOptions {
    keys: &[SortKey { offset: 0, bits: 2 }, SortKey { offset: 5, bits: 3 }],
    ..Default::default()
})?;
```

```ts
const plan = new SegmentSortPlan(5, 3, 64, {
  keys: [{offset: 0, bits: 2}, {offset: 5, bits: 3}],
});
```

Use one to four columns. Each compares its low 1 to 32 bits as
unsigned. Higher bits do not break ties. To refine a permutation
already in the index buffer, set `existing_indices: true` in Rust or
`existingIndices: true` in TypeScript. All IDs must be below capacity.
Offsets divide the **list positions** into rows. A row can refer to any
valid key ID, including duplicates.

## Choosing a sorter

Use the exact grid in the plan. Set `WORKGROUP_SIZE` to the same `lanes`
you used to build it. A smaller width can skip rows. Keep the shader
and host library versions in sync.

For at least 256 rows, the plan packs rows if this saves at least half
the groups before grid padding. It uses the [same offset lookup as
segmented reductions](segments.md#how-the-plan-handles-uneven-rows),
with a cutoff of 32 items. The packed grid has
`ceil(segments / lanes) + floor(capacity / 32)` groups. For example,
32,768 rows and capacity 262,144 take 8,704 groups at 64 lanes.
The CPU never needs to inspect the offsets.

- In a packed grid, a lane handles each row shorter than 32 items. It
  ranks each ID by counting smaller keys and earlier ties.
- Each other row has a dedicated workgroup. With up to eight items per
  lane it can rank in parallel. The cap is 128 items for 8–15 significant
  bits and 256 items for 16–32 bits. These limits bound the quadratic
  comparison cost.
- Remaining rows use stable radix passes over consecutive slices.
  With at least eight items per lane on average, each pass takes four
  bits. Otherwise it takes two. The final pass uses only the remaining
  bits. For two-bit passes on fewer than 1,024 items, three bucket
  counts fit in one scan. Restrict bit widths when the domain is known.

One very long row still runs in a single workgroup. For one large
array, [SortPlan](sort.md) splits work across groups. For a workgroup
that only needs to reorder unsigned keys, see
[sort_segment](../lib/collectives.md#sort_segment).

For a packed bit field, prepare the unsigned comparison column when
writing the keys. For example, to compare bits 8 through 12 inclusive,
store `packed >> 8u` and request `bits: 5`. This corresponds to selecting
`[8, 13)` in [CUB's segmented radix sort](https://nvidia.github.io/cccl/unstable/cub/api/structcub_1_1DeviceSegmentedRadixSort.html).

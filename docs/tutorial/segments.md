# Segmented reductions

Suppose three paths share a flat array of costs. Use an offset for each
path and one final end offset. Adjacent offsets bound a half-open range.

| Path | Offsets | Costs | Minimum | Winning index |
| --- | --- | --- | --- | --- |
| 0 | 1..4 | 7, 2, 7 | 2 | 2 |
| 1 | 4..4 | empty | 0xffffffff | 0xffffffff |
| 2 | 4..10 | 9, 5, 1, 3, 1, 8 | 1 | 6 |

## Describe the rows

Store `[1, 4, 4, 10]` in a read-only `array<u32>`. The values binding
has eleven unsigned costs including a spare element at either end.
The winning indices refer directly to that binding, even when a minimum
appears twice. Check the index for `0xffffffffu` before gathering a payload.

```rust,ignore
use nibe_gpu::plan::{SegmentPlan, Reduction};
let plan = SegmentPlan::reduce(11, 3, 128, Reduction::ArgMin)?;
```

```ts
import { SegmentPlan } from "nibe_gpu";
const plan = SegmentPlan.reduce(11, 3, 128, "argMin");
```

The first three arguments are value capacity, row count and workgroup
size. To reuse an embedded offset table, set `SegmentOptions.first` to its
start in words via `reduce_with` in Rust or the final options argument in
TypeScript. Provide one more offset than rows. Keep the offsets
nondecreasing and within capacity. The planner checks sizes without
reading GPU memory, so the caller must ensure valid offsets.

## Record the dispatch

Bind the first 16 parameter bytes as `SegmentStep`, the offsets and
values read-only and a separate writable `array<u32>` of `workspaceBytes`
bytes (24 here). Use `workspace_bytes()` in Rust. For any empty binding
supply a dummy word. Zero rows produce a no-op dispatch.

Use a compiler with `unrestricted_pointer_parameters`.

| Binding | Resource |
| --- | --- |
| 0 | Dynamic 16-byte uniform |
| 1 | Four read-only offsets |
| 2 | Eleven read-only costs |
| 3 | Six read-write result words |

```wesl
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::segments::{SegmentStep, segmented_reduce_u32};

@group(0) @binding(0) var<uniform> step: SegmentStep;
@group(0) @binding(1) var<storage, read> offsets: array<u32>;
@group(0) @binding(2) var<storage, read> costs: array<u32>;
@group(0) @binding(3) var<storage, read_write> result: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn rows(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
        @builtin(num_workgroups) grid: vec3u) {
    segmented_reduce_u32(step, &offsets, &costs, &result, id, grid, ctx);
}
```

Set `WORKGROUP_SIZE` to `plan.lanes` using the
[workgroup configuration](../workgroup.md). Upload `plan.parameters`
once, then record the dispatch.

```ts
pass.setPipeline(pipeline);
for (const step of plan.dispatches) {
  pass.setBindGroup(0, bindings, [step.parameterOffset]);
  pass.dispatchWorkgroups(...step.workgroups);
}
```

Use the plan's grid and reserve two ordinary scratch words per lane
plus 48 workgroup bytes in subgroup mode. Each workgroup processes one
row, looping over long rows. This works best with many similarly sized
rows. For a single large row, [ReducePlan](reduce.md) distributes the
work over more groups.

## Decode a row

Row `r` starts at word `2*r` and follows the [reduction format](reduce.md).
Use `sum`, `min`, `max`, `minMax`, `argMin` or `argMax`. Empty rows use
zero for sum and the opposite finite extreme for each extremum.
Use `segmented_reduce_i32` or `segmented_reduce_f32` for signed or floating
input and bitcast the value words back to that type. Integer sums wrap.
Keep floating values and intermediate sums finite. Rounding depends on
the workgroup size and backend, and subnormals may flush to zero.

When porting [CUB ArgMin](https://github.com/NVIDIA/cccl/blob/main/cub/cub/device/device_segmented_reduce.cuh),
convert a valid Nibe index to a row-relative index by subtracting
`offsets[first + r]`. Leave the empty-row sentinel alone.

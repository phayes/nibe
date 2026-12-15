# Segmented reductions and scans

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
plus 48 workgroup bytes in subgroup mode. For one large reduction,
[ReducePlan](reduce.md) distributes the work over more groups.

## How the plan handles uneven rows

Use the exact grid from the plan and set `WORKGROUP_SIZE` to the `lanes`
used to build it. A smaller width can leave rows unprocessed.
No row lengths need to come back to the CPU. Use matching versions of
the host planner and shaders.

For at least 256 rows, the planner checks whether it can halve the
number of groups. With `S` rows, `W` lanes and capacity `N`, the packed
schedule needs `ceil(S / W) + floor(N / 64)` groups before grid padding.

- In the first `ceil(S / W)` groups each lane handles one row shorter
  than 64 items, including empty rows.
- The remaining groups look up positions 63, 127, 191 and so on in the
  offset table. Every row of 64 or more items contains at least one
  of these positions. Only its first such position claims it. Long rows
  can run concurrently even if they are next to each other.

For example, 32,768 rows in a capacity of 262,144 items take 4,608 groups
at 64 lanes. A large unused tail can keep the plan from packing. If the
savings are too small, or you dispatch a full grid manually, each group
processes one row. Either schedule uses the same bindings and output layout.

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

## Scan each row

A reduction finds the cheapest step on each path. A scan can tell you
how far along the path each step starts. With offsets `[0, 3, 3, 6]`,
the third path starts from zero even though the first cost 14.

| Operation | First path | Empty path | Third path |
| --- | --- | --- | --- |
| Input | 7, 2, 5 | | 1, 8, 3 |
| `inclusiveSum` | 7, 9, 14 | | 1, 9, 12 |
| `exclusiveSum` | 0, 7, 9 | | 0, 1, 9 |
| `inclusiveMin` | 7, 2, 2 | | 1, 1, 1 |
| `exclusiveMin` | MAX, 7, 2 | | MAX, 1, 1 |
| `inclusiveMax` | 7, 7, 7 | | 1, 8, 8 |
| `exclusiveMax` | 0, 7, 7 | | 0, 1, 8 |

Here MAX is `u32::MAX`. For signed or floating values, exclusive
min and max start at the type's upper and lower finite bounds.

```rust,ignore
use nibe_gpu::plan::{SegmentPlan, SegmentScan};
let plan = SegmentPlan::scan(6, 3, 128, SegmentScan::ExclusiveSum)?;
```

```ts
const plan = SegmentPlan.scan(6, 3, 128, "exclusiveSum");
```

Use the entry point and dispatch loop above with `segmented_scan_u32`
in the import and call. For signed or floating values substitute `i32`
or `f32` in the function suffix **and both value bindings**. Keep offsets
unsigned. Bind a separate output array of `capacity` elements. The shader
writes at the original indices, leaving any prefix and tail beyond the
rows untouched. An empty row writes nothing. For an embedded table,
use `scan_with` in Rust or the same options as `reduce` in TypeScript.

Reserve one ordinary word per lane plus 16 workgroup bytes with subgroups.
In a workgroup-owned row, each lane sums or finds the extremum of a
consecutive slice. A single exclusive scan of those totals tells every
lane where its slice starts. The lane then rereads its values to write
the prefixes. One exceptionally long row can still limit throughput.

Sums follow the same overflow rules as reductions. Changing the schedule
can change floating-point rounding, even at a fixed workgroup width.
Keep slice totals and every intermediate value finite. A floating scan's
last prefix may differ from a separate reduction.

### Number items within each row

For a [segmented iota](https://www.futhark-lang.org/examples/segiota.html),
scan a buffer of ones with `exclusiveSum`. For the three paths above
this yields `[0, 1, 2, 0, 1, 2]`. When only the row lengths are
available, an [exclusive scan](scan.md) of those lengths gives the starts.
Append the grand total as the last offset. The repeated start keeps
the empty row in the table.

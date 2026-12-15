# Device-wide histogram

Count the samples in each cell of a grid. With four cells and IDs
`[0, 2, 2, 2, 4, 0xffffffff, 3, 0, 0, 2, 3]`, the shader accepts nine
samples. Both 4 and the missing ID `0xffffffff` fall outside `0..4`.

| Cell | Count | Range after grouping |
| --- | --- | --- |
| 0 | 3 | 0..3 |
| 1 | 0 | 3..3 |
| 2 | 4 | 3..7 |
| 3 | 2 | 7..9 |

```rust,ignore
use nibe_gpu::plan::HistogramPlan;
let plan = HistogramPlan::new(11, 4, 64)?;
```

```ts
import { HistogramPlan } from "nibe_gpu";
const plan = new HistogramPlan(11, 4, 64);
```

## Bind the buffers

Use the [complete entry point](https://github.com/phayes/nibe/blob/master/tests/shaders/device_histogram.wesl)
with `unrestricted_pointer_parameters` and the [dispatch loop](scan.md).
Set `WORKGROUP_SIZE` to 64. Upload the plan parameters once and issue
every dispatch in order. Keep the storage bindings fixed.

| Binding | Type | Size for the example |
| --- | --- | --- |
| 0 | Dynamic uniform `HistogramStep` | 32 bytes at each step |
| 1 | Read-only `array<u32>` of IDs | 44 bytes |
| 2 | Read-write `array<atomic<u32>>` of counts | `countsBytes` = 16 |
| 3 | Read-write `array<u32>` of offsets and temporaries | `workspaceBytes` = 20 |

In Rust use `counts_bytes()` and `workspace_bytes()`. Bind one dummy word
for empty input. The plan clears old counts. Zero bins give one zero
offset and an unused dummy counter.

To process a shorter prefix, replace `step.capacity` in the entry point
with an immutable live count, for example the output count from
[compaction](compact.md). Values above capacity clamp to capacity.

```wesl
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::histogram::{HistogramStep, histogram_u32};

@group(0) @binding(0) var<uniform> step: HistogramStep;
@group(0) @binding(1) var<storage, read> ids: array<u32>;
@group(0) @binding(2) var<storage, read_write> counts: array<atomic<u32>>;
@group(0) @binding(3) var<storage, read_write> offsets: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn count_bins(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u,
              @builtin(num_workgroups) grid: vec3u) {
    histogram_u32(step, step.capacity, &ids, &counts, &offsets, id, grid, ctx);
}
```

```ts
pass.setPipeline(pipeline);
for (const { workgroups, parameterOffset } of plan.dispatches) {
  pass.setBindGroup(0, bindings, [parameterOffset]);
  pass.dispatchWorkgroups(...workgroups);
}
```

## Use the result

Read back counts as unsigned words or consume them in another dispatch.
The first five workspace words are `[0, 3, 3, 7, 9]`. Word `bins` always
holds the total number accepted. The remaining workspace is temporary.

These ranges describe where grouped items would go. The original samples
stay in place. For example, sort the same IDs with [SortPlan](sort.md)
in ascending unsigned order. Invalid IDs sort to the end. Visit entries
`3..7` in the resulting permutation to find cell 2's samples. To process
a grouped array of values, bind the offsets directly to
[SegmentPlan](segments.md).

## Storage and contention

Reserve one ordinary word per lane and 48 additional workgroup bytes
with subgroups. Both [scratch arenas](../workgroup.md) are linked.
Keep the atomic arena nonempty. The plan's `atomicScratchWords`
(`atomic_scratch_words()` in Rust) tells you how many free atomic words
would enable local counting. Zero means the plan uses direct counting.
A group handles up to eight IDs per lane. When there are
at most that many bins and one free atomic scratch word per bin, the
group combines local counts before adding to storage. Otherwise each
valid sample increments its storage counter directly. Both paths give
the same integer counts. Highly skewed inputs may contend on a hot bin.

For examples of measuring contention, see
[NVIDIA's shared histogram study](https://developer.nvidia.com/blog/gpu-pro-tip-fast-histograms-using-shared-atomics-maxwell/)
and the [WebGPU image histogram](https://webgpufundamentals.org/webgpu/lessons/webgpu-compute-shaders-histogram.html).
When profiling, compare the same number of samples distributed uniformly
and concentrated in a single bin.

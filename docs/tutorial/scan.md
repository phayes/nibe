# Device-wide prefix sums

Suppose each cell can emit up to four vertices. You know how many vertices
each cell produced. How do you pack them into one output buffer, with no
gaps and in cell order?

Use an **exclusive prefix sum** to give each cell its starting offset.

| Cell | Vertex count | Start | Output slots |
| --- | ---: | ---: | --- |
| A | 3 | 0 | 0, 1, 2 |
| B | 0 | 3 | — |
| C | 2 | 3 | 3, 4 |
| D | 4 | 5 | 5, 6, 7, 8 |

After the scan, the counts buffer holds `[0, 3, 3, 5]`. The first
workspace element holds the total, `9`. Subtract consecutive offsets to
recover counts. Use the total as the end of the last cell.

For data that fits in a single workgroup you can also use
[workgroup scans](../lib/collectives.md#module-collectivesscan).
Here we'll use [device scans](../lib/device.md#module-devicescan) so
the same code handles a million cells.

## 1. Describe one dispatch

The application supplies the buffers and the entry point. Nibe runs one
step each time you dispatch `scan_exclusive`. Set `WORKGROUP_SIZE` to
the same value in the pipeline and the host plan.

```wesl
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::device::scan::{ScanStep, exclusive_scan_sum_u32};

@group(0) @binding(0) var<uniform> params: ScanStep;
@group(0) @binding(1) var<storage, read_write> counts: array<u32>;
@group(0) @binding(2) var<storage, read_write> workspace: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn scan_exclusive(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u,
                  @builtin(num_workgroups) groups: vec3u) {
    exclusive_scan_sum_u32(params, &counts, &workspace, group, groups, ctx);
}
```

Every lane participates. Nibe handles the partial block at the end.
Use a [compiler with storage pointer support](../workgroup.md#compiler-support).

## 2. Plan the work

The `nibe_gpu` Cargo and npm packages include `ScanPlan`. It calculates
storage requirements and prepares the dispatches without a GPU. You can
reuse a plan for either exclusive or inclusive scans of the same shape.
For a million counts and 256 lanes, prepare the plan once.

In Rust, import the planner from `nibe_gpu::plan`.

```rust,ignore
use nibe_gpu::plan::ScanPlan;
use workgroup::config::WorkgroupConfig;

let plan = ScanPlan::u32(1_000_000, 256)?;
let config = WorkgroupConfig::linear(plan.lanes())
    .with_scratch_words(plan.scratch_words());
assert_eq!(plan.workspace_bytes(), 1_960);
```

In TypeScript, import the planner from the package root. The shader
bundle is a separate import from `nibe_gpu/device/scan`.

```ts
import { ScanPlan } from "nibe_gpu";
import { WorkgroupConfig } from "workgroup";

const plan = ScanPlan.u32(1_000_000, 256);
const config = WorkgroupConfig.linear(plan.lanes)
  .withScratchWords(plan.scratchWords);
```

Use the [workgroup configuration](../workgroup.md) for the pipeline
constants. This example reserves just the scratch the scan needs.
Add any words held by the caller across the scan.

| Binding | Prepare on the host |
| --- | --- |
| 0 | Upload `plan.parameters()` (TypeScript `plan.parameters`) to a uniform buffer. Bind a 16-byte range at offset 0 with dynamic offsets enabled. |
| 1 | Bind the counts as read-write storage. Allow 4 bytes per cell. |
| 2 | Allocate `plan.workspace_bytes()` (TypeScript `plan.workspaceBytes`) of read-write storage. No initialization is needed. |

Reserve at least one element in each storage binding, even for zero cells.
The empty scan runs one group and writes a zero total.

The scan borrows 256 free ordinary words from [workgroup scratch](../workgroup.md)
at this size. If other code holds scratch across the call, make sure that
much remains. To detect exhaustion, call `scratch_report_exhaustion(&missing, ctx)`
after the scan in every group, with a separate storage `atomic<u32>`
initialized to zero before the sequence. A nonzero result invalidates the
whole scan. Restore the counts before retrying with more scratch.

## 3. Record the dispatches

Keep the pipeline and storage bindings. Select a different uniform record
for each step. Uploading each record to the same address before submission
can leave every dispatch reading the last record.

```rust,ignore
pass.set_pipeline(&scan_pipeline);
for step in plan.dispatches() {
    pass.set_bind_group(0, &bindings, &[step.parameter_offset]);
    let [x, y, z] = step.workgroups;
    pass.dispatch_workgroups(x, y, z);
}
```

In WebGPU, use the same binding order and dynamic offsets.

```ts
pass.setPipeline(pipeline);
for (const step of plan.dispatches) {
  pass.setBindGroup(0, bindings, [step.parameterOffset]);
  pass.dispatchWorkgroups(...step.workgroups);
}
```

### What the planner does

With 256 lanes, a group can process 2,048 counts. Each lane sums eight
consecutive counts locally, then participates in a workgroup scan of
the lane totals. For `u32`, the scan uses one scratch word per lane.

For a million counts, the first dispatch produces 489 block totals.
Those fit in one group. The last dispatch uses the scanned totals to
give each block its starting offset.

| Operation | Groups | `count` | `first` | `other` | `flags` |
| --- | ---: | ---: | ---: | ---: | ---: |
| Reduce counts | 489 | 1,000,000 | 0 | 1 | 0 |
| Scan block totals and write the total | 1 | 489 | 1 | 0 | 5 |
| Scan counts with offsets | 489 | 1,000,000 | 0 | 1 | 2 |

The workspace holds the total at index 0 and the 489 block totals at
indices 1 through 489. That's 490 words, or 1,960 bytes. The uniform
buffer uses three 256-byte slots.

### Writing your own planner

Each row above gives the four `u32` fields of a
[`ScanStep`](../lib/device.md#module-devicescan) in declaration order.
Offsets count elements. Use `W` lanes per group.

1. Give each lane up to eight consecutive elements. Start with flags
   `0` for the input counts and `4` for levels in the workspace.
2. If the level needs multiple groups, reserve `ceil(count / (8 * W))`
   workspace elements for its block totals, starting after the total at
   index 0. Reduce into this region and repeat with it as the next level.
3. Scan the last level with one group, adding 1 to its flags. Write the
   total at index 0. For zero to `8 * W` input elements this is the only
   dispatch and its flags are `1`.
4. Revisit the reductions in reverse, adding 2 to their flags. Each group
   scans its block and adds the starting offset calculated by its parent.

Large grids can spill into y and z, with x changing fastest.

## 4. Pack the vertices

In a later dispatch bind the scanned counts as `offsets` and the first
workspace word as `total`. Here each cell has four reserved input slots
and the first slots contain its valid vertices. To avoid reading back the
total, reserve four vertices per cell in a separate output buffer.
Even if all counts are zero, bind at least one 16-byte output element.

Dispatch enough 64-lane groups along x to cover the cells. Skip packing
when there are no cells.

```wesl
@group(0) @binding(0) var<storage, read> offsets: array<u32>;
@group(0) @binding(1) var<storage, read> total: u32;
@group(0) @binding(2) var<storage, read> vertices: array<vec4f>;
@group(0) @binding(3) var<storage, read_write> packed: array<vec4f>;

@compute @workgroup_size(64)
fn pack_vertices(@builtin(global_invocation_id) id: vec3u) {
    let cell = id.x;
    if cell >= arrayLength(&offsets) {
        return;
    }
    let start = offsets[cell];
    var end = total;
    if cell + 1u < arrayLength(&offsets) {
        end = offsets[cell + 1u];
    }
    for (var j = 0u; j < end - start; j++) {
        packed[start + j] = vertices[cell * 4u + j];
    }
}
```

Bind exactly the scanned length for `offsets`. Each count must be at most
four. The sum and all indices must fit in `u32`. Sums wrap on overflow,
which would let cells overwrite one another. When only the GPU knows
the number of cells, you can scan a fixed capacity and zero unused counts.

## Variations

- Use `inclusive_scan_sum_u32` to get the end of each range instead.
  The dispatch plan stays the same.
- Use `ScanPlan::vec2u` (TypeScript `ScanPlan.vec2u`) and `exclusive_scan_sum_vec2u` to assign two
  independent ranges, for example vertices and indices. Both arrays
  now hold `vec2u`. Allow four free scratch words per lane.
- Use [the raw scan](../lib/device.md#module-devicerawscan) when counts
  and workspace live in one array. Pass `Layout::Arena { data, workspace }`
  to `ScanPlan::new`. Offsets are in elements and the two regions must
  be disjoint. Read the total at the workspace base.

### Arena layout and device limits

For 1,000 pairs in one buffer, place the workspace just after the input.
Use the limits of the device that will run the scan. Here `device` is
your application's wgpu or WebGPU device.

```rust,ignore
use nibe_gpu::plan::{Element, Layout, Limits, ScanPlan};

let limits = device.limits();
let plan = ScanPlan::new(
    1_000, 64, Element::Vec2u,
    Layout::Arena { data: 0, workspace: 1_000 },
    Limits {
        max_lanes: limits.max_compute_workgroup_size_x
            .min(limits.max_compute_invocations_per_workgroup),
        max_groups_per_dimension: limits.max_compute_workgroups_per_dimension,
        max_storage_binding_bytes: limits.max_storage_buffer_binding_size,
    },
)?;
```

```ts
const plan = new ScanPlan(1_000, 64, {
  element: "vec2u",
  layout: { data: 0, workspace: 1_000 },
  limits: device.limits,
});
```

This binding needs 8,000 input bytes plus 24 workspace bytes. The scan
requires 256 free scratch words per workgroup. Check the linked shader's
total workgroup storage separately, including allocator metadata.

The short constructors use 256 lanes as the maximum, 65,535 workgroups
per dimension and 128 MiB per storage binding. Rust returns `PlanError`
for an invalid workgroup size, excessive grid or storage size, or overlapping
regions. TypeScript throws `PlanError` with kind `"workgroup-size"`,
`"dispatch-size"`, `"storage-size"` or `"overlap"`. It also rejects invalid
JavaScript values such as fractional counts with `"invalid-value"`.

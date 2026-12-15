# Run-length encoding and unique

Two triangles share a side. How often does each edge occur? Sort their
canonical endpoint pairs, then group adjacent equal keys. Runs of length
one are boundary candidates. A length of two alone cannot prove manifoldness.

| Traversal | Example |
| --- | --- |
| Input keys | 2 2 2 5 5 8 9 9 |
| Unique keys | 2 5 8 9 |
| Offsets, including the end | 0 3 5 6 8 |
| Lengths | 3 2 1 2 |
| Run IDs | 0 0 0 1 1 2 3 3 |

`[2,5,2]` has three runs. For global deduplication, first
[sort](sort.md) on every bit you want to compare. Equality here is exact
across one to four whole u32 columns. Normalize signed zeros or mask away
unused bits before sorting when those distinctions should be ignored.

## Plan and dispatch

```rust,ignore
use nibe_gpu::plan::RunLengthPlan;
let plan = RunLengthPlan::u32(8, 64)?;
```

```ts
import { RunLengthPlan } from "nibe_gpu";
const plan = RunLengthPlan.u32(8, 64);
```

Choose `RunLengthPlan::unique` or `RunLengthPlan.unique` for keys and
offsets alone. Omit the last dispatch this way when you need neither lengths
nor IDs. Use `RunLengthOptions` with `unique`, `lengths` and `ids` to
control the outputs separately. Each defaults to true.

Bind the [example shader](https://github.com/phayes/nibe/blob/master/tests/shaders/device_runs.wesl)
with these resources. Set the workgroup size to 64 for this plan and reserve
64 free ordinary scratch words. Follow the [scan dispatch loop](scan.md),
binding **48 bytes** at each dynamic offset from the uploaded parameters.

| Binding | Contents |
| --- | --- |
| 0 | Uniform `RunLengthStep` |
| 1 | Immutable keys, at least one word even for an empty stream |
| 2 | Read-write result and temporary storage, `workspace_bytes()` or `workspaceBytes` |

After all dispatches read `data[0]` as the run count R. The plan's fields
are **word offsets** into `data`. At `offsets` read R + 1 words. Run j
covers positions `offsets[j]..offsets[j+1]` with the end excluded.
For empty input the only offset is zero. At `lengths` read R words,
and at `ids` read one per live input. At `unique` read R words from each
column. Input and output columns start a full capacity apart. Ignore unused
tails and disabled outputs. Rust returns `None` and TypeScript `undefined`
for omitted fields.

## Use a sorted permutation without moving keys

```rust,ignore
use nibe_gpu::plan::{RunLengthOptions, RunLengthPlan};
let runs = RunLengthPlan::new(capacity, 128, RunLengthOptions {
    columns: 2, indexed: true, ..Default::default()
})?;
```

In TypeScript use `new RunLengthPlan(capacity, 128, { columns: 2, indexed: true })`.
Bind a read-only `order` array of row IDs from the sort and pass
`run_length_encode_indexed(step, live_count, &keys, &order, &data, id, grid, ctx)`.
Use a GPU count from [compaction](compact.md) or supply capacity. Keep
the count fixed throughout. The shader clamps it to capacity and ignores
trailing entries. Each live index must be below capacity.

To gather a representative, read `order[data[offsets + j]]`. For an
inverse map in original row order, write `inverse[order[i]] = data[ids + i]`
in a later pass, once per live position. This scatter requires distinct
row IDs. A stable sort of the identity permutation picks the earliest
original row for each key.

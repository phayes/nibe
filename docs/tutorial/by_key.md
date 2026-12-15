# Reduce by key

Suppose six samples carry a cell ID and an energy. Combine adjacent
samples in the same cell, keeping the order of the runs.

| Input | Values |
| --- | --- |
| Cell IDs | 2, 2, 5, 2, 5, 5 |
| Energy | 3, 3, 9, 4, 7, 9 |
| Run starts and end | 0, 2, 3, 4, 6 |
| Output keys | 2, 5, 2, 5 |
| Sums | 6, 9, 4, 16 |

```rust,ignore
use nibe_gpu::plan::{ReduceByKeyPlan, Reduction};
let plan = ReduceByKeyPlan::new(6, 64, Reduction::Sum)?;
```

```ts
import { ReduceByKeyPlan } from "nibe_gpu";
const plan = new ReduceByKeyPlan(6, 64, "sum");
```

## Run the pipeline

Use [this entry point](https://github.com/phayes/nibe/blob/master/tests/shaders/device_by_key.wesl)
and a compiler with `unrestricted_pointer_parameters`. Set `WORKGROUP_SIZE`
to the planned lane count. Reserve two ordinary scratch words per lane,
16 workgroup bytes for broadcast and 64 more bytes with subgroups.

| Binding | Resource in this example |
| --- | --- |
| 0 | Dynamic 64-byte `ReduceByKeyStep` |
| 1 | Six read-only `u32` keys |
| 2 | Six read-only `u32` payloads |
| 3 | Read-write `array<u32>` of `workspaceBytes` bytes (132 here) |

For signed or floating payloads, change binding 2 and the shader suffix
to `i32` or `f32`. Upload `plan.parameters` once. In Rust use
`workspace_bytes()` and the [Rust dispatch loop](scan.md).

```ts
pass.setPipeline(pipeline);
for (const {workgroups, parameterOffset} of plan.dispatches) {
  pass.setBindGroup(0, bindings, [parameterOffset]);
  pass.dispatchWorkgroups(...workgroups);
}
```

For a live prefix, pass its immutable length in place of
`step.runs.capacity`. It clamps to the planned capacity. Empty inputs
need one dummy word per empty binding. No clearing or intermediate
readback is required.

## Read the results

After the last dispatch, read `data[0]` for the live run count (4).
For each run `r` below that count, these are **word** indices.

| Field | Address |
| --- | --- |
| Start and end in traversal order | `plan.offsets + r` and the next word |
| Unique key | `plan.unique + r` |
| Value and second result | `plan.results + 2*r` and the next word |

Use the [reduction table](reduce.md) for decoding, integer overflow and
floating-point rounding. Arg operations break ties by the lowest
original source index. With no runs, the end sentinel is zero.

## Combine all occurrences

For one sum per cell, use [stable radix sort](sort.md) to produce
`[0, 1, 3, 2, 4, 5]`. Set `indexed: true` in `ReduceByKeyOptions` with
`with_options` in Rust, or use `new ReduceByKeyPlan(6, 64, "sum", {indexed: true})`.
Bind that permutation read-only as `order`. In the entry point use
`reduce_by_key_indexed_u32` with `&order` directly after `&keys`.
Both inputs follow the permutation, so leave the original payloads
in place. The result keys are `[2, 5]` with sums `[10, 25]`.

For compound keys use one to four `columns` of unsigned words. Pack each
column at stride capacity and sort by every equality column. Read output
column `c` at `plan.unique + c * capacity`. Only each live prefix is defined.
If you already have the starts and row count, [segmented reductions](segments.md)
can skip the run encoder.

For callers familiar with
[rocPRIM reduce_by_key](https://rocm.docs.amd.com/projects/rocPRIM/en/docs-5.4.2/device_ops/reduce.html),
the unique count, unique keys and aggregates share one binding here.
To dispatch a later pass over groups without reading the count back,
launch for capacity and have each independent invocation test its index
against `data[0]` before loading a pair.

For example, with a read-only `order: array<u32>` at binding 4, use
this call in the indexed entry point.

```wesl
reduce_by_key_indexed_u32(step, step.runs.capacity, &keys, &order,
                          &values, &data, id, grid, ctx);
```

## Run sizes

Each workgroup handles a sequence of runs. It processes a long run
in parallel across its lanes. With one giant run, only one group
contributes to the final reduction. Many singletons each pay the cost
of a workgroup reduction. When you need only the keys or lengths,
use [RunLengthPlan](runs.md) to skip that work.

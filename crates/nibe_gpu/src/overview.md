Nibe provides [WESL](https://wesl-lang.dev/) shader functions and Rust
plans for device-wide algorithms. Choose a plan based on the data you have.

- **Combine values.** [`plan::ReducePlan`] finds a total, bounds or an extremum and its first index.
- **Count bins.** [`plan::HistogramPlan`] returns counts and offsets for dense unsigned IDs.
- **Group adjacent keys.** [`plan::RunLengthPlan`] identifies runs and unique keys.
  [`plan::ReduceByKeyPlan`] combines a scalar payload for each run.
- **Process rows.** [`plan::SegmentPlan`] reduces or scans each row in an offset
  table. [`plan::SegmentSortPlan`] stably orders IDs within the same rows.
- **Filter a stream.** [`plan::CompactPlan`] keeps matching IDs in order and sizes an indirect dispatch.
- **Sort by key.** [`plan::SortPlan`] returns a schedule for [stable radix sort](https://phayes.github.io/nibe/tutorial/sort.html).
- **Use Nibe in a shader.** Register [`nibe_gpu::nibe_gpu::PACKAGE`](crate::nibe_gpu::PACKAGE)
  with your WESL compiler. The [shader reference](https://phayes.github.io/nibe/lib/)
  lists the functions you can import, from easing curves to workgroup reductions.
- **Turn counts into offsets.** Use [`plan::ScanPlan`] to size the buffers and
  schedule a GPU scan. You can prepare the plan without a GPU or a graphics API.

# Link a shader

Add `nibe_gpu`, `workgroup` and `wesl` as dependencies, or as build dependencies
if you link shaders in `build.rs`. Register both shader packages so your code
and Nibe share the same workgroup configuration and scratch memory.

```no_run
let mut compiler = wesl::Compiler::default();
compiler.options.dependencies.push(&nibe_gpu::nibe_gpu::PACKAGE);
compiler.options.dependencies.push(&workgroup::workgroup::PACKAGE);

let wgsl = compiler.compile("src/shaders/main.wesl")?.to_string();
# Ok::<(), Box<dyn std::error::Error>>(())
```

In `main.wesl`, import functions by their WESL paths. For example, to ease
a value from zero to one, use `smootherstep_f32`.

```wesl
import nibe_gpu::math::smoothing::smootherstep_f32;

fn fade(t: f32) -> f32 {
    return smootherstep_f32(0.0, 1.0, t);
}
```

If you build a reusable WESL package, pass `&nibe_gpu::nibe_gpu::PACKAGE` to
`PackageBuilder::add_package`. Keep `nibe_gpu` as a regular dependency too,
since the generated Rust code refers to it.

# Plan a scan

Suppose each cell in a mesh produces a different number of vertices.
An exclusive scan turns those counts into the starting positions where
each cell can write its vertices. Plan once for the number of cells.

```
use nibe_gpu::plan::ScanPlan;

let plan = ScanPlan::u32(1_000_000, 256)?;
assert_eq!(plan.workspace_bytes(), 1_960);
assert_eq!(plan.dispatches().len(), 3);
# Ok::<(), nibe_gpu::plan::PlanError>(())
```

See [`ScanPlan`](plan::ScanPlan) for the buffer layout and dispatch loop.
The [scan tutorial](https://phayes.github.io/nibe/tutorial/scan.html)
shows the matching shader and how to pack the vertices. Scans and other
functions that take storage or workgroup pointers require a shader
compiler with [`unrestricted_pointer_parameters` support](https://phayes.github.io/nibe/workgroup.html#compiler-support).

# Nibe

A general-purpose GPU compute shader library built with [WESL](https://wesl-lang.dev/).
Nibe provides reusable algorithms, data structures and computational primitives
that you import into your own WESL shaders as `nibe_gpu::...`.

```wesl
import nibe_gpu::math::smoothing::smootherstep_f32;
```

See [the Nibe book](https://phayes.github.io/nibe/) for tutorials and
[the library reference](https://phayes.github.io/nibe/lib/) for every module.

## Rust

Add `nibe_gpu`, `workgroup` and `wesl` to your dependencies (or build
dependencies, when you link shaders in `build.rs`), then add Nibe and
`workgroup` to the compiler's packages. Nibe's shaders import
[`workgroup`](https://phayes.github.io/workgroup/) for workgroup configuration
and shared scratch memory; registering it yourself lets your shaders and Nibe
share one copy:

```rust,no_run
let mut compiler = wesl::Compiler::default();
compiler.options.dependencies.push(&nibe_gpu::nibe_gpu::PACKAGE);
compiler.options.dependencies.push(&workgroup::workgroup::PACKAGE);
let wgsl = compiler.compile("src/shaders/main.wesl").unwrap().to_string();
```

Nibe functions that use shared scratch memory, such as the reductions, scans,
sorts and workgroup collections, and functions that take a pointer to your
buffers need a compiler with WGSL's `unrestricted_pointer_parameters`.
Chrome's WebGPU has it; released wgpu does not yet
([gfx-rs/wgpu#5158](https://github.com/gfx-rs/wgpu/issues/5158)).

## JavaScript

Install `nibe_gpu` next to the [`wesl`](https://www.npmjs.com/package/wesl)
tooling. A bundler using `wesl-plugin` finds the Nibe modules your shaders
import. Each module is published as its own bundle, `nibe_gpu/<module path>`, such
as `nibe_gpu/math/smoothing`. npm installs the `workgroup` package that
Nibe's modules import.

## Filter a stream

Use `CompactPlan::select(count, lanes)` in Rust or `CompactPlan.select(count, lanes)`
in TypeScript. [Stream compaction](https://phayes.github.io/nibe/tutorial/compact.html)
also covers stable partition and indirect dispatch.

## Sort indices by key

Use `SortPlan::u32(count, lanes)` in Rust or `SortPlan.u32(count, lanes)`
in TypeScript. The [sorting tutorial](https://phayes.github.io/nibe/tutorial/sort.html)
shows how to preserve the order of ties and sort several columns.

## Plan a device-wide scan

Both packages include a host planner for [prefix sums](https://phayes.github.io/nibe/tutorial/scan.html).
It computes the workspace size, scratch requirement, uniform data and ordered
dispatches without a GPU. Your application supplies the buffers and pipeline.

```rust
use nibe_gpu::plan::ScanPlan;

let plan = ScanPlan::u32(1_000_000, 256).unwrap();
assert_eq!(plan.workspace_bytes(), 1_960);
```

```ts
import { ScanPlan } from "nibe_gpu";

const plan = ScanPlan.u32(1_000_000, 256);
console.log(plan.workspaceBytes); // 1960
```

## License

Licensed under either of [Apache License, Version 2.0](LICENSE-APACHE) or
[MIT license](LICENSE-MIT) at your option. Some modules port third-party code;
their notices are in the module sources.

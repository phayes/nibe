# Getting started

This tutorial builds a few small shaders with Nibe. It has three parts:

1. [First shaders](tutorial/first_shaders.md) call plain functions, such as
   hashes, random numbers and noise.
2. [Workgroup configuration](tutorial/workgroups.md) lets the host choose the
   workgroup size and lets lanes work together.
3. [Subgroups](tutorial/subgroups.md) lets those shared operations use the
   hardware's subgroup operations.

## Set up

Nibe is a WESL package named `nibe_gpu`. It builds on
[`workgroup`](https://phayes.github.io/workgroup/), a small package for workgroup
configuration and shared scratch memory, which your shaders also import.
Install both with your package manager:

```sh
cargo add nibe_gpu workgroup
```

```sh
npm install nibe_gpu workgroup
```

Both editions of `nibe_gpu` include the same [device-wide plans](tutorial/index.md).
For example, a [prefix sum](tutorial/scan.md) turns counts into offsets.
Use `nibe_gpu::plan::ScanPlan` in Rust or `import { ScanPlan } from "nibe_gpu"`
in TypeScript.

For shader imports, list the packages as dependencies in your project's `wesl.toml`:

```toml
edition = "2026_pre"
package-manager = "cargo" # or "npm"

[dependencies]
nibe_gpu = {}
workgroup = {}
```

In Rust, register both packages with the compiler. Your shaders import
`workgroup` directly to set the workgroup size and context:

```rust
let mut compiler = wesl::Compiler::default();
compiler.options.dependencies.push(&nibe_gpu::nibe_gpu::PACKAGE);
compiler.options.dependencies.push(&workgroup::workgroup::PACKAGE);
let wgsl = compiler.compile("src/shaders/main.wesl")?.to_string();
```

Nibe functions that use shared scratch memory, such as the reductions, scans,
sorts and workgroup collections, and functions that take a pointer to your
buffers need a compiler with WGSL's `unrestricted_pointer_parameters`.
Chrome's WebGPU has it; released wgpu does not yet.
See [compiler support](workgroup.md#compiler-support).

## A first shader

Import Nibe functions by module path, starting with `nibe_gpu`. This compute shader
eases each value in a buffer with `smootherstep_f32`:

```wesl
import nibe_gpu::math::smoothing::smootherstep_f32;

@group(0) @binding(0) var<storage, read_write> values: array<f32>;

@compute @workgroup_size(64)
fn main(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&values) {
        return;
    }
    values[id.x] = smootherstep_f32(0.0, 1.0, values[id.x]);
}
```

Your WESL linker combines this shader and the Nibe functions it uses into one
WGSL shader. Load that into your GPU API as usual.

Most functions come in several types. The type is part of the name, such as
`smootherstep_f32` or `remap_vec3f`. The [library reference](lib/README.md)
lists every function and its supported types.

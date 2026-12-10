<p align="center">
  <img src="misc/nibe.svg" alt="Nibe logo" width="250">
</p>

<p align="center">
  <a href="https://github.com/phayes/nibe/actions/workflows/ci.yml"><img src="https://github.com/phayes/nibe/actions/workflows/ci.yml/badge.svg" alt="CI"></a>
  <a href="https://crates.io/crates/nibe_gpu"><img src="https://img.shields.io/crates/v/nibe_gpu?logo=rust" alt="crates.io"></a>
  <a href="https://www.npmjs.com/package/nibe_gpu"><img src="https://img.shields.io/npm/v/nibe_gpu?logo=npm" alt="npm"></a>
  <a href="https://docs.rs/nibe_gpu"><img src="https://img.shields.io/docsrs/nibe_gpu?logo=docs.rs" alt="docs.rs"></a>
  <a href="https://phayes.github.io/nibe/"><img src="https://img.shields.io/badge/book-Nibe-blue?logo=mdbook" alt="The Nibe Book"></a>
  <a href="#license"><img src="https://img.shields.io/crates/l/nibe_gpu" alt="License: MIT OR Apache-2.0"></a>
</p>

**A general-purpose GPU compute shader library built with [WESL](https://wesl-lang.dev/).**

Nibe is a toolkit providing reusable algorithms, data structures, and computational primitives for general-purpose GPU computing.

Nibe aims to make GPU programming more modular, composable, and portable through a comprehensive collection of shader modules that can be imported directly into WESL kernels.

**Status**: Early development. Expect frequent breaking changes.

## Getting Started

- [The Nibe Book](https://phayes.github.io/nibe/) - Comprehensive documentation, concepts, and examples.
- [Getting Started](https://phayes.github.io/nibe/getting-started.html) - Add Nibe to your project and write your first shader.
- [Library Reference](https://phayes.github.io/nibe/lib/) - Detailed function signatures, documentation, and API contracts.
- [Workgroup Integration](https://phayes.github.io/nibe/workgroup.html) - Configure workgroup dimensions, invocation contexts, and subgroup functionality.
- [Known Issues](https://phayes.github.io/nibe/known_issues.html) - Floating-point rules and platform defects that can affect results.

## Design Philosophy

Nibe is built around several principles:

- **General-purpose computing:** Algorithms and computational primitives applicable across a broad range of GPU workloads.
- **Composability:** Reusable WESL modules that can be combined into larger shader programs.
- **Workgroup memory reuse:** Enable large, complex kernels through careful management of allocation lifetimes and shared scratch buffers. Applications and libraries cooperatively reuse temporary storage between operations to minimize workgroup memory pressure.
- **Portability:** Built on WebGPU-compatible shader technologies. Should work on almost any GPU, including on the web.
- **Performance:** Efficient algorithms designed around GPU parallelism and hierarchical memory.
- **Explicit contracts:** Clearly documented requirements for correctness.
- **Extensibility:** A shared foundation for increasingly sophisticated GPU kernels.

## Companion Projects

Nibe is part of a larger effort to enable general purpose GPU programming using WESL. Other projects include:

 - [niffer](https://github.com/phayes/niffer) - WESL GPU testing framework
 - [workgroup](https://github.com/phayes/workgroup) - Small foundational WESL package that helps downstream shader libraries and applications coordinate shared workgroup configuration and memory

## Library Structure

| Domain | Description | Status |
|---|---|:---:|
| Animation | Spring dynamics, spline interpolation, and skinning. |  |
| Atomic | Atomic operations, compare-and-exchange utilities, and synchronization patterns. |  |
| [Bits](https://phayes.github.io/nibe/lib/bits.html) | Bit fields, masks, powers of two and alignment, 32- and 64-bit interleaving, float classification and comparison, ordered float encoding, and ULP stepping. | ✅ |
| [Collections](https://phayes.github.io/nibe/lib/collections.html) | Workgroup and device bitsets, hash maps, and ID counters; CSR rows; hash-table probing; and binary search over sorted keys. | 🚧 |
| [Collectives](https://phayes.github.io/nibe/lib/collectives.html) | Workgroup reductions, argmin and argmax, scans, segmented scans and reductions, votes, broadcasts, k-ary search, range allocation, histograms, and sort ranks and segment sorting. | ✅ |
| [Colour](https://phayes.github.io/nibe/lib/colour.html) | sRGB transfer curves, luminance, HSL and HSV with hue rotation and blending, tone mapping, cosine palettes, tinting, and luminance banding. | 🚧 |
| [Curve](https://phayes.github.io/nibe/lib/curve.html) | Bézier, Hermite, and Catmull–Rom curves, arc lengths, rotation-minimizing frames, and bilinear and bicubic Bézier patches. | ✅ |
| [Diff](https://phayes.github.io/nibe/lib/diff.html) | Grid stencils for gradients, Laplacians, divergence, and curl. | 🚧 |
| [Dispatch](https://phayes.github.io/nibe/lib/dispatch.html) | Workgroup counts, invocation indices, and grid-stride loops for compute dispatches. | ✅ |
| Draw | Analytical shapes, strokes, fills, and antialiasing. |  |
| [Encoding](https://phayes.github.io/nibe/lib/encoding.html) | Quantization, normalized integers, octahedral and spherical-cap encoding, value packing, and packed texture formats. | ✅ |
| [Filtering](https://phayes.github.io/nibe/lib/filtering.html) | Binomial filtering, Sobel, Scharr, and Prewitt edge gradients, and ordered dithering. | 🚧 |
| [Geom](https://phayes.github.io/nibe/lib/geom.html) | Triangles, segments, lines, planes, boxes, circles, spheres, and frustums; barycentric coordinates; exact predicates; distances and intersections; and culling. | 🚧 |
| [Hash](https://phayes.github.io/nibe/lib/hash.html) | Integer, floating-point, and vector hash functions. | ✅ |
| [Light](https://phayes.github.io/nibe/lib/light.html) | Fresnel reflectance and light distance attenuation. | 🚧 |
| [Linalg](https://phayes.github.io/nibe/lib/linalg.html) | 2×2, 3×3, and 4×4 matrix inverses, cofactors, and adjugates, outer products, and cross-product matrices. | 🚧 |
| [Math](https://phayes.github.io/nibe/lib/math.html) | Constants, float comparison, rounding, and stable arithmetic, integer and wide-integer arithmetic, interpolation and easing, vector operations, and complex numbers. | ✅ |
| [Memory](https://phayes.github.io/nibe/lib/memory.html) | Multidimensional indexing, strides, and boundary index modes. | ✅ |
| [Noise](https://phayes.github.io/nibe/lib/noise.html) | Gradient, value, simplex, and cellular noise, periodic noise, and fBm, ridged, turbulence, and domain-warp fractals. | ✅ |
| Numerics | Root finding, numerical integration, optimization, and differential equation solvers. |  |
| [Rand](https://phayes.github.io/nibe/lib/rand.html) | PCG32 and Philox generators, probability distributions, shape sampling, and low-discrepancy sequences. | ✅ |
| [Sampling](https://phayes.github.io/nibe/lib/sampling.html) | Texel coordinates and mip sizes, filter weights for linear, B-spline, Catmull–Rom, and Mitchell–Netravali filtering, and triplanar projection. | 🚧 |
| [SDF](https://phayes.github.io/nibe/lib/sdf.html) | Signed distance primitives, operators that combine, round, repeat, and mirror them, distance gradients, and antialiased fill and stroke coverage. | 🚧 |
| [Signal](https://phayes.github.io/nibe/lib/signal.html) | Window functions. | 🚧 |
| [Spatial](https://phayes.github.io/nibe/lib/spatial.html) | Grid cells, spatial hashing, Morton codes, neighbourhood offsets, and LBVH node search. | 🚧 |
| [Stats](https://phayes.github.io/nibe/lib/stats.html) | Online mean, variance, covariance, skewness, and kurtosis, with merging and workgroup-wide combination. | ✅ |
| [Transforms](https://phayes.github.io/nibe/lib/transforms.html) | Quaternions, rotations, frames, affine and similarity transforms, projections, depth, and coordinate systems. | ✅ |

✅ Done · 🚧 Work in progress · Blank: not started.

## Development and Tooling

Nibe includes Rust-based development tooling and a command-line interface for generating, validating, documenting, and packaging its WESL shader modules. Shader tests run with [niffer](https://github.com/phayes/niffer).

### Command-Line Interface

From the repository root:

```bash
# Generate library artifacts
nibe generate

# Validate the library
nibe check

# Also compile the library and fixtures with a local build of Tint, Chrome's WGSL compiler
nibe check --tint

# Generate library documentation
nibe doc

# Validate shader tests and fixtures with Naga (no GPU needed)
niffer check

# Run GPU tests (requires a GPU)
niffer test

# Export every library module and fixture as plain WGSL for other shader compilers
nibe emit-wgsl

# Build the WESL package for Cargo or npm under target/nibe-package/
nibe package

# Run Rust tooling tests
cargo test
```

### Contributing

For information about the library's architecture, shader development conventions, function contracts, and testing requirements, see:

- [Contributor Guide](https://phayes.github.io/nibe/contributing/index.html)
- [Writing Shaders](https://phayes.github.io/nibe/contributing/writing_shaders.html)
- [Writing Collectives](https://phayes.github.io/nibe/contributing/collectives.html)
- [Function Contracts](https://phayes.github.io/nibe/contributing/contracts.html)
- [Style Guide](https://phayes.github.io/nibe/contributing/style_guide.html)
- [Testing Guide](https://phayes.github.io/nibe/contributing/testing.html)
- [Architecture](https://phayes.github.io/nibe/contributing/architecture.html)

## Roadmap

Nibe is under active development, with the following broad priorities (see the [full roadmap](https://phayes.github.io/nibe/dev/roadmap.html) for details):

1. **Expand foundational functionality.** Complete library development for simple functions. Parallelism will only include workgroup and subgroup parallelism.
2. **Better Memory Management.** Allow users to bring their own buffers (BYOB). Functions that take buffer pointers already exist; they need a compiler with WGSL's [`unrestricted_pointer_parameters`](https://github.com/gfx-rs/wgpu/issues/5158), which released Naga does not support yet.
3. **Introduce kernel-level parallelism.** Extend Nibe beyond individual workgroups to device-wide algorithms and coordinated execution across compute dispatches.

## AI Usage Policy
AI use is allowed for the following:

 - Code exploration and understanding
 - Generating tests
 - Creating normal code / function blocks as long as the code is then reviewed by a human.

**AI Usage / Status Disclosure:** Currently nibe library code is only about 40% human reviewed and vetted at this point. Much more attention has been put on API surfaces, common types, and interactions between components than the underlying function body code. We expect this to fluctuate as we rapidly expand coverage, and then slowly converge to 100% as the project reaches maturity. 

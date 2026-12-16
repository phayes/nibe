# Windows and convolution on images and volumes

Blur a 2D image or a 3D volume with
Nibe's [seven-tap binomial filter](../../lib/filtering.md).

A window assigns one weight to a position. It can fade a whole image, taper
an overlapping block or shape the coefficients of a filter. Only the filter
needs to gather neighbours. In particular, changing the workgroup size must
never change where a whole-image window starts or ends.

The application creates the textures and views, chooses their formats, binds
them and dispatches its own entry points. Nibe functions take the caller's
sampled texture as an argument. The caller writes the result to a storage
texture or buffer.

See [Blur an image or volume](../../tutorial/texture_filtering.md) for
both the direct texture passes and a blur with caller-supplied samples.
The tutorial covers texture formats, dispatch sizes and edge rules.

## 1. Matrix and sampled texture registry

These two sections of [`src/types.toml`](../../../src/types.toml) describe
the nine existing float matrices and six sampled texture types.

```toml
[matrices]
columns = [2, 3, 4]
column_types = ["vec2f", "vec3f", "vec4f"]

[textures]
dimensions = [2, 3]
sample_types = ["f32", "i32", "u32"]
```

[`Registry::matrices`](../../../src/types.rs) pairs each column count with
each listed vector. The row count comes from the vector's lanes. For example,
two columns of `vec3f` give `mat2x3f`. Templates still receive `matrices`
ordered by columns then rows, including `m.column.zero` and `m.column.one`.

The registry validates both sections against the numeric types, rejecting duplicate
entries, missing type references, unsupported shapes and invalid sample types.
[`src/generate.rs`](../../../src/generate.rs) exposes an ordered
`sampled_textures` list alongside `matrices`. Add storage texture records
with explicit formats and access modes when a Nibe function first accepts
a storage texture. Caller-owned `textureStore` calls need no registry entry.

| Template field | Sampled volume | Sampled image |
| --- | --- | --- |
| `wgsl` | `texture_3d<f32>` | `texture_2d<u32>` |
| `dim` | `3d` | `2d` |
| `coord`, `size` | `vec3i`, `vec3u` | `vec2i`, `vec2u` |
| `scalar`, `texel` | `f32`, `vec4f` | `u32`, `vec4u` |

As with a matrix's `column`, the last four fields hold numeric records.
Use `t.texel.zero` and `t.texel.one` for four-component values, or
`t.scalar.zero` and `t.scalar.one` when processing a single channel.
The texture itself has no literal. See the [template guide](../../contributing/writing_shaders.md#read-type-properties)
for the records and variant tags.

## 2. Grid windows

Use the position helpers and scalar weights in
[`signal::window`](../../lib/signal.md#signal-window-images-volumes-and-kernels)
for a texture, a buffer or a procedural field.

- Take in-bounds integer indices and positive extents. On each axis use
  `i / (n - 1)` for a symmetric window and `i / n` for a periodic one,
  dividing in floating point. Map a singleton axis to `0.5` in either
  convention so it contributes unit Hann weight.
- Start with `hann_separable_2d` and `hann_separable_3d`. Multiply the
  existing per-axis weights. A symmetric length-two Hann is zero at both
  samples. To leave a thin axis unchanged, use position `0.5` on it.
- For `hann_radial_2d` and `hann_radial_3d`, take a displacement from the
  centre in units of the desired radius. For length `r` up to one, evaluate
  the scalar Hann at `0.5 * (1 - r)`. Return zero outside. Callers can scale
  by voxel spacing for a sphere in physical units.

Use global coordinates for a whole-grid taper and tap coordinates for a
windowed-sinc kernel. Normalize a smoothing kernel once if it should
preserve constants. Leave derivative kernels and image tapers unnormalized.
Test literal weights at centres, edges and off-axis positions. For example,
at normalized position `(0.875, 0.875)` the separable Hann is about
`0.021447`. The corresponding displacement `(0.75, 0.75)` lies outside
the unit disk, so the radial Hann is zero.

## 3. Direct texture reads

In `sampling::load`, the variant follows the WGSL input. For example,
`load_clamped_2d_f32` takes a `texture_2d<f32>` and returns a `vec4f`.
The same function can read `r32float`, `rg32float` and `rgba8unorm` views.
The suffix identifies the sampled component type. The bound view determines
the stored channels and precision. Callers select components after the load.

This example reads the velocity one texel to the left, including
at the left edge where the requested X coordinate is `-1`.

```wesl
import nibe_gpu::sampling::load::load_clamped_2d_f32;

@group(0) @binding(0) var velocity: texture_2d<f32>;

fn left_velocity(p: vec2i) -> vec2f {
    return load_clamped_2d_f32(velocity, p - vec2i(1, 0), 0u).rg;
}
```

The [loads](../../lib/sampling.md#module-samplingload) accept signed
coordinates and use [`memory::stride`](../../lib/memory.md) to clamp,
wrap, mirror or reflect at the requested mip level before calling
`textureLoad`. No sampler is needed. For a constant border, `load_border`
returns the caller's value without loading an out-of-range texel.

The direct binomial filter processes all four components. Keep entry points,
bindings and stores in caller code. For [dense convolution](../../lib/filtering.md#module-filteringconvolution),
pass a read-only storage array of floating-point weights in x-fastest
order and the odd kernel dimensions. For a signed tap offset `d`,
convolution reads `p - d` and correlation reads `p + d`.

```wesl
import nibe_gpu::filtering::convolution::convolve_2d;

@group(0) @binding(0) var src: texture_2d<f32>;
@group(0) @binding(1) var<storage, read> weights: array<f32>;

fn filter_pixel(p: vec2i) -> vec4f {
    return convolve_2d(src, p, 0u, &weights, vec2u(5, 3));
}
```

The storage pointer requires
[`unrestricted_pointer_parameters`](../../workgroup.md#compiler-support).
The direct binomial passes need only a sampled texture.

For the binomial blur, dispatch X then Y, adding Z for a volume. Read the
previous pass and write a separate destination. With one temporary texture
and a readable output, use `input → temp → output` in 2D and
`input → output → temp → output` in 3D. Use a full tap
mask for remapped coordinates. Dropping taps and renormalizing at an edge
is a separate policy supported by `binomial7_range_mask`.

## 4. Verification

- niffer runs the window tests and compiles texture consumers in both modes.
- [Rust GPU tests](../../../tests/texture.rs) cover all five load modes, a
  nonzero mip, single-channel, two-channel and RGBA views, partial grids,
  a singleton axis and an independent two-dimensional CPU blur.
- The [standalone verifier](../../../misc/verification/textures/textures.rs)
  uses niffer's wgpu fork for storage pointers. It checks every channel
  after each pass against CPU sums on 37 × 19 and 17 × 9 × 5 grids.
  Small integer inputs and power-of-two denominators keep the sums exactly
  representable. An asymmetric kernel distinguishes convolution from correlation.

Run the [contributor checks](../../contributing/index.md#check-your-change)
and [Tint](../../contributing/architecture.md#checking-with-tint). From the
repository root, run the additional GPU tests with

```sh
cargo test --locked --manifest-path misc/verification/textures/Cargo.toml
```

## Measurements

Use direct texture loads for the seven-tap blur. On an Apple M1 Max with
Metal, the direct shader using `global_invocation_id` finished sooner at
every size tested. Computing coordinates manually from a flat lane index
slowed the direct shader enough to give the tiled version an apparent
advantage in 2D.

| Input | Direct (ms) | Shared tile (ms) |
| --- | ---: | ---: |
| 512 × 512 | 0.346 | 0.404 |
| 2048 × 1024 | 1.661 | 1.920 |
| 3840 × 2160 | 5.765 | 6.724 |
| 128 × 128 × 64 | 1.124 | 1.790 |
| 256 × 128 × 128 | 3.662 | 6.032 |

These are median wall times per complete blur over 18 rounds with balanced
submission order. Times include encoding, submission, intermediate passes
and waiting for completion. Both versions processed `rgba32float` with 128
lanes per group, covering 16 × 8 pixels or 8 × 4 × 4 voxels. The tiled
prototype shared a three-texel halo on each side of the active axis.
Other kernels and GPUs may have different tradeoffs.

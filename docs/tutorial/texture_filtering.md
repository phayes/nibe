# Blur an image or volume

Start with an image your application already owns. Blur each row into a
temporary texture, then blur each column of that texture into the output.
Nibe computes one filtered texel per call. Your shader decides where to
write it, and your application supplies the textures and dispatches.

Each pass averages the centre and three texels on either side with weights
`[1, 6, 15, 20, 15, 6, 1] / 64`. The two passes use 14 texture loads per
pixel and give the same weights as a 7 × 7 kernel with 49 taps. Storing
the intermediate image can introduce rounding.

## Run the two passes

Use three equally sized 2D textures and expose one mip level in each view.
For colour images, work in linear colour. If your input uses straight
alpha, premultiply RGB by alpha before filtering. The blur treats each
channel independently.

| Texture | Example format | Usage for the blur |
| --- | --- | --- |
| Input | `rgba8unorm` | Sampled |
| Temporary | `rgba16float` | Storage and sampled |
| Output | `rgba16float` | Storage |

Add sampled usage to the output if you want to display it through a
later shader. The two writable views must match the format declared for
`dst`. The input can use any compatible floating-point or normalized view.

```wesl
import nibe_gpu::filtering::texture::{binomial7_x_2d_f32, binomial7_y_2d_f32};

@group(0) @binding(0) var src: texture_2d<f32>;
@group(0) @binding(1) var dst: texture_storage_2d<rgba16float, write>;

@compute @workgroup_size(8, 8)
fn horizontal(@builtin(global_invocation_id) id: vec3u) {
    if any(id.xy >= textureDimensions(src)) { return; }
    textureStore(dst, id.xy, binomial7_x_2d_f32(src, vec2i(id.xy), 0u));
}

@compute @workgroup_size(8, 8)
fn vertical(@builtin(global_invocation_id) id: vec3u) {
    if any(id.xy >= textureDimensions(src)) { return; }
    textureStore(dst, id.xy, binomial7_y_2d_f32(src, vec2i(id.xy), 0u));
}
```

Create a compute pipeline for each entry point. Set group 0 as follows
and issue the two dispatches in order. Keep the source and destination
of each dispatch separate so a write cannot overwrite a neighbour
another invocation still needs.

| Dispatch | Entry point | Binding 0 reads | Binding 1 writes |
| --- | --- | --- | --- |
| 1 | `horizontal` | Input | Temporary |
| 2 | `vertical` | Temporary | Output |

For each pass dispatch `(ceil(width / 8), ceil(height / 8), 1)` workgroups.
For a 37 × 19 image that is `(5, 3, 1)`. The bounds check skips the extra
invocations. The [blur functions](../lib/filtering.md#module-filteringtexture)
handle neighbours outside the image by repeating the nearest edge texel.
To check the result, set one pixel to white in a black image, at least
three pixels from every edge. Its red channel should be `20 / 64` after
the first pass and `400 / 4096` after the second.

## Match the input view to the shader

`texture_2d<f32>` is a WGSL sampled texture type. The `f32` describes
one component **after** the GPU converts the stored texel. The view
determines the channel count and precision. With the default channel
mapping, [`textureLoad`](https://www.w3.org/TR/WGSL/#textureload) returns
a `vec4f` for all three views below.

| View format | Loaded value | Use |
| --- | --- | --- |
| `r32float` | `(r, 0, 0, 1)` | `.r` for density |
| `rg32float` | `(r, g, 0, 1)` | `.rg` for velocity |
| `rgba8unorm` | `(r, g, b, a)` scaled to 0 through 1 | All four channels for colour |

The same `_2d_f32` function handles all three. For example,
`binomial7_x_2d_f32(src, p, 0u).rg` gives a blurred velocity as a `vec2f`.
The final argument selects mip level zero relative to the bound view.
These functions use integer texel coordinates and need no sampler.

If you specify a WebGPU bind group layout, `sampleType: "unfilterable-float"`
on binding 0 accepts all three views without requiring the optional
[`float32-filterable` feature](https://www.w3.org/TR/webgpu/#float32-filterable).

## Blur a volume

Use `texture_3d<f32>` and `texture_storage_3d<rgba16float, write>`.
Give both the temporary and output volumes sampled and storage usage.
You can reuse the output for the first pass because the second pass
finishes reading it before the third writes it again.

| Axis | Function | Read | Write |
| --- | --- | --- | --- |
| X | `binomial7_x_3d_f32` | Input | Output |
| Y | `binomial7_y_3d_f32` | Output | Temporary |
| Z | `binomial7_z_3d_f32` | Temporary | Output |

Use the full `id` for the coordinate. Here is the final pass. For X and Y
use the corresponding function from the table with the same bounds check.

```wesl
import nibe_gpu::filtering::texture::binomial7_z_3d_f32;

@group(0) @binding(0) var src: texture_3d<f32>;
@group(0) @binding(1) var dst: texture_storage_3d<rgba16float, write>;

@compute @workgroup_size(8, 4, 4)
fn depth_pass(@builtin(global_invocation_id) id: vec3u) {
    if any(id >= textureDimensions(src)) { return; }
    textureStore(dst, id, binomial7_z_3d_f32(src, vec3i(id), 0u));
}
```

Dispatch `(ceil(width / 8), ceil(height / 4), ceil(depth / 4))` groups
for each axis. For a single-channel volume, change the storage format to
`r32float` and keep the four-component argument to `textureStore`.
Only the red component is stored.

## Choose an edge rule

For a different boundary rule, gather the taps with
[`sampling::load`](../lib/sampling.md#module-samplingload) and pass them to
[`filtering::binomial`](../lib/filtering.md#module-filteringbinomial).
For a row containing `A B C` at indices 0 through 2, the four outside
positions below show where each rule reads.

| Load family | −2 | −1 | 3 | 4 |
| --- | --- | --- | --- | --- |
| `load_clamped` | A | A | C | C |
| `load_wrapped` | B | C | A | B |
| `load_mirrored` | B | A | C | B |
| `load_reflected` | C | B | B | A |
| `load_border` | border | border | border | border |

To read between texels, use the matching `load_linear` family, such as
`load_linear_wrapped`. It applies the same rule to every texel it blends.

For example, to wrap the left and right edges of a repeating image,
replace the call to `binomial7_x_2d_f32` with `blur_wrapped_x`.

```wesl
import nibe_gpu::sampling::load::load_wrapped_2d_f32;
import nibe_gpu::filtering::binomial::binomial7_vec4f;

fn blur_wrapped_x(src: texture_2d<f32>, p: vec2i, level: u32) -> vec4f {
    var taps: array<vec4f, 7>;
    for (var i = 0i; i < 7i; i++) {
        taps[i] = load_wrapped_2d_f32(src, p + vec2i(i - 3, 0), level);
    }
    return binomial7_vec4f(taps, 0x7fu);
}
```

Signed coordinates let the first pixel request its left neighbour at
`x = -1`. Wrapping supplies all seven samples, so the mask `0x7fu` selects
every tap. To drop missing samples and renormalize the remaining weights,
use [`binomial7_range_mask`](../lib/filtering.md#filtering-binomial--fn-binomial7_range_mask)
and load only the selected taps.

## Choose another operation

| Goal | Use |
| --- | --- |
| Fade an image towards its edges by multiplying each texel by one weight | [Separable or radial Hann window](../lib/signal.md#signal-window-images-volumes-and-kernels) |
| Blur a texture with clamped edges | [Direct texture passes](../lib/filtering.md#module-filteringtexture) |
| Blur samples you already have or choose a boundary rule | [Value filters](../lib/filtering.md#module-filteringbinomial) |
| Apply your own dense kernel | [Convolution or correlation](../lib/filtering.md#module-filteringconvolution) |

For a dense kernel, supply a read-only storage buffer of `f32` weights
with X varying fastest. Each dimension must be positive and odd. For
example, `correlate_2d(src, p, 0u, &weights, vec2u(3, 1))` with weights
`[-0.5, 0, 0.5]` gives half the right neighbour minus half the left.
`convolve_2d` reverses the offsets and gives the opposite sign.
These buffer arguments require
[`unrestricted_pointer_parameters`](../workgroup.md#compiler-support).
The blur examples above work without that feature.

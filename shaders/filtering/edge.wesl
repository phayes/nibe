// Generated from src/shaders/filtering/edge.wesl.j2. Do not edit.
//! Edge-detection kernels: gradient estimates of a 2D scalar field, such as
//! an image's brightness, from the 3×3 block of samples around a point that
//! you have already loaded.
//!
//! - `sobel_gradient_2d` uses the Sobel kernel.
//! - `scharr_gradient_2d` uses the Scharr kernel, which usually estimates the
//!   gradient's direction more accurately for edges that aren't aligned with
//!   the grid axes.
//!
//! Both difference the samples on either side of the centre along one axis
//! and smooth those differences across the other axis, so they respond less to
//! noise than the plain central difference in `nibe_gpu::diff::stencil`. The
//! result is the gradient: its length is the edge strength and it points
//! across the edge, from low values to high ones.
//!
//! ### Samples and spacing
//!
//! Each function takes the 3×3 block around a point `p` as three rows.
//! `row_minus` holds the samples at `p` minus `spacing.y` along y,
//! `row_centre` those level with `p`, and `row_plus` those at `p` plus
//! `spacing.y`. Within each row, component `x` is the sample at `p` minus
//! `spacing.x` along x, `y` the sample level with `p`, and `z` the sample at
//! `p` plus `spacing.x`. The sample at `p` itself, `row_centre.y`, doesn't
//! affect the result.
//!
//! The result uses the axes the rows were taken along. When `row_minus` is the
//! row above in an image whose y coordinate grows downwards, as texel
//! coordinates do, the result's y component also points down the image.
//!
//! `spacing` is the distance between neighbouring samples on each axis, in the
//! units you want the gradient in. Use `1` on each axis for a gradient per
//! texel. Every component must be positive.
//!
//! ### Grid edges
//!
//! At the edge of a grid, choose the samples to pass yourself, for example
//! with the index modes in `memory::stride`. They give different results at
//! the border:
//!
//! - `clamp_index` repeats the edge sample. A missing column then takes the
//!   centre column's values, so each row difference spans one step instead of
//!   two, and the x component becomes half the weighted one-sided difference
//!   `(z - y) / spacing.x`, or `(y - x) / spacing.x` at the other border. A
//!   missing row does the same to the y component.
//! - `reflect_index` mirrors the grid without repeating the edge sample, so
//!   the missing column takes the values of the column on the other side. The
//!   x component is then zero at that border, and a missing row makes the y
//!   component zero.
//!
//! ### Accuracy
//!
//! Both kernels are scaled so that they return the true gradient, up to `f32`
//! rounding, for fields that are quadratic in the position. For other fields
//! they differ from each other and from the central difference, and the error
//! shrinks with the square of `spacing`.
//!
//! Each difference subtracts nearby samples, so its rounding error is relative
//! to the samples, not to the result. When the samples are large and nearly
//! equal, the result has few correct bits.
//!
//! ### Example
//!
//! This returns the edge strength at texel `p` of a grayscale image of
//! `dims` texels, stored row by row.
//!
//! ```wesl
//! import nibe_gpu::filtering::edge::sobel_gradient_2d;
//! import nibe_gpu::memory::stride::clamp_index_2d;
//!
//! @group(0) @binding(0) var<storage, read> image: array<f32>;
//!
//! fn texel(p: vec2i, dims: vec2u) -> f32 {
//!     let q = clamp_index_2d(p, dims);
//!     return image[q.y * dims.x + q.x];
//! }
//!
//! fn row(p: vec2i, dims: vec2u) -> vec3f {
//!     return vec3f(texel(p - vec2i(1, 0), dims), texel(p, dims), texel(p + vec2i(1, 0), dims));
//! }
//!
//! fn edge_strength(p: vec2i, dims: vec2u) -> f32 {
//!     let gradient = sobel_gradient_2d(
//!         row(p - vec2i(0, 1), dims),
//!         row(p, dims),
//!         row(p + vec2i(0, 1), dims),
//!         vec2f(1.0),
//!     );
//!     return length(gradient);
//! }
//! ```

// Provenance: original Nibe code.

/// Returns the Sobel estimate of the gradient of a 2D scalar field at the
/// centre of a 3×3 block of samples.
///
/// `row_minus`, `row_centre` and `row_plus` are the rows at `p - spacing.y`,
/// `p` and `p + spacing.y`. Their components `x`, `y` and `z` are the samples
/// at `p - spacing.x`, `p` and `p + spacing.x` along x. `row_centre.y` doesn't
/// affect the result.
///
/// The x component weights the differences `z - x` of `row_minus`,
/// `row_centre` and `row_plus` by 1, 2 and 1, and divides the sum by
/// `8 spacing.x`. The y component weights the differences between
/// `row_plus` and `row_minus` in components `x`, `y` and `z` by 1, 2 and 1,
/// and divides the sum by `8 spacing.y`.
///
/// Many image libraries return the unscaled Sobel kernel response instead,
/// which is `8 * spacing` times this result. Divide a threshold for that
/// response by `8 * spacing` to use it here.
///
/// Every component of `spacing` must be positive.
///
/// @family sobel_gradient
/// @variant type=vec2f
@must_use
public fn sobel_gradient_2d(
    row_minus: vec3f,
    row_centre: vec3f,
    row_plus: vec3f,
    spacing: vec2f,
) -> vec2f {
    // Difference each opposite pair first, so nearby samples cancel exactly.
    let along_x = vec3f(
            row_minus.z - row_minus.x,
            row_centre.z - row_centre.x,
            row_plus.z - row_plus.x,
        );
    let along_y = row_plus - row_minus;
    let weights = vec3f(1.0, 2.0, 1.0);
    return vec2f(dot(along_x, weights), dot(along_y, weights)) / (8.0 * spacing);
}

/// Returns the Scharr estimate of the gradient of a 2D scalar field at the
/// centre of a 3×3 block of samples.
///
/// `row_minus`, `row_centre` and `row_plus` are the rows at `p - spacing.y`,
/// `p` and `p + spacing.y`. Their components `x`, `y` and `z` are the samples
/// at `p - spacing.x`, `p` and `p + spacing.x` along x. `row_centre.y` doesn't
/// affect the result.
///
/// The x component weights the differences `z - x` of `row_minus`,
/// `row_centre` and `row_plus` by 3, 10 and 3, and divides the sum by
/// `32 spacing.x`. The y component weights the differences between
/// `row_plus` and `row_minus` in components `x`, `y` and `z` by 3, 10 and 3,
/// and divides the sum by `32 spacing.y`.
///
/// Many image libraries return the unscaled Scharr kernel response instead,
/// which is `32 * spacing` times this result. Divide a threshold for that
/// response by `32 * spacing` to use it here.
///
/// Every component of `spacing` must be positive.
///
/// @family scharr_gradient
/// @variant type=vec2f
@must_use
public fn scharr_gradient_2d(
    row_minus: vec3f,
    row_centre: vec3f,
    row_plus: vec3f,
    spacing: vec2f,
) -> vec2f {
    // Difference each opposite pair first, so nearby samples cancel exactly.
    let along_x = vec3f(
            row_minus.z - row_minus.x,
            row_centre.z - row_centre.x,
            row_plus.z - row_plus.x,
        );
    let along_y = row_plus - row_minus;
    let weights = vec3f(3.0, 10.0, 3.0);
    return vec2f(dot(along_x, weights), dot(along_y, weights)) / (32.0 * spacing);
}

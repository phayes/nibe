// Generated from src/shaders/filtering/edge.wesl.j2. Do not edit.
//! Edge-detection kernels: gradient estimates of a 2D or 3D scalar field, such
//! as an image's brightness or a volume's density, from the 3×3 or 3×3×3
//! block of samples around a point that you have already loaded.
//!
//! - [`sobel_gradient_2d`] and [`sobel_gradient_3d`] use the Sobel kernel.
//! - [`scharr_gradient_2d`] uses the Scharr kernel, which usually estimates
//!   the gradient's direction more accurately for edges that aren't aligned
//!   with the grid axes.
//! - [`scharr_gradient_3d`] uses the separable 3D extension of the 3×3 Scharr
//!   kernel.
//! - [`prewitt_gradient_2d`] uses the Prewitt kernel, which weights the
//!   neighbouring rows the same as the centre row.
//!
//! Each kernel differences the samples on either side of the centre along one
//! axis and smooths those differences across the other axes, so they respond
//! less to noise than the plain central difference in
//! `nibe_gpu::diff::stencil`. The result is the gradient: its length is the
//! edge strength and it points across the edge, from low values to high ones.
//!
//! ### Samples and spacing
//!
//! The 2D functions take the 3×3 block around a point `p` as three rows.
//! `row_minus` holds the samples at `p` minus `spacing.y` along y,
//! `row_centre` those level with `p`, and `row_plus` those at `p` plus
//! `spacing.y`. Within each row, component `x` is the sample at `p` minus
//! `spacing.x` along x, `y` the sample level with `p`, and `z` the sample at
//! `p` plus `spacing.x`. The sample at `p` itself, `row_centre.y`, doesn't
//! affect the result.
//!
//! The 3D functions take the 3×3×3 block as three slices, each a 3×3 block of
//! rows laid out as above. `slice_minus` holds the samples at `p` minus
//! `spacing.z` along z, `slice_centre` those level with `p`, and `slice_plus`
//! those at `p` plus `spacing.z`. Within each slice, elements `0`, `1` and `2`
//! are the rows at `p` minus `spacing.y`, level with `p`, and at `p` plus
//! `spacing.y`, so a slice holds the same rows a 2D function takes. The sample
//! at `p` itself, `slice_centre[1].y`, doesn't affect the result.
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
//! - [`clamp_index`](nibe_gpu::memory::stride::clamp_index) repeats the edge
//!   sample. A missing column then takes the centre column's values, so each
//!   row difference spans one step, and the x component becomes half the
//!   weighted one-sided difference `(z - y) / spacing.x`, or
//!   `(y - x) / spacing.x` at the other border. A missing row or slice does
//!   the same to the y or z component.
//! - [`reflect_index`](nibe_gpu::memory::stride::reflect_index) mirrors the
//!   grid without repeating the edge sample, so the missing column takes the
//!   values of the column on the other side. The x component is then zero at
//!   that border, and a missing row or slice makes the y or z component zero.
//!
//! These blocks reach only one sample past the edge, where
//! [`mirror_index`](nibe_gpu::memory::stride::mirror_index) picks the same
//! sample as [`clamp_index`](nibe_gpu::memory::stride::clamp_index). So
//! `mirror_index`, which matches SciPy's default `reflect` border, gives the
//! `clamp_index` results above.
//!
//! ### Accuracy
//!
//! Every kernel is scaled so that it returns the true gradient, up to `f32`
//! rounding, for fields that are quadratic in the position. For other fields
//! the kernels differ from each other and from the central difference, and
//! the error shrinks with the square of `spacing`.
//!
//! Each difference subtracts nearby samples, so its rounding error is relative
//! to the samples. When the samples are large and nearly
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
//!
//! For a volume, load the three rows at each of `z - 1`, `z` and `z + 1` the
//! same way, and pass each group as a slice such as
//! `array(row_minus, row_centre, row_plus)` to [`sobel_gradient_3d`].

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
/// The unscaled Sobel kernel response is `8 * spacing` times this result.
/// Divide a threshold for that response by `8 * spacing` to use it here.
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
/// The unscaled Scharr kernel response is `32 * spacing` times this result.
/// Divide a threshold for that response by `32 * spacing` to use it here.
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

/// Returns the Prewitt estimate of the gradient of a 2D scalar field at the
/// centre of a 3×3 block of samples.
///
/// `row_minus`, `row_centre` and `row_plus` are the rows at `p - spacing.y`,
/// `p` and `p + spacing.y`. Their components `x`, `y` and `z` are the samples
/// at `p - spacing.x`, `p` and `p + spacing.x` along x. `row_centre.y` doesn't
/// affect the result.
///
/// The x component adds the differences `z - x` of `row_minus`, `row_centre`
/// and `row_plus` with equal weights, and divides the sum by `6 spacing.x`.
/// The y component adds the differences between `row_plus` and `row_minus` in
/// components `x`, `y` and `z` with equal weights, and divides the sum by
/// `6 spacing.y`.
///
/// The unscaled Prewitt kernel response is `6 * spacing` times this result.
/// Divide a threshold for that response by `6 * spacing` to use it here.
///
/// Every component of `spacing` must be positive.
///
/// @family prewitt_gradient
/// @variant type=vec2f
@must_use
public fn prewitt_gradient_2d(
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
    let weights = vec3f(1.0);
    return vec2f(dot(along_x, weights), dot(along_y, weights)) / (6.0 * spacing);
}

// Returns the unscaled response of the separable 3D kernel that differences
// along one axis and smooths the differences with `weights` along each of the
// other two. Opposite pairs are differenced first, so nearby samples cancel
// exactly.
fn separable_gradient_3d(
    slice_minus: array<vec3f, 3>,
    slice_centre: array<vec3f, 3>,
    slice_plus: array<vec3f, 3>,
    weights: vec3f,
) -> vec3f {
    // Along x: smooth each slice's row differences across y, then across z.
    let x_minus = vec3f(
            slice_minus[0].z - slice_minus[0].x,
            slice_minus[1].z - slice_minus[1].x,
            slice_minus[2].z - slice_minus[2].x,
        );
    let x_centre = vec3f(
            slice_centre[0].z - slice_centre[0].x,
            slice_centre[1].z - slice_centre[1].x,
            slice_centre[2].z - slice_centre[2].x,
        );
    let x_plus = vec3f(
            slice_plus[0].z - slice_plus[0].x,
            slice_plus[1].z - slice_plus[1].x,
            slice_plus[2].z - slice_plus[2].x,
        );
    let along_x = dot(
            vec3f(dot(x_minus, weights), dot(x_centre, weights), dot(x_plus, weights)),
            weights,
        );

    // Along y: smooth each slice's column differences across x, then across z.
    let y_minus = dot(slice_minus[2] - slice_minus[0], weights);
    let y_centre = dot(slice_centre[2] - slice_centre[0], weights);
    let y_plus = dot(slice_plus[2] - slice_plus[0], weights);
    let along_y = dot(vec3f(y_minus, y_centre, y_plus), weights);

    // Along z: smooth each row's differences across x, then across y.
    let z_row_minus = dot(slice_plus[0] - slice_minus[0], weights);
    let z_row_centre = dot(slice_plus[1] - slice_minus[1], weights);
    let z_row_plus = dot(slice_plus[2] - slice_minus[2], weights);
    let along_z = dot(vec3f(z_row_minus, z_row_centre, z_row_plus), weights);

    return vec3f(along_x, along_y, along_z);
}

/// Returns the Sobel estimate of the gradient of a 3D scalar field at the
/// centre of a 3×3×3 block of samples.
///
/// `slice_minus`, `slice_centre` and `slice_plus` are the slices at
/// `p - spacing.z`, `p` and `p + spacing.z`. Elements `0`, `1` and `2` of each
/// slice are the rows at `p - spacing.y`, `p` and `p + spacing.y`, and their
/// components `x`, `y` and `z` are the samples at `p - spacing.x`, `p` and
/// `p + spacing.x` along x. `slice_centre[1].y` doesn't affect the result.
///
/// Each component differences the samples on either side of `p` along its
/// axis, weights those differences by the products of 1, 2 and 1 along each
/// of the other two axes, and divides the sum by 32 times that component of
/// `spacing`.
///
/// The unscaled response of this kernel is `32 * spacing` times this result.
/// Divide a threshold for that response by `32 * spacing` to use it here.
///
/// Some libraries use a different 3D Sobel kernel that doesn't separate into
/// one-dimensional filters: it weights each 3×3 face of differences 1 at the
/// corners, 3 at the edges and 6 at the centre, where this one uses 1, 2 and
/// 4. ITK uses it up to version 5.4, and later with its legacy coefficients.
/// Thresholds carried over from those libraries won't match this result.
///
/// Every component of `spacing` must be positive.
///
/// @family sobel_gradient
/// @variant type=vec3f
@must_use
public fn sobel_gradient_3d(
    slice_minus: array<vec3f, 3>,
    slice_centre: array<vec3f, 3>,
    slice_plus: array<vec3f, 3>,
    spacing: vec3f,
) -> vec3f {
    return separable_gradient_3d(slice_minus, slice_centre, slice_plus, vec3f(1.0, 2.0, 1.0))
        / (32.0 * spacing);
}

/// Returns an estimate of the gradient of a 3D scalar field at the centre of
/// a 3×3×3 block of samples, from the separable 3D extension of the 3×3
/// Scharr kernel.
///
/// This is not one of the optimised 3D filters Scharr published. It applies
/// the 2D kernel's 3, 10, 3 smoothing along both axes across the difference.
///
/// `slice_minus`, `slice_centre` and `slice_plus` are the slices at
/// `p - spacing.z`, `p` and `p + spacing.z`. Elements `0`, `1` and `2` of each
/// slice are the rows at `p - spacing.y`, `p` and `p + spacing.y`, and their
/// components `x`, `y` and `z` are the samples at `p - spacing.x`, `p` and
/// `p + spacing.x` along x. `slice_centre[1].y` doesn't affect the result.
///
/// Each component differences the samples on either side of `p` along its
/// axis, weights those differences by the products of 3, 10 and 3 along each
/// of the other two axes, and divides the sum by 512 times that component of
/// `spacing`.
///
/// The unscaled response of this kernel is `512 * spacing` times this result.
/// Divide a threshold for that response by `512 * spacing` to use it here.
///
/// Every component of `spacing` must be positive.
///
/// @family scharr_gradient
/// @variant type=vec3f
@must_use
public fn scharr_gradient_3d(
    slice_minus: array<vec3f, 3>,
    slice_centre: array<vec3f, 3>,
    slice_plus: array<vec3f, 3>,
    spacing: vec3f,
) -> vec3f {
    return separable_gradient_3d(slice_minus, slice_centre, slice_plus, vec3f(3.0, 10.0, 3.0))
        / (512.0 * spacing);
}

// Generated from src/shaders/filtering/edge.wesl.j2. Do not edit.
//! Edge-detection kernels: gradient estimates of a 2D or 3D scalar field, such
//! as an image's brightness or a volume's density, from the block of samples
//! around a point that you have already loaded. Most kernels take a 3×3 or
//! 3×3×3 block.
//!
//! - [`sobel_gradient_2d`] and [`sobel_gradient_3d`] use the Sobel kernel.
//! - [`scharr_gradient_2d`] uses the Scharr kernel, which usually estimates
//!   the gradient's direction more accurately for edges that aren't aligned
//!   with the grid axes.
//! - [`scharr_gradient_3d`] uses the separable 3D extension of the 3×3 Scharr
//!   kernel.
//! - [`scharr_gradient_optimised_3d`] uses weights chosen for 3D, which
//!   estimate the direction more accurately for all but the finest detail.
//! - [`prewitt_gradient_2d`] uses the Prewitt kernel, which weights the
//!   neighbouring rows the same as the centre row.
//! - [`scharr_5x5_gradient_2d`] uses Scharr's 5×5 kernel, which gives the most
//!   accurate direction here. It needs 25 samples and blurs fine detail more.
//! - [`farid_simoncelli_gradient_2d`] uses the 5×5 Farid–Simoncelli kernel,
//!   for matching results from other tools that use it.
//! - [`sobel_jacobian`], [`scharr_jacobian`], [`prewitt_jacobian`],
//!   [`scharr_5x5_jacobian`] and [`farid_simoncelli_jacobian`] apply the 2D
//!   kernels to each channel of an image with several channels, such as a
//!   colour image.
//!
//! Each kernel differences the samples on either side of the centre along one
//! axis and smooths those differences across the other axes, so they respond
//! less to noise than the plain central difference in
//! `nibe_gpu::diff::stencil`. The result is the gradient: its length is the
//! edge strength and it points across the edge, from low values to high ones.
//!
//! ### Samples and spacing
//!
//! Most 2D functions take the 3×3 block around a point `p` as three rows.
//! `row_minus` holds the samples at `p` minus `spacing.y` along y,
//! `row_centre` those level with `p`, and `row_plus` those at `p` plus
//! `spacing.y`. Within each row, component `x` is the sample at `p` minus
//! `spacing.x` along x, `y` the sample level with `p`, and `z` the sample at
//! `p` plus `spacing.x`. The sample at `p` itself, `row_centre.y`, doesn't
//! affect the result.
//!
//! The functions for images with several channels take the same three rows,
//! each as an array of three vectors. Elements `0`, `1` and `2` stand for
//! components `x`, `y` and `z` above, and each vector holds one sample's
//! channels.
//!
//! The 5×5 functions take their block as one array of rows.
//! `rows[j][i]` is the sample at `p` plus `(i - 2) * spacing.x` along x and
//! `(j - 2) * spacing.y` along y. The sample at `p`, `rows[2][2]`, doesn't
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
//! with the index modes in `memory::stride`. For 3×3 and 3×3×3 blocks, they
//! give different results at the border:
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
//! A 5×5 block reaches two samples past the edge, so all three modes can give
//! different results. At the border itself, `reflect_index` still makes the
//! component across that border zero.
//!
//! ### Accuracy
//!
//! Every kernel is scaled so that it returns the true gradient, up to `f32`
//! rounding, for fields that are quadratic in the position. For other fields
//! the kernels differ from each other and from the central difference, and
//! the error shrinks with the square of `spacing`.
//!
//! Other libraries scale their kernels differently. A threshold chosen for
//! scikit-image's edge filters, for example, doesn't carry over unchanged.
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
//!
//! ### Colour edges
//!
//! Two colours can be equally bright, so an edge between them can vanish from
//! a brightness image. The per-channel functions keep it. They return a matrix
//! whose first column is the x derivative of every channel and whose second
//! column is the y derivative.
//!
//! This returns a single edge strength from that matrix: the fastest rate at
//! which the colour changes in any direction.
//!
//! ```wesl
//! import nibe_gpu::linalg::matrix::symmetric_eigenvalues_2x2;
//!
//! fn colour_edge_strength(jacobian: mat2x3f) -> f32 {
//!     let xx = dot(jacobian[0], jacobian[0]);
//!     let xy = dot(jacobian[0], jacobian[1]);
//!     let yy = dot(jacobian[1], jacobian[1]);
//!     return sqrt(max(symmetric_eigenvalues_2x2(vec3f(xx, xy, yy)).y, 0.0));
//! }
//! ```
//!
//! Other ways of combining the channels give different numbers, so choose
//! thresholds for the one you use.

// Provenance: original Nibe code. The kernel weights come from these papers:
//
// - Farid–Simoncelli: H. Farid and E. P. Simoncelli, "Differentiation of
//   Discrete Multidimensional Signals", IEEE Transactions on Image Processing
//   13(4), 2004, Table I.
// - Scharr 5×5: H. Scharr, "Optimal Filters for Extended Optical Flow",
//   Complex Motion, LNCS 3417, 2007.
//
// The derivative weights of both are rescaled so that ramps are exact. The
// weights of `scharr_gradient_optimised_3d` were derived here, by minimizing
// the direction error over wave vectors, and agree with the 3×3×3 weights in
// Scharr's paper to about 1e-4.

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
/// @variant dim=2d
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
/// @variant dim=2d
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
/// @variant dim=3d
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
/// @variant dim=3d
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

/// Returns an estimate of the gradient of a 3D scalar field at the centre of
/// a 3×3×3 block of samples, from a Scharr kernel whose weights are chosen to
/// keep the gradient's direction accurate in 3D.
///
/// The integer weights match Scharr's optimised 3×3×3 filter to about 1e-4.
///
/// Prefer this to [`scharr_gradient_3d`] when the direction matters most, such
/// as for the shading normals of a volume. For sine waves with equal spacing
/// on every axis and at least 4 samples per wavelength, the direction is
/// within 0.3° of the true one, against 0.4° for [`scharr_gradient_3d`] and
/// 3.7° for [`sobel_gradient_3d`]. For waves with fewer than about 3.3 samples
/// per wavelength, [`scharr_gradient_3d`] is usually closer.
///
/// `slice_minus`, `slice_centre` and `slice_plus` are the slices at
/// `p - spacing.z`, `p` and `p + spacing.z`. Elements `0`, `1` and `2` of each
/// slice are the rows at `p - spacing.y`, `p` and `p + spacing.y`, and their
/// components `x`, `y` and `z` are the samples at `p - spacing.x`, `p` and
/// `p + spacing.x` along x. `slice_centre[1].y` doesn't affect the result.
///
/// Each component differences the samples on either side of `p` along its
/// axis, weights those differences by the products of 9, 31 and 9 along each
/// of the other two axes, and divides the sum by 4802 times that component of
/// `spacing`.
///
/// Every component of `spacing` must be positive.
@must_use
public fn scharr_gradient_optimised_3d(
    slice_minus: array<vec3f, 3>,
    slice_centre: array<vec3f, 3>,
    slice_plus: array<vec3f, 3>,
    spacing: vec3f,
) -> vec3f {
    return separable_gradient_3d(slice_minus, slice_centre, slice_plus, vec3f(9.0, 31.0, 9.0))
        / (4802.0 * spacing);
}

// Weights of the 5×5 kernels. Each `smoothing` holds the weights at the centre
// and 1 and 2 steps away, and satisfies x + 2y + 2z = 1. Each `difference`
// holds the weights 1 and 2 steps away, and satisfies 2 (x + 2y) = 1, so a
// straight ramp gives its exact slope.
const scharr_5x5_smoothing = vec3f(0.4704, 0.2415, 0.0233);
const scharr_5x5_difference = vec2f(0.33276, 0.08362);
const farid_simoncelli_smoothing = vec3f(0.426376, 0.249153, 0.037659);
const farid_simoncelli_difference = vec2f(0.27898, 0.11051);

// Weighted difference of the samples 1 and 2 steps either side of a point.
fn difference_5_f32(minus_2: f32, minus_1: f32, plus_1: f32, plus_2: f32, weights: vec2f) -> f32 {
    return weights.x * (plus_1 - minus_1) + weights.y * (plus_2 - minus_2);
}

// Weighted average of five samples in a row.
fn smooth_5_f32(
    minus_2: f32,
    minus_1: f32,
    centre: f32,
    plus_1: f32,
    plus_2: f32,
    weights: vec3f,
) -> f32 {
    return weights.x * centre + weights.y * (minus_1 + plus_1) + weights.z * (minus_2 + plus_2);
}

// Derivative along x at the centre of a 5×5 block, for unit spacing.
fn along_x_5x5_f32(rows: array<array<f32, 5>, 5>, smoothing: vec3f, difference: vec2f) -> f32 {
    return smooth_5_f32(
            difference_5_f32(rows[0][0], rows[0][1], rows[0][3], rows[0][4], difference),
            difference_5_f32(rows[1][0], rows[1][1], rows[1][3], rows[1][4], difference),
            difference_5_f32(rows[2][0], rows[2][1], rows[2][3], rows[2][4], difference),
            difference_5_f32(rows[3][0], rows[3][1], rows[3][3], rows[3][4], difference),
            difference_5_f32(rows[4][0], rows[4][1], rows[4][3], rows[4][4], difference),
            smoothing,
        );
}

// Derivative along y at the centre of a 5×5 block, for unit spacing.
fn along_y_5x5_f32(rows: array<array<f32, 5>, 5>, smoothing: vec3f, difference: vec2f) -> f32 {
    return smooth_5_f32(
            difference_5_f32(rows[0][0], rows[1][0], rows[3][0], rows[4][0], difference),
            difference_5_f32(rows[0][1], rows[1][1], rows[3][1], rows[4][1], difference),
            difference_5_f32(rows[0][2], rows[1][2], rows[3][2], rows[4][2], difference),
            difference_5_f32(rows[0][3], rows[1][3], rows[3][3], rows[4][3], difference),
            difference_5_f32(rows[0][4], rows[1][4], rows[3][4], rows[4][4], difference),
            smoothing,
        );
}

// Weighted difference of the samples 1 and 2 steps either side of a point.
fn difference_5_vec2f(
    minus_2: vec2f,
    minus_1: vec2f,
    plus_1: vec2f,
    plus_2: vec2f,
    weights: vec2f,
) -> vec2f {
    return weights.x * (plus_1 - minus_1) + weights.y * (plus_2 - minus_2);
}

// Weighted average of five samples in a row.
fn smooth_5_vec2f(
    minus_2: vec2f,
    minus_1: vec2f,
    centre: vec2f,
    plus_1: vec2f,
    plus_2: vec2f,
    weights: vec3f,
) -> vec2f {
    return weights.x * centre + weights.y * (minus_1 + plus_1) + weights.z * (minus_2 + plus_2);
}

// Derivative along x at the centre of a 5×5 block, for unit spacing.
fn along_x_5x5_vec2f(
    rows: array<array<vec2f, 5>, 5>,
    smoothing: vec3f,
    difference: vec2f,
) -> vec2f {
    return smooth_5_vec2f(
            difference_5_vec2f(rows[0][0], rows[0][1], rows[0][3], rows[0][4], difference),
            difference_5_vec2f(rows[1][0], rows[1][1], rows[1][3], rows[1][4], difference),
            difference_5_vec2f(rows[2][0], rows[2][1], rows[2][3], rows[2][4], difference),
            difference_5_vec2f(rows[3][0], rows[3][1], rows[3][3], rows[3][4], difference),
            difference_5_vec2f(rows[4][0], rows[4][1], rows[4][3], rows[4][4], difference),
            smoothing,
        );
}

// Derivative along y at the centre of a 5×5 block, for unit spacing.
fn along_y_5x5_vec2f(
    rows: array<array<vec2f, 5>, 5>,
    smoothing: vec3f,
    difference: vec2f,
) -> vec2f {
    return smooth_5_vec2f(
            difference_5_vec2f(rows[0][0], rows[1][0], rows[3][0], rows[4][0], difference),
            difference_5_vec2f(rows[0][1], rows[1][1], rows[3][1], rows[4][1], difference),
            difference_5_vec2f(rows[0][2], rows[1][2], rows[3][2], rows[4][2], difference),
            difference_5_vec2f(rows[0][3], rows[1][3], rows[3][3], rows[4][3], difference),
            difference_5_vec2f(rows[0][4], rows[1][4], rows[3][4], rows[4][4], difference),
            smoothing,
        );
}

// Weighted difference of the samples 1 and 2 steps either side of a point.
fn difference_5_vec3f(
    minus_2: vec3f,
    minus_1: vec3f,
    plus_1: vec3f,
    plus_2: vec3f,
    weights: vec2f,
) -> vec3f {
    return weights.x * (plus_1 - minus_1) + weights.y * (plus_2 - minus_2);
}

// Weighted average of five samples in a row.
fn smooth_5_vec3f(
    minus_2: vec3f,
    minus_1: vec3f,
    centre: vec3f,
    plus_1: vec3f,
    plus_2: vec3f,
    weights: vec3f,
) -> vec3f {
    return weights.x * centre + weights.y * (minus_1 + plus_1) + weights.z * (minus_2 + plus_2);
}

// Derivative along x at the centre of a 5×5 block, for unit spacing.
fn along_x_5x5_vec3f(
    rows: array<array<vec3f, 5>, 5>,
    smoothing: vec3f,
    difference: vec2f,
) -> vec3f {
    return smooth_5_vec3f(
            difference_5_vec3f(rows[0][0], rows[0][1], rows[0][3], rows[0][4], difference),
            difference_5_vec3f(rows[1][0], rows[1][1], rows[1][3], rows[1][4], difference),
            difference_5_vec3f(rows[2][0], rows[2][1], rows[2][3], rows[2][4], difference),
            difference_5_vec3f(rows[3][0], rows[3][1], rows[3][3], rows[3][4], difference),
            difference_5_vec3f(rows[4][0], rows[4][1], rows[4][3], rows[4][4], difference),
            smoothing,
        );
}

// Derivative along y at the centre of a 5×5 block, for unit spacing.
fn along_y_5x5_vec3f(
    rows: array<array<vec3f, 5>, 5>,
    smoothing: vec3f,
    difference: vec2f,
) -> vec3f {
    return smooth_5_vec3f(
            difference_5_vec3f(rows[0][0], rows[1][0], rows[3][0], rows[4][0], difference),
            difference_5_vec3f(rows[0][1], rows[1][1], rows[3][1], rows[4][1], difference),
            difference_5_vec3f(rows[0][2], rows[1][2], rows[3][2], rows[4][2], difference),
            difference_5_vec3f(rows[0][3], rows[1][3], rows[3][3], rows[4][3], difference),
            difference_5_vec3f(rows[0][4], rows[1][4], rows[3][4], rows[4][4], difference),
            smoothing,
        );
}

// Weighted difference of the samples 1 and 2 steps either side of a point.
fn difference_5_vec4f(
    minus_2: vec4f,
    minus_1: vec4f,
    plus_1: vec4f,
    plus_2: vec4f,
    weights: vec2f,
) -> vec4f {
    return weights.x * (plus_1 - minus_1) + weights.y * (plus_2 - minus_2);
}

// Weighted average of five samples in a row.
fn smooth_5_vec4f(
    minus_2: vec4f,
    minus_1: vec4f,
    centre: vec4f,
    plus_1: vec4f,
    plus_2: vec4f,
    weights: vec3f,
) -> vec4f {
    return weights.x * centre + weights.y * (minus_1 + plus_1) + weights.z * (minus_2 + plus_2);
}

// Derivative along x at the centre of a 5×5 block, for unit spacing.
fn along_x_5x5_vec4f(
    rows: array<array<vec4f, 5>, 5>,
    smoothing: vec3f,
    difference: vec2f,
) -> vec4f {
    return smooth_5_vec4f(
            difference_5_vec4f(rows[0][0], rows[0][1], rows[0][3], rows[0][4], difference),
            difference_5_vec4f(rows[1][0], rows[1][1], rows[1][3], rows[1][4], difference),
            difference_5_vec4f(rows[2][0], rows[2][1], rows[2][3], rows[2][4], difference),
            difference_5_vec4f(rows[3][0], rows[3][1], rows[3][3], rows[3][4], difference),
            difference_5_vec4f(rows[4][0], rows[4][1], rows[4][3], rows[4][4], difference),
            smoothing,
        );
}

// Derivative along y at the centre of a 5×5 block, for unit spacing.
fn along_y_5x5_vec4f(
    rows: array<array<vec4f, 5>, 5>,
    smoothing: vec3f,
    difference: vec2f,
) -> vec4f {
    return smooth_5_vec4f(
            difference_5_vec4f(rows[0][0], rows[1][0], rows[3][0], rows[4][0], difference),
            difference_5_vec4f(rows[0][1], rows[1][1], rows[3][1], rows[4][1], difference),
            difference_5_vec4f(rows[0][2], rows[1][2], rows[3][2], rows[4][2], difference),
            difference_5_vec4f(rows[0][3], rows[1][3], rows[3][3], rows[4][3], difference),
            difference_5_vec4f(rows[0][4], rows[1][4], rows[3][4], rows[4][4], difference),
            smoothing,
        );
}

/// Returns an estimate of the gradient of a 2D scalar field at the centre of a
/// 5×5 block of samples, from Scharr's 5×5 kernel.
///
/// Use it when the gradient's direction matters more than its cost, such as
/// for orientation histograms or optical flow. For sine waves with equal
/// spacing on both axes and at least 4 samples per wavelength, the direction
/// is within 0.02° of the true one, against 0.2° for
/// [`farid_simoncelli_gradient_2d`], 0.4° for [`scharr_gradient_2d`] and 3.3°
/// for [`sobel_gradient_2d`].
///
/// The wider block blurs fine detail more, which shortens the gradient. For a
/// sine wave along an axis with 8 samples per wavelength, the result is 0.81
/// times the true length, against 0.90 for the 3×3 kernels.
///
/// `rows[j][i]` is the sample at `p` plus `(i - 2) * spacing.x` along x and
/// `(j - 2) * spacing.y` along y. `rows[2][2]` doesn't affect the result.
///
/// Each component differences the samples 1 and 2 steps either side of `p`
/// along its axis with weights 0.33276 and 0.08362. It then smooths those
/// differences along the other axis with weights 0.0233, 0.2415, 0.4704,
/// 0.2415 and 0.0233, and divides by that component of `spacing`.
///
/// Both components of `spacing` must be positive.
@must_use public fn scharr_5x5_gradient_2d(rows: array<array<f32, 5>, 5>, spacing: vec2f) -> vec2f {
    return vec2f(
            along_x_5x5_f32(rows, scharr_5x5_smoothing, scharr_5x5_difference),
            along_y_5x5_f32(rows, scharr_5x5_smoothing, scharr_5x5_difference),
        ) / spacing;
}

/// Returns the Farid–Simoncelli estimate of the gradient of a 2D scalar field
/// at the centre of a 5×5 block of samples.
///
/// Prefer [`scharr_5x5_gradient_2d`], which takes the same samples and gives a
/// more accurate direction, unless you need to match this kernel. For sine
/// waves with equal spacing on both axes and at least 4 samples per
/// wavelength, this one's direction is within 0.2° of the true one.
///
/// The wide block blurs fine detail, which shortens the gradient. For a sine
/// wave along an axis with 8 samples per wavelength, the result is 0.78 times
/// the true length.
///
/// `rows[j][i]` is the sample at `p` plus `(i - 2) * spacing.x` along x and
/// `(j - 2) * spacing.y` along y. `rows[2][2]` doesn't affect the result.
///
/// Each component differences the samples 1 and 2 steps either side of `p`
/// along its axis with weights 0.27898 and 0.11051. It then smooths those
/// differences along the other axis with weights 0.037659, 0.249153, 0.426376,
/// 0.249153 and 0.037659, and divides by that component of `spacing`.
///
/// Farid and Simoncelli published two 5-sample sets. This is the one designed
/// for first derivatives alone, not the one designed together with a second
/// derivative. Its published derivative weights are slightly smaller, so the
/// published kernel's response is about `0.9918 * spacing` times this result.
/// Divide a threshold for that response by `0.9918 * spacing` to use it here.
///
/// Both components of `spacing` must be positive.
@must_use
public fn farid_simoncelli_gradient_2d(rows: array<array<f32, 5>, 5>, spacing: vec2f) -> vec2f {
    return vec2f(
            along_x_5x5_f32(rows, farid_simoncelli_smoothing, farid_simoncelli_difference),
            along_y_5x5_f32(rows, farid_simoncelli_smoothing, farid_simoncelli_difference),
        ) / spacing;
}

/// Returns the Sobel estimate of the gradient of every channel of a 2D image
/// at the centre of a 3×3 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`sobel_gradient_2d`] gives for it alone.
///
/// `row_minus`, `row_centre` and `row_plus` are the rows at `p - spacing.y`,
/// `p` and `p + spacing.y`. Their elements `0`, `1` and `2` are the samples at
/// `p - spacing.x`, `p` and `p + spacing.x` along x. `row_centre[1]` doesn't
/// affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family sobel_jacobian
/// @variant type=vec2f
@must_use
public fn sobel_jacobian_vec2f(
    row_minus: array<vec2f, 3>,
    row_centre: array<vec2f, 3>,
    row_plus: array<vec2f, 3>,
    spacing: vec2f,
) -> mat2x2f {
    // Difference each opposite pair first, so nearby samples cancel exactly.
    let along_x = 1.0 * ((row_minus[2] - row_minus[0]) + (row_plus[2] - row_plus[0]))
        + 2.0 * (row_centre[2] - row_centre[0]);
    let along_y = 1.0 * ((row_plus[0] - row_minus[0]) + (row_plus[2] - row_minus[2]))
        + 2.0 * (row_plus[1] - row_minus[1]);
    return mat2x2f(
            along_x / (8.0 * spacing.x),
            along_y / (8.0 * spacing.y),
        );
}

/// Returns the Sobel estimate of the gradient of every channel of a 2D image
/// at the centre of a 3×3 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`sobel_gradient_2d`] gives for it alone.
///
/// `row_minus`, `row_centre` and `row_plus` are the rows at `p - spacing.y`,
/// `p` and `p + spacing.y`. Their elements `0`, `1` and `2` are the samples at
/// `p - spacing.x`, `p` and `p + spacing.x` along x. `row_centre[1]` doesn't
/// affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family sobel_jacobian
/// @variant type=vec3f
@must_use
public fn sobel_jacobian_vec3f(
    row_minus: array<vec3f, 3>,
    row_centre: array<vec3f, 3>,
    row_plus: array<vec3f, 3>,
    spacing: vec2f,
) -> mat2x3f {
    // Difference each opposite pair first, so nearby samples cancel exactly.
    let along_x = 1.0 * ((row_minus[2] - row_minus[0]) + (row_plus[2] - row_plus[0]))
        + 2.0 * (row_centre[2] - row_centre[0]);
    let along_y = 1.0 * ((row_plus[0] - row_minus[0]) + (row_plus[2] - row_minus[2]))
        + 2.0 * (row_plus[1] - row_minus[1]);
    return mat2x3f(along_x / (8.0 * spacing.x), along_y / (8.0 * spacing.y));
}

/// Returns the Sobel estimate of the gradient of every channel of a 2D image
/// at the centre of a 3×3 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`sobel_gradient_2d`] gives for it alone.
///
/// `row_minus`, `row_centre` and `row_plus` are the rows at `p - spacing.y`,
/// `p` and `p + spacing.y`. Their elements `0`, `1` and `2` are the samples at
/// `p - spacing.x`, `p` and `p + spacing.x` along x. `row_centre[1]` doesn't
/// affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family sobel_jacobian
/// @variant type=vec4f
@must_use
public fn sobel_jacobian_vec4f(
    row_minus: array<vec4f, 3>,
    row_centre: array<vec4f, 3>,
    row_plus: array<vec4f, 3>,
    spacing: vec2f,
) -> mat2x4f {
    // Difference each opposite pair first, so nearby samples cancel exactly.
    let along_x = 1.0 * ((row_minus[2] - row_minus[0]) + (row_plus[2] - row_plus[0]))
        + 2.0 * (row_centre[2] - row_centre[0]);
    let along_y = 1.0 * ((row_plus[0] - row_minus[0]) + (row_plus[2] - row_minus[2]))
        + 2.0 * (row_plus[1] - row_minus[1]);
    return mat2x4f(along_x / (8.0 * spacing.x), along_y / (8.0 * spacing.y));
}

/// Returns the Scharr estimate of the gradient of every channel of a 2D image
/// at the centre of a 3×3 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`scharr_gradient_2d`] gives for it alone.
///
/// `row_minus`, `row_centre` and `row_plus` are the rows at `p - spacing.y`,
/// `p` and `p + spacing.y`. Their elements `0`, `1` and `2` are the samples at
/// `p - spacing.x`, `p` and `p + spacing.x` along x. `row_centre[1]` doesn't
/// affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family scharr_jacobian
/// @variant type=vec2f
@must_use
public fn scharr_jacobian_vec2f(
    row_minus: array<vec2f, 3>,
    row_centre: array<vec2f, 3>,
    row_plus: array<vec2f, 3>,
    spacing: vec2f,
) -> mat2x2f {
    // Difference each opposite pair first, so nearby samples cancel exactly.
    let along_x = 3.0 * ((row_minus[2] - row_minus[0]) + (row_plus[2] - row_plus[0]))
        + 10.0 * (row_centre[2] - row_centre[0]);
    let along_y = 3.0 * ((row_plus[0] - row_minus[0]) + (row_plus[2] - row_minus[2]))
        + 10.0 * (row_plus[1] - row_minus[1]);
    return mat2x2f(
            along_x / (32.0 * spacing.x),
            along_y / (32.0 * spacing.y),
        );
}

/// Returns the Scharr estimate of the gradient of every channel of a 2D image
/// at the centre of a 3×3 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`scharr_gradient_2d`] gives for it alone.
///
/// `row_minus`, `row_centre` and `row_plus` are the rows at `p - spacing.y`,
/// `p` and `p + spacing.y`. Their elements `0`, `1` and `2` are the samples at
/// `p - spacing.x`, `p` and `p + spacing.x` along x. `row_centre[1]` doesn't
/// affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family scharr_jacobian
/// @variant type=vec3f
@must_use
public fn scharr_jacobian_vec3f(
    row_minus: array<vec3f, 3>,
    row_centre: array<vec3f, 3>,
    row_plus: array<vec3f, 3>,
    spacing: vec2f,
) -> mat2x3f {
    // Difference each opposite pair first, so nearby samples cancel exactly.
    let along_x = 3.0 * ((row_minus[2] - row_minus[0]) + (row_plus[2] - row_plus[0]))
        + 10.0 * (row_centre[2] - row_centre[0]);
    let along_y = 3.0 * ((row_plus[0] - row_minus[0]) + (row_plus[2] - row_minus[2]))
        + 10.0 * (row_plus[1] - row_minus[1]);
    return mat2x3f(along_x / (32.0 * spacing.x), along_y / (32.0 * spacing.y));
}

/// Returns the Scharr estimate of the gradient of every channel of a 2D image
/// at the centre of a 3×3 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`scharr_gradient_2d`] gives for it alone.
///
/// `row_minus`, `row_centre` and `row_plus` are the rows at `p - spacing.y`,
/// `p` and `p + spacing.y`. Their elements `0`, `1` and `2` are the samples at
/// `p - spacing.x`, `p` and `p + spacing.x` along x. `row_centre[1]` doesn't
/// affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family scharr_jacobian
/// @variant type=vec4f
@must_use
public fn scharr_jacobian_vec4f(
    row_minus: array<vec4f, 3>,
    row_centre: array<vec4f, 3>,
    row_plus: array<vec4f, 3>,
    spacing: vec2f,
) -> mat2x4f {
    // Difference each opposite pair first, so nearby samples cancel exactly.
    let along_x = 3.0 * ((row_minus[2] - row_minus[0]) + (row_plus[2] - row_plus[0]))
        + 10.0 * (row_centre[2] - row_centre[0]);
    let along_y = 3.0 * ((row_plus[0] - row_minus[0]) + (row_plus[2] - row_minus[2]))
        + 10.0 * (row_plus[1] - row_minus[1]);
    return mat2x4f(along_x / (32.0 * spacing.x), along_y / (32.0 * spacing.y));
}

/// Returns the Prewitt estimate of the gradient of every channel of a 2D image
/// at the centre of a 3×3 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`prewitt_gradient_2d`] gives for it alone.
///
/// `row_minus`, `row_centre` and `row_plus` are the rows at `p - spacing.y`,
/// `p` and `p + spacing.y`. Their elements `0`, `1` and `2` are the samples at
/// `p - spacing.x`, `p` and `p + spacing.x` along x. `row_centre[1]` doesn't
/// affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family prewitt_jacobian
/// @variant type=vec2f
@must_use
public fn prewitt_jacobian_vec2f(
    row_minus: array<vec2f, 3>,
    row_centre: array<vec2f, 3>,
    row_plus: array<vec2f, 3>,
    spacing: vec2f,
) -> mat2x2f {
    // Difference each opposite pair first, so nearby samples cancel exactly.
    let along_x = 1.0 * ((row_minus[2] - row_minus[0]) + (row_plus[2] - row_plus[0]))
        + 1.0 * (row_centre[2] - row_centre[0]);
    let along_y = 1.0 * ((row_plus[0] - row_minus[0]) + (row_plus[2] - row_minus[2]))
        + 1.0 * (row_plus[1] - row_minus[1]);
    return mat2x2f(
            along_x / (6.0 * spacing.x),
            along_y / (6.0 * spacing.y),
        );
}

/// Returns the Prewitt estimate of the gradient of every channel of a 2D image
/// at the centre of a 3×3 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`prewitt_gradient_2d`] gives for it alone.
///
/// `row_minus`, `row_centre` and `row_plus` are the rows at `p - spacing.y`,
/// `p` and `p + spacing.y`. Their elements `0`, `1` and `2` are the samples at
/// `p - spacing.x`, `p` and `p + spacing.x` along x. `row_centre[1]` doesn't
/// affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family prewitt_jacobian
/// @variant type=vec3f
@must_use
public fn prewitt_jacobian_vec3f(
    row_minus: array<vec3f, 3>,
    row_centre: array<vec3f, 3>,
    row_plus: array<vec3f, 3>,
    spacing: vec2f,
) -> mat2x3f {
    // Difference each opposite pair first, so nearby samples cancel exactly.
    let along_x = 1.0 * ((row_minus[2] - row_minus[0]) + (row_plus[2] - row_plus[0]))
        + 1.0 * (row_centre[2] - row_centre[0]);
    let along_y = 1.0 * ((row_plus[0] - row_minus[0]) + (row_plus[2] - row_minus[2]))
        + 1.0 * (row_plus[1] - row_minus[1]);
    return mat2x3f(along_x / (6.0 * spacing.x), along_y / (6.0 * spacing.y));
}

/// Returns the Prewitt estimate of the gradient of every channel of a 2D image
/// at the centre of a 3×3 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`prewitt_gradient_2d`] gives for it alone.
///
/// `row_minus`, `row_centre` and `row_plus` are the rows at `p - spacing.y`,
/// `p` and `p + spacing.y`. Their elements `0`, `1` and `2` are the samples at
/// `p - spacing.x`, `p` and `p + spacing.x` along x. `row_centre[1]` doesn't
/// affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family prewitt_jacobian
/// @variant type=vec4f
@must_use
public fn prewitt_jacobian_vec4f(
    row_minus: array<vec4f, 3>,
    row_centre: array<vec4f, 3>,
    row_plus: array<vec4f, 3>,
    spacing: vec2f,
) -> mat2x4f {
    // Difference each opposite pair first, so nearby samples cancel exactly.
    let along_x = 1.0 * ((row_minus[2] - row_minus[0]) + (row_plus[2] - row_plus[0]))
        + 1.0 * (row_centre[2] - row_centre[0]);
    let along_y = 1.0 * ((row_plus[0] - row_minus[0]) + (row_plus[2] - row_minus[2]))
        + 1.0 * (row_plus[1] - row_minus[1]);
    return mat2x4f(along_x / (6.0 * spacing.x), along_y / (6.0 * spacing.y));
}

/// Returns the Scharr 5×5 estimate of the gradient of every channel of a
/// 2D image at the centre of a 5×5 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`scharr_5x5_gradient_2d`] gives for it alone, up to rounding.
///
/// `rows[j][i]` is the sample at `p` plus `(i - 2) * spacing.x` along x and
/// `(j - 2) * spacing.y` along y. `rows[2][2]` doesn't affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family scharr_5x5_jacobian
/// @variant type=vec2f
@must_use
public fn scharr_5x5_jacobian_vec2f(rows: array<array<vec2f, 5>, 5>, spacing: vec2f) -> mat2x2f {
    return mat2x2f(
            along_x_5x5_vec2f(rows, scharr_5x5_smoothing, scharr_5x5_difference) / spacing.x,
            along_y_5x5_vec2f(rows, scharr_5x5_smoothing, scharr_5x5_difference) / spacing.y,
        );
}

/// Returns the Scharr 5×5 estimate of the gradient of every channel of a
/// 2D image at the centre of a 5×5 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`scharr_5x5_gradient_2d`] gives for it alone, up to rounding.
///
/// `rows[j][i]` is the sample at `p` plus `(i - 2) * spacing.x` along x and
/// `(j - 2) * spacing.y` along y. `rows[2][2]` doesn't affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family scharr_5x5_jacobian
/// @variant type=vec3f
@must_use
public fn scharr_5x5_jacobian_vec3f(rows: array<array<vec3f, 5>, 5>, spacing: vec2f) -> mat2x3f {
    return mat2x3f(
            along_x_5x5_vec3f(rows, scharr_5x5_smoothing, scharr_5x5_difference) / spacing.x,
            along_y_5x5_vec3f(rows, scharr_5x5_smoothing, scharr_5x5_difference) / spacing.y,
        );
}

/// Returns the Scharr 5×5 estimate of the gradient of every channel of a
/// 2D image at the centre of a 5×5 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`scharr_5x5_gradient_2d`] gives for it alone, up to rounding.
///
/// `rows[j][i]` is the sample at `p` plus `(i - 2) * spacing.x` along x and
/// `(j - 2) * spacing.y` along y. `rows[2][2]` doesn't affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family scharr_5x5_jacobian
/// @variant type=vec4f
@must_use
public fn scharr_5x5_jacobian_vec4f(rows: array<array<vec4f, 5>, 5>, spacing: vec2f) -> mat2x4f {
    return mat2x4f(
            along_x_5x5_vec4f(rows, scharr_5x5_smoothing, scharr_5x5_difference) / spacing.x,
            along_y_5x5_vec4f(rows, scharr_5x5_smoothing, scharr_5x5_difference) / spacing.y,
        );
}

/// Returns the Farid–Simoncelli estimate of the gradient of every channel of a
/// 2D image at the centre of a 5×5 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`farid_simoncelli_gradient_2d`] gives for it alone, up to rounding.
///
/// `rows[j][i]` is the sample at `p` plus `(i - 2) * spacing.x` along x and
/// `(j - 2) * spacing.y` along y. `rows[2][2]` doesn't affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family farid_simoncelli_jacobian
/// @variant type=vec2f
@must_use
public fn farid_simoncelli_jacobian_vec2f(
    rows: array<array<vec2f, 5>, 5>,
    spacing: vec2f,
) -> mat2x2f {
    return mat2x2f(
            along_x_5x5_vec2f(rows, farid_simoncelli_smoothing, farid_simoncelli_difference)
            / spacing.x,
            along_y_5x5_vec2f(rows, farid_simoncelli_smoothing, farid_simoncelli_difference)
            / spacing.y,
        );
}

/// Returns the Farid–Simoncelli estimate of the gradient of every channel of a
/// 2D image at the centre of a 5×5 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`farid_simoncelli_gradient_2d`] gives for it alone, up to rounding.
///
/// `rows[j][i]` is the sample at `p` plus `(i - 2) * spacing.x` along x and
/// `(j - 2) * spacing.y` along y. `rows[2][2]` doesn't affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family farid_simoncelli_jacobian
/// @variant type=vec3f
@must_use
public fn farid_simoncelli_jacobian_vec3f(
    rows: array<array<vec3f, 5>, 5>,
    spacing: vec2f,
) -> mat2x3f {
    return mat2x3f(
            along_x_5x5_vec3f(rows, farid_simoncelli_smoothing, farid_simoncelli_difference)
            / spacing.x,
            along_y_5x5_vec3f(rows, farid_simoncelli_smoothing, farid_simoncelli_difference)
            / spacing.y,
        );
}

/// Returns the Farid–Simoncelli estimate of the gradient of every channel of a
/// 2D image at the centre of a 5×5 block of samples.
///
/// Column `0` of the result is the derivative of every channel along x, and
/// column `1` the derivative along y. Each channel gets the gradient that
/// [`farid_simoncelli_gradient_2d`] gives for it alone, up to rounding.
///
/// `rows[j][i]` is the sample at `p` plus `(i - 2) * spacing.x` along x and
/// `(j - 2) * spacing.y` along y. `rows[2][2]` doesn't affect the result.
///
/// Both components of `spacing` must be positive.
///
/// @family farid_simoncelli_jacobian
/// @variant type=vec4f
@must_use
public fn farid_simoncelli_jacobian_vec4f(
    rows: array<array<vec4f, 5>, 5>,
    spacing: vec2f,
) -> mat2x4f {
    return mat2x4f(
            along_x_5x5_vec4f(rows, farid_simoncelli_smoothing, farid_simoncelli_difference)
            / spacing.x,
            along_y_5x5_vec4f(rows, farid_simoncelli_smoothing, farid_simoncelli_difference)
            / spacing.y,
        );
}

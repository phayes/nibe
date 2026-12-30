// Generated from src/shaders/geom/screen_barycentric.wesl.j2. Do not edit.
//! Interpolate values across a projected triangle and find how quickly they
//! change across the screen.
//!
//! If a compute shader knows which triangle covers a pixel, it still needs to
//! work out how much each corner contributes. [`screen_barycentric`] returns
//! those three [barycentric
//! weights](https://en.wikipedia.org/wiki/Barycentric_coordinate_system),
//! corrected for perspective, and their rates of change across the screen. This
//! is useful when shading a visibility buffer without access to interpolated
//! fragment attributes or `dpdx`.
//!
//! Combine the three corner values using `weights` to get the value at the
//! pixel. Use `ddx` and `ddy` in place of `weights` to find its change per
//! pixel along each axis. For example, `textureSampleGrad` needs both rates to
//! filter a texture.
//!
//! ```wesl
//! import nibe_gpu::geom::barycentric::barycentric_interpolate_vec2f;
//! import nibe_gpu::geom::screen_barycentric::screen_barycentric;
//! import nibe_gpu::sampling::texel::texel_centre_uv_2d;
//!
//! @group(0) @binding(0) var colour_map: texture_2d<f32>;
//! @group(0) @binding(1) var linear_repeat: sampler;
//!
//! // Samples `colour_map` at `pixel` on a triangle with clip positions `a`, `b`
//! // and `c` and texture coordinates `uv_a`, `uv_b` and `uv_c`.
//! fn sample_colour(pixel: vec2u, size: vec2u, a: vec4f, b: vec4f, c: vec4f, uv_a: vec2f, uv_b: vec2f, uv_c: vec2f) -> vec4f {
//!     let at = screen_barycentric(texel_centre_uv_2d(pixel, size), a, b, c, vec2f(size));
//!     let uv = barycentric_interpolate_vec2f(at.weights, uv_a, uv_b, uv_c);
//!     let ddx = barycentric_interpolate_vec2f(at.ddx, uv_a, uv_b, uv_c);
//!     let ddy = barycentric_interpolate_vec2f(at.ddy, uv_a, uv_b, uv_c);
//!     return textureSampleGrad(colour_map, linear_repeat, uv, ddx, ddy);
//! }
//! ```
//!
//! Large offsets common to all corners reduce gradient accuracy. Subtract the
//! shared offset first. For distant positions, use coordinates relative to the
//! camera.

import nibe_gpu::math::float::reciprocal::div_or_vec3f;

/// Each corner's contribution at a pixel and how it changes across the screen.
/// The three components of every field correspond to `a`, `b` and `c`, in
/// order.
public struct ScreenBarycentric {
    /// The corner weights sum to 1 up to rounding. All are zero if the pixel
    /// cannot see the triangle's plane.
    weights: vec3f,

    /// Rate of change of `weights` per pixel to the right. The components sum
    /// to 0 up to rounding.
    ddx: vec3f,

    /// Rate of change of `weights` per pixel downwards. The components sum to 0
    /// up to rounding.
    ddy: vec3f,
}

/// Returns the perspective-correct contribution of each triangle corner at `uv`
/// and the change in each weight per pixel.
///
/// - Measure `uv` from (0, 0) at the viewport's top left to (1, 1) at its
///   bottom right, as in
///   [`clip_to_uv`](nibe_gpu::transforms::projection::clip_to_uv). Use
///   `(vec2f(pixel) + 0.5) / viewport_size` for a pixel centre.
/// - Pass `a`, `b` and `c` in clip space before dividing by `w`, in either
///   winding order. The function ignores `z`. To match a rendered image, use
///   the same positions, including any camera jitter.
/// - Give `viewport_size` in pixels, width first. Both dimensions must be
///   positive.
///
/// Both perspective and orthographic projections work. You can pass the
/// original triangle even if the hardware clipped it. Corners may have zero or
/// negative `w`, including corners behind the eye.
///
/// Outside the triangle, the weights extend interpolation across its plane. One
/// or two weights are then negative. To test whether the pixel sees the
/// triangle, check that all weights are nonnegative and at least one is
/// positive. This test ignores the near and far clipping planes.
///
/// `ddx` and `ddy` give the exact derivatives at `uv`, scaled to one pixel.
/// They let `textureSampleGrad` estimate the area of texture under the pixel
/// even if a neighbour misses the triangle or looks past its horizon.
///
/// `dpdx` and `dpdy` use differences between pixels. These can differ
/// noticeably from derivatives when depth changes rapidly. To get a difference,
/// evaluate both pixels and subtract their weights unless either result is all
/// zero.
///
/// All three fields are zero if the pixel cannot see the plane in front of the
/// eye. This happens in either of these cases.
///
/// - The projected triangle has zero area. Its corners coincide or lie on one
///   line, or the triangle is exactly edge-on. Rounding can mask this case as
///   described below.
/// - At this pixel the plane lies behind the eye or the viewing ray runs
///   parallel to it.
///
/// Inside the triangle, use the following estimates to judge accuracy. Actual
/// errors can be a few times larger. Measure gradient error relative to the
/// largest component across both `ddx` and `ddy`.
///
/// - For a triangle no longer than the viewport, expect weight and gradient
///   errors of about 1e-7 times the viewport size divided by the triangle's
///   smallest height, both in pixels. A triangle one pixel thick in a viewport
///   1920 pixels wide gives about 2e-4. Distance from the eye alone has no
///   effect. A thin triangle extending far off screen can have hundreds of
///   times this error.
/// - If the triangle extends far beyond the visible point, expect gradient
///   errors of about 1e-7 times the largest corner `w` divided by the visible
///   point's `w`. This effect does not apply to weights.
/// - If a corner is much closer than the visible point, expect weight and
///   gradient errors of about 1e-7 times the visible point's `w` divided by the
///   largest magnitude among that corner's `x`, `y` and `w`.
/// - When effects overlap, multiply the first estimate by the larger applicable
///   ratio from the two depth estimates.
///
/// For a long thin triangle nearly parallel to a screen axis, one gradient can
/// be much smaller than the other. Its error can overwhelm it entirely while
/// remaining small relative to the larger gradient.
///
/// The following conditions together guarantee that the inputs are in range.
///
/// - All three corners are on screen with `w` from 2^-8 to 2^12.
/// - Each clip `x` and `y` is zero or has magnitude at least 2^-32.
/// - Viewport width and height are each 1 to 16384 pixels.
/// - The pixel lies inside the triangle at least a quarter of a pixel from
///   every edge.
///
/// The accuracy estimates still apply even within this range.
///
/// Other inputs also work if they meet both general requirements below. Outside
/// these requirements the result is unspecified.
///
/// First, each of the following intermediate values must remain finite after
/// rounding. Each must be zero or have magnitude at least 2^-126.
///
/// - Both `2 * uv` and the resulting pixel position `ndc` in normalized device
///   coordinates, which run from -1 to 1 across the screen with y up.
/// - Each corner's offset `xy - ndc * w` from the pixel and the product
///   `ndc * w`.
/// - Each pair of offsets' cross product, both products in that subtraction,
///   and the sums of any two and all three cross products.
/// - Each weight, its product with the corresponding corner's `w`, and the sums
///   of any two and all three products. The full sum gives the visible point's
///   `w`.
/// - Differences between offsets, their products with the visible point's `w`,
///   and gradients per unit of `ndc`.
/// - Pixel size in `ndc` (`2 / viewport_size`) and the returned gradients per
///   pixel.
///
/// Second, for both the sum of the three cross products and the visible point's
/// `w`, the total rounding error must be smaller in magnitude than the sum
/// itself. Nearly cancelling terms can violate this rule. For example, a nearly
/// edge-on triangle can produce huge weights. The visible point can then appear
/// much farther away or even behind the eye, giving zeros in the latter case.
///
/// An exactly zero sum is the exception. This can occur for collinear corners
/// or an exactly edge-on triangle. If the computed sum is also zero, the
/// function returns zeros. Otherwise the result is unspecified.
@must_use
public fn screen_barycentric(
    uv: vec2f,
    a: vec4f,
    b: vec4f,
    c: vec4f,
    viewport_size: vec2f,
) -> ScreenBarycentric {
    // Centre the xy coordinates on the pixel before any division by `w` to
    // preserve precision for small triangles.
    let ndc = vec2f(2.0 * uv.x - 1.0, 1.0 - 2.0 * uv.y);
    let w = vec3f(a.w, b.w, c.w);
    let x = vec3f(a.x, b.x, c.x) - ndc.x * w;
    let y = vec3f(a.y, b.y, c.y) - ndc.y * w;

    // The weighted offsets must sum to zero in x and y. The signed areas
    // `cross_2d(b, c)`, `cross_2d(c, a)` and `cross_2d(a, b)` give the relative
    // weights.
    //
    // Clamping to the `f32` range leaves the partial sum unchanged and stops
    // the compiler from reordering the additions. A different order can round
    // the total to zero for a very thin triangle, making it appear edge-on.
    const largest = 3.4028234663852886e38;
    let areas = cross(x, y);
    let total = clamp(areas.x + areas.y, -largest, largest) + areas.z;
    let weights = div_or_vec3f(areas, vec3f(total), vec3f(0.0));

    // Recover the visible point's clip `w`. Zero weights give zero. For an
    // edge-on triangle only the eye lies on both the ray and the plane, so `w`
    // is also zero.
    //
    // Its sign and size can be trusted when `Σ(e * |w|) + 3u * Σ|weights * w| < |hit_w|`, where
    // `u = 2^-23`. Here `e = (E + |weights| * T) / |total| + 2.5u * |weights|` estimates the
    // largest error of each weight, where `E` and `T` bound the rounding errors of `areas` and
    // `total`. The sum `total` can be trusted when `T < |total|`.
    let hit_w = dot(weights, w);
    if hit_w <= 0.0 {
        return ScreenBarycentric(vec3f(0.0), vec3f(0.0), vec3f(0.0));
    }

    // The derivative of `areas / total` along either NDC axis depends only on
    // `hit_w` and the edge opposite each corner.
    let by_ndc_x = hit_w * (y.yzx - y.zxy) / total;
    let by_ndc_y = hit_w * (x.zxy - x.yzx) / total;

    // Scale by `2 / viewport_size` per pixel and reverse y because NDC y
    // increases upwards.
    return ScreenBarycentric(
            weights,
            by_ndc_x * (2.0 / viewport_size.x),
            by_ndc_y * (-2.0 / viewport_size.y),
        );
}

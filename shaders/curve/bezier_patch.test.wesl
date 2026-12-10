// Generated from src/shaders/curve/bezier_patch.test.wesl.j2. Do not edit.
import nibe_gpu::curve::bezier::CubicBezier_f32;
import nibe_gpu::curve::bezier_patch::{BicubicBezierPatch_f32, BilinearPatch_f32};

import nibe_gpu::curve::bezier_patch::bilinear_patch_point_f32;

import nibe_gpu::curve::bezier_patch::bilinear_patch_derivative_u_f32;

import nibe_gpu::curve::bezier_patch::bilinear_patch_derivative_v_f32;

import nibe_gpu::curve::bezier_patch::bilinear_patch_second_derivative_uv_f32;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_point_f32;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_derivative_u_f32;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_derivative_v_f32;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_second_derivative_uu_f32;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_second_derivative_vv_f32;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_second_derivative_uv_f32;

import nibe_gpu::math::float::comparison::approx_eq_abs_f32;

import nibe_gpu::curve::bezier::CubicBezier_vec2f;
import nibe_gpu::curve::bezier_patch::{BicubicBezierPatch_vec2f, BilinearPatch_vec2f};

import nibe_gpu::curve::bezier_patch::bilinear_patch_point_vec2f;

import nibe_gpu::curve::bezier_patch::bilinear_patch_derivative_u_vec2f;

import nibe_gpu::curve::bezier_patch::bilinear_patch_derivative_v_vec2f;

import nibe_gpu::curve::bezier_patch::bilinear_patch_second_derivative_uv_vec2f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_point_vec2f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_derivative_u_vec2f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_derivative_v_vec2f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_second_derivative_uu_vec2f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_second_derivative_vv_vec2f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_second_derivative_uv_vec2f;

import nibe_gpu::math::float::comparison::approx_eq_abs_vec2f;

import nibe_gpu::curve::bezier::CubicBezier_vec3f;
import nibe_gpu::curve::bezier_patch::{BicubicBezierPatch_vec3f, BilinearPatch_vec3f};

import nibe_gpu::curve::bezier_patch::bilinear_patch_point_vec3f;

import nibe_gpu::curve::bezier_patch::bilinear_patch_derivative_u_vec3f;

import nibe_gpu::curve::bezier_patch::bilinear_patch_derivative_v_vec3f;

import nibe_gpu::curve::bezier_patch::bilinear_patch_second_derivative_uv_vec3f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_point_vec3f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_derivative_u_vec3f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_derivative_v_vec3f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_second_derivative_uu_vec3f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_second_derivative_vv_vec3f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_second_derivative_uv_vec3f;

import nibe_gpu::math::float::comparison::approx_eq_abs_vec3f;

import nibe_gpu::curve::bezier::CubicBezier_vec4f;
import nibe_gpu::curve::bezier_patch::{BicubicBezierPatch_vec4f, BilinearPatch_vec4f};

import nibe_gpu::curve::bezier_patch::bilinear_patch_point_vec4f;

import nibe_gpu::curve::bezier_patch::bilinear_patch_derivative_u_vec4f;

import nibe_gpu::curve::bezier_patch::bilinear_patch_derivative_v_vec4f;

import nibe_gpu::curve::bezier_patch::bilinear_patch_second_derivative_uv_vec4f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_point_vec4f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_derivative_u_vec4f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_derivative_v_vec4f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_second_derivative_uu_vec4f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_second_derivative_vv_vec4f;

import nibe_gpu::curve::bezier_patch::bicubic_bezier_patch_second_derivative_uv_vec4f;

import nibe_gpu::math::float::comparison::approx_eq_abs_vec4f;

import nibe_gpu::curve::bezier_patch::{
    bicubic_bezier_patch_normal_vec3f,
    bilinear_patch_normal_vec3f
};

// The 1D control values below are small integers and `uv` components are
// multiples of 0.25, so every step is a dyadic rational. Expected values were
// worked out from the tensor-product Bernstein form.
// 1e-5 allows a few ULP of values below 40.
const tol = 0.00001;
// 1e-4 allows a few ULP of the second derivatives, below 300.
const second_tol = 0.0001;

// Bilinear corners 1, 5, -3, 2 and bicubic rows (1, 5, -3, 2), (0, 2, 4, 6),
// (3, -1, 0, 8), (2, 2, 2, 2), for `f32`.

fn bilinear_f32() -> BilinearPatch_f32 {
    return BilinearPatch_f32(1.0, 5.0, -3.0, 2.0);
}

fn bicubic_f32() -> BicubicBezierPatch_f32 {
    return BicubicBezierPatch_f32(
            CubicBezier_f32(1.0, 5.0, -3.0, 2.0),
            CubicBezier_f32(0.0, 2.0, 4.0, 6.0),
            CubicBezier_f32(3.0, -1.0, 0.0, 8.0),
            CubicBezier_f32(2.0, 2.0, 2.0, 2.0),
        );
}

@expects(vec4<bool>(true))
fn test_bilinear_patch_point_corners_f32() -> vec4<bool> {
    let p = bilinear_f32();
    return vec4(
            all(bilinear_patch_point_f32(p, vec2f(0.0, 0.0)) == p.p00),
            all(bilinear_patch_point_f32(p, vec2f(1.0, 0.0)) == p.p10),
            all(bilinear_patch_point_f32(p, vec2f(0.0, 1.0)) == p.p01),
            all(bilinear_patch_point_f32(p, vec2f(1.0, 1.0)) == p.p11),
        );
}

@expects(vec4<bool>(true))
fn test_bilinear_patch_point_and_derivatives_f32() -> vec4<bool> {
    // At (0.25, 0.75): edges 2 and -1.75 blend to -0.8125. At (0.75, 0.25):
    // edges 4 and 0.75 blend to 3.1875. The u derivative blends 4 and 5 by
    // v = 0.75 to 4.75; the v derivative blends -4 and -3 by u = 0.25 to -3.75.
    let p = bilinear_f32();
    let uv = vec2f(0.25, 0.75);
    return vec4(
            approx_eq_abs_f32(bilinear_patch_point_f32(p, uv), -0.8125, tol),
            approx_eq_abs_f32(bilinear_patch_point_f32(p, uv.yx), 3.1875, tol),
            approx_eq_abs_f32(bilinear_patch_derivative_u_f32(p, uv), 4.75, tol),
            approx_eq_abs_f32(bilinear_patch_derivative_v_f32(p, uv), -3.75, tol),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_point_corners_f32() -> vec4<bool> {
    let p = bicubic_f32();
    return vec4(
            all(bicubic_bezier_patch_point_f32(p, vec2f(0.0, 0.0)) == p.row0.p0),
            all(bicubic_bezier_patch_point_f32(p, vec2f(1.0, 0.0)) == p.row0.p3),
            all(bicubic_bezier_patch_point_f32(p, vec2f(0.0, 1.0)) == p.row3.p0),
            all(bicubic_bezier_patch_point_f32(p, vec2f(1.0, 1.0)) == p.row3.p3),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_point_and_derivatives_f32() -> vec4<bool> {
    // Sums of control values times Bernstein weights in u and v:
    // 739/512 = 1.443359375 at (0.25, 0.5) and 1.912109375 at (0.5, 0.25);
    // the u derivative is 0.5390625 and the v derivative -0.50390625 at
    // (0.25, 0.5).
    let p = bicubic_f32();
    let uv = vec2f(0.25, 0.5);
    return vec4(
            approx_eq_abs_f32(bicubic_bezier_patch_point_f32(p, uv), 1.4433594, tol),
            approx_eq_abs_f32(bicubic_bezier_patch_point_f32(p, uv.yx), 1.9121094, tol),
            approx_eq_abs_f32(bicubic_bezier_patch_derivative_u_f32(p, uv), 0.5390625, tol),
            approx_eq_abs_f32(bicubic_bezier_patch_derivative_v_f32(p, uv), -0.50390625, tol),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_edges_f32() -> vec4<bool> {
    // Edge v = 0 is row0, whose point at u = 0.25 is 2.140625 and whose
    // derivative there is -1.3125. Edge u = 1 is the curve 2, 6, 8, 2, which
    // is 5.75 at v = 0.5 with v derivative 1.5.
    let p = bicubic_f32();
    return vec4(
            approx_eq_abs_f32(bicubic_bezier_patch_point_f32(p, vec2f(0.25, 0.0)), 2.140625, tol),
            approx_eq_abs_f32(
                bicubic_bezier_patch_derivative_u_f32(p, vec2f(0.25, 0.0)),
                -1.3125,
                tol,
            ),
            approx_eq_abs_f32(bicubic_bezier_patch_point_f32(p, vec2f(1.0, 0.5)), 5.75, tol),
            approx_eq_abs_f32(bicubic_bezier_patch_derivative_v_f32(p, vec2f(1.0, 0.5)), 1.5, tol),
        );
}

@expects(vec3<bool>(true))
fn test_bilinear_patch_second_derivative_uv_f32() -> vec3<bool> {
    // (2 - -3) - (5 - 1) = 1, and for corners 5, 9, 2, -7,
    // (-7 - 2) - (9 - 5) = -13.
    let tilted = BilinearPatch_f32(5.0, 9.0, 2.0, -7.0);
    // A parallelogram with sides (3, -1, 2, 0.5) and (-2, 4, 1, 1) from
    // (1, 2, -1, 3), along no axis, whose mixed derivative is exactly zero.
    let parallelogram = BilinearPatch_f32(1.0, 4.0, -1.0, 2.0);
    return vec3(
            approx_eq_abs_f32(bilinear_patch_second_derivative_uv_f32(bilinear_f32()), 1.0, tol),
            approx_eq_abs_f32(bilinear_patch_second_derivative_uv_f32(tilted), -13.0, tol),
            all(bilinear_patch_second_derivative_uv_f32(parallelogram) == 0.0),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_f32() -> vec4<bool> {
    // Second partials of the Bernstein form: at (0.25, 0.5) uu is 129/16,
    // vv 321/64, and uv -423/64; at (0.5, 0.25) uv is 1053/64.
    let p = bicubic_f32();
    let uv = vec2f(0.25, 0.5);
    return vec4(
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_uu_f32(p, uv),
                8.0625,
                second_tol,
            ),
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_vv_f32(p, uv),
                5.015625,
                second_tol,
            ),
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_uv_f32(p, uv),
                -6.609375,
                second_tol,
            ),
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_uv_f32(p, uv.yx),
                16.453125,
                second_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_edges_f32() -> vec4<bool> {
    // On the edge v = 0, row0 has second derivative
    // 6 * (-12 * 0.75 + 13 * 0.25) = -34.5 at u = 0.25. At (0, 0):
    // vv = 6 * (1 - 0 + 3) = 24 and uv = 9 * ((2 - 0) - (5 - 1)) = -18. On the
    // edge u = 1, the curve 2, 6, 8, 2 has second derivative -39 at v = 0.75.
    let p = bicubic_f32();
    let corner = vec2f(0.0, 0.0);
    return vec4(
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_uu_f32(p, vec2f(0.25, 0.0)),
                -34.5,
                second_tol,
            ),
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_vv_f32(p, corner),
                24.0,
                second_tol,
            ),
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_uv_f32(p, corner),
                -18.0,
                second_tol,
            ),
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_vv_f32(p, vec2f(1.0, 0.75)),
                -39.0,
                second_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_swapped_f32() -> vec4<bool> {
    // With its rows reversed, the patch's edge v = 1 is the old row0, whose
    // second derivative at u = 0.25 is -34.5. With its grid transposed, u and
    // v swap: at (0.5, 0.25), uu is the old vv at (0.25, 0.5), 321/64, vv the
    // old uu, 129/16, and uv is unchanged, -423/64.
    let p = bicubic_f32();
    let flipped = BicubicBezierPatch_f32(p.row3, p.row2, p.row1, p.row0);
    let transposed = BicubicBezierPatch_f32(
            CubicBezier_f32(1.0, 0.0, 3.0, 2.0),
            CubicBezier_f32(5.0, 2.0, -1.0, 2.0),
            CubicBezier_f32(-3.0, 4.0, 0.0, 2.0),
            CubicBezier_f32(2.0, 6.0, 8.0, 2.0),
        );
    let uv = vec2f(0.5, 0.25);
    return vec4(
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_uu_f32(flipped, vec2f(0.25, 1.0)),
                -34.5,
                second_tol,
            ),
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_uu_f32(transposed, uv),
                5.015625,
                second_tol,
            ),
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_vv_f32(transposed, uv),
                8.0625,
                second_tol,
            ),
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_uv_f32(transposed, uv),
                -6.609375,
                second_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_of_bilinear_f32() -> vec4<bool> {
    // The bilinear patch with corners 9, 45, -27, 18 written as a bicubic one:
    // control point (i, j) is its point at (i / 3, j / 3). Both describe
    // 9 + 36u - 36v + 9uv, so uu and vv are zero and uv is 9 everywhere.
    let bicubic = BicubicBezierPatch_f32(
            CubicBezier_f32(9.0, 21.0, 33.0, 45.0),
            CubicBezier_f32(-3.0, 10.0, 23.0, 36.0),
            CubicBezier_f32(-15.0, -1.0, 13.0, 27.0),
            CubicBezier_f32(-27.0, -12.0, 3.0, 18.0),
        );
    let bilinear = BilinearPatch_f32(9.0, 45.0, -27.0, 18.0);
    let uv = vec2f(0.25, 0.5);
    return vec4(
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_uu_f32(bicubic, uv),
                0.0,
                second_tol,
            ) && approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_vv_f32(bicubic, uv),
                0.0,
                second_tol,
            ),
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_uv_f32(bicubic, uv),
                9.0,
                second_tol,
            ),
            approx_eq_abs_f32(
                bicubic_bezier_patch_second_derivative_uv_f32(bicubic, vec2f(0.75, 0.125)),
                9.0,
                second_tol,
            ),
            approx_eq_abs_f32(bilinear_patch_second_derivative_uv_f32(bilinear), 9.0, tol),
        );
}

@expects(vec4<bool>(true))
fn test_patches_share_edges_f32() -> vec4<bool> {
    // A second patch to the +u side of the first, sharing its u = 1 edge, and
    // a third to the +v side, sharing its v = 1 edge. Its other control
    // points differ, so only the shared edge can make the points equal.
    let a = bicubic_f32();
    let right = BicubicBezierPatch_f32(
            CubicBezier_f32(a.row0.p3, 7.0, -6.0, 9.0),
            CubicBezier_f32(a.row1.p3, 1.0, 3.0, -2.0),
            CubicBezier_f32(a.row2.p3, 0.0, 5.0, 4.0),
            CubicBezier_f32(a.row3.p3, -5.0, 6.0, 1.0),
        );
    let above = BicubicBezierPatch_f32(
            a.row3,
            CubicBezier_f32(9.0, -7.0, 3.0, 1.0),
            CubicBezier_f32(4.0, 4.0, -8.0, 0.0),
            CubicBezier_f32(-1.0, 6.0, 2.0, 5.0),
        );
    let b = bilinear_f32();
    let b_right = BilinearPatch_f32(b.p10, 9.0, b.p11, -7.0);
    let b_above = BilinearPatch_f32(b.p01, b.p11, 6.0, 4.0);
    return vec4(
            all(
                bicubic_bezier_patch_point_f32(a, vec2f(1.0, 0.375))
                == bicubic_bezier_patch_point_f32(right, vec2f(0.0, 0.375)),
            ),
            all(
                bicubic_bezier_patch_point_f32(a, vec2f(0.625, 1.0))
                == bicubic_bezier_patch_point_f32(above, vec2f(0.625, 0.0)),
            ),
            all(
                bilinear_patch_point_f32(b, vec2f(1.0, 0.375))
                == bilinear_patch_point_f32(b_right, vec2f(0.0, 0.375)),
            ),
            all(
                bilinear_patch_point_f32(b, vec2f(0.625, 1.0))
                == bilinear_patch_point_f32(b_above, vec2f(0.625, 0.0)),
            ),
        );
}

// Bilinear corners 1, 5, -3, 2 and bicubic rows (1, 5, -3, 2), (0, 2, 4, 6),
// (3, -1, 0, 8), (2, 2, 2, 2), for `vec2f`.

fn bilinear_vec2f() -> BilinearPatch_vec2f {
    return BilinearPatch_vec2f(
            vec2f(1.0, 2.0),
            vec2f(5.0, 10.0),
            vec2f(-3.0, -6.0),
            vec2f(2.0, 4.0),
        );
}

fn bicubic_vec2f() -> BicubicBezierPatch_vec2f {
    return BicubicBezierPatch_vec2f(
            CubicBezier_vec2f(
                vec2f(1.0, 2.0),
                vec2f(5.0, 10.0),
                vec2f(-3.0, -6.0),
                vec2f(2.0, 4.0),
            ),
            CubicBezier_vec2f(vec2f(0.0, 0.0), vec2f(2.0, 4.0), vec2f(4.0, 8.0), vec2f(6.0, 12.0)),
            CubicBezier_vec2f(
                vec2f(3.0, 6.0),
                vec2f(-1.0, -2.0),
                vec2f(0.0, 0.0),
                vec2f(8.0, 16.0),
            ),
            CubicBezier_vec2f(vec2f(2.0, 4.0), vec2f(2.0, 4.0), vec2f(2.0, 4.0), vec2f(2.0, 4.0)),
        );
}

@expects(vec4<bool>(true))
fn test_bilinear_patch_point_corners_vec2f() -> vec4<bool> {
    let p = bilinear_vec2f();
    return vec4(
            all(bilinear_patch_point_vec2f(p, vec2f(0.0, 0.0)) == p.p00),
            all(bilinear_patch_point_vec2f(p, vec2f(1.0, 0.0)) == p.p10),
            all(bilinear_patch_point_vec2f(p, vec2f(0.0, 1.0)) == p.p01),
            all(bilinear_patch_point_vec2f(p, vec2f(1.0, 1.0)) == p.p11),
        );
}

@expects(vec4<bool>(true))
fn test_bilinear_patch_point_and_derivatives_vec2f() -> vec4<bool> {
    // At (0.25, 0.75): edges 2 and -1.75 blend to -0.8125. At (0.75, 0.25):
    // edges 4 and 0.75 blend to 3.1875. The u derivative blends 4 and 5 by
    // v = 0.75 to 4.75; the v derivative blends -4 and -3 by u = 0.25 to -3.75.
    let p = bilinear_vec2f();
    let uv = vec2f(0.25, 0.75);
    return vec4(
            approx_eq_abs_vec2f(bilinear_patch_point_vec2f(p, uv), vec2f(-0.8125, -1.625), tol),
            approx_eq_abs_vec2f(bilinear_patch_point_vec2f(p, uv.yx), vec2f(3.1875, 6.375), tol),
            approx_eq_abs_vec2f(bilinear_patch_derivative_u_vec2f(p, uv), vec2f(4.75, 9.5), tol),
            approx_eq_abs_vec2f(bilinear_patch_derivative_v_vec2f(p, uv), vec2f(-3.75, -7.5), tol),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_point_corners_vec2f() -> vec4<bool> {
    let p = bicubic_vec2f();
    return vec4(
            all(bicubic_bezier_patch_point_vec2f(p, vec2f(0.0, 0.0)) == p.row0.p0),
            all(bicubic_bezier_patch_point_vec2f(p, vec2f(1.0, 0.0)) == p.row0.p3),
            all(bicubic_bezier_patch_point_vec2f(p, vec2f(0.0, 1.0)) == p.row3.p0),
            all(bicubic_bezier_patch_point_vec2f(p, vec2f(1.0, 1.0)) == p.row3.p3),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_point_and_derivatives_vec2f() -> vec4<bool> {
    // Sums of control values times Bernstein weights in u and v:
    // 739/512 = 1.443359375 at (0.25, 0.5) and 1.912109375 at (0.5, 0.25);
    // the u derivative is 0.5390625 and the v derivative -0.50390625 at
    // (0.25, 0.5).
    let p = bicubic_vec2f();
    let uv = vec2f(0.25, 0.5);
    return vec4(
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_point_vec2f(p, uv),
                vec2f(1.4433594, 2.8867188),
                tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_point_vec2f(p, uv.yx),
                vec2f(1.9121094, 3.8242188),
                tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_derivative_u_vec2f(p, uv),
                vec2f(0.5390625, 1.078125),
                tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_derivative_v_vec2f(p, uv),
                vec2f(-0.50390625, -1.0078125),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_edges_vec2f() -> vec4<bool> {
    // Edge v = 0 is row0, whose point at u = 0.25 is 2.140625 and whose
    // derivative there is -1.3125. Edge u = 1 is the curve 2, 6, 8, 2, which
    // is 5.75 at v = 0.5 with v derivative 1.5.
    let p = bicubic_vec2f();
    return vec4(
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_point_vec2f(p, vec2f(0.25, 0.0)),
                vec2f(2.140625, 4.28125),
                tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_derivative_u_vec2f(p, vec2f(0.25, 0.0)),
                vec2f(-1.3125, -2.625),
                tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_point_vec2f(p, vec2f(1.0, 0.5)),
                vec2f(5.75, 11.5),
                tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_derivative_v_vec2f(p, vec2f(1.0, 0.5)),
                vec2f(1.5, 3.0),
                tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_bilinear_patch_second_derivative_uv_vec2f() -> vec3<bool> {
    // (2 - -3) - (5 - 1) = 1, and for corners 5, 9, 2, -7,
    // (-7 - 2) - (9 - 5) = -13.
    let tilted = BilinearPatch_vec2f(
            vec2f(5.0, 10.0),
            vec2f(9.0, 18.0),
            vec2f(2.0, 4.0),
            vec2f(-7.0, -14.0),
        );
    // A parallelogram with sides (3, -1, 2, 0.5) and (-2, 4, 1, 1) from
    // (1, 2, -1, 3), along no axis, whose mixed derivative is exactly zero.
    let parallelogram = BilinearPatch_vec2f(
            vec2f(1.0, 2.0),
            vec2f(4.0, 1.0),
            vec2f(-1.0, 6.0),
            vec2f(2.0, 5.0),
        );
    return vec3(
            approx_eq_abs_vec2f(
                bilinear_patch_second_derivative_uv_vec2f(bilinear_vec2f()),
                vec2f(1.0, 2.0),
                tol,
            ),
            approx_eq_abs_vec2f(
                bilinear_patch_second_derivative_uv_vec2f(tilted),
                vec2f(-13.0, -26.0),
                tol,
            ),
            all(bilinear_patch_second_derivative_uv_vec2f(parallelogram) == vec2f(0.0, 0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_vec2f() -> vec4<bool> {
    // Second partials of the Bernstein form: at (0.25, 0.5) uu is 129/16,
    // vv 321/64, and uv -423/64; at (0.5, 0.25) uv is 1053/64.
    let p = bicubic_vec2f();
    let uv = vec2f(0.25, 0.5);
    return vec4(
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_uu_vec2f(p, uv),
                vec2f(8.0625, 16.125),
                second_tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_vv_vec2f(p, uv),
                vec2f(5.015625, 10.03125),
                second_tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_uv_vec2f(p, uv),
                vec2f(-6.609375, -13.21875),
                second_tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_uv_vec2f(p, uv.yx),
                vec2f(16.453125, 32.90625),
                second_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_edges_vec2f() -> vec4<bool> {
    // On the edge v = 0, row0 has second derivative
    // 6 * (-12 * 0.75 + 13 * 0.25) = -34.5 at u = 0.25. At (0, 0):
    // vv = 6 * (1 - 0 + 3) = 24 and uv = 9 * ((2 - 0) - (5 - 1)) = -18. On the
    // edge u = 1, the curve 2, 6, 8, 2 has second derivative -39 at v = 0.75.
    let p = bicubic_vec2f();
    let corner = vec2f(0.0, 0.0);
    return vec4(
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_uu_vec2f(p, vec2f(0.25, 0.0)),
                vec2f(-34.5, -69.0),
                second_tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_vv_vec2f(p, corner),
                vec2f(24.0, 48.0),
                second_tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_uv_vec2f(p, corner),
                vec2f(-18.0, -36.0),
                second_tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_vv_vec2f(p, vec2f(1.0, 0.75)),
                vec2f(-39.0, -78.0),
                second_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_swapped_vec2f() -> vec4<bool> {
    // With its rows reversed, the patch's edge v = 1 is the old row0, whose
    // second derivative at u = 0.25 is -34.5. With its grid transposed, u and
    // v swap: at (0.5, 0.25), uu is the old vv at (0.25, 0.5), 321/64, vv the
    // old uu, 129/16, and uv is unchanged, -423/64.
    let p = bicubic_vec2f();
    let flipped = BicubicBezierPatch_vec2f(p.row3, p.row2, p.row1, p.row0);
    let transposed = BicubicBezierPatch_vec2f(
            CubicBezier_vec2f(vec2f(1.0, 2.0), vec2f(0.0, 0.0), vec2f(3.0, 6.0), vec2f(2.0, 4.0)),
            CubicBezier_vec2f(
                vec2f(5.0, 10.0),
                vec2f(2.0, 4.0),
                vec2f(-1.0, -2.0),
                vec2f(2.0, 4.0),
            ),
            CubicBezier_vec2f(vec2f(-3.0, -6.0), vec2f(4.0, 8.0), vec2f(0.0, 0.0), vec2f(2.0, 4.0)),
            CubicBezier_vec2f(vec2f(2.0, 4.0), vec2f(6.0, 12.0), vec2f(8.0, 16.0), vec2f(2.0, 4.0)),
        );
    let uv = vec2f(0.5, 0.25);
    return vec4(
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_uu_vec2f(flipped, vec2f(0.25, 1.0)),
                vec2f(-34.5, -69.0),
                second_tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_uu_vec2f(transposed, uv),
                vec2f(5.015625, 10.03125),
                second_tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_vv_vec2f(transposed, uv),
                vec2f(8.0625, 16.125),
                second_tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_uv_vec2f(transposed, uv),
                vec2f(-6.609375, -13.21875),
                second_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_of_bilinear_vec2f() -> vec4<bool> {
    // The bilinear patch with corners 9, 45, -27, 18 written as a bicubic one:
    // control point (i, j) is its point at (i / 3, j / 3). Both describe
    // 9 + 36u - 36v + 9uv, so uu and vv are zero and uv is 9 everywhere.
    let bicubic = BicubicBezierPatch_vec2f(
            CubicBezier_vec2f(
                vec2f(9.0, 18.0),
                vec2f(21.0, 42.0),
                vec2f(33.0, 66.0),
                vec2f(45.0, 90.0),
            ),
            CubicBezier_vec2f(
                vec2f(-3.0, -6.0),
                vec2f(10.0, 20.0),
                vec2f(23.0, 46.0),
                vec2f(36.0, 72.0),
            ),
            CubicBezier_vec2f(
                vec2f(-15.0, -30.0),
                vec2f(-1.0, -2.0),
                vec2f(13.0, 26.0),
                vec2f(27.0, 54.0),
            ),
            CubicBezier_vec2f(
                vec2f(-27.0, -54.0),
                vec2f(-12.0, -24.0),
                vec2f(3.0, 6.0),
                vec2f(18.0, 36.0),
            ),
        );
    let bilinear = BilinearPatch_vec2f(
            vec2f(9.0, 18.0),
            vec2f(45.0, 90.0),
            vec2f(-27.0, -54.0),
            vec2f(18.0, 36.0),
        );
    let uv = vec2f(0.25, 0.5);
    return vec4(
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_uu_vec2f(bicubic, uv),
                vec2f(0.0, 0.0),
                second_tol,
            ) && approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_vv_vec2f(bicubic, uv),
                vec2f(0.0, 0.0),
                second_tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_uv_vec2f(bicubic, uv),
                vec2f(9.0, 18.0),
                second_tol,
            ),
            approx_eq_abs_vec2f(
                bicubic_bezier_patch_second_derivative_uv_vec2f(bicubic, vec2f(0.75, 0.125)),
                vec2f(9.0, 18.0),
                second_tol,
            ),
            approx_eq_abs_vec2f(
                bilinear_patch_second_derivative_uv_vec2f(bilinear),
                vec2f(9.0, 18.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_patches_share_edges_vec2f() -> vec4<bool> {
    // A second patch to the +u side of the first, sharing its u = 1 edge, and
    // a third to the +v side, sharing its v = 1 edge. Its other control
    // points differ, so only the shared edge can make the points equal.
    let a = bicubic_vec2f();
    let right = BicubicBezierPatch_vec2f(
            CubicBezier_vec2f(a.row0.p3, vec2f(7.0, 14.0), vec2f(-6.0, -12.0), vec2f(9.0, 18.0)),
            CubicBezier_vec2f(a.row1.p3, vec2f(1.0, 2.0), vec2f(3.0, 6.0), vec2f(-2.0, -4.0)),
            CubicBezier_vec2f(a.row2.p3, vec2f(0.0, 0.0), vec2f(5.0, 10.0), vec2f(4.0, 8.0)),
            CubicBezier_vec2f(a.row3.p3, vec2f(-5.0, -10.0), vec2f(6.0, 12.0), vec2f(1.0, 2.0)),
        );
    let above = BicubicBezierPatch_vec2f(
            a.row3,
            CubicBezier_vec2f(
                vec2f(9.0, 18.0),
                vec2f(-7.0, -14.0),
                vec2f(3.0, 6.0),
                vec2f(1.0, 2.0),
            ),
            CubicBezier_vec2f(
                vec2f(4.0, 8.0),
                vec2f(4.0, 8.0),
                vec2f(-8.0, -16.0),
                vec2f(0.0, 0.0),
            ),
            CubicBezier_vec2f(
                vec2f(-1.0, -2.0),
                vec2f(6.0, 12.0),
                vec2f(2.0, 4.0),
                vec2f(5.0, 10.0),
            ),
        );
    let b = bilinear_vec2f();
    let b_right = BilinearPatch_vec2f(b.p10, vec2f(9.0, 18.0), b.p11, vec2f(-7.0, -14.0));
    let b_above = BilinearPatch_vec2f(b.p01, b.p11, vec2f(6.0, 12.0), vec2f(4.0, 8.0));
    return vec4(
            all(
                bicubic_bezier_patch_point_vec2f(a, vec2f(1.0, 0.375))
                == bicubic_bezier_patch_point_vec2f(right, vec2f(0.0, 0.375)),
            ),
            all(
                bicubic_bezier_patch_point_vec2f(a, vec2f(0.625, 1.0))
                == bicubic_bezier_patch_point_vec2f(above, vec2f(0.625, 0.0)),
            ),
            all(
                bilinear_patch_point_vec2f(b, vec2f(1.0, 0.375))
                == bilinear_patch_point_vec2f(b_right, vec2f(0.0, 0.375)),
            ),
            all(
                bilinear_patch_point_vec2f(b, vec2f(0.625, 1.0))
                == bilinear_patch_point_vec2f(b_above, vec2f(0.625, 0.0)),
            ),
        );
}

// Bilinear corners 1, 5, -3, 2 and bicubic rows (1, 5, -3, 2), (0, 2, 4, 6),
// (3, -1, 0, 8), (2, 2, 2, 2), for `vec3f`.

fn bilinear_vec3f() -> BilinearPatch_vec3f {
    return BilinearPatch_vec3f(
            vec3f(1.0, 2.0, 3.0),
            vec3f(5.0, 10.0, 15.0),
            vec3f(-3.0, -6.0, -9.0),
            vec3f(2.0, 4.0, 6.0),
        );
}

fn bicubic_vec3f() -> BicubicBezierPatch_vec3f {
    return BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(
                vec3f(1.0, 2.0, 3.0),
                vec3f(5.0, 10.0, 15.0),
                vec3f(-3.0, -6.0, -9.0),
                vec3f(2.0, 4.0, 6.0),
            ),
            CubicBezier_vec3f(
                vec3f(0.0, 0.0, 0.0),
                vec3f(2.0, 4.0, 6.0),
                vec3f(4.0, 8.0, 12.0),
                vec3f(6.0, 12.0, 18.0),
            ),
            CubicBezier_vec3f(
                vec3f(3.0, 6.0, 9.0),
                vec3f(-1.0, -2.0, -3.0),
                vec3f(0.0, 0.0, 0.0),
                vec3f(8.0, 16.0, 24.0),
            ),
            CubicBezier_vec3f(
                vec3f(2.0, 4.0, 6.0),
                vec3f(2.0, 4.0, 6.0),
                vec3f(2.0, 4.0, 6.0),
                vec3f(2.0, 4.0, 6.0),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bilinear_patch_point_corners_vec3f() -> vec4<bool> {
    let p = bilinear_vec3f();
    return vec4(
            all(bilinear_patch_point_vec3f(p, vec2f(0.0, 0.0)) == p.p00),
            all(bilinear_patch_point_vec3f(p, vec2f(1.0, 0.0)) == p.p10),
            all(bilinear_patch_point_vec3f(p, vec2f(0.0, 1.0)) == p.p01),
            all(bilinear_patch_point_vec3f(p, vec2f(1.0, 1.0)) == p.p11),
        );
}

@expects(vec4<bool>(true))
fn test_bilinear_patch_point_and_derivatives_vec3f() -> vec4<bool> {
    // At (0.25, 0.75): edges 2 and -1.75 blend to -0.8125. At (0.75, 0.25):
    // edges 4 and 0.75 blend to 3.1875. The u derivative blends 4 and 5 by
    // v = 0.75 to 4.75; the v derivative blends -4 and -3 by u = 0.25 to -3.75.
    let p = bilinear_vec3f();
    let uv = vec2f(0.25, 0.75);
    return vec4(
            approx_eq_abs_vec3f(
                bilinear_patch_point_vec3f(p, uv),
                vec3f(-0.8125, -1.625, -2.4375),
                tol,
            ),
            approx_eq_abs_vec3f(
                bilinear_patch_point_vec3f(p, uv.yx),
                vec3f(3.1875, 6.375, 9.5625),
                tol,
            ),
            approx_eq_abs_vec3f(
                bilinear_patch_derivative_u_vec3f(p, uv),
                vec3f(4.75, 9.5, 14.25),
                tol,
            ),
            approx_eq_abs_vec3f(
                bilinear_patch_derivative_v_vec3f(p, uv),
                vec3f(-3.75, -7.5, -11.25),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_point_corners_vec3f() -> vec4<bool> {
    let p = bicubic_vec3f();
    return vec4(
            all(bicubic_bezier_patch_point_vec3f(p, vec2f(0.0, 0.0)) == p.row0.p0),
            all(bicubic_bezier_patch_point_vec3f(p, vec2f(1.0, 0.0)) == p.row0.p3),
            all(bicubic_bezier_patch_point_vec3f(p, vec2f(0.0, 1.0)) == p.row3.p0),
            all(bicubic_bezier_patch_point_vec3f(p, vec2f(1.0, 1.0)) == p.row3.p3),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_point_and_derivatives_vec3f() -> vec4<bool> {
    // Sums of control values times Bernstein weights in u and v:
    // 739/512 = 1.443359375 at (0.25, 0.5) and 1.912109375 at (0.5, 0.25);
    // the u derivative is 0.5390625 and the v derivative -0.50390625 at
    // (0.25, 0.5).
    let p = bicubic_vec3f();
    let uv = vec2f(0.25, 0.5);
    return vec4(
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_point_vec3f(p, uv),
                vec3f(1.4433594, 2.8867188, 4.330078),
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_point_vec3f(p, uv.yx),
                vec3f(1.9121094, 3.8242188, 5.736328),
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_derivative_u_vec3f(p, uv),
                vec3f(0.5390625, 1.078125, 1.6171875),
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_derivative_v_vec3f(p, uv),
                vec3f(-0.50390625, -1.0078125, -1.5117188),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_edges_vec3f() -> vec4<bool> {
    // Edge v = 0 is row0, whose point at u = 0.25 is 2.140625 and whose
    // derivative there is -1.3125. Edge u = 1 is the curve 2, 6, 8, 2, which
    // is 5.75 at v = 0.5 with v derivative 1.5.
    let p = bicubic_vec3f();
    return vec4(
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_point_vec3f(p, vec2f(0.25, 0.0)),
                vec3f(2.140625, 4.28125, 6.421875),
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_derivative_u_vec3f(p, vec2f(0.25, 0.0)),
                vec3f(-1.3125, -2.625, -3.9375),
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_point_vec3f(p, vec2f(1.0, 0.5)),
                vec3f(5.75, 11.5, 17.25),
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_derivative_v_vec3f(p, vec2f(1.0, 0.5)),
                vec3f(1.5, 3.0, 4.5),
                tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_bilinear_patch_second_derivative_uv_vec3f() -> vec3<bool> {
    // (2 - -3) - (5 - 1) = 1, and for corners 5, 9, 2, -7,
    // (-7 - 2) - (9 - 5) = -13.
    let tilted = BilinearPatch_vec3f(
            vec3f(5.0, 10.0, 15.0),
            vec3f(9.0, 18.0, 27.0),
            vec3f(2.0, 4.0, 6.0),
            vec3f(-7.0, -14.0, -21.0),
        );
    // A parallelogram with sides (3, -1, 2, 0.5) and (-2, 4, 1, 1) from
    // (1, 2, -1, 3), along no axis, whose mixed derivative is exactly zero.
    let parallelogram = BilinearPatch_vec3f(
            vec3f(1.0, 2.0, -1.0),
            vec3f(4.0, 1.0, 1.0),
            vec3f(-1.0, 6.0, 0.0),
            vec3f(2.0, 5.0, 2.0),
        );
    return vec3(
            approx_eq_abs_vec3f(
                bilinear_patch_second_derivative_uv_vec3f(bilinear_vec3f()),
                vec3f(1.0, 2.0, 3.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                bilinear_patch_second_derivative_uv_vec3f(tilted),
                vec3f(-13.0, -26.0, -39.0),
                tol,
            ),
            all(bilinear_patch_second_derivative_uv_vec3f(parallelogram) == vec3f(0.0, 0.0, 0.0)),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_vec3f() -> vec4<bool> {
    // Second partials of the Bernstein form: at (0.25, 0.5) uu is 129/16,
    // vv 321/64, and uv -423/64; at (0.5, 0.25) uv is 1053/64.
    let p = bicubic_vec3f();
    let uv = vec2f(0.25, 0.5);
    return vec4(
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_uu_vec3f(p, uv),
                vec3f(8.0625, 16.125, 24.1875),
                second_tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_vv_vec3f(p, uv),
                vec3f(5.015625, 10.03125, 15.046875),
                second_tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_uv_vec3f(p, uv),
                vec3f(-6.609375, -13.21875, -19.828125),
                second_tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_uv_vec3f(p, uv.yx),
                vec3f(16.453125, 32.90625, 49.359375),
                second_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_edges_vec3f() -> vec4<bool> {
    // On the edge v = 0, row0 has second derivative
    // 6 * (-12 * 0.75 + 13 * 0.25) = -34.5 at u = 0.25. At (0, 0):
    // vv = 6 * (1 - 0 + 3) = 24 and uv = 9 * ((2 - 0) - (5 - 1)) = -18. On the
    // edge u = 1, the curve 2, 6, 8, 2 has second derivative -39 at v = 0.75.
    let p = bicubic_vec3f();
    let corner = vec2f(0.0, 0.0);
    return vec4(
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_uu_vec3f(p, vec2f(0.25, 0.0)),
                vec3f(-34.5, -69.0, -103.5),
                second_tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_vv_vec3f(p, corner),
                vec3f(24.0, 48.0, 72.0),
                second_tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_uv_vec3f(p, corner),
                vec3f(-18.0, -36.0, -54.0),
                second_tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_vv_vec3f(p, vec2f(1.0, 0.75)),
                vec3f(-39.0, -78.0, -117.0),
                second_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_swapped_vec3f() -> vec4<bool> {
    // With its rows reversed, the patch's edge v = 1 is the old row0, whose
    // second derivative at u = 0.25 is -34.5. With its grid transposed, u and
    // v swap: at (0.5, 0.25), uu is the old vv at (0.25, 0.5), 321/64, vv the
    // old uu, 129/16, and uv is unchanged, -423/64.
    let p = bicubic_vec3f();
    let flipped = BicubicBezierPatch_vec3f(p.row3, p.row2, p.row1, p.row0);
    let transposed = BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(
                vec3f(1.0, 2.0, 3.0),
                vec3f(0.0, 0.0, 0.0),
                vec3f(3.0, 6.0, 9.0),
                vec3f(2.0, 4.0, 6.0),
            ),
            CubicBezier_vec3f(
                vec3f(5.0, 10.0, 15.0),
                vec3f(2.0, 4.0, 6.0),
                vec3f(-1.0, -2.0, -3.0),
                vec3f(2.0, 4.0, 6.0),
            ),
            CubicBezier_vec3f(
                vec3f(-3.0, -6.0, -9.0),
                vec3f(4.0, 8.0, 12.0),
                vec3f(0.0, 0.0, 0.0),
                vec3f(2.0, 4.0, 6.0),
            ),
            CubicBezier_vec3f(
                vec3f(2.0, 4.0, 6.0),
                vec3f(6.0, 12.0, 18.0),
                vec3f(8.0, 16.0, 24.0),
                vec3f(2.0, 4.0, 6.0),
            ),
        );
    let uv = vec2f(0.5, 0.25);
    return vec4(
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_uu_vec3f(flipped, vec2f(0.25, 1.0)),
                vec3f(-34.5, -69.0, -103.5),
                second_tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_uu_vec3f(transposed, uv),
                vec3f(5.015625, 10.03125, 15.046875),
                second_tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_vv_vec3f(transposed, uv),
                vec3f(8.0625, 16.125, 24.1875),
                second_tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_uv_vec3f(transposed, uv),
                vec3f(-6.609375, -13.21875, -19.828125),
                second_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_of_bilinear_vec3f() -> vec4<bool> {
    // The bilinear patch with corners 9, 45, -27, 18 written as a bicubic one:
    // control point (i, j) is its point at (i / 3, j / 3). Both describe
    // 9 + 36u - 36v + 9uv, so uu and vv are zero and uv is 9 everywhere.
    let bicubic = BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(
                vec3f(9.0, 18.0, 27.0),
                vec3f(21.0, 42.0, 63.0),
                vec3f(33.0, 66.0, 99.0),
                vec3f(45.0, 90.0, 135.0),
            ),
            CubicBezier_vec3f(
                vec3f(-3.0, -6.0, -9.0),
                vec3f(10.0, 20.0, 30.0),
                vec3f(23.0, 46.0, 69.0),
                vec3f(36.0, 72.0, 108.0),
            ),
            CubicBezier_vec3f(
                vec3f(-15.0, -30.0, -45.0),
                vec3f(-1.0, -2.0, -3.0),
                vec3f(13.0, 26.0, 39.0),
                vec3f(27.0, 54.0, 81.0),
            ),
            CubicBezier_vec3f(
                vec3f(-27.0, -54.0, -81.0),
                vec3f(-12.0, -24.0, -36.0),
                vec3f(3.0, 6.0, 9.0),
                vec3f(18.0, 36.0, 54.0),
            ),
        );
    let bilinear = BilinearPatch_vec3f(
            vec3f(9.0, 18.0, 27.0),
            vec3f(45.0, 90.0, 135.0),
            vec3f(-27.0, -54.0, -81.0),
            vec3f(18.0, 36.0, 54.0),
        );
    let uv = vec2f(0.25, 0.5);
    return vec4(
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_uu_vec3f(bicubic, uv),
                vec3f(0.0, 0.0, 0.0),
                second_tol,
            ) && approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_vv_vec3f(bicubic, uv),
                vec3f(0.0, 0.0, 0.0),
                second_tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_uv_vec3f(bicubic, uv),
                vec3f(9.0, 18.0, 27.0),
                second_tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_second_derivative_uv_vec3f(bicubic, vec2f(0.75, 0.125)),
                vec3f(9.0, 18.0, 27.0),
                second_tol,
            ),
            approx_eq_abs_vec3f(
                bilinear_patch_second_derivative_uv_vec3f(bilinear),
                vec3f(9.0, 18.0, 27.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_patches_share_edges_vec3f() -> vec4<bool> {
    // A second patch to the +u side of the first, sharing its u = 1 edge, and
    // a third to the +v side, sharing its v = 1 edge. Its other control
    // points differ, so only the shared edge can make the points equal.
    let a = bicubic_vec3f();
    let right = BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(
                a.row0.p3,
                vec3f(7.0, 14.0, 21.0),
                vec3f(-6.0, -12.0, -18.0),
                vec3f(9.0, 18.0, 27.0),
            ),
            CubicBezier_vec3f(
                a.row1.p3,
                vec3f(1.0, 2.0, 3.0),
                vec3f(3.0, 6.0, 9.0),
                vec3f(-2.0, -4.0, -6.0),
            ),
            CubicBezier_vec3f(
                a.row2.p3,
                vec3f(0.0, 0.0, 0.0),
                vec3f(5.0, 10.0, 15.0),
                vec3f(4.0, 8.0, 12.0),
            ),
            CubicBezier_vec3f(
                a.row3.p3,
                vec3f(-5.0, -10.0, -15.0),
                vec3f(6.0, 12.0, 18.0),
                vec3f(1.0, 2.0, 3.0),
            ),
        );
    let above = BicubicBezierPatch_vec3f(
            a.row3,
            CubicBezier_vec3f(
                vec3f(9.0, 18.0, 27.0),
                vec3f(-7.0, -14.0, -21.0),
                vec3f(3.0, 6.0, 9.0),
                vec3f(1.0, 2.0, 3.0),
            ),
            CubicBezier_vec3f(
                vec3f(4.0, 8.0, 12.0),
                vec3f(4.0, 8.0, 12.0),
                vec3f(-8.0, -16.0, -24.0),
                vec3f(0.0, 0.0, 0.0),
            ),
            CubicBezier_vec3f(
                vec3f(-1.0, -2.0, -3.0),
                vec3f(6.0, 12.0, 18.0),
                vec3f(2.0, 4.0, 6.0),
                vec3f(5.0, 10.0, 15.0),
            ),
        );
    let b = bilinear_vec3f();
    let b_right = BilinearPatch_vec3f(
            b.p10,
            vec3f(9.0, 18.0, 27.0),
            b.p11,
            vec3f(-7.0, -14.0, -21.0),
        );
    let b_above = BilinearPatch_vec3f(b.p01, b.p11, vec3f(6.0, 12.0, 18.0), vec3f(4.0, 8.0, 12.0));
    return vec4(
            all(
                bicubic_bezier_patch_point_vec3f(a, vec2f(1.0, 0.375))
                == bicubic_bezier_patch_point_vec3f(right, vec2f(0.0, 0.375)),
            ),
            all(
                bicubic_bezier_patch_point_vec3f(a, vec2f(0.625, 1.0))
                == bicubic_bezier_patch_point_vec3f(above, vec2f(0.625, 0.0)),
            ),
            all(
                bilinear_patch_point_vec3f(b, vec2f(1.0, 0.375))
                == bilinear_patch_point_vec3f(b_right, vec2f(0.0, 0.375)),
            ),
            all(
                bilinear_patch_point_vec3f(b, vec2f(0.625, 1.0))
                == bilinear_patch_point_vec3f(b_above, vec2f(0.625, 0.0)),
            ),
        );
}

// Bilinear corners 1, 5, -3, 2 and bicubic rows (1, 5, -3, 2), (0, 2, 4, 6),
// (3, -1, 0, 8), (2, 2, 2, 2), for `vec4f`.

fn bilinear_vec4f() -> BilinearPatch_vec4f {
    return BilinearPatch_vec4f(
            vec4f(1.0, 2.0, 3.0, 4.0),
            vec4f(5.0, 10.0, 15.0, 20.0),
            vec4f(-3.0, -6.0, -9.0, -12.0),
            vec4f(2.0, 4.0, 6.0, 8.0),
        );
}

fn bicubic_vec4f() -> BicubicBezierPatch_vec4f {
    return BicubicBezierPatch_vec4f(
            CubicBezier_vec4f(
                vec4f(1.0, 2.0, 3.0, 4.0),
                vec4f(5.0, 10.0, 15.0, 20.0),
                vec4f(-3.0, -6.0, -9.0, -12.0),
                vec4f(2.0, 4.0, 6.0, 8.0),
            ),
            CubicBezier_vec4f(
                vec4f(0.0, 0.0, 0.0, 0.0),
                vec4f(2.0, 4.0, 6.0, 8.0),
                vec4f(4.0, 8.0, 12.0, 16.0),
                vec4f(6.0, 12.0, 18.0, 24.0),
            ),
            CubicBezier_vec4f(
                vec4f(3.0, 6.0, 9.0, 12.0),
                vec4f(-1.0, -2.0, -3.0, -4.0),
                vec4f(0.0, 0.0, 0.0, 0.0),
                vec4f(8.0, 16.0, 24.0, 32.0),
            ),
            CubicBezier_vec4f(
                vec4f(2.0, 4.0, 6.0, 8.0),
                vec4f(2.0, 4.0, 6.0, 8.0),
                vec4f(2.0, 4.0, 6.0, 8.0),
                vec4f(2.0, 4.0, 6.0, 8.0),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bilinear_patch_point_corners_vec4f() -> vec4<bool> {
    let p = bilinear_vec4f();
    return vec4(
            all(bilinear_patch_point_vec4f(p, vec2f(0.0, 0.0)) == p.p00),
            all(bilinear_patch_point_vec4f(p, vec2f(1.0, 0.0)) == p.p10),
            all(bilinear_patch_point_vec4f(p, vec2f(0.0, 1.0)) == p.p01),
            all(bilinear_patch_point_vec4f(p, vec2f(1.0, 1.0)) == p.p11),
        );
}

@expects(vec4<bool>(true))
fn test_bilinear_patch_point_and_derivatives_vec4f() -> vec4<bool> {
    // At (0.25, 0.75): edges 2 and -1.75 blend to -0.8125. At (0.75, 0.25):
    // edges 4 and 0.75 blend to 3.1875. The u derivative blends 4 and 5 by
    // v = 0.75 to 4.75; the v derivative blends -4 and -3 by u = 0.25 to -3.75.
    let p = bilinear_vec4f();
    let uv = vec2f(0.25, 0.75);
    return vec4(
            approx_eq_abs_vec4f(
                bilinear_patch_point_vec4f(p, uv),
                vec4f(-0.8125, -1.625, -2.4375, -3.25),
                tol,
            ),
            approx_eq_abs_vec4f(
                bilinear_patch_point_vec4f(p, uv.yx),
                vec4f(3.1875, 6.375, 9.5625, 12.75),
                tol,
            ),
            approx_eq_abs_vec4f(
                bilinear_patch_derivative_u_vec4f(p, uv),
                vec4f(4.75, 9.5, 14.25, 19.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                bilinear_patch_derivative_v_vec4f(p, uv),
                vec4f(-3.75, -7.5, -11.25, -15.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_point_corners_vec4f() -> vec4<bool> {
    let p = bicubic_vec4f();
    return vec4(
            all(bicubic_bezier_patch_point_vec4f(p, vec2f(0.0, 0.0)) == p.row0.p0),
            all(bicubic_bezier_patch_point_vec4f(p, vec2f(1.0, 0.0)) == p.row0.p3),
            all(bicubic_bezier_patch_point_vec4f(p, vec2f(0.0, 1.0)) == p.row3.p0),
            all(bicubic_bezier_patch_point_vec4f(p, vec2f(1.0, 1.0)) == p.row3.p3),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_point_and_derivatives_vec4f() -> vec4<bool> {
    // Sums of control values times Bernstein weights in u and v:
    // 739/512 = 1.443359375 at (0.25, 0.5) and 1.912109375 at (0.5, 0.25);
    // the u derivative is 0.5390625 and the v derivative -0.50390625 at
    // (0.25, 0.5).
    let p = bicubic_vec4f();
    let uv = vec2f(0.25, 0.5);
    return vec4(
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_point_vec4f(p, uv),
                vec4f(1.4433594, 2.8867188, 4.330078, 5.7734375),
                tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_point_vec4f(p, uv.yx),
                vec4f(1.9121094, 3.8242188, 5.736328, 7.6484375),
                tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_derivative_u_vec4f(p, uv),
                vec4f(0.5390625, 1.078125, 1.6171875, 2.15625),
                tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_derivative_v_vec4f(p, uv),
                vec4f(-0.50390625, -1.0078125, -1.5117188, -2.015625),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_edges_vec4f() -> vec4<bool> {
    // Edge v = 0 is row0, whose point at u = 0.25 is 2.140625 and whose
    // derivative there is -1.3125. Edge u = 1 is the curve 2, 6, 8, 2, which
    // is 5.75 at v = 0.5 with v derivative 1.5.
    let p = bicubic_vec4f();
    return vec4(
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_point_vec4f(p, vec2f(0.25, 0.0)),
                vec4f(2.140625, 4.28125, 6.421875, 8.5625),
                tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_derivative_u_vec4f(p, vec2f(0.25, 0.0)),
                vec4f(-1.3125, -2.625, -3.9375, -5.25),
                tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_point_vec4f(p, vec2f(1.0, 0.5)),
                vec4f(5.75, 11.5, 17.25, 23.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_derivative_v_vec4f(p, vec2f(1.0, 0.5)),
                vec4f(1.5, 3.0, 4.5, 6.0),
                tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_bilinear_patch_second_derivative_uv_vec4f() -> vec3<bool> {
    // (2 - -3) - (5 - 1) = 1, and for corners 5, 9, 2, -7,
    // (-7 - 2) - (9 - 5) = -13.
    let tilted = BilinearPatch_vec4f(
            vec4f(5.0, 10.0, 15.0, 20.0),
            vec4f(9.0, 18.0, 27.0, 36.0),
            vec4f(2.0, 4.0, 6.0, 8.0),
            vec4f(-7.0, -14.0, -21.0, -28.0),
        );
    // A parallelogram with sides (3, -1, 2, 0.5) and (-2, 4, 1, 1) from
    // (1, 2, -1, 3), along no axis, whose mixed derivative is exactly zero.
    let parallelogram = BilinearPatch_vec4f(
            vec4f(1.0, 2.0, -1.0, 3.0),
            vec4f(4.0, 1.0, 1.0, 3.5),
            vec4f(-1.0, 6.0, 0.0, 4.0),
            vec4f(2.0, 5.0, 2.0, 4.5),
        );
    return vec3(
            approx_eq_abs_vec4f(
                bilinear_patch_second_derivative_uv_vec4f(bilinear_vec4f()),
                vec4f(1.0, 2.0, 3.0, 4.0),
                tol,
            ),
            approx_eq_abs_vec4f(
                bilinear_patch_second_derivative_uv_vec4f(tilted),
                vec4f(-13.0, -26.0, -39.0, -52.0),
                tol,
            ),
            all(
                bilinear_patch_second_derivative_uv_vec4f(parallelogram)
                == vec4f(0.0, 0.0, 0.0, 0.0),
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_vec4f() -> vec4<bool> {
    // Second partials of the Bernstein form: at (0.25, 0.5) uu is 129/16,
    // vv 321/64, and uv -423/64; at (0.5, 0.25) uv is 1053/64.
    let p = bicubic_vec4f();
    let uv = vec2f(0.25, 0.5);
    return vec4(
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_uu_vec4f(p, uv),
                vec4f(8.0625, 16.125, 24.1875, 32.25),
                second_tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_vv_vec4f(p, uv),
                vec4f(5.015625, 10.03125, 15.046875, 20.0625),
                second_tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_uv_vec4f(p, uv),
                vec4f(-6.609375, -13.21875, -19.828125, -26.4375),
                second_tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_uv_vec4f(p, uv.yx),
                vec4f(16.453125, 32.90625, 49.359375, 65.8125),
                second_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_edges_vec4f() -> vec4<bool> {
    // On the edge v = 0, row0 has second derivative
    // 6 * (-12 * 0.75 + 13 * 0.25) = -34.5 at u = 0.25. At (0, 0):
    // vv = 6 * (1 - 0 + 3) = 24 and uv = 9 * ((2 - 0) - (5 - 1)) = -18. On the
    // edge u = 1, the curve 2, 6, 8, 2 has second derivative -39 at v = 0.75.
    let p = bicubic_vec4f();
    let corner = vec2f(0.0, 0.0);
    return vec4(
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_uu_vec4f(p, vec2f(0.25, 0.0)),
                vec4f(-34.5, -69.0, -103.5, -138.0),
                second_tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_vv_vec4f(p, corner),
                vec4f(24.0, 48.0, 72.0, 96.0),
                second_tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_uv_vec4f(p, corner),
                vec4f(-18.0, -36.0, -54.0, -72.0),
                second_tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_vv_vec4f(p, vec2f(1.0, 0.75)),
                vec4f(-39.0, -78.0, -117.0, -156.0),
                second_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_swapped_vec4f() -> vec4<bool> {
    // With its rows reversed, the patch's edge v = 1 is the old row0, whose
    // second derivative at u = 0.25 is -34.5. With its grid transposed, u and
    // v swap: at (0.5, 0.25), uu is the old vv at (0.25, 0.5), 321/64, vv the
    // old uu, 129/16, and uv is unchanged, -423/64.
    let p = bicubic_vec4f();
    let flipped = BicubicBezierPatch_vec4f(p.row3, p.row2, p.row1, p.row0);
    let transposed = BicubicBezierPatch_vec4f(
            CubicBezier_vec4f(
                vec4f(1.0, 2.0, 3.0, 4.0),
                vec4f(0.0, 0.0, 0.0, 0.0),
                vec4f(3.0, 6.0, 9.0, 12.0),
                vec4f(2.0, 4.0, 6.0, 8.0),
            ),
            CubicBezier_vec4f(
                vec4f(5.0, 10.0, 15.0, 20.0),
                vec4f(2.0, 4.0, 6.0, 8.0),
                vec4f(-1.0, -2.0, -3.0, -4.0),
                vec4f(2.0, 4.0, 6.0, 8.0),
            ),
            CubicBezier_vec4f(
                vec4f(-3.0, -6.0, -9.0, -12.0),
                vec4f(4.0, 8.0, 12.0, 16.0),
                vec4f(0.0, 0.0, 0.0, 0.0),
                vec4f(2.0, 4.0, 6.0, 8.0),
            ),
            CubicBezier_vec4f(
                vec4f(2.0, 4.0, 6.0, 8.0),
                vec4f(6.0, 12.0, 18.0, 24.0),
                vec4f(8.0, 16.0, 24.0, 32.0),
                vec4f(2.0, 4.0, 6.0, 8.0),
            ),
        );
    let uv = vec2f(0.5, 0.25);
    return vec4(
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_uu_vec4f(flipped, vec2f(0.25, 1.0)),
                vec4f(-34.5, -69.0, -103.5, -138.0),
                second_tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_uu_vec4f(transposed, uv),
                vec4f(5.015625, 10.03125, 15.046875, 20.0625),
                second_tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_vv_vec4f(transposed, uv),
                vec4f(8.0625, 16.125, 24.1875, 32.25),
                second_tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_uv_vec4f(transposed, uv),
                vec4f(-6.609375, -13.21875, -19.828125, -26.4375),
                second_tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_second_derivatives_of_bilinear_vec4f() -> vec4<bool> {
    // The bilinear patch with corners 9, 45, -27, 18 written as a bicubic one:
    // control point (i, j) is its point at (i / 3, j / 3). Both describe
    // 9 + 36u - 36v + 9uv, so uu and vv are zero and uv is 9 everywhere.
    let bicubic = BicubicBezierPatch_vec4f(
            CubicBezier_vec4f(
                vec4f(9.0, 18.0, 27.0, 36.0),
                vec4f(21.0, 42.0, 63.0, 84.0),
                vec4f(33.0, 66.0, 99.0, 132.0),
                vec4f(45.0, 90.0, 135.0, 180.0),
            ),
            CubicBezier_vec4f(
                vec4f(-3.0, -6.0, -9.0, -12.0),
                vec4f(10.0, 20.0, 30.0, 40.0),
                vec4f(23.0, 46.0, 69.0, 92.0),
                vec4f(36.0, 72.0, 108.0, 144.0),
            ),
            CubicBezier_vec4f(
                vec4f(-15.0, -30.0, -45.0, -60.0),
                vec4f(-1.0, -2.0, -3.0, -4.0),
                vec4f(13.0, 26.0, 39.0, 52.0),
                vec4f(27.0, 54.0, 81.0, 108.0),
            ),
            CubicBezier_vec4f(
                vec4f(-27.0, -54.0, -81.0, -108.0),
                vec4f(-12.0, -24.0, -36.0, -48.0),
                vec4f(3.0, 6.0, 9.0, 12.0),
                vec4f(18.0, 36.0, 54.0, 72.0),
            ),
        );
    let bilinear = BilinearPatch_vec4f(
            vec4f(9.0, 18.0, 27.0, 36.0),
            vec4f(45.0, 90.0, 135.0, 180.0),
            vec4f(-27.0, -54.0, -81.0, -108.0),
            vec4f(18.0, 36.0, 54.0, 72.0),
        );
    let uv = vec2f(0.25, 0.5);
    return vec4(
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_uu_vec4f(bicubic, uv),
                vec4f(0.0, 0.0, 0.0, 0.0),
                second_tol,
            ) && approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_vv_vec4f(bicubic, uv),
                vec4f(0.0, 0.0, 0.0, 0.0),
                second_tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_uv_vec4f(bicubic, uv),
                vec4f(9.0, 18.0, 27.0, 36.0),
                second_tol,
            ),
            approx_eq_abs_vec4f(
                bicubic_bezier_patch_second_derivative_uv_vec4f(bicubic, vec2f(0.75, 0.125)),
                vec4f(9.0, 18.0, 27.0, 36.0),
                second_tol,
            ),
            approx_eq_abs_vec4f(
                bilinear_patch_second_derivative_uv_vec4f(bilinear),
                vec4f(9.0, 18.0, 27.0, 36.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_patches_share_edges_vec4f() -> vec4<bool> {
    // A second patch to the +u side of the first, sharing its u = 1 edge, and
    // a third to the +v side, sharing its v = 1 edge. Its other control
    // points differ, so only the shared edge can make the points equal.
    let a = bicubic_vec4f();
    let right = BicubicBezierPatch_vec4f(
            CubicBezier_vec4f(
                a.row0.p3,
                vec4f(7.0, 14.0, 21.0, 28.0),
                vec4f(-6.0, -12.0, -18.0, -24.0),
                vec4f(9.0, 18.0, 27.0, 36.0),
            ),
            CubicBezier_vec4f(
                a.row1.p3,
                vec4f(1.0, 2.0, 3.0, 4.0),
                vec4f(3.0, 6.0, 9.0, 12.0),
                vec4f(-2.0, -4.0, -6.0, -8.0),
            ),
            CubicBezier_vec4f(
                a.row2.p3,
                vec4f(0.0, 0.0, 0.0, 0.0),
                vec4f(5.0, 10.0, 15.0, 20.0),
                vec4f(4.0, 8.0, 12.0, 16.0),
            ),
            CubicBezier_vec4f(
                a.row3.p3,
                vec4f(-5.0, -10.0, -15.0, -20.0),
                vec4f(6.0, 12.0, 18.0, 24.0),
                vec4f(1.0, 2.0, 3.0, 4.0),
            ),
        );
    let above = BicubicBezierPatch_vec4f(
            a.row3,
            CubicBezier_vec4f(
                vec4f(9.0, 18.0, 27.0, 36.0),
                vec4f(-7.0, -14.0, -21.0, -28.0),
                vec4f(3.0, 6.0, 9.0, 12.0),
                vec4f(1.0, 2.0, 3.0, 4.0),
            ),
            CubicBezier_vec4f(
                vec4f(4.0, 8.0, 12.0, 16.0),
                vec4f(4.0, 8.0, 12.0, 16.0),
                vec4f(-8.0, -16.0, -24.0, -32.0),
                vec4f(0.0, 0.0, 0.0, 0.0),
            ),
            CubicBezier_vec4f(
                vec4f(-1.0, -2.0, -3.0, -4.0),
                vec4f(6.0, 12.0, 18.0, 24.0),
                vec4f(2.0, 4.0, 6.0, 8.0),
                vec4f(5.0, 10.0, 15.0, 20.0),
            ),
        );
    let b = bilinear_vec4f();
    let b_right = BilinearPatch_vec4f(
            b.p10,
            vec4f(9.0, 18.0, 27.0, 36.0),
            b.p11,
            vec4f(-7.0, -14.0, -21.0, -28.0),
        );
    let b_above = BilinearPatch_vec4f(
            b.p01,
            b.p11,
            vec4f(6.0, 12.0, 18.0, 24.0),
            vec4f(4.0, 8.0, 12.0, 16.0),
        );
    return vec4(
            all(
                bicubic_bezier_patch_point_vec4f(a, vec2f(1.0, 0.375))
                == bicubic_bezier_patch_point_vec4f(right, vec2f(0.0, 0.375)),
            ),
            all(
                bicubic_bezier_patch_point_vec4f(a, vec2f(0.625, 1.0))
                == bicubic_bezier_patch_point_vec4f(above, vec2f(0.625, 0.0)),
            ),
            all(
                bilinear_patch_point_vec4f(b, vec2f(1.0, 0.375))
                == bilinear_patch_point_vec4f(b_right, vec2f(0.0, 0.375)),
            ),
            all(
                bilinear_patch_point_vec4f(b, vec2f(0.625, 1.0))
                == bilinear_patch_point_vec4f(b_above, vec2f(0.625, 0.0)),
            ),
        );
}

// The saddle (2u, 2v, 4uv), scaled by `scale`, as a bilinear patch.
fn saddle(scale: f32) -> BilinearPatch_vec3f {
    return BilinearPatch_vec3f(
            vec3f(0.0),
            vec3f(2.0, 0.0, 0.0) * scale,
            vec3f(0.0, 2.0, 0.0) * scale,
            vec3f(2.0, 2.0, 4.0) * scale,
        );
}

// A bicubic height field over the square [0, 3]²: x = 3u, y = 3v, and the
// heights are the 1D control values of the tests above.
fn height_field() -> BicubicBezierPatch_vec3f {
    return BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(
                vec3f(0.0, 0.0, 1.0),
                vec3f(1.0, 0.0, 5.0),
                vec3f(2.0, 0.0, -3.0),
                vec3f(3.0, 0.0, 2.0),
            ),
            CubicBezier_vec3f(
                vec3f(0.0, 1.0, 0.0),
                vec3f(1.0, 1.0, 2.0),
                vec3f(2.0, 1.0, 4.0),
                vec3f(3.0, 1.0, 6.0),
            ),
            CubicBezier_vec3f(
                vec3f(0.0, 2.0, 3.0),
                vec3f(1.0, 2.0, -1.0),
                vec3f(2.0, 2.0, 0.0),
                vec3f(3.0, 2.0, 8.0),
            ),
            CubicBezier_vec3f(
                vec3f(0.0, 3.0, 2.0),
                vec3f(1.0, 3.0, 2.0),
                vec3f(2.0, 3.0, 2.0),
                vec3f(3.0, 3.0, 2.0),
            ),
        );
}

// `height_field`, with every control point scaled by `scale`.
fn scaled_height_field(scale: f32) -> BicubicBezierPatch_vec3f {
    let p = height_field();
    return BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(
                p.row0.p0 * scale,
                p.row0.p1 * scale,
                p.row0.p2 * scale,
                p.row0.p3 * scale,
            ),
            CubicBezier_vec3f(
                p.row1.p0 * scale,
                p.row1.p1 * scale,
                p.row1.p2 * scale,
                p.row1.p3 * scale,
            ),
            CubicBezier_vec3f(
                p.row2.p0 * scale,
                p.row2.p1 * scale,
                p.row2.p2 * scale,
                p.row2.p3 * scale,
            ),
            CubicBezier_vec3f(
                p.row3.p0 * scale,
                p.row3.p1 * scale,
                p.row3.p2 * scale,
                p.row3.p3 * scale,
            ),
        );
}

// At (0.25, 0.5) the saddle's partials are (2, 0, 2) and (0, 2, 1), whose
// cross product (-4, -2, 4) has length 6.
const saddle_normal = vec3f(-0.6666666666666666, -0.3333333333333333, 0.6666666666666666);

// At (0.25, 0.5) the height field's partials are (3, 0, 0.5390625) and
// (0, 3, -0.50390625), so its normal is along (-3 * 0.5390625, 3 * 0.50390625, 9).
const height_field_normal = vec3f(-0.17448669032108782, 0.1631071235610169, 0.9710563635260541);

@expects(vec4<bool>(true))
fn test_bilinear_patch_normal_vec3f() -> vec4<bool> {
    // A flat patch on the ground, u along +x and v along -z, faces +y.
    let ground = BilinearPatch_vec3f(
            vec3f(0.0),
            vec3f(1.0, 0.0, 0.0),
            vec3f(0.0, 0.0, -1.0),
            vec3f(1.0, 0.0, -1.0),
        );
    // With u and v swapped, the saddle's partials are (2, 0, 1) and (0, 2, 2).
    return vec4(
            approx_eq_abs_vec3f(
                bilinear_patch_normal_vec3f(ground, vec2f(0.25, 0.5)),
                vec3f(0.0, 1.0, 0.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                bilinear_patch_normal_vec3f(saddle(1.0), vec2f(0.25, 0.5)),
                saddle_normal,
                tol,
            ),
            approx_eq_abs_vec3f(
                bilinear_patch_normal_vec3f(saddle(1.0), vec2f(0.5, 0.25)),
                vec3f(-1.0, -2.0, 2.0) / 3.0,
                tol,
            ),
            approx_eq_abs_vec3f(
                bilinear_patch_normal_vec3f(saddle(1.0), vec2f(0.0, 0.0)),
                vec3f(0.0, 0.0, 1.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_normal_vec3f() -> vec4<bool> {
    // Flat in the xz plane: the height field with u along +x and v along -z.
    let ground = BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(
                vec3f(0.0, 0.0, 0.0),
                vec3f(1.0, 0.0, 0.0),
                vec3f(2.0, 0.0, 0.0),
                vec3f(3.0, 0.0, 0.0),
            ),
            CubicBezier_vec3f(
                vec3f(0.0, 0.0, -1.0),
                vec3f(1.0, 0.0, -1.0),
                vec3f(2.0, 0.0, -1.0),
                vec3f(3.0, 0.0, -1.0),
            ),
            CubicBezier_vec3f(
                vec3f(0.0, 0.0, -2.0),
                vec3f(1.0, 0.0, -2.0),
                vec3f(2.0, 0.0, -2.0),
                vec3f(3.0, 0.0, -2.0),
            ),
            CubicBezier_vec3f(
                vec3f(0.0, 0.0, -3.0),
                vec3f(1.0, 0.0, -3.0),
                vec3f(2.0, 0.0, -3.0),
                vec3f(3.0, 0.0, -3.0),
            ),
        );
    // At (0.5, 0.25) the height's partials are 0.94921875 in u and 1.1015625
    // in v. At (0, 0) the partials are 3 * (1, 0, 4) and 3 * (0, 1, -1).
    let swapped = normalize(vec3f(-3.0 * 0.94921875, -3.0 * 1.1015625, 9.0));
    return vec4(
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(ground, vec2f(0.25, 0.5)),
                vec3f(0.0, 1.0, 0.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(height_field(), vec2f(0.25, 0.5)),
                height_field_normal,
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(height_field(), vec2f(0.5, 0.25)),
                swapped,
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(height_field(), vec2f(0.0, 0.0)),
                normalize(vec3f(-12.0, 3.0, 3.0)),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_patch_normal_scale_vec3f() -> vec4<bool> {
    // 2^-40 and 2^40: the squared lengths of the partials' cross product would
    // underflow or approach overflow, but the normal does not depend on scale.
    let tiny = 9.094947017729282e-13;
    let huge = 1099511627776.0;
    return vec4(
            approx_eq_abs_vec3f(
                bilinear_patch_normal_vec3f(saddle(tiny), vec2f(0.25, 0.5)),
                saddle_normal,
                tol,
            ),
            approx_eq_abs_vec3f(
                bilinear_patch_normal_vec3f(saddle(huge), vec2f(0.25, 0.5)),
                saddle_normal,
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(scaled_height_field(tiny), vec2f(0.25, 0.5)),
                height_field_normal,
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(scaled_height_field(huge), vec2f(0.25, 0.5)),
                height_field_normal,
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bilinear_patch_normal_collapsed_edge_vec3f() -> vec4<bool> {
    // p00 = p10, so `du` vanishes along v = 0. The triangle 0, (0, 2, 0),
    // (2, 2, 2) is flat, with normal along (-1, 0, 1).
    let wedge = BilinearPatch_vec3f(
            vec3f(0.0),
            vec3f(0.0),
            vec3f(0.0, 2.0, 0.0),
            vec3f(2.0, 2.0, 2.0),
        );
    // p01 = p11, so `du` vanishes along v = 1. The triangle 0, (2, 0, 0),
    // (1, 2, 0) faces +z; the mixed derivative must be negated to keep that.
    let cap = BilinearPatch_vec3f(
            vec3f(0.0),
            vec3f(2.0, 0.0, 0.0),
            vec3f(1.0, 2.0, 0.0),
            vec3f(1.0, 2.0, 0.0),
        );
    return vec4(
            all(bilinear_patch_derivative_u_vec3f(wedge, vec2f(0.25, 0.0)) == vec3f(0.0)),
            approx_eq_abs_vec3f(
                bilinear_patch_normal_vec3f(wedge, vec2f(0.25, 0.0)),
                vec3f(-0.7071067811865476, 0.0, 0.7071067811865476),
                tol,
            ),
            all(bilinear_patch_derivative_u_vec3f(cap, vec2f(0.25, 1.0)) == vec3f(0.0)),
            approx_eq_abs_vec3f(
                bilinear_patch_normal_vec3f(cap, vec2f(0.25, 1.0)),
                vec3f(0.0, 0.0, 1.0),
                tol,
            ),
        );
}

// The curve (2, 1, 0), (2, 1, 1), (1, 1, 2), (0, 1, 2), scaled by `s`.
fn rim(s: f32) -> CubicBezier_vec3f {
    return CubicBezier_vec3f(
            vec3f(2.0, 1.0, 0.0) * s,
            vec3f(2.0, 1.0, 1.0) * s,
            vec3f(1.0, 1.0, 2.0) * s,
            vec3f(0.0, 1.0, 2.0) * s,
        );
}

// Control point `j` of `rim(1)` scaled by 0, 1/3, 2/3 and 1, or in reverse:
// row `j` of a cone patch whose apex is at u = 0 or u = 1.
fn cone_column(j: u32, apex_at_end: bool) -> CubicBezier_vec3f {
    let c = rim(1.0);
    var points = array(c.p0, c.p1, c.p2, c.p3);
    let p = points[j];
    if apex_at_end {
        return CubicBezier_vec3f(p, p * (2.0 / 3.0), p * (1.0 / 3.0), vec3f(0.0));
    }
    return CubicBezier_vec3f(vec3f(0.0), p * (1.0 / 3.0), p * (2.0 / 3.0), p);
}

// Normals of the cone `v * rim(u)`, whose apex is the origin. Every generator
// line through the apex has one normal, along `cross(rim', rim)`. At u = 0 the
// rim is (2, 1, 0) heading along +z, giving (-1, 2, 0) / √5. At u = 0.5 the
// rim is (11/8, 1, 11/8) heading along (-1, 0, 1), giving (-4, 11, -4) / √153.
const cone_normal_0 = vec3f(-0.4472135954999579, 0.8944271909999159, 0.0);
const cone_normal_half = vec3f(-0.32338083338177731, 0.88929729179988761, -0.32338083338177731);

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_normal_pole_v_vec3f() -> vec4<bool> {
    // The apex at v = 0: the cone `v * rim(u)`. At v = 1 instead: the cone
    // `(1 - v) * rim(u)`, whose `dv` and so normal are reversed.
    let at_start = BicubicBezierPatch_vec3f(rim(0.0), rim(1.0 / 3.0), rim(2.0 / 3.0), rim(1.0));
    let at_end = BicubicBezierPatch_vec3f(rim(1.0), rim(2.0 / 3.0), rim(1.0 / 3.0), rim(0.0));
    return vec4(
            all(bicubic_bezier_patch_derivative_u_vec3f(at_start, vec2f(0.5, 0.0)) == vec3f(0.0))
            && approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(at_start, vec2f(0.0, 0.0)),
                cone_normal_0,
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(at_start, vec2f(0.5, 0.0)),
                cone_normal_half,
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(at_end, vec2f(0.0, 1.0)),
                -cone_normal_0,
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(at_end, vec2f(0.5, 1.0)),
                -cone_normal_half,
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_bicubic_bezier_patch_normal_pole_u_vec3f() -> vec4<bool> {
    // The apex at u = 0: the cone `u * rim(v)`, which swaps the roles of u and
    // v and so reverses the normal. At u = 1: `(1 - u) * rim(v)`, reversed twice.
    let at_start = BicubicBezierPatch_vec3f(
            cone_column(0u, false),
            cone_column(1u, false),
            cone_column(2u, false),
            cone_column(3u, false),
        );
    let at_end = BicubicBezierPatch_vec3f(
            cone_column(0u, true),
            cone_column(1u, true),
            cone_column(2u, true),
            cone_column(3u, true),
        );
    return vec4(
            all(bicubic_bezier_patch_derivative_v_vec3f(at_start, vec2f(0.0, 0.5)) == vec3f(0.0))
            && approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(at_start, vec2f(0.0, 0.0)),
                -cone_normal_0,
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(at_start, vec2f(0.0, 0.5)),
                -cone_normal_half,
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(at_end, vec2f(1.0, 0.0)),
                cone_normal_0,
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(at_end, vec2f(1.0, 0.5)),
                cone_normal_half,
                tol,
            ),
        );
}

@expects(vec3<bool>(true))
fn test_bicubic_bezier_patch_normal_fold_vec3f() -> vec3<bool> {
    // Control points (x[i], j, 0) with x = 0, 2, -3, 9. The corners form a
    // rectangle, but x(u) turns back between u = 1/4 and u = 1/2, so the patch
    // folds. At u = 1/4 `du` vanishes for every v and so does the mixed
    // derivative, leaving the diagonal fallback, +z. At u = 5/16 the patch
    // faces -z, and at u = 1/2 +z again.
    var rows: array<CubicBezier_vec3f, 4>;
    for(var j = 0u; j < 4u; j++) {
        let y = f32(j);
        rows[j] = CubicBezier_vec3f(
                vec3f(0.0, y, 0.0),
                vec3f(2.0, y, 0.0),
                vec3f(-3.0, y, 0.0),
                vec3f(9.0, y, 0.0),
            );
    }
    let fold = BicubicBezierPatch_vec3f(rows[0], rows[1], rows[2], rows[3]);
    return vec3(
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(fold, vec2f(0.25, 0.5)),
                vec3f(0.0, 0.0, 1.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(fold, vec2f(0.3125, 0.5)),
                vec3f(0.0, 0.0, -1.0),
                tol,
            ),
            approx_eq_abs_vec3f(
                bicubic_bezier_patch_normal_vec3f(fold, vec2f(0.5, 0.5)),
                vec3f(0.0, 0.0, 1.0),
                tol,
            ),
        );
}

@expects(vec4<bool>(true))
fn test_patch_normal_degenerate_vec3f() -> vec4<bool> {
    // A patch collapsed to a point, and one whose points all lie on a line,
    // have no normal and no fallback. The line runs along (1, 2, 3) with
    // uneven spacing, so its normalized directions differ by rounding.
    let point = BilinearPatch_vec3f(
            vec3f(1.0, 2.0, 3.0),
            vec3f(1.0, 2.0, 3.0),
            vec3f(1.0, 2.0, 3.0),
            vec3f(1.0, 2.0, 3.0),
        );
    let d = vec3f(1.0, 2.0, 3.0);
    let line = BilinearPatch_vec3f(vec3f(0.0), d, 3.0 * d, 7.0 * d);
    let q = vec3f(1.0, 2.0, 3.0);
    let point_bicubic = BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(q, q, q, q),
            CubicBezier_vec3f(q, q, q, q),
            CubicBezier_vec3f(q, q, q, q),
            CubicBezier_vec3f(q, q, q, q),
        );
    let line_bicubic = BicubicBezierPatch_vec3f(
            CubicBezier_vec3f(0.0 * d, 1.0 * d, 3.0 * d, 7.0 * d),
            CubicBezier_vec3f(2.0 * d, 5.0 * d, 6.0 * d, 9.0 * d),
            CubicBezier_vec3f(4.0 * d, -1.0 * d, 8.0 * d, 11.0 * d),
            CubicBezier_vec3f(13.0 * d, 10.0 * d, 12.0 * d, 17.0 * d),
        );
    return vec4(
            all(bilinear_patch_normal_vec3f(point, vec2f(0.25, 0.5)) == vec3f(0.0)),
            all(bilinear_patch_normal_vec3f(line, vec2f(0.25, 0.5)) == vec3f(0.0)),
            all(bicubic_bezier_patch_normal_vec3f(point_bicubic, vec2f(0.25, 0.5)) == vec3f(0.0)),
            all(bicubic_bezier_patch_normal_vec3f(line_bicubic, vec2f(0.25, 0.5)) == vec3f(0.0)),
        );
}

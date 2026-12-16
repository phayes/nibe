// Generated from src/shaders/geom/winding.test.wesl.j2. Do not edit.
import nibe_gpu::geom::winding::{
    Winding,
    segment_winding,
    triangle_winding,
    winding_add,
    winding_classify
};
import nibe_gpu::math::float::comparison::{approx_eq_abs_f32, approx_eq_rel_f32};

// Allow 4e-5 turns per angle for atan plus a little for vector arithmetic.
fn matches(result: Winding, expected: f32, count: f32) -> bool {
    return !result.ambiguous && approx_eq_abs_f32(result.value, expected, count * 0.00005);
}

fn uncertain(result: Winding) -> bool {
    return result.ambiguous && result.value == 0.0;
}

@expects(vec4<bool>(true))
fn test_open_polyline() -> vec4<bool> {
    let p = vec2f(0);
    let a = vec2f(1, 0);
    let b = vec2f(0, 1);
    let c = vec2f(-1, -1);
    let arc = winding_add(segment_winding(a, b, p), segment_winding(b, c, p));
    return vec4(
            matches(arc, 0.625, 2.0),
            winding_classify(arc, 0.001) == 1,
            matches(segment_winding(c, b, p), -0.375, 1.0),
            matches(segment_winding(a * 1e18, b * 1e-18, p), 0.25, 1.0),
        );
}

fn square(p: vec2f, s: f32) -> Winding {
    let a = vec2f(-1, -s);
    let b = vec2f(1, -s);
    let c = vec2f(1, s);
    let d = vec2f(-1, s);
    return winding_add(
            winding_add(segment_winding(a, b, p), segment_winding(b, c, p)),
            winding_add(segment_winding(c, d, p), segment_winding(d, a, p)),
        );
}

fn classified(result: Winding, expected: f32, side: i32) -> bool {
    return matches(result, expected, 4.0) && winding_classify(result, 0.001) == side;
}

@expects(vec4<bool>(true))
fn test_closed_polyline() -> vec4<bool> {
    return vec4(
            classified(square(vec2f(0.25), 1.0), 1.0, 1),
            classified(square(vec2f(0.25), -1.0), -1.0, 1),
            classified(square(vec2f(2, 1), 1.0), 0.0, -1),
            winding_classify(square(vec2f(0, 1), 1.0), 0.0) == 0,
        );
}

@expects(vec4<bool>(true))
fn test_segment_boundary() -> vec4<bool> {
    let a = vec2f(-1, 0);
    let b = -a;
    return vec4(
            uncertain(segment_winding(a, b, b)),
            uncertain(segment_winding(a, b, vec2f(0, 1e-6))),
            matches(segment_winding(a, b, vec2f(0, -1e-5)), -0.49999682, 1.0),
            matches(segment_winding(a, a, a), 0.0, 1.0),
        );
}

@expects(vec4<bool>(true))
fn test_octant() -> vec4<bool> {
    let x = vec3f(1, 0, 0);
    let y = vec3f(0, 1, 0);
    let z = vec3f(0, 0, 1);
    let p = vec3f(0);
    return vec4(
            matches(triangle_winding(x, y, z, p), 0.125, 1.0),
            matches(triangle_winding(x, z, y, p), -0.125, 1.0),
            matches(triangle_winding(x * 1e18, y * 1e18, z * 1e18, p), 0.125, 1.0),
            matches(triangle_winding(x * 1e-18, y * 1e-18, z * 1e-18, p), 0.125, 1.0),
        );
}

@expects(vec2<bool>(true))
fn test_open_square() -> vec2<bool> {
    // A square of half-width 1 at distance 4 subtends 4 asin(1/17) steradians.
    let a = vec3f(-1, -1, 4);
    let b = vec3f(1, -1, 4);
    let c = vec3f(1, 1, 4);
    let d = vec3f(-1, 1, 4);
    let p = vec3f(0);
    let sum = winding_add(triangle_winding(a, b, c, p), triangle_winding(a, c, d, p));
    return vec2(matches(sum, 0.018734926, 2.0), winding_classify(sum, 0.001) == -1);
}

// At this distance the endpoint offsets disappear from the rounded rays.
// Allow 0.1% relative error for atan (4096 ULP) and vector arithmetic.
@expects(vec2<bool>(true))
fn test_distant_segment() -> vec2<bool> {
    // The half-angle has tangent 1e-8, so the winding is atan(1e-8) / pi.
    let e = vec2f(-2, 1);
    let p = -1e8 * vec2f(1, 2);
    let forward = segment_winding(-e, e, p);
    let backward = segment_winding(e, -e, p);
    return vec2(
            !forward.ambiguous && approx_eq_rel_f32(forward.value, 3.18309886e-9, 0.001),
            !backward.ambiguous && approx_eq_rel_f32(backward.value, -3.18309886e-9, 0.001),
        );
}

@expects(true)
fn test_distant_oblique_square() -> bool {
    // The two half-edges and the view axis are orthogonal with length 3.
    // Use the same square formula as above, asin(1 / (1 + 1e16)) / pi.
    let e = vec3f(2, 1, -2);
    let f = vec3f(-2, 2, -1);
    let p = -1e8 * vec3f(1, 2, 2);
    let sum = winding_add(
            triangle_winding(-e - f, e - f, e + f, p),
            triangle_winding(-e - f, e + f, f - e, p),
        );
    return !sum.ambiguous && approx_eq_rel_f32(sum.value, 3.18309886e-17, 0.001);
}

fn tetrahedron(p: vec3f, reverse: bool) -> Winding {
    let a = vec3f(0);
    let x = vec3f(1, 0, 0);
    let y = vec3f(0, 1, 0);
    let b = select(x, y, reverse);
    let c = select(y, x, reverse);
    let d = vec3f(0, 0, 1);
    return winding_add(
            winding_add(triangle_winding(b, c, d, p), triangle_winding(a, c, b, p)),
            winding_add(triangle_winding(a, b, d, p), triangle_winding(a, d, c, p)),
        );
}

@expects(vec4<bool>(true))
fn test_closed_soup() -> vec4<bool> {
    return vec4(
            classified(tetrahedron(vec3f(0.25), false), 1.0, 1),
            classified(tetrahedron(vec3f(0.25), true), -1.0, 1),
            classified(tetrahedron(vec3f(0.5), false), 0.0, -1),
            winding_classify(tetrahedron(vec3f(0, 0.25, 0.25), false), 0.0) == 0,
        );
}

fn nested_shells(p: vec3f, reverse_inner: bool) -> Winding {
    // The inner tetrahedron has half the size and the same centroid.
    let local = (p - vec3f(0.125)) * 2.0;
    return winding_add(tetrahedron(p, false), tetrahedron(local, reverse_inner));
}

@expects(vec3<bool>(true))
fn test_nested_shells() -> vec3<bool> {
    let cavity = nested_shells(vec3f(0.2), true);
    let wall = nested_shells(vec3f(0.3), true);
    let doubled = nested_shells(vec3f(0.2), false);
    return vec3(
            matches(cavity, 0.0, 8.0) && winding_classify(cavity, 0.001) == -1,
            matches(wall, 1.0, 8.0) && winding_classify(wall, 0.001) == 1,
            matches(doubled, 2.0, 8.0) && winding_classify(doubled, 0.001) == 1,
        );
}

@expects(vec2<bool>(true))
fn test_above_and_below_edge() -> vec2<bool> {
    // Over the midpoint of the base the triangle approaches a quarter
    // sphere. Its two other sides are at distance 1/sqrt(2), so the
    // missing strip is within 1.5e-5 radians of the horizon.
    let b = vec3f(1, 0, 0);
    let c = vec3f(0, 1, 0);
    let p = vec3f(0, 0, 1e-5);
    return vec2(
            matches(triangle_winding(-b, b, c, p), -0.25, 1.0),
            matches(triangle_winding(-b, b, c, -p), 0.25, 1.0),
        );
}

@expects(true)
fn test_thin_octant() -> bool {
    // Twice the area over the squared longest edge is about 1.13e-6.
    // All three rays still span a full octant.
    return matches(
            triangle_winding(vec3f(1, 0, 0), vec3f(0, 8e-7, 0), vec3f(0, 0, 8e-7), vec3f(0)),
            0.125,
            1.0,
        );
}

@expects(vec4<bool>(true))
fn test_triangle_boundary() -> vec4<bool> {
    let a = vec3f(0);
    let b = vec3f(1, 0, 0);
    let c = vec3f(0, 1, 0);
    return vec4(
            uncertain(triangle_winding(a, b, c, a)),
            uncertain(triangle_winding(a, b, c, vec3f(0.5, 0.5, 0))),
            uncertain(triangle_winding(a, b, c, vec3f(0.25, 0.25, 1e-7))),
            matches(triangle_winding(a, b, c, vec3f(1, 1, 0)), 0.0, 1.0),
        );
}

@expects(vec3<bool>(true))
fn test_degenerate_faces() -> vec3<bool> {
    let a = vec3f(0);
    let b = vec3f(1, 2, 3);
    return vec3(
            matches(triangle_winding(a, a, a, a), 0.0, 1.0),
            matches(triangle_winding(a, b, b * 2.0, b), 0.0, 1.0),
            matches(triangle_winding(a, b, b + vec3f(1e-6, 0, 0), a), 0.0, 1.0),
        );
}

@expects(vec4i(0, 0, 0, -1))
fn test_margin() -> vec4i {
    return vec4i(
            winding_classify(Winding(-0.5, false), 0.0),
            winding_classify(Winding(0.625, false), 0.125),
            winding_classify(Winding(-0.375, false), 0.125),
            winding_classify(Winding(), 0.0),
        );
}

@expects(vec3<bool>(true))
fn test_incomplete_sum() -> vec3<bool> {
    let partial = Winding(1.25, false);
    let missing = Winding(0.0, true);
    let sum = winding_add(missing, partial);
    return vec3(
            sum.value == 1.25,
            winding_classify(sum, 0.0) == 0,
            winding_add(partial, missing).ambiguous,
        );
}

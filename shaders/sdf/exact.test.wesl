// Generated from src/shaders/sdf/exact.test.wesl.j2. Do not edit.
// Check three properties that every exact signed distance has, for each shape
// documented as exact, at points spread over a cube around it:
//
// - Where it is smooth, its gradient has length 1.
// - Moving back along the gradient by the distance lands on the surface. A
//   bound such as the largest gap to a box's faces has unit gradients and still
//   fails this near corners.
// - Between two points it changes by at most the distance between them.
//
// Points where the distance is not smooth, up to 20% of those checked for each
// shape, skip the first two checks. A shape that is wrong only at such points
// passes them. The third check covers every point.
//
// Together with the hand-calculated distances in the other test files, which
// place the surface, these show that a shape measures distance everywhere.
import nibe_gpu::rand::sequence::{halton_2d, halton_3d};
import nibe_gpu::sdf::operators::{
    sdf_repeat_candidate_2d,
    sdf_repeat_candidate_3d,
    sdf_repeat_polar_candidate
};
import nibe_gpu::sdf::polyhedra::{sdf_dodecahedron, sdf_icosahedron, sdf_tetrahedron};
import nibe_gpu::sdf::primitives::{
    sdf_box_2d,
    sdf_box_3d,
    sdf_box_frame,
    sdf_capped_cone,
    sdf_capped_cylinder,
    sdf_capped_torus,
    sdf_capsule_2d,
    sdf_capsule_3d,
    sdf_circle,
    sdf_ellipse,
    sdf_ellipsoid,
    sdf_equilateral_triangle,
    sdf_hexagon,
    sdf_hexagonal_prism,
    sdf_infinite_cylinder,
    sdf_line,
    sdf_octahedron,
    sdf_oriented_box,
    sdf_oriented_cylinder,
    sdf_plane,
    sdf_regular_polygon,
    sdf_rhombus,
    sdf_round_cone_2d,
    sdf_round_cone_3d,
    sdf_rounded_box_2d,
    sdf_rounded_box_3d,
    sdf_rounded_box_corners,
    sdf_rounded_cylinder,
    sdf_sector,
    sdf_sphere,
    sdf_spheroid,
    sdf_square_pyramid,
    sdf_torus,
    sdf_triangle,
    sdf_triangular_prism
};

const sample_count = 512u;

// Sample coordinates lie within 1.5 of the origin.
const half_width = 1.5;

// Half the width of the central differences. Rounding errors near 2e-7 in the
// distances give errors near 2e-4 in the gradient.
const h = 0.0009765625;
const gradient_tolerance = 0.005;

// A gradient that turns or jumps inside the stencil shows up as a second
// difference. Up to this size, it changes each component of the gradient by at
// most `gradient_tolerance`. Smooth surfaces pass unless their centre of
// curvature is within about 0.1.
const smooth_limit = 2.0 * h * gradient_tolerance;

// Moving along a gradient with the error above misses the surface by up to that
// error times the distance moved, which is below 3.
const surface_tolerance = 0.015;

// Rounding in the distances and in the length moved.
const step_tolerance = 0.000003;

// A leaning drop, repeated in cells 1.2 units wide.
fn repeated_drops_2d(p: vec2f) -> f32 {
    var best = 1e30;
    for(var i = 0u; i < 4u; i++) {
        let local = sdf_repeat_candidate_2d(p, vec2f(1.2), i).local;
        best = min(best, sdf_round_cone_2d(local, vec2f(-0.2, -0.3), vec2f(0.4, 0.35), 0.2, 0.1));
    }
    return best;
}

fn repeated_drops_3d(p: vec3f) -> f32 {
    var best = 1e30;
    for(var i = 0u; i < 8u; i++) {
        let local = sdf_repeat_candidate_3d(p, vec3f(1.4), i).local;
        best = min(
                best,
                sdf_round_cone_3d(local, vec3f(-0.2, -0.3, 0.1), vec3f(0.4, 0.35, 0.5), 0.3, 0.15),
            );
    }
    return best;
}

fn repeated_drops_polar(p: vec2f) -> f32 {
    var best = 1e30;
    for(var i = 0u; i < 2u; i++) {
        let local = sdf_repeat_polar_candidate(p, 5u, i).local;
        best = min(best, sdf_round_cone_2d(local, vec2f(0.6, -0.2), vec2f(1.0, 0.45), 0.15, 0.2));
    }
    return best;
}

// Each shape: name, dimensions, distance at `p`, and whether it has an inside
// where the distance is exact. The first is only a bound, so it must fail.

fn ellipsoid_distance(p: vec3f) -> f32 {
    return sdf_ellipsoid(p, vec3f(1.2, 0.5, 0.8));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn ellipsoid_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = ellipsoid_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(ellipsoid_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = ellipsoid_distance(p + e);
            let behind = ellipsoid_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(ellipsoid_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

fn circle_distance(p: vec2f) -> f32 {
    return sdf_circle(p, 0.8);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn circle_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = circle_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(circle_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = circle_distance(p + e);
            let behind = circle_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(circle_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_circle() -> vec4u {
    return circle_failures();
}

fn sphere_distance(p: vec3f) -> f32 {
    return sdf_sphere(p, 0.9);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn sphere_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = sphere_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(sphere_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = sphere_distance(p + e);
            let behind = sphere_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(sphere_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_sphere() -> vec4u {
    return sphere_failures();
}

fn line_distance(p: vec2f) -> f32 {
    return sdf_line(p, vec2f(0.6, -0.8), 0.2);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn line_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = line_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(line_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = line_distance(p + e);
            let behind = line_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(line_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_line() -> vec4u {
    return line_failures();
}

fn plane_distance(p: vec3f) -> f32 {
    return sdf_plane(p, vec3f(2.0, -1.0, 2.0) / 3.0, 0.2);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn plane_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = plane_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(plane_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = plane_distance(p + e);
            let behind = plane_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(plane_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_plane() -> vec4u {
    return plane_failures();
}

fn box_2d_distance(p: vec2f) -> f32 {
    return sdf_box_2d(p, vec2f(0.9, 0.5));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn box_2d_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = box_2d_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(box_2d_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = box_2d_distance(p + e);
            let behind = box_2d_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(box_2d_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_box_2d() -> vec4u {
    return box_2d_failures();
}

fn box_3d_distance(p: vec3f) -> f32 {
    return sdf_box_3d(p, vec3f(0.9, 0.5, 0.7));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn box_3d_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = box_3d_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(box_3d_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = box_3d_distance(p + e);
            let behind = box_3d_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(box_3d_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_box_3d() -> vec4u {
    return box_3d_failures();
}

fn rounded_box_2d_distance(p: vec2f) -> f32 {
    return sdf_rounded_box_2d(p, vec2f(0.9, 0.5), 0.2);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn rounded_box_2d_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = rounded_box_2d_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(rounded_box_2d_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = rounded_box_2d_distance(p + e);
            let behind = rounded_box_2d_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(rounded_box_2d_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_rounded_box_2d() -> vec4u {
    return rounded_box_2d_failures();
}

fn rounded_box_3d_distance(p: vec3f) -> f32 {
    return sdf_rounded_box_3d(p, vec3f(0.9, 0.5, 0.7), 0.2);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn rounded_box_3d_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = rounded_box_3d_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(rounded_box_3d_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = rounded_box_3d_distance(p + e);
            let behind = rounded_box_3d_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(rounded_box_3d_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_rounded_box_3d() -> vec4u {
    return rounded_box_3d_failures();
}

fn rounded_box_corners_distance(p: vec2f) -> f32 {
    return sdf_rounded_box_corners(p, vec2f(0.9, 0.6), vec4f(0.1, 0.5, 0.0, 0.3));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn rounded_box_corners_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = rounded_box_corners_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(
                    abs(rounded_box_corners_distance(q) - d) > length(q - p) + step_tolerance,
                );
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = rounded_box_corners_distance(p + e);
            let behind = rounded_box_corners_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(rounded_box_corners_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_rounded_box_corners() -> vec4u {
    return rounded_box_corners_failures();
}

fn oriented_box_distance(p: vec2f) -> f32 {
    return sdf_oriented_box(p, vec2f(-0.7, -0.4), vec2f(0.6, 0.8), 0.3);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn oriented_box_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = oriented_box_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(oriented_box_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = oriented_box_distance(p + e);
            let behind = oriented_box_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(oriented_box_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_oriented_box() -> vec4u {
    return oriented_box_failures();
}

fn capsule_2d_distance(p: vec2f) -> f32 {
    return sdf_capsule_2d(p, vec2f(-0.7, -0.4), vec2f(0.6, 0.8), 0.3);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn capsule_2d_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = capsule_2d_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(capsule_2d_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = capsule_2d_distance(p + e);
            let behind = capsule_2d_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(capsule_2d_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_capsule_2d() -> vec4u {
    return capsule_2d_failures();
}

fn capsule_3d_distance(p: vec3f) -> f32 {
    return sdf_capsule_3d(p, vec3f(-0.7, -0.4, 0.3), vec3f(0.6, 0.8, -0.2), 0.4);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn capsule_3d_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = capsule_3d_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(capsule_3d_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = capsule_3d_distance(p + e);
            let behind = capsule_3d_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(capsule_3d_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_capsule_3d() -> vec4u {
    return capsule_3d_failures();
}

fn round_cone_2d_distance(p: vec2f) -> f32 {
    return sdf_round_cone_2d(p, vec2f(-0.6, -0.3), vec2f(0.7, 0.6), 0.5, 0.2);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn round_cone_2d_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = round_cone_2d_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(round_cone_2d_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = round_cone_2d_distance(p + e);
            let behind = round_cone_2d_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(round_cone_2d_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_round_cone_2d() -> vec4u {
    return round_cone_2d_failures();
}

fn round_cone_3d_distance(p: vec3f) -> f32 {
    return sdf_round_cone_3d(p, vec3f(-0.6, -0.3, 0.3), vec3f(0.7, 0.6, -0.2), 0.6, 0.2);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn round_cone_3d_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = round_cone_3d_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(round_cone_3d_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = round_cone_3d_distance(p + e);
            let behind = round_cone_3d_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(round_cone_3d_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_round_cone_3d() -> vec4u {
    return round_cone_3d_failures();
}

fn rhombus_distance(p: vec2f) -> f32 {
    return sdf_rhombus(p, vec2f(1.2, 0.7));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn rhombus_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = rhombus_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(rhombus_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = rhombus_distance(p + e);
            let behind = rhombus_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(rhombus_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_rhombus() -> vec4u {
    return rhombus_failures();
}

fn hexagon_distance(p: vec2f) -> f32 {
    return sdf_hexagon(p, 0.8);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn hexagon_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = hexagon_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(hexagon_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = hexagon_distance(p + e);
            let behind = hexagon_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(hexagon_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_hexagon() -> vec4u {
    return hexagon_failures();
}

fn equilateral_triangle_distance(p: vec2f) -> f32 {
    return sdf_equilateral_triangle(p, 0.5);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn equilateral_triangle_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = equilateral_triangle_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(
                    abs(equilateral_triangle_distance(q) - d) > length(q - p) + step_tolerance,
                );
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = equilateral_triangle_distance(p + e);
            let behind = equilateral_triangle_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(equilateral_triangle_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_equilateral_triangle() -> vec4u {
    return equilateral_triangle_failures();
}

fn triangle_distance(p: vec2f) -> f32 {
    return sdf_triangle(p, vec2f(-1.0, -0.7), vec2f(1.1, -0.3), vec2f(-0.2, 1.0));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn triangle_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = triangle_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(triangle_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = triangle_distance(p + e);
            let behind = triangle_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(triangle_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_triangle() -> vec4u {
    return triangle_failures();
}

fn triangle_obtuse_distance(p: vec2f) -> f32 {
    return sdf_triangle(p, vec2f(-1.2, 0.6), vec2f(1.3, 0.4), vec2f(0.3, -0.5));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn triangle_obtuse_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = triangle_obtuse_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(triangle_obtuse_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = triangle_obtuse_distance(p + e);
            let behind = triangle_obtuse_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(triangle_obtuse_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_triangle_obtuse() -> vec4u {
    return triangle_obtuse_failures();
}

fn sector_distance(p: vec2f) -> f32 {
    return sdf_sector(p, 0.4, 1.2, vec2f(0.8, 0.6));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn sector_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = sector_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(sector_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = sector_distance(p + e);
            let behind = sector_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(sector_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_sector() -> vec4u {
    return sector_failures();
}

fn sector_wide_distance(p: vec2f) -> f32 {
    return sdf_sector(p, 0.5, 1.1, vec2f(0.6, -0.8));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn sector_wide_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = sector_wide_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(sector_wide_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = sector_wide_distance(p + e);
            let behind = sector_wide_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(sector_wide_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_sector_wide() -> vec4u {
    return sector_wide_failures();
}

fn sector_pie_distance(p: vec2f) -> f32 {
    return sdf_sector(p, 0.0, 1.2, vec2f(0.8, -0.6));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn sector_pie_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = sector_pie_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(sector_pie_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = sector_pie_distance(p + e);
            let behind = sector_pie_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(sector_pie_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_sector_pie() -> vec4u {
    return sector_pie_failures();
}

fn sector_arc_distance(p: vec2f) -> f32 {
    return sdf_sector(p, 0.8, 0.8, vec2f(0.6, -0.8));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn sector_arc_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = sector_arc_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(sector_arc_distance(q) - d) > length(q - p) + step_tolerance);
        }

        // This shape is only exact outside.
        if d <= h {
            continue;
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = sector_arc_distance(p + e);
            let behind = sector_arc_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(sector_arc_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_sector_arc() -> vec4u {
    return sector_arc_failures();
}

fn regular_pentagon_distance(p: vec2f) -> f32 {
    return sdf_regular_polygon(p, 0.8, 5u);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn regular_pentagon_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = regular_pentagon_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(regular_pentagon_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = regular_pentagon_distance(p + e);
            let behind = regular_pentagon_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(regular_pentagon_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_regular_pentagon() -> vec4u {
    return regular_pentagon_failures();
}

fn regular_heptagon_distance(p: vec2f) -> f32 {
    return sdf_regular_polygon(p, 0.9, 7u);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn regular_heptagon_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = regular_heptagon_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(regular_heptagon_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = regular_heptagon_distance(p + e);
            let behind = regular_heptagon_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(regular_heptagon_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_regular_heptagon() -> vec4u {
    return regular_heptagon_failures();
}

fn ellipse_wide_distance(p: vec2f) -> f32 {
    return sdf_ellipse(p, vec2f(1.2, 0.5));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn ellipse_wide_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = ellipse_wide_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(ellipse_wide_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = ellipse_wide_distance(p + e);
            let behind = ellipse_wide_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(ellipse_wide_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_ellipse_wide() -> vec4u {
    return ellipse_wide_failures();
}

fn ellipse_tall_distance(p: vec2f) -> f32 {
    return sdf_ellipse(p, vec2f(0.7, 1.0));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn ellipse_tall_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = ellipse_tall_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(ellipse_tall_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = ellipse_tall_distance(p + e);
            let behind = ellipse_tall_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(ellipse_tall_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_ellipse_tall() -> vec4u {
    return ellipse_tall_failures();
}

fn spheroid_flattened_distance(p: vec3f) -> f32 {
    return sdf_spheroid(p, 1.2, 0.6);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn spheroid_flattened_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = spheroid_flattened_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong
                .z += u32(abs(spheroid_flattened_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = spheroid_flattened_distance(p + e);
            let behind = spheroid_flattened_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(spheroid_flattened_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_spheroid_flattened() -> vec4u {
    return spheroid_flattened_failures();
}

fn spheroid_elongated_distance(p: vec3f) -> f32 {
    return sdf_spheroid(p, 0.7, 1.3);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn spheroid_elongated_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = spheroid_elongated_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong
                .z += u32(abs(spheroid_elongated_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = spheroid_elongated_distance(p + e);
            let behind = spheroid_elongated_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(spheroid_elongated_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_spheroid_elongated() -> vec4u {
    return spheroid_elongated_failures();
}

fn torus_distance(p: vec3f) -> f32 {
    return sdf_torus(p, 0.9, 0.4);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn torus_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = torus_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(torus_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = torus_distance(p + e);
            let behind = torus_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(torus_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_torus() -> vec4u {
    return torus_failures();
}

fn capped_torus_distance(p: vec3f) -> f32 {
    return sdf_capped_torus(p, 0.9, 0.35, vec2f(0.8, -0.6));
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn capped_torus_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = capped_torus_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(capped_torus_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = capped_torus_distance(p + e);
            let behind = capped_torus_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(capped_torus_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_capped_torus() -> vec4u {
    return capped_torus_failures();
}

fn capped_cylinder_distance(p: vec3f) -> f32 {
    return sdf_capped_cylinder(p, 0.8, 0.6);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn capped_cylinder_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = capped_cylinder_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(capped_cylinder_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = capped_cylinder_distance(p + e);
            let behind = capped_cylinder_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(capped_cylinder_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_capped_cylinder() -> vec4u {
    return capped_cylinder_failures();
}

fn oriented_cylinder_distance(p: vec3f) -> f32 {
    return sdf_oriented_cylinder(p, vec3f(-0.6, -0.5, 0.3), vec3f(0.5, 0.7, -0.2), 0.6);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn oriented_cylinder_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = oriented_cylinder_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(oriented_cylinder_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = oriented_cylinder_distance(p + e);
            let behind = oriented_cylinder_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(oriented_cylinder_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_oriented_cylinder() -> vec4u {
    return oriented_cylinder_failures();
}

fn infinite_cylinder_distance(p: vec3f) -> f32 {
    return sdf_infinite_cylinder(p, 0.7);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn infinite_cylinder_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = infinite_cylinder_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(infinite_cylinder_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = infinite_cylinder_distance(p + e);
            let behind = infinite_cylinder_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(infinite_cylinder_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_infinite_cylinder() -> vec4u {
    return infinite_cylinder_failures();
}

fn rounded_cylinder_distance(p: vec3f) -> f32 {
    return sdf_rounded_cylinder(p, 0.8, 0.6, 0.2);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn rounded_cylinder_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = rounded_cylinder_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(rounded_cylinder_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = rounded_cylinder_distance(p + e);
            let behind = rounded_cylinder_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(rounded_cylinder_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_rounded_cylinder() -> vec4u {
    return rounded_cylinder_failures();
}

fn capped_cone_distance(p: vec3f) -> f32 {
    return sdf_capped_cone(p, 1.0, 0.4, 0.7);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn capped_cone_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = capped_cone_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(capped_cone_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = capped_cone_distance(p + e);
            let behind = capped_cone_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(capped_cone_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_capped_cone() -> vec4u {
    return capped_cone_failures();
}

fn octahedron_distance(p: vec3f) -> f32 {
    return sdf_octahedron(p, 1.3);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn octahedron_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = octahedron_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(octahedron_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = octahedron_distance(p + e);
            let behind = octahedron_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(octahedron_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_octahedron() -> vec4u {
    return octahedron_failures();
}

fn hexagonal_prism_distance(p: vec3f) -> f32 {
    return sdf_hexagonal_prism(p, 0.8, 0.6);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn hexagonal_prism_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = hexagonal_prism_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(hexagonal_prism_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = hexagonal_prism_distance(p + e);
            let behind = hexagonal_prism_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(hexagonal_prism_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_hexagonal_prism() -> vec4u {
    return hexagonal_prism_failures();
}

fn triangular_prism_distance(p: vec3f) -> f32 {
    return sdf_triangular_prism(p, 0.6, 0.6);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn triangular_prism_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = triangular_prism_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(triangular_prism_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = triangular_prism_distance(p + e);
            let behind = triangular_prism_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(triangular_prism_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_triangular_prism() -> vec4u {
    return triangular_prism_failures();
}

fn square_pyramid_distance(p: vec3f) -> f32 {
    return sdf_square_pyramid(p, 1.0, 1.3);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn square_pyramid_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = square_pyramid_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(square_pyramid_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = square_pyramid_distance(p + e);
            let behind = square_pyramid_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(square_pyramid_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_square_pyramid() -> vec4u {
    return square_pyramid_failures();
}

fn box_frame_distance(p: vec3f) -> f32 {
    return sdf_box_frame(p, vec3f(1.0, 0.8, 0.9), 0.15);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn box_frame_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = box_frame_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(box_frame_distance(q) - d) > length(q - p) + step_tolerance);
        }

        // This shape is only exact outside.
        if d <= h {
            continue;
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = box_frame_distance(p + e);
            let behind = box_frame_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(box_frame_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_box_frame() -> vec4u {
    return box_frame_failures();
}

fn tetrahedron_distance(p: vec3f) -> f32 {
    return sdf_tetrahedron(p, 1.6);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn tetrahedron_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = tetrahedron_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(tetrahedron_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = tetrahedron_distance(p + e);
            let behind = tetrahedron_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(tetrahedron_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_tetrahedron() -> vec4u {
    return tetrahedron_failures();
}

fn icosahedron_distance(p: vec3f) -> f32 {
    return sdf_icosahedron(p, 1.0);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn icosahedron_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = icosahedron_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(icosahedron_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = icosahedron_distance(p + e);
            let behind = icosahedron_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(icosahedron_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_icosahedron() -> vec4u {
    return icosahedron_failures();
}

fn dodecahedron_distance(p: vec3f) -> f32 {
    return sdf_dodecahedron(p, 1.0);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn dodecahedron_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = dodecahedron_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(abs(dodecahedron_distance(q) - d) > length(q - p) + step_tolerance);
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = dodecahedron_distance(p + e);
            let behind = dodecahedron_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(dodecahedron_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_dodecahedron() -> vec4u {
    return dodecahedron_failures();
}

fn repeat_candidate_2d_distance(p: vec2f) -> f32 {
    return repeated_drops_2d(p);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn repeat_candidate_2d_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = repeat_candidate_2d_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(
                    abs(repeat_candidate_2d_distance(q) - d) > length(q - p) + step_tolerance,
                );
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = repeat_candidate_2d_distance(p + e);
            let behind = repeat_candidate_2d_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(repeat_candidate_2d_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_repeat_candidate_2d() -> vec4u {
    return repeat_candidate_2d_failures();
}

fn repeat_candidate_3d_distance(p: vec3f) -> f32 {
    return repeated_drops_3d(p);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn repeat_candidate_3d_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_3d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = repeat_candidate_3d_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_3d(4u * i + k + 1u) - 0.5 + vec3f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(
                    abs(repeat_candidate_3d_distance(q) - d) > length(q - p) + step_tolerance,
                );
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec3f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 3u; k++) {
            var e = vec3f(0.0);
            e[k] = h;
            let ahead = repeat_candidate_3d_distance(p + e);
            let behind = repeat_candidate_3d_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(repeat_candidate_3d_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_repeat_candidate_3d() -> vec4u {
    return repeat_candidate_3d_failures();
}

fn repeat_polar_candidate_distance(p: vec2f) -> f32 {
    return repeated_drops_polar(p);
}

// Counts, in order: gradients that do not have unit length, moves along the
// gradient that miss the surface, and pairs of points between which the
// distance changes too much. The last component is the number of samples, which
// shows that the loop ran to the end, or 0 if too few points were smooth or too
// few were inside.
fn repeat_polar_candidate_failures() -> vec4u {
    var wrong = vec3u(0u);
    var samples = 0u;
    var checked = 0u;
    var smooth_points = 0u;
    var inside = 0u;
    for(var i = 0u; i < sample_count; i++) {
        // Skip the first sample, which is a corner of the cube.
        let p = (halton_2d(i + 1u) * 2.0 - 1.0) * half_width;
        let d = repeat_polar_candidate_distance(p);
        samples++;

        // Compare with points in every direction, from 0.001 to 1 away.
        for(var k = 0u; k < 4u; k++) {
            let direction = normalize(halton_2d(4u * i + k + 1u) - 0.5 + vec2f(0.0001));

            let q = p + direction * pow(0.1, f32(k));
            wrong.z += u32(
                    abs(repeat_polar_candidate_distance(q) - d) > length(q - p) + step_tolerance,
                );
        }

        checked++;
        inside += u32(d < 0.0);

        // Take central differences, and look for a jump in the slope.
        var gradient = vec2f(0.0);
        var bend = 0.0;
        for(var k = 0u; k < 2u; k++) {
            var e = vec2f(0.0);
            e[k] = h;
            let ahead = repeat_polar_candidate_distance(p + e);
            let behind = repeat_polar_candidate_distance(p - e);
            gradient[k] = (ahead - behind) / (2.0 * h);
            bend = max(bend, abs(ahead - 2.0 * d + behind));
        }
        if bend > smooth_limit {
            continue;
        }
        smooth_points++;
        wrong.x += u32(abs(length(gradient) - 1.0) > gradient_tolerance);
        wrong.y += u32(abs(repeat_polar_candidate_distance(p - d * gradient)) > surface_tolerance);
    }

    // Most points must count, and enough of them must be inside.
    var covered = smooth_points * 10u >= checked * 8u && checked >= 256u;

    covered &= inside >= 16u;

    return vec4u(wrong, select(0u, samples, covered));
}

@expects(vec4u(0u, 0u, 0u, 512u))
fn test_exact_repeat_polar_candidate() -> vec4u {
    return repeat_polar_candidate_failures();
}

// Prove that the first two checks can fail. With unequal radii, the result of
// `sdf_ellipsoid` falls short of the distance over most of the space around it,
// so at least a quarter of the samples must fail each check.
@expects(vec3<bool>(true))
fn test_bound_fails_ellipsoid() -> vec3<bool> {
    let failures = ellipsoid_failures();
    return vec3(
            failures.x >= sample_count / 4u,
            failures.y >= sample_count / 4u,
            failures.w == sample_count,
        );
}

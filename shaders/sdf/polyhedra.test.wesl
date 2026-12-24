// Generated from src/shaders/sdf/polyhedra.test.wesl.j2. Do not edit.
import nibe_gpu::math::float::comparison::{approx_eq_abs_vec3f, approx_eq_each_vec4f};
import nibe_gpu::sdf::polyhedra::{sdf_dodecahedron, sdf_icosahedron, sdf_tetrahedron};

// Choose radii that leave the documented vertices unscaled.
const phi_test = 1.618033988749895;
const tetrahedron_radius = 1.7320508075688772;
const icosahedron_radius = 1.902113032590307;
const dodecahedron_radius = 1.7320508075688772;

// Allow for rounding in the folds, projections and lengths at unit scale.
const tolerance = 0.000003;

@expects(vec4<bool>(true))
fn test_tetrahedron_features() -> vec4<bool> {
    // On the edge x = 1, y = -z, (1, 1/4, 1/4) is perpendicular
    // to the edge and between the two adjacent face normals.
    let edge = vec3f(1.0, 0.5, -0.5);
    let vertex = vec3f(-1.0);
    let r = tetrahedron_radius;
    let actual = vec4f(
            sdf_tetrahedron(edge, r),
            sdf_tetrahedron(vertex, r),
            sdf_tetrahedron(edge + vec3f(1.0, 0.25, 0.25), r),
            sdf_tetrahedron(vertex - vec3f(1.0, 2.0, 2.0), r),
        );
    return approx_eq_each_vec4f(actual, vec4f(0.0, 0.0, sqrt(1.125), 3.0), tolerance, 0.0);
}

@expects(vec4<bool>(true))
fn test_tetrahedron_vertex_folds() -> vec4<bool> {
    // The shortest offset component determines which pair of signs
    // flips. The last point already lies in the chosen cone.
    let vertex = vec3f(-1.0);
    let r = tetrahedron_radius;
    let actual = vec4f(
            sdf_tetrahedron(vertex - vec3f(1.0, 2.0, 3.0), r),
            sdf_tetrahedron(vertex - vec3f(2.0, 1.0, 2.0), r),
            sdf_tetrahedron(vertex - vec3f(2.0, 2.0, 1.0), r),
            sdf_tetrahedron(vec3f(-1.0, 1.0, 1.0) + vec3f(-1.0, 2.0, 2.0), r),
        );
    return approx_eq_each_vec4f(actual, vec4f(sqrt(14.0), 3.0, 3.0, 3.0), tolerance, 0.0);
}

@expects(vec4<bool>(true))
fn test_icosahedron_features() -> vec4<bool> {
    // The edge joins (0, ±1, φ). Both displacements have nonpositive
    // dot product with every vector from the chosen feature to a vertex.
    let edge = vec3f(0.0, -0.5, phi_test);
    let vertex = vec3f(0.0, 1.0, phi_test);
    let r = icosahedron_radius;
    let actual = vec4f(
            sdf_icosahedron(edge, r),
            sdf_icosahedron(vertex, r),
            sdf_icosahedron(edge + vec3f(0.25, 0.0, 1.0), r),
            sdf_icosahedron(vertex + vec3f(0.25, 1.0, 2.0), r),
        );
    return approx_eq_each_vec4f(actual, vec4f(0.0, 0.0, sqrt(1.0625), 2.25), tolerance, 0.0);
}

@expects(vec4<bool>(true))
fn test_icosahedron_edge_and_vertex_folds() -> vec4<bool> {
    // Rotate both displaced samples to the other two coordinate planes.
    let p = vec3f(0.0, -0.5, phi_test) + vec3f(0.25, 0.0, 1.0);
    let q = vec3f(0.0, 1.0, phi_test) + vec3f(0.25, 1.0, 2.0);
    let r = icosahedron_radius;
    let actual = vec4f(
            sdf_icosahedron(p.yzx, r),
            sdf_icosahedron(p.zxy, r),
            sdf_icosahedron(q.yzx, r),
            sdf_icosahedron(q.zxy, r),
        );
    return approx_eq_each_vec4f(actual, vec4f(vec2f(sqrt(1.0625)), 2.25, 2.25), tolerance, 0.0);
}

@expects(vec4<bool>(true))
fn test_icosahedron_adjacent_faces() -> vec4<bool> {
    // Average (0, ±1, φ) and (φ, 0, 1), then move along the face normal.
    let centre = vec3f(phi_test, 0.0, 2.0 * phi_test + 1.0) / 3.0;
    let h = length(centre);
    let r = icosahedron_radius;
    let actual = vec4f(
            sdf_icosahedron(centre, r),
            sdf_icosahedron(centre * 0.5, r),
            sdf_icosahedron(centre.yzx * 2.0, r),
            sdf_icosahedron(centre.zxy * 2.0, r),
        );
    return approx_eq_each_vec4f(actual, vec4f(0.0, -0.5 * h, h, h), tolerance, 0.0);
}

@expects(vec4<bool>(true))
fn test_dodecahedron_features() -> vec4<bool> {
    // The edge joins (±1/φ, 0, φ). An outward offset from it that is
    // perpendicular to x and between the normals (0, ±1, φ) leaves the nearest
    // point in place. At the vertex (1, 1, 1), (1, 2, 2) has a negative dot
    // product with all three edges leaving it.
    let edge = vec3f(0.25, 0.0, phi_test);
    let vertex = vec3f(1.0);
    let r = dodecahedron_radius;
    let actual = vec4f(
            sdf_dodecahedron(edge, r),
            sdf_dodecahedron(vertex, r),
            sdf_dodecahedron(edge + vec3f(0.0, -0.5, 1.0), r),
            sdf_dodecahedron(vertex + vec3f(1.0, 2.0, 2.0), r),
        );
    return approx_eq_each_vec4f(actual, vec4f(0.0, 0.0, sqrt(1.25), 3.0), tolerance, 0.0);
}

@expects(vec4<bool>(true))
fn test_dodecahedron_other_vertices() -> vec4<bool> {
    // The 12 vertices off the cube's corners include (1/φ, 0, φ). Offsets
    // straight out from the centre keep them nearest.
    let v = vec3f(1.0 / phi_test, 0.0, phi_test);
    let r = dodecahedron_radius;
    let actual = vec4f(
            sdf_dodecahedron(v, r),
            sdf_dodecahedron(v * 2.0, r),
            sdf_dodecahedron(-v.yzx * 2.0, r),
            sdf_dodecahedron(v.zxy * vec3f(-3.0, 3.0, 3.0), r),
        );
    return approx_eq_each_vec4f(actual, vec4f(0.0, r, r, 2.0 * r), 2.0 * tolerance, 0.0);
}

@expects(vec4<bool>(true))
fn test_dodecahedron_faces() -> vec4<bool> {
    // The five vertices (±1/φ, 0, φ), (±1, 1, 1) and (0, φ, 1/φ) share the
    // face along (0, 1, φ). Average them, then move along the normal.
    let centre = vec3f(0.0, 2.0 + phi_test, 2.0 * phi_test + 2.0 + 1.0 / phi_test) / 5.0;
    let h = length(centre);
    let r = dodecahedron_radius;
    let actual = vec4f(
            sdf_dodecahedron(centre, r),
            sdf_dodecahedron(centre.yzx * 0.5, r),
            sdf_dodecahedron(centre.zxy * 2.0, r),
            sdf_dodecahedron(centre * vec3f(1.0, -3.0, 3.0), r),
        );
    return approx_eq_each_vec4f(actual, vec4f(0.0, -0.5 * h, h, 2.0 * h), 2.0 * tolerance, 0.0);
}

@expects(vec4<bool>(true))
fn test_dodecahedron_edges_of_a_face() -> vec4<bool> {
    // From the middle of an edge, move by a positive mix of the normals of the
    // two faces that meet there. Edges of the face along (0, 1, φ) join
    // (1, 1, 1) to (1/φ, 0, φ), and (1, 1, 1) to (0, φ, 1/φ).
    let face = vec3f(0.0, 1.0, phi_test);
    let first = vec3f(1.0 + 1.0 / phi_test, 1.0, 1.0 + phi_test) * 0.5;
    let second = vec3f(1.0, 1.0 + phi_test, 1.0 + 1.0 / phi_test) * 0.5;
    let first_move = face + 0.5 * vec3f(phi_test, 0.0, 1.0);
    let second_move = face + 0.5 * vec3f(1.0, phi_test, 0.0);
    let r = dodecahedron_radius;
    let actual = vec4f(
            sdf_dodecahedron(first + first_move, r),
            sdf_dodecahedron((first + first_move) * vec3f(-1.0, 1.0, 1.0), r),
            sdf_dodecahedron(second + second_move, r),
            sdf_dodecahedron((second + second_move).yzx, r),
        );
    let expected = vec4f(vec2f(length(first_move)), vec2f(length(second_move)));
    return approx_eq_each_vec4f(actual, expected, tolerance, 0.0);
}

@expects(vec4<bool>(true))
fn test_dodecahedron_zero_and_scale() -> vec4<bool> {
    // The inradius of this size is φ² / sqrt(1 + φ²).
    let r = dodecahedron_radius;
    let actual = vec4f(
            sdf_dodecahedron(vec3f(0.0), 0.0),
            sdf_dodecahedron(vec3f(-3.0, 4.0, 0.0), 0.0),
            sdf_dodecahedron(vec3f(0.0), 0.5 * r),
            sdf_dodecahedron(vec3f(0.0), 2.0 * r),
        );
    return approx_eq_each_vec4f(actual, vec4f(0.0, 5.0, -0.6881910, -2.7527638), tolerance, 0.0);
}

fn gradient_tetrahedron(p: vec3f) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = 0.001;
        g[k] = sdf_tetrahedron(p + e, tetrahedron_radius)
            - sdf_tetrahedron(p + -e, tetrahedron_radius);
    }
    return g / (2.0 * 0.001);
}

@expects(vec4<bool>(true))
fn test_tetrahedron_face() -> vec4<bool> {
    // Average the three vertices of the face facing (-1, 1, -1).
    let r = tetrahedron_radius;
    let centre = vec3f(-1.0, 1.0, -1.0) * ((1.0) / 3.0);
    let h = length(centre);
    let actual = vec4f(
            sdf_tetrahedron(vec3f(0.0), r),
            sdf_tetrahedron(centre * 0.5, r),
            sdf_tetrahedron(centre, r),
            sdf_tetrahedron(centre * 2.0, r),
        );
    return approx_eq_each_vec4f(actual, vec4f(-h, -0.5 * h, 0.0, h), tolerance, 0.0);
}

@expects(vec4<bool>(true))
fn test_tetrahedron_zero_and_scale() -> vec4<bool> {
    let r = tetrahedron_radius;
    let actual = vec4f(
            sdf_tetrahedron(vec3f(0.0), 0.0),
            sdf_tetrahedron(vec3f(-3.0, 4.0, 0.0), 0.0),
            sdf_tetrahedron(vec3f(0.0), 0.5 * r),
            sdf_tetrahedron(vec3f(0.0), 2.0 * r),
        );
    let h = (1.0) / sqrt(3.0);
    return approx_eq_each_vec4f(actual, vec4f(0.0, 5.0, -0.5 * h, -2.0 * h), tolerance, 0.0);
}

@expects(true)
fn test_tetrahedron_unit_gradients() -> bool {
    // Inside near a face, then outside nearest an edge and a vertex.
    let norms = vec3f(
            length(gradient_tetrahedron(vec3f(0.15))),
            length(gradient_tetrahedron(vec3f(0.0, 0.0, -3.0))),
            length(gradient_tetrahedron(vec3f(2.0, -3.0, 2.0))),
        );
    // Central differences amplify f32 rounding by about 1 / step.
    return approx_eq_abs_vec3f(norms, vec3f(1.0), 0.001);
}

@expects(true)
fn test_tetrahedron_distance_bounds() -> bool {
    let r = tetrahedron_radius;
    let h = (1.0) / sqrt(3.0);
    // Sweep across symmetry planes. The insphere and circumsphere bound
    // the signed distance, and it can change by at most the step length.
    let step = vec3f(0.125, -0.0625, 0.1875);
    var p = vec3f(-2.0, 1.5, -3.0);
    var previous = sdf_tetrahedron(p, r);
    for(var i = 0; i < 32; i++) {
        p += step;
        let d = sdf_tetrahedron(p, r);
        if !(length(p) - r - tolerance <= d && d <= length(p) - h + tolerance
                && abs(d - previous) <= length(step) + 2.0 * tolerance) {
            return false;
        }
        previous = d;
    }
    return true;
}

fn gradient_icosahedron(p: vec3f) -> vec3f {
    var g = vec3f(0.0);
    for(var k = 0u; k < 3u; k++) {
        var e = vec3f(0.0);
        e[k] = 0.001;
        g[k] = sdf_icosahedron(p + e, icosahedron_radius)
            - sdf_icosahedron(p + -e, icosahedron_radius);
    }
    return g / (2.0 * 0.001);
}

@expects(vec4<bool>(true))
fn test_icosahedron_face() -> vec4<bool> {
    // Average the three vertices of the face facing (-1, 1, -1).
    let r = icosahedron_radius;
    let centre = vec3f(-1.0, 1.0, -1.0) * ((1.0 + phi_test) / 3.0);
    let h = length(centre);
    let actual = vec4f(
            sdf_icosahedron(vec3f(0.0), r),
            sdf_icosahedron(centre * 0.5, r),
            sdf_icosahedron(centre, r),
            sdf_icosahedron(centre * 2.0, r),
        );
    return approx_eq_each_vec4f(actual, vec4f(-h, -0.5 * h, 0.0, h), tolerance, 0.0);
}

@expects(vec4<bool>(true))
fn test_icosahedron_zero_and_scale() -> vec4<bool> {
    let r = icosahedron_radius;
    let actual = vec4f(
            sdf_icosahedron(vec3f(0.0), 0.0),
            sdf_icosahedron(vec3f(-3.0, 4.0, 0.0), 0.0),
            sdf_icosahedron(vec3f(0.0), 0.5 * r),
            sdf_icosahedron(vec3f(0.0), 2.0 * r),
        );
    let h = (1.0 + phi_test) / sqrt(3.0);
    return approx_eq_each_vec4f(actual, vec4f(0.0, 5.0, -0.5 * h, -2.0 * h), tolerance, 0.0);
}

@expects(true)
fn test_icosahedron_unit_gradients() -> bool {
    // Inside near a face, then outside nearest an edge and a vertex.
    let norms = vec3f(
            length(gradient_icosahedron(vec3f(0.15))),
            length(gradient_icosahedron(vec3f(0.0, 0.0, -3.0))),
            length(gradient_icosahedron(vec3f(-2.0, -3.0, 0.0))),
        );
    // Central differences amplify f32 rounding by about 1 / step.
    return approx_eq_abs_vec3f(norms, vec3f(1.0), 0.001);
}

@expects(true)
fn test_icosahedron_distance_bounds() -> bool {
    let r = icosahedron_radius;
    let h = (1.0 + phi_test) / sqrt(3.0);
    // Sweep across symmetry planes. The insphere and circumsphere bound
    // the signed distance, and it can change by at most the step length.
    let step = vec3f(0.125, -0.0625, 0.1875);
    var p = vec3f(-2.0, 1.5, -3.0);
    var previous = sdf_icosahedron(p, r);
    for(var i = 0; i < 32; i++) {
        p += step;
        let d = sdf_icosahedron(p, r);
        if !(length(p) - r - tolerance <= d && d <= length(p) - h + tolerance
                && abs(d - previous) <= length(step) + 2.0 * tolerance) {
            return false;
        }
        previous = d;
    }
    return true;
}

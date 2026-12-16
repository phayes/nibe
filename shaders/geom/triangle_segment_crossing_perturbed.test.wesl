// Generated from src/shaders/geom/triangle_segment_crossing_perturbed.test.wesl.j2. Do not edit.
import nibe_gpu::geom::triangle::triangle_segment_crossing_perturbed_grid;

// Check every corner order and both segment directions against the same
// independently chosen answer.
fn all_orders(a: vec3i, b: vec3i, c: vec3i, p: vec3i, q: vec3i, expected: bool) -> bool {
    let corners = array(a, b, c);
    let ends = array(p, q);
    for(var i = 0u; i < 12u; i++) {
        let j = i % 3u;
        let k = select(1u, 2u, i % 6u >= 3u);
        let s = i / 6u;
        let hit = triangle_segment_crossing_perturbed_grid(
                corners[j],
                corners[(j + k) % 3u],
                corners[(j + 3u - k) % 3u],
                ends[s],
                ends[1u - s],
            );
        if hit != expected {
            return false;
        }
    }
    return true;
}

const east = vec3i(4i, 0i, 0i);
const north = vec3i(0i, 4i, 0i);
const up = vec3i(0i, 0i, 4i);

// The diamond has four faces starting in the positive quadrant. The shift
// enters that quadrant from the centre, the east spoke or the north spoke.
// From the west spoke it enters the second quadrant.
@expects(true)
fn test_shared_vertex_and_spokes() -> bool {
    let ring = array(east, north, -east, -north);
    let offsets = array(vec3i(0i), vec3i(2i, 0i, 0i), vec3i(0i, 2i, 0i), vec3i(-2i, 0i, 0i));
    let owners = array(0u, 0u, 0u, 1u);
    for(var t = 0u; t < 2u; t++) {
        let o = select(vec3i(0i), vec3i(-2147483644i, 2147483643i, -17i), t == 1u);
        for(var j = 0u; j < 4u; j++) {
            let h = o + offsets[j];
            for(var i = 0u; i < 4u; i++) {
                if !all_orders(
                        o,
                        o + ring[i],
                        o + ring[(i + 1u) % 4u],
                        h - up,
                        h + up,
                        i == owners[j],
                    ) {
                    return false;
                }
            }
        }
    }
    return true;
}

// Both triangulations of a square spanning 2^31 - 1 on every input axis.
// At z = 0 the segment hits (1073741823, 1073741824), just above y = x
// and exactly on x + y = n. The shift adds (e + e³, e² - e³), keeping
// y > x and making x + y > n.
@expects(true)
fn test_oblique_full_span_alternative_diagonals() -> bool {
    let n = 2147483647i;
    let a = vec3i(0i);
    let b = vec3i(n, 0i, 0i);
    let c = vec3i(n, n, 0i);
    let d = vec3i(0i, n, 0i);
    let p = vec3i(n, 0i, -1073741824i);
    let q = vec3i(0i, n, 1073741823i);
    return all_orders(a, b, c, p, q, false) && all_orders(a, c, d, p, q, true)
        && all_orders(b, c, d, p, q, true) && all_orders(b, d, a, p, q, false);
}

// Looking along x, the edge parallel to y needs the third coefficient.
// Folding both faces toward +z gives two hits and toward -z gives none.
@expects(true)
fn test_transverse_and_tangent_folds() -> bool {
    let a = -north;
    let b = north;
    return all_orders(a, b, east + up, -east, east, true)
        && all_orders(a, b, -east - up, -east, east, false)
        && all_orders(a, b, -east + up, -east, east, true)
        && all_orders(a, b, east - up, -east, east, false);
}

// The endpoint moves into positive z, so only the lower half crosses.
// At the outside corner the shift also takes the hit out of the triangle.
@expects(true)
fn test_endpoints_and_open_boundary() -> bool {
    let o = vec3i(0i);
    let h = vec3i(1i, 1i, 0i);
    return all_orders(o, east, north, h - up, h, true)
        && all_orders(o, east, north, h, h + up, false)
        && all_orders(o, east, north, o - up, o, true)
        && all_orders(o, east, north, east - up, east, false)
        && all_orders(o, east, north, h - up, h + up, true)
        && all_orders(o, east, north, h + up, h + up + up, false);
}

@expects(true)
fn test_coplanar_and_degenerate() -> bool {
    let o = vec3i(0i);
    return all_orders(o, east, north, east, north, false) && all_orders(o, east, north, o, o, false)
        && all_orders(o, east, north, -east, east + north, false)
        && all_orders(o, east, -east, -up, up, false) && all_orders(o, o, north, -up, up, false);
}

// The projected determinant against the long edge is exactly one.
// A finite shift of one grid step in x would reach the corner.
@expects(true)
fn test_one_unit_determinant() -> bool {
    let n = 2147483647i;
    let h = vec3i(n - 1i, 1i, 0i);
    return all_orders(vec3i(0i), vec3i(n, 1i, 0i), vec3i(0i, n, 0i), h - up, h + up, true);
}

// Split the east-west diagonal at the hit. The positive y shift selects
// the northern face, then the positive x shift selects its eastern child.
@expects(true)
fn test_shared_edge_subdivision() -> bool {
    let o = vec3i(0i);
    return all_orders(-east, east, north, -up, up, true)
        && all_orders(-east, east, -north, -up, up, false)
        && all_orders(o, east, north, -up, up, true) && all_orders(o, north, -east, -up, up, false)
        && all_orders(o, -east, -north, -up, up, false)
        && all_orders(o, -north, east, -up, up, false);
}

// Project along d onto x = 0 using (y - 2x, z - x). Raising two opposite
// corners along d preserves the diamond in projection. The shifted line
// projects to (e² - 2e, e³ - e), inside the third quadrant alone.
@expects(true)
fn test_oblique_nonplanar_vertex_fan() -> bool {
    let d = vec3i(1i, 2i, 1i);
    let ring = array(north + d, up, -north + d, -up);
    for(var i = 0u; i < 4u; i++) {
        if !all_orders(vec3i(0i), ring[i], ring[(i + 1u) % 4u], -d, d, i == 2u) {
            return false;
        }
    }
    return true;
}

// Interior endpoints shift toward positive x and positive y respectively.
// In each plane only the segment approaching from the negative side crosses.
@expects(true)
fn test_x_and_y_normal_endpoints() -> bool {
    let o = vec3i(0i);
    let x_face = vec3i(0i, 1i, 1i);
    let y_face = vec3i(1i, 0i, 1i);
    return all_orders(o, north, up, x_face - east, x_face, true)
        && all_orders(o, north, up, x_face, x_face + east, false)
        && all_orders(o, up, east, y_face - north, y_face, true)
        && all_orders(o, up, east, y_face, y_face + north, false);
}

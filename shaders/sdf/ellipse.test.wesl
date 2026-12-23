// Generated from src/shaders/sdf/ellipse.test.wesl.j2. Do not edit.
// Check `sdf_ellipse` and `sdf_spheroid` against distances computed with
// 80 decimal digits by `misc/tools/references/sdf/ellipse.py`, which prints the
// table below.
import nibe_gpu::bits::float::ordered::encode_ordered_f32;
import nibe_gpu::math::float::comparison::approx_eq_each_vec4f;
import nibe_gpu::sdf::primitives::{sdf_ellipse, sdf_spheroid};

// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}
// Returns whether `value` is within `tolerance` of `expected`, inclusive,
// compared as order-preserving integer keys so that a NaN never matches.
fn near(value: f32, expected: f32, tolerance: f32) -> bool {
    return within(value, expected - tolerance, expected + tolerance);
}

// The documented error, relative to the largest length: 2^-21.
const relative_tolerance = 0.000000476837158203125;

// Rows of x, y, x radius, y radius and distance.

const inputs_nearly_circular = array<vec4f, 6>(
        vec4f(0.6, 0.7, 1.0, 1.0000001),
        vec4f(0.0, 0.0, 1.0000001, 1.0),
        vec4f(3.0, -4.0, 1.0, 1.0001),
        vec4f(0.00001, 0.00002, 1.0001, 1.0),
        vec4f(-0.3, 0.8, 1.03, 1.0),
        vec4f(0.05, 0.001, 1.03, 1.0),
    );
const distances_nearly_circular = array<f32, 6>(
        -0.078045617,
        -1.0,
        3.999936,
        -0.9999798,
        -0.149125716,
        -0.97869563,
    );

// Each row is measured as written, with x and y swapped, and with
// both signs flipped. Bit `i` of a component marks row `i` as wrong. The last
// component counts the rows, which shows that the test ran to the end.
@expects(vec4u(0u, 0u, 0u, 6u))
fn test_ellipse_nearly_circular() -> vec4u {
    var wrong = vec3u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_nearly_circular[i];
        let expected = distances_nearly_circular[i];
        let largest = max(max(abs(c.x), abs(c.y)), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec3(
                near(sdf_ellipse(c.xy, c.zw), expected, tolerance),
                near(sdf_ellipse(c.yx, c.wz), expected, tolerance),
                near(sdf_ellipse(-c.xy, c.zw), expected, tolerance),
            );
        wrong |= select(vec3u(1u << i), vec3u(0u), right);
        rows++;
    }
    return vec4u(wrong, rows);
}

// The same rows on a spheroid. The offset from the y axis is spread over x and z
// as a 3-4-5 triangle in the first component, and lies along z in the second.
// The third counts the rows.
@expects(vec3u(0u, 0u, 6u))
fn test_spheroid_nearly_circular() -> vec3u {
    var wrong = vec2u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_nearly_circular[i];
        let expected = distances_nearly_circular[i];
        let largest = max(length(c.xy), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec2(
                near(
                    sdf_spheroid(vec3f(0.6 * c.x, c.y, -0.8 * c.x), c.z, c.w),
                    expected,
                    tolerance,
                ),
                near(sdf_spheroid(vec3f(0.0, c.y, c.x), c.z, c.w), expected, tolerance),
            );
        wrong |= select(vec2u(1u << i), vec2u(0u), right);
        rows++;
    }
    return vec3u(wrong, rows);
}

const inputs_moderate = array<vec4f, 6>(
        vec4f(1.0, 1.0, 2.0, 1.0),
        vec4f(-0.5, 0.25, 2.0, 1.0),
        vec4f(3.0, -2.0, 2.0, 1.0),
        vec4f(1.9, 0.1, 2.0, 1.0),
        vec4f(1.0, 0.5, 3.0, 4.0),
        vec4f(-5.0, 6.0, 3.0, 4.0),
    );
const distances_moderate = array<f32, 6>(
        0.12894268,
        -0.7109089,
        1.9640493,
        -0.08785159,
        -1.9624499,
        4.2479469,
    );

// Each row is measured as written, with x and y swapped, and with
// both signs flipped. Bit `i` of a component marks row `i` as wrong. The last
// component counts the rows, which shows that the test ran to the end.
@expects(vec4u(0u, 0u, 0u, 6u))
fn test_ellipse_moderate() -> vec4u {
    var wrong = vec3u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_moderate[i];
        let expected = distances_moderate[i];
        let largest = max(max(abs(c.x), abs(c.y)), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec3(
                near(sdf_ellipse(c.xy, c.zw), expected, tolerance),
                near(sdf_ellipse(c.yx, c.wz), expected, tolerance),
                near(sdf_ellipse(-c.xy, c.zw), expected, tolerance),
            );
        wrong |= select(vec3u(1u << i), vec3u(0u), right);
        rows++;
    }
    return vec4u(wrong, rows);
}

// The same rows on a spheroid. The offset from the y axis is spread over x and z
// as a 3-4-5 triangle in the first component, and lies along z in the second.
// The third counts the rows.
@expects(vec3u(0u, 0u, 6u))
fn test_spheroid_moderate() -> vec3u {
    var wrong = vec2u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_moderate[i];
        let expected = distances_moderate[i];
        let largest = max(length(c.xy), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec2(
                near(
                    sdf_spheroid(vec3f(0.6 * c.x, c.y, -0.8 * c.x), c.z, c.w),
                    expected,
                    tolerance,
                ),
                near(sdf_spheroid(vec3f(0.0, c.y, c.x), c.z, c.w), expected, tolerance),
            );
        wrong |= select(vec2u(1u << i), vec2u(0u), right);
        rows++;
    }
    return vec3u(wrong, rows);
}

const inputs_flat = array<vec4f, 6>(
        vec4f(0.5, 0.02, 1.0, 0.01),
        vec4f(1.001, 0.0005, 1.0, 0.01),
        vec4f(0.9999, 0.00001, 1.0, 0.0001),
        vec4f(0.3, -0.00005, 1.0, 0.0001),
        vec4f(0.000001, 0.7, 0.000001, 1.0),
        vec4f(1.2, 0.3, 1.0, 0.000000001),
    );
const distances_flat = array<f32, 6>(
        0.0113395568,
        0.00110791337,
        0.00000858549,
        -0.000045393919,
        0.00000028585714,
        0.36055516,
    );

// Each row is measured as written, with x and y swapped, and with
// both signs flipped. Bit `i` of a component marks row `i` as wrong. The last
// component counts the rows, which shows that the test ran to the end.
@expects(vec4u(0u, 0u, 0u, 6u))
fn test_ellipse_flat() -> vec4u {
    var wrong = vec3u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_flat[i];
        let expected = distances_flat[i];
        let largest = max(max(abs(c.x), abs(c.y)), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec3(
                near(sdf_ellipse(c.xy, c.zw), expected, tolerance),
                near(sdf_ellipse(c.yx, c.wz), expected, tolerance),
                near(sdf_ellipse(-c.xy, c.zw), expected, tolerance),
            );
        wrong |= select(vec3u(1u << i), vec3u(0u), right);
        rows++;
    }
    return vec4u(wrong, rows);
}

// The same rows on a spheroid. The offset from the y axis is spread over x and z
// as a 3-4-5 triangle in the first component, and lies along z in the second.
// The third counts the rows.
@expects(vec3u(0u, 0u, 6u))
fn test_spheroid_flat() -> vec3u {
    var wrong = vec2u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_flat[i];
        let expected = distances_flat[i];
        let largest = max(length(c.xy), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec2(
                near(
                    sdf_spheroid(vec3f(0.6 * c.x, c.y, -0.8 * c.x), c.z, c.w),
                    expected,
                    tolerance,
                ),
                near(sdf_spheroid(vec3f(0.0, c.y, c.x), c.z, c.w), expected, tolerance),
            );
        wrong |= select(vec2u(1u << i), vec2u(0u), right);
        rows++;
    }
    return vec3u(wrong, rows);
}

const inputs_axes = array<vec4f, 6>(
        vec4f(0.0, 0.0, 2.0, 1.0),
        vec4f(1.0, 0.0, 2.0, 1.0),
        vec4f(1.8, 0.0, 2.0, 1.0),
        vec4f(5.0, 0.0, 2.0, 1.0),
        vec4f(0.0, 0.5, 2.0, 1.0),
        vec4f(0.0, -3.0, 2.0, 1.0),
    );
const distances_axes = array<f32, 6>(-1.0, -0.8164966, -0.20000005, 3.0, -0.5, 2.0);

// Each row is measured as written, with x and y swapped, and with
// both signs flipped. Bit `i` of a component marks row `i` as wrong. The last
// component counts the rows, which shows that the test ran to the end.
@expects(vec4u(0u, 0u, 0u, 6u))
fn test_ellipse_axes() -> vec4u {
    var wrong = vec3u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_axes[i];
        let expected = distances_axes[i];
        let largest = max(max(abs(c.x), abs(c.y)), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec3(
                near(sdf_ellipse(c.xy, c.zw), expected, tolerance),
                near(sdf_ellipse(c.yx, c.wz), expected, tolerance),
                near(sdf_ellipse(-c.xy, c.zw), expected, tolerance),
            );
        wrong |= select(vec3u(1u << i), vec3u(0u), right);
        rows++;
    }
    return vec4u(wrong, rows);
}

// The same rows on a spheroid. The offset from the y axis is spread over x and z
// as a 3-4-5 triangle in the first component, and lies along z in the second.
// The third counts the rows.
@expects(vec3u(0u, 0u, 6u))
fn test_spheroid_axes() -> vec3u {
    var wrong = vec2u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_axes[i];
        let expected = distances_axes[i];
        let largest = max(length(c.xy), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec2(
                near(
                    sdf_spheroid(vec3f(0.6 * c.x, c.y, -0.8 * c.x), c.z, c.w),
                    expected,
                    tolerance,
                ),
                near(sdf_spheroid(vec3f(0.0, c.y, c.x), c.z, c.w), expected, tolerance),
            );
        wrong |= select(vec2u(1u << i), vec2u(0u), right);
        rows++;
    }
    return vec3u(wrong, rows);
}

const inputs_evolute = array<vec4f, 7>(
        vec4f(1.5, 0.0, 2.0, 1.0),
        vec4f(1.5, 0.000001, 2.0, 1.0),
        vec4f(1.4999999, 0.000000001, 2.0, 1.0),
        vec4f(1.5000001, 0.000000001, 2.0, 1.0),
        vec4f(0.324, 1.536, 2.0, 1.0),
        vec4f(0.0, 3.0, 2.0, 1.0),
        vec4f(0.99, 0.00000000001, 1.0, 0.1),
    );
const distances_evolute = array<f32, 7>(
        -0.5,
        -0.5,
        -0.5000001,
        -0.49999988,
        0.5475957,
        2.0,
        -0.00999999,
    );

// Each row is measured as written, with x and y swapped, and with
// both signs flipped. Bit `i` of a component marks row `i` as wrong. The last
// component counts the rows, which shows that the test ran to the end.
@expects(vec4u(0u, 0u, 0u, 7u))
fn test_ellipse_evolute() -> vec4u {
    var wrong = vec3u(0u);
    var rows = 0u;
    for(var i = 0u; i < 7u; i++) {
        let c = inputs_evolute[i];
        let expected = distances_evolute[i];
        let largest = max(max(abs(c.x), abs(c.y)), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec3(
                near(sdf_ellipse(c.xy, c.zw), expected, tolerance),
                near(sdf_ellipse(c.yx, c.wz), expected, tolerance),
                near(sdf_ellipse(-c.xy, c.zw), expected, tolerance),
            );
        wrong |= select(vec3u(1u << i), vec3u(0u), right);
        rows++;
    }
    return vec4u(wrong, rows);
}

// The same rows on a spheroid. The offset from the y axis is spread over x and z
// as a 3-4-5 triangle in the first component, and lies along z in the second.
// The third counts the rows.
@expects(vec3u(0u, 0u, 7u))
fn test_spheroid_evolute() -> vec3u {
    var wrong = vec2u(0u);
    var rows = 0u;
    for(var i = 0u; i < 7u; i++) {
        let c = inputs_evolute[i];
        let expected = distances_evolute[i];
        let largest = max(length(c.xy), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec2(
                near(
                    sdf_spheroid(vec3f(0.6 * c.x, c.y, -0.8 * c.x), c.z, c.w),
                    expected,
                    tolerance,
                ),
                near(sdf_spheroid(vec3f(0.0, c.y, c.x), c.z, c.w), expected, tolerance),
            );
        wrong |= select(vec2u(1u << i), vec2u(0u), right);
        rows++;
    }
    return vec3u(wrong, rows);
}

const inputs_near_outline = array<vec4f, 6>(
        vec4f(1.2000004, 0.80000097, 2.0, 1.0),
        vec4f(1.1999997, 0.79999906, 2.0, 1.0),
        vec4f(1.6, 0.6, 2.0, 1.0),
        vec4f(0.9600007, 0.0056099766, 1.0, 0.02),
        vec4f(0.9599993, 0.0055900235, 1.0, 0.02),
        vec4f(2.0, 0.0, 2.0, 1.0),
    );
const distances_near_outline = array<f32, 6>(
        0.0000010464294,
        -0.0000009906198,
        0.000000033062708,
        0.000010000809,
        -0.000009999351,
        0.0,
    );

// Each row is measured as written, with x and y swapped, and with
// both signs flipped. Bit `i` of a component marks row `i` as wrong. The last
// component counts the rows, which shows that the test ran to the end.
@expects(vec4u(0u, 0u, 0u, 6u))
fn test_ellipse_near_outline() -> vec4u {
    var wrong = vec3u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_near_outline[i];
        let expected = distances_near_outline[i];
        let largest = max(max(abs(c.x), abs(c.y)), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec3(
                near(sdf_ellipse(c.xy, c.zw), expected, tolerance),
                near(sdf_ellipse(c.yx, c.wz), expected, tolerance),
                near(sdf_ellipse(-c.xy, c.zw), expected, tolerance),
            );
        wrong |= select(vec3u(1u << i), vec3u(0u), right);
        rows++;
    }
    return vec4u(wrong, rows);
}

// The same rows on a spheroid. The offset from the y axis is spread over x and z
// as a 3-4-5 triangle in the first component, and lies along z in the second.
// The third counts the rows.
@expects(vec3u(0u, 0u, 6u))
fn test_spheroid_near_outline() -> vec3u {
    var wrong = vec2u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_near_outline[i];
        let expected = distances_near_outline[i];
        let largest = max(length(c.xy), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec2(
                near(
                    sdf_spheroid(vec3f(0.6 * c.x, c.y, -0.8 * c.x), c.z, c.w),
                    expected,
                    tolerance,
                ),
                near(sdf_spheroid(vec3f(0.0, c.y, c.x), c.z, c.w), expected, tolerance),
            );
        wrong |= select(vec2u(1u << i), vec2u(0u), right);
        rows++;
    }
    return vec3u(wrong, rows);
}

const inputs_scales = array<vec4f, 6>(
        vec4f(3000000.0, 4000000.0, 2.0, 1.0),
        vec4f(
            1152921500000000000.0,
            576460750000000000.0,
            0.00000000000000000086736174,
            0.0000000000000000017347235,
        ),
        vec4f(1152921500000000000.0, 0.0, 2.0, 1.0),
        vec4f(
            0.00000000000000000086736174,
            0.00000000000000000086736174,
            0.0000000000000000017347235,
            0.00000000000000000086736174,
        ),
        vec4f(
            576460750000000000.0,
            288230380000000000.0,
            1152921500000000000.0,
            576460750000000000.0,
        ),
        vec4f(0.00000000000000000086736174, 0.0, 2.0, 1.0),
    );
const distances_scales = array<f32, 6>(
        4999998.6,
        1289005400000000000.0,
        1152921500000000000.0,
        0.00000000000000000011183995,
        -201533962000000000.0,
        -1.0,
    );

// Each row is measured as written, with x and y swapped, and with
// both signs flipped. Bit `i` of a component marks row `i` as wrong. The last
// component counts the rows, which shows that the test ran to the end.
@expects(vec4u(0u, 0u, 0u, 6u))
fn test_ellipse_scales() -> vec4u {
    var wrong = vec3u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_scales[i];
        let expected = distances_scales[i];
        let largest = max(max(abs(c.x), abs(c.y)), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec3(
                near(sdf_ellipse(c.xy, c.zw), expected, tolerance),
                near(sdf_ellipse(c.yx, c.wz), expected, tolerance),
                near(sdf_ellipse(-c.xy, c.zw), expected, tolerance),
            );
        wrong |= select(vec3u(1u << i), vec3u(0u), right);
        rows++;
    }
    return vec4u(wrong, rows);
}

// The same rows on a spheroid. The offset from the y axis is spread over x and z
// as a 3-4-5 triangle in the first component, and lies along z in the second.
// The third counts the rows.
@expects(vec3u(0u, 0u, 6u))
fn test_spheroid_scales() -> vec3u {
    var wrong = vec2u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_scales[i];
        let expected = distances_scales[i];
        let largest = max(length(c.xy), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec2(
                near(
                    sdf_spheroid(vec3f(0.6 * c.x, c.y, -0.8 * c.x), c.z, c.w),
                    expected,
                    tolerance,
                ),
                near(sdf_spheroid(vec3f(0.0, c.y, c.x), c.z, c.w), expected, tolerance),
            );
        wrong |= select(vec2u(1u << i), vec2u(0u), right);
        rows++;
    }
    return vec3u(wrong, rows);
}

const inputs_segment = array<vec4f, 6>(
        vec4f(1.0, 0.75, 2.0, 0.0),
        vec4f(5.0, 4.0, 2.0, 0.0),
        vec4f(3.0, 0.0, 2.0, 0.0),
        vec4f(6.0, 0.0, 1.0, 0.0),
        vec4f(1.0, 0.0, 2.0, 0.0),
        vec4f(0.0, -3.0, 0.0, 1.0),
    );
const distances_segment = array<f32, 6>(0.75, 5.0, 1.0, 5.0, 0.0, 2.0);

// Each row is measured as written, with x and y swapped, and with
// both signs flipped. Bit `i` of a component marks row `i` as wrong. The last
// component counts the rows, which shows that the test ran to the end.
@expects(vec4u(0u, 0u, 0u, 6u))
fn test_ellipse_segment() -> vec4u {
    var wrong = vec3u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_segment[i];
        let expected = distances_segment[i];
        let largest = max(max(abs(c.x), abs(c.y)), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec3(
                near(sdf_ellipse(c.xy, c.zw), expected, tolerance),
                near(sdf_ellipse(c.yx, c.wz), expected, tolerance),
                near(sdf_ellipse(-c.xy, c.zw), expected, tolerance),
            );
        wrong |= select(vec3u(1u << i), vec3u(0u), right);
        rows++;
    }
    return vec4u(wrong, rows);
}

// The same rows on a spheroid. The offset from the y axis is spread over x and z
// as a 3-4-5 triangle in the first component, and lies along z in the second.
// The third counts the rows.
@expects(vec3u(0u, 0u, 6u))
fn test_spheroid_segment() -> vec3u {
    var wrong = vec2u(0u);
    var rows = 0u;
    for(var i = 0u; i < 6u; i++) {
        let c = inputs_segment[i];
        let expected = distances_segment[i];
        let largest = max(length(c.xy), max(c.z, c.w));
        let tolerance = largest * relative_tolerance;
        let right = vec2(
                near(
                    sdf_spheroid(vec3f(0.6 * c.x, c.y, -0.8 * c.x), c.z, c.w),
                    expected,
                    tolerance,
                ),
                near(sdf_spheroid(vec3f(0.0, c.y, c.x), c.z, c.w), expected, tolerance),
            );
        wrong |= select(vec2u(1u << i), vec2u(0u), right);
        rows++;
    }
    return vec3u(wrong, rows);
}

// On the long axis between the centres of curvature of the two ends, the nearest
// points are a mirrored pair above and below the axis. With radii a > b, that is
// where |x| < (a² - b²) / a, and the distance is -b sqrt(1 - x² / (a² - b²)).
// Counts the points where the result differs, with the long axis along x and
// then along y, and then all the points.
@expects(vec3u(0u, 0u, 400u))
fn test_ellipse_long_axis() -> vec3u {
    let radii = array<vec2f, 4>(
            vec2f(2.0, 1.0),
            vec2f(1.0, 0.1),
            vec2f(1.03, 1.0),
            vec2f(4.0, 3.0),
        );
    var wrong = vec2u(0u);
    var points = 0u;
    for(var j = 0u; j < 4u; j++) {
        let r = radii[j];
        let spread = r.x * r.x - r.y * r.y;
        for(var k = 0u; k < 100u; k++) {
            // Step from one centre of curvature towards the other, inside both.
            let x = (f32(k) - 49.5) / 50.0 * spread / r.x;
            let expected = -r.y * sqrt(1.0 - x * x / spread);
            let tolerance = r.x * relative_tolerance;
            let right = vec2(
                    near(sdf_ellipse(vec2f(x, 0.0), r), expected, tolerance),
                    near(sdf_ellipse(vec2f(0.0, x), r.yx), expected, tolerance),
                );
            wrong += select(vec2u(1u), vec2u(0u), right);
            points++;
        }
    }
    return vec3u(wrong, points);
}

// The axis of symmetry is y. A spheroid of radius 3 and half height 1 reaches
// 3 along x and z but 1 along y, so these points are 2, 2 and 4 outside. The
// centre is 1 deep.
@expects(vec4<bool>(true))
fn test_spheroid_axis() -> vec4<bool> {
    let result = vec4f(
            sdf_spheroid(vec3f(5.0, 0.0, 0.0), 3.0, 1.0),
            sdf_spheroid(vec3f(0.0, 0.0, -5.0), 3.0, 1.0),
            sdf_spheroid(vec3f(0.0, 5.0, 0.0), 3.0, 1.0),
            sdf_spheroid(vec3f(0.0), 3.0, 1.0),
        );
    return approx_eq_each_vec4f(result, vec4f(2.0, 2.0, 4.0, -1.0), 0.000003, 0.0);
}

// Move from points on the outline along its normal, which is parallel to
// `s / radii²`. The distance is the length moved, as long as an inward move
// stops before the centre of curvature. For radii 2 and 1, the point (1.2, 0.8)
// has its centre of curvature about 2.4 inside.
@expects(vec4<bool>(true))
fn test_ellipse_along_normal() -> vec4<bool> {
    let radii = vec2f(2.0, 1.0);
    let s = vec2f(1.2, 0.8);
    let n = normalize(vec2f(0.3, 0.8));
    let result = vec4f(
            sdf_ellipse(s + 0.25 * n, radii),
            sdf_ellipse(s + 100.0 * n, radii),
            sdf_ellipse(s - 0.25 * n, radii),
            sdf_ellipse(s - 0.75 * n, radii),
        );
    return approx_eq_each_vec4f(result, vec4f(0.25, 100.0, -0.25, -0.75), 0.000001, 0.0000005);
}

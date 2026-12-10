// Generated from src/shaders/encoding/octahedral.test.wesl.j2. Do not edit.
import nibe_gpu::encoding::octahedral::{
    hemi_octahedral_decode,
    hemi_octahedral_encode,
    octahedral_decode,
    octahedral_encode,
    octahedral_pack,
    octahedral_unpack,
    spherical_cap_decode,
    spherical_cap_encode
};
import nibe_gpu::bits::float::ordered::{
    encode_ordered_f32,
    encode_ordered_vec2f,
    encode_ordered_vec3f
};

// Check points and directions against ranges of `f32` bit patterns that allow
// for WGSL rounding error. The ranges account for correctly rounded addition,
// subtraction and multiplication, division error of up to 2.5 ULP, and the
// accuracy of `normalize` as defined by `x / sqrt(dot(x, x))`. They also allow
// sums in any order. ULP measures error in units of floating-point spacing.
// Components promised to be exactly zero are checked without a tolerance.
//
// Octahedral round-trip and packing coverage includes axes, poles, octant
// boundaries and a grid of 8,320 directions over the sphere. Hemisphere
// coverage includes axes, the pole and a grid of 4,224 directions.

// Returns whether the bits of `value` are between `lowest` and `highest`,
// including both bounds. The bounds must represent values with the same sign.
// Order them by bit pattern.
fn bits_within(value: f32, lowest: u32, highest: u32) -> bool {
    let bits = bitcast<u32>(value);
    return bits >= lowest && bits <= highest;
}
// Returns whether `value` is between `low` and `high`, inclusive. It compares
// order-preserving integer keys from `encode_ordered`, so the comparison itself
// involves no floating-point arithmetic that a compiler could merge with the
// expression under test.
fn within(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return key >= encode_ordered_f32(low) && key <= encode_ordered_f32(high);
}
// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec2f(value: vec2f, low: vec2f, high: vec2f) -> bool {
    let key = encode_ordered_vec2f(value);
    return all(key >= encode_ordered_vec2f(low)) && all(key <= encode_ordered_vec2f(high));
}
// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec3f(value: vec3f, low: vec3f, high: vec3f) -> bool {
    let key = encode_ordered_vec3f(value);
    return all(key >= encode_ordered_vec3f(low)) && all(key <= encode_ordered_vec3f(high));
}

// Checks the documented 2^-20 radian round-trip bound using the distance between unit
// vectors. That distance is `2 * sin(angle / 2)`, slightly smaller than `angle`; at
// this bound the relative difference is about 1e-13. This is a floating-point proxy
// for the angle.
fn within_round_trip_bound(direction: vec3f, decoded: vec3f) -> bool {
    return within(length(normalize(direction) - decoded), 0.0, 9.5367432e-7);
}

// Build a comparison for one component. Use `"zero"` to require exact zero,
// or two bit patterns to allow any result between them, including the endpoints.

// Each encoding case gives the input `direction`, checks for the two output
// components `x` and `y`, and the point expected without rounding error.

// Exact point: (3/7, -4/7).
@expects(vec2<bool>(true))
fn test_octahedral_encode_equator() -> vec2<bool> {
    let point = octahedral_encode(vec3f(3.0, -4.0, 0.0));
    return vec2(
            bits_within(point.x, 0x3edb6db1u, 0x3edb6dbcu),
            bits_within(point.y, 0xbf124921u, 0xbf124928u),
        );
}

// Exact point: (0, 0).
@expects(vec2<bool>(true))
fn test_octahedral_encode_ignores_length() -> vec2<bool> {
    let point = octahedral_encode(vec3f(0.0, 0.0, 1e-18));
    return vec2(point.x == 0.0, point.y == 0.0);
}

// Exact point: (2/3, 2/3).
@expects(vec2<bool>(true))
fn test_octahedral_encode_lower_diagonal() -> vec2<bool> {
    let point = octahedral_encode(vec3f(1.0, 1.0, -1.0));
    return vec2(
            bits_within(point.x, 0x3f2aaaa7u, 0x3f2aaaaeu),
            bits_within(point.y, 0x3f2aaaa7u, 0x3f2aaaaeu),
        );
}

// Exact point: (-2/3, 5/6).
@expects(vec2<bool>(true))
fn test_octahedral_encode_lower_mixed_signs() -> vec2<bool> {
    let point = octahedral_encode(vec3f(-1.0, 2.0, -3.0));
    return vec2(
            bits_within(point.x, 0xbf2aaaa7u, 0xbf2aaaaeu),
            bits_within(point.y, 0x3f555553u, 0x3f555558u),
        );
}

// Exact point: (-1, 0).
@expects(vec2<bool>(true))
fn test_octahedral_encode_negative_x() -> vec2<bool> {
    let point = octahedral_encode(vec3f(-1.0, 0.0, 0.0));
    return vec2(bits_within(point.x, 0xbf7ffffau, 0xbf800000u), point.y == 0.0);
}

// Exact point: (0, -1).
@expects(vec2<bool>(true))
fn test_octahedral_encode_negative_y() -> vec2<bool> {
    let point = octahedral_encode(vec3f(0.0, -1.0, 0.0));
    return vec2(point.x == 0.0, bits_within(point.y, 0xbf7ffffau, 0xbf800000u));
}

// Exact point: (0, 0).
@expects(vec2<bool>(true))
fn test_octahedral_encode_north_pole() -> vec2<bool> {
    let point = octahedral_encode(vec3f(0.0, 0.0, 1.0));
    return vec2(point.x == 0.0, point.y == 0.0);
}

// Exact point: (1, 0).
@expects(vec2<bool>(true))
fn test_octahedral_encode_positive_x() -> vec2<bool> {
    let point = octahedral_encode(vec3f(1.0, 0.0, 0.0));
    return vec2(bits_within(point.x, 0x3f7ffffau, 0x3f800000u), point.y == 0.0);
}

// Exact point: (0, 1).
@expects(vec2<bool>(true))
fn test_octahedral_encode_positive_y() -> vec2<bool> {
    let point = octahedral_encode(vec3f(0.0, 1.0, 0.0));
    return vec2(point.x == 0.0, bits_within(point.y, 0x3f7ffffau, 0x3f800000u));
}

// Exact point: (-2/3, 5/6).
@expects(vec2<bool>(true))
fn test_octahedral_encode_scaled_lower_mixed_signs() -> vec2<bool> {
    let point =
        octahedral_encode(vec3f(-1125899906842624.0, 2251799813685248.0, -3377699720527872.0));
    return vec2(
            bits_within(point.x, 0xbf2aaaa7u, 0xbf2aaaaeu),
            bits_within(point.y, 0x3f555553u, 0x3f555558u),
        );
}

// Exact point: (1, 1).
@expects(vec2<bool>(true))
fn test_octahedral_encode_south_pole() -> vec2<bool> {
    let point = octahedral_encode(vec3f(0.0, 0.0, -1.0));
    return vec2(
            bits_within(point.x, 0x3f800000u, 0x3f800000u),
            bits_within(point.y, 0x3f800000u, 0x3f800000u),
        );
}

// Exact point: (1/3, 1/3).
@expects(vec2<bool>(true))
fn test_octahedral_encode_upper_diagonal() -> vec2<bool> {
    let point = octahedral_encode(vec3f(1.0, 1.0, 1.0));
    return vec2(
            bits_within(point.x, 0x3eaaaaa7u, 0x3eaaaaafu),
            bits_within(point.y, 0x3eaaaaa7u, 0x3eaaaaafu),
        );
}

// Each decoding case gives the input `point`, checks for the three output
// components `x`, `y` and `z`, and a readable approximation of the ideal direction.

// Exact direction: (0, 0, 1).
@expects(vec3<bool>(true))
fn test_octahedral_decode_centre() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(0.0, 0.0));
    return vec3(
            direction.x == 0.0,
            direction.y == 0.0,
            bits_within(direction.z, 0x3f7ffff1u, 0x3f800007u),
        );
}

// Exact direction: (0, 0, -1).
@expects(vec3<bool>(true))
fn test_octahedral_decode_clamps_outside() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(2.0, -3.0));
    return vec3(
            direction.x == 0.0,
            direction.y == 0.0,
            bits_within(direction.z, 0xbf7ffff1u, 0xbf800007u),
        );
}

// Exact direction: (0, 0, -1).
@expects(vec3<bool>(true))
fn test_octahedral_decode_corner_mixed() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(-1.0, 1.0));
    return vec3(
            direction.x == 0.0,
            direction.y == 0.0,
            bits_within(direction.z, 0xbf7ffff1u, 0xbf800007u),
        );
}

// Exact direction: (0, 0, -1).
@expects(vec3<bool>(true))
fn test_octahedral_decode_corner_mixed_other() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(1.0, -1.0));
    return vec3(
            direction.x == 0.0,
            direction.y == 0.0,
            bits_within(direction.z, 0xbf7ffff1u, 0xbf800007u),
        );
}

// Exact direction: (0, 0, -1).
@expects(vec3<bool>(true))
fn test_octahedral_decode_corner_negative() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(-1.0, -1.0));
    return vec3(
            direction.x == 0.0,
            direction.y == 0.0,
            bits_within(direction.z, 0xbf7ffff1u, 0xbf800007u),
        );
}

// Exact direction: (0, 0, -1).
@expects(vec3<bool>(true))
fn test_octahedral_decode_corner_positive() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(1.0, 1.0));
    return vec3(
            direction.x == 0.0,
            direction.y == 0.0,
            bits_within(direction.z, 0xbf7ffff1u, 0xbf800007u),
        );
}

// Exact direction: (0.70710678, 0, -0.70710678).
@expects(vec3<bool>(true))
fn test_octahedral_decode_edge() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(1.0, 0.5));
    return vec3(
            bits_within(direction.x, 0x3f3504e9u, 0x3f3504fdu),
            direction.y == 0.0,
            bits_within(direction.z, 0xbf3504e9u, 0xbf3504fdu),
        );
}

// Exact direction: (0.70710678, 0.70710678, 0).
@expects(vec3<bool>(true))
fn test_octahedral_decode_equator_diagonal() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(0.5, 0.5));
    return vec3(
            bits_within(direction.x, 0x3f3504e9u, 0x3f3504fdu),
            bits_within(direction.y, 0x3f3504e9u, 0x3f3504fdu),
            direction.z == 0.0,
        );
}

// Exact direction: (-0.18257419, 0.36514837, -0.91287093).
@expects(vec3<bool>(true))
fn test_octahedral_decode_lower_mixed_signs() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(-0.75, 0.875));
    return vec3(
            bits_within(direction.x, 0xbe3af4b0u, 0xbe3af4c5u),
            bits_within(direction.y, 0x3ebaf4b0u, 0x3ebaf4c5u),
            bits_within(direction.z, 0xbf69b1dcu, 0xbf69b1f6u),
        );
}

// Exact direction: (0.70710678, 0, -0.70710678).
@expects(vec3<bool>(true))
fn test_octahedral_decode_mirrored_edge() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(1.0, -0.5));
    return vec3(
            bits_within(direction.x, 0x3f3504e9u, 0x3f3504fdu),
            direction.y == 0.0,
            bits_within(direction.z, 0xbf3504e9u, 0xbf3504fdu),
        );
}

// Exact direction: (0, -1, 0).
@expects(vec3<bool>(true))
fn test_octahedral_decode_negative_y() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(0.0, -1.0));
    return vec3(
            direction.x == 0.0,
            bits_within(direction.y, 0xbf7ffff1u, 0xbf800007u),
            direction.z == 0.0,
        );
}

// Exact direction: (1, 0, 0).
@expects(vec3<bool>(true))
fn test_octahedral_decode_positive_x() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(1.0, 0.0));
    return vec3(
            bits_within(direction.x, 0x3f7ffff1u, 0x3f800007u),
            direction.y == 0.0,
            direction.z == 0.0,
        );
}

// Exact direction: (0.40824829, 0.40824829, 0.81649658).
@expects(vec3<bool>(true))
fn test_octahedral_decode_upper_diagonal() -> vec3<bool> {
    let direction = octahedral_decode(vec2f(0.25, 0.25));
    return vec3(
            bits_within(direction.x, 0x3ed105e0u, 0x3ed105f7u),
            bits_within(direction.y, 0x3ed105e0u, 0x3ed105f7u),
            bits_within(direction.z, 0x3f5105e0u, 0x3f5105f7u),
        );
}

// Check round trips at the poles, on the axes, in all eight octants, and along the
// boundaries between them. Lower-half boundary cases include a zero `x` or `y`, where
// folding chooses a sign. Cases near the equator exercise both sides of the fold.

@expects(true)
fn test_octahedral_round_trip_equator_diagonal() -> bool {
    let direction = vec3f(0.6, -0.8, 0.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_just_above_equator() -> bool {
    let direction = vec3f(-0.6, -0.8, 1e-6);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_just_below_equator() -> bool {
    let direction = vec3f(0.6, 0.8, -1e-6);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_lower_seam_negative_x() -> bool {
    let direction = vec3f(-0.6, 0.0, -0.8);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_lower_seam_negative_y() -> bool {
    let direction = vec3f(0.0, -0.6, -0.8);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_lower_seam_negative_zero_x() -> bool {
    let direction = vec3f(-0.0, 0.6, -0.8);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_lower_seam_positive_x() -> bool {
    let direction = vec3f(0.6, 0.0, -0.8);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_lower_seam_positive_y() -> bool {
    let direction = vec3f(0.0, 0.6, -0.8);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_lower_unequal() -> bool {
    let direction = vec3f(0.1, -0.7, -0.2);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_near_north_pole() -> bool {
    let direction = vec3f(-3e-5, 1e-5, 1.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_near_south_pole() -> bool {
    let direction = vec3f(1e-4, -2e-4, -1.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_negative_x() -> bool {
    let direction = vec3f(-1.0, 0.0, 0.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_negative_y() -> bool {
    let direction = vec3f(0.0, -1.0, 0.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_north_pole() -> bool {
    let direction = vec3f(0.0, 0.0, 1.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_octant_nnn() -> bool {
    let direction = vec3f(-3.0, -2.0, -1.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_octant_nnp() -> bool {
    let direction = vec3f(-1.0, -2.0, 3.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_octant_npn() -> bool {
    let direction = vec3f(-3.0, 2.0, -1.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_octant_npp() -> bool {
    let direction = vec3f(-1.0, 2.0, 3.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_octant_pnn() -> bool {
    let direction = vec3f(3.0, -2.0, -1.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_octant_pnp() -> bool {
    let direction = vec3f(1.0, -2.0, 3.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_octant_ppn() -> bool {
    let direction = vec3f(3.0, 2.0, -1.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_octant_ppp() -> bool {
    let direction = vec3f(1.0, 2.0, 3.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_positive_x() -> bool {
    let direction = vec3f(1.0, 0.0, 0.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_positive_y() -> bool {
    let direction = vec3f(0.0, 1.0, 0.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_south_pole() -> bool {
    let direction = vec3f(0.0, 0.0, -1.0);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_upper_seam_x() -> bool {
    let direction = vec3f(0.0, -0.8, 0.6);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

@expects(true)
fn test_octahedral_round_trip_upper_seam_y() -> bool {
    let direction = vec3f(-0.8, 0.0, 0.6);
    return within_round_trip_bound(direction, octahedral_decode(octahedral_encode(direction)));
}

// Returns a direction on a sphere grid. `i` in `0..=64` runs south to north;
// `j` in `0..=127` runs around the axis. Latitude spans -pi/2 to pi/2; the angle
// around the axis spans -pi + pi/128 to pi - pi/128, up to rounding error.
// All `sin` and `cos` inputs stay in [-pi, pi], where WGSL bounds their error.
// Tests normalize the result because its length may differ slightly from one.
fn grid_direction(i: u32, j: u32) -> vec3f {
    let latitude = (f32(i) - 32.0) * (3.14159265 / 64.0);
    let azimuth = (f32(j) - 63.5) * (3.14159265 / 64.0);
    return vec3f(cos(latitude) * cos(azimuth), cos(latitude) * sin(azimuth), sin(latitude));
}

// Sample 65 latitudes from pole to pole and 128 angles around the axis. Count
// round trips exceeding the error bound and encoded points outside [-1, 1]^2.
// Compare recovered directions with the normalized inputs, so the test does not
// depend on exact values from `sin` and `cos`.
@expects(vec2u(0u, 0u))
fn test_octahedral_round_trip_sphere_grid() -> vec2u {
    var too_far = 0u;
    var outside = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let point = octahedral_encode(direction);
            too_far += select(1u, 0u, within_round_trip_bound(direction, octahedral_decode(point)));
            outside += select(0u, 1u, any(abs(point) > vec2f(1.0)));
        }
    }
    return vec2u(too_far, outside);
}

// Each case lists `direction`, `bits`, and the exact expected packed word.
// Check that the first coordinate occupies the lowest bits and that negative
// codes use two's complement without changing the unused upper bits.

@expects(0x00000081u)
fn test_octahedral_pack_negative_x_8_bits_keeps_upper_bits_zero() -> u32 {
    return octahedral_pack(vec3f(-1.0, 0.0, 0.0), 8u);
}

@expects(0x00080400u)
fn test_octahedral_pack_negative_y_10_bits() -> u32 {
    return octahedral_pack(vec3f(0.0, -1.0, 0.0), 10u);
}

@expects(0x00000000u)
fn test_octahedral_pack_north_pole_16_bits() -> u32 {
    return octahedral_pack(vec3f(0.0, 0.0, 1.0), 16u);
}

@expects(0x0000007Fu)
fn test_octahedral_pack_positive_x_8_bits() -> u32 {
    return octahedral_pack(vec3f(1.0, 0.0, 0.0), 8u);
}

@expects(0x00000004u)
fn test_octahedral_pack_positive_y_2_bits() -> u32 {
    return octahedral_pack(vec3f(0.0, 1.0, 0.0), 2u);
}

@expects(0x7FFF7FFFu)
fn test_octahedral_pack_south_pole_16_bits() -> u32 {
    return octahedral_pack(vec3f(0.0, 0.0, -1.0), 16u);
}

@expects(0x00007F7Fu)
fn test_octahedral_pack_south_pole_8_bits() -> u32 {
    return octahedral_pack(vec3f(0.0, 0.0, -1.0), 8u);
}

// Check both module examples with `(0, 0.6, -0.8)`: two stored coordinates and
// one packed word with 16 bits per coordinate. Compare the encoded point, packed
// word and both recovered directions with independent expected values.
// Neither `0.6` nor `-0.8` is exact in `f32`; the ranges allow either neighbouring
// value for each, as WGSL permits. In every case, codes `18724` (`0x4924`) and
// `32767` recover a closer direction than the other candidates, so require them
// exactly.
@expects(vec4<bool>(true))
fn test_octahedral_module_example() -> vec4<bool> {
    let normal = vec3f(0.0, 0.6, -0.8);
    let point = octahedral_encode(normal);
    let decoded = octahedral_decode(point);
    let packed = octahedral_pack(normal, 16u);
    let unpacked = octahedral_unpack(packed, 16u);
    return vec4(
            bits_within(point.x, 0x3f12491fu, 0x3f12492au) && point.y == 1.0,
            decoded.x == 0.0 && bits_within(decoded.y, 0x3f19997du, 0x3f1999b6u)
            && bits_within(decoded.z, 0xbf4ccca8u, 0xbf4cccf1u),
            packed == 0x7FFF4924u,
            unpacked.x == 0.0 && bits_within(unpacked.y, 0x3f199985u, 0x3f1999aeu)
            && bits_within(unpacked.z, 0xbf4cccb2u, 0xbf4ccce8u),
        );
}

// Each unpacking case gives `packed`, `bits`, checks for the output components
// `x`, `y` and `z`, and a readable approximation of the ideal direction. Cases
// check that unused upper bits are ignored and that the most negative code reads
// as `-1.0`, even though `octahedral_pack` never writes it. The ranges also allow
// division error of up to 2.5 ULP in `dequantize_snorm`.

// Exact direction: (-1, 0, 0).
@expects(vec3<bool>(true))
fn test_octahedral_unpack_ignores_upper_bits_8_bits() -> vec3<bool> {
    let direction = octahedral_unpack(0xFFFF0081u, 8u);
    return vec3(
            bits_within(direction.x, 0xbf7ffff1u, 0xbf800007u),
            direction.y == 0.0,
            direction.z == 0.0,
        );
}

// Exact direction: (0.48507125, 0.72760688, 0.48507125).
@expects(vec3<bool>(true))
fn test_octahedral_unpack_interior_4_bits() -> vec3<bool> {
    let direction = octahedral_unpack(0x00000032u, 4u);
    return vec3(
            bits_within(direction.x, 0x3ef85b25u, 0x3ef85b60u),
            bits_within(direction.y, 0x3f3a445cu, 0x3f3a4488u),
            bits_within(direction.z, 0x3ef85b16u, 0x3ef85b6eu),
        );
}

// Exact direction: (0, 0, -1).
@expects(vec3<bool>(true))
fn test_octahedral_unpack_most_negative_codes_16_bits() -> vec3<bool> {
    let direction = octahedral_unpack(0x80008000u, 16u);
    return vec3(
            direction.x == 0.0,
            direction.y == 0.0,
            bits_within(direction.z, 0xbf7ffff1u, 0xbf800007u),
        );
}

// Exact direction: (0, -1, 0).
@expects(vec3<bool>(true))
fn test_octahedral_unpack_negative_y_10_bits() -> vec3<bool> {
    let direction = octahedral_unpack(0x00080400u, 10u);
    return vec3(
            direction.x == 0.0,
            bits_within(direction.y, 0xbf7ffff1u, 0xbf800007u),
            direction.z == 0.0,
        );
}

// Exact direction: (0, 0, 1).
@expects(vec3<bool>(true))
fn test_octahedral_unpack_north_pole_16_bits() -> vec3<bool> {
    let direction = octahedral_unpack(0x00000000u, 16u);
    return vec3(
            direction.x == 0.0,
            direction.y == 0.0,
            bits_within(direction.z, 0x3f7ffff1u, 0x3f800007u),
        );
}

// Exact direction: (1, 0, 0).
@expects(vec3<bool>(true))
fn test_octahedral_unpack_positive_x_8_bits() -> vec3<bool> {
    let direction = octahedral_unpack(0x0000007Fu, 8u);
    return vec3(
            bits_within(direction.x, 0x3f7ffff1u, 0x3f800007u),
            direction.y == 0.0,
            direction.z == 0.0,
        );
}

// Exact direction: (0, 0, -1).
@expects(vec3<bool>(true))
fn test_octahedral_unpack_south_pole_16_bits() -> vec3<bool> {
    let direction = octahedral_unpack(0x7FFF7FFFu, 16u);
    return vec3(
            direction.x == 0.0,
            direction.y == 0.0,
            bits_within(direction.z, 0xbf7ffff1u, 0xbf800007u),
        );
}

// Convert the documented angular bound, `1.5 / (2^(bits - 1) - 1)` radians,
// to the distance between unit vectors: `2 * sin(bound / 2)`, where `bound` is
// that angle. Each entry gives a bit count and its distance limit. Simply rounding
// each coordinate to its nearest code exceeds this limit on the sphere grid below.

// Pack and unpack directions using 2 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_2_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 2u), 2u),
            ) <= 1.3632775,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 2u), 2u),
            ) <= 1.3632775,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 2 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_2_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 2u), 2u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 1.3632775);
        }
    }
    return too_far;
}

// Pack and unpack directions using 3 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_3_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 3u), 3u),
            ) <= 0.49480792,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 3u), 3u),
            ) <= 0.49480792,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 3 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_3_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 3u), 3u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.49480792);
        }
    }
    return too_far;
}

// Pack and unpack directions using 4 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_4_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 4u), 4u),
            ) <= 0.21387596,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 4u), 4u),
            ) <= 0.21387596,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 4 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_4_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 4u), 4u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.21387596);
        }
    }
    return too_far;
}

// Pack and unpack directions using 5 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_5_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 5u), 5u),
            ) <= 0.099958339,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 5u), 5u),
            ) <= 0.099958339,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 5 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_5_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 5u), 5u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.099958339);
        }
    }
    return too_far;
}

// Pack and unpack directions using 6 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_6_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 6u), 6u),
            ) <= 0.048382377,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 6u), 6u),
            ) <= 0.048382377,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 6 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_6_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 6u), 6u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.048382377);
        }
    }
    return too_far;
}

// Pack and unpack directions using 7 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_7_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 7u), 7u),
            ) <= 0.023808961,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 7u), 7u),
            ) <= 0.023808961,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 7 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_7_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 7u), 7u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.023808961);
        }
    }
    return too_far;
}

// Pack and unpack directions using 8 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_8_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 8u), 8u),
            ) <= 0.011810955,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 8u), 8u),
            ) <= 0.011810955,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 8 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_8_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 8u), 8u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.011810955);
        }
    }
    return too_far;
}

// Pack and unpack directions using 9 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_9_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 9u), 9u),
            ) <= 0.0058823445,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 9u), 9u),
            ) <= 0.0058823445,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 9 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_9_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 9u), 9u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.0058823445);
        }
    }
    return too_far;
}

// Pack and unpack directions using 10 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_10_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 10u), 10u),
            ) <= 0.0029354197,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 10u), 10u),
            ) <= 0.0029354197,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 10 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_10_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 10u), 10u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.0029354197);
        }
    }
    return too_far;
}

// Pack and unpack directions using 11 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_11_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 11u), 11u),
            ) <= 0.0014662755,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 11u), 11u),
            ) <= 0.0014662755,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 11 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_11_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 11u), 11u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.0014662755);
        }
    }
    return too_far;
}

// Pack and unpack directions using 12 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_12_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 12u), 12u),
            ) <= 0.00073277966,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 12u), 12u),
            ) <= 0.00073277966,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 12 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_12_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 12u), 12u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.00073277966);
        }
    }
    return too_far;
}

// Pack and unpack directions using 13 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_13_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 13u), 13u),
            ) <= 0.00036630036,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 13u), 13u),
            ) <= 0.00036630036,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 13 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_13_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 13u), 13u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.00036630036);
        }
    }
    return too_far;
}

// Pack and unpack directions using 14 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_14_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 14u), 14u),
            ) <= 0.00018312782,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 14u), 14u),
            ) <= 0.00018312782,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 14 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_14_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 14u), 14u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.00018312782);
        }
    }
    return too_far;
}

// Pack and unpack directions using 15 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_15_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 15u), 15u),
            ) <= 0.000091558323,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 15u), 15u),
            ) <= 0.000091558323,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 15 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_15_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 15u), 15u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.000091558323);
        }
    }
    return too_far;
}

// Pack and unpack directions using 16 bits per coordinate. Check poles,
// axes, all eight sign combinations, and the boundaries between them. Count
// directions whose recovered orientation exceeds the documented error bound.
@expects(0u)
fn test_octahedral_pack_round_trip_16_bits() -> u32 {
    var too_far = 0u;

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, -0.8, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, -0.8, 0.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, -0.8, 1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, -0.8, 1e-6), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.8, -1e-6))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.8, -1e-6), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.6, 0.0, -0.8), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.6, -0.8), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(-0.0, 0.6, -0.8), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.6, 0.0, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.6, 0.0, -0.8), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.6, -0.8))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.6, -0.8), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.1, -0.7, -0.2))
                - octahedral_unpack(octahedral_pack(vec3f(0.1, -0.7, -0.2), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3e-5, 1e-5, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3e-5, 1e-5, 1.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1e-4, -2e-4, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(1e-4, -2e-4, -1.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 0.0, 0.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -1.0, 0.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, 1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, 1.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, -2.0, -1.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, -2.0, 3.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(-3.0, 2.0, -1.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(-1.0, 2.0, 3.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, -2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, -2.0, -1.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, -2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, -2.0, 3.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(3.0, 2.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(3.0, 2.0, -1.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 2.0, 3.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 2.0, 3.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(1.0, 0.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(1.0, 0.0, 0.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 1.0, 0.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 1.0, 0.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, 0.0, -1.0))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, 0.0, -1.0), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(0.0, -0.8, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(0.0, -0.8, 0.6), 16u), 16u),
            ) <= 0.000045777764,
        );

    too_far += select(
            1u,
            0u,
            length(
                normalize(vec3f(-0.8, 0.0, 0.6))
                - octahedral_unpack(octahedral_pack(vec3f(-0.8, 0.0, 0.6), 16u), 16u),
            ) <= 0.000045777764,
        );

    return too_far;
}

// Pack and unpack a grid covering the sphere using 16 bits per coordinate.
// Use the same samples as `test_octahedral_round_trip_sphere_grid` and count
// recovered directions that exceed the documented error bound.
@expects(0u)
fn test_octahedral_pack_sphere_grid_16_bits() -> u32 {
    var too_far = 0u;
    for(var i = 0u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let decoded = octahedral_unpack(octahedral_pack(direction, 16u), 16u);
            too_far += select(1u, 0u, length(normalize(direction) - decoded) <= 0.000045777764);
        }
    }
    return too_far;
}

// Each hemi-octahedral encoding case gives the input `direction`, checks for the
// two output components `x` and `y`, and the point expected without rounding
// error. Ranges allow 6 ULP either side of the exact value, capped at `1.0`
// where the result is clamped. Cases fix where each axis and each sign of the
// diagonals lands, so a mirrored or turned square fails.

// Exact point: (1, 0).
@expects(vec2<bool>(true))
fn test_hemi_octahedral_encode_equator_antidiagonal() -> vec2<bool> {
    let point = hemi_octahedral_encode(vec3f(1.0, -1.0, 0.0));
    return vec2(bits_within(point.x, 0x3f7ffffau, 0x3f800000u), point.y == 0.0);
}

// Exact point: (0, 1).
@expects(vec2<bool>(true))
fn test_hemi_octahedral_encode_equator_diagonal() -> vec2<bool> {
    let point = hemi_octahedral_encode(vec3f(1.0, 1.0, 0.0));
    return vec2(point.x == 0.0, bits_within(point.y, 0x3f7ffffau, 0x3f800000u));
}

// Exact point: (1, -1/7).
@expects(vec2<bool>(true))
fn test_hemi_octahedral_encode_equator_mixed() -> vec2<bool> {
    let point = hemi_octahedral_encode(vec3f(3.0, -4.0, 0.0));
    return vec2(
            bits_within(point.x, 0x3f7ffffau, 0x3f800000u),
            bits_within(point.y, 0xbe12491fu, 0xbe12492bu),
        );
}

// Exact point: (-1/6, 1/2).
@expects(vec2<bool>(true))
fn test_hemi_octahedral_encode_ignores_length() -> vec2<bool> {
    let point = hemi_octahedral_encode(vec3f(1e-18, 2e-18, 3e-18));
    return vec2(
            bits_within(point.x, 0xbe2aaaa5u, 0xbe2aaab1u),
            bits_within(point.y, 0x3efffffau, 0x3f000006u),
        );
}

// Exact point: (-1/6, 1/2).
@expects(vec2<bool>(true))
fn test_hemi_octahedral_encode_interior() -> vec2<bool> {
    let point = hemi_octahedral_encode(vec3f(1.0, 2.0, 3.0));
    return vec2(
            bits_within(point.x, 0xbe2aaaa5u, 0xbe2aaab1u),
            bits_within(point.y, 0x3efffffau, 0x3f000006u),
        );
}

// Exact point: (-1/6, 1/2).
@expects(vec2<bool>(true))
fn test_hemi_octahedral_encode_mirrors_lower_half() -> vec2<bool> {
    let point = hemi_octahedral_encode(vec3f(1.0, 2.0, -3.0));
    return vec2(
            bits_within(point.x, 0xbe2aaaa5u, 0xbe2aaab1u),
            bits_within(point.y, 0x3efffffau, 0x3f000006u),
        );
}

// Exact point: (-1, -1).
@expects(vec2<bool>(true))
fn test_hemi_octahedral_encode_negative_x() -> vec2<bool> {
    let point = hemi_octahedral_encode(vec3f(-1.0, 0.0, 0.0));
    return vec2(
            bits_within(point.x, 0xbf7ffffau, 0xbf800000u),
            bits_within(point.y, 0xbf7ffffau, 0xbf800000u),
        );
}

// Exact point: (1, -1).
@expects(vec2<bool>(true))
fn test_hemi_octahedral_encode_negative_y() -> vec2<bool> {
    let point = hemi_octahedral_encode(vec3f(0.0, -1.0, 0.0));
    return vec2(
            bits_within(point.x, 0x3f7ffffau, 0x3f800000u),
            bits_within(point.y, 0xbf7ffffau, 0xbf800000u),
        );
}

// Exact point: (0, 0).
@expects(vec2<bool>(true))
fn test_hemi_octahedral_encode_north_pole() -> vec2<bool> {
    let point = hemi_octahedral_encode(vec3f(0.0, 0.0, 1.0));
    return vec2(point.x == 0.0, point.y == 0.0);
}

// Exact point: (1, 1).
@expects(vec2<bool>(true))
fn test_hemi_octahedral_encode_positive_x() -> vec2<bool> {
    let point = hemi_octahedral_encode(vec3f(1.0, 0.0, 0.0));
    return vec2(
            bits_within(point.x, 0x3f7ffffau, 0x3f800000u),
            bits_within(point.y, 0x3f7ffffau, 0x3f800000u),
        );
}

// Exact point: (-1, 1).
@expects(vec2<bool>(true))
fn test_hemi_octahedral_encode_positive_y() -> vec2<bool> {
    let point = hemi_octahedral_encode(vec3f(0.0, 1.0, 0.0));
    return vec2(
            bits_within(point.x, 0xbf7ffffau, 0xbf800000u),
            bits_within(point.y, 0x3f7ffffau, 0x3f800000u),
        );
}

// Each hemi-octahedral decoding case gives the input `point`, checks for the
// three output components `x`, `y` and `z`, and the ideal direction. Ranges
// allow 12 ULP either side of the exact value, or use `unit_one` and
// `unit_minus_one` from the octahedral decoding cases.

// Exact direction: (0, 0, 1).
@expects(vec3<bool>(true))
fn test_hemi_octahedral_decode_centre() -> vec3<bool> {
    let direction = hemi_octahedral_decode(vec2f(0.0, 0.0));
    return vec3(
            direction.x == 0.0,
            direction.y == 0.0,
            bits_within(direction.z, 0x3f7ffff1u, 0x3f800007u),
        );
}

// Exact direction: (0, -1, 0).
@expects(vec3<bool>(true))
fn test_hemi_octahedral_decode_clamps_outside() -> vec3<bool> {
    let direction = hemi_octahedral_decode(vec2f(3.0, -2.0));
    return vec3(
            direction.x == 0.0,
            bits_within(direction.y, 0xbf7ffff1u, 0xbf800007u),
            direction.z == 0.0,
        );
}

// Exact direction: (-1, 0, 0).
@expects(vec3<bool>(true))
fn test_hemi_octahedral_decode_corner_negative_x() -> vec3<bool> {
    let direction = hemi_octahedral_decode(vec2f(-1.0, -1.0));
    return vec3(
            bits_within(direction.x, 0xbf7ffff1u, 0xbf800007u),
            direction.y == 0.0,
            direction.z == 0.0,
        );
}

// Exact direction: (0, -1, 0).
@expects(vec3<bool>(true))
fn test_hemi_octahedral_decode_corner_negative_y() -> vec3<bool> {
    let direction = hemi_octahedral_decode(vec2f(1.0, -1.0));
    return vec3(
            direction.x == 0.0,
            bits_within(direction.y, 0xbf7ffff1u, 0xbf800007u),
            direction.z == 0.0,
        );
}

// Exact direction: (1, 0, 0).
@expects(vec3<bool>(true))
fn test_hemi_octahedral_decode_corner_positive_x() -> vec3<bool> {
    let direction = hemi_octahedral_decode(vec2f(1.0, 1.0));
    return vec3(
            bits_within(direction.x, 0x3f7ffff1u, 0x3f800007u),
            direction.y == 0.0,
            direction.z == 0.0,
        );
}

// Exact direction: (0, 1, 0).
@expects(vec3<bool>(true))
fn test_hemi_octahedral_decode_corner_positive_y() -> vec3<bool> {
    let direction = hemi_octahedral_decode(vec2f(-1.0, 1.0));
    return vec3(
            direction.x == 0.0,
            bits_within(direction.y, 0x3f7ffff1u, 0x3f800007u),
            direction.z == 0.0,
        );
}

// Exact direction: (0.70710678, 0, 0.70710678).
@expects(vec3<bool>(true))
fn test_hemi_octahedral_decode_diagonal() -> vec3<bool> {
    let direction = hemi_octahedral_decode(vec2f(0.5, 0.5));
    return vec3(
            bits_within(direction.x, 0x3f3504e7u, 0x3f3504ffu),
            direction.y == 0.0,
            bits_within(direction.z, 0x3f3504e7u, 0x3f3504ffu),
        );
}

// Exact direction: (0.70710678, -0.70710678, 0).
@expects(vec3<bool>(true))
fn test_hemi_octahedral_decode_edge_midpoint() -> vec3<bool> {
    let direction = hemi_octahedral_decode(vec2f(1.0, 0.0));
    return vec3(
            bits_within(direction.x, 0x3f3504e7u, 0x3f3504ffu),
            bits_within(direction.y, 0xbf3504e7u, 0xbf3504ffu),
            direction.z == 0.0,
        );
}

// Exact direction: (0.19611614, 0.58834841, 0.78446454).
@expects(vec3<bool>(true))
fn test_hemi_octahedral_decode_interior() -> vec3<bool> {
    let direction = hemi_octahedral_decode(vec2f(-0.25, 0.5));
    return vec3(
            bits_within(direction.x, 0x3e48d29fu, 0x3e48d2b7u),
            bits_within(direction.y, 0x3f169df4u, 0x3f169e0cu),
            bits_within(direction.z, 0x3f48d29fu, 0x3f48d2b7u),
        );
}

// The remaining tests check floating-point results with `within`, which compares
// order-preserving integer keys against fixed bounds, so a NaN never counts as
// in range.

// Counts `value` as out of range when it is not in [`low`, `high`].

// Round-trip the upper half of the sphere grid, from the equator to the pole,
// through the hemi-octahedral square. Count round trips exceeding the 2^-20
// radian bound and encoded points outside [-1, 1]^2.
@expects(vec2u(0u, 0u))
fn test_hemi_octahedral_round_trip_hemisphere_grid() -> vec2u {
    var too_far = 0u;
    var outside = 0u;
    for(var i = 32u; i <= 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let point = hemi_octahedral_encode(direction);
            let error = length(normalize(direction) - hemi_octahedral_decode(point));
            too_far += select(1u, 0u, within(error, 0.0, 9.5367432e-7));
            outside += select(1u, 0u, within_vec2f(point, vec2f(-1.0), vec2f(1.0)));
        }
    }
    return vec2u(too_far, outside);
}

// Returns a point on a 33 by 33 grid covering [-1, 1]^2, edges included.
fn square_point(i: u32, j: u32) -> vec2f {
    return vec2f(f32(i), f32(j)) / 16.0 - 1.0;
}

// Decode every point of the square grid and encode it again. Count decoded
// directions below the equator or more than 1e-6 from unit length, and points
// that do not come back within 2^-20.
@expects(vec3u(0u, 0u, 0u))
fn test_hemi_octahedral_square_grid() -> vec3u {
    var below = 0u;
    var not_unit = 0u;
    var too_far = 0u;
    for(var i = 0u; i <= 32u; i++) {
        for(var j = 0u; j <= 32u; j++) {
            let point = square_point(i, j);
            let direction = hemi_octahedral_decode(point);
            below += select(1u, 0u, within(direction.z, 0.0, 1.0));
            not_unit += select(1u, 0u, within(length(direction), 0.999999, 1.000001));
            let error = length(hemi_octahedral_encode(direction) - point);
            too_far += select(1u, 0u, within(error, 0.0, 9.5367432e-7));
        }
    }
    return vec3u(below, not_unit, too_far);
}

// Encode neighbouring directions of the upper half of the sphere grid, along
// both grid directions. Count pairs whose points are more than 2.5 times as far
// apart as the directions themselves, which a seam or fold in the square would
// cause. The largest ratio observed is about 1.8.
@expects(0u)
fn test_hemi_octahedral_continuous() -> u32 {
    var jumps = 0u;
    for(var i = 32u; i < 64u; i++) {
        for(var j = 0u; j < 128u; j++) {
            let a = normalize(grid_direction(i, j));
            let b = normalize(grid_direction(i + 1u, j));
            let c = normalize(grid_direction(i, (j + 1u) % 128u));
            let point = hemi_octahedral_encode(a);
            let ratio_b = length(hemi_octahedral_encode(b) - point) / length(b - a);
            let ratio_c = length(hemi_octahedral_encode(c) - point) / length(c - a);
            jumps += select(1u, 0u, within(ratio_b, 0.0, 2.5))
                + select(1u, 0u, within(ratio_c, 0.0, 2.5));
        }
    }
    return jumps;
}

// Cap angles used below, in radians.
const cap_60_degrees = 1.0471976;
const cap_120_degrees = 2.0943951;
const cap_180_degrees = 3.1415927;

// Spherical cap results go through `sin`, `cos` and `atan`, so literal cases
// accept each component within 4e-6 of the expected value. Expected values were
// computed independently in double precision.

// Each spherical cap encoding case gives `direction`, `cap_angle` and the
// expected point. Cases cover the pole, the rim, half the cap angle, directions
// outside the cap, the south pole, a cap wider than a hemisphere, the whole
// sphere, and the corners.

@expects(true)
fn test_spherical_cap_encode_below_horizon_in_wide_cap() -> bool {
    let point = spherical_cap_encode(vec3f(-0.96592583, 0.0, -0.25881905), cap_120_degrees);
    return within_vec2f(
            point,
            vec2f(-0.83408932, -0.83408932) - vec2f(4e-6),
            vec2f(-0.83408932, -0.83408932) + vec2f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_encode_half_angle_positive_y() -> bool {
    let point = spherical_cap_encode(vec3f(0.0, 0.5, 0.8660254), cap_60_degrees);
    return within_vec2f(point, vec2f(-0.5, 0.5) - vec2f(4e-6), vec2f(-0.5, 0.5) + vec2f(4e-6));
}

@expects(true)
fn test_spherical_cap_encode_hemisphere_clamps_below_equator() -> bool {
    let point = spherical_cap_encode(vec3f(0.6, -0.8, -5.0), 1.5707964);
    return within_vec2f(
            point,
            vec2f(1.0, -0.14285714) - vec2f(4e-6),
            vec2f(1.0, -0.14285714) + vec2f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_encode_horizon_in_wide_cap() -> bool {
    let point = spherical_cap_encode(vec3f(1.0, 0.0, 0.0), cap_120_degrees);
    return within_vec2f(
            point,
            vec2f(0.70710678, 0.70710678) - vec2f(4e-6),
            vec2f(0.70710678, 0.70710678) + vec2f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_encode_ignores_length() -> bool {
    let point = spherical_cap_encode(vec3f(0.0, 2.0, 3.4641016), cap_60_degrees);
    return within_vec2f(point, vec2f(-0.5, 0.5) - vec2f(4e-6), vec2f(-0.5, 0.5) + vec2f(4e-6));
}

@expects(true)
fn test_spherical_cap_encode_ignores_length_large() -> bool {
    let point = spherical_cap_encode(vec3f(0.0, 2e15, 3.4641016e15), cap_60_degrees);
    return within_vec2f(point, vec2f(-0.5, 0.5) - vec2f(4e-6), vec2f(-0.5, 0.5) + vec2f(4e-6));
}

@expects(true)
fn test_spherical_cap_encode_ignores_length_tiny() -> bool {
    let point = spherical_cap_encode(vec3f(0.0, 2e-18, 3.4641016e-18), cap_60_degrees);
    return within_vec2f(point, vec2f(-0.5, 0.5) - vec2f(4e-6), vec2f(-0.5, 0.5) + vec2f(4e-6));
}

@expects(true)
fn test_spherical_cap_encode_north_pole() -> bool {
    let point = spherical_cap_encode(vec3f(0.0, 0.0, 1.0), cap_120_degrees);
    return within_vec2f(point, vec2f(0.0, 0.0) - vec2f(4e-6), vec2f(0.0, 0.0) + vec2f(4e-6));
}

@expects(true)
fn test_spherical_cap_encode_outside_clamps_to_rim() -> bool {
    let point = spherical_cap_encode(vec3f(0.0, -1.0, 0.0), cap_60_degrees);
    return within_vec2f(point, vec2f(1.0, -1.0) - vec2f(4e-6), vec2f(1.0, -1.0) + vec2f(4e-6));
}

@expects(true)
fn test_spherical_cap_encode_outside_scaled() -> bool {
    let point = spherical_cap_encode(vec3f(0.0, -5.0, -3.0), cap_60_degrees);
    return within_vec2f(point, vec2f(1.0, -1.0) - vec2f(4e-6), vec2f(1.0, -1.0) + vec2f(4e-6));
}

@expects(true)
fn test_spherical_cap_encode_rim_negative_x() -> bool {
    let point = spherical_cap_encode(vec3f(-0.8660254, 0.0, 0.5), cap_60_degrees);
    return within_vec2f(point, vec2f(-1.0, -1.0) - vec2f(4e-6), vec2f(-1.0, -1.0) + vec2f(4e-6));
}

@expects(true)
fn test_spherical_cap_encode_rim_positive_x() -> bool {
    let point = spherical_cap_encode(vec3f(0.8660254, 0.0, 0.5), cap_60_degrees);
    return within_vec2f(point, vec2f(1.0, 1.0) - vec2f(4e-6), vec2f(1.0, 1.0) + vec2f(4e-6));
}

@expects(true)
fn test_spherical_cap_encode_rim_positive_y() -> bool {
    let point = spherical_cap_encode(vec3f(0.0, 0.8660254, 0.5), cap_60_degrees);
    return within_vec2f(point, vec2f(-1.0, 1.0) - vec2f(4e-6), vec2f(-1.0, 1.0) + vec2f(4e-6));
}

@expects(true)
fn test_spherical_cap_encode_south_pole_outside() -> bool {
    let point = spherical_cap_encode(vec3f(0.0, 0.0, -1.0), cap_60_degrees);
    return within_vec2f(point, vec2f(1.0, 1.0) - vec2f(4e-6), vec2f(1.0, 1.0) + vec2f(4e-6));
}

@expects(true)
fn test_spherical_cap_encode_whole_sphere_equator() -> bool {
    let point = spherical_cap_encode(vec3f(0.0, 1.0, 0.0), cap_180_degrees);
    return within_vec2f(point, vec2f(-0.5, 0.5) - vec2f(4e-6), vec2f(-0.5, 0.5) + vec2f(4e-6));
}

@expects(true)
fn test_spherical_cap_encode_whole_sphere_south_pole() -> bool {
    let point = spherical_cap_encode(vec3f(0.0, 0.0, -1.0), cap_180_degrees);
    return within_vec2f(point, vec2f(1.0, 1.0) - vec2f(4e-6), vec2f(1.0, 1.0) + vec2f(4e-6));
}

// Each spherical cap decoding case gives `point`, `cap_angle` and the expected
// direction. Cases cover the centre, the rim at corners and mid-edge, half the
// cap angle, a cap wider than a hemisphere, the whole sphere, and points outside
// the square.

@expects(true)
fn test_spherical_cap_decode_centre() -> bool {
    let direction = spherical_cap_decode(vec2f(0.0, 0.0), cap_60_degrees);
    return within_vec3f(
            direction,
            vec3f(0.0, 0.0, 1.0) - vec3f(4e-6),
            vec3f(0.0, 0.0, 1.0) + vec3f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_decode_clamps_outside() -> bool {
    let direction = spherical_cap_decode(vec2f(2.0, 2.0), cap_60_degrees);
    return within_vec3f(
            direction,
            vec3f(0.8660254, 0.0, 0.5) - vec3f(4e-6),
            vec3f(0.8660254, 0.0, 0.5) + vec3f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_decode_half_angle_positive_y() -> bool {
    let direction = spherical_cap_decode(vec2f(-0.5, 0.5), cap_60_degrees);
    return within_vec3f(
            direction,
            vec3f(0.0, 0.5, 0.8660254) - vec3f(4e-6),
            vec3f(0.0, 0.5, 0.8660254) + vec3f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_decode_interior_in_wide_cap() -> bool {
    let direction = spherical_cap_decode(vec2f(0.25, -0.5), cap_120_degrees);
    return within_vec3f(
            direction,
            vec3f(-0.24611974, -0.73835921, 0.62789391) - vec3f(4e-6),
            vec3f(-0.24611974, -0.73835921, 0.62789391) + vec3f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_decode_rim_edge_midpoint() -> bool {
    let direction = spherical_cap_decode(vec2f(0.0, 1.0), cap_60_degrees);
    return within_vec3f(
            direction,
            vec3f(0.61237244, 0.61237244, 0.5) - vec3f(4e-6),
            vec3f(0.61237244, 0.61237244, 0.5) + vec3f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_decode_rim_in_wide_cap() -> bool {
    let direction = spherical_cap_decode(vec2f(-1.0, -1.0), cap_120_degrees);
    return within_vec3f(
            direction,
            vec3f(-0.8660254, 0.0, -0.5) - vec3f(4e-6),
            vec3f(-0.8660254, 0.0, -0.5) + vec3f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_decode_rim_negative_y() -> bool {
    let direction = spherical_cap_decode(vec2f(1.0, -1.0), cap_60_degrees);
    return within_vec3f(
            direction,
            vec3f(0.0, -0.8660254, 0.5) - vec3f(4e-6),
            vec3f(0.0, -0.8660254, 0.5) + vec3f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_decode_rim_positive_x() -> bool {
    let direction = spherical_cap_decode(vec2f(1.0, 1.0), cap_60_degrees);
    return within_vec3f(
            direction,
            vec3f(0.8660254, 0.0, 0.5) - vec3f(4e-6),
            vec3f(0.8660254, 0.0, 0.5) + vec3f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_decode_whole_sphere_centre() -> bool {
    let direction = spherical_cap_decode(vec2f(0.0, 0.0), cap_180_degrees);
    return within_vec3f(
            direction,
            vec3f(0.0, 0.0, 1.0) - vec3f(4e-6),
            vec3f(0.0, 0.0, 1.0) + vec3f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_decode_whole_sphere_corner() -> bool {
    let direction = spherical_cap_decode(vec2f(-1.0, 1.0), cap_180_degrees);
    return within_vec3f(
            direction,
            vec3f(0.0, 0.0, -1.0) - vec3f(4e-6),
            vec3f(0.0, 0.0, -1.0) + vec3f(4e-6),
        );
}

@expects(true)
fn test_spherical_cap_decode_whole_sphere_edge() -> bool {
    let direction = spherical_cap_decode(vec2f(1.0, 0.3), cap_180_degrees);
    return within_vec3f(
            direction,
            vec3f(0.0, 0.0, -1.0) - vec3f(4e-6),
            vec3f(0.0, 0.0, -1.0) + vec3f(4e-6),
        );
}

// Check the module example: a view along `+x` with a 120 degree cap is stored
// as approximately `(0.7071068, 0.7071068)` and recovered as `(1, 0, 0)`.
@expects(vec2<bool>(true))
fn test_spherical_cap_module_example() -> vec2<bool> {
    let point = spherical_cap_encode(vec3f(1.0, 0.0, 0.0), 2.0943951);
    let view = spherical_cap_decode(point, 2.0943951);
    return vec2(
            within_vec2f(
                point,
                vec2f(0.70710678, 0.70710678) - vec2f(4e-6),
                vec2f(0.70710678, 0.70710678) + vec2f(4e-6),
            ),
            within_vec3f(
                view,
                vec3f(1.0, 0.0, 0.0) - vec3f(4e-6),
                vec3f(1.0, 0.0, 0.0) + vec3f(4e-6),
            ),
        );
}

// Cap angles for the grid tests, from 10 to 180 degrees. Each entry gives
// `cap_angle`, the cosine and sine of the exact angle in degrees, and the
// largest allowed continuity ratio, `2.5 * max(1, 90 / degrees)`.

// Round-trip the sphere grid directions inside a 10 degrees
// cap, and encode every grid direction. The grid point at row `i` lies
// `(64 - i) * pi / 64` from `+z`; directions within 1e-3 radians of the rim are
// skipped. Count round trips exceeding 2^-19 radians and encoded points outside
// [-1, 1]^2. Directions outside the cap must land on the square's edge, so also
// count those whose larger coordinate magnitude is more than 1e-6 from `1.0`.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_round_trip_sphere_grid_10_degrees() -> vec3u {
    var too_far = 0u;
    var outside = 0u;
    var off_edge = 0u;
    for(var i = 0u; i <= 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let point = spherical_cap_encode(direction, 0.17453293);
            outside += select(1u, 0u, within_vec2f(point, vec2f(-1.0), vec2f(1.0)));
            if polar <= 0.17453293 - 1e-3 {
                let error = length(normalize(direction) - spherical_cap_decode(point, 0.17453293));
                too_far += select(1u, 0u, within(error, 0.0, 1.9073486e-6));
            } else if polar >= 0.17453293 + 1e-3 {
                let edge = max(abs(point.x), abs(point.y));
                off_edge += select(1u, 0u, within(edge, 0.999999, 1.0));
            }
        }
    }
    return vec3u(too_far, outside, off_edge);
}

// Decode every point of the square grid with a 10 degrees
// cap. Count directions more than 1e-6 from unit length, and those whose `z`
// is below the rim's, outside the cap, by more than 2e-6. On the square's edge,
// also count directions whose `z` or distance from the `z` axis differs from
// the rim's by more than 2e-6, so the edge must land on the rim.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_square_grid_10_degrees() -> vec3u {
    var not_unit = 0u;
    var outside_cap = 0u;
    var off_rim = 0u;
    for(var i = 0u; i <= 32u; i++) {
        for(var j = 0u; j <= 32u; j++) {
            let direction = spherical_cap_decode(square_point(i, j), 0.17453293);
            not_unit += select(1u, 0u, within(length(direction), 0.999999, 1.000001));
            outside_cap += select(1u, 0u, within(direction.z, 0.98480775 - 2e-6, 1.0));
            if i == 0u || i == 32u || j == 0u || j == 32u {
                off_rim += select(
                        1u,
                        0u,
                        within(direction.z, 0.98480775 - 2e-6, 0.98480775 + 2e-6),
                    );
                off_rim += select(
                        1u,
                        0u,
                        within(length(direction.xy), 0.17364818 - 2e-6, 0.17364818 + 2e-6),
                    );
            }
        }
    }
    return vec3u(not_unit, outside_cap, off_rim);
}

// Encode neighbouring directions inside a 10 degrees cap,
// along both grid directions, skipping the poles and directions more than 135
// degrees from `+z`, where the whole rim gathers near `-z`. Count pairs whose
// points are more than 22.5 times as far apart as the directions, which a
// seam or fold would cause. Squeezing the cap onto the hemisphere stretches
// distances by up to `90 / degrees`.
@expects(0u)
fn test_spherical_cap_continuous_10_degrees() -> u32 {
    var jumps = 0u;
    for(var i = 1u; i < 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        if polar > min(0.17453293, 2.3561945) {
            continue;
        }
        for(var j = 0u; j < 128u; j++) {
            let a = normalize(grid_direction(i, j));
            let b = normalize(grid_direction(i + 1u, j));
            let c = normalize(grid_direction(i, (j + 1u) % 128u));
            let point = spherical_cap_encode(a, 0.17453293);
            let ratio_b = length(spherical_cap_encode(b, 0.17453293) - point) / length(b - a);
            let ratio_c = length(spherical_cap_encode(c, 0.17453293) - point) / length(c - a);
            jumps += select(1u, 0u, within(ratio_b, 0.0, 22.5))
                + select(1u, 0u, within(ratio_c, 0.0, 22.5));
        }
    }
    return jumps;
}

// Round-trip the sphere grid directions inside a 120 degrees
// cap, and encode every grid direction. The grid point at row `i` lies
// `(64 - i) * pi / 64` from `+z`; directions within 1e-3 radians of the rim are
// skipped. Count round trips exceeding 2^-19 radians and encoded points outside
// [-1, 1]^2. Directions outside the cap must land on the square's edge, so also
// count those whose larger coordinate magnitude is more than 1e-6 from `1.0`.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_round_trip_sphere_grid_120_degrees() -> vec3u {
    var too_far = 0u;
    var outside = 0u;
    var off_edge = 0u;
    for(var i = 0u; i <= 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let point = spherical_cap_encode(direction, 2.0943951);
            outside += select(1u, 0u, within_vec2f(point, vec2f(-1.0), vec2f(1.0)));
            if polar <= 2.0943951 - 1e-3 {
                let error = length(normalize(direction) - spherical_cap_decode(point, 2.0943951));
                too_far += select(1u, 0u, within(error, 0.0, 1.9073486e-6));
            } else if polar >= 2.0943951 + 1e-3 {
                let edge = max(abs(point.x), abs(point.y));
                off_edge += select(1u, 0u, within(edge, 0.999999, 1.0));
            }
        }
    }
    return vec3u(too_far, outside, off_edge);
}

// Decode every point of the square grid with a 120 degrees
// cap. Count directions more than 1e-6 from unit length, and those whose `z`
// is below the rim's, outside the cap, by more than 2e-6. On the square's edge,
// also count directions whose `z` or distance from the `z` axis differs from
// the rim's by more than 2e-6, so the edge must land on the rim.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_square_grid_120_degrees() -> vec3u {
    var not_unit = 0u;
    var outside_cap = 0u;
    var off_rim = 0u;
    for(var i = 0u; i <= 32u; i++) {
        for(var j = 0u; j <= 32u; j++) {
            let direction = spherical_cap_decode(square_point(i, j), 2.0943951);
            not_unit += select(1u, 0u, within(length(direction), 0.999999, 1.000001));
            outside_cap += select(1u, 0u, within(direction.z, -0.5 - 2e-6, 1.0));
            if i == 0u || i == 32u || j == 0u || j == 32u {
                off_rim += select(1u, 0u, within(direction.z, -0.5 - 2e-6, -0.5 + 2e-6));
                off_rim += select(
                        1u,
                        0u,
                        within(length(direction.xy), 0.86602540 - 2e-6, 0.86602540 + 2e-6),
                    );
            }
        }
    }
    return vec3u(not_unit, outside_cap, off_rim);
}

// Encode neighbouring directions inside a 120 degrees cap,
// along both grid directions, skipping the poles and directions more than 135
// degrees from `+z`, where the whole rim gathers near `-z`. Count pairs whose
// points are more than 2.5 times as far apart as the directions, which a
// seam or fold would cause. Squeezing the cap onto the hemisphere stretches
// distances by up to `90 / degrees`.
@expects(0u)
fn test_spherical_cap_continuous_120_degrees() -> u32 {
    var jumps = 0u;
    for(var i = 1u; i < 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        if polar > min(2.0943951, 2.3561945) {
            continue;
        }
        for(var j = 0u; j < 128u; j++) {
            let a = normalize(grid_direction(i, j));
            let b = normalize(grid_direction(i + 1u, j));
            let c = normalize(grid_direction(i, (j + 1u) % 128u));
            let point = spherical_cap_encode(a, 2.0943951);
            let ratio_b = length(spherical_cap_encode(b, 2.0943951) - point) / length(b - a);
            let ratio_c = length(spherical_cap_encode(c, 2.0943951) - point) / length(c - a);
            jumps += select(1u, 0u, within(ratio_b, 0.0, 2.5))
                + select(1u, 0u, within(ratio_c, 0.0, 2.5));
        }
    }
    return jumps;
}

// Round-trip the sphere grid directions inside a 160 degrees
// cap, and encode every grid direction. The grid point at row `i` lies
// `(64 - i) * pi / 64` from `+z`; directions within 1e-3 radians of the rim are
// skipped. Count round trips exceeding 2^-19 radians and encoded points outside
// [-1, 1]^2. Directions outside the cap must land on the square's edge, so also
// count those whose larger coordinate magnitude is more than 1e-6 from `1.0`.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_round_trip_sphere_grid_160_degrees() -> vec3u {
    var too_far = 0u;
    var outside = 0u;
    var off_edge = 0u;
    for(var i = 0u; i <= 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let point = spherical_cap_encode(direction, 2.7925268);
            outside += select(1u, 0u, within_vec2f(point, vec2f(-1.0), vec2f(1.0)));
            if polar <= 2.7925268 - 1e-3 {
                let error = length(normalize(direction) - spherical_cap_decode(point, 2.7925268));
                too_far += select(1u, 0u, within(error, 0.0, 1.9073486e-6));
            } else if polar >= 2.7925268 + 1e-3 {
                let edge = max(abs(point.x), abs(point.y));
                off_edge += select(1u, 0u, within(edge, 0.999999, 1.0));
            }
        }
    }
    return vec3u(too_far, outside, off_edge);
}

// Decode every point of the square grid with a 160 degrees
// cap. Count directions more than 1e-6 from unit length, and those whose `z`
// is below the rim's, outside the cap, by more than 2e-6. On the square's edge,
// also count directions whose `z` or distance from the `z` axis differs from
// the rim's by more than 2e-6, so the edge must land on the rim.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_square_grid_160_degrees() -> vec3u {
    var not_unit = 0u;
    var outside_cap = 0u;
    var off_rim = 0u;
    for(var i = 0u; i <= 32u; i++) {
        for(var j = 0u; j <= 32u; j++) {
            let direction = spherical_cap_decode(square_point(i, j), 2.7925268);
            not_unit += select(1u, 0u, within(length(direction), 0.999999, 1.000001));
            outside_cap += select(1u, 0u, within(direction.z, -0.93969262 - 2e-6, 1.0));
            if i == 0u || i == 32u || j == 0u || j == 32u {
                off_rim += select(
                        1u,
                        0u,
                        within(direction.z, -0.93969262 - 2e-6, -0.93969262 + 2e-6),
                    );
                off_rim += select(
                        1u,
                        0u,
                        within(length(direction.xy), 0.34202014 - 2e-6, 0.34202014 + 2e-6),
                    );
            }
        }
    }
    return vec3u(not_unit, outside_cap, off_rim);
}

// Encode neighbouring directions inside a 160 degrees cap,
// along both grid directions, skipping the poles and directions more than 135
// degrees from `+z`, where the whole rim gathers near `-z`. Count pairs whose
// points are more than 2.5 times as far apart as the directions, which a
// seam or fold would cause. Squeezing the cap onto the hemisphere stretches
// distances by up to `90 / degrees`.
@expects(0u)
fn test_spherical_cap_continuous_160_degrees() -> u32 {
    var jumps = 0u;
    for(var i = 1u; i < 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        if polar > min(2.7925268, 2.3561945) {
            continue;
        }
        for(var j = 0u; j < 128u; j++) {
            let a = normalize(grid_direction(i, j));
            let b = normalize(grid_direction(i + 1u, j));
            let c = normalize(grid_direction(i, (j + 1u) % 128u));
            let point = spherical_cap_encode(a, 2.7925268);
            let ratio_b = length(spherical_cap_encode(b, 2.7925268) - point) / length(b - a);
            let ratio_c = length(spherical_cap_encode(c, 2.7925268) - point) / length(c - a);
            jumps += select(1u, 0u, within(ratio_b, 0.0, 2.5))
                + select(1u, 0u, within(ratio_c, 0.0, 2.5));
        }
    }
    return jumps;
}

// Round-trip the sphere grid directions inside a 180 degrees
// cap, and encode every grid direction. The grid point at row `i` lies
// `(64 - i) * pi / 64` from `+z`; directions within 1e-3 radians of the rim are
// skipped. Count round trips exceeding 2^-19 radians and encoded points outside
// [-1, 1]^2. Directions outside the cap must land on the square's edge, so also
// count those whose larger coordinate magnitude is more than 1e-6 from `1.0`.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_round_trip_sphere_grid_180_degrees() -> vec3u {
    var too_far = 0u;
    var outside = 0u;
    var off_edge = 0u;
    for(var i = 0u; i <= 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let point = spherical_cap_encode(direction, 3.1415927);
            outside += select(1u, 0u, within_vec2f(point, vec2f(-1.0), vec2f(1.0)));
            if polar <= 3.1415927 - 1e-3 {
                let error = length(normalize(direction) - spherical_cap_decode(point, 3.1415927));
                too_far += select(1u, 0u, within(error, 0.0, 1.9073486e-6));
            } else if polar >= 3.1415927 + 1e-3 {
                let edge = max(abs(point.x), abs(point.y));
                off_edge += select(1u, 0u, within(edge, 0.999999, 1.0));
            }
        }
    }
    return vec3u(too_far, outside, off_edge);
}

// Decode every point of the square grid with a 180 degrees
// cap. Count directions more than 1e-6 from unit length, and those whose `z`
// is below the rim's, outside the cap, by more than 2e-6. On the square's edge,
// also count directions whose `z` or distance from the `z` axis differs from
// the rim's by more than 2e-6, so the edge must land on the rim.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_square_grid_180_degrees() -> vec3u {
    var not_unit = 0u;
    var outside_cap = 0u;
    var off_rim = 0u;
    for(var i = 0u; i <= 32u; i++) {
        for(var j = 0u; j <= 32u; j++) {
            let direction = spherical_cap_decode(square_point(i, j), 3.1415927);
            not_unit += select(1u, 0u, within(length(direction), 0.999999, 1.000001));
            outside_cap += select(1u, 0u, within(direction.z, -1.0 - 2e-6, 1.0));
            if i == 0u || i == 32u || j == 0u || j == 32u {
                off_rim += select(1u, 0u, within(direction.z, -1.0 - 2e-6, -1.0 + 2e-6));
                off_rim += select(1u, 0u, within(length(direction.xy), 0.0 - 2e-6, 0.0 + 2e-6));
            }
        }
    }
    return vec3u(not_unit, outside_cap, off_rim);
}

// Encode neighbouring directions inside a 180 degrees cap,
// along both grid directions, skipping the poles and directions more than 135
// degrees from `+z`, where the whole rim gathers near `-z`. Count pairs whose
// points are more than 2.5 times as far apart as the directions, which a
// seam or fold would cause. Squeezing the cap onto the hemisphere stretches
// distances by up to `90 / degrees`.
@expects(0u)
fn test_spherical_cap_continuous_180_degrees() -> u32 {
    var jumps = 0u;
    for(var i = 1u; i < 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        if polar > min(3.1415927, 2.3561945) {
            continue;
        }
        for(var j = 0u; j < 128u; j++) {
            let a = normalize(grid_direction(i, j));
            let b = normalize(grid_direction(i + 1u, j));
            let c = normalize(grid_direction(i, (j + 1u) % 128u));
            let point = spherical_cap_encode(a, 3.1415927);
            let ratio_b = length(spherical_cap_encode(b, 3.1415927) - point) / length(b - a);
            let ratio_c = length(spherical_cap_encode(c, 3.1415927) - point) / length(c - a);
            jumps += select(1u, 0u, within(ratio_b, 0.0, 2.5))
                + select(1u, 0u, within(ratio_c, 0.0, 2.5));
        }
    }
    return jumps;
}

// Round-trip the sphere grid directions inside a 30 degrees
// cap, and encode every grid direction. The grid point at row `i` lies
// `(64 - i) * pi / 64` from `+z`; directions within 1e-3 radians of the rim are
// skipped. Count round trips exceeding 2^-19 radians and encoded points outside
// [-1, 1]^2. Directions outside the cap must land on the square's edge, so also
// count those whose larger coordinate magnitude is more than 1e-6 from `1.0`.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_round_trip_sphere_grid_30_degrees() -> vec3u {
    var too_far = 0u;
    var outside = 0u;
    var off_edge = 0u;
    for(var i = 0u; i <= 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let point = spherical_cap_encode(direction, 0.52359878);
            outside += select(1u, 0u, within_vec2f(point, vec2f(-1.0), vec2f(1.0)));
            if polar <= 0.52359878 - 1e-3 {
                let error = length(normalize(direction) - spherical_cap_decode(point, 0.52359878));
                too_far += select(1u, 0u, within(error, 0.0, 1.9073486e-6));
            } else if polar >= 0.52359878 + 1e-3 {
                let edge = max(abs(point.x), abs(point.y));
                off_edge += select(1u, 0u, within(edge, 0.999999, 1.0));
            }
        }
    }
    return vec3u(too_far, outside, off_edge);
}

// Decode every point of the square grid with a 30 degrees
// cap. Count directions more than 1e-6 from unit length, and those whose `z`
// is below the rim's, outside the cap, by more than 2e-6. On the square's edge,
// also count directions whose `z` or distance from the `z` axis differs from
// the rim's by more than 2e-6, so the edge must land on the rim.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_square_grid_30_degrees() -> vec3u {
    var not_unit = 0u;
    var outside_cap = 0u;
    var off_rim = 0u;
    for(var i = 0u; i <= 32u; i++) {
        for(var j = 0u; j <= 32u; j++) {
            let direction = spherical_cap_decode(square_point(i, j), 0.52359878);
            not_unit += select(1u, 0u, within(length(direction), 0.999999, 1.000001));
            outside_cap += select(1u, 0u, within(direction.z, 0.86602540 - 2e-6, 1.0));
            if i == 0u || i == 32u || j == 0u || j == 32u {
                off_rim += select(
                        1u,
                        0u,
                        within(direction.z, 0.86602540 - 2e-6, 0.86602540 + 2e-6),
                    );
                off_rim += select(1u, 0u, within(length(direction.xy), 0.5 - 2e-6, 0.5 + 2e-6));
            }
        }
    }
    return vec3u(not_unit, outside_cap, off_rim);
}

// Encode neighbouring directions inside a 30 degrees cap,
// along both grid directions, skipping the poles and directions more than 135
// degrees from `+z`, where the whole rim gathers near `-z`. Count pairs whose
// points are more than 7.5 times as far apart as the directions, which a
// seam or fold would cause. Squeezing the cap onto the hemisphere stretches
// distances by up to `90 / degrees`.
@expects(0u)
fn test_spherical_cap_continuous_30_degrees() -> u32 {
    var jumps = 0u;
    for(var i = 1u; i < 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        if polar > min(0.52359878, 2.3561945) {
            continue;
        }
        for(var j = 0u; j < 128u; j++) {
            let a = normalize(grid_direction(i, j));
            let b = normalize(grid_direction(i + 1u, j));
            let c = normalize(grid_direction(i, (j + 1u) % 128u));
            let point = spherical_cap_encode(a, 0.52359878);
            let ratio_b = length(spherical_cap_encode(b, 0.52359878) - point) / length(b - a);
            let ratio_c = length(spherical_cap_encode(c, 0.52359878) - point) / length(c - a);
            jumps += select(1u, 0u, within(ratio_b, 0.0, 7.5))
                + select(1u, 0u, within(ratio_c, 0.0, 7.5));
        }
    }
    return jumps;
}

// Round-trip the sphere grid directions inside a 60 degrees
// cap, and encode every grid direction. The grid point at row `i` lies
// `(64 - i) * pi / 64` from `+z`; directions within 1e-3 radians of the rim are
// skipped. Count round trips exceeding 2^-19 radians and encoded points outside
// [-1, 1]^2. Directions outside the cap must land on the square's edge, so also
// count those whose larger coordinate magnitude is more than 1e-6 from `1.0`.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_round_trip_sphere_grid_60_degrees() -> vec3u {
    var too_far = 0u;
    var outside = 0u;
    var off_edge = 0u;
    for(var i = 0u; i <= 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let point = spherical_cap_encode(direction, 1.0471976);
            outside += select(1u, 0u, within_vec2f(point, vec2f(-1.0), vec2f(1.0)));
            if polar <= 1.0471976 - 1e-3 {
                let error = length(normalize(direction) - spherical_cap_decode(point, 1.0471976));
                too_far += select(1u, 0u, within(error, 0.0, 1.9073486e-6));
            } else if polar >= 1.0471976 + 1e-3 {
                let edge = max(abs(point.x), abs(point.y));
                off_edge += select(1u, 0u, within(edge, 0.999999, 1.0));
            }
        }
    }
    return vec3u(too_far, outside, off_edge);
}

// Decode every point of the square grid with a 60 degrees
// cap. Count directions more than 1e-6 from unit length, and those whose `z`
// is below the rim's, outside the cap, by more than 2e-6. On the square's edge,
// also count directions whose `z` or distance from the `z` axis differs from
// the rim's by more than 2e-6, so the edge must land on the rim.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_square_grid_60_degrees() -> vec3u {
    var not_unit = 0u;
    var outside_cap = 0u;
    var off_rim = 0u;
    for(var i = 0u; i <= 32u; i++) {
        for(var j = 0u; j <= 32u; j++) {
            let direction = spherical_cap_decode(square_point(i, j), 1.0471976);
            not_unit += select(1u, 0u, within(length(direction), 0.999999, 1.000001));
            outside_cap += select(1u, 0u, within(direction.z, 0.5 - 2e-6, 1.0));
            if i == 0u || i == 32u || j == 0u || j == 32u {
                off_rim += select(1u, 0u, within(direction.z, 0.5 - 2e-6, 0.5 + 2e-6));
                off_rim += select(
                        1u,
                        0u,
                        within(length(direction.xy), 0.86602540 - 2e-6, 0.86602540 + 2e-6),
                    );
            }
        }
    }
    return vec3u(not_unit, outside_cap, off_rim);
}

// Encode neighbouring directions inside a 60 degrees cap,
// along both grid directions, skipping the poles and directions more than 135
// degrees from `+z`, where the whole rim gathers near `-z`. Count pairs whose
// points are more than 3.75 times as far apart as the directions, which a
// seam or fold would cause. Squeezing the cap onto the hemisphere stretches
// distances by up to `90 / degrees`.
@expects(0u)
fn test_spherical_cap_continuous_60_degrees() -> u32 {
    var jumps = 0u;
    for(var i = 1u; i < 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        if polar > min(1.0471976, 2.3561945) {
            continue;
        }
        for(var j = 0u; j < 128u; j++) {
            let a = normalize(grid_direction(i, j));
            let b = normalize(grid_direction(i + 1u, j));
            let c = normalize(grid_direction(i, (j + 1u) % 128u));
            let point = spherical_cap_encode(a, 1.0471976);
            let ratio_b = length(spherical_cap_encode(b, 1.0471976) - point) / length(b - a);
            let ratio_c = length(spherical_cap_encode(c, 1.0471976) - point) / length(c - a);
            jumps += select(1u, 0u, within(ratio_b, 0.0, 3.75))
                + select(1u, 0u, within(ratio_c, 0.0, 3.75));
        }
    }
    return jumps;
}

// Round-trip the sphere grid directions inside a 90 degrees
// cap, and encode every grid direction. The grid point at row `i` lies
// `(64 - i) * pi / 64` from `+z`; directions within 1e-3 radians of the rim are
// skipped. Count round trips exceeding 2^-19 radians and encoded points outside
// [-1, 1]^2. Directions outside the cap must land on the square's edge, so also
// count those whose larger coordinate magnitude is more than 1e-6 from `1.0`.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_round_trip_sphere_grid_90_degrees() -> vec3u {
    var too_far = 0u;
    var outside = 0u;
    var off_edge = 0u;
    for(var i = 0u; i <= 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        for(var j = 0u; j < 128u; j++) {
            let direction = grid_direction(i, j);
            let point = spherical_cap_encode(direction, 1.5707964);
            outside += select(1u, 0u, within_vec2f(point, vec2f(-1.0), vec2f(1.0)));
            if polar <= 1.5707964 - 1e-3 {
                let error = length(normalize(direction) - spherical_cap_decode(point, 1.5707964));
                too_far += select(1u, 0u, within(error, 0.0, 1.9073486e-6));
            } else if polar >= 1.5707964 + 1e-3 {
                let edge = max(abs(point.x), abs(point.y));
                off_edge += select(1u, 0u, within(edge, 0.999999, 1.0));
            }
        }
    }
    return vec3u(too_far, outside, off_edge);
}

// Decode every point of the square grid with a 90 degrees
// cap. Count directions more than 1e-6 from unit length, and those whose `z`
// is below the rim's, outside the cap, by more than 2e-6. On the square's edge,
// also count directions whose `z` or distance from the `z` axis differs from
// the rim's by more than 2e-6, so the edge must land on the rim.
@expects(vec3u(0u, 0u, 0u))
fn test_spherical_cap_square_grid_90_degrees() -> vec3u {
    var not_unit = 0u;
    var outside_cap = 0u;
    var off_rim = 0u;
    for(var i = 0u; i <= 32u; i++) {
        for(var j = 0u; j <= 32u; j++) {
            let direction = spherical_cap_decode(square_point(i, j), 1.5707964);
            not_unit += select(1u, 0u, within(length(direction), 0.999999, 1.000001));
            outside_cap += select(1u, 0u, within(direction.z, 0.0 - 2e-6, 1.0));
            if i == 0u || i == 32u || j == 0u || j == 32u {
                off_rim += select(1u, 0u, within(direction.z, 0.0 - 2e-6, 0.0 + 2e-6));
                off_rim += select(1u, 0u, within(length(direction.xy), 1.0 - 2e-6, 1.0 + 2e-6));
            }
        }
    }
    return vec3u(not_unit, outside_cap, off_rim);
}

// Encode neighbouring directions inside a 90 degrees cap,
// along both grid directions, skipping the poles and directions more than 135
// degrees from `+z`, where the whole rim gathers near `-z`. Count pairs whose
// points are more than 2.5 times as far apart as the directions, which a
// seam or fold would cause. Squeezing the cap onto the hemisphere stretches
// distances by up to `90 / degrees`.
@expects(0u)
fn test_spherical_cap_continuous_90_degrees() -> u32 {
    var jumps = 0u;
    for(var i = 1u; i < 64u; i++) {
        let polar = f32(64u - i) * (3.14159265 / 64.0);
        if polar > min(1.5707964, 2.3561945) {
            continue;
        }
        for(var j = 0u; j < 128u; j++) {
            let a = normalize(grid_direction(i, j));
            let b = normalize(grid_direction(i + 1u, j));
            let c = normalize(grid_direction(i, (j + 1u) % 128u));
            let point = spherical_cap_encode(a, 1.5707964);
            let ratio_b = length(spherical_cap_encode(b, 1.5707964) - point) / length(b - a);
            let ratio_c = length(spherical_cap_encode(c, 1.5707964) - point) / length(c - a);
            jumps += select(1u, 0u, within(ratio_b, 0.0, 2.5))
                + select(1u, 0u, within(ratio_c, 0.0, 2.5));
        }
    }
    return jumps;
}

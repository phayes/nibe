// Generated from src/shaders/filtering/binomial7.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::binomial::binomial7_f32;

import nibe_gpu::filtering::binomial::binomial7_vec2f;

import nibe_gpu::filtering::binomial::binomial7_vec3f;

import nibe_gpu::filtering::binomial::binomial7_vec4f;

import nibe_gpu::bits::float::ordered::{
    encode_ordered_f32,
    encode_ordered_vec2f,
    encode_ordered_vec3f,
    encode_ordered_vec4f
};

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

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_vec4f(value: vec4f, low: vec4f, high: vec4f) -> bool {
    let key = encode_ordered_vec4f(value);
    return all(key >= encode_ordered_vec4f(low)) && all(key <= encode_ordered_vec4f(high));
}

// Every sample in these tests is a small integer, so the weighted sums are
// exact and only the final division rounds. WGSL allows 2.5 ULP for division,
// about 3e-7 relative; 1e-6 leaves a little margin. The checks compare
// order-preserving keys, so a NaN or infinity never passes.
const tol = 1e-6;

// A value no selected tap holds. Multiplying it by any weight above one
// overflows `f32`, so a leak from an unselected tap would give a non-finite
// result.
const unused = 3e38;

// Returns whether `value` is within `tol` of `expected`, relative to `expected`.
fn near(value: f32, expected: f32) -> bool {
    let margin = abs(expected) * tol;
    return within(value, expected - margin, expected + margin);
}

// Returns whether each component of `value` is within `tol` of the matching
// component of `expected`, relative to that component.
fn near_vec2f(value: vec2f, expected: vec2f) -> bool {
    let margin = abs(expected) * tol;
    return within_vec2f(value, expected - margin, expected + margin);
}

// Returns whether each component of `value` is within `tol` of the matching
// component of `expected`, relative to that component.
fn near_vec3f(value: vec3f, expected: vec3f) -> bool {
    let margin = abs(expected) * tol;
    return within_vec3f(value, expected - margin, expected + margin);
}

// Returns whether each component of `value` is within `tol` of the matching
// component of `expected`, relative to that component.
fn near_vec4f(value: vec4f, expected: vec4f) -> bool {
    let margin = abs(expected) * tol;
    return within_vec4f(value, expected - margin, expected + margin);
}

// Returns seven samples that are zero on the taps selected by `valid`, except
// for `value` on tap `at`, and `unused` on every other tap.
fn impulse(at: u32, value: f32, valid: u32) -> array<f32, 7> {
    var taps: array<f32, 7>;
    for(var k = 0u; k < 7u; k++) {
        let selected = (valid & (1u << k)) != 0u;
        taps[k] = select(unused, select(0.0, value, k == at), selected);
    }
    return taps;
}

// With every tap selected, an impulse of 64 on tap `k` returns the integer
// weight of tap `k`.
@expects(array<bool, 7>(true, true, true, true, true, true, true))
fn test_binomial7_full_weights_f32() -> array<bool, 7> {
    var result: array<bool, 7>;
    var expected = array<f32, 7>(1.0, 6.0, 15.0, 20.0, 15.0, 6.0, 1.0);
    for(var k = 0u; k < 7u; k++) {
        result[k] = near(binomial7_f32(impulse(k, 64.0, 0x7fu), 0x7fu), expected[k]);
    }
    return result;
}

// Squared tap offsets from the first tap, 0 to 36, give the second moment of
// the weights: 672 / 64.
@expects(true)
fn test_binomial7_full_second_moment_f32() -> bool {
    let samples = array<f32, 7>(0.0, 1.0, 4.0, 9.0, 16.0, 25.0, 36.0);
    return near(binomial7_f32(samples, 0x7fu), 10.5);
}

// At the low edge, taps 0 to 2 are dropped. The remaining weights 20, 15, 6
// and 1 sum to 42, so an impulse of 42 returns each weight.
@expects(vec4<bool>(true))
fn test_binomial7_low_edge_f32() -> vec4<bool> {
    let valid = 0x78u;
    return vec4(
            near(binomial7_f32(impulse(3u, 42.0, valid), valid), 20.0),
            near(binomial7_f32(impulse(4u, 42.0, valid), valid), 15.0),
            near(binomial7_f32(impulse(5u, 42.0, valid), valid), 6.0),
            near(binomial7_f32(impulse(6u, 42.0, valid), valid), 1.0),
        );
}

// At the high edge, taps 4 to 6 are dropped, leaving weights 1, 6, 15 and 20.
@expects(vec4<bool>(true))
fn test_binomial7_high_edge_f32() -> vec4<bool> {
    let valid = 0x0fu;
    return vec4(
            near(binomial7_f32(impulse(0u, 42.0, valid), valid), 1.0),
            near(binomial7_f32(impulse(1u, 42.0, valid), valid), 6.0),
            near(binomial7_f32(impulse(2u, 42.0, valid), valid), 15.0),
            near(binomial7_f32(impulse(3u, 42.0, valid), valid), 20.0),
        );
}

// At the low edge, a ramp of 0 to 3 over the kept taps gives
// (15 + 12 + 3) / 42 = 5 / 7: the result leans
// towards the inside of the row.
@expects(true)
fn test_binomial7_edge_ramp_f32() -> bool {
    let samples = array<f32, 7>(unused, unused, unused, 0.0, 1.0, 2.0, 3.0);
    return near(binomial7_f32(samples, 0x78u), 0.71428573);
}

// A hole at the centre drops weight 20, leaving 44:
// (1 + 12 + 45 + 75 + 36 + 7) / 44 = 4.
@expects(true)
fn test_binomial7_hole_f32() -> bool {
    let samples = array<f32, 7>(1.0, 2.0, 3.0, unused, 5.0, 6.0, 7.0);
    return near(binomial7_f32(samples, 0x77u), 4.0);
}

// A single selected tap returns its own sample, whatever its weight.
@expects(vec2<bool>(true))
fn test_binomial7_single_tap_f32() -> vec2<bool> {
    let centre = array<f32, 7>(unused, unused, unused, 2.5, unused, unused, unused);
    let last = array<f32, 7>(unused, unused, unused, unused, unused, unused, -3.0);
    return vec2(near(binomial7_f32(centre, 0x08u), 2.5), near(binomial7_f32(last, 0x40u), -3.0));
}

// Bits above 6 change nothing: the first call selects only the centre, the
// second every tap.
@expects(vec2<bool>(true))
fn test_binomial7_high_bits_ignored_f32() -> vec2<bool> {
    let samples = array<f32, 7>(0.0, 1.0, 4.0, 9.0, 16.0, 25.0, 36.0);
    return vec2(
            near(binomial7_f32(samples, 0xffffff88u), 9.0),
            near(binomial7_f32(samples, 0xffffffffu), 10.5),
        );
}

// Every nonzero mask keeps a constant unchanged, with `unused` on the
// unselected taps. Returns the number of masks that fail.
@expects(0u)
fn test_binomial7_every_mask_constant_f32() -> u32 {
    var failures = 0u;
    for(var valid = 1u; valid < 128u; valid++) {
        var samples: array<f32, 7>;
        for(var k = 0u; k < 7u; k++) {
            samples[k] = select(unused, 3.0, (valid & (1u << k)) != 0u);
        }
        if !near(binomial7_f32(samples, valid), 3.0) {
            failures++;
        }
    }
    return failures;
}

// Component `j` holds an impulse of 64 on tap `j`, so each component returns
// a different weight of the full filter.
@expects(true)
fn test_binomial7_full_components_vec2f() -> bool {
    var samples: array<vec2f, 7>;
    for(var k = 0u; k < 7u; k++) {
        var tap = vec2f(0.0);
        for(var j = 0u; j < 2u; j++) {
            tap[j] = select(0.0, 64.0, k == j);
        }
        samples[k] = tap;
    }
    let expected = vec2f(1.0, 6.0);
    return near_vec2f(binomial7_vec2f(samples, 0x7fu), expected);
}

// At the low edge, component `j` holds an impulse of 42 on tap `3 + j`, so
// each component returns a different weight. The dropped taps hold `unused`
// in every component.
@expects(true)
fn test_binomial7_low_edge_components_vec2f() -> bool {
    var samples: array<vec2f, 7>;
    for(var k = 0u; k < 7u; k++) {
        var tap = vec2f(0.0);
        for(var j = 0u; j < 2u; j++) {
            tap[j] = select(select(0.0, 42.0, k == 3u + j), unused, k < 3u);
        }
        samples[k] = tap;
    }
    let expected = vec2f(20.0, 15.0);
    return near_vec2f(binomial7_vec2f(samples, 0x78u), expected);
}

// Component `j` holds an impulse of 64 on tap `j`, so each component returns
// a different weight of the full filter.
@expects(true)
fn test_binomial7_full_components_vec3f() -> bool {
    var samples: array<vec3f, 7>;
    for(var k = 0u; k < 7u; k++) {
        var tap = vec3f(0.0);
        for(var j = 0u; j < 3u; j++) {
            tap[j] = select(0.0, 64.0, k == j);
        }
        samples[k] = tap;
    }
    let expected = vec3f(1.0, 6.0, 15.0);
    return near_vec3f(binomial7_vec3f(samples, 0x7fu), expected);
}

// At the low edge, component `j` holds an impulse of 42 on tap `3 + j`, so
// each component returns a different weight. The dropped taps hold `unused`
// in every component.
@expects(true)
fn test_binomial7_low_edge_components_vec3f() -> bool {
    var samples: array<vec3f, 7>;
    for(var k = 0u; k < 7u; k++) {
        var tap = vec3f(0.0);
        for(var j = 0u; j < 3u; j++) {
            tap[j] = select(select(0.0, 42.0, k == 3u + j), unused, k < 3u);
        }
        samples[k] = tap;
    }
    let expected = vec3f(20.0, 15.0, 6.0);
    return near_vec3f(binomial7_vec3f(samples, 0x78u), expected);
}

// Component `j` holds an impulse of 64 on tap `j`, so each component returns
// a different weight of the full filter.
@expects(true)
fn test_binomial7_full_components_vec4f() -> bool {
    var samples: array<vec4f, 7>;
    for(var k = 0u; k < 7u; k++) {
        var tap = vec4f(0.0);
        for(var j = 0u; j < 4u; j++) {
            tap[j] = select(0.0, 64.0, k == j);
        }
        samples[k] = tap;
    }
    let expected = vec4f(1.0, 6.0, 15.0, 20.0);
    return near_vec4f(binomial7_vec4f(samples, 0x7fu), expected);
}

// At the low edge, component `j` holds an impulse of 42 on tap `3 + j`, so
// each component returns a different weight. The dropped taps hold `unused`
// in every component.
@expects(true)
fn test_binomial7_low_edge_components_vec4f() -> bool {
    var samples: array<vec4f, 7>;
    for(var k = 0u; k < 7u; k++) {
        var tap = vec4f(0.0);
        for(var j = 0u; j < 4u; j++) {
            tap[j] = select(select(0.0, 42.0, k == 3u + j), unused, k < 3u);
        }
        samples[k] = tap;
    }
    let expected = vec4f(20.0, 15.0, 6.0, 1.0);
    return near_vec4f(binomial7_vec4f(samples, 0x78u), expected);
}

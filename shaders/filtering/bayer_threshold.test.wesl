// Generated from src/shaders/filtering/bayer_threshold.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::dither::bayer_threshold;

// The 2×2 ranks 0, 2, 3 and 1, each plus 0.5 and divided by 4, for (0, 0),
// (1, 0), (0, 1) and (1, 1).
@expects(vec4f(0.125, 0.625, 0.875, 0.375))
fn test_bayer_threshold_2x2() -> vec4f {
    return vec4f(
            bayer_threshold(vec2u(0u, 0u), 2u),
            bayer_threshold(vec2u(1u, 0u), 2u),
            bayer_threshold(vec2u(0u, 1u), 2u),
            bayer_threshold(vec2u(1u, 1u), 2u),
        );
}

// 4×4 ranks 8 at (1, 0) and 5 at (3, 3), and 8×8 ranks 21 at (7, 7) and the
// largest, 63, at (0, 7).
@expects(vec4f(8.5 / 16.0, 5.5 / 16.0, 21.5 / 64.0, 63.5 / 64.0))
fn test_bayer_threshold_small() -> vec4f {
    return vec4f(
            bayer_threshold(vec2u(1u, 0u), 4u),
            bayer_threshold(vec2u(3u, 3u), 4u),
            bayer_threshold(vec2u(7u, 7u), 8u),
            bayer_threshold(vec2u(0u, 7u), 8u),
        );
}

// At the largest size, 2048, thresholds are odd multiples of 2^-23. Rank 2^21
// at (1, 0) gives just above 0.5. The largest rank, 2^22 - 1 at (0, 2047),
// gives the largest threshold, 1 - 2^-23. Rank 0 at (0, 0), and again at
// (2048, 4096) where the matrix repeats, gives the smallest, 2^-23.
@expects(
    array<f32, 5>(
        4194305.0 / 8388608.0,
        2796203.0 / 8388608.0,
        8388607.0 / 8388608.0,
        1.0 / 8388608.0,
        1.0 / 8388608.0,
    ),
)
fn test_bayer_threshold_2048() -> array<f32, 5> {
    return array<f32, 5>(
            bayer_threshold(vec2u(1u, 0u), 2048u),
            bayer_threshold(vec2u(2047u, 2047u), 2048u),
            bayer_threshold(vec2u(0u, 2047u), 2048u),
            bayer_threshold(vec2u(0u, 0u), 2048u),
            bayer_threshold(vec2u(2048u, 4096u), 2048u),
        );
}

// For every size from 2 to 2048, the smallest threshold is exactly
// `1 / (2 * size * size)` and the largest exactly `1 - 1 / (2 * size * size)`,
// strictly inside (0, 1). Multiplying by the power of two `2 * size * size`
// is exact, so the check needs no division.
@expects(true)
fn test_bayer_threshold_range() -> bool {
    var ok = true;
    for(var size = 2u; size <= 2048u; size *= 2u) {
        let slots = 2u * size * size;
        let smallest = bayer_threshold(vec2u(0u, 0u), size);
        let largest = bayer_threshold(vec2u(0u, size - 1u), size);
        ok = ok && smallest > 0.0 && smallest * f32(slots) == 1.0;
        ok = ok && largest < 1.0 && largest * f32(slots) == f32(slots - 1u);
    }
    return ok;
}

// Returns how many pixels of one 4×4 tile `coverage > threshold` covers.
fn covered_4x4(coverage: f32) -> u32 {
    var covered = 0u;
    for(var i = 0u; i < 16u; i++) {
        covered += u32(coverage > bayer_threshold(vec2u(i % 4u, i / 4u), 4u));
    }
    return covered;
}

// Coverage 0 covers no pixel and 1 every pixel. A quarter covers 4 of 16.
// 0.53125 is 8.5 pixels' worth, a half, which rounds down to 8.
@expects(vec4u(0u, 16u, 4u, 8u))
fn test_bayer_threshold_coverage() -> vec4u {
    return vec4u(covered_4x4(0.0), covered_4x4(1.0), covered_4x4(0.25), covered_4x4(0.53125));
}

// The thresholds of one 8×8 tile sum to exactly 32, an average of 0.5. Every
// partial sum is a multiple of 1/128 below 64, so the additions are exact.
@expects(32.0)
fn test_bayer_threshold_tile_sum() -> f32 {
    var sum = 0.0;
    for(var i = 0u; i < 64u; i++) {
        sum += bayer_threshold(vec2u(i % 8u, i / 8u), 8u);
    }
    return sum;
}

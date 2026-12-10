// Generated from src/shaders/stats/online_stats.test.wesl.j2. Do not edit.
import nibe_gpu::stats::online::{
    OnlineStats_f32,
    online_stats_init_f32,
    online_stats_merge_f32,
    online_stats_population_variance_f32,
    online_stats_push_f32,
    online_stats_sample_variance_f32
};

import nibe_gpu::stats::online::{
    OnlineStats_vec2f,
    online_stats_init_vec2f,
    online_stats_merge_vec2f,
    online_stats_population_variance_vec2f,
    online_stats_push_vec2f,
    online_stats_sample_variance_vec2f
};

import nibe_gpu::stats::online::{
    OnlineStats_vec3f,
    online_stats_init_vec3f,
    online_stats_merge_vec3f,
    online_stats_population_variance_vec3f,
    online_stats_push_vec3f,
    online_stats_sample_variance_vec3f
};

import nibe_gpu::stats::online::{
    OnlineStats_vec4f,
    online_stats_init_vec4f,
    online_stats_merge_vec4f,
    online_stats_population_variance_vec4f,
    online_stats_push_vec4f,
    online_stats_sample_variance_vec4f
};

// Compare results with fixed ranges of `f32` bit patterns, calculated from
// exact rational statistics with a relative allowance for rounding.
// Use 2^-16 for the means and most variances, 2^-12 for the variances of data
// offset by `100`, and 2^-7 for the variances of data offset by `10000`.
// Larger offsets need more allowance because rounding the mean can lose small
// differences between samples. The ranges were also checked with a model that
// allows each operation to round by one ULP (one representable step) in either
// direction, and each division by up to three ULP. These allowances apply only
// to these tests. Comparing
// integer bits avoids additional floating-point arithmetic in the check.

// Returns whether each component of `value` has bits between `lowest` and
// `highest`, including both bounds. Each range must represent values with the
// same sign; order its bounds by bit pattern.
fn bits_within_f32(value: f32, lowest: u32, highest: u32) -> bool {
    let bits = bitcast<u32>(value);
    return (bits >= lowest) & (bits <= highest);
}

// Returns whether each component of `value` has bits between `lowest` and
// `highest`, including both bounds. Each range must represent values with the
// same sign; order its bounds by bit pattern.
fn bits_within_vec2f(value: vec2f, lowest: vec2u, highest: vec2u) -> vec2<bool> {
    let bits = bitcast<vec2u>(value);
    return (bits >= lowest) & (bits <= highest);
}

// Returns whether each component of `value` has bits between `lowest` and
// `highest`, including both bounds. Each range must represent values with the
// same sign; order its bounds by bit pattern.
fn bits_within_vec3f(value: vec3f, lowest: vec3u, highest: vec3u) -> vec3<bool> {
    let bits = bitcast<vec3u>(value);
    return (bits >= lowest) & (bits <= highest);
}

// Returns whether each component of `value` has bits between `lowest` and
// `highest`, including both bounds. Each range must represent values with the
// same sign; order its bounds by bit pattern.
fn bits_within_vec4f(value: vec4f, lowest: vec4u, highest: vec4u) -> vec4<bool> {
    let bits = bitcast<vec4u>(value);
    return (bits >= lowest) & (bits <= highest);
}

// Each dataset has eight samples and fixed accepted ranges for its mean,
// population variance and sample variance. The exact statistics are:
// - `spread`: samples `2, 4, 4, 4, 5, 5, 7, 9`; mean `5`, population variance
//   `4`, sample variance 32/7.
// - `negated`: negate every `spread` sample; mean `-5`, the same variances.
// - `halved`: apply `spread / 2 + 100`; mean `102.5`, population variance `1`,
//   sample variance 8/7.
// - `doubled`: apply `spread * 2 - 3`; mean `7`, population variance `16`,
//   sample variance 128/7.
// - `offset`: apply `spread + 10000`; mean `10005`, the same variances as
//   `spread`. This catches loss of accuracy from subtracting the squared mean
//   from the mean of squares: evaluated in sample order in `f32`, that formula
//   gives `8`, outside the accepted range.

// Give vector components different datasets so the tests can detect results
// assigned to the wrong component.

// Exercise several ways to summarize the same eight samples: push all of
// them in order; merge groups of one and seven or three and five; merge the
// last three with the first five, in that order; merge four two-sample groups
// in a tree; or merge the first six samples and then push the last two.

// Checks that `stats` contains eight samples and that its mean and both
// variances fall within the supplied ranges. Each check has its own result component.

fn check_eight_f32(
    stats: OnlineStats_f32,
    mean_low: u32,
    mean_high: u32,
    pvar_low: u32,
    pvar_high: u32,
    svar_low: u32,
    svar_high: u32,
) -> vec4<bool> {
    return vec4(
            stats.count == 8u,
            all(bits_within_f32(stats.mean, mean_low, mean_high)),
            all(bits_within_f32(online_stats_population_variance_f32(stats), pvar_low, pvar_high)),
            all(bits_within_f32(online_stats_sample_variance_f32(stats), svar_low, svar_high)),
        );
}

// Checks that `stats` contains eight samples and that its mean and both
// variances fall within the supplied ranges. Each check has its own result component.

fn check_eight_vec2f(
    stats: OnlineStats_vec2f,
    mean_low: vec2u,
    mean_high: vec2u,
    pvar_low: vec2u,
    pvar_high: vec2u,
    svar_low: vec2u,
    svar_high: vec2u,
) -> vec4<bool> {
    return vec4(
            stats.count == 8u,
            all(bits_within_vec2f(stats.mean, mean_low, mean_high)),
            all(
                bits_within_vec2f(
                    online_stats_population_variance_vec2f(stats),
                    pvar_low,
                    pvar_high,
                ),
            ),
            all(bits_within_vec2f(online_stats_sample_variance_vec2f(stats), svar_low, svar_high)),
        );
}

// Checks that `stats` contains eight samples and that its mean and both
// variances fall within the supplied ranges. Each check has its own result component.

fn check_eight_vec3f(
    stats: OnlineStats_vec3f,
    mean_low: vec3u,
    mean_high: vec3u,
    pvar_low: vec3u,
    pvar_high: vec3u,
    svar_low: vec3u,
    svar_high: vec3u,
) -> vec4<bool> {
    return vec4(
            stats.count == 8u,
            all(bits_within_vec3f(stats.mean, mean_low, mean_high)),
            all(
                bits_within_vec3f(
                    online_stats_population_variance_vec3f(stats),
                    pvar_low,
                    pvar_high,
                ),
            ),
            all(bits_within_vec3f(online_stats_sample_variance_vec3f(stats), svar_low, svar_high)),
        );
}

// Checks that `stats` contains eight samples and that its mean and both
// variances fall within the supplied ranges. Each check has its own result component.

fn check_eight_vec4f(
    stats: OnlineStats_vec4f,
    mean_low: vec4u,
    mean_high: vec4u,
    pvar_low: vec4u,
    pvar_high: vec4u,
    svar_low: vec4u,
    svar_high: vec4u,
) -> vec4<bool> {
    return vec4(
            stats.count == 8u,
            all(bits_within_vec4f(stats.mean, mean_low, mean_high)),
            all(
                bits_within_vec4f(
                    online_stats_population_variance_vec4f(stats),
                    pvar_low,
                    pvar_high,
                ),
            ),
            all(bits_within_vec4f(online_stats_sample_variance_vec4f(stats), svar_low, svar_high)),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_pushed_spread_f32() -> vec4<bool> {
    let samples = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let stats = online_stats_push_f32(
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(
                                online_stats_push_f32(
                                    online_stats_push_f32(online_stats_init_f32(), samples[0]),
                                    samples[1],
                                ),
                                samples[2],
                            ),
                            samples[3],
                        ),
                        samples[4],
                    ),
                    samples[5],
                ),
                samples[6],
            ),
            samples[7],
        );
    return check_eight_f32(
            stats,
            0x409fff60u,
            0x40a000a0u,
            0x407fff00u,
            0x40800080u,
            0x40924893u,
            0x409249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_1_7_spread_f32() -> vec4<bool> {
    let samples = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let stats = online_stats_merge_f32(
            online_stats_push_f32(online_stats_init_f32(), samples[0]),
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(
                                online_stats_push_f32(
                                    online_stats_push_f32(online_stats_init_f32(), samples[1]),
                                    samples[2],
                                ),
                                samples[3],
                            ),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return check_eight_f32(
            stats,
            0x409fff60u,
            0x40a000a0u,
            0x407fff00u,
            0x40800080u,
            0x40924893u,
            0x409249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_3_5_spread_f32() -> vec4<bool> {
    let samples = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let stats = online_stats_merge_f32(
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(online_stats_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return check_eight_f32(
            stats,
            0x409fff60u,
            0x40a000a0u,
            0x407fff00u,
            0x40800080u,
            0x40924893u,
            0x409249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_5_3_reversed_spread_f32() -> vec4<bool> {
    let samples = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let stats = online_stats_merge_f32(
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(online_stats_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return check_eight_f32(
            stats,
            0x409fff60u,
            0x40a000a0u,
            0x407fff00u,
            0x40800080u,
            0x40924893u,
            0x409249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_tree_spread_f32() -> vec4<bool> {
    let samples = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let stats = online_stats_merge_f32(
            online_stats_merge_f32(
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[0]),
                    samples[1],
                ),
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[2]),
                    samples[3],
                ),
            ),
            online_stats_merge_f32(
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[4]),
                    samples[5],
                ),
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return check_eight_f32(
            stats,
            0x409fff60u,
            0x40a000a0u,
            0x407fff00u,
            0x40800080u,
            0x40924893u,
            0x409249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_pushed_after_merge_spread_f32() -> vec4<bool> {
    let samples = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let stats = online_stats_push_f32(
            online_stats_push_f32(
                online_stats_merge_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(online_stats_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(online_stats_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return check_eight_f32(
            stats,
            0x409fff60u,
            0x40a000a0u,
            0x407fff00u,
            0x40800080u,
            0x40924893u,
            0x409249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_pushed_negated_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-2.0, -4.0, -4.0, -4.0, -5.0, -5.0, -7.0, -9.0);
    let stats = online_stats_push_f32(
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(
                                online_stats_push_f32(
                                    online_stats_push_f32(online_stats_init_f32(), samples[0]),
                                    samples[1],
                                ),
                                samples[2],
                            ),
                            samples[3],
                        ),
                        samples[4],
                    ),
                    samples[5],
                ),
                samples[6],
            ),
            samples[7],
        );
    return check_eight_f32(
            stats,
            0xc09fff60u,
            0xc0a000a0u,
            0x407fff00u,
            0x40800080u,
            0x40924893u,
            0x409249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_1_7_negated_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-2.0, -4.0, -4.0, -4.0, -5.0, -5.0, -7.0, -9.0);
    let stats = online_stats_merge_f32(
            online_stats_push_f32(online_stats_init_f32(), samples[0]),
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(
                                online_stats_push_f32(
                                    online_stats_push_f32(online_stats_init_f32(), samples[1]),
                                    samples[2],
                                ),
                                samples[3],
                            ),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return check_eight_f32(
            stats,
            0xc09fff60u,
            0xc0a000a0u,
            0x407fff00u,
            0x40800080u,
            0x40924893u,
            0x409249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_3_5_negated_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-2.0, -4.0, -4.0, -4.0, -5.0, -5.0, -7.0, -9.0);
    let stats = online_stats_merge_f32(
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(online_stats_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return check_eight_f32(
            stats,
            0xc09fff60u,
            0xc0a000a0u,
            0x407fff00u,
            0x40800080u,
            0x40924893u,
            0x409249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_5_3_reversed_negated_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-2.0, -4.0, -4.0, -4.0, -5.0, -5.0, -7.0, -9.0);
    let stats = online_stats_merge_f32(
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(online_stats_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return check_eight_f32(
            stats,
            0xc09fff60u,
            0xc0a000a0u,
            0x407fff00u,
            0x40800080u,
            0x40924893u,
            0x409249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_tree_negated_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-2.0, -4.0, -4.0, -4.0, -5.0, -5.0, -7.0, -9.0);
    let stats = online_stats_merge_f32(
            online_stats_merge_f32(
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[0]),
                    samples[1],
                ),
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[2]),
                    samples[3],
                ),
            ),
            online_stats_merge_f32(
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[4]),
                    samples[5],
                ),
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return check_eight_f32(
            stats,
            0xc09fff60u,
            0xc0a000a0u,
            0x407fff00u,
            0x40800080u,
            0x40924893u,
            0x409249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_pushed_after_merge_negated_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-2.0, -4.0, -4.0, -4.0, -5.0, -5.0, -7.0, -9.0);
    let stats = online_stats_push_f32(
            online_stats_push_f32(
                online_stats_merge_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(online_stats_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(online_stats_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return check_eight_f32(
            stats,
            0xc09fff60u,
            0xc0a000a0u,
            0x407fff00u,
            0x40800080u,
            0x40924893u,
            0x409249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_pushed_offset_f32() -> vec4<bool> {
    let samples = array<f32, 8>(
            10002.0,
            10004.0,
            10004.0,
            10004.0,
            10005.0,
            10005.0,
            10007.0,
            10009.0,
        );
    let stats = online_stats_push_f32(
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(
                                online_stats_push_f32(
                                    online_stats_push_f32(online_stats_init_f32(), samples[0]),
                                    samples[1],
                                ),
                                samples[2],
                            ),
                            samples[3],
                        ),
                        samples[4],
                    ),
                    samples[5],
                ),
                samples[6],
            ),
            samples[7],
        );
    return check_eight_f32(
            stats,
            0x461c5364u,
            0x461c549cu,
            0x407e0000u,
            0x40810000u,
            0x40912493u,
            0x40936db6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_1_7_offset_f32() -> vec4<bool> {
    let samples = array<f32, 8>(
            10002.0,
            10004.0,
            10004.0,
            10004.0,
            10005.0,
            10005.0,
            10007.0,
            10009.0,
        );
    let stats = online_stats_merge_f32(
            online_stats_push_f32(online_stats_init_f32(), samples[0]),
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(
                                online_stats_push_f32(
                                    online_stats_push_f32(online_stats_init_f32(), samples[1]),
                                    samples[2],
                                ),
                                samples[3],
                            ),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return check_eight_f32(
            stats,
            0x461c5364u,
            0x461c549cu,
            0x407e0000u,
            0x40810000u,
            0x40912493u,
            0x40936db6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_3_5_offset_f32() -> vec4<bool> {
    let samples = array<f32, 8>(
            10002.0,
            10004.0,
            10004.0,
            10004.0,
            10005.0,
            10005.0,
            10007.0,
            10009.0,
        );
    let stats = online_stats_merge_f32(
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(online_stats_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return check_eight_f32(
            stats,
            0x461c5364u,
            0x461c549cu,
            0x407e0000u,
            0x40810000u,
            0x40912493u,
            0x40936db6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_5_3_reversed_offset_f32() -> vec4<bool> {
    let samples = array<f32, 8>(
            10002.0,
            10004.0,
            10004.0,
            10004.0,
            10005.0,
            10005.0,
            10007.0,
            10009.0,
        );
    let stats = online_stats_merge_f32(
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_stats_push_f32(
                online_stats_push_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(online_stats_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return check_eight_f32(
            stats,
            0x461c5364u,
            0x461c549cu,
            0x407e0000u,
            0x40810000u,
            0x40912493u,
            0x40936db6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_tree_offset_f32() -> vec4<bool> {
    let samples = array<f32, 8>(
            10002.0,
            10004.0,
            10004.0,
            10004.0,
            10005.0,
            10005.0,
            10007.0,
            10009.0,
        );
    let stats = online_stats_merge_f32(
            online_stats_merge_f32(
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[0]),
                    samples[1],
                ),
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[2]),
                    samples[3],
                ),
            ),
            online_stats_merge_f32(
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[4]),
                    samples[5],
                ),
                online_stats_push_f32(
                    online_stats_push_f32(online_stats_init_f32(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return check_eight_f32(
            stats,
            0x461c5364u,
            0x461c549cu,
            0x407e0000u,
            0x40810000u,
            0x40912493u,
            0x40936db6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_pushed_after_merge_offset_f32() -> vec4<bool> {
    let samples = array<f32, 8>(
            10002.0,
            10004.0,
            10004.0,
            10004.0,
            10005.0,
            10005.0,
            10007.0,
            10009.0,
        );
    let stats = online_stats_push_f32(
            online_stats_push_f32(
                online_stats_merge_f32(
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(online_stats_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_stats_push_f32(
                        online_stats_push_f32(
                            online_stats_push_f32(online_stats_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return check_eight_f32(
            stats,
            0x461c5364u,
            0x461c549cu,
            0x407e0000u,
            0x40810000u,
            0x40912493u,
            0x40936db6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_pushed_mixed_vec2f() -> vec4<bool> {
    let samples = array<vec2f, 8>(
            vec2f(101.0, 1.0),
            vec2f(102.0, 5.0),
            vec2f(102.0, 5.0),
            vec2f(102.0, 5.0),
            vec2f(102.5, 7.0),
            vec2f(102.5, 7.0),
            vec2f(103.5, 11.0),
            vec2f(104.5, 15.0),
        );
    let stats = online_stats_push_vec2f(
            online_stats_push_vec2f(
                online_stats_push_vec2f(
                    online_stats_push_vec2f(
                        online_stats_push_vec2f(
                            online_stats_push_vec2f(
                                online_stats_push_vec2f(
                                    online_stats_push_vec2f(online_stats_init_vec2f(), samples[0]),
                                    samples[1],
                                ),
                                samples[2],
                            ),
                            samples[3],
                        ),
                        samples[4],
                    ),
                    samples[5],
                ),
                samples[6],
            ),
            samples[7],
        );
    return check_eight_vec2f(
            stats,
            vec2u(0x42ccff33u, 0x40dfff20u),
            vec2u(0x42cd00cdu, 0x40e000e0u),
            vec2u(0x3f7ff000u, 0x417fff00u),
            vec2u(0x3f800800u, 0x41800080u),
            vec2u(0x3f924000u, 0x41924893u),
            vec2u(0x3f925249u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_1_7_mixed_vec2f() -> vec4<bool> {
    let samples = array<vec2f, 8>(
            vec2f(101.0, 1.0),
            vec2f(102.0, 5.0),
            vec2f(102.0, 5.0),
            vec2f(102.0, 5.0),
            vec2f(102.5, 7.0),
            vec2f(102.5, 7.0),
            vec2f(103.5, 11.0),
            vec2f(104.5, 15.0),
        );
    let stats = online_stats_merge_vec2f(
            online_stats_push_vec2f(online_stats_init_vec2f(), samples[0]),
            online_stats_push_vec2f(
                online_stats_push_vec2f(
                    online_stats_push_vec2f(
                        online_stats_push_vec2f(
                            online_stats_push_vec2f(
                                online_stats_push_vec2f(
                                    online_stats_push_vec2f(online_stats_init_vec2f(), samples[1]),
                                    samples[2],
                                ),
                                samples[3],
                            ),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return check_eight_vec2f(
            stats,
            vec2u(0x42ccff33u, 0x40dfff20u),
            vec2u(0x42cd00cdu, 0x40e000e0u),
            vec2u(0x3f7ff000u, 0x417fff00u),
            vec2u(0x3f800800u, 0x41800080u),
            vec2u(0x3f924000u, 0x41924893u),
            vec2u(0x3f925249u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_3_5_mixed_vec2f() -> vec4<bool> {
    let samples = array<vec2f, 8>(
            vec2f(101.0, 1.0),
            vec2f(102.0, 5.0),
            vec2f(102.0, 5.0),
            vec2f(102.0, 5.0),
            vec2f(102.5, 7.0),
            vec2f(102.5, 7.0),
            vec2f(103.5, 11.0),
            vec2f(104.5, 15.0),
        );
    let stats = online_stats_merge_vec2f(
            online_stats_push_vec2f(
                online_stats_push_vec2f(
                    online_stats_push_vec2f(online_stats_init_vec2f(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_stats_push_vec2f(
                online_stats_push_vec2f(
                    online_stats_push_vec2f(
                        online_stats_push_vec2f(
                            online_stats_push_vec2f(online_stats_init_vec2f(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return check_eight_vec2f(
            stats,
            vec2u(0x42ccff33u, 0x40dfff20u),
            vec2u(0x42cd00cdu, 0x40e000e0u),
            vec2u(0x3f7ff000u, 0x417fff00u),
            vec2u(0x3f800800u, 0x41800080u),
            vec2u(0x3f924000u, 0x41924893u),
            vec2u(0x3f925249u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_5_3_reversed_mixed_vec2f() -> vec4<bool> {
    let samples = array<vec2f, 8>(
            vec2f(101.0, 1.0),
            vec2f(102.0, 5.0),
            vec2f(102.0, 5.0),
            vec2f(102.0, 5.0),
            vec2f(102.5, 7.0),
            vec2f(102.5, 7.0),
            vec2f(103.5, 11.0),
            vec2f(104.5, 15.0),
        );
    let stats = online_stats_merge_vec2f(
            online_stats_push_vec2f(
                online_stats_push_vec2f(
                    online_stats_push_vec2f(online_stats_init_vec2f(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_stats_push_vec2f(
                online_stats_push_vec2f(
                    online_stats_push_vec2f(
                        online_stats_push_vec2f(
                            online_stats_push_vec2f(online_stats_init_vec2f(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return check_eight_vec2f(
            stats,
            vec2u(0x42ccff33u, 0x40dfff20u),
            vec2u(0x42cd00cdu, 0x40e000e0u),
            vec2u(0x3f7ff000u, 0x417fff00u),
            vec2u(0x3f800800u, 0x41800080u),
            vec2u(0x3f924000u, 0x41924893u),
            vec2u(0x3f925249u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_tree_mixed_vec2f() -> vec4<bool> {
    let samples = array<vec2f, 8>(
            vec2f(101.0, 1.0),
            vec2f(102.0, 5.0),
            vec2f(102.0, 5.0),
            vec2f(102.0, 5.0),
            vec2f(102.5, 7.0),
            vec2f(102.5, 7.0),
            vec2f(103.5, 11.0),
            vec2f(104.5, 15.0),
        );
    let stats = online_stats_merge_vec2f(
            online_stats_merge_vec2f(
                online_stats_push_vec2f(
                    online_stats_push_vec2f(online_stats_init_vec2f(), samples[0]),
                    samples[1],
                ),
                online_stats_push_vec2f(
                    online_stats_push_vec2f(online_stats_init_vec2f(), samples[2]),
                    samples[3],
                ),
            ),
            online_stats_merge_vec2f(
                online_stats_push_vec2f(
                    online_stats_push_vec2f(online_stats_init_vec2f(), samples[4]),
                    samples[5],
                ),
                online_stats_push_vec2f(
                    online_stats_push_vec2f(online_stats_init_vec2f(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return check_eight_vec2f(
            stats,
            vec2u(0x42ccff33u, 0x40dfff20u),
            vec2u(0x42cd00cdu, 0x40e000e0u),
            vec2u(0x3f7ff000u, 0x417fff00u),
            vec2u(0x3f800800u, 0x41800080u),
            vec2u(0x3f924000u, 0x41924893u),
            vec2u(0x3f925249u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_pushed_after_merge_mixed_vec2f() -> vec4<bool> {
    let samples = array<vec2f, 8>(
            vec2f(101.0, 1.0),
            vec2f(102.0, 5.0),
            vec2f(102.0, 5.0),
            vec2f(102.0, 5.0),
            vec2f(102.5, 7.0),
            vec2f(102.5, 7.0),
            vec2f(103.5, 11.0),
            vec2f(104.5, 15.0),
        );
    let stats = online_stats_push_vec2f(
            online_stats_push_vec2f(
                online_stats_merge_vec2f(
                    online_stats_push_vec2f(
                        online_stats_push_vec2f(
                            online_stats_push_vec2f(online_stats_init_vec2f(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_stats_push_vec2f(
                        online_stats_push_vec2f(
                            online_stats_push_vec2f(online_stats_init_vec2f(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return check_eight_vec2f(
            stats,
            vec2u(0x42ccff33u, 0x40dfff20u),
            vec2u(0x42cd00cdu, 0x40e000e0u),
            vec2u(0x3f7ff000u, 0x417fff00u),
            vec2u(0x3f800800u, 0x41800080u),
            vec2u(0x3f924000u, 0x41924893u),
            vec2u(0x3f925249u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_pushed_mixed_vec3f() -> vec4<bool> {
    let samples = array<vec3f, 8>(
            vec3f(10002.0, -2.0, 1.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10005.0, -5.0, 7.0),
            vec3f(10005.0, -5.0, 7.0),
            vec3f(10007.0, -7.0, 11.0),
            vec3f(10009.0, -9.0, 15.0),
        );
    let stats = online_stats_push_vec3f(
            online_stats_push_vec3f(
                online_stats_push_vec3f(
                    online_stats_push_vec3f(
                        online_stats_push_vec3f(
                            online_stats_push_vec3f(
                                online_stats_push_vec3f(
                                    online_stats_push_vec3f(online_stats_init_vec3f(), samples[0]),
                                    samples[1],
                                ),
                                samples[2],
                            ),
                            samples[3],
                        ),
                        samples[4],
                    ),
                    samples[5],
                ),
                samples[6],
            ),
            samples[7],
        );
    return check_eight_vec3f(
            stats,
            vec3u(0x461c5364u, 0xc09fff60u, 0x40dfff20u),
            vec3u(0x461c549cu, 0xc0a000a0u, 0x40e000e0u),
            vec3u(0x407e0000u, 0x407fff00u, 0x417fff00u),
            vec3u(0x40810000u, 0x40800080u, 0x41800080u),
            vec3u(0x40912493u, 0x40924893u, 0x41924893u),
            vec3u(0x40936db6u, 0x409249b6u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_1_7_mixed_vec3f() -> vec4<bool> {
    let samples = array<vec3f, 8>(
            vec3f(10002.0, -2.0, 1.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10005.0, -5.0, 7.0),
            vec3f(10005.0, -5.0, 7.0),
            vec3f(10007.0, -7.0, 11.0),
            vec3f(10009.0, -9.0, 15.0),
        );
    let stats = online_stats_merge_vec3f(
            online_stats_push_vec3f(online_stats_init_vec3f(), samples[0]),
            online_stats_push_vec3f(
                online_stats_push_vec3f(
                    online_stats_push_vec3f(
                        online_stats_push_vec3f(
                            online_stats_push_vec3f(
                                online_stats_push_vec3f(
                                    online_stats_push_vec3f(online_stats_init_vec3f(), samples[1]),
                                    samples[2],
                                ),
                                samples[3],
                            ),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return check_eight_vec3f(
            stats,
            vec3u(0x461c5364u, 0xc09fff60u, 0x40dfff20u),
            vec3u(0x461c549cu, 0xc0a000a0u, 0x40e000e0u),
            vec3u(0x407e0000u, 0x407fff00u, 0x417fff00u),
            vec3u(0x40810000u, 0x40800080u, 0x41800080u),
            vec3u(0x40912493u, 0x40924893u, 0x41924893u),
            vec3u(0x40936db6u, 0x409249b6u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_3_5_mixed_vec3f() -> vec4<bool> {
    let samples = array<vec3f, 8>(
            vec3f(10002.0, -2.0, 1.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10005.0, -5.0, 7.0),
            vec3f(10005.0, -5.0, 7.0),
            vec3f(10007.0, -7.0, 11.0),
            vec3f(10009.0, -9.0, 15.0),
        );
    let stats = online_stats_merge_vec3f(
            online_stats_push_vec3f(
                online_stats_push_vec3f(
                    online_stats_push_vec3f(online_stats_init_vec3f(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_stats_push_vec3f(
                online_stats_push_vec3f(
                    online_stats_push_vec3f(
                        online_stats_push_vec3f(
                            online_stats_push_vec3f(online_stats_init_vec3f(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return check_eight_vec3f(
            stats,
            vec3u(0x461c5364u, 0xc09fff60u, 0x40dfff20u),
            vec3u(0x461c549cu, 0xc0a000a0u, 0x40e000e0u),
            vec3u(0x407e0000u, 0x407fff00u, 0x417fff00u),
            vec3u(0x40810000u, 0x40800080u, 0x41800080u),
            vec3u(0x40912493u, 0x40924893u, 0x41924893u),
            vec3u(0x40936db6u, 0x409249b6u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_5_3_reversed_mixed_vec3f() -> vec4<bool> {
    let samples = array<vec3f, 8>(
            vec3f(10002.0, -2.0, 1.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10005.0, -5.0, 7.0),
            vec3f(10005.0, -5.0, 7.0),
            vec3f(10007.0, -7.0, 11.0),
            vec3f(10009.0, -9.0, 15.0),
        );
    let stats = online_stats_merge_vec3f(
            online_stats_push_vec3f(
                online_stats_push_vec3f(
                    online_stats_push_vec3f(online_stats_init_vec3f(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_stats_push_vec3f(
                online_stats_push_vec3f(
                    online_stats_push_vec3f(
                        online_stats_push_vec3f(
                            online_stats_push_vec3f(online_stats_init_vec3f(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return check_eight_vec3f(
            stats,
            vec3u(0x461c5364u, 0xc09fff60u, 0x40dfff20u),
            vec3u(0x461c549cu, 0xc0a000a0u, 0x40e000e0u),
            vec3u(0x407e0000u, 0x407fff00u, 0x417fff00u),
            vec3u(0x40810000u, 0x40800080u, 0x41800080u),
            vec3u(0x40912493u, 0x40924893u, 0x41924893u),
            vec3u(0x40936db6u, 0x409249b6u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_tree_mixed_vec3f() -> vec4<bool> {
    let samples = array<vec3f, 8>(
            vec3f(10002.0, -2.0, 1.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10005.0, -5.0, 7.0),
            vec3f(10005.0, -5.0, 7.0),
            vec3f(10007.0, -7.0, 11.0),
            vec3f(10009.0, -9.0, 15.0),
        );
    let stats = online_stats_merge_vec3f(
            online_stats_merge_vec3f(
                online_stats_push_vec3f(
                    online_stats_push_vec3f(online_stats_init_vec3f(), samples[0]),
                    samples[1],
                ),
                online_stats_push_vec3f(
                    online_stats_push_vec3f(online_stats_init_vec3f(), samples[2]),
                    samples[3],
                ),
            ),
            online_stats_merge_vec3f(
                online_stats_push_vec3f(
                    online_stats_push_vec3f(online_stats_init_vec3f(), samples[4]),
                    samples[5],
                ),
                online_stats_push_vec3f(
                    online_stats_push_vec3f(online_stats_init_vec3f(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return check_eight_vec3f(
            stats,
            vec3u(0x461c5364u, 0xc09fff60u, 0x40dfff20u),
            vec3u(0x461c549cu, 0xc0a000a0u, 0x40e000e0u),
            vec3u(0x407e0000u, 0x407fff00u, 0x417fff00u),
            vec3u(0x40810000u, 0x40800080u, 0x41800080u),
            vec3u(0x40912493u, 0x40924893u, 0x41924893u),
            vec3u(0x40936db6u, 0x409249b6u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_pushed_after_merge_mixed_vec3f() -> vec4<bool> {
    let samples = array<vec3f, 8>(
            vec3f(10002.0, -2.0, 1.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10004.0, -4.0, 5.0),
            vec3f(10005.0, -5.0, 7.0),
            vec3f(10005.0, -5.0, 7.0),
            vec3f(10007.0, -7.0, 11.0),
            vec3f(10009.0, -9.0, 15.0),
        );
    let stats = online_stats_push_vec3f(
            online_stats_push_vec3f(
                online_stats_merge_vec3f(
                    online_stats_push_vec3f(
                        online_stats_push_vec3f(
                            online_stats_push_vec3f(online_stats_init_vec3f(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_stats_push_vec3f(
                        online_stats_push_vec3f(
                            online_stats_push_vec3f(online_stats_init_vec3f(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return check_eight_vec3f(
            stats,
            vec3u(0x461c5364u, 0xc09fff60u, 0x40dfff20u),
            vec3u(0x461c549cu, 0xc0a000a0u, 0x40e000e0u),
            vec3u(0x407e0000u, 0x407fff00u, 0x417fff00u),
            vec3u(0x40810000u, 0x40800080u, 0x41800080u),
            vec3u(0x40912493u, 0x40924893u, 0x41924893u),
            vec3u(0x40936db6u, 0x409249b6u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_pushed_mixed_vec4f() -> vec4<bool> {
    let samples = array<vec4f, 8>(
            vec4f(2.0, -2.0, 101.0, 1.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(5.0, -5.0, 102.5, 7.0),
            vec4f(5.0, -5.0, 102.5, 7.0),
            vec4f(7.0, -7.0, 103.5, 11.0),
            vec4f(9.0, -9.0, 104.5, 15.0),
        );
    let stats = online_stats_push_vec4f(
            online_stats_push_vec4f(
                online_stats_push_vec4f(
                    online_stats_push_vec4f(
                        online_stats_push_vec4f(
                            online_stats_push_vec4f(
                                online_stats_push_vec4f(
                                    online_stats_push_vec4f(online_stats_init_vec4f(), samples[0]),
                                    samples[1],
                                ),
                                samples[2],
                            ),
                            samples[3],
                        ),
                        samples[4],
                    ),
                    samples[5],
                ),
                samples[6],
            ),
            samples[7],
        );
    return check_eight_vec4f(
            stats,
            vec4u(0x409fff60u, 0xc09fff60u, 0x42ccff33u, 0x40dfff20u),
            vec4u(0x40a000a0u, 0xc0a000a0u, 0x42cd00cdu, 0x40e000e0u),
            vec4u(0x407fff00u, 0x407fff00u, 0x3f7ff000u, 0x417fff00u),
            vec4u(0x40800080u, 0x40800080u, 0x3f800800u, 0x41800080u),
            vec4u(0x40924893u, 0x40924893u, 0x3f924000u, 0x41924893u),
            vec4u(0x409249b6u, 0x409249b6u, 0x3f925249u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_1_7_mixed_vec4f() -> vec4<bool> {
    let samples = array<vec4f, 8>(
            vec4f(2.0, -2.0, 101.0, 1.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(5.0, -5.0, 102.5, 7.0),
            vec4f(5.0, -5.0, 102.5, 7.0),
            vec4f(7.0, -7.0, 103.5, 11.0),
            vec4f(9.0, -9.0, 104.5, 15.0),
        );
    let stats = online_stats_merge_vec4f(
            online_stats_push_vec4f(online_stats_init_vec4f(), samples[0]),
            online_stats_push_vec4f(
                online_stats_push_vec4f(
                    online_stats_push_vec4f(
                        online_stats_push_vec4f(
                            online_stats_push_vec4f(
                                online_stats_push_vec4f(
                                    online_stats_push_vec4f(online_stats_init_vec4f(), samples[1]),
                                    samples[2],
                                ),
                                samples[3],
                            ),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return check_eight_vec4f(
            stats,
            vec4u(0x409fff60u, 0xc09fff60u, 0x42ccff33u, 0x40dfff20u),
            vec4u(0x40a000a0u, 0xc0a000a0u, 0x42cd00cdu, 0x40e000e0u),
            vec4u(0x407fff00u, 0x407fff00u, 0x3f7ff000u, 0x417fff00u),
            vec4u(0x40800080u, 0x40800080u, 0x3f800800u, 0x41800080u),
            vec4u(0x40924893u, 0x40924893u, 0x3f924000u, 0x41924893u),
            vec4u(0x409249b6u, 0x409249b6u, 0x3f925249u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_3_5_mixed_vec4f() -> vec4<bool> {
    let samples = array<vec4f, 8>(
            vec4f(2.0, -2.0, 101.0, 1.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(5.0, -5.0, 102.5, 7.0),
            vec4f(5.0, -5.0, 102.5, 7.0),
            vec4f(7.0, -7.0, 103.5, 11.0),
            vec4f(9.0, -9.0, 104.5, 15.0),
        );
    let stats = online_stats_merge_vec4f(
            online_stats_push_vec4f(
                online_stats_push_vec4f(
                    online_stats_push_vec4f(online_stats_init_vec4f(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_stats_push_vec4f(
                online_stats_push_vec4f(
                    online_stats_push_vec4f(
                        online_stats_push_vec4f(
                            online_stats_push_vec4f(online_stats_init_vec4f(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return check_eight_vec4f(
            stats,
            vec4u(0x409fff60u, 0xc09fff60u, 0x42ccff33u, 0x40dfff20u),
            vec4u(0x40a000a0u, 0xc0a000a0u, 0x42cd00cdu, 0x40e000e0u),
            vec4u(0x407fff00u, 0x407fff00u, 0x3f7ff000u, 0x417fff00u),
            vec4u(0x40800080u, 0x40800080u, 0x3f800800u, 0x41800080u),
            vec4u(0x40924893u, 0x40924893u, 0x3f924000u, 0x41924893u),
            vec4u(0x409249b6u, 0x409249b6u, 0x3f925249u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_5_3_reversed_mixed_vec4f() -> vec4<bool> {
    let samples = array<vec4f, 8>(
            vec4f(2.0, -2.0, 101.0, 1.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(5.0, -5.0, 102.5, 7.0),
            vec4f(5.0, -5.0, 102.5, 7.0),
            vec4f(7.0, -7.0, 103.5, 11.0),
            vec4f(9.0, -9.0, 104.5, 15.0),
        );
    let stats = online_stats_merge_vec4f(
            online_stats_push_vec4f(
                online_stats_push_vec4f(
                    online_stats_push_vec4f(online_stats_init_vec4f(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_stats_push_vec4f(
                online_stats_push_vec4f(
                    online_stats_push_vec4f(
                        online_stats_push_vec4f(
                            online_stats_push_vec4f(online_stats_init_vec4f(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return check_eight_vec4f(
            stats,
            vec4u(0x409fff60u, 0xc09fff60u, 0x42ccff33u, 0x40dfff20u),
            vec4u(0x40a000a0u, 0xc0a000a0u, 0x42cd00cdu, 0x40e000e0u),
            vec4u(0x407fff00u, 0x407fff00u, 0x3f7ff000u, 0x417fff00u),
            vec4u(0x40800080u, 0x40800080u, 0x3f800800u, 0x41800080u),
            vec4u(0x40924893u, 0x40924893u, 0x3f924000u, 0x41924893u),
            vec4u(0x409249b6u, 0x409249b6u, 0x3f925249u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_merged_tree_mixed_vec4f() -> vec4<bool> {
    let samples = array<vec4f, 8>(
            vec4f(2.0, -2.0, 101.0, 1.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(5.0, -5.0, 102.5, 7.0),
            vec4f(5.0, -5.0, 102.5, 7.0),
            vec4f(7.0, -7.0, 103.5, 11.0),
            vec4f(9.0, -9.0, 104.5, 15.0),
        );
    let stats = online_stats_merge_vec4f(
            online_stats_merge_vec4f(
                online_stats_push_vec4f(
                    online_stats_push_vec4f(online_stats_init_vec4f(), samples[0]),
                    samples[1],
                ),
                online_stats_push_vec4f(
                    online_stats_push_vec4f(online_stats_init_vec4f(), samples[2]),
                    samples[3],
                ),
            ),
            online_stats_merge_vec4f(
                online_stats_push_vec4f(
                    online_stats_push_vec4f(online_stats_init_vec4f(), samples[4]),
                    samples[5],
                ),
                online_stats_push_vec4f(
                    online_stats_push_vec4f(online_stats_init_vec4f(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return check_eight_vec4f(
            stats,
            vec4u(0x409fff60u, 0xc09fff60u, 0x42ccff33u, 0x40dfff20u),
            vec4u(0x40a000a0u, 0xc0a000a0u, 0x42cd00cdu, 0x40e000e0u),
            vec4u(0x407fff00u, 0x407fff00u, 0x3f7ff000u, 0x417fff00u),
            vec4u(0x40800080u, 0x40800080u, 0x3f800800u, 0x41800080u),
            vec4u(0x40924893u, 0x40924893u, 0x3f924000u, 0x41924893u),
            vec4u(0x409249b6u, 0x409249b6u, 0x3f925249u, 0x419249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_stats_pushed_after_merge_mixed_vec4f() -> vec4<bool> {
    let samples = array<vec4f, 8>(
            vec4f(2.0, -2.0, 101.0, 1.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(4.0, -4.0, 102.0, 5.0),
            vec4f(5.0, -5.0, 102.5, 7.0),
            vec4f(5.0, -5.0, 102.5, 7.0),
            vec4f(7.0, -7.0, 103.5, 11.0),
            vec4f(9.0, -9.0, 104.5, 15.0),
        );
    let stats = online_stats_push_vec4f(
            online_stats_push_vec4f(
                online_stats_merge_vec4f(
                    online_stats_push_vec4f(
                        online_stats_push_vec4f(
                            online_stats_push_vec4f(online_stats_init_vec4f(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_stats_push_vec4f(
                        online_stats_push_vec4f(
                            online_stats_push_vec4f(online_stats_init_vec4f(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return check_eight_vec4f(
            stats,
            vec4u(0x409fff60u, 0xc09fff60u, 0x42ccff33u, 0x40dfff20u),
            vec4u(0x40a000a0u, 0xc0a000a0u, 0x42cd00cdu, 0x40e000e0u),
            vec4u(0x407fff00u, 0x407fff00u, 0x3f7ff000u, 0x417fff00u),
            vec4u(0x40800080u, 0x40800080u, 0x3f800800u, 0x41800080u),
            vec4u(0x40924893u, 0x40924893u, 0x3f924000u, 0x41924893u),
            vec4u(0x409249b6u, 0x409249b6u, 0x3f925249u, 0x419249b6u),
        );
}

// Reproduces the example in the `nibe_gpu::stats::online` module introduction
// so its results are tested alongside the library.
fn module_example_summarize() -> vec2f {
    var first = online_stats_init_f32();
    first = online_stats_push_f32(first, 1.0);
    first = online_stats_push_f32(first, 3.0);

    var second = online_stats_init_f32();
    second = online_stats_push_f32(second, 5.0);
    second = online_stats_push_f32(second, 7.0);

    // The combined samples have mean `4` and population variance `5`, up to rounding.
    let total = online_stats_merge_f32(first, second);
    return vec2f(total.mean, online_stats_population_variance_f32(total));
}

// Check the example against mean `4` and population variance `5`, allowing
// a relative difference of 2^-16 for each result.
@expects(vec2<bool>(true))
fn test_online_stats_module_example() -> vec2<bool> {
    let result = module_example_summarize();
    return vec2(
            bits_within_f32(result.x, 0x407fff00u, 0x40800080u),
            bits_within_f32(result.y, 0x409fff60u, 0x40a000a0u),
        );
}

// For samples `1` and `3`, check mean `2`, population variance `1` and sample
// variance `2`. The sample variance uses a divisor of `count - 1`, which is one.
@expects(vec3<bool>(true))
fn test_online_stats_two_samples_f32() -> vec3<bool> {
    let stats = online_stats_push_f32(online_stats_push_f32(online_stats_init_f32(), 1.0), 3.0);
    return vec3(
            bits_within_f32(stats.mean, 0x3fffff00u, 0x40000080u),
            bits_within_f32(online_stats_population_variance_f32(stats), 0x3f7fff00u, 0x3f800080u),
            bits_within_f32(online_stats_sample_variance_f32(stats), 0x3fffff00u, 0x40000080u),
        );
}

// After the first sample, the mean must equal that sample and both variance
// functions must return zero.
@expects(vec4<bool>(true))
fn test_online_stats_single_sample_f32() -> vec4<bool> {
    let stats = online_stats_push_f32(online_stats_init_f32(), -3.5);
    return vec4(
            stats.count == 1u,
            all(stats.mean == -3.5),
            all(online_stats_population_variance_f32(stats) == 0.0),
            all(online_stats_sample_variance_f32(stats) == 0.0),
        );
}

// An empty summary must return zero from both variance functions.
@expects(vec2<bool>(true))
fn test_online_stats_empty_variances_f32() -> vec2<bool> {
    let stats = online_stats_init_f32();
    return vec2(
            all(online_stats_population_variance_f32(stats) == 0.0),
            all(online_stats_sample_variance_f32(stats) == 0.0),
        );
}

// With fewer than two samples, both variance functions must return zero even
// if `m2` is nonzero.
@expects(vec4<bool>(true))
fn test_online_stats_small_count_ignores_m2_f32() -> vec4<bool> {
    let empty = OnlineStats_f32(0u, 2.5, 6.0);
    let single = OnlineStats_f32(1u, 2.5, 6.0);
    return vec4(
            all(online_stats_population_variance_f32(empty) == 0.0),
            all(online_stats_sample_variance_f32(empty) == 0.0),
            all(online_stats_population_variance_f32(single) == 0.0),
            all(online_stats_sample_variance_f32(single) == 0.0),
        );
}

// Adding the first sample must replace any leftover fields in a summary whose
// `count` is zero.
@expects(vec3<bool>(true))
fn test_online_stats_push_ignores_empty_fields_f32() -> vec3<bool> {
    let empty = OnlineStats_f32(0u, 2.5, 6.0);
    let stats = online_stats_push_f32(empty, -3.5);
    return vec3(stats.count == 1u, all(stats.mean == -3.5), all(stats.m2 == 0.0));
}

// An empty summary on either side of a merge must leave the other summary
// unchanged, even if the empty summary has nonzero fields.
@expects(vec4<bool>(true))
fn test_online_stats_merge_empty_side_f32() -> vec4<bool> {
    let full = OnlineStats_f32(3u, 2.5, 6.0);
    let empty = online_stats_init_f32();
    let stale = OnlineStats_f32(0u, -3.5, 6.0);
    let left = online_stats_merge_f32(empty, full);
    let right = online_stats_merge_f32(full, stale);
    return vec4(
            left.count == 3u && right.count == 3u,
            all(left.mean == 2.5) && all(right.mean == 2.5),
            all(left.m2 == 6.0),
            all(right.m2 == 6.0),
        );
}

// Merging two empty summaries must leave `count` zero. The next push must
// start a fresh summary, ignoring any leftover fields.
@expects(vec3<bool>(true))
fn test_online_stats_merge_both_empty_f32() -> vec3<bool> {
    let empty = online_stats_init_f32();
    let stale = OnlineStats_f32(0u, 2.5, 6.0);
    let merged = online_stats_merge_f32(empty, stale);
    let stats = online_stats_push_f32(merged, -3.5);
    return vec3(
            merged.count == 0u,
            stats.count == 1u,
            all(stats.mean == -3.5) && all(stats.m2 == 0.0),
        );
}

// After the first sample, the mean must equal that sample and both variance
// functions must return zero.
@expects(vec4<bool>(true))
fn test_online_stats_single_sample_vec2f() -> vec4<bool> {
    let stats = online_stats_push_vec2f(online_stats_init_vec2f(), vec2f(-3.5, 0.75));
    return vec4(
            stats.count == 1u,
            all(stats.mean == vec2f(-3.5, 0.75)),
            all(online_stats_population_variance_vec2f(stats) == vec2f(0.0)),
            all(online_stats_sample_variance_vec2f(stats) == vec2f(0.0)),
        );
}

// An empty summary must return zero from both variance functions.
@expects(vec2<bool>(true))
fn test_online_stats_empty_variances_vec2f() -> vec2<bool> {
    let stats = online_stats_init_vec2f();
    return vec2(
            all(online_stats_population_variance_vec2f(stats) == vec2f(0.0)),
            all(online_stats_sample_variance_vec2f(stats) == vec2f(0.0)),
        );
}

// With fewer than two samples, both variance functions must return zero even
// if `m2` is nonzero.
@expects(vec4<bool>(true))
fn test_online_stats_small_count_ignores_m2_vec2f() -> vec4<bool> {
    let empty = OnlineStats_vec2f(0u, vec2f(2.5, -6.0), vec2f(6.0, 0.25));
    let single = OnlineStats_vec2f(1u, vec2f(2.5, -6.0), vec2f(6.0, 0.25));
    return vec4(
            all(online_stats_population_variance_vec2f(empty) == vec2f(0.0)),
            all(online_stats_sample_variance_vec2f(empty) == vec2f(0.0)),
            all(online_stats_population_variance_vec2f(single) == vec2f(0.0)),
            all(online_stats_sample_variance_vec2f(single) == vec2f(0.0)),
        );
}

// Adding the first sample must replace any leftover fields in a summary whose
// `count` is zero.
@expects(vec3<bool>(true))
fn test_online_stats_push_ignores_empty_fields_vec2f() -> vec3<bool> {
    let empty = OnlineStats_vec2f(0u, vec2f(2.5, -6.0), vec2f(6.0, 0.25));
    let stats = online_stats_push_vec2f(empty, vec2f(-3.5, 0.75));
    return vec3(
            stats.count == 1u,
            all(stats.mean == vec2f(-3.5, 0.75)),
            all(stats.m2 == vec2f(0.0)),
        );
}

// An empty summary on either side of a merge must leave the other summary
// unchanged, even if the empty summary has nonzero fields.
@expects(vec4<bool>(true))
fn test_online_stats_merge_empty_side_vec2f() -> vec4<bool> {
    let full = OnlineStats_vec2f(3u, vec2f(2.5, -6.0), vec2f(6.0, 0.25));
    let empty = online_stats_init_vec2f();
    let stale = OnlineStats_vec2f(0u, vec2f(-3.5, 0.75), vec2f(6.0, 0.25));
    let left = online_stats_merge_vec2f(empty, full);
    let right = online_stats_merge_vec2f(full, stale);
    return vec4(
            left.count == 3u && right.count == 3u,
            all(left.mean == vec2f(2.5, -6.0)) && all(right.mean == vec2f(2.5, -6.0)),
            all(left.m2 == vec2f(6.0, 0.25)),
            all(right.m2 == vec2f(6.0, 0.25)),
        );
}

// Merging two empty summaries must leave `count` zero. The next push must
// start a fresh summary, ignoring any leftover fields.
@expects(vec3<bool>(true))
fn test_online_stats_merge_both_empty_vec2f() -> vec3<bool> {
    let empty = online_stats_init_vec2f();
    let stale = OnlineStats_vec2f(0u, vec2f(2.5, -6.0), vec2f(6.0, 0.25));
    let merged = online_stats_merge_vec2f(empty, stale);
    let stats = online_stats_push_vec2f(merged, vec2f(-3.5, 0.75));
    return vec3(
            merged.count == 0u,
            stats.count == 1u,
            all(stats.mean == vec2f(-3.5, 0.75)) && all(stats.m2 == vec2f(0.0)),
        );
}

// After the first sample, the mean must equal that sample and both variance
// functions must return zero.
@expects(vec4<bool>(true))
fn test_online_stats_single_sample_vec3f() -> vec4<bool> {
    let stats = online_stats_push_vec3f(online_stats_init_vec3f(), vec3f(-3.5, 0.75, 1024.25));
    return vec4(
            stats.count == 1u,
            all(stats.mean == vec3f(-3.5, 0.75, 1024.25)),
            all(online_stats_population_variance_vec3f(stats) == vec3f(0.0)),
            all(online_stats_sample_variance_vec3f(stats) == vec3f(0.0)),
        );
}

// An empty summary must return zero from both variance functions.
@expects(vec2<bool>(true))
fn test_online_stats_empty_variances_vec3f() -> vec2<bool> {
    let stats = online_stats_init_vec3f();
    return vec2(
            all(online_stats_population_variance_vec3f(stats) == vec3f(0.0)),
            all(online_stats_sample_variance_vec3f(stats) == vec3f(0.0)),
        );
}

// With fewer than two samples, both variance functions must return zero even
// if `m2` is nonzero.
@expects(vec4<bool>(true))
fn test_online_stats_small_count_ignores_m2_vec3f() -> vec4<bool> {
    let empty = OnlineStats_vec3f(0u, vec3f(2.5, -6.0, 0.5), vec3f(6.0, 0.25, 12.0));
    let single = OnlineStats_vec3f(1u, vec3f(2.5, -6.0, 0.5), vec3f(6.0, 0.25, 12.0));
    return vec4(
            all(online_stats_population_variance_vec3f(empty) == vec3f(0.0)),
            all(online_stats_sample_variance_vec3f(empty) == vec3f(0.0)),
            all(online_stats_population_variance_vec3f(single) == vec3f(0.0)),
            all(online_stats_sample_variance_vec3f(single) == vec3f(0.0)),
        );
}

// Adding the first sample must replace any leftover fields in a summary whose
// `count` is zero.
@expects(vec3<bool>(true))
fn test_online_stats_push_ignores_empty_fields_vec3f() -> vec3<bool> {
    let empty = OnlineStats_vec3f(0u, vec3f(2.5, -6.0, 0.5), vec3f(6.0, 0.25, 12.0));
    let stats = online_stats_push_vec3f(empty, vec3f(-3.5, 0.75, 1024.25));
    return vec3(
            stats.count == 1u,
            all(stats.mean == vec3f(-3.5, 0.75, 1024.25)),
            all(stats.m2 == vec3f(0.0)),
        );
}

// An empty summary on either side of a merge must leave the other summary
// unchanged, even if the empty summary has nonzero fields.
@expects(vec4<bool>(true))
fn test_online_stats_merge_empty_side_vec3f() -> vec4<bool> {
    let full = OnlineStats_vec3f(3u, vec3f(2.5, -6.0, 0.5), vec3f(6.0, 0.25, 12.0));
    let empty = online_stats_init_vec3f();
    let stale = OnlineStats_vec3f(0u, vec3f(-3.5, 0.75, 1024.25), vec3f(6.0, 0.25, 12.0));
    let left = online_stats_merge_vec3f(empty, full);
    let right = online_stats_merge_vec3f(full, stale);
    return vec4(
            left.count == 3u && right.count == 3u,
            all(left.mean == vec3f(2.5, -6.0, 0.5)) && all(right.mean == vec3f(2.5, -6.0, 0.5)),
            all(left.m2 == vec3f(6.0, 0.25, 12.0)),
            all(right.m2 == vec3f(6.0, 0.25, 12.0)),
        );
}

// Merging two empty summaries must leave `count` zero. The next push must
// start a fresh summary, ignoring any leftover fields.
@expects(vec3<bool>(true))
fn test_online_stats_merge_both_empty_vec3f() -> vec3<bool> {
    let empty = online_stats_init_vec3f();
    let stale = OnlineStats_vec3f(0u, vec3f(2.5, -6.0, 0.5), vec3f(6.0, 0.25, 12.0));
    let merged = online_stats_merge_vec3f(empty, stale);
    let stats = online_stats_push_vec3f(merged, vec3f(-3.5, 0.75, 1024.25));
    return vec3(
            merged.count == 0u,
            stats.count == 1u,
            all(stats.mean == vec3f(-3.5, 0.75, 1024.25)) && all(stats.m2 == vec3f(0.0)),
        );
}

// After the first sample, the mean must equal that sample and both variance
// functions must return zero.
@expects(vec4<bool>(true))
fn test_online_stats_single_sample_vec4f() -> vec4<bool> {
    let stats = online_stats_push_vec4f(
            online_stats_init_vec4f(),
            vec4f(-3.5, 0.75, 1024.25, -0.125),
        );
    return vec4(
            stats.count == 1u,
            all(stats.mean == vec4f(-3.5, 0.75, 1024.25, -0.125)),
            all(online_stats_population_variance_vec4f(stats) == vec4f(0.0)),
            all(online_stats_sample_variance_vec4f(stats) == vec4f(0.0)),
        );
}

// An empty summary must return zero from both variance functions.
@expects(vec2<bool>(true))
fn test_online_stats_empty_variances_vec4f() -> vec2<bool> {
    let stats = online_stats_init_vec4f();
    return vec2(
            all(online_stats_population_variance_vec4f(stats) == vec4f(0.0)),
            all(online_stats_sample_variance_vec4f(stats) == vec4f(0.0)),
        );
}

// With fewer than two samples, both variance functions must return zero even
// if `m2` is nonzero.
@expects(vec4<bool>(true))
fn test_online_stats_small_count_ignores_m2_vec4f() -> vec4<bool> {
    let empty = OnlineStats_vec4f(0u, vec4f(2.5, -6.0, 0.5, 300.0), vec4f(6.0, 0.25, 12.0, 1.5));
    let single = OnlineStats_vec4f(1u, vec4f(2.5, -6.0, 0.5, 300.0), vec4f(6.0, 0.25, 12.0, 1.5));
    return vec4(
            all(online_stats_population_variance_vec4f(empty) == vec4f(0.0)),
            all(online_stats_sample_variance_vec4f(empty) == vec4f(0.0)),
            all(online_stats_population_variance_vec4f(single) == vec4f(0.0)),
            all(online_stats_sample_variance_vec4f(single) == vec4f(0.0)),
        );
}

// Adding the first sample must replace any leftover fields in a summary whose
// `count` is zero.
@expects(vec3<bool>(true))
fn test_online_stats_push_ignores_empty_fields_vec4f() -> vec3<bool> {
    let empty = OnlineStats_vec4f(0u, vec4f(2.5, -6.0, 0.5, 300.0), vec4f(6.0, 0.25, 12.0, 1.5));
    let stats = online_stats_push_vec4f(empty, vec4f(-3.5, 0.75, 1024.25, -0.125));
    return vec3(
            stats.count == 1u,
            all(stats.mean == vec4f(-3.5, 0.75, 1024.25, -0.125)),
            all(stats.m2 == vec4f(0.0)),
        );
}

// An empty summary on either side of a merge must leave the other summary
// unchanged, even if the empty summary has nonzero fields.
@expects(vec4<bool>(true))
fn test_online_stats_merge_empty_side_vec4f() -> vec4<bool> {
    let full = OnlineStats_vec4f(3u, vec4f(2.5, -6.0, 0.5, 300.0), vec4f(6.0, 0.25, 12.0, 1.5));
    let empty = online_stats_init_vec4f();
    let stale = OnlineStats_vec4f(
            0u,
            vec4f(-3.5, 0.75, 1024.25, -0.125),
            vec4f(6.0, 0.25, 12.0, 1.5),
        );
    let left = online_stats_merge_vec4f(empty, full);
    let right = online_stats_merge_vec4f(full, stale);
    return vec4(
            left.count == 3u && right.count == 3u,
            all(left.mean == vec4f(2.5, -6.0, 0.5, 300.0))
            && all(right.mean == vec4f(2.5, -6.0, 0.5, 300.0)),
            all(left.m2 == vec4f(6.0, 0.25, 12.0, 1.5)),
            all(right.m2 == vec4f(6.0, 0.25, 12.0, 1.5)),
        );
}

// Merging two empty summaries must leave `count` zero. The next push must
// start a fresh summary, ignoring any leftover fields.
@expects(vec3<bool>(true))
fn test_online_stats_merge_both_empty_vec4f() -> vec3<bool> {
    let empty = online_stats_init_vec4f();
    let stale = OnlineStats_vec4f(0u, vec4f(2.5, -6.0, 0.5, 300.0), vec4f(6.0, 0.25, 12.0, 1.5));
    let merged = online_stats_merge_vec4f(empty, stale);
    let stats = online_stats_push_vec4f(merged, vec4f(-3.5, 0.75, 1024.25, -0.125));
    return vec3(
            merged.count == 0u,
            stats.count == 1u,
            all(stats.mean == vec4f(-3.5, 0.75, 1024.25, -0.125)) && all(stats.m2 == vec4f(0.0)),
        );
}

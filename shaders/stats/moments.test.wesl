// Generated from src/shaders/stats/moments.test.wesl.j2. Do not edit.
import nibe_gpu::bits::float::ordered::{
    encode_ordered_f32,
    encode_ordered_vec2f,
    encode_ordered_vec3f,
    encode_ordered_vec4f
};
import nibe_gpu::stats::online::{
    online_stats_population_variance_f32,
    online_stats_population_variance_vec2f,
    online_stats_population_variance_vec3f,
    online_stats_population_variance_vec4f
};

import nibe_gpu::stats::moments::{
    OnlineMoments_f32,
    online_moments_excess_kurtosis_f32,
    online_moments_init_f32,
    online_moments_merge_f32,
    online_moments_push_f32,
    online_moments_skewness_f32,
    online_moments_to_stats_f32
};

import nibe_gpu::stats::moments::{
    OnlineMoments_vec2f,
    online_moments_excess_kurtosis_vec2f,
    online_moments_init_vec2f,
    online_moments_merge_vec2f,
    online_moments_push_vec2f,
    online_moments_skewness_vec2f,
    online_moments_to_stats_vec2f
};

import nibe_gpu::stats::moments::{
    OnlineMoments_vec3f,
    online_moments_excess_kurtosis_vec3f,
    online_moments_init_vec3f,
    online_moments_merge_vec3f,
    online_moments_push_vec3f,
    online_moments_skewness_vec3f,
    online_moments_to_stats_vec3f
};

import nibe_gpu::stats::moments::{
    OnlineMoments_vec4f,
    online_moments_excess_kurtosis_vec4f,
    online_moments_init_vec4f,
    online_moments_merge_vec4f,
    online_moments_push_vec4f,
    online_moments_skewness_vec4f,
    online_moments_to_stats_vec4f
};

// Returns whether every component of `value` is between the matching components
// of `low` and `high`, inclusive, compared as order-preserving integer keys.
fn within_f32(value: f32, low: f32, high: f32) -> bool {
    let key = encode_ordered_f32(value);
    return all(key >= encode_ordered_f32(low)) && all(key <= encode_ordered_f32(high));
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

// Expected values are exact rational statistics of each dataset, computed by
// hand and checked with a script outside the repository. Each test accepts a
// range around them:
// - the mean within a relative 2^-16;
// - the population variance within a relative 2^-16, or 2^-12 and 2^-10 for
//   data offset by `100` and `1000`;
// - skewness and excess kurtosis within an absolute 2^-12, or 2^-9 and 2^-8
//   for data offset by `100` and `1000`. Skewness of symmetric data is zero, so
//   these use absolute ranges.
// In 300 trials of every build order below, a model that rounds each operation
// by up to one ULP (one representable step) in either direction, and each
// division or square root by up to three, stayed at least eight times inside
// every range. Larger
// offsets need more allowance because rounding the mean loses small
// differences between samples. These allowances apply only to these tests.

// Each dataset has eight samples. The exact statistics are:
// - `spread`: samples `2, 4, 4, 4, 5, 5, 7, 9`; mean `5`, `m2 = 32`,
//   `m3 = 42`, `m4 = 356`; population variance `4`, skewness
//   `sqrt(8) * 42 / 32^1.5 = 0.65625`, excess kurtosis
//   `8 * 356 / 32^2 - 3 = -0.21875`.
// - `negated`: negate every `spread` sample; mean `-5`, skewness `-0.65625`,
//   the same variance and kurtosis.
// - `symmetric`: samples `1` to `8`; mean `4.5`, `m2 = 42`, `m3 = 0`,
//   `m4 = 388.5`; population variance `5.25`, skewness `0`, excess kurtosis
//   `8 * 388.5 / 42^2 - 3 = -26/21`.
// - `tail`: seven samples of `3` and one of `11`; mean `4`, `m2 = 56`,
//   `m3 = 336`, `m4 = 2408`; population variance `7`, skewness
//   `sqrt(8) * 336 / 56^1.5 = 6 / sqrt(7)`, excess kurtosis
//   `8 * 2408 / 56^2 - 3 = 22/7`.
// - `halved`: apply `spread / 2 + 100`; mean `102.5`, population variance `1`,
//   the same skewness and kurtosis as `spread`.
// - `offset`: apply `spread + 1000`; mean `1005`, the same variance, skewness
//   and kurtosis as `spread`.
// - `wide`: apply `(spread - 4) * 2^18`; mean `2^18`, population variance
//   `2^38`, the same skewness and kurtosis as `spread`. The largest sample is
//   `2^20` from the mean, the documented limit.

// Give vector components different datasets so the tests can detect results
// assigned to the wrong component.

// Exercise several ways to summarize the same eight samples: push all of
// them in order; merge groups of one and seven or three and five; merge the
// last three with the first five, in that order; merge four two-sample groups
// in a tree; or merge the first six samples and then push the last two.

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_spread_f32() -> vec4<bool> {
    let samples = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let moments = online_moments_push_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(
                                online_moments_push_f32(
                                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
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
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 4.9999237, 5.0000763),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.999939,
                4.000061,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65600586, 0.65649414),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_1_7_spread_f32() -> vec4<bool> {
    let samples = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(online_moments_init_f32(), samples[0]),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(
                                online_moments_push_f32(
                                    online_moments_push_f32(online_moments_init_f32(), samples[1]),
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
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 4.9999237, 5.0000763),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.999939,
                4.000061,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65600586, 0.65649414),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_3_5_spread_f32() -> vec4<bool> {
    let samples = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 4.9999237, 5.0000763),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.999939,
                4.000061,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65600586, 0.65649414),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_5_3_reversed_spread_f32() -> vec4<bool> {
    let samples = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 4.9999237, 5.0000763),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.999939,
                4.000061,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65600586, 0.65649414),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_tree_spread_f32() -> vec4<bool> {
    let samples = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let moments = online_moments_merge_f32(
            online_moments_merge_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
                    samples[1],
                ),
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[2]),
                    samples[3],
                ),
            ),
            online_moments_merge_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[4]),
                    samples[5],
                ),
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 4.9999237, 5.0000763),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.999939,
                4.000061,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65600586, 0.65649414),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_after_merge_spread_f32() -> vec4<bool> {
    let samples = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let moments = online_moments_push_f32(
            online_moments_push_f32(
                online_moments_merge_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 4.9999237, 5.0000763),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.999939,
                4.000061,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65600586, 0.65649414),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_negated_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-2.0, -4.0, -4.0, -4.0, -5.0, -5.0, -7.0, -9.0);
    let moments = online_moments_push_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(
                                online_moments_push_f32(
                                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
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
    return vec4(
            moments.count == 8u && within_f32(moments.mean, -5.0000763, -4.9999237),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.999939,
                4.000061,
            ),
            within_f32(online_moments_skewness_f32(moments), -0.65649414, -0.65600586),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_1_7_negated_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-2.0, -4.0, -4.0, -4.0, -5.0, -5.0, -7.0, -9.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(online_moments_init_f32(), samples[0]),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(
                                online_moments_push_f32(
                                    online_moments_push_f32(online_moments_init_f32(), samples[1]),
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
    return vec4(
            moments.count == 8u && within_f32(moments.mean, -5.0000763, -4.9999237),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.999939,
                4.000061,
            ),
            within_f32(online_moments_skewness_f32(moments), -0.65649414, -0.65600586),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_3_5_negated_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-2.0, -4.0, -4.0, -4.0, -5.0, -5.0, -7.0, -9.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, -5.0000763, -4.9999237),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.999939,
                4.000061,
            ),
            within_f32(online_moments_skewness_f32(moments), -0.65649414, -0.65600586),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_5_3_reversed_negated_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-2.0, -4.0, -4.0, -4.0, -5.0, -5.0, -7.0, -9.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, -5.0000763, -4.9999237),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.999939,
                4.000061,
            ),
            within_f32(online_moments_skewness_f32(moments), -0.65649414, -0.65600586),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_tree_negated_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-2.0, -4.0, -4.0, -4.0, -5.0, -5.0, -7.0, -9.0);
    let moments = online_moments_merge_f32(
            online_moments_merge_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
                    samples[1],
                ),
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[2]),
                    samples[3],
                ),
            ),
            online_moments_merge_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[4]),
                    samples[5],
                ),
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, -5.0000763, -4.9999237),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.999939,
                4.000061,
            ),
            within_f32(online_moments_skewness_f32(moments), -0.65649414, -0.65600586),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_after_merge_negated_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-2.0, -4.0, -4.0, -4.0, -5.0, -5.0, -7.0, -9.0);
    let moments = online_moments_push_f32(
            online_moments_push_f32(
                online_moments_merge_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, -5.0000763, -4.9999237),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.999939,
                4.000061,
            ),
            within_f32(online_moments_skewness_f32(moments), -0.65649414, -0.65600586),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_symmetric_f32() -> vec4<bool> {
    let samples = array<f32, 8>(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0);
    let moments = online_moments_push_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(
                                online_moments_push_f32(
                                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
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
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 4.4999313, 4.5000687),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                5.24992,
                5.25008,
            ),
            within_f32(online_moments_skewness_f32(moments), -0.00024414063, 0.00024414063),
            within_f32(online_moments_excess_kurtosis_f32(moments), -1.2383394, -1.2378511),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_1_7_symmetric_f32() -> vec4<bool> {
    let samples = array<f32, 8>(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(online_moments_init_f32(), samples[0]),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(
                                online_moments_push_f32(
                                    online_moments_push_f32(online_moments_init_f32(), samples[1]),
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
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 4.4999313, 4.5000687),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                5.24992,
                5.25008,
            ),
            within_f32(online_moments_skewness_f32(moments), -0.00024414063, 0.00024414063),
            within_f32(online_moments_excess_kurtosis_f32(moments), -1.2383394, -1.2378511),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_3_5_symmetric_f32() -> vec4<bool> {
    let samples = array<f32, 8>(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 4.4999313, 4.5000687),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                5.24992,
                5.25008,
            ),
            within_f32(online_moments_skewness_f32(moments), -0.00024414063, 0.00024414063),
            within_f32(online_moments_excess_kurtosis_f32(moments), -1.2383394, -1.2378511),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_5_3_reversed_symmetric_f32() -> vec4<bool> {
    let samples = array<f32, 8>(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 4.4999313, 4.5000687),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                5.24992,
                5.25008,
            ),
            within_f32(online_moments_skewness_f32(moments), -0.00024414063, 0.00024414063),
            within_f32(online_moments_excess_kurtosis_f32(moments), -1.2383394, -1.2378511),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_tree_symmetric_f32() -> vec4<bool> {
    let samples = array<f32, 8>(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0);
    let moments = online_moments_merge_f32(
            online_moments_merge_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
                    samples[1],
                ),
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[2]),
                    samples[3],
                ),
            ),
            online_moments_merge_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[4]),
                    samples[5],
                ),
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 4.4999313, 4.5000687),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                5.24992,
                5.25008,
            ),
            within_f32(online_moments_skewness_f32(moments), -0.00024414063, 0.00024414063),
            within_f32(online_moments_excess_kurtosis_f32(moments), -1.2383394, -1.2378511),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_after_merge_symmetric_f32() -> vec4<bool> {
    let samples = array<f32, 8>(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0);
    let moments = online_moments_push_f32(
            online_moments_push_f32(
                online_moments_merge_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 4.4999313, 4.5000687),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                5.24992,
                5.25008,
            ),
            within_f32(online_moments_skewness_f32(moments), -0.00024414063, 0.00024414063),
            within_f32(online_moments_excess_kurtosis_f32(moments), -1.2383394, -1.2378511),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_tail_f32() -> vec4<bool> {
    let samples = array<f32, 8>(3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 11.0);
    let moments = online_moments_push_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(
                                online_moments_push_f32(
                                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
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
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 3.999939, 4.000061),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                6.999893,
                7.000107,
            ),
            within_f32(online_moments_skewness_f32(moments), 2.2675426, 2.268031),
            within_f32(online_moments_excess_kurtosis_f32(moments), 3.142613, 3.1431012),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_1_7_tail_f32() -> vec4<bool> {
    let samples = array<f32, 8>(3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 11.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(online_moments_init_f32(), samples[0]),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(
                                online_moments_push_f32(
                                    online_moments_push_f32(online_moments_init_f32(), samples[1]),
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
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 3.999939, 4.000061),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                6.999893,
                7.000107,
            ),
            within_f32(online_moments_skewness_f32(moments), 2.2675426, 2.268031),
            within_f32(online_moments_excess_kurtosis_f32(moments), 3.142613, 3.1431012),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_3_5_tail_f32() -> vec4<bool> {
    let samples = array<f32, 8>(3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 11.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 3.999939, 4.000061),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                6.999893,
                7.000107,
            ),
            within_f32(online_moments_skewness_f32(moments), 2.2675426, 2.268031),
            within_f32(online_moments_excess_kurtosis_f32(moments), 3.142613, 3.1431012),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_5_3_reversed_tail_f32() -> vec4<bool> {
    let samples = array<f32, 8>(3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 11.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 3.999939, 4.000061),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                6.999893,
                7.000107,
            ),
            within_f32(online_moments_skewness_f32(moments), 2.2675426, 2.268031),
            within_f32(online_moments_excess_kurtosis_f32(moments), 3.142613, 3.1431012),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_tree_tail_f32() -> vec4<bool> {
    let samples = array<f32, 8>(3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 11.0);
    let moments = online_moments_merge_f32(
            online_moments_merge_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
                    samples[1],
                ),
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[2]),
                    samples[3],
                ),
            ),
            online_moments_merge_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[4]),
                    samples[5],
                ),
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 3.999939, 4.000061),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                6.999893,
                7.000107,
            ),
            within_f32(online_moments_skewness_f32(moments), 2.2675426, 2.268031),
            within_f32(online_moments_excess_kurtosis_f32(moments), 3.142613, 3.1431012),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_after_merge_tail_f32() -> vec4<bool> {
    let samples = array<f32, 8>(3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 3.0, 11.0);
    let moments = online_moments_push_f32(
            online_moments_push_f32(
                online_moments_merge_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 3.999939, 4.000061),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                6.999893,
                7.000107,
            ),
            within_f32(online_moments_skewness_f32(moments), 2.2675426, 2.268031),
            within_f32(online_moments_excess_kurtosis_f32(moments), 3.142613, 3.1431012),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_offset_f32() -> vec4<bool> {
    let samples = array<f32, 8>(1002.0, 1004.0, 1004.0, 1004.0, 1005.0, 1005.0, 1007.0, 1009.0);
    let moments = online_moments_push_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(
                                online_moments_push_f32(
                                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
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
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 1004.9847, 1005.0153),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.9960938,
                4.0039063,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65234375, 0.66015625),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.22265625, -0.21484375),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_1_7_offset_f32() -> vec4<bool> {
    let samples = array<f32, 8>(1002.0, 1004.0, 1004.0, 1004.0, 1005.0, 1005.0, 1007.0, 1009.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(online_moments_init_f32(), samples[0]),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(
                                online_moments_push_f32(
                                    online_moments_push_f32(online_moments_init_f32(), samples[1]),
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
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 1004.9847, 1005.0153),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.9960938,
                4.0039063,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65234375, 0.66015625),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.22265625, -0.21484375),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_3_5_offset_f32() -> vec4<bool> {
    let samples = array<f32, 8>(1002.0, 1004.0, 1004.0, 1004.0, 1005.0, 1005.0, 1007.0, 1009.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 1004.9847, 1005.0153),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.9960938,
                4.0039063,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65234375, 0.66015625),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.22265625, -0.21484375),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_5_3_reversed_offset_f32() -> vec4<bool> {
    let samples = array<f32, 8>(1002.0, 1004.0, 1004.0, 1004.0, 1005.0, 1005.0, 1007.0, 1009.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 1004.9847, 1005.0153),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.9960938,
                4.0039063,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65234375, 0.66015625),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.22265625, -0.21484375),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_tree_offset_f32() -> vec4<bool> {
    let samples = array<f32, 8>(1002.0, 1004.0, 1004.0, 1004.0, 1005.0, 1005.0, 1007.0, 1009.0);
    let moments = online_moments_merge_f32(
            online_moments_merge_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
                    samples[1],
                ),
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[2]),
                    samples[3],
                ),
            ),
            online_moments_merge_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[4]),
                    samples[5],
                ),
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 1004.9847, 1005.0153),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.9960938,
                4.0039063,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65234375, 0.66015625),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.22265625, -0.21484375),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_after_merge_offset_f32() -> vec4<bool> {
    let samples = array<f32, 8>(1002.0, 1004.0, 1004.0, 1004.0, 1005.0, 1005.0, 1007.0, 1009.0);
    let moments = online_moments_push_f32(
            online_moments_push_f32(
                online_moments_merge_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 1004.9847, 1005.0153),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                3.9960938,
                4.0039063,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65234375, 0.66015625),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.22265625, -0.21484375),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_wide_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-524288.0, 0.0, 0.0, 0.0, 262144.0, 262144.0, 786432.0, 1310720.0);
    let moments = online_moments_push_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(
                                online_moments_push_f32(
                                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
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
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 262140.0, 262148.0),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                274873710000.0,
                274882100000.0,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65600586, 0.65649414),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_1_7_wide_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-524288.0, 0.0, 0.0, 0.0, 262144.0, 262144.0, 786432.0, 1310720.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(online_moments_init_f32(), samples[0]),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(
                                online_moments_push_f32(
                                    online_moments_push_f32(online_moments_init_f32(), samples[1]),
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
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 262140.0, 262148.0),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                274873710000.0,
                274882100000.0,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65600586, 0.65649414),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_3_5_wide_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-524288.0, 0.0, 0.0, 0.0, 262144.0, 262144.0, 786432.0, 1310720.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 262140.0, 262148.0),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                274873710000.0,
                274882100000.0,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65600586, 0.65649414),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_5_3_reversed_wide_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-524288.0, 0.0, 0.0, 0.0, 262144.0, 262144.0, 786432.0, 1310720.0);
    let moments = online_moments_merge_f32(
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_moments_push_f32(
                online_moments_push_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 262140.0, 262148.0),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                274873710000.0,
                274882100000.0,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65600586, 0.65649414),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_tree_wide_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-524288.0, 0.0, 0.0, 0.0, 262144.0, 262144.0, 786432.0, 1310720.0);
    let moments = online_moments_merge_f32(
            online_moments_merge_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[0]),
                    samples[1],
                ),
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[2]),
                    samples[3],
                ),
            ),
            online_moments_merge_f32(
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[4]),
                    samples[5],
                ),
                online_moments_push_f32(
                    online_moments_push_f32(online_moments_init_f32(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 262140.0, 262148.0),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                274873710000.0,
                274882100000.0,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65600586, 0.65649414),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_after_merge_wide_f32() -> vec4<bool> {
    let samples = array<f32, 8>(-524288.0, 0.0, 0.0, 0.0, 262144.0, 262144.0, 786432.0, 1310720.0);
    let moments = online_moments_push_f32(
            online_moments_push_f32(
                online_moments_merge_f32(
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_moments_push_f32(
                        online_moments_push_f32(
                            online_moments_push_f32(online_moments_init_f32(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return vec4(
            moments.count == 8u && within_f32(moments.mean, 262140.0, 262148.0),
            within_f32(
                online_stats_population_variance_f32(online_moments_to_stats_f32(moments)),
                274873710000.0,
                274882100000.0,
            ),
            within_f32(online_moments_skewness_f32(moments), 0.65600586, 0.65649414),
            within_f32(online_moments_excess_kurtosis_f32(moments), -0.21899414, -0.21850586),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_mixed_vec2f() -> vec4<bool> {
    let samples = array<vec2f, 8>(
            vec2f(101.0, -524288.0),
            vec2f(102.0, 0.0),
            vec2f(102.0, 0.0),
            vec2f(102.0, 0.0),
            vec2f(102.5, 262144.0),
            vec2f(102.5, 262144.0),
            vec2f(103.5, 786432.0),
            vec2f(104.5, 1310720.0),
        );
    let moments = online_moments_push_vec2f(
            online_moments_push_vec2f(
                online_moments_push_vec2f(
                    online_moments_push_vec2f(
                        online_moments_push_vec2f(
                            online_moments_push_vec2f(
                                online_moments_push_vec2f(
                                    online_moments_push_vec2f(
                                        online_moments_init_vec2f(),
                                        samples[0],
                                    ),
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
    return vec4(
            moments.count == 8u
            && within_vec2f(moments.mean, vec2f(102.498436, 262140.0), vec2f(102.501564, 262148.0)),
            within_vec2f(
                online_stats_population_variance_vec2f(online_moments_to_stats_vec2f(moments)),
                vec2f(0.99975586, 274873710000.0),
                vec2f(1.0002441, 274882100000.0),
            ),
            within_vec2f(
                online_moments_skewness_vec2f(moments),
                vec2f(0.6542969, 0.65600586),
                vec2f(0.6582031, 0.65649414),
            ),
            within_vec2f(
                online_moments_excess_kurtosis_vec2f(moments),
                vec2f(-0.22070313, -0.21899414),
                vec2f(-0.21679688, -0.21850586),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_1_7_mixed_vec2f() -> vec4<bool> {
    let samples = array<vec2f, 8>(
            vec2f(101.0, -524288.0),
            vec2f(102.0, 0.0),
            vec2f(102.0, 0.0),
            vec2f(102.0, 0.0),
            vec2f(102.5, 262144.0),
            vec2f(102.5, 262144.0),
            vec2f(103.5, 786432.0),
            vec2f(104.5, 1310720.0),
        );
    let moments = online_moments_merge_vec2f(
            online_moments_push_vec2f(online_moments_init_vec2f(), samples[0]),
            online_moments_push_vec2f(
                online_moments_push_vec2f(
                    online_moments_push_vec2f(
                        online_moments_push_vec2f(
                            online_moments_push_vec2f(
                                online_moments_push_vec2f(
                                    online_moments_push_vec2f(
                                        online_moments_init_vec2f(),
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
            ),
        );
    return vec4(
            moments.count == 8u
            && within_vec2f(moments.mean, vec2f(102.498436, 262140.0), vec2f(102.501564, 262148.0)),
            within_vec2f(
                online_stats_population_variance_vec2f(online_moments_to_stats_vec2f(moments)),
                vec2f(0.99975586, 274873710000.0),
                vec2f(1.0002441, 274882100000.0),
            ),
            within_vec2f(
                online_moments_skewness_vec2f(moments),
                vec2f(0.6542969, 0.65600586),
                vec2f(0.6582031, 0.65649414),
            ),
            within_vec2f(
                online_moments_excess_kurtosis_vec2f(moments),
                vec2f(-0.22070313, -0.21899414),
                vec2f(-0.21679688, -0.21850586),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_3_5_mixed_vec2f() -> vec4<bool> {
    let samples = array<vec2f, 8>(
            vec2f(101.0, -524288.0),
            vec2f(102.0, 0.0),
            vec2f(102.0, 0.0),
            vec2f(102.0, 0.0),
            vec2f(102.5, 262144.0),
            vec2f(102.5, 262144.0),
            vec2f(103.5, 786432.0),
            vec2f(104.5, 1310720.0),
        );
    let moments = online_moments_merge_vec2f(
            online_moments_push_vec2f(
                online_moments_push_vec2f(
                    online_moments_push_vec2f(online_moments_init_vec2f(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_moments_push_vec2f(
                online_moments_push_vec2f(
                    online_moments_push_vec2f(
                        online_moments_push_vec2f(
                            online_moments_push_vec2f(online_moments_init_vec2f(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return vec4(
            moments.count == 8u
            && within_vec2f(moments.mean, vec2f(102.498436, 262140.0), vec2f(102.501564, 262148.0)),
            within_vec2f(
                online_stats_population_variance_vec2f(online_moments_to_stats_vec2f(moments)),
                vec2f(0.99975586, 274873710000.0),
                vec2f(1.0002441, 274882100000.0),
            ),
            within_vec2f(
                online_moments_skewness_vec2f(moments),
                vec2f(0.6542969, 0.65600586),
                vec2f(0.6582031, 0.65649414),
            ),
            within_vec2f(
                online_moments_excess_kurtosis_vec2f(moments),
                vec2f(-0.22070313, -0.21899414),
                vec2f(-0.21679688, -0.21850586),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_5_3_reversed_mixed_vec2f() -> vec4<bool> {
    let samples = array<vec2f, 8>(
            vec2f(101.0, -524288.0),
            vec2f(102.0, 0.0),
            vec2f(102.0, 0.0),
            vec2f(102.0, 0.0),
            vec2f(102.5, 262144.0),
            vec2f(102.5, 262144.0),
            vec2f(103.5, 786432.0),
            vec2f(104.5, 1310720.0),
        );
    let moments = online_moments_merge_vec2f(
            online_moments_push_vec2f(
                online_moments_push_vec2f(
                    online_moments_push_vec2f(online_moments_init_vec2f(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_moments_push_vec2f(
                online_moments_push_vec2f(
                    online_moments_push_vec2f(
                        online_moments_push_vec2f(
                            online_moments_push_vec2f(online_moments_init_vec2f(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return vec4(
            moments.count == 8u
            && within_vec2f(moments.mean, vec2f(102.498436, 262140.0), vec2f(102.501564, 262148.0)),
            within_vec2f(
                online_stats_population_variance_vec2f(online_moments_to_stats_vec2f(moments)),
                vec2f(0.99975586, 274873710000.0),
                vec2f(1.0002441, 274882100000.0),
            ),
            within_vec2f(
                online_moments_skewness_vec2f(moments),
                vec2f(0.6542969, 0.65600586),
                vec2f(0.6582031, 0.65649414),
            ),
            within_vec2f(
                online_moments_excess_kurtosis_vec2f(moments),
                vec2f(-0.22070313, -0.21899414),
                vec2f(-0.21679688, -0.21850586),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_tree_mixed_vec2f() -> vec4<bool> {
    let samples = array<vec2f, 8>(
            vec2f(101.0, -524288.0),
            vec2f(102.0, 0.0),
            vec2f(102.0, 0.0),
            vec2f(102.0, 0.0),
            vec2f(102.5, 262144.0),
            vec2f(102.5, 262144.0),
            vec2f(103.5, 786432.0),
            vec2f(104.5, 1310720.0),
        );
    let moments = online_moments_merge_vec2f(
            online_moments_merge_vec2f(
                online_moments_push_vec2f(
                    online_moments_push_vec2f(online_moments_init_vec2f(), samples[0]),
                    samples[1],
                ),
                online_moments_push_vec2f(
                    online_moments_push_vec2f(online_moments_init_vec2f(), samples[2]),
                    samples[3],
                ),
            ),
            online_moments_merge_vec2f(
                online_moments_push_vec2f(
                    online_moments_push_vec2f(online_moments_init_vec2f(), samples[4]),
                    samples[5],
                ),
                online_moments_push_vec2f(
                    online_moments_push_vec2f(online_moments_init_vec2f(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return vec4(
            moments.count == 8u
            && within_vec2f(moments.mean, vec2f(102.498436, 262140.0), vec2f(102.501564, 262148.0)),
            within_vec2f(
                online_stats_population_variance_vec2f(online_moments_to_stats_vec2f(moments)),
                vec2f(0.99975586, 274873710000.0),
                vec2f(1.0002441, 274882100000.0),
            ),
            within_vec2f(
                online_moments_skewness_vec2f(moments),
                vec2f(0.6542969, 0.65600586),
                vec2f(0.6582031, 0.65649414),
            ),
            within_vec2f(
                online_moments_excess_kurtosis_vec2f(moments),
                vec2f(-0.22070313, -0.21899414),
                vec2f(-0.21679688, -0.21850586),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_after_merge_mixed_vec2f() -> vec4<bool> {
    let samples = array<vec2f, 8>(
            vec2f(101.0, -524288.0),
            vec2f(102.0, 0.0),
            vec2f(102.0, 0.0),
            vec2f(102.0, 0.0),
            vec2f(102.5, 262144.0),
            vec2f(102.5, 262144.0),
            vec2f(103.5, 786432.0),
            vec2f(104.5, 1310720.0),
        );
    let moments = online_moments_push_vec2f(
            online_moments_push_vec2f(
                online_moments_merge_vec2f(
                    online_moments_push_vec2f(
                        online_moments_push_vec2f(
                            online_moments_push_vec2f(online_moments_init_vec2f(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_moments_push_vec2f(
                        online_moments_push_vec2f(
                            online_moments_push_vec2f(online_moments_init_vec2f(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return vec4(
            moments.count == 8u
            && within_vec2f(moments.mean, vec2f(102.498436, 262140.0), vec2f(102.501564, 262148.0)),
            within_vec2f(
                online_stats_population_variance_vec2f(online_moments_to_stats_vec2f(moments)),
                vec2f(0.99975586, 274873710000.0),
                vec2f(1.0002441, 274882100000.0),
            ),
            within_vec2f(
                online_moments_skewness_vec2f(moments),
                vec2f(0.6542969, 0.65600586),
                vec2f(0.6582031, 0.65649414),
            ),
            within_vec2f(
                online_moments_excess_kurtosis_vec2f(moments),
                vec2f(-0.22070313, -0.21899414),
                vec2f(-0.21679688, -0.21850586),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_mixed_vec3f() -> vec4<bool> {
    let samples = array<vec3f, 8>(
            vec3f(1002.0, -2.0, 1.0),
            vec3f(1004.0, -4.0, 2.0),
            vec3f(1004.0, -4.0, 3.0),
            vec3f(1004.0, -4.0, 4.0),
            vec3f(1005.0, -5.0, 5.0),
            vec3f(1005.0, -5.0, 6.0),
            vec3f(1007.0, -7.0, 7.0),
            vec3f(1009.0, -9.0, 8.0),
        );
    let moments = online_moments_push_vec3f(
            online_moments_push_vec3f(
                online_moments_push_vec3f(
                    online_moments_push_vec3f(
                        online_moments_push_vec3f(
                            online_moments_push_vec3f(
                                online_moments_push_vec3f(
                                    online_moments_push_vec3f(
                                        online_moments_init_vec3f(),
                                        samples[0],
                                    ),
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
    return vec4(
            moments.count == 8u && within_vec3f(
                moments.mean,
                vec3f(1004.9847, -5.0000763, 4.4999313),
                vec3f(1005.0153, -4.9999237, 4.5000687),
            ),
            within_vec3f(
                online_stats_population_variance_vec3f(online_moments_to_stats_vec3f(moments)),
                vec3f(3.9960938, 3.999939, 5.24992),
                vec3f(4.0039063, 4.000061, 5.25008),
            ),
            within_vec3f(
                online_moments_skewness_vec3f(moments),
                vec3f(0.65234375, -0.65649414, -0.00024414063),
                vec3f(0.66015625, -0.65600586, 0.00024414063),
            ),
            within_vec3f(
                online_moments_excess_kurtosis_vec3f(moments),
                vec3f(-0.22265625, -0.21899414, -1.2383394),
                vec3f(-0.21484375, -0.21850586, -1.2378511),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_1_7_mixed_vec3f() -> vec4<bool> {
    let samples = array<vec3f, 8>(
            vec3f(1002.0, -2.0, 1.0),
            vec3f(1004.0, -4.0, 2.0),
            vec3f(1004.0, -4.0, 3.0),
            vec3f(1004.0, -4.0, 4.0),
            vec3f(1005.0, -5.0, 5.0),
            vec3f(1005.0, -5.0, 6.0),
            vec3f(1007.0, -7.0, 7.0),
            vec3f(1009.0, -9.0, 8.0),
        );
    let moments = online_moments_merge_vec3f(
            online_moments_push_vec3f(online_moments_init_vec3f(), samples[0]),
            online_moments_push_vec3f(
                online_moments_push_vec3f(
                    online_moments_push_vec3f(
                        online_moments_push_vec3f(
                            online_moments_push_vec3f(
                                online_moments_push_vec3f(
                                    online_moments_push_vec3f(
                                        online_moments_init_vec3f(),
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
            ),
        );
    return vec4(
            moments.count == 8u && within_vec3f(
                moments.mean,
                vec3f(1004.9847, -5.0000763, 4.4999313),
                vec3f(1005.0153, -4.9999237, 4.5000687),
            ),
            within_vec3f(
                online_stats_population_variance_vec3f(online_moments_to_stats_vec3f(moments)),
                vec3f(3.9960938, 3.999939, 5.24992),
                vec3f(4.0039063, 4.000061, 5.25008),
            ),
            within_vec3f(
                online_moments_skewness_vec3f(moments),
                vec3f(0.65234375, -0.65649414, -0.00024414063),
                vec3f(0.66015625, -0.65600586, 0.00024414063),
            ),
            within_vec3f(
                online_moments_excess_kurtosis_vec3f(moments),
                vec3f(-0.22265625, -0.21899414, -1.2383394),
                vec3f(-0.21484375, -0.21850586, -1.2378511),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_3_5_mixed_vec3f() -> vec4<bool> {
    let samples = array<vec3f, 8>(
            vec3f(1002.0, -2.0, 1.0),
            vec3f(1004.0, -4.0, 2.0),
            vec3f(1004.0, -4.0, 3.0),
            vec3f(1004.0, -4.0, 4.0),
            vec3f(1005.0, -5.0, 5.0),
            vec3f(1005.0, -5.0, 6.0),
            vec3f(1007.0, -7.0, 7.0),
            vec3f(1009.0, -9.0, 8.0),
        );
    let moments = online_moments_merge_vec3f(
            online_moments_push_vec3f(
                online_moments_push_vec3f(
                    online_moments_push_vec3f(online_moments_init_vec3f(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_moments_push_vec3f(
                online_moments_push_vec3f(
                    online_moments_push_vec3f(
                        online_moments_push_vec3f(
                            online_moments_push_vec3f(online_moments_init_vec3f(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return vec4(
            moments.count == 8u && within_vec3f(
                moments.mean,
                vec3f(1004.9847, -5.0000763, 4.4999313),
                vec3f(1005.0153, -4.9999237, 4.5000687),
            ),
            within_vec3f(
                online_stats_population_variance_vec3f(online_moments_to_stats_vec3f(moments)),
                vec3f(3.9960938, 3.999939, 5.24992),
                vec3f(4.0039063, 4.000061, 5.25008),
            ),
            within_vec3f(
                online_moments_skewness_vec3f(moments),
                vec3f(0.65234375, -0.65649414, -0.00024414063),
                vec3f(0.66015625, -0.65600586, 0.00024414063),
            ),
            within_vec3f(
                online_moments_excess_kurtosis_vec3f(moments),
                vec3f(-0.22265625, -0.21899414, -1.2383394),
                vec3f(-0.21484375, -0.21850586, -1.2378511),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_5_3_reversed_mixed_vec3f() -> vec4<bool> {
    let samples = array<vec3f, 8>(
            vec3f(1002.0, -2.0, 1.0),
            vec3f(1004.0, -4.0, 2.0),
            vec3f(1004.0, -4.0, 3.0),
            vec3f(1004.0, -4.0, 4.0),
            vec3f(1005.0, -5.0, 5.0),
            vec3f(1005.0, -5.0, 6.0),
            vec3f(1007.0, -7.0, 7.0),
            vec3f(1009.0, -9.0, 8.0),
        );
    let moments = online_moments_merge_vec3f(
            online_moments_push_vec3f(
                online_moments_push_vec3f(
                    online_moments_push_vec3f(online_moments_init_vec3f(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_moments_push_vec3f(
                online_moments_push_vec3f(
                    online_moments_push_vec3f(
                        online_moments_push_vec3f(
                            online_moments_push_vec3f(online_moments_init_vec3f(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return vec4(
            moments.count == 8u && within_vec3f(
                moments.mean,
                vec3f(1004.9847, -5.0000763, 4.4999313),
                vec3f(1005.0153, -4.9999237, 4.5000687),
            ),
            within_vec3f(
                online_stats_population_variance_vec3f(online_moments_to_stats_vec3f(moments)),
                vec3f(3.9960938, 3.999939, 5.24992),
                vec3f(4.0039063, 4.000061, 5.25008),
            ),
            within_vec3f(
                online_moments_skewness_vec3f(moments),
                vec3f(0.65234375, -0.65649414, -0.00024414063),
                vec3f(0.66015625, -0.65600586, 0.00024414063),
            ),
            within_vec3f(
                online_moments_excess_kurtosis_vec3f(moments),
                vec3f(-0.22265625, -0.21899414, -1.2383394),
                vec3f(-0.21484375, -0.21850586, -1.2378511),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_tree_mixed_vec3f() -> vec4<bool> {
    let samples = array<vec3f, 8>(
            vec3f(1002.0, -2.0, 1.0),
            vec3f(1004.0, -4.0, 2.0),
            vec3f(1004.0, -4.0, 3.0),
            vec3f(1004.0, -4.0, 4.0),
            vec3f(1005.0, -5.0, 5.0),
            vec3f(1005.0, -5.0, 6.0),
            vec3f(1007.0, -7.0, 7.0),
            vec3f(1009.0, -9.0, 8.0),
        );
    let moments = online_moments_merge_vec3f(
            online_moments_merge_vec3f(
                online_moments_push_vec3f(
                    online_moments_push_vec3f(online_moments_init_vec3f(), samples[0]),
                    samples[1],
                ),
                online_moments_push_vec3f(
                    online_moments_push_vec3f(online_moments_init_vec3f(), samples[2]),
                    samples[3],
                ),
            ),
            online_moments_merge_vec3f(
                online_moments_push_vec3f(
                    online_moments_push_vec3f(online_moments_init_vec3f(), samples[4]),
                    samples[5],
                ),
                online_moments_push_vec3f(
                    online_moments_push_vec3f(online_moments_init_vec3f(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return vec4(
            moments.count == 8u && within_vec3f(
                moments.mean,
                vec3f(1004.9847, -5.0000763, 4.4999313),
                vec3f(1005.0153, -4.9999237, 4.5000687),
            ),
            within_vec3f(
                online_stats_population_variance_vec3f(online_moments_to_stats_vec3f(moments)),
                vec3f(3.9960938, 3.999939, 5.24992),
                vec3f(4.0039063, 4.000061, 5.25008),
            ),
            within_vec3f(
                online_moments_skewness_vec3f(moments),
                vec3f(0.65234375, -0.65649414, -0.00024414063),
                vec3f(0.66015625, -0.65600586, 0.00024414063),
            ),
            within_vec3f(
                online_moments_excess_kurtosis_vec3f(moments),
                vec3f(-0.22265625, -0.21899414, -1.2383394),
                vec3f(-0.21484375, -0.21850586, -1.2378511),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_after_merge_mixed_vec3f() -> vec4<bool> {
    let samples = array<vec3f, 8>(
            vec3f(1002.0, -2.0, 1.0),
            vec3f(1004.0, -4.0, 2.0),
            vec3f(1004.0, -4.0, 3.0),
            vec3f(1004.0, -4.0, 4.0),
            vec3f(1005.0, -5.0, 5.0),
            vec3f(1005.0, -5.0, 6.0),
            vec3f(1007.0, -7.0, 7.0),
            vec3f(1009.0, -9.0, 8.0),
        );
    let moments = online_moments_push_vec3f(
            online_moments_push_vec3f(
                online_moments_merge_vec3f(
                    online_moments_push_vec3f(
                        online_moments_push_vec3f(
                            online_moments_push_vec3f(online_moments_init_vec3f(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_moments_push_vec3f(
                        online_moments_push_vec3f(
                            online_moments_push_vec3f(online_moments_init_vec3f(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return vec4(
            moments.count == 8u && within_vec3f(
                moments.mean,
                vec3f(1004.9847, -5.0000763, 4.4999313),
                vec3f(1005.0153, -4.9999237, 4.5000687),
            ),
            within_vec3f(
                online_stats_population_variance_vec3f(online_moments_to_stats_vec3f(moments)),
                vec3f(3.9960938, 3.999939, 5.24992),
                vec3f(4.0039063, 4.000061, 5.25008),
            ),
            within_vec3f(
                online_moments_skewness_vec3f(moments),
                vec3f(0.65234375, -0.65649414, -0.00024414063),
                vec3f(0.66015625, -0.65600586, 0.00024414063),
            ),
            within_vec3f(
                online_moments_excess_kurtosis_vec3f(moments),
                vec3f(-0.22265625, -0.21899414, -1.2383394),
                vec3f(-0.21484375, -0.21850586, -1.2378511),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_mixed_vec4f() -> vec4<bool> {
    let samples = array<vec4f, 8>(
            vec4f(2.0, 1.0, 101.0, 3.0),
            vec4f(4.0, 2.0, 102.0, 3.0),
            vec4f(4.0, 3.0, 102.0, 3.0),
            vec4f(4.0, 4.0, 102.0, 3.0),
            vec4f(5.0, 5.0, 102.5, 3.0),
            vec4f(5.0, 6.0, 102.5, 3.0),
            vec4f(7.0, 7.0, 103.5, 3.0),
            vec4f(9.0, 8.0, 104.5, 11.0),
        );
    let moments = online_moments_push_vec4f(
            online_moments_push_vec4f(
                online_moments_push_vec4f(
                    online_moments_push_vec4f(
                        online_moments_push_vec4f(
                            online_moments_push_vec4f(
                                online_moments_push_vec4f(
                                    online_moments_push_vec4f(
                                        online_moments_init_vec4f(),
                                        samples[0],
                                    ),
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
    return vec4(
            moments.count == 8u && within_vec4f(
                moments.mean,
                vec4f(4.9999237, 4.4999313, 102.498436, 3.999939),
                vec4f(5.0000763, 4.5000687, 102.501564, 4.000061),
            ),
            within_vec4f(
                online_stats_population_variance_vec4f(online_moments_to_stats_vec4f(moments)),
                vec4f(3.999939, 5.24992, 0.99975586, 6.999893),
                vec4f(4.000061, 5.25008, 1.0002441, 7.000107),
            ),
            within_vec4f(
                online_moments_skewness_vec4f(moments),
                vec4f(0.65600586, -0.00024414063, 0.6542969, 2.2675426),
                vec4f(0.65649414, 0.00024414063, 0.6582031, 2.268031),
            ),
            within_vec4f(
                online_moments_excess_kurtosis_vec4f(moments),
                vec4f(-0.21899414, -1.2383394, -0.22070313, 3.142613),
                vec4f(-0.21850586, -1.2378511, -0.21679688, 3.1431012),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_1_7_mixed_vec4f() -> vec4<bool> {
    let samples = array<vec4f, 8>(
            vec4f(2.0, 1.0, 101.0, 3.0),
            vec4f(4.0, 2.0, 102.0, 3.0),
            vec4f(4.0, 3.0, 102.0, 3.0),
            vec4f(4.0, 4.0, 102.0, 3.0),
            vec4f(5.0, 5.0, 102.5, 3.0),
            vec4f(5.0, 6.0, 102.5, 3.0),
            vec4f(7.0, 7.0, 103.5, 3.0),
            vec4f(9.0, 8.0, 104.5, 11.0),
        );
    let moments = online_moments_merge_vec4f(
            online_moments_push_vec4f(online_moments_init_vec4f(), samples[0]),
            online_moments_push_vec4f(
                online_moments_push_vec4f(
                    online_moments_push_vec4f(
                        online_moments_push_vec4f(
                            online_moments_push_vec4f(
                                online_moments_push_vec4f(
                                    online_moments_push_vec4f(
                                        online_moments_init_vec4f(),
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
            ),
        );
    return vec4(
            moments.count == 8u && within_vec4f(
                moments.mean,
                vec4f(4.9999237, 4.4999313, 102.498436, 3.999939),
                vec4f(5.0000763, 4.5000687, 102.501564, 4.000061),
            ),
            within_vec4f(
                online_stats_population_variance_vec4f(online_moments_to_stats_vec4f(moments)),
                vec4f(3.999939, 5.24992, 0.99975586, 6.999893),
                vec4f(4.000061, 5.25008, 1.0002441, 7.000107),
            ),
            within_vec4f(
                online_moments_skewness_vec4f(moments),
                vec4f(0.65600586, -0.00024414063, 0.6542969, 2.2675426),
                vec4f(0.65649414, 0.00024414063, 0.6582031, 2.268031),
            ),
            within_vec4f(
                online_moments_excess_kurtosis_vec4f(moments),
                vec4f(-0.21899414, -1.2383394, -0.22070313, 3.142613),
                vec4f(-0.21850586, -1.2378511, -0.21679688, 3.1431012),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_3_5_mixed_vec4f() -> vec4<bool> {
    let samples = array<vec4f, 8>(
            vec4f(2.0, 1.0, 101.0, 3.0),
            vec4f(4.0, 2.0, 102.0, 3.0),
            vec4f(4.0, 3.0, 102.0, 3.0),
            vec4f(4.0, 4.0, 102.0, 3.0),
            vec4f(5.0, 5.0, 102.5, 3.0),
            vec4f(5.0, 6.0, 102.5, 3.0),
            vec4f(7.0, 7.0, 103.5, 3.0),
            vec4f(9.0, 8.0, 104.5, 11.0),
        );
    let moments = online_moments_merge_vec4f(
            online_moments_push_vec4f(
                online_moments_push_vec4f(
                    online_moments_push_vec4f(online_moments_init_vec4f(), samples[0]),
                    samples[1],
                ),
                samples[2],
            ),
            online_moments_push_vec4f(
                online_moments_push_vec4f(
                    online_moments_push_vec4f(
                        online_moments_push_vec4f(
                            online_moments_push_vec4f(online_moments_init_vec4f(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                    samples[6],
                ),
                samples[7],
            ),
        );
    return vec4(
            moments.count == 8u && within_vec4f(
                moments.mean,
                vec4f(4.9999237, 4.4999313, 102.498436, 3.999939),
                vec4f(5.0000763, 4.5000687, 102.501564, 4.000061),
            ),
            within_vec4f(
                online_stats_population_variance_vec4f(online_moments_to_stats_vec4f(moments)),
                vec4f(3.999939, 5.24992, 0.99975586, 6.999893),
                vec4f(4.000061, 5.25008, 1.0002441, 7.000107),
            ),
            within_vec4f(
                online_moments_skewness_vec4f(moments),
                vec4f(0.65600586, -0.00024414063, 0.6542969, 2.2675426),
                vec4f(0.65649414, 0.00024414063, 0.6582031, 2.268031),
            ),
            within_vec4f(
                online_moments_excess_kurtosis_vec4f(moments),
                vec4f(-0.21899414, -1.2383394, -0.22070313, 3.142613),
                vec4f(-0.21850586, -1.2378511, -0.21679688, 3.1431012),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_5_3_reversed_mixed_vec4f() -> vec4<bool> {
    let samples = array<vec4f, 8>(
            vec4f(2.0, 1.0, 101.0, 3.0),
            vec4f(4.0, 2.0, 102.0, 3.0),
            vec4f(4.0, 3.0, 102.0, 3.0),
            vec4f(4.0, 4.0, 102.0, 3.0),
            vec4f(5.0, 5.0, 102.5, 3.0),
            vec4f(5.0, 6.0, 102.5, 3.0),
            vec4f(7.0, 7.0, 103.5, 3.0),
            vec4f(9.0, 8.0, 104.5, 11.0),
        );
    let moments = online_moments_merge_vec4f(
            online_moments_push_vec4f(
                online_moments_push_vec4f(
                    online_moments_push_vec4f(online_moments_init_vec4f(), samples[5]),
                    samples[6],
                ),
                samples[7],
            ),
            online_moments_push_vec4f(
                online_moments_push_vec4f(
                    online_moments_push_vec4f(
                        online_moments_push_vec4f(
                            online_moments_push_vec4f(online_moments_init_vec4f(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    samples[3],
                ),
                samples[4],
            ),
        );
    return vec4(
            moments.count == 8u && within_vec4f(
                moments.mean,
                vec4f(4.9999237, 4.4999313, 102.498436, 3.999939),
                vec4f(5.0000763, 4.5000687, 102.501564, 4.000061),
            ),
            within_vec4f(
                online_stats_population_variance_vec4f(online_moments_to_stats_vec4f(moments)),
                vec4f(3.999939, 5.24992, 0.99975586, 6.999893),
                vec4f(4.000061, 5.25008, 1.0002441, 7.000107),
            ),
            within_vec4f(
                online_moments_skewness_vec4f(moments),
                vec4f(0.65600586, -0.00024414063, 0.6542969, 2.2675426),
                vec4f(0.65649414, 0.00024414063, 0.6582031, 2.268031),
            ),
            within_vec4f(
                online_moments_excess_kurtosis_vec4f(moments),
                vec4f(-0.21899414, -1.2383394, -0.22070313, 3.142613),
                vec4f(-0.21850586, -1.2378511, -0.21679688, 3.1431012),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_merged_tree_mixed_vec4f() -> vec4<bool> {
    let samples = array<vec4f, 8>(
            vec4f(2.0, 1.0, 101.0, 3.0),
            vec4f(4.0, 2.0, 102.0, 3.0),
            vec4f(4.0, 3.0, 102.0, 3.0),
            vec4f(4.0, 4.0, 102.0, 3.0),
            vec4f(5.0, 5.0, 102.5, 3.0),
            vec4f(5.0, 6.0, 102.5, 3.0),
            vec4f(7.0, 7.0, 103.5, 3.0),
            vec4f(9.0, 8.0, 104.5, 11.0),
        );
    let moments = online_moments_merge_vec4f(
            online_moments_merge_vec4f(
                online_moments_push_vec4f(
                    online_moments_push_vec4f(online_moments_init_vec4f(), samples[0]),
                    samples[1],
                ),
                online_moments_push_vec4f(
                    online_moments_push_vec4f(online_moments_init_vec4f(), samples[2]),
                    samples[3],
                ),
            ),
            online_moments_merge_vec4f(
                online_moments_push_vec4f(
                    online_moments_push_vec4f(online_moments_init_vec4f(), samples[4]),
                    samples[5],
                ),
                online_moments_push_vec4f(
                    online_moments_push_vec4f(online_moments_init_vec4f(), samples[6]),
                    samples[7],
                ),
            ),
        );
    return vec4(
            moments.count == 8u && within_vec4f(
                moments.mean,
                vec4f(4.9999237, 4.4999313, 102.498436, 3.999939),
                vec4f(5.0000763, 4.5000687, 102.501564, 4.000061),
            ),
            within_vec4f(
                online_stats_population_variance_vec4f(online_moments_to_stats_vec4f(moments)),
                vec4f(3.999939, 5.24992, 0.99975586, 6.999893),
                vec4f(4.000061, 5.25008, 1.0002441, 7.000107),
            ),
            within_vec4f(
                online_moments_skewness_vec4f(moments),
                vec4f(0.65600586, -0.00024414063, 0.6542969, 2.2675426),
                vec4f(0.65649414, 0.00024414063, 0.6582031, 2.268031),
            ),
            within_vec4f(
                online_moments_excess_kurtosis_vec4f(moments),
                vec4f(-0.21899414, -1.2383394, -0.22070313, 3.142613),
                vec4f(-0.21850586, -1.2378511, -0.21679688, 3.1431012),
            ),
        );
}

// Checks the count with the mean, then the population variance, skewness and
// excess kurtosis, each against its accepted range.
@expects(vec4<bool>(true))
fn test_online_moments_pushed_after_merge_mixed_vec4f() -> vec4<bool> {
    let samples = array<vec4f, 8>(
            vec4f(2.0, 1.0, 101.0, 3.0),
            vec4f(4.0, 2.0, 102.0, 3.0),
            vec4f(4.0, 3.0, 102.0, 3.0),
            vec4f(4.0, 4.0, 102.0, 3.0),
            vec4f(5.0, 5.0, 102.5, 3.0),
            vec4f(5.0, 6.0, 102.5, 3.0),
            vec4f(7.0, 7.0, 103.5, 3.0),
            vec4f(9.0, 8.0, 104.5, 11.0),
        );
    let moments = online_moments_push_vec4f(
            online_moments_push_vec4f(
                online_moments_merge_vec4f(
                    online_moments_push_vec4f(
                        online_moments_push_vec4f(
                            online_moments_push_vec4f(online_moments_init_vec4f(), samples[0]),
                            samples[1],
                        ),
                        samples[2],
                    ),
                    online_moments_push_vec4f(
                        online_moments_push_vec4f(
                            online_moments_push_vec4f(online_moments_init_vec4f(), samples[3]),
                            samples[4],
                        ),
                        samples[5],
                    ),
                ),
                samples[6],
            ),
            samples[7],
        );
    return vec4(
            moments.count == 8u && within_vec4f(
                moments.mean,
                vec4f(4.9999237, 4.4999313, 102.498436, 3.999939),
                vec4f(5.0000763, 4.5000687, 102.501564, 4.000061),
            ),
            within_vec4f(
                online_stats_population_variance_vec4f(online_moments_to_stats_vec4f(moments)),
                vec4f(3.999939, 5.24992, 0.99975586, 6.999893),
                vec4f(4.000061, 5.25008, 1.0002441, 7.000107),
            ),
            within_vec4f(
                online_moments_skewness_vec4f(moments),
                vec4f(0.65600586, -0.00024414063, 0.6542969, 2.2675426),
                vec4f(0.65649414, 0.00024414063, 0.6582031, 2.268031),
            ),
            within_vec4f(
                online_moments_excess_kurtosis_vec4f(moments),
                vec4f(-0.21899414, -1.2383394, -0.22070313, 3.142613),
                vec4f(-0.21850586, -1.2378511, -0.21679688, 3.1431012),
            ),
        );
}

// Reproduces the example in the `nibe_gpu::stats::moments` module introduction
// so its results are tested alongside the library.
fn module_example_summarize() -> vec2f {
    var first = online_moments_init_f32();
    first = online_moments_push_f32(first, 1.0);
    first = online_moments_push_f32(first, 2.0);

    var second = online_moments_init_f32();
    second = online_moments_push_f32(second, 3.0);
    second = online_moments_push_f32(second, 10.0);

    let total = online_moments_merge_f32(first, second);
    return vec2f(online_moments_skewness_f32(total), online_moments_excess_kurtosis_f32(total));
}

// Samples `1, 2, 3, 10` have mean `4`, `m2 = 50`, `m3 = 180` and `m4 = 1394`:
// skewness `2 * 180 / 50^1.5 = 1.0182338` and excess kurtosis
// `4 * 1394 / 50^2 - 3 = -0.7696`. Allow an absolute 2^-12 for each.
@expects(true)
fn test_online_moments_module_example() -> bool {
    let result = module_example_summarize();
    return within_vec2f(result, vec2f(1.0179896, -0.7698441), vec2f(1.0184779, -0.7693559));
}

// A new accumulator must have `count` zero and every other field zero.
@expects(vec2<bool>(true))
fn test_online_moments_init_f32() -> vec2<bool> {
    let moments = online_moments_init_f32();
    return vec2(
            moments.count == 0u && all(moments.mean == 0.0),
            all(moments.m2 == 0.0) && all(moments.m3 == 0.0) && all(moments.m4 == 0.0),
        );
}

// After the first sample, the mean must equal that sample, the sums must be
// zero, and skewness and kurtosis must return zero.
@expects(vec4<bool>(true))
fn test_online_moments_single_sample_f32() -> vec4<bool> {
    let moments = online_moments_push_f32(online_moments_init_f32(), -3.5);
    return vec4(
            moments.count == 1u && all(moments.mean == -3.5),
            all(moments.m2 == 0.0) && all(moments.m3 == 0.0) && all(moments.m4 == 0.0),
            all(online_moments_skewness_f32(moments) == 0.0),
            all(online_moments_excess_kurtosis_f32(moments) == 0.0),
        );
}

// An empty summary must return zero from skewness and kurtosis.
@expects(vec2<bool>(true))
fn test_online_moments_empty_f32() -> vec2<bool> {
    let moments = online_moments_init_f32();
    return vec2(
            all(online_moments_skewness_f32(moments) == 0.0),
            all(online_moments_excess_kurtosis_f32(moments) == 0.0),
        );
}

// With fewer than two samples, skewness and kurtosis must return zero even if
// the sums are nonzero.
@expects(vec4<bool>(true))
fn test_online_moments_small_count_ignores_sums_f32() -> vec4<bool> {
    let empty = OnlineMoments_f32(0u, 2.5, 6.0, -4.0, 20.0);
    let single = OnlineMoments_f32(1u, 2.5, 6.0, -4.0, 20.0);
    return vec4(
            all(online_moments_skewness_f32(empty) == 0.0),
            all(online_moments_excess_kurtosis_f32(empty) == 0.0),
            all(online_moments_skewness_f32(single) == 0.0),
            all(online_moments_excess_kurtosis_f32(single) == 0.0),
        );
}

// Pushing the same value three times leaves every sum exactly zero, since
// each difference from the mean is zero. Skewness and kurtosis must then be
// zero.
@expects(vec3<bool>(true))
fn test_online_moments_constant_samples_f32() -> vec3<bool> {
    var moments = online_moments_init_f32();
    moments = online_moments_push_f32(moments, -3.5);
    moments = online_moments_push_f32(moments, -3.5);
    moments = online_moments_push_f32(moments, -3.5);
    return vec3(
            moments.count == 3u && all(moments.m2 == 0.0),
            all(online_moments_skewness_f32(moments) == 0.0),
            all(online_moments_excess_kurtosis_f32(moments) == 0.0),
        );
}

// Adding the first sample must replace any leftover fields in a summary whose
// `count` is zero.
@expects(vec3<bool>(true))
fn test_online_moments_push_ignores_empty_fields_f32() -> vec3<bool> {
    let empty = OnlineMoments_f32(0u, 2.5, 6.0, -4.0, 20.0);
    let moments = online_moments_push_f32(empty, -3.5);
    return vec3(
            moments.count == 1u && all(moments.mean == -3.5),
            all(moments.m2 == 0.0),
            all(moments.m3 == 0.0) && all(moments.m4 == 0.0),
        );
}

// An empty summary on either side of a merge must leave the other summary
// unchanged, even if the empty summary has nonzero fields.
@expects(vec4<bool>(true))
fn test_online_moments_merge_empty_side_f32() -> vec4<bool> {
    let full = OnlineMoments_f32(3u, 2.5, 6.0, -4.0, 20.0);
    let empty = online_moments_init_f32();
    let stale = OnlineMoments_f32(0u, -3.5, 20.0, 6.0, -4.0);
    let left = online_moments_merge_f32(empty, full);
    let right = online_moments_merge_f32(full, stale);
    return vec4(
            left.count == 3u && right.count == 3u,
            all(left.mean == 2.5) && all(right.mean == 2.5),
            all(left.m2 == 6.0) && all(left.m3 == -4.0) && all(left.m4 == 20.0),
            all(right.m2 == 6.0) && all(right.m3 == -4.0) && all(right.m4 == 20.0),
        );
}

// Merging two empty summaries must leave `count` zero. The next push must
// start a fresh summary, ignoring any leftover fields.
@expects(vec3<bool>(true))
fn test_online_moments_merge_both_empty_f32() -> vec3<bool> {
    let empty = online_moments_init_f32();
    let stale = OnlineMoments_f32(0u, 2.5, 6.0, -4.0, 20.0);
    let merged = online_moments_merge_f32(empty, stale);
    let moments = online_moments_push_f32(merged, -3.5);
    return vec3(
            merged.count == 0u,
            moments.count == 1u && all(moments.mean == -3.5),
            all(moments.m2 == 0.0) && all(moments.m3 == 0.0) && all(moments.m4 == 0.0),
        );
}

// Conversion must carry over `count`, `mean` and `m2`, each from its own
// field. Every field holds a different value so a mix-up is visible.
@expects(vec3<bool>(true))
fn test_online_moments_to_stats_f32() -> vec3<bool> {
    let stats = online_moments_to_stats_f32(OnlineMoments_f32(6u, 2.5, 6.0, -4.0, 20.0));
    return vec3(stats.count == 6u, all(stats.mean == 2.5), all(stats.m2 == 6.0));
}

// A new accumulator must have `count` zero and every other field zero.
@expects(vec2<bool>(true))
fn test_online_moments_init_vec2f() -> vec2<bool> {
    let moments = online_moments_init_vec2f();
    return vec2(
            moments.count == 0u && all(moments.mean == vec2f(0.0)),
            all(moments.m2 == vec2f(0.0)) && all(moments.m3 == vec2f(0.0))
            && all(moments.m4 == vec2f(0.0)),
        );
}

// After the first sample, the mean must equal that sample, the sums must be
// zero, and skewness and kurtosis must return zero.
@expects(vec4<bool>(true))
fn test_online_moments_single_sample_vec2f() -> vec4<bool> {
    let moments = online_moments_push_vec2f(online_moments_init_vec2f(), vec2f(-3.5, 0.75));
    return vec4(
            moments.count == 1u && all(moments.mean == vec2f(-3.5, 0.75)),
            all(moments.m2 == vec2f(0.0)) && all(moments.m3 == vec2f(0.0))
            && all(moments.m4 == vec2f(0.0)),
            all(online_moments_skewness_vec2f(moments) == vec2f(0.0)),
            all(online_moments_excess_kurtosis_vec2f(moments) == vec2f(0.0)),
        );
}

// An empty summary must return zero from skewness and kurtosis.
@expects(vec2<bool>(true))
fn test_online_moments_empty_vec2f() -> vec2<bool> {
    let moments = online_moments_init_vec2f();
    return vec2(
            all(online_moments_skewness_vec2f(moments) == vec2f(0.0)),
            all(online_moments_excess_kurtosis_vec2f(moments) == vec2f(0.0)),
        );
}

// With fewer than two samples, skewness and kurtosis must return zero even if
// the sums are nonzero.
@expects(vec4<bool>(true))
fn test_online_moments_small_count_ignores_sums_vec2f() -> vec4<bool> {
    let empty = OnlineMoments_vec2f(
            0u,
            vec2f(2.5, -6.0),
            vec2f(6.0, 0.25),
            vec2f(-4.0, 7.5),
            vec2f(20.0, 3.0),
        );
    let single = OnlineMoments_vec2f(
            1u,
            vec2f(2.5, -6.0),
            vec2f(6.0, 0.25),
            vec2f(-4.0, 7.5),
            vec2f(20.0, 3.0),
        );
    return vec4(
            all(online_moments_skewness_vec2f(empty) == vec2f(0.0)),
            all(online_moments_excess_kurtosis_vec2f(empty) == vec2f(0.0)),
            all(online_moments_skewness_vec2f(single) == vec2f(0.0)),
            all(online_moments_excess_kurtosis_vec2f(single) == vec2f(0.0)),
        );
}

// Pushing the same value three times leaves every sum exactly zero, since
// each difference from the mean is zero. Skewness and kurtosis must then be
// zero.
@expects(vec3<bool>(true))
fn test_online_moments_constant_samples_vec2f() -> vec3<bool> {
    var moments = online_moments_init_vec2f();
    moments = online_moments_push_vec2f(moments, vec2f(-3.5, 0.75));
    moments = online_moments_push_vec2f(moments, vec2f(-3.5, 0.75));
    moments = online_moments_push_vec2f(moments, vec2f(-3.5, 0.75));
    return vec3(
            moments.count == 3u && all(moments.m2 == vec2f(0.0)),
            all(online_moments_skewness_vec2f(moments) == vec2f(0.0)),
            all(online_moments_excess_kurtosis_vec2f(moments) == vec2f(0.0)),
        );
}

// Adding the first sample must replace any leftover fields in a summary whose
// `count` is zero.
@expects(vec3<bool>(true))
fn test_online_moments_push_ignores_empty_fields_vec2f() -> vec3<bool> {
    let empty = OnlineMoments_vec2f(
            0u,
            vec2f(2.5, -6.0),
            vec2f(6.0, 0.25),
            vec2f(-4.0, 7.5),
            vec2f(20.0, 3.0),
        );
    let moments = online_moments_push_vec2f(empty, vec2f(-3.5, 0.75));
    return vec3(
            moments.count == 1u && all(moments.mean == vec2f(-3.5, 0.75)),
            all(moments.m2 == vec2f(0.0)),
            all(moments.m3 == vec2f(0.0)) && all(moments.m4 == vec2f(0.0)),
        );
}

// An empty summary on either side of a merge must leave the other summary
// unchanged, even if the empty summary has nonzero fields.
@expects(vec4<bool>(true))
fn test_online_moments_merge_empty_side_vec2f() -> vec4<bool> {
    let full = OnlineMoments_vec2f(
            3u,
            vec2f(2.5, -6.0),
            vec2f(6.0, 0.25),
            vec2f(-4.0, 7.5),
            vec2f(20.0, 3.0),
        );
    let empty = online_moments_init_vec2f();
    let stale = OnlineMoments_vec2f(
            0u,
            vec2f(-3.5, 0.75),
            vec2f(20.0, 3.0),
            vec2f(6.0, 0.25),
            vec2f(-4.0, 7.5),
        );
    let left = online_moments_merge_vec2f(empty, full);
    let right = online_moments_merge_vec2f(full, stale);
    return vec4(
            left.count == 3u && right.count == 3u,
            all(left.mean == vec2f(2.5, -6.0)) && all(right.mean == vec2f(2.5, -6.0)),
            all(left.m2 == vec2f(6.0, 0.25)) && all(left.m3 == vec2f(-4.0, 7.5))
            && all(left.m4 == vec2f(20.0, 3.0)),
            all(right.m2 == vec2f(6.0, 0.25)) && all(right.m3 == vec2f(-4.0, 7.5))
            && all(right.m4 == vec2f(20.0, 3.0)),
        );
}

// Merging two empty summaries must leave `count` zero. The next push must
// start a fresh summary, ignoring any leftover fields.
@expects(vec3<bool>(true))
fn test_online_moments_merge_both_empty_vec2f() -> vec3<bool> {
    let empty = online_moments_init_vec2f();
    let stale = OnlineMoments_vec2f(
            0u,
            vec2f(2.5, -6.0),
            vec2f(6.0, 0.25),
            vec2f(-4.0, 7.5),
            vec2f(20.0, 3.0),
        );
    let merged = online_moments_merge_vec2f(empty, stale);
    let moments = online_moments_push_vec2f(merged, vec2f(-3.5, 0.75));
    return vec3(
            merged.count == 0u,
            moments.count == 1u && all(moments.mean == vec2f(-3.5, 0.75)),
            all(moments.m2 == vec2f(0.0)) && all(moments.m3 == vec2f(0.0))
            && all(moments.m4 == vec2f(0.0)),
        );
}

// Conversion must carry over `count`, `mean` and `m2`, each from its own
// field. Every field holds a different value so a mix-up is visible.
@expects(vec3<bool>(true))
fn test_online_moments_to_stats_vec2f() -> vec3<bool> {
    let stats = online_moments_to_stats_vec2f(
            OnlineMoments_vec2f(
                6u,
                vec2f(2.5, -6.0),
                vec2f(6.0, 0.25),
                vec2f(-4.0, 7.5),
                vec2f(20.0, 3.0),
            ),
        );
    return vec3(
            stats.count == 6u,
            all(stats.mean == vec2f(2.5, -6.0)),
            all(stats.m2 == vec2f(6.0, 0.25)),
        );
}

// A new accumulator must have `count` zero and every other field zero.
@expects(vec2<bool>(true))
fn test_online_moments_init_vec3f() -> vec2<bool> {
    let moments = online_moments_init_vec3f();
    return vec2(
            moments.count == 0u && all(moments.mean == vec3f(0.0)),
            all(moments.m2 == vec3f(0.0)) && all(moments.m3 == vec3f(0.0))
            && all(moments.m4 == vec3f(0.0)),
        );
}

// After the first sample, the mean must equal that sample, the sums must be
// zero, and skewness and kurtosis must return zero.
@expects(vec4<bool>(true))
fn test_online_moments_single_sample_vec3f() -> vec4<bool> {
    let moments = online_moments_push_vec3f(
            online_moments_init_vec3f(),
            vec3f(-3.5, 0.75, 1024.25),
        );
    return vec4(
            moments.count == 1u && all(moments.mean == vec3f(-3.5, 0.75, 1024.25)),
            all(moments.m2 == vec3f(0.0)) && all(moments.m3 == vec3f(0.0))
            && all(moments.m4 == vec3f(0.0)),
            all(online_moments_skewness_vec3f(moments) == vec3f(0.0)),
            all(online_moments_excess_kurtosis_vec3f(moments) == vec3f(0.0)),
        );
}

// An empty summary must return zero from skewness and kurtosis.
@expects(vec2<bool>(true))
fn test_online_moments_empty_vec3f() -> vec2<bool> {
    let moments = online_moments_init_vec3f();
    return vec2(
            all(online_moments_skewness_vec3f(moments) == vec3f(0.0)),
            all(online_moments_excess_kurtosis_vec3f(moments) == vec3f(0.0)),
        );
}

// With fewer than two samples, skewness and kurtosis must return zero even if
// the sums are nonzero.
@expects(vec4<bool>(true))
fn test_online_moments_small_count_ignores_sums_vec3f() -> vec4<bool> {
    let empty = OnlineMoments_vec3f(
            0u,
            vec3f(2.5, -6.0, 0.5),
            vec3f(6.0, 0.25, 12.0),
            vec3f(-4.0, 7.5, 0.125),
            vec3f(20.0, 3.0, 50.0),
        );
    let single = OnlineMoments_vec3f(
            1u,
            vec3f(2.5, -6.0, 0.5),
            vec3f(6.0, 0.25, 12.0),
            vec3f(-4.0, 7.5, 0.125),
            vec3f(20.0, 3.0, 50.0),
        );
    return vec4(
            all(online_moments_skewness_vec3f(empty) == vec3f(0.0)),
            all(online_moments_excess_kurtosis_vec3f(empty) == vec3f(0.0)),
            all(online_moments_skewness_vec3f(single) == vec3f(0.0)),
            all(online_moments_excess_kurtosis_vec3f(single) == vec3f(0.0)),
        );
}

// Pushing the same value three times leaves every sum exactly zero, since
// each difference from the mean is zero. Skewness and kurtosis must then be
// zero.
@expects(vec3<bool>(true))
fn test_online_moments_constant_samples_vec3f() -> vec3<bool> {
    var moments = online_moments_init_vec3f();
    moments = online_moments_push_vec3f(moments, vec3f(-3.5, 0.75, 1024.25));
    moments = online_moments_push_vec3f(moments, vec3f(-3.5, 0.75, 1024.25));
    moments = online_moments_push_vec3f(moments, vec3f(-3.5, 0.75, 1024.25));
    return vec3(
            moments.count == 3u && all(moments.m2 == vec3f(0.0)),
            all(online_moments_skewness_vec3f(moments) == vec3f(0.0)),
            all(online_moments_excess_kurtosis_vec3f(moments) == vec3f(0.0)),
        );
}

// Adding the first sample must replace any leftover fields in a summary whose
// `count` is zero.
@expects(vec3<bool>(true))
fn test_online_moments_push_ignores_empty_fields_vec3f() -> vec3<bool> {
    let empty = OnlineMoments_vec3f(
            0u,
            vec3f(2.5, -6.0, 0.5),
            vec3f(6.0, 0.25, 12.0),
            vec3f(-4.0, 7.5, 0.125),
            vec3f(20.0, 3.0, 50.0),
        );
    let moments = online_moments_push_vec3f(empty, vec3f(-3.5, 0.75, 1024.25));
    return vec3(
            moments.count == 1u && all(moments.mean == vec3f(-3.5, 0.75, 1024.25)),
            all(moments.m2 == vec3f(0.0)),
            all(moments.m3 == vec3f(0.0)) && all(moments.m4 == vec3f(0.0)),
        );
}

// An empty summary on either side of a merge must leave the other summary
// unchanged, even if the empty summary has nonzero fields.
@expects(vec4<bool>(true))
fn test_online_moments_merge_empty_side_vec3f() -> vec4<bool> {
    let full = OnlineMoments_vec3f(
            3u,
            vec3f(2.5, -6.0, 0.5),
            vec3f(6.0, 0.25, 12.0),
            vec3f(-4.0, 7.5, 0.125),
            vec3f(20.0, 3.0, 50.0),
        );
    let empty = online_moments_init_vec3f();
    let stale = OnlineMoments_vec3f(
            0u,
            vec3f(-3.5, 0.75, 1024.25),
            vec3f(20.0, 3.0, 50.0),
            vec3f(6.0, 0.25, 12.0),
            vec3f(-4.0, 7.5, 0.125),
        );
    let left = online_moments_merge_vec3f(empty, full);
    let right = online_moments_merge_vec3f(full, stale);
    return vec4(
            left.count == 3u && right.count == 3u,
            all(left.mean == vec3f(2.5, -6.0, 0.5)) && all(right.mean == vec3f(2.5, -6.0, 0.5)),
            all(left.m2 == vec3f(6.0, 0.25, 12.0)) && all(left.m3 == vec3f(-4.0, 7.5, 0.125))
            && all(left.m4 == vec3f(20.0, 3.0, 50.0)),
            all(right.m2 == vec3f(6.0, 0.25, 12.0)) && all(right.m3 == vec3f(-4.0, 7.5, 0.125))
            && all(right.m4 == vec3f(20.0, 3.0, 50.0)),
        );
}

// Merging two empty summaries must leave `count` zero. The next push must
// start a fresh summary, ignoring any leftover fields.
@expects(vec3<bool>(true))
fn test_online_moments_merge_both_empty_vec3f() -> vec3<bool> {
    let empty = online_moments_init_vec3f();
    let stale = OnlineMoments_vec3f(
            0u,
            vec3f(2.5, -6.0, 0.5),
            vec3f(6.0, 0.25, 12.0),
            vec3f(-4.0, 7.5, 0.125),
            vec3f(20.0, 3.0, 50.0),
        );
    let merged = online_moments_merge_vec3f(empty, stale);
    let moments = online_moments_push_vec3f(merged, vec3f(-3.5, 0.75, 1024.25));
    return vec3(
            merged.count == 0u,
            moments.count == 1u && all(moments.mean == vec3f(-3.5, 0.75, 1024.25)),
            all(moments.m2 == vec3f(0.0)) && all(moments.m3 == vec3f(0.0))
            && all(moments.m4 == vec3f(0.0)),
        );
}

// Conversion must carry over `count`, `mean` and `m2`, each from its own
// field. Every field holds a different value so a mix-up is visible.
@expects(vec3<bool>(true))
fn test_online_moments_to_stats_vec3f() -> vec3<bool> {
    let stats = online_moments_to_stats_vec3f(
            OnlineMoments_vec3f(
                6u,
                vec3f(2.5, -6.0, 0.5),
                vec3f(6.0, 0.25, 12.0),
                vec3f(-4.0, 7.5, 0.125),
                vec3f(20.0, 3.0, 50.0),
            ),
        );
    return vec3(
            stats.count == 6u,
            all(stats.mean == vec3f(2.5, -6.0, 0.5)),
            all(stats.m2 == vec3f(6.0, 0.25, 12.0)),
        );
}

// A new accumulator must have `count` zero and every other field zero.
@expects(vec2<bool>(true))
fn test_online_moments_init_vec4f() -> vec2<bool> {
    let moments = online_moments_init_vec4f();
    return vec2(
            moments.count == 0u && all(moments.mean == vec4f(0.0)),
            all(moments.m2 == vec4f(0.0)) && all(moments.m3 == vec4f(0.0))
            && all(moments.m4 == vec4f(0.0)),
        );
}

// After the first sample, the mean must equal that sample, the sums must be
// zero, and skewness and kurtosis must return zero.
@expects(vec4<bool>(true))
fn test_online_moments_single_sample_vec4f() -> vec4<bool> {
    let moments = online_moments_push_vec4f(
            online_moments_init_vec4f(),
            vec4f(-3.5, 0.75, 1024.25, -0.125),
        );
    return vec4(
            moments.count == 1u && all(moments.mean == vec4f(-3.5, 0.75, 1024.25, -0.125)),
            all(moments.m2 == vec4f(0.0)) && all(moments.m3 == vec4f(0.0))
            && all(moments.m4 == vec4f(0.0)),
            all(online_moments_skewness_vec4f(moments) == vec4f(0.0)),
            all(online_moments_excess_kurtosis_vec4f(moments) == vec4f(0.0)),
        );
}

// An empty summary must return zero from skewness and kurtosis.
@expects(vec2<bool>(true))
fn test_online_moments_empty_vec4f() -> vec2<bool> {
    let moments = online_moments_init_vec4f();
    return vec2(
            all(online_moments_skewness_vec4f(moments) == vec4f(0.0)),
            all(online_moments_excess_kurtosis_vec4f(moments) == vec4f(0.0)),
        );
}

// With fewer than two samples, skewness and kurtosis must return zero even if
// the sums are nonzero.
@expects(vec4<bool>(true))
fn test_online_moments_small_count_ignores_sums_vec4f() -> vec4<bool> {
    let empty = OnlineMoments_vec4f(
            0u,
            vec4f(2.5, -6.0, 0.5, 300.0),
            vec4f(6.0, 0.25, 12.0, 1.5),
            vec4f(-4.0, 7.5, 0.125, 9.0),
            vec4f(20.0, 3.0, 50.0, 0.5),
        );
    let single = OnlineMoments_vec4f(
            1u,
            vec4f(2.5, -6.0, 0.5, 300.0),
            vec4f(6.0, 0.25, 12.0, 1.5),
            vec4f(-4.0, 7.5, 0.125, 9.0),
            vec4f(20.0, 3.0, 50.0, 0.5),
        );
    return vec4(
            all(online_moments_skewness_vec4f(empty) == vec4f(0.0)),
            all(online_moments_excess_kurtosis_vec4f(empty) == vec4f(0.0)),
            all(online_moments_skewness_vec4f(single) == vec4f(0.0)),
            all(online_moments_excess_kurtosis_vec4f(single) == vec4f(0.0)),
        );
}

// Pushing the same value three times leaves every sum exactly zero, since
// each difference from the mean is zero. Skewness and kurtosis must then be
// zero.
@expects(vec3<bool>(true))
fn test_online_moments_constant_samples_vec4f() -> vec3<bool> {
    var moments = online_moments_init_vec4f();
    moments = online_moments_push_vec4f(moments, vec4f(-3.5, 0.75, 1024.25, -0.125));
    moments = online_moments_push_vec4f(moments, vec4f(-3.5, 0.75, 1024.25, -0.125));
    moments = online_moments_push_vec4f(moments, vec4f(-3.5, 0.75, 1024.25, -0.125));
    return vec3(
            moments.count == 3u && all(moments.m2 == vec4f(0.0)),
            all(online_moments_skewness_vec4f(moments) == vec4f(0.0)),
            all(online_moments_excess_kurtosis_vec4f(moments) == vec4f(0.0)),
        );
}

// Adding the first sample must replace any leftover fields in a summary whose
// `count` is zero.
@expects(vec3<bool>(true))
fn test_online_moments_push_ignores_empty_fields_vec4f() -> vec3<bool> {
    let empty = OnlineMoments_vec4f(
            0u,
            vec4f(2.5, -6.0, 0.5, 300.0),
            vec4f(6.0, 0.25, 12.0, 1.5),
            vec4f(-4.0, 7.5, 0.125, 9.0),
            vec4f(20.0, 3.0, 50.0, 0.5),
        );
    let moments = online_moments_push_vec4f(empty, vec4f(-3.5, 0.75, 1024.25, -0.125));
    return vec3(
            moments.count == 1u && all(moments.mean == vec4f(-3.5, 0.75, 1024.25, -0.125)),
            all(moments.m2 == vec4f(0.0)),
            all(moments.m3 == vec4f(0.0)) && all(moments.m4 == vec4f(0.0)),
        );
}

// An empty summary on either side of a merge must leave the other summary
// unchanged, even if the empty summary has nonzero fields.
@expects(vec4<bool>(true))
fn test_online_moments_merge_empty_side_vec4f() -> vec4<bool> {
    let full = OnlineMoments_vec4f(
            3u,
            vec4f(2.5, -6.0, 0.5, 300.0),
            vec4f(6.0, 0.25, 12.0, 1.5),
            vec4f(-4.0, 7.5, 0.125, 9.0),
            vec4f(20.0, 3.0, 50.0, 0.5),
        );
    let empty = online_moments_init_vec4f();
    let stale = OnlineMoments_vec4f(
            0u,
            vec4f(-3.5, 0.75, 1024.25, -0.125),
            vec4f(20.0, 3.0, 50.0, 0.5),
            vec4f(6.0, 0.25, 12.0, 1.5),
            vec4f(-4.0, 7.5, 0.125, 9.0),
        );
    let left = online_moments_merge_vec4f(empty, full);
    let right = online_moments_merge_vec4f(full, stale);
    return vec4(
            left.count == 3u && right.count == 3u,
            all(left.mean == vec4f(2.5, -6.0, 0.5, 300.0))
            && all(right.mean == vec4f(2.5, -6.0, 0.5, 300.0)),
            all(left.m2 == vec4f(6.0, 0.25, 12.0, 1.5))
            && all(left.m3 == vec4f(-4.0, 7.5, 0.125, 9.0))
            && all(left.m4 == vec4f(20.0, 3.0, 50.0, 0.5)),
            all(right.m2 == vec4f(6.0, 0.25, 12.0, 1.5))
            && all(right.m3 == vec4f(-4.0, 7.5, 0.125, 9.0))
            && all(right.m4 == vec4f(20.0, 3.0, 50.0, 0.5)),
        );
}

// Merging two empty summaries must leave `count` zero. The next push must
// start a fresh summary, ignoring any leftover fields.
@expects(vec3<bool>(true))
fn test_online_moments_merge_both_empty_vec4f() -> vec3<bool> {
    let empty = online_moments_init_vec4f();
    let stale = OnlineMoments_vec4f(
            0u,
            vec4f(2.5, -6.0, 0.5, 300.0),
            vec4f(6.0, 0.25, 12.0, 1.5),
            vec4f(-4.0, 7.5, 0.125, 9.0),
            vec4f(20.0, 3.0, 50.0, 0.5),
        );
    let merged = online_moments_merge_vec4f(empty, stale);
    let moments = online_moments_push_vec4f(merged, vec4f(-3.5, 0.75, 1024.25, -0.125));
    return vec3(
            merged.count == 0u,
            moments.count == 1u && all(moments.mean == vec4f(-3.5, 0.75, 1024.25, -0.125)),
            all(moments.m2 == vec4f(0.0)) && all(moments.m3 == vec4f(0.0))
            && all(moments.m4 == vec4f(0.0)),
        );
}

// Conversion must carry over `count`, `mean` and `m2`, each from its own
// field. Every field holds a different value so a mix-up is visible.
@expects(vec3<bool>(true))
fn test_online_moments_to_stats_vec4f() -> vec3<bool> {
    let stats = online_moments_to_stats_vec4f(
            OnlineMoments_vec4f(
                6u,
                vec4f(2.5, -6.0, 0.5, 300.0),
                vec4f(6.0, 0.25, 12.0, 1.5),
                vec4f(-4.0, 7.5, 0.125, 9.0),
                vec4f(20.0, 3.0, 50.0, 0.5),
            ),
        );
    return vec3(
            stats.count == 6u,
            all(stats.mean == vec4f(2.5, -6.0, 0.5, 300.0)),
            all(stats.m2 == vec4f(6.0, 0.25, 12.0, 1.5)),
        );
}

// Components whose `m2` is zero must return zero skewness and kurtosis, while
// the other components keep their values. Those components hold the sums of
// samples `1, 2, 3, 10`: count `4`, `m2 = 50`, `m3 = 180`, `m4 = 1394`, so
// skewness `1.0182338` and excess kurtosis `-0.7696`. Allow an absolute 2^-12.
// The zero components accept a tiny range so either sign of zero passes.
@expects(vec2<bool>(true))
fn test_online_moments_zero_m2_component_vec2f() -> vec2<bool> {
    let moments = OnlineMoments_vec2f(
            4u,
            vec2f(4.0),
            vec2f(0.0, 50.0),
            vec2f(7.0, 180.0),
            vec2f(9.0, 1394.0),
        );
    return vec2(
            within_vec2f(
                online_moments_skewness_vec2f(moments),
                vec2f(-0.000001, 1.0179896),
                vec2f(0.000001, 1.0184779),
            ),
            within_vec2f(
                online_moments_excess_kurtosis_vec2f(moments),
                vec2f(-0.000001, -0.7698441),
                vec2f(0.000001, -0.7693559),
            ),
        );
}

// Components whose `m2` is zero must return zero skewness and kurtosis, while
// the other components keep their values. Those components hold the sums of
// samples `1, 2, 3, 10`: count `4`, `m2 = 50`, `m3 = 180`, `m4 = 1394`, so
// skewness `1.0182338` and excess kurtosis `-0.7696`. Allow an absolute 2^-12.
// The zero components accept a tiny range so either sign of zero passes.
@expects(vec2<bool>(true))
fn test_online_moments_zero_m2_component_vec3f() -> vec2<bool> {
    let moments = OnlineMoments_vec3f(
            4u,
            vec3f(4.0),
            vec3f(0.0, 50.0, 0.0),
            vec3f(7.0, 180.0, 7.0),
            vec3f(9.0, 1394.0, 9.0),
        );
    return vec2(
            within_vec3f(
                online_moments_skewness_vec3f(moments),
                vec3f(-0.000001, 1.0179896, -0.000001),
                vec3f(0.000001, 1.0184779, 0.000001),
            ),
            within_vec3f(
                online_moments_excess_kurtosis_vec3f(moments),
                vec3f(-0.000001, -0.7698441, -0.000001),
                vec3f(0.000001, -0.7693559, 0.000001),
            ),
        );
}

// Components whose `m2` is zero must return zero skewness and kurtosis, while
// the other components keep their values. Those components hold the sums of
// samples `1, 2, 3, 10`: count `4`, `m2 = 50`, `m3 = 180`, `m4 = 1394`, so
// skewness `1.0182338` and excess kurtosis `-0.7696`. Allow an absolute 2^-12.
// The zero components accept a tiny range so either sign of zero passes.
@expects(vec2<bool>(true))
fn test_online_moments_zero_m2_component_vec4f() -> vec2<bool> {
    let moments = OnlineMoments_vec4f(
            4u,
            vec4f(4.0),
            vec4f(0.0, 50.0, 0.0, 50.0),
            vec4f(7.0, 180.0, 7.0, 180.0),
            vec4f(9.0, 1394.0, 9.0, 1394.0),
        );
    return vec2(
            within_vec4f(
                online_moments_skewness_vec4f(moments),
                vec4f(-0.000001, 1.0179896, -0.000001, 1.0179896),
                vec4f(0.000001, 1.0184779, 0.000001, 1.0184779),
            ),
            within_vec4f(
                online_moments_excess_kurtosis_vec4f(moments),
                vec4f(-0.000001, -0.7698441, -0.000001, -0.7698441),
                vec4f(0.000001, -0.7693559, 0.000001, -0.7693559),
            ),
        );
}

// Samples `-2^20` and `2^20` sit at the documented limit and differ by 2^21,
// so their fourth power is 2^84. Exactly: mean `0`, `m2 = 2^41`, `m3 = 0`,
// `m4 = 2^81`, skewness `0` and excess kurtosis `2 * 2^81 / 2^82 - 3 = -2`.
// Accept the mean within `2` (2^-19 of the spread), `m2` and `m4` within a
// relative 2^-16, and skewness and kurtosis within an absolute 2^-12.

@expects(vec4<bool>(true))
fn test_online_moments_push_limit_pair_f32() -> vec4<bool> {
    let moments = online_moments_push_f32(
            online_moments_push_f32(online_moments_init_f32(), -1048576.0),
            1048576.0,
        );
    return vec4(
            moments.count == 2u && within_f32(moments.mean, -2.0, 2.0),
            within_f32(moments.m2, 2198989700000.0, 2199056800000.0),
            within_f32(moments.m4, 2417814700000000000000000.0, 2417888500000000000000000.0),
            within_f32(online_moments_skewness_f32(moments), -0.00024414063, 0.00024414063)
            && within_f32(online_moments_excess_kurtosis_f32(moments), -2.0002441, -1.9997559),
        );
}

@expects(vec4<bool>(true))
fn test_online_moments_merge_limit_pair_f32() -> vec4<bool> {
    let low = online_moments_push_f32(online_moments_init_f32(), -1048576.0);
    let high = online_moments_push_f32(online_moments_init_f32(), 1048576.0);
    let moments = online_moments_merge_f32(low, high);
    return vec4(
            moments.count == 2u && within_f32(moments.mean, -2.0, 2.0),
            within_f32(moments.m2, 2198989700000.0, 2199056800000.0),
            within_f32(moments.m4, 2417814700000000000000000.0, 2417888500000000000000000.0),
            within_f32(online_moments_skewness_f32(moments), -0.00024414063, 0.00024414063)
            && within_f32(online_moments_excess_kurtosis_f32(moments), -2.0002441, -1.9997559),
        );
}

// A hand-built summary with `m2` zero but nonzero `m3` and `m4` must still
// return zero skewness and kurtosis.
@expects(vec2<bool>(true))
fn test_online_moments_zero_m2_f32() -> vec2<bool> {
    let moments = OnlineMoments_f32(5u, 1.5, 0.0, 7.0, 9.0);
    return vec2(
            online_moments_skewness_f32(moments) == 0.0,
            online_moments_excess_kurtosis_f32(moments) == 0.0,
        );
}

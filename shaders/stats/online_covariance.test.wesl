// Generated from src/shaders/stats/online_covariance.test.wesl.j2. Do not edit.
import nibe_gpu::stats::online::{
    OnlineCovariance_f32,
    online_covariance_init_f32,
    online_covariance_merge_f32,
    online_covariance_population_f32,
    online_covariance_push_f32,
    online_covariance_sample_f32
};

import nibe_gpu::stats::online::{
    OnlineCovariance_vec2f,
    online_covariance_init_vec2f,
    online_covariance_merge_vec2f,
    online_covariance_population_vec2f,
    online_covariance_push_vec2f,
    online_covariance_sample_vec2f
};

import nibe_gpu::stats::online::{
    OnlineCovariance_vec3f,
    online_covariance_init_vec3f,
    online_covariance_merge_vec3f,
    online_covariance_population_vec3f,
    online_covariance_push_vec3f,
    online_covariance_sample_vec3f
};

import nibe_gpu::stats::online::{
    OnlineCovariance_vec4f,
    online_covariance_init_vec4f,
    online_covariance_merge_vec4f,
    online_covariance_population_vec4f,
    online_covariance_push_vec4f,
    online_covariance_sample_vec4f
};

// Compare results with fixed ranges of `f32` bit patterns, calculated from
// exact rational statistics with a relative allowance for rounding.
// Use 2^-16 for the means and most covariances, and 2^-7 for the covariances
// of the data offset by `10000`.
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

// Each dataset has eight pairs and fixed accepted ranges for both means and
// both covariances. Here, `spread` means `2, 4, 4, 4, 5, 5, 7, 9`, and `ramp`
// means `1, 2, 3, 4, 5, 6, 7, 8`. The exact statistics are:
// - `rising`: pair `spread` with `ramp`; means `5` and `4.5`, population
//   covariance `4.25`, sample covariance 34/7.
// - `falling`: pair `spread` with `10 - spread`; both means `5`, population
//   covariance `-4`, sample covariance -32/7.
// - `identical`: pair `ramp` with itself; both means `4.5`, population
//   covariance `5.25`, sample covariance `6`.
// - `offset`: add `10000` to both values in each `rising` pair; means `10005`
//   and `10004.5`, the same covariances as `rising`. This catches loss of accuracy
//   from subtracting the product of means from the mean of products: evaluated
//   in sample order in `f32`, that formula gives `0`, outside the accepted range.

// Give vector components different datasets so the tests can detect results
// assigned to the wrong component.

// Exercise several ways to summarize the same eight pairs: push all of them
// in order; merge groups of three and five; merge the last seven with the first
// pair, in that order; merge four two-pair groups in a tree; or merge the first
// six pairs and then push the last two.

// Checks that `cov` contains eight pairs and that both means and both
// covariances fall within the supplied ranges. One result component checks
// both means; the other components check the count and each covariance.
fn check_eight_f32(
    cov: OnlineCovariance_f32,
    mean_x_low: u32,
    mean_x_high: u32,
    mean_y_low: u32,
    mean_y_high: u32,
    pcov_low: u32,
    pcov_high: u32,
    scov_low: u32,
    scov_high: u32,
) -> vec4<bool> {
    return vec4(
            cov.count == 8u,
            all(bits_within_f32(cov.mean_x, mean_x_low, mean_x_high))
            && all(bits_within_f32(cov.mean_y, mean_y_low, mean_y_high)),
            all(bits_within_f32(online_covariance_population_f32(cov), pcov_low, pcov_high)),
            all(bits_within_f32(online_covariance_sample_f32(cov), scov_low, scov_high)),
        );
}

// Checks that `cov` contains eight pairs and that both means and both
// covariances fall within the supplied ranges. One result component checks
// both means; the other components check the count and each covariance.
fn check_eight_vec2f(
    cov: OnlineCovariance_vec2f,
    mean_x_low: vec2u,
    mean_x_high: vec2u,
    mean_y_low: vec2u,
    mean_y_high: vec2u,
    pcov_low: vec2u,
    pcov_high: vec2u,
    scov_low: vec2u,
    scov_high: vec2u,
) -> vec4<bool> {
    return vec4(
            cov.count == 8u,
            all(bits_within_vec2f(cov.mean_x, mean_x_low, mean_x_high))
            && all(bits_within_vec2f(cov.mean_y, mean_y_low, mean_y_high)),
            all(bits_within_vec2f(online_covariance_population_vec2f(cov), pcov_low, pcov_high)),
            all(bits_within_vec2f(online_covariance_sample_vec2f(cov), scov_low, scov_high)),
        );
}

// Checks that `cov` contains eight pairs and that both means and both
// covariances fall within the supplied ranges. One result component checks
// both means; the other components check the count and each covariance.
fn check_eight_vec3f(
    cov: OnlineCovariance_vec3f,
    mean_x_low: vec3u,
    mean_x_high: vec3u,
    mean_y_low: vec3u,
    mean_y_high: vec3u,
    pcov_low: vec3u,
    pcov_high: vec3u,
    scov_low: vec3u,
    scov_high: vec3u,
) -> vec4<bool> {
    return vec4(
            cov.count == 8u,
            all(bits_within_vec3f(cov.mean_x, mean_x_low, mean_x_high))
            && all(bits_within_vec3f(cov.mean_y, mean_y_low, mean_y_high)),
            all(bits_within_vec3f(online_covariance_population_vec3f(cov), pcov_low, pcov_high)),
            all(bits_within_vec3f(online_covariance_sample_vec3f(cov), scov_low, scov_high)),
        );
}

// Checks that `cov` contains eight pairs and that both means and both
// covariances fall within the supplied ranges. One result component checks
// both means; the other components check the count and each covariance.
fn check_eight_vec4f(
    cov: OnlineCovariance_vec4f,
    mean_x_low: vec4u,
    mean_x_high: vec4u,
    mean_y_low: vec4u,
    mean_y_high: vec4u,
    pcov_low: vec4u,
    pcov_high: vec4u,
    scov_low: vec4u,
    scov_high: vec4u,
) -> vec4<bool> {
    return vec4(
            cov.count == 8u,
            all(bits_within_vec4f(cov.mean_x, mean_x_low, mean_x_high))
            && all(bits_within_vec4f(cov.mean_y, mean_y_low, mean_y_high)),
            all(bits_within_vec4f(online_covariance_population_vec4f(cov), pcov_low, pcov_high)),
            all(bits_within_vec4f(online_covariance_sample_vec4f(cov), scov_low, scov_high)),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_pushed_rising_f32() -> vec4<bool> {
    let xs = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let ys = array<f32, 8>(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0);
    let cov = online_covariance_push_f32(
            online_covariance_push_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(
                                online_covariance_push_f32(
                                    online_covariance_push_f32(
                                        online_covariance_init_f32(),
                                        xs[0],
                                        ys[0],
                                    ),
                                    xs[1],
                                    ys[1],
                                ),
                                xs[2],
                                ys[2],
                            ),
                            xs[3],
                            ys[3],
                        ),
                        xs[4],
                        ys[4],
                    ),
                    xs[5],
                    ys[5],
                ),
                xs[6],
                ys[6],
            ),
            xs[7],
            ys[7],
        );
    return check_eight_f32(
            cov,
            0x409fff60u,
            0x40a000a0u,
            0x408fff70u,
            0x40900090u,
            0x4087ff78u,
            0x40880088u,
            0x409b6d1cu,
            0x409b6e52u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_3_5_rising_f32() -> vec4<bool> {
    let xs = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let ys = array<f32, 8>(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0);
    let cov = online_covariance_merge_f32(
            online_covariance_push_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[0], ys[0]),
                    xs[1],
                    ys[1],
                ),
                xs[2],
                ys[2],
            ),
            online_covariance_push_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(online_covariance_init_f32(), xs[3], ys[3]),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                    xs[6],
                    ys[6],
                ),
                xs[7],
                ys[7],
            ),
        );
    return check_eight_f32(
            cov,
            0x409fff60u,
            0x40a000a0u,
            0x408fff70u,
            0x40900090u,
            0x4087ff78u,
            0x40880088u,
            0x409b6d1cu,
            0x409b6e52u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_7_1_reversed_rising_f32() -> vec4<bool> {
    let xs = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let ys = array<f32, 8>(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0);
    let cov = online_covariance_merge_f32(
            online_covariance_push_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(
                                online_covariance_push_f32(
                                    online_covariance_push_f32(
                                        online_covariance_init_f32(),
                                        xs[1],
                                        ys[1],
                                    ),
                                    xs[2],
                                    ys[2],
                                ),
                                xs[3],
                                ys[3],
                            ),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                    xs[6],
                    ys[6],
                ),
                xs[7],
                ys[7],
            ),
            online_covariance_push_f32(online_covariance_init_f32(), xs[0], ys[0]),
        );
    return check_eight_f32(
            cov,
            0x409fff60u,
            0x40a000a0u,
            0x408fff70u,
            0x40900090u,
            0x4087ff78u,
            0x40880088u,
            0x409b6d1cu,
            0x409b6e52u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_tree_rising_f32() -> vec4<bool> {
    let xs = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let ys = array<f32, 8>(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0);
    let cov = online_covariance_merge_f32(
            online_covariance_merge_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[0], ys[0]),
                    xs[1],
                    ys[1],
                ),
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[2], ys[2]),
                    xs[3],
                    ys[3],
                ),
            ),
            online_covariance_merge_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[4], ys[4]),
                    xs[5],
                    ys[5],
                ),
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[6], ys[6]),
                    xs[7],
                    ys[7],
                ),
            ),
        );
    return check_eight_f32(
            cov,
            0x409fff60u,
            0x40a000a0u,
            0x408fff70u,
            0x40900090u,
            0x4087ff78u,
            0x40880088u,
            0x409b6d1cu,
            0x409b6e52u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_pushed_after_merge_rising_f32() -> vec4<bool> {
    let xs = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let ys = array<f32, 8>(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0);
    let cov = online_covariance_push_f32(
            online_covariance_push_f32(
                online_covariance_merge_f32(
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(online_covariance_init_f32(), xs[0], ys[0]),
                            xs[1],
                            ys[1],
                        ),
                        xs[2],
                        ys[2],
                    ),
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(online_covariance_init_f32(), xs[3], ys[3]),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                ),
                xs[6],
                ys[6],
            ),
            xs[7],
            ys[7],
        );
    return check_eight_f32(
            cov,
            0x409fff60u,
            0x40a000a0u,
            0x408fff70u,
            0x40900090u,
            0x4087ff78u,
            0x40880088u,
            0x409b6d1cu,
            0x409b6e52u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_pushed_falling_f32() -> vec4<bool> {
    let xs = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let ys = array<f32, 8>(8.0, 6.0, 6.0, 6.0, 5.0, 5.0, 3.0, 1.0);
    let cov = online_covariance_push_f32(
            online_covariance_push_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(
                                online_covariance_push_f32(
                                    online_covariance_push_f32(
                                        online_covariance_init_f32(),
                                        xs[0],
                                        ys[0],
                                    ),
                                    xs[1],
                                    ys[1],
                                ),
                                xs[2],
                                ys[2],
                            ),
                            xs[3],
                            ys[3],
                        ),
                        xs[4],
                        ys[4],
                    ),
                    xs[5],
                    ys[5],
                ),
                xs[6],
                ys[6],
            ),
            xs[7],
            ys[7],
        );
    return check_eight_f32(
            cov,
            0x409fff60u,
            0x40a000a0u,
            0x409fff60u,
            0x40a000a0u,
            0xc07fff00u,
            0xc0800080u,
            0xc0924893u,
            0xc09249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_3_5_falling_f32() -> vec4<bool> {
    let xs = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let ys = array<f32, 8>(8.0, 6.0, 6.0, 6.0, 5.0, 5.0, 3.0, 1.0);
    let cov = online_covariance_merge_f32(
            online_covariance_push_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[0], ys[0]),
                    xs[1],
                    ys[1],
                ),
                xs[2],
                ys[2],
            ),
            online_covariance_push_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(online_covariance_init_f32(), xs[3], ys[3]),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                    xs[6],
                    ys[6],
                ),
                xs[7],
                ys[7],
            ),
        );
    return check_eight_f32(
            cov,
            0x409fff60u,
            0x40a000a0u,
            0x409fff60u,
            0x40a000a0u,
            0xc07fff00u,
            0xc0800080u,
            0xc0924893u,
            0xc09249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_7_1_reversed_falling_f32() -> vec4<bool> {
    let xs = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let ys = array<f32, 8>(8.0, 6.0, 6.0, 6.0, 5.0, 5.0, 3.0, 1.0);
    let cov = online_covariance_merge_f32(
            online_covariance_push_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(
                                online_covariance_push_f32(
                                    online_covariance_push_f32(
                                        online_covariance_init_f32(),
                                        xs[1],
                                        ys[1],
                                    ),
                                    xs[2],
                                    ys[2],
                                ),
                                xs[3],
                                ys[3],
                            ),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                    xs[6],
                    ys[6],
                ),
                xs[7],
                ys[7],
            ),
            online_covariance_push_f32(online_covariance_init_f32(), xs[0], ys[0]),
        );
    return check_eight_f32(
            cov,
            0x409fff60u,
            0x40a000a0u,
            0x409fff60u,
            0x40a000a0u,
            0xc07fff00u,
            0xc0800080u,
            0xc0924893u,
            0xc09249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_tree_falling_f32() -> vec4<bool> {
    let xs = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let ys = array<f32, 8>(8.0, 6.0, 6.0, 6.0, 5.0, 5.0, 3.0, 1.0);
    let cov = online_covariance_merge_f32(
            online_covariance_merge_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[0], ys[0]),
                    xs[1],
                    ys[1],
                ),
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[2], ys[2]),
                    xs[3],
                    ys[3],
                ),
            ),
            online_covariance_merge_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[4], ys[4]),
                    xs[5],
                    ys[5],
                ),
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[6], ys[6]),
                    xs[7],
                    ys[7],
                ),
            ),
        );
    return check_eight_f32(
            cov,
            0x409fff60u,
            0x40a000a0u,
            0x409fff60u,
            0x40a000a0u,
            0xc07fff00u,
            0xc0800080u,
            0xc0924893u,
            0xc09249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_pushed_after_merge_falling_f32() -> vec4<bool> {
    let xs = array<f32, 8>(2.0, 4.0, 4.0, 4.0, 5.0, 5.0, 7.0, 9.0);
    let ys = array<f32, 8>(8.0, 6.0, 6.0, 6.0, 5.0, 5.0, 3.0, 1.0);
    let cov = online_covariance_push_f32(
            online_covariance_push_f32(
                online_covariance_merge_f32(
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(online_covariance_init_f32(), xs[0], ys[0]),
                            xs[1],
                            ys[1],
                        ),
                        xs[2],
                        ys[2],
                    ),
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(online_covariance_init_f32(), xs[3], ys[3]),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                ),
                xs[6],
                ys[6],
            ),
            xs[7],
            ys[7],
        );
    return check_eight_f32(
            cov,
            0x409fff60u,
            0x40a000a0u,
            0x409fff60u,
            0x40a000a0u,
            0xc07fff00u,
            0xc0800080u,
            0xc0924893u,
            0xc09249b6u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_pushed_offset_f32() -> vec4<bool> {
    let xs = array<f32, 8>(10002.0, 10004.0, 10004.0, 10004.0, 10005.0, 10005.0, 10007.0, 10009.0);
    let ys = array<f32, 8>(10001.0, 10002.0, 10003.0, 10004.0, 10005.0, 10006.0, 10007.0, 10008.0);
    let cov = online_covariance_push_f32(
            online_covariance_push_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(
                                online_covariance_push_f32(
                                    online_covariance_push_f32(
                                        online_covariance_init_f32(),
                                        xs[0],
                                        ys[0],
                                    ),
                                    xs[1],
                                    ys[1],
                                ),
                                xs[2],
                                ys[2],
                            ),
                            xs[3],
                            ys[3],
                        ),
                        xs[4],
                        ys[4],
                    ),
                    xs[5],
                    ys[5],
                ),
                xs[6],
                ys[6],
            ),
            xs[7],
            ys[7],
        );
    return check_eight_f32(
            cov,
            0x461c5364u,
            0x461c549cu,
            0x461c5164u,
            0x461c529cu,
            0x4086f000u,
            0x40891000u,
            0x409a36dcu,
            0x409ca492u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_3_5_offset_f32() -> vec4<bool> {
    let xs = array<f32, 8>(10002.0, 10004.0, 10004.0, 10004.0, 10005.0, 10005.0, 10007.0, 10009.0);
    let ys = array<f32, 8>(10001.0, 10002.0, 10003.0, 10004.0, 10005.0, 10006.0, 10007.0, 10008.0);
    let cov = online_covariance_merge_f32(
            online_covariance_push_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[0], ys[0]),
                    xs[1],
                    ys[1],
                ),
                xs[2],
                ys[2],
            ),
            online_covariance_push_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(online_covariance_init_f32(), xs[3], ys[3]),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                    xs[6],
                    ys[6],
                ),
                xs[7],
                ys[7],
            ),
        );
    return check_eight_f32(
            cov,
            0x461c5364u,
            0x461c549cu,
            0x461c5164u,
            0x461c529cu,
            0x4086f000u,
            0x40891000u,
            0x409a36dcu,
            0x409ca492u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_7_1_reversed_offset_f32() -> vec4<bool> {
    let xs = array<f32, 8>(10002.0, 10004.0, 10004.0, 10004.0, 10005.0, 10005.0, 10007.0, 10009.0);
    let ys = array<f32, 8>(10001.0, 10002.0, 10003.0, 10004.0, 10005.0, 10006.0, 10007.0, 10008.0);
    let cov = online_covariance_merge_f32(
            online_covariance_push_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(
                                online_covariance_push_f32(
                                    online_covariance_push_f32(
                                        online_covariance_init_f32(),
                                        xs[1],
                                        ys[1],
                                    ),
                                    xs[2],
                                    ys[2],
                                ),
                                xs[3],
                                ys[3],
                            ),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                    xs[6],
                    ys[6],
                ),
                xs[7],
                ys[7],
            ),
            online_covariance_push_f32(online_covariance_init_f32(), xs[0], ys[0]),
        );
    return check_eight_f32(
            cov,
            0x461c5364u,
            0x461c549cu,
            0x461c5164u,
            0x461c529cu,
            0x4086f000u,
            0x40891000u,
            0x409a36dcu,
            0x409ca492u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_tree_offset_f32() -> vec4<bool> {
    let xs = array<f32, 8>(10002.0, 10004.0, 10004.0, 10004.0, 10005.0, 10005.0, 10007.0, 10009.0);
    let ys = array<f32, 8>(10001.0, 10002.0, 10003.0, 10004.0, 10005.0, 10006.0, 10007.0, 10008.0);
    let cov = online_covariance_merge_f32(
            online_covariance_merge_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[0], ys[0]),
                    xs[1],
                    ys[1],
                ),
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[2], ys[2]),
                    xs[3],
                    ys[3],
                ),
            ),
            online_covariance_merge_f32(
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[4], ys[4]),
                    xs[5],
                    ys[5],
                ),
                online_covariance_push_f32(
                    online_covariance_push_f32(online_covariance_init_f32(), xs[6], ys[6]),
                    xs[7],
                    ys[7],
                ),
            ),
        );
    return check_eight_f32(
            cov,
            0x461c5364u,
            0x461c549cu,
            0x461c5164u,
            0x461c529cu,
            0x4086f000u,
            0x40891000u,
            0x409a36dcu,
            0x409ca492u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_pushed_after_merge_offset_f32() -> vec4<bool> {
    let xs = array<f32, 8>(10002.0, 10004.0, 10004.0, 10004.0, 10005.0, 10005.0, 10007.0, 10009.0);
    let ys = array<f32, 8>(10001.0, 10002.0, 10003.0, 10004.0, 10005.0, 10006.0, 10007.0, 10008.0);
    let cov = online_covariance_push_f32(
            online_covariance_push_f32(
                online_covariance_merge_f32(
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(online_covariance_init_f32(), xs[0], ys[0]),
                            xs[1],
                            ys[1],
                        ),
                        xs[2],
                        ys[2],
                    ),
                    online_covariance_push_f32(
                        online_covariance_push_f32(
                            online_covariance_push_f32(online_covariance_init_f32(), xs[3], ys[3]),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                ),
                xs[6],
                ys[6],
            ),
            xs[7],
            ys[7],
        );
    return check_eight_f32(
            cov,
            0x461c5364u,
            0x461c549cu,
            0x461c5164u,
            0x461c529cu,
            0x4086f000u,
            0x40891000u,
            0x409a36dcu,
            0x409ca492u,
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_pushed_mixed_vec2f() -> vec4<bool> {
    let xs = array<vec2f, 8>(
            vec2f(2.0, 2.0),
            vec2f(4.0, 4.0),
            vec2f(4.0, 4.0),
            vec2f(4.0, 4.0),
            vec2f(5.0, 5.0),
            vec2f(5.0, 5.0),
            vec2f(7.0, 7.0),
            vec2f(9.0, 9.0),
        );
    let ys = array<vec2f, 8>(
            vec2f(1.0, 8.0),
            vec2f(2.0, 6.0),
            vec2f(3.0, 6.0),
            vec2f(4.0, 6.0),
            vec2f(5.0, 5.0),
            vec2f(6.0, 5.0),
            vec2f(7.0, 3.0),
            vec2f(8.0, 1.0),
        );
    let cov = online_covariance_push_vec2f(
            online_covariance_push_vec2f(
                online_covariance_push_vec2f(
                    online_covariance_push_vec2f(
                        online_covariance_push_vec2f(
                            online_covariance_push_vec2f(
                                online_covariance_push_vec2f(
                                    online_covariance_push_vec2f(
                                        online_covariance_init_vec2f(),
                                        xs[0],
                                        ys[0],
                                    ),
                                    xs[1],
                                    ys[1],
                                ),
                                xs[2],
                                ys[2],
                            ),
                            xs[3],
                            ys[3],
                        ),
                        xs[4],
                        ys[4],
                    ),
                    xs[5],
                    ys[5],
                ),
                xs[6],
                ys[6],
            ),
            xs[7],
            ys[7],
        );
    return check_eight_vec2f(
            cov,
            vec2u(0x409fff60u, 0x409fff60u),
            vec2u(0x40a000a0u, 0x40a000a0u),
            vec2u(0x408fff70u, 0x409fff60u),
            vec2u(0x40900090u, 0x40a000a0u),
            vec2u(0x4087ff78u, 0xc07fff00u),
            vec2u(0x40880088u, 0xc0800080u),
            vec2u(0x409b6d1cu, 0xc0924893u),
            vec2u(0x409b6e52u, 0xc09249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_3_5_mixed_vec2f() -> vec4<bool> {
    let xs = array<vec2f, 8>(
            vec2f(2.0, 2.0),
            vec2f(4.0, 4.0),
            vec2f(4.0, 4.0),
            vec2f(4.0, 4.0),
            vec2f(5.0, 5.0),
            vec2f(5.0, 5.0),
            vec2f(7.0, 7.0),
            vec2f(9.0, 9.0),
        );
    let ys = array<vec2f, 8>(
            vec2f(1.0, 8.0),
            vec2f(2.0, 6.0),
            vec2f(3.0, 6.0),
            vec2f(4.0, 6.0),
            vec2f(5.0, 5.0),
            vec2f(6.0, 5.0),
            vec2f(7.0, 3.0),
            vec2f(8.0, 1.0),
        );
    let cov = online_covariance_merge_vec2f(
            online_covariance_push_vec2f(
                online_covariance_push_vec2f(
                    online_covariance_push_vec2f(online_covariance_init_vec2f(), xs[0], ys[0]),
                    xs[1],
                    ys[1],
                ),
                xs[2],
                ys[2],
            ),
            online_covariance_push_vec2f(
                online_covariance_push_vec2f(
                    online_covariance_push_vec2f(
                        online_covariance_push_vec2f(
                            online_covariance_push_vec2f(
                                online_covariance_init_vec2f(),
                                xs[3],
                                ys[3],
                            ),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                    xs[6],
                    ys[6],
                ),
                xs[7],
                ys[7],
            ),
        );
    return check_eight_vec2f(
            cov,
            vec2u(0x409fff60u, 0x409fff60u),
            vec2u(0x40a000a0u, 0x40a000a0u),
            vec2u(0x408fff70u, 0x409fff60u),
            vec2u(0x40900090u, 0x40a000a0u),
            vec2u(0x4087ff78u, 0xc07fff00u),
            vec2u(0x40880088u, 0xc0800080u),
            vec2u(0x409b6d1cu, 0xc0924893u),
            vec2u(0x409b6e52u, 0xc09249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_7_1_reversed_mixed_vec2f() -> vec4<bool> {
    let xs = array<vec2f, 8>(
            vec2f(2.0, 2.0),
            vec2f(4.0, 4.0),
            vec2f(4.0, 4.0),
            vec2f(4.0, 4.0),
            vec2f(5.0, 5.0),
            vec2f(5.0, 5.0),
            vec2f(7.0, 7.0),
            vec2f(9.0, 9.0),
        );
    let ys = array<vec2f, 8>(
            vec2f(1.0, 8.0),
            vec2f(2.0, 6.0),
            vec2f(3.0, 6.0),
            vec2f(4.0, 6.0),
            vec2f(5.0, 5.0),
            vec2f(6.0, 5.0),
            vec2f(7.0, 3.0),
            vec2f(8.0, 1.0),
        );
    let cov = online_covariance_merge_vec2f(
            online_covariance_push_vec2f(
                online_covariance_push_vec2f(
                    online_covariance_push_vec2f(
                        online_covariance_push_vec2f(
                            online_covariance_push_vec2f(
                                online_covariance_push_vec2f(
                                    online_covariance_push_vec2f(
                                        online_covariance_init_vec2f(),
                                        xs[1],
                                        ys[1],
                                    ),
                                    xs[2],
                                    ys[2],
                                ),
                                xs[3],
                                ys[3],
                            ),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                    xs[6],
                    ys[6],
                ),
                xs[7],
                ys[7],
            ),
            online_covariance_push_vec2f(online_covariance_init_vec2f(), xs[0], ys[0]),
        );
    return check_eight_vec2f(
            cov,
            vec2u(0x409fff60u, 0x409fff60u),
            vec2u(0x40a000a0u, 0x40a000a0u),
            vec2u(0x408fff70u, 0x409fff60u),
            vec2u(0x40900090u, 0x40a000a0u),
            vec2u(0x4087ff78u, 0xc07fff00u),
            vec2u(0x40880088u, 0xc0800080u),
            vec2u(0x409b6d1cu, 0xc0924893u),
            vec2u(0x409b6e52u, 0xc09249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_tree_mixed_vec2f() -> vec4<bool> {
    let xs = array<vec2f, 8>(
            vec2f(2.0, 2.0),
            vec2f(4.0, 4.0),
            vec2f(4.0, 4.0),
            vec2f(4.0, 4.0),
            vec2f(5.0, 5.0),
            vec2f(5.0, 5.0),
            vec2f(7.0, 7.0),
            vec2f(9.0, 9.0),
        );
    let ys = array<vec2f, 8>(
            vec2f(1.0, 8.0),
            vec2f(2.0, 6.0),
            vec2f(3.0, 6.0),
            vec2f(4.0, 6.0),
            vec2f(5.0, 5.0),
            vec2f(6.0, 5.0),
            vec2f(7.0, 3.0),
            vec2f(8.0, 1.0),
        );
    let cov = online_covariance_merge_vec2f(
            online_covariance_merge_vec2f(
                online_covariance_push_vec2f(
                    online_covariance_push_vec2f(online_covariance_init_vec2f(), xs[0], ys[0]),
                    xs[1],
                    ys[1],
                ),
                online_covariance_push_vec2f(
                    online_covariance_push_vec2f(online_covariance_init_vec2f(), xs[2], ys[2]),
                    xs[3],
                    ys[3],
                ),
            ),
            online_covariance_merge_vec2f(
                online_covariance_push_vec2f(
                    online_covariance_push_vec2f(online_covariance_init_vec2f(), xs[4], ys[4]),
                    xs[5],
                    ys[5],
                ),
                online_covariance_push_vec2f(
                    online_covariance_push_vec2f(online_covariance_init_vec2f(), xs[6], ys[6]),
                    xs[7],
                    ys[7],
                ),
            ),
        );
    return check_eight_vec2f(
            cov,
            vec2u(0x409fff60u, 0x409fff60u),
            vec2u(0x40a000a0u, 0x40a000a0u),
            vec2u(0x408fff70u, 0x409fff60u),
            vec2u(0x40900090u, 0x40a000a0u),
            vec2u(0x4087ff78u, 0xc07fff00u),
            vec2u(0x40880088u, 0xc0800080u),
            vec2u(0x409b6d1cu, 0xc0924893u),
            vec2u(0x409b6e52u, 0xc09249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_pushed_after_merge_mixed_vec2f() -> vec4<bool> {
    let xs = array<vec2f, 8>(
            vec2f(2.0, 2.0),
            vec2f(4.0, 4.0),
            vec2f(4.0, 4.0),
            vec2f(4.0, 4.0),
            vec2f(5.0, 5.0),
            vec2f(5.0, 5.0),
            vec2f(7.0, 7.0),
            vec2f(9.0, 9.0),
        );
    let ys = array<vec2f, 8>(
            vec2f(1.0, 8.0),
            vec2f(2.0, 6.0),
            vec2f(3.0, 6.0),
            vec2f(4.0, 6.0),
            vec2f(5.0, 5.0),
            vec2f(6.0, 5.0),
            vec2f(7.0, 3.0),
            vec2f(8.0, 1.0),
        );
    let cov = online_covariance_push_vec2f(
            online_covariance_push_vec2f(
                online_covariance_merge_vec2f(
                    online_covariance_push_vec2f(
                        online_covariance_push_vec2f(
                            online_covariance_push_vec2f(
                                online_covariance_init_vec2f(),
                                xs[0],
                                ys[0],
                            ),
                            xs[1],
                            ys[1],
                        ),
                        xs[2],
                        ys[2],
                    ),
                    online_covariance_push_vec2f(
                        online_covariance_push_vec2f(
                            online_covariance_push_vec2f(
                                online_covariance_init_vec2f(),
                                xs[3],
                                ys[3],
                            ),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                ),
                xs[6],
                ys[6],
            ),
            xs[7],
            ys[7],
        );
    return check_eight_vec2f(
            cov,
            vec2u(0x409fff60u, 0x409fff60u),
            vec2u(0x40a000a0u, 0x40a000a0u),
            vec2u(0x408fff70u, 0x409fff60u),
            vec2u(0x40900090u, 0x40a000a0u),
            vec2u(0x4087ff78u, 0xc07fff00u),
            vec2u(0x40880088u, 0xc0800080u),
            vec2u(0x409b6d1cu, 0xc0924893u),
            vec2u(0x409b6e52u, 0xc09249b6u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_pushed_mixed_vec3f() -> vec4<bool> {
    let xs = array<vec3f, 8>(
            vec3f(10002.0, 1.0, 2.0),
            vec3f(10004.0, 2.0, 4.0),
            vec3f(10004.0, 3.0, 4.0),
            vec3f(10004.0, 4.0, 4.0),
            vec3f(10005.0, 5.0, 5.0),
            vec3f(10005.0, 6.0, 5.0),
            vec3f(10007.0, 7.0, 7.0),
            vec3f(10009.0, 8.0, 9.0),
        );
    let ys = array<vec3f, 8>(
            vec3f(10001.0, 1.0, 1.0),
            vec3f(10002.0, 2.0, 2.0),
            vec3f(10003.0, 3.0, 3.0),
            vec3f(10004.0, 4.0, 4.0),
            vec3f(10005.0, 5.0, 5.0),
            vec3f(10006.0, 6.0, 6.0),
            vec3f(10007.0, 7.0, 7.0),
            vec3f(10008.0, 8.0, 8.0),
        );
    let cov = online_covariance_push_vec3f(
            online_covariance_push_vec3f(
                online_covariance_push_vec3f(
                    online_covariance_push_vec3f(
                        online_covariance_push_vec3f(
                            online_covariance_push_vec3f(
                                online_covariance_push_vec3f(
                                    online_covariance_push_vec3f(
                                        online_covariance_init_vec3f(),
                                        xs[0],
                                        ys[0],
                                    ),
                                    xs[1],
                                    ys[1],
                                ),
                                xs[2],
                                ys[2],
                            ),
                            xs[3],
                            ys[3],
                        ),
                        xs[4],
                        ys[4],
                    ),
                    xs[5],
                    ys[5],
                ),
                xs[6],
                ys[6],
            ),
            xs[7],
            ys[7],
        );
    return check_eight_vec3f(
            cov,
            vec3u(0x461c5364u, 0x408fff70u, 0x409fff60u),
            vec3u(0x461c549cu, 0x40900090u, 0x40a000a0u),
            vec3u(0x461c5164u, 0x408fff70u, 0x408fff70u),
            vec3u(0x461c529cu, 0x40900090u, 0x40900090u),
            vec3u(0x4086f000u, 0x40a7ff58u, 0x4087ff78u),
            vec3u(0x40891000u, 0x40a800a8u, 0x40880088u),
            vec3u(0x409a36dcu, 0x40bfff40u, 0x409b6d1cu),
            vec3u(0x409ca492u, 0x40c000c0u, 0x409b6e52u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_3_5_mixed_vec3f() -> vec4<bool> {
    let xs = array<vec3f, 8>(
            vec3f(10002.0, 1.0, 2.0),
            vec3f(10004.0, 2.0, 4.0),
            vec3f(10004.0, 3.0, 4.0),
            vec3f(10004.0, 4.0, 4.0),
            vec3f(10005.0, 5.0, 5.0),
            vec3f(10005.0, 6.0, 5.0),
            vec3f(10007.0, 7.0, 7.0),
            vec3f(10009.0, 8.0, 9.0),
        );
    let ys = array<vec3f, 8>(
            vec3f(10001.0, 1.0, 1.0),
            vec3f(10002.0, 2.0, 2.0),
            vec3f(10003.0, 3.0, 3.0),
            vec3f(10004.0, 4.0, 4.0),
            vec3f(10005.0, 5.0, 5.0),
            vec3f(10006.0, 6.0, 6.0),
            vec3f(10007.0, 7.0, 7.0),
            vec3f(10008.0, 8.0, 8.0),
        );
    let cov = online_covariance_merge_vec3f(
            online_covariance_push_vec3f(
                online_covariance_push_vec3f(
                    online_covariance_push_vec3f(online_covariance_init_vec3f(), xs[0], ys[0]),
                    xs[1],
                    ys[1],
                ),
                xs[2],
                ys[2],
            ),
            online_covariance_push_vec3f(
                online_covariance_push_vec3f(
                    online_covariance_push_vec3f(
                        online_covariance_push_vec3f(
                            online_covariance_push_vec3f(
                                online_covariance_init_vec3f(),
                                xs[3],
                                ys[3],
                            ),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                    xs[6],
                    ys[6],
                ),
                xs[7],
                ys[7],
            ),
        );
    return check_eight_vec3f(
            cov,
            vec3u(0x461c5364u, 0x408fff70u, 0x409fff60u),
            vec3u(0x461c549cu, 0x40900090u, 0x40a000a0u),
            vec3u(0x461c5164u, 0x408fff70u, 0x408fff70u),
            vec3u(0x461c529cu, 0x40900090u, 0x40900090u),
            vec3u(0x4086f000u, 0x40a7ff58u, 0x4087ff78u),
            vec3u(0x40891000u, 0x40a800a8u, 0x40880088u),
            vec3u(0x409a36dcu, 0x40bfff40u, 0x409b6d1cu),
            vec3u(0x409ca492u, 0x40c000c0u, 0x409b6e52u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_7_1_reversed_mixed_vec3f() -> vec4<bool> {
    let xs = array<vec3f, 8>(
            vec3f(10002.0, 1.0, 2.0),
            vec3f(10004.0, 2.0, 4.0),
            vec3f(10004.0, 3.0, 4.0),
            vec3f(10004.0, 4.0, 4.0),
            vec3f(10005.0, 5.0, 5.0),
            vec3f(10005.0, 6.0, 5.0),
            vec3f(10007.0, 7.0, 7.0),
            vec3f(10009.0, 8.0, 9.0),
        );
    let ys = array<vec3f, 8>(
            vec3f(10001.0, 1.0, 1.0),
            vec3f(10002.0, 2.0, 2.0),
            vec3f(10003.0, 3.0, 3.0),
            vec3f(10004.0, 4.0, 4.0),
            vec3f(10005.0, 5.0, 5.0),
            vec3f(10006.0, 6.0, 6.0),
            vec3f(10007.0, 7.0, 7.0),
            vec3f(10008.0, 8.0, 8.0),
        );
    let cov = online_covariance_merge_vec3f(
            online_covariance_push_vec3f(
                online_covariance_push_vec3f(
                    online_covariance_push_vec3f(
                        online_covariance_push_vec3f(
                            online_covariance_push_vec3f(
                                online_covariance_push_vec3f(
                                    online_covariance_push_vec3f(
                                        online_covariance_init_vec3f(),
                                        xs[1],
                                        ys[1],
                                    ),
                                    xs[2],
                                    ys[2],
                                ),
                                xs[3],
                                ys[3],
                            ),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                    xs[6],
                    ys[6],
                ),
                xs[7],
                ys[7],
            ),
            online_covariance_push_vec3f(online_covariance_init_vec3f(), xs[0], ys[0]),
        );
    return check_eight_vec3f(
            cov,
            vec3u(0x461c5364u, 0x408fff70u, 0x409fff60u),
            vec3u(0x461c549cu, 0x40900090u, 0x40a000a0u),
            vec3u(0x461c5164u, 0x408fff70u, 0x408fff70u),
            vec3u(0x461c529cu, 0x40900090u, 0x40900090u),
            vec3u(0x4086f000u, 0x40a7ff58u, 0x4087ff78u),
            vec3u(0x40891000u, 0x40a800a8u, 0x40880088u),
            vec3u(0x409a36dcu, 0x40bfff40u, 0x409b6d1cu),
            vec3u(0x409ca492u, 0x40c000c0u, 0x409b6e52u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_tree_mixed_vec3f() -> vec4<bool> {
    let xs = array<vec3f, 8>(
            vec3f(10002.0, 1.0, 2.0),
            vec3f(10004.0, 2.0, 4.0),
            vec3f(10004.0, 3.0, 4.0),
            vec3f(10004.0, 4.0, 4.0),
            vec3f(10005.0, 5.0, 5.0),
            vec3f(10005.0, 6.0, 5.0),
            vec3f(10007.0, 7.0, 7.0),
            vec3f(10009.0, 8.0, 9.0),
        );
    let ys = array<vec3f, 8>(
            vec3f(10001.0, 1.0, 1.0),
            vec3f(10002.0, 2.0, 2.0),
            vec3f(10003.0, 3.0, 3.0),
            vec3f(10004.0, 4.0, 4.0),
            vec3f(10005.0, 5.0, 5.0),
            vec3f(10006.0, 6.0, 6.0),
            vec3f(10007.0, 7.0, 7.0),
            vec3f(10008.0, 8.0, 8.0),
        );
    let cov = online_covariance_merge_vec3f(
            online_covariance_merge_vec3f(
                online_covariance_push_vec3f(
                    online_covariance_push_vec3f(online_covariance_init_vec3f(), xs[0], ys[0]),
                    xs[1],
                    ys[1],
                ),
                online_covariance_push_vec3f(
                    online_covariance_push_vec3f(online_covariance_init_vec3f(), xs[2], ys[2]),
                    xs[3],
                    ys[3],
                ),
            ),
            online_covariance_merge_vec3f(
                online_covariance_push_vec3f(
                    online_covariance_push_vec3f(online_covariance_init_vec3f(), xs[4], ys[4]),
                    xs[5],
                    ys[5],
                ),
                online_covariance_push_vec3f(
                    online_covariance_push_vec3f(online_covariance_init_vec3f(), xs[6], ys[6]),
                    xs[7],
                    ys[7],
                ),
            ),
        );
    return check_eight_vec3f(
            cov,
            vec3u(0x461c5364u, 0x408fff70u, 0x409fff60u),
            vec3u(0x461c549cu, 0x40900090u, 0x40a000a0u),
            vec3u(0x461c5164u, 0x408fff70u, 0x408fff70u),
            vec3u(0x461c529cu, 0x40900090u, 0x40900090u),
            vec3u(0x4086f000u, 0x40a7ff58u, 0x4087ff78u),
            vec3u(0x40891000u, 0x40a800a8u, 0x40880088u),
            vec3u(0x409a36dcu, 0x40bfff40u, 0x409b6d1cu),
            vec3u(0x409ca492u, 0x40c000c0u, 0x409b6e52u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_pushed_after_merge_mixed_vec3f() -> vec4<bool> {
    let xs = array<vec3f, 8>(
            vec3f(10002.0, 1.0, 2.0),
            vec3f(10004.0, 2.0, 4.0),
            vec3f(10004.0, 3.0, 4.0),
            vec3f(10004.0, 4.0, 4.0),
            vec3f(10005.0, 5.0, 5.0),
            vec3f(10005.0, 6.0, 5.0),
            vec3f(10007.0, 7.0, 7.0),
            vec3f(10009.0, 8.0, 9.0),
        );
    let ys = array<vec3f, 8>(
            vec3f(10001.0, 1.0, 1.0),
            vec3f(10002.0, 2.0, 2.0),
            vec3f(10003.0, 3.0, 3.0),
            vec3f(10004.0, 4.0, 4.0),
            vec3f(10005.0, 5.0, 5.0),
            vec3f(10006.0, 6.0, 6.0),
            vec3f(10007.0, 7.0, 7.0),
            vec3f(10008.0, 8.0, 8.0),
        );
    let cov = online_covariance_push_vec3f(
            online_covariance_push_vec3f(
                online_covariance_merge_vec3f(
                    online_covariance_push_vec3f(
                        online_covariance_push_vec3f(
                            online_covariance_push_vec3f(
                                online_covariance_init_vec3f(),
                                xs[0],
                                ys[0],
                            ),
                            xs[1],
                            ys[1],
                        ),
                        xs[2],
                        ys[2],
                    ),
                    online_covariance_push_vec3f(
                        online_covariance_push_vec3f(
                            online_covariance_push_vec3f(
                                online_covariance_init_vec3f(),
                                xs[3],
                                ys[3],
                            ),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                ),
                xs[6],
                ys[6],
            ),
            xs[7],
            ys[7],
        );
    return check_eight_vec3f(
            cov,
            vec3u(0x461c5364u, 0x408fff70u, 0x409fff60u),
            vec3u(0x461c549cu, 0x40900090u, 0x40a000a0u),
            vec3u(0x461c5164u, 0x408fff70u, 0x408fff70u),
            vec3u(0x461c529cu, 0x40900090u, 0x40900090u),
            vec3u(0x4086f000u, 0x40a7ff58u, 0x4087ff78u),
            vec3u(0x40891000u, 0x40a800a8u, 0x40880088u),
            vec3u(0x409a36dcu, 0x40bfff40u, 0x409b6d1cu),
            vec3u(0x409ca492u, 0x40c000c0u, 0x409b6e52u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_pushed_mixed_vec4f() -> vec4<bool> {
    let xs = array<vec4f, 8>(
            vec4f(2.0, 2.0, 1.0, 10002.0),
            vec4f(4.0, 4.0, 2.0, 10004.0),
            vec4f(4.0, 4.0, 3.0, 10004.0),
            vec4f(4.0, 4.0, 4.0, 10004.0),
            vec4f(5.0, 5.0, 5.0, 10005.0),
            vec4f(5.0, 5.0, 6.0, 10005.0),
            vec4f(7.0, 7.0, 7.0, 10007.0),
            vec4f(9.0, 9.0, 8.0, 10009.0),
        );
    let ys = array<vec4f, 8>(
            vec4f(1.0, 8.0, 1.0, 10001.0),
            vec4f(2.0, 6.0, 2.0, 10002.0),
            vec4f(3.0, 6.0, 3.0, 10003.0),
            vec4f(4.0, 6.0, 4.0, 10004.0),
            vec4f(5.0, 5.0, 5.0, 10005.0),
            vec4f(6.0, 5.0, 6.0, 10006.0),
            vec4f(7.0, 3.0, 7.0, 10007.0),
            vec4f(8.0, 1.0, 8.0, 10008.0),
        );
    let cov = online_covariance_push_vec4f(
            online_covariance_push_vec4f(
                online_covariance_push_vec4f(
                    online_covariance_push_vec4f(
                        online_covariance_push_vec4f(
                            online_covariance_push_vec4f(
                                online_covariance_push_vec4f(
                                    online_covariance_push_vec4f(
                                        online_covariance_init_vec4f(),
                                        xs[0],
                                        ys[0],
                                    ),
                                    xs[1],
                                    ys[1],
                                ),
                                xs[2],
                                ys[2],
                            ),
                            xs[3],
                            ys[3],
                        ),
                        xs[4],
                        ys[4],
                    ),
                    xs[5],
                    ys[5],
                ),
                xs[6],
                ys[6],
            ),
            xs[7],
            ys[7],
        );
    return check_eight_vec4f(
            cov,
            vec4u(0x409fff60u, 0x409fff60u, 0x408fff70u, 0x461c5364u),
            vec4u(0x40a000a0u, 0x40a000a0u, 0x40900090u, 0x461c549cu),
            vec4u(0x408fff70u, 0x409fff60u, 0x408fff70u, 0x461c5164u),
            vec4u(0x40900090u, 0x40a000a0u, 0x40900090u, 0x461c529cu),
            vec4u(0x4087ff78u, 0xc07fff00u, 0x40a7ff58u, 0x4086f000u),
            vec4u(0x40880088u, 0xc0800080u, 0x40a800a8u, 0x40891000u),
            vec4u(0x409b6d1cu, 0xc0924893u, 0x40bfff40u, 0x409a36dcu),
            vec4u(0x409b6e52u, 0xc09249b6u, 0x40c000c0u, 0x409ca492u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_3_5_mixed_vec4f() -> vec4<bool> {
    let xs = array<vec4f, 8>(
            vec4f(2.0, 2.0, 1.0, 10002.0),
            vec4f(4.0, 4.0, 2.0, 10004.0),
            vec4f(4.0, 4.0, 3.0, 10004.0),
            vec4f(4.0, 4.0, 4.0, 10004.0),
            vec4f(5.0, 5.0, 5.0, 10005.0),
            vec4f(5.0, 5.0, 6.0, 10005.0),
            vec4f(7.0, 7.0, 7.0, 10007.0),
            vec4f(9.0, 9.0, 8.0, 10009.0),
        );
    let ys = array<vec4f, 8>(
            vec4f(1.0, 8.0, 1.0, 10001.0),
            vec4f(2.0, 6.0, 2.0, 10002.0),
            vec4f(3.0, 6.0, 3.0, 10003.0),
            vec4f(4.0, 6.0, 4.0, 10004.0),
            vec4f(5.0, 5.0, 5.0, 10005.0),
            vec4f(6.0, 5.0, 6.0, 10006.0),
            vec4f(7.0, 3.0, 7.0, 10007.0),
            vec4f(8.0, 1.0, 8.0, 10008.0),
        );
    let cov = online_covariance_merge_vec4f(
            online_covariance_push_vec4f(
                online_covariance_push_vec4f(
                    online_covariance_push_vec4f(online_covariance_init_vec4f(), xs[0], ys[0]),
                    xs[1],
                    ys[1],
                ),
                xs[2],
                ys[2],
            ),
            online_covariance_push_vec4f(
                online_covariance_push_vec4f(
                    online_covariance_push_vec4f(
                        online_covariance_push_vec4f(
                            online_covariance_push_vec4f(
                                online_covariance_init_vec4f(),
                                xs[3],
                                ys[3],
                            ),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                    xs[6],
                    ys[6],
                ),
                xs[7],
                ys[7],
            ),
        );
    return check_eight_vec4f(
            cov,
            vec4u(0x409fff60u, 0x409fff60u, 0x408fff70u, 0x461c5364u),
            vec4u(0x40a000a0u, 0x40a000a0u, 0x40900090u, 0x461c549cu),
            vec4u(0x408fff70u, 0x409fff60u, 0x408fff70u, 0x461c5164u),
            vec4u(0x40900090u, 0x40a000a0u, 0x40900090u, 0x461c529cu),
            vec4u(0x4087ff78u, 0xc07fff00u, 0x40a7ff58u, 0x4086f000u),
            vec4u(0x40880088u, 0xc0800080u, 0x40a800a8u, 0x40891000u),
            vec4u(0x409b6d1cu, 0xc0924893u, 0x40bfff40u, 0x409a36dcu),
            vec4u(0x409b6e52u, 0xc09249b6u, 0x40c000c0u, 0x409ca492u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_7_1_reversed_mixed_vec4f() -> vec4<bool> {
    let xs = array<vec4f, 8>(
            vec4f(2.0, 2.0, 1.0, 10002.0),
            vec4f(4.0, 4.0, 2.0, 10004.0),
            vec4f(4.0, 4.0, 3.0, 10004.0),
            vec4f(4.0, 4.0, 4.0, 10004.0),
            vec4f(5.0, 5.0, 5.0, 10005.0),
            vec4f(5.0, 5.0, 6.0, 10005.0),
            vec4f(7.0, 7.0, 7.0, 10007.0),
            vec4f(9.0, 9.0, 8.0, 10009.0),
        );
    let ys = array<vec4f, 8>(
            vec4f(1.0, 8.0, 1.0, 10001.0),
            vec4f(2.0, 6.0, 2.0, 10002.0),
            vec4f(3.0, 6.0, 3.0, 10003.0),
            vec4f(4.0, 6.0, 4.0, 10004.0),
            vec4f(5.0, 5.0, 5.0, 10005.0),
            vec4f(6.0, 5.0, 6.0, 10006.0),
            vec4f(7.0, 3.0, 7.0, 10007.0),
            vec4f(8.0, 1.0, 8.0, 10008.0),
        );
    let cov = online_covariance_merge_vec4f(
            online_covariance_push_vec4f(
                online_covariance_push_vec4f(
                    online_covariance_push_vec4f(
                        online_covariance_push_vec4f(
                            online_covariance_push_vec4f(
                                online_covariance_push_vec4f(
                                    online_covariance_push_vec4f(
                                        online_covariance_init_vec4f(),
                                        xs[1],
                                        ys[1],
                                    ),
                                    xs[2],
                                    ys[2],
                                ),
                                xs[3],
                                ys[3],
                            ),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                    xs[6],
                    ys[6],
                ),
                xs[7],
                ys[7],
            ),
            online_covariance_push_vec4f(online_covariance_init_vec4f(), xs[0], ys[0]),
        );
    return check_eight_vec4f(
            cov,
            vec4u(0x409fff60u, 0x409fff60u, 0x408fff70u, 0x461c5364u),
            vec4u(0x40a000a0u, 0x40a000a0u, 0x40900090u, 0x461c549cu),
            vec4u(0x408fff70u, 0x409fff60u, 0x408fff70u, 0x461c5164u),
            vec4u(0x40900090u, 0x40a000a0u, 0x40900090u, 0x461c529cu),
            vec4u(0x4087ff78u, 0xc07fff00u, 0x40a7ff58u, 0x4086f000u),
            vec4u(0x40880088u, 0xc0800080u, 0x40a800a8u, 0x40891000u),
            vec4u(0x409b6d1cu, 0xc0924893u, 0x40bfff40u, 0x409a36dcu),
            vec4u(0x409b6e52u, 0xc09249b6u, 0x40c000c0u, 0x409ca492u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_merged_tree_mixed_vec4f() -> vec4<bool> {
    let xs = array<vec4f, 8>(
            vec4f(2.0, 2.0, 1.0, 10002.0),
            vec4f(4.0, 4.0, 2.0, 10004.0),
            vec4f(4.0, 4.0, 3.0, 10004.0),
            vec4f(4.0, 4.0, 4.0, 10004.0),
            vec4f(5.0, 5.0, 5.0, 10005.0),
            vec4f(5.0, 5.0, 6.0, 10005.0),
            vec4f(7.0, 7.0, 7.0, 10007.0),
            vec4f(9.0, 9.0, 8.0, 10009.0),
        );
    let ys = array<vec4f, 8>(
            vec4f(1.0, 8.0, 1.0, 10001.0),
            vec4f(2.0, 6.0, 2.0, 10002.0),
            vec4f(3.0, 6.0, 3.0, 10003.0),
            vec4f(4.0, 6.0, 4.0, 10004.0),
            vec4f(5.0, 5.0, 5.0, 10005.0),
            vec4f(6.0, 5.0, 6.0, 10006.0),
            vec4f(7.0, 3.0, 7.0, 10007.0),
            vec4f(8.0, 1.0, 8.0, 10008.0),
        );
    let cov = online_covariance_merge_vec4f(
            online_covariance_merge_vec4f(
                online_covariance_push_vec4f(
                    online_covariance_push_vec4f(online_covariance_init_vec4f(), xs[0], ys[0]),
                    xs[1],
                    ys[1],
                ),
                online_covariance_push_vec4f(
                    online_covariance_push_vec4f(online_covariance_init_vec4f(), xs[2], ys[2]),
                    xs[3],
                    ys[3],
                ),
            ),
            online_covariance_merge_vec4f(
                online_covariance_push_vec4f(
                    online_covariance_push_vec4f(online_covariance_init_vec4f(), xs[4], ys[4]),
                    xs[5],
                    ys[5],
                ),
                online_covariance_push_vec4f(
                    online_covariance_push_vec4f(online_covariance_init_vec4f(), xs[6], ys[6]),
                    xs[7],
                    ys[7],
                ),
            ),
        );
    return check_eight_vec4f(
            cov,
            vec4u(0x409fff60u, 0x409fff60u, 0x408fff70u, 0x461c5364u),
            vec4u(0x40a000a0u, 0x40a000a0u, 0x40900090u, 0x461c549cu),
            vec4u(0x408fff70u, 0x409fff60u, 0x408fff70u, 0x461c5164u),
            vec4u(0x40900090u, 0x40a000a0u, 0x40900090u, 0x461c529cu),
            vec4u(0x4087ff78u, 0xc07fff00u, 0x40a7ff58u, 0x4086f000u),
            vec4u(0x40880088u, 0xc0800080u, 0x40a800a8u, 0x40891000u),
            vec4u(0x409b6d1cu, 0xc0924893u, 0x40bfff40u, 0x409a36dcu),
            vec4u(0x409b6e52u, 0xc09249b6u, 0x40c000c0u, 0x409ca492u),
        );
}

@expects(vec4<bool>(true))
fn test_online_covariance_pushed_after_merge_mixed_vec4f() -> vec4<bool> {
    let xs = array<vec4f, 8>(
            vec4f(2.0, 2.0, 1.0, 10002.0),
            vec4f(4.0, 4.0, 2.0, 10004.0),
            vec4f(4.0, 4.0, 3.0, 10004.0),
            vec4f(4.0, 4.0, 4.0, 10004.0),
            vec4f(5.0, 5.0, 5.0, 10005.0),
            vec4f(5.0, 5.0, 6.0, 10005.0),
            vec4f(7.0, 7.0, 7.0, 10007.0),
            vec4f(9.0, 9.0, 8.0, 10009.0),
        );
    let ys = array<vec4f, 8>(
            vec4f(1.0, 8.0, 1.0, 10001.0),
            vec4f(2.0, 6.0, 2.0, 10002.0),
            vec4f(3.0, 6.0, 3.0, 10003.0),
            vec4f(4.0, 6.0, 4.0, 10004.0),
            vec4f(5.0, 5.0, 5.0, 10005.0),
            vec4f(6.0, 5.0, 6.0, 10006.0),
            vec4f(7.0, 3.0, 7.0, 10007.0),
            vec4f(8.0, 1.0, 8.0, 10008.0),
        );
    let cov = online_covariance_push_vec4f(
            online_covariance_push_vec4f(
                online_covariance_merge_vec4f(
                    online_covariance_push_vec4f(
                        online_covariance_push_vec4f(
                            online_covariance_push_vec4f(
                                online_covariance_init_vec4f(),
                                xs[0],
                                ys[0],
                            ),
                            xs[1],
                            ys[1],
                        ),
                        xs[2],
                        ys[2],
                    ),
                    online_covariance_push_vec4f(
                        online_covariance_push_vec4f(
                            online_covariance_push_vec4f(
                                online_covariance_init_vec4f(),
                                xs[3],
                                ys[3],
                            ),
                            xs[4],
                            ys[4],
                        ),
                        xs[5],
                        ys[5],
                    ),
                ),
                xs[6],
                ys[6],
            ),
            xs[7],
            ys[7],
        );
    return check_eight_vec4f(
            cov,
            vec4u(0x409fff60u, 0x409fff60u, 0x408fff70u, 0x461c5364u),
            vec4u(0x40a000a0u, 0x40a000a0u, 0x40900090u, 0x461c549cu),
            vec4u(0x408fff70u, 0x409fff60u, 0x408fff70u, 0x461c5164u),
            vec4u(0x40900090u, 0x40a000a0u, 0x40900090u, 0x461c529cu),
            vec4u(0x4087ff78u, 0xc07fff00u, 0x40a7ff58u, 0x4086f000u),
            vec4u(0x40880088u, 0xc0800080u, 0x40a800a8u, 0x40891000u),
            vec4u(0x409b6d1cu, 0xc0924893u, 0x40bfff40u, 0x409a36dcu),
            vec4u(0x409b6e52u, 0xc09249b6u, 0x40c000c0u, 0x409ca492u),
        );
}

// After the first pair, the means must equal its two values and both
// covariance functions must return zero.
@expects(vec4<bool>(true))
fn test_online_covariance_single_pair_f32() -> vec4<bool> {
    let cov = online_covariance_push_f32(online_covariance_init_f32(), -3.5, 8.0);
    return vec4(
            cov.count == 1u,
            all(cov.mean_x == -3.5) && all(cov.mean_y == 8.0),
            all(online_covariance_population_f32(cov) == 0.0),
            all(online_covariance_sample_f32(cov) == 0.0),
        );
}

// An empty summary must return zero from both covariance functions.
@expects(vec2<bool>(true))
fn test_online_covariance_empty_f32() -> vec2<bool> {
    let cov = online_covariance_init_f32();
    return vec2(
            all(online_covariance_population_f32(cov) == 0.0),
            all(online_covariance_sample_f32(cov) == 0.0),
        );
}

// With fewer than two pairs, both covariance functions must return zero even
// if `comoment` is nonzero.
@expects(vec4<bool>(true))
fn test_online_covariance_small_count_ignores_comoment_f32() -> vec4<bool> {
    let empty = OnlineCovariance_f32(0u, 2.5, 8.0, 6.0);
    let single = OnlineCovariance_f32(1u, 2.5, 8.0, 6.0);
    return vec4(
            all(online_covariance_population_f32(empty) == 0.0),
            all(online_covariance_sample_f32(empty) == 0.0),
            all(online_covariance_population_f32(single) == 0.0),
            all(online_covariance_sample_f32(single) == 0.0),
        );
}

// Adding the first pair must replace any leftover fields in a summary whose
// `count` is zero.
@expects(vec3<bool>(true))
fn test_online_covariance_push_ignores_empty_fields_f32() -> vec3<bool> {
    let empty = OnlineCovariance_f32(0u, 2.5, 2.5, 6.0);
    let cov = online_covariance_push_f32(empty, -3.5, 8.0);
    return vec3(
            cov.count == 1u,
            all(cov.mean_x == -3.5) && all(cov.mean_y == 8.0),
            all(cov.comoment == 0.0),
        );
}

// An empty summary on either side of a merge must leave the other summary
// unchanged, even if the empty summary has nonzero fields.
@expects(vec4<bool>(true))
fn test_online_covariance_merge_empty_side_f32() -> vec4<bool> {
    let full = OnlineCovariance_f32(3u, 2.5, 8.0, 6.0);
    let empty = online_covariance_init_f32();
    let stale = OnlineCovariance_f32(0u, -3.5, -3.5, 2.5);
    let left = online_covariance_merge_f32(empty, full);
    let right = online_covariance_merge_f32(full, stale);
    return vec4(
            left.count == 3u && right.count == 3u,
            all(left.mean_x == 2.5) && all(left.mean_y == 8.0) && all(right.mean_x == 2.5)
            && all(right.mean_y == 8.0),
            all(left.comoment == 6.0),
            all(right.comoment == 6.0),
        );
}

// Merging two empty summaries must leave `count` zero. The next push must
// start a fresh summary, ignoring any leftover fields.
@expects(vec3<bool>(true))
fn test_online_covariance_merge_both_empty_f32() -> vec3<bool> {
    let empty = online_covariance_init_f32();
    let stale = OnlineCovariance_f32(0u, 2.5, 2.5, 6.0);
    let merged = online_covariance_merge_f32(empty, stale);
    let cov = online_covariance_push_f32(merged, -3.5, 8.0);
    return vec3(
            merged.count == 0u,
            cov.count == 1u,
            all(cov.mean_x == -3.5) && all(cov.mean_y == 8.0) && all(cov.comoment == 0.0),
        );
}

// After the first pair, the means must equal its two values and both
// covariance functions must return zero.
@expects(vec4<bool>(true))
fn test_online_covariance_single_pair_vec2f() -> vec4<bool> {
    let cov = online_covariance_push_vec2f(
            online_covariance_init_vec2f(),
            vec2f(-3.5, 0.75),
            vec2f(8.0, -0.5),
        );
    return vec4(
            cov.count == 1u,
            all(cov.mean_x == vec2f(-3.5, 0.75)) && all(cov.mean_y == vec2f(8.0, -0.5)),
            all(online_covariance_population_vec2f(cov) == vec2f(0.0)),
            all(online_covariance_sample_vec2f(cov) == vec2f(0.0)),
        );
}

// An empty summary must return zero from both covariance functions.
@expects(vec2<bool>(true))
fn test_online_covariance_empty_vec2f() -> vec2<bool> {
    let cov = online_covariance_init_vec2f();
    return vec2(
            all(online_covariance_population_vec2f(cov) == vec2f(0.0)),
            all(online_covariance_sample_vec2f(cov) == vec2f(0.0)),
        );
}

// With fewer than two pairs, both covariance functions must return zero even
// if `comoment` is nonzero.
@expects(vec4<bool>(true))
fn test_online_covariance_small_count_ignores_comoment_vec2f() -> vec4<bool> {
    let empty = OnlineCovariance_vec2f(0u, vec2f(2.5, -6.0), vec2f(8.0, -0.5), vec2f(6.0, -0.25));
    let single = OnlineCovariance_vec2f(1u, vec2f(2.5, -6.0), vec2f(8.0, -0.5), vec2f(6.0, -0.25));
    return vec4(
            all(online_covariance_population_vec2f(empty) == vec2f(0.0)),
            all(online_covariance_sample_vec2f(empty) == vec2f(0.0)),
            all(online_covariance_population_vec2f(single) == vec2f(0.0)),
            all(online_covariance_sample_vec2f(single) == vec2f(0.0)),
        );
}

// Adding the first pair must replace any leftover fields in a summary whose
// `count` is zero.
@expects(vec3<bool>(true))
fn test_online_covariance_push_ignores_empty_fields_vec2f() -> vec3<bool> {
    let empty = OnlineCovariance_vec2f(0u, vec2f(2.5, -6.0), vec2f(2.5, -6.0), vec2f(6.0, -0.25));
    let cov = online_covariance_push_vec2f(empty, vec2f(-3.5, 0.75), vec2f(8.0, -0.5));
    return vec3(
            cov.count == 1u,
            all(cov.mean_x == vec2f(-3.5, 0.75)) && all(cov.mean_y == vec2f(8.0, -0.5)),
            all(cov.comoment == vec2f(0.0)),
        );
}

// An empty summary on either side of a merge must leave the other summary
// unchanged, even if the empty summary has nonzero fields.
@expects(vec4<bool>(true))
fn test_online_covariance_merge_empty_side_vec2f() -> vec4<bool> {
    let full = OnlineCovariance_vec2f(3u, vec2f(2.5, -6.0), vec2f(8.0, -0.5), vec2f(6.0, -0.25));
    let empty = online_covariance_init_vec2f();
    let stale = OnlineCovariance_vec2f(0u, vec2f(-3.5, 0.75), vec2f(-3.5, 0.75), vec2f(2.5, -6.0));
    let left = online_covariance_merge_vec2f(empty, full);
    let right = online_covariance_merge_vec2f(full, stale);
    return vec4(
            left.count == 3u && right.count == 3u,
            all(left.mean_x == vec2f(2.5, -6.0)) && all(left.mean_y == vec2f(8.0, -0.5))
            && all(right.mean_x == vec2f(2.5, -6.0)) && all(right.mean_y == vec2f(8.0, -0.5)),
            all(left.comoment == vec2f(6.0, -0.25)),
            all(right.comoment == vec2f(6.0, -0.25)),
        );
}

// Merging two empty summaries must leave `count` zero. The next push must
// start a fresh summary, ignoring any leftover fields.
@expects(vec3<bool>(true))
fn test_online_covariance_merge_both_empty_vec2f() -> vec3<bool> {
    let empty = online_covariance_init_vec2f();
    let stale = OnlineCovariance_vec2f(0u, vec2f(2.5, -6.0), vec2f(2.5, -6.0), vec2f(6.0, -0.25));
    let merged = online_covariance_merge_vec2f(empty, stale);
    let cov = online_covariance_push_vec2f(merged, vec2f(-3.5, 0.75), vec2f(8.0, -0.5));
    return vec3(
            merged.count == 0u,
            cov.count == 1u,
            all(cov.mean_x == vec2f(-3.5, 0.75)) && all(cov.mean_y == vec2f(8.0, -0.5))
            && all(cov.comoment == vec2f(0.0)),
        );
}

// After the first pair, the means must equal its two values and both
// covariance functions must return zero.
@expects(vec4<bool>(true))
fn test_online_covariance_single_pair_vec3f() -> vec4<bool> {
    let cov = online_covariance_push_vec3f(
            online_covariance_init_vec3f(),
            vec3f(-3.5, 0.75, 1024.25),
            vec3f(8.0, -0.5, 3.25),
        );
    return vec4(
            cov.count == 1u,
            all(cov.mean_x == vec3f(-3.5, 0.75, 1024.25))
            && all(cov.mean_y == vec3f(8.0, -0.5, 3.25)),
            all(online_covariance_population_vec3f(cov) == vec3f(0.0)),
            all(online_covariance_sample_vec3f(cov) == vec3f(0.0)),
        );
}

// An empty summary must return zero from both covariance functions.
@expects(vec2<bool>(true))
fn test_online_covariance_empty_vec3f() -> vec2<bool> {
    let cov = online_covariance_init_vec3f();
    return vec2(
            all(online_covariance_population_vec3f(cov) == vec3f(0.0)),
            all(online_covariance_sample_vec3f(cov) == vec3f(0.0)),
        );
}

// With fewer than two pairs, both covariance functions must return zero even
// if `comoment` is nonzero.
@expects(vec4<bool>(true))
fn test_online_covariance_small_count_ignores_comoment_vec3f() -> vec4<bool> {
    let empty = OnlineCovariance_vec3f(
            0u,
            vec3f(2.5, -6.0, 0.5),
            vec3f(8.0, -0.5, 3.25),
            vec3f(6.0, -0.25, 12.0),
        );
    let single = OnlineCovariance_vec3f(
            1u,
            vec3f(2.5, -6.0, 0.5),
            vec3f(8.0, -0.5, 3.25),
            vec3f(6.0, -0.25, 12.0),
        );
    return vec4(
            all(online_covariance_population_vec3f(empty) == vec3f(0.0)),
            all(online_covariance_sample_vec3f(empty) == vec3f(0.0)),
            all(online_covariance_population_vec3f(single) == vec3f(0.0)),
            all(online_covariance_sample_vec3f(single) == vec3f(0.0)),
        );
}

// Adding the first pair must replace any leftover fields in a summary whose
// `count` is zero.
@expects(vec3<bool>(true))
fn test_online_covariance_push_ignores_empty_fields_vec3f() -> vec3<bool> {
    let empty = OnlineCovariance_vec3f(
            0u,
            vec3f(2.5, -6.0, 0.5),
            vec3f(2.5, -6.0, 0.5),
            vec3f(6.0, -0.25, 12.0),
        );
    let cov = online_covariance_push_vec3f(
            empty,
            vec3f(-3.5, 0.75, 1024.25),
            vec3f(8.0, -0.5, 3.25),
        );
    return vec3(
            cov.count == 1u,
            all(cov.mean_x == vec3f(-3.5, 0.75, 1024.25))
            && all(cov.mean_y == vec3f(8.0, -0.5, 3.25)),
            all(cov.comoment == vec3f(0.0)),
        );
}

// An empty summary on either side of a merge must leave the other summary
// unchanged, even if the empty summary has nonzero fields.
@expects(vec4<bool>(true))
fn test_online_covariance_merge_empty_side_vec3f() -> vec4<bool> {
    let full = OnlineCovariance_vec3f(
            3u,
            vec3f(2.5, -6.0, 0.5),
            vec3f(8.0, -0.5, 3.25),
            vec3f(6.0, -0.25, 12.0),
        );
    let empty = online_covariance_init_vec3f();
    let stale = OnlineCovariance_vec3f(
            0u,
            vec3f(-3.5, 0.75, 1024.25),
            vec3f(-3.5, 0.75, 1024.25),
            vec3f(2.5, -6.0, 0.5),
        );
    let left = online_covariance_merge_vec3f(empty, full);
    let right = online_covariance_merge_vec3f(full, stale);
    return vec4(
            left.count == 3u && right.count == 3u,
            all(left.mean_x == vec3f(2.5, -6.0, 0.5)) && all(left.mean_y == vec3f(8.0, -0.5, 3.25))
            && all(right.mean_x == vec3f(2.5, -6.0, 0.5))
            && all(right.mean_y == vec3f(8.0, -0.5, 3.25)),
            all(left.comoment == vec3f(6.0, -0.25, 12.0)),
            all(right.comoment == vec3f(6.0, -0.25, 12.0)),
        );
}

// Merging two empty summaries must leave `count` zero. The next push must
// start a fresh summary, ignoring any leftover fields.
@expects(vec3<bool>(true))
fn test_online_covariance_merge_both_empty_vec3f() -> vec3<bool> {
    let empty = online_covariance_init_vec3f();
    let stale = OnlineCovariance_vec3f(
            0u,
            vec3f(2.5, -6.0, 0.5),
            vec3f(2.5, -6.0, 0.5),
            vec3f(6.0, -0.25, 12.0),
        );
    let merged = online_covariance_merge_vec3f(empty, stale);
    let cov = online_covariance_push_vec3f(
            merged,
            vec3f(-3.5, 0.75, 1024.25),
            vec3f(8.0, -0.5, 3.25),
        );
    return vec3(
            merged.count == 0u,
            cov.count == 1u,
            all(cov.mean_x == vec3f(-3.5, 0.75, 1024.25))
            && all(cov.mean_y == vec3f(8.0, -0.5, 3.25)) && all(cov.comoment == vec3f(0.0)),
        );
}

// After the first pair, the means must equal its two values and both
// covariance functions must return zero.
@expects(vec4<bool>(true))
fn test_online_covariance_single_pair_vec4f() -> vec4<bool> {
    let cov = online_covariance_push_vec4f(
            online_covariance_init_vec4f(),
            vec4f(-3.5, 0.75, 1024.25, -0.125),
            vec4f(8.0, -0.5, 3.25, 640.0),
        );
    return vec4(
            cov.count == 1u,
            all(cov.mean_x == vec4f(-3.5, 0.75, 1024.25, -0.125))
            && all(cov.mean_y == vec4f(8.0, -0.5, 3.25, 640.0)),
            all(online_covariance_population_vec4f(cov) == vec4f(0.0)),
            all(online_covariance_sample_vec4f(cov) == vec4f(0.0)),
        );
}

// An empty summary must return zero from both covariance functions.
@expects(vec2<bool>(true))
fn test_online_covariance_empty_vec4f() -> vec2<bool> {
    let cov = online_covariance_init_vec4f();
    return vec2(
            all(online_covariance_population_vec4f(cov) == vec4f(0.0)),
            all(online_covariance_sample_vec4f(cov) == vec4f(0.0)),
        );
}

// With fewer than two pairs, both covariance functions must return zero even
// if `comoment` is nonzero.
@expects(vec4<bool>(true))
fn test_online_covariance_small_count_ignores_comoment_vec4f() -> vec4<bool> {
    let empty = OnlineCovariance_vec4f(
            0u,
            vec4f(2.5, -6.0, 0.5, 300.0),
            vec4f(8.0, -0.5, 3.25, 640.0),
            vec4f(6.0, -0.25, 12.0, 1.5),
        );
    let single = OnlineCovariance_vec4f(
            1u,
            vec4f(2.5, -6.0, 0.5, 300.0),
            vec4f(8.0, -0.5, 3.25, 640.0),
            vec4f(6.0, -0.25, 12.0, 1.5),
        );
    return vec4(
            all(online_covariance_population_vec4f(empty) == vec4f(0.0)),
            all(online_covariance_sample_vec4f(empty) == vec4f(0.0)),
            all(online_covariance_population_vec4f(single) == vec4f(0.0)),
            all(online_covariance_sample_vec4f(single) == vec4f(0.0)),
        );
}

// Adding the first pair must replace any leftover fields in a summary whose
// `count` is zero.
@expects(vec3<bool>(true))
fn test_online_covariance_push_ignores_empty_fields_vec4f() -> vec3<bool> {
    let empty = OnlineCovariance_vec4f(
            0u,
            vec4f(2.5, -6.0, 0.5, 300.0),
            vec4f(2.5, -6.0, 0.5, 300.0),
            vec4f(6.0, -0.25, 12.0, 1.5),
        );
    let cov = online_covariance_push_vec4f(
            empty,
            vec4f(-3.5, 0.75, 1024.25, -0.125),
            vec4f(8.0, -0.5, 3.25, 640.0),
        );
    return vec3(
            cov.count == 1u,
            all(cov.mean_x == vec4f(-3.5, 0.75, 1024.25, -0.125))
            && all(cov.mean_y == vec4f(8.0, -0.5, 3.25, 640.0)),
            all(cov.comoment == vec4f(0.0)),
        );
}

// An empty summary on either side of a merge must leave the other summary
// unchanged, even if the empty summary has nonzero fields.
@expects(vec4<bool>(true))
fn test_online_covariance_merge_empty_side_vec4f() -> vec4<bool> {
    let full = OnlineCovariance_vec4f(
            3u,
            vec4f(2.5, -6.0, 0.5, 300.0),
            vec4f(8.0, -0.5, 3.25, 640.0),
            vec4f(6.0, -0.25, 12.0, 1.5),
        );
    let empty = online_covariance_init_vec4f();
    let stale = OnlineCovariance_vec4f(
            0u,
            vec4f(-3.5, 0.75, 1024.25, -0.125),
            vec4f(-3.5, 0.75, 1024.25, -0.125),
            vec4f(2.5, -6.0, 0.5, 300.0),
        );
    let left = online_covariance_merge_vec4f(empty, full);
    let right = online_covariance_merge_vec4f(full, stale);
    return vec4(
            left.count == 3u && right.count == 3u,
            all(left.mean_x == vec4f(2.5, -6.0, 0.5, 300.0))
            && all(left.mean_y == vec4f(8.0, -0.5, 3.25, 640.0))
            && all(right.mean_x == vec4f(2.5, -6.0, 0.5, 300.0))
            && all(right.mean_y == vec4f(8.0, -0.5, 3.25, 640.0)),
            all(left.comoment == vec4f(6.0, -0.25, 12.0, 1.5)),
            all(right.comoment == vec4f(6.0, -0.25, 12.0, 1.5)),
        );
}

// Merging two empty summaries must leave `count` zero. The next push must
// start a fresh summary, ignoring any leftover fields.
@expects(vec3<bool>(true))
fn test_online_covariance_merge_both_empty_vec4f() -> vec3<bool> {
    let empty = online_covariance_init_vec4f();
    let stale = OnlineCovariance_vec4f(
            0u,
            vec4f(2.5, -6.0, 0.5, 300.0),
            vec4f(2.5, -6.0, 0.5, 300.0),
            vec4f(6.0, -0.25, 12.0, 1.5),
        );
    let merged = online_covariance_merge_vec4f(empty, stale);
    let cov = online_covariance_push_vec4f(
            merged,
            vec4f(-3.5, 0.75, 1024.25, -0.125),
            vec4f(8.0, -0.5, 3.25, 640.0),
        );
    return vec3(
            merged.count == 0u,
            cov.count == 1u,
            all(cov.mean_x == vec4f(-3.5, 0.75, 1024.25, -0.125))
            && all(cov.mean_y == vec4f(8.0, -0.5, 3.25, 640.0)) && all(cov.comoment == vec4f(0.0)),
        );
}

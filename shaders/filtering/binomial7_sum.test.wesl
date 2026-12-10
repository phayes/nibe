// Generated from src/shaders/filtering/binomial7_sum.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::binomial::{binomial7_sum_u32, binomial7_weight_total};

// A value no selected tap holds. If an unselected tap leaked into a sum, the
// sum would wrap far from every expected value.
const unused = 0xffffffffu;

// With every tap selected, a sample of one on tap `k` returns the weight of
// tap `k`.
@expects(array<u32, 7>(1u, 6u, 15u, 20u, 15u, 6u, 1u))
fn test_binomial7_sum_full_weights_u32() -> array<u32, 7> {
    var result: array<u32, 7>;
    for(var k = 0u; k < 7u; k++) {
        var samples: array<u32, 7>;
        samples[k] = 1u;
        result[k] = binomial7_sum_u32(samples, 0x7fu);
    }
    return result;
}

// Distinct samples check each product: 1*1 + 6*2 + 15*3 + 20*4 + 15*5 + 6*6
// + 1*7 = 256.
@expects(256u)
fn test_binomial7_sum_full_u32() -> u32 {
    return binomial7_sum_u32(array<u32, 7>(1u, 2u, 3u, 4u, 5u, 6u, 7u), 0x7fu);
}

// Unselected taps are skipped at both edges, around a hole, and when only
// bits above 6 add to the mask.
@expects(array<u32, 4>(42u, 42u, 176u, 20u))
fn test_binomial7_sum_masked_u32() -> array<u32, 4> {
    return array<u32, 4>(
            binomial7_sum_u32(array<u32, 7>(unused, unused, unused, 1u, 1u, 1u, 1u), 0x78u),
            binomial7_sum_u32(array<u32, 7>(1u, 1u, 1u, 1u, unused, unused, unused), 0x0fu),
            binomial7_sum_u32(array<u32, 7>(1u, 2u, 3u, unused, 5u, 6u, 7u), 0x77u),
            binomial7_sum_u32(
                array<u32, 7>(unused, unused, unused, 1u, unused, unused, unused),
                0xffffff88u,
            ),
        );
}

// The documented largest sample, 2^26 - 1, on every tap gives 64 times it,
// which is the largest sum that fits.
@expects(4294967232u)
fn test_binomial7_sum_largest_u32() -> u32 {
    var samples: array<u32, 7>;
    for(var k = 0u; k < 7u; k++) {
        samples[k] = 67108863u;
    }
    return binomial7_sum_u32(samples, 0x7fu);
}

// Two passes over the corner of a grid, where the first three rows and columns
// are outside. Sample `(x, y)` is `10 * y + x`, which is not a product of a
// row and a column factor. Written out in 2D, the weighted sum is
// sum over x, y in 0..3 of w(x) * w(y) * (10 * y + x), with w = 20, 15, 6, 1:
// 10 * 42 * 30 + 42 * 30 = 13860. The weight total is 42 * 42 = 1764, and
// 13860 / 1764 is about 7.86.
@expects(array<u32, 4>(13860u, 1764u, 7u, 8u))
fn test_binomial7_sum_two_pass_corner_u32() -> array<u32, 4> {
    let valid = 0x78u;
    var row_sums: array<u32, 7>;
    for(var y = 0u; y < 7u; y++) {
        var row: array<u32, 7>;
        for(var x = 0u; x < 7u; x++) {
            row[x] = select(10u * (y - 3u) + (x - 3u), unused, x < 3u || y < 3u);
        }
        row_sums[y] = select(binomial7_sum_u32(row, valid), unused, y < 3u);
    }
    let sum = binomial7_sum_u32(row_sums, valid);
    let total = binomial7_weight_total(valid) * binomial7_weight_total(valid);
    return array<u32, 4>(sum, total, sum / total, (sum + total / 2u) / total);
}

// The documented two-pass bound, 2^20 - 1, on every sample of both passes
// gives 4096 times it, which still fits in `u32`.
@expects(4294963200u)
fn test_binomial7_sum_two_pass_largest_u32() -> u32 {
    var row: array<u32, 7>;
    for(var k = 0u; k < 7u; k++) {
        row[k] = 1048575u;
    }
    let row_sum = binomial7_sum_u32(row, 0x7fu);
    var row_sums: array<u32, 7>;
    for(var k = 0u; k < 7u; k++) {
        row_sums[k] = row_sum;
    }
    return binomial7_sum_u32(row_sums, 0x7fu);
}

// Every mask from 0 to 127 against a sum of the literal weights of its set
// bits. Returns the number of masks that differ.
@expects(0u)
fn test_binomial7_weight_total_every_mask() -> u32 {
    var weights = array<u32, 7>(1u, 6u, 15u, 20u, 15u, 6u, 1u);
    var failures = 0u;
    for(var valid = 0u; valid < 128u; valid++) {
        var expected = 0u;
        for(var k = 0u; k < 7u; k++) {
            if (valid & (1u << k)) != 0u {
                expected += weights[k];
            }
        }
        if binomial7_weight_total(valid) != expected {
            failures++;
        }
    }
    return failures;
}

// Totals for a full mask, both edges, a hole, alternate taps, a single tap,
// and a full mask with every higher bit set.
@expects(array<u32, 7>(64u, 42u, 42u, 44u, 32u, 20u, 64u))
fn test_binomial7_weight_total() -> array<u32, 7> {
    return array<u32, 7>(
            binomial7_weight_total(0x7fu),
            binomial7_weight_total(0x78u),
            binomial7_weight_total(0x0fu),
            binomial7_weight_total(0x77u),
            binomial7_weight_total(0x55u),
            binomial7_weight_total(0x08u),
            binomial7_weight_total(0xffffffffu),
        );
}

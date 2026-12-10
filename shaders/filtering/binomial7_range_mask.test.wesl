// Generated from src/shaders/filtering/binomial7_range_mask.test.wesl.j2. Do not edit.
import nibe_gpu::filtering::binomial::binomial7_range_mask;

// Centres 0 to 3 in a long row drop 3, 2, 1 and then no taps at the low end.
@expects(array<u32, 4>(0x78u, 0x7cu, 0x7eu, 0x7fu))
fn test_binomial7_range_mask_low_end() -> array<u32, 4> {
    return array<u32, 4>(
            binomial7_range_mask(0u, 100u),
            binomial7_range_mask(1u, 100u),
            binomial7_range_mask(2u, 100u),
            binomial7_range_mask(3u, 100u),
        );
}

// Centres 99 down to 96 in a row of 100 drop 3, 2, 1 and then no taps at the
// high end.
@expects(array<u32, 4>(0x0fu, 0x1fu, 0x3fu, 0x7fu))
fn test_binomial7_range_mask_high_end() -> array<u32, 4> {
    return array<u32, 4>(
            binomial7_range_mask(99u, 100u),
            binomial7_range_mask(98u, 100u),
            binomial7_range_mask(97u, 100u),
            binomial7_range_mask(96u, 100u),
        );
}

// Rows shorter than the filter drop taps at both ends: a row of one keeps
// only the centre, and the middle of a row of three keeps taps 2 to 4.
@expects(array<u32, 4>(0x08u, 0x1cu, 0x38u, 0x0eu))
fn test_binomial7_range_mask_short_rows() -> array<u32, 4> {
    return array<u32, 4>(
            binomial7_range_mask(0u, 1u),
            binomial7_range_mask(1u, 3u),
            binomial7_range_mask(0u, 3u),
            binomial7_range_mask(2u, 3u),
        );
}

// Centres past the end keep the taps that reach back into the row, and
// none once all of them are past it. An empty row keeps none.
@expects(array<u32, 4>(0x07u, 0x01u, 0x00u, 0x00u))
fn test_binomial7_range_mask_outside() -> array<u32, 4> {
    return array<u32, 4>(
            binomial7_range_mask(100u, 100u),
            binomial7_range_mask(102u, 100u),
            binomial7_range_mask(103u, 100u),
            binomial7_range_mask(0u, 0u),
        );
}

// Near the `u32` maximum, the row end and centre must not overflow.
@expects(array<u32, 4>(0x0fu, 0x07u, 0x78u, 0x00u))
fn test_binomial7_range_mask_extremes() -> array<u32, 4> {
    return array<u32, 4>(
            binomial7_range_mask(0xfffffffeu, 0xffffffffu),
            binomial7_range_mask(0xffffffffu, 0xffffffffu),
            binomial7_range_mask(0u, 0xffffffffu),
            binomial7_range_mask(0xffffffffu, 3u),
        );
}

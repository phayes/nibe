// Generated from src/shaders/rand/poisson.test.wesl.j2. Do not edit.
import nibe_gpu::rand::distribution::poisson;

// Builds an `f32` test input from `bits` at runtime. The parameter keeps
// `bitcast` a runtime expression: a constant `bitcast` to NaN or infinity may
// be rejected when the shader is created. WGSL still permits subnormal values
// to become zero and zero to take either sign.
fn f32_from_bits(bits: u32) -> f32 {
    return bitcast<f32>(bits);
}

// For each positive mean, the reference rounds the mean to `f32` and caps
// it at 64. Using `mpmath` at 60 decimal digits, it finds the smallest count
// for which the probability of that many events or fewer reaches
// $`p = (bits + 0.5) / 2^{32}`$.
//
// Each threshold pair checks where the count changes from `k - 1` to `k`.
// Vary the probability of at least `k` events by the target relative error
// in both directions (2^-16 for means up to 1, 2^-13 above 1). Choose the
// closest inputs that stay on opposite sides throughout that range. For
// very rare events these can be consecutive values of `bits`.

// Only the highest 4 inputs give an event at a mean of 1e-9, and the
// highest 4295 at 1e-6. Check the last zero and the first one for each.
@expects(array<u32, 4>(0u, 1u, 0u, 1u))
fn test_poisson_thresholds_tiny_means() -> array<u32, 4> {
    let means = array<f32, 4>(1e-9, 1e-9, 1e-6, 1e-6);
    let bits = array<u32, 4>(0xfffffffbu, 0xfffffffcu, 0xffffef38u, 0xffffef39u);
    var counts: array<u32, 4>;
    for(var i = 0u; i < 4u; i++) {
        counts[i] = poisson(bits[i], means[i]);
    }
    return counts;
}

// At a mean of 0.005, check where the count first reaches 1, 2 and 3.
@expects(array<u32, 6>(0u, 1u, 1u, 2u, 2u, 3u))
fn test_poisson_thresholds_mean_0_005() -> array<u32, 6> {
    let bits = array<u32, 6>(
            0xfeb92202u,
            0xfeb92491u,
            0xffff2efau,
            0xffff2efcu,
            0xffffffa6u,
            0xffffffa7u,
        );
    var counts: array<u32, 6>;
    for(var i = 0u; i < 6u; i++) {
        counts[i] = poisson(bits[i], 0.005);
    }
    return counts;
}

// At a mean of 0.1, check the first three transitions and the rare jump
// from 5 events to 6.
@expects(array<u32, 8>(0u, 1u, 1u, 2u, 2u, 3u, 5u, 6u))
fn test_poisson_thresholds_mean_0_1() -> array<u32, 8> {
    let bits = array<u32, 8>(
            0xe7a3546bu,
            0xe7a38525u,
            0xfecd5ce2u,
            0xfecd5f49u,
            0xfff5dd4fu,
            0xfff5dd64u,
            0xfffffffau,
            0xfffffffbu,
        );
    var counts: array<u32, 8>;
    for(var i = 0u; i < 8u; i++) {
        counts[i] = poisson(bits[i], 0.1);
    }
    return counts;
}

// At a mean of 1, the first event falls in the lower half of the input
// range. Check 2, 3, 4, 8 and 12 events in the upper half too.
@expects(array<u32, 12>(0u, 1u, 1u, 2u, 2u, 3u, 3u, 4u, 7u, 8u, 11u, 12u))
fn test_poisson_thresholds_mean_1() -> array<u32, 12> {
    let bits = array<u32, 12>(
            0x5e2cb705u,
            0x5e2dfaabu,
            0xbc5a6e0bu,
            0xbc5af557u,
            0xeb71498eu,
            0xeb7172acu,
            0xfb2392bau,
            0xfb239c74u,
            0xffff540au,
            0xffff540du,
            0xfffffffbu,
            0xfffffffcu,
        );
    var counts: array<u32, 12>;
    for(var i = 0u; i < 12u; i++) {
        counts[i] = poisson(bits[i], 1.0);
    }
    return counts;
}

// At a mean of 4.5, check 1 and 3 events below the input midpoint and
// 5, 10 and 23 above it.
@expects(array<u32, 10>(0u, 1u, 2u, 3u, 4u, 5u, 9u, 10u, 22u, 23u))
fn test_poisson_thresholds_mean_4_5() -> array<u32, 10> {
    let bits = array<u32, 10>(
            0x02d020c8u,
            0x02dff349u,
            0x2c690046u,
            0x2c76394du,
            0x88343261u,
            0x883baee3u,
            0xfb9fac85u,
            0xfb9ff289u,
            0xfffffffdu,
            0xfffffffeu,
        );
    var counts: array<u32, 10>;
    for(var i = 0u; i < 10u; i++) {
        counts[i] = poisson(bits[i], 4.5);
    }
    return counts;
}

// At a mean of 64, check the transitions to 40, 59, 65, 80, 100 and 119
// events. The lowest and highest inputs should give 20 and 121 events.
@expects(array<u32, 14>(39u, 40u, 58u, 59u, 64u, 65u, 79u, 80u, 99u, 100u, 118u, 119u, 20u, 121u))
fn test_poisson_thresholds_largest_mean() -> array<u32, 14> {
    let bits = array<u32, 14>(
            0x001a958cu,
            0x002a9364u,
            0x3fcf84feu,
            0x3fdb87a7u,
            0x887aada8u,
            0x888225c3u,
            0xf86a6940u,
            0xf86ae296u,
            0xfffec1c4u,
            0xfffec1d9u,
            0xfffffffdu,
            0xfffffffeu,
            0u,
            0xffffffffu,
        );
    var counts: array<u32, 14>;
    for(var i = 0u; i < 14u; i++) {
        counts[i] = poisson(bits[i], 64.0);
    }
    return counts;
}

// Both 65 and 2^60 should give the reference counts for a mean of 64
// at the same three inputs.
@expects(array<u32, 6>(39u, 65u, 121u, 39u, 65u, 121u))
fn test_poisson_caps_mean() -> array<u32, 6> {
    let means = array<f32, 6>(
            65.0,
            65.0,
            65.0,
            1152921504606846976.0,
            1152921504606846976.0,
            1152921504606846976.0,
        );
    let bits = array<u32, 6>(
            0x001a958cu,
            0x888225c3u,
            0xffffffffu,
            0x001a958cu,
            0x888225c3u,
            0xffffffffu,
        );
    var counts: array<u32, 6>;
    for(var i = 0u; i < 6u; i++) {
        counts[i] = poisson(bits[i], means[i]);
    }
    return counts;
}

// Check both ends of the input range for each mean that must give zero
// events here (`+0.0`, `-0.0` and `-3.5`).
@expects(array<u32, 6>(0u, 0u, 0u, 0u, 0u, 0u))
fn test_poisson_no_events_without_a_positive_mean() -> array<u32, 6> {
    let mean_bits = array<u32, 3>(0u, 0x80000000u, 0xc0600000u);
    var counts: array<u32, 6>;
    for(var i = 0u; i < 3u; i++) {
        let mean = f32_from_bits(mean_bits[i]);
        counts[2u * i] = poisson(0u, mean);
        counts[2u * i + 1u] = poisson(0xffffffffu, mean);
    }
    return counts;
}

// At a mean of 2^-32, only `0xffffffff` gives an event. At means of
// $`0.75 \cdot 2^{-33}`$ and 2^-60, even that input gives zero.
@expects(vec4u(1u, 0u, 0u, 0u))
fn test_poisson_smallest_means() -> vec4u {
    let mean_bits = array<u32, 4>(0x2f800000u, 0x2f800000u, 0x2ec00000u, 0x21800000u);
    let bits = array<u32, 4>(0xffffffffu, 0xfffffffeu, 0xffffffffu, 0xffffffffu);
    var counts: vec4u;
    for(var i = 0u; i < 4u; i++) {
        counts[i] = poisson(bits[i], f32_from_bits(mean_bits[i]));
    }
    return counts;
}

// The first mean is exactly 2^-33. The last two are the smallest and
// largest positive subnormal values, both below that cutoff. All three
// give zero events even for the largest value of `bits`.
// The second mean exceeds the cutoff by twice the allowed relative error.
// Even after accounting for that error, the chance of at least one event
// stays above 2^-33 and the chance of two or more stays below it. So the
// largest value of `bits` gives exactly one event.
@expects(vec4u(0u, 1u, 0u, 0u))
fn test_poisson_smallest_mean_cutoff() -> vec4u {
    let mean_bits = array<u32, 4>(0x2f000000u, 0x2f000100u, 0x00000001u, 0x007fffffu);
    var counts: vec4u;
    for(var i = 0u; i < 4u; i++) {
        counts[i] = poisson(0xffffffffu, f32_from_bits(mean_bits[i]));
    }
    return counts;
}

// At this mean, the exact count rises from 0 to 1 just before the midpoint
// of the `bits` range. Even with the largest allowed error, that change
// falls between the first and last inputs, so they must give 0 and 1.
// Both middle inputs are close enough to the change to allow either count.
@expects(vec4<bool>(true))
fn test_poisson_near_midpoint() -> vec4<bool> {
    let mean = f32_from_bits(0x3f31721du);
    let bits = array<u32, 4>(0x7fff7d7bu, 0x7fffffffu, 0x80000000u, 0x80007d7cu);
    let lowest = vec4u(0u, 0u, 0u, 1u);
    let highest = vec4u(0u, 1u, 1u, 1u);
    var counts: vec4u;
    for(var i = 0u; i < 4u; i++) {
        counts[i] = poisson(bits[i], mean);
    }
    return (counts >= lowest) & (counts <= highest);
}

// At these means, the largest count belongs to a single input, whose chance
// is only just high enough to include it. Leaving out even 0.2% of the
// probability of the higher counts would give 11 and 120 instead.
@expects(vec2u(12u, 121u))
fn test_poisson_keeps_rarest_counts() -> vec2u {
    let means = array<f32, 2>(0.8384481072425842, 63.75501251220703);
    var counts: vec2u;
    for(var i = 0u; i < 2u; i++) {
        counts[i] = poisson(0xffffffffu, means[i]);
    }
    return counts;
}

// The next three tests group evenly spaced inputs by their reference
// counts. The last bin includes all higher counts. None of these inputs
// crosses a threshold when the probabilities vary within the error targets.

// At a mean of 0.1, only one of the 4096 inputs gives three events.
@expects(array<u32, 5>(3706u, 371u, 18u, 1u, 0u))
fn test_poisson_shares_mean_0_1() -> array<u32, 5> {
    var shares: array<u32, 5>;
    for(var i = 0u; i < 4096u; i++) {
        shares[min(poisson(i * 0x100000u + 0x80000u, 0.1), 4u)]++;
    }
    return shares;
}

// At a mean of 1, zero and one event are equally likely. Each should
// occur 1507 times among these 4096 inputs.
@expects(array<u32, 8>(1507u, 1507u, 753u, 251u, 63u, 13u, 2u, 0u))
fn test_poisson_shares_mean_1() -> array<u32, 8> {
    var shares: array<u32, 8>;
    for(var i = 0u; i < 4096u; i++) {
        shares[min(poisson(i * 0x100000u + 0x80000u, 1.0), 7u)]++;
    }
    return shares;
}

// At a mean of 3, two and three events are equally likely. On this grid
// of 1024 inputs, three events occur once more than two.
@expects(array<u32, 12>(51u, 153u, 229u, 230u, 172u, 103u, 52u, 22u, 8u, 3u, 1u, 0u))
fn test_poisson_shares_mean_3() -> array<u32, 12> {
    var shares: array<u32, 12>;
    for(var i = 0u; i < 1024u; i++) {
        shares[min(poisson(i * 0x400000u + 0x200000u, 3.0), 11u)]++;
    }
    return shares;
}

// At a mean of 64, the reference gives 65535 events across 1024 inputs.
// Eight inputs are close enough to a threshold for the target error to
// change their count by one, so allow the total to vary by eight.
@expects(true)
fn test_poisson_total_largest_mean() -> bool {
    var total = 0u;
    for(var i = 0u; i < 1024u; i++) {
        total += poisson(i * 0x400000u + 0x200000u, 64.0);
    }
    return total >= 65527u && total <= 65543u;
}

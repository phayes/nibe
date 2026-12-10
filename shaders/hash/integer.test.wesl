// Generated from src/shaders/hash/integer.test.wesl.j2. Do not edit.
// Expected values come from host C reference implementations:
// - `pcg`: the `pcg` listing in the supplement to Jarzynski and Olano, "Hash
//   Functions for GPU Rendering", JCGT 9(3), 2020, cross-checked against a
//   transcription of pcg-cpp's generic `rxs_m_xs_mixin::output` for `uint32_t`
//   (the two agreed on every 65521st `u32`).
// - `lowbias32` and its inverse: copied verbatim from the skeeto/hash-prospector
//   README.
// - `hash_combine`: `pcg(seed + pcg(value))` composed on the host from that `pcg`.
// Built with `cc -O2` on macOS (Apple clang, arm64).

import nibe_gpu::hash::integer::{
    counter_stream_u32,
    hash_combine_u32,
    hash_combine_xor_u32,
    jump_slot_u32,
    lowbias32_u32,
    pcg3d_vec3u,
    pcg4d_vec4u,
    pcg_u32,
    rendezvous_score_u32,
    rendezvous_slot_u32,
    weighted_rendezvous_score_f32
};
import nibe_gpu::math::float::comparison::approx_eq_abs_f32;

@expects(129708002u)
fn test_pcg_zero() -> u32 {
    return pcg_u32(0u);
}

@expects(2831084092u)
fn test_pcg_one() -> u32 {
    return pcg_u32(1u);
}

@expects(3861530882u)
fn test_pcg_max() -> u32 {
    return pcg_u32(4294967295u);
}

@expects(vec4u(2055130248u, 566699590u, 4099845390u, 1730779506u))
fn test_pcg_arbitrary() -> vec4u {
    return vec4u(pcg_u32(2u), pcg_u32(2147483648u), pcg_u32(12345u), pcg_u32(3735928559u));
}

@expects(0u)
fn test_lowbias32_zero() -> u32 {
    return lowbias32_u32(0u);
}

@expects(1753845952u)
fn test_lowbias32_one() -> u32 {
    return lowbias32_u32(1u);
}

@expects(1734902346u)
fn test_lowbias32_max() -> u32 {
    return lowbias32_u32(4294967295u);
}

@expects(vec4u(3507691905u, 3427483940u, 2435775735u, 3861431939u))
fn test_lowbias32_arbitrary() -> vec4u {
    return vec4u(
            lowbias32_u32(2u),
            lowbias32_u32(2147483648u),
            lowbias32_u32(12345u),
            lowbias32_u32(3735928559u),
        );
}

@expects(817759070u)
fn test_hash_combine_zero() -> u32 {
    return hash_combine_u32(0u, 0u);
}

@expects(84801872u)
fn test_hash_combine_max() -> u32 {
    return hash_combine_u32(4294967295u, 4294967295u);
}

@expects(3514274634u)
fn test_hash_combine_arbitrary() -> u32 {
    return hash_combine_u32(12345u, 3735928559u);
}

// Swapping `seed` and `value` gives a different hash.
@expects(vec2u(2112726488u, 3752912895u))
fn test_hash_combine_order_matters() -> vec2u {
    return vec2u(hash_combine_u32(1u, 2u), hash_combine_u32(2u, 1u));
}

@expects(4022962128u)
fn test_hash_combine_fold_three_words() -> u32 {
    return hash_combine_u32(hash_combine_u32(hash_combine_u32(0u, 1u), 2u), 3u);
}

// Inverse of `lowbias32`, copied from the hash-prospector README (`lowbias32_r`).
fn lowbias32_inverse(value: u32) -> u32 {
    var x = value;
    x ^= x >> 16u;
    x *= 0x43021123u;
    x ^= (x >> 15u) ^ (x >> 30u);
    x *= 0x1d69e2a5u;
    x ^= x >> 16u;
    return x;
}

// Pattern for generating many varied inputs per lane without an input buffer:
// `hash_combine(lane, i)` gives each lane its own stream of well-mixed words.
// Here each input feeds a property that fails if `lowbias32` is wrong: the
// upstream inverse must recover it.
@expects(true)
fn test_lowbias32_inverse_round_trip_hashed_inputs(lane: u32) -> bool {
    var ok = true;
    for(var i = 0u; i < 64u; i++) {
        let input = hash_combine_u32(lane, i);
        ok &= lowbias32_inverse(lowbias32_u32(input)) == input;
    }
    return ok;
}

// `pcg3d` and `pcg4d` expected values come from a host C transcription of the
// listings in section 6.1 of Jarzynski and Olano, "Hash Functions for GPU
// Rendering", JCGT 9(3), 2020, built with `cc -O2` on macOS (Apple clang,
// arm64). Inputs have distinct components, and reversed inputs are checked
// too, so swapping lanes changes the result.

@expects(vec3u(2611992518u, 2833812075u, 1058359340u))
fn test_pcg3d_zero() -> vec3u {
    return pcg3d_vec3u(vec3u(0u));
}

@expects(vec3u(2784268096u, 2756918915u, 1364953698u))
fn test_pcg3d_max() -> vec3u {
    return pcg3d_vec3u(vec3u(4294967295u));
}

@expects(vec3u(4204755366u, 1223881804u, 1500469937u))
fn test_pcg3d_ascending() -> vec3u {
    return pcg3d_vec3u(vec3u(1u, 2u, 3u));
}

@expects(vec3u(365294266u, 1452460549u, 268391226u))
fn test_pcg3d_descending() -> vec3u {
    return pcg3d_vec3u(vec3u(3u, 2u, 1u));
}

@expects(vec3u(3692581436u, 2794899948u, 2382431686u))
fn test_pcg3d_arbitrary() -> vec3u {
    return pcg3d_vec3u(vec3u(12345u, 3735928559u, 7u));
}

@expects(vec4u(251852841u, 760645481u, 850445371u, 3542436074u))
fn test_pcg4d_zero() -> vec4u {
    return pcg4d_vec4u(vec4u(0u));
}

@expects(vec4u(2538526866u, 3222658151u, 2677364576u, 2713428488u))
fn test_pcg4d_max() -> vec4u {
    return pcg4d_vec4u(vec4u(4294967295u));
}

@expects(vec4u(908250390u, 4044648920u, 3775961919u, 45698095u))
fn test_pcg4d_ascending() -> vec4u {
    return pcg4d_vec4u(vec4u(1u, 2u, 3u, 4u));
}

@expects(vec4u(406666136u, 857181002u, 4106825518u, 1604313484u))
fn test_pcg4d_descending() -> vec4u {
    return pcg4d_vec4u(vec4u(4u, 3u, 2u, 1u));
}

@expects(vec4u(1586071831u, 1688341944u, 3186591678u, 2762310472u))
fn test_pcg4d_arbitrary() -> vec4u {
    return pcg4d_vec4u(vec4u(12345u, 3735928559u, 7u, 2147483648u));
}

// The fixed expected values below come from Python implementations of `pcg`
// and `pcg3d`, checked against the reference values above. For seed `7` and
// stream `0x5eed`, the first values also agree with procgena's CPU
// `Rng::next_u32`. The expected result of `hash_combine_xor(1, 2)` agrees
// with procgena's reference value for `pcg2(1, 2)`.

// These inputs distinguish XOR from addition, including when several values
// are combined in turn.
@expects(vec3u(3404785793u, 3094549908u, 1266232571u))
fn test_hash_combine_xor_arbitrary() -> vec3u {
    return vec3u(
            hash_combine_xor_u32(12345u, 3735928559u),
            hash_combine_xor_u32(4294967295u, 4294967295u),
            hash_combine_xor_u32(hash_combine_xor_u32(hash_combine_xor_u32(0u, 1u), 2u), 3u),
        );
}

// Here `seed` and `pcg(value)` have no bit positions where both are `1`, so
// XOR and addition give the same result. These reference values check the
// argument order and agreement with procgena's `pcg2`.
@expects(vec3u(817759070u, 2112726488u, 3752912895u))
fn test_hash_combine_xor_no_shared_bits() -> vec3u {
    return vec3u(
            hash_combine_xor_u32(0u, 0u),
            hash_combine_xor_u32(1u, 2u),
            hash_combine_xor_u32(2u, 1u),
        );
}

@expects(vec4u(3148222404u, 2733663051u, 2288609043u, 4094185524u))
fn test_counter_stream_first_values() -> vec4u {
    return vec4u(
            counter_stream_u32(0u, 7u, 0x5eedu),
            counter_stream_u32(1u, 7u, 0x5eedu),
            counter_stream_u32(2u, 7u, 0x5eedu),
            counter_stream_u32(3u, 7u, 0x5eedu),
        );
}

@expects(vec2u(2611992518u, 2784268096u))
fn test_counter_stream_extremes() -> vec2u {
    return vec2u(
            counter_stream_u32(0u, 0u, 0u),
            counter_stream_u32(4294967295u, 4294967295u, 4294967295u),
        );
}

// Starting from `(5, 7, 1)`, change the counter, seed, and stream separately.
// Each of these inputs has a different expected result.
@expects(vec4u(669494154u, 1845456764u, 2214895931u, 506545701u))
fn test_counter_stream_each_argument() -> vec4u {
    return vec4u(
            counter_stream_u32(5u, 7u, 1u),
            counter_stream_u32(6u, 7u, 1u),
            counter_stream_u32(5u, 8u, 1u),
            counter_stream_u32(5u, 7u, 2u),
        );
}

@expects(vec3u(0u))
fn test_rendezvous_slot_zero_and_one_slot() -> vec3u {
    return vec3u(
            rendezvous_slot_u32(0u, 0u),
            rendezvous_slot_u32(77u, 0u),
            rendezvous_slot_u32(77u, 1u),
        );
}

// Incorrectly using addition in the score would select slots `5`, `0`,
// `2`, and `87` here, and slot `3` in the maximum-key test below.
@expects(vec4u(1u, 1u, 11u, 3u))
fn test_rendezvous_slot_small_counts() -> vec4u {
    return vec4u(
            rendezvous_slot_u32(1234u, 6u),
            rendezvous_slot_u32(1234u, 4u),
            rendezvous_slot_u32(12345u, 16u),
            rendezvous_slot_u32(3735928559u, 100u),
        );
}

@expects(1u)
fn test_rendezvous_slot_max_key() -> u32 {
    return rendezvous_slot_u32(4294967295u, 8u);
}

// All slots must be considered, even above `256`. Key `42` selects slot
// `312` from `1000` slots, but slot `199` from only the first `256` slots.
@expects(vec3u(312u, 199u, 146u))
fn test_rendezvous_slot_large_counts() -> vec3u {
    return vec3u(
            rendezvous_slot_u32(42u, 1000u),
            rendezvous_slot_u32(42u, 256u),
            rendezvous_slot_u32(7u, 300u),
        );
}

// Each shader invocation checks `64` keys. Every assignment must be in range
// and stay unchanged when slots after the assigned slot are removed.
@expects(true)
fn test_rendezvous_slot_shrinking_keeps_remaining_slots(lane: u32) -> bool {
    var ok = true;
    for(var i = 0u; i < 64u; i++) {
        let key = hash_combine_u32(lane, i);
        let wide = rendezvous_slot_u32(key, 12u);
        ok &= wide < 12u;
        for(var count = wide + 1u; count < 12u; count++) {
            ok &= rendezvous_slot_u32(key, count) == wide;
        }
    }
    return ok;
}

// Check that adding a slot preserves each key's assignment unless it moves
// to the new slot. Each lane checks `64` keys as the count grows from `1` to `12`.
@expects(true)
fn test_rendezvous_slot_growing_moves_only_to_new_slot(lane: u32) -> bool {
    var ok = true;
    for(var i = 0u; i < 64u; i++) {
        let key = hash_combine_u32(lane, i);
        var previous = rendezvous_slot_u32(key, 1u);
        for(var count = 2u; count <= 12u; count++) {
            let current = rendezvous_slot_u32(key, count);
            ok &= current == previous || current == count - 1u;
            previous = current;
        }
    }
    return ok;
}

// Check that a new slot receives its fair share: growing from `n` to `n + 1`
// slots should move about `1 / (n + 1)` of the keys. With `4000` consecutive
// keys, `moved * (n + 1)` should be near `4000`. Accept `3000` to `5000` to
// catch large imbalances while allowing normal variation; these bounds are
// at least five standard deviations from the expected value for each `n`.
@expects(vec4<bool>(true))
fn test_rendezvous_slot_growing_moves_fair_share() -> vec4<bool> {
    var ok = vec4<bool>(true);
    for(var n = 1u; n <= 8u; n++) {
        var moved = 0u;
        for(var key = 0u; key < 4000u; key++) {
            if rendezvous_slot_u32(key, n) != rendezvous_slot_u32(key, n + 1u) {
                moved++;
            }
        }
        let scaled = moved * (n + 1u);
        ok[(n - 1u) % 4u] &= scaled >= 3000u && scaled <= 5000u;
    }
    return ok;
}

// Checks that every slot receives between `800` and `1200` keys when assigning
// `slot_count * 1000` consecutive keys. `slot_count` must be at most `64`.
fn spreads_evenly(slot_count: u32) -> bool {
    var counts: array<u32, 64>;
    for(var key = 0u; key < slot_count * 1000u; key++) {
        counts[rendezvous_slot_u32(key, slot_count)] += 1u;
    }
    var ok = true;
    for(var i = 0u; i < slot_count; i++) {
        ok &= counts[i] >= 800u && counts[i] <= 1200u;
    }
    return ok;
}

// Check for a roughly even split, expecting about `1000` keys per slot.
// Accept `800` to `1200` to allow normal variation while catching large
// imbalances. These bounds are about six standard deviations from the mean.
@expects(vec4<bool>(true))
fn test_rendezvous_slot_spreads_evenly() -> vec4<bool> {
    return vec4(spreads_evenly(2u), spreads_evenly(3u), spreads_evenly(7u), spreads_evenly(64u));
}

// Check exact scores against the Python reference values described above.
@expects(vec4u(817759070u, 4006823024u, 2599942074u, 4284166787u))
fn test_rendezvous_score_values() -> vec4u {
    return vec4u(
            rendezvous_score_u32(0u, 0u),
            rendezvous_score_u32(1234u, 1u),
            rendezvous_score_u32(1234u, 5u),
            rendezvous_score_u32(42u, 312u),
        );
}

// Chooses the highest-scoring slot for `key`. `backwards` reverses the order
// in which the slots are checked, so tests can verify that order has no effect.
fn choose_from_six(key: u32, slots: array<u32, 6>, backwards: bool) -> u32 {
    var best_slot = 0u;
    var best_score = 0u;
    for(var i = 0u; i < 6u; i++) {
        var slot = slots[i];
        if backwards {
            slot = slots[5u - i];
        }
        let score = rendezvous_score_u32(key, slot);
        if i == 0u || score > best_score {
            best_slot = slot;
            best_score = score;
        }
    }
    return best_slot;
}

// Check choices from a set with gaps: in `{3, 9, 17, 40, 250, 1000}`, keys
// `1234` and `42` choose `40` and `9`, respectively, in either visiting order.
// Their choices from all slots `0` to `1000` would be `310` and `312`.
@expects(vec4u(40u, 40u, 9u, 9u))
fn test_rendezvous_score_subset_choice() -> vec4u {
    let subset = array<u32, 6>(3u, 9u, 17u, 40u, 250u, 1000u);
    return vec4u(
            choose_from_six(1234u, subset, false),
            choose_from_six(1234u, subset, true),
            choose_from_six(42u, subset, false),
            choose_from_six(42u, subset, true),
        );
}

// Check that narrowing the available slots preserves a choice that is still
// available. Key `42` chooses `312` from slots `0` to `1000`, and must still
// choose `312` from a subset containing that slot, in either visiting order.
@expects(vec3u(312u, 312u, 312u))
fn test_rendezvous_score_subsets_nest() -> vec3u {
    let subset = array<u32, 6>(5u, 312u, 700u, 1000u, 0u, 999u);
    return vec3u(
            rendezvous_slot_u32(42u, 1001u),
            choose_from_six(42u, subset, false),
            choose_from_six(42u, subset, true),
        );
}

// The weighted score and jump hash expected values below come from Python
// references built from the `pcg` described above. The score reference uses
// double-precision `math.log` on the exact hash bits. The jump reference is a
// separate Python transcription of Algorithm 5 in Ertl's JumpBackHash paper,
// using `bit_length` for the binary logarithm and string counting for the
// parity of set bits.

// Checks `actual` against `expected` within `1e-5` of `expected`, about 80
// units in the last place. A correct score is within a few units; computing it
// as `-log(u)` near `u = 1` would be wrong by orders of magnitude or infinite.
// The tolerance comes from the expected value alone, so an infinite `actual`
// fails.
fn score_close(actual: f32, expected: f32) -> bool {
    return approx_eq_abs_f32(actual, expected, expected * 1e-5);
}

// Ordinary scores, plus scores whose hash bits sit at the extremes and on
// each side of one half, where the computation changes method. Keys were
// searched for slot `3`: `1207467` and `2502821` give bits `167` and `59`;
// `25389519` and `26887824` give `4294967266` and `4294967145`; `39555728`
// and `106092132` give `2147483612` and `2147483675`.
@expects(array<bool, 9>(true, true, true, true, true, true, true, true, true))
fn test_weighted_rendezvous_score_values() -> array<bool, 9> {
    return array<bool, 9>(
            score_close(weighted_rendezvous_score_f32(0u, 0u, 1.0), 0.6029066873298621),
            score_close(weighted_rendezvous_score_f32(1234u, 1u, 0.25), 3.5999568472300565),
            score_close(weighted_rendezvous_score_f32(42u, 312u, 1000.0), 397163.22389568103),
            score_close(weighted_rendezvous_score_f32(1207467u, 3u, 3.5), 0.20516155490816093),
            score_close(weighted_rendezvous_score_f32(2502821u, 3u, 1.0), 0.05526469908573126),
            score_close(weighted_rendezvous_score_f32(25389519u, 3u, 1.0), 145592111.22881356),
            score_close(weighted_rendezvous_score_f32(26887824u, 3u, 3.5), 99882958.62209302),
            score_close(weighted_rendezvous_score_f32(39555728u, 3u, 3.5), 5.049432522686664),
            score_close(weighted_rendezvous_score_f32(106092132u, 3u, 1.0), 1.44269506754232),
        );
}

// A weight of `0` scores exactly `0`, below any positive weight's score.
@expects(vec3f(0.0))
fn test_weighted_rendezvous_score_zero_weight() -> vec3f {
    return vec3f(
            weighted_rendezvous_score_f32(0u, 0u, 0.0),
            weighted_rendezvous_score_f32(25389519u, 3u, 0.0),
            weighted_rendezvous_score_f32(4294967295u, 4294967295u, 0.0),
        );
}

// Returns the slot from `0` to `count - 1` with the highest weighted score for
// `key`, breaking ties by the higher unweighted score as the contract
// recommends. `count` must be at most `8`.
fn choose_weighted(key: u32, weights: array<f32, 8>, count: u32) -> u32 {
    var best_slot = 0u;
    var best_score = weighted_rendezvous_score_f32(key, 0u, weights[0]);
    for(var slot = 1u; slot < count; slot++) {
        let score = weighted_rendezvous_score_f32(key, slot, weights[slot]);
        let tie_wins = score == best_score
            && rendezvous_score_u32(key, slot) > rendezvous_score_u32(key, best_slot);
        if score > best_score || tie_wins {
            best_slot = slot;
            best_score = score;
        }
    }
    return best_slot;
}

// Weights `1`, `2`, `3` and `4` over `10000` consecutive keys should give
// about `1000`, `2000`, `3000` and `4000` keys. Each range is six standard
// deviations of a binomial count either side; the Python reference gives
// `982`, `2045`, `2998` and `3975`. Equal shares would fail every range.
@expects(vec4<bool>(true))
fn test_weighted_rendezvous_score_shares_follow_weights() -> vec4<bool> {
    let weights = array<f32, 8>(1.0, 2.0, 3.0, 4.0, 0.0, 0.0, 0.0, 0.0);
    var counts = vec4u(0u);
    for(var key = 0u; key < 10000u; key++) {
        counts[choose_weighted(key, weights, 4u)] += 1u;
    }
    return vec4(
            counts.x >= 820u && counts.x <= 1180u,
            counts.y >= 1760u && counts.y <= 2240u,
            counts.z >= 2725u && counts.z <= 3275u,
            counts.w >= 3706u && counts.w <= 4294u,
        );
}

// Each lane checks `64` keys over slots with weights `0.5` to `8`. Raising
// slot `2`'s weight from `1` to `6` may move keys only to slot `2`, and
// lowering it to `0.125` may move keys only away from slot `2`. A slot of
// weight `0` is never chosen.
@expects(vec3<bool>(true))
fn test_weighted_rendezvous_score_weight_changes(lane: u32) -> vec3<bool> {
    let base = array<f32, 8>(0.5, 2.0, 1.0, 8.0, 3.0, 1.5, 4.0, 0.0);
    var raised = base;
    raised[2] = 6.0;
    var lowered = base;
    lowered[2] = 0.125;
    var ok = vec3<bool>(true);
    for(var i = 0u; i < 64u; i++) {
        let key = hash_combine_u32(lane, i);
        let before = choose_weighted(key, base, 8u);
        let after_raise = choose_weighted(key, raised, 8u);
        let after_lower = choose_weighted(key, lowered, 8u);
        ok.x &= after_raise == before || after_raise == 2u;
        ok.y &= after_lower == before || before == 2u;
        ok.z &= before != 7u && after_raise != 7u && after_lower != 7u;
    }
    return ok;
}

@expects(vec4u(0u))
fn test_jump_slot_zero_and_one_slot() -> vec4u {
    return vec4u(
            jump_slot_u32(0u, 0u),
            jump_slot_u32(77u, 0u),
            jump_slot_u32(77u, 1u),
            jump_slot_u32(4294967295u, 1u),
        );
}

@expects(array<u32, 10>(0u, 0u, 1u, 5u, 581u, 94u, 256u, 65248u, 18345u, 20874u))
fn test_jump_slot_values() -> array<u32, 10> {
    return array<u32, 10>(
            jump_slot_u32(0u, 2u),
            jump_slot_u32(3u, 2u),
            jump_slot_u32(2u, 2u),
            jump_slot_u32(1234u, 6u),
            jump_slot_u32(1234u, 1000u),
            jump_slot_u32(3735928559u, 100u),
            jump_slot_u32(7u, 300u),
            jump_slot_u32(12345u, 65535u),
            jump_slot_u32(42u, 65536u),
            jump_slot_u32(0u, 65536u),
        );
}

// Each branch, with `1025` slots, where the top range `[512, 1024)` is
// only partly below the count. Key `9958` marks no range and returns `0`.
// Key `1` leaves the top range after two draws and returns `432` from the
// next range. Keys `54` and `69` take four and seven draws, returning `15`
// and `114`.
@expects(vec4u(0u, 432u, 15u, 114u))
fn test_jump_slot_branches() -> vec4u {
    return vec4u(
            jump_slot_u32(9958u, 1025u),
            jump_slot_u32(1u, 1025u),
            jump_slot_u32(54u, 1025u),
            jump_slot_u32(69u, 1025u),
        );
}

// Counts above `2^31`, where the top range `[2^31, 2^32)` needs a mask of all
// 32 bits. With `2^31 + 1` slots, key `2` draws twice in the top range and
// returns `2071477188` from the next one; with `3 * 2^30` slots it returns
// `3056950591` from inside the top range after one draw.
@expects(
    array<u32, 8>(
        2197766737u,
        4188932009u,
        1891500894u,
        46316769u,
        6281999u,
        2572508692u,
        2071477188u,
        3056950591u,
    ),
)
fn test_jump_slot_large_counts() -> array<u32, 8> {
    return array<u32, 8>(
            jump_slot_u32(4294967295u, 4294967295u),
            jump_slot_u32(42u, 4294967295u),
            jump_slot_u32(0u, 2147483648u),
            jump_slot_u32(7u, 2147483649u),
            jump_slot_u32(12345u, 3221225472u),
            jump_slot_u32(99u, 4294967294u),
            jump_slot_u32(2u, 2147483649u),
            jump_slot_u32(2u, 3221225472u),
        );
}

// Adding a slot may move each key only to the new slot. Each lane checks `64`
// keys as the count grows from `1` to `12`, from `2^31 - 3` to `2^31 + 3`,
// and from `2^32 - 7` to the largest count, `2^32 - 1`.
@expects(vec3<bool>(true))
fn test_jump_slot_growing_moves_only_to_new_slot(lane: u32) -> vec3<bool> {
    var ok = vec3<bool>(true);
    let starts = vec3u(1u, 2147483645u, 4294967288u);
    let ends = vec3u(12u, 2147483651u, 4294967295u);
    for(var i = 0u; i < 64u; i++) {
        let key = hash_combine_u32(lane, i);
        for(var part = 0u; part < 3u; part++) {
            var previous = jump_slot_u32(key, starts[part]);
            ok[part] &= previous < starts[part];
            for(var added = 1u; added <= ends[part] - starts[part]; added++) {
                let count = starts[part] + added;
                let current = jump_slot_u32(key, count);
                ok[part] &= current == previous || current == count - 1u;
                previous = current;
            }
        }
    }
    return ok;
}

// Growing from `n` to `n + 1` slots should move about `1 / (n + 1)` of the
// keys, so with `4000` consecutive keys, `moved * (n + 1)` should be near
// `4000`. The range `3000` to `5000` is at least five standard deviations
// from the expected value for each `n`; the Python reference gives `3609` to
// `4170`.
@expects(vec4<bool>(true))
fn test_jump_slot_growing_moves_fair_share() -> vec4<bool> {
    var ok = vec4<bool>(true);
    for(var n = 1u; n <= 8u; n++) {
        var moved = 0u;
        for(var key = 0u; key < 4000u; key++) {
            if jump_slot_u32(key, n) != jump_slot_u32(key, n + 1u) {
                moved++;
            }
        }
        let scaled = moved * (n + 1u);
        ok[(n - 1u) % 4u] &= scaled >= 3000u && scaled <= 5000u;
    }
    return ok;
}

// Checks that every slot receives between `800` and `1200` keys when assigning
// `slot_count * 1000` consecutive keys, about six standard deviations either
// side of `1000`. `slot_count` must be at most `64`.
fn jump_spreads_evenly(slot_count: u32) -> bool {
    var counts: array<u32, 64>;
    for(var key = 0u; key < slot_count * 1000u; key++) {
        counts[jump_slot_u32(key, slot_count)] += 1u;
    }
    var ok = true;
    for(var i = 0u; i < slot_count; i++) {
        ok &= counts[i] >= 800u && counts[i] <= 1200u;
    }
    return ok;
}

@expects(vec4<bool>(true))
fn test_jump_slot_spreads_evenly() -> vec4<bool> {
    return vec4(
            jump_spreads_evenly(2u),
            jump_spreads_evenly(3u),
            jump_spreads_evenly(7u),
            jump_spreads_evenly(64u),
        );
}

// With `2^32 - 1` slots, `40000` consecutive keys should put about `10000` in
// each quarter of the slots. The range is six standard deviations either side;
// the Python reference gives `9955` to `10082`.
@expects(vec4<bool>(true))
fn test_jump_slot_largest_count_spreads_evenly() -> vec4<bool> {
    var counts = vec4u(0u);
    for(var key = 0u; key < 40000u; key++) {
        counts[jump_slot_u32(key, 4294967295u) / 1073741824u] += 1u;
    }
    return (counts >= vec4u(9480u)) & (counts <= vec4u(10520u));
}

// Counts, for `key_count` consecutive keys, the keys that move from each old
// slot when the count grows from `n` to `n + 1`. `n` must be at most `8`.
fn jump_moved_from(n: u32, key_count: u32) -> array<u32, 8> {
    var counts: array<u32, 8>;
    for(var key = 0u; key < key_count; key++) {
        let before = jump_slot_u32(key, n);
        if jump_slot_u32(key, n + 1u) != before {
            counts[before] += 1u;
        }
    }
    return counts;
}

// A slot added at the end should take an equal share from every old slot:
// `key_count / (n * (n + 1))` keys from each. Growing from `4` slots with
// `40000` keys expects `2000` from each, and growing from `8` slots, which
// crosses a power of two, with `72000` keys expects `1000`. Each range is six
// standard deviations either side; the Python reference gives `1958` to
// `2022` and `952` to `1022`. A method that moved keys mostly from one slot
// would fail even with the right total.
@expects(array<bool, 12>(true, true, true, true, true, true, true, true, true, true, true, true))
fn test_jump_slot_new_slot_takes_evenly_from_each() -> array<bool, 12> {
    let from_four = jump_moved_from(4u, 40000u);
    let from_eight = jump_moved_from(8u, 72000u);
    var ok: array<bool, 12>;
    for(var i = 0u; i < 4u; i++) {
        ok[i] = from_four[i] >= 1738u && from_four[i] <= 2262u;
    }
    for(var i = 0u; i < 8u; i++) {
        ok[4u + i] = from_eight[i] >= 811u && from_eight[i] <= 1189u;
    }
    return ok;
}

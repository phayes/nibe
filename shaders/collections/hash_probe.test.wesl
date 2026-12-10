// Generated from src/shaders/collections/hash_probe.test.wesl.j2. Do not edit.
import nibe_gpu::collections::hash_probe::{
    probe_empty_key,
    probe_entry_offset,
    probe_first,
    probe_next,
    probe_next_stride,
    probe_stride
};

// Literals from an independent CPU evaluation of lowbias32(key ^ 0x27d4eb2f) | 1.
@expects(vec4u(0xc7922d59u, 0x31382be5u, 0x18ce168bu, 0x453edc45u))
fn test_probe_stride_hashes_the_seeded_key_and_is_odd() -> vec4u {
    return vec4u(probe_stride(0u), probe_stride(7u), probe_stride(13u), probe_stride(0xfffffffdu));
}

@expects(vec4u(5u, 3u, 0u, 2147483646u))
fn test_probe_next_stride_wraps_round_the_table_and_u32() -> vec4u {
    return vec4u(
            probe_next_stride(6u, 7u, 8u),
            // 0xffffffff + 4 wraps round u32 to 3, still 3 mod 8.
            probe_next_stride(0xffffffffu, 4u, 8u),
            probe_next_stride(5u, 0xc7922d59u, 1u),
            probe_next_stride(2147483647u, 0xffffffffu, 2147483648u),
        );
}

// Stepping by an odd stride from entry 3 of a 16-entry table visits every entry once.
@expects(0xffffu)
fn test_probe_next_stride_odd_stride_covers_the_table() -> u32 {
    var seen = 0u;
    var slot = 3u;
    for(var i = 0u; i < 16u; i++) {
        seen |= 1u << slot;
        slot = probe_next_stride(slot, 0x18ce168bu, 16u);
    }
    return seen;
}

@expects(vec4u(8u, 0u, 0x7fffffffu, 5u))
fn test_probe_first_keeps_low_bits() -> vec4u {
    return vec4u(
            probe_first(0x12345678u, 16u),
            probe_first(0xffffffffu, 1u),
            probe_first(0xffffffffu, 2147483648u),
            probe_first(5u, 8u),
        );
}

@expects(vec4u(7u, 0u, 0u, 0u))
fn test_probe_next_wraps_after_last_entry() -> vec4u {
    return vec4u(
            probe_next(6u, 8u),
            probe_next(7u, 8u),
            probe_next(0u, 1u),
            probe_next(2147483647u, 2147483648u),
        );
}

@expects(vec4u(6u, 100u, 121u, 76u))
fn test_probe_entry_offset() -> vec4u {
    return vec4u(
            probe_entry_offset(0u, 3u, 2u),
            probe_entry_offset(100u, 0u, 3u),
            probe_entry_offset(100u, 7u, 3u),
            probe_entry_offset(16u, 15u, 4u),
        );
}

// A table of 4 two-word entries (key, value) starting at index 2 of a local
// array. The test uses each key as its own hash, so keys 3, 7 and 11 all start
// at entry 3 and must wrap around to entries 0 and 1.
const table_offset = 2u;
const capacity = 4u;

fn insert(table: ptr<function, array<u32, 12>>, key: u32, value: u32) -> bool {
    var slot = probe_first(key, capacity);
    for(var probes = 0u; probes < capacity; probes++) {
        let at = probe_entry_offset(table_offset, slot, 2u);
        if (*table)[at] == probe_empty_key {
            (*table)[at] = key;
            (*table)[at + 1u] = value;
            return true;
        }
        slot = probe_next(slot, capacity);
    }
    return false;
}

fn find(table: ptr<function, array<u32, 12>>, key: u32) -> u32 {
    var slot = probe_first(key, capacity);
    for(var probes = 0u; probes < capacity; probes++) {
        let at = probe_entry_offset(table_offset, slot, 2u);
        let stored = (*table)[at];
        if stored == key {
            return (*table)[at + 1u];
        }
        if stored == probe_empty_key {
            break;
        }
        slot = probe_next(slot, capacity);
    }
    return 0u;
}

// Key words of entries 0, 1 and 3, then the value found for key 11.
@expects(vec4u(7u, 11u, 3u, 1100u))
fn test_probe_sequence_wraps_in_local_table() -> vec4u {
    var table: array<u32, 12>;
    for(var i = 0u; i < 12u; i++) {
        table[i] = probe_empty_key;
    }
    insert(&table, 3u, 300u);
    insert(&table, 7u, 700u);
    insert(&table, 11u, 1100u);
    return vec4u(table[2u], table[4u], table[8u], find(&table, 11u));
}

// After the table fills, an insert fails and a missing key is not found.
@expects(vec2<bool>(false, true))
fn test_probe_sequence_full_table() -> vec2<bool> {
    var table: array<u32, 12>;
    for(var i = 0u; i < 12u; i++) {
        table[i] = probe_empty_key;
    }
    for(var key = 1u; key <= capacity; key++) {
        insert(&table, key, key * 10u);
    }
    return vec2(insert(&table, 9u, 90u), find(&table, 9u) == 0u);
}

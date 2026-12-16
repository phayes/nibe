// Generated from src/shaders/collections/device/sparse_array.test.wesl.j2. Do not edit.
import nibe_gpu::collections::device::sparse_array::{
    SparseArray,
    sparse_entry,
    sparse_entry_read_only,
    sparse_get,
    sparse_get_read_only,
    sparse_set
};

@group(1) @binding(0)
var<storage, read_write> pairs: array<vec2u>;
@group(1) @binding(1)
var<storage, read> source: array<vec2u>;

@buffer(source, array(1u, 91u, 2u, 0u, 17u, 32u, 999999u, 11u, 1000000u, 88u))
@expects(true)
fn test_read_only_slice() -> bool {
    let a = SparseArray(1u, 4u, 3u, 1000000u, 7u);
    return sparse_get_read_only(&source, a, 1u) == 7u && sparse_get_read_only(&source, a, 2u) == 0u
        && sparse_get_read_only(&source, a, 17u) == 32u
        && sparse_get_read_only(&source, a, 18u) == 7u
        && sparse_get_read_only(&source, a, 999999u) == 11u
        && sparse_get_read_only(&source, a, 1000000u) == 7u
        && all(sparse_entry_read_only(&source, a, 0u) == vec2u(2u, 0u))
        && all(sparse_entry_read_only(&source, a, 2u) == vec2u(999999u, 11u))
        && all(sparse_entry_read_only(&source, a, 3u) == vec2u(1000000u, 7u));
}

@buffer(pairs, 10u, 123u)
@expects(true)
fn test_insert_overwrite_and_full() -> bool {
    var a = SparseArray(1u, 3u, 0u, 0xffffffffu, 9u);
    if !sparse_set(&pairs, &a, 0xfffffffeu, 0u) || !sparse_set(&pairs, &a, 0u, 5u)
        || !sparse_set(&pairs, &a, 31u, 8u) {
        return false;
    }
    if sparse_set(&pairs, &a, 30u, 77u) || a.count != 3u || any(pairs[0] != vec2u(123u))
        || any(pairs[4] != vec2u(123u)) || any(pairs[1] != vec2u(0u, 5u))
        || any(pairs[2] != vec2u(31u, 8u)) || any(pairs[3] != vec2u(0xfffffffeu, 0u)) {
        return false;
    }
    if !sparse_set(&pairs, &a, 30u, 9u) || !sparse_set(&pairs, &a, 31u, 0xffffffffu) {
        return false;
    }
    return a.count == 3u && all(pairs[0] == vec2u(123u)) && all(pairs[4] == vec2u(123u))
        && all(sparse_entry(&pairs, a, 0u) == vec2u(0u, 5u))
        && all(sparse_entry(&pairs, a, 1u) == vec2u(31u, 0xffffffffu))
        && all(sparse_entry(&pairs, a, 2u) == vec2u(0xfffffffeu, 0u))
        && all(sparse_entry(&pairs, a, 3u) == vec2u(0xffffffffu, 9u))
        && sparse_get(&pairs, a, 30u) == 9u && sparse_get(&pairs, a, 31u) == 0xffffffffu
        && sparse_get(&pairs, a, 0xfffffffeu) == 0u && sparse_get(&pairs, a, 0xffffffffu) == 9u;
}

@buffer(pairs, 4u, 42u)
@expects(true)
fn test_adjacent_high_bit_keys_and_nonzero_default() -> bool {
    var a = SparseArray(0u, 2u, 0u, 0x80000001u, 17u);
    if !sparse_set(&pairs, &a, 0x80000000u, 6u) || !sparse_set(&pairs, &a, 0x7fffffffu, 0u)
        || a.count != 2u || any(pairs[0] != vec2u(0x7fffffffu, 0u))
        || any(pairs[1] != vec2u(0x80000000u, 6u)) || sparse_get(&pairs, a, 0x7fffffffu) != 0u
        || sparse_get(&pairs, a, 0x80000000u) != 6u {
        return false;
    }
    return sparse_set(&pairs, &a, 0x7fffffffu, 17u) && a.count == 1u
        && all(pairs[0] == vec2u(0x80000000u, 6u)) && sparse_get(&pairs, a, 0x7fffffffu) == 17u;
}

@buffer(pairs, array(3u, 10u, 6u, 20u, 8u, 30u))
@expects(true)
fn test_remove_and_reuse() -> bool {
    var a = SparseArray(0u, 3u, 3u, 10u, 0u);
    if !sparse_set(&pairs, &a, 3u, 0u) || a.count != 2u || any(pairs[0] != vec2u(6u, 20u))
        || any(pairs[1] != vec2u(8u, 30u)) {
        return false;
    }
    if sparse_set(&pairs, &a, 10u, 55u) || sparse_set(&pairs, &a, 0xffffffffu, 0u)
        || !sparse_set(&pairs, &a, 4u, 99u) || a.count != 3u || any(pairs[0] != vec2u(4u, 99u))
        || any(pairs[1] != vec2u(6u, 20u)) || any(pairs[2] != vec2u(8u, 30u)) {
        return false;
    }
    return sparse_set(&pairs, &a, 6u, 0u) && sparse_get(&pairs, a, 6u) == 0u
        && sparse_get(&pairs, a, 8u) == 30u && sparse_set(&pairs, &a, 8u, 0u)
        && sparse_set(&pairs, &a, 4u, 0u) && a.count == 0u && sparse_get(&pairs, a, 4u) == 0u;
}

@buffer(pairs, 2u, 41u)
@expects(true)
fn test_zero_length_and_zero_capacity() -> bool {
    var empty = SparseArray(0u, 1u, 0u, 0u, 7u);
    var full = SparseArray(0u, 0u, 0u, 42u, 7u);
    return !sparse_set(&pairs, &empty, 0u, 1u) && !sparse_set(&pairs, &empty, 0u, 7u)
        && !sparse_set(&pairs, &full, 41u, 2u) && sparse_set(&pairs, &full, 41u, 7u)
        && empty.count == 0u && full.count == 0u && sparse_get(&pairs, full, 41u) == 7u
        && all(sparse_entry(&pairs, full, 0xffffffffu) == vec2u(42u, 7u))
        && all(pairs[0] == vec2u(41u));
}

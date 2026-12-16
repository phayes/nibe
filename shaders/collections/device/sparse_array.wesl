// Generated from src/shaders/collections/device/sparse_array.wesl.j2. Do not edit.
//! Store only the elements of a `u32` array that differ from its default.
//! Use this layout for frequent lookups and ordered traversal with occasional
//! updates. Lookup takes logarithmic time in the stored count. Insertion and
//! removal can move every stored entry. For concurrent insertion see
//! [`DeviceHashMap`](nibe_gpu::collections::device::hash_map::DeviceHashMap).
//!
//! Bind a storage `array<vec2u>` with 8-byte alignment and stride under
//! [WGSL layout](https://www.w3.org/TR/WGSL/#memory-layouts). Each pair holds
//! a logical index in `x` and its value in `y`. Reserve `capacity` pairs
//! starting at `base`. The sum `base + capacity` must fit in `u32` and be
//! at most the binding length in pairs. Require `count <= capacity`.
//! The first `count` pairs must have
//! strictly increasing indices below `length` and values unequal to
//! `default_value`. Unused pairs need no initialization. Start with `count`
//! zero for an array filled with its default. Preserve these conditions
//! whenever you change the descriptor. Changing `default_value` changes
//! every absent element. Remove pairs equal to the new default and update
//! `count` before using the new descriptor.
//!
//! These functions require `unrestricted_pointer_parameters`. Readers may
//! share a region. Give one invocation exclusive access during updates.
//! Save the updated count alongside the entries for later dispatches.
//! Use separate dispatches for conflicting accesses across workgroups.
//!
//! Without `unrestricted_pointer_parameters`, use the value-level helpers
//! in `collections::search`. Start with
//! [`sorted_search_begin(0u, a.count)`](nibe_gpu::collections::search::sorted_search_begin).
//! Until `sorted_search_done(s)`, load `pairs[a.base + sorted_search_probe(s)].x`
//! as `index` and set `s = sorted_search_lower_step_u32(s, index, key)`.
//! Take `i = sorted_search_result(s)`. Only if `i < a.count`, load
//! `pairs[a.base + i]`. Use its `y` if its `x` equals `key`. In all other
//! cases use `a.default_value`.
//!
//! ```wesl
//! import nibe_gpu::collections::device::sparse_array::{SparseArray, sparse_set, sparse_entry};
//!
//! @group(0) @binding(0) var<storage, read_write> pairs: array<vec2u>;
//!
//! // One invocation owns four pairs.
//! fn build_and_sum() -> u32 {
//!     var a = SparseArray(0u, 4u, 0u, 1000000u, 0u);
//!     if (!sparse_set(&pairs, &a, 999999u, 7u)) {
//!         return 0u;
//!     }
//!     var sum = 0u;
//!     for (var i = 0u; i < a.count; i++) {
//!         sum += sparse_entry(&pairs, a, i).y;
//!     }
//!     return sum;
//! }
//! ```

import nibe_gpu::collections::search::{
    sorted_search_begin,
    sorted_search_done,
    sorted_search_lower_step_u32,
    sorted_search_probe,
    sorted_search_result
};

/// Describes a region of sorted index and value pairs in caller storage.
public struct SparseArray {
    /// First pair in the binding.
    base: u32,
    /// Number of reserved pairs, possibly zero.
    capacity: u32,
    /// Number of stored pairs, at most `capacity`.
    count: u32,
    /// Logical element count, possibly zero.
    length: u32,
    /// Value at every absent index.
    default_value: u32,
}

fn lower_bound(pairs: ptr<storage, array<vec2u>, read_write>, a: SparseArray, key: u32) -> u32 {
    var search = sorted_search_begin(0u, a.count);
    while !sorted_search_done(search) {
        let at = a.base + sorted_search_probe(search);
        search = sorted_search_lower_step_u32(search, (*pairs)[at].x, key);
    }
    return sorted_search_result(search);
}

/// Returns the value at logical index `key` in the [`SparseArray`] region
/// of the `read_write` storage buffer `pairs`. Returns `a.default_value`
/// for absent indices and for `key >= a.length`.
/// Compute and fragment stages only.
@must_use
public fn sparse_get(
    pairs: ptr<storage, array<vec2u>, read_write>,
    a: SparseArray,
    key: u32,
) -> u32 {
    let pos = lower_bound(pairs, a, key);
    if pos < a.count {
        let pair = (*pairs)[a.base + pos];
        if pair.x == key {
            return pair.y;
        }
    }
    return a.default_value;
}

/// Returns the stored pair at zero-based rank `rank` in increasing index
/// order in the [`SparseArray`] region of the `read_write` storage buffer
/// `pairs`. Returns `vec2u(a.length, a.default_value)` for `rank >= a.count`.
/// Compute and fragment stages only.
@must_use
public fn sparse_entry(
    pairs: ptr<storage, array<vec2u>, read_write>,
    a: SparseArray,
    rank: u32,
) -> vec2u {
    if rank >= a.count {
        return vec2u(a.length, a.default_value);
    }
    return (*pairs)[a.base + rank];
}

fn lower_bound_read_only(pairs: ptr<storage, array<vec2u>, read>, a: SparseArray, key: u32) -> u32 {
    var search = sorted_search_begin(0u, a.count);
    while !sorted_search_done(search) {
        let at = a.base + sorted_search_probe(search);
        search = sorted_search_lower_step_u32(search, (*pairs)[at].x, key);
    }
    return sorted_search_result(search);
}

/// Returns the value at logical index `key` in the [`SparseArray`] region
/// of the `read` storage buffer `pairs`. Returns `a.default_value`
/// for absent indices and for `key >= a.length`.
@must_use
public fn sparse_get_read_only(
    pairs: ptr<storage, array<vec2u>, read>,
    a: SparseArray,
    key: u32,
) -> u32 {
    let pos = lower_bound_read_only(pairs, a, key);
    if pos < a.count {
        let pair = (*pairs)[a.base + pos];
        if pair.x == key {
            return pair.y;
        }
    }
    return a.default_value;
}

/// Returns the stored pair at zero-based rank `rank` in increasing index
/// order in the [`SparseArray`] region of the `read` storage buffer
/// `pairs`. Returns `vec2u(a.length, a.default_value)` for `rank >= a.count`.
@must_use
public fn sparse_entry_read_only(
    pairs: ptr<storage, array<vec2u>, read>,
    a: SparseArray,
    rank: u32,
) -> vec2u {
    if rank >= a.count {
        return vec2u(a.length, a.default_value);
    }
    return (*pairs)[a.base + rank];
}

/// Sets logical index `key` to `value` and updates the stored count in `a`.
/// Requires exclusive access to the [`SparseArray`] region of the `read_write`
/// storage buffer `pairs`. Compute and fragment stages only.
/// Inserting or removing a pair changes later ranks.
///
/// Returns `false` without changes if `key >= a.length` or a new pair would
/// exceed capacity. Otherwise returns `true`. Setting the default removes
/// the pair if present and succeeds even when absent or full.
@must_use
public fn sparse_set(
    pairs: ptr<storage, array<vec2u>, read_write>,
    a: ptr<function, SparseArray>,
    key: u32,
    value: u32,
) -> bool {
    let view = *a;
    if key >= view.length {
        return false;
    }
    let pos = lower_bound(pairs, view, key);
    let at = view.base + pos;
    let found = pos < view.count && (*pairs)[at].x == key;
    if value == view.default_value {
        if found {
            for(var i = pos + 1u; i < view.count; i++) {
                (*pairs)[view.base + i - 1u] = (*pairs)[view.base + i];
            }
            (*a).count = view.count - 1u;
        }
        return true;
    }
    if !found {
        if view.count == view.capacity {
            return false;
        }
        for(var i = view.count; i > pos; i--) {
            (*pairs)[view.base + i] = (*pairs)[view.base + i - 1u];
        }
        (*a).count = view.count + 1u;
    }
    (*pairs)[at] = vec2u(key, value);
    return true;
}

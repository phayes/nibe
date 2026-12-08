// Generated from src/shaders/collections/workgroup/bitset.wesl.j2. Do not edit.
//! Keep a bitset in Nibe's workgroup scratch memory, shared by the invocations
//! of one workgroup: create it, set, clear and claim bits from any invocation,
//! then destroy it. You pass only the bitset's handle.
//!
//! The bitset's words live at the pool end of `atomic_scratch` (see
//! `nibe_gpu::workgroup::scratch`), so bitsets may be destroyed in any order
//! and stay live across other collectives. To place a bitset in your own
//! array, use `nibe_gpu::collections::workgroup::raw::bitset`; its guide, and
//! `nibe_gpu::collections::device::bitset` for the slot ownership rules, apply
//! here too. Value helpers such as `bitset_test` and `bitset_none` are in
//! `nibe_gpu::collections::bitset`.
//!
//! A bitset of `bits` bits uses `bitset_word_count(bits)` atomic words,
//! rounded up to whole blocks of `ATOMIC_SCRATCH_POOL_BLOCK_WORDS` words.
//! Check `bitset_ok` before using one: creation fails when the buffer lacks
//! room, and records the shortfall that `atomic_scratch_max_missing` reports.
//!
//! Synchronize as for any shared workgroup data: separate writes of associated
//! data from reads with `workgroupBarrier()`, which every invocation reaches.
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. Its layout in Nibe's scratch buffers may change with WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).

@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::bitset::{bitset_test, bitset_word_count, bitset_word_index};
@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::workgroup::raw::bitset::{
    bitset_claim as raw_claim,
    bitset_claim_in_word as raw_claim_in_word,
    bitset_count as raw_count,
    bitset_try_clear as raw_try_clear,
    bitset_try_set as raw_try_set
};
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::arena::ARENA_EXHAUSTED;
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
@if(unrestricted_pointer_parameters)
import nibe_gpu::workgroup::scratch::{
    atomic_scratch,
    atomic_scratch_pool_acquire,
    atomic_scratch_pool_release
};

/// A bitset in `atomic_scratch`: its first word and its length in bits.
/// Create one with `bitset_create`.
@if(unrestricted_pointer_parameters)
public struct WorkgroupBitset {
    /// Index in `atomic_scratch` of the word holding bits `0` to `31`, or
    /// `ARENA_EXHAUSTED` for a bitset that could not be created.
    first_word: u32,
    /// Number of bits.
    bits: u32,
}

/// Creates a bitset of `bits` bits, all clear, and returns its handle.
/// Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `bits`,
/// at least `1`, passing the entry point's `ctx` unchanged. The result is
/// workgroup-uniform. Check it with `bitset_ok`; on failure nothing stays
/// allocated and the shortfall is recorded. Uses four workgroup barriers.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn bitset_create(bits: u32, ctx: WorkgroupContext) -> WorkgroupBitset {
    let flags = WorkgroupBitset(atomic_scratch_pool_acquire(bitset_word_count(bits), ctx), bits);
    if bitset_ok(flags) {
        bitset_clear(flags, ctx);
    }
    return flags;
}

/// Returns true if `flags` is a bitset `bitset_create` succeeded in creating.
@if(unrestricted_pointer_parameters)
@must_use public fn bitset_ok(flags: WorkgroupBitset) -> bool {
    return flags.first_word != ARENA_EXHAUSTED;
}

/// Frees the bitset `flags`. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `flags`, a
/// successful result of `bitset_create` not yet destroyed, passing the entry
/// point's `ctx` unchanged, after finishing with it. Never pass a failed
/// handle. Uses two workgroup barriers.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn bitset_destroy(flags: WorkgroupBitset, ctx: WorkgroupContext) {
    atomic_scratch_pool_release(flags.first_word, bitset_word_count(flags.bits), ctx);
}

/// Clears every bit of `flags`. Workgroup collective; compute stage only.
///
/// Every invocation must call in uniform control flow with the same `flags`,
/// passing the entry point's `ctx` unchanged. Uses two workgroup barriers: the
/// first lets earlier accesses finish, the second publishes the clear bitset.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn bitset_clear(flags: WorkgroupBitset, ctx: WorkgroupContext) {
    require_workgroup_config();
    workgroupBarrier();
    for(var w = ctx.index; w < bitset_word_count(flags.bits); w += WORKGROUP_SIZE) {
        atomicStore(&atomic_scratch[flags.first_word + w], 0u);
    }
    workgroupBarrier();
}

/// Returns whether bit `bit` of `flags` is set, as one atomic read.
/// Requires `bit < flags.bits`. Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
@must_use public fn bitset_contains(flags: WorkgroupBitset, bit: u32) -> bool {
    return bitset_test(atomicLoad(&atomic_scratch[bitset_word_index(flags.first_word, bit)]), bit);
}

/// Sets bit `bit` and returns true only if this call changed it from clear to
/// set; as the raw module's `bitset_try_set`. Requires `bit < flags.bits`.
/// Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn bitset_try_set(flags: WorkgroupBitset, bit: u32) -> bool {
    return raw_try_set(&atomic_scratch, flags.first_word, bit);
}

/// Clears bit `bit` and returns true only if this call changed it from set to
/// clear; as the raw module's `bitset_try_clear`. Requires `bit < flags.bits`.
/// Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn bitset_try_clear(flags: WorkgroupBitset, bit: u32) -> bool {
    return raw_try_clear(&atomic_scratch, flags.first_word, bit);
}

/// Sets one clear bit, searching upward from `start` and wrapping once, and
/// returns its index or `bitset_none`; as the raw module's `bitset_claim`.
/// Requires `start < flags.bits`. Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn bitset_claim(flags: WorkgroupBitset, start: u32) -> u32 {
    return raw_claim(&atomic_scratch, flags.first_word, flags.bits, start);
}

/// Sets one clear bit of word `w` of `flags` among the bits set in `candidates`,
/// and returns its position (`0` to `31`), or `32` if it set none; as the raw
/// module's `bitset_claim_in_word`. Requires `w < bitset_word_count(flags.bits)`;
/// mask `candidates` with `bitset_valid_mask` to stay within the bitset.
/// Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
public fn bitset_claim_in_word(flags: WorkgroupBitset, w: u32, candidates: u32) -> u32 {
    return raw_claim_in_word(&atomic_scratch, flags.first_word + w, candidates);
}

/// Returns how many bits of `flags` are set; as the raw module's `bitset_count`.
/// Invocation-local.
/// @scratch atomic
@if(unrestricted_pointer_parameters)
@must_use public fn bitset_count(flags: WorkgroupBitset) -> u32 {
    return raw_count(&atomic_scratch, flags.first_word, flags.bits);
}

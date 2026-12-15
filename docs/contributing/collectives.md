# Writing collectives

[Contributor guide](index.md)

Nibe collectives borrow temporary regions from `workgroup::scratch`.
Use the shared [workgroup configuration](../workgroup.md) for dimensions,
`WorkgroupContext`, and subgroup setup. Pass the entry-point context unchanged.

## Choose storage and capacity

The scratch module owns two independent workgroup buffers and their arenas:

- `scratch`: ordinary `u32` words, sized by `SCRATCH_SIZE`, defaulting to
  `4 * WORKGROUP_SIZE`.
- `atomic_scratch`: `atomic<u32>` words, sized by `ATOMIC_SCRATCH_SIZE`,
  defaulting to `WORKGROUP_SIZE` and at least 32.

Both sizes are in 4-byte words. An unused buffer is removed by linking. Each
retained arena adds 32 bytes of metadata, including exhaustion tracking.

Each arena has two ends. Collectives take temporary regions from the **stack
end** (`scratch_acquire`, `atomic_scratch_acquire`) and release them in
reverse order. Collections that outlive several calls take whole blocks from
the **pool end** (`scratch_pool_acquire`, `atomic_scratch_pool_acquire`) and
may release them in any order. Claims at the pool end round up to whole blocks
of `SCRATCH_POOL_BLOCK_WORDS` or `ATOMIC_SCRATCH_POOL_BLOCK_WORDS` words;
document requirements in rounded words.
Small algorithm-local counters, publication slots and persistent flags may stay
in their owning modules; include them in the resource contract.

[Blocked and striped exchanges](../tutorial/exchange.md) use one ordinary
word per scalar item, or `K * WORKGROUP_SIZE` free words for `K` items
per lane. Cooperative loads and stores do not allocate scratch.

Scalar reductions, scans, segmented operations and ranking need
`WORKGROUP_SIZE` free ordinary words. Vector reductions and scans need
`4 * WORKGROUP_SIZE`, storing components in four consecutive scalar slots per
lane. Two- and three-component vectors retain this four-word stride.
Reductions that combine two values in one pass (`reduce_min_max`,
`reduce_sum_count`) store both values of a lane back to back with no padding:
`2 * WORKGROUP_SIZE` words for scalars, and `4`, `6` or `8 * WORKGROUP_SIZE`
for the minimum and maximum of two-, three- or four-component vectors. The
last two exceed the default `SCRATCH_SIZE`; when that much is not free, they
make two passes in `4 * WORKGROUP_SIZE` words instead. `reduce_argmin` and
`reduce_argmax` store each element's value and index back to back in the same
way, in `2 * WORKGROUP_SIZE` words; with `subgroups` above 256 invocations they
need `WORKGROUP_SIZE`. No
`vec2` workgroup array is used; see the
[Apple Silicon exchange issue](../known_issues.md#two-word-workgroup-exchanges-on-apple-silicon).

Document required **free** capacity, including nested calls. Sequential phases
reuse capacity; overlapping live allocations add together. Resource tags name
buffers. Successful computation requires sufficient free
space; failed acquisitions must take a uniform return path before indexing or
releasing the failed region. Results from a failed operation must be discarded.

## Offer raw and default layers

Collections that live in a storage buffer shared across workgroups go in
`collections::device` and take the caller's buffer. Collections and
collectives that live in workgroup memory come in two layers:

- The **raw** layer (`collections::workgroup::raw::*`,
  `collectives::raw::histogram`) takes the workgroup arrays as pointers to
  `array<atomic<u32>, ATOMIC_SCRATCH_SIZE>` or `array<u32, SCRATCH_SIZE>`, plus
  an `Allocation` or descriptor saying where the data lives. It claims no
  scratch buffer.
- The **default** layer, under the plain name (`collections::workgroup::*`,
  `collectives::histogram`), is a hand-written wrapper: a collective
  `*_create` acquires storage from the scratch buffers and returns a handle
  holding the `Allocation`, a matching `*_destroy` or `*_release` frees it
  and returns the release result, and the other functions call the raw
  layer with `&scratch` or `&atomic_scratch`. When a raw function would reach
  a buffer the default function doesn't need, add a raw variant that takes
  only the needed array, such as the hash map's `hash_map_clear_keys`.
  Collections use the pool end;
  temporary algorithms such as histograms use the stack end.

The default layer may offer a smaller, higher-level API than the raw one.
For example, the default `collections::workgroup::hash_map` stores one value
per key and offers only insert, get and remove; slots, several value words per
key, custom hashes and erased-entry reuse stay in the raw module. Where a
default function does the same job as a raw one, give it the same name;
modules may share names. Shared result types and constants live in the default
module; the raw module imports them. Callers of the default layer should not
need raw imports. Raw-only descriptors and results stay in the raw module.
The generated modules cannot re-export declarations.

Name collection handles by scope: `WorkgroupHashMap`, `WorkgroupBitset`,
`WorkgroupIdCounter`, and `WorkgroupHistogram`. Prefix caller-managed
representations with `Raw`, such as `RawWorkgroupHashMap` and
`RawDeviceHashMap`. Reserve the unprefixed names for recommended interfaces;
keep scratch allocation details in the documentation. Apply the same rule to
counter sets. Value results such as `BinRange` and `IdCounterGrant` do not need
a scope or `Raw` prefix.

Document which buffers each default function reaches: a function that only
touches keys, such as a hash map's clear, needs only `atomic_scratch`.

## Acquire, borrow and release

`scratch_acquire(length, ctx)` and `atomic_scratch_acquire(length, ctx)` reserve
regions collectively and return a workgroup-uniform `Allocation`, holding the
region's `first` word and its `length`. A zero request or exhaustion returns an
allocation whose `first` is `ARENA_EXHAUSTED`, without changing existing
claims; check with `allocation_ok`. Both
arenas start empty for every workgroup; no initialization call is needed.

`scratch_try_acquire` and `atomic_scratch_try_acquire` reserve a region the
same way but record no shortfall when it does not fit; the pool end has
`scratch_pool_try_acquire` and `atomic_scratch_pool_try_acquire`, and custom
arenas have `arena_try_acquire` and `arena_pool_try_acquire`. Use them when an
algorithm has a faster layout that needs more words and a fallback that needs
fewer: try the larger region, and acquire the smaller one normally if the try
fails, so that only a request the algorithm cannot do without is recorded.
Document the smaller requirement as the function's capacity, and say what the
larger one buys.

Release successful claims by passing the unchanged allocation to
`scratch_release(region, ctx)` or `atomic_scratch_release(region, ctx)`; stack
claims go in reverse acquisition order, pool claims in any order. Release
returns `false`, freeing nothing, when its checks reject the allocation. All lanes
must pass the same arguments in uniform control flow. Each acquire and release
uses two workgroup barriers. Contents are uninitialized on acquisition.

Each arena retains its largest failed nonzero request's shortfall. Releases
do not clear it; zero-length requests do not record a failure. Read the ordinary
and atomic values with `scratch_max_missing(ctx)` and
`atomic_scratch_max_missing(ctx)`. These collective reads are workgroup-uniform,
so callers can guard result use and still reach a common reporting path.
Custom arenas expose the same operation through `arena_max_missing` and reset
their record on `arena_init`.

The `*_report_exhaustion` helpers merge these values into caller-owned storage
atomics using `atomicMax`. All lanes must reach them, including after a failed
operation. Give each independently configured arena its own zero-initialized
slot and read the buffer after dispatch completion. See
[allocation failures and retries](https://phayes.github.io/workgroup/exhaustion.html).

A parent can retain a region across child collective calls; children allocate
after it. Helpers working on the same operation receive the parent's `Allocation` as a
`region: Allocation` parameter, so they reuse the parent's region. Borrowers must
finish before the owner releases it. Keep intermediate values invocation-local
when that lets sequential phases reuse a region.

Histograms may retain counts and claim cursors across several calls. Acquire
those regions outside the invocation-local add, read and claim functions.
They can also use a caller-owned atomic array and the general allocator in
`workgroup::arena`.

## Synchronize access and reuse

1. Initialize every word that will be read.
2. Separate cross-invocation writes and reads with workgroup barriers.
3. Protect a phase's last reads before another phase overwrites the region.
4. Finish every lane's accesses before releasing a region. Release synchronizes
   workgroup memory. Synchronize storage-buffer writes separately.

Helpers borrowing an owner's region may rely on the owner's synchronization.
Keep allocation and release outside divergent branches and balance every early
return. Tests must cover repeated calls and preservation of parent state.

## Preserve uniform results

Use `workgroupUniformLoad` for published values that control branches or loops
containing barriers. Ordinary loads do not establish workgroup uniformity.
Scalar words can be loaded individually to reconstruct a vector; small vector
publication variables may also stay local to an algorithm. Ensure every reader
finishes before reuse.

## Document scratch needs

In each public function's doc comment, state how much scratch it needs,
including through callees, and what happens when the scratch runs out:

```jinja2
/// Successful computation requires at least `WORKGROUP_SIZE` free ordinary scratch words.
/// On exhaustion, records the shortfall without accessing the failed region.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
{{ variant("reduce_sum", type=t) }}
```

Pointer-taking helpers describe the caller's buffer in their contract. Nothing
checks these sentences against the code, so tests carry the weight: test nonzero offsets,
exhaustion, reuse and nesting with independent expected values. Host-side
lifetime and peak-capacity analysis remains planned in the
[roadmap](https://github.com/phayes/nibe/blob/master/docs/dev/roadmap.md#shared-workgroup-arenas).

## Tune for 32-lane subgroups

Tune performance choices for 32-lane subgroups while keeping results correct
for every subgroup size from 4 to 128, including partially populated subgroups.

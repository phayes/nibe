# Concurrent hash maps over storage the caller owns

Design note | 2026-12-07

## Decision

Nibe will offer general-purpose concurrent hash tables as functions that take
a pointer to a storage buffer the caller owns. They sit behind the WESL flag
`unrestricted_pointer_parameters` and are built on the value-level helpers in
`collections::hash_probe`. There will be two table types, with separate buffer
formats and concurrency rules:

1. **`collections::hash_map`**, a stable-slot table using linear probing.
   Keys can be inserted and erased over time, an entry never moves while it
   holds a key, and functions return where the entry is so the caller can
   read and write its value words. This comes first.
2. **`collections::cuckoo`**, a bucketed cuckoo table for tables that are
   built once and then queried, at higher load factors than linear probing
   handles well. This comes later.

Both keep to what WGSL allows: 32-bit relaxed atomics only, no fence across
workgroups, and no invocation ever waits on another. Correctness comes from
running incompatible operations in separate phases, divided by a dispatch
boundary or, for a table only one workgroup uses, a `storageBarrier`.

MOPMesh is the first user. Its `patch_map.wesl` should become thin wrappers
over `hash_map`, but the design does not follow MOPMesh's choices where they
are not general (its header layout, its 3/4 fill limit, its reservation
protocol).

## Constraints

- **Atomics are 32-bit and relaxed.** Each location is ordered on its own. A
  key word and a value word are separate locations, so an invocation can see
  a key before its value, or the new key with an old value. A "ready" flag in
  another word does not fix this
  ([WGSL memory model](https://www.w3.org/TR/WGSL/#memory-model),
  [gpuweb#5572](https://github.com/gpuweb/gpuweb/issues/5572#issuecomment-3993492711)).
- **No fence across workgroups.** `storageBarrier` orders storage accesses
  only within one workgroup. Values written in one workgroup become reliably
  visible to another only after a dispatch boundary.
- **No forward progress between invocations.** No spin locks, and no loop
  that waits for another invocation to publish something.
- **No 64-bit atomics or integers.** A key and value cannot be swapped
  together, as Hive and cuCollections do for packed pairs.
- **Unknown subgroup width (4 to 128) and subgroups are optional.** Bucket
  sizes must not depend on the subgroup width.
- **No device-side allocation.** Every table, overflow area and record array
  is allocated by the host.

The fork's support for pointer parameters was checked with a prototype: an
insert loop on `ptr<storage, array<atomic<u32>>, read_write>` and a find on
`ptr<storage, array<u32>, read>` validate and compile to MSL and SPIR-V, with
two different buffers passed to the same function. Not yet run on a GPU.

## Table 1: `collections::hash_map`

### Layout

The layout is `hash_probe`'s, so existing tables stay compatible:

- A table is `capacity` entries, a power of two from 1 to 2^31, starting at
  word `offset` of the caller's buffer. Each entry is `words_per_entry`
  consecutive `u32` words, at least 1.
- Word 0 of an entry is the key. The rest are value words, which the caller
  reads and writes. A set uses one word per entry.
- Key `0xffffffff` (`probe_empty_key`) marks an entry that has never held a
  key, and `0xfffffffe` (`probe_erased_key`) an erased one. Keys must not equal
  either.
- Probing is linear from `hash & (capacity - 1)`.
- The caller passes the table as a value; Nibe imposes no header, so many
  tables can share one buffer:

```wesl
struct HashTable { offset: u32, capacity: u32, words_per_entry: u32 }
```

Requires `offset + capacity * words_per_entry` to fit in the buffer.

### Hash

The hash is part of the buffer format: a table built with one hash cannot be
searched with another, and hosts may build or read tables on the CPU. The
default is `lowbias32_u32` from `hash::integer`. Nibe ships:

- a Rust implementation of the hash and of probing, for host-side builders
  and readers;
- fixed test values, checked on both the GPU and the CPU;
- entry points that take a precomputed hash, for callers with their own
  hash. Every operation on a table, and every CPU builder, must then use the
  same hash for a key.

### Operations

Draft names and signatures. `table` is
`ptr<storage, array<atomic<u32>>, read_write>`.

| Function | Result | Notes |
| --- | --- | --- |
| `hash_map_insert_if_absent(table, t, key)` | `HashInsert` | Safe when many invocations insert the same key at once: exactly one gets `new`. Never reuses erased entries. |
| `hash_map_insert_exclusive(table, t, key)` | `HashInsert` | The caller guarantees that no other invocation inserts or erases this key in the phase. Searches the whole probe sequence (to the first empty entry) for the key before reusing the first erased entry it passed. |
| `hash_map_find(table, t, key)` | `u32` | The entry's `entry_word`, or `hash_map_missing`. |
| `hash_map_contains(table, t, key)` | `bool` | Membership only. |
| `hash_map_erase(table, t, key, fill)` | `u32` | Compare-and-exchange from the key to `probe_erased_key`. Only the winner writes `fill` to the value words and gets the entry back; others get `hash_map_missing`. |
| `hash_map_clear(table, t, fill, first, step)` | none | Resets keys to empty and value words to `fill`. Each invocation clears entries `first, first + step, ...`; together they must cover every entry exactly once, with `step > 0`. |

```wesl
struct HashInsert { status: u32, entry_word: u32 }
// status: hash_map_new, hash_map_present, hash_map_full, hash_map_probe_limit
```

- `entry_word` is the absolute word index of the entry's key word in the
  buffer. Value word `i` is at `entry_word + 1 + i`.
- **Full** means no usable entry is left on the probe sequence: never-used
  entries for `insert_if_absent`, never-used or erased ones for
  `insert_exclusive`.
- **Probe limit** is a separate result, returned only by variants that cap
  the number of entries probed. It means "stopped early", not "full" or
  "missing".
- A weak compare-and-exchange that fails spuriously is retried at the same
  entry. Moving on would leave a key behind an empty entry, where `find` stops.
  So probing visits at most `capacity` entries, but the number of retries is
  not bounded; don't document the functions as wait-free.

### Entry lifetime

An `entry_word` stays valid until the next phase that erases, reuses or
clears entries. Within that window the entry holds the same key. Across it,
an erase followed by a reuse can give the entry to another key, and checking
the key again does not detect this (K, erased, J, erased, K is possible). The
invocation that inserted a key may use its own entry immediately.

### Which operations may share a phase

Per table, for operations running at the same time without synchronization.
Tables are independent of each other.

|  | Contains | Find and read value | Insert if absent | Insert exclusive | Erase | Update value | Clear |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Contains** | yes | yes | membership only | membership only | membership only | yes | no |
| **Find and read value** | yes | yes | no | no | no | no | no |
| **Insert if absent** | membership only | no | yes | no | no | no | no |
| **Insert exclusive** | membership only | no | no | yes, one per key | no | no | no |
| **Erase** | membership only | no | no | no | yes | no | no |
| **Update value** | yes | no | no | no | no | atomic words or one owner per entry | no |
| **Clear** | no | no | no | no | no | no | partitioned |

- **Membership only:** the answer reflects the key word at the moment it was
  read. It may miss an insert happening at the same time, or report a key an
  erase is about to remove. It says nothing about the value.
- **Find and read value** needs the values written in an earlier phase. Within
  an insert phase, the winning inserter writes its entry's value; readers of
  that value wait for the next phase.
- **Update value** means atomic operations on single value words, or one
  invocation owning an entry's value words. It gives no consistent view of
  several value words.
- **Clear** needs all earlier accesses finished before it starts, as well as
  synchronization after it. Otherwise a probe can meet a cleared entry before
  a surviving key and miss it.

### Rebuilding

Erased entries stay in use until a clear. Searches for missing keys run to the
first never-used entry, so their cost depends on live plus erased entries.
Callers that erase should count both (optionally, in words they own) and
rebuild once erased entries pass a threshold of their choosing. Correctness
does not depend on any fill limit; speed does.

### Other versions

- **Read-only find** on `ptr<storage, array<u32>, read>`, for tables bound
  read-only once no phase changes them. Not to be used through an alias while
  another binding changes the table.
- **Workgroup version** over a region of the `workgroup::scratch` atomic
  pool, for removing duplicates within one workgroup. The region is acquired
  outside the individual operations, following the pool's lifetime rules, and
  phases are divided by `workgroupBarrier`.
- **Updating a value with compare-and-exchange.** A general helper replaces a
  value word from an expected value to a new one and reports the winner. It
  covers protocols like MOPMesh's `map_take` without building them in.

### Not in the first version

- `insert_or_assign` for one-word values. Only with stated atomic semantics.
- Multimaps. They have different duplicate and retrieval rules, so they would
  be a separate container.
- Bucketed double hashing as an alternative layout, chosen by benchmark.
  Power-of-two capacities need an odd stride, and the probe order must stay
  fixed so duplicate suppression works.

## Wide keys through record IDs

A key word can hold a 32-bit record ID instead of the key itself. The full
key lives in a record array written in an earlier dispatch and not changed
while the table is in use. An inserter claims an empty entry with its record
ID. When the compare-and-exchange finds another record ID, it compares the
full keys of the two records. This gives exact multi-word keys, such as an
edge stored as two vertex IDs, using only 32-bit atomics. Fingerprints (as in
HierarchicalKV) can skip most full-key comparisons, but cannot replace them.
This works in either table type and comes after the first `hash_map` release.

## Table 2: `collections::cuckoo`

For tables built once and then queried, at high load. Based on
[BGHT](https://github.com/owensgroup/BGHT) and
[CUDPP](https://github.com/cudpp/cudpp) (Alcantara et al.).

- Buckets of a fixed number of slots, not tied to the subgroup width. Each key
  has two or three candidate buckets, from separately seeded hashes.
- Each slot holds one atomic `u32`: the key, or a record ID. Values live in
  records that never move, so moving an entry is one atomic word and callers
  can keep a record ID across moves.
- Input keys must be unique; remove duplicates first.

Build runs in its own phase, with no queries, erases or record reuse:

1. An invocation claims an empty slot in one of its candidate buckets with
   compare-and-exchange.
2. If all its buckets are full, it swaps its key with a victim's using
   `atomicExchange`, then goes on to insert the victim. No invocation waits on
   another.
3. Each eviction chain has a length limit. A key still homeless at the limit
   goes into a fixed-size overflow area for a repair dispatch. If the
   overflow area fills, the host rebuilds with more capacity or new seeds,
   which needs the original input kept or the records left intact.

Queries start only after a dispatch boundary and a successful build. If the
overflow area is kept, queries search it too.

## Testing

- Operations from many invocations on small tables, so probe sequences wrap
  and contend, checked against a CPU model: duplicate inserts give exactly
  one `new`, erase reports exactly one winner, erased then reinserted keys
  appear once.
- The insert-exclusive case `[erased, K, empty]` must not insert K twice.
- Spurious failures can't be forced, so tests rely on contention to exercise
  the retry paths.
- Fixed test values for the hash and probe sequence, on the GPU and in the
  Rust host code.
- Full and probe-limit results at and over capacity.
- Read-only find against a table built by atomic inserts in an earlier
  dispatch.

## Prior art

| Source | License | Design | What applies here |
| --- | --- | --- | --- |
| [cuCollections](https://github.com/NVIDIA/cuCollections) | Apache-2.0 | Static map, set and multimap with open addressing and cooperative probing | References that don't own the buffer; separate container types |
| [WarpCore](https://github.com/sleeepyjack/warpcore) ([paper](https://arxiv.org/abs/2009.07914)) | Apache-2.0 | Cooperative probing with linear, quadratic or double hashing | Explicit probe limits; bucket probing; high occupancy |
| [BGHT](https://github.com/owensgroup/BGHT) ([paper](https://arxiv.org/abs/2108.07232)) | Apache-2.0 | Static bucketed cuckoo, power-of-two choices, iceberg tables | Basis of table 2; reports up to 99% load on CUDA |
| [CUDPP](https://github.com/cudpp/cudpp) | BSD-3-Clause style | Static GPU cuckoo hashing (Alcantara et al.) | Eviction and rebuild on failure |
| [SlabHash](https://github.com/owensgroup/SlabHash) | Apache-2.0 | Chains of slabs with its own allocator | Little: needs an allocator and fixed lane width |
| [DyCuckoo](https://github.com/zhuqiweigit/DyCuckoo) | No code license found | Cuckoo table that resizes | Ideas only: scheduling incremental rebuilds |
| [Hive](https://arxiv.org/html/2510.15095v1) | Paper; no code released | Bucketed cuckoo with packed 64-bit pairs and a lock for eviction | A per-bucket free-slot mask claimed with `atomicAnd`, released with `atomicOr` |
| [HierarchicalKV](https://github.com/NVIDIA-Merlin/HierarchicalKV) ([paper](https://arxiv.org/html/2603.17168)) | Apache-2.0 | Cache that evicts by score; 128-slot buckets with 8-bit fingerprints | Fingerprints for wide keys |
| [WarpMap](https://github.com/bajpainaman/Warpmap) (`warp-map` 0.1.0) | MIT or Apache-2.0 | CUDA bucketed cuckoo; a flag word reserved, then published after a fence | Not ported: needs a fence WGSL lacks, and it documents a duplicate-insert race |
| [SimpleGPUHashTable](https://github.com/nosferalatu/SimpleGPUHashTable) ([write-up](https://nosferalatu.com/SimpleGPUHashTable.html)) | Unlicense | Linear probing; keys never reused; delete by a value marker | Same core as table 1 |
| [SimpleComputeShaderHashTable](https://github.com/b0nes164/SimpleComputeShaderHashTable) | Unlicense; hash MIT | The same approach in HLSL | Shows the racing value reads and unbounded probing to avoid |
| [Lessley's survey](https://arxiv.org/abs/1807.04345) | Paper | Comparison of GPU hashing families | Benchmark selection |

No mature WGSL, GLSL or Metal library with these semantics was found.

Not yet checked: Preshing's lock-free hash table; Maier, Sanders and
Dementiev, "Concurrent Hash Tables"; Purcell and Harris, "Non-blocking
Hashtables with Open Addressing"; Stadium Hashing; Nießner et al.'s voxel
hashing.

## Open questions

- Final function names, and whether `insert_exclusive` should require the key
  to be absent instead of searching for it.
- Whether erase takes a single fill value for all value words, or the caller
  always runs its own cleanup using the returned entry.
- Probe-limited variants: separate functions, or a limit parameter on each.
- Where the Rust host hash and probing code lives in the published packages.

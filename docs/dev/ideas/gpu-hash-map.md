# Device hash map extensions

## Stable slots

Extend [`RawDeviceHashMap`](../../lib/collections.md#rawdevicehashmap)
with a key–value interface. Keep CPU and GPU builders compatible.

- Test identical hash and probe sequences against fixed examples on both
  processors, including wraparound and full tables.
- Report insertion failures to the host. Distinguish a probe limit from
  an exhausted table.
- Define atomic updates for single-word values, including compare-and-exchange.
- Benchmark bucketed double hashing at high occupancy. For power-of-two
  capacities, use an odd stride and keep the probe order fixed for each key.
- Give multimaps separate rules for duplicate keys and retrieval.

## Wide keys through record IDs

A key word can hold a 32-bit record ID. The full
key lives in a record array written in an earlier dispatch and not changed
while the table is in use. An inserter claims an empty entry with its record
ID. When the compare-and-exchange finds another record ID, it compares the
full keys of the two records. This gives exact multi-word keys, such as an
edge stored as two vertex IDs, using only 32-bit atomics. Fingerprints (as in
HierarchicalKV) can skip most full-key comparisons, but cannot replace them.

## Bucketed cuckoo hashing

For tables built once and queried at high load, compare the designs in
[BGHT](https://github.com/owensgroup/BGHT) and
[CUDPP](https://github.com/cudpp/cudpp) (Alcantara et al.).

- Buckets with a fixed slot count chosen independently of subgroup width. Each key
  has two or three candidate buckets, from separately seeded hashes.
- Each slot holds one atomic `u32`: the key, or a record ID. Values live in
  records that never move, so moving an entry is one atomic word and callers
  can keep a record ID across moves.
- Input keys must be unique; remove duplicates first.

Build in a separate dispatch with no queries, erases or record reuse.

1. An invocation claims an empty slot in one of its candidate buckets with
   compare-and-exchange.
2. If all its buckets are full, it swaps its key with a victim’s key using
   `atomicExchange`, then goes on to insert the victim. No invocation waits on
   another.
3. Each eviction chain has a length limit. A key still unplaced at the limit
   goes into a fixed-size overflow area for a repair dispatch. If the
   overflow area fills, the host rebuilds with more capacity or new seeds,
   which needs the original input kept or the records left intact.

Queries start only after a dispatch boundary and a successful build. If the
overflow area is kept, queries search it too.

Test wide keys that share a fingerprint, eviction chains that reach the
limit, overflow recovery and lookups after a rebuild. Compare results
with a CPU map and measure successful and unsuccessful probes separately.

# Histograms without atomics

On the Apple M1 Max, counting in chunks took 2–160 times as long as
atomic updates. Comparing every pair of keys also lost to atomics.
Both methods assign slots in round and lane order.

The [benchmark](histogram_bench/) from 7 December 2026 uses the histogram
API from that experiment.

## Methods

Each round stages one item per lane in plain workgroup memory.
The [prototypes](histogram_bench/plain.wesl) count the staged items in two ways.

- **Pairs** compares each lane’s bin with every staged bin.
- **Chunks** divides the workgroup into groups of one lane per bin.
  Each group counts its own items, then the bin owners scan the counts.
  This requires at least as many lanes as bins.

## Why the atomic-free histogram lost

Step counts per round (about `bins + WORKGROUP_SIZE / bins` for chunks)
suggested it could compete for small bin counts. They measure the longest
lane's latency, but with thousands of workgroups in flight the GPU is limited
by total work. An atomic add is one operation per item; the prototypes do
`bins` to `WORKGROUP_SIZE` compares per item. Barriers were not the cost: 32
rounds of one exchange and 4 barriers added only 10 to 35 µs per dispatch.
Disabling Naga's index clamping and loop-bounding counters saved about 30% on
the prototypes and did not change the conclusion.

## Measurements

Apple M1 Max, Metal, WESL `subgroups` off, Naga's default runtime checks.
Wall-clock time around each submission, median of 9 interleaved samples. Each
sample repeats the dispatch until it takes at least 40 ms, up to 4096
dispatches, so the fastest one-round kernels took about 20 ms per sample. 2048
workgroups per dispatch. Times are microseconds per
dispatch with a baseline kernel (same key loads, no histogram) subtracted.
Ratios with uniform keys move between runs because the atomic times are small;
the times in microseconds are steadier.

### Histogram, 32 rounds per workgroup

| Workgroup | Bins | Phases | Keys | Atomic | Chunks | Pairs |
|---|---|---|---|---|---|---|
| 64 | 16 | count | uniform | 15 | 696 | 2818 |
| 64 | 16 | count | one bin | 62 | 699 | 2834 |
| 64 | 16 | count + claim | uniform | 38 | 2002 | 5756 |
| 64 | 256 | count | uniform | 190 | – | 3086 |
| 256 | 16 | count | uniform | 19 | 2129 | 28306 |
| 256 | 16 | count | one bin | 255 | 2130 | 27661 |
| 256 | 16 | count + claim | one bin | 475 | 6262 | 55321 |
| 256 | 256 | count | uniform | 322 | 24553 | 27815 |
| 256 | 256 | count + claim | uniform | 393 | 62510 | 55477 |

### Histogram, 1 round per workgroup (the one-shot `histogram`), 16 bins

| Workgroup | Phases | Atomic | Chunks | Pairs |
|---|---|---|---|---|
| 32 | count | 13 | 26 | 51 |
| 32 | count + claim | 14 | 49 | 90 |
| 64 | count | 14 | 38 | 109 |
| 64 | count + claim | 16 | 77 | 195 |
| 256 | count | 30 | 103 | 883 |
| 256 | count + claim | 35 | 222 | 1749 |

### Plain and atomic words for other users, 32 rounds per workgroup

| Pattern | Workgroup | Plain words | Atomic words | `vec4<u32>` array |
|---|---|---|---|---|
| Scan (load, barrier, store per step) | 64 | 297 | 299 | – |
| | 256 | 1094 | 1158 | – |
| All-pairs read | 64 | 1912 | 1911 | – |
| | 256 | 23330 | 23151 | – |
| Four-word exchange, 8 per round | 64 | 461 | 498 | 396 |
| | 256 | 1772 | 1984 | 1517 |

Scalar patterns cost 0 to 6% more with atomic words. Four-word exchanges cost
8 to 12% more than with plain words, and 26 to 31% more than with a `vec4<u32>`
array; most of that gap comes from splitting vectors into words, which any
word-addressed buffer requires.

## Not covered

- Other GPUs and backends. Naga emits different code for atomic loads and
  stores on DX12 and Vulkan; check those before relying on the access figures.
- The subgroup path of `histogram_finish`, and a subgroup ballot path for the
  atomic-free histogram (bins matched with one ballot per key bit). The work
  per item decided the result.

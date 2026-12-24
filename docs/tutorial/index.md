# Tutorials

## Choose a GPU plan

Import plans from `nibe_gpu::plan` in Rust or `nibe_gpu` in TypeScript.
Each plan gives you buffer sizes, uniform bytes and dispatch grids.
Choose based on your input and the result the next pass needs.

| What you have | What you need | Plan |
| --- | --- | --- |
| Counts | Start or end of each range | [`ScanPlan`](scan.md) |
| Selection flags | A stable list of matching IDs | [`CompactPlan`](compact.md) |
| Unordered keys | A stable permutation | [`SortPlan`](sort.md) |
| Scalar values | One sum, bounds or winning item | [`ReducePlan`](reduce.md) |
| Dense unsigned IDs | Counts and an offset table | [`HistogramPlan`](histogram.md) |
| Adjacent equal keys | Unique keys, lengths or IDs | [`RunLengthPlan`](runs.md) |
| Adjacent equal keys and payloads | One aggregate per run | [`ReduceByKeyPlan`](by_key.md) |
| Rows defined by offsets | One result per row or a prefix per item | [`SegmentPlan`](segments.md) |
| Rows defined by offsets | A permutation within each row | [`SegmentSortPlan`](segment_sort.md) |

For example, to find the highest sample in each occupied cell, sort
by cell ID and give the permutation to an indexed `ReduceByKeyPlan`
with `ArgMax` in Rust or `"argMax"` in TypeScript. Its source indices
address the original samples.
For dense IDs where empty cells matter, a histogram includes a count
for every cell. Group the samples in bin order before applying its
offsets to a segmented operation.

For a single workgroup, [load, store and exchange](exchange.md) moves
several items per lane without a host plan.

## Worked examples

- [Blur an image or volume](texture_filtering.md) — Bind your own textures,
  run one pass per axis and choose how to handle the edges.
- [BVH (Bounding Volume Hierarchy)](bvh.md) — Pick the closest triangle
  under the mouse, then build the tree on the GPU and reuse it for
  overlap and nearest-object queries.
- [Device-wide prefix sums](scan.md) — Give each input a range of output
  slots and compact variable-length records in their original order.
- [Device-wide reductions](reduce.md) — Find bounds, a sum or the first extremum.
- [Run-length encoding and unique](runs.md) — Group equal adjacent keys
  and recover their original rows.
- [Segmented reductions and scans](segments.md) — Reduce or scan individual rows of a flat array.
- [Device-wide histogram](histogram.md) — Count bin IDs and find their ranges.
- [Reduce by key](by_key.md) — Combine values for adjacent equal keys.
- [Cooperative load, store and exchange](exchange.md) — Move several items per lane.
- [Fourier transforms in one workgroup](fft.md) — Filter blocks of samples by frequency.
- [Segmented radix sort](segment_sort.md) — Stably sort IDs within rows.
- [Stream compaction](compact.md) — Select or partition a stream and
  launch the next pass without reading back the count.
- [Stable radix sort](sort.md) — Visit records in key order without moving them.

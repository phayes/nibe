# Tutorials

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
- [Segmented radix sort](segment_sort.md) — Stably sort IDs within rows.
- [Stream compaction](compact.md) — Select or partition a stream and
  launch the next pass without reading back the count.
- [Stable radix sort](sort.md) — Visit records in key order without moving them.

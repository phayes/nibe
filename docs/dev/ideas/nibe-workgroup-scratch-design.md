# Workgroup scratch analysis

## Host-side lifetime checks

Calculate the peak [scratch capacity](../../workgroup.md#how-nibe-uses-scratch-memory)
for one entry point. Report ordinary and atomic storage separately.

1. Link with the application's feature flags, workgroup dimensions and
   pipeline overrides. Follow only calls reachable from the entry point.
2. Match the linked names to contracts for allocation, borrowing and
   release. Track live handles through nested calls. Flag stale handles,
   overlapping claims and out-of-order stack releases.
3. Compute peak usage in words. Include pool block rounding and gaps left
   by live blocks. Account for dedicated workgroup variables when checking
   the device's byte limit.
4. Return a formula for unknown sizes. Report unsupported control flow
   explicitly when no safe bound can be established.

For example, two sequential stack allocations of `256` and `n` words
need `max(256, n)` words if the first is released before the second.
If the second call runs while the first allocation is live, they need
`256 + n` words. Count nested calls only once.

Test both lifetimes, conditional imports, multiple entry points, unresolved
runtime bounds and entry points that need no scratch.

## Sort memory variants

Benchmark a stable sort that uses extra scratch to reduce synchronization
against [`sort_rank`](../../lib/collectives.md#sort_rank). Measure throughput
and peak storage with live pool allocations at 128 and 256 lanes. Keep the
one-word-per-lane default.

For workloads that allow equal keys to change order, compare an in-place
bitonic sort for packed keys, top-k selection and merging sorted runs.

## Vector reductions

Measure whether publishing the final vector with one `workgroupUniformLoad`
saves time over loading each word separately. Check one-lane workgroups
and single subgroups where the leader may differ from lane zero.

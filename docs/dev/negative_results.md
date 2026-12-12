# Negative results

## Workgroup sorting

- Processing several keys per invocation saved too little time to justify
  the extra workgroup memory.
- On the M1 Max, one four-bit pass with `subgroupBallot` cost about as much
  as four one-bit passes. Exchanging the key and original index together
  was slower than exchanging them separately.
- For 4.2 million keys in 64-key rows on the M1 Max, the median dispatch
  time for [`sort_segment`](../lib/collectives.md#sort_segment) was 2.37 ms
  at 64 lanes and 7.98 ms at 128 lanes. MOPMesh’s 64-lane kernel took 1.82 ms.

## Other workgroup algorithms

- [Sharing scratch between two reduction trees](ideas/failed/two-tree-reduction/README.md)
  for `vec3f` minima and maxima removed 12–28% of the barriers without a
  reliable speedup on the M1 Max.
- [Histograms without atomics](ideas/failed/atomic-free-histogram/README.md)
  took 2–160 times as long as the atomic version on the M1 Max when counting
  in chunks. Pairwise comparisons also lost to atomics.

## GPU tests in CI

- Running the full `niffer test` suite on lavapipe took too long for CI.

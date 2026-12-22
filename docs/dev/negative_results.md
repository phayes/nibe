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

## Workgroup Fourier transforms

These alternatives to [`collectives::fft`](../lib/collectives.md#module-collectivesfft)
were timed on the M1 Max at 256 to 1024 points in full-size transforms, and
at 64 points in batches. Each run did one or 16 forward and inverse pairs.

- Exchanging real and imaginary parts together needs 32 bytes of scratch per
  lane instead of 16. It was 7–25% slower with one pair and at most 10%
  faster with 16.
- Writing the imaginary parts into the words a lane has just read saves one
  of the four barriers per exchange. It was up to 8% slower.
- Evaluating the second and third twiddle factors directly, instead of
  multiplying up from the first, cut the root-mean-square error on random
  input by about 30% but took 17–26% longer. Evaluating only the second took 2–16% longer.

## GPU tests in CI

- Running the full `niffer test` suite on lavapipe took too long for CI.

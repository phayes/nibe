# Sorting rows longer than the workgroup

MOPMesh adoption item F. Status: implemented as
`collectives::sort::sort_segment_u32`, behind the
`unrestricted_pointer_parameters` flag.

## Decision

- **The existing sort functions couldn't be extended; this is a new
  function.**
  - `sort_rank_u32`, `sort_rank_bits_u32`, `count_sort_rank_u32`,
    `count_bucket_rank_u32` and `bucket_rank` take one key per lane and return
    one rank per lane.
  - A single scalar rank can't describe a lane's share of a row longer than
    the workgroup.
  - Calling them once per tile gives ranks within each tile, not within the
    row.
- **It isn't a device-wide sort.** One workgroup sorts one row in storage, as
  MOPMesh's `sort_rows` does.
- **The existing functions are unchanged.**
  - The new function reuses the private counting helper,
    `count_lanes_before_scratch`, without modifying it.
  - The generated `sort.wesl` diff adds code only.
- **Algorithm.**
  - Sort each tile of `WORKGROUP_SIZE` keys in place in `src` by stable
    counting.
  - Place each key in `dst` at its position within its own tile, plus a binary
    search count for every other sorted tile. Equal keys from earlier tiles
    count as before it.
  - A row that fits one tile goes straight to `dst`.
  - It borrows only `WORKGROUP_SIZE` ordinary scratch words, independent of
    row length.

## The consumer

MOPMesh `runtime_shaders/build_patch_rows.wesl`, `sort_rows`:

- One workgroup per row, at `@workgroup_size(64)`.
- Distinct `u32` element IDs, read from the `unsorted` buffer (discardable
  scratch) and written to the separate `grouped` buffer.
- Rows hold a patch's faces, edges or vertices, including the ribbon. At
  patch size 512 the baseline report gives 1.31 to 1.38 faces held per face,
  so face rows reach about 670 and edge rows about 1,000.

## Results

Apple M1 Max, Metal, `sort_bench`.

- **What a figure is.** Wall-clock time from submit to completion of one
  dispatch, in milliseconds: the median of 15 single-dispatch samples.
- **Size.** About 8.2 M keys per dispatch (4.2 M for rows of 64).
- **Input.** Every dispatch starts from the same shuffled input, restored
  outside the timing. `sort_segment_u32` leaves `src` reordered, so without
  this, later dispatches would see presorted runs.
- **Ratio.** Time relative to MOPMesh's kernel.

The MOPMesh kernel is an adapted copy of its `sort_rows`, with row bounds read
from an offsets buffer. The rows are synthetic: distinct IDs in random order,
with lengths drawn around the face, edge and vertex row sizes above. MOPMesh's
own build hasn't been measured with the new function.

| Rows | MOPMesh `sort_rows` (64 lanes) | `sort_segment_u32` (64 lanes) | `sort_segment_u32` (128 lanes) |
| --- | ---: | ---: | ---: |
| MOPMesh mix (about 670 mean, 12,300 rows) | 41.0 | 11.4 (0.28x) | 12.0 (0.29x) |
| 64 | 1.82 | 2.37 (1.30x) | 7.98 (4.39x) |
| 128 | 6.32 | 5.75 (0.91x) | 8.47 (1.34x) |
| 256 | 12.1 | 6.02 (0.50x) | 8.58 (0.71x) |
| 512 | 25.6 | 8.11 (0.32x) | 9.62 (0.38x) |
| 1024 | 48.2 | 15.0 (0.31x) | 21.0 (0.44x) |
| 2048 | 118 | 27.5 (0.23x) | 23.9 (0.20x) |
| 4096 | 269 | 51.2 (0.19x) | 32.7 (0.12x) |

A second run matched within a few percent, except rows of 1024 at 128 lanes:
12.1 ms (0.25x) against 21.0 ms here. Treat that cell as noisy.

- **On the MOPMesh-like mix**, `sort_segment_u32` at 64 lanes takes 28% of the
  time, about 3.6x faster.
  - At 2.1 M faces and patch size 512, MOPMesh's whole GPU build takes 146 ms
    on the grid (baseline report, patch size table).
  - The 41 ms baseline suggests `sort_rows` is roughly a quarter of that build.
    This is an estimate from synthetic rows, not a profile.
- **Rows of one tile are 30% slower.** The scratch acquire and release and the
  storage barriers cost more than MOPMesh's dedicated 64-word workgroup array.
- **Choosing a workgroup size.** Use 64 lanes until rows reach about 1,000
  keys. 128 lanes wins from about 2,000 keys. A workgroup wider than the row
  wastes lanes: 4.4x slower on rows of 64.
- **Time per key grows about linearly with the number of tiles.** At 64
  lanes and the same key count, it rises about 6x from 8 tiles (512 keys) to
  64 tiles (4,096 keys). It still beats counting by about 5x at 64 tiles.
- **Merge rounds were not benchmarked.** They would scale better with the tile
  count. They're the follow-up if rows grow well past MOPMesh's sizes.

These are timings on one adapter; recheck on others before relying on the
crossover points. To rerun, copy `sort_bench/` to `examples/sort_bench/` and
run `cargo run --release --example sort_bench`.

## Prior art

- **CUB `BlockMergeSort`** is the closest analogue: a block of threads sorts
  `ItemsPerThread × BLOCK_THREADS` keys, for example 512 keys on 128 threads.
  `Sort` isn't stable; `StableSort` is.
  [API](https://nvidia.github.io/cccl/unstable/cub/api/classcub_1_1BlockMergeSort.html)
- **ModernGPU block sort.**
  - Each thread sorts its items in registers by odd-even transposition.
  - The block then merges in `log2(threads)` rounds through shared memory,
    with merge-path partitioning.
  - Global passes merge tiles pairwise, alternating between two buffers.

  [mergesort](https://moderngpu.github.io/mergesort.html)
- **Segmented sorts.**
  - CUB `DeviceSegmentedSort` groups segments by size: sub-warp merge sort for
    small and medium segments, radix sort for large ones.
    [API](https://nvidia.github.io/cccl/unstable/cub/api/structcub_1_1DeviceSegmentedSort.html),
    [design issue](https://github.com/NVIDIA/cub/issues/357)
  - ModernGPU `segsort` sends every segment through one block sort plus merge
    path. [segsort](https://moderngpu.github.io/segsort.html)
  - bb_segsort (Hou et al., ICS 2017) picks a kernel per length bin and uses
    unstable sorting networks.
    [code](https://github.com/Funatiq/bb_segsort),
    [paper](https://synergy.cs.vt.edu/pubs/papers/hou-fast-segment-ics17.pdf)
- **Merge path.** Green, McColl and Bader, "GPU Merge Path" (2012).
  [Visual explanation](https://arxiv.org/pdf/1406.2628)

### Where it departs from prior art

These libraries merge in pairwise rounds because they sort thousands to
millions of keys per block or device.

- **Searching every other tile instead of merging.** It replaces
  `log2(tiles)` merge rounds with one pass and no intermediate buffer. Its
  search work grows with the square of the tile count. At MOPMesh's 6 to 16
  tiles it is 3x to 3.6x faster than counting; it hasn't been compared with
  merge rounds.
- **No register sorting of several items per thread.** That needs a
  compile-time item count, and row lengths here are runtime values.

## Candidates considered

These are operation counts per lane, not timings, for `(n, W)` = (512, 64),
(512, 128), (1024, 64) and (1024, 128).

| Candidate | Tile work | Cross-tile work | Storage | Stable |
| --- | --- | --- | --- | --- |
| MOPMesh counting | – | 4096, 2048, 16384, 8192 comparisons | one W-word tile | only with distinct keys |
| **Tile sort, then search (chosen)** | 512, 512, 1024, 1024 key visits | 392, 96, 1680, 448 search probes | W scratch words | yes |
| Tile sort, then merge rounds | same | 24, 8, 64, 24 outputs plus partition searches | two n-word buffers | yes |
| Block radix, several items per lane | – | eight 4-bit passes | n + 16W workgroup words | needs stable digit ranks |
| Bitonic network | – | 180, 90, 440, 220 comparators | padded n words | no |

The full-width radix ranks would make a poor tile sorter: about 1,000 barriers
per tile without subgroups, where counting needs a handful.

## Not done

- **A key-value variant.** MOPMesh's IDs are the payload. A pair sort would
  carry a payload through the tile permutation and the final scatter, using the
  same placement rule.
- **A variant that leaves `src` unchanged.** It would need a third buffer, or
  the row staged in scratch.
- **Merge rounds**, if rows grow well past MOPMesh's sizes.
- **Stability.** Equal keys keep their tile order, but key-only output can't
  show it, so the contract doesn't promise stability and no test checks it.
- **Tests beyond Naga.** Validation through Tint, and GPU runs on backends
  other than Metal, are still to do.

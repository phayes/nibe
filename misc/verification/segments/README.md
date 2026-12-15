# Timing segmented operations

From the repository root, compare a generated baseline with the current
shaders. This standalone crate uses the wgpu fork with unrestricted pointer
support so the main workspace can keep its normal dependencies.

```sh
tmp=$(mktemp -d)
git archive da8a795f shaders | tar -x -C "$tmp"
cargo run --release --locked --manifest-path misc/verification/segments/Cargo.toml \
  --target-dir target/row-timing -- "$tmp/shaders" shaders
```

Set `LANES=128` to change the workgroup width from 64. Set `OP` to
`reduce`, `scan` or `sort` to run just that operation. `SORT_BITS`
selects 1–32 low bits for the sort (default 32). `SHAPES` accepts a
comma-separated list of shape names. For example, prefix the command
with `OP=sort LANES=256 SORT_BITS=8 SHAPES=medium,rows512` to exercise
two different sorting strategies. With multiple
directories, the first uses one workgroup per row. All others (or a
single directory) use the current Rust plan. Use compatible uniform
layouts and consumer fixtures. The cases fit in one grid dimension.

Each output line gives the width, subgroup flag, operation, shape and
median microseconds per dispatch for each directory in order. The harness
warms up twice, checks the entire result against a CPU reference, then
rotates submission order over seven samples. It measures wall time from
queue submission to GPU completion, amortized over 12 dispatches (three
for sort). Compilation, encoding, transfer and validation are outside
the timed region. Expect noise from system load and power management.

## Apple M1 Max, Metal, 64 lanes, subgroups disabled

Times in microseconds, baseline → tuned. Inputs are small integral
values for f32 sum and u32 inclusive scan. Each of the first four cases
starts with 32,768 rows cycling through lengths 0 to 8.

| Shape | Replacement rows or uniform size | Sum | Scan |
|---|---|---:|---:|
| short | none | 417 → 82 | 397 → 71 |
| mixed | every 256th row has 1,024 items | 317 → 88 | 358 → 100 |
| skew | one row has 131,072 items | 890 → 276 | 5,325 → 889 |
| cluster | eight adjacent rows have 16,384 items each | 317 → 83 | 738 → 192 |
| medium | 8,192 × 32 | 96 → 105 | 102 → 113 |
| wide | 2,048 × 128 | 45 → 46 | 58 → 52 |
| long | 64 × 4,096 | 43 → 31 | 190 → 76 |

The schedule targets uneven rows. Uniform 32-item rows stay on the full
grid and paid about 10% here. One long row still uses only one workgroup.
Retest on the target device and distribution before choosing a width.

For related designs, see the [CSR-Adaptive analysis of irregular
rows](https://www.computermachines.org/joe/publications/pdfs/hipc2015_spmv.pdf)
and [CUB BlockScan's consecutive items per thread](https://github.com/NVIDIA/cub/blob/main/cub/block/block_scan.cuh).
Nibe locates long rows from the original offsets, and scans variable-length
slices without a separate preprocessing dispatch.

## Segmented index sort

Same adapter, width and mode. The sort generates absolute IDs for one
32-bit unsigned column. The keys repeat every 4,093 positions, so the
skew and cluster cases also check stable ties across lane boundaries.

| Shape | Baseline (µs) | Tuned (µs) |
|---|---:|---:|
| short | 7,643 | 237 |
| mixed | 8,357 | 803 |
| skew | 92,753 | 21,669 |
| cluster | 9,765 | 2,664 |
| medium | 2,202 | 334 |
| wide | 830 | 294 |
| rows256 (1,024 × 256) | 866 | 541 |
| rows512 (512 × 512) | 1,830 | 1,035 |
| rows1024 (256 × 1,024) | 2,537 | 897 |
| long | 3,032 | 995 |

### Choosing the workgroup width

We also tested the five uniform shapes from 32 through 1,024 items with
8, 12 and 32 key bits, at 8, 16, 64, 128 and 256 lanes. Selected results
in microseconds without subgroups include cases where tuning cost time.

| Lanes | Key bits | Items per row | Baseline → tuned |
|---:|---:|---:|---:|
| 8 | 8 | 128 | 664 → 428 |
| 16 | 12 | 256 | 1,683 → 560 |
| 64 | 8 | 256 | 267 → 236 |
| 64 | 12 | 512 | 671 → 499 |
| 128 | 8 | 256 | 290 → 371 |
| 128 | 32 | 512 | 947 → 686 |
| 256 | 12 | 1,024 | 409 → 558 |
| 256 | 32 | 1,024 | 971 → 1,697 |

Start with 64 lanes on this adapter. More lanes can reduce the work per
lane enough to change algorithms. For instance, a 1,024-item row at
256 lanes uses two-bit digits, just above the packed-count limit. At
64 lanes it uses four-bit digits. Benchmark your own distribution.
These wall times include run-to-run variability.

[CUB DeviceSegmentedSort](https://nvidia.github.io/cccl/unstable/cub/api/structcub_1_1DeviceSegmentedSort.html)
also specializes the algorithm by segment size. Nibe uses one dispatch
per key column with no separate segment list. These measurements cover
the generated-ID case. Sorting an existing permutation adds indirect
reads, and narrow keys can select a different algorithm.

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
`reduce`, `scan` or `sort` to run just that operation. With multiple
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

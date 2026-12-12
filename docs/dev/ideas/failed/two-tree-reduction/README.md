# Sharing scratch between two reduction trees

On the Apple M1 Max, computing `vec3f` minima and maxima in two trees
with one scratch allocation removed 12–28% of the barriers. Timings ranged
from 6% faster to 6% slower than separate calls, close to run-to-run noise.
Combining the operations in a single tree saved up to 38%.

The [benchmark](reduce_bench/) from 9 December 2026 includes both versions
and the controls. It uses the scratch API from that experiment.

## Options measured

Prototypes are in [`fused.wesl`](reduce_bench/fused.wesl), modelled on the
`reduce_*_scratch` bodies in `src/shaders/collectives/reduce.wesl.j2`. Every
prototype keeps the library's pairing (slot `lane` takes slot
`lane + remaining`), its two subgroup paths (one slot per subgroup up to 128
lanes; every subgroup combining all partials above 128) and its subgroup
built-ins, and returns its result through `workgroupUniformLoad`.

- **`f32` range**: `reduce_min_f32` + `reduce_max_f32` (separate);
  `reduce_min_max_f32` (fused, 2 words per slot);
  `reduce_min_vec2f(vec2f(v, -v))` with the maximum read as `-r.y` (vec2,
  existing code).
- **`vec3f` bounds**: `reduce_min_vec3f` + `reduce_max_vec3f` (separate);
  `reduce_min_max_vec3f_two_trees` (one acquire of 4 words per lane, then a
  copy of the library's min tree and of its max tree, then one release);
  `reduce_min_max_vec3f` (fused, 6 words per slot, tight stride).
- **Sum and count**: `reduce_sum_f32` + `reduce_sum_u32` (separate);
  `reduce_sum_count_f32` (fused; slot words are the `f32` sum and the `u32`
  count).

The two-tree arm copies the library's `reduce_min_vec3f_scratch` and
`reduce_max_vec3f_scratch` bodies, because WESL rejects importing those
package-visible functions from another package.

## Barrier counts

Counted from the code in `fused.wesl` and the generated
`shaders/collectives/reduce.wesl`, per call of the arm (both calls for
separate arms). Columns:

- *Acquire*: `scratch_acquire` is one `workgroupBarrier` and one
  `workgroupUniformLoad`, counted here as 2.
- *Tree*: `workgroupBarrier` calls in the reduction body: the barrier after
  storing contributions, the barriers between tree rounds (none after the
  last), the barrier after the subgroup partials (above 128 lanes), and the
  trailing barrier that protects the region before reuse.
- *Uniform loads*: `workgroupUniformLoad` in the body: the subgroup count (up
  to 128 lanes with subgroups) plus one per result word (one in all, through a
  padded workgroup variable, above 128 lanes).
- *Release*: `scratch_release`, 2 barriers.
- *WGSL total*: the sum, counting each uniform load as one barrier.
- *Metal*: barriers in Naga's Metal output, where every uniform load
  (including the acquire's) becomes a barrier, a load and another barrier.
  The Metal compiler may merge adjacent barriers; this was not inspected.

At 64 lanes with subgroups the tree has at most one round (2 subgroups with
the 32-lane subgroups the template's comments report for the M1 Max; the
harness did not record the size), so no barrier falls between rounds. Without subgroups the tree has
`ceil(log2(lanes))` rounds: 6 at 64 lanes, 8 at 256.

| Setting | Arm | Acquire | Tree | Uniform loads | Release | WGSL total | Metal |
|---|---|---|---|---|---|---|---|
| no subgroups, 64 | f32 separate | 4 | 14 | 2 | 4 | 24 | 28 |
| | f32 fused | 2 | 7 | 2 | 2 | 13 | 16 |
| | f32 vec2 | 2 | 7 | 2 | 2 | 13 | 16 |
| | vec3 separate | 4 | 14 | 6 | 4 | 28 | 36 |
| | vec3 two trees | 2 | 14 | 6 | 2 | 24 | 31 |
| | vec3 fused | 2 | 7 | 6 | 2 | 17 | 24 |
| | sum+count separate | 4 | 14 | 2 | 4 | 24 | 28 |
| | sum+count fused | 2 | 7 | 2 | 2 | 13 | 16 |
| no subgroups, 256 | f32 separate | 4 | 18 | 2 | 4 | 28 | 32 |
| | f32 fused | 2 | 9 | 2 | 2 | 15 | 18 |
| | f32 vec2 | 2 | 9 | 2 | 2 | 15 | 18 |
| | vec3 separate | 4 | 18 | 6 | 4 | 32 | 40 |
| | vec3 two trees | 2 | 18 | 6 | 2 | 28 | 35 |
| | vec3 fused | 2 | 9 | 6 | 2 | 19 | 26 |
| | sum+count separate | 4 | 18 | 2 | 4 | 28 | 32 |
| | sum+count fused | 2 | 9 | 2 | 2 | 15 | 18 |
| subgroups, 64 | f32 separate | 4 | 2 | 4 | 4 | 14 | 20 |
| | f32 fused | 2 | 1 | 3 | 2 | 8 | 12 |
| | f32 vec2 | 2 | 1 | 3 | 2 | 8 | 12 |
| | vec3 separate | 4 | 2 | 8 | 4 | 18 | 28 |
| | vec3 two trees | 2 | 2 | 8 | 2 | 14 | 23 |
| | vec3 fused | 2 | 1 | 7 | 2 | 12 | 20 |
| | sum+count separate | 4 | 2 | 4 | 4 | 14 | 20 |
| | sum+count fused | 2 | 1 | 3 | 2 | 8 | 12 |
| subgroups, 256 | f32 separate | 4 | 4 | 2 | 4 | 14 | 18 |
| | f32 fused | 2 | 2 | 1 | 2 | 7 | 9 |
| | f32 vec2 | 2 | 2 | 1 | 2 | 7 | 9 |
| | vec3 separate | 4 | 4 | 2 | 4 | 14 | 18 |
| | vec3 two trees | 2 | 4 | 2 | 2 | 10 | 13 |
| | vec3 fused | 2 | 2 | 1 | 2 | 7 | 9 |
| | sum+count separate | 4 | 4 | 2 | 4 | 14 | 18 |
| | sum+count fused | 2 | 2 | 1 | 2 | 7 | 9 |

The vec2 arm has the same counts as the fused `f32` tree, so its 3–13% gap
comes from its 4-word stride (twice the scratch traffic, including padding
words) and its larger scratch array.

## Scratch and workgroup variables

| Form | Free scratch words | Workgroup variables with `subgroups` |
|---|---|---|
| `reduce_min_max_f32` | `2 * WORKGROUP_SIZE` | a `u32` count and a `vec4<u32>` result (16 bytes each toward the limit) |
| `reduce_sum_count_f32` | `2 * WORKGROUP_SIZE` | the same two |
| `reduce_min_max_vec3f`, fused | `6 * WORKGROUP_SIZE`; needs `SCRATCH_SIZE` raised from its default `4 * WORKGROUP_SIZE` | the `u32` count and an `array<vec4<u32>, 2>` result (32 bytes) |
| `reduce_min_max_vec3f`, two trees | `4 * WORKGROUP_SIZE` | the `u32` count and the `vec4<u32>` result |
| separate library calls | `WORKGROUP_SIZE` (scalars) or `4 * WORKGROUP_SIZE` (vectors), one region at a time | the library's count plus a `u32` or `vec4<u32>` result |

The prototypes use their own variables (`fused_count`, `fused_result`,
`fused_wide_result`). A library version generated beside the existing
functions could share `subgroup_count` and `subgroup_vector_result`, and would
add only the 32-byte six-word variable. The tight 6-word stride stores into
an `array<u32>`, so the Apple two-word `vec2` exchange defect does not apply.

## Do the results match the separate calls?

Yes, on every size and setting checked:

- Minima, maxima and counts equal a CPU reference exactly, in every lane, for
  all arms, including the vec2 arm. The test data has no zeros or NaN, so
  this says nothing about signed zeros.
- The fused `f32` sum is bit-identical to `reduce_sum_f32` in the same
  dispatch, in both settings. Without subgroups both also equal a CPU replay
  of the library's tree. The check is not vacuous: the data has magnitudes
  from 2^-24 to 2^25, and a left-to-right sum differs from the library's
  result for some rounds.
- Integer results are therefore bit-identical, and float results are
  combined in the same order, as the fused trees use the same pairing and the
  same subgroup built-ins component by component.
- The checker rejects a fused sum one ulp off, a count off by one, and one
  flipped bit in a fused `vec3f` maximum.

Checked sizes: 1, 31, 64, 100, 128, 129, 256 and 1024 lanes, 4 workgroups of
3 rounds each, with `subgroups` off and on (the adapter supports subgroups,
sizes 4 to 64). Sizes 31, 100 and 129 leave an unpaired slot; 128 and 129 sit
on either side of the subgroup path switch.

**Sign of zero (vec2 arm).** `reduce_min_vec2f(vec2f(v, -v))` returns the
maximum as `-r.y`. Negation is exact, but WGSL leaves `min(-0.0, 0.0)`
implementation-defined, so with mixed-sign zeros the sign of a zero maximum
may differ from `reduce_max_f32`'s. NaN inputs are outside both contracts.

**Uniformity.** The harness's `uniform_gate` entry point gates further
collectives on each fused result. Tint (`tint --format wgsl`) accepts both
linked modules (`subgroups` off, and on with `enable subgroups;` added). As a
control, Tint rejects the module when one gate is replaced by a per-lane value
(`'workgroupBarrier' must only be called from uniform control flow`).

## Measurements

Apple M1 Max, Metal, Naga's default runtime checks, on AC power (checked with
`pmset -g batt` before each run). Method as in the [histogram experiment](../atomic-free-histogram/README.md).
wall-clock time around each submission, median of 9 interleaved samples, each
sample repeating the dispatch until it takes at least 40 ms (up to 4096
dispatches), 2048 workgroups per dispatch, 16 blocks of input reused across
workgroups. Each family has its own baseline kernel with the same input loads
and output write and no reduction (5–15 µs at one round, 40–220 µs at 32
rounds); the tables show microseconds per dispatch with that baseline
subtracted, as run 1 / run 2. Percentages compare with the separate calls in
the same run.

"@6" marks arms run with `SCRATCH_SIZE = 6 * WORKGROUP_SIZE`; the fused
`vec3f` tree always needs it, and the separate and two-tree arms were also
run that way to isolate the cost of the larger array. All other arms use the
default `4 * WORKGROUP_SIZE`.

Within a run, the 9 samples of an arm typically span 2–10% of the median.
Between runs, medians moved by up to 7% (run 2 without subgroups at 32 rounds
was slower across the board, including the baselines) and by up to 13% in the
noisiest case (subgroups, 256 lanes, one round, in run 2).

### `subgroups` off

| Lanes | Rounds | f32 separate | f32 fused | f32 vec2 |
|---|---|---|---|---|
| 64 | 1 | 28.6 / 28.3 | 18.3 / 17.8 (−36% / −37%) | 20.3 / 20.0 (−29% / −29%) |
| 256 | 1 | 130 / 132 | 89 / 88 (−32% / −33%) | 95 / 95 (−27% / −28%) |
| 64 | 32 | 621 / 659 | 343 / 359 (−45% / −45%) | 375 / 396 (−40% / −40%) |
| 256 | 32 | 2635 / 2834 | 1415 / 1492 (−46% / −47%) | 1552 / 1634 (−41% / −42%) |

| Lanes | Rounds | vec3 separate | separate @6 | two trees | two trees @6 | fused @6 |
|---|---|---|---|---|---|---|
| 64 | 1 | 34.3 / 33.3 | 36.3 / 35.8 | 32.8 / 32.2 (−4% / −3%) | 35.1 / 34.3 | 27.7 / 27.1 (−19% / −19%) |
| 256 | 1 | 175 / 174 | 182 / 182 | 170 / 169 (−3% / −3%) | 177 / 177 | 149 / 148 (−15% / −15%) |
| 64 | 32 | 812 / 851 | 819 / 840 | 795 / 804 (−2% / −6%) | 759 / 798 | 530 / 546 (−35% / −36%) |
| 256 | 32 | 3401 / 3611 | 3395 / 3610 | 3437 / 3657 (+1% / +1%) | 3421 / 3656 | 2120 / 2235 (−38% / −38%) |

| Lanes | Rounds | sum+count separate | sum+count fused |
|---|---|---|---|
| 64 | 1 | 28.2 / 28.0 | 19.7 / 19.5 (−30% / −30%) |
| 256 | 1 | 129 / 131 | 94 / 93 (−27% / −29%) |
| 64 | 32 | 632 / 663 | 390 / 411 (−38% / −38%) |
| 256 | 32 | 2640 / 2767 | 1575 / 1637 (−40% / −41%) |

### `subgroups` on

| Lanes | Rounds | f32 separate | f32 fused | f32 vec2 |
|---|---|---|---|---|
| 64 | 1 | 19.7 / 19.7 | 14.7 / 14.1 (−25% / −28%) | 16.1 / 16.3 (−18% / −17%) |
| 256 | 1 | 96.5 / 100.0 | 76.4 / 78.7 (−21% / −21%) | 81.3 / 90.9 (−16% / −9%) |
| 64 | 32 | 339 / 350 | 211 / 217 (−38% / −38%) | 220 / 226 (−35% / −36%) |
| 256 | 32 | 1484 / 1529 | 962 / 990 (−35% / −35%) | 997 / 1026 (−33% / −33%) |

| Lanes | Rounds | vec3 separate | separate @6 | two trees | two trees @6 | fused @6 |
|---|---|---|---|---|---|---|
| 64 | 1 | 27.3 / 27.8 | 29.0 / 29.6 | 25.9 / 26.3 (−5% / −5%) | 27.0 / 27.5 | 24.6 / 25.0 (−10% / −10%) |
| 256 | 1 | 134 / 141 | 141 / 156 | 130 / 149 (−3% / +6%) | 137 / 144 | 131 / 147 (−3% / +4%) |
| 64 | 32 | 498 / 511 | 498 / 513 | 496 / 504 (0% / −1%) | 499 / 504 | 372 / 382 (−25% / −25%) |
| 256 | 32 | 2348 / 2438 | 2352 / 2427 | 2260 / 2301 (−4% / −6%) | 2252 / 2364 | 1725 / 1778 (−27% / −27%) |

| Lanes | Rounds | sum+count separate | sum+count fused |
|---|---|---|---|
| 64 | 1 | 19.8 / 20.1 | 14.6 / 14.0 (−26% / −30%) |
| 256 | 1 | 97.8 / 98.3 | 77.3 / 79.1 (−21% / −20%) |
| 64 | 32 | 339 / 351 | 214 / 220 (−37% / −37%) |
| 256 | 32 | 1485 / 1520 | 952 / 979 (−36% / −36%) |

### Reading the results

- Fused one-tree forms win in every configuration but one: the `vec3f` fused
  tree with subgroups at 256 lanes and one round, where it, the two-tree arm
  and the separate calls are within that configuration's run-to-run noise.
  There the fused tree pays the larger scratch array (separate @6 is 5–11%
  slower than separate) and the above-128 path has few barriers to save.
- The larger scratch array costs about 2–8 µs per dispatch at one round (15 µs once)
  (separate vs separate @6) and nothing measurable at 32 rounds, where the
  reductions themselves dominate.
- The two-tree form saves one acquire and one release (4 WGSL barriers) out
  of 14–32. Its results range from 6% faster to 6% slower, at most comparable
  to the run-to-run spread, and it was slower than separate calls without
  subgroups at 256 lanes and 32 rounds in both runs. Its trees are hand
  copies built with small load and store helpers, so a few percent of
  code-generation difference is mixed into these figures.

## Not covered

- Other GPUs and backends. Barrier cost and Naga's lowering of
  `workgroupUniformLoad` differ on Vulkan and DX12.
- Scratch exhaustion: the prototypes take the same early return as the
  library, but no run exhausted the arena.
- A barrier-only control kernel, to split the cost of a tree pass between
  its barriers and its scratch traffic.
- A corruption test for the `f32` range family (the checker's rejection was
  tested on sums, counts and `vec3f` bounds; the range family uses the same
  comparison code).
- Inputs with signed zeros or NaN.
- Other types: integer min/max, `vec2`/`vec4` bounds, `i32`/`u32` sums beside
  counts, and fused forms with more than two slots per component.
- Whether the Metal compiler merges the adjacent barriers of consecutive
  uniform loads.

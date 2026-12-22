# Procgena porting plan

Nibe covers the six areas in the original survey of Procgena at `ef9ddbd`.
Procgena still uses its own shaders. Its pinned Naga needs
[storage pointer support](../workgroup.md#compiler-support) before it can
use Nibe’s device scans and sort.

## Device-wide algorithms

[Device scans](../tutorial/scan.md) cover both existing scan layouts.
Paths are relative to each generator's shader directory.

| Workload | Nibe support |
| --- | --- |
| Clump `scan.wesl` | `device::raw::scan` for scalar counts in an arena |
| Stone `scan.wesl` | `device::scan` for paired counts with separate workspace |
| Clump `sort.wesl` | [`device::raw::sort`](../tutorial/sort.md) with existing indices and a GPU count |

Both scans replace counts with offsets in place. The sort scans a histogram
of digit counts before scattering indices. The same scan serves all three.
Sorting lets callers prepare Morton-ordered items for
[building a BVH](../tutorial/bvh.md) entirely on the GPU.

Keep the generators, mesh editing passes, placement rules, buffer layouts
and Bevy integration in Procgena. Nibe supplies the reusable operations.

## Coverage on master

| Area | Nibe support |
| --- | --- |
| Terrain and material noise | [Noise](../lib/noise.md) with split coordinates, derivatives, fractal sums and domain warp |
| Planar geometry | [Geometry](../lib/geom.md) including exact integer grid predicates, barycentrics, segment tests and triangle quality |
| 3D queries | Triangle intersections and closest points, frustum culling and [BVH queries, construction and refit](../lib/spatial.md) |
| Transforms and curves | [Rotations, frames and projections](../lib/transforms.md), [Bézier curves, arc length and frame transport](../lib/curve.md) |
| Sampling and placement | [Sampling and permutations](../lib/rand.md), [hashing](../lib/hash.md), [fixed-point interpolation and ratio comparison](../lib/math.md), integer disc tests and [sorted search](../lib/collections.md) |
| Shading | [Triplanar mapping and normal blending](../lib/sampling.md), [colour adjustment](../lib/colour.md) and [ordered dithering](../lib/filtering.md) |

The BVH query and build modules, `math::fixed`, `rand::permutation` and
`sampling::normal_map` landed after the `0.2.0` release.

## Compatibility with Procgena

Check each substitution against Procgena's CPU reference where reproducible
placement, geometry or appearance matters. The [reference scripts](../../misc/tools/references/README.md)
record how Nibe's shader test values were derived.

### Placement

| Procgena | Nibe |
| --- | --- |
| `core/.../hash.rs:15` `pcg`, `pcg3d` (and the shader copies in stone, clump, plant, mushroom, deadwood) | `hash::integer::pcg`, `pcg3d` |
| `hash.rs:53` `unit_float` (top 24 bits times 2^-24) | `hash::float::hash_to_unit_f32` |
| `hash.rs:58` `pcg3d_unit` | `hash_to_unit_vec3f(pcg3d(v))` |

- `hash::integer::hash_combine_xor(a, b)` matches `pcg2(a, b)`.
- `hash::integer::counter_stream(counter, seed, 0x5eedu)` matches
  `Rng::next_u32` at that counter.
- `rand::permutation::permute_pow2(clump, 64u, mixer | 1u, mixer >> 8u)`
  gives plant's shuffled clump index. Only the low six bits of the
  multiplier and offset affect the result.
- For `math::fixed::bilinear_byte`, pass weights of `floor(256·frac)` on
  each axis. Set `round_nearest` to `false` for `MaskLayer::sample` and the
  GPU placement spike, or `true` for plant's `mask_density`.
- `geom::circle::circles_overlap_i32` and `circle_contains_point_i32`
  use strict comparisons. Touching discs do not overlap and a zero radius
  covers no points.
- Compare tiers first. Within a tier, use `math::integer::order::cmp_ratio`
  for rank divided by positive local weight. Nibe sorts zero weights last,
  even for `0 / 0`. Procgena's density test excludes them.
- Break ties by `CellId` and then by index within the cell. `CellId` packs
  x above z as unsigned bits, so use `cmp_lexicographic_vec2u` on the
  bit patterns of `(x, z)` to preserve the order across zero.
- `rendezvous_slot` accepts more than 256 slots. Keep Procgena's limit in
  its own validation.
- `rand::sample` uses Heitz's map for triangle samples. Sphere directions
  and the Fibonacci sphere use +z as the polar axis. Identical random
  inputs can therefore produce different points.

### BVH queries

Nibe includes both ray endpoints and resolves equal accepted hits by the
smaller ID. To match clump's ray tests, reject hits at the original upper
endpoint and use sorted positions as IDs. Map the winning position back to
the triangle slot. For nearest points, clump keeps the first equal-distance
result it visits, so ties can select a different triangle.

See the [BVH tutorial](../tutorial/bvh.md) for the query loops and
[the Metal endpoint issue](../known_issues.md#metal-bvh-endpoint-hits)
for a known limitation.

### Terrain and noise

- To reproduce Procgena's terrain seeds, keep its `hash2` coordinate fold
  in the terrain shader. For a coordinate that fits in `i32`, the high
  word of the original `i64` contributes `0x61c88647u` for negative
  coordinates and zero otherwise. XOR this into the low word of each
  coordinate **at each corner** before calling `pcg3d`. A cell spanning
  −1 to 0 needs both cases. Check that the far corner fits too.
- Pass the high four bits of each hash's first word to
  [`gradient_direction`](../lib/noise.md#noise-gradient--fn-gradient_direction).
  The resulting four columns feed
  [`gradient_noise_cell`](../lib/noise.md#noise-gradient--fn-gradient_noise_cell),
  `gradient_noise_cell_grad` and `gradient_noise_cell_hessian`.
- Procgena uses a lacunarity of 2.03. Nibe's split-coordinate sums double
  the frequency each octave and normalize by total amplitude. Nibe has
  2D and 3D fBm, ridged noise and turbulence. Derivative-damped fBm
  uses the 2D Hessian.
- Nibe's seeded simplex noise uses a different hash and a squared kernel
  radius of 0.5. It gives different values from tree's wind shader.
  See the [webgl-noise provenance](../../src/shaders/noise/simplex.wesl.j2#L26).

### Transforms and shading

- For large far/near ratios, use reversed-Z or infinite reversed-Z.
  The standard-depth perspective constructors require a ratio ≤ 2^16.
- `triplanar_weights` expects a unit normal. Normalize first when blending
  noise. Nibe uses +y up and mirrors negative faces. Its positive x and y
  projections use `(-z, -y)` and `(x, z)` where Procgena uses `(z, -y)` and
  `(x, -z)`. The whiteout normals change sign accordingly.
- For a complementary crossfade, compare coverage with a single Bayer
  threshold and use opposite outcomes for the two draws.
- Plant's packed values require matching CPU changes. In `encoding::pack`
  the low bits hold direction and the high bits hold magnitude. The 2D
  direction uses a position on a diamond. The signed delta pair uses
  `quantize_snorm` for the value.
- `smoothstep_or_step` ramps down for reversed edges. Clump's
  `smooth_step` steps whenever `hi <= lo`.

## Later candidates

- **Small linear systems.** Stone's dual contouring shader (`dc.wesl`)
  solves a 3×3 system. Evaluate
  [`positive_definite_solve_3x3`](../lib/linalg.md#linalg-matrix--fn-positive_definite_solve_3x3)
  there, including how to handle a singular system. Keep the regularization
  strength and vertex placement policy in Stone.
- **Isosurfaces.** Evaluate the cell classification and edge crossings in
  [`geom::marching`](../lib/geom.md#module-geommarching) against Stone's
  `generate.wesl` and `tables.wesl`.
- **Search and shading.** Revisit Eytzinger layouts after GPU measurements,
  and alternative triplanar normal blends or biplanar mapping when a caller
  needs them.

Procgena declares MIT in its workspace. Check each source's own provenance
and retain applicable notices when porting code, as described in the
[contributor guide](../contributing/index.md#reuse-code-with-its-provenance-intact).

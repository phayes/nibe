# Hardware ray queries beside `bvh_ray`

[`bvh_ray`](../../lib/spatial.md#spatial-bvh--fn-bvh_ray) walks a tree of
boxes in software and hands each candidate leaf ID to the caller. On native
Vulkan and DX12, wgpu's experimental ray queries can run the same kind of
search on ray tracing hardware, over procedural boxes as well as triangles.

Add this as a separate, opt-in query. `bvh_ray` stays the exact query with
all of its current guarantees. The hardware query states up front what it
gives up. Core WebGPU and WGSL have no ray tracing, so the web keeps using
`bvh_ray`.

## How the calls line up

| Nibe (`spatial::bvh`) | wgpu ray query (`enable wgpu_ray_query`) |
| --- | --- |
| `bvh_ray(tree, origin, direction, t_min, t_max)` | `rayQueryInitialize(&rq, tlas, RayDesc(...))` |
| `while bvh_ray_next(&q, &nodes)` | `while rayQueryProceed(&rq)` |
| `q.id`, then the caller's exact test | `rayQueryGetCandidateIntersection(&rq)` with `kind == RAY_QUERY_INTERSECTION_AABB`; `primitive_index` and `instance_custom_data` identify the leaf |
| `bvh_ray_accept(&q, t)` | `rayQueryGenerateIntersection(&rq, hit_t)` |
| `q.found`, `q.best_id`, `q.t_max` | `rayQueryGetCommittedIntersection(&rq)` with `kind == RAY_QUERY_INTERSECTION_GENERATED`, and `rayQueryGetCurrentTMax(&rq)` |

Each leaf box becomes one primitive in a bottom-level acceleration
structure built from `BlasGeometries::AabbGeometries`. Each primitive is a
minimum and maximum `vec3<f32>`, 24 bytes at the smallest stride. A
triangle-only scene can use triangle geometry instead and skip the caller's
test.

## What the hardware query gives up

These differences are why it can't replace `bvh_ray`. Document each one on
the hardware query.

- **Exclusive interval ends.** A hit needs `t_min < t < t_max`. `bvh_ray`
  includes both ends.
- **Stricter rays.** `t_min` must be finite and at least zero, and the
  direction must be nonzero. `bvh_ray` accepts a zero direction, which
  tests the boxes containing the origin, and a reversed interval, which
  gives no candidates.
- **No fixed order or tie rule.** The driver chooses the candidate order.
  `bvh_ray_accept` favours the smaller ID on equal values. The hardware
  query may not be able to keep that rule.
- **No `t` on box candidates.** The caller computes the hit parameter, for
  example with `geom::box` or its exact primitive test, before generating
  the hit.
- **The driver's own padding.** The structure promises only that every ray
  hitting a box produces a candidate. Near misses differ from
  [`box_ray_interval_conservative_3d`](../../lib/geom.md#geom-box--fn-box_ray_interval_conservative_3d).
- **Opaque structures built on the host.** The caller builds them with
  `CommandEncoder::build_acceleration_structures`. There is no counterpart
  to building on the GPU with `spatial::bvh_build` or to uploading and
  validating your own tree. wgpu can't yet update a structure in place, so
  rebuild it after a change.
- **Ray queries only.** `bvh_overlap` and `bvh_nearest` have no hardware
  counterpart.

## Choosing the query

WGSL can't test for a feature at run time, and a shader with
`enable wgpu_ray_query` fails to compile where the feature is missing. So
the choice has to happen before the shader reaches the device.

Make it with WESL conditional translation. Put the hardware query in the
same module as `bvh_ray`, behind `@if` on a ray query capability, so only
the code the device supports reaches the final shader. Today `@if` tests
only flags the host passes to the linker, so the host would still need its
own check of the adapter. Wait until WESL conditions can test device
capabilities, and then Nibe needs no host-side check.

The capability must hold only when the adapter offers
`Features::EXPERIMENTAL_RAY_QUERY` and its backend can build and intersect
box geometry. That excludes Metal and the web today. A triangle-only variant
may need its own condition, since triangles work on more backends.

Don't fall back to `bvh_ray` silently. A caller who benchmarks the hardware
query should be able to tell which query was linked.

## Testing

Build both structures from the same leaf boxes as a `BvhNode` tree. Run the
same scenes through both queries and check that they agree on the closest
hit, allowing for the documented differences in endpoints and ties.

## Backends and versions

- Ray queries need `Features::EXPERIMENTAL_RAY_QUERY`, on Vulkan and DX12
  only. wgpu marks them experimental and may change them.
- Box geometry reached `wgpu-core` in
  [gfx-rs/wgpu#9290](https://github.com/gfx-rs/wgpu/pull/9290). Earlier
  releases exposed triangle geometry only. The wgpu 31 API includes it.
- Metal does not support box intersections yet, as noted in the review of
  that pull request. Together with the
  [Metal BVH known issues](../../known_issues.md), treat Metal as
  unsupported for the box query.

## Open questions

- Should a leaf ID travel as `primitive_index`, within one geometry, or as
  `instance_custom_data`, which keeps only 24 bits?
- Is a triangle-only variant worth adding alongside the box query?
- How does this interact with the roadmap item on ray–triangle edge
  rounding and hit-distance error bounds?

## References

- [wgpu ray tracing extension](https://wgpu.rs/doc/src/wgpu/documentation/extensions/ray_tracing.rs.html):
  the WGSL ray query functions, flags and intersection kinds.
- [wgpu 31 BLAS API](https://docs.rs/crate/wgpu/31.0.0/source/src/api/blas.rs),
  including `BlasAabbGeometry`.
- [wgpu-types ray tracing](https://wgpu.rs/doc/src/wgpu_types/ray_tracing.rs.html):
  `BlasAABBGeometrySizeDescriptor` and `AABB_GEOMETRY_MIN_STRIDE`.
- [gfx-rs/wgpu#9290](https://github.com/gfx-rs/wgpu/pull/9290): box
  geometry in `wgpu-core`.
- [gfx-rs/wgpu#1040](https://github.com/gfx-rs/wgpu/issues/1040): wgpu's
  ray tracing tracking issue.
- [WESL conditional translation](https://wesl-lang.dev/spec/ConditionalTranslation):
  how `@if` conditions are set when a shader is linked.
- [BVH tutorial](../../tutorial/bvh.md) and the
  [`spatial::bvh` reference](../../lib/spatial.md#module-spatialbvh).

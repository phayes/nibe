# Hardware ray queries beside `bvh_ray`

[`bvh_ray`](../../lib/spatial.md#spatial-bvh--fn-bvh_ray) walks a tree of
boxes in software and hands each candidate leaf ID to the caller. On native
Vulkan, DX12 and Metal, wgpu's experimental ray queries can run the same kind
of search on ray tracing hardware, over procedural boxes as well as triangles.

[`spatial::ray_query`](../../lib/spatial.md#module-spatialray_query) covers
both. `trace_closest` and `trace_any` search triangles. `shape_ray` and its
companions search boxes, which let callers trace their own shapes.

The box query is separate and opt-in. `bvh_ray` stays the exact query with
all of its current guarantees. Core WebGPU and WGSL have no ray tracing, so
the web keeps using `bvh_ray`.

## How the calls line up

Naga accepts a `ray_query` only as a local variable of the function that uses
it. It can't be passed to a function or stored in a struct, so no library
function can wrap `rayQueryProceed`. The caller declares the `ray_query` and
makes the built-in calls. Nibe's functions work on plain values and on a
separate `ShapeRayQuery`, which has the fields of a `BvhRayQuery` that callers
read.

| `spatial::bvh` | `spatial::ray_query` |
| --- | --- |
| `var q = bvh_ray(tree, origin, direction, t_min, t_max)` | `var q = shape_ray(origin, direction, t_min, t_max)`, then `rayQueryInitialize(&rays, scene, shape_ray_desc(q))` |
| `while bvh_ray_next(&q, &nodes)` | `while rayQueryProceed(&rays)`, then skip unless `shape_ray_candidate(&q, rayQueryGetCandidateIntersection(&rays))` |
| `q.id`, then the caller's exact test | The same, with the ray in `q.local_origin` and `q.local_direction` |
| `bvh_ray_accept(&q, t)` | `shape_ray_accept(&q, t)`, then `rayQueryGenerateIntersection(&rays, q.limit)` if it returns `true` |
| `q.found`, `q.best_id`, `q.t_max` | The same |

Each leaf box becomes one primitive in a bottom-level acceleration
structure built from `BlasGeometries::AabbGeometries`. Each primitive is a
minimum and maximum `vec3<f32>`, 24 bytes at the smallest stride.

## Nibe decides which hits count

`ShapeRayQuery` holds the best hit. The GPU only finds candidates and skips
boxes that are too far away. The result never comes from
`rayQueryGetCommittedIntersection`, so the rules are the same on every backend:

- **Both ends count.** wgpu documents hits as `t_min < t < t_max`. That holds for
  triangles. For boxes, the
  [DXR specification](https://microsoft.github.io/DirectX-Specs/d3d/Raytracing.html)
  and the [Vulkan specification](https://docs.vulkan.org/spec/latest/chapters/raytraversal.html)
  use `t_min <= t <= t_max`. Naga's own check on `rayQueryGenerateIntersection`
  accepts both ends on all three backends.
- **The search range is slightly wider than the caller's.** Metal documents no
  rule, and an M1 Max skipped boxes when the range had zero length.
  `shape_ray_desc` widens each end by about $`2^{-20}`$ of its value, and
  `shape_ray_accept` applies the exact range. A `t_min` of 0 can't be widened,
  because ray queries don't allow a negative start. The driver then decides
  whether to report a box that the ray leaves exactly at its origin. A box with
  some room around its shape avoids this.
- **Equal hits go to the smaller ID**, as in `bvh_ray_accept`. Vulkan lets the
  driver keep either of two equal hits, and Metal kept the last one. `q.limit` is
  slightly above the accepted `t`, so a box that starts exactly there is still
  visited.
- **Values out of range change nothing.** Naga also discards them, including
  values above the latest committed hit.
- **Leaving out `rayQueryGenerateIntersection` is safe.** The result is the
  same, but the GPU can't skip distant boxes.

## Which number identifies a shape

The leaf ID travels as `primitive_index`, the position of the box in the buffer
that built its group. It needs no extra data and isn't limited to 24 bits.
`instance_custom_data` stays with the caller. A scene with several meshes can
use it for the index of each mesh's first shape, as long as that fits 24 bits.

Equal hits compare the instance, then the group, then the box. With one instance
of one group, that is the smaller ID.

## What the hardware query gives up

- **Stricter rays.** `t_min` must be at least zero and the direction must be
  nonzero. Any other ray gives no candidates. `bvh_ray` accepts a zero
  direction, which tests the boxes containing the origin, and a negative `t_min`.
- **No fixed order.** The driver chooses the candidate order, and can report a
  box more than once or after a closer hit was accepted.
- **No `t` on box candidates.** The caller computes the hit parameter.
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

## Scenes that mix boxes and triangles

`shape_ray` ignores triangles, and the triangle queries ignore boxes. An opaque
triangle is accepted by the hardware without asking the shader, which would end
the box search early, so `shape_ray_desc` marks all geometry as non-opaque and
`shape_ray_candidate` passes over triangles.

wgpu's `SKIP_TRIANGLES` flag would be more direct but doesn't work. Naga's Metal
output ignores it. Vulkan allows it only with the `rayTraversalPrimitiveCulling`
feature, which wgpu 31.0.1 doesn't enable.

This has a cost: every triangle the ray crosses returns to the shader. It has not
been measured. Callers who mix many triangles with shapes can put them in
separate scenes.

To find the closest of both kinds, call `trace_closest` first. If it hit, pass
its `t` as the `t_max` of `shape_ray`. On a miss its `t` is 0, so keep the
original `t_max`.

## Choosing the query

WGSL can't test for a feature at run time, and a shader with
`enable wgpu_ray_query` fails to compile where the feature is missing. So
the choice has to happen before the shader reaches the device.

The box query is in `spatial::ray_query`, beside the triangle functions. That
module contains `enable wgpu_ray_query`, so only shaders that import
it need the feature. Keep it out of `spatial::bvh`, which must work on every
device.

The application checks the adapter for `Features::EXPERIMENTAL_RAY_QUERY` and
chooses which shader to load. A shader that offers both queries can put the
import and the calls behind a WESL `@if` flag that the application sets when
linking. Nibe needs no flag of its own.

Don't fall back to `bvh_ray` silently. A caller who benchmarks the hardware
query should be able to tell which query was linked.

## Testing

`tests/ray_query.rs` compares the box query with `bvh_ray` on a tree of the same
boxes and with a double-precision search of every shape on the CPU. It also
covers instances with transforms, several groups, scenes with triangles,
hand-computed hits at the ends of the range, and ties in both orders.

These tests pass on an Apple M1 Max through Metal, and on an NVIDIA RTX 3050
Laptop GPU (driver 621.47) through Vulkan and DX12.

The tests still pass on the RTX 3050 without the slightly wider search range, so
only the M1 Max is known to need it.

## Backends and versions

- Ray queries need `Features::EXPERIMENTAL_RAY_QUERY`, on Vulkan, DX12 or
  Metal. wgpu marks them experimental and may change them.
- Box geometry reached `wgpu-core` in
  [gfx-rs/wgpu#9290](https://github.com/gfx-rs/wgpu/pull/9290), and Metal in
  [gfx-rs/wgpu#9304](https://github.com/gfx-rs/wgpu/pull/9304). The wgpu 31 API
  includes both.
- On Metal, wgpu 31.0.1 can start building a scene before the meshes in it are
  ready, and rays then miss them
  ([gfx-rs/wgpu#9215](https://github.com/gfx-rs/wgpu/issues/9215)). This affects
  scenes of boxes as well as triangles. It did not appear on an M1 Max in 5084
  new scenes of one to three boxes, each built in one submission. Larger scenes
  and other chips can behave differently.
- In Naga 31.0.1, `rayQueryGenerateIntersection(&rays, t)` goes wrong on Metal
  when the argument is a variable named `t`. The generated code reads
  `float t = t;`, an uninitialized value, so the call can be ignored or commit a
  wrong distance. Passing `q.limit` avoids it.

## Open questions

- Which workload needs this? No caller uses it yet, and its speed against
  `bvh_ray` has not been measured.

## References

- [wgpu ray tracing extension](https://wgpu.rs/doc/src/wgpu/documentation/extensions/ray_tracing.rs.html):
  the WGSL ray query functions, flags and intersection kinds.
- [wgpu 31 BLAS API](https://docs.rs/crate/wgpu/31.0.0/source/src/api/blas.rs),
  including `BlasAabbGeometry`.
- [wgpu-types ray tracing](https://wgpu.rs/doc/src/wgpu_types/ray_tracing.rs.html):
  `BlasAABBGeometrySizeDescriptor` and `AABB_GEOMETRY_MIN_STRIDE`.
- [gfx-rs/wgpu#1040](https://github.com/gfx-rs/wgpu/issues/1040): wgpu's
  ray tracing tracking issue.
- [WESL conditional translation](https://wesl-lang.dev/spec/ConditionalTranslation):
  how `@if` conditions are set when a shader is linked.
- [BVH tutorial](../../tutorial/bvh.md) and the
  [`spatial::bvh` reference](../../lib/spatial.md#module-spatialbvh).

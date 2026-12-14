# Nibe roadmap

## Device-wide algorithms

- [ ] Implement **reductions** for sum, minimum and maximum using the
  [scan layout](../tutorial/scan.md). Define overflow and floating-point order.
- [ ] Implement **stable radix sort** of keys and original indices.
  Test stability across block boundaries.
- [ ] Show how to sort Morton keys for [BVH construction](../tutorial/bvh.md).
- [ ] Compare a compact BVH refit schedule with scanning the plan per split bit.
- [ ] Benchmark scan sizes, register use and occupancy across GPUs.
- [ ] Evaluate indirect dispatch for lengths computed on the GPU.
- [ ] Implement **select and partition** (stream compaction) by flag and by
  predicate, with stable output order and a GPU-resident count for
  indirect dispatch.
- [ ] Implement **run-length encoding** and a **device-wide histogram** on
  top of the scan plan, reusing the workgroup histogram.
- [ ] Implement **segmented reductions, scans and sorts** over offset
  arrays. Group segments by size so short and long segments each use a
  suitable algorithm.
- [ ] Define **tuning policies** for items per lane, workgroup size and
  algorithm thresholds, with portable defaults that callers can override.
- [ ] Document which device-wide results are deterministic for floating
  point and which depend on scheduling.

## Shared workgroup arenas

- [ ] Add cooperative **load, store and exchange** between the blocked and
  striped layouts so collectives can process several items per lane.
- [ ] Benchmark sorting, reductions and `allocate_ranges_ordered` with
  scratch pools at 128 and 256 lanes.
- [ ] Benchmark [sort variants](ideas/nibe-workgroup-scratch-design.md#sort-memory-variants)
  with other allocations live. Keep the low-memory version as the default.
- [ ] Restore `@scratch` checks and reference entries once the validator
  can trace buffer use through allocators.
- [ ] Check allocation lifetimes on the host and calculate peak scratch
  use across nested calls.
- [ ] Add optional runtime checks for stale handles, invalid releases
  and out-of-bounds accesses.

## Collections

- [ ] Add `DeviceHashMap` for key–value operations.
- [ ] Evaluate [hash table designs](ideas/gpu-hash-map.md) for high occupancy
  and wide keys. Match CPU and GPU probe sequences and report full tables
  to the host.
- [ ] Add a dedicated workgroup hash set with scratch and raw interfaces.
- [ ] Add a **sparse brick grid** for 3D fields: a hashed or two-level
  index of dense bricks, with allocation from point sets, in-place
  rebuilds, voxel lookup and trilinear sampling across brick borders.
- [ ] Add queues and sparse arrays.
- [ ] Test ID counter sets under contention across workgroups.
- [ ] Benchmark batched bit claims, deferred releases and summary levels
  for nearly full bitsets.

## Geometry

- [ ] Use symbolic perturbation to count a shared edge crossing exactly
  once in grid segment–triangle tests.
- [ ] Prepare a segment once for repeated triangle tests and a ray once
  for repeated box tests. Preserve the conservative ray interval.
- [ ] Handle ray–triangle edge values that round to zero and bound the
  error in the hit distance.
- [ ] Test oriented boxes against frustum corners and add an exact
  separating-axis test.
- [ ] Fit oriented bounding boxes to point sets, minimizing volume or
  surface area.
- [ ] Add generalized winding numbers for inside tests against triangle
  soups and polylines.
- [ ] Add marching squares and marching cubes for extracting isosurfaces
  from sampled fields, with compaction of the output triangles.
- [ ] Compare frustum corner accuracy from plane intersections and the
  inverse clip matrix at narrow fields of view.

## Textures and grids

- [ ] Define [texture types and formats](../contributing/contracts.md#describe-every-resource-the-caller-must-provide)
  and their template names.
- [ ] Add bilinear and trilinear texture loads with boundary modes and
  bicubic filtering with a sampler.
- [ ] Document B-spline prefiltering and evaluate Csébfalvi’s Catmull–Rom
  filter for checkerboard-modulated textures.
- [ ] Add Farid–Simoncelli filters, optimized 3D Scharr kernels and
  per-channel gradients.
- [ ] Add a workgroup loader for 2D convolution tiles with halos.
- [ ] Add Gaussian and bilateral filters and morphological operations.

## Mathematics and signal processing

- [ ] Add matrix decompositions, linear solvers and eigenvalue routines.
- [ ] Add Jacobians, higher-order differences and one-sided differences.
- [ ] Add root finding and numerical integration.
- [ ] Add Fourier transforms, convolution and correlation.
- [ ] Add **workgroup tile linear algebra** using shared workgroup arenas:
  tile loads and stores, matrix multiply, Cholesky and triangular solves.
  Define tile shapes and scratch requirements in the function contracts.
- [ ] Add a workgroup tile FFT that shares its scratch layout with the
  matrix multiply.
- [ ] Add **sparse matrix–vector products** over CSR and block-CSR, plus
  conjugate-gradient and Jacobi solvers built from device-wide reductions.
- [ ] Adopt a **gradient companion** convention (`_grad` functions returning
  value and derivative) and apply it to SDFs, interpolation, curves and
  transforms, following the existing noise derivatives.
- [ ] Benchmark vector gradient noise that shares one lattice traversal
  across components.

## Graphics and animation

- [ ] Add importance sampling, BRDFs and physically based shading.
- [ ] Extend colour spaces and blending. Add Hill’s ACES fit and AgX.
- [ ] Benchmark faster sRGB conversions and add band-limited cosine palettes.
- [ ] Add exact signed distances for ellipses and spheroids.
- [ ] Add an exact signed distance function for a regular tetrahedron.
- [ ] Add an exact signed distance function for a regular icosahedron.
- [ ] Check neighbouring cells when repeating asymmetric shapes.
- [ ] Test that exact signed distances have unit gradients where smooth
  and change by at most the distance between sample points.
- [ ] Add an analytic damped spring solver that stays accurate near critical damping.
- [ ] Add spline interpolation and skinning.
- [ ] Add Penner’s elastic easing, back overshoot constants and out-in curves.

## Tooling and tests

- [ ] Test clean Cargo and npm consumers, including linking npm bundles together.
- [ ] Test wide, partial and reordered subgroups on Vulkan and DX12.
  Cover multidimensional workgroups when Naga allows them.
- [ ] Recheck the 128-lane scan and reduction thresholds and the 256-lane
  argmin and argmax threshold outside Metal. Compare fused reductions
  with separate calls. This may need to become a configurable override that defaults to 128 (the 256-lane would be constant-value * 2).
- [ ] Check wide integers and bit operations against reference values
  from maintained Rust crates. Record crate versions with the test data.
- [ ] Enable ignored Rust GPU tests and move niffer to released wgpu once
  Naga supports [unrestricted pointer parameters](https://github.com/gfx-rs/wgpu/issues/5158).
- [ ] Enable `public import` in generated modules once wgslfmt supports it.
- [ ] Review the shared identity table and explain the largest finite
  `f32` in scan and reduction docs.
- [ ] Report the WESL bugs in [decimal output](issues/wesl-f32-literal-upstream.md)
  and [hexadecimal exponents](issues/wesl-hex-float-upstream.md).
- [ ] Retest [two-word exchanges](issues/metal-vec2-threadgroup-exchange/README.md)
  on new macOS releases and retire the workaround when safe.

## When a workload needs it

- [ ] Benchmark [row sorting](../lib/collectives.md#sort_segment) with original
  indices, batched short rows or merged runs.
- [ ] Evaluate separate ID reservation and claim calls and versioned IDs for reuse.
- [ ] Add Gaussian and mean curvature for Bézier patches.
- [ ] Add second derivatives for 1D value noise and ping-pong and weighted
  fractal sums.

[Library reference](../lib/README.md) · [Negative results](negative_results.md)

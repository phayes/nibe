# Nibe roadmap

## Device-wide algorithms

- [x] Implement [reductions](../tutorial/reduce.md) with overflow and order contracts.
- [ ] Compare a compact BVH refit schedule with scanning the plan per split bit.
- [x] Split a [Morton-ordered](../lib/spatial.md#module-spatialmorton) list into
  [consecutive runs under a weight cap](../lib/device.md#module-deviceweighted_runs).
  Return the same runs at every lane count.
- [x] Choose the cuts by [bounding-box cost](../lib/device.md#device-weighted_runs--fn-weighted_box_runs)
  instead. Bisect the sorted list by surface area and underfill until
  every part fits the cap.
- [ ] Evaluate weighing cut edges in that split. It would then need a
  graph as well as positions.
- [x] Plan a [wide tree](../lib/spatial.md#module-spatialwide_tree) with up to eight children per node over
  sorted items. Keep the plan apart from the bounds, as
  [`spatial::bvh_build`](../lib/spatial.md#module-spatialbvh_build) does,
  so callers can reduce boxes, spheres or their own values up the tree.
- [ ] Compare building wide nodes bottom-up over the sorted order with
  collapsing the binary tree.
- [ ] Benchmark scan sizes, register use and occupancy across GPUs.
- [ ] Evaluate indirect dispatch for lengths computed on the GPU.
- [x] Implement [run-length encoding and unique](../tutorial/runs.md).
- [x] Implement [reduce by key](../tutorial/by_key.md).
- [x] Implement a [device-wide histogram](../tutorial/histogram.md) with bin ranges.
- [x] Implement [segmented reductions](../tutorial/segments.md).
- [x] Implement [segmented scans](../tutorial/segments.md#scan-each-row).
- [x] Implement [segmented radix sort](../tutorial/segment_sort.md) over offset arrays.
- [x] Group [reductions and scans](../tutorial/segments.md#how-the-plan-handles-uneven-rows) by row size on the GPU.
- [x] Tune [segmented radix sort](../tutorial/segment_sort.md#choosing-a-sorter) for uneven rows.
- [ ] Define **tuning policies** for items per lane, workgroup size and
  algorithm thresholds, with portable defaults that callers can override.
- [ ] Document which device-wide results are deterministic for floating
  point and which depend on scheduling.

## Shared workgroup arenas

- [x] Add cooperative [load, store and exchange](../tutorial/exchange.md) between blocked and striped layouts.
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

- [x] Add [`DeviceHashMap`](../lib/collections.md#collections-device-hash_map--struct-devicehashmap)
  for key–value operations.
- [ ] Evaluate [hash table designs](ideas/gpu-hash-map.md) for high occupancy
  and wide keys. Match CPU and GPU probe sequences and report full tables
  to the host.
- [x] Add a dedicated workgroup hash set with
  [scratch](../lib/collections.md#collections-workgroup-hash_set--struct-workgrouphashset)
  and [raw](../lib/collections.md#collections-workgroup-raw-hash_set--struct-rawworkgrouphashset)
  interfaces.
- [x] Add a [sparse brick grid](../lib/collections.md#module-collectionsdevicebrick_grid)
  for 3D fields with a two-level index, allocation from point sets,
  in-place rebuilds, voxel lookup and trilinear sampling across brick borders.
- [x] Add [bounded queues](../lib/collections.md#module-collectionsdevicequeue)
  and [sparse arrays](../lib/collections.md#module-collectionsdevicesparse_array).
- [x] Add [bit-packed arrays](../lib/collections.md#module-collectionsdevicepacked_array)
  with 1 to 32 bits per field, arbitrary bit offsets and word-aligned blocks.
- [x] [Pack a block as offsets](../lib/collections.md#module-collectionsdevicepacked_offsets)
  from its minimum. Reduce each block first to find its minimum and bit width.
- [x] Test [ID counter sets](../lib/collections.md#module-collectionsdeviceid_counter)
  under contention across workgroups.
- [ ] Benchmark batched bit claims, deferred releases and summary levels
  for nearly full bitsets.

## Graphs

Keep graph modules dependent on `device` and `collections` only, so they
can later move to a package of their own.

- [x] Assemble [CSR rows](../lib/graphs.md#module-graphscsr)
  from a list of node pairs. Sort the pairs, sum the weights of repeated
  pairs [by key](../tutorial/by_key.md) and write the row offsets.
  Sparse matrices need the same step.
- [x] Label [connected components](../lib/graphs.md#module-graphscomponents) with the smallest node index in
  each. Hook each node to its smallest neighbouring label, then shorten
  the chains of labels by pointer jumping.
- [x] Compare fixed rounds with [reading a change flag between batches](../lib/graphs.md#module-graphscomponents)
  by counting rounds and readbacks on stars and paths.
- [x] Add one synchronous round of [label propagation under a weight cap](../lib/graphs.md#module-graphslabel_propagation).
  Each node proposes its best neighbouring part. Sort the
  proposals for each part by gain and then node index, and admit the
  prefix that fits.
- [ ] Evaluate moving that admission into `device` as a segment
  primitive. It reads no edges.
- [x] Test that no part exceeds the cap on a star, a clique and a long
  path. On the star, a round without the cap moves every leaf into the
  hub's part.

## Geometry

- [x] Use [symbolic perturbation](../lib/geom.md#geom-triangle--fn-triangle_segment_crossing_perturbed_grid)
  to count a shared edge crossing exactly once in grid segment–triangle tests.
- [x] Prepare a [segment](../lib/geom.md#geom-triangle--fn-prepare_triangle_segment)
  once for repeated triangle tests and a [ray](../lib/geom.md#geom-box--fn-family-prepare_box_ray)
  once for repeated box tests. Preserve the conservative ray interval.
- [x] Test that rays through shared edges and corners of a closed mesh always
  hit, and [bound the error in the hit distance](../lib/geom.md#geom-triangle--fn-triangle_ray_t_error).
- [x] Bound the error in a [ray's hit point](../lib/geom.md#geom-triangle--fn-triangle_hit_point),
  for [starting a new ray off the surface](../lib/geom.md#geom-triangle--fn-triangle_next_ray_origin),
  and return the [box padding](../lib/geom.md#geom-triangle--fn-triangle_ray_box_padding)
  a watertight BVH query needs.
- [x] Test oriented boxes against [frustum corners](../lib/geom.md#geom-frustum--fn-frustum_corners_overlap_oriented_box)
  and add the full [separating-axis test](../lib/geom.md#geom-frustum--fn-frustum_overlaps_oriented_box_sat).
- [x] [Fit oriented bounding boxes to point sets](../lib/geom.md#module-geombox_fit),
  minimizing volume or surface area.
- [x] Find when and where a [moving box touches a still one](../lib/geom.md#geom-box--fn-family-box_sweep).
- [x] Find the [smallest sphere enclosing two spheres](../lib/geom.md#geom-sphere--fn-sphere_merge)
  and [enclose a point set](../lib/geom.md#geom-sphere_reduce--fn-reduce_enclosing_sphere)
  by reducing coordinate extrema independently of lane count.
- [x] Add [generalized winding numbers](../lib/geom.md#module-geomwinding) for inside tests against triangle
  soups and polylines.
- [x] Add [marching squares and marching cubes](../lib/geom.md#module-geommarching)
  for extracting isosurfaces from sampled fields, with a guide to packing the
  output triangles.
- [x] Add conservative [screen bounds for boxes and spheres](../lib/geom.md#module-geomscreen_bounds)
  and [perspective-correct barycentric weights](../lib/geom.md#module-geomscreen_barycentric)
  with screen gradients.
- [x] Compare [frustum corner](../lib/geom.md#geom-frustum--fn-frustum_corners)
  accuracy from plane intersections and the inverse clip matrix. Plane
  intersections stay; see the [negative results](negative_results.md#geometry).

## Hardware ray queries

See the [plan for hardware ray queries](ideas/hardware-ray-queries.md).

- [x] Add [closest-hit and any-hit queries for triangles](../lib/spatial.md#module-spatialray_query)
  that run on ray tracing hardware through wgpu's experimental ray queries.
- [x] Add a [query over boxes](../lib/spatial.md#spatial-ray_query--fn-shape_ray) to
  the same module, so callers can trace their own shapes. Keep
  [`bvh_ray`](../lib/spatial.md#spatial-bvh--fn-bvh_ray) as the exact query,
  and document what the hardware query gives up.
- [x] Build the acceleration structure from the same leaf boxes as a
  `BvhNode` tree. Test that both queries agree on the closest hit, allowing
  for the documented differences.
- [x] [Run the box query on Vulkan and DX12](ideas/hardware-ray-queries.md#testing).
- [ ] Compare the box query's speed with `bvh_ray`.

## Textures and grids

See the [implementation plan for grid windows and convolution](ideas/grid-windows-and-convolution.md).

- [x] Register matrix shapes and sampled 2D and 3D textures together in `src/types.toml`.
  Preserve the nine existing matrix variants and expose
  [texture properties](../contributing/contracts.md#describe-every-resource-the-caller-must-provide)
  to templates.
- [x] Add discrete window positions and separable and radial weights for images
  and volumes.
- [x] Add [clamped texture loads](../lib/sampling.md#module-samplingload)
  and [direct binomial blur passes](../lib/filtering.md#module-filteringtexture)
  for images and volumes and test them on the GPU.
- [x] Add wrap, mirror, reflect and constant-border loads.
- [x] Add [bilinear and trilinear texture loads](../lib/sampling.md#module-samplingload)
  with the same boundary modes.
- [x] Add [depth pyramids](../lib/sampling.md#module-samplingdepth_pyramid) for
  occlusion culling.
- [x] Add [bicubic and tricubic filtering](../lib/sampling.md#module-samplingcubic)
  with a sampler.
- [x] Add [B-spline prefiltering](../lib/filtering.md#module-filteringbspline)
  for images and volumes and [evaluate Csébfalvi’s Catmull–Rom filter](negative_results.md#texture-sampling)
  for checkerboard-modulated textures.
- [x] Add [Farid–Simoncelli filters, 5×5 and 3D Scharr kernels and
  per-channel gradients](../lib/filtering.md#module-filteringedge).
- [x] [Compare direct and tiled blur passes](ideas/grid-windows-and-convolution.md#measurements)
  on images and volumes. Use direct texture loads for the seven-tap filter.
- [x] Add [Gaussian](../lib/filtering.md#module-filteringgaussian) and
  [bilateral](../lib/filtering.md#module-filteringbilateral) filters and
  [erosion and dilation](../lib/filtering.md#module-filteringmorphology).

## Mathematics and signal processing

- [x] Solve [3×3 symmetric positive definite systems](../lib/linalg.md#linalg-matrix--fn-positive_definite_solve_3x3).
- [x] Add [small matrix decompositions and eigenvalue routines](../lib/linalg.md#module-linalgdecomposition)
  and [solvers for other small systems](../lib/linalg.md#module-linalgsolve).
- [x] Add [Jacobians, higher-order differences and one-sided differences](../lib/diff.md#module-diffstencil).
- [x] Add [polynomial roots](../lib/math.md#module-mathpolynomial),
  [bracketed root finding](../lib/numerics.md#module-numericsroot_finding),
  [Gauss–Legendre integration](../lib/numerics.md#module-numericsquadrature) and
  [time integration steps](../lib/numerics.md#module-numericstime_integration).
- [x] Add [dense convolution and correlation](../lib/filtering.md#module-filteringconvolution) on sampled images and volumes.
- [x] Add [Fourier transforms within one workgroup](../tutorial/fft.md), with a
  [packed transform for real samples](../lib/collectives.md#collectives-fft--fn-real_fft).
- [x] Add direct [one-dimensional convolution and correlation](../lib/signal.md#module-signalconvolution),
  [filter design](../lib/signal.md#module-signalfir), [recursive filters](../lib/signal.md#module-signalbiquad)
  and [spectrum measurements](../lib/signal.md#module-signalspectrum).
- [x] Add [one-dimensional convolution with long kernels](../lib/signal.md#module-signalfft_convolution)
  through Fourier transforms within one workgroup.
- [ ] Add device-wide Fourier transforms.
- [x] Add [matrix multiplication](../lib/collectives.md#module-collectivestile_multiply),
  [Cholesky factorization](../lib/collectives.md#module-collectivestile_cholesky) and
  [triangular solves](../lib/collectives.md#module-collectivestile_solve)
  on [workgroup tiles](../workgroup.md#workgroup-tiles).
- [x] Add [full and partial tile loads and stores](../workgroup.md#loading-and-storing-tiles)
  for the same workgroup layout.
- [x] Add a [workgroup tile FFT](../lib/collectives.md#module-collectivestile_fft)
  that shares its scratch layout with matrix multiplication.
- [x] Add [sparse matrix–vector products](../lib/linalg.md#module-linalgsparse) over CSR and block-CSR.
- [ ] Add conjugate-gradient and Jacobi solvers built from device-wide reductions.
- [x] Add **dual numbers** in [`math::dual`](../lib/math.md#module-mathdual): arithmetic that carries exact
  derivatives, up to rounding, through a caller's own formula. Use the layout
  of the existing `_grad` functions, `(value, d/dx, d/dy)` in 2D and
  `(value, d/dx, d/dy, d/dz)` in 3D, so their results can be used directly.
  Cover products, quotients, roots, powers, trigonometry, exponentials,
  logarithms, `min`, `max` and length, with a chain-rule helper for other
  functions and a way to turn a point into inputs.
- [x] Add [`_grad` functions](../lib/sdf.md#module-sdfgradient) for torus, box and plane distances. Elsewhere, add
  them only where dual numbers are slower or less accurate. Check each one
  against dual numbers and finite differences.
- [ ] Benchmark vector gradient noise that shares one lattice traversal
  across components.

## Graphics and animation

- [x] Add [Lambert, GGX and Smith BRDF terms](../lib/light.md#module-lightbrdf)
  and [hemisphere and cone direction sampling](../lib/rand.md#module-randsample)
  with densities.
- [x] Add [GGX importance sampling](../lib/light.md#module-lightggx_sampling).
- [x] Add a complete [metallic-roughness material](../lib/light.md#module-lightmetallic_roughness)
  with evaluation, sampling and densities.
- [x] Return the [light that rough surfaces lose to multiple scattering](../lib/light.md#module-lightggx_energy).
- [x] [Restore that light](../lib/light.md#light-metallic_roughness--fn-metallic_roughness_brdf)
  in the metallic-roughness material.
- [x] Leave out visible normals that can only
  [reflect rays into the surface](../lib/light.md#light-ggx_sampling--fn-ggx_sample_reflection)
  when sampling reflections.
- [x] Add [Oklab and OKLCh conversions](../lib/colour.md#module-colouroklab)
  and [blend modes and compositing operators](../lib/colour.md#module-colourblend),
  including blends of translucent layers.
- [x] Add [Hill’s ACES fit and AgX](../lib/colour.md#module-colourtone_map).
- [x] Add [cosine palettes averaged over an interval](../lib/colour.md#colour-palette--fn-cosine_palette_filtered)
  to reduce aliasing. Past one cycle, a small residual can remain.
- [x] Evaluate a cosine palette that fades fully to its centre colour past
  one cycle per sample. It was not added; see the
  [negative results](negative_results.md#colour).
- [ ] Benchmark faster sRGB conversions.
- [x] Add exact signed distances for [ellipses](../lib/sdf.md#sdf-primitives--fn-sdf_ellipse),
  [spheroids](../lib/sdf.md#sdf-primitives--fn-sdf_spheroid) and a regular
  [dodecahedron](../lib/sdf.md#sdf-polyhedra--fn-sdf_dodecahedron).
- [x] Add an exact signed distance function for a regular
  [tetrahedron](../lib/sdf.md#sdf-polyhedra--fn-sdf_tetrahedron).
- [x] Add an exact signed distance function for a regular
  [icosahedron](../lib/sdf.md#sdf-polyhedra--fn-sdf_icosahedron).
- [x] Add exact 2D signed distances for any [triangle](../lib/sdf.md#sdf-primitives--fn-sdf_triangle),
  [pie slices, ring sectors and arcs](../lib/sdf.md#sdf-primitives--fn-sdf_sector)
  and [regular polygons](../lib/sdf.md#sdf-primitives--fn-sdf_regular_polygon).
- [x] Add [exact pixel coverage](../lib/draw.md#module-drawcoverage) for edges,
  lines, boxes and polygons.
- [x] Add [constant-width lines and joins](../lib/draw.md#module-drawstroke) that
  handle endpoints behind the camera.
- [x] Add [stripes, grids and checkerboards](../lib/draw.md#module-drawpattern)
  averaged over a pixel, and the [two-circle radial gradient](../lib/draw.md#module-drawgradient).
- [x] Check [neighbouring cells](../lib/sdf.md#module-sdfoperators) when
  repeating asymmetric shapes.
- [x] Test that exact signed distances have unit gradients where smooth
  and change by at most the distance between sample points.
- [x] Add [B-splines](../lib/curve.md#module-curvebspline),
  [curvature](../lib/curve.md#module-curvecurvature), [bounding boxes](../lib/curve.md#module-curvebounds)
  and [closest points](../lib/curve.md#module-curveclosest_point) for curves.
- [x] Add [Gaussian](../lib/curve.md#curve-bezier_patch--fn-bicubic_bezier_patch_gaussian_curvature)
  and [mean](../lib/curve.md#curve-bezier_patch--fn-bicubic_bezier_patch_mean_curvature)
  curvature for Bézier patches.
- [x] Add an [analytic damped spring solver](../lib/animation.md#module-animationspring)
  that stays accurate near critical damping.
- [x] Add [smooth rotation keyframes](../lib/transforms.md#transforms-quaternion--fn-quat_hermite)
  and [linear and dual quaternion skinning](../lib/animation.md#module-animationskinning).
- [x] Add [Penner’s elastic easing, back overshoot constants and out-in curves](../lib/animation.md#module-animationpenner).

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
- [ ] Add exact circle coverage to [`draw::coverage`](../lib/draw.md#module-drawcoverage),
  and segment counts to `curve` for flattening Bézier curves within a tolerance.
- [ ] Evaluate separate ID reservation and claim calls and versioned IDs for reuse.
- [ ] Add graph contraction and multilevel coarsening if capped label
  propagation leaves cuts well short of a multilevel partitioner. Decide
  then whether graphs become a package of their own.
- [x] Add [second derivatives for 1D value noise](../lib/noise.md#noise-value--fn-value_noise_second_derivative)
  and [ping-pong and weighted fractal sums](../lib/noise.md#module-noisefractal).

[Library reference](../lib/README.md) · [Negative results](negative_results.md)

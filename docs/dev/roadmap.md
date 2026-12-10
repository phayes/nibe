# Nibe Roadmap

Delete sections and revise roadmap as tasks are completed.

## Next

The next work to start. Details are in the linked sections below.

MOPMesh changed direction on 8 December 2026 (see
[MOPMesh adoption](#mopmesh-adoption)). Its spike branch builds on a wgpu fork
with the draft Naga inline pass, and its new core is written with
storage-pointer functions, so it needs WGSL's `unrestricted_pointer_parameters`
language feature throughout.
Library work next, in order:

1. [x] **A `nibe_gpu` crate MOPMesh can depend on by path** (MOPMesh
   adoption A). Done in `crates/nibe_gpu`: a build script packages
   `shaders/` with `wesl`'s `PackageBuilder`.
2. [ ] **Admission in a stable order for ID counters** (MOPMesh adoption
   E), needed when MOPMesh adds edge splits and face insertion. Lane order
   is stable only if requests reach the lanes in a stable order, which
   MOPMesh's candidate lists do not guarantee; settle the form with MOPMesh.
3. [ ] **Device-wide algorithm convention** (MOPMesh adoption D), then port
   MOPMesh's `radix_sort`, `scan` and `reduce`. No longer first: MOPMesh
   needs it for its device tier, which comes after its workgroup tier.

`collections::device::hash_map`, the atomic `collections::device::bitset`
operations and `collections::device::id_counter` (ID allocation for MOPMesh's
growth phase) are done.

Also: the arena-backed workgroup sort needs fresh performance measurements
after its scratch allocation and synchronization changes. Measure the cost of
the scratch pools at 128 and 256 lanes as well: MOPMesh's new flat kernel
keeps its own scratch in storage, but reaches `workgroup::scratch` through
the reductions and `allocate_ranges_ordered`.

Items 1 to 3 under [Textures and grids](#textures-and-grids) are done; item 4,
functions that take textures, needs its policy decided first.

## Collection interfaces

Collection handles use scope names: `WorkgroupHashMap`, `WorkgroupBitset`,
`WorkgroupIdCounter` and `WorkgroupHistogram`. Caller-managed descriptors use
`Raw`, including `RawWorkgroupHashMap` and `RawDeviceHashMap`. Shared workgroup
result types and constants live in the default modules and are imported by the
raw modules.

- [ ] **Recommended device map.** Reserve `DeviceHashMap` for an interface
  that handles ordinary key/value operations. The current `RawDeviceHashMap`
  exposes entry indices and leaves value access to the caller.

## Shared workgroup arenas

`workgroup::arena` provides collective allocation over caller-owned workgroup
storage from two ends: a stack for temporary regions, released in reverse
order, and a pool of fixed-size blocks, released in any order. Both scratch
buffers in `workgroup::scratch` use it. The core checks capacity; callers
enforce ownership and release order. Arenas retain their largest allocation
shortfall and can merge it into caller-owned storage atomics for host
readback and retry.

Done: workgroup collections and histograms in two layers. `collections::workgroup::raw`
and `collectives::raw::histogram` take the caller's buffers; `collections::workgroup`
and `collectives::histogram` place their storage in the scratch buffers and take
only a handle. Storage-buffer collections are in `collections::device`. See the
[workgroup memory note](ideas/workgroup-memory-model.md).

- [ ] **Sort memory variants.** Rework the workgroup sort to a low-memory
  default and a separately named fast variant, as the workgroup memory note
  describes, so sorts coexist with live pool claims at the default sizes.

Done: Nibe uses the published [`workgroup`](https://phayes.github.io/workgroup/)
package for `context`, `arena` and `scratch`. Scratch acquires return an
`Allocation`; default-layer handles hold one and their release functions
return the release result.

- [ ] **Re-add scratch tags.** Nibe used to tag each public function with the
  scratch buffers it reaches (`@scratch`), rendered into the API reference and
  checked by `nibe check` with Naga's analysis. The tags were removed when Nibe
  moved to the `workgroup` package and released Naga, which cannot validate the
  allocators yet. Bring them back once a checker can see the buffers again,
  either after gfx-rs/wgpu#5158 ships or through niffer.
- [ ] **Run the ignored Rust GPU tests.** Rust tests that reach a function
  taking a pointer argument are `#[ignore]`d until released Naga supports
  `unrestricted_pointer_parameters`
  ([gfx-rs/wgpu#5158](https://github.com/gfx-rs/wgpu/issues/5158)). Remove the
  ignores then, and move niffer off its wgpu fork.

- [ ] **Host-side lifetime checking.** Define module contracts for claims,
  borrowing, and releases, then check composed entry points for overlapping live
  regions, stale uses, and invalid release order. Distinguish proven-safe paths
  from unsupported control flow. Calculate peak capacity, including nested
  calls; explore assigning static offsets when sizes and lifetimes permit it.
- [ ] **Optional runtime debug checks.** Track live claims and generations to
  diagnose double releases, wrong-arena releases, invalid release order, stale
  handles. Use checked or instrumented accesses for bounds and
  use-after-release detection; raw buffer accesses bypass handle checks. Keep
  debug bookkeeping optional and preserve collective uniformity on failure.

## Textures and grids

Functions for images and volumes treated as 2D and 3D grids, whether stored in
textures or in buffers laid out as grids. Items 1 to 3 are value-level: they
take values the caller has already loaded, so they need no texture parameters
and also work on buffer data. They are high value; start them soon. Item 4
comes later.

1. [x] **Texel coordinate math.** Done: `sampling::texel` (UV and texel
   conversion, mip sizes and counts, float repeat, mirror-repeat and
   clamp-to-edge), and `reflect_index`, `mirror_clamp_index` and the
   clamp-to-border `border_index` in `memory::stride`.
2. [x] **Manual filtering weights.** Done: `sampling::filter_weights`
   (corner texels and fractions, cubic B-spline and Catmull–Rom weights, and
   hardware linear taps: 2 per axis for the B-spline, 3 per axis for
   Catmull–Rom, derivative weights for both, and Mitchell–Netravali `(B, C)`
   weights and their derivatives, B-spline second-derivative weights for
   Hessians, and B-spline derivative linear taps). Follow-ups: a note or
   prefilter pass for the interpolating B-spline; and Csébfalvi's 2-, 4- or
   8-fetch Catmull–Rom, which needs a checkerboard-modulated texture.
3. [x] **Grid stencils.** Done: `diff::stencil` (central-difference gradient
   in 2D and 3D, 5-point and 7-point Laplacian, divergence and curl, from
   neighbour samples), and Sobel, Scharr and Prewitt gradients in
   `filtering::edge`, with 3D Sobel and a separable 3D extension of Scharr.
   Follow-ups: Farid–Simoncelli derivative filters, Scharr's published
   optimised 3D kernels, and per-channel versions for colour samples. The
   non-separable 1/3/6 3D Sobel kernel of older ITK was considered and
   dropped: it matters only for matching old ITK results, which the
   `sobel_gradient_3d` docs already warn about.
4. [ ] **Later: functions that take textures.** These would be the first Nibe
   functions with resource parameters, for example `textureLoad`-based
   bilinear and trilinear filtering with a boundary mode on `texture_2d<f32>`
   and `texture_3d<f32>`, and bicubic filtering through a sampler. Decide the
   policy first: which texture types and formats to support, and how the
   templates name them (`src/types.toml` has no texture types). Follow the
   texture rules in the
   [contract guide](../contributing/contracts.md). Build them as thin
   wrappers over items 1 and 2.

Also later: a workgroup tile-with-halo loader for 2D convolution, as a
collective.

Not planned: storing large matrices in textures for linear algebra. Storage
buffers suit that better in WebGPU, where read-write storage textures support
only a few single-channel 32-bit formats.

## TODO

Decisions to revisit. None blocks the work above.

- [ ] **Review `src/shaders/identity.j2`.** This shared template file holds the
  identity table for `sum`, `product`, `min` and `max`, used by the reductions
  and the scans, and the one spelling of the largest finite `f32`, also used
  by `geom::box`. It replaced
  two copies of the same table. Decide whether a shared file is the right
  home, or whether each template should state its own identities.
- [ ] **Explain the `bitcast` identity in the reduction and scan docs.** For
  `f32` minimum and maximum, the docs tell inactive lanes to pass
  `bitcast<f32>(0x7f7fffffu)`, with no word on what it is. The value is the
  largest finite `f32`, written from its bits because the `wesl` linker
  rewrites the decimal literal into one Chrome rejects (see the
  [draft known issue](issues/wesl-f32-max-known-issue.md)). Two things to
  settle together:
  - *The gloss.* Say "the largest finite `f32`" beside the expression, either
    inline or on a line of its own.
  - *Where the identity sits.* It is inline in the "caller must" list, so that
    list item differs per type and the reference repeats the whole list under
    every type. On its own line after the list, the list is identical across
    types and appears once per function family.
  Revert to a decimal literal once the linker is fixed; the
  [draft upstream issue](issues/wesl-f32-literal-upstream.md) is not yet
  posted.
- [ ] **Hexadecimal float literals in `wesl`.** `wgsl-parse` applies the `p`
  exponent as a power of 16, although the required base is 2 (see
  [known issues](../known_issues.md#hexadecimal-float-literals-in-wesl)). The
  [draft upstream issue](issues/wesl-hex-float-upstream.md) is not yet posted.
- [ ] **Workgroup sort speed-ups already ruled out.** Follow-ups to
  `sort_segment_u32` (MOPMesh adoption F) should not revisit these. Several keys per
  invocation was considered and dropped: its speed benefit was too small to
  justify the extra workgroup memory. Tried and dropped on M1 Max: 4-bit digit
  passes with
  `subgroupBallot` (a digit pass costs about four one-bit passes) and packing
  key and origin into one exchange (slower).
- [ ] **Apple Metal two-word workgroup exchanges.** The sort exchanges one word
  at a time to avoid a compiler defect at 17 to 31 lanes (see the
  [write-up](issues/metal-vec2-threadgroup-exchange/README.md)). Recheck on
  new macOS releases and remove the workaround once fixed.
- [ ] **Make the workgroup stats reductions robust to fast math.**
  `reduce_online_stats` and `reduce_online_covariance` correct their mean with
  `(lane_mean - rough_mean) - correction`, which Metal's fast math may regroup
  so that the correction is lost (see
  [known issues](../known_issues.md#fast-math-on-metal)). Some of their vector
  `small_spread_large_base` tests fail on an Apple M1 Max and are left failing
  until this is fixed. A likely fix: subtract a shift every lane shares, such as
  the mean of the first non-empty lane, before reducing, so the reduction works
  on small values and needs no order-sensitive correction. It costs one
  broadcast. Measure its speed, then remove the known issue.

## MOPMesh adoption

MOPMesh (`/opt/mopmesh`) is the first intended consumer. It uses the same WESL
version as Nibe. Its spike branch builds on the same wgpu fork commit as
niffer, which runs Nibe's shader tests (see C below). Importing Nibe
remains future work.

**MOPMesh's direction, decided 8 December 2026** (its
`docs/refactor_plan.md` has the details):

- It will have two supported tiers on one flat mesh layout. In the
  *workgroup tier*, one workgroup owns one whole mesh and many meshes run at
  once. In the *device tier*, one mesh spans many workgroups as patches with
  ribbons.
- The workgroup tier comes first. Its kernel takes the caller's buffers by
  storage pointer and keeps its claim tables and candidate lists in storage.
  The spike's version declared about 20 bytes of workgroup memory of its
  own.
- The device tier is rebuilt later on the workgroup tier's kernel.
- MOPMesh's existing patch code is frozen until then and will not be ported
  to Nibe.
- MOPMesh takes Nibe as a path or git dependency on this repository, so the
  two can change together.

What this changes below:

- The replacement table at the end of this section was written against the
  frozen patch code. Its value-level rows still apply. The rows for
  `patch_map.wesl`, `local_query.wesl`, `exclusive_scan_64`,
  `build_patch_rows.wesl` and `radix_sort.wesl` have no counterpart in the
  workgroup tier and wait for the device tier.
- The workgroup tier is expected to use `workgroup::context` and
  `workgroup::dispatch`, `hash::integer`, `collectives::broadcast`, `reduce`
  and `allocate`, `collections::bitset` and `collections::device::bitset`,
  `collections::device::id_counter`, `geom::triangle`, `geom::delaunay`,
  `math::vector` and `bits::float`.
- B's migration guide is still needed, for the `WORKGROUP_SIZE` override,
  `WorkgroupContext`, and sizing the scratch pools for the collectives that
  use them. MOPMesh turns off wgpu's workgroup zero-fill in its legacy
  pipelines; the guide should say that kernels reaching Nibe scratch need it
  on.

These are the preconditions for bringing its utility functions into Nibe and
switching MOPMesh over:

A. **Packaging.** `nibe package cargo` and `nibe package npm` build the
   packages (see the [architecture guide](../contributing/architecture.md#distribution-boundary)),
   and `nibe_gpu` 0.1.1 is published on crates.io and npm. That release
   predates the `workgroup` module (context, arena, scratch, dispatch) and the
   named wide-integer types, so MOPMesh needs the next release. Still to do:
   test that a clean consumer project can import `nibe_gpu::...` from each
   package, including that the npm per-module bundles link as one package.

   Done: `crates/nibe_gpu` is a crate a consumer can take as a path or git
   dependency. Its build script scans `shaders/` with `wesl`'s package
   builder (see the [architecture guide](../contributing/architecture.md#distribution-boundary)).
   `wesl` 0.6's package validation checks raw module sources only, with no
   feature flags and without dependencies, so it proves nothing about
   linking; the crate's tests and MOPMesh's link actual consumer kernels
   instead.

B. **Workgroup configuration migration.** MOPMesh fixes workgroup sizes in the
   shader (`@workgroup_size(64)`, `PATCH_LANES`) and indexes with
   `local_invocation_index`. Nibe collectives need the `WORKGROUP_SIZE`
   override, `WorkgroupContext` and pools sized for the `workgroup::scratch`
   arenas. Write a migration guide for consumer entry points, including how to
   size the scratch pools and handle `ARENA_EXHAUSTED`. Core items 2
   (`public import`) and 3 (1D-only subgroup context) also affect this.

C. **Policy for caller-owned storage.** MOPMesh's buffer helpers (the hash map
   in `patch_map.wesl`, bitset words, atomic claim loops) bind their buffers at
   fixed group and binding slots.

   Decided: value-level helpers (probe sequence, bit word and mask, slot
   math, the value transform inside a compare-and-exchange loop) work with any
   compiler; the caller declares its own buffer and does the loads, stores and
   atomics. Functions that take a storage pointer and do the loads, stores and
   atomics themselves (for example a complete hash-map insert or float atomic
   add) are built on those helpers and sit beside them with no flag or gate.
   They need WGSL's `unrestricted_pointer_parameters`; a compiler without it,
   such as released Naga, rejects a shader that calls one. See E.

   Nibe builds on released wgpu. niffer, which runs the shader tests, builds
   on `phayes/wgpu` branch `nibe/inline-pass-31` (wgpu 31), the draft Naga
   inline pass ([gfx-rs/wgpu#10355](https://github.com/gfx-rs/wgpu/pull/10355))
   that implements the feature. Move niffer back to a crates.io wgpu once the
   feature ships in a release.

   Done: the pattern is in the
   [contract guide](../contributing/contracts.md#storage-the-caller-owns), and
   `collections` follows it.

D. **Convention for device-wide algorithms.** Radix sort and multi-block scan
   and reduce need several kernels plus host scheduling. The
   [architecture guide](../contributing/architecture.md) keeps scheduling out
   of shader modules but defines no form for it: kernels with documented host
   steps, or a Rust host helper as well. Decide before porting MOPMesh's
   `radix_sort`, `scan` or `reduce`. Storage pointers now allow the first
   form without fixed bindings: each kernel body is a function that takes its
   buffers as pointers, and the caller writes the entry points and bindings.
   MOPMesh needs this for its device tier (partitioning large meshes), after
   its workgroup tier.

E. **Storage-pointer collections and atomics** (need
   `unrestricted_pointer_parameters`; built on the value-level helpers of C).
   From MOPMesh's `patch_map.wesl` and its growth phase.

   Done: `collections::device::hash_map`, a stable-slot concurrent hash table
   (see the [design note](ideas/gpu-hash-map.md)); atomic set, clear, claim and
   count in `collections::device::bitset` and, for workgroup memory,
   `collections::workgroup::raw::bitset`; and
   `collections::device::id_counter`, which hands out consecutive IDs from a counter
   with a capacity check (`id_counter_take` all or nothing,
   `id_counter_take_up_to` partial, `id_counter_take_batch` one request per
   workgroup), and adds refused IDs to a saturating word for the host. The
   `id_counter_set_take` family takes IDs from 2 to 4 counters at once
   (vertex, edge and face), all or nothing or as many units as fit, with
   workgroup batch forms, and never leaves IDs unused. Each counter in a set
   needs a third, reserved word, so MOPMesh's allocator block grows by one
   word per counter.

   Still to do:
   - [ ] ID allocation follow-ups:
     - Admission in lane order (needed by MOPMesh's workgroup tier for
       splits and face insertion, so that the same edits win on every run):
       admit a workgroup's lanes while they fit, including partial admission when the counter is nearly full. `id_counter_set_take_up_to_batch` grants a partial total but
       shares it out in unspecified order; a form built on
       `allocate_ranges_ordered` would give the lower lanes priority and the
       same winners on every run.
     - Free lists for recycled IDs (the particle "dead list" pattern), when
       MOPMesh recycles IDs, with a way to tell a retired ID from its reuse.
     - Separate reserve and claim calls for counter sets, so a caller can
       resolve conflicts between admitting and claiming, if MOPMesh needs it.
     - A test of counter-set contention across several workgroups, which
       needs a new test fixture.
     - Reserving room with a counter before a bitset search (as ScatterAlloc
       and LLVM's GPU allocator do).
   - [ ] Hash table follow-ups from the design note: a bucketed cuckoo table
     for build-then-query use at high load, wide keys through record IDs, a
     version over the workgroup scratch pool, a helper that records "table
     full" for the host to read back, and Rust host code for the hash and
     probe sequence so CPUs can build and read tables.
   - [ ] Bitset follow-ups: claiming several bits of one word with one
     `atomicOr`, a claim batched across a subgroup, deferred release for hot
     words, and summary levels for large, nearly full bitsets.
   - [ ] The `atomic` module's compare-and-exchange loop and float atomics
     (Phase 2 below).

F. **Sorting rows longer than the workgroup.** Done: `sort_segment_u32` in
   `collectives::sort` sorts a segment of a storage buffer of any length
   into another buffer (see the
   [long-row sort note](ideas/long-row-sort/README.md)). Follow-ups, each
   waiting on a measured need in MOPMesh:
   - [ ] a key-value variant, or one that returns each key's original index;
   - [ ] several short rows per workgroup, for rows much shorter than the
     workgroup;
   - [ ] merge rounds for rows of many runs;
   - [ ] copying already-sorted runs straight through;
   - [ ] radix sorting within a run for small keys;
   - [ ] staging runs in spare scratch to cut storage reads.

Once A lands, MOPMesh can replace these helpers with existing Nibe functions
(check that semantics match for each pair):

| MOPMesh | Nibe |
| --- | --- |
| `map_hash` | `hash::integer` `lowbias32_u32` (same constants) |
| `order_bits`, `unorder_bits` | `bits::float::ordered` `encode_ordered_f32`, `decode_ordered` |
| `exclusive_scan_64` (prefix and total) | `collectives::allocate` `allocate_ranges_ordered` |
| `broadcast` (`flip_pass`, `cavity_migrate`) | `collectives::broadcast` `broadcast` |
| `flat_index`, `flat_group` | `workgroup::dispatch` `linear_invocation_index` |
| `normalize_or_zero` | `math::vector` `normalize_or_zero` (returns zero below a squared length of 2^-102, where MOPMesh only checks for exactly zero) |
| `morton_spread_10`, `morton_code_30` | `bits::interleave` `spread_bits_3d`, `interleave_3d` |
| `morton_cell` with `morton_code_30` | `spatial::morton` `morton_code_3d` (no 1e-30 extent floor, so very small boxes give different codes) |
| `reduce` (operation chosen by override) | `collectives::reduce` |
| `triangle_centroid`, `triangle_area_vector`, `triangle_normal`, `triangle_area` | `geom::triangle` |
| `edge_length` | the builtin `distance` |
| `same_coordinate`, `same_position` | `bits::float::compare` `same_value_bits` |
| `mask_word`, `mask_test`, `mask_words` | `collections::bitset` |
| `free_bit` (`flip.wesl`) | `collections::bitset` `bitset_first_clear` |
| `flip_priority` | `hash::integer` `lowbias32_u32(index ^ seed)` |
| `is_finite_position` | `all(is_finite_bits_vec3u(bits))` from `bits::float::classify` |
| `vv_clear`, `vv_count_edge`, `vv_plan`, `vv_scatter_edge` (`local_query.wesl`) | `collectives::histogram` (or `collectives::raw::histogram` for caller-placed storage) `histogram_begin`, `_add`, `_finish`, `_read`, `_claim_start`, `_claim` with 256 bins (needs the `unrestricted_pointer_parameters` flag) |
| `CsrRow`, `row_from_count`, `row_length` | `collections::csr` |
| `map_find`, `map_set`, `map_claim`, `map_erase`, `map_clear` (`patch_map.wesl`) | `collections::device::hash_map` `hash_map_find`, `hash_map_insert_exclusive`, `hash_map_insert_if_absent`, `hash_map_erase`, `hash_map_clear`, keeping MOPMesh's header, erase counter and `map_take` (needs the flag) |
| Atomic claim loops on bitset words (`flip.wesl`, `cavity_migrate.wesl`) | `collections::device::bitset` `bitset_try_set`, `bitset_try_clear`, `bitset_claim` (needs the flag) |
| `count_digits` (`radix_sort.wesl`) | `collectives::histogram` `histogram` with 16 bins (needs the flag) |
| `scatter` rank (`radix_sort.wesl`) | `collectives::sort` `count_bucket_rank_u32` up to 64 lanes, `bucket_rank` with 16 buckets above (needs the flag) |
| `sort_rows` (`build_patch_rows.wesl`) | `collectives::sort` `sort_segment_u32` for rows of any length (needs the flag); for rows that fit one workgroup, also `count_sort_rank_u32` or the radix ranks |
| The opposite-angle rule in `examples/shaders/delaunay.wesl` | `geom::delaunay` `delaunay_flip_needed` (takes tan of the tolerance) |

Handles, `edge_group`, and the patch, flip and cavity topology code are
mesh-specific and stay in MOPMesh.

## Core

1. Benchmark and test the subgroup paths on backends other than Metal. All
   were tuned and tested only on one M1 Max, with 32-lane subgroups whose
   lanes always follow `ctx.index` order. Confirm these cutoffs elsewhere:
   - The reduction's second stage switches from a tree to reading every
     partial above 128 invocations.
   - `reduce_argmin` and `reduce_argmax` use their fused subgroup path only
     above 256 invocations, and a tree of (value, index) pairs below
     (measured with `f32` only; 257 to 319 invocations were not measured).
   - Vector min and max scans use their subgroup path only above 128
     invocations (measured with `vec4f` only).
   - `reduce_min_max` and `reduce_sum_count` were compared with separate
     calls for `f32` and `vec3f` only.

   Also exercise what the M1 can't: subgroups wider than 32 lanes (ballot
   words beyond the first, shuffle distances 32 and 64), subgroups whose
   active lanes don't lead them or aren't full, and out-of-order layouts.

2. Allow `public import` re-exports in generated modules. The pinned wgslfmt
   parser rejects them, so rendering fails; update the pin once upstream
   accepts them. Until then, `public import` appears only in doc examples and
   in the entry points that callers write.

3. Workgroup configuration follow-ups:

   - Extend subgroup-context coverage beyond Naga's 1D restriction and validate on hardware Vulkan and DX12; CI covers only the
     lavapipe software Vulkan driver.
     Keep optional feature selection in the host; runtime subgroup topology comes
     from WorkgroupContext.

4. Oracle testing: check shader functions against established third-party Rust
   crates on many inputs, beyond the hand-picked literals in the shader tests.

   - Compute the reference values once with the oracle crate and commit them
     as literals in a shader test, naming the crate and version, as
     `hash/vector_oracle.test.wesl.j2` does.
   - Use only existing, maintained crates that expose the same function. Where
     no crate does, don't write a Rust reimplementation as the oracle; rely on
     the shader tests.
   - Done for `hash`: xxHash32 against `twox-hash` and `fmix32` against
     `murmur3`.
   - Later candidates: other modules with an exact or tightly bounded
     reference, such as the wide-integer arithmetic and `bits`.

5. Implement full lib, including porting shaders from bevy and other compatibly
   licensed sources.

    Port from [koole/wgsl-fns](https://github.com/koole/wgsl-fns): the
    [wgsl-fns porting plan](roadmap_wgsl-fns.md) sorts its catalogue into
    functions to port directly, functions to port from a reference
    implementation instead, and functions to skip, with licensing notes and the
    phase each one belongs to. When a phase below starts, take its rows from
    that page.

    Each phase lists what is left. The [library reference](../lib/README.md)
    lists what has shipped.

    ## Phase 1 — Fundamental basics

    Phase 1 is complete.

    Done: `math` (consts, float comparison, reciprocal, rounding, sign, stable
    arithmetic including `sigmoid` and its derivative, integer arithmetic, division, numeric and wide integer
    helpers including signed 64-, 128- and 192-bit arithmetic, `inverse_lerp`,
    `remap`, fade curves with derivatives, `smootherstep`, bilinear blending,
    vector helpers including `project`, `reject`, `perp` and 2D `cross`,
    complex numbers with roots of unity), `bits` (fields, masks,
    alignment, powers of two, interleaving, float classification, ordered
    floats), `hash` (integer, vector and float hashes, signed-cell hashes, the
    xxHash32 family, with oracle tests against `twox-hash` and `murmur3`) and
    `memory` (multidimensional indexing and strides).

    Operations WGSL already provides as builtins (`reverseBits`, `extractBits`, `insertBits`, `countOneBits`, `dot` for stride offsets) are not wrapped.

    ## Phase 2 — GPU basics

    Done in `dispatch` and `collectives`: dispatch indexing, workgroup reductions (sum, product,
    min, max in `collectives::reduce`, with sum, min and max also on vectors),
    bitwise AND, OR and XOR reductions, argmin and argmax (`reduce_argmin`,
    `reduce_argmax`), fused reductions that combine two values in one pass
    (`reduce_min_max`, `reduce_sum_count`; see the
    [measurements](ideas/fused-reductions/README.md)), inclusive and exclusive scans (sum, min and max, on
    scalars and vectors), segmented scans and reductions
    (`collectives::segmented`), a whole-workgroup k-ary search over sorted
    keys (`collectives::search`), broadcast, vote predicates (`all_true`, `any_true`, `count_true`), range
    allocation in any order (`allocate_ranges`) and in lane order
    (`allocate_ranges_ordered`), a sum scan with its total
    (`inclusive_scan_sum_total_u32`), histograms with 16, 256 or
    `WORKGROUP_SIZE` bins (one-shot, or accumulated in steps with `_claim` to
    fill per-bin lists), bucket rank, the radix sort ranks (`sort_rank_u32`,
    `sort_rank_bits_u32`), the counting ranks (`count_sort_rank_u32`,
    `count_bucket_rank_u32`), and `sort_segment_u32` for rows longer than the
    workgroup. Under `subgroups`, scans, segmented scans,
    histogram totals, reductions and argmin/argmax have subgroup paths, checked
    against the lane layout where order matters.

    Remaining:

    - atomic — Compare-and-exchange utilities, atomic floating-point operations
      implemented through integer atomics, and synchronization contracts.
      Planned with MOPMesh adoption E. The compare-and-exchange loops written
      so far live with their users: `collections::device::hash_map`, and
      `collections::device::id_counter` for MOPMesh's ID allocation. Float atomics stay deferred: `centroid_bounds` uses plain
      `atomicMin` and `atomicMax` on `encode_ordered` bits, and vertex normals
      are gathered without atomics.
    - Device-wide radix sort (MOPMesh `radix_sort.wesl`) needs MOPMesh
      adoption D. It spans several dispatches, so it is not a workgroup
      collective; choose its module when it is designed.

    ## Phase 3 — Math basics

    Done: `encoding` (quantization, normalized integers, octahedral,
    hemi-octahedral and spherical-cap encoding, magnitude-ordered vector
    packing for `atomicMax`, value-and-delta pairs in `encoding::pack`, and
    `rgb9e5ufloat`, `rg11b10ufloat` and `rgb10a2unorm` texel words in
    `encoding::texture_format`; ordered floats live in
    `bits::float::ordered`), `diff::stencil` (grid
    stencils: central-difference gradient, Laplacian, divergence and curl),
    `rand` (PCG32 generator,
    uniform, Gaussian and exponential distributions, low-discrepancy sequences including the
    Fibonacci sphere, triangle, disk and sphere sampling, stratified values, and
    categorical choice by weight or by conditional probability, and the
    Philox4x32 counter-based generator in `rand::philox`), `hash::integer`
    additions (XOR hash combine, a stateless counter stream, rendezvous
    scores and slot choice, weighted rendezvous scores, and JumpBackHash
    slot choice for any `u32` slot count), `stats`
    (online mean, variance, covariance, skewness and excess kurtosis with
    merging, and workgroup-wide combination of one accumulator per invocation)
    and `linalg` (2×2, 3×3
    and 4×4 inverse, cofactor and adjugate matrices, outer products, the
    cross-product matrix).

    Remaining:

    - linalg — Decompositions, linear systems and eigenvalues.
    - rand — The exponential distribution's PDF and CDF, and the truncated
      (pbrt's "trimmed") exponential with its PDF and CDF, are done in
      `rand::distribution`. A log-density was considered and dropped: the
      samplers never return `rate * x` above about 22, so their own samples
      never underflow, and callers can write `log(rate) - rate * x` themselves.
      `hash::integer` keeps its own private `-ln` of 32 random bits for
      weighted rendezvous scores, the same value as `exponential_f32(~bits,
      1.0)`. It stays separate on purpose: `hash::integer` imports nothing,
      its branch is cheaper per slot than the branch-free `select`, and it
      claims a few ULP where the public function promises 2^-19. Revisit if
      a shared lower-level home for the kernel appears.
    - diff — Jacobians, higher-order and one-sided differences, and
      stencils beyond `diff::stencil`.

    ## Phase 4 — Geometry and data structures
    Done: `geom` (triangle centroid, area, signed area, quality, normal, corner
    angle and cotangent in 2D and 3D; the Delaunay edge test; axis-aligned
    boxes with a ray test, intersection, centre, half-extents, padding by a
    distance or by ULPs, and affine transforms; exact orient2d, incircle, orient3d and insphere on
    integer grid coordinates with `f32` estimates; barycentric coordinates,
    point in triangle, interpolation and plane height and gradient; segment
    closest points, distances and 2D intersection; circumcentre and
    circumradius; 2D line intersection and point–line distances), `transforms`
    (quaternions, rotations, orthonormal, tangent and look-at frames, similarity
    and affine transforms, normal transforms, projection matrices, linear depth
    and motion vectors, spherical and cylindrical coordinates), `math::vector` `angle_between`, `collections` (bitset
    with atomic set, clear and claim, CSR rows, hash-table probing, a
    concurrent hash table, a step-at-a-time binary search over sorted
    keys), `spatial` (bounded and unbounded grid cells and cell ranges,
    32-bit 2D and 3D and 64-bit 3D Morton codes with hierarchical cell
    ranges, shifted copies and box queries on codes, cell hashing,
    neighbourhood offsets, value-level LBVH node search over 32- and 64-bit
    keys), 64-bit bit interleaving in `bits::interleave`, ULP stepping in
    `bits::float::ulp`, circle tests in `geom::circle` and sphere tests in
    `geom::sphere` (exact on integers), planes and ray–plane intervals in
    `geom::plane` with `plane_transform`, frustum extraction, corners and
    bounds, and sphere, box and oriented-box culling in `geom::frustum`, a
    conservative ray–box interval in `geom::box`, watertight ray–triangle intersection and closest point
    on a triangle in `geom::triangle`, and exact fraction and lexicographic
    comparison in `math::integer`.

    Remaining:

    - geom — The rest of procgena area 3: BVH traversal steps (see the
      [procgena porting plan](roadmap_procgena.md)). Segment–triangle
      crossing is done in `geom::triangle`. Its follow-ups: an exact grid
      variant with symbolic perturbation (Simulation of Simplicity,
      Edelsbrunner and Mücke 1990), so a segment through a shared edge
      crosses exactly one triangle of a consistently wound mesh; and a
      prepared-segment variant for testing one segment against many
      triangles. Don't add a float tie-break that nudges vertices to settle
      exact-zero edge values: several patents claim that trick.
    - geom — A prepared-ray variant of `box_ray_interval_conservative` for
      BVH loops, with the reciprocal direction padded once per ray (Ize's
      second method). Keep the division form's error bound: a precomputed
      reciprocal fused with the origin term has unbounded error (Ize's 2015
      correction).
    - geom — Frustum follow-ups for `geom::frustum`:
      - a corner test for oriented boxes, projecting the frustum corners onto
        the box's own axes;
      - an exact separating-axis test as an option, with the frustum's edge
        axes;
      - frustum corners from the inverse clip matrix, if they prove more
        accurate than intersecting planes for narrow fields of view.
    - geom — Ray–triangle follow-ups: an exact fallback when an edge value
      rounds to zero (Woop et al. recompute in double precision, which WGSL
      lacks; for segments on integer grid coordinates, the exact grid test
      `triangle_segment_crossing_grid_i32` in `geom::triangle` already serves),
      and an error bound on `t` so secondary rays can avoid hitting the
      surface they start on.
    - collections — Queues and sparse arrays. A hash set is
      `collections::device::hash_map` with one word per entry, or a raw workgroup
      `hash_map` with no value words; its follow-ups are under MOPMesh
      adoption E.
    - collections — A dedicated workgroup hash set, designed independently of
      the hash map. Without values, keys need not keep stable slots, so a set
      can relocate them: bucketed cuckoo tables (as in BGHT) for higher load
      and bounded lookups, two packed 16-bit keys per word, or a bitset when
      the key range is small. Offer a default layer over `atomic_scratch` and a
      raw layer, as for the other workgroup collections. Possibly double hashing for the device hash map, which the
      workgroup map uses, once host builders and readers can follow it.
    - spatial — Device-wide BVH build (needs adoption D) and traversal.

    At this stage, Nibe should provide most of the foundational functionality required by MOPMesh.

    ## Phase 5 — Advanced mathematical algorithms

    Done: `curve` (quadratic and cubic Bézier with derivatives and de Casteljau
    split, Hermite and Catmull–Rom, arc length by Gauss–Legendre quadrature,
    rotation-minimizing frames, bilinear and bicubic Bézier patches with first
    and second partial derivatives and normals) and `noise` (split coordinates; gradient, 1D to 3D
    value, seeded simplex, cellular, and periodic gradient and value noise; 2D and 3D fBm, ridged,
    turbulence and domain warp, and 2D derivative-damped fBm), and `colour` (sRGB transfer curves extended to
    negative values, with `vec4f` variants that leave alpha unchanged,
    Rec. 709 luminance, cosine palette, and in `colour::adjust` retinting,
    luminance-preserving tint and luminance banding; HSL and HSV with hue
    rotation and shorter-arc hue blending in `colour::hsl_hsv`; Reinhard,
    extended and luminance Reinhard, Narkowicz's ACES fit, Hable and
    exponential tone mapping in `colour::tone_map`), and `signal::window`
    (sine, Hann, Hamming, Blackman, Blackman–Harris, Nuttall,
    Blackman–Nuttall, flat top, Tukey, triangular, Welch, Gaussian and Lanczos
    windows). See the
    [procgena porting plan](roadmap_procgena.md) for deviations and what
    remains from procgena.

    Remaining:

    - numerics — Root finding, numerical integration, optimization and differential equation solvers.
    - signal — Fourier transforms, convolution and correlation. Window
      functions are done in `signal::window`.
    - curve — Follow-ups to `curve::bezier_patch`:
      - Waiting for a user who needs it: Gaussian and mean curvature from the
        first and second derivatives and the normal.
      - Considered and dropped: one evaluator returning the point and both
        partial derivatives together. The separate calls repeat the same row
        evaluations, which the compiler can share after inlining, so it would
        add result types for no measured gain.
    - noise — Follow-ups:
      - Waiting for a user who needs it: a second derivative for 1D value
        noise; ping-pong and weighted-strength fractal sums.
      - Waiting for a benchmark: a vector-valued gradient noise that shares
        one lattice walk across its components. It could cut the 3D domain
        warp from four fBm sums to about two, and would also serve curl and
        flow fields, but the saving is unmeasured.
      - Considered and dropped: two-level and progressive warps. They are
        the existing warp applied to an already-warped position, a composition recipe.
    - colour — Other colour spaces and blending. Follow-ups to
      `colour::tone_map`: Stephen Hill's matrix-based ACES fit, and newer
      curves such as AgX. Follow-ups to
      `colour::transfer` and `colour::palette`: faster sRGB approximations
      without `pow`, and a band-limited cosine palette that takes the phase
      width as an argument. A 256-entry table decode for the packed helpers
      was considered and dropped: a runtime-indexed constant array can be
      copied into each invocation's private memory, and exact results
      aren't worth that risk for colour.

    ## Phase 6 — Applied algorithms

    Done: `sampling::triplanar` (projection UVs, height-blended and
    direction-only weights, whiteout normal blending), `sdf::primitives`
    (circle, sphere, box, rounded box, rounded box with four corner radii,
    oriented box, line, plane, capsule, torus, capped torus, box frame,
    ellipsoid bound, gyroid field, and capped, oriented, infinite and rounded
    cylinders), easing curves in `math::interpolation` (power ease in, out
    and in-out, fixed quadratic to quintic powers, back, exponential,
    elastic and bounce curves in, out and in-out, and `smoothstep_or_step`),
    `filtering::edge` (Sobel, Scharr and Prewitt gradients, and 3D Sobel and
    Scharr) and
    `sdf::operators` (smooth and chamfer union,
    intersection and subtraction with blend factors, fillet union,
    intersection and subtraction, rounding, shells, infinite, limited,
    mirrored, limited mirrored and polar repetition with cell indices, and
    mirroring), `sdf::gradient` (circle, sphere and rounded
    boxes with their gradients, and smooth union, intersection and
    subtraction that carry the gradient) and `filtering::binomial` (7-tap
    binomial filter with boundary renormalization).

    Remaining:

    - sampling — Importance sampling and texture functions. Texel math and
      filtering weights are done; texture sampling is planned under
      [Textures and grids](#textures-and-grids).
    - filtering — Gaussian and bilateral filtering, and morphology. The domain is `filtering` because `filter`
      is a reserved word in WGSL.
    - sdf — More primitives and domain transformations. Follow-ups to
      `sdf::primitives`: property tests that don't depend on
      the formulas (gradient length near 1, and no change faster than the
      distance between two points), the rest of the wgsl-fns primitive
      rows, and an exact 2D ellipse or spheroid distance (Newton iteration or
      a quartic, from Quilez's ellipse-distance article). Follow-ups to
      `sdf::operators`: a helper and example for checking
      neighbouring cells when a shape isn't symmetric (including a
      two-sector polar variant for shapes that aren't symmetric across the
      sector's axis).
    - animation — Spring dynamics, spline interpolation and skinning.
      Easing is in `math::interpolation`; its elastic curves use the
      glsl-easings form, so Penner's period-0.3 elastic form remains, along
      with named constants for Penner's back overshoots and out-in variants.
    - light — BRDFs and physically based shading. Fresnel terms are done in
      `light::fresnel` (Schlick, exact dielectric and conductor, and
      index-of-refraction conversions), and inverse-square falloff with a
      range window in `light::attenuation`.
    - draw — Analytical shapes, strokes, fills and antialiasing.

    ## Full Lib

    # Module catalogue: shared foundations

    **math —** Integer arithmetic, rounding, interpolation, constants,
    stable arithmetic and special functions, including `div_floor`,
    `normalize_or_zero` and `length_squared`.

    **bits —** Bit manipulation, masks, packing and alignment, including
    `next_power_of_two`, `encode_ordered_float`.

    **hash**  `hash` implementations

    **linalg —** Matrix inversion, determinants, decompositions, linear
    systems and eigenvalues.

    **rand —** Pseudorandom generators, distributions and sampling
    sequences.

    **geom —** Rays, triangles, planes, intersections, bounding volumes
    and barycentric coordinates, including `triangle_area`.

    **transforms —** Quaternions, projections, rotations, coordinate systems
    and affine transforms.

    **stats —** Mean, variance, covariance and online statistics.

    **memory —** Multidimensional indexing, strides, alignment and buffer
    layout utilities.

    **encoding —** Quantization, octahedral normal encoding, normalized
    integers and compact float formats.

    **diff —** Finite differences, gradients, Jacobians, divergence,
    curl and Laplacians.

    **curve —** Bezier, Hermite and Catmull-Rom curves, arc length and
    parametric surfaces.

    # Module catalogue: compute and graphics

    **dispatch —** Dispatch sizing and invocation indexing, including
    `flat_index`.

    **collectives —** Workgroup reductions, scans, votes, broadcasts,
    histograms, compaction and sorting, including `exclusive_scan`,
    `reduce_min` and `reduce_max`.

    **atomic —** Atomic utilities, compare-and-exchange patterns and ordered
    float encodings.

    **collections —** Bitsets, hash maps, queues, sparse arrays and CSR
    structures.

    **spatial —** Morton codes, spatial hashing, grids, BVH traversal and
    neighbor queries.

    **signal —** Fourier transforms, convolution and window functions.

    **numerics —** Root finding, integration, optimization and differential
    equation solvers.

    **colour —** Colour spaces, gamma, luminance, blending and tone mapping.

    **noise —** Perlin, simplex, Worley and fractal noise.

    **sampling —** Texture interpolation, boundary handling, importance
    sampling and reconstruction.

    **filtering —** Gaussian and bilateral filters, edge detection and
    morphology.

    **sdf —** Signed distance functions, composition and smooth unions.

    **light —** BRDFs, Fresnel, attenuation and physically based shading.

    **animation —** Easing, splines, spring dynamics and skinning.

    **draw —** Analytical shapes, strokes, fills and antialiasing.

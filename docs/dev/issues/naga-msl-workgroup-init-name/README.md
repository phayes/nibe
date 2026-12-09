# Naga MSL uses the old name for a flattened workgroup builtin

Valid WGSL produces invalid MSL when a helper parameter and a struct member
carrying `@builtin(local_invocation_index)` have the same name. Naga renames the
flattened entry-point parameter to `index_1`, but the workgroup zero-initializer
still tests `index`. Metal reports `use of undeclared identifier 'index'`.

This is a Naga translation defect. Metal correctly rejects the generated source.
It does not require an arena, array, override, subgroup, pointer parameter or
GPU dispatch. The helper only writes one workgroup scalar.

## Status and environment

- Last reproduced: 2026-12-07.
- Published Naga **30.0.2** and Nibe's draft-inline-pass Naga **30.0.0**, pinned to
  `phayes/wgpu@2227b0f3898bc606d07ef5c5614961d49741beba`, produce identical MSL
  for the reproducer and control. The bundled Cargo project pins **30.0.2**.
- Metal compilation checked on Apple M1 Max, macOS 26.7.3 (25G342).
- No matching issue found in Nibe's issue directory, `/opt/metal_bugs`,
  `gfx-rs/wgpu` or the archived `gfx-rs/naga` issue tracker. Searches included
  `"undeclared identifier" "index"`, `"workgroup" "undeclared"`,
  `"local_invocation_index" "name"`, `"zero" "undeclared"`, and
  `"flattened" "workgroup"`. This is not proof that no report exists.
- No upstream issue has been filed by this investigation; fix version unknown.
- [wgpu #9510](https://github.com/gfx-rs/wgpu/issues/9510) also concerns invalid
  MSL, but its texture-load continuing-block temporary is a different defect.

## Reproduce

From this directory, translate and validate both WGSL cases:

```sh
cargo run --locked -- generated
```

No GPU is needed for translation. On macOS, compile the resulting MSL through
Metal's library API:

```sh
swiftc compile.swift -o compile
./compile generated
```

The Swift check creates no command buffers and dispatches no kernels. It exits
successfully only if the reproducer gets the expected undeclared-identifier
error and the control compiles. Checked-in outputs are under `expected/`.
The standalone `metal` command-line toolchain was unavailable on this machine;
the Metal library API check succeeded.

## Expected and actual

[`repro.wgsl`](repro.wgsl) parses and passes Naga validation. Its helper has a
parameter named `index`; its entry-point input struct also has a member named
`index`. Those names are in separate WGSL scopes and are valid.

Expected: the generated initializer uses the actual flattened argument name.

Actual, from [`expected/repro.metal`](expected/repro.metal):

```metal
kernel void main_(
  uint index_1 [[thread_index_in_threadgroup]]
, threadgroup uint& scratch
) {
    if (index == 0u) {
        scratch = {};
    }
```

[`expected/metal.log`](expected/metal.log) records Metal rejecting line 25.
The control changes only the helper parameter from `index` to `value`, with
its corresponding use. Naga then emits `index` consistently and Metal accepts
the shader. Neither case needs WGSL's unrestricted-pointer extension.

## Cause and suggested upstream fix

In Naga's MSL `writer.rs`, entry-point argument flattening generates fresh names
in `flattened_member_names`. The parameter-emission loop uses that map for a
`NameKey::StructMember`, and records its key as `local_invocation_index`.
`write_workgroup_variables_initialization` later resolves that key through
`self.names` instead, recovering the original struct-member spelling.

Pass the resolved flattened name into initialization, or perform the same
struct-member lookup there. Any other consumers of the saved builtin key
should be checked too. This proposed fix still needs backend testing.

Source at the reproduced fork commit:
[argument naming](https://github.com/phayes/wgpu/blob/2227b0f3898bc606d07ef5c5614961d49741beba/naga/src/back/msl/writer.rs#L7913)
and [initialization](https://github.com/phayes/wgpu/blob/2227b0f3898bc606d07ef5c5614961d49741beba/naga/src/back/msl/writer.rs#L8849).

## Effect on Nibe and workaround

The workgroup/scratch migration introduced a test-only `store4(index, value)`
and `load4(index)` helper. The broadcast scratch-preservation test and vector
reduction poisoned-scratch test then failed pipeline creation, reported under
harness entry points `nibe_test_harness_main_13` and `_52`. Naga and Tint checks
passed before runtime Metal compilation failed.

The test helper now calls its parameter `slot`; all operations and assertions
are preserved. `grid_stride_next` also uses `current` for its parameter so it
can compose with scratch collectives, with a GPU regression test checking their
combined result. Nibe's `WorkgroupContext.index` API stays unchanged. This
avoids the observed collision. Other downstream shaders may still encounter Naga
naming collisions.
Renaming a colliding helper parameter is the verified workaround.

See also Nibe's [known issues](https://phayes.github.io/nibe/known_issues.html#naga-metal-workgroup-initialization-name-collision).

# Naga HLSL omits subgroup inputs held in a struct

Valid WGSL produces invalid HLSL when a compute entry point takes subgroup
builtins only as members of a struct:

```wgsl
struct Context {
    @builtin(local_invocation_index) index: u32,
    @builtin(subgroup_size) size: u32,
}

@compute @workgroup_size(4)
fn main(context: Context) { ... }
```

HLSL has no input for subgroup values. A shader calls a function such as
`WaveGetLaneCount()` instead. Naga does that when the builtin is an argument
of its own. For a struct it declares the member as an input with no semantic
(the label that says which value it holds), and the HLSL compiler rejects it.

## Status and environment

- Last reproduced: 2026-12-22, with Naga 31.0.0 from the wgpu fork at
  `ba116ff` and DXC 1.8.2502.11.
- Also seen through niffer on DX12, on an NVIDIA RTX 3050 Laptop GPU.
- No matching report found in `gfx-rs/wgpu` on 2026-12-22. This is not proof
  that none exists. No upstream issue has been filed.

## Reproduce

From this directory, translate both cases with that Naga's command-line tool:

```sh
naga --shader-model 60 repro.wgsl expected/repro.hlsl
naga --shader-model 60 control.wgsl expected/control.hlsl
```

Then compile the results with DXC on Windows:

```sh
dxc -T cs_6_0 -E main expected/repro.hlsl
dxc -T cs_6_0 -E main expected/control.hlsl
```

## Expected and actual

Both shaders pass Naga's validation and should compile.

- [`expected/repro.hlsl`](expected/repro.hlsl) fails. The error is in
  [`expected/dxc.log`](expected/dxc.log).
- [`expected/control.hlsl`](expected/control.hlsl) compiles. It differs only
  in taking the two builtins as separate arguments.

A struct with no subgroup builtin also compiles.

## Cause

In Naga's HLSL `writer.rs`, `write_ep_interface` checks whether each argument
is itself a subgroup builtin. It does not look at the members of a struct
argument. If any argument is one, Naga takes a different path that also fills
in struct members correctly.

## Effect on Nibe and workarounds

With the WESL `subgroups` flag on, `WorkgroupContext` holds three subgroup
builtins. A compute entry point that takes it with no separate subgroup
argument fails on DX12.

- With the flag off, the struct holds no subgroup builtins and works.
- With the flag on, add a separate argument such as
  `@builtin(subgroup_invocation_id) lane: u32`. It can stay unused. DXC compiles
  the resulting HLSL for a struct with the same members as `WorkgroupContext`.
  This was checked by compiling only, not by running it on a GPU.

See also Nibe's [known issues](../../../known_issues.md#naga-dx12-subgroup-inputs-in-a-struct).

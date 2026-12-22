# Naga MSL leaves a packed vector in a matrix product

Valid WGSL produces invalid MSL when a matrix multiplies a sum that contains a
`vec3f` struct member followed by an `f32` member:

```wgsl
return m * (sphere.centre + sphere.radius * direction);
```

Naga stores such a `vec3f` as `metal::packed_float3`. The sum of a
`packed_float3` and a `float3` is again a `packed_float3`, and Metal has no
product of a matrix and a packed vector.

## Status and environment

- Last reproduced: 2026-12-22, with the Naga command-line tool **31.0.0**.
- First seen through niffer, on the wgpu fork at `ba116ff`. The source of that
  revision has the cause described below.
- Metal compilation checked on Apple M1 Max, macOS 26.7.3 (25G342).
- No matching report found in `gfx-rs/wgpu` on 2026-12-22. This is not proof
  that none exists. No upstream issue has been filed.

## Reproduce

From this directory, translate both cases and compile the results:

```sh
naga repro.wgsl expected/repro.metal
naga control.wgsl expected/control.metal
swiftc compile.swift -o compile
./compile expected/repro.metal expected/control.metal
```

The Swift program only compiles the Metal source. It runs nothing on the GPU.

## Expected and actual

Both shaders pass Naga's validation and should compile.

- [`expected/repro.metal`](expected/repro.metal) fails. The error is in
  [`expected/metal.log`](expected/metal.log).
- [`expected/control.metal`](expected/control.metal) compiles. It differs only
  in storing the sum in a `let` first, which Naga declares as `metal::float3`.

## Cause

In Naga's MSL `writer.rs`, `put_binop` converts an operand of a matrix product
with `put_wrapped_expression_for_packed_vec3_access`. That function converts
only an expression that reads the struct member directly. In
`m * sphere.centre` the member is converted. In the sum it isn't, because the
operand is the addition.

## Effect on Nibe and workaround

No Nibe library function contains the expression. It appeared in a helper of
the `geom::screen_bounds` tests, which now stores the sum in a `let`. The
samples, assertions and tolerances are unchanged.

See also Nibe's [known issues](../../../known_issues.md#naga-metal-matrix-times-a-packed-vector-sum).

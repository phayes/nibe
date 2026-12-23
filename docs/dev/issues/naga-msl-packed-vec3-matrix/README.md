# Naga MSL leaves a packed vector in a matrix product

Valid WGSL can produce invalid MSL when a matrix multiplies the result of
arithmetic on a `vec3f` struct member that is followed by an `f32` member:

```wgsl
return m * (sphere.centre + sphere.radius * direction);
return m * (body.inverse_inertia * v);
```

Naga stores such a `vec3f` as `metal::packed_float3` when the `f32` comes
straight after it in memory, with no padding. Arithmetic with a
`packed_float3` on the left gives another `packed_float3`, and Metal has no
product of a matrix and a packed vector.

## Which expressions fail

Here `s.v` is the packed member, `x` is a `vec3f` and `m` is a `mat3x3f`:

| Fails | Compiles |
| --- | --- |
| `m * (s.v + x)`, `m * (s.v - x)` | `m * (x + s.v)`, `m * (x - s.v)` |
| `m * (s.v * x)`, `m * (s.v / x)` | `m * (x * s.v)`, `m * (x / s.v)` |
| `m * (0.5 * s.v)`, `m * (s.v * 0.5)` | `m * s.v` |
| `m * -s.v` | `m * abs(s.v)` |
| `(s.v * x) * m`, `s.v * x * m` | |

`m * (s.v * x)` with a `mat3x4f` and `(s.v * x) * m` with a `mat4x3f` fail too.

The struct must be a value: a function parameter, a `let` or the result of a
call. Reading the member directly from a `var`, whether function, private or
storage, compiles, because Naga first copies the member to a `metal::float3`.

## Status and environment

- Last reproduced: 2026-12-22, with the Naga command-line tool **31.0.0**.
- First seen through niffer, on the wgpu fork at `ba116ff`. The source of that
  revision has the cause described below.
- Metal compilation checked on Apple M1 Max, macOS 26.7.3 (25G342).
- No matching report found in `gfx-rs/wgpu` on 2026-12-22. This is not proof
  that none exists. No upstream issue has been filed.

## Reproduce

From this directory, translate the three cases and compile the results:

```sh
naga repro.wgsl expected/repro.metal
naga repro_product.wgsl expected/repro_product.metal
naga control.wgsl expected/control.metal
swiftc compile.swift -o compile
./compile expected/repro.metal expected/repro_product.metal expected/control.metal
```

The Swift program only compiles the Metal source. It runs nothing on the GPU.

## Expected and actual

All three shaders pass Naga's validation and should compile.

- [`expected/repro.metal`](expected/repro.metal), with a sum, and
  [`expected/repro_product.metal`](expected/repro_product.metal), with a
  product, both fail. The errors are in
  [`expected/metal.log`](expected/metal.log).
- [`expected/control.metal`](expected/control.metal) compiles. It differs from
  the first case only in storing the sum in a `let` first, which Naga declares
  as `metal::float3`.

## Cause

In Naga's MSL `writer.rs`, `put_binop` converts an operand of a matrix product
with `put_wrapped_expression_for_packed_vec3_access`. That function converts
only an expression that reads the struct member directly. In
`m * sphere.centre` the member is converted. In a sum, product or negation it
isn't, because the operand is the arithmetic, not the member.

## Effect on Nibe and workaround

No Nibe library function contains a failing expression. One appeared in a
helper of the `geom::screen_bounds` tests, which now stores the sum in a `let`.
The samples, assertions and tolerances are unchanged.

See also Nibe's [known issues](../../../known_issues.md#naga-metal-matrix-times-packed-vector-arithmetic).

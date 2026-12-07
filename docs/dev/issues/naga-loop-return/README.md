# Naga rejects a function that leaves its loop only by returning

Naga rejects a valid WGSL function with a return type whose body ends in a
`loop` that has no `break` and is left only through `return`:

```text
error: Function [0] 'first_above' is invalid
   = The `return` expression None does not match the declared return type Some([0])
```

By WGSL's [behavior analysis](https://www.w3.org/TR/WGSL/#behaviors), a `loop`
with no `break` has behavior {Return}, so the function always returns a value
and is valid. The #10648 report below says Tint and Dawn accept the same shape;
this investigation did not run Tint. This is a Naga front-end and validation
defect.
It needs no pointer parameters, atomics, overrides or GPU.

## Status and environment

- Last reproduced: 2026-12-07.
- Published Naga **30.0.2** and Nibe's draft-inline-pass Naga, pinned to
  `phayes/wgpu@2227b0f3898bc606d07ef5c5614961d49741beba`, both reject it. The
  bundled Cargo project pins **30.0.2**.
- Upstream: reported as item 2 of
  [gfx-rs/wgpu#10648](https://github.com/gfx-rs/wgpu/issues/10648), which
  maintainers closed on 2026-10-21, asking for each item to be filed as its own
  issue. No separate issue had been filed as of 2026-12-07. Searched
  `gfx-rs/wgpu` for "InvalidReturnType loop", "ensure_block_returns", "loop
  return non-void function" and "trailing loop". Related:
  [gfx-rs/wgpu#7015](https://github.com/gfx-rs/wgpu/issues/7015) (validation
  relies on `ensure_block_returns`). A draft issue is in
  [`../naga-loop-return-upstream.md`](../naga-loop-return-upstream.md).

## Reproduce

From this directory:

```sh
cargo run --locked
```

It parses and validates [`repro.wgsl`](repro.wgsl) and
[`control.wgsl`](control.wgsl), and exits successfully only if Naga rejects the
reproducer and accepts the control. The control is the same function, leaving
the loop with `break` and returning after it.

## Cause

The WGSL front end calls `proc::ensure_block_returns` on every function body
(`naga/src/front/wgsl/lower/mod.rs`, line 1633 in 30.0.2). When a body's last
statement is a `Loop`, that pass appends `Return { value: None }`
(`naga/src/proc/terminator.rs`, lines 32 to 50). The return is unreachable, but
the validator still checks it against the declared return type and reports
`InvalidReturnType` (`naga/src/valid/function.rs`, around line 1015).

A possible fix: treat a trailing `Loop` whose body (outside nested loops and
switches) contains no `Break` as already terminated, and append nothing. This
is a proposal, not a tested patch.

## Effect on Nibe and workaround

`collections::bitset` `bitset_claim_in_word_storage` and `_workgroup` loop
until a claim succeeds or no candidate is left. Written with `return` inside
`loop`, they failed validation in every shader test. They now use a `while`
loop that breaks, with one `return` after it; the behavior and tests are
unchanged. `collections::id_counter` `id_counter_take` and
`id_counter_take_up_to` were written the same way from the start.

Downstream shaders can work around it the same way: leave the loop with
`break` and return after it, as in `control.wgsl`.

See also Nibe's [known issues](../../../known_issues.md#naga-rejects-a-loop-left-only-by-return).

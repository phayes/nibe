# Draft upstream issue: function ending in a `loop` left only by `return`

Draft issue for [gfx-rs/wgpu](https://github.com/gfx-rs/wgpu/issues), refiling
item 2 of [#10648](https://github.com/gfx-rs/wgpu/issues/10648) on its own, as
the maintainers asked when they closed it. **Not yet posted.**

Upstream state, checked 2026-12-07: no separate issue found (searched
"InvalidReturnType loop", "ensure_block_returns", "loop return non-void
function", "trailing loop"). Related:
[#7015](https://github.com/gfx-rs/wgpu/issues/7015).

The investigation is in
[`naga-loop-return/README.md`](naga-loop-return/README.md).

## Title

[naga] Non-void function ending in a `loop` left only by `return` is rejected

## Description

Naga rejects a valid WGSL function whose body ends in a `loop` with no `break`,
left only through `return`. By WGSL's behavior analysis such a loop has
behavior {Return}, so the function always returns. #10648 reported that Tint
and Dawn accept it. This was item 2 of #10648, refiled on its own.

## Repro steps

Validate this with Naga 30.0.2 (`parse_str`, then `Validator::validate` with
all flags):

```wgsl
fn first_above(x: u32) -> u32 {
    var i = x;
    loop {
        if i > 3u {
            return i;
        }
        i += 1u;
    }
}

@group(0) @binding(0) var<storage, read_write> out: array<u32>;

@compute @workgroup_size(1)
fn main() {
    out[0] = first_above(out[1]);
}
```

## Expected vs observed behavior

Expected: the module validates.

Observed:

```text
error: Function [0] 'first_above' is invalid
   = The `return` expression None does not match the declared return type Some([0])
```

Leaving the loop with `break` and returning after it validates.

## Cause

The WGSL front end runs `proc::ensure_block_returns` on the body. For a
trailing `Statement::Loop` it appends `Return { value: None }`
(`naga/src/proc/terminator.rs`), and the validator then rejects that
unreachable valueless return in a non-void function. A trailing loop with no
`Break` that targets it could be treated as already terminated.

## Platform

Naga 30.0.2 (also reproduced on a fork at
`phayes/wgpu@2227b0f3898bc606d07ef5c5614961d49741beba`). No GPU needed.

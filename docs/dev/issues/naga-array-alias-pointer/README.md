# Naga: a pointer to an aliased array doesn't match the array written out

Naga rejects a valid shader that passes a pointer to an array where the
function's parameter names the same array type through an `alias`, or the
other way round. WGSL makes an alias only another name for its type, so the
two pointer types are the same.

Naga 30.0.2 parses [`minimal.wgsl`](minimal.wgsl), then validation fails:

```text
Argument 0 value [0] doesn't match the type [2]
```

The draft inline pass that Nibe's tooling builds against (Naga 30.0.0 at commit
`2227b0f`, [gfx-rs/wgpu#10355](https://github.com/gfx-rs/wgpu/pull/10355))
rejects it earlier, while parsing, with a message that prints the same type
twice:

```text
expected `ptr<function, array<u32, 4>>`, found `ptr<function, array<u32, 4>>`
```

Tint, in Chrome 156, accepted case A below, the shape `collectives::histogram`
would hit. The other cases were not tried with Tint.

This is on the
[known issues](../../../known_issues.md#pointers-to-aliased-arrays-in-naga)
page.

## Status

- **Last reproduced:** 2026-12-06, with [`repro.rs`](repro.rs) on Naga 30.0.2
  and on the draft inline pass at `2227b0f`. Naga alone, no GPU needed.
- **Fix version:** none known.
- **Reported:** not separately. The cause is tracked upstream as
  [gfx-rs/wgpu#7501](https://github.com/gfx-rs/wgpu/issues/7501), "`Type` /
  `TypeInner` refactor", which is open. Two other symptoms were reported:
  [gfx-rs/wgpu#10580](https://github.com/gfx-rs/wgpu/issues/10580) (two aliases
  of one array become unrelated Metal structs; closed, pointing at #7501) and
  item 3 of [gfx-rs/wgpu#10648](https://github.com/gfx-rs/wgpu/issues/10648)
  (an alias gives two `array(...)` constructors different types; closed, with
  a request to file it separately). A comment on #7501 with this reproduction
  would add the pointer case.
- **Effect on Nibe:** the shared workgroup buffer of `nibe_gpu::workgroup::scratch`
  avoids this issue by writing `array<atomic<u32>, ATOMIC_SCRATCH_SIZE>` directly in
  every pointer parameter and caller declaration (case D below), for example in
  `nibe_gpu::collectives::histogram`.

## Which shapes fail

[`repro.rs`](repro.rs) passes storage declared one way to a parameter that
names its type another way:

| Case | Shape | Draft inline pass | Naga 30.0.2 |
| --- | --- | --- | --- |
| A | Workgroup pointer: alias parameter, written-out variable, override length | Fails | Rejects workgroup pointer parameters |
| B | As A, with the alias on the variable instead | Fails | Rejects workgroup pointer parameters |
| C | As A, with the alias on both | Passes | Rejects workgroup pointer parameters |
| D | As A, written out on both | Passes | Rejects workgroup pointer parameters |
| E | As A, with a constant length | Fails | Rejects workgroup pointer parameters |
| F | Two different aliases of the same array | Fails | Rejects workgroup pointer parameters |
| G | Function pointer: alias parameter, written-out variable | Fails | Fails |
| H | As G, aliasing a struct | Passes | Passes |
| I | As G, aliasing a vector | Passes | Passes |
| J | An array value, not a pointer: alias parameter, written-out argument | Passes | Passes |

Naga 30.0.2 doesn't support WGSL's `unrestricted_pointer_parameters`, so it
rejects every workgroup pointer parameter, matching or not. Case G shows the
bug exists there too.

## Cause

Not traced in full. Naga's WGSL front end registers `alias Plain = array<u32, 4>`
as a type of its own, named `Plain`, next to the unnamed `array<u32, 4>`, so the
two get different handles. Two pointer types compare equal only when their
base type handles are equal (`TypeInner::non_struct_equivalent` in
`naga/src/proc/type_methods.rs` compares canonical `TypeInner` values, and a
`Pointer`'s base is a handle). Value types compare by their contents, so case J
passes. #7501 proposes removing the separate name from `Type`, which would make
the alias and the written-out array one type.

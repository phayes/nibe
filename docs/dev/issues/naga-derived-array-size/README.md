# Naga panics when specializing a derived array length followed by an override

A valid WGSL shader parses and validates, then panics in
`naga::back::pipeline_constants::process_overrides` when a workgroup array's
length is an expression involving an override and a later named override is
used by the entry point. No GPU, WESL, pointer parameters, or arena code is
needed to reproduce it.

## Reproduction

Last reproduced on 2026-12-06 with Nibe's pinned Naga fork at
`2227b0f3898bc606d07ef5c5614961d49741beba`. Other Naga versions have not been
checked. Not reported upstream; no fixed version is established.

[`minimal.wgsl`](minimal.wgsl) is the complete shader. [`repro.rs`](repro.rs)
parses it, validates it with all validation flags, then specializes the `main`
compute entry point using the overrides' defaults. Put `repro.rs` in a scratch
binary crate as `src/main.rs`, with this dependency:

```toml
[dependencies]
naga = { git = "https://github.com/phayes/wgpu", rev = "2227b0f3898bc606d07ef5c5614961d49741beba", features = ["wgsl-in"] }
```

Run `cargo run -- /absolute/path/to/minimal.wgsl`. It prints:

```text
override [0]: name=Some("N") id=None
override [1]: name=None id=None
override [2]: name=Some("VALUE") id=None
Parsing and validation passed; specializing main...
```

Then `HandleVec::insert` in `naga/src/arena/handlevec.rs` panics:

```text
assertion `left == right` failed
  left: 2
 right: 1
```

The backtrace passes through `process_override` in
`naga/src/back/pipeline_constants.rs`. Nibe's original test module produced
`left: 5, right: 4` through the same path.

## Controls and workaround

The same reproducer successfully specializes all three controls:

- [`named-length.wgsl`](named-length.wgsl): name the expression with
  `override WORDS: u32 = 2u * N;`, then use `array<u32, WORDS>`.
- [`direct-length.wgsl`](direct-length.wgsl): use `array<u32, N>`.
- [`constant-length.wgsl`](constant-length.wgsl): use `array<u32, 8>`.

The local Tint executable also accepted `minimal.wgsl` with `--format wgsl`.
That checks parsing and validation. Tint's pipeline specialization still needs testing.

## Cause

The parser creates an unnamed override for the compound array length. In
`process_overrides`, the final loop over remaining overrides handles an unnamed
initialized override by adjusting its initializer, without inserting a mapping
into `override_map`. The subsequent named `VALUE` override goes through
`process_override`, which inserts its handle into that map. `HandleVec::insert`
requires consecutive handle indices, so the skipped unnamed override makes
that insertion panic.

Naming the derived length makes it take the ordinary named-override path and
keeps the map consecutive. This avoids the panic without changing the allocated
size or allocation algorithm.

## Effect on Nibe

The arena tests originally declared their ordinary backing storage as
`array<u32, 2u * WORKGROUP_SIZE>`. They now use the named
`ARENA_TEST_CAPACITY` override for that same expression. Splitting the histogram
integration test into its own module did **not** fix the panic; naming the
array length is the workaround.

The arena API manages offsets and does not declare a backing array, so its
implementation and ownership contract need no workaround. Consumers declaring
their own arrays can encounter the same compiler bug and should name derived
lengths. See the [known issue](../../../known_issues.md#derived-array-lengths-can-panic-during-naga-specialization).

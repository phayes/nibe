# Metal fast math: wrong results from a helper with an early return

With fast math on, Metal can compute wrong results when a helper function with
an early `return` is called in a loop that stores its results in a small array.
The input that makes the helper return early doesn't have to occur.

The user-facing entry is on the
[known issues](../../../known_issues.md#early-returns-in-loops-on-apple-silicon)
page.

## Status

- **Last reproduced:** 2026-12-23, Apple M1 Max, macOS 26.7.3 (25G342).
- **Fix version:** none known. Not reported to Apple.
- **Effect on Nibe:** none known. The helper here is an early draft of
  `sdf_ellipse` that was never in the library.

## The pattern

[`arr_early.wgsl`](arr_early.wgsl) calls the helper `ell_f` for eight ordinary
points and stores the results in a function-local `array<f32, 8>`:

```wgsl
fn work() -> array<f32, 8> {
    var out = array<f32, 8>();
    for (var i = 0u; i < 8u; i++) {
        let b = i * 4u;
        out[i] = ell_f(vec2f(data[b], data[b + 1u]), vec2f(data[b + 2u], data[b + 3u]));
    }
    return out;
}
```

`ell_f` returns early when `product.y == 0.0`, which none of the eight points
meet. Result 0 should be `26.9394`:

| Source | Fast math | Safe math |
| --- | --- | --- |
| `arr_early`: early return, results in a local array | `15.7738`, wrong | `26.9394` |
| `arr_noearly`: early return removed | `26.9394` | `26.9394` |
| `early`: early return, results written straight to the buffer | `26.9394` | `26.9394` |

Results 3 to 6 of `arr_early` are wrong too. All 50 dispatches gave the same
output. wgpu uses fast math unless told otherwise.

Naga is not the cause. Naga 31.0.0 and the fork that niffer uses gave the same
values, and the Metal source fails when dispatched without wgpu.

## Variants

Each file changes one thing in `arr_early.metal`. Safe math was correct every
time.

| File | Change | Fast math |
| --- | --- | --- |
| `v_arr4.metal` | Array of 4 floats (16 bytes), 4 points | wrong, by different amounts |
| `v_arr8.metal`, `v_arr16.metal`, `v_arr32.metal` | 32, 64 and 128 bytes | wrong, same values |
| `v_arr64.metal` | 256 bytes | correct |
| `v_private8.metal` | 8 floats in `var<private>` | wrong |
| `v_noinline.metal` | `noinline` on the helper | correct |

## Reproduce

[`run.swift`](run.swift) compiles each Metal file with fast math and then with
safe math, dispatches it 50 times, and prints the distinct outputs. It needs
Xcode's command-line tools.

```sh
cd docs/dev/issues/metal-early-return-in-loop
xcrun swiftc -O run.swift -o run
./run arr_early.metal arr_noearly.metal early.metal v_*.metal
```

Delete the temporary `run` binary afterwards.

## Compared with the local array defect

The [local array](../metal-local-array/README.md) defect also needs an inlined
function, a loop and an array, and also disappears with a 256-byte array. It
differs in three ways, which suggests a separate cause but doesn't prove one:

- It gives the same wrong value with safe math.
- It is correct for arrays of 64 bytes or less.
- It is correct with `var<private>`.

## Shipped functions

On 2026-12-23, every `sdf` function with an early return was called in the same
kind of loop, with 8, 16 and 32 points and with both local and private arrays.
All 54 tests matched distances computed on the CPU. Three controls that used the
old draft failed, as expected. Functions outside `sdf` were not checked.

## Not known

- Which parts of the helper are essential, and what goes wrong in the compiler.
- Whether other Apple GPUs or macOS versions are affected.

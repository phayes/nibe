# Metal: wrong results when a test calls a looping helper four times

On an Apple M1 Max, a compute shader that calls the same helper four times often
returns values that the helper can't produce. The helper loops over 4913 sample
points and collects flags in a `u32`. The inputs are the same each time, but the
result changes from one dispatch to the next. The cause is unknown.

## Status and environment

- Last reproduced: 2026-12-22, Apple M1 Max, macOS 26.7.3 (25G342).
- Seen through niffer, on the wgpu fork at `ba116ff`, and through the Metal API
  without wgpu. Other machines were not tested.
- Not reported to Apple.

## The pattern

`box_problems` in [`four_calls.test.wesl`](four_calls.test.wesl) computes the
screen bounds of a box, then projects 4913 points of the box and checks each
one. It combines only the flags 1, 2, 4, 8 and 16, so its result can't exceed 31,
and it should be 0. Each test calls it for four boxes:

```wesl
return vec4u(
    box_problems(perspective, 0u),
    box_problems(perspective, 1u),
    box_problems(perspective, 2u),
    box_problems(perspective, 3u),
);
```

Typical wrong results are `(30, 799550046, 27, 1152421912)` and
`(26, 0, 0, 0)`.

## Reproduce

From this directory, run the six tests through niffer:

```sh
gtimeout 60 niffer test
```

To run the generated Metal source without wgpu:

```sh
swiftc -O run.swift -o /tmp/repeated-calls
gtimeout 60 /tmp/repeated-calls 300 four_calls.metal four_calls_no_library.metal
```

Always use a time limit. While investigating, a modified copy of this kernel,
which also wrote to a second buffer, hung the GPU. The files here did not.

- [`four_calls.metal`](four_calls.metal) is the source wgpu compiled for the
  `perspective` test.
- [`four_calls_no_library.metal`](four_calls_no_library.metal) is the
  `perspective_infinite` test with the call to `geom::screen_bounds` replaced by
  constants.

## Results

All counts in the tables are from 2026-12-22, from periods when the system log shows
no GPU error that hit these programs. Other programs were using the GPU
throughout. The failure rate varies a lot between batches.

Through niffer, in both modes. Each test in each mode counts once per run:

| Test | Runs | Passed | Failed |
| --- | --- | --- | --- |
| Four calls per test | 20 | 13 | 227 |
| Four calls, constants in place of the library's bounds | 20 | 240 | 0 |
| All `geom::screen_bounds` tests, with one call per box test | 24 | 3024 | 0 |
| Control: `test_spheres_gap_sign_properties`, 17 workgroup sizes | 24 | 816 | 0 |

The third row is 46 tests that run once and one test that runs at 17 workgroup
sizes, so 63 results per mode in each run.

The first two rows ran at the same time as each other. The control ran beside the
first 19 runs of the third row, and the other five followed a few minutes later. In
two earlier batches of the same size, the first row had 97 and 200 failures.

A dispatch that the GPU abandons leaves zeros. The tests in the first two rows
expect zeros, so they would count one as a pass. The system log shows no GPU error
while they ran. The sampled tests in the third row return a nonzero value on
success, so an abandoned dispatch would fail them.

Without wgpu, 300 dispatches of `run.swift` for each of the six projections:

| Kernel | Math mode | Dispatches | Wrong | Aborted |
| --- | --- | --- | --- | --- |
| Four calls | fast | 1800 | 566 | 0 |
| Four calls | safe | 1800 | 563 | 0 |
| Four calls, no library | fast | 1800 | 0 | 0 |
| Four calls, no library | safe | 1800 | 325 | 0 |

All the wrong results in the last row came from three of the six projections:
`perspective`, `perspective_infinite` and `perspective_reversed`. The program checks
the status of each dispatch and doesn't count aborted ones as wrong. An earlier run
of the first two rows, which another program's GPU error interrupted, gave 353 and
406 wrong results.

## What this shows

- wgpu is not needed, and neither is fast math.
- The library's bounds are not needed. The kernel without them fails too, in
  safe math mode.
- One call per test did not fail.

The library's own bounds were also checked directly, with inputs read from a
buffer at run time and compared with double-precision values from the CPU:

- `test_screen_bounds_runtime_inputs` passed at all 17 workgroup sizes in both
  modes, in 20 of 20 runs.
- 2112 bounds returned to the CPU, four per dispatch, were all correct. Each
  case gave the same bits every time.

## What remains unexplained

- The cause, and whether it is in Apple's compiler, driver or hardware.
- Whether the failures need other GPU work. No run was made on an idle GPU.
- Why the kernel without the library fails only in safe math mode.
- Whether the library's bounds are ever wrong inside a failing dispatch.
  Writing them to a second buffer as well gave no wrong result in 1200
  dispatches of the two orthographic kernels, so it showed nothing either way.
- Whether this is the same defect as
  [intermittent wrong results](../../../known_issues.md#intermittent-wrong-results-on-apple-silicon),
  which is much rarer, or the
  [local array](../metal-local-array/README.md) one, which gives the same wrong
  answer every time.

## Effect on Nibe

No library function is known to be affected. The box tests of
`geom::screen_bounds` now check one box each, with the same samples, checks and
tolerances. The sphere tests still make four calls and have not failed this way.

See also Nibe's
[known issues](../../../known_issues.md#repeated-calls-to-a-looping-function-on-apple-silicon).

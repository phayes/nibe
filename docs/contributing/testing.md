# Writing Nibe tests

Write shader tests next to the code they exercise, then run them with
`niffer test`, from the [niffer](https://github.com/phayes/niffer) test tool.
Every test declares its expected return value with `@expects(...)`, including
tests that return a boolean predicate.

Test files may cover a whole module or individual function families. Keep them
in the same topic directory as the library code; functions do not need joint
tests to share a library module. For example, the division module has separate
`div_ceil`, `div_floor`, and `div_euclid` test files.

## Your first test

Create a file ending in `.test.wesl.j2` under `src/shaders/`, such as
`src/shaders/math/integer/div_ceil.test.wesl.j2`:

```wesl
import nibe_gpu::math::integer::division::div_ceil_u32;

@expects(4u)
fn test_div_ceil_rounds_up() -> u32 {
    return div_ceil_u32(10u, 3u);
}
```

Import library functions through `nibe_gpu::...` and name each test function
with a `test_` prefix. Helpers can live in the same file; give them names
without that prefix. Each test file must contain at least one test.

Reuse test helpers by importing Jinja macros from plain `.j2` files in
`src/shaders/testing/`. These files produce no shader module; each macro adds
one helper function to the test file that calls it. `testing/f32_bits.j2`
provides:

- `f32_from_bits`: builds an `f32` from its bits at runtime. Normal values keep
  their bits. A subnormal may become zero, and a zero may take either sign, so
  [accept each permitted outcome](contracts.md#subnormals-and-the-sign-of-zero)
  for those inputs.
- `bits_within` and `bits_within_{type}`: check result bits against a range.

Import the macros you need, then call each once at module scope:

```jinja
{% from "testing/f32_bits.j2" import define_f32_from_bits, define_bits_within %}
{{ define_f32_from_bits() }}
{{ define_bits_within() }}
```

To add `bits_within_{type}` for each float type, call
`{{ define_bits_within_for(t) }}` inside a `{% for t in types(kind="float") %}` loop.

To check an analytic gradient against central differences, use
`define_central_gradient` from `testing/central_differences.j2`. Its call block
renders the function at the point moved by the displacement it is given:

```jinja
{% from "testing/central_differences.j2" import define_central_gradient %}
{% call(e) define_central_gradient("central_grad_vec2f", "vec2f", "vec2f", 2, "h", ", seed: u32") -%}
simplex_noise_2d(p + {{ e }}, seed)
{%- endcall %}
```

niffer reads the rendered tests, so regenerate after changing a template.
From the Nibe repository, run:

```sh
nibe generate
niffer test
```

This runs all shader tests and requires a GPU. `nibe generate` renders each
test template beside the library as `shaders/<path>.test.wesl`, such as
`shaders/math/integer/div_ceil.test.wesl`. These files are committed but left
out of the published packages. Install niffer with:

```sh
cargo install --locked --git https://github.com/phayes/niffer niffer
```

To run only some tests, pass one or more filters. A test runs when its full
name, such as `package::stats::online_stats::test_online_stats_two_samples_f32`,
contains any filter. Because every name starts with `package::`, the filter
`package` matches every test. For example:

```sh
# Every test in one module
niffer test stats::online_stats::

# One test, listed even when it passes
niffer test -v stats::online_stats::test_online_stats_two_samples_f32

# Tests from two areas at once
niffer test hash:: rand::

# Every test whose function name mentions `overflow`
niffer test overflow
```

To choose the adapter, set `WGPU_BACKEND` to limit the backends searched (for
example `vulkan`, `metal`, `dx12`, or `gl`) and `WGPU_POWER_PREF` to `low` or
`high` to prefer an integrated or discrete GPU. 

To check that tests compile without executing them, use `niffer check`.

## Expecting a value

Use `@expects` to set the expected return value from a test. Return the actual result from the
function so a failure can show both the expected and received values.

```wesl
import nibe_gpu::math::integer::division::div_ceil_vec2u;

@expects(vec2u(4u, 3u))
fn test_div_ceil_components() -> vec2u {
    return div_ceil_vec2u(vec2u(10u, 9u), vec2u(3u));
}
```

Supported results are `bool`, `i32`, `u32`, `f32`, vectors of those types,
`f32` matrices, and fixed-size arrays of those scalar types, such as
`array<u32, 6>`. Use an array when a test checks more values than fit in a
`vec4`. Arrays of vectors, structs, and functions without a return value are
not supported as test results.

The expectation must match the result's type and shape. Every component must
match for the test to pass. For example, use `@expects(vec2u(4u))` to expect
two components equal to four; `@expects(4u)` does not automatically expand
to a vector. Matrix constructors list columns.

`@expects` takes exactly one expression made from literals and scalar,
vector, matrix, or array constructors. For example:

```wesl
@expects(-3i)
@expects(vec3f(1.0, 2.0, 3.0))
@expects(mat2x2f(vec2f(1.0, 0.0), vec2f(0.0, 1.0)))
@expects(array<u32, 5>(0u, 3u, 0xffffffffu, 7u, 10u))
```

The expression may also be any WGSL constant expression, one that can be
worked out before the shader runs, such as `@expects(2u + 2u)` or
`@expects(abs(-1))`. It is evaluated on its own, so it cannot use named
constants, functions declared in a shader, or test arguments such as `lane`.
A builtin name always means the WGSL builtin. Use a boolean predicate when the
expected result depends on shader declarations or runtime calculations.

Boolean expectations include `@expects(true)`,
`@expects(false)` or `@expects(vec2<bool>(true, false))`.

## Checking multiple values

Return a boolean vector to check several values in one test. Each component
is a separate comparison, and `@expects(vec2<bool>(true))` requires both
comparisons to succeed.

```wesl
import nibe_gpu::math::integer::division::div_ceil_u32;

@expects(vec2<bool>(true))
fn test_div_ceil_rounding() -> vec2<bool> {
    let rounded_up = div_ceil_u32(10u, 3u);
    let exact = div_ceil_u32(9u, 3u);
    return vec2(rounded_up == 4u, exact == 3u);
}
```

A boolean vector keeps each check visible in the failure report.

## Floating-point comparisons

Choose inputs and tolerances that support the documented accuracy. Explain
the tolerance; do not loosen it just to silence a failure. For reductions,
cover cancellation and mixed magnitudes, allowing for differences in addition
order against an independent reference.

For subnormals and zeros passed through `f32`, accept every
[permitted outcome](contracts.md#subnormals-and-the-sign-of-zero) using literal
expected values. Keep exact expectations for normal bit patterns and integer
variants. A separate probe of whether bits survived cannot supply the expected
result: separate expressions may produce different permitted outcomes.
Use the runtime bit helpers from [your first test](#your-first-test) to avoid
creation errors from non-finite constant expressions.

`@expects` uses exact equality, with no implicit tolerance. Positive and
negative zero compare equal; NaN never matches.

For calculations that need a tolerance, use the
`nibe_gpu::math::float::comparison` helpers and expect their boolean result to be true:

```wesl
import nibe_gpu::math::float::comparison::approx_eq_abs_f32;

@expects(true)
fn test_float_sum() -> bool {
    return approx_eq_abs_f32(0.1 + 0.2, 0.3, 0.000001);
}
```

Choose the helper and tolerance that suit the calculation:

- `approx_eq_abs(a, b, tol)` accepts differences of at most `tol`.
- `approx_eq_rel(a, b, tol)` accepts differences of at most `tol` times the
  larger magnitude. At zero it accepts only exact equality.
- `approx_eq(a, b, abs_tol, rel_tol)` accepts a difference within either bound,
  so `abs_tol` acts as a floor for results near zero.

These return a single `bool` for scalars, vectors, and matrices: true only when
every component matches. Swapping `a` and `b` never changes the result, so
argument order doesn't matter. A value with the bits of a NaN or an infinity
never matches, on Metal too, so a function that returns one fails the test.
WGSL doesn't guarantee that arithmetic produces a NaN or an infinity, so build
non-finite test inputs from bits. To expect a non-finite result, check it with
`bits::float::classify` instead.

To see which components failed, use `approx_eq_each(a, b, abs_tol, rel_tol)`.
It returns a boolean vector for vectors. For matrices it returns a numeric
mask, `1.0` for a match and `0.0` otherwise, so a failure report names each
mismatched element. Expect an all-ones matrix when using one:

```wesl
import nibe_gpu::math::float::comparison::approx_eq_each_mat2x2f;

@expects(mat2x2f(vec2f(1.0), vec2f(1.0)))
fn test_matrix_product() -> mat2x2f {
    let a = mat2x2f(vec2f(1.0, 2.0), vec2f(3.0, 4.0));
    let identity = mat2x2f(vec2f(1.0, 0.0), vec2f(0.0, 1.0));
    return approx_eq_each_mat2x2f(a * identity, a, 0.000001, 0.0);
}
```

## Testing a workgroup

Tests with no arguments run once. To test a cooperative workgroup operation,
give the test one `lane: u32` argument. niffer calls it on every lane at
workgroup sizes **1, 2, 3, 7, 8, 31, 32, 64, 127, 128, 255, and 256**.
Every lane must pass at every baseline size. Tests run in two modes: `plain`,
with the WESL `subgroups` flag off, and `subgroups`, with it on and subgroup
operations allowed. `niffer check` compiles both modes without a GPU.
`niffer test` runs both when the adapter supports `SUBGROUP`; otherwise it
reports every test in the `subgroups` mode as skipped and still runs `plain`.
Subgroup sizes are chosen by the GPU.

`niffer test` also tries **257, 511, 512, 1023, and 1024** invocations. Each
test at one of these sizes runs only if it fits the device's limits, such as
its invocation, X-dimension, workgroup storage and buffer limits; otherwise it
is reported as skipped. Baseline sizes are mandatory, and a test that exceeds
a limit there is an error. The output identifies the adapter and backend, and
the workgroup sizes actually executed in each mode. Skipped configurations do
not establish correctness at those sizes.

```wesl
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::collectives::reduce::reduce_sum_u32;

@expects(true)
fn test_reduce_sum_lane_indices(ctx: WorkgroupContext) -> bool {
    let expected = WORKGROUP_SIZE * (WORKGROUP_SIZE - 1u) / 2u;
    return reduce_sum_u32(ctx.index, ctx) == expected;
}
```

A workgroup test can instead take one builtin input struct, such as
`ctx: WorkgroupContext`. The harness receives the struct directly as an
entry-point parameter and passes it unchanged to the test. Every member must have a builtin attribute,
and the struct must contain `local_invocation_index` for result indexing. The
runner does not depend on Nibe's type name or module path.

`lane` (or `ctx.index`) is the local invocation index, starting at zero. The `@expects` value
applies independently to each lane.

Include behavior at size one and at odd sizes in your expectations. All lanes
must reach collective operations and barriers in uniform control flow; do not
call a reduction only inside `if lane == 0u`.

Cover logically partial groups and result visibility on every promised lane.
Use consumer fixtures under `tests/shaders/` when dimensions or resource
bindings require an entry point that this test format cannot express.

Tests start with fresh private and workgroup state. To test scratch reuse,
call an operation repeatedly and interleave it with other collectives using
the same pool. Do not rely on a previous test having run first.

For nested algorithms, acquire a parent region, write distinctive values,
call a real collective, and check the parent values from another lane against
independent expectations. Check the child result too, release the parent, and
repeat to exercise reuse. Size the pool for overlapping live allocations.
A test must fail if a child ignores its acquired base and writes at offset zero.
Test the ordinary and atomic capacities independently, including zero requests,
exhaustion, nonzero offsets and reverse-order release.

Write tests as ordinary functions. Test modules can
declare storage buffers, as the next section describes, but no other resource
bindings. See the [workgroup integration guide](../workgroup.md)
for more about workgroup configuration.

## Testing code that uses storage buffers

To test a function that takes a pointer to a storage buffer, declare the buffer
in `@group(1)` and give the test `@buffer(NAME, words, fill)`. Each run of the
test gets a new buffer of `words` 32-bit words, every one set to `fill`.

For a short list of values, use `@buffer(counts, array(3u, 0u, 2u, 4u))`.
To load a named array from JSON, register the file under `[fixtures]` in
`niffer.toml` and use `@buffer(vertices, fixture(mesh.vertices))`. Both
forms infer the size from the supplied words. Each JSON field holds a
nonempty array of unsigned 32-bit integers. The scan packing test uses
`tests/fixtures/scan_mesh.json` for both input and expected vertices.

To prepare the buffer first, give the test `@setup(FUNCTION)`. The function
runs as its own dispatch, with the same workgroup size, before the test does;
the test then sees everything it wrote. Repeat the attribute for several steps,
which run in the order listed. A setup function accepts the same argument
forms as a test, returns nothing, and must not start with `test_`.

To read the same buffer through a second binding, such as a read-only one,
declare that binding too and give the test `@buffer_view(VIEW, NAME)`:

```wesl
@group(1) @binding(0) var<storage, read_write> table: array<atomic<u32>>;
@group(1) @binding(1) var<storage, read> frozen: array<u32>;

fn fill_table(lane: u32) {
    atomicStore(&table[lane], lane * 10u);
}

@buffer(table, 1024u, 0xffffffffu)
@buffer_view(frozen, table)
@setup(fill_table)
@expects(true)
fn test_read_after_fill(lane: u32) -> bool {
    return frozen[lane] == lane * 10u;
}
```

- Buffers hold runtime-sized arrays of `u32`, `atomic<u32>`, `vec2u` or
  `vec4u`. Count 32-bit words even for vectors. A `vec2u` needs two words
  and a `vec4u` needs four. Each binding and view must contain whole elements.
  Group 0 belongs to the harness's results.
- Give each variable its own binding number. Two variables at one binding are
  rejected; use `@buffer_view` instead.
- Every buffer variable that the test or one of its setup functions uses needs
  a `@buffer` or `@buffer_view` on that test.
- One dispatch must not use a buffer through both a read-write and a
  read-only binding, since WebGPU does not allow it; compilation rejects it.
  Use them in separate steps.
- `words` and `fill` are `u32` literals, such as `64u` or `0xffffffffu`. The
  size is the same at every workgroup size, and lane tests run with up to 1024
  lanes, so size buffers for the largest, or index them with expressions that
  stay in range, such as `lane % 64u`.

### Running several workgroups

Use `@setup(function, x, y, z)` to set the workgroup counts for one setup
step and `@dispatch(x, y, z)` for the test. Each dispatch defaults to
`(1, 1, 1)` independently. Supply three positive integer literals. All steps
use the test's workgroup size and share its storage buffers. Workgroups can
run in any order, so put dependent phases in separate dispatches.

Tests and setup functions can take `vec3u` arguments with
`@builtin(workgroup_id)`, `@builtin(num_workgroups)`,
`@builtin(global_invocation_id)` or `@builtin(local_invocation_id)`
alongside a lane or a context struct. Every lane in every group must pass.

The [device scan tests](https://github.com/phayes/nibe/blob/master/src/shaders/device/scan_dispatch.j2)
reduce five blocks on a padded `2 × 2 × 2` grid, scan the block sums in one
workgroup, then propagate offsets on the original grid. A final dispatch
checks every prefix and the total.

## Testing textures

niffer compiles texture bindings in consumer fixtures. To run the fixtures
on the GPU, use the [Rust texture tests](https://github.com/phayes/nibe/blob/master/tests/texture.rs).
These run with `cargo test --locked --test texture`. For dense convolution and
correlation, use the standalone verifier with the same wgpu fork as niffer.
It supports storage pointers through `unrestricted_pointer_parameters`.

```sh
cargo test --locked --manifest-path misc/verification/textures/Cargo.toml
```

## Setting pipeline overrides

Some library code depends on a pipeline override, a constant the host sets
when it creates a pipeline, such as the length of a workgroup array. niffer
sets `workgroup::context::WORKGROUP_SIZE` for every test, as `niffer.toml`
configures. To set another override for one test,
give it `@pipeline_override(NAME, value)`:

```wesl
import nibe_gpu::example::{BUFFER_SIZE, fill_buffer};

@pipeline_override(BUFFER_SIZE, 600u)
@expects(600u)
fn test_fill_large_buffer() -> u32 {
    return fill_buffer();
}
```

- `NAME` is the override as the test module sees it, usually imported.
- `value` is a literal of the override's type, such as `600u`, `-1i`, `0.5` or
  `true`. Named constants and arithmetic are not supported.
- Repeat the attribute to set several overrides. Tests in one file may set
  different values; each value applies to its own test only.

Compilation fails, naming the test, if `NAME` is not an override, if the test
sets it twice or the value has the wrong type, if it is an override the runner
already sets such as `WORKGROUP_SIZE`, or if an override the test uses has no
value at all.

## Testing code behind a feature flag

A test file may put tests behind `@if(...)`, such as `@if(subgroups)`, along
with the imports and helpers only they use. A file may have no tests under some
flag combinations, but it must have at least one under some combination that
`niffer check` and `niffer test` compile. Otherwise they report the module as
having no tests, which catches a misspelled flag.

## Testing several types

Test files are Jinja templates, just like library files. Use `types(...)` and
`literal(...)` to write the same test for several supported types:

```jinja
{% for t in types(kind="integer") %}
import nibe_gpu::math::integer::division::div_ceil_{{ t.name }};
{% endfor %}

{% for t in types(kind="integer") %}
@expects({{ literal(t, 4) }})
fn test_div_ceil_rounds_up_{{ t.name }}() -> {{ t.wgsl }} {
    return div_ceil_{{ t.name }}({{ literal(t, 10) }}, {{ literal(t, 3) }});
}
{% endfor %}
```

Include the type name in each generated test name to keep names unique and
failures recognizable. `literal` formats scalars and vectors for the selected
type. The [template guide](writing_shaders.md) describes the available
template helpers.

## Reading failures

The output identifies the test module, configuration, and function. For
example, a vector test expecting `vec2u(4u, 3u)` but returning `vec2u(4u, 2u)`
reports:

```text
  FAIL test_div_ceil_components (failed assertions [1] of 2)
    lane 0 Vector(1): expected 3u, received 2u
```

Indices start at zero. A vector or array mismatch identifies its index
(`Vector(1)`, `Array(4)`). A matrix mismatch identifies its column and row;
numbered matrix assertions run down each column before moving to the next.
For workgroup tests, the report also identifies the workgroup size and failing
lanes. Long failure lists are abbreviated.

Each mode ends with its totals, such as
`20844 passed, 0 failed, 0 errored, 0 skipped.` Totals count each
test/configuration pair, so a function tested at several sizes counts once per
size. A test that could not run, for example because a baseline size exceeds a
device limit, is listed as `ERROR` with the reason; the remaining tests still
run. Skips are summarized by reason, and `-v` lists each one.

`niffer test` exits nonzero for compilation errors, failed or errored tests, or
when no GPU is available (`no GPU adapter available`). Skipped tests alone
don't make it fail, so check the totals to confirm what ran. Fix compilation
errors before investigating numerical failures.

niffer's [README](https://github.com/phayes/niffer) describes the test format,
the `niffer.toml` settings and every command in full.

## Checking against a reference implementation

To compare a shader with a trusted CPU implementation, compute the reference
values once with a short program and commit them in the test template as
literals, with a comment naming the reference implementation and its version.
`src/shaders/hash/vector_oracle.test.wesl.j2` compares Nibe's hashes with the
`twox-hash` and `murmur3` crates this way.

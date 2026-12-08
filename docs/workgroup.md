# Workgroup integration

`nibe_gpu::workgroup::context` gives an entry point and its libraries a shared workgroup and
subgroup context. The application sets workgroup sizes at pipeline creation;
libraries use them to size scratch memory and declare algorithm requirements.
`WorkgroupContext` carries actual invocation and subgroup IDs from the entry
point to library functions.

Import it from `nibe_gpu::workgroup::context`. All configuration imports must resolve
to the same module instance.

## Shader authors

Connect your entry point’s workgroup dimensions to the shared configuration and
expose the values the host can set. This keeps your shader and its libraries
using the same sizes as the host tunes each pipeline.

Choose one mode per pipeline. Changing its values requires a new pipeline.

For a one-dimensional workgroup, use `WORKGROUP_SIZE`:

```wesl
public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;

@compute @workgroup_size(WORKGROUP_SIZE)
fn main() {
    // Call your compute routines here.
}
```

### Explicit dimensions

For a workgroup with a shape, use the three dimensions:

```wesl
public import nibe_gpu::workgroup::context::{
    WORKGROUP_SIZE_X,
    WORKGROUP_SIZE_Y,
    WORKGROUP_SIZE_Z
};

@compute @workgroup_size(
    WORKGROUP_SIZE_X,
    WORKGROUP_SIZE_Y,
    WORKGROUP_SIZE_Z
)
fn main() {
    // Call your compute routines here.
}
```

In **dimensional mode**, supply X and optionally Y/Z, which default to one.
For example, X = 16 and Y = 8 gives 128 invocations. Leave `WORKGROUP_SIZE` unset
so it derives the total as X × Y × Z.

## Library authors

Use the shared values for scratch memory and algorithm sizing, and declare
requirements with the validation helpers. Your library can then adapt to the
application’s configuration and reject incompatible settings at pipeline creation.

A library that only needs the total can work with either mode:

```wesl
import nibe_gpu::workgroup::context::WORKGROUP_SIZE;

var<workgroup> scratch: array<f32, WORKGROUP_SIZE>;
```

Nibe's collectives borrow regions from the ordinary buffer in
`nibe_gpu::workgroup::scratch`. `SCRATCH_SIZE` defaults to
`4 * WORKGROUP_SIZE` words; `ATOMIC_SCRATCH_SIZE` independently defaults to
one word per lane, and at least 32 words. Both are measured in 4-byte words.
User code may acquire regions from these same buffers and retain them across
library calls, leaving enough free capacity for each callee. See [scratch allocation and borrowing](contributing/collectives.md).
For host configuration, see [resizing the built-in scratch buffers](#resizing-the-built-in-scratch-buffers).

The four modules under `nibe_gpu::workgroup` are `context` (configuration and
builtins), `arena` (general allocation over caller-owned arrays), `scratch`
(two general-purpose shared buffers and their arenas), and `dispatch` (dispatch sizing and
indexing). The general arena measures capacity in backing-array elements;
the scratch buffers always measure it in four-byte words.

Libraries that need X/Y/Z should call `require_dimensional_config()`.
Expose host-configurable values through `public import` in the entry point;
libraries use ordinary imports.

### Declare what an algorithm requires

The module provides three helpers:

- `require_workgroup_config()`: positive total, in either mode.
- `require_dimensional_config()`: positive X, rejecting scalar-only configuration.
- `require_power_of_two_workgroup()`: positive, power-of-two total.

Call helpers wherever their guarantees are needed:

```wesl
import nibe_gpu::workgroup::context::{
    require_dimensional_config,
    require_power_of_two_workgroup
};

public fn process_tile() {
    require_dimensional_config();
    require_power_of_two_workgroup();
    // Process the tile.
}
```

A statically reachable call makes its requirement apply at pipeline creation,
even inside a runtime branch. Unused helpers impose no requirements. Repeated
and nested calls are safe.

Valid checks have no observable runtime effect and are expected to be optimized
away.

## WorkgroupContext and subgroups

Use `WorkgroupContext` as a compute entry-point parameter and pass it unchanged
to Nibe's workgroup collectives. The implementation supplies its builtin
members; the application does not construct subgroup IDs or counts.

```wesl
public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;
import nibe_gpu::workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::reduce::reduce_sum_u32;

@group(0) @binding(0) var<storage, read_write> output: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn main(ctx: WorkgroupContext) {
    output[ctx.index] = reduce_sum_u32(1u, ctx);
}
```

The same entry point works in both link modes:

- With `subgroups` disabled (the default), the context contains only `index`,
  supplied by `local_invocation_index`. Reductions use a workgroup tree and
  support scalar and multidimensional workgroups.
- With `subgroups` enabled, the context also contains `subgroup_id`,
  `num_subgroups` and `subgroup_size`, supplied by those builtins. Reductions use subgroup arithmetic
  first, then combine the partial results. The pinned Naga 30
  toolchain requires one-dimensional workgroups for this context.

Set `options.features.set("subgroups", true)` in the Rust linker and enable
`wgpu::Features::SUBGROUP` on the device. Set the flag consistently across the
linked shader. The flag chooses code at link time; it does not detect hardware.
Unsupported devices must use the disabled mode. For browser WebGPU, also check
`navigator.gpu.wgslLanguageFeatures.has("subgroup_id")`, enable the device's
`"subgroups"` feature, and emit `enable subgroups;` in the linked WGSL.

No subgroup-size pipeline override is needed. Hardware chooses the subgroup
size, and reductions support partial subgroups and workgroups smaller than a
subgroup. `ctx.subgroup_size` reports that size: a power of two from 4 to 128,
the same throughout a dispatch. A subgroup may have fewer active invocations
than that size, usually only the last subgroup of a workgroup, but WGSL doesn't
promise it; the collectives stay correct either way.

Collectives that need lanes
in `ctx.index` order, such as the workgroup scans, check the layout at run time
and fall back to their workgroup path when it does not match.

`ctx.num_subgroups` counts the workgroup's subgroups;
all invocations must reach a workgroup collective in uniform control flow, so
all those subgroups participate. Logical padding contributes an identity value.

Scalar collectives require `WORKGROUP_SIZE` free ordinary words. Vector
reductions and scans require `4 * WORKGROUP_SIZE` free words, stored as scalar
components with a four-word stride. Sequential scalar and vector calls reuse
one buffer. Nested live regions add to the required capacity.

At 1024 lanes, the default ordinary buffer alone uses 16384 bytes, and the
default atomic buffer another 4096. Their arena metadata and any
algorithm-local variables require additional storage, so use a device with a
higher `maxComputeWorkgroupStorageSize`, reduce the workgroup size, or override
the buffer capacities for algorithms needing fewer words. The
GPU test runner requests the adapter's supported storage limit, including
32 KiB where available, and reports optional configurations that do not fit.

Small workgroup variables remain separate: broadcasts use a four-word slot;
unordered range allocation uses an atomic counter; subgroup reductions use
count/result publication slots; scans and segmented operations retain atomic
layout flags; subgroup histogram finishing uses a chunk-size slot. Each
workgroup variable is rounded up to 16 bytes for the device storage limit.
Only statically reachable resources are retained.

Every lane receives the same reduction result, accepted as workgroup-uniform
for branches and loops containing more collectives. Floating-point operations
may run in a different order in each subgroup mode, so results can differ.

See the [Rust subgroup example](#setting-up-subgroups-in-rust).

## Built-in scratch buffers

`nibe_gpu::workgroup::scratch` provides two general-purpose buffers that
applications, downstream libraries, and Nibe collectives can share within each
workgroup:

- `scratch` is an `array<u32, SCRATCH_SIZE>` for ordinary values, including
  floating-point values stored through bitcasts. `SCRATCH_SIZE` defaults to
  `4 * WORKGROUP_SIZE`.
- `atomic_scratch` is an `array<atomic<u32>, ATOMIC_SCRATCH_SIZE>` for atomic
  operations. `ATOMIC_SCRATCH_SIZE` defaults to `WORKGROUP_SIZE`, and to no
  less than 32: enough for 16 histogram bins and 16 claim cursors.

Both capacities are in **4-byte words**, and each buffer has its own arena
with two ends:

- The **stack end** grows up from word 0. All lanes cooperatively reserve
  regions with `scratch_acquire` or `atomic_scratch_acquire`, then release them
  in reverse acquisition order with the corresponding release function. Nibe's
  collectives use this end for temporary work.
- The **pool end** grows down from the last word, in blocks of
  `SCRATCH_POOL_BLOCK_WORDS` or `ATOMIC_SCRATCH_POOL_BLOCK_WORDS` words. Reserve
  regions with `scratch_pool_acquire` or `atomic_scratch_pool_acquire`, and
  release them in any order with the matching `*_pool_release`, passing the
  same length. Claims round up to whole blocks. Nibe's workgroup collections
  keep their storage here. Each block size defaults to its buffer's capacity
  divided by 64, rounded up, because a pool hands out at most 64 blocks.

The ends share the free space between them. The arenas start empty for each
workgroup; initialize a region's contents before reading them.

Nibe's reductions, scans and sorting functions borrow ordinary scratch regions.
Applications can keep their own regions live across those calls if they leave
enough free capacity for the callee. The default `collectives::histogram` and
the collections in `collections::workgroup` take their storage from these
buffers; their raw forms, `collectives::raw::histogram` and
`collections::workgroup::raw`, accept a buffer pointer, so they can use regions
of `atomic_scratch` or application-owned storage. Releasing a
region lets later calls reuse the same memory, reducing the need for separate
per-library buffers. Small algorithm-local variables remain separate.

These buffers are workgroup memory allocated by the shader. They are not host
`wgpu::Buffer` objects and need no bind-group entries. Their capacities are
pipeline overrides: changing them requires creating a pipeline with the new
values. Unused buffers are removed by linking; use positive capacities for
buffers that remain in the shader.

## Host applications

Choose configuration values supported by the device, supply them at pipeline
creation, and dispatch workgroups using those same sizes. One configuration then
controls the shader and its libraries without separate settings for each library.

Use the linker's mapped names for pipeline constants. WESL 0.6 mangles imported
overrides even with `public import`; the examples use its default `EscapeMangler`.

### Rust with wgpu

Pipeline creation and dispatch share one `WORKGROUP_SIZE` constant. This wgpu 30
example writes each invocation's index, skipping excess lanes in the last workgroup:

```wesl
public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;

@group(0) @binding(0)
var<storage, read_write> output: array<u32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn main(@builtin(global_invocation_id) id: vec3u) {
    if id.x >= arrayLength(&output) {
        return;
    }
    output[id.x] = id.x;
}
```

```rust
use anyhow::{Result, ensure};
use wesl::{Mangler, mangler::EscapeMangler};

const WORKGROUP_SIZE: u32 = 128;

fn create_compute_pipeline(
    device: &wgpu::Device,
    linked_wgsl: &str,
) -> wgpu::ComputePipeline {
    // Use the declaration's defining module, not the entry point's module.
    let config_module = "nibe_gpu::workgroup::context".parse().unwrap();
    let workgroup_size = EscapeMangler.mangle(&config_module, "WORKGROUP_SIZE");
    let constants = [(workgroup_size.as_str(), f64::from(WORKGROUP_SIZE))];

    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: Some("compute shader"),
        source: wgpu::ShaderSource::Wgsl(linked_wgsl.into()),
    });

    device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("128-lane compute pipeline"),
        layout: None,
        module: &shader,
        entry_point: Some("main"),
        compilation_options: wgpu::PipelineCompilationOptions {
            constants: &constants,
            ..Default::default()
        },
        cache: None,
    })
}

fn launch_compute(
    device: &wgpu::Device,
    queue: &wgpu::Queue,
    pipeline: &wgpu::ComputePipeline,
    element_count: u32,
) -> Result<Option<wgpu::Buffer>> {
    // No work and no zero-length storage buffer for an empty input.
    if element_count == 0 {
        return Ok(None);
    }

    let workgroup_count = element_count.div_ceil(WORKGROUP_SIZE);
    let byte_size = u64::from(element_count) * 4;
    let limits = device.limits();
    ensure!(workgroup_count <= limits.max_compute_workgroups_per_dimension,
        "dispatch is too large; split the workload into batches");
    ensure!(byte_size <= limits.max_buffer_size
        && byte_size <= u64::from(limits.max_storage_buffer_binding_size),
        "output exceeds the device's buffer limits");

    let output = device.create_buffer(&wgpu::BufferDescriptor {
        label: Some("compute output"),
        size: byte_size,
        usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC,
        mapped_at_creation: false,
    });
    let bind_group = device.create_bind_group(&wgpu::BindGroupDescriptor {
        label: Some("compute output binding"),
        layout: &pipeline.get_bind_group_layout(0),
        entries: &[wgpu::BindGroupEntry {
            binding: 0,
            resource: output.as_entire_binding(),
        }],
    });
    let mut encoder = device.create_command_encoder(&Default::default());
    {
        let mut pass = encoder.begin_compute_pass(&Default::default());
        pass.set_pipeline(pipeline);
        pass.set_bind_group(0, &bind_group, &[]);
        pass.dispatch_workgroups(workgroup_count, 1, 1);
    }
    queue.submit([encoder.finish()]);
    Ok(Some(output))
}
```

Use both functions with the same device and its queue:

```rust
let pipeline = create_compute_pipeline(&device, &linked_wgsl);
let output = launch_compute(&device, &queue, &pipeline, 1_000)?;
```

For 1,000 elements, this submits eight workgroups of 128 invocations; the bounds
check skips 24 excess lanes. Dispatch must use the same size as pipeline creation.

For the dimensional entry point, replace the scalar constant setup with:

```rust
let config_module = "nibe_gpu::workgroup::context".parse().unwrap();
let size_x = EscapeMangler.mangle(&config_module, "WORKGROUP_SIZE_X");
let size_y = EscapeMangler.mangle(&config_module, "WORKGROUP_SIZE_Y");
let constants = [(size_x.as_str(), 16.0), (size_y.as_str(), 8.0)];
```

Z defaults to one and the total derives to 128. Adapt the shader indexing and
dispatch counts to the dimensions; the launch example above is one-dimensional.

### Resizing the built-in scratch buffers

Grow or shrink the two buffers independently by setting `SCRATCH_SIZE` and
`ATOMIC_SCRATCH_SIZE` at pipeline creation. Omitting an override keeps its
default. Expose the overrides in the entry-point shader:

```wesl
public import nibe_gpu::workgroup::context::WORKGROUP_SIZE;
public import nibe_gpu::workgroup::scratch::{SCRATCH_SIZE, ATOMIC_SCRATCH_SIZE};
```

For a linked shader that uses both buffers, this variant of the pipeline helper
above accepts their capacities in words. It uses the same WESL name mapping:

```rust
use wesl::{Mangler, mangler::EscapeMangler};

fn create_scratch_pipeline(
    device: &wgpu::Device,
    linked_wgsl: &str,
    scratch_words: u32,
    atomic_scratch_words: u32,
) -> wgpu::ComputePipeline {
    let context_module = "nibe_gpu::workgroup::context".parse().unwrap();
    let scratch_module = "nibe_gpu::workgroup::scratch".parse().unwrap();
    let workgroup_size = EscapeMangler.mangle(&context_module, "WORKGROUP_SIZE");
    let scratch_size = EscapeMangler.mangle(&scratch_module, "SCRATCH_SIZE");
    let atomic_size = EscapeMangler.mangle(&scratch_module, "ATOMIC_SCRATCH_SIZE");
    let constants = [
        (workgroup_size.as_str(), 128.0),
        (scratch_size.as_str(), f64::from(scratch_words)),
        (atomic_size.as_str(), f64::from(atomic_scratch_words)),
    ];
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: Some("scratch shader"),
        source: wgpu::ShaderSource::Wgsl(linked_wgsl.into()),
    });
    device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("128-lane pipeline with custom scratch"),
        layout: None,
        module: &shader,
        entry_point: Some("main"),
        compilation_options: wgpu::PipelineCompilationOptions {
            constants: &constants,
            ..Default::default()
        },
        cache: None,
    })
}
```

For 128 lanes, the defaults are 512 ordinary words (2048 bytes) and 32 atomic
words (128 bytes). These examples create larger and smaller configurations:

```rust
// Grow to 1024 ordinary words (4096 bytes) and 64 atomic words (256 bytes).
let roomy = create_scratch_pipeline(&device, &linked_wgsl, 1024, 64);

// Shrink to 128 ordinary words (512 bytes) and 16 atomic words (64 bytes).
let compact = create_scratch_pipeline(&device, &linked_wgsl, 128, 16);
```

Choose capacities for the shader's peak simultaneous usage. The compact
configuration can fit a scalar collective's 128-word region, but cannot fit a
vector reduction or scan, or a live parent region alongside that scalar
collective. Its atomic buffer can hold 16 histogram bins without a separate
16-word claim-cursor region. A direct acquisition reports `ARENA_EXHAUSTED`
when it cannot fit. Nibe collectives record exhaustion and skip accesses to the
failed region; their results must be discarded. Check the report before using
those results for indexing, controlling execution or another operation's
preconditions, as shown below.

The byte counts above cover the arrays only. Include each used arena's metadata
(32 bytes, including exhaustion tracking), algorithm-local variables,
and application workgroup storage when checking
`device.limits().max_compute_workgroup_storage_size`. Request a sufficient
supported limit when creating the device; increasing a pipeline override does
not increase the device limit.

### Reporting exhaustion and retrying

Every arena records its largest failed nonzero acquisition's **shortfall**.
For the stack end, it is requested elements minus remaining capacity. For the
pool end, it is the elements by which the longest reachable run of free blocks
fell short, counted in whole blocks; a disabled pool records the whole request.
The ordinary and atomic scratch buffers record it independently in 4-byte
words. Custom arenas use their backing
array's element units. Zero means no exhaustion; zero-length requests do not
change this value even though they return `ARENA_EXHAUSTED`.

For example, a 512-word arena with 480 words live has 32 words left. A request
for 96 words fails and records a shortfall of 64. Later failures keep the maximum,
and releases do not clear it. Built-in reports last for the workgroup's lifetime;
`arena_init` resets a custom arena's report, so publish it before reinitializing.

Read the local value collectively with `scratch_max_missing(ctx)`,
`atomic_scratch_max_missing(ctx)`, or `arena_max_missing(&custom, ctx)`. These
return workgroup-uniform values. Keep result-dependent work behind a check and
ensure all lanes still reach reporting:

```wesl
import nibe_gpu::workgroup::scratch::{
    scratch_max_missing, scratch_report_exhaustion,
    atomic_scratch_report_exhaustion,
};

// The application owns this binding and assigns each arena its own slot.
@group(0) @binding(1)
var<storage, read_write> arena_reports: array<atomic<u32>, 3>;

// Inside a compute entry point, with every lane participating:
let sum = reduce_sum_u32(value, ctx);
if scratch_max_missing(ctx) == 0u {
    output[global_index] = sum;
}
scratch_report_exhaustion(&arena_reports[0], ctx);
atomic_scratch_report_exhaustion(&arena_reports[1], ctx);
```

For a custom arena, use the same protocol and another slot:

```wesl
arena_report_exhaustion(&custom, &arena_reports[2], ctx);
```

The reporting helpers require `unrestricted_pointer_parameters`. They perform
one workgroup barrier and, when the shortfall is nonzero, one `atomicMax` from
the workgroup leader. Repeated reports are harmless and clear neither the local
record nor the destination. Without the pointer feature, built-in scratch
getters still work: have lane zero apply `atomicMax` to your storage buffer
directly after the collective getter returns.

The host can read storage buffers, not workgroup memory. Allocate the three
report words (12 bytes) and a readback buffer:

```rust
let reports = device.create_buffer(&wgpu::BufferDescriptor {
    label: Some("arena exhaustion reports"),
    size: 12,
    usage: wgpu::BufferUsages::STORAGE
        | wgpu::BufferUsages::COPY_DST
        | wgpu::BufferUsages::COPY_SRC,
    mapped_at_creation: false,
});
let readback = device.create_buffer(&wgpu::BufferDescriptor {
    label: Some("arena exhaustion readback"),
    size: 12,
    usage: wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::MAP_READ,
    mapped_at_creation: false,
});
```

Bind `reports` at the shader's chosen binding. Before each attempt, call
`encoder.clear_buffer(&reports, 0, None)` before opening the compute pass.
After ending that pass, copy the reports and wait for readback:

```rust
encoder.copy_buffer_to_buffer(&reports, 0, &readback, 0, 12);
let submission = queue.submit([encoder.finish()]);
let (send, receive) = std::sync::mpsc::channel();
readback.map_async(wgpu::MapMode::Read, .., move |result| {
    let _ = send.send(result);
});
device.poll(wgpu::PollType::Wait {
    submission_index: submission,
    timeout: None,
})?;
receive.recv()??;
let missing: Vec<u32> = {
    let bytes = readback.get_mapped_range(..)?;
    bytes.as_chunks::<4>().0.iter()
        .map(|word| u32::from_le_bytes(*word))
        .collect()
};
readback.unmap();
// missing[0]: ordinary words; missing[1]: atomic words; missing[2]: custom elements.
```

Workgroups sharing a report slot must use the same capacity and element units.
A nonzero slot gives the largest observed shortfall across those workgroups.
Discard the attempt's output and recreate the affected pipeline with more
capacity, then clear the report and rerun. Add capacity and shortfall using
host-side wide arithmetic, and check representability and the device's total
workgroup-storage limit. A successful retry reports zero in every slot.

The reported shortfall is a lower bound for the next attempt: failure may have
skipped later allocations. A pool shortfall may also persist after adding
capacity: free blocks split up by live claims do not combine, a pool never
holds more than 64 blocks, and a block size of zero disables it. Raise the
block-size override as well as the capacity when a pool needs longer runs.
Retrying can reveal a larger requirement. Also reset
any application state the failed attempt modified before retrying; the reporting
helpers do not roll back storage writes. A report is not a completion flag—wait
for the dispatch and readback, as above.

### Setting up subgroups in Rust

The example enables the WESL `subgroups` flag and the device's
`wgpu::Features::SUBGROUP`. It accepts implementation-selected subgroup sizes.

Save the reduction shader from
[WorkgroupContext and subgroups](#workgroupcontext-and-subgroups) as
`app_shaders/main.wesl`. Every invocation writes the sum across the whole
workgroup (128) into the output buffer.

For native wgpu 30, omit `enable subgroups;`: its parser rejects the directive,
although subgroup operations are supported.

The host function takes Nibe's `shaders/` and your `app_shaders/` directories,
checks the adapter, and creates the pipeline.

```rust
use anyhow::{Context, Result, ensure};
use std::path::Path;
use wesl::{Mangler, mangler::EscapeMangler, resolver::{FileResolver, Router}};

async fn create_subgroup_pipeline(
    nibe_shaders: &Path,
    app_shaders: &Path,
) -> Result<(wgpu::Device, wgpu::Queue, wgpu::ComputePipeline)> {
    let workgroup_size = 128u32;

    let instance = wgpu::Instance::default();
    let adapter = instance
        .request_adapter(&wgpu::RequestAdapterOptions::default())
        .await
        .context("no GPU adapter available")?;
    ensure!(adapter.features().contains(wgpu::Features::SUBGROUP), "adapter does not support subgroup operations");

    let limits = adapter.limits();
    ensure!(
        workgroup_size <= limits.max_compute_workgroup_size_x
            && workgroup_size <= limits.max_compute_invocations_per_workgroup,
        "adapter cannot run a 128-invocation workgroup"
    );

    let (device, queue) = adapter.request_device(&wgpu::DeviceDescriptor {
        label: Some("subgroup device"),
        required_features: wgpu::Features::SUBGROUP,
        ..Default::default()
    }).await?;

    let mut resolver = Router::new();
    resolver.mount_resolver("nibe_gpu".parse()?, FileResolver::new(nibe_shaders));
    resolver.mount_resolver("package".parse()?, FileResolver::new(app_shaders));
    let mut options = wesl::CompileOptions::default();
    options.features.set("subgroups", true);
    let compiler = wesl::Compiler::new_with_resolver(options, resolver);
    let linked = compiler.compile_module(&"package::main".parse()?)
        .map_err(|error| anyhow::anyhow!("{error}"))?;
    let wgsl = linked.syntax.to_string();

    let config_module = "nibe_gpu::workgroup::context".parse()?;
    let workgroup_key = EscapeMangler.mangle(&config_module, "WORKGROUP_SIZE");
    let constants = [(workgroup_key.as_str(), f64::from(workgroup_size))];

    let scope = device.push_error_scope(wgpu::ErrorFilter::Validation);
    let module = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: Some("subgroup shader"),
        source: wgpu::ShaderSource::Wgsl(wgsl.into()),
    });
    let pipeline = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some("subgroup reduction pipeline"),
        layout: None,
        module: &module,
        entry_point: Some("main"),
        compilation_options: wgpu::PipelineCompilationOptions {
            constants: &constants,
            ..Default::default()
        },
        cache: None,
    });
    if let Some(error) = scope.pop().await {
        anyhow::bail!("subgroup pipeline validation failed: {error}");
    }
    Ok((device, queue, pipeline))
}
```

Call it from synchronous Rust with:

```rust
let (device, queue, pipeline) = pollster::block_on(create_subgroup_pipeline(
    Path::new("shaders"),
    Path::new("app_shaders"),
))?;
```

Bind an output buffer of at least 512 bytes at group 0, binding 0, and dispatch
one workgroup. The function checks the selected adapter; it does not search for
a matching one. Leave internal `valid_*` overrides unset so validation applies.

### Error signaling

An invalid requirement produces a division-by-zero error at pipeline creation.
Check for a positive total, positive X when dimensions are required, a
power-of-two total where required. Subgroup hardware support is a device feature
requirement, not a pipeline constant check.

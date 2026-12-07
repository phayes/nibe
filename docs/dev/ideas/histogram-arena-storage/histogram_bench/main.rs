//! Prototype benchmark: workgroup histograms with and without atomics.
//!
//! Compares `nibe_gpu::collectives::histogram` (atomic counts and claims) with
//! the two atomic-free prototypes in `plain.wesl`. First checks every variant
//! against a CPU reference, then times them.
//!
//! With `--access`, instead compares plain and atomic workgroup words for
//! access patterns other than a histogram.
//!
//! Copy this directory to `examples/histogram_bench/` at the repository root,
//! then run `cargo run --release --example histogram_bench`. Set
//! `WGPU_BACKEND` or `WGPU_POWER_PREF` to choose the adapter, as for
//! `nibe test`. Pass `--verify-only` to skip timing.

use anyhow::{Context, Result, bail, ensure};
use std::path::Path;
use std::time::{Duration, Instant};
use wesl::{
    Mangler,
    resolver::{FileResolver, Router, VirtualResolver},
};

// ---------------------------------------------------------------------------
// Shader generation

/// One histogram implementation, as the entry-point template sees it.
#[derive(Clone, Copy, PartialEq, Debug)]
enum Variant {
    Atomic,
    Pairs,
    Chunks,
}

impl Variant {
    fn name(self) -> &'static str {
        match self {
            Variant::Atomic => "atomic",
            Variant::Pairs => "pairs",
            Variant::Chunks => "chunks",
        }
    }

    // Returns the pool variable and the begin, add, finish, read, claim-start
    // and claim functions.
    fn functions(self) -> [&'static str; 7] {
        match self {
            Variant::Atomic => [
                "atomic_pool",
                "histogram_begin",
                "atomic_add",
                "histogram_finish",
                "histogram_read",
                "histogram_claim_start",
                "atomic_claim",
            ],
            Variant::Pairs => [
                "plain_pool",
                "plain_begin",
                "plain_add_pairs",
                "plain_finish",
                "plain_read",
                "plain_claim_start",
                "plain_claim_pairs",
            ],
            Variant::Chunks => [
                "plain_pool",
                "plain_begin",
                "plain_add_chunks",
                "plain_finish",
                "plain_read",
                "plain_claim_start",
                "plain_claim_chunks",
            ],
        }
    }

    /// Whether the variant supports `bins` with `workgroup_size` lanes.
    fn supports(self, bins: u32, workgroup_size: u32) -> bool {
        self != Variant::Chunks || bins <= workgroup_size
    }
}

const PRELUDE: &str = r#"
import nibe_gpu::workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::workgroup::scratch::ATOMIC_SCRATCH_SIZE;
import nibe_gpu::collectives::histogram::{
    Histogram, histogram_begin, histogram_add, histogram_finish,
    histogram_read, histogram_claim_start, histogram_claim,
};
import package::plain::{
    plain_begin, plain_finish, plain_read, plain_claim_start,
    plain_add_pairs, plain_claim_pairs, plain_add_chunks, plain_claim_chunks,
};

override BINS: u32;
override FIRST: u32;
override CURSORS: u32;
override ROUNDS: u32;
override KEY_BLOCKS: u32;
override CLAIM: bool;

@group(0) @binding(0) var<storage, read> keys: array<u32>;
@group(0) @binding(1) var<storage, read_write> out: array<u32>;

var<workgroup> atomic_pool: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;
var<workgroup> plain_pool: array<u32, ATOMIC_SCRATCH_SIZE>;

// The atomic module's add and claim, with the collective signatures.
fn atomic_add(pool: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>, h: Histogram, bin: u32, ctx: WorkgroupContext) {
    histogram_add(pool, h, bin);
}

fn atomic_claim(pool: ptr<workgroup, array<atomic<u32>, ATOMIC_SCRATCH_SIZE>>, h: Histogram, cursors: u32, bin: u32, ctx: WorkgroupContext) -> u32 {
    return histogram_claim(pool, h, cursors, bin);
}

// Same key loads and output as the timing kernels, with no histogram.
@compute @workgroup_size(WORKGROUP_SIZE)
fn time_baseline(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u) {
    let items = ROUNDS * WORKGROUP_SIZE;
    let keys_at = (group.x % KEY_BLOCKS) * items;
    var acc = 0u;
    for (var round = 0u; round < ROUNDS; round++) {
        acc = acc * 31u + keys[keys_at + round * WORKGROUP_SIZE + ctx.index];
    }
    if CLAIM {
        for (var round = 0u; round < ROUNDS; round++) {
            acc = acc * 31u + keys[keys_at + round * WORKGROUP_SIZE + ctx.index];
        }
    }
    out[group.x * WORKGROUP_SIZE + ctx.index] = acc;
}

var<workgroup> barrier_stage: array<u32, WORKGROUP_SIZE>;

// The baseline plus, per round, one neighbour exchange and 4 barriers: the
// synchronisation `plain_add_chunks` does, without its counting.
@compute @workgroup_size(WORKGROUP_SIZE)
fn time_barriers(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u) {
    let items = ROUNDS * WORKGROUP_SIZE;
    let keys_at = (group.x % KEY_BLOCKS) * items;
    var acc = 0u;
    for (var round = 0u; round < ROUNDS; round++) {
        barrier_stage[ctx.index] = keys[keys_at + round * WORKGROUP_SIZE + ctx.index];
        workgroupBarrier();
        acc = acc * 31u + barrier_stage[(ctx.index + 1u) % WORKGROUP_SIZE];
        workgroupBarrier();
        workgroupBarrier();
        workgroupBarrier();
    }
    out[group.x * WORKGROUP_SIZE + ctx.index] = acc;
}
"#;

// `@MODE`, `@VARIANT`, `@POOL`, `@BEGIN` and so on are replaced per entry point.
const ENTRY: &str = r#"
@compute @workgroup_size(WORKGROUP_SIZE)
fn @MODE_@VARIANT(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u) {
    let h = Histogram(FIRST, BINS);
    let items = ROUNDS * WORKGROUP_SIZE;
    let keys_at = (group.x % KEY_BLOCKS) * items;
    let out_at = group.x * @OUT_PER_GROUP;

    // Count every round's keys.
    @BEGIN(&@POOL, h, ctx);
    for (var round = 0u; round < ROUNDS; round++) {
        @ADD(&@POOL, h, keys[keys_at + round * WORKGROUP_SIZE + ctx.index], ctx);
    }
    @FINISH(&@POOL, h, ctx);

    // Claim a slot for every key.
    var acc = 0u;
    if CLAIM {
        @CLAIM_START(&@POOL, h, CURSORS, ctx);
        for (var round = 0u; round < ROUNDS; round++) {
            let item = round * WORKGROUP_SIZE + ctx.index;
            let slot = @CLAIM_FN(&@POOL, h, CURSORS, keys[keys_at + item], ctx);
            @SINK_SLOT
        }
    }

    // Read every bin's count.
    for (var b = ctx.index; b < BINS; b += WORKGROUP_SIZE) {
        let count = @READ(&@POOL, h, b).count;
        @SINK_COUNT
    }
    @SINK_END
}
"#;

// Workgroup storage an arena could manage, accessed as plain words, as atomic
// words, or (for comparison) as a typed `vec4<u32>` array.
const ACCESS_PRELUDE: &str = r#"
var<workgroup> arena_plain: array<u32, ATOMIC_SCRATCH_SIZE>;
var<workgroup> arena_atomic: array<atomic<u32>, ATOMIC_SCRATCH_SIZE>;
var<workgroup> arena_vec: array<vec4<u32>, WORKGROUP_SIZE>;

fn w_plain_load(i: u32) -> u32 { return arena_plain[i]; }
fn w_plain_store(i: u32, v: u32) { arena_plain[i] = v; }
fn w_plain_load4(i: u32) -> vec4u {
    return vec4u(arena_plain[4u * i], arena_plain[4u * i + 1u],
        arena_plain[4u * i + 2u], arena_plain[4u * i + 3u]);
}
fn w_plain_store4(i: u32, v: vec4u) {
    arena_plain[4u * i] = v.x;
    arena_plain[4u * i + 1u] = v.y;
    arena_plain[4u * i + 2u] = v.z;
    arena_plain[4u * i + 3u] = v.w;
}

fn w_atomic_load(i: u32) -> u32 { return atomicLoad(&arena_atomic[i]); }
fn w_atomic_store(i: u32, v: u32) { atomicStore(&arena_atomic[i], v); }
fn w_atomic_load4(i: u32) -> vec4u {
    return vec4u(atomicLoad(&arena_atomic[4u * i]), atomicLoad(&arena_atomic[4u * i + 1u]),
        atomicLoad(&arena_atomic[4u * i + 2u]), atomicLoad(&arena_atomic[4u * i + 3u]));
}
fn w_atomic_store4(i: u32, v: vec4u) {
    atomicStore(&arena_atomic[4u * i], v.x);
    atomicStore(&arena_atomic[4u * i + 1u], v.y);
    atomicStore(&arena_atomic[4u * i + 2u], v.z);
    atomicStore(&arena_atomic[4u * i + 3u], v.w);
}

fn w_vec_load4(i: u32) -> vec4u { return arena_vec[i]; }
fn w_vec_store4(i: u32, v: vec4u) { arena_vec[i] = v; }
"#;

// Scalar access patterns, instantiated for `@V` = `plain` and `atomic`.
const ACCESS_SCALAR: &str = r#"
// A Hillis-Steele inclusive scan of each round's keys: log2(WORKGROUP_SIZE)
// steps of load, barrier, store, barrier.
@compute @workgroup_size(WORKGROUP_SIZE)
fn access_scan_@V(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u) {
    let items = ROUNDS * WORKGROUP_SIZE;
    let keys_at = (group.x % KEY_BLOCKS) * items;
    let lane = ctx.index;
    var acc = 0u;
    for (var round = 0u; round < ROUNDS; round++) {
        var v = keys[keys_at + round * WORKGROUP_SIZE + lane];
        w_@V_store(lane, v);
        workgroupBarrier();
        for (var d = 1u; d < WORKGROUP_SIZE; d <<= 1u) {
            if lane >= d {
                v += w_@V_load(lane - d);
            }
            workgroupBarrier();
            w_@V_store(lane, v);
            workgroupBarrier();
        }
        acc = acc * 31u + v;
    }
    out[group.x * WORKGROUP_SIZE + lane] = acc;
}

// Each lane reads every lane's key and counts the smaller ones.
@compute @workgroup_size(WORKGROUP_SIZE)
fn access_pairs_@V(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u) {
    let items = ROUNDS * WORKGROUP_SIZE;
    let keys_at = (group.x % KEY_BLOCKS) * items;
    let lane = ctx.index;
    var acc = 0u;
    for (var round = 0u; round < ROUNDS; round++) {
        let key = keys[keys_at + round * WORKGROUP_SIZE + lane];
        w_@V_store(lane, key);
        workgroupBarrier();
        var smaller = 0u;
        for (var other = 0u; other < WORKGROUP_SIZE; other++) {
            smaller += select(0u, 1u, w_@V_load(other) < key);
        }
        workgroupBarrier();
        acc = acc * 31u + smaller;
    }
    out[group.x * WORKGROUP_SIZE + lane] = acc;
}
"#;

// A four-word exchange, instantiated for `@V` = `plain`, `atomic` and `vec`.
const ACCESS_VEC4: &str = r#"
// Eight exchanges per round: each lane adds a rotating neighbour's vector.
@compute @workgroup_size(WORKGROUP_SIZE)
fn access_vec4_@V(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u) {
    let items = ROUNDS * WORKGROUP_SIZE;
    let keys_at = (group.x % KEY_BLOCKS) * items;
    let lane = ctx.index;
    var acc = 0u;
    for (var round = 0u; round < ROUNDS; round++) {
        let key = keys[keys_at + round * WORKGROUP_SIZE + lane];
        var x = vec4u(key, key ^ 1u, key + 7u, key * 3u);
        for (var k = 0u; k < 8u; k++) {
            w_@V_store4(lane, x);
            workgroupBarrier();
            x += w_@V_load4((lane + 1u + k) % WORKGROUP_SIZE);
            workgroupBarrier();
        }
        acc = acc * 31u + (x.x ^ x.y ^ x.z ^ x.w);
    }
    out[group.x * WORKGROUP_SIZE + lane] = acc;
}
"#;

/// The workgroup-access kernels: (pattern, storage) pairs.
const ACCESS_KERNELS: [(&str, &str); 7] = [
    ("scan", "plain"),
    ("scan", "atomic"),
    ("pairs", "plain"),
    ("pairs", "atomic"),
    ("vec4", "vec"),
    ("vec4", "plain"),
    ("vec4", "atomic"),
];

/// Returns the benchmark module's source: every variant's verification and
/// timing entry points.
fn bench_module() -> String {
    let mut source = PRELUDE.to_string();
    source += ACCESS_PRELUDE;
    for storage in ["plain", "atomic"] {
        source += &ACCESS_SCALAR.replace("@V", storage);
    }
    for storage in ["vec", "plain", "atomic"] {
        source += &ACCESS_VEC4.replace("@V", storage);
    }
    for variant in [Variant::Atomic, Variant::Pairs, Variant::Chunks] {
        let [pool, begin, add, finish, read, claim_start, claim] = variant.functions();
        for mode in ["verify", "time"] {
            let (per_group, sink_slot, sink_count, sink_end) = if mode == "verify" {
                (
                    "(BINS + items)",
                    "out[out_at + BINS + item] = slot;",
                    "out[out_at + b] = count;",
                    "",
                )
            } else {
                (
                    "WORKGROUP_SIZE",
                    "acc = acc * 31u + slot;",
                    "acc += count;",
                    "out[out_at + ctx.index] = acc;",
                )
            };
            source += &ENTRY
                .replace("@MODE", mode)
                .replace("@VARIANT", variant.name())
                .replace("@OUT_PER_GROUP", per_group)
                .replace("@SINK_SLOT", sink_slot)
                .replace("@SINK_COUNT", sink_count)
                .replace("@SINK_END", sink_end)
                .replace("@POOL", pool)
                .replace("@BEGIN", begin)
                .replace("@ADD", add)
                .replace("@FINISH", finish)
                .replace("@READ", read)
                .replace("@CLAIM_START", claim_start)
                .replace("@CLAIM_FN", claim);
        }
    }
    source
}

/// Links the benchmark module against the library in `shaders/`, with the
/// `unrestricted_pointer_parameters` flag on and `subgroups` off.
fn link(root: &Path) -> Result<String> {
    let mut package = VirtualResolver::new();
    package.add_module("package::plain".parse()?, include_str!("plain.wesl").into());
    package.add_module("package::bench".parse()?, bench_module().into());

    let mut resolver = Router::new();
    resolver.mount_resolver("nibe_gpu".parse()?, FileResolver::new(root.join("shaders")));
    resolver.mount_resolver("package".parse()?, package);
    let mut options = wesl::CompileOptions::default();
    options
        .features
        .set("unrestricted_pointer_parameters", true);
    options.features.set("subgroups", false);
    let compiler = wesl::Compiler::new_with_resolver(options, resolver);
    let linked = compiler
        .compile_module(&"package::bench".parse()?)
        .map_err(|e| anyhow::anyhow!("{e}"))?;
    Ok(linked.syntax.to_string())
}

// ---------------------------------------------------------------------------
// GPU plumbing

struct Gpu {
    device: wgpu::Device,
    queue: wgpu::Queue,
    info: wgpu::AdapterInfo,
    module: wgpu::ShaderModule,
}

/// One histogram configuration: workgroup size, bins and pool layout.
#[derive(Clone, Copy, Debug)]
struct Config {
    workgroup_size: u32,
    bins: u32,
    first: u32,
    cursors: u32,
    rounds: u32,
    key_blocks: u32,
    claim: bool,
    /// `ATOMIC_SCRATCH_SIZE`: the size of every workgroup word array.
    words: u32,
}

impl Config {
    fn items(&self) -> u32 {
        self.rounds * self.workgroup_size
    }
}

impl Gpu {
    async fn open(wgsl: &str) -> Result<Self> {
        let instance =
            wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle_from_env());
        let adapter = instance
            .request_adapter(&wgpu::RequestAdapterOptions {
                power_preference: wgpu::PowerPreference::from_env().unwrap_or_default(),
                ..Default::default()
            })
            .await
            .context("no GPU adapter available")?;
        let info = adapter.get_info();
        let limits = adapter.limits();
        let (device, queue) = adapter
            .request_device(&wgpu::DeviceDescriptor {
                required_limits: wgpu::Limits {
                    max_compute_invocations_per_workgroup: limits
                        .max_compute_invocations_per_workgroup,
                    max_compute_workgroup_size_x: limits.max_compute_workgroup_size_x,
                    max_compute_workgroup_storage_size: limits.max_compute_workgroup_storage_size,
                    max_buffer_size: limits.max_buffer_size,
                    max_storage_buffer_binding_size: limits.max_storage_buffer_binding_size,
                    ..Default::default()
                },
                ..Default::default()
            })
            .await
            .context("could not open the GPU device")?;
        // `NIBE_BENCH_CHECKS` turns off Naga's index clamping (`no-bounds`), its
        // loop-bounding counters (`no-loop-bounds`), or both (`none`).
        let checks = std::env::var("NIBE_BENCH_CHECKS").unwrap_or_default();
        let runtime_checks = wgpu::ShaderRuntimeChecks {
            bounds_checks: !matches!(checks.as_str(), "no-bounds" | "none"),
            force_loop_bounding: !matches!(checks.as_str(), "no-loop-bounds" | "none"),
            ..wgpu::ShaderRuntimeChecks::checked()
        };
        println!("runtime checks: {runtime_checks:?}");
        let scope = device.push_error_scope(wgpu::ErrorFilter::Validation);
        // SAFETY: the shaders index only within their arrays (the verification
        // runs check every output) and every loop has a finite bound.
        let module = unsafe {
            device.create_shader_module_trusted(
                wgpu::ShaderModuleDescriptor {
                    label: None,
                    source: wgpu::ShaderSource::Wgsl(wgsl.into()),
                },
                runtime_checks,
            )
        };
        if let Some(error) = scope.pop().await {
            bail!("shader rejected: {error}");
        }
        Ok(Self {
            device,
            queue,
            info,
            module,
        })
    }

    /// Creates the pipeline for `entry` with `config`'s overrides.
    async fn pipeline(&self, entry: &str, config: &Config) -> Result<wgpu::ComputePipeline> {
        let library = |module: &str, name: &str| -> Result<String> {
            Ok(wesl::mangler::EscapeMangler.mangle(&module.parse()?, name))
        };
        let constants = [
            (
                library("nibe_gpu::workgroup::context", "WORKGROUP_SIZE")?,
                config.workgroup_size,
            ),
            (
                library("nibe_gpu::workgroup::scratch", "ATOMIC_SCRATCH_SIZE")?,
                config.words,
            ),
            ("BINS".to_string(), config.bins),
            ("FIRST".to_string(), config.first),
            ("CURSORS".to_string(), config.cursors),
            ("ROUNDS".to_string(), config.rounds),
            ("KEY_BLOCKS".to_string(), config.key_blocks),
            ("CLAIM".to_string(), u32::from(config.claim)),
        ];
        let constants: Vec<(&str, f64)> = constants
            .iter()
            .map(|(name, value)| (name.as_str(), f64::from(*value)))
            .collect();
        let scope = self.device.push_error_scope(wgpu::ErrorFilter::Validation);
        let pipeline = self
            .device
            .create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
                label: Some(entry),
                layout: None,
                module: &self.module,
                entry_point: Some(entry),
                compilation_options: wgpu::PipelineCompilationOptions {
                    constants: &constants,
                    ..Default::default()
                },
                cache: None,
            });
        if let Some(error) = scope.pop().await {
            bail!("pipeline {entry} rejected for {config:?}: {error}");
        }
        Ok(pipeline)
    }

    fn storage(&self, words: &[u32], read_only: bool) -> wgpu::Buffer {
        let buffer = self.device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: (words.len() * 4) as u64,
            usage: wgpu::BufferUsages::STORAGE
                | wgpu::BufferUsages::COPY_DST
                | if read_only {
                    wgpu::BufferUsages::empty()
                } else {
                    wgpu::BufferUsages::COPY_SRC
                },
            mapped_at_creation: false,
        });
        let bytes: Vec<u8> = words.iter().flat_map(|w| w.to_le_bytes()).collect();
        self.queue.write_buffer(&buffer, 0, &bytes);
        buffer
    }

    fn bind(
        &self,
        pipeline: &wgpu::ComputePipeline,
        keys: &wgpu::Buffer,
        out: &wgpu::Buffer,
    ) -> wgpu::BindGroup {
        self.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &pipeline.get_bind_group_layout(0),
            entries: &[
                wgpu::BindGroupEntry {
                    binding: 0,
                    resource: keys.as_entire_binding(),
                },
                wgpu::BindGroupEntry {
                    binding: 1,
                    resource: out.as_entire_binding(),
                },
            ],
        })
    }

    /// Runs `dispatches` dispatches of `groups` workgroups in one submission
    /// and waits for them. Returns the elapsed wall-clock time.
    fn run(
        &self,
        pipeline: &wgpu::ComputePipeline,
        bind_group: &wgpu::BindGroup,
        groups: u32,
        dispatches: u32,
    ) -> Result<Duration> {
        let mut encoder = self.device.create_command_encoder(&Default::default());
        {
            let mut pass = encoder.begin_compute_pass(&Default::default());
            pass.set_pipeline(pipeline);
            pass.set_bind_group(0, bind_group, &[]);
            for _ in 0..dispatches {
                pass.dispatch_workgroups(groups, 1, 1);
            }
        }
        let start = Instant::now();
        let submission = self.queue.submit([encoder.finish()]);
        self.device.poll(wgpu::PollType::Wait {
            submission_index: submission,
            timeout: None,
        })?;
        Ok(start.elapsed())
    }

    /// Copies `buffer` back to the CPU.
    fn read(&self, buffer: &wgpu::Buffer) -> Result<Vec<u32>> {
        let readback = self.device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: buffer.size(),
            usage: wgpu::BufferUsages::MAP_READ | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let mut encoder = self.device.create_command_encoder(&Default::default());
        encoder.copy_buffer_to_buffer(buffer, 0, &readback, 0, buffer.size());
        let submission = self.queue.submit([encoder.finish()]);
        let (sender, receiver) = std::sync::mpsc::channel();
        readback.map_async(wgpu::MapMode::Read, .., move |result| {
            let _ = sender.send(result);
        });
        self.device.poll(wgpu::PollType::Wait {
            submission_index: submission,
            timeout: None,
        })?;
        receiver.recv()??;
        let bytes = readback.get_mapped_range(..)?;
        Ok(bytes
            .as_chunks::<4>()
            .0
            .iter()
            .map(|&chunk| u32::from_le_bytes(chunk))
            .collect())
    }
}

// ---------------------------------------------------------------------------
// Keys and the CPU reference

/// A small xorshift generator, so the benchmark needs no extra dependencies.
struct Rng(u64);

impl Rng {
    fn next(&mut self) -> u32 {
        self.0 ^= self.0 << 13;
        self.0 ^= self.0 >> 7;
        self.0 ^= self.0 << 17;
        (self.0 >> 32) as u32
    }
}

#[derive(Clone, Copy, Debug)]
enum Keys {
    /// Uniform over the bins.
    Uniform,
    /// Uniform, with about one key in eight past the last bin.
    WithInvalid,
    /// Every key in one bin.
    OneBin,
    /// Uniform over 2^20 values, whatever the bin count.
    Wide,
}

fn make_keys(kind: Keys, config: &Config, seed: u64) -> Vec<u32> {
    let mut rng = Rng(seed | 1);
    let count = (config.items() * config.key_blocks) as usize;
    (0..count)
        .map(|_| match kind {
            Keys::Uniform => rng.next() % config.bins,
            Keys::Wide => rng.next() % (1 << 20),
            Keys::WithInvalid => {
                if rng.next().is_multiple_of(8) {
                    config.bins + rng.next() % 3
                } else {
                    rng.next() % config.bins
                }
            }
            Keys::OneBin => config.bins / 2,
        })
        .collect()
}

/// Checks one workgroup's verification output: `counts` (one per bin) and
/// `slots` (one per item, in item order). With `stable`, each bin's slots must
/// follow item order; otherwise they must be any permutation of the bin's range.
fn check_group(
    keys: &[u32],
    counts: &[u32],
    slots: Option<&[u32]>,
    bins: u32,
    stable: bool,
) -> Result<()> {
    // Reference counts and starts.
    let mut expected = vec![0u32; bins as usize];
    for &key in keys {
        if key < bins {
            expected[key as usize] += 1;
        }
    }
    ensure!(
        counts == expected,
        "counts differ: got {counts:?}, expected {expected:?}"
    );
    let mut starts = Vec::with_capacity(bins as usize);
    let mut total = 0u32;
    for &count in &expected {
        starts.push(total);
        total += count;
    }

    let Some(slots) = slots else { return Ok(()) };
    let mut next = starts.clone();
    let mut seen = vec![false; total as usize];
    for (item, (&key, &slot)) in keys.iter().zip(slots).enumerate() {
        if key >= bins {
            ensure!(
                slot == total,
                "item {item} (bin {key}, invalid): slot {slot}, expected the total {total}"
            );
            continue;
        }
        let b = key as usize;
        if stable {
            ensure!(
                slot == next[b],
                "item {item} (bin {key}): slot {slot}, expected {}",
                next[b]
            );
            next[b] += 1;
        } else {
            ensure!(
                slot >= starts[b] && slot < starts[b] + expected[b],
                "item {item} (bin {key}): slot {slot} outside {}..{}",
                starts[b],
                starts[b] + expected[b]
            );
            ensure!(
                !seen[slot as usize],
                "item {item}: slot {slot} claimed twice"
            );
            seen[slot as usize] = true;
        }
    }
    Ok(())
}

// ---------------------------------------------------------------------------
// Verification

/// Runs one verification dispatch and returns the keys and output words.
async fn verify_run(
    gpu: &Gpu,
    variant: Variant,
    config: &Config,
    kind: Keys,
    groups: u32,
) -> Result<(Vec<u32>, Vec<u32>)> {
    let seed = 0x9e37_79b9 ^ (u64::from(config.bins) << 20) ^ u64::from(config.workgroup_size);
    let keys = make_keys(kind, config, seed);
    let per_group = config.bins + config.items();
    let pipeline = gpu
        .pipeline(&format!("verify_{}", variant.name()), config)
        .await?;
    let keys_buffer = gpu.storage(&keys, true);
    let out = gpu.storage(&vec![0xdead_beef; (per_group * groups) as usize], false);
    let bind_group = gpu.bind(&pipeline, &keys_buffer, &out);
    gpu.run(&pipeline, &bind_group, groups, 1)?;
    Ok((keys, gpu.read(&out)?))
}

/// Checks a verification run's output for every workgroup.
fn check_run(
    variant: Variant,
    config: &Config,
    keys: &[u32],
    out: &[u32],
    groups: u32,
) -> Result<()> {
    let items = config.items() as usize;
    let per_group = config.bins as usize + items;
    for group in 0..groups as usize {
        let block = group % config.key_blocks as usize;
        let group_keys = &keys[block * items..][..items];
        let words = &out[group * per_group..][..per_group];
        let (counts, slots) = words.split_at(config.bins as usize);
        check_group(
            group_keys,
            counts,
            config.claim.then_some(slots),
            config.bins,
            variant != Variant::Atomic,
        )
        .with_context(|| format!("workgroup {group}"))?;
    }
    Ok(())
}

async fn verify(gpu: &Gpu) -> Result<()> {
    // (workgroup size, bins); `first` and `cursors` leave gaps around the counts.
    let shapes = [
        (31, 16),
        (31, 1),
        (31, 30),
        (31, 31),
        (31, 32),
        (32, 33),
        (64, 1),
        (64, 16),
        (64, 63),
        (64, 64),
        (64, 65),
        (64, 256),
        (100, 7),
        (256, 16),
        (256, 255),
        (256, 256),
        (256, 300),
    ];
    let groups = 6;
    let mut checked = 0;
    for (workgroup_size, bins) in shapes {
        for claim in [false, true] {
            let config = Config {
                workgroup_size,
                bins,
                first: 3,
                cursors: 3 + bins + 5,
                rounds: 3,
                key_blocks: 3,
                claim,
                words: 3 + bins + 5 + bins,
            };
            for kind in [Keys::WithInvalid, Keys::OneBin] {
                for variant in [Variant::Atomic, Variant::Pairs, Variant::Chunks] {
                    if !variant.supports(bins, workgroup_size) {
                        continue;
                    }
                    let (keys, out) = verify_run(gpu, variant, &config, kind, groups).await?;
                    check_run(variant, &config, &keys, &out, groups).with_context(|| {
                        format!("{} with {kind:?} keys, {config:?}", variant.name())
                    })?;
                    checked += 1;
                }
            }
        }
    }

    // The checker must reject a corrupted result: swap two slots in one bin.
    let config = Config {
        workgroup_size: 64,
        bins: 16,
        first: 0,
        cursors: 16,
        rounds: 2,
        key_blocks: 1,
        claim: true,
        words: 32,
    };
    let (keys, mut out) = verify_run(gpu, Variant::Pairs, &config, Keys::Uniform, 1).await?;
    check_run(Variant::Pairs, &config, &keys, &out, 1)?;
    let first = keys.iter().position(|&k| k == keys[0]).unwrap();
    let second = keys
        .iter()
        .skip(first + 1)
        .position(|&k| k == keys[0])
        .unwrap()
        + first
        + 1;
    out.swap(16 + first, 16 + second);
    ensure!(
        check_run(Variant::Pairs, &config, &keys, &out, 1).is_err(),
        "the checker accepted out-of-order claims"
    );
    out.swap(16 + first, 16 + second);
    out[0] += 1;
    ensure!(
        check_run(Variant::Pairs, &config, &keys, &out, 1).is_err(),
        "the checker accepted a wrong count"
    );

    println!("verified {checked} runs; the checker rejects corrupted claims and counts");
    Ok(())
}

// ---------------------------------------------------------------------------
// Timing

const GROUPS: u32 = 2048;
const SAMPLES: usize = 9;
const TARGET: Duration = Duration::from_millis(40);

struct Timed {
    label: String,
    pipeline: wgpu::ComputePipeline,
    bind_group: wgpu::BindGroup,
    dispatches: u32,
    samples: Vec<Duration>,
}

impl Timed {
    /// Median time per dispatch, in microseconds.
    fn median_us(&self) -> f64 {
        let mut samples = self.samples.clone();
        samples.sort();
        samples[samples.len() / 2].as_secs_f64() * 1e6 / f64::from(self.dispatches)
    }
}

async fn time(gpu: &Gpu) -> Result<()> {
    println!(
        "\n{GROUPS} workgroups per dispatch; median of {SAMPLES} samples, microseconds per \
         dispatch. 'net' subtracts the baseline kernel. The exchange-and-barriers kernel \
         matches count-only runs; its claim-run figures are not comparable."
    );
    let config = |workgroup_size, bins: u32, rounds, claim| Config {
        workgroup_size,
        bins,
        first: 0,
        cursors: bins,
        rounds,
        key_blocks: 16,
        claim,
        words: 2 * bins,
    };

    // Many rounds per workgroup.
    println!("32 rounds per workgroup:");
    for workgroup_size in [64u32, 256] {
        for bins in [16u32, 256] {
            for claim in [false, true] {
                for kind in [Keys::Uniform, Keys::OneBin] {
                    time_config(gpu, &config(workgroup_size, bins, 32, claim), kind).await?;
                }
            }
        }
    }

    // One round, as the one-shot `histogram` counts.
    println!("1 round per workgroup:");
    for workgroup_size in [32u32, 64, 256] {
        for claim in [false, true] {
            time_config(gpu, &config(workgroup_size, 16, 1, claim), Keys::Uniform).await?;
        }
    }
    Ok(())
}

async fn time_config(gpu: &Gpu, config: &Config, kind: Keys) -> Result<()> {
    let keys = gpu.storage(&make_keys(kind, config, 0x1234_5678), true);
    let out = gpu.storage(&vec![0; (GROUPS * config.workgroup_size) as usize], false);

    // Build every pipeline, then find a dispatch count that fills `TARGET`.
    let mut entries = vec![
        ("baseline".to_string(), "time_baseline".to_string()),
        ("exchange+barriers".to_string(), "time_barriers".to_string()),
    ];
    for variant in [Variant::Atomic, Variant::Pairs, Variant::Chunks] {
        if variant.supports(config.bins, config.workgroup_size) {
            entries.push((
                variant.name().to_string(),
                format!("time_{}", variant.name()),
            ));
        }
    }
    let timed = measure(gpu, entries, config, &keys, &out).await?;

    let baseline = timed[0].median_us();
    let atomic = timed[2].median_us() - baseline;
    print!(
        "WG {:>3}  bins {:>3}  {:<11} {:<8} baseline {:>8.1}",
        config.workgroup_size,
        config.bins,
        if config.claim { "count+claim" } else { "count" },
        format!("{kind:?}"),
        baseline
    );
    for t in &timed[1..] {
        let net = t.median_us() - baseline;
        print!(
            " | {} {:>8.1} net {:>8.1} ({:>5.2}x atomic)",
            t.label,
            t.median_us(),
            net,
            net / atomic
        );
    }
    println!();
    Ok(())
}

/// Builds a pipeline for each `(label, entry point)`, sizes its submissions to
/// fill `TARGET`, then takes `SAMPLES` interleaved samples of each.
async fn measure(
    gpu: &Gpu,
    entries: Vec<(String, String)>,
    config: &Config,
    keys: &wgpu::Buffer,
    out: &wgpu::Buffer,
) -> Result<Vec<Timed>> {
    // Build every pipeline, warm it up and find its dispatch count.
    let mut timed = Vec::new();
    for (label, entry) in entries {
        let pipeline = gpu.pipeline(&entry, config).await?;
        let bind_group = gpu.bind(&pipeline, keys, out);
        gpu.run(&pipeline, &bind_group, GROUPS, 1)?;
        let mut dispatches = 1;
        while gpu.run(&pipeline, &bind_group, GROUPS, dispatches)? < TARGET && dispatches < 4096 {
            dispatches *= 2;
        }
        timed.push(Timed {
            label,
            pipeline,
            bind_group,
            dispatches,
            samples: Vec::new(),
        });
    }

    // Interleave the samples.
    for _ in 0..SAMPLES {
        for t in &mut timed {
            let elapsed = gpu.run(&t.pipeline, &t.bind_group, GROUPS, t.dispatches)?;
            t.samples.push(elapsed);
        }
    }
    Ok(timed)
}

// ---------------------------------------------------------------------------
// Plain and atomic workgroup words

/// Returns each lane's expected output from `access_<pattern>_*` for one
/// workgroup's `keys` (`rounds` rounds of `workgroup_size` keys).
fn access_reference(pattern: &str, keys: &[u32], workgroup_size: usize) -> Vec<u32> {
    let mut acc = vec![0u32; workgroup_size];
    for round in keys.chunks(workgroup_size) {
        let values: Vec<u32> = match pattern {
            "scan" => round
                .iter()
                .scan(0u32, |sum, &k| {
                    *sum = sum.wrapping_add(k);
                    Some(*sum)
                })
                .collect(),
            "pairs" => round
                .iter()
                .map(|&k| round.iter().filter(|&&o| o < k).count() as u32)
                .collect(),
            "vec4" => {
                let mut x: Vec<[u32; 4]> = round
                    .iter()
                    .map(|&k| [k, k ^ 1, k.wrapping_add(7), k.wrapping_mul(3)])
                    .collect();
                for step in 0..8 {
                    let old = x.clone();
                    for (lane, v) in x.iter_mut().enumerate() {
                        let other = old[(lane + 1 + step) % workgroup_size];
                        for c in 0..4 {
                            v[c] = v[c].wrapping_add(other[c]);
                        }
                    }
                }
                x.iter().map(|v| v[0] ^ v[1] ^ v[2] ^ v[3]).collect()
            }
            _ => unreachable!("unknown pattern {pattern}"),
        };
        for (a, v) in acc.iter_mut().zip(values) {
            *a = a.wrapping_mul(31).wrapping_add(v);
        }
    }
    acc
}

fn access_config(workgroup_size: u32, rounds: u32, key_blocks: u32) -> Config {
    Config {
        workgroup_size,
        bins: 1,
        first: 0,
        cursors: 0,
        rounds,
        key_blocks,
        claim: false,
        words: 4 * workgroup_size,
    }
}

/// Checks every access kernel against `access_reference`.
async fn verify_access(gpu: &Gpu) -> Result<()> {
    let groups = 6u32;
    let mut checked = 0;
    for workgroup_size in [31u32, 64, 256] {
        let config = access_config(workgroup_size, 3, 3);
        let keys = make_keys(Keys::Wide, &config, 0x5eed ^ u64::from(workgroup_size));
        let keys_buffer = gpu.storage(&keys, true);
        for (pattern, storage) in ACCESS_KERNELS {
            let pipeline = gpu
                .pipeline(&format!("access_{pattern}_{storage}"), &config)
                .await?;
            let out = gpu.storage(
                &vec![0xdead_beef; (groups * workgroup_size) as usize],
                false,
            );
            let bind_group = gpu.bind(&pipeline, &keys_buffer, &out);
            gpu.run(&pipeline, &bind_group, groups, 1)?;
            let result = gpu.read(&out)?;
            let items = config.items() as usize;
            for group in 0..groups as usize {
                let block = group % config.key_blocks as usize;
                let expected = access_reference(
                    pattern,
                    &keys[block * items..][..items],
                    workgroup_size as usize,
                );
                let lanes = workgroup_size as usize;
                ensure!(
                    result[group * lanes..][..lanes] == expected[..],
                    "access_{pattern}_{storage}, {workgroup_size} lanes, workgroup {group}: wrong result"
                );
            }
            checked += 1;
        }
    }
    println!("verified {checked} access runs");
    Ok(())
}

/// Times each access pattern with plain and atomic words.
async fn time_access(gpu: &Gpu) -> Result<()> {
    println!(
        "\n{GROUPS} workgroups per dispatch, 32 rounds; median of {SAMPLES} samples, \
         microseconds per dispatch; 'net' subtracts the baseline kernel."
    );
    for workgroup_size in [64u32, 256] {
        let config = access_config(workgroup_size, 32, 16);
        let keys = gpu.storage(&make_keys(Keys::Wide, &config, 0x1234_5678), true);
        let out = gpu.storage(&vec![0; (GROUPS * workgroup_size) as usize], false);
        let mut entries = vec![("baseline".to_string(), "time_baseline".to_string())];
        for (pattern, storage) in ACCESS_KERNELS {
            entries.push((
                format!("{pattern} {storage}"),
                format!("access_{pattern}_{storage}"),
            ));
        }
        let timed = measure(gpu, entries, &config, &keys, &out).await?;
        let baseline = timed[0].median_us();
        println!("WG {workgroup_size}: baseline {baseline:.1}");
        for pattern in ["scan", "pairs", "vec4"] {
            let net = |storage: &str| {
                timed
                    .iter()
                    .find(|t| t.label == format!("{pattern} {storage}"))
                    .map(|t| t.median_us() - baseline)
            };
            let plain = net("plain").unwrap();
            let atomic = net("atomic").unwrap();
            print!(
                "  {pattern:<6} plain words {plain:>9.1}  atomic words {atomic:>9.1} \
                 ({:.2}x plain)",
                atomic / plain
            );
            if let Some(vec) = net("vec") {
                print!("  vec4 array {vec:>9.1} (atomic {:.2}x vec4)", atomic / vec);
            }
            println!();
        }
    }
    Ok(())
}

fn main() -> Result<()> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let wgsl = link(root)?;
    let args: Vec<String> = std::env::args().collect();
    let verify_only = args.iter().any(|a| a == "--verify-only");
    let access = args.iter().any(|a| a == "--access");
    pollster::block_on(async {
        let gpu = Gpu::open(&wgsl).await?;
        println!("adapter: {} ({:?})", gpu.info.name, gpu.info.backend);
        if access {
            verify_access(&gpu).await?;
            if !verify_only {
                time_access(&gpu).await?;
            }
        } else {
            verify(&gpu).await?;
            if !verify_only {
                time(&gpu).await?;
            }
        }
        Ok(())
    })
}

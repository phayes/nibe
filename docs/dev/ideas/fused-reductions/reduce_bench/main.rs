//! Prototype benchmark: fused workgroup reductions.
//!
//! Compares the separate `nibe_gpu::collectives::reduce` calls a caller makes
//! today for an `f32` range, a `vec3f` bounding box, and an `f32` sum beside a
//! `u32` count with the fused prototypes in `fused.wesl`. Links the library
//! twice, with the WESL `subgroups` feature off and on. First checks every arm
//! against a CPU reference and against the library calls, then times them.
//!
//! Copy this directory to `examples/reduce_bench/` at the repository root,
//! then run `cargo run --release --example reduce_bench`. Set `WGPU_BACKEND`
//! or `WGPU_POWER_PREF` to choose the adapter, as for `nibe test`. Pass
//! `--verify-only` to skip timing, and `--wgsl-out <dir>` to also write both
//! linked modules there (with `enable subgroups;` added for Tint).

use anyhow::{Context, Result, bail, ensure};
use std::path::{Path, PathBuf};
use std::time::{Duration, Instant};
use wesl::{
    Mangler,
    resolver::{FileResolver, Router, VirtualResolver},
};

// ---------------------------------------------------------------------------
// Shader generation

const PRELUDE: &str = r#"
import nibe_gpu::workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import nibe_gpu::collectives::reduce::{
    reduce_min_f32, reduce_max_f32, reduce_min_vec2f, reduce_min_vec3f, reduce_max_vec3f,
    reduce_sum_f32, reduce_sum_u32,
};
import package::fused::{
    reduce_min_max_f32, reduce_min_max_vec3f, reduce_min_max_vec3f_two_trees,
    reduce_sum_count_f32,
};

override ROUNDS: u32;
override KEY_BLOCKS: u32;

@group(0) @binding(0) var<storage, read> values: array<f32>;
@group(0) @binding(1) var<storage, read_write> out: array<u32>;

fn load_point(item: u32) -> vec3f {
    return vec3f(values[3u * item], values[3u * item + 1u], values[3u * item + 2u]);
}

fn mix3(v: vec3f) -> u32 {
    let w = bitcast<vec3u>(v);
    return w.x ^ (w.y * 3u) ^ (w.z * 7u);
}

// Every fused function's result gates another collective, so Tint's
// uniformity analysis must accept each result as workgroup-uniform.
@compute @workgroup_size(WORKGROUP_SIZE)
fn uniform_gate(ctx: WorkgroupContext) {
    let v = values[ctx.index];
    let p = load_point(ctx.index);
    var total = 0u;
    if reduce_min_max_f32(v, ctx).max > 0.0 {
        total += reduce_sum_count_f32(v, 1u, ctx).count;
    }
    if reduce_sum_count_f32(v, 1u, ctx).count > 1u {
        total += mix3(reduce_min_max_vec3f(p, ctx).max);
    }
    if reduce_min_max_vec3f(p, ctx).min.x < 0.0 {
        total += mix3(reduce_min_max_vec3f_two_trees(p, ctx).min);
    }
    if reduce_min_max_vec3f_two_trees(p, ctx).max.y > 0.0 {
        total += bitcast<u32>(reduce_min_max_f32(v, ctx).min);
    }
    out[ctx.index] = total;
}
"#;

// Timing kernels. `@LOAD` loads this round's input for `item`; `@BODY`
// folds it (and any reduction results) into `acc`.
const TIME_ENTRY: &str = r#"
@compute @workgroup_size(WORKGROUP_SIZE)
fn time_@NAME(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u) {
    let items = ROUNDS * WORKGROUP_SIZE;
    let base = (group.x % KEY_BLOCKS) * items;
    var acc = 0u;
    for (var round = 0u; round < ROUNDS; round++) {
        let item = base + round * WORKGROUP_SIZE + ctx.index;
        @LOAD
        @BODY
    }
    out[group.x * WORKGROUP_SIZE + ctx.index] = acc;
}
"#;

// Verification kernels: every lane writes `@WORDS` result words per round.
const VERIFY_ENTRY: &str = r#"
@compute @workgroup_size(WORKGROUP_SIZE)
fn verify_@NAME(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u) {
    let items = ROUNDS * WORKGROUP_SIZE;
    let base = (group.x % KEY_BLOCKS) * items;
    for (var round = 0u; round < ROUNDS; round++) {
        let item = base + round * WORKGROUP_SIZE + ctx.index;
        let at = ((group.x * ROUNDS + round) * WORKGROUP_SIZE + ctx.index) * @WORDSu;
        @LOAD
        @BODY
    }
}
"#;

const LOAD_F32: &str = "let v = values[item];";
const LOAD_VEC3: &str = "let p = load_point(item);";
const LOAD_SUM_COUNT: &str = "let v = values[item]; let c = select(0u, 1u, v > 0.0);";

/// One input family: its loads and the words its verification kernel writes.
#[derive(Clone, Copy, PartialEq, Debug)]
enum Family {
    F32Range,
    Vec3Bounds,
    SumCount,
}

impl Family {
    fn load(self) -> &'static str {
        match self {
            Family::F32Range => LOAD_F32,
            Family::Vec3Bounds => LOAD_VEC3,
            Family::SumCount => LOAD_SUM_COUNT,
        }
    }

    /// Result words per lane and round in the verification output.
    fn words(self) -> u32 {
        match self {
            Family::F32Range => 6,
            Family::Vec3Bounds => 18,
            Family::SumCount => 4,
        }
    }

    fn name(self) -> &'static str {
        match self {
            Family::F32Range => "f32_range",
            Family::Vec3Bounds => "vec3_bounds",
            Family::SumCount => "sum_count",
        }
    }
}

/// Timing kernels: (name, family, body).
const TIME_KERNELS: [(&str, Family, &str); 11] = [
    (
        "f32_baseline",
        Family::F32Range,
        "acc = acc * 31u + bitcast<u32>(v);",
    ),
    (
        "f32_separate",
        Family::F32Range,
        "let lo = reduce_min_f32(v, ctx); let hi = reduce_max_f32(v, ctx);
         acc = acc * 31u + bitcast<u32>(v) + (bitcast<u32>(lo) ^ (bitcast<u32>(hi) * 3u));",
    ),
    (
        "f32_fused",
        Family::F32Range,
        "let r = reduce_min_max_f32(v, ctx);
         acc = acc * 31u + bitcast<u32>(v) + (bitcast<u32>(r.min) ^ (bitcast<u32>(r.max) * 3u));",
    ),
    (
        "f32_vec2",
        Family::F32Range,
        "let r = reduce_min_vec2f(vec2f(v, -v), ctx);
         acc = acc * 31u + bitcast<u32>(v) + (bitcast<u32>(r.x) ^ (bitcast<u32>(-r.y) * 3u));",
    ),
    (
        "vec3_baseline",
        Family::Vec3Bounds,
        "acc = acc * 31u + mix3(p);",
    ),
    (
        "vec3_separate",
        Family::Vec3Bounds,
        "let lo = reduce_min_vec3f(p, ctx); let hi = reduce_max_vec3f(p, ctx);
         acc = acc * 31u + mix3(p) + (mix3(lo) ^ (mix3(hi) * 3u));",
    ),
    (
        "vec3_two_trees",
        Family::Vec3Bounds,
        "let r = reduce_min_max_vec3f_two_trees(p, ctx);
         acc = acc * 31u + mix3(p) + (mix3(r.min) ^ (mix3(r.max) * 3u));",
    ),
    (
        "vec3_fused",
        Family::Vec3Bounds,
        "let r = reduce_min_max_vec3f(p, ctx);
         acc = acc * 31u + mix3(p) + (mix3(r.min) ^ (mix3(r.max) * 3u));",
    ),
    (
        "sc_baseline",
        Family::SumCount,
        "acc = acc * 31u + bitcast<u32>(v) + c;",
    ),
    (
        "sc_separate",
        Family::SumCount,
        "let s = reduce_sum_f32(v, ctx); let n = reduce_sum_u32(c, ctx);
         acc = acc * 31u + bitcast<u32>(v) + c + (bitcast<u32>(s) ^ (n * 3u));",
    ),
    (
        "sc_fused",
        Family::SumCount,
        "let r = reduce_sum_count_f32(v, c, ctx);
         acc = acc * 31u + bitcast<u32>(v) + c + (bitcast<u32>(r.sum) ^ (r.count * 3u));",
    ),
];

/// Verification bodies, one per family. Each writes the separate library
/// results first, then the other arms, at `out[at..]`.
fn verify_body(family: Family) -> &'static str {
    match family {
        Family::F32Range => {
            "let lo = reduce_min_f32(v, ctx); let hi = reduce_max_f32(v, ctx);
             let fused = reduce_min_max_f32(v, ctx);
             let pair = reduce_min_vec2f(vec2f(v, -v), ctx);
             out[at] = bitcast<u32>(lo); out[at + 1u] = bitcast<u32>(hi);
             out[at + 2u] = bitcast<u32>(fused.min); out[at + 3u] = bitcast<u32>(fused.max);
             out[at + 4u] = bitcast<u32>(pair.x); out[at + 5u] = bitcast<u32>(-pair.y);"
        }
        Family::Vec3Bounds => {
            "let lo = reduce_min_vec3f(p, ctx); let hi = reduce_max_vec3f(p, ctx);
             let two = reduce_min_max_vec3f_two_trees(p, ctx);
             let fused = reduce_min_max_vec3f(p, ctx);
             let parts = array<vec3f, 6>(lo, hi, two.min, two.max, fused.min, fused.max);
             for (var k = 0u; k < 6u; k++) {
                 let w = bitcast<vec3u>(parts[k]);
                 out[at + 3u * k] = w.x; out[at + 3u * k + 1u] = w.y; out[at + 3u * k + 2u] = w.z;
             }"
        }
        Family::SumCount => {
            "let s = reduce_sum_f32(v, ctx); let n = reduce_sum_u32(c, ctx);
             let fused = reduce_sum_count_f32(v, c, ctx);
             out[at] = bitcast<u32>(s); out[at + 1u] = n;
             out[at + 2u] = bitcast<u32>(fused.sum); out[at + 3u] = fused.count;"
        }
    }
}

const FAMILIES: [Family; 3] = [Family::F32Range, Family::Vec3Bounds, Family::SumCount];

/// Returns the benchmark module's source: every timing and verification
/// entry point.
fn bench_module() -> String {
    let mut source = PRELUDE.to_string();
    for (name, family, body) in TIME_KERNELS {
        source += &TIME_ENTRY
            .replace("@NAME", name)
            .replace("@LOAD", family.load())
            .replace("@BODY", body);
    }
    for family in FAMILIES {
        source += &VERIFY_ENTRY
            .replace("@NAME", family.name())
            .replace("@WORDS", &family.words().to_string())
            .replace("@LOAD", family.load())
            .replace("@BODY", verify_body(family));
    }
    source
}

/// Links the benchmark module against the library in `shaders/`, with the
/// `unrestricted_pointer_parameters` flag on and `subgroups` as given.
fn link(root: &Path, subgroups: bool) -> Result<String> {
    let mut package = VirtualResolver::new();
    package.add_module("package::fused".parse()?, include_str!("fused.wesl").into());
    package.add_module("package::bench".parse()?, bench_module().into());

    let mut resolver = Router::new();
    resolver.mount_resolver("nibe_gpu".parse()?, FileResolver::new(root.join("shaders")));
    resolver.mount_resolver("package".parse()?, package);
    let mut options = wesl::CompileOptions::default();
    options
        .features
        .set("unrestricted_pointer_parameters", true);
    options.features.set("subgroups", subgroups);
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
    limits: wgpu::Limits,
    subgroups: bool,
}

/// Pipeline overrides.
#[derive(Clone, Copy, Debug)]
struct Config {
    workgroup_size: u32,
    /// `SCRATCH_SIZE` in words.
    scratch_words: u32,
    rounds: u32,
    key_blocks: u32,
}

impl Config {
    fn items(&self) -> u32 {
        self.rounds * self.workgroup_size
    }
}

impl Gpu {
    async fn open() -> Result<Self> {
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
        let subgroups = adapter.features() & wgpu::Features::SUBGROUP;
        let (device, queue) = adapter
            .request_device(&wgpu::DeviceDescriptor {
                required_features: subgroups,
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
        Ok(Self {
            device,
            queue,
            info,
            limits,
            subgroups: !subgroups.is_empty(),
        })
    }

    async fn module(&self, wgsl: &str) -> Result<wgpu::ShaderModule> {
        let scope = self.device.push_error_scope(wgpu::ErrorFilter::Validation);
        let module = self
            .device
            .create_shader_module(wgpu::ShaderModuleDescriptor {
                label: None,
                source: wgpu::ShaderSource::Wgsl(wgsl.into()),
            });
        if let Some(error) = scope.pop().await {
            let info = module.get_compilation_info().await;
            let messages: Vec<String> = info.messages.iter().map(|m| m.message.clone()).collect();
            bail!("shader rejected: {error}\n{}", messages.join("\n"));
        }
        Ok(module)
    }

    /// Creates the pipeline for `entry` with `config`'s overrides.
    async fn pipeline(
        &self,
        module: &wgpu::ShaderModule,
        entry: &str,
        config: &Config,
    ) -> Result<wgpu::ComputePipeline> {
        let library = |module: &str, name: &str| -> Result<String> {
            Ok(wesl::mangler::EscapeMangler.mangle(&module.parse()?, name))
        };
        let constants = [
            (
                library("nibe_gpu::workgroup::context", "WORKGROUP_SIZE")?,
                config.workgroup_size,
            ),
            (
                library("nibe_gpu::workgroup::scratch", "SCRATCH_SIZE")?,
                config.scratch_words,
            ),
            ("ROUNDS".to_string(), config.rounds),
            ("KEY_BLOCKS".to_string(), config.key_blocks),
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
                module,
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
        values: &wgpu::Buffer,
        out: &wgpu::Buffer,
    ) -> wgpu::BindGroup {
        self.device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &pipeline.get_bind_group_layout(0),
            entries: &[
                wgpu::BindGroupEntry {
                    binding: 0,
                    resource: values.as_entire_binding(),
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
// Inputs and the CPU reference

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

/// Returns `count` nonzero finite floats of either sign with magnitudes from
/// 2^-24 to 2^25, so sums depend on the order they are combined in. No zeros,
/// so minima and maxima are exact and free of the sign-of-zero question.
fn make_values(count: usize, seed: u64) -> Vec<f32> {
    let mut rng = Rng(seed | 1);
    (0..count)
        .map(|_| {
            let mantissa = 1.0 + (rng.next() >> 9) as f32 / (1u32 << 23) as f32;
            let exponent = (rng.next() % 49) as i32 - 24;
            let sign = if rng.next() & 1 == 0 { 1.0 } else { -1.0 };
            sign * mantissa * 2f32.powi(exponent)
        })
        .collect()
}

/// Sums `values` with the library's tree without subgroups: slot `i` takes
/// slot `i + remaining` until one slot is left.
fn tree_sum(values: &[f32]) -> f32 {
    let mut slots = values.to_vec();
    let mut remaining_count = slots.len();
    while remaining_count > 1 {
        let pairs = remaining_count / 2;
        let remaining = remaining_count - pairs;
        for lane in 0..pairs {
            slots[lane] += slots[lane + remaining];
        }
        remaining_count = remaining;
    }
    slots[0]
}

/// Expected per-lane words for one round of one family: the words every lane
/// must hold, with `None` where the value is not predicted on the CPU (float
/// sums with subgroups, checked against the library call instead).
fn reference(family: Family, round: &[f32], subgroups: bool) -> Vec<Option<u32>> {
    let fmin = |a: f32, b: f32| a.min(b);
    let fmax = |a: f32, b: f32| a.max(b);
    match family {
        Family::F32Range => {
            let lo = round.iter().copied().reduce(fmin).unwrap().to_bits();
            let hi = round.iter().copied().reduce(fmax).unwrap().to_bits();
            [lo, hi, lo, hi, lo, hi].map(Some).to_vec()
        }
        Family::Vec3Bounds => {
            let mut lo = [f32::MAX; 3];
            let mut hi = [f32::MIN; 3];
            for point in round.chunks(3) {
                for c in 0..3 {
                    lo[c] = lo[c].min(point[c]);
                    hi[c] = hi[c].max(point[c]);
                }
            }
            let words: Vec<u32> = lo.iter().chain(&hi).map(|x| x.to_bits()).collect();
            words.repeat(3).into_iter().map(Some).collect()
        }
        Family::SumCount => {
            let sum = (!subgroups).then(|| tree_sum(round).to_bits());
            let count = round.iter().filter(|&&v| v > 0.0).count() as u32;
            vec![sum, Some(count), sum, Some(count)]
        }
    }
}

/// Checks one verification run. `values` holds the inputs `out` was computed
/// from; every lane of every round must hold the expected words, and for sums
/// the fused result must match the library's bits.
fn check_run(
    family: Family,
    config: &Config,
    values: &[f32],
    out: &[u32],
    groups: u32,
    subgroups: bool,
) -> Result<()> {
    let lanes = config.workgroup_size as usize;
    let words = family.words() as usize;
    let per_item = if family == Family::Vec3Bounds { 3 } else { 1 };
    for group in 0..groups as usize {
        let block = group % config.key_blocks as usize;
        for round in 0..config.rounds as usize {
            let first = (block * config.items() as usize + round * lanes) * per_item;
            let inputs = &values[first..][..lanes * per_item];
            let expected = reference(family, inputs, subgroups);
            for lane in 0..lanes {
                let at = ((group * config.rounds as usize + round) * lanes + lane) * words;
                let got = &out[at..][..words];
                let context = || format!("workgroup {group}, round {round}, lane {lane}");
                for (k, (&g, e)) in got.iter().zip(&expected).enumerate() {
                    if let Some(e) = e {
                        ensure!(
                            g == *e,
                            "{}: word {k} is {g:#010x} ({}), expected {e:#010x} ({})",
                            context(),
                            f32::from_bits(g),
                            f32::from_bits(*e)
                        );
                    }
                }
                if family == Family::SumCount {
                    ensure!(
                        got[2] == got[0],
                        "{}: fused sum {} differs from the library's {}",
                        context(),
                        f32::from_bits(got[2]),
                        f32::from_bits(got[0])
                    );
                    // Sanity bound for the library sum itself.
                    let exact: f64 = inputs.iter().map(|&v| f64::from(v)).sum();
                    let scale: f64 = inputs.iter().map(|&v| f64::from(v).abs()).sum();
                    let error = (f64::from(f32::from_bits(got[0])) - exact).abs();
                    ensure!(
                        error <= scale * lanes as f64 * f64::from(f32::EPSILON),
                        "{}: library sum {} is far from {exact}",
                        context(),
                        f32::from_bits(got[0])
                    );
                }
            }
        }
    }
    Ok(())
}

// ---------------------------------------------------------------------------
// Verification

/// One linked module and the subgroup setting it was linked with.
struct Linked {
    subgroups: bool,
    module: wgpu::ShaderModule,
}

impl Linked {
    fn label(&self) -> &'static str {
        if self.subgroups {
            "subgroups on"
        } else {
            "subgroups off"
        }
    }
}

/// Runs one verification dispatch and returns the inputs and output words.
async fn verify_run(
    gpu: &Gpu,
    linked: &Linked,
    family: Family,
    config: &Config,
    groups: u32,
) -> Result<(Vec<f32>, Vec<u32>)> {
    let seed = 0x9e37_79b9 ^ (u64::from(config.workgroup_size) << 20) ^ family as u64;
    let values = make_values((3 * config.items() * config.key_blocks) as usize, seed);
    let words: Vec<u32> = values.iter().map(|v| v.to_bits()).collect();
    let pipeline = gpu
        .pipeline(&linked.module, &format!("verify_{}", family.name()), config)
        .await?;
    let values_buffer = gpu.storage(&words, true);
    let out_words = groups * config.items() * family.words();
    let out = gpu.storage(&vec![0xdead_beef; out_words as usize], false);
    let bind_group = gpu.bind(&pipeline, &values_buffer, &out);
    gpu.run(&pipeline, &bind_group, groups, 1)?;
    Ok((values, gpu.read(&out)?))
}

async fn verify(gpu: &Gpu, linked: &Linked) -> Result<()> {
    let mut sizes = vec![1u32, 31, 64, 100, 128, 129, 256, 1024];
    sizes.retain(|&s| {
        s <= gpu.limits.max_compute_invocations_per_workgroup
            && 6 * s * 4 + 256 <= gpu.limits.max_compute_workgroup_storage_size
    });
    let groups = 4;
    let mut checked = 0;
    for &workgroup_size in &sizes {
        let config = Config {
            workgroup_size,
            scratch_words: 6 * workgroup_size,
            rounds: 3,
            key_blocks: groups,
        };
        for family in FAMILIES {
            let (values, out) = verify_run(gpu, linked, family, &config, groups).await?;
            check_run(family, &config, &values, &out, groups, linked.subgroups)
                .with_context(|| format!("{} ({}), {config:?}", family.name(), linked.label()))?;
            checked += 1;
        }
    }

    // The sum data must be order-sensitive, or matching bits prove nothing:
    // a left-to-right sum must differ from the library's for some round.
    let config = Config {
        workgroup_size: 64,
        scratch_words: 6 * 64,
        rounds: 3,
        key_blocks: groups,
    };
    let (values, out) = verify_run(gpu, linked, Family::SumCount, &config, groups).await?;
    let order_sensitive = values[..(config.items() * groups) as usize]
        .chunks(64)
        .enumerate()
        .any(|(i, round)| {
            let serial: f32 = round.iter().sum();
            serial.to_bits() != out[i * 64 * 4]
        });
    ensure!(
        order_sensitive,
        "no round's sum depends on the combine order; the sum check is vacuous"
    );

    // The checker must reject corrupted results.
    check_run(
        Family::SumCount,
        &config,
        &values,
        &out,
        groups,
        linked.subgroups,
    )?;
    let mut bad = out.clone();
    bad[2 * 4 + 2] ^= 1; // lane 2's fused sum, one ulp off
    ensure!(
        check_run(
            Family::SumCount,
            &config,
            &values,
            &bad,
            groups,
            linked.subgroups
        )
        .is_err(),
        "the checker accepted a fused sum one ulp off"
    );
    let mut bad = out.clone();
    bad[5 * 4 + 3] += 1; // lane 5's fused count
    ensure!(
        check_run(
            Family::SumCount,
            &config,
            &values,
            &bad,
            groups,
            linked.subgroups
        )
        .is_err(),
        "the checker accepted a wrong count"
    );
    let (values, mut out) = verify_run(gpu, linked, Family::Vec3Bounds, &config, groups).await?;
    out[7 * 18 + 16] ^= 1 << 4; // lane 7's fused max.y
    ensure!(
        check_run(
            Family::Vec3Bounds,
            &config,
            &values,
            &out,
            groups,
            linked.subgroups
        )
        .is_err(),
        "the checker accepted a wrong fused vec3f maximum"
    );

    println!(
        "{}: verified {checked} runs at workgroup sizes {sizes:?}; sums are order-sensitive; \
         the checker rejects corrupted sums, counts and bounds",
        linked.label()
    );
    Ok(())
}

// ---------------------------------------------------------------------------
// Timing

const GROUPS: u32 = 2048;
const SAMPLES: usize = 9;
const TARGET: Duration = Duration::from_millis(40);

struct Timed {
    label: String,
    family: Family,
    pipeline: wgpu::ComputePipeline,
    bind_group: wgpu::BindGroup,
    dispatches: u32,
    samples: Vec<Duration>,
}

impl Timed {
    /// Sorted times per dispatch, in microseconds.
    fn sorted_us(&self) -> Vec<f64> {
        let mut samples: Vec<f64> = self
            .samples
            .iter()
            .map(|s| s.as_secs_f64() * 1e6 / f64::from(self.dispatches))
            .collect();
        samples.sort_by(f64::total_cmp);
        samples
    }

    fn median_us(&self) -> f64 {
        let samples = self.sorted_us();
        samples[samples.len() / 2]
    }
}

async fn time(gpu: &Gpu, linked: &Linked) -> Result<()> {
    println!(
        "\n{}: {GROUPS} workgroups per dispatch; median [min-max] of {SAMPLES} samples, \
         microseconds per dispatch; 'net' subtracts the family's baseline median.",
        linked.label()
    );
    for rounds in [1u32, 32] {
        for workgroup_size in [64u32, 256] {
            time_config(gpu, linked, workgroup_size, rounds).await?;
        }
    }
    Ok(())
}

async fn time_config(gpu: &Gpu, linked: &Linked, workgroup_size: u32, rounds: u32) -> Result<()> {
    let config = |scratch_factor: u32| Config {
        workgroup_size,
        scratch_words: scratch_factor * workgroup_size,
        rounds,
        key_blocks: 16,
    };
    let base = config(4);
    let values = make_values((3 * base.items() * base.key_blocks) as usize, 0x1234_5678);
    let words: Vec<u32> = values.iter().map(|v| v.to_bits()).collect();
    let values = gpu.storage(&words, true);
    let out = gpu.storage(&vec![0; (GROUPS * workgroup_size) as usize], false);

    // (label, kernel, scratch factor): every kernel at the default 4 words per
    // lane, plus the fused tree's 6, and the others at 6 as an occupancy control.
    let mut arms = Vec::new();
    for (name, family, _) in TIME_KERNELS {
        if name != "vec3_fused" {
            arms.push((name.to_string(), name, family, 4));
        }
        if name.starts_with("vec3_") && name != "vec3_baseline" {
            arms.push((format!("{name}@6"), name, family, 6));
        }
    }

    // Build every pipeline, warm it up and find its dispatch count.
    let mut timed = Vec::new();
    for (label, name, family, factor) in arms {
        let pipeline = gpu
            .pipeline(&linked.module, &format!("time_{name}"), &config(factor))
            .await?;
        let bind_group = gpu.bind(&pipeline, &values, &out);
        gpu.run(&pipeline, &bind_group, GROUPS, 1)?;
        let mut dispatches = 1;
        while gpu.run(&pipeline, &bind_group, GROUPS, dispatches)? < TARGET && dispatches < 4096 {
            dispatches *= 2;
        }
        timed.push(Timed {
            label,
            family,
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

    println!("WG {workgroup_size}, {rounds} round(s):");
    for t in &timed {
        let baseline = timed
            .iter()
            .find(|b| b.family == t.family && b.label.ends_with("baseline"))
            .unwrap()
            .median_us();
        let samples = t.sorted_us();
        println!(
            "  {:<20} {:>9.1} [{:>9.1}-{:>9.1}]  net {:>8.1}",
            t.label,
            t.median_us(),
            samples[0],
            samples[samples.len() - 1],
            t.median_us() - baseline
        );
    }
    Ok(())
}

// ---------------------------------------------------------------------------

fn main() -> Result<()> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let args: Vec<String> = std::env::args().collect();
    let verify_only = args.iter().any(|a| a == "--verify-only");
    let wgsl_out = args
        .iter()
        .position(|a| a == "--wgsl-out")
        .map(|i| PathBuf::from(&args[i + 1]));
    pollster::block_on(async {
        let gpu = Gpu::open().await?;
        println!(
            "adapter: {} ({:?}); subgroups {}",
            gpu.info.name,
            gpu.info.backend,
            if gpu.subgroups {
                format!(
                    "supported, sizes {}-{}",
                    gpu.info.subgroup_min_size, gpu.info.subgroup_max_size
                )
            } else {
                "not supported: the subgroups run is skipped".to_string()
            }
        );

        // Link and compile both settings.
        let mut modules = Vec::new();
        for subgroups in [false, true] {
            let wgsl = link(root, subgroups)?;
            if let Some(dir) = &wgsl_out {
                std::fs::create_dir_all(dir)?;
                let (name, text) = if subgroups {
                    ("bench_subgroups.wgsl", format!("enable subgroups;\n{wgsl}"))
                } else {
                    ("bench.wgsl", wgsl.clone())
                };
                std::fs::write(dir.join(name), text)?;
            }
            if subgroups && !gpu.subgroups {
                continue;
            }
            modules.push(Linked {
                subgroups,
                module: gpu.module(&wgsl).await?,
            });
        }

        for linked in &modules {
            verify(&gpu, linked).await?;
        }
        if !verify_only {
            for linked in &modules {
                time(&gpu, linked).await?;
            }
        }
        Ok(())
    })
}

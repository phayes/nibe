// Runs detectRaces on one compute entry point of one emitted fixture and
// prints a JSON summary on the last line of stdout.
// Usage: node case.mjs <file.wgsl> <entry> <workgroup size>
import { readFileSync } from "node:fs";
// The wgsl_reflect checkout to test with; see README.md.
const wgslReflectDir = process.env.WGSL_REFLECT_DIR ?? "/opt/wgsl_reflect";
const { WgslReflect, detectRaces } = await import(`${wgslReflectDir}/wgsl_reflect.module.js`);

const [file, entry, sizeArg] = process.argv.slice(2);
const size = Number(sizeArg);
const code = readFileSync(file, "utf8");

// Capture interpreter console output; it reports failures there, not in `errors`.
const consoleMsgs = new Map();
for (const k of ["log", "error", "warn"]) {
  console[k] = (...a) => {
    const s = a.map(String).join(" ").slice(0, 160);
    consoleMsgs.set(s, (consoleMsgs.get(s) ?? 0) + 1);
  };
}

// Bind every storage resource of the entry: fixed-size types at their size,
// runtime-sized arrays at RUNTIME_WORDS words, filled with small varied values.
const RUNTIME_WORDS = 256;
const reflect = new WgslReflect(code);
const info = reflect.entry.compute.find((e) => e.name === entry);
const bindGroups = {};
for (const res of info.resources) {
  const bytes = res.type?.size > 0 ? res.type.size : RUNTIME_WORDS * 4;
  const words = new Uint32Array(Math.ceil(bytes / 4));
  if (res.access !== "read_write") {
    // Inputs: small values so loops and indices stay in range; scalars act as counts.
    // Float buffers get the same small numbers as floats, not as raw bits, which
    // would be subnormals that a GPU may flush to zero.
    const isFloat = /f32|vec[234]f|mat[234]x[234]f/.test(res.type?.getTypeName?.() ?? "");
    const view = isFloat ? new Float32Array(words.buffer) : words;
    for (let i = 0; i < view.length; ++i) view[i] = view.length === 1 ? 37 : ((i * 2654435761) >>> 0) % 13;
  }
  (bindGroups[res.group] ??= {})[res.binding] = words;
}

// Fixture preconditions that random inputs break.
if (file.endsWith("bucket_rank_scatter.wgsl")) {
  // digit_offsets must be each digit's start: exclusive prefix sums of the
  // digit histogram of the keys the workgroup reads.
  const keysRes = info.resources.find((r) => r.name === "keys");
  const offRes = info.resources.find((r) => r.name === "digit_offsets");
  const keys = bindGroups[keysRes.group][keysRes.binding];
  const offsets = bindGroups[offRes.group][offRes.binding];
  const hist = new Array(16).fill(0);
  for (let i = 0; i < size; ++i) hist[keys[i] & 15]++;
  offsets[0] = 0;
  for (let d = 1; d < 16; ++d) offsets[d] = offsets[d - 1] + hist[d - 1];
}

// Set the workgroup size through Nibe's workgroup-context overrides, when present.
const constants = {};
if (reflect.overrides.some((o) => o.name === "workgroup_context__2WORKGROUP_SIZE_X")) {
  constants["workgroup_context__2WORKGROUP_SIZE_X"] = size;
}

// Keep the initial contents for the GPU run; the interpreter writes in place.
const initial = {};
for (const g in bindGroups) for (const b in bindGroups[g]) (initial[g] ??= {})[b] = bindGroups[g][b].slice();

const t0 = Date.now();
const out = { file, entry, size, ms: 0, threw: null, errors: [], races: 0, raceSites: [], console: [], gpu: null, mismatch: [] };
try {
  const { races, errors } = detectRaces(code, entry, [1, 1, 1], bindGroups, { constants });
  out.errors = errors.slice(0, 5);
  out.races = races.length;
  const sites = new Set(races.map((r) => `${r.bufferId}@${r.a.line}/${r.b.line}`));
  out.raceSites = [...sites].slice(0, 8);
} catch (e) {
  out.threw = String(e?.stack ?? e).split("\n").slice(0, 3).join(" | ").slice(0, 300);
}
out.ms = Date.now() - t0;
out.console = [...consoleMsgs].map(([m, n]) => `${n}x ${m}`).slice(0, 8);
// Interpreter results first, in case the GPU run crashes the process.
process.stdout.write("\n" + JSON.stringify(out) + "\n");

// Run the same dispatch on the GPU and compare every read_write buffer.
if (!out.threw) {
  const { gpuDispatch } = await import("./gpu.mjs");
  try {
    const { buffers } = await gpuDispatch(code, entry, [1, 1, 1], initial, constants, file.includes("/subgroups/"));
    out.gpu = "ok";
    for (const res of info.resources) {
      if (res.access !== "read_write") continue;
      const interp = bindGroups[res.group][res.binding], gpu = buffers[res.group][res.binding];
      const diffs = [];
      for (let i = 0; i < interp.length; ++i) if (interp[i] !== gpu[i]) diffs.push(i);
      if (diffs.length) {
        out.mismatch.push({ buffer: res.name, words: diffs.length, of: interp.length,
          first: diffs.slice(0, 6).map((i) => `[${i}] interp ${interp[i]} gpu ${gpu[i]}`) });
      }
    }
  } catch (e) {
    out.gpu = String(e?.message ?? e).slice(0, 300);
  }
  process.stdout.write("\n" + JSON.stringify(out) + "\n");
}
process.exit(0);

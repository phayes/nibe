// Runs the workgroup tests of one niffer-exported test module through
// detectRaces, and checks each lane's result against the test's @expects value.
// Usage: node test_module.mjs <module.wgsl> <sizes> [start]
//   <module.wgsl>  a file from `niffer export-wgsl`, with <module>.tests.json beside it
//   <sizes>        comma-separated workgroup sizes to run, such as 3,8
//   [start]        index of the first selected test to run, to resume after a timeout
// Prints one JSON object per test and size, in manifest order. Tests that run
// on a single invocation are skipped: they can't race.
import { readFileSync } from "node:fs";
// The wgsl_reflect checkout to test with; see README.md.
const wgslReflectDir = process.env.WGSL_REFLECT_DIR ?? "/opt/wgsl_reflect";
const { detectRaces } = await import(`${wgslReflectDir}/wgsl_reflect.module.js`);

const [file, sizesArg, startArg] = process.argv.slice(2);
const sizes = new Set(sizesArg.split(",").map(Number));
const code = readFileSync(file, "utf8");
const manifest = JSON.parse(readFileSync(file.replace(/\.wgsl$/, ".tests.json"), "utf8"));

// The name of the function each line of the module belongs to, for race sites.
const lineFunction = [];
let current = null;
code.split("\n").forEach((text, i) => {
  const m = text.match(/^fn (\w+)\(|^@compute .* fn (\w+)\(/);
  if (m) current = m[1] ?? m[2];
  lineFunction[i + 1] = current;
});

// Capture interpreter console output; it reports some failures there, not in `errors`.
const consoleMsgs = new Map();
for (const k of ["log", "error", "warn"]) {
  console[k] = (...a) => {
    const s = a.map(String).join(" ").slice(0, 160);
    consoleMsgs.set(s, (consoleMsgs.get(s) ?? 0) + 1);
  };
}

// Whether a lane's result word matches the expected word: f32 numerically, as
// niffer compares (+0 equals -0, NaN never matches), other types exactly.
const f32 = new Float32Array(1);
const u32 = new Uint32Array(f32.buffer);
const asFloat = (bits) => { u32[0] = bits; return f32[0]; };
const matches = (got, want) => want.type === "f32" ? asFloat(got) === asFloat(want.value) : got === want.value;

const selected = manifest.tests.filter((t) => t.lanes_override !== null && sizes.has(t.workgroup_size));
for (let i = Number(startArg ?? 0); i < selected.length; ++i) {
  const t = selected[i];
  const size = t.workgroup_size;
  const constants = { ...t.constants, [t.lanes_override]: size };

  // Fresh allocations for this test, shared by its setup steps and the test.
  // Results start as a sentinel, so a lane that writes nothing fails.
  const buffers = t.buffers.map((b) => new Uint32Array(b.words).fill(b.fill));
  const words = t.results.words_per_lane;
  const results = new Uint32Array(size * words).fill(0xdeadbeef);
  const bindGroups = (bindings) => {
    const groups = { [t.results.group]: { [t.results.binding]: results } };
    for (const b of bindings) (groups[b.group] ??= {})[b.binding] = buffers[b.buffer];
    return groups;
  };

  const rec = { index: i, function: t.function, size, ms: 0, threw: null, stoppedIn: null, errors: [], console: [], races: 0, sites: [], pass: null, wrongLanes: 0 };
  consoleMsgs.clear();
  const t0 = Date.now();
  const steps = [...t.setup.map((s, k) => [`setup ${k}`, s]), ["test", t]];
  const sites = new Set();
  try {
    for (const [label, step] of steps) {
      rec.stoppedIn = label;
      const { races, errors } = detectRaces(code, step.entry_point, [1, 1, 1], bindGroups(step.bindings), { constants });
      rec.races += races.length;
      for (const r of races) {
        sites.add(`${label}: ${r.bufferId} ${lineFunction[r.a.line]}@${r.a.line} / ${lineFunction[r.b.line]}@${r.b.line}`);
      }
      if (errors.length > 0) {
        rec.errors = errors.slice(0, 3);
        break;
      }
    }
    if (rec.errors.length === 0) {
      rec.stoppedIn = null;
      for (let lane = 0; lane < size; ++lane) {
        if (!t.expected.every((want, c) => matches(results[lane * words + c], want))) rec.wrongLanes++;
      }
      rec.pass = rec.wrongLanes === 0;
    }
  } catch (e) {
    rec.threw = String(e?.stack ?? e).split("\n").slice(0, 2).join(" | ").slice(0, 300);
  }
  rec.ms = Date.now() - t0;
  rec.sites = [...sites].slice(0, 8);
  rec.console = [...consoleMsgs.keys()].slice(0, 3);
  process.stdout.write(JSON.stringify(rec) + "\n");
}

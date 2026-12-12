// Runs test_module.mjs for every module of a `niffer export-wgsl` export, one
// process per module, and writes one JSON object per test and size to
// tests_sweep_<mode>.jsonl.
// Usage: node sweep_tests.mjs [export dir] [mode]
//   [export dir]  default: tests-export beside this script
//   [mode]        default: plain
// Every workgroup test runs at sizes 3 and 8. Modules with storage buffers also
// run at 64. A test still running after a module's time limit is recorded as
// timed out, and the module resumes with the test after it.
import { existsSync, readdirSync, readFileSync, statSync, writeFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
import { join, relative } from "node:path";

const here = new URL(".", import.meta.url).pathname;
const exportDir = process.argv[2] ?? join(here, "tests-export");
const mode = process.argv[3] ?? "plain";
const root = join(exportDir, mode, "package");
const runner = join(here, "test_module.mjs");
const TIME_LIMIT_MS = 300_000;

// Every exported test module with a manifest beside it.
const modules = [];
const walk = (dir) => {
  for (const name of readdirSync(dir).sort()) {
    const path = join(dir, name);
    if (statSync(path).isDirectory()) walk(path);
    else if (name.endsWith(".wgsl") && existsSync(path.replace(/\.wgsl$/, ".tests.json"))) modules.push(path);
  }
};
walk(root);

const lines = [];
for (const path of modules) {
  const module = relative(root, path);
  const hasBuffers = /"buffers": \[\s*\{/.test(readFileSync(path.replace(/\.wgsl$/, ".tests.json"), "utf8"));
  const sizes = hasBuffers ? "3,8,64" : "3,8";
  let start = 0;
  while (true) {
    const r = spawnSync(process.execPath, [runner, path, sizes, String(start)],
      { encoding: "utf8", timeout: TIME_LIMIT_MS, maxBuffer: 256 << 20 });
    const out = (r.stdout ?? "").split("\n").filter((l) => l.startsWith("{"));
    let last = start - 1;
    for (const l of out) {
      const rec = JSON.parse(l);
      rec.module = module;
      rec.mode = mode;
      last = rec.index;
      lines.push(JSON.stringify(rec));
    }
    if (r.status === 0) break;
    // The process stopped early: a timeout or a crash in the test after the last one reported.
    lines.push(JSON.stringify({ module, mode, index: last + 1, stopped: r.signal ?? r.status, stderr: (r.stderr ?? "").slice(-300) }));
    process.stderr.write(`${module}: test ${last + 1} stopped (${r.signal ?? r.status})\n`);
    start = last + 2;
  }
  process.stderr.write(`${module}: ${sizes}\n`);
}
writeFileSync(join(here, `tests_sweep_${mode}.jsonl`), lines.join("\n") + "\n");

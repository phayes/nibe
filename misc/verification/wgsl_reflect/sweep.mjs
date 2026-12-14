// Runs case.mjs for every compute entry of every emitted fixture, in both
// modes, at several workgroup sizes, each in its own process with a time limit.
// Writes one JSON object per line to sweep.jsonl.
import { readdirSync, readFileSync, writeFileSync } from "node:fs";
import { spawnSync } from "node:child_process";
// The wgsl_reflect checkout to test with; see README.md.
const wgslReflectDir = process.env.WGSL_REFLECT_DIR ?? "/opt/wgsl_reflect";
const { WgslReflect } = await import(`${wgslReflectDir}/wgsl_reflect.module.js`);

const root = new URL("./emit/", import.meta.url).pathname;
const sizes = [1, 3, 64];
const lines = [];
for (const mode of ["plain", "subgroups"]) {
  const dir = `${root}${mode}/fixtures/`;
  for (const f of readdirSync(dir).filter((f) => f.endsWith(".wgsl")).sort()) {
    let entries = [];
    try {
      entries = new WgslReflect(readFileSync(dir + f, "utf8")).entry.compute.map((e) => e.name);
    } catch (e) {
      lines.push(JSON.stringify({ mode, file: f, reflectThrew: String(e).slice(0, 200) }));
      continue;
    }
    for (const entry of entries) {
      for (const size of sizes) {
        const r = spawnSync(process.execPath, [new URL("./case.mjs", import.meta.url).pathname, dir + f, entry, String(size)],
          { encoding: "utf8", timeout: 60_000, maxBuffer: 64 << 20 });
        const last = (r.stdout ?? "").trim().split("\n").pop();
        let rec;
        try { rec = JSON.parse(last); } catch { rec = { entry, size, crashed: r.signal ?? r.status, stderr: (r.stderr ?? "").slice(0, 300) }; }
        // A crash after the interpreter's line happened in the GPU run.
        if (rec.crashed === undefined && rec.gpu === null && !rec.threw && (r.status !== 0 || r.signal)) {
          rec.gpu = `CRASH ${r.signal ?? r.status}`;
        }
        rec.mode = mode;
        rec.file = f;
        lines.push(JSON.stringify(rec));
        process.stderr.write(`${mode} ${f} ${entry} ${size}: ${rec.threw ? "THREW" : rec.crashed !== undefined ? "CRASH " + rec.crashed : `races=${rec.races} err=${rec.errors?.length} console=${rec.console?.length}`} ${rec.ms ?? ""}ms\n`);
      }
    }
  }
}
writeFileSync(new URL("./sweep.jsonl", import.meta.url), lines.join("\n") + "\n");

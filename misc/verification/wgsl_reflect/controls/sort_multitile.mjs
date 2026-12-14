// Runs detectRaces on a sort_segment variant with a 10-key segment at workgroup size 3 (4 tiles).
// Usage: node sort_multitile.mjs <file.wgsl>   (WGSL_REFLECT_DIR picks the wgsl_reflect checkout, as in case.mjs)
import { readFileSync } from "node:fs";
const dir = process.env.WGSL_REFLECT_DIR ?? "/opt/wgsl_reflect";
const { detectRaces } = await import(`${dir}/wgsl_reflect.module.js`);
const code = readFileSync(process.argv[2], "utf8");
const offsets = new Uint32Array(256); offsets[1] = 10;
const src = new Uint32Array(256); [7, 3, 9, 1, 3, 8, 0, 5, 2, 6].forEach((k, i) => src[i] = k);
const dst = new Uint32Array(256);
const missing = new Uint32Array(256);
const { races, errors } = detectRaces(code, "main", [1, 1, 1], { 0: { 0: offsets, 1: src, 2: dst, 3: missing } },
  { constants: { workgroup_context__2WORKGROUP_SIZE_X: 3 } });
const sites = [...new Set(races.map((r) => `${r.bufferId}@${r.a.line}/${r.b.line}`))];
console.log(JSON.stringify({ races: races.length, sites, errors: errors.slice(0, 2), dst: Array.from(dst.slice(0, 10)) }));

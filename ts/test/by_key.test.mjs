import assert from "node:assert/strict";
import test from "node:test";
import { ReduceByKeyPlan } from "../dist/index.js";

test("reduce composite keys through a permutation", () => {
  const p = new ReduceByKeyPlan(6, 4, "argMax", {columns: 2, indexed: true});
  assert.deepEqual([p.offsets, p.unique, p.results, p.workspaceBytes, p.scratchWords], [8,15,27,156,8]);
  assert.deepEqual(p.dispatches.map(d => d.workgroups[0]), [2,1,2,2]);
  assert.deepEqual([...new Uint32Array(p.parameters, 768, 16)], [0,0,0,0,6,2,1,0,8,15,0,0,27,5,2,1]);
  assert.equal(new ReduceByKeyPlan(0, 7, "sum").workspaceBytes, 12);
  assert.throws(() => new ReduceByKeyPlan(6, 4, "sum", {
    limits: { maxStorageBufferBindingSize: 128 }
  }), {kind: "storage-size"});
});

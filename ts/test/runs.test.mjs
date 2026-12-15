import assert from "node:assert/strict";
import test from "node:test";
import { RunLengthPlan } from "../dist/index.js";

test("indexed two-column runs", () => {
  const p = new RunLengthPlan(8, 2, { indexed: true, columns: 2 });
  assert.deepEqual([p.offsets,p.unique,p.lengths,p.ids,p.workspaceBytes], [10,19,35,1,172]);
  assert.deepEqual(p.dispatches.map(d=>d.workgroups[0]), [4,1,4,4]);
  for (const [i,phase] of [1,0,2,3].entries()) {
    assert.deepEqual([...new Uint32Array(p.parameters,i*256,12)],phase === 0 ?
      [8,1,9,1,0,0,0,0,0,0,0,0] : [0,0,0,0,8,2,1,phase,10,19,35,1]);
  }
});
test("unique and limits", () => {
  const p = RunLengthPlan.unique(9,1);
  assert.deepEqual([p.offsets,p.unique,p.lengths,p.ids,p.dispatches.length], [13,23,undefined,undefined,5]);
  assert.equal(RunLengthPlan.u32(0,1).workspaceBytes,12);
  assert.throws(()=>new RunLengthPlan(8,64,{columns:0}));
  assert.throws(()=>new RunLengthPlan(8,64,{limits:{maxStorageBufferBindingSize:32}}));
});

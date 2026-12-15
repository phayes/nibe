import assert from "node:assert/strict";
import test from "node:test";
import { ReducePlan } from "../dist/index.js";

test("three levels preserve original argmax indices", () => {
  const p = new ReducePlan(65,1,"argMax");
  assert.equal(p.workspaceBytes,96);
  assert.deepEqual(p.dispatches.map(d=>d.workgroups[0]), [9,2,1]);
  assert.deepEqual(p.dispatches.map(d=>[...new Uint32Array(p.parameters,d.parameterOffset,4)]),
    [[65,0,2,5],[9,2,20,5],[2,20,0,5]]);
  assert.equal(new ReducePlan(0,32,"min").workspaceBytes,8);
  assert.throws(()=>new ReducePlan(4,0,"max"),{kind:"workgroup-size"});
  assert.throws(()=>new ReducePlan(4,1,"unknown"),{kind:"invalid-value"});
});

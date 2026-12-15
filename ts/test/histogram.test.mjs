import assert from "node:assert/strict";
import test from "node:test";
import { HistogramPlan } from "../dist/index.js";

test("preserve counts while scanning offsets", () => {
  const p = new HistogramPlan(17, 9, 1);
  assert.deepEqual([p.countsBytes, p.workspaceBytes, p.scratchWords], [36, 48, 1]);
  assert.deepEqual(p.dispatches.map(d => d.workgroups[0]), [9, 3, 9, 2, 1, 2]);
  assert.deepEqual([...new Uint32Array(p.parameters, 272, 4)], [17, 9, 2, 0]);
  assert.deepEqual([...new Uint32Array(p.parameters, 1024, 4)], [2, 10, 9, 5]);
  const empty = new HistogramPlan(0, 0, 64);
  assert.deepEqual([empty.countsBytes, empty.workspaceBytes], [4, 4]);
  assert.throws(() => new HistogramPlan(0, 0xffffffff, 1), {kind: "storage-size"});
});

test("local counter threshold", () => {
  const p = new HistogramPlan(12, 4, 64);
  assert.deepEqual([...new Uint32Array(p.parameters, 272, 4)], [12, 4, 2, 1]);
  assert.equal(p.atomicScratchWords, 4);
  assert.equal(new HistogramPlan(17, 8, 1).atomicScratchWords, 8);
  assert.equal(new HistogramPlan(17, 9, 1).atomicScratchWords, 0);
});

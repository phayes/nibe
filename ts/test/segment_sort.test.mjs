import assert from "node:assert/strict";
import test from "node:test";
import { SegmentSortPlan } from "../dist/index.js";

test("stable key columns within an embedded row table", () => {
  const opts = { first: 2, keys: [{offset: 0, bits: 2}, {offset: 5, bits: 3}],
                 limits: {maxComputeWorkgroupsPerDimension: 2} };
  const p = new SegmentSortPlan(5, 3, 7, opts);
  assert.deepEqual([p.indexBindingBytes, p.workspaceBytes, p.scratchWords], [20,20,7]);
  assert.deepEqual(p.dispatches.map(d => d.workgroups), [[2,2,1], [2,2,1]]);
  assert.deepEqual(p.dispatches.map(d => [...new Uint32Array(p.parameters,d.parameterOffset,8)]),
    [[5,3,2,5,3,1,0,0], [5,3,2,0,2,0,0,0]]);
  const existing = new SegmentSortPlan(5, 3, 7, {...opts, existingIndices: true});
  assert.equal(new Uint32Array(existing.parameters)[5], 0);
  assert.equal(SegmentSortPlan.u32(0, 0, 1).indexBindingBytes, 4);
  assert.throws(() => new SegmentSortPlan(5, 3, 7, {keys: []}), {kind: "invalid-value"});
  assert.throws(() => new SegmentSortPlan(5, 3, 7, {first: 0xffffffff}), {kind: "storage-size"});
});

test("invalid key widths, lanes, sizes and grids", () => {
  for (const bits of [0, 33]) {
    assert.throws(() => new SegmentSortPlan(5, 3, 7, {keys: [{offset: 0, bits}]}),
      {kind: "invalid-value"});
  }
  assert.throws(() => SegmentSortPlan.u32(5, 3, 0), {kind: "workgroup-size"});
  assert.throws(() => new SegmentSortPlan(5, 3, 7, {keys: [{offset: 0xffffffff, bits: 32}]}),
    {kind: "storage-size"});
  assert.throws(() => new SegmentSortPlan(5, 3, 7, {limits: {maxComputeWorkgroupsPerDimension: 1}}),
    {kind: "dispatch-size"});
});

test("packed grid boundaries and padding for both columns", () => {
  for (const [capacity, rows, lanes, groups] of [
    [0,255,64,255], [0,256,64,4], [3999,256,64,128], [4000,256,64,256],
    [262144,32768,64,8704],
  ]) {
    const p = SegmentSortPlan.u32(capacity, rows, lanes);
    assert.deepEqual(p.dispatches[0].workgroups, [groups,1,1]);
  }
  const p = new SegmentSortPlan(512, 257, 7, {
    keys: [{offset: 0, bits: 5}, {offset: 512, bits: 32}],
    limits: {maxComputeWorkgroupsPerDimension: 4},
  });
  assert.deepEqual(p.dispatches.map(d => d.workgroups), [[4,4,4], [4,4,4]]);
  assert.deepEqual([p.scratchWords, p.workspaceBytes], [7,2048]);
});

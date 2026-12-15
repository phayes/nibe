import assert from "node:assert/strict";
import test from "node:test";
import { SegmentPlan } from "../dist/index.js";

test("embedded rows", () => {
  const opts = { first: 1, limits: { maxComputeWorkgroupsPerDimension: 2 } };
  const p = SegmentPlan.reduce(11, 3, 7, "argMin", opts);
  assert.deepEqual(p.dispatches[0].workgroups, [2, 2, 1]);
  assert.deepEqual([...new Uint32Array(p.parameters, 0, 4)], [11, 3, 1, 4]);
  assert.deepEqual([p.workspaceBytes, p.scratchWords], [24, 14]);
  assert.equal(SegmentPlan.reduce(0, 0, 1, "sum").workspaceBytes, 4);
  assert.throws(() => SegmentPlan.reduce(0, 9, 1, "min", opts), {kind: "dispatch-size"});
  assert.throws(() => SegmentPlan.reduce(0, 1, 1, "min", {first: 0xffffffff}), {kind: "storage-size"});
  assert.throws(() => SegmentPlan.reduce(0, 1, 1, "unknown"), {kind: "invalid-value"});
});

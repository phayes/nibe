import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { CompactPlan } from "../dist/index.js";

const cases = JSON.parse(readFileSync(new URL("../../tests/plans/compact.json", import.meta.url), "utf8"));
assert.equal(cases.length, 3);
for (const c of cases) {
  test("compact at " + c.lanes + " lanes", () => {
    const plan = new CompactPlan(c.count, c.lanes, {
      layout: c.arena && { flags: c.arena[0], indices: c.arena[1], workspace: c.arena[2] },
      partition: c.partition, consumerLanes: c.consumer,
      limits: { maxComputeWorkgroupsPerDimension: c.limit },
    });
    assert.equal(plan.workspaceBytes, c.workspace);
    assert.equal(plan.indirectOffset, c.indirect);
    assert.equal(plan.countOffset, c.countOffset);
    const expected = new DataView(new ArrayBuffer(256 * c.steps.length));
    assert.equal(plan.dispatches.length, c.steps.length);
    c.steps.forEach(([workgroups, words], i) => {
      assert.deepEqual(plan.dispatches[i], { workgroups, parameterOffset: 256 * i });
      words.forEach((w, j) => expected.setUint32(256 * i + 4 * j, w, true));
    });
    assert.deepEqual(plan.parameters, expected.buffer);
  });
}

test("single block, invalid regions and consumer limits", () => {
  const p = CompactPlan.partition(7, 7);
  assert.equal(new DataView(p.parameters).getUint32(36, true), 3);
  assert.equal(p.scratchWords, 7);
  assert.equal(p.workspaceBytes, 16);
  assert.throws(() => new CompactPlan(9, 16, {
    consumerLanes: 1, limits: { maxComputeWorkgroupsPerDimension: 2 },
  }), {kind: "dispatch-size"});
  for (const workspace of [1, 17]) {
    assert.throws(() => new CompactPlan(9, 16, {
      layout: { flags: 0, indices: 9, workspace },
    }), {kind: "overlap"});
  }
  assert.throws(() => new CompactPlan(1, 1, {consumerLanes: 0}), {kind: "workgroup-size"});
  assert.throws(() => CompactPlan.select(NaN, 8), {kind: "invalid-value"});
  assert.throws(() => CompactPlan.select(2 ** 31, 32), {kind: "storage-size"});
});

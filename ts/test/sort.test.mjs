import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { SortPlan } from "../dist/index.js";

const cases = JSON.parse(readFileSync(new URL("../../tests/plans/sort.json", import.meta.url), "utf8"));
assert.equal(cases.length, 3);
for (const c of cases) {
  test("sort at " + c.lanes + " lanes", () => {
    const plan = new SortPlan(c.capacity, c.lanes, {
      keys: c.keys.map(([offset, bits]) => ({ offset, bits })),
      layout: c.arena && { indices: c.arena[0], workspace: c.arena[1] },
      existingIndices: c.existing, countAt: c.countAt,
    });
    assert.equal(plan.workspaceBytes, c.workspace);
    assert.equal(plan.scratchWords, c.lanes);
    assert.equal(plan.atomicScratchWords, c.atomic);
    const expected = new DataView(new ArrayBuffer(256 * c.steps.length));
    assert.equal(plan.dispatches.length, c.steps.length);
    c.steps.forEach(([workgroups, words], i) => {
      assert.deepEqual(plan.dispatches[i], { workgroups, parameterOffset: 256 * i });
      words.forEach((w, j) => expected.setUint32(256 * i + 4 * j, w, true));
    });
    assert.deepEqual(plan.parameters, expected.buffer);
  });
}

test("full width and invalid sort inputs", () => {
  const plan = SortPlan.u32(1025, 256);
  assert.equal(plan.dispatches.length, 24);
  assert.equal(plan.workspaceBytes, 4424);
  assert.equal(new DataView(plan.parameters).getUint32(23 * 256 + 32, true), 28);
  for (const bits of [0, -1, 1.5, 33, NaN]) {
    assert.throws(() => new SortPlan(9, 3, { keys: [{ offset: 0, bits }] }), {kind:"invalid-value"});
  }
  assert.throws(() => new SortPlan(9, 3, { countAt: 8 }), {kind:"overlap"});
  assert.throws(() => new SortPlan(9, 3, { layout: { indices: 9, workspace: 17 } }), {kind:"overlap"});
  assert.throws(() => SortPlan.u32(0xffffffff, 1), {kind:"storage-size"});
  assert.throws(() => SortPlan.u32(1, 0), {kind:"workgroup-size"});
});

test("index binding includes gaps and the GPU count", () => {
  assert.equal(new SortPlan(100, 64, { countAt: 123 }).indexBindingBytes, 496);
  assert.equal(new SortPlan(100, 64, {
    layout: { indices: 100, workspace: 201 }, countAt: 200,
  }).indexBindingBytes, 1336);
  assert.throws(() => new SortPlan(1, 1, {
    keys: [{ offset: 1024, bits: 32 }], limits: { maxStorageBufferBindingSize: 4096 },
  }), { kind: "storage-size" });
});

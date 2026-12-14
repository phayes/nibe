import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";
import { PlanError, ScanPlan } from "../dist/index.js";

const fixtures = new URL("../../tests/plans/scan.json", import.meta.url);
const cases = JSON.parse(readFileSync(fixtures, "utf8"));
assert.ok(cases.length > 0);

for (const fixture of cases) {
  test(fixture.name, () => {
    const { count, lanes, element, layout, limits, error, steps } = fixture;
    const build = () => new ScanPlan(count, lanes, { element, layout, limits });
    if (error) {
      assert.throws(build, e => e instanceof PlanError && e.kind === error);
      return;
    }
    const plan = build();
    assert.equal(plan.workspaceBytes, fixture.workspaceBytes);
    assert.equal(plan.scratchWords, fixture.scratchWords);
    assert.equal(plan.dispatches.length, steps.length);
    const expected = new ArrayBuffer(steps.length * 256);
    const view = new DataView(expected);
    steps.forEach(({ grid, record }, i) => {
      assert.deepEqual(plan.dispatches[i], { workgroups: grid, parameterOffset: i * 256 });
      record.forEach((word, j) => view.setUint32(i * 256 + j * 4, word, true));
    });
    assert.deepEqual(plan.parameters, expected);
  });
}

test("scalar and pair constructors", () => {
  assert.equal(ScanPlan.u32(0, 7).workspaceBytes, 4);
  const plan = ScanPlan.vec2u(257, 32);
  assert.equal(plan.workspaceBytes, 24);
  assert.equal(plan.scratchWords, 128);
  assert.equal(plan.layout, "separate");
  assert.equal(plan.element, "vec2u");
  assert.equal(plan.lanes, 32);
  assert.equal(plan.count, 257);
});

test("reject non-integer, out-of-range and untyped JavaScript inputs", () => {
  for (const n of [-1, 0.5, NaN, Infinity, 2 ** 32]) {
    assert.throws(() => ScanPlan.u32(n, 1), { kind: "invalid-value" });
    assert.throws(() => ScanPlan.u32(1, n), { kind: "invalid-value" });
    assert.throws(() => new ScanPlan(1, 1, { layout: { data: 0, workspace: n } }),
      { kind: "invalid-value" });
  }
  assert.throws(() => new ScanPlan(1, 1, { element: "i32" }), { kind: "invalid-value" });
  assert.throws(() => new ScanPlan(1, 8, {
    limits: { maxComputeInvocationsPerWorkgroup: 4 },
  }), { kind: "workgroup-size" });
});

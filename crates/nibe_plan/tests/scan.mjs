import assert from 'node:assert/strict';
import {planScan} from '../examples/scan.mjs';

const plan = planScan({count: 1_000_000});
assert.equal(plan.workspaceBytes, 1960);
assert.deepEqual(plan.dispatches.map(d => d.workgroups[0]), [489, 1, 489]);
assert.deepEqual(records(plan), [[1000000,0,1,0], [489,1,0,5], [1000000,0,1,2]]);
assert.deepEqual(records(planScan({count: 256})), [[256,0,0,1]]);
assert.deepEqual(records(planScan({count: 257})), [[257,0,0,1]]);
assert.deepEqual(records(planScan({count: 2048})), [[2048,0,0,1]]);
assert.deepEqual(records(planScan({count: 2049})), [[2049,0,1,0],[2,1,0,5],[2049,0,1,2]]);

function records(p) {
    const view = new DataView(p.parameters);
    return p.dispatches.map(d => [0,4,8,12].map(i => view.getUint32(d.parameterOffset + i, true)));
}
const levels = planScan({count: 577, lanes: 3});
assert.deepEqual(records(levels), [
    [577,0,1,0], [25,1,26,4], [2,26,0,5], [25,1,26,6], [577,0,1,2]
]);
assert.equal(levels.workspaceBytes, 112);
assert.deepEqual(records(planScan({count: 0})), [[0,0,0,1]]);
const custom = {count: 33, lanes: 1, arena: {data: 9, workspace: 3},
    type: 'vec2u', limits: {maxComputeWorkgroupsPerDimension: 2}};
const arena = planScan(custom);
assert.equal(arena.workspaceBytes, 48);
assert.deepEqual(arena.dispatches[0].workgroups, [2,2,2]);
assert.deepEqual(records(arena), [[33,9,4,0],[5,4,3,5],[33,9,4,2]]);
assert.throws(() => planScan({...custom, count: 65, arena: undefined}), /Too many workgroups/);
assert.throws(() => planScan({...custom, arena: {data: 8, workspace: 3}}), RangeError);
assert.throws(() => planScan({count: 1, lanes: 0}), RangeError);
assert.throws(() => planScan({count: 3, type: 'i32'}), RangeError);
assert.throws(() => planScan({count: 16777217, type: 'vec2u'}), /Storage/);
assert.throws(() => planScan({count: 2, arena: {data: 0xffffffff, workspace: 0},
    limits: {maxStorageBufferBindingSize: 2 ** 36}}), /Storage/);

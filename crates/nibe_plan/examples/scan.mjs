// WebGPU scheduling example for device::scan. Pass device.limits for limits.
// Reuse the same plan for inclusive or exclusive scans. For device::raw::scan
// supply arena = { data, workspace } with offsets in elements.
export function planScan({count, lanes = 256, type = 'u32', arena, limits = {}}) {
    const max = limits.maxComputeWorkgroupsPerDimension ?? 65535;
    const bytes = type === 'u32' ? 4 : type === 'vec2u' ? 8 : 0;
    const data = arena === undefined ? 0 : arena.data;
    const work = arena === undefined ? 0 : arena.workspace;
    const u32 = x => Number.isInteger(x) && x >= 0 && x <= 0xffffffff;
    if (![count, lanes, data, work, max].every(u32) || !bytes || !max ||
        !lanes || lanes > (limits.maxComputeWorkgroupSizeX ?? 256) ||
        lanes > (limits.maxComputeInvocationsPerWorkgroup ?? 256)) {
        throw new RangeError('Invalid scan configuration');
    }

    const levels = [];
    let next = work + 1;
    let first = data;
    for (let n = count; ; ) {
        const groups = Math.max(1, Math.ceil(n / (8 * lanes)));
        const x = Math.min(groups, max);
        const y = Math.min(Math.ceil(groups / x), max);
        const z = Math.ceil(groups / (x * y));
        if (z > max) throw new RangeError('Too many workgroups');
        const other = groups === 1 ? work : next;
        levels.push({ n, first, other, flags: levels.length ? 4 : 0, grid: [x,y,z] });
        if (groups === 1) break;
        first = next;
        next += groups;
        n = groups;
    }
    const end = Math.max(next, data + count);
    if (!u32(end) || end * bytes > (limits.maxStorageBufferBindingSize ?? 134217728))
        throw new RangeError('Storage binding too large');
    if (arena && count && data < next && work < data + count)
        throw new RangeError('Overlapping scan regions');

    const parameters = new ArrayBuffer((2 * levels.length - 1) * 256);
    const view = new DataView(parameters);
    const dispatches = [];
    function add({n, first, other, flags, grid}, phase) {
        const offset = dispatches.length * 256;
        [n, first, other, flags | phase].forEach((word, i) =>
            view.setUint32(offset + 4 * i, word, true));
        dispatches.push({workgroups: grid, parameterOffset: offset});
    }
    const root = levels.pop();
    for (const level of levels) add(level, 0);
    add(root, 1);
    for (const level of levels.reverse()) add(level, 2);
    return {parameters, dispatches, workspaceBytes: (next - work) * bytes};
}

// Use a dynamic uniform binding with a 16-byte range for plan.parameters.
export function recordScan(pass, pipeline, bindings, plan) {
    pass.setPipeline(pipeline);
    for (const step of plan.dispatches) {
        pass.setBindGroup(0, bindings, [step.parameterOffset]);
        pass.dispatchWorkgroups(...step.workgroups);
    }
}

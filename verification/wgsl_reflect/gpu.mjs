// Runs a compute entry point on a real GPU through Dawn (the `webgpu` npm
// package) and returns the contents of every bound buffer after the dispatch.
// The wgsl_reflect checkout supplies the `webgpu` package; see README.md.
const wgslReflectDir = process.env.WGSL_REFLECT_DIR ?? "/opt/wgsl_reflect";
const { create, globals } = await import(`${wgslReflectDir}/node_modules/webgpu/index.js`);

Object.assign(globalThis, globals);
let devicePromise = null;

// One device per process, with subgroups enabled when the adapter has them.
async function getDevice() {
  devicePromise ??= (async () => {
    const gpu = create([]);
    const adapter = await gpu.requestAdapter();
    if (!adapter) throw new Error("no GPU adapter");
    const requiredFeatures = adapter.features.has("subgroups") ? ["subgroups"] : [];
    const device = await adapter.requestDevice({ requiredFeatures });
    return { adapter, device, subgroups: requiredFeatures.length > 0 };
  })();
  return devicePromise;
}

// Dispatches `entry` of `code` once with `dispatch` workgroups. `bindGroups`
// maps group -> binding -> Uint32Array of initial contents; every binding is a
// storage buffer. Returns { buffers: group -> binding -> Uint32Array, messages }
// with the contents read back after the dispatch, or throws on a compile or
// validation error.
export async function gpuDispatch(code, entry, dispatch, bindGroups, constants, wantSubgroups) {
  const { device, subgroups } = await getDevice();
  if (wantSubgroups && !subgroups) throw new Error("adapter has no subgroups feature");
  const source = (wantSubgroups ? "enable subgroups;\n" : "") + code;

  device.pushErrorScope("validation");
  const module = device.createShaderModule({ code: source });
  const info = await module.getCompilationInfo();
  const errors = info.messages.filter((m) => m.type === "error");
  if (errors.length) {
    await device.popErrorScope();
    throw new Error("compile: " + errors.map((m) => `${m.lineNum}:${m.linePos} ${m.message}`).join(" | ").slice(0, 400));
  }
  const pipeline = device.createComputePipeline({ layout: "auto", compute: { module, entryPoint: entry, constants } });

  // Create, fill and bind one storage buffer per binding.
  const encoder = device.createCommandEncoder();
  const pass = encoder.beginComputePass();
  pass.setPipeline(pipeline);
  const live = [];
  for (const g in bindGroups) {
    const entries = [];
    for (const b in bindGroups[g]) {
      const data = bindGroups[g][b];
      const size = Math.max(4, data.byteLength);
      const buffer = device.createBuffer({ size, usage: GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_SRC | GPUBufferUsage.COPY_DST });
      device.queue.writeBuffer(buffer, 0, data);
      const readback = device.createBuffer({ size, usage: GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST });
      live.push({ g, b, buffer, readback, size });
      entries.push({ binding: Number(b), resource: { buffer } });
    }
    pass.setBindGroup(Number(g), device.createBindGroup({ layout: pipeline.getBindGroupLayout(Number(g)), entries }));
  }
  pass.dispatchWorkgroups(...dispatch);
  pass.end();
  for (const l of live) encoder.copyBufferToBuffer(l.buffer, 0, l.readback, 0, l.size);
  device.queue.submit([encoder.finish()]);
  const err = await device.popErrorScope();
  if (err) throw new Error("validation: " + err.message.slice(0, 400));

  // Read every buffer back.
  const buffers = {};
  for (const l of live) {
    await l.readback.mapAsync(GPUMapMode.READ);
    (buffers[l.g] ??= {})[l.b] = new Uint32Array(l.readback.getMappedRange().slice(0));
    l.readback.unmap();
  }
  return { buffers };
}

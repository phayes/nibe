struct Context { @builtin(local_invocation_index) index: u32, @builtin(subgroup_size) size: u32 }
@group(0) @binding(0) var<storage, read_write> out: array<u32>;
@compute @workgroup_size(4)
fn main(context: Context) { out[context.index] = context.size; }

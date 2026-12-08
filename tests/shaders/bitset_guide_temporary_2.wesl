@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::bitset::bitset_none;
@if(unrestricted_pointer_parameters)
import nibe_gpu::collections::device::bitset::{bitset_claim, bitset_try_clear};
@if(unrestricted_pointer_parameters)
import nibe_gpu::hash::integer::lowbias32_u32;

@if(unrestricted_pointer_parameters)
const SLOTS: u32 = 1000u;
@if(unrestricted_pointer_parameters)
@group(0) @binding(0) var<storage, read_write> used: array<atomic<u32>>;
@if(unrestricted_pointer_parameters)
@group(0) @binding(1) var<storage, read_write> slots: array<u32>;

@if(unrestricted_pointer_parameters)
@compute @workgroup_size(64)
fn allocate(@builtin(global_invocation_id) id: vec3u) {
    let start = lowbias32_u32(id.x) % SLOTS;
    slots[id.x] = bitset_claim(&used, 0u, SLOTS, start);
}

@if(unrestricted_pointer_parameters)
@compute @workgroup_size(64)
fn release(@builtin(global_invocation_id) id: vec3u) {
    let slot = slots[id.x];
    if slot != bitset_none {
        _ = bitset_try_clear(&used, 0u, slot);
    }
}
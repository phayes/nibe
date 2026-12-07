// language: metal1.0
#include <metal_stdlib>
#include <simd/simd.h>

using metal::uint;

struct Inputs {
    uint index;
};

void store(
    uint value,
    threadgroup uint& scratch
) {
    scratch = value;
    return;
}

struct main_Input {
};
kernel void main_(
  uint index [[thread_index_in_threadgroup]]
, threadgroup uint& scratch
) {
    if (index == 0u) {
        scratch = {};
    }
    metal::threadgroup_barrier(metal::mem_flags::mem_threadgroup);
    const Inputs inputs = { index };
    store(inputs.index, scratch);
    return;
}

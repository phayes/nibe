// language: metal1.0
#include <metal_stdlib>
#include <simd/simd.h>

using metal::uint;

struct Inputs {
    uint index;
};

void store(
    uint index,
    threadgroup uint& scratch
) {
    scratch = index;
    return;
}

struct main_Input {
};
kernel void main_(
  uint index_1 [[thread_index_in_threadgroup]]
, threadgroup uint& scratch
) {
    if (index == 0u) {
        scratch = {};
    }
    metal::threadgroup_barrier(metal::mem_flags::mem_threadgroup);
    const Inputs inputs = { index_1 };
    store(inputs.index, scratch);
    return;
}

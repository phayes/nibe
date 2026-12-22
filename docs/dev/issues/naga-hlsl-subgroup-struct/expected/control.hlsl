RWByteAddressBuffer out_ : register(u0);

struct ComputeInput_main {
    uint index_1 : SV_GroupIndex;
};

[numthreads(4, 1, 1)]
void main(ComputeInput_main computeinput_main)
{
    uint index = computeinput_main.index_1;
    uint size = WaveGetLaneCount();
    out_.Store(index*4, asuint(size));
    return;
}

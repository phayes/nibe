struct Context {
    uint index : SV_GroupIndex;
    uint size;
};

RWByteAddressBuffer out_ : register(u0);

[numthreads(4, 1, 1)]
void main(Context context)
{
    out_.Store(context.index*4, asuint(context.size));
    return;
}

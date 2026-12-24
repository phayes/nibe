// language: metal4.0
#include <metal_stdlib>
#include <simd/simd.h>

using metal::uint;

struct type_1 {
    float inner[40];
};
struct type_4 {
    float inner[8];
};

float ell_f(
    metal::float2 point,
    metal::float2 radii
) {
    float s = {};
    int i = 0;
    metal::float2 folded = metal::abs(point);
    bool wide = radii.x >= radii.y;
    float scale = metal::max(metal::max(folded.x, folded.y), metal::max(radii.x, radii.y));
    metal::float2 p = (wide ? folded : folded.yx) / metal::float2(scale);
    metal::float2 r = (wide ? radii : radii.yx) / metal::float2(scale);
    metal::float2 product = r * p;
    float spread = (r.x - r.y) * (r.x + r.y);
    float gap = metal::max(spread - product.x, 0.0);
    float cube = metal::pow(metal::max(product.y, 0.000000000000000000000000000000000000011754944), 0.6666667) * metal::pow(metal::max(0.5 * spread, 0.000000000000000000000000000000000000011754944), 0.33333334);
    s = metal::max(metal::max(product.y, product.x - spread), cube * metal::sqrt(cube / (cube + gap)));
    uint2 loop_bound = uint2(4294967295u);
    bool loop_init = true;
    while(true) {
        if (metal::all(loop_bound == uint2(0u))) { break; }
        loop_bound -= uint2(loop_bound.y == 0u, 1u);
        if (!loop_init) {
            int _e82 = i;
            i = as_type<int>(as_type<uint>(_e82) + as_type<uint>(1));
        }
        loop_init = false;
        int _e57 = i;
        if (_e57 < 3) {
        } else {
            break;
        }
        {
            float _e60 = s;
            float _e62 = s;
            metal::float2 shift = metal::float2(_e60 + spread, _e62);
            metal::float2 w = product / shift;
            float squared = metal::dot(w, w);
            float _e66 = s;
            s = _e66 + (((squared - 1.0) * squared) / ((metal::sqrt(squared) + 1.0) * metal::dot(w * w, metal::float2(1.0) / shift)));
        }
    }
    float _e84 = s;
    float _e86 = s;
    metal::float2 shift_1 = metal::float2(_e84 + spread, _e86);
    metal::float2 q = r * metal::normalize(product / shift_1);
    float _e91 = s;
    metal::float2 outward = p * metal::float2(_e91 / shift_1.x, 1.0);
    metal::float2 normal = metal::normalize(outward / metal::float2(metal::max(outward.x, outward.y)));
    return scale * metal::dot(p - q, normal);
}

type_4 work(
    device type_1 const& data
) {
    type_4 out = type_4 {};
    uint i_1 = 0u;
    uint2 loop_bound_1 = uint2(4294967295u);
    bool loop_init_1 = true;
    while(true) {
        if (metal::all(loop_bound_1 == uint2(0u))) { break; }
        loop_bound_1 -= uint2(loop_bound_1.y == 0u, 1u);
        if (!loop_init_1) {
            uint _e34 = i_1;
            i_1 = _e34 + 1u;
        }
        loop_init_1 = false;
        uint _e4 = i_1;
        if (_e4 < 8u) {
        } else {
            break;
        }
        {
            uint _e7 = i_1;
            uint b = _e7 * 4u;
            uint _e10 = i_1;
            float _e14 = data.inner[b];
            float _e19 = data.inner[b + 1u];
            float _e25 = data.inner[b + 2u];
            float _e30 = data.inner[b + 3u];
            float _e32 = ell_f(metal::float2(_e14, _e19), metal::float2(_e25, _e30));
            out.inner[_e10] = _e32;
        }
    }
    type_4 _e36 = out;
    return _e36;
}

[[max_total_threads_per_threadgroup(1)]] kernel void main_(
  device type_1& data [[user(fake0)]]
) {
    type_4 _e0 = work(data);
    data.inner[32] = _e0.inner[0];
    data.inner[33] = _e0.inner[1];
    data.inner[34] = _e0.inner[2];
    data.inner[35] = _e0.inner[3];
    data.inner[36] = _e0.inner[4];
    data.inner[37] = _e0.inner[5];
    data.inner[38] = _e0.inner[6];
    data.inner[39] = _e0.inner[7];
    return;
}

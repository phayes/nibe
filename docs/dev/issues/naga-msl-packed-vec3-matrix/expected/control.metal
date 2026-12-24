// language: metal1.0
#include <metal_stdlib>
#include <simd/simd.h>

using metal::uint;

struct Sphere {
    metal::packed_float3 centre;
    float radius;
};
struct type_3 {
    metal::float4 inner[4];
};

metal::float3 transform(
    metal::float3x3 m,
    Sphere sphere,
    metal::float3 direction
) {
    metal::float3 point = sphere.centre + (sphere.radius * direction);
    return m * point;
}

kernel void main_(
  device type_3& data [[user(fake0)]]
) {
    metal::float4 _e2 = data.inner[0];
    metal::float4 _e6 = data.inner[1];
    metal::float4 _e10 = data.inner[2];
    metal::float3x3 m_1 = metal::float3x3(_e2.xyz, _e6.xyz, _e10.xyz);
    metal::float4 _e15 = data.inner[3];
    float _e20 = data.inner[3].w;
    Sphere sphere_1 = Sphere {_e15.xyz, _e20};
    metal::float4 _e26 = data.inner[1];
    metal::float3 _e28 = transform(m_1, sphere_1, _e26.xyz);
    data.inner[0] = metal::float4(_e28, 1.0);
    return;
}

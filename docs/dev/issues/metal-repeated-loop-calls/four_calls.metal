// language: metal4.0
#include <metal_stdlib>
#include <simd/simd.h>

using metal::uint;

struct _mslBufferSizes {
    uint size0;
};

struct _1nibe_gpu_geom_box_2Box_3d_f32_ {
    metal::float3 low;
    metal::float3 high;
};
struct Placement {
    metal::float3x3 linear;
    metal::float3 translation;
    _1nibe_gpu_geom_box_2Box_3d_f32_ box;
    metal::packed_float3 centre;
    float radius;
};
struct _1nibe_gpu_geom_box_2Box_2d_f32_ {
    metal::float2 low;
    metal::float2 high;
};
struct _1nibe_gpu_geom_1screen_bounds_ScreenBounds {
    _1nibe_gpu_geom_box_2Box_2d_f32_ rect;
    float nearest_depth;
    bool bounded;
    char _pad3[3];
};
struct _1nibe_gpu_geom_1screen_bounds_NdcBounds {
    metal::float3 low;
    metal::packed_float3 high;
    bool in_front;
    char _pad3[3];
};
typedef uint type_11[1];
constant uint perspective = 0u;
constant uint perspective_infinite = 1u;
constant uint perspective_reversed = 2u;
constant uint perspective_infinite_reversed = 3u;
constant uint orthographic = 4u;
constant uint orthographic_reversed = 5u;
constant uint not_bounded = 1u;
constant uint point_outside_rect = 2u;
constant uint point_nearer_than_depth = 4u;
constant uint rect_too_large = 8u;
constant uint depth_too_near = 16u;
constant uint case_rows = 10u;
constant uint case_count = 24u;
constant uint half_bits = 1056964608u;

bool is_reversed(
    uint kind
) {
    bool local = {};
    bool local_1 = {};
    if (!((kind == perspective_reversed))) {
        local = kind == perspective_infinite_reversed;
    } else {
        local = true;
    }
    bool _e9 = local;
    if (!(_e9)) {
        local_1 = kind == orthographic_reversed;
    } else {
        local_1 = true;
    }
    bool _e16 = local_1;
    return _e16;
}

bool is_orthographic(
    uint kind_1
) {
    bool local_2 = {};
    if (!((kind_1 == orthographic))) {
        local_2 = kind_1 == orthographic_reversed;
    } else {
        local_2 = true;
    }
    bool _e9 = local_2;
    return _e9;
}

float depth_at(
    uint kind_2,
    float d
) {
    switch(kind_2) {
        case 0u: {
            return (16.5 * (d - 0.5)) / (d * 16.0);
        }
        case 1u: {
            return (d - 0.5) / d;
        }
        case 2u: {
            return (0.5 * (16.5 - d)) / (d * 16.0);
        }
        case 3u: {
            return 0.5 / d;
        }
        case 4u: {
            return (d - 0.5) / 16.0;
        }
        default: {
            return (16.5 - d) / 16.0;
        }
    }
}

metal::float3 project(
    uint kind_3,
    metal::float3 view
) {
    float d_1 = -(view.z);
    bool _e4 = is_orthographic(kind_3);
    if (_e4) {
        float _e15 = depth_at(kind_3, d_1);
        return metal::float3(0.5625 + (0.125 * view.x), 0.5 - (0.25 * view.y), _e15);
    }
    float _e29 = depth_at(kind_3, d_1);
    return metal::float3(0.5 + ((0.375 * view.x) / d_1), 0.5 - ((0.625 * view.y) / d_1), _e29);
}

metal::float4x4 clip_from_view(
    uint kind_4
) {
    metal::float2 row = metal::float2(0.0, 0.5);
    switch(kind_4) {
        case 0u: {
            row = metal::float2(-1.03125, -0.515625);
            break;
        }
        case 1u: {
            row = metal::float2(-1.0, -0.5);
            break;
        }
        case 2u: {
            row = metal::float2(0.03125, 0.515625);
            break;
        }
        case 3u: {
            row = metal::float2(0.0, 0.5);
            break;
        }
        case 4u: {
            row = metal::float2(-0.0625, -0.03125);
            break;
        }
        default: {
            row = metal::float2(0.0625, 1.03125);
            break;
        }
    }
    bool _e23 = is_orthographic(kind_4);
    if (_e23) {
        float _e35 = row.x;
        float _e41 = row.y;
        return metal::float4x4(metal::float4(0.25, 0.0, 0.0, 0.0), metal::float4(0.0, 0.5, 0.0, 0.0), metal::float4(0.0, 0.0, _e35, 0.0), metal::float4(0.125, 0.0, _e41, 1.0));
    }
    float _e58 = row.x;
    float _e64 = row.y;
    return metal::float4x4(metal::float4(0.75, 0.0, 0.0, 0.0), metal::float4(0.0, 1.25, 0.0, 0.0), metal::float4(0.0, 0.0, _e58, -1.0), metal::float4(0.0, 0.0, _e64, 0.0));
}

Placement placement(
    uint index
) {
    metal::float3x3 tilt = metal::float3x3(metal::float3(0.5, 0.5, -0.25), metal::float3(-0.25, 0.5, 0.5), metal::float3(0.5, -0.25, 0.5));
    metal::float3x3 identity = metal::float3x3(metal::float3(1.0, 0.0, 0.0), metal::float3(0.0, 1.0, 0.0), metal::float3(0.0, 0.0, 1.0));
    metal::float3x3 uneven = metal::float3x3(metal::float3(-2.0, 0.0, 0.0), metal::float3(0.0, 0.5, 0.0), metal::float3(0.0, 0.0, 1.0));
    switch(index) {
        case 0u: {
            _1nibe_gpu_geom_box_2Box_3d_f32_ box_8 = _1nibe_gpu_geom_box_2Box_3d_f32_ {metal::float3(-1.0, -0.5, -2.0), metal::float3(1.0, 0.5, 2.0)};
            return Placement {tilt, metal::float3(0.25, -0.375, -8.0), box_8, metal::float3(0.5, 0.25, 0.0), 2.0};
        }
        case 1u: {
            _1nibe_gpu_geom_box_2Box_3d_f32_ box_9 = _1nibe_gpu_geom_box_2Box_3d_f32_ {metal::float3(3.0, -1.0, -4.0), metal::float3(6.0, 2.0, 3.0)};
            return Placement {tilt, metal::float3(-6.0, 4.0, -15.0), box_9, metal::float3(5.0, 1.0, -2.0), 3.0};
        }
        case 2u: {
            _1nibe_gpu_geom_box_2Box_3d_f32_ box_10 = _1nibe_gpu_geom_box_2Box_3d_f32_ {metal::float3(-0.3, -0.2, -2.0), metal::float3(0.4, 0.1, -0.5019531)};
            return Placement {identity, metal::float3(0.0), box_10, metal::float3(0.25, -0.5, -1.5019531), 1.0};
        }
        default: {
            _1nibe_gpu_geom_box_2Box_3d_f32_ box_11 = _1nibe_gpu_geom_box_2Box_3d_f32_ {metal::float3(-1.0, -2.0, -1.5), metal::float3(1.5, 1.0, 1.0)};
            return Placement {tilt * uneven, metal::float3(1.0, 1.0, -9.0), box_11, metal::float3(0.5, 1.0, -0.5), 1.5};
        }
    }
}

metal::float4x4 clip_from_placement(
    uint kind_5,
    Placement at
) {
    metal::float4x4 view_from_local = metal::float4x4(metal::float4(at.linear[0], 0.0), metal::float4(at.linear[1], 0.0), metal::float4(at.linear[2], 0.0), metal::float4(at.translation, 1.0));
    metal::float4x4 _e18 = clip_from_view(kind_5);
    return _e18 * view_from_local;
}

bool _1nibe_gpu_geom_box_4box_is_empty_3d_f32_(
    _1nibe_gpu_geom_box_2Box_3d_f32_ box
) {
    return metal::any(box.low > box.high);
}

_1nibe_gpu_geom_box_2Box_2d_f32_ _1nibe_gpu_geom_box_3box_empty_2d_f32_(
) {
    return _1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(as_type<float>(2139095039u)), metal::float2(-(as_type<float>(2139095039u)))};
}

_1nibe_gpu_geom_1screen_bounds_ScreenBounds _1nibe_gpu_geom_1screen_bounds_3screen_bounds_from_ndc(
    _1nibe_gpu_geom_1screen_bounds_NdcBounds ndc,
    bool reversed
) {
    float near_depth = reversed ? 1.0 : 0.0;
    _1nibe_gpu_geom_1screen_bounds_ScreenBounds unbounded = _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.0), metal::float2(1.0)}, near_depth, false};
    if (!(ndc.in_front)) {
        return unbounded;
    }
    metal::float2 left_top = metal::float2(ndc.low.x, -(ndc.high[1]));
    metal::float2 right_bottom = metal::float2(ndc.high[0], -(ndc.low.y));
    _1nibe_gpu_geom_box_2Box_2d_f32_ rect = _1nibe_gpu_geom_box_2Box_2d_f32_ {((0.5 * left_top) + metal::float2(0.5)) - (0.0000009536743 * (metal::abs(left_top) + metal::float2(1.0))), ((0.5 * right_bottom) + metal::float2(0.5)) + (0.0000009536743 * (metal::abs(right_bottom) + metal::float2(1.0)))};
    float depth = reversed ? ndc.high[2] : ndc.low.z;
    float depth_margin = 0.0000019073486 * metal::abs(depth);
    float nearest_depth = reversed ? (depth + depth_margin) : (depth - depth_margin);
    bool past_near = reversed ? (nearest_depth >= 1.0) : (nearest_depth <= 0.0);
    if (past_near) {
        return unbounded;
    }
    return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {rect, nearest_depth, true};
}

metal::float4 _1nibe_gpu_geom_1screen_bounds_1clip_magnitude(
    metal::float4x4 clip_from_local,
    metal::float3 reach
) {
    return (((metal::abs(clip_from_local[0]) * reach.x) + (metal::abs(clip_from_local[1]) * reach.y)) + (metal::abs(clip_from_local[2]) * reach.z)) + metal::abs(clip_from_local[3]);
}

_1nibe_gpu_geom_1screen_bounds_NdcBounds _1nibe_gpu_geom_1screen_bounds_2box_ndc_bounds(
    metal::float4x4 clip_from_local_1,
    _1nibe_gpu_geom_box_2Box_3d_f32_ box_1
) {
    _1nibe_gpu_geom_1screen_bounds_NdcBounds bounds = _1nibe_gpu_geom_1screen_bounds_NdcBounds {metal::float3(0.0), metal::float3(0.0), true};
    uint i = 0u;
    metal::float4 _e7 = _1nibe_gpu_geom_1screen_bounds_1clip_magnitude(clip_from_local_1, metal::max(metal::abs(box_1.low), metal::abs(box_1.high)));
    metal::float4 margin = 0.0000019073486 * _e7;
    uint2 loop_bound = uint2(4294967295u);
    bool loop_init = true;
    while(true) {
        if (metal::all(loop_bound == uint2(0u))) { break; }
        loop_bound -= uint2(loop_bound.y == 0u, 1u);
        if (!loop_init) {
            uint _e89 = i;
            i = _e89 + 1u;
        }
        loop_init = false;
        uint _e19 = i;
        if (_e19 < 8u) {
        } else {
            break;
        }
        {
            uint _e24 = i;
            metal::float3 corner = metal::select(box_1.low, box_1.high, (metal::uint3(_e24) & metal::uint3(1u, 2u, 4u)) != metal::uint3(0u));
            metal::float4 clip = clip_from_local_1 * metal::float4(corner, 1.0);
            float w_low = clip.w - margin.w;
            float w_high = clip.w + margin.w;
            if (w_low <= 0.0) {
                return _1nibe_gpu_geom_1screen_bounds_NdcBounds {metal::float3(0.0), metal::float3(0.0), false};
            }
            metal::float3 clip_low = clip.xyz - margin.xyz;
            metal::float3 clip_high = clip.xyz + margin.xyz;
            metal::float3 low = clip_low / metal::select(metal::float3(w_low), metal::float3(w_high), clip_low >= metal::float3(0.0));
            metal::float3 high = clip_high / metal::select(metal::float3(w_high), metal::float3(w_low), clip_high >= metal::float3(0.0));
            metal::float3 _e74 = bounds.low;
            uint _e76 = i;
            bounds.low = (_e76 == 0u) ? low : metal::min(_e74, low);
            metal::float3 _e82 = bounds.high;
            uint _e84 = i;
            bounds.high = (_e84 == 0u) ? high : metal::max(_e82, high);
        }
    }
    _1nibe_gpu_geom_1screen_bounds_NdcBounds _e91 = bounds;
    return _e91;
}

_1nibe_gpu_geom_1screen_bounds_ScreenBounds _1nibe_gpu_geom_1screen_bounds_3box_screen_bounds_reversed(
    metal::float4x4 clip_from_local_2,
    _1nibe_gpu_geom_box_2Box_3d_f32_ box_2
) {
    bool _e2 = _1nibe_gpu_geom_box_4box_is_empty_3d_f32_(box_2);
    if (_e2) {
        _1nibe_gpu_geom_box_2Box_2d_f32_ _e3 = _1nibe_gpu_geom_box_3box_empty_2d_f32_();
        return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_e3, -340282350000000000000000000000000000000.0, true};
    }
    _1nibe_gpu_geom_1screen_bounds_NdcBounds _e7 = _1nibe_gpu_geom_1screen_bounds_2box_ndc_bounds(clip_from_local_2, box_2);
    _1nibe_gpu_geom_1screen_bounds_ScreenBounds _e9 = _1nibe_gpu_geom_1screen_bounds_3screen_bounds_from_ndc(_e7, true);
    return _e9;
}

_1nibe_gpu_geom_1screen_bounds_ScreenBounds _1nibe_gpu_geom_1screen_bounds_2box_screen_bounds(
    metal::float4x4 clip_from_local_3,
    _1nibe_gpu_geom_box_2Box_3d_f32_ box_3
) {
    bool _e2 = _1nibe_gpu_geom_box_4box_is_empty_3d_f32_(box_3);
    if (_e2) {
        _1nibe_gpu_geom_box_2Box_2d_f32_ _e3 = _1nibe_gpu_geom_box_3box_empty_2d_f32_();
        return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_e3, 340282350000000000000000000000000000000.0, true};
    }
    _1nibe_gpu_geom_1screen_bounds_NdcBounds _e7 = _1nibe_gpu_geom_1screen_bounds_2box_ndc_bounds(clip_from_local_3, box_3);
    _1nibe_gpu_geom_1screen_bounds_ScreenBounds _e9 = _1nibe_gpu_geom_1screen_bounds_3screen_bounds_from_ndc(_e7, false);
    return _e9;
}

_1nibe_gpu_geom_1screen_bounds_ScreenBounds box_bounds(
    uint kind_6,
    metal::float4x4 clip_from_local_4,
    _1nibe_gpu_geom_box_2Box_3d_f32_ box_4
) {
    bool _e3 = is_reversed(kind_6);
    if (_e3) {
        _1nibe_gpu_geom_1screen_bounds_ScreenBounds _e4 = _1nibe_gpu_geom_1screen_bounds_3box_screen_bounds_reversed(clip_from_local_4, box_4);
        return _e4;
    }
    _1nibe_gpu_geom_1screen_bounds_ScreenBounds _e5 = _1nibe_gpu_geom_1screen_bounds_2box_screen_bounds(clip_from_local_4, box_4);
    return _e5;
}

bool _1nibe_gpu_geom_box_4box_contains_point_2d_f32_(
    _1nibe_gpu_geom_box_2Box_2d_f32_ box_5,
    metal::float2 point
) {
    bool local_3 = {};
    if (metal::all(box_5.low <= point)) {
        local_3 = metal::all(point <= box_5.high);
    } else {
        local_3 = false;
    }
    bool _e11 = local_3;
    return _e11;
}

uint point_problems(
    uint kind_7,
    _1nibe_gpu_geom_1screen_bounds_ScreenBounds bounds_1,
    metal::float3 point_1
) {
    bool _e9 = is_reversed(kind_7);
    bool nearer = _e9 ? (point_1.z > bounds_1.nearest_depth) : (point_1.z < bounds_1.nearest_depth);
    bool _e15 = _1nibe_gpu_geom_box_4box_contains_point_2d_f32_(bounds_1.rect, point_1.xy);
    return (_e15 ? 0u : point_outside_rect) | (nearer ? point_nearer_than_depth : 0u);
}

bool _1nibe_gpu_geom_box_4box_is_empty_2d_f32_(
    _1nibe_gpu_geom_box_2Box_2d_f32_ box_6
) {
    return metal::any(box_6.low > box_6.high);
}

_1nibe_gpu_geom_box_2Box_2d_f32_ _1nibe_gpu_geom_box_3box_expand_2d_f32_(
    _1nibe_gpu_geom_box_2Box_2d_f32_ box_7,
    metal::float2 point_2
) {
    bool _e2 = _1nibe_gpu_geom_box_4box_is_empty_2d_f32_(box_7);
    metal::float2 low_1 = _e2 ? point_2 : metal::min(box_7.low, point_2);
    metal::float2 high_1 = _e2 ? point_2 : metal::max(box_7.high, point_2);
    return _1nibe_gpu_geom_box_2Box_2d_f32_ {low_1, high_1};
}

metal::bool4 _1nibe_gpu_bits_float_classify_3is_finite_bits_vec4u(
    metal::uint4 bits
) {
    metal::uint4 magnitude = bits & metal::uint4(2147483647u);
    return magnitude < metal::uint4(2139095040u);
}

metal::bool4 _1nibe_gpu_bits_float_classify_3is_finite_bits_vec4f(
    metal::float4 value
) {
    metal::bool4 _e2 = _1nibe_gpu_bits_float_classify_3is_finite_bits_vec4u(as_type<metal::uint4>(value));
    return _e2;
}

metal::bool4 _1nibe_gpu_math_float_comparison_3approx_eq_each_vec4f(
    metal::float4 a,
    metal::float4 b,
    float abs_tol,
    float rel_tol
) {
    metal::bool4 _e4 = _1nibe_gpu_bits_float_classify_3is_finite_bits_vec4f(a);
    metal::bool4 _e5 = _1nibe_gpu_bits_float_classify_3is_finite_bits_vec4f(b);
    metal::bool4 finite = _e4 & _e5;
    return finite & (metal::abs(a - b) <= metal::max(metal::float4(abs_tol), rel_tol * metal::max(metal::abs(a), metal::abs(b))));
}

bool _1nibe_gpu_math_float_comparison_2approx_eq_vec4f(
    metal::float4 a_1,
    metal::float4 b_1,
    float abs_tol_1,
    float rel_tol_1
) {
    metal::bool4 _e4 = _1nibe_gpu_math_float_comparison_3approx_eq_each_vec4f(a_1, b_1, abs_tol_1, rel_tol_1);
    return metal::all(_e4);
}

bool _1nibe_gpu_math_float_comparison_3approx_eq_abs_vec4f(
    metal::float4 a_2,
    metal::float4 b_2,
    float tol
) {
    bool _e4 = _1nibe_gpu_math_float_comparison_2approx_eq_vec4f(a_2, b_2, tol, 0.0);
    return _e4;
}

bool _1nibe_gpu_bits_float_classify_3is_finite_bits_u32_(
    uint bits_1
) {
    uint magnitude_1 = bits_1 & 2147483647u;
    return magnitude_1 < 2139095040u;
}

bool _1nibe_gpu_bits_float_classify_3is_finite_bits_f32_(
    float value_1
) {
    bool _e2 = _1nibe_gpu_bits_float_classify_3is_finite_bits_u32_(as_type<uint>(value_1));
    return _e2;
}

bool _1nibe_gpu_math_float_comparison_3approx_eq_each_f32_(
    float a_3,
    float b_3,
    float abs_tol_2,
    float rel_tol_2
) {
    bool _e4 = _1nibe_gpu_bits_float_classify_3is_finite_bits_f32_(a_3);
    bool _e5 = _1nibe_gpu_bits_float_classify_3is_finite_bits_f32_(b_3);
    bool finite_1 = _e4 & _e5;
    return finite_1 & (metal::abs(a_3 - b_3) <= metal::max(abs_tol_2, rel_tol_2 * metal::max(metal::abs(a_3), metal::abs(b_3))));
}

bool _1nibe_gpu_math_float_comparison_2approx_eq_f32_(
    float a_4,
    float b_4,
    float abs_tol_3,
    float rel_tol_3
) {
    bool _e4 = _1nibe_gpu_math_float_comparison_3approx_eq_each_f32_(a_4, b_4, abs_tol_3, rel_tol_3);
    return _e4;
}

bool _1nibe_gpu_math_float_comparison_3approx_eq_abs_f32_(
    float a_5,
    float b_5,
    float tol_1
) {
    bool _e4 = _1nibe_gpu_math_float_comparison_2approx_eq_f32_(a_5, b_5, tol_1, 0.0);
    return _e4;
}

uint naga_mod(uint lhs, uint rhs) {
    return lhs % metal::select(rhs, 1u, rhs == 0u);
}

uint naga_div(uint lhs, uint rhs) {
    return lhs / metal::select(rhs, 1u, rhs == 0u);
}

uint box_problems(
    uint kind_8,
    uint index_1
) {
    uint problems = {};
    _1nibe_gpu_geom_box_2Box_2d_f32_ covered = {};
    float nearest = {};
    uint i_1 = 0u;
    Placement _e2 = placement(index_1);
    metal::float4x4 _e3 = clip_from_placement(kind_8, _e2);
    _1nibe_gpu_geom_1screen_bounds_ScreenBounds _e5 = box_bounds(kind_8, _e3, _e2.box);
    problems = _e5.bounded ? 0u : not_bounded;
    _1nibe_gpu_geom_box_2Box_2d_f32_ _e11 = _1nibe_gpu_geom_box_3box_empty_2d_f32_();
    covered = _e11;
    float _e14 = depth_at(kind_8, 1000.0);
    nearest = _e14;
    uint2 loop_bound_1 = uint2(4294967295u);
    bool loop_init_1 = true;
    while(true) {
        if (metal::all(loop_bound_1 == uint2(0u))) { break; }
        loop_bound_1 -= uint2(loop_bound_1.y == 0u, 1u);
        if (!loop_init_1) {
            uint _e67 = i_1;
            i_1 = _e67 + 1u;
        }
        loop_init_1 = false;
        uint _e18 = i_1;
        if (_e18 < 4913u) {
        } else {
            break;
        }
        {
            uint _e21 = i_1;
            uint _e24 = i_1;
            uint _e29 = i_1;
            metal::float3 t = static_cast<metal::float3>(metal::uint3(naga_mod(_e21, 17u), naga_mod(naga_div(_e24, 17u), 17u), naga_div(_e29, 289u))) / metal::float3(16.0);
            metal::float3 local_4 = (_e2.box.low * (metal::float3(1.0) - t)) + (_e2.box.high * t);
            metal::float3 _e51 = project(kind_8, (_e2.linear * local_4) + _e2.translation);
            uint _e52 = problems;
            uint _e53 = point_problems(kind_8, _e5, _e51);
            problems = _e52 | _e53;
            _1nibe_gpu_geom_box_2Box_2d_f32_ _e55 = covered;
            _1nibe_gpu_geom_box_2Box_2d_f32_ _e57 = _1nibe_gpu_geom_box_3box_expand_2d_f32_(_e55, _e51.xy);
            covered = _e57;
            float _e58 = nearest;
            float _e61 = nearest;
            bool _e64 = is_reversed(kind_8);
            nearest = _e64 ? metal::max(_e61, _e51.z) : metal::min(_e58, _e51.z);
        }
    }
    metal::float2 _e75 = covered.low;
    metal::float2 _e77 = covered.high;
    bool _e80 = _1nibe_gpu_math_float_comparison_3approx_eq_abs_vec4f(metal::float4(_e5.rect.low, _e5.rect.high), metal::float4(_e75, _e77), 0.000061035156);
    uint _e81 = problems;
    problems = _e81 | (_e80 ? 0u : rect_too_large);
    uint _e86 = problems;
    float _e90 = nearest;
    bool _e92 = _1nibe_gpu_math_float_comparison_3approx_eq_abs_f32_(_e5.nearest_depth, _e90, 0.000061035156);
    problems = _e86 | (_e92 ? 0u : depth_too_near);
    uint _e95 = problems;
    return _e95;
}

metal::uint4 test_box_perspective(
) {
    uint _e2 = box_problems(perspective, 0u);
    uint _e5 = box_problems(perspective, 1u);
    uint _e8 = box_problems(perspective, 2u);
    uint _e11 = box_problems(perspective, 3u);
    return metal::uint4(_e2, _e5, _e8, _e11);
}

struct niffer_test_harness_main_0_Input {
};
[[max_total_threads_per_threadgroup(1)]] kernel void niffer_test_harness_main_0_(
  uint niffer_test_harness_lane [[thread_index_in_threadgroup]]
, device type_11& niffer_test_harness_results [[buffer(0)]]
, constant _mslBufferSizes& _buffer_sizes [[buffer(1)]]
) {
    metal::uint4 _e1 = test_box_perspective();
    niffer_test_harness_results[metal::min(unsigned((niffer_test_harness_lane * 4u) + 0u), (_buffer_sizes.size0 - 0 - 4) / 4)] = _e1.x;
    niffer_test_harness_results[metal::min(unsigned((niffer_test_harness_lane * 4u) + 1u), (_buffer_sizes.size0 - 0 - 4) / 4)] = _e1.y;
    niffer_test_harness_results[metal::min(unsigned((niffer_test_harness_lane * 4u) + 2u), (_buffer_sizes.size0 - 0 - 4) / 4)] = _e1.z;
    niffer_test_harness_results[metal::min(unsigned((niffer_test_harness_lane * 4u) + 3u), (_buffer_sizes.size0 - 0 - 4) / 4)] = _e1.w;
    return;
}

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
typedef uint type_10[1];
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

Placement placement(
    uint index
) {
    metal::float3x3 tilt = metal::float3x3(metal::float3(0.5, 0.5, -0.25), metal::float3(-0.25, 0.5, 0.5), metal::float3(0.5, -0.25, 0.5));
    metal::float3x3 identity = metal::float3x3(metal::float3(1.0, 0.0, 0.0), metal::float3(0.0, 1.0, 0.0), metal::float3(0.0, 0.0, 1.0));
    metal::float3x3 uneven = metal::float3x3(metal::float3(-2.0, 0.0, 0.0), metal::float3(0.0, 0.5, 0.0), metal::float3(0.0, 0.0, 1.0));
    switch(index) {
        case 0u: {
            _1nibe_gpu_geom_box_2Box_3d_f32_ box_3 = _1nibe_gpu_geom_box_2Box_3d_f32_ {metal::float3(-1.0, -0.5, -2.0), metal::float3(1.0, 0.5, 2.0)};
            return Placement {tilt, metal::float3(0.25, -0.375, -8.0), box_3, metal::float3(0.5, 0.25, 0.0), 2.0};
        }
        case 1u: {
            _1nibe_gpu_geom_box_2Box_3d_f32_ box_4 = _1nibe_gpu_geom_box_2Box_3d_f32_ {metal::float3(3.0, -1.0, -4.0), metal::float3(6.0, 2.0, 3.0)};
            return Placement {tilt, metal::float3(-6.0, 4.0, -15.0), box_4, metal::float3(5.0, 1.0, -2.0), 3.0};
        }
        case 2u: {
            _1nibe_gpu_geom_box_2Box_3d_f32_ box_5 = _1nibe_gpu_geom_box_2Box_3d_f32_ {metal::float3(-0.3, -0.2, -2.0), metal::float3(0.4, 0.1, -0.5019531)};
            return Placement {identity, metal::float3(0.0), box_5, metal::float3(0.25, -0.5, -1.5019531), 1.0};
        }
        default: {
            _1nibe_gpu_geom_box_2Box_3d_f32_ box_6 = _1nibe_gpu_geom_box_2Box_3d_f32_ {metal::float3(-1.0, -2.0, -1.5), metal::float3(1.5, 1.0, 1.0)};
            return Placement {tilt * uneven, metal::float3(1.0, 1.0, -9.0), box_6, metal::float3(0.5, 1.0, -0.5), 1.5};
        }
    }
}

_1nibe_gpu_geom_box_2Box_2d_f32_ _1nibe_gpu_geom_box_3box_empty_2d_f32_(
) {
    return _1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(as_type<float>(2139095039u)), metal::float2(-(as_type<float>(2139095039u)))};
}

bool _1nibe_gpu_geom_box_4box_contains_point_2d_f32_(
    _1nibe_gpu_geom_box_2Box_2d_f32_ box,
    metal::float2 point
) {
    bool local_3 = {};
    if (metal::all(box.low <= point)) {
        local_3 = metal::all(point <= box.high);
    } else {
        local_3 = false;
    }
    bool _e11 = local_3;
    return _e11;
}

uint point_problems(
    uint kind_4,
    _1nibe_gpu_geom_1screen_bounds_ScreenBounds bounds,
    metal::float3 point_1
) {
    bool _e9 = is_reversed(kind_4);
    bool nearer = _e9 ? (point_1.z > bounds.nearest_depth) : (point_1.z < bounds.nearest_depth);
    bool _e15 = _1nibe_gpu_geom_box_4box_contains_point_2d_f32_(bounds.rect, point_1.xy);
    return (_e15 ? 0u : point_outside_rect) | (nearer ? point_nearer_than_depth : 0u);
}

_1nibe_gpu_geom_1screen_bounds_ScreenBounds literal_bounds(
    uint kind_5,
    uint index_1
) {
    switch((kind_5 * 4u) + index_1) {
        case 0u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.43932298, 0.43922085), metal::float2(0.59376526, 0.6451045)}, 0.9519078, true};
        }
        case 1u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.34326833, 0.17632402), metal::float2(0.46977332, 0.31993052)}, 0.99231964, true};
        }
        case 2u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.27586022, 0.37547112), metal::float2(0.798848, 0.7490425)}, 0.003997387, true};
        }
        case 3u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.44105616, 0.33592224), metal::float2(0.6085679, 0.59471226)}, 0.9624847, true};
        }
        case 4u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.43932298, 0.43922085), metal::float2(0.59376526, 0.6451045)}, 0.92306167, true};
        }
        case 5u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.34326833, 0.17632402), metal::float2(0.46977332, 0.31993052)}, 0.9622489, true};
        }
        case 6u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.27586022, 0.37547112), metal::float2(0.798848, 0.7490425)}, 0.0038757918, true};
        }
        case 7u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.44105616, 0.33592224), metal::float2(0.6085679, 0.59471226)}, 0.9333181, true};
        }
        case 8u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.43932298, 0.43922085), metal::float2(0.59376526, 0.6451045)}, 0.048092183, true};
        }
        case 9u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.34326833, 0.17632402), metal::float2(0.46977332, 0.31993052)}, 0.0076803532, true};
        }
        case 10u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.27586022, 0.37547112), metal::float2(0.798848, 0.7490425)}, 0.9960026, true};
        }
        case 11u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.44105616, 0.33592224), metal::float2(0.6085679, 0.59471226)}, 0.03751526, true};
        }
        case 12u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.43932298, 0.43922085), metal::float2(0.59376526, 0.6451045)}, 0.07693834, true};
        }
        case 13u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.34326833, 0.17632402), metal::float2(0.46977332, 0.31993052)}, 0.03775111, true};
        }
        case 14u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.27586022, 0.37547112), metal::float2(0.798848, 0.7490425)}, 0.9961242, true};
        }
        case 15u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.44105616, 0.33592224), metal::float2(0.6085679, 0.59471226)}, 0.06668193, true};
        }
        case 16u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.39060974, 0.28123474), metal::float2(0.79689026, 0.90626526)}, 0.37498474, true};
        }
        case 17u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(-0.31251526, -1.7500153), metal::float2(0.40626526, -0.56248474)}, 0.79685974, true};
        }
        case 18u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.5249847, 0.47498474), metal::float2(0.6125153, 0.5500153)}, 0.00010681152, true};
        }
        case 19u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.39060974, -0.15626526), metal::float2(0.90626526, 0.81251526)}, 0.43748474, true};
        }
        case 20u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.39060974, 0.28123474), metal::float2(0.79689026, 0.90626526)}, 0.62501526, true};
        }
        case 21u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(-0.31251526, -1.7500153), metal::float2(0.40626526, -0.56248474)}, 0.20314026, true};
        }
        case 22u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.5249847, 0.47498474), metal::float2(0.6125153, 0.5500153)}, 0.9998932, true};
        }
        case 23u: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.39060974, -0.15626526), metal::float2(0.90626526, 0.81251526)}, 0.56251526, true};
        }
        default: {
            return _1nibe_gpu_geom_1screen_bounds_ScreenBounds {_1nibe_gpu_geom_box_2Box_2d_f32_ {metal::float2(0.0), metal::float2(0.0)}, 0.0, false};
        }
    }
}

bool _1nibe_gpu_geom_box_4box_is_empty_2d_f32_(
    _1nibe_gpu_geom_box_2Box_2d_f32_ box_1
) {
    return metal::any(box_1.low > box_1.high);
}

_1nibe_gpu_geom_box_2Box_2d_f32_ _1nibe_gpu_geom_box_3box_expand_2d_f32_(
    _1nibe_gpu_geom_box_2Box_2d_f32_ box_2,
    metal::float2 point_2
) {
    bool _e2 = _1nibe_gpu_geom_box_4box_is_empty_2d_f32_(box_2);
    metal::float2 low = _e2 ? point_2 : metal::min(box_2.low, point_2);
    metal::float2 high = _e2 ? point_2 : metal::max(box_2.high, point_2);
    return _1nibe_gpu_geom_box_2Box_2d_f32_ {low, high};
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
    uint kind_6,
    uint index_2
) {
    uint problems = {};
    _1nibe_gpu_geom_box_2Box_2d_f32_ covered = {};
    float nearest = {};
    uint i = 0u;
    Placement _e2 = placement(index_2);
    _1nibe_gpu_geom_1screen_bounds_ScreenBounds _e3 = literal_bounds(kind_6, index_2);
    problems = _e3.bounded ? 0u : not_bounded;
    _1nibe_gpu_geom_box_2Box_2d_f32_ _e9 = _1nibe_gpu_geom_box_3box_empty_2d_f32_();
    covered = _e9;
    float _e12 = depth_at(kind_6, 1000.0);
    nearest = _e12;
    uint2 loop_bound = uint2(4294967295u);
    bool loop_init = true;
    while(true) {
        if (metal::all(loop_bound == uint2(0u))) { break; }
        loop_bound -= uint2(loop_bound.y == 0u, 1u);
        if (!loop_init) {
            uint _e65 = i;
            i = _e65 + 1u;
        }
        loop_init = false;
        uint _e16 = i;
        if (_e16 < 4913u) {
        } else {
            break;
        }
        {
            uint _e19 = i;
            uint _e22 = i;
            uint _e27 = i;
            metal::float3 t = static_cast<metal::float3>(metal::uint3(naga_mod(_e19, 17u), naga_mod(naga_div(_e22, 17u), 17u), naga_div(_e27, 289u))) / metal::float3(16.0);
            metal::float3 local_4 = (_e2.box.low * (metal::float3(1.0) - t)) + (_e2.box.high * t);
            metal::float3 _e49 = project(kind_6, (_e2.linear * local_4) + _e2.translation);
            uint _e50 = problems;
            uint _e51 = point_problems(kind_6, _e3, _e49);
            problems = _e50 | _e51;
            _1nibe_gpu_geom_box_2Box_2d_f32_ _e53 = covered;
            _1nibe_gpu_geom_box_2Box_2d_f32_ _e55 = _1nibe_gpu_geom_box_3box_expand_2d_f32_(_e53, _e49.xy);
            covered = _e55;
            float _e56 = nearest;
            float _e59 = nearest;
            bool _e62 = is_reversed(kind_6);
            nearest = _e62 ? metal::max(_e59, _e49.z) : metal::min(_e56, _e49.z);
        }
    }
    metal::float2 _e73 = covered.low;
    metal::float2 _e75 = covered.high;
    bool _e78 = _1nibe_gpu_math_float_comparison_3approx_eq_abs_vec4f(metal::float4(_e3.rect.low, _e3.rect.high), metal::float4(_e73, _e75), 0.000061035156);
    uint _e79 = problems;
    problems = _e79 | (_e78 ? 0u : rect_too_large);
    uint _e84 = problems;
    float _e88 = nearest;
    bool _e90 = _1nibe_gpu_math_float_comparison_3approx_eq_abs_f32_(_e3.nearest_depth, _e88, 0.000061035156);
    problems = _e84 | (_e90 ? 0u : depth_too_near);
    uint _e93 = problems;
    return _e93;
}

metal::uint4 test_box_perspective_infinite(
) {
    uint _e2 = box_problems(perspective_infinite, 0u);
    uint _e5 = box_problems(perspective_infinite, 1u);
    uint _e8 = box_problems(perspective_infinite, 2u);
    uint _e11 = box_problems(perspective_infinite, 3u);
    return metal::uint4(_e2, _e5, _e8, _e11);
}

struct niffer_test_harness_main_1_Input {
};
[[max_total_threads_per_threadgroup(1)]] kernel void niffer_test_harness_main_1_(
  uint niffer_test_harness_lane [[thread_index_in_threadgroup]]
, device type_10& niffer_test_harness_results [[buffer(0)]]
, constant _mslBufferSizes& _buffer_sizes [[buffer(1)]]
) {
    metal::uint4 _e1 = test_box_perspective_infinite();
    niffer_test_harness_results[metal::min(unsigned((niffer_test_harness_lane * 4u) + 0u), (_buffer_sizes.size0 - 0 - 4) / 4)] = _e1.x;
    niffer_test_harness_results[metal::min(unsigned((niffer_test_harness_lane * 4u) + 1u), (_buffer_sizes.size0 - 0 - 4) / 4)] = _e1.y;
    niffer_test_harness_results[metal::min(unsigned((niffer_test_harness_lane * 4u) + 2u), (_buffer_sizes.size0 - 0 - 4) / 4)] = _e1.z;
    niffer_test_harness_results[metal::min(unsigned((niffer_test_harness_lane * 4u) + 3u), (_buffer_sizes.size0 - 0 - 4) / 4)] = _e1.w;
    return;
}

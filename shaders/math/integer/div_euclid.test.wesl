// Generated from src/shaders/math/integer/div_euclid.test.wesl.j2. Do not edit.
import nibe_gpu::math::integer::division::{div_euclid_i32, rem_euclid_i32};

import nibe_gpu::math::integer::division::{div_euclid_vec2i, rem_euclid_vec2i};

import nibe_gpu::math::integer::division::{div_euclid_vec3i, rem_euclid_vec3i};

import nibe_gpu::math::integer::division::{div_euclid_vec4i, rem_euclid_vec4i};

@expects(true)
fn test_div_euclid_positive_by_positive_i32() -> bool {
    return div_euclid_i32(7i, 3i) == 2i;
}

@expects(true)
fn test_rem_euclid_positive_by_positive_i32() -> bool {
    return rem_euclid_i32(7i, 3i) == 1i;
}

@expects(true)
fn test_div_euclid_negative_by_positive_i32() -> bool {
    return div_euclid_i32(-7i, 3i) == -3i;
}

@expects(true)
fn test_rem_euclid_negative_by_positive_i32() -> bool {
    return rem_euclid_i32(-7i, 3i) == 2i;
}

@expects(true)
fn test_div_euclid_positive_by_negative_i32() -> bool {
    return div_euclid_i32(7i, -3i) == -2i;
}

@expects(true)
fn test_rem_euclid_positive_by_negative_i32() -> bool {
    return rem_euclid_i32(7i, -3i) == 1i;
}

@expects(true)
fn test_div_euclid_negative_by_negative_i32() -> bool {
    return div_euclid_i32(-7i, -3i) == 3i;
}

@expects(true)
fn test_rem_euclid_negative_by_negative_i32() -> bool {
    return rem_euclid_i32(-7i, -3i) == 2i;
}

@expects(true)
fn test_div_euclid_exact_negative_i32() -> bool {
    return div_euclid_i32(-6i, 3i) == -2i;
}

@expects(true)
fn test_rem_euclid_exact_negative_i32() -> bool {
    return rem_euclid_i32(-6i, 3i) == 0i;
}

@expects(true)
fn test_div_euclid_min_by_two_i32() -> bool {
    return div_euclid_i32((-2147483647i - 1i), 2i) == -1073741824i;
}

@expects(true)
fn test_rem_euclid_min_by_two_i32() -> bool {
    return rem_euclid_i32((-2147483647i - 1i), 2i) == 0i;
}

@expects(true)
fn test_div_euclid_minus_one_by_min_i32() -> bool {
    return div_euclid_i32(-1i, (-2147483647i - 1i)) == 1i;
}

@expects(true)
fn test_rem_euclid_minus_one_by_min_i32() -> bool {
    return rem_euclid_i32(-1i, (-2147483647i - 1i)) == 2147483647i;
}

@expects(true)
fn test_div_euclid_max_by_min_i32() -> bool {
    return div_euclid_i32(2147483647i, (-2147483647i - 1i)) == 0i;
}

@expects(true)
fn test_rem_euclid_max_by_min_i32() -> bool {
    return rem_euclid_i32(2147483647i, (-2147483647i - 1i)) == 2147483647i;
}

@expects(true)
fn test_div_euclid_min_by_minus_one_returns_min_i32() -> bool {
    let min = (-2147483647i - 1i);
    return div_euclid_i32(min, -1i) == min;
}

@expects(true)
fn test_rem_euclid_min_by_minus_one_is_zero_i32() -> bool {
    return rem_euclid_i32((-2147483647i - 1i), -1i) == 0i;
}

@expects(true)
fn test_euclid_identity_and_range_i32() -> bool {
    // `div * divisor + rem == value`, with `0 <= rem < abs(divisor)`, across signs.
    var ok = bool(true);
    for(var v = -9; v <= 9; v++) {
        for(var d = -4; d <= 4; d++) {
            if d == 0 {
                continue;
            }
            let value = i32(v);
            let divisor = i32(d);
            let q = div_euclid_i32(value, divisor);
            let r = rem_euclid_i32(value, divisor);
            ok = ok & (q * divisor + r == value) & (r >= 0i) & (r < abs(divisor));
        }
    }
    return ok;
}

@expects(vec2<bool>(true))
fn test_div_euclid_positive_by_positive_vec2i() -> vec2<bool> {
    return div_euclid_vec2i(vec2i(7i), vec2i(3i)) == vec2i(2i);
}

@expects(vec2<bool>(true))
fn test_rem_euclid_positive_by_positive_vec2i() -> vec2<bool> {
    return rem_euclid_vec2i(vec2i(7i), vec2i(3i)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_div_euclid_negative_by_positive_vec2i() -> vec2<bool> {
    return div_euclid_vec2i(vec2i(-7i), vec2i(3i)) == vec2i(-3i);
}

@expects(vec2<bool>(true))
fn test_rem_euclid_negative_by_positive_vec2i() -> vec2<bool> {
    return rem_euclid_vec2i(vec2i(-7i), vec2i(3i)) == vec2i(2i);
}

@expects(vec2<bool>(true))
fn test_div_euclid_positive_by_negative_vec2i() -> vec2<bool> {
    return div_euclid_vec2i(vec2i(7i), vec2i(-3i)) == vec2i(-2i);
}

@expects(vec2<bool>(true))
fn test_rem_euclid_positive_by_negative_vec2i() -> vec2<bool> {
    return rem_euclid_vec2i(vec2i(7i), vec2i(-3i)) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_div_euclid_negative_by_negative_vec2i() -> vec2<bool> {
    return div_euclid_vec2i(vec2i(-7i), vec2i(-3i)) == vec2i(3i);
}

@expects(vec2<bool>(true))
fn test_rem_euclid_negative_by_negative_vec2i() -> vec2<bool> {
    return rem_euclid_vec2i(vec2i(-7i), vec2i(-3i)) == vec2i(2i);
}

@expects(vec2<bool>(true))
fn test_div_euclid_exact_negative_vec2i() -> vec2<bool> {
    return div_euclid_vec2i(vec2i(-6i), vec2i(3i)) == vec2i(-2i);
}

@expects(vec2<bool>(true))
fn test_rem_euclid_exact_negative_vec2i() -> vec2<bool> {
    return rem_euclid_vec2i(vec2i(-6i), vec2i(3i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_div_euclid_min_by_two_vec2i() -> vec2<bool> {
    return div_euclid_vec2i(vec2i((-2147483647i - 1i)), vec2i(2i)) == vec2i(-1073741824i);
}

@expects(vec2<bool>(true))
fn test_rem_euclid_min_by_two_vec2i() -> vec2<bool> {
    return rem_euclid_vec2i(vec2i((-2147483647i - 1i)), vec2i(2i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_div_euclid_minus_one_by_min_vec2i() -> vec2<bool> {
    return div_euclid_vec2i(vec2i(-1i), vec2i((-2147483647i - 1i))) == vec2i(1i);
}

@expects(vec2<bool>(true))
fn test_rem_euclid_minus_one_by_min_vec2i() -> vec2<bool> {
    return rem_euclid_vec2i(vec2i(-1i), vec2i((-2147483647i - 1i))) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_div_euclid_max_by_min_vec2i() -> vec2<bool> {
    return div_euclid_vec2i(vec2i(2147483647i), vec2i((-2147483647i - 1i))) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_rem_euclid_max_by_min_vec2i() -> vec2<bool> {
    return rem_euclid_vec2i(vec2i(2147483647i), vec2i((-2147483647i - 1i))) == vec2i(2147483647i);
}

@expects(vec2<bool>(true))
fn test_div_euclid_min_by_minus_one_returns_min_vec2i() -> vec2<bool> {
    let min = vec2i((-2147483647i - 1i));
    return div_euclid_vec2i(min, vec2i(-1i)) == min;
}

@expects(vec2<bool>(true))
fn test_rem_euclid_min_by_minus_one_is_zero_vec2i() -> vec2<bool> {
    return rem_euclid_vec2i(vec2i((-2147483647i - 1i)), vec2i(-1i)) == vec2i(0i);
}

@expects(vec2<bool>(true))
fn test_euclid_identity_and_range_vec2i() -> vec2<bool> {
    // `div * divisor + rem == value`, with `0 <= rem < abs(divisor)`, across signs.
    var ok = vec2<bool>(true);
    for(var v = -9; v <= 9; v++) {
        for(var d = -4; d <= 4; d++) {
            if d == 0 {
                continue;
            }
            let value = vec2i(v);
            let divisor = vec2i(d);
            let q = div_euclid_vec2i(value, divisor);
            let r = rem_euclid_vec2i(value, divisor);
            ok = ok & (q * divisor + r == value) & (r >= vec2i(0i)) & (r < abs(divisor));
        }
    }
    return ok;
}

@expects(vec2<bool>(true))
fn test_euclid_each_component_vec2i() -> vec2<bool> {
    let value = vec2i(-7i, 7i);
    let divisor = vec2i(3i, -3i);
    let q = div_euclid_vec2i(value, divisor) == vec2i(-3i, -2i);
    let r = rem_euclid_vec2i(value, divisor) == vec2i(2i, 1i);
    return q & r;
}

@expects(vec3<bool>(true))
fn test_div_euclid_positive_by_positive_vec3i() -> vec3<bool> {
    return div_euclid_vec3i(vec3i(7i), vec3i(3i)) == vec3i(2i);
}

@expects(vec3<bool>(true))
fn test_rem_euclid_positive_by_positive_vec3i() -> vec3<bool> {
    return rem_euclid_vec3i(vec3i(7i), vec3i(3i)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_div_euclid_negative_by_positive_vec3i() -> vec3<bool> {
    return div_euclid_vec3i(vec3i(-7i), vec3i(3i)) == vec3i(-3i);
}

@expects(vec3<bool>(true))
fn test_rem_euclid_negative_by_positive_vec3i() -> vec3<bool> {
    return rem_euclid_vec3i(vec3i(-7i), vec3i(3i)) == vec3i(2i);
}

@expects(vec3<bool>(true))
fn test_div_euclid_positive_by_negative_vec3i() -> vec3<bool> {
    return div_euclid_vec3i(vec3i(7i), vec3i(-3i)) == vec3i(-2i);
}

@expects(vec3<bool>(true))
fn test_rem_euclid_positive_by_negative_vec3i() -> vec3<bool> {
    return rem_euclid_vec3i(vec3i(7i), vec3i(-3i)) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_div_euclid_negative_by_negative_vec3i() -> vec3<bool> {
    return div_euclid_vec3i(vec3i(-7i), vec3i(-3i)) == vec3i(3i);
}

@expects(vec3<bool>(true))
fn test_rem_euclid_negative_by_negative_vec3i() -> vec3<bool> {
    return rem_euclid_vec3i(vec3i(-7i), vec3i(-3i)) == vec3i(2i);
}

@expects(vec3<bool>(true))
fn test_div_euclid_exact_negative_vec3i() -> vec3<bool> {
    return div_euclid_vec3i(vec3i(-6i), vec3i(3i)) == vec3i(-2i);
}

@expects(vec3<bool>(true))
fn test_rem_euclid_exact_negative_vec3i() -> vec3<bool> {
    return rem_euclid_vec3i(vec3i(-6i), vec3i(3i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_div_euclid_min_by_two_vec3i() -> vec3<bool> {
    return div_euclid_vec3i(vec3i((-2147483647i - 1i)), vec3i(2i)) == vec3i(-1073741824i);
}

@expects(vec3<bool>(true))
fn test_rem_euclid_min_by_two_vec3i() -> vec3<bool> {
    return rem_euclid_vec3i(vec3i((-2147483647i - 1i)), vec3i(2i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_div_euclid_minus_one_by_min_vec3i() -> vec3<bool> {
    return div_euclid_vec3i(vec3i(-1i), vec3i((-2147483647i - 1i))) == vec3i(1i);
}

@expects(vec3<bool>(true))
fn test_rem_euclid_minus_one_by_min_vec3i() -> vec3<bool> {
    return rem_euclid_vec3i(vec3i(-1i), vec3i((-2147483647i - 1i))) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_div_euclid_max_by_min_vec3i() -> vec3<bool> {
    return div_euclid_vec3i(vec3i(2147483647i), vec3i((-2147483647i - 1i))) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_rem_euclid_max_by_min_vec3i() -> vec3<bool> {
    return rem_euclid_vec3i(vec3i(2147483647i), vec3i((-2147483647i - 1i))) == vec3i(2147483647i);
}

@expects(vec3<bool>(true))
fn test_div_euclid_min_by_minus_one_returns_min_vec3i() -> vec3<bool> {
    let min = vec3i((-2147483647i - 1i));
    return div_euclid_vec3i(min, vec3i(-1i)) == min;
}

@expects(vec3<bool>(true))
fn test_rem_euclid_min_by_minus_one_is_zero_vec3i() -> vec3<bool> {
    return rem_euclid_vec3i(vec3i((-2147483647i - 1i)), vec3i(-1i)) == vec3i(0i);
}

@expects(vec3<bool>(true))
fn test_euclid_identity_and_range_vec3i() -> vec3<bool> {
    // `div * divisor + rem == value`, with `0 <= rem < abs(divisor)`, across signs.
    var ok = vec3<bool>(true);
    for(var v = -9; v <= 9; v++) {
        for(var d = -4; d <= 4; d++) {
            if d == 0 {
                continue;
            }
            let value = vec3i(v);
            let divisor = vec3i(d);
            let q = div_euclid_vec3i(value, divisor);
            let r = rem_euclid_vec3i(value, divisor);
            ok = ok & (q * divisor + r == value) & (r >= vec3i(0i)) & (r < abs(divisor));
        }
    }
    return ok;
}

@expects(vec3<bool>(true))
fn test_euclid_each_component_vec3i() -> vec3<bool> {
    let value = vec3i(-7i, 7i, -7i);
    let divisor = vec3i(3i, -3i, -3i);
    let q = div_euclid_vec3i(value, divisor) == vec3i(-3i, -2i, 3i);
    let r = rem_euclid_vec3i(value, divisor) == vec3i(2i, 1i, 2i);
    return q & r;
}

@expects(vec4<bool>(true))
fn test_div_euclid_positive_by_positive_vec4i() -> vec4<bool> {
    return div_euclid_vec4i(vec4i(7i), vec4i(3i)) == vec4i(2i);
}

@expects(vec4<bool>(true))
fn test_rem_euclid_positive_by_positive_vec4i() -> vec4<bool> {
    return rem_euclid_vec4i(vec4i(7i), vec4i(3i)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_div_euclid_negative_by_positive_vec4i() -> vec4<bool> {
    return div_euclid_vec4i(vec4i(-7i), vec4i(3i)) == vec4i(-3i);
}

@expects(vec4<bool>(true))
fn test_rem_euclid_negative_by_positive_vec4i() -> vec4<bool> {
    return rem_euclid_vec4i(vec4i(-7i), vec4i(3i)) == vec4i(2i);
}

@expects(vec4<bool>(true))
fn test_div_euclid_positive_by_negative_vec4i() -> vec4<bool> {
    return div_euclid_vec4i(vec4i(7i), vec4i(-3i)) == vec4i(-2i);
}

@expects(vec4<bool>(true))
fn test_rem_euclid_positive_by_negative_vec4i() -> vec4<bool> {
    return rem_euclid_vec4i(vec4i(7i), vec4i(-3i)) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_div_euclid_negative_by_negative_vec4i() -> vec4<bool> {
    return div_euclid_vec4i(vec4i(-7i), vec4i(-3i)) == vec4i(3i);
}

@expects(vec4<bool>(true))
fn test_rem_euclid_negative_by_negative_vec4i() -> vec4<bool> {
    return rem_euclid_vec4i(vec4i(-7i), vec4i(-3i)) == vec4i(2i);
}

@expects(vec4<bool>(true))
fn test_div_euclid_exact_negative_vec4i() -> vec4<bool> {
    return div_euclid_vec4i(vec4i(-6i), vec4i(3i)) == vec4i(-2i);
}

@expects(vec4<bool>(true))
fn test_rem_euclid_exact_negative_vec4i() -> vec4<bool> {
    return rem_euclid_vec4i(vec4i(-6i), vec4i(3i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_div_euclid_min_by_two_vec4i() -> vec4<bool> {
    return div_euclid_vec4i(vec4i((-2147483647i - 1i)), vec4i(2i)) == vec4i(-1073741824i);
}

@expects(vec4<bool>(true))
fn test_rem_euclid_min_by_two_vec4i() -> vec4<bool> {
    return rem_euclid_vec4i(vec4i((-2147483647i - 1i)), vec4i(2i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_div_euclid_minus_one_by_min_vec4i() -> vec4<bool> {
    return div_euclid_vec4i(vec4i(-1i), vec4i((-2147483647i - 1i))) == vec4i(1i);
}

@expects(vec4<bool>(true))
fn test_rem_euclid_minus_one_by_min_vec4i() -> vec4<bool> {
    return rem_euclid_vec4i(vec4i(-1i), vec4i((-2147483647i - 1i))) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_div_euclid_max_by_min_vec4i() -> vec4<bool> {
    return div_euclid_vec4i(vec4i(2147483647i), vec4i((-2147483647i - 1i))) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_rem_euclid_max_by_min_vec4i() -> vec4<bool> {
    return rem_euclid_vec4i(vec4i(2147483647i), vec4i((-2147483647i - 1i))) == vec4i(2147483647i);
}

@expects(vec4<bool>(true))
fn test_div_euclid_min_by_minus_one_returns_min_vec4i() -> vec4<bool> {
    let min = vec4i((-2147483647i - 1i));
    return div_euclid_vec4i(min, vec4i(-1i)) == min;
}

@expects(vec4<bool>(true))
fn test_rem_euclid_min_by_minus_one_is_zero_vec4i() -> vec4<bool> {
    return rem_euclid_vec4i(vec4i((-2147483647i - 1i)), vec4i(-1i)) == vec4i(0i);
}

@expects(vec4<bool>(true))
fn test_euclid_identity_and_range_vec4i() -> vec4<bool> {
    // `div * divisor + rem == value`, with `0 <= rem < abs(divisor)`, across signs.
    var ok = vec4<bool>(true);
    for(var v = -9; v <= 9; v++) {
        for(var d = -4; d <= 4; d++) {
            if d == 0 {
                continue;
            }
            let value = vec4i(v);
            let divisor = vec4i(d);
            let q = div_euclid_vec4i(value, divisor);
            let r = rem_euclid_vec4i(value, divisor);
            ok = ok & (q * divisor + r == value) & (r >= vec4i(0i)) & (r < abs(divisor));
        }
    }
    return ok;
}

@expects(vec4<bool>(true))
fn test_euclid_each_component_vec4i() -> vec4<bool> {
    let value = vec4i(-7i, 7i, -7i, 7i);
    let divisor = vec4i(3i, -3i, -3i, 3i);
    let q = div_euclid_vec4i(value, divisor) == vec4i(-3i, -2i, 3i, 2i);
    let r = rem_euclid_vec4i(value, divisor) == vec4i(2i, 1i, 2i, 1i);
    return q & r;
}

// Generated from src/shaders/memory/stride.wesl.j2. Do not edit.
//! Array strides and grid-edge handling.
//!
//! A stride is the number of array elements to skip for one step along an axis.
//! [`strides`] computes these distances for grids stored without gaps. For
//! example, a grid four elements wide has an `x` stride of `1` and a `y` stride
//! of `4`.
//! Use WGSL's built-in `dot(coord, strides)` to calculate an array index. Custom
//! strides can account for padding between rows or gaps between elements.
//!
//! Grids without gaps use the same order as `nibe_gpu::memory::index`: `x` changes
//! fastest, followed by `y`, `z`, then `w`. That module converts between grid
//! coordinates and array indices.
//!
//! For coordinates outside the grid:
//!
//! - [`wrap_index`] treats opposite edges as connected.
//! - [`clamp_index`] uses the nearest edge coordinate.
//! - [`mirror_index`] reflects back and forth across the grid, like a sampler's
//!   mirror-repeat addressing. Each edge element appears twice in a row.
//! - [`reflect_index`] also reflects back and forth, but without repeating the
//!   edge element. This is the usual border for filters and stencils.
//! - [`mirror_clamp_index`] reflects once across the low edge, then uses the
//!   nearest edge coordinate, like a sampler's mirror-clamp-to-edge addressing.
//! - [`border_index`] returns [`border_index_outside`] in every component when the
//!   coordinate lies outside the grid, like a sampler's clamp-to-border
//!   addressing. Check for it and substitute a border value.
//!
//! All of them accept negative coordinates. All except [`border_index`] handle
//! each axis independently.
//!
//! Inputs are not checked.

import nibe_gpu::math::integer::arith::{unsigned_abs_vec2i, unsigned_abs_vec3i};

/// Returns the strides for a grid stored in an array without gaps. Each stride
/// is the distance in array elements for one step along an axis. `dims` gives
/// the size of each axis. The `x` stride is `1`; each later stride is the product
/// of the preceding components of `dims`.
///
/// Every returned stride must fit in `u32` to give the correct array distance.
/// A stride that is too large wraps modulo 2^32.
///
/// The last component of `dims` is never used, so the grid's total element count
/// may exceed the `u32` range. A zero in any other component makes the stride
/// of every later axis zero.
///
/// @family strides
/// @variant type=vec2u
@must_use public fn strides_2d(dims: vec2u) -> vec2u {
    return vec2u(1u, dims.x);
}

/// Returns the strides for a grid stored in an array without gaps. Each stride
/// is the distance in array elements for one step along an axis. `dims` gives
/// the size of each axis. The `x` stride is `1`; each later stride is the product
/// of the preceding components of `dims`.
///
/// Every returned stride must fit in `u32` to give the correct array distance.
/// A stride that is too large wraps modulo 2^32.
///
/// The last component of `dims` is never used, so the grid's total element count
/// may exceed the `u32` range. A zero in any other component makes the stride
/// of every later axis zero.
///
/// @family strides
/// @variant type=vec3u
@must_use public fn strides_3d(dims: vec3u) -> vec3u {
    return vec3u(1u, dims.x, dims.x * dims.y);
}

/// Returns the strides for a grid stored in an array without gaps. Each stride
/// is the distance in array elements for one step along an axis. `dims` gives
/// the size of each axis. The `x` stride is `1`; each later stride is the product
/// of the preceding components of `dims`.
///
/// Every returned stride must fit in `u32` to give the correct array distance.
/// A stride that is too large wraps modulo 2^32.
///
/// The last component of `dims` is never used, so the grid's total element count
/// may exceed the `u32` range. A zero in any other component makes the stride
/// of every later axis zero.
///
/// @family strides
/// @variant type=vec4u
@must_use public fn strides_4d(dims: vec4u) -> vec4u {
    let plane = dims.x * dims.y;
    return vec4u(1u, dims.x, plane, plane * dims.z);
}

/// Returns `coord` wrapped into a grid of size `dims`, treating each edge as
/// connected to the opposite edge. On each axis, `-1` wraps to `dims - 1`, and
/// a coordinate equal to `dims` wraps to zero. Coordinates farther away wrap
/// as many times as needed.
///
/// Every component of `dims` must be positive. Supports every `i32` value in
/// `coord` and every positive `u32` value in `dims`, including sizes above the
/// `i32` range. Each returned component is in the range from zero to `dims - 1`.
///
/// @family wrap_index
/// @variant type=vec2i
@must_use public fn wrap_index_2d(coord: vec2i, dims: vec2u) -> vec2u {
    // For nonnegative components of `coord`, the unsigned remainder gives
    // the wrapped coordinate directly.
    let forward = bitcast<vec2u>(coord) % dims;

    // Count backwards from the last element for negative components of `coord`.
    // The complement gives the distance from `-1` without negating the minimum
    // `i32` value, which would overflow.
    let backward = dims - vec2u(1u) - bitcast<vec2u>(~coord) % dims;

    return select(forward, backward, coord < vec2i(0i));
}

/// Returns `coord` wrapped into a grid of size `dims`, treating each edge as
/// connected to the opposite edge. On each axis, `-1` wraps to `dims - 1`, and
/// a coordinate equal to `dims` wraps to zero. Coordinates farther away wrap
/// as many times as needed.
///
/// Every component of `dims` must be positive. Supports every `i32` value in
/// `coord` and every positive `u32` value in `dims`, including sizes above the
/// `i32` range. Each returned component is in the range from zero to `dims - 1`.
///
/// @family wrap_index
/// @variant type=vec3i
@must_use public fn wrap_index_3d(coord: vec3i, dims: vec3u) -> vec3u {
    // For nonnegative components of `coord`, the unsigned remainder gives
    // the wrapped coordinate directly.
    let forward = bitcast<vec3u>(coord) % dims;

    // Count backwards from the last element for negative components of `coord`.
    // The complement gives the distance from `-1` without negating the minimum
    // `i32` value, which would overflow.
    let backward = dims - vec3u(1u) - bitcast<vec3u>(~coord) % dims;

    return select(forward, backward, coord < vec3i(0i));
}

/// Returns `coord` with each component limited to the grid of size `dims`.
/// Negative components become zero, components at or beyond `dims` become
/// `dims - 1`, and components already inside the grid stay unchanged.
///
/// Every component of `dims` must be positive. Supports every `i32` value in
/// `coord` and every positive `u32` value in `dims`, including sizes above the
/// `i32` range.
///
/// @family clamp_index
/// @variant type=vec2i
@must_use public fn clamp_index_2d(coord: vec2i, dims: vec2u) -> vec2u {
    let nonnegative = bitcast<vec2u>(max(coord, vec2i(0i)));
    return min(nonnegative, dims - vec2u(1u));
}

/// Returns `coord` with each component limited to the grid of size `dims`.
/// Negative components become zero, components at or beyond `dims` become
/// `dims - 1`, and components already inside the grid stay unchanged.
///
/// Every component of `dims` must be positive. Supports every `i32` value in
/// `coord` and every positive `u32` value in `dims`, including sizes above the
/// `i32` range.
///
/// @family clamp_index
/// @variant type=vec3i
@must_use public fn clamp_index_3d(coord: vec3i, dims: vec3u) -> vec3u {
    let nonnegative = bitcast<vec3u>(max(coord, vec3i(0i)));
    return min(nonnegative, dims - vec3u(1u));
}

/// Returns `coord` mirrored back and forth across the grid of size `dims`,
/// matching a sampler's mirror-repeat addressing on integer texel indices.
/// On each axis, indices run forwards from zero to `dims - 1`, then backwards
/// from `dims - 1` to zero, and the pattern repeats every `2 * dims` indices
/// in both directions.
///
/// Each edge texel appears twice in a row: `-1` gives zero, `dims` gives
/// `dims - 1`, and `2 * dims` gives zero again. This is half-sample symmetric
/// mirroring. For the reflect-101 form, which skips the repeated edge texel,
/// use [`reflect_index`].
///
/// Other libraries call this mode OpenCV `BORDER_REFLECT`, NumPy `symmetric`,
/// SciPy `reflect`, and Halide `mirror_image`.
///
/// `textureLoad` applies no sampler addressing, so use this function to get
/// mirror-repeat for texture loads and for grids stored in buffers.
///
/// Every component of `dims` must be positive. Supports every `i32` value in
/// `coord` and every positive `u32` value in `dims`, including sizes above the
/// `i32` range. Each returned component is in the range from zero to `dims - 1`.
///
/// @family mirror_index
/// @variant type=vec2i
@must_use public fn mirror_index_2d(coord: vec2i, dims: vec2u) -> vec2u {
    // Indices `-1 - k` and `k` land on the same texel, so fold negative
    // components onto nonnegative ones. The complement gives `-1 - coord`
    // without negating the minimum `i32` value, which would overflow.
    let folded = bitcast<vec2u>(select(coord, ~coord, coord < vec2i(0i)));

    // Each run of `dims` indices covers the grid once; odd-numbered runs go
    // backwards. Working per run avoids forming `2 * dims`, which can overflow.
    let run = folded / dims;
    let offset = folded - run * dims;
    return select(offset, dims - vec2u(1u) - offset, (run & vec2u(1u)) == vec2u(1u));
}

/// Returns `coord` mirrored back and forth across the grid of size `dims`,
/// matching a sampler's mirror-repeat addressing on integer texel indices.
/// On each axis, indices run forwards from zero to `dims - 1`, then backwards
/// from `dims - 1` to zero, and the pattern repeats every `2 * dims` indices
/// in both directions.
///
/// Each edge texel appears twice in a row: `-1` gives zero, `dims` gives
/// `dims - 1`, and `2 * dims` gives zero again. This is half-sample symmetric
/// mirroring. For the reflect-101 form, which skips the repeated edge texel,
/// use [`reflect_index`].
///
/// Other libraries call this mode OpenCV `BORDER_REFLECT`, NumPy `symmetric`,
/// SciPy `reflect`, and Halide `mirror_image`.
///
/// `textureLoad` applies no sampler addressing, so use this function to get
/// mirror-repeat for texture loads and for grids stored in buffers.
///
/// Every component of `dims` must be positive. Supports every `i32` value in
/// `coord` and every positive `u32` value in `dims`, including sizes above the
/// `i32` range. Each returned component is in the range from zero to `dims - 1`.
///
/// @family mirror_index
/// @variant type=vec3i
@must_use public fn mirror_index_3d(coord: vec3i, dims: vec3u) -> vec3u {
    // Indices `-1 - k` and `k` land on the same texel, so fold negative
    // components onto nonnegative ones. The complement gives `-1 - coord`
    // without negating the minimum `i32` value, which would overflow.
    let folded = bitcast<vec3u>(select(coord, ~coord, coord < vec3i(0i)));

    // Each run of `dims` indices covers the grid once; odd-numbered runs go
    // backwards. Working per run avoids forming `2 * dims`, which can overflow.
    let run = folded / dims;
    let offset = folded - run * dims;
    return select(offset, dims - vec3u(1u) - offset, (run & vec3u(1u)) == vec3u(1u));
}

/// Returns `coord` reflected back and forth across the grid of size `dims`
/// without repeating the edge elements. On each axis, indices run forwards
/// from zero to `dims - 1`, then backwards from `dims - 2` to one, and the
/// pattern repeats every `2 * (dims - 1)` indices in both directions.
///
/// Each edge element appears once: `-1` gives `1`, `dims` gives `dims - 2`,
/// and `2 * (dims - 1)` gives zero again. Every `-k` gives the same result as
/// `k`. This is whole-sample symmetric mirroring, the usual border for filters
/// and stencils. For the form that repeats each edge element, matching a
/// sampler's mirror-repeat addressing, use [`mirror_index`].
///
/// Other libraries call this mode OpenCV `BORDER_REFLECT_101`, NumPy `reflect`,
/// SciPy `mirror`, and Halide `mirror_interior`.
///
/// An axis of size `1` returns zero for every coordinate. An axis of size `2`
/// alternates between zero and one.
///
/// Every component of `dims` must be positive. Supports every `i32` value in
/// `coord` and every positive `u32` value in `dims`, including sizes above the
/// `i32` range. Each returned component is in the range from zero to `dims - 1`.
///
/// @family reflect_index
/// @variant type=vec2i
@must_use public fn reflect_index_2d(coord: vec2i, dims: vec2u) -> vec2u {
    // Indices `-k` and `k` land on the same element, so fold negative
    // components onto their magnitude, which is 2^31 for the minimum `i32`.
    let folded = unsigned_abs_vec2i(coord);

    // Each run of `dims - 1` steps crosses the grid once; odd-numbered runs go
    // backwards. Working per run avoids forming `2 * (dims - 1)`, which can
    // overflow. An axis of size one has no steps: dividing by one instead
    // makes the offset zero, and both directions then return zero.
    let span = dims - vec2u(1u);
    let divisor = max(span, vec2u(1u));
    let run = folded / divisor;
    let offset = folded - run * divisor;
    return select(offset, span - offset, (run & vec2u(1u)) == vec2u(1u));
}

/// Returns `coord` reflected back and forth across the grid of size `dims`
/// without repeating the edge elements. On each axis, indices run forwards
/// from zero to `dims - 1`, then backwards from `dims - 2` to one, and the
/// pattern repeats every `2 * (dims - 1)` indices in both directions.
///
/// Each edge element appears once: `-1` gives `1`, `dims` gives `dims - 2`,
/// and `2 * (dims - 1)` gives zero again. Every `-k` gives the same result as
/// `k`. This is whole-sample symmetric mirroring, the usual border for filters
/// and stencils. For the form that repeats each edge element, matching a
/// sampler's mirror-repeat addressing, use [`mirror_index`].
///
/// Other libraries call this mode OpenCV `BORDER_REFLECT_101`, NumPy `reflect`,
/// SciPy `mirror`, and Halide `mirror_interior`.
///
/// An axis of size `1` returns zero for every coordinate. An axis of size `2`
/// alternates between zero and one.
///
/// Every component of `dims` must be positive. Supports every `i32` value in
/// `coord` and every positive `u32` value in `dims`, including sizes above the
/// `i32` range. Each returned component is in the range from zero to `dims - 1`.
///
/// @family reflect_index
/// @variant type=vec3i
@must_use public fn reflect_index_3d(coord: vec3i, dims: vec3u) -> vec3u {
    // Indices `-k` and `k` land on the same element, so fold negative
    // components onto their magnitude, which is 2^31 for the minimum `i32`.
    let folded = unsigned_abs_vec3i(coord);

    // Each run of `dims - 1` steps crosses the grid once; odd-numbered runs go
    // backwards. Working per run avoids forming `2 * (dims - 1)`, which can
    // overflow. An axis of size one has no steps: dividing by one instead
    // makes the offset zero, and both directions then return zero.
    let span = dims - vec3u(1u);
    let divisor = max(span, vec3u(1u));
    let run = folded / divisor;
    let offset = folded - run * divisor;
    return select(offset, span - offset, (run & vec3u(1u)) == vec3u(1u));
}

/// Returns `coord` reflected once across the low edge of the grid of size
/// `dims`, then limited to the grid. This matches a sampler's
/// mirror-clamp-to-edge addressing on integer texel indices.
///
/// On each axis:
///
/// - components inside the grid stay unchanged;
/// - `-1` to `-dims` mirror back into the grid, repeating the edge texel: `-1`
///   gives zero, `-2` gives one, and `-dims` gives `dims - 1`;
/// - components below `-dims`, or at or beyond `dims`, become `dims - 1`.
///
/// WebGPU samplers have no mirror-clamp-to-edge mode, so this function is the
/// only way to get it in WebGPU. Use it for texture loads and for grids stored
/// in buffers.
///
/// Every component of `dims` must be positive. Supports every `i32` value in
/// `coord` and every positive `u32` value in `dims`, including sizes above the
/// `i32` range.
///
/// @family mirror_clamp_index
/// @variant type=vec2i
@must_use public fn mirror_clamp_index_2d(coord: vec2i, dims: vec2u) -> vec2u {
    // Indices `-1 - k` and `k` land on the same texel, so fold negative
    // components onto nonnegative ones. The complement gives `-1 - coord`
    // without negating the minimum `i32` value, which would overflow.
    let folded = bitcast<vec2u>(select(coord, ~coord, coord < vec2i(0i)));
    return min(folded, dims - vec2u(1u));
}

/// Returns `coord` reflected once across the low edge of the grid of size
/// `dims`, then limited to the grid. This matches a sampler's
/// mirror-clamp-to-edge addressing on integer texel indices.
///
/// On each axis:
///
/// - components inside the grid stay unchanged;
/// - `-1` to `-dims` mirror back into the grid, repeating the edge texel: `-1`
///   gives zero, `-2` gives one, and `-dims` gives `dims - 1`;
/// - components below `-dims`, or at or beyond `dims`, become `dims - 1`.
///
/// WebGPU samplers have no mirror-clamp-to-edge mode, so this function is the
/// only way to get it in WebGPU. Use it for texture loads and for grids stored
/// in buffers.
///
/// Every component of `dims` must be positive. Supports every `i32` value in
/// `coord` and every positive `u32` value in `dims`, including sizes above the
/// `i32` range.
///
/// @family mirror_clamp_index
/// @variant type=vec3i
@must_use public fn mirror_clamp_index_3d(coord: vec3i, dims: vec3u) -> vec3u {
    // Indices `-1 - k` and `k` land on the same texel, so fold negative
    // components onto nonnegative ones. The complement gives `-1 - coord`
    // without negating the minimum `i32` value, which would overflow.
    let folded = bitcast<vec3u>(select(coord, ~coord, coord < vec3i(0i)));
    return min(folded, dims - vec3u(1u));
}

/// Returned in every component by [`border_index_2d`] and [`border_index_3d`]
/// for a coordinate outside the grid: `0xffffffffu`. Never a component of a
/// coordinate inside the grid.
public const border_index_outside: u32 = 0xffffffffu;

/// Returns `coord` unchanged if it lies inside the grid of size `dims`, and
/// [`border_index_outside`] in every component otherwise. This matches a
/// sampler's clamp-to-border addressing on integer texel indices: a texel is
/// outside when any component is negative or at or beyond `dims`.
///
/// Checking the `x` component against `border_index_outside` is enough. When it
/// matches, use a border value and skip the load. Check before passing the
/// result to `dot` with strides: for an outside coordinate the products wrap
/// and can give a valid-looking array index.
///
/// Other libraries call this mode OpenCV `BORDER_CONSTANT`, NumPy and SciPy
/// `constant`, and Halide `constant_exterior`. OpenCV's `borderInterpolate`
/// returns `-1` for this mode, which has the same bits as
/// `border_index_outside`.
///
/// `textureLoad` applies no sampler addressing, so use this function to get
/// clamp-to-border for texture loads and for grids stored in buffers. When
/// loading from a mip level other than the base, pass that level's size,
/// `textureDimensions(t, level)`, as `dims`.
///
/// Every component of `dims` must be positive. Supports every `i32` value in
/// `coord` and every positive `u32` value in `dims`, including sizes above the
/// `i32` range.
///
/// @family border_index
/// @variant type=vec2i
@must_use public fn border_index_2d(coord: vec2i, dims: vec2u) -> vec2u {
    // Negative components need their own test: reinterpreted as unsigned they
    // can still fall below a `dims` component above the `i32` range.
    let unsigned_coord = bitcast<vec2u>(coord);
    let inside = all(coord >= vec2i(0i)) && all(unsigned_coord < dims);
    return select(vec2u(border_index_outside), unsigned_coord, inside);
}

/// Returns `coord` unchanged if it lies inside the grid of size `dims`, and
/// [`border_index_outside`] in every component otherwise. This matches a
/// sampler's clamp-to-border addressing on integer texel indices: a texel is
/// outside when any component is negative or at or beyond `dims`.
///
/// Checking the `x` component against `border_index_outside` is enough. When it
/// matches, use a border value and skip the load. Check before passing the
/// result to `dot` with strides: for an outside coordinate the products wrap
/// and can give a valid-looking array index.
///
/// Other libraries call this mode OpenCV `BORDER_CONSTANT`, NumPy and SciPy
/// `constant`, and Halide `constant_exterior`. OpenCV's `borderInterpolate`
/// returns `-1` for this mode, which has the same bits as
/// `border_index_outside`.
///
/// `textureLoad` applies no sampler addressing, so use this function to get
/// clamp-to-border for texture loads and for grids stored in buffers. When
/// loading from a mip level other than the base, pass that level's size,
/// `textureDimensions(t, level)`, as `dims`.
///
/// Every component of `dims` must be positive. Supports every `i32` value in
/// `coord` and every positive `u32` value in `dims`, including sizes above the
/// `i32` range.
///
/// @family border_index
/// @variant type=vec3i
@must_use public fn border_index_3d(coord: vec3i, dims: vec3u) -> vec3u {
    // Negative components need their own test: reinterpreted as unsigned they
    // can still fall below a `dims` component above the `i32` range.
    let unsigned_coord = bitcast<vec3u>(coord);
    let inside = all(coord >= vec3i(0i)) && all(unsigned_coord < dims);
    return select(vec3u(border_index_outside), unsigned_coord, inside);
}

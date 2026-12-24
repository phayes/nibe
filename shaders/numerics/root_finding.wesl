// Generated from src/shaders/numerics/root_finding.wesl.j2. Do not edit.
//! Finds where a function crosses zero between two points at which its signs
//! differ.
//!
//! You write the loop and evaluate the function, so it can be any expression.
//! [`root_bracket_start`] takes the two points, called a bracket. Each step then
//! asks [`root_bracket_next`] where to evaluate the function and gives the value
//! to [`root_bracket_narrow`], which keeps the part of the bracket that still
//! holds the crossing. [`root_bracket_best`] returns the answer.
//!
//! ```wesl
//! import nibe_gpu::numerics::root_finding::{root_bracket_best, root_bracket_narrow, root_bracket_next, root_bracket_start};
//!
//! // Returns the angle from 0 to 1 whose cosine is `slope` times the angle, for
//! // a `slope` of at least 1.
//! fn cosine_crossing(slope: f32) -> f32 {
//!     var bracket = root_bracket_start(0.0, 1.0, 1.0, cos(1.0) - slope);
//!     while (bracket.steps_left > 0u) {
//!         let x = root_bracket_next(bracket);
//!         bracket = root_bracket_narrow(bracket, x, cos(x) - slope * x);
//!     }
//!     return root_bracket_best(bracket);
//! }
//! ```
//!
//! For quadratic and cubic polynomials, use `nibe_gpu::math::polynomial`, which
//! needs no bracket and returns every root.
//!
//! ### Number of steps
//!
//! Each step costs one evaluation of the function. The search ends when no `f32`
//! value lies between the ends of the bracket, or when the function is exactly
//! zero.
//!
//! - **Typically**, a smooth function takes about 8 steps. In a CPU model of the
//!   `f32` arithmetic, 95% of 1500 smooth functions took 10 or fewer on [0, 1],
//!   and the same on [-1, 1].
//! - **Harder functions** take longer. Jumps and repeated roots took 13 to 26
//!   steps in the model. A root at 0, or one many orders of magnitude smaller
//!   than the bracket, can take nearly as many steps as the limit below.
//! - **At worst**, it takes 10 steps more than halving the number of `f32` values
//!   in the bracket each time: 33 steps for a bracket from 1 to 2, 40 from 0 to
//!   1, and 42 for any bracket.
//!
//! `steps_left` in [`RootBracket`] holds this limit, so the loop always ends.
//!
//! To spend fewer evaluations, stop after a fixed number of steps and take
//! [`root_bracket_best`]. In the same model, the median error on [0, 1] was about
//! 2e-3 after 4 steps and 7e-8 after 6, but 1 function in 20 was still off by
//! more than 6e-4 after 6. The width of the bracket is a poor guide to when to
//! stop, because one end can stay far away until the last steps.
//!
//! ### What it finds
//!
//! - **Several crossings:** it finds one of them.
//! - **A function that touches zero without crossing** has no change of sign, so
//!   it can't be bracketed.
//! - **A jump through zero**, as `1 / x` has at 0, is found like a crossing.
//!   Check that the value there is small if your function can jump.
//! - **Infinite values are not supported.** If your function can overflow, as
//!   `1 / x` does near 0, give a large finite value with the same sign instead,
//!   such as `1e18` or `-1e18`. The search still ends within its limit.
//! - **Rounding:** the result is where the values you computed change sign. Near
//!   a repeated root those values can round to zero, or to the wrong sign, some
//!   distance from the exact root.

// The steps follow Chandrupatla's method: inverse quadratic interpolation where
// the last three points show it is reliable, and the midpoint otherwise. Every
// proposal is then clamped so that the bracket can still shrink to neighbouring
// values within `steps_left`, as in the projection of the ITP method.
//
// The clamp works on positions: consecutive integers for consecutive `f32`
// values. Halving a range of positions reaches neighbouring values in at most 32
// steps, whatever the magnitudes. Being integer arithmetic, it also holds when
// fast math or rounding spoils the interpolation.

// Steps allowed beyond halving. Most positions between 0 and 1 belong to tiny
// values, so a bracket that reaches 0 loses few positions until its ends have the
// root's sign and rough size. With only 4 extra steps, that used up the allowance
// and the clamp then forced plain halving to the end. More than 10 only delays
// the worst case.
const extra_steps = 10u;

/// A search for a zero crossing between two points.
///
/// Create one with [`root_bracket_start`].
public struct RootBracket {
    /// Lower end of the bracket.
    lo: f32,

    /// Upper end of the bracket.
    hi: f32,

    /// The function's value at `lo`.
    f_lo: f32,

    /// The function's value at `hi`.
    f_hi: f32,

    /// The end that the last step replaced. Before the first step, `lo`.
    replaced: f32,

    /// The function's value at `replaced`.
    f_replaced: f32,

    /// The most steps the search can still take. It is 0 when the search is over.
    steps_left: u32,
}

// Returns the position of `x` among the `f32` values in ascending order, with 0
// at position 0. Subnormals share the position of 0, as the GPU may flush them.
fn position_of(x: f32) -> i32 {
    let bits = bitcast<u32>(x);
    let magnitude = max(bits & 0x7fffffffu, 0x7fffffu) - 0x7fffffu;
    return select(i32(magnitude), -i32(magnitude), (bits >> 31u) != 0u);
}

// Returns the value at `position`, the inverse of `position_of`.
fn value_at(position: i32) -> f32 {
    let magnitude = abs(position);
    let bits = select(bitcast<u32>(magnitude) + 0x7fffffu, 0u, magnitude == 0i);
    return bitcast<f32>(bits | (bitcast<u32>(position) & 0x80000000u));
}

// Returns how many positions `hi` is above `lo`. The difference can exceed the
// `i32` range but always fits a `u32`.
fn positions_between(lo: f32, hi: f32) -> u32 {
    return bitcast<u32>(position_of(hi)) - bitcast<u32>(position_of(lo));
}

/// Starts a search between the points `a` and `b`, where the function's values
/// are `f_a` and `f_b`.
///
/// `a` and `b` can be in either order. `f_a` and `f_b` should have opposite
/// signs, or one of them can be zero. The search is over at once, with
/// `steps_left` at 0, when:
///
/// - **An end is a root.** Both ends of the bracket become that point. If both
///   are roots, the smaller is used.
/// - **The signs are equal.** No crossing is known to lie between the points.
///   [`root_bracket_crosses`] returns `false`, and [`root_bracket_best`] returns
///   the end whose value is closer to zero.
/// - **No `f32` value lies between the points.**
///
/// Requires finite points and values.
@must_use public fn root_bracket_start(a: f32, b: f32, f_a: f32, f_b: f32) -> RootBracket {
    // Put the ends in ascending order.
    let ordered = a <= b;
    var ends = select(vec2f(b, a), vec2f(a, b), ordered);
    var values = select(vec2f(f_b, f_a), vec2f(f_a, f_b), ordered);

    // Collapse onto an end that is a root.
    if values.x == 0.0 {
        ends.y = ends.x;
        values.y = 0.0;
    } else if values.y == 0.0 {
        ends.x = ends.y;
        values.x = 0.0;
    }

    // Halving `n` positions takes the ceiling of log2(n) steps to reach one.
    let count = positions_between(ends.x, ends.y);
    let searching = count > 1u && (values.x < 0.0) != (values.y < 0.0);
    let halvings = 32u - countLeadingZeros(max(count, 1u) - 1u);
    return RootBracket(
            ends.x,
            ends.y,
            values.x,
            values.y,
            ends.x,
            values.x,
            select(0u, halvings + extra_steps, searching),
        );
}

/// Returns the next point at which to evaluate the function.
///
/// The point lies strictly between `bracket.lo` and `bracket.hi`. Pass it to
/// [`root_bracket_narrow`] with the function's value there.
///
/// Requires `bracket.steps_left` above 0.
@must_use public fn root_bracket_next(bracket: RootBracket) -> f32 {
    // Name the points as interpolation needs them: `x.x` is the newest end, `x.y`
    // the other end, and `x.z` the end that the newest one replaced, which lies
    // just beyond it.
    let newest_is_lo = bracket.replaced <= bracket.lo;
    let x = vec3f(
            select(bracket.hi, bracket.lo, newest_is_lo),
            select(bracket.lo, bracket.hi, newest_is_lo),
            bracket.replaced,
        );
    let f = vec3f(
            select(bracket.f_hi, bracket.f_lo, newest_is_lo),
            select(bracket.f_lo, bracket.f_hi, newest_is_lo),
            bracket.f_replaced,
        );
    let span = x.y - x.x;

    // Interpolate only where the three points allow a monotone fit. Otherwise,
    // and before the first step, use the midpoint. `t` runs from the newest end
    // to the other.
    let along = (x.x - x.y) / (x.z - x.y);
    let height = (f.x - f.y) / (f.z - f.y);
    var t = 0.5;
    if height * height < along && (1.0 - height) * (1.0 - height) < 1.0 - along {
        t = (f.x / (f.y - f.x)) * (f.z / (f.y - f.z))
            + ((x.z - x.x) / span) * ((f.x / (f.z - f.x)) * (f.y / (f.z - f.y)));
    }
    let estimate = x.x + clamp(t, 0.0, 1.0) * span;

    // Step one value past the estimate, toward the middle. Once the estimate has
    // converged, this lands beyond the crossing and brings in the far end.
    let middle = x.x + 0.5 * span;
    let proposal = position_of(estimate) + select(-1i, 1i, middle > estimate);

    // Whichever side is kept, it must be no wider than the remaining steps can
    // halve down to one position.
    let count = positions_between(bracket.lo, bracket.hi);
    let halvings = max(bracket.steps_left, 1u) - 1u;
    let budget = select(count, 1u << (halvings & 31u), halvings < 32u);
    let widest = min(max(budget, count - count / 2u), count - 1u);
    let start = bitcast<u32>(position_of(bracket.lo));
    let lowest = bitcast<i32>(start + (count - widest));
    let highest = bitcast<i32>(start + widest);
    return value_at(clamp(proposal, lowest, highest));
}

/// Returns `bracket` narrowed by the function's value `f_x` at `x`.
///
/// `x` replaces the end whose value has the same sign as `f_x`, so the crossing
/// stays inside. When `f_x` is zero, both ends become `x` and the search is over.
///
/// `x` is normally the result of [`root_bracket_next`]. Another point is allowed
/// if it lies strictly between `bracket.lo` and `bracket.hi`, but it uses up a
/// step, and the search can then run out of steps before the ends meet.
///
/// Requires `bracket.steps_left` above 0 and a finite `f_x`. If the function
/// overflows at `x`, pass a large finite value with the same sign.
@must_use public fn root_bracket_narrow(bracket: RootBracket, x: f32, f_x: f32) -> RootBracket {
    var next = bracket;
    let replaces_lo = (f_x < 0.0) == (bracket.f_lo < 0.0);

    // Remember the end being replaced, then move it to `x`.
    next.replaced = select(bracket.hi, bracket.lo, replaces_lo);
    next.f_replaced = select(bracket.f_hi, bracket.f_lo, replaces_lo);
    if replaces_lo || f_x == 0.0 {
        next.lo = x;
        next.f_lo = f_x;
    }
    if !replaces_lo || f_x == 0.0 {
        next.hi = x;
        next.f_hi = f_x;
    }

    // Finish when no value is left between the ends.
    let searching = positions_between(next.lo, next.hi) > 1u;
    next.steps_left = select(0u, max(bracket.steps_left, 1u) - 1u, searching);
    return next;
}

/// Returns the best estimate of the crossing so far: the end of `bracket` whose
/// value is closer to zero.
///
/// After a finished search, the exact crossing of the values you computed is
/// this point, or lies between it and the neighbouring `f32` value.
///
/// If [`root_bracket_crosses`] is `false`, the result is one of the points you
/// started from and need not be near a root.
@must_use public fn root_bracket_best(bracket: RootBracket) -> f32 {
    return select(bracket.hi, bracket.lo, abs(bracket.f_lo) <= abs(bracket.f_hi));
}

/// Returns `true` if `bracket` holds a change of sign or a root.
///
/// It is `false` only when the values given to [`root_bracket_start`] had equal
/// signs. Narrowing never changes it.
@must_use public fn root_bracket_crosses(bracket: RootBracket) -> bool {
    return bracket.f_lo == 0.0 || bracket.f_hi == 0.0
        || (bracket.f_lo < 0.0) != (bracket.f_hi < 0.0);
}

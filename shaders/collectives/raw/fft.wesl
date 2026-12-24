// Generated from src/shaders/collectives/raw/fft.wesl.j2. Do not edit.
//! Run forward and inverse Fourier transforms using a region of workgroup
//! memory you provide. You can reuse the same region for both calls when
//! filtering a block of samples.
//!
//! For real samples, [`real_fft`] and [`inverse_real_fft`] need half as much
//! memory as the complex transforms of the same number of samples.
//!
//! For automatic scratch allocation and an example of how to load the
//! samples, see [`collectives::fft`](collectives.md#module-collectivesfft).

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import workgroup::scratch::SCRATCH_SIZE;
import workgroup::arena::Allocation;
import nibe_gpu::bits::power_of_two::is_power_of_two_u32;
import nibe_gpu::math::complex::{
    complex_conj_mat4x2f,
    complex_conj_vec2f,
    complex_mul_mat4x2f,
    complex_mul_vec2f,
    complex_root_of_unity_pow2,
    complex_scale_mat4x2f
};

/// Returns this lane's four frequency components for `points` complex
/// samples. The forward transform uses a negative exponent and leaves
/// the result unscaled.
///
/// For the input and output order and expected accuracy, see the
/// [forward transform](nibe_gpu::collectives::fft::fft).
///
/// Compute stage only. Every lane must call in uniform control flow with
/// the entry point's `ctx` unchanged and the same `pool`, `region` and `points`.
/// The compiler must recognize `points` as
/// [uniform](https://www.w3.org/TR/WGSL/#uniformity) across the workgroup.
/// Use a constant, override or uniform buffer value.
///
/// Choose a power of two from 4 to `4 * WORKGROUP_SIZE` for `points`.
/// Each group of `points / 4` consecutive lanes transforms one block.
/// Leftover lanes return zeros. Invalid sizes return zeros in every lane.
/// Invalid sizes and 4-point transforms leave `pool` untouched.
///
/// For larger valid sizes, reserve an exclusive region inside `pool`.
/// Count `region.first` and `region.length` in `u32` words. Allow 4 words
/// per lane in a complete block. A region of `4 * WORKGROUP_SIZE` words
/// always suffices. The call overwrites only the required words starting
/// at `region.first`. It does not check the region's length.
///
/// You own the region throughout. The call neither allocates nor releases
/// it. When the transform uses the region, a final barrier makes it safe
/// to reuse the words as soon as the call returns.
public fn fft(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    values: mat4x2f,
    points: u32,
    ctx: WorkgroupContext,
) -> mat4x2f {
    if !(is_power_of_two_u32(points) && points >= 4u && points <= 4u * WORKGROUP_SIZE) {
        return mat4x2f();
    }
    if points > 4u {
        workgroupBarrier();
    }
    return transform(pool, region.first, values, points, false, ctx);
}

/// Returns this lane's four samples reconstructed from `points` complex
/// frequency components. The inverse uses a positive exponent and divides
/// by `points` to undo [`fft`].
///
/// For the input and output order and expected accuracy, see the
/// [inverse transform](nibe_gpu::collectives::fft::inverse_fft).
///
/// Compute stage only. Every lane must call in uniform control flow with
/// the entry point's `ctx` unchanged and the same `pool`, `region` and `points`.
/// The compiler must recognize `points` as
/// [uniform](https://www.w3.org/TR/WGSL/#uniformity) across the workgroup.
/// Use a constant, override or uniform buffer value.
///
/// Choose a power of two from 4 to `4 * WORKGROUP_SIZE` for `points`.
/// Each group of `points / 4` consecutive lanes transforms one block.
/// Leftover lanes return zeros. Invalid sizes return zeros in every lane.
/// Invalid sizes and 4-point transforms leave `pool` untouched.
///
/// For larger valid sizes, reserve an exclusive region inside `pool`.
/// Count `region.first` and `region.length` in `u32` words. Allow 4 words
/// per lane in a complete block. A region of `4 * WORKGROUP_SIZE` words
/// always suffices. The call overwrites only the required words starting
/// at `region.first`. It does not check the region's length.
///
/// You own the region throughout. The call neither allocates nor releases
/// it. When the transform uses the region, a final barrier makes it safe
/// to reuse the words as soon as the call returns.
public fn inverse_fft(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    values: mat4x2f,
    points: u32,
    ctx: WorkgroupContext,
) -> mat4x2f {
    if !(is_power_of_two_u32(points) && points >= 4u && points <= 4u * WORKGROUP_SIZE) {
        return mat4x2f();
    }
    if points > 4u {
        workgroupBarrier();
    }
    return transform(pool, region.first, values, points, true, ctx) * recip_pow2(points);
}

/// Returns this lane's part of the packed spectrum of `points` real
/// samples. The forward transform uses a negative exponent and leaves
/// the result unscaled.
///
/// For the input order, the packed format and expected accuracy, see the
/// [forward transform](nibe_gpu::collectives::fft::real_fft). Multiply
/// two packed spectra with [`real_fft_mul`](nibe_gpu::collectives::fft::real_fft_mul)
/// or [`real_fft_mul_conj`](nibe_gpu::collectives::fft::real_fft_mul_conj).
///
/// Compute stage only. Every lane must call in uniform control flow with
/// the entry point's `ctx` unchanged and the same `pool`, `region` and `points`.
/// The compiler must recognize `points` as
/// [uniform](https://www.w3.org/TR/WGSL/#uniformity) across the workgroup.
/// Use a constant, override or uniform buffer value.
///
/// Choose a power of two from 8 to `8 * WORKGROUP_SIZE` for `points`.
/// Each group of `points / 8` consecutive lanes transforms one block.
/// Leftover lanes return zeros. Invalid sizes return zeros in every lane.
/// Invalid sizes and 8-point transforms leave `pool` untouched.
///
/// For larger valid sizes, reserve an exclusive region inside `pool`.
/// Count `region.first` and `region.length` in `u32` words. Allow 4 words
/// per lane in a complete block. A region of `4 * WORKGROUP_SIZE` words
/// always suffices. The call overwrites only the required words starting
/// at `region.first`. It does not check the region's length.
///
/// You own the region throughout. The call neither allocates nor releases
/// it. When the transform uses the region, a final barrier makes it safe
/// to reuse the words as soon as the call returns.
public fn real_fft(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    values: mat4x2f,
    points: u32,
    ctx: WorkgroupContext,
) -> mat4x2f {
    if !(is_power_of_two_u32(points) && points >= 8u && points <= 8u * WORKGROUP_SIZE) {
        return mat4x2f();
    }

    // Treat each pair of samples as one complex number, then separate the
    // spectra of the even and odd samples to build the full spectrum.
    let pairs = points >> 1u;
    if pairs > 4u {
        workgroupBarrier();
    }
    let paired = transform(pool, region.first, values, pairs, false, ctx);
    return convert_spectrum(pool, region.first, paired, pairs, false, ctx);
}

/// Returns this lane's eight real samples reconstructed from the packed
/// spectrum of `points` real samples. The inverse uses a positive exponent
/// and divides by `points` to undo [`real_fft`].
///
/// For the packed format, the output order and expected accuracy, see the
/// [inverse transform](nibe_gpu::collectives::fft::inverse_real_fft).
///
/// Compute stage only. Every lane must call in uniform control flow with
/// the entry point's `ctx` unchanged and the same `pool`, `region` and `points`.
/// The compiler must recognize `points` as
/// [uniform](https://www.w3.org/TR/WGSL/#uniformity) across the workgroup.
/// Use a constant, override or uniform buffer value.
///
/// Choose a power of two from 8 to `8 * WORKGROUP_SIZE` for `points`.
/// Each group of `points / 8` consecutive lanes transforms one block.
/// Leftover lanes return zeros. Invalid sizes return zeros in every lane.
/// Invalid sizes and 8-point transforms leave `pool` untouched.
///
/// For larger valid sizes, reserve an exclusive region inside `pool`.
/// Count `region.first` and `region.length` in `u32` words. Allow 4 words
/// per lane in a complete block. A region of `4 * WORKGROUP_SIZE` words
/// always suffices. The call overwrites only the required words starting
/// at `region.first`. It does not check the region's length.
///
/// You own the region throughout. The call neither allocates nor releases
/// it. When the transform uses the region, a final barrier makes it safe
/// to reuse the words as soon as the call returns.
public fn inverse_real_fft(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    values: mat4x2f,
    points: u32,
    ctx: WorkgroupContext,
) -> mat4x2f {
    if !(is_power_of_two_u32(points) && points >= 8u && points <= 8u * WORKGROUP_SIZE) {
        return mat4x2f();
    }

    // Undo the two steps of the forward transform in reverse order.
    let pairs = points >> 1u;
    if pairs > 4u {
        workgroupBarrier();
    }
    let paired = convert_spectrum(pool, region.first, values, pairs, true, ctx);
    return transform(pool, region.first, paired, pairs, true, ctx) * recip_pow2(pairs);
}

// Returns the exact reciprocal of a power of two by setting the exponent.
fn recip_pow2(value: u32) -> f32 {
    return bitcast<f32>((127u - countTrailingZeros(value)) << 23u);
}

// Computes an unscaled transform in either direction. Each Stockham pass
// combines four shorter transforms into one. Each lane already holds the
// four inputs it needs, spaced a quarter of a block apart. Between passes,
// lanes exchange results to restore that spacing for the next pass.
//
// The caller must check that `points` is a valid size. If it is above 4, the
// caller must also finish earlier accesses to the region with a barrier.
//
// Only the uniform size determines how many times lanes reach a barrier.
fn transform(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    first: u32,
    values: mat4x2f,
    points: u32,
    inverse: bool,
    ctx: WorkgroupContext,
) -> mat4x2f {
    require_workgroup_config();

    // Number lanes from zero within each group of `span` lanes. Leftover
    // lanes join every barrier but skip all reads and writes to the pool.
    let span = points >> 2u;
    let lane = ctx.index & (span - 1u);
    let busy = ctx.index < (WORKGROUP_SIZE & ~(span - 1u));
    let base = first + 4u * (ctx.index - lane);
    let log2_points = countTrailingZeros(points);

    var x = values;
    var log2_done = 0u;

    // If the exponent is odd, start with pairs so the remaining passes
    // can combine groups of four. Each lane handles two pairs.
    if (log2_points & 1u) == 1u {
        x = mat4x2f(x[0] + x[2], x[0] - x[2], x[1] + x[3], x[1] - x[3]);
        let slots = 2u * lane + vec4u(0u, 1u, 2u * span, 2u * span + 1u);
        x = exchange(pool, base, x, slots, lane, span, busy);
        log2_done = 1u;
    }

    while log2_done < log2_points {
        // Rotate the inputs to account for their positions in the longer block.
        let done = 1u << log2_done;
        let place = lane & (done - 1u);
        if log2_done > 0u {
            let root = complex_root_of_unity_pow2(place, log2_done + 2u);
            let w1 = select(complex_conj_vec2f(root), root, inverse);
            let w2 = complex_mul_vec2f(w1, w1);
            let w3 = complex_mul_vec2f(w2, w1);
            x = complex_mul_mat4x2f(x, mat4x2f(vec2f(1.0, 0.0), w1, w2, w3));
        }
        x = butterfly(x, inverse);

        // Only intermediate passes need an exchange. The last pass already
        // puts each output in its final column.
        log2_done += 2u;
        if log2_done < log2_points {
            let slots = 4u * (lane - place) + place + done * vec4u(0u, 1u, 2u, 3u);
            x = exchange(pool, base, x, slots, lane, span, busy);
        }
    }

    // Leftover lanes receive zeros at every exchange.
    return x;
}

// Converts between two spectra of `2 * pairs` real samples. One is the
// complex transform Z of the samples taken in pairs, with even samples as
// real parts and odd samples as imaginary parts. The other is the packed
// spectrum X. The forward direction turns Z into X.
//
// The spectra of the even and odd samples are both mirrored, so Z at
// frequencies f and `pairs - f` is enough to separate them:
//
//     even = (Z[f] + conj(Z[pairs - f])) / 2
//     odd = (Z[f] - conj(Z[pairs - f])) / 2i
//     X[f] = even + exp(-πif / pairs) * odd
//
// Solving for Z gives the same formula with X on the right and the factor
// on the difference conjugated.
//
// If `pairs` is above 4, the caller must finish earlier accesses to the
// region with a barrier first.
fn convert_spectrum(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    first: u32,
    values: mat4x2f,
    pairs: u32,
    inverse: bool,
    ctx: WorkgroupContext,
) -> mat4x2f {
    let span = pairs >> 2u;
    let lane = ctx.index & (span - 1u);
    let busy = ctx.index < (WORKGROUP_SIZE & ~(span - 1u));
    let base = first + 4u * (ctx.index - lane);

    // Send each element to the slot of its mirror image. Element 0 is its
    // own mirror image. With four pairs, one lane already holds them all.
    var mirrored = mat4x2f(values[0], values[3], values[2], values[1]);
    if pairs > 4u {
        let elements = lane + span * vec4u(0u, 1u, 2u, 3u);
        let slots = (pairs - elements) & vec4u(pairs - 1u);
        mirrored = exchange(pool, base, values, slots, lane, span, busy);
    }
    mirrored = complex_conj_mat4x2f(mirrored);

    // The factor for column k is i * exp(πif / pairs), or its conjugate for
    // the forward direction. Columns are an eighth of a turn apart.
    const diagonal = 0.7071067811865476;
    const eighths = mat4x2f(
            vec2f(0.0, 1.0),
            vec2f(-diagonal, diagonal),
            vec2f(-1.0, 0.0),
            vec2f(-diagonal, -diagonal),
        );
    let root = complex_root_of_unity_pow2(lane, countTrailingZeros(pairs) + 1u);
    var factor = complex_scale_mat4x2f(eighths, root);
    if !inverse {
        factor = complex_conj_mat4x2f(factor);
    }
    let turned = complex_mul_mat4x2f(values - mirrored, factor);
    var result = 0.5 * (values + mirrored + turned);

    // Element 0 packs two real values: the sum and difference of the parts
    // of Z[0]. The same step undoes it, apart from a factor of two.
    if lane == 0u {
        let ends = vec2f(values[0].x + values[0].y, values[0].x - values[0].y);
        result[0] = select(ends, 0.5 * ends, inverse);
    }
    return result;
}

// Combines the four columns of `x` into an unscaled 4-point transform.
fn butterfly(x: mat4x2f, inverse: bool) -> mat4x2f {
    let even_sum = x[0] + x[2];
    let even_difference = x[0] - x[2];
    let odd_sum = x[1] + x[3];
    let odd_difference = x[1] - x[3];

    // Rotate the odd difference by a quarter turn clockwise for the
    // forward transform and counterclockwise for the inverse.
    let forward = vec2f(odd_difference.y, -odd_difference.x);
    let turned = select(forward, -forward, inverse);
    return mat4x2f(
            even_sum + odd_sum,
            even_difference + turned,
            even_sum - odd_sum,
            even_difference - turned,
        );
}

// Writes column `k` to `slots[k]` within the block, then reads column `k`
// from `lane + k * span` for the next pass. Leftover lanes return zeros.
//
// The caller must finish earlier accesses before the exchange. A barrier
// after each read phase lets the imaginary parts reuse the real parts'
// words and leaves the region ready for reuse on return.
fn exchange(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    base: u32,
    values: mat4x2f,
    slots: vec4u,
    lane: u32,
    span: u32,
    busy: bool,
) -> mat4x2f {
    let parts = transpose(values);
    let sources = lane + span * vec4u(0u, 1u, 2u, 3u);

    if busy {
        let words = bitcast<vec4u>(parts[0]);

        (*pool)[base + slots.x] = words.x;

        (*pool)[base + slots.y] = words.y;

        (*pool)[base + slots.z] = words.z;

        (*pool)[base + slots.w] = words.w;
    }
    workgroupBarrier();
    var real = vec4u();
    if busy {
        real = vec4u(
                (*pool)[base + sources.x],
                (*pool)[base + sources.y],
                (*pool)[base + sources.z],
                (*pool)[base + sources.w],
            );
    }
    workgroupBarrier();

    if busy {
        let words = bitcast<vec4u>(parts[1]);

        (*pool)[base + slots.x] = words.x;

        (*pool)[base + slots.y] = words.y;

        (*pool)[base + slots.z] = words.z;

        (*pool)[base + slots.w] = words.w;
    }
    workgroupBarrier();
    var imaginary = vec4u();
    if busy {
        imaginary = vec4u(
                (*pool)[base + sources.x],
                (*pool)[base + sources.y],
                (*pool)[base + sources.z],
                (*pool)[base + sources.w],
            );
    }
    workgroupBarrier();

    return transpose(mat2x4f(bitcast<vec4f>(real), bitcast<vec4f>(imaginary)));
}

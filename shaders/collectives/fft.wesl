// Generated from src/shaders/collectives/fft.wesl.j2. Do not edit.
//! Use a [fast Fourier transform](https://en.wikipedia.org/wiki/Fast_Fourier_transform)
//! to find the frequencies in a block of samples. [`fft`] gives the strength
//! and phase of each frequency as a complex number. [`inverse_fft`] turns
//! these numbers back into samples. Both run within one workgroup.
//!
//! Each lane passes four complex numbers as the columns of a `mat4x2f`.
//! Each column is a `vec2f` with the real part first and the imaginary part
//! second, as in [`math::complex`](math.md#module-mathcomplex). For real
//! samples, use [`real_fft`], which needs half the memory.
//!
//! Use [`fft_index`] to load and store each column. The column that holds
//! sample 6 before [`fft`] holds frequency 6 afterwards. This example filters
//! one block per workgroup by multiplying each frequency by the filter's
//! response before transforming back.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! import workgroup::context::{WorkgroupContext, require_power_of_two_workgroup};
//! import nibe_gpu::collectives::fft::{fft, fft_index, inverse_fft};
//! import nibe_gpu::math::complex::complex_mul_vec2f;
//!
//! @group(0) @binding(0) var<storage, read> samples: array<vec2f>;
//! @group(0) @binding(1) var<storage, read> response: array<vec2f>;
//! @group(0) @binding(2) var<storage, read_write> output: array<vec2f>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn filter_blocks(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
//!     require_power_of_two_workgroup();
//!     let points = 4u * WORKGROUP_SIZE;
//!     let first = id.x * points;
//!     var x: mat4x2f;
//!     for (var k = 0u; k < 4u; k++) {
//!         x[k] = samples[first + fft_index(k, points, ctx)];
//!     }
//!     x = fft(x, points, ctx);
//!     for (var k = 0u; k < 4u; k++) {
//!         x[k] = complex_mul_vec2f(x[k], response[fft_index(k, points, ctx)]);
//!     }
//!     x = inverse_fft(x, points, ctx);
//!     for (var k = 0u; k < 4u; k++) {
//!         output[first + fft_index(k, points, ctx)] = x[k];
//!     }
//! }
//! ```
//!
//! ### Transform sizes
//!
//! Choose a power of two from 4 to `4 * WORKGROUP_SIZE` for `points`.
//! Each group of `points / 4` consecutive lanes runs an independent
//! transform. With 256 lanes, choose 1024 points for one transform or
//! 256 points for four.
//!
//! The example uses every lane. If too few lanes remain for a complete
//! transform, those lanes still call both transforms and receive zeros.
//! In those lanes [`fft_index`] returns [`FFT_NO_INDEX`]. Check for this
//! value before adding an offset. Otherwise the sum can wrap around to
//! a valid buffer index.
//!
//! ### Real samples
//!
//! [`real_fft`] and [`inverse_real_fft`] transform samples without an
//! imaginary part. Each lane holds eight samples, so a block can have up to
//! `8 * WORKGROUP_SIZE` of them.
//!
//! The spectrum of `points` real samples is mirrored: frequency `points - f`
//! is the complex conjugate of frequency `f`. The result therefore stores only
//! `points / 2` complex numbers. This packed spectrum takes the same space as
//! the samples:
//!
//! - Element 0 holds two real numbers. The first is frequency 0, the sum of
//!   the samples. The second is frequency `points / 2`, the highest one.
//! - Element `f`, from 1 to `points / 2 - 1`, holds frequency `f` as a
//!   complex number.
//!
//! Multiply two packed spectra with [`real_fft_mul`]. An ordinary complex
//! product would mix the two numbers in element 0. This example filters one
//! block of real samples per workgroup.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! import workgroup::context::{WorkgroupContext, require_power_of_two_workgroup};
//! import nibe_gpu::collectives::fft::{inverse_real_fft, real_fft, real_fft_index, real_fft_mul};
//!
//! // Each element of `samples` and `output` holds two consecutive samples.
//! @group(0) @binding(0) var<storage, read> samples: array<vec2f>;
//! @group(0) @binding(1) var<storage, read> response: array<vec2f>;
//! @group(0) @binding(2) var<storage, read_write> output: array<vec2f>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn filter_real_blocks(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
//!     require_power_of_two_workgroup();
//!     let points = 8u * WORKGROUP_SIZE;
//!     let first = id.x * (points / 2u);
//!     var x: mat4x2f;
//!     var h: mat4x2f;
//!     for (var k = 0u; k < 4u; k++) {
//!         let i = real_fft_index(k, points, ctx);
//!         x[k] = samples[first + i];
//!         h[k] = response[i];
//!     }
//!     x = real_fft(x, points, ctx);
//!     x = real_fft_mul(x, h, points, ctx);
//!     x = inverse_real_fft(x, points, ctx);
//!     for (var k = 0u; k < 4u; k++) {
//!         output[first + real_fft_index(k, points, ctx)] = x[k];
//!     }
//! }
//! ```
//!
//! Here `response` is a packed spectrum too. Get one by applying [`real_fft`]
//! to the filter's samples, padded with zeros to `points`.
//!
//! To add up the power in a packed spectrum, count the squared magnitude of
//! elements 1 and up twice, because each also stands for its mirror image.
//! Count the squares of the two numbers in element 0 once each. The total is
//! `points` times the sum of the squared samples.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import workgroup::arena::{Allocation, allocation_ok};
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::bits::power_of_two::is_power_of_two_u32;
import nibe_gpu::collectives::raw::fft::{
    fft as raw_fft,
    inverse_fft as raw_inverse_fft,
    inverse_real_fft as raw_inverse_real_fft,
    real_fft as raw_real_fft
};
import nibe_gpu::math::complex::{complex_conj_mat4x2f, complex_mul_mat4x2f};

/// Marks a column with no element. Check the result of [`fft_index`] or
/// [`real_fft_index`] for this value before adding an offset or accessing
/// a buffer.
public const FFT_NO_INDEX: u32 = 0xffffffffu;

/// Returns the zero-based index of column `k` in this workgroup's input
/// or output. Pass a column from 0 to 3 and the same `points` as for [`fft`].
///
/// The index includes the start of the transform. Transform `t` starts at
/// `t * points`. Within it, consecutive lanes hold consecutive elements
/// of each column. Columns in one lane are `points / 4` elements apart.
///
/// Returns [`FFT_NO_INDEX`] for a leftover lane, a column above 3 or an
/// invalid transform size. Check for it before adding an offset or taking
/// the remainder.
///
/// For a valid index, `index % points` gives the sample number before [`fft`]
/// and the frequency number afterwards. Frequency `f` represents `f` cycles
/// per block up to `points / 2`. Above that, it represents `f - points` cycles.
///
/// Compute stage only. Each lane can call this independently. Pass the
/// entry point's `ctx` unchanged.
@must_use public fn fft_index(k: u32, points: u32, ctx: WorkgroupContext) -> u32 {
    require_workgroup_config();
    if k > 3u || !(is_power_of_two_u32(points) && points >= 4u && points <= 4u * WORKGROUP_SIZE) {
        return FFT_NO_INDEX;
    }
    let span = points >> 2u;
    if ctx.index >= (WORKGROUP_SIZE & ~(span - 1u)) {
        return FFT_NO_INDEX;
    }
    let lane = ctx.index & (span - 1u);
    return 4u * (ctx.index - lane) + lane + k * span;
}

/// Returns the zero-based index of column `k` in this workgroup's input
/// or output for [`real_fft`] and [`inverse_real_fft`]. Pass a column from
/// 0 to 3 and the same `points` as for the transform.
///
/// The index `i` counts `vec2f` elements, `points / 2` per transform:
///
/// - As samples, element `i` holds samples `2 * i` and `2 * i + 1`.
/// - As a packed spectrum, `i % (points / 2)` is the frequency number.
///   Element 0 also holds frequency `points / 2`, as [`real_fft`] describes.
///
/// The index includes the start of the transform. Transform `t` starts at
/// element `t * points / 2`. Within it, consecutive lanes hold consecutive
/// elements of each column. Columns in one lane are `points / 8` elements
/// apart.
///
/// Returns [`FFT_NO_INDEX`] for a leftover lane, a column above 3 or an
/// invalid transform size. Check for it before you multiply, add an offset
/// or take the remainder.
///
/// Compute stage only. Each lane can call this independently. Pass the
/// entry point's `ctx` unchanged.
@must_use public fn real_fft_index(k: u32, points: u32, ctx: WorkgroupContext) -> u32 {
    if !(is_power_of_two_u32(points) && points >= 8u && points <= 8u * WORKGROUP_SIZE) {
        return FFT_NO_INDEX;
    }
    return fft_index(k, points >> 1u, ctx);
}

/// Returns this lane's part of the product of two packed spectra from
/// [`real_fft`]. Pass this lane's columns of each and the `points` of the
/// transform.
///
/// Element 0 holds two real numbers, for frequencies 0 and `points / 2`, and
/// these are multiplied separately. The other elements are multiplied as
/// complex numbers.
///
/// Multiplying two spectra filters one block with the other. Passing the
/// product to [`inverse_real_fft`] gives the circular convolution of the two
/// blocks of samples. To correlate them instead, use [`real_fft_mul_conj`].
///
/// Leftover lanes and invalid sizes return zeros. Compute stage only. Each
/// lane can call this independently. Pass the entry point's `ctx` unchanged.
@must_use
public fn real_fft_mul(a: mat4x2f, b: mat4x2f, points: u32, ctx: WorkgroupContext) -> mat4x2f {
    return with_real_ends(complex_mul_mat4x2f(a, b), a[0] * b[0], points, ctx);
}

/// Returns this lane's part of the product of packed spectrum `a` and the
/// complex conjugate of packed spectrum `b`. Use it to find how far one block
/// of samples is shifted from another. Pass this lane's columns of two results
/// from [`real_fft`] and the `points` of the transform.
///
/// Passing the product to [`inverse_real_fft`] gives the circular correlation
/// of the samples behind `a` and `b`. For $`N`$ samples, result $`d`$ is
///
/// ```math
/// r_d = \sum_{s=0}^{N-1} a_{(s + d) \bmod N} \, b_s
/// ```
///
/// If `a` is a copy of `b` delayed by `d` samples, the largest result is at
/// index `d`. Swapping `a` and `b` puts it at `points - d`.
///
/// Element 0 holds two real numbers, for frequencies 0 and `points / 2`, and
/// these are multiplied separately without a change of sign.
///
/// Leftover lanes and invalid sizes return zeros. Compute stage only. Each
/// lane can call this independently. Pass the entry point's `ctx` unchanged.
@must_use
public fn real_fft_mul_conj(a: mat4x2f, b: mat4x2f, points: u32, ctx: WorkgroupContext) -> mat4x2f {
    return with_real_ends(
            complex_mul_mat4x2f(a, complex_conj_mat4x2f(b)),
            a[0] * b[0],
            points,
            ctx,
        );
}

// Returns `product` with `ends` in place of packed element 0, in the lane
// that holds it. Lanes without a block return zeros.
fn with_real_ends(product: mat4x2f, ends: vec2f, points: u32, ctx: WorkgroupContext) -> mat4x2f {
    let index = real_fft_index(0u, points, ctx);
    if index == FFT_NO_INDEX {
        return mat4x2f();
    }
    var result = product;
    if index % (points >> 1u) == 0u {
        result[0] = ends;
    }
    return result;
}

/// Returns this lane's four frequency components for a block of `points`
/// complex samples. For $`N`$ samples, frequency $`f`$ is
///
/// ```math
/// X_f = \sum_{s=0}^{N-1} x_s \, e^{-2\pi i f s / N}
/// ```
///
/// The forward transform uses a negative exponent and leaves the result
/// unscaled. Frequency 0 is the sum of the samples. Use [`inverse_fft`]
/// to recover the samples.
///
/// Use [`fft_index`] for column `k` of both `values` and the result.
/// Each column holds a complex number with the real part first.
/// Choose a power of two from 4 to `4 * WORKGROUP_SIZE` for `points`.
/// Other sizes return zeros in every lane. Each group of `points / 4`
/// consecutive lanes transforms one block. Leftover lanes return zeros.
///
/// The rounding error of each real or imaginary part can reach about 2^-20
/// times the magnitude of the strongest frequency in its block. Much weaker
/// frequencies in the same block can lose all accuracy. A large average makes
/// frequency 0 strong, so subtract it first if you need the weak ones.
///
/// Compute stage only. Every lane must call in uniform control flow with
/// the entry point's `ctx` unchanged. The compiler must be able to tell
/// that `points` is [uniform](https://www.w3.org/TR/WGSL/#uniformity)
/// across the workgroup. Use a constant, override or uniform buffer value.
///
/// A 4-point transform needs no scratch. Larger transforms borrow 4 free
/// ordinary scratch words per lane in a complete block, at most
/// `4 * WORKGROUP_SIZE` words. The call releases them before returning.
/// If space runs out, it records the shortfall and returns zeros.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn fft(values: mat4x2f, points: u32, ctx: WorkgroupContext) -> mat4x2f {
    if !(is_power_of_two_u32(points) && points >= 4u && points <= 4u * WORKGROUP_SIZE) {
        return mat4x2f();
    }

    // One lane holds the whole block, so no exchange is needed.
    if points == 4u {
        return raw_fft(&scratch, Allocation(), values, points, ctx);
    }

    let span = points / 4u;
    let region = scratch_acquire(4u * (WORKGROUP_SIZE & ~(span - 1u)), ctx);
    if !allocation_ok(region) {
        return mat4x2f();
    }
    let result = raw_fft(&scratch, region, values, points, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Returns this lane's four samples reconstructed from `points` complex
/// frequency components. For $`N`$ frequencies, sample $`s`$ is
///
/// ```math
/// x_s = \frac{1}{N} \sum_{f=0}^{N-1} X_f \, e^{2\pi i f s / N}
/// ```
///
/// The inverse uses a positive exponent and divides by `points` to undo [`fft`].
///
/// Use [`fft_index`] for column `k` of both `values` and the result.
/// Each column holds a complex number with the real part first.
/// Choose a power of two from 4 to `4 * WORKGROUP_SIZE` for `points`.
/// Other sizes return zeros in every lane. Each group of `points / 4`
/// consecutive lanes transforms one block. Leftover lanes return zeros.
///
/// The rounding error of each real or imaginary part can reach about 2^-20
/// times the magnitude of the largest sample in its block. Much smaller
/// samples in the same block can lose all accuracy.
///
/// Compute stage only. Every lane must call in uniform control flow with
/// the entry point's `ctx` unchanged. The compiler must be able to tell
/// that `points` is [uniform](https://www.w3.org/TR/WGSL/#uniformity)
/// across the workgroup. Use a constant, override or uniform buffer value.
///
/// A 4-point transform needs no scratch. Larger transforms borrow 4 free
/// ordinary scratch words per lane in a complete block, at most
/// `4 * WORKGROUP_SIZE` words. The call releases them before returning.
/// If space runs out, it records the shortfall and returns zeros.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn inverse_fft(values: mat4x2f, points: u32, ctx: WorkgroupContext) -> mat4x2f {
    if !(is_power_of_two_u32(points) && points >= 4u && points <= 4u * WORKGROUP_SIZE) {
        return mat4x2f();
    }

    // One lane holds the whole block, so no exchange is needed.
    if points == 4u {
        return raw_inverse_fft(&scratch, Allocation(), values, points, ctx);
    }

    let span = points / 4u;
    let region = scratch_acquire(4u * (WORKGROUP_SIZE & ~(span - 1u)), ctx);
    if !allocation_ok(region) {
        return mat4x2f();
    }
    let result = raw_inverse_fft(&scratch, region, values, points, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Returns this lane's part of the packed spectrum of `points` real samples.
/// For $`N`$ samples, frequency $`f`$ is
///
/// ```math
/// X_f = \sum_{s=0}^{N-1} x_s \, e^{-2\pi i f s / N}
/// ```
///
/// Each column of `values` holds two consecutive samples. The result has one
/// complex number for each frequency below `points / 2`, with the real part
/// first. Element 0 is different: it holds frequency 0 in `x` and frequency
/// `points / 2` in `y`, which are both real. Each frequency `points - f`
/// that is left out is the complex conjugate of frequency `f`.
///
/// Treat element 0 separately in every complex operation on the result, such
/// as taking a magnitude, phase or conjugate. To multiply two results, use
/// [`real_fft_mul`] or [`real_fft_mul_conj`], which do this for you.
///
/// The sign and scale match [`fft`]. Use [`inverse_real_fft`] to recover the
/// samples.
///
/// Use [`real_fft_index`] for column `k` of both `values` and the result.
/// Choose a power of two from 8 to `8 * WORKGROUP_SIZE` for `points`.
/// Other sizes return zeros in every lane. Each group of `points / 8`
/// consecutive lanes transforms one block. Leftover lanes return zeros.
///
/// The rounding error of each real or imaginary part can reach about 2^-20
/// times the magnitude of the strongest frequency in its block. Much weaker
/// frequencies in the same block can lose all accuracy. A large average makes
/// frequency 0 strong, so subtract it first if you need the weak ones.
///
/// Compute stage only. Every lane must call in uniform control flow with
/// the entry point's `ctx` unchanged. The compiler must be able to tell
/// that `points` is [uniform](https://www.w3.org/TR/WGSL/#uniformity)
/// across the workgroup. Use a constant, override or uniform buffer value.
///
/// An 8-point transform needs no scratch. Larger transforms borrow 4 free
/// ordinary scratch words per lane in a complete block, at most
/// `4 * WORKGROUP_SIZE` words. The call releases them before returning.
/// If space runs out, it records the shortfall and returns zeros.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn real_fft(values: mat4x2f, points: u32, ctx: WorkgroupContext) -> mat4x2f {
    if !(is_power_of_two_u32(points) && points >= 8u && points <= 8u * WORKGROUP_SIZE) {
        return mat4x2f();
    }

    // One lane holds the whole block, so no exchange is needed.
    if points == 8u {
        return raw_real_fft(&scratch, Allocation(), values, points, ctx);
    }

    let span = points / 8u;
    let region = scratch_acquire(4u * (WORKGROUP_SIZE & ~(span - 1u)), ctx);
    if !allocation_ok(region) {
        return mat4x2f();
    }
    let result = raw_real_fft(&scratch, region, values, points, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

/// Returns this lane's eight real samples reconstructed from the packed
/// spectrum of `points` samples. The inverse divides by `points` to undo
/// [`real_fft`], which leaves its result unscaled.
///
/// `values` must use the packed format of [`real_fft`]. Element 0 holds the
/// real values of frequency 0 in `x` and frequency `points / 2` in `y`. Each
/// column of the result holds two consecutive samples.
///
/// Use [`real_fft_index`] for column `k` of both `values` and the result.
/// Choose a power of two from 8 to `8 * WORKGROUP_SIZE` for `points`.
/// Other sizes return zeros in every lane. Each group of `points / 8`
/// consecutive lanes transforms one block. Leftover lanes return zeros.
///
/// The rounding error of each sample can reach about 2^-20
/// times the magnitude of the largest sample in its block. Much smaller
/// samples in the same block can lose all accuracy.
///
/// Compute stage only. Every lane must call in uniform control flow with
/// the entry point's `ctx` unchanged. The compiler must be able to tell
/// that `points` is [uniform](https://www.w3.org/TR/WGSL/#uniformity)
/// across the workgroup. Use a constant, override or uniform buffer value.
///
/// An 8-point transform needs no scratch. Larger transforms borrow 4 free
/// ordinary scratch words per lane in a complete block, at most
/// `4 * WORKGROUP_SIZE` words. The call releases them before returning.
/// If space runs out, it records the shortfall and returns zeros.
/// Discard the result if `scratch_max_missing(ctx)` is nonzero.
public fn inverse_real_fft(values: mat4x2f, points: u32, ctx: WorkgroupContext) -> mat4x2f {
    if !(is_power_of_two_u32(points) && points >= 8u && points <= 8u * WORKGROUP_SIZE) {
        return mat4x2f();
    }

    // One lane holds the whole block, so no exchange is needed.
    if points == 8u {
        return raw_inverse_real_fft(&scratch, Allocation(), values, points, ctx);
    }

    let span = points / 8u;
    let region = scratch_acquire(4u * (WORKGROUP_SIZE & ~(span - 1u)), ctx);
    if !allocation_ok(region) {
        return mat4x2f();
    }
    let result = raw_inverse_real_fft(&scratch, region, values, points, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

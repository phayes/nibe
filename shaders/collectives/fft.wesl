// Generated from src/shaders/collectives/fft.wesl.j2. Do not edit.
//! Use a [fast Fourier transform](https://en.wikipedia.org/wiki/Fast_Fourier_transform)
//! to find the frequencies in a block of samples. [`fft`] gives the strength
//! and phase of each frequency as a complex number. [`inverse_fft`] turns
//! these numbers back into samples. Both run within one workgroup.
//!
//! Each lane passes four complex numbers as the columns of a `mat4x2f`.
//! Each column is a `vec2f` with the real part first and the imaginary part
//! second, as in [`math::complex`](math.md#module-mathcomplex). For real
//! samples, set the imaginary part to zero.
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

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import workgroup::arena::{Allocation, allocation_ok};
import workgroup::scratch::{scratch, scratch_acquire, scratch_release};
import nibe_gpu::bits::power_of_two::is_power_of_two_u32;
import nibe_gpu::collectives::raw::fft::{fft as raw_fft, inverse_fft as raw_inverse_fft};

/// Marks a column with no element. Check [`fft_index`] for this value
/// before adding an offset or accessing a buffer.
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
/// Rounding error grows slowly with `points`. To estimate the absolute
/// error in each real or imaginary part, sum the squared magnitudes of
/// the inputs in one block and take the square root. Multiply by about
/// 2^-20. Results much smaller than this
/// estimate can lose all accuracy.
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

    let span = points >> 2u;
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
/// Rounding error grows slowly with `points`. To estimate the absolute
/// error in each real or imaginary part, sum the squared magnitudes of
/// the inputs in one block and take the square root. Multiply by about
/// 2^-20 and divide by `points`. Results much smaller than this
/// estimate can lose all accuracy.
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

    let span = points >> 2u;
    let region = scratch_acquire(4u * (WORKGROUP_SIZE & ~(span - 1u)), ctx);
    if !allocation_ok(region) {
        return mat4x2f();
    }
    let result = raw_inverse_fft(&scratch, region, values, points, ctx);
    _ = scratch_release(region, ctx);
    return result;
}

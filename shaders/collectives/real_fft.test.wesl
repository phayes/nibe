// Generated from src/shaders/collectives/real_fft.test.wesl.j2. Do not edit.
// Compare both packed transforms with direct sums of the definition, computed
// in double precision by Python 3.14.8 (`math.cos`, `math.sin` and `math.fsum`)
// with whole turns removed as integers. The larger cases agree with NumPy 2.4.4
// (`numpy.fft.rfft` and `numpy.fft.irfft`) to within 2e-13. Skip sizes that
// cannot fit a complete block. Partial groups of lanes let us check that
// leftover lanes return zeros.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::arena::{Allocation, allocation_ok};
import workgroup::scratch::{
    SCRATCH_SIZE,
    scratch,
    scratch_acquire,
    scratch_max_missing,
    scratch_release
};
import nibe_gpu::collectives::fft::{
    inverse_real_fft,
    real_fft,
    real_fft_index,
    real_fft_mul,
    real_fft_mul_conj
};
import nibe_gpu::collectives::raw::fft::{
    inverse_real_fft as raw_inverse_real_fft,
    real_fft as raw_real_fft
};
import nibe_gpu::math::float::comparison::approx_eq_abs_mat4x2f;

// Start with an empty scratch buffer. All lanes must pass the same
// `free_words` value below `SCRATCH_SIZE`. This leaves that many 4-byte words
// free and marks each reserved word with a distinct value to catch overwrites.
fn hold_scratch_except(free_words: u32, ctx: WorkgroupContext) -> Allocation {
    let held = scratch_acquire(SCRATCH_SIZE - free_words, ctx);
    if allocation_ok(held) {
        for(var i = ctx.index; i < held.length; i += WORKGROUP_SIZE) {
            scratch[held.first + i] = 0x5a000000u + i;
        }
    }
    workgroupBarrier();
    return held;
}

// Each lane checks the words marked by the next lane, then all lanes release
// `held` together. A lane returns `true` only if those words are intact and
// both the reservation and release succeeded.
fn release_held_scratch(held: Allocation, ctx: WorkgroupContext) -> bool {
    workgroupBarrier();
    var intact = allocation_ok(held);
    if intact {
        for(var i = (ctx.index + 1u) % WORKGROUP_SIZE; i < held.length; i += WORKGROUP_SIZE) {
            intact = intact && scratch[held.first + i] == 0x5a000000u + i;
        }
    }
    let released = scratch_release(held, ctx);
    return released && intact;
}

const none = 0xffffffffu;

// Each case lists the samples, their packed spectrum, another packed
// spectrum and the samples that belong to it.

const samples_8 = array<vec2f, 4>(
        vec2f(0.0, 0.75),
        vec2f(-1.875, 1.625),
        vec2f(-0.125, -1.625),
        vec2f(-0.75, -1.125),
    );

const spectrum_8 = array<vec2f, 4>(
        vec2f(-3.125, -2.375),
        vec2f(-0.140165043, -2.49892225),
        vec2f(2.5, 1.375),
        vec2f(0.390165043, -4.74892225),
    );

const other_8 = array<vec2f, 4>(
        vec2f(0.875, 1.75),
        vec2f(-0.125, 1.0),
        vec2f(-1.25, -0.125),
        vec2f(-2.0, -0.375),
    );

const other_samples_8 = array<vec2f, 4>(
        vec2f(-0.515625, 0.142845869),
        vec2f(0.296875, -0.582566738),
        vec2f(0.546875, -0.299095869),
        vec2f(0.984375, 0.301316738),
    );

// Build the column layout independently of `real_fft_index`. Give each block
// a different scale so the test detects values crossing block boundaries.
// Fill unused lanes with `leftover`.
fn pick_8(table: array<vec2f, 4>, leftover: f32, ctx: WorkgroupContext) -> mat4x2f {
    var values = table;
    let number = ctx.index / 1u;
    if (number + 1u) * 1u > WORKGROUP_SIZE {
        return mat4x2f(vec2f(leftover), vec2f(leftover), vec2f(leftover), vec2f(leftover));
    }
    let lane = ctx.index % 1u;
    let scale = f32(number + 1u);
    return mat4x2f(
            scale * values[lane + 0u],
            scale * values[lane + 1u],
            scale * values[lane + 2u],
            scale * values[lane + 3u],
        );
}

@expects(true)
fn test_real_fft_8_points(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 8u {
        return true;
    }
    let result = real_fft(pick_8(samples_8, 7.0, ctx), 8u, ctx);
    let scale = f32(ctx.index / 1u + 1u);
    return approx_eq_abs_mat4x2f(result, pick_8(spectrum_8, 0.0, ctx), 0.000005 * scale);
}

@expects(true)
fn test_inverse_real_fft_8_points(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 8u {
        return true;
    }
    let result = inverse_real_fft(pick_8(other_8, 7.0, ctx), 8u, ctx);
    let scale = f32(ctx.index / 1u + 1u);
    return approx_eq_abs_mat4x2f(result, pick_8(other_samples_8, 0.0, ctx), 0.000005 * scale);
}

const samples_16 = array<vec2f, 8>(
        vec2f(1.25, 0.125),
        vec2f(-0.625, 1.0),
        vec2f(-0.75, -1.5),
        vec2f(-1.0, 1.5),
        vec2f(-1.0, -1.0),
        vec2f(-2.0, -2.0),
        vec2f(-0.375, -0.375),
        vec2f(-0.75, -0.75),
    );

const spectrum_16 = array<vec2f, 8>(
        vec2f(-8.25, -2.25),
        vec2f(3.9382532, -3.44432584),
        vec2f(3.31954365, 1.40533009),
        vec2f(-3.14057045, -3.57105712),
        vec2f(3.5, 2.5),
        vec2f(5.34247341, -1.23006686),
        vec2f(-0.569543648, -0.344669914),
        vec2f(2.85984383, -2.60333558),
    );

const other_16 = array<vec2f, 8>(
        vec2f(0.25, 0.5),
        vec2f(-0.5, -0.375),
        vec2f(-0.625, -0.5),
        vec2f(1.0, 0.375),
        vec2f(-1.875, 0.875),
        vec2f(1.25, -0.75),
        vec2f(-0.875, 0.0),
        vec2f(-1.5, 0.625),
    );

const other_samples_16 = array<vec2f, 8>(
        vec2f(-0.34375, 0.0761653409),
        vec2f(-0.042949021, 0.14574423),
        vec2f(0.265625, -0.314807446),
        vec2f(0.583351934, -0.00052517539),
        vec2f(-0.40625, -0.193582819),
        vec2f(0.730449021, 0.0859499438),
        vec2f(-0.265625, -0.067775075),
        vec2f(-0.145851934, 0.143831002),
    );

// Build the column layout independently of `real_fft_index`. Give each block
// a different scale so the test detects values crossing block boundaries.
// Fill unused lanes with `leftover`.
fn pick_16(table: array<vec2f, 8>, leftover: f32, ctx: WorkgroupContext) -> mat4x2f {
    var values = table;
    let number = ctx.index / 2u;
    if (number + 1u) * 2u > WORKGROUP_SIZE {
        return mat4x2f(vec2f(leftover), vec2f(leftover), vec2f(leftover), vec2f(leftover));
    }
    let lane = ctx.index % 2u;
    let scale = f32(number + 1u);
    return mat4x2f(
            scale * values[lane + 0u],
            scale * values[lane + 2u],
            scale * values[lane + 4u],
            scale * values[lane + 6u],
        );
}

@expects(true)
fn test_real_fft_16_points(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 16u {
        return true;
    }
    let result = real_fft(pick_16(samples_16, 7.0, ctx), 16u, ctx);
    let scale = f32(ctx.index / 2u + 1u);
    return approx_eq_abs_mat4x2f(result, pick_16(spectrum_16, 0.0, ctx), 0.000005 * scale);
}

@expects(true)
fn test_inverse_real_fft_16_points(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 16u {
        return true;
    }
    let result = inverse_real_fft(pick_16(other_16, 7.0, ctx), 16u, ctx);
    let scale = f32(ctx.index / 2u + 1u);
    return approx_eq_abs_mat4x2f(result, pick_16(other_samples_16, 0.0, ctx), 0.000005 * scale);
}

// Returns the elements this lane holds, worked out from the documented layout.
fn elements_of(points: u32, ctx: WorkgroupContext) -> vec4u {
    let span = points / 8u;
    return ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
}

fn in_block(points: u32, ctx: WorkgroupContext) -> bool {
    let span = points / 8u;
    return (ctx.index / span + 1u) * span <= WORKGROUP_SIZE;
}

// Remove whole turns before calling `cos` and `sin`, whose error is at most
// 2^-11 on [-π, π].
fn turn(steps: u32, points: u32) -> vec2f {
    let fraction = f32(steps % points) / f32(points);
    let angle = 6.283185307179586 * (fraction - round(fraction));
    return vec2f(cos(angle), sin(angle));
}

// Set one of the `points` numbers in each block. Later blocks move it three
// places along and make it larger, so values that cross into another block
// give a wrong result.

fn impulse_position(points: u32, position: u32, ctx: WorkgroupContext) -> u32 {
    return (position + 3u * (ctx.index / (points / 8u))) % points;
}

fn impulse_size(points: u32, ctx: WorkgroupContext) -> f32 {
    return f32(1u + ctx.index / (points / 8u) % 5u);
}

fn impulse(points: u32, position: u32, ctx: WorkgroupContext) -> mat4x2f {
    let elements = elements_of(points, ctx);
    let own = impulse_position(points, position, ctx);
    var x: mat4x2f;
    for(var k = 0u; k < 4u; k++) {
        x[k] = impulse_size(points, ctx)
            * vec2f(vec2u(2u * elements[k], 2u * elements[k] + 1u) == vec2u(own));
    }
    return x;
}

// One nonzero sample gives every frequency the same magnitude. Its phase turns
// clockwise by `own / points` turns per frequency.
fn impulse_spectrum_ok(x: mat4x2f, points: u32, position: u32, ctx: WorkgroupContext) -> bool {
    if !in_block(points, ctx) {
        return approx_eq_abs_mat4x2f(x, mat4x2f(), 0.0);
    }
    let elements = elements_of(points, ctx);
    let own = impulse_position(points, position, ctx);
    let size = impulse_size(points, ctx);
    var ok = true;
    for(var k = 0u; k < 4u; k++) {
        var expected = turn(elements[k] * own, points) * vec2f(1.0, -1.0);
        if elements[k] == 0u {
            expected = vec2f(1.0, select(1.0, -1.0, own % 2u == 1u));
        }
        ok = ok && all(abs(x[k] - size * expected) < vec2f(0.001 * size));
    }
    return ok;
}

// One nonzero number in a packed spectrum gives a wave. Even positions hold
// real parts, which give cosines. Odd positions hold imaginary parts, which
// give negated sines. Other than in element 0, the mirror image doubles the
// wave. `x` is the inverse multiplied by `points`.
fn impulse_wave_ok(x: mat4x2f, points: u32, position: u32, ctx: WorkgroupContext) -> bool {
    if !in_block(points, ctx) {
        return approx_eq_abs_mat4x2f(x, mat4x2f(), 0.0);
    }
    let elements = elements_of(points, ctx);
    let own = impulse_position(points, position, ctx);
    let size = impulse_size(points, ctx);
    var ok = true;
    for(var k = 0u; k < 4u; k++) {
        for(var part = 0u; part < 2u; part++) {
            let s = 2u * elements[k] + part;
            let wave = 2.0 * turn(own / 2u * s, points);
            var expected = select(wave.x, -wave.y, own % 2u == 1u);
            if own == 0u {
                expected = 1.0;
            }
            if own == 1u {
                expected = select(1.0, -1.0, s % 2u == 1u);
            }
            ok = ok && abs(x[k][part] - size * expected) < 0.002 * size;
        }
    }
    return ok;
}

fn impulse_ok(points: u32, position: u32, ctx: WorkgroupContext) -> bool {
    return impulse_spectrum_ok(
            real_fft(impulse(points, position, ctx), points, ctx),
            points,
            position,
            ctx,
        );
}

fn inverse_impulse_ok(points: u32, position: u32, ctx: WorkgroupContext) -> bool {
    let x = inverse_real_fft(f32(points) * impulse(points, position, ctx), points, ctx);
    return impulse_wave_ok(x, points, position, ctx);
}

// Try every position with and without an initial pass over pairs.

@expects(true)
fn test_real_fft_every_impulse_32(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 32u {
        return true;
    }
    var ok = true;
    for(var position = 0u; position < 32u; position++) {
        ok = impulse_ok(32u, position, ctx) && ok;
    }
    return ok;
}

@expects(true)
fn test_real_fft_every_impulse_64(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 64u {
        return true;
    }
    var ok = true;
    for(var position = 0u; position < 64u; position++) {
        ok = impulse_ok(64u, position, ctx) && ok;
    }
    return ok;
}

@expects(true)
fn test_real_fft_impulses_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        ok = impulse_ok(points, 0u, ctx) && ok;
        ok = impulse_ok(points, 1u, ctx) && ok;
        ok = impulse_ok(points, points - 1u, ctx) && ok;
        ok = impulse_ok(points, (points * 5u) / 7u, ctx) && ok;
    }
    return ok;
}

// Try every position with and without an initial pass over pairs.

@expects(true)
fn test_inverse_real_fft_every_impulse_32(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 32u {
        return true;
    }
    var ok = true;
    for(var position = 0u; position < 32u; position++) {
        ok = inverse_impulse_ok(32u, position, ctx) && ok;
    }
    return ok;
}

@expects(true)
fn test_inverse_real_fft_every_impulse_64(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 64u {
        return true;
    }
    var ok = true;
    for(var position = 0u; position < 64u; position++) {
        ok = inverse_impulse_ok(64u, position, ctx) && ok;
    }
    return ok;
}

@expects(true)
fn test_inverse_real_fft_impulses_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        ok = inverse_impulse_ok(points, 0u, ctx) && ok;
        ok = inverse_impulse_ok(points, 1u, ctx) && ok;
        ok = inverse_impulse_ok(points, points - 1u, ctx) && ok;
        ok = inverse_impulse_ok(points, (points * 5u) / 7u, ctx) && ok;
    }
    return ok;
}

// Check a wave with one frequency in both directions. Wave `cycles` has a
// quarter-turn phase offset when `shifted` is true, which makes it a sine.
// Its spectrum has one nonzero frequency, of magnitude `points / 2`, or
// `points` for the two real frequencies. Scale by `points` on both sides so
// all values have unit size.
fn wave_ok(points: u32, cycles: u32, shifted: bool, ctx: WorkgroupContext) -> bool {
    let whole = in_block(points, ctx);
    let elements = elements_of(points, ctx);
    var wave: mat4x2f;
    var spectrum: mat4x2f;
    for(var k = 0u; k < 4u; k++) {
        let first = turn(2u * elements[k] * cycles, points);
        let second = turn((2u * elements[k] + 1u) * cycles, points);
        wave[k] = select(vec2f(first.x, second.x), vec2f(first.y, second.y), shifted);
        if elements[k] == cycles {
            spectrum[k] = select(vec2f(0.5, 0.0), vec2f(0.0, -0.5), shifted);
        }
        if elements[k] == 0u {
            spectrum[k] = vec2f(vec2u(cycles) == vec2u(0u, points / 2u));
        }
    }

    // Leftover lanes receive the same inputs but must return zeros.
    let size = f32(points);
    let forward = real_fft(wave * (1.0 / size), points, ctx);
    let inverse = inverse_real_fft(spectrum * size, points, ctx);
    if !whole {
        return approx_eq_abs_mat4x2f(forward, mat4x2f(), 0.0)
            && approx_eq_abs_mat4x2f(inverse, mat4x2f(), 0.0);
    }
    return approx_eq_abs_mat4x2f(forward, spectrum, 0.001)
        && approx_eq_abs_mat4x2f(inverse, wave, 0.001);
}

@expects(true)
fn test_waves_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let half = points / 2u;
        ok = wave_ok(points, 0u, false, ctx) && ok;
        ok = wave_ok(points, half, false, ctx) && ok;
        for(var shifted = 0u; shifted < 2u; shifted++) {
            ok = wave_ok(points, 1u, shifted == 1u, ctx) && ok;
            ok = wave_ok(points, half / 2u, shifted == 1u, ctx) && ok;
            ok = wave_ok(points, half - 1u, shifted == 1u, ctx) && ok;
        }
    }
    return ok;
}

// Generate repeatable values in the range [-2, 2) from a sample number.
fn scattered(position: u32) -> f32 {
    return f32((position * 2654435769u) >> 24u) / 64.0 - 2.0;
}

fn scattered_samples(elements: vec4u) -> mat4x2f {
    var x: mat4x2f;
    for(var k = 0u; k < 4u; k++) {
        x[k] = vec2f(scattered(2u * elements[k]), scattered(2u * elements[k] + 1u));
    }
    return x;
}

fn scattered_spectrum(elements: vec4u) -> mat4x2f {
    let real = vec4f((elements * 2654435769u) >> vec4u(24u)) / 64.0 - 2.0;
    let imaginary = vec4f((elements * 1640531527u) >> vec4u(24u)) / 64.0 - 2.0;
    return transpose(mat2x4f(real, imaginary));
}

// Compare five outputs per block with direct sums. Each depends on every
// input. The first is the packed pair of real frequencies, and the fourth is
// its own mirror image. These inputs have no strong frequency or sample, so
// the results grow with sqrt(points), or shrink with it for the inverse. The
// tolerances are below the documented 2^-20 of the largest result.

@expects(true)
fn test_real_fft_irregular_64(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 64u {
        return true;
    }
    let elements = elements_of(64u, ctx);
    let result = real_fft(scattered_samples(elements), 64u, ctx);
    if !in_block(64u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000011 * sqrt(64.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-0.65625, -7.09375)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(0.622745368, 0.524346044)) < tolerance);
        }

        if elements[k] == 10u {
            ok = ok && all(abs(result[k] - vec2f(-7.3657372, 4.43646934)) < tolerance);
        }

        if elements[k] == 16u {
            ok = ok && all(abs(result[k] - vec2f(0.90625, -0.90625)) < tolerance);
        }

        if elements[k] == 30u {
            ok = ok && all(abs(result[k] - vec2f(-11.0429314, 8.6156193)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_real_fft_irregular_64(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 64u {
        return true;
    }
    let elements = elements_of(64u, ctx);
    let result = inverse_real_fft(scattered_spectrum(elements), 64u, ctx);
    if !in_block(64u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000022 * sqrt(64.0) / 64.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-0.064453125, 0.0231061879)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.108066927, 0.0871873365)) < tolerance);
        }

        if elements[k] == 10u {
            ok = ok && all(abs(result[k] - vec2f(-0.101814047, -0.0245773049)) < tolerance);
        }

        if elements[k] == 16u {
            ok = ok && all(abs(result[k] - vec2f(-0.110351562, 0.090362237)) < tolerance);
        }

        if elements[k] == 30u {
            ok = ok && all(abs(result[k] - vec2f(-0.180210971, 0.0514592505)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_irregular_128(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 128u {
        return true;
    }
    let elements = elements_of(128u, ctx);
    let result = real_fft(scattered_samples(elements), 128u, ctx);
    if !in_block(128u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000011 * sqrt(128.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-3.453125, 1.796875)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-2.10765984, -0.997532993)) < tolerance);
        }

        if elements[k] == 21u {
            ok = ok && all(abs(result[k] - vec2f(-0.692236365, -1.56362799)) < tolerance);
        }

        if elements[k] == 32u {
            ok = ok && all(abs(result[k] - vec2f(1.796875, -1.8125)) < tolerance);
        }

        if elements[k] == 62u {
            ok = ok && all(abs(result[k] - vec2f(2.5668189, 0.109275273)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_real_fft_irregular_128(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 128u {
        return true;
    }
    let elements = elements_of(128u, ctx);
    let result = inverse_real_fft(scattered_spectrum(elements), 128u, ctx);
    if !in_block(128u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000022 * sqrt(128.0) / 128.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-0.0102539062, -0.0229677861)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(0.00153748944, 0.0047855974)) < tolerance);
        }

        if elements[k] == 21u {
            ok = ok && all(abs(result[k] - vec2f(-0.00793601102, 0.039294871)) < tolerance);
        }

        if elements[k] == 32u {
            ok = ok && all(abs(result[k] - vec2f(-0.110839844, 0.0278780601)) < tolerance);
        }

        if elements[k] == 62u {
            ok = ok && all(abs(result[k] - vec2f(0.00296714921, -0.069541811)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_irregular_256(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 256u {
        return true;
    }
    let elements = elements_of(256u, ctx);
    let result = real_fft(scattered_samples(elements), 256u, ctx);
    if !in_block(256u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000011 * sqrt(256.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-3.453125, -0.390625)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-2.42802344, -0.0884114676)) < tolerance);
        }

        if elements[k] == 42u {
            ok = ok && all(abs(result[k] - vec2f(-4.64846893, 6.24647791)) < tolerance);
        }

        if elements[k] == 64u {
            ok = ok && all(abs(result[k] - vec2f(7.578125, 4.40625)) < tolerance);
        }

        if elements[k] == 126u {
            ok = ok && all(abs(result[k] - vec2f(5.70876145, -5.2664082)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_real_fft_irregular_256(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 256u {
        return true;
    }
    let elements = elements_of(256u, ctx);
    let result = inverse_real_fft(scattered_spectrum(elements), 256u, ctx);
    if !in_block(256u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000022 * sqrt(256.0) / 256.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-0.0269775391, 0.00813433839)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.00867286602, -0.0156235557)) < tolerance);
        }

        if elements[k] == 42u {
            ok = ok && all(abs(result[k] - vec2f(-0.0247817331, 0.0827042665)) < tolerance);
        }

        if elements[k] == 64u {
            ok = ok && all(abs(result[k] - vec2f(0.0140380859, -0.0641971042)) < tolerance);
        }

        if elements[k] == 126u {
            ok = ok && all(abs(result[k] - vec2f(0.0164233993, -0.00389478828)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_irregular_512(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 512u {
        return true;
    }
    let elements = elements_of(512u, ctx);
    let result = real_fft(scattered_samples(elements), 512u, ctx);
    if !in_block(512u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000011 * sqrt(512.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-5.046875, -4.796875)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-1.16061517, 0.904804465)) < tolerance);
        }

        if elements[k] == 85u {
            ok = ok && all(abs(result[k] - vec2f(2.83344932, 0.266307709)) < tolerance);
        }

        if elements[k] == 128u {
            ok = ok && all(abs(result[k] - vec2f(7.203125, 4.8125)) < tolerance);
        }

        if elements[k] == 254u {
            ok = ok && all(abs(result[k] - vec2f(-5.56379484, -1.13700429)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_real_fft_irregular_512(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 512u {
        return true;
    }
    let elements = elements_of(512u, ctx);
    let result = inverse_real_fft(scattered_spectrum(elements), 512u, ctx);
    if !in_block(512u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000022 * sqrt(512.0) / 512.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-0.0134887695, 0.00542671487)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.00913910927, -0.000992921983)) < tolerance);
        }

        if elements[k] == 85u {
            ok = ok && all(abs(result[k] - vec2f(0.01409839, 0.0316211749)) < tolerance);
        }

        if elements[k] == 128u {
            ok = ok && all(abs(result[k] - vec2f(-0.00152587891, -0.004446071)) < tolerance);
        }

        if elements[k] == 254u {
            ok = ok && all(abs(result[k] - vec2f(-0.0142423341, 0.00963333892)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_irregular_1024(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 1024u {
        return true;
    }
    let elements = elements_of(1024u, ctx);
    let result = real_fft(scattered_samples(elements), 1024u, ctx);
    if !in_block(1024u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000011 * sqrt(1024.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-10.5, -1.71875)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-1.5096392, -0.589337888)) < tolerance);
        }

        if elements[k] == 170u {
            ok = ok && all(abs(result[k] - vec2f(-3.39092797, -1.16365846)) < tolerance);
        }

        if elements[k] == 256u {
            ok = ok && all(abs(result[k] - vec2f(6.390625, 1.734375)) < tolerance);
        }

        if elements[k] == 510u {
            ok = ok && all(abs(result[k] - vec2f(-8.84325414, 2.75837826)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_real_fft_irregular_1024(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 1024u {
        return true;
    }
    let elements = elements_of(1024u, ctx);
    let result = inverse_real_fft(scattered_spectrum(elements), 1024u, ctx);
    if !in_block(1024u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000022 * sqrt(1024.0) / 1024.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-0.00985717773, 0.00399927928)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.00403402272, 0.00651129234)) < tolerance);
        }

        if elements[k] == 170u {
            ok = ok && all(abs(result[k] - vec2f(0.00584372679, 0.0128502677)) < tolerance);
        }

        if elements[k] == 256u {
            ok = ok && all(abs(result[k] - vec2f(-0.00936889648, 0.0109531051)) < tolerance);
        }

        if elements[k] == 510u {
            ok = ok && all(abs(result[k] - vec2f(-0.0112520997, -0.00238270887)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_irregular_2048(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 2048u {
        return true;
    }
    let elements = elements_of(2048u, ctx);
    let result = real_fft(scattered_samples(elements), 2048u, ctx);
    if !in_block(2048u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000011 * sqrt(2048.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-18.59375, -7.4375)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-2.76506477, -1.04316785)) < tolerance);
        }

        if elements[k] == 341u {
            ok = ok && all(abs(result[k] - vec2f(3.90845121, -5.54013446)) < tolerance);
        }

        if elements[k] == 512u {
            ok = ok && all(abs(result[k] - vec2f(12.546875, -0.546875)) < tolerance);
        }

        if elements[k] == 1022u {
            ok = ok && all(abs(result[k] - vec2f(-7.29754042, 1.13310446)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_real_fft_irregular_2048(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 2048u {
        return true;
    }
    let elements = elements_of(2048u, ctx);
    let result = inverse_real_fft(scattered_spectrum(elements), 2048u, ctx);
    if !in_block(2048u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000022 * sqrt(2048.0) / 2048.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-0.0102539062, 0.0051708557)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.000898731754, 0.00112806309)) < tolerance);
        }

        if elements[k] == 341u {
            ok = ok && all(abs(result[k] - vec2f(-0.000915435393, 0.00774154616)) < tolerance);
        }

        if elements[k] == 512u {
            ok = ok && all(abs(result[k] - vec2f(-0.0016784668, -0.00301199556)) < tolerance);
        }

        if elements[k] == 1022u {
            ok = ok && all(abs(result[k] - vec2f(0.000494426742, -0.00352029603)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_irregular_4096(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 4096u {
        return true;
    }
    let elements = elements_of(4096u, ctx);
    let result = real_fft(scattered_samples(elements), 4096u, ctx);
    if !in_block(4096u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000011 * sqrt(4096.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-31.46875, -2.90625)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.259772895, 1.05007483)) < tolerance);
        }

        if elements[k] == 682u {
            ok = ok && all(abs(result[k] - vec2f(-1.76796467, 0.339980985)) < tolerance);
        }

        if elements[k] == 1024u {
            ok = ok && all(abs(result[k] - vec2f(5.09375, 6.90625)) < tolerance);
        }

        if elements[k] == 2046u {
            ok = ok && all(abs(result[k] - vec2f(3.52766968, 1.10415686)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_real_fft_irregular_4096(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 4096u {
        return true;
    }
    let elements = elements_of(4096u, ctx);
    let result = inverse_real_fft(scattered_spectrum(elements), 4096u, ctx);
    if !in_block(4096u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000022 * sqrt(4096.0) / 4096.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-0.00907897949, 0.00533661061)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.000840769983, 0.000409950566)) < tolerance);
        }

        if elements[k] == 682u {
            ok = ok && all(abs(result[k] - vec2f(0.0014322774, 0.000608695097)) < tolerance);
        }

        if elements[k] == 1024u {
            ok = ok && all(abs(result[k] - vec2f(-0.0036315918, -0.0000526800267)) < tolerance);
        }

        if elements[k] == 2046u {
            ok = ok && all(abs(result[k] - vec2f(0.000312037339, -0.000732570747)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_irregular_8192(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 8192u {
        return true;
    }
    let elements = elements_of(8192u, ctx);
    let result = real_fft(scattered_samples(elements), 8192u, ctx);
    if !in_block(8192u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000011 * sqrt(8192.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-64.078125, 2.203125)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(0.498896353, 0.943848393)) < tolerance);
        }

        if elements[k] == 1365u {
            ok = ok && all(abs(result[k] - vec2f(7.55388116, 1.90084973)) < tolerance);
        }

        if elements[k] == 2048u {
            ok = ok && all(abs(result[k] - vec2f(10.1875, 5.828125)) < tolerance);
        }

        if elements[k] == 4094u {
            ok = ok && all(abs(result[k] - vec2f(2.12053104, 0.939807994)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_real_fft_irregular_8192(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 8192u {
        return true;
    }
    let elements = elements_of(8192u, ctx);
    let result = inverse_real_fft(scattered_spectrum(elements), 8192u, ctx);
    if !in_block(8192u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000022 * sqrt(8192.0) / 8192.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(-0.00768280029, 0.00457513161)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.000319787042, 0.00170491545)) < tolerance);
        }

        if elements[k] == 1365u {
            ok = ok && all(abs(result[k] - vec2f(0.00211080851, 0.00129388251)) < tolerance);
        }

        if elements[k] == 2048u {
            ok = ok && all(abs(result[k] - vec2f(-0.000709533691, 0.000255874566)) < tolerance);
        }

        if elements[k] == 4094u {
            ok = ok && all(abs(result[k] - vec2f(-0.000673425714, -0.00175132304)) < tolerance);
        }
    }
    return ok;
}

// Samples from 0 to 1 have a large average, so frequency 0 is about
// `points / 2`. Allow the documented 2^-20 of that largest frequency.

@expects(true)
fn test_real_fft_positive_64(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 64u {
        return true;
    }
    let elements = elements_of(64u, ctx);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = real_fft(0.25 * scattered_samples(elements) + half, 64u, ctx);
    if !in_block(64u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 32.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(31.8359375, -1.7734375)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(0.155686342, 0.131086511)) < tolerance);
        }

        if elements[k] == 10u {
            ok = ok && all(abs(result[k] - vec2f(-1.8414343, 1.10911733)) < tolerance);
        }

        if elements[k] == 16u {
            ok = ok && all(abs(result[k] - vec2f(0.2265625, -0.2265625)) < tolerance);
        }

        if elements[k] == 30u {
            ok = ok && all(abs(result[k] - vec2f(-2.76073286, 2.15390483)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_positive_128(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 128u {
        return true;
    }
    let elements = elements_of(128u, ctx);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = real_fft(0.25 * scattered_samples(elements) + half, 128u, ctx);
    if !in_block(128u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 64.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(63.1367188, 0.44921875)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.526914961, -0.249383248)) < tolerance);
        }

        if elements[k] == 21u {
            ok = ok && all(abs(result[k] - vec2f(-0.173059091, -0.390906998)) < tolerance);
        }

        if elements[k] == 32u {
            ok = ok && all(abs(result[k] - vec2f(0.44921875, -0.453125)) < tolerance);
        }

        if elements[k] == 62u {
            ok = ok && all(abs(result[k] - vec2f(0.641704726, 0.0273188184)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_positive_256(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 256u {
        return true;
    }
    let elements = elements_of(256u, ctx);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = real_fft(0.25 * scattered_samples(elements) + half, 256u, ctx);
    if !in_block(256u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 128.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(127.136719, -0.09765625)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.60700586, -0.0221028669)) < tolerance);
        }

        if elements[k] == 42u {
            ok = ok && all(abs(result[k] - vec2f(-1.16211723, 1.56161948)) < tolerance);
        }

        if elements[k] == 64u {
            ok = ok && all(abs(result[k] - vec2f(1.89453125, 1.1015625)) < tolerance);
        }

        if elements[k] == 126u {
            ok = ok && all(abs(result[k] - vec2f(1.42719036, -1.31660205)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_positive_512(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 512u {
        return true;
    }
    let elements = elements_of(512u, ctx);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = real_fft(0.25 * scattered_samples(elements) + half, 512u, ctx);
    if !in_block(512u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 256.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(254.738281, -1.19921875)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.290153792, 0.226201116)) < tolerance);
        }

        if elements[k] == 85u {
            ok = ok && all(abs(result[k] - vec2f(0.708362329, 0.0665769273)) < tolerance);
        }

        if elements[k] == 128u {
            ok = ok && all(abs(result[k] - vec2f(1.80078125, 1.203125)) < tolerance);
        }

        if elements[k] == 254u {
            ok = ok && all(abs(result[k] - vec2f(-1.39094871, -0.284251072)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_positive_1024(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 1024u {
        return true;
    }
    let elements = elements_of(1024u, ctx);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = real_fft(0.25 * scattered_samples(elements) + half, 1024u, ctx);
    if !in_block(1024u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 512.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(509.375, -0.4296875)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.377409801, -0.147334472)) < tolerance);
        }

        if elements[k] == 170u {
            ok = ok && all(abs(result[k] - vec2f(-0.847731993, -0.290914614)) < tolerance);
        }

        if elements[k] == 256u {
            ok = ok && all(abs(result[k] - vec2f(1.59765625, 0.43359375)) < tolerance);
        }

        if elements[k] == 510u {
            ok = ok && all(abs(result[k] - vec2f(-2.21081353, 0.689594565)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_positive_2048(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 2048u {
        return true;
    }
    let elements = elements_of(2048u, ctx);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = real_fft(0.25 * scattered_samples(elements) + half, 2048u, ctx);
    if !in_block(2048u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 1024.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(1019.35156, -1.859375)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.691266194, -0.260791962)) < tolerance);
        }

        if elements[k] == 341u {
            ok = ok && all(abs(result[k] - vec2f(0.977112802, -1.38503362)) < tolerance);
        }

        if elements[k] == 512u {
            ok = ok && all(abs(result[k] - vec2f(3.13671875, -0.13671875)) < tolerance);
        }

        if elements[k] == 1022u {
            ok = ok && all(abs(result[k] - vec2f(-1.82438511, 0.283276115)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_positive_4096(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 4096u {
        return true;
    }
    let elements = elements_of(4096u, ctx);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = real_fft(0.25 * scattered_samples(elements) + half, 4096u, ctx);
    if !in_block(4096u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 2048.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(2040.13281, -0.7265625)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.0649432237, 0.262518707)) < tolerance);
        }

        if elements[k] == 682u {
            ok = ok && all(abs(result[k] - vec2f(-0.441991167, 0.0849952461)) < tolerance);
        }

        if elements[k] == 1024u {
            ok = ok && all(abs(result[k] - vec2f(1.2734375, 1.7265625)) < tolerance);
        }

        if elements[k] == 2046u {
            ok = ok && all(abs(result[k] - vec2f(0.881917419, 0.276039215)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_real_fft_positive_8192(ctx: WorkgroupContext) -> bool {
    if 8u * WORKGROUP_SIZE < 8192u {
        return true;
    }
    let elements = elements_of(8192u, ctx);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = real_fft(0.25 * scattered_samples(elements) + half, 8192u, ctx);
    if !in_block(8192u, ctx) {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 4096.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(4079.98047, 0.55078125)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(0.124724088, 0.235962098)) < tolerance);
        }

        if elements[k] == 1365u {
            ok = ok && all(abs(result[k] - vec2f(1.88847029, 0.475212433)) < tolerance);
        }

        if elements[k] == 2048u {
            ok = ok && all(abs(result[k] - vec2f(2.546875, 1.45703125)) < tolerance);
        }

        if elements[k] == 4094u {
            ok = ok && all(abs(result[k] - vec2f(0.530132761, 0.234951999)) < tolerance);
        }
    }
    return ok;
}

// Number the samples across the whole workgroup so every block differs.
@expects(true)
fn test_round_trip_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let block = ctx.index / (points / 8u);
        let x = scattered_samples(block * (points / 2u) + elements_of(points, ctx));
        let back = inverse_real_fft(real_fft(x, points, ctx), points, ctx);
        ok = ok
            && approx_eq_abs_mat4x2f(back, select(0.0, 1.0, in_block(points, ctx)) * x, 0.00001);
    }
    return ok;
}

// Combine each block with one that has only three nonzero samples, 0.5, -1.5
// and 0.75 at positions 0, 1 and -1. Compare with the circular convolution and
// correlation summed directly. The two differ in the direction of each shift.
// Block numbers change the samples, so blocks must not mix.

@expects(true)
fn test_filter_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let start = ctx.index / (points / 8u) * points;
        let elements = elements_of(points, ctx);
        let last = points - 1u;
        var x: mat4x2f;
        var h: mat4x2f;
        var expected: mat4x2f;
        for(var k = 0u; k < 4u; k++) {
            for(var part = 0u; part < 2u; part++) {
                let s = 2u * elements[k] + part;
                x[k][part] = scattered(start + s);
                h[k][part] = select(0.0, 0.5, s == 0u) + select(0.0, -1.5, s == 1u)
                    + select(0.0, 0.75, s == last);
                expected[k][part] =
                    0.5 * scattered(start + s) + -1.5 * scattered(start + ((s + last) & last))
                    + 0.75 * scattered(start + ((s + 1u) & last));
            }
        }
        let product = real_fft_mul(real_fft(x, points, ctx), real_fft(h, points, ctx), points, ctx);
        let filtered = inverse_real_fft(product, points, ctx);
        if !in_block(points, ctx) {
            expected = mat4x2f();
        }
        ok = ok && approx_eq_abs_mat4x2f(filtered, expected, 0.00002);
    }
    return ok;
}

@expects(true)
fn test_correlation_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 8u; points <= 8u * WORKGROUP_SIZE; points *= 2u) {
        let start = ctx.index / (points / 8u) * points;
        let elements = elements_of(points, ctx);
        let last = points - 1u;
        var x: mat4x2f;
        var h: mat4x2f;
        var expected: mat4x2f;
        for(var k = 0u; k < 4u; k++) {
            for(var part = 0u; part < 2u; part++) {
                let s = 2u * elements[k] + part;
                x[k][part] = scattered(start + s);
                h[k][part] = select(0.0, 0.5, s == 0u) + select(0.0, -1.5, s == 1u)
                    + select(0.0, 0.75, s == last);
                expected[k][part] =
                    0.5 * scattered(start + s) + 0.75 * scattered(start + ((s + last) & last))
                    + -1.5 * scattered(start + ((s + 1u) & last));
            }
        }
        let product = real_fft_mul_conj(
                real_fft(x, points, ctx),
                real_fft(h, points, ctx),
                points,
                ctx,
            );
        let filtered = inverse_real_fft(product, points, ctx);
        if !in_block(points, ctx) {
            expected = mat4x2f();
        }
        ok = ok && approx_eq_abs_mat4x2f(filtered, expected, 0.00002);
    }
    return ok;
}

// Every lane holds element 0 of its own 8-point spectrum in column 0.
@expects(mat4x2f(vec2f(10.0, -21.0), vec2f(31.0, 1.0), vec2f(-4.0, 6.0), vec2f(0.0, -1.0)))
fn test_real_fft_mul_8_points(ctx: WorkgroupContext) -> mat4x2f {
    let a = mat4x2f(vec2f(2.0, 3.0), vec2f(2.0, 3.0), vec2f(2.0, 0.0), vec2f(0.0, 1.0));
    let b = mat4x2f(vec2f(5.0, -7.0), vec2f(5.0, -7.0), vec2f(-2.0, 3.0), vec2f(-1.0, 0.0));
    return real_fft_mul(a, b, 8u, ctx);
}

// Only the first lane of each block holds element 0. A lane without a block returns zeros.
@expects(true)
fn test_real_fft_mul_32_points(ctx: WorkgroupContext) -> bool {
    let a = mat4x2f(vec2f(2.0, 3.0), vec2f(2.0, 3.0), vec2f(2.0, 3.0), vec2f(2.0, 3.0));
    let b = mat4x2f(vec2f(5.0, -7.0), vec2f(5.0, -7.0), vec2f(5.0, -7.0), vec2f(5.0, -7.0));
    let ordinary = vec2f(31.0, 1.0);
    var expected = mat4x2f(ordinary, ordinary, ordinary, ordinary);
    if ctx.index % 4u == 0u {
        expected[0] = vec2f(10.0, -21.0);
    }
    if ctx.index >= WORKGROUP_SIZE / 4u * 4u {
        expected = mat4x2f();
    }
    return approx_eq_abs_mat4x2f(real_fft_mul(a, b, 32u, ctx), expected, 0.0)
        && approx_eq_abs_mat4x2f(real_fft_mul(a, b, 12u, ctx), mat4x2f(), 0.0);
}

// Every lane holds element 0 of its own 8-point spectrum in column 0.
@expects(mat4x2f(vec2f(10.0, -21.0), vec2f(-11.0, 29.0), vec2f(-4.0, -6.0), vec2f(0.0, -1.0)))
fn test_real_fft_mul_conj_8_points(ctx: WorkgroupContext) -> mat4x2f {
    let a = mat4x2f(vec2f(2.0, 3.0), vec2f(2.0, 3.0), vec2f(2.0, 0.0), vec2f(0.0, 1.0));
    let b = mat4x2f(vec2f(5.0, -7.0), vec2f(5.0, -7.0), vec2f(-2.0, 3.0), vec2f(-1.0, 0.0));
    return real_fft_mul_conj(a, b, 8u, ctx);
}

// Only the first lane of each block holds element 0. A lane without a block returns zeros.
@expects(true)
fn test_real_fft_mul_conj_32_points(ctx: WorkgroupContext) -> bool {
    let a = mat4x2f(vec2f(2.0, 3.0), vec2f(2.0, 3.0), vec2f(2.0, 3.0), vec2f(2.0, 3.0));
    let b = mat4x2f(vec2f(5.0, -7.0), vec2f(5.0, -7.0), vec2f(5.0, -7.0), vec2f(5.0, -7.0));
    let ordinary = vec2f(-11.0, 29.0);
    var expected = mat4x2f(ordinary, ordinary, ordinary, ordinary);
    if ctx.index % 4u == 0u {
        expected[0] = vec2f(10.0, -21.0);
    }
    if ctx.index >= WORKGROUP_SIZE / 4u * 4u {
        expected = mat4x2f();
    }
    return approx_eq_abs_mat4x2f(real_fft_mul_conj(a, b, 32u, ctx), expected, 0.0)
        && approx_eq_abs_mat4x2f(real_fft_mul_conj(a, b, 12u, ctx), mat4x2f(), 0.0);
}

// Check how columns map to elements within and across blocks.

fn indices(points: u32, ctx: WorkgroupContext) -> vec4u {
    return vec4u(
            real_fft_index(0u, points, ctx),
            real_fft_index(1u, points, ctx),
            real_fft_index(2u, points, ctx),
            real_fft_index(3u, points, ctx),
        );
}

@expects(vec4u(0u, 1u, 2u, 3u))
fn test_real_fft_index_8_points(ctx: WorkgroupContext) -> vec4u {
    return indices(8u, ctx) - 4u * ctx.index;
}

@expects(true)
fn test_real_fft_index_32_points(ctx: WorkgroupContext) -> bool {
    var expected = array<vec4u, 8>(
            vec4u(0u, 4u, 8u, 12u),
            vec4u(1u, 5u, 9u, 13u),
            vec4u(2u, 6u, 10u, 14u),
            vec4u(3u, 7u, 11u, 15u),
            vec4u(16u, 20u, 24u, 28u),
            vec4u(17u, 21u, 25u, 29u),
            vec4u(18u, 22u, 26u, 30u),
            vec4u(19u, 23u, 27u, 31u),
        );
    if ctx.index >= 8u {
        return true;
    }
    // A second block needs all 8 lanes. With 7, lanes 4 through 6 have no index.
    let whole = WORKGROUP_SIZE >= 8u || (WORKGROUP_SIZE >= 4u && ctx.index < 4u);
    return all(indices(32u, ctx) == select(vec4u(none), expected[ctx.index], whole));
}

// Check single lanes in later blocks and at larger sizes. Lane 37 at 128
// samples, for example, is lane 5 of block 2, which starts at element 128.

@expects(true)
fn test_real_fft_index_lane_5_of_16_points(ctx: WorkgroupContext) -> bool {
    if ctx.index != 5u || WORKGROUP_SIZE < 6u {
        return true;
    }
    return all(indices(16u, ctx) == vec4u(17u, 19u, 21u, 23u));
}

@expects(true)
fn test_real_fft_index_lane_9_of_64_points(ctx: WorkgroupContext) -> bool {
    if ctx.index != 9u || WORKGROUP_SIZE < 16u {
        return true;
    }
    return all(indices(64u, ctx) == vec4u(33u, 41u, 49u, 57u));
}

@expects(true)
fn test_real_fft_index_lane_37_of_128_points(ctx: WorkgroupContext) -> bool {
    if ctx.index != 37u || WORKGROUP_SIZE < 48u {
        return true;
    }
    return all(indices(128u, ctx) == vec4u(133u, 149u, 165u, 181u));
}

@expects(true)
fn test_real_fft_index_lane_100_of_256_points(ctx: WorkgroupContext) -> bool {
    if ctx.index != 100u || WORKGROUP_SIZE < 128u {
        return true;
    }
    return all(indices(256u, ctx) == vec4u(388u, 420u, 452u, 484u));
}

@expects(true)
fn test_real_fft_index_lane_255_of_2048_points(ctx: WorkgroupContext) -> bool {
    if ctx.index != 255u || WORKGROUP_SIZE < 256u {
        return true;
    }
    return all(indices(2048u, ctx) == vec4u(255u, 511u, 767u, 1023u));
}

@expects(true)
fn test_real_fft_index_lane_1023_of_256_points(ctx: WorkgroupContext) -> bool {
    if ctx.index != 1023u || WORKGROUP_SIZE < 1024u {
        return true;
    }
    return all(indices(256u, ctx) == vec4u(3999u, 4031u, 4063u, 4095u));
}

// An odd size must not round down to a valid number of pairs.
@expects(
    array<u32, 7>(
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
    ),
)
fn test_real_fft_index_rejects(ctx: WorkgroupContext) -> array<u32, 7> {
    return array<u32, 7>(
            real_fft_index(4u, 8u, ctx),
            real_fft_index(0u, 0u, ctx),
            real_fft_index(0u, 4u, ctx),
            real_fft_index(0u, 9u, ctx),
            real_fft_index(0u, 12u, ctx),
            real_fft_index(0u, 16384u, ctx),
            real_fft_index(0u, 16u * WORKGROUP_SIZE, ctx),
        );
}

// With no free scratch, an allocation for an invalid size would record a shortfall.
@expects(true)
fn test_invalid_sizes_return_zeros(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let x = scattered_samples(4u * ctx.index + vec4u(0u, 1u, 2u, 3u))
        + mat4x2f(vec2f(5.0), vec2f(5.0), vec2f(5.0), vec2f(5.0));
    let zero = mat4x2f();
    var ok = true;

    ok = approx_eq_abs_mat4x2f(real_fft(x, 0u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_real_fft(x, 0u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(real_fft(x, 1u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_real_fft(x, 1u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(real_fft(x, 4u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_real_fft(x, 4u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(real_fft(x, 9u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_real_fft(x, 9u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(real_fft(x, 12u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_real_fft(x, 12u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(real_fft(x, 16384u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_real_fft(x, 16384u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(real_fft(x, 2147483648u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_real_fft(x, 2147483648u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(real_fft(x, 4294967295u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_real_fft(x, 4294967295u, ctx), zero, 0.0) && ok;

    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && ok && missing == 0u;
}

// Each pair of lanes needs 8 words for one 16-point transform. Leave exactly
// that much space per pair, then repeat with one word missing in total.
// The 2048-word pool also holds the surrounding allocations for up to 256 lanes.

fn busy_words() -> u32 {
    return 4u * (WORKGROUP_SIZE / 2u * 2u);
}

@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
fn test_real_fft_exact_scratch(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(busy_words(), ctx);
    var ok = true;
    for(var round = 0u; round < 2u; round++) {
        let result = real_fft(pick_16(samples_16, 7.0, ctx), 16u, ctx);
        let scale = f32(ctx.index / 2u + 1u);
        ok = ok && approx_eq_abs_mat4x2f(result, pick_16(spectrum_16, 0.0, ctx), 0.000005 * scale);
    }
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && ok && missing == 0u;
}

@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
fn test_real_fft_short_scratch(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(busy_words() - 1u, ctx);
    let result = real_fft(pick_16(samples_16, 7.0, ctx), 16u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && missing == 1u
        && approx_eq_abs_mat4x2f(result, mat4x2f(), 0.0);
}

@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
fn test_inverse_real_fft_exact_scratch(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(busy_words(), ctx);
    var ok = true;
    for(var round = 0u; round < 2u; round++) {
        let result = inverse_real_fft(pick_16(other_16, 7.0, ctx), 16u, ctx);
        let scale = f32(ctx.index / 2u + 1u);
        ok = ok
            && approx_eq_abs_mat4x2f(result, pick_16(other_samples_16, 0.0, ctx), 0.000005 * scale);
    }
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && ok && missing == 0u;
}

@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
fn test_inverse_real_fft_short_scratch(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(busy_words() - 1u, ctx);
    let result = inverse_real_fft(pick_16(other_16, 7.0, ctx), 16u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && missing == 1u
        && approx_eq_abs_mat4x2f(result, mat4x2f(), 0.0);
}

// At 16 points every lane holds both an element and its mirror image. Use 64
// points as well, so that lanes exchange mirrored elements and make several
// passes. Each group of eight lanes needs 32 words.

fn busy_words_64() -> u32 {
    return 4u * (WORKGROUP_SIZE / 8u * 8u);
}

@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
fn test_exact_scratch_64_points(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 8u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(busy_words_64(), ctx);
    var ok = true;
    for(var position = 0u; position < 64u; position += 9u) {
        ok = impulse_ok(64u, position, ctx) && ok;
        ok = inverse_impulse_ok(64u, position, ctx) && ok;
    }
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && ok && missing == 0u;
}

// Keep the entire pool occupied. The held words must survive 8-point
// transforms, which need no scratch, and invalid sizes.
@expects(true)
fn test_8_points_need_no_scratch(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let ones = mat4x2f(vec2f(1.0), vec2f(1.0), vec2f(1.0), vec2f(1.0));
    let sum = mat4x2f(vec2f(8.0, 0.0), vec2f(0.0), vec2f(0.0), vec2f(0.0));
    let forward = real_fft(ones, 8u, ctx);
    let inverse = inverse_real_fft(sum, 8u, ctx);
    let raw_forward = raw_real_fft(&scratch, held, ones, 8u, ctx);
    let raw_inverse = raw_inverse_real_fft(&scratch, held, sum, 8u, ctx);
    let invalid = raw_real_fft(&scratch, held, ones, 12u, ctx);
    let invalid_inverse = raw_inverse_real_fft(&scratch, held, ones, 4u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && missing == 0u
        && approx_eq_abs_mat4x2f(forward, sum, 0.0) && approx_eq_abs_mat4x2f(inverse, ones, 0.0)
        && approx_eq_abs_mat4x2f(raw_forward, sum, 0.0)
        && approx_eq_abs_mat4x2f(raw_inverse, ones, 0.0)
        && approx_eq_abs_mat4x2f(invalid, mat4x2f(), 0.0)
        && approx_eq_abs_mat4x2f(invalid_inverse, mat4x2f(), 0.0);
}

// Reuse one region for both directions with live allocations on either side.

@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
fn test_raw_transforms_share_a_region_16_points(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[held.first + ctx.index] = 1000u + ctx.index;
    let region = scratch_acquire(busy_words(), ctx);
    let after = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[after.first + ctx.index] = 5000u + ctx.index;

    let forward = raw_real_fft(&scratch, region, pick_16(samples_16, 7.0, ctx), 16u, ctx);
    let inverse = raw_inverse_real_fft(&scratch, region, pick_16(other_16, 7.0, ctx), 16u, ctx);

    // Read the next lane's words to detect writes past either end of the region.
    let next = (ctx.index + 1u) % WORKGROUP_SIZE;
    let intact = scratch[held.first + next] == 1000u + next
        && scratch[after.first + next] == 5000u + next;
    let released = scratch_release(after, ctx);
    let released_region = scratch_release(region, ctx);
    let released_held = scratch_release(held, ctx);
    return intact && released && released_region && released_held && approx_eq_abs_mat4x2f(
            forward,
            pick_16(spectrum_16, 0.0, ctx),
            0.000005 * f32(ctx.index / 2u + 1u),
        ) && approx_eq_abs_mat4x2f(
            inverse,
            pick_16(other_samples_16, 0.0, ctx),
            0.000005 * f32(ctx.index / 2u + 1u),
        );
}

@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
fn test_raw_transforms_share_a_region_64_points(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 8u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[held.first + ctx.index] = 1000u + ctx.index;
    let region = scratch_acquire(busy_words_64(), ctx);
    let after = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[after.first + ctx.index] = 5000u + ctx.index;

    let x = impulse(64u, 13u, ctx);
    let forward = raw_real_fft(&scratch, region, x, 64u, ctx);
    let inverse = raw_inverse_real_fft(&scratch, region, 64.0 * x, 64u, ctx);

    // Read the next lane's words to detect writes past either end of the region.
    let next = (ctx.index + 1u) % WORKGROUP_SIZE;
    let intact = scratch[held.first + next] == 1000u + next
        && scratch[after.first + next] == 5000u + next;
    let released = scratch_release(after, ctx);
    let released_region = scratch_release(region, ctx);
    let released_held = scratch_release(held, ctx);
    return intact && released && released_region && released_held
        && impulse_spectrum_ok(forward, 64u, 13u, ctx) && impulse_wave_ok(inverse, 64u, 13u, ctx);
}

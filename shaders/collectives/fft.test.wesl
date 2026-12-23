// Generated from src/shaders/collectives/fft.test.wesl.j2. Do not edit.
// Compare both transform directions with hand calculations and double-precision
// results from NumPy 2.4.4 (`numpy.fft`). Skip sizes that cannot fit a complete
// block. Partial groups of lanes let us check that leftover lanes return zeros.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::arena::{Allocation, allocation_ok};
import workgroup::scratch::{
    SCRATCH_SIZE,
    scratch,
    scratch_acquire,
    scratch_max_missing,
    scratch_release
};
import nibe_gpu::collectives::fft::{fft, fft_index, inverse_fft};
import nibe_gpu::collectives::raw::fft::{fft as raw_fft, inverse_fft as raw_inverse_fft};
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

const input_8 = array<vec2f, 8>(
        vec2f(0.5, 1.25),
        vec2f(1.625, -0.125),
        vec2f(1.125, -0.75),
        vec2f(-1.125, -0.875),
        vec2f(-0.75, -1.0),
        vec2f(1.5, -0.25),
        vec2f(-2.0, 0.0),
        vec2f(1.25, 0.25),
    );

const forward_8 = array<vec2f, 8>(
        vec2f(2.125, -1.5),
        vec2f(1.560660172, 1.599873734),
        vec2f(0.875, -2.0),
        vec2f(-0.4748737342, 6.082106781),
        vec2f(-4.375, 0.5),
        vec2f(-0.5606601718, -3.349873734),
        vec2f(0.375, 4.0),
        vec2f(4.474873734, 4.667893219),
    );

const inverse_8 = array<vec2f, 8>(
        vec2f(0.265625, -0.1875),
        vec2f(0.5593592168, 0.5834866524),
        vec2f(0.046875, 0.5),
        vec2f(-0.07008252147, -0.4187342168),
        vec2f(-0.546875, 0.0625),
        vec2f(-0.05935921677, 0.7602633476),
        vec2f(0.109375, -0.25),
        vec2f(0.1950825215, 0.1999842168),
    );

// Build the column layout independently of `fft_index`. Give each block
// a different scale so the test detects values crossing block boundaries.
// Fill unused lanes with `leftover`.
fn pick_8(table: array<vec2f, 8>, leftover: f32, ctx: WorkgroupContext) -> mat4x2f {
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
fn test_fft_8_points(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 8u {
        return true;
    }
    let result = fft(pick_8(input_8, 7.0, ctx), 8u, ctx);
    let scale = f32(ctx.index / 2u + 1u);
    return approx_eq_abs_mat4x2f(result, pick_8(forward_8, 0.0, ctx), 0.000005 * scale);
}

@expects(true)
fn test_inverse_fft_8_points(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 8u {
        return true;
    }
    let result = inverse_fft(pick_8(input_8, 7.0, ctx), 8u, ctx);
    let scale = f32(ctx.index / 2u + 1u);
    return approx_eq_abs_mat4x2f(result, pick_8(inverse_8, 0.0, ctx), 0.000005 * scale);
}

const input_16 = array<vec2f, 16>(
        vec2f(2.0, -2.0),
        vec2f(1.125, -1.25),
        vec2f(0.5, 0.75),
        vec2f(2.0, -1.25),
        vec2f(-1.125, -0.5),
        vec2f(-1.375, -2.0),
        vec2f(0.5, 1.375),
        vec2f(-1.875, -1.375),
        vec2f(-1.875, -0.875),
        vec2f(0.0, 1.5),
        vec2f(-0.125, 0.0),
        vec2f(1.625, 1.375),
        vec2f(0.5, 0.5),
        vec2f(0.0, 1.0),
        vec2f(0.0, -1.625),
        vec2f(-1.0, 0.125),
    );

const forward_16 = array<vec2f, 16>(
        vec2f(0.875, -4.25),
        vec2f(1.309266891, -2.069619841),
        vec2f(0.7777281759, -9.202349378),
        vec2f(4.812946059, -3.392967302),
        vec2f(-1.0, -2.375),
        vec2f(-0.7875101661, 3.097641186),
        vec2f(4.434582425, -9.275572683),
        vec2f(-7.028944111, -1.705943326),
        vec2f(-0.125, -0.5),
        vec2f(9.920810663, -1.703350932),
        vec2f(2.722271824, 3.702349378),
        vec2f(10.06357811, -0.5160424405),
        vec2f(-1.75, -4.375),
        vec2f(1.057432612, 2.675329587),
        vec2f(-4.934582425, 3.275572683),
        vec2f(11.65241995, -5.385046932),
    );

const inverse_16 = array<vec2f, 16>(
        vec2f(0.0546875, -0.265625),
        vec2f(0.7282762467, -0.3365654332),
        vec2f(-0.3084114016, 0.2047232927),
        vec2f(0.06608953824, 0.1672080992),
        vec2f(-0.109375, -0.2734375),
        vec2f(0.6289736316, -0.03225265253),
        vec2f(0.170141989, 0.2313968361),
        vec2f(0.6200506665, -0.1064594333),
        vec2f(-0.0078125, -0.03125),
        vec2f(-0.439309007, -0.1066214579),
        vec2f(0.2771614016, -0.5797232927),
        vec2f(-0.04921938538, 0.1936025741),
        vec2f(-0.0625, -0.1484375),
        vec2f(0.3008091287, -0.2120604564),
        vec2f(0.04860801099, -0.5751468361),
        vec2f(0.08182918068, -0.12935124),
    );

// Build the column layout independently of `fft_index`. Give each block
// a different scale so the test detects values crossing block boundaries.
// Fill unused lanes with `leftover`.
fn pick_16(table: array<vec2f, 16>, leftover: f32, ctx: WorkgroupContext) -> mat4x2f {
    var values = table;
    let number = ctx.index / 4u;
    if (number + 1u) * 4u > WORKGROUP_SIZE {
        return mat4x2f(vec2f(leftover), vec2f(leftover), vec2f(leftover), vec2f(leftover));
    }
    let lane = ctx.index % 4u;
    let scale = f32(number + 1u);
    return mat4x2f(
            scale * values[lane + 0u],
            scale * values[lane + 4u],
            scale * values[lane + 8u],
            scale * values[lane + 12u],
        );
}

@expects(true)
fn test_fft_16_points(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 16u {
        return true;
    }
    let result = fft(pick_16(input_16, 7.0, ctx), 16u, ctx);
    let scale = f32(ctx.index / 4u + 1u);
    return approx_eq_abs_mat4x2f(result, pick_16(forward_16, 0.0, ctx), 0.000005 * scale);
}

@expects(true)
fn test_inverse_fft_16_points(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 16u {
        return true;
    }
    let result = inverse_fft(pick_16(input_16, 7.0, ctx), 16u, ctx);
    let scale = f32(ctx.index / 4u + 1u);
    return approx_eq_abs_mat4x2f(result, pick_16(inverse_16, 0.0, ctx), 0.000005 * scale);
}

// Each lane transforms its own multiple of the samples 1, 2, 3 and 4.
@expects(true)
fn test_fft_4_points(ctx: WorkgroupContext) -> bool {
    let scale = f32(ctx.index + 1u);
    let x = mat4x2f(vec2f(1.0, 0.0), vec2f(2.0, 0.0), vec2f(3.0, 0.0), vec2f(4.0, 0.0));
    let expected = mat4x2f(vec2f(10.0, 0.0), vec2f(-2.0, 2.0), vec2f(-2.0, 0.0), vec2f(-2.0, -2.0));
    return approx_eq_abs_mat4x2f(fft(scale * x, 4u, ctx), scale * expected, 0.0);
}

// A coefficient of 4i at frequency 1 gives one counterclockwise turn
// starting at i. The inverse divides by 4, leaving unit magnitude.
@expects(true)
fn test_inverse_fft_4_points(ctx: WorkgroupContext) -> bool {
    let spectrum = mat4x2f(vec2f(0.0), vec2f(0.0, 4.0), vec2f(0.0), vec2f(0.0));
    let expected = mat4x2f(vec2f(0.0, 1.0), vec2f(-1.0, 0.0), vec2f(0.0, -1.0), vec2f(1.0, 0.0));
    return approx_eq_abs_mat4x2f(inverse_fft(spectrum, 4u, ctx), expected, 0.0);
}

// A single nonzero sample produces a rotating complex number. Its angle
// changes by `position / points` turns per element, clockwise for the forward
// transform. Scale the inverse input by `points` so both results have unit
// magnitude. Allow for the 2^-11 error of `sin` and `cos` on [-π, π].

fn tone(cycles: f32) -> vec2f {
    let angle = 6.283185307179586 * (cycles - round(cycles));
    return vec2f(cos(angle), sin(angle));
}

fn impulse_ok(points: u32, position: u32, inverse: bool, ctx: WorkgroupContext) -> bool {
    let span = points / 4u;
    let start = ctx.index / span * span;
    let whole = start + span <= WORKGROUP_SIZE;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let hit = vec4f(elements == vec4u(position));
    var x = transpose(mat2x4f(hit, vec4f(0.0)));
    if inverse {
        x = inverse_fft(f32(points) * x, points, ctx);
    } else {
        x = fft(x, points, ctx);
    }
    var ok = true;
    for(var k = 0u; k < 4u; k++) {
        // Remove whole turns using integer arithmetic before converting to float.
        let turns = f32((elements[k] * position) % points) / f32(points);
        let expected = select(vec2f(0.0), tone(select(-turns, turns, inverse)), whole);
        ok = ok && all(abs(x[k] - expected) < vec2f(0.001));
    }
    return ok;
}

// Try every impulse position with and without an initial pass over pairs.

@expects(true)
fn test_fft_every_impulse_32(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 32u {
        return true;
    }
    var ok = true;
    for(var position = 0u; position < 32u; position++) {
        ok = impulse_ok(32u, position, false, ctx) && ok;
    }
    return ok;
}

@expects(true)
fn test_fft_every_impulse_64(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 64u {
        return true;
    }
    var ok = true;
    for(var position = 0u; position < 64u; position++) {
        ok = impulse_ok(64u, position, false, ctx) && ok;
    }
    return ok;
}

// Move the impulse between the start, end and interior of each supported
// block size, up to 4096 points with 1024 lanes.
@expects(true)
fn test_fft_impulses_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 4u; points <= 4u * WORKGROUP_SIZE; points *= 2u) {
        ok = impulse_ok(points, 1u, false, ctx) && ok;
        ok = impulse_ok(points, points - 1u, false, ctx) && ok;
        ok = impulse_ok(points, (points * 5u) / 7u, false, ctx) && ok;
    }
    return ok;
}

// Try every impulse position with and without an initial pass over pairs.

@expects(true)
fn test_inverse_fft_every_impulse_32(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 32u {
        return true;
    }
    var ok = true;
    for(var position = 0u; position < 32u; position++) {
        ok = impulse_ok(32u, position, true, ctx) && ok;
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_every_impulse_64(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 64u {
        return true;
    }
    var ok = true;
    for(var position = 0u; position < 64u; position++) {
        ok = impulse_ok(64u, position, true, ctx) && ok;
    }
    return ok;
}

// Move the impulse between the start, end and interior of each supported
// block size, up to 4096 points with 1024 lanes.
@expects(true)
fn test_inverse_fft_impulses_at_every_size(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var points = 4u; points <= 4u * WORKGROUP_SIZE; points *= 2u) {
        ok = impulse_ok(points, 1u, true, ctx) && ok;
        ok = impulse_ok(points, points - 1u, true, ctx) && ok;
        ok = impulse_ok(points, (points * 5u) / 7u, true, ctx) && ok;
    }
    return ok;
}

// Generate repeatable real and imaginary parts in the range [-2, 2).
fn scattered_elements(elements: vec4u) -> mat4x2f {
    let real = vec4f((elements * 2654435769u) >> vec4u(24u)) / 64.0 - 2.0;
    let imaginary = vec4f((elements * 1640531527u) >> vec4u(24u)) / 64.0 - 2.0;
    return transpose(mat2x4f(real, imaginary));
}

// Compare four outputs per block with NumPy. Each depends on every input.
// Allow about 1e-6 times the square root of the sum of squared input
// magnitudes, divided by the block size for the inverse.

@expects(true)
fn test_fft_irregular_64(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 64u {
        return true;
    }
    let span = 16u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = fft(scattered_elements(elements), 64u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(64.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(1.14709141, -4.08277432)) < tolerance);
        }

        if elements[k] == 21u {
            ok = ok && all(abs(result[k] - vec2f(6.79330139, -3.47647029)) < tolerance);
        }

        if elements[k] == 33u {
            ok = ok && all(abs(result[k] - vec2f(-2.73396052, -0.645873146)) < tolerance);
        }

        if elements[k] == 62u {
            ok = ok && all(abs(result[k] - vec2f(-5.26586473, -4.17427255)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_irregular_64(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 64u {
        return true;
    }
    let span = 16u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = inverse_fft(scattered_elements(elements), 64u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(64.0) / 64.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(0.00153748944, -0.0801791627)) < tolerance);
        }

        if elements[k] == 21u {
            ok = ok && all(abs(result[k] - vec2f(-0.00793601102, -0.168401194)) < tolerance);
        }

        if elements[k] == 33u {
            ok = ok && all(abs(result[k] - vec2f(-0.0521640915, -0.0195377263)) < tolerance);
        }

        if elements[k] == 62u {
            ok = ok && all(abs(result[k] - vec2f(0.00296714921, 0.020023277)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_fft_irregular_128(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 128u {
        return true;
    }
    let span = 32u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = fft(scattered_elements(elements), 128u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(128.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-3.10519284, -2.87424815)) < tolerance);
        }

        if elements[k] == 42u {
            ok = ok && all(abs(result[k] - vec2f(15.7892958, -0.812313157)) < tolerance);
        }

        if elements[k] == 65u {
            ok = ok && all(abs(result[k] - vec2f(8.93318727, -3.04003624)) < tolerance);
        }

        if elements[k] == 126u {
            ok = ok && all(abs(result[k] - vec2f(-1.78741086, -6.0865701)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_irregular_128(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 128u {
        return true;
    }
    let span = 32u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = inverse_fft(scattered_elements(elements), 128u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(128.0) / 128.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.00867286602, -0.00686861064)) < tolerance);
        }

        if elements[k] == 42u {
            ok = ok && all(abs(result[k] - vec2f(-0.0247817331, -0.154481803)) < tolerance);
        }

        if elements[k] == 65u {
            ok = ok && all(abs(result[k] - vec2f(-0.00737764656, -0.100918455)) < tolerance);
        }

        if elements[k] == 126u {
            ok = ok && all(abs(result[k] - vec2f(0.0164233993, -0.0171637823)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_fft_irregular_256(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 256u {
        return true;
    }
    let span = 64u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = fft(scattered_elements(elements), 256u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(256.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-2.51643491, -1.64476303)) < tolerance);
        }

        if elements[k] == 85u {
            ok = ok && all(abs(result[k] - vec2f(10.7780031, -7.59356283)) < tolerance);
        }

        if elements[k] == 129u {
            ok = ok && all(abs(result[k] - vec2f(-5.48309985, 0.225488403)) < tolerance);
        }

        if elements[k] == 254u {
            ok = ok && all(abs(result[k] - vec2f(2.8398136, -0.338337466)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_irregular_256(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 256u {
        return true;
    }
    let span = 64u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = inverse_fft(scattered_elements(elements), 256u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(256.0) / 256.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.00913910927, -0.00573414098)) < tolerance);
        }

        if elements[k] == 85u {
            ok = ok && all(abs(result[k] - vec2f(0.01409839, -0.0576655395)) < tolerance);
        }

        if elements[k] == 129u {
            ok = ok && all(abs(result[k] - vec2f(-0.0164447789, 0.00585439393)) < tolerance);
        }

        if elements[k] == 254u {
            ok = ok && all(abs(result[k] - vec2f(-0.0142423341, -0.0266569867)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_fft_irregular_512(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 512u {
        return true;
    }
    let span = 128u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = fft(scattered_elements(elements), 512u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(512.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.255810704, -1.91895537)) < tolerance);
        }

        if elements[k] == 170u {
            ok = ok && all(abs(result[k] - vec2f(2.50418895, -6.97636311)) < tolerance);
        }

        if elements[k] == 257u {
            ok = ok && all(abs(result[k] - vec2f(-11.7415313, 0.100590097)) < tolerance);
        }

        if elements[k] == 510u {
            ok = ok && all(abs(result[k] - vec2f(-3.51450656, 1.77670006)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_irregular_512(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 512u {
        return true;
    }
    let span = 128u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = inverse_fft(scattered_elements(elements), 512u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(512.0) / 512.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.00403402272, -0.00728235214)) < tolerance);
        }

        if elements[k] == 170u {
            ok = ok && all(abs(result[k] - vec2f(0.00584372679, -0.0126729765)) < tolerance);
        }

        if elements[k] == 257u {
            ok = ok && all(abs(result[k] - vec2f(-0.00797844745, 0.0151506959)) < tolerance);
        }

        if elements[k] == 510u {
            ok = ok && all(abs(result[k] - vec2f(-0.0112520997, -0.000917711798)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_fft_irregular_1024(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 1024u {
        return true;
    }
    let span = 256u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = fft(scattered_elements(elements), 1024u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(1024.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-2.09897709, -3.06407368)) < tolerance);
        }

        if elements[k] == 341u {
            ok = ok && all(abs(result[k] - vec2f(-3.11006821, -3.04696916)) < tolerance);
        }

        if elements[k] == 513u {
            ok = ok && all(abs(result[k] - vec2f(3.07063013, -7.2106823)) < tolerance);
        }

        if elements[k] == 1022u {
            ok = ok && all(abs(result[k] - vec2f(-4.87847371, -4.49066798)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_irregular_1024(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 1024u {
        return true;
    }
    let span = 256u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = inverse_fft(scattered_elements(elements), 1024u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(1024.0) / 1024.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.000898731754, -0.00184120889)) < tolerance);
        }

        if elements[k] == 341u {
            ok = ok && all(abs(result[k] - vec2f(-0.000915435393, -0.000853815226)) < tolerance);
        }

        if elements[k] == 513u {
            ok = ok && all(abs(result[k] - vec2f(0.00315069072, -0.00688965345)) < tolerance);
        }

        if elements[k] == 1022u {
            ok = ok && all(abs(result[k] - vec2f(0.000494426742, 0.000873143271)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_fft_irregular_2048(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 2048u {
        return true;
    }
    let span = 512u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = fft(scattered_elements(elements), 2048u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(2048.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-3.80823262, -2.26247807)) < tolerance);
        }

        if elements[k] == 682u {
            ok = ok && all(abs(result[k] - vec2f(-2.5381722, -6.91767912)) < tolerance);
        }

        if elements[k] == 1025u {
            ok = ok && all(abs(result[k] - vec2f(-0.760820212, 2.83401139)) < tolerance);
        }

        if elements[k] == 2046u {
            ok = ok && all(abs(result[k] - vec2f(2.05860867, -4.62342747)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_irregular_2048(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 2048u {
        return true;
    }
    let span = 512u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = inverse_fft(scattered_elements(elements), 2048u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(2048.0) / 2048.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.000840769983, -0.0000860070197)) < tolerance);
        }

        if elements[k] == 682u {
            ok = ok && all(abs(result[k] - vec2f(0.0014322774, -0.000706153709)) < tolerance);
        }

        if elements[k] == 1025u {
            ok = ok && all(abs(result[k] - vec2f(-0.00332929023, -0.00157400136)) < tolerance);
        }

        if elements[k] == 2046u {
            ok = ok && all(abs(result[k] - vec2f(0.000312037339, -0.00295067562)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_fft_irregular_4096(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 4096u {
        return true;
    }
    let span = 1024u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = fft(scattered_elements(elements), 4096u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(4096.0));
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(0.790301933, -2.67452728)) < tolerance);
        }

        if elements[k] == 1365u {
            ok = ok && all(abs(result[k] - vec2f(16.4238848, -12.6302467)) < tolerance);
        }

        if elements[k] == 2049u {
            ok = ok && all(abs(result[k] - vec2f(-8.00998077, 4.4251043)) < tolerance);
        }

        if elements[k] == 4094u {
            ok = ok && all(abs(result[k] - vec2f(1.54965888, -1.22602328)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_irregular_4096(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 4096u {
        return true;
    }
    let span = 1024u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let result = inverse_fft(scattered_elements(elements), 4096u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.0000017 * sqrt(4096.0) / 4096.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.000319787042, -0.00116569261)) < tolerance);
        }

        if elements[k] == 1365u {
            ok = ok && all(abs(result[k] - vec2f(0.00211080851, -0.00498248529)) < tolerance);
        }

        if elements[k] == 2049u {
            ok = ok && all(abs(result[k] - vec2f(-0.00205309553, 0.000982813909)) < tolerance);
        }

        if elements[k] == 4094u {
            ok = ok && all(abs(result[k] - vec2f(-0.000673425714, -0.00135108249)) < tolerance);
        }
    }
    return ok;
}

// Real and imaginary parts from 0 to 1 have a large average, so element 0 of
// the result is far larger than the rest. Its magnitude is at least
// 0.68 * points, or 0.68 for the inverse. Allow the documented 2^-20 of that.
// The expected values are direct sums in double precision by Python 3.14.8
// (`math.fsum`) and agree with NumPy 2.4.4 (`numpy.fft`) to within 2e-13.

@expects(true)
fn test_fft_positive_64(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 64u {
        return true;
    }
    let span = 16u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = fft(0.25 * scattered_elements(elements) + half, 64u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68 * 64.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(31.8359375, 30.9179688)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(0.286772853, -1.02069358)) < tolerance);
        }

        if elements[k] == 21u {
            ok = ok && all(abs(result[k] - vec2f(1.69832535, -0.869117574)) < tolerance);
        }

        if elements[k] == 33u {
            ok = ok && all(abs(result[k] - vec2f(-0.683490129, -0.161468287)) < tolerance);
        }

        if elements[k] == 62u {
            ok = ok && all(abs(result[k] - vec2f(-1.31646618, -1.04356814)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_positive_64(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 64u {
        return true;
    }
    let span = 16u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = inverse_fft(0.25 * scattered_elements(elements) + half, 64u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(0.497436523, 0.483093262)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(0.000384372359, -0.0200447907)) < tolerance);
        }

        if elements[k] == 21u {
            ok = ok && all(abs(result[k] - vec2f(-0.00198400275, -0.0421002984)) < tolerance);
        }

        if elements[k] == 33u {
            ok = ok && all(abs(result[k] - vec2f(-0.0130410229, -0.00488443157)) < tolerance);
        }

        if elements[k] == 62u {
            ok = ok && all(abs(result[k] - vec2f(0.000741787303, 0.00500581925)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_fft_positive_128(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 128u {
        return true;
    }
    let span = 32u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = fft(0.25 * scattered_elements(elements) + half, 128u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68 * 128.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(63.1367188, 63.3671875)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.776298209, -0.718562037)) < tolerance);
        }

        if elements[k] == 42u {
            ok = ok && all(abs(result[k] - vec2f(3.94732394, -0.203078289)) < tolerance);
        }

        if elements[k] == 65u {
            ok = ok && all(abs(result[k] - vec2f(2.23329682, -0.76000906)) < tolerance);
        }

        if elements[k] == 126u {
            ok = ok && all(abs(result[k] - vec2f(-0.446852716, -1.52164253)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_positive_128(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 128u {
        return true;
    }
    let span = 32u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = inverse_fft(0.25 * scattered_elements(elements) + half, 128u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(0.493255615, 0.495056152)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.00216821651, -0.00171715266)) < tolerance);
        }

        if elements[k] == 42u {
            ok = ok && all(abs(result[k] - vec2f(-0.00619543329, -0.0386204507)) < tolerance);
        }

        if elements[k] == 65u {
            ok = ok && all(abs(result[k] - vec2f(-0.00184441164, -0.0252296138)) < tolerance);
        }

        if elements[k] == 126u {
            ok = ok && all(abs(result[k] - vec2f(0.00410584981, -0.00429094558)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_fft_positive_256(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 256u {
        return true;
    }
    let span = 64u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = fft(0.25 * scattered_elements(elements) + half, 256u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68 * 256.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(127.136719, 126.867188)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.629108727, -0.411190757)) < tolerance);
        }

        if elements[k] == 85u {
            ok = ok && all(abs(result[k] - vec2f(2.69450078, -1.89839071)) < tolerance);
        }

        if elements[k] == 129u {
            ok = ok && all(abs(result[k] - vec2f(-1.37077496, 0.0563721008)) < tolerance);
        }

        if elements[k] == 254u {
            ok = ok && all(abs(result[k] - vec2f(0.7099534, -0.0845843665)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_positive_256(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 256u {
        return true;
    }
    let span = 64u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = inverse_fft(0.25 * scattered_elements(elements) + half, 256u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(0.496627808, 0.495574951)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.00228477732, -0.00143353525)) < tolerance);
        }

        if elements[k] == 85u {
            ok = ok && all(abs(result[k] - vec2f(0.00352459749, -0.0144163849)) < tolerance);
        }

        if elements[k] == 129u {
            ok = ok && all(abs(result[k] - vec2f(-0.00411119473, 0.00146359848)) < tolerance);
        }

        if elements[k] == 254u {
            ok = ok && all(abs(result[k] - vec2f(-0.00356058353, -0.00666424668)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_fft_positive_512(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 512u {
        return true;
    }
    let span = 128u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = fft(0.25 * scattered_elements(elements) + half, 512u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68 * 512.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(254.738281, 254.265625)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.0639526761, -0.479738841)) < tolerance);
        }

        if elements[k] == 170u {
            ok = ok && all(abs(result[k] - vec2f(0.626047238, -1.74409078)) < tolerance);
        }

        if elements[k] == 257u {
            ok = ok && all(abs(result[k] - vec2f(-2.93538283, 0.0251475242)) < tolerance);
        }

        if elements[k] == 510u {
            ok = ok && all(abs(result[k] - vec2f(-0.87862664, 0.444175016)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_positive_512(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 512u {
        return true;
    }
    let span = 128u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = inverse_fft(0.25 * scattered_elements(elements) + half, 512u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(0.497535706, 0.496612549)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.00100850568, -0.00182058803)) < tolerance);
        }

        if elements[k] == 170u {
            ok = ok && all(abs(result[k] - vec2f(0.0014609317, -0.00316824412)) < tolerance);
        }

        if elements[k] == 257u {
            ok = ok && all(abs(result[k] - vec2f(-0.00199461186, 0.00378767398)) < tolerance);
        }

        if elements[k] == 510u {
            ok = ok && all(abs(result[k] - vec2f(-0.00281302493, -0.000229427949)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_fft_positive_1024(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 1024u {
        return true;
    }
    let span = 256u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = fft(0.25 * scattered_elements(elements) + half, 1024u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68 * 1024.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(509.375, 509.628906)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.524744273, -0.766018421)) < tolerance);
        }

        if elements[k] == 341u {
            ok = ok && all(abs(result[k] - vec2f(-0.777517052, -0.761742289)) < tolerance);
        }

        if elements[k] == 513u {
            ok = ok && all(abs(result[k] - vec2f(0.767657533, -1.80267058)) < tolerance);
        }

        if elements[k] == 1022u {
            ok = ok && all(abs(result[k] - vec2f(-1.21961843, -1.122667)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_positive_1024(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 1024u {
        return true;
    }
    let span = 256u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = inverse_fft(0.25 * scattered_elements(elements) + half, 1024u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(0.497436523, 0.497684479)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.000224682939, -0.000460302224)) < tolerance);
        }

        if elements[k] == 341u {
            ok = ok && all(abs(result[k] - vec2f(-0.000228858848, -0.000213453807)) < tolerance);
        }

        if elements[k] == 513u {
            ok = ok && all(abs(result[k] - vec2f(0.000787672681, -0.00172241336)) < tolerance);
        }

        if elements[k] == 1022u {
            ok = ok && all(abs(result[k] - vec2f(0.000123606685, 0.000218285818)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_fft_positive_2048(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 2048u {
        return true;
    }
    let span = 512u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = fft(0.25 * scattered_elements(elements) + half, 2048u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68 * 2048.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(1019.35156, 1019.65234)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.952058156, -0.565619519)) < tolerance);
        }

        if elements[k] == 682u {
            ok = ok && all(abs(result[k] - vec2f(-0.634543051, -1.72941978)) < tolerance);
        }

        if elements[k] == 1025u {
            ok = ok && all(abs(result[k] - vec2f(-0.190205053, 0.708502847)) < tolerance);
        }

        if elements[k] == 2046u {
            ok = ok && all(abs(result[k] - vec2f(0.514652167, -1.15585687)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_positive_2048(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 2048u {
        return true;
    }
    let span = 512u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = inverse_fft(0.25 * scattered_elements(elements) + half, 2048u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(0.497730255, 0.497877121)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.000210192496, -0.0000215017549)) < tolerance);
        }

        if elements[k] == 682u {
            ok = ok && all(abs(result[k] - vec2f(0.000358069351, -0.000176538427)) < tolerance);
        }

        if elements[k] == 1025u {
            ok = ok && all(abs(result[k] - vec2f(-0.000832322557, -0.00039350034)) < tolerance);
        }

        if elements[k] == 2046u {
            ok = ok && all(abs(result[k] - vec2f(0.0000780093349, -0.000737668905)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_fft_positive_4096(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 4096u {
        return true;
    }
    let span = 1024u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = fft(0.25 * scattered_elements(elements) + half, 4096u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68 * 4096.0);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(2040.13281, 2038.87109)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(0.197575483, -0.668631819)) < tolerance);
        }

        if elements[k] == 1365u {
            ok = ok && all(abs(result[k] - vec2f(4.10597119, -3.15756167)) < tolerance);
        }

        if elements[k] == 2049u {
            ok = ok && all(abs(result[k] - vec2f(-2.00249519, 1.10627607)) < tolerance);
        }

        if elements[k] == 4094u {
            ok = ok && all(abs(result[k] - vec2f(0.387414721, -0.306505819)) < tolerance);
        }
    }
    return ok;
}

@expects(true)
fn test_inverse_fft_positive_4096(ctx: WorkgroupContext) -> bool {
    if 4u * WORKGROUP_SIZE < 4096u {
        return true;
    }
    let span = 1024u;
    let elements = ctx.index % span + span * vec4u(0u, 1u, 2u, 3u);
    let half = mat4x2f(vec2f(0.5), vec2f(0.5), vec2f(0.5), vec2f(0.5));
    let result = inverse_fft(0.25 * scattered_elements(elements) + half, 4096u, ctx);
    if (ctx.index / span + 1u) * span > WORKGROUP_SIZE {
        return true;
    }

    var ok = true;
    let tolerance = vec2f(0.00000095367431640625 * 0.68);
    for(var k = 0u; k < 4u; k++) {
        if elements[k] == 0u {
            ok = ok && all(abs(result[k] - vec2f(0.4980793, 0.497771263)) < tolerance);
        }

        if elements[k] == 1u {
            ok = ok && all(abs(result[k] - vec2f(-0.0000799467604, -0.000291423153)) < tolerance);
        }

        if elements[k] == 1365u {
            ok = ok && all(abs(result[k] - vec2f(0.000527702128, -0.00124562132)) < tolerance);
        }

        if elements[k] == 2049u {
            ok = ok && all(abs(result[k] - vec2f(-0.000513273883, 0.000245703477)) < tolerance);
        }

        if elements[k] == 4094u {
            ok = ok && all(abs(result[k] - vec2f(-0.000168356428, -0.000337770623)) < tolerance);
        }
    }
    return ok;
}

fn scattered(ctx: WorkgroupContext) -> mat4x2f {
    return scattered_elements(ctx.index + WORKGROUP_SIZE * vec4u(0u, 1u, 2u, 3u));
}

@expects(true)
fn test_round_trip_at_every_size(ctx: WorkgroupContext) -> bool {
    let x = scattered(ctx);
    var ok = true;
    for(var points = 4u; points <= 4u * WORKGROUP_SIZE; points *= 2u) {
        let span = points / 4u;
        let whole = ctx.index < WORKGROUP_SIZE / span * span;
        let back = inverse_fft(fft(x, points, ctx), points, ctx);
        ok = ok && (!whole || approx_eq_abs_mat4x2f(back, x, 0.00001));
    }
    return ok;
}

// Check how columns map to positions within and across blocks.

@expects(vec4u(0u, 1u, 2u, 3u))
fn test_fft_index_4_points(ctx: WorkgroupContext) -> vec4u {
    let first = 4u * ctx.index;
    return vec4u(
            fft_index(0u, 4u, ctx),
            fft_index(1u, 4u, ctx),
            fft_index(2u, 4u, ctx),
            fft_index(3u, 4u, ctx),
        ) - first;
}

@expects(true)
fn test_fft_index_16_points(ctx: WorkgroupContext) -> bool {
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
    let positions = vec4u(
            fft_index(0u, 16u, ctx),
            fft_index(1u, 16u, ctx),
            fft_index(2u, 16u, ctx),
            fft_index(3u, 16u, ctx),
        );
    return all(positions == select(vec4u(none), expected[ctx.index], whole));
}

@expects(vec4u(0xffffffffu))
fn test_fft_index_rejects(ctx: WorkgroupContext) -> vec4u {
    return vec4u(
            fft_index(4u, 4u, ctx),
            fft_index(0u, 0u, ctx),
            fft_index(0u, 6u, ctx),
            fft_index(0u, 8192u, ctx),
        );
}

// With no free scratch, an allocation for an invalid size would record a shortfall.
@expects(true)
fn test_invalid_sizes_return_zeros(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let x = scattered(ctx) + mat4x2f(vec2f(5.0), vec2f(5.0), vec2f(5.0), vec2f(5.0));
    let zero = mat4x2f();
    var ok = true;

    ok = approx_eq_abs_mat4x2f(fft(x, 0u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_fft(x, 0u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(fft(x, 1u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_fft(x, 1u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(fft(x, 2u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_fft(x, 2u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(fft(x, 6u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_fft(x, 6u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(fft(x, 12u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_fft(x, 12u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(fft(x, 8192u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_fft(x, 8192u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(fft(x, 2147483648u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_fft(x, 2147483648u, ctx), zero, 0.0) && ok;

    ok = approx_eq_abs_mat4x2f(fft(x, 4294967295u, ctx), zero, 0.0) && ok;
    ok = approx_eq_abs_mat4x2f(inverse_fft(x, 4294967295u, ctx), zero, 0.0) && ok;

    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && ok && missing == 0u;
}

// Each pair of lanes needs 8 words for one 8-point transform. Leave exactly
// that much space per pair, then repeat with one word missing in total.
// The 2048-word pool also holds the surrounding allocations for up to 256 lanes.

fn busy_words() -> u32 {
    return 4u * (WORKGROUP_SIZE / 2u * 2u);
}

@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
fn test_fft_exact_scratch(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(busy_words(), ctx);
    var ok = true;
    for(var round = 0u; round < 2u; round++) {
        let result = fft(pick_8(input_8, 7.0, ctx), 8u, ctx);
        let scale = f32(ctx.index / 2u + 1u);
        ok = ok && approx_eq_abs_mat4x2f(result, pick_8(forward_8, 0.0, ctx), 0.000005 * scale);
    }
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && ok && missing == 0u;
}

@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
fn test_fft_short_scratch(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(busy_words() - 1u, ctx);
    let result = fft(pick_8(input_8, 7.0, ctx), 8u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && missing == 1u
        && approx_eq_abs_mat4x2f(result, mat4x2f(), 0.0);
}

@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
fn test_inverse_fft_exact_scratch(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(busy_words(), ctx);
    var ok = true;
    for(var round = 0u; round < 2u; round++) {
        let result = inverse_fft(pick_8(input_8, 7.0, ctx), 8u, ctx);
        let scale = f32(ctx.index / 2u + 1u);
        ok = ok && approx_eq_abs_mat4x2f(result, pick_8(inverse_8, 0.0, ctx), 0.000005 * scale);
    }
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && ok && missing == 0u;
}

@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
fn test_inverse_fft_short_scratch(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = hold_scratch_except(busy_words() - 1u, ctx);
    let result = inverse_fft(pick_8(input_8, 7.0, ctx), 8u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && missing == 1u
        && approx_eq_abs_mat4x2f(result, mat4x2f(), 0.0);
}

// Keep the entire pool occupied while each lane transforms its own 4 samples.
@expects(true)
fn test_4_points_need_no_scratch(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let ones = mat4x2f(vec2f(1.0), vec2f(1.0), vec2f(1.0), vec2f(1.0));
    let result = fft(ones, 4u, ctx);
    let missing = scratch_max_missing(ctx);
    return release_held_scratch(held, ctx) && missing == 0u && approx_eq_abs_mat4x2f(
            result,
            mat4x2f(vec2f(4.0), vec2f(0.0), vec2f(0.0), vec2f(0.0)),
            0.0,
        );
}

// The held words must survive both the 4-point inverse and invalid sizes.
@expects(true)
fn test_raw_transforms_without_scratch(ctx: WorkgroupContext) -> bool {
    let held = hold_scratch_except(0u, ctx);
    let x = mat4x2f(vec2f(0.0), vec2f(0.0, 4.0), vec2f(0.0), vec2f(0.0));
    let spiral = mat4x2f(vec2f(0.0, 1.0), vec2f(-1.0, 0.0), vec2f(0.0, -1.0), vec2f(1.0, 0.0));
    let four = raw_inverse_fft(&scratch, held, x, 4u, ctx);
    let invalid = raw_fft(&scratch, held, x, 6u, ctx);
    let invalid_inverse = raw_inverse_fft(&scratch, held, x, 0u, ctx);
    return release_held_scratch(held, ctx) && approx_eq_abs_mat4x2f(four, spiral, 0.0)
        && approx_eq_abs_mat4x2f(invalid, mat4x2f(), 0.0)
        && approx_eq_abs_mat4x2f(invalid_inverse, mat4x2f(), 0.0);
}

// Reuse one region for both directions with live allocations on either side.
@expects(true)
@pipeline_override(SCRATCH_SIZE, 2048u)
fn test_raw_transforms_share_a_region(ctx: WorkgroupContext) -> bool {
    if WORKGROUP_SIZE < 2u || WORKGROUP_SIZE > 256u {
        return true;
    }
    let held = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[held.first + ctx.index] = 1000u + ctx.index;
    let region = scratch_acquire(busy_words(), ctx);
    let after = scratch_acquire(WORKGROUP_SIZE, ctx);
    scratch[after.first + ctx.index] = 5000u + ctx.index;

    let forward = raw_fft(&scratch, region, pick_8(input_8, 7.0, ctx), 8u, ctx);
    let inverse = raw_inverse_fft(&scratch, region, pick_8(input_8, 7.0, ctx), 8u, ctx);

    // Read the next lane's words to detect writes past either end of the region.
    let next = (ctx.index + 1u) % WORKGROUP_SIZE;
    let intact = scratch[held.first + next] == 1000u + next
        && scratch[after.first + next] == 5000u + next;
    let released = scratch_release(after, ctx);
    let released_region = scratch_release(region, ctx);
    let released_held = scratch_release(held, ctx);
    let tolerance = 0.000005 * f32(ctx.index / 2u + 1u);
    return intact && released && released_region && released_held
        && approx_eq_abs_mat4x2f(forward, pick_8(forward_8, 0.0, ctx), tolerance)
        && approx_eq_abs_mat4x2f(inverse, pick_8(inverse_8, 0.0, ctx), tolerance);
}

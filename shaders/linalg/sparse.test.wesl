// Generated from src/shaders/linalg/sparse.test.wesl.j2. Do not edit.
import nibe_gpu::graphs::csr::CsrLayout;
import nibe_gpu::linalg::sparse::{block_csr_matvec, block_csr_matvec_offsets, csr_matvec};
import nibe_gpu::math::float::comparison::approx_eq_abs_f32;

@expects(vec2u(49u, 17u))
fn test_block_row_starts() -> vec2u {
    // Three preceding 3-by-4 blocks, then the last row of the fourth.
    return block_csr_matvec_offsets(5u, 9u, vec2u(3u, 4u), 3u, 2u, 2u);
}

@group(1) @binding(0)
var<storage, read_write> packed: array<u32>;
@group(1) @binding(1)
var<storage, read> matrix: array<u32>;
@group(1) @binding(2)
var<storage, read_write> input_words: array<u32>;
@group(1) @binding(3)
var<storage, read> x: array<u32>;
@group(1) @binding(4)
var<storage, read_write> y: array<u32>;

fn prepare_scalar(lane: u32) {
    if lane != 0u {
        return;
    }

    packed[1] = 0u;

    packed[2] = 0u;

    packed[3] = 5u;

    packed[4] = 5u;

    packed[5] = 5u;

    packed[6] = 6u;

    packed[7] = 7u;

    packed[8] = 7u;

    packed[10] = 4u;

    packed[11] = 1u;

    packed[12] = 0u;

    packed[13] = 4u;

    packed[14] = 2u;

    packed[15] = 3u;

    packed[16] = 3u;

    packed[18] = bitcast<u32>(2.0);

    packed[19] = bitcast<u32>(3.0);

    packed[20] = bitcast<u32>(0.5);

    packed[21] = bitcast<u32>(4.0);

    packed[22] = bitcast<u32>(-1.0);

    packed[23] = bitcast<u32>(-7.0);

    packed[24] = bitcast<u32>(-7.0);

    input_words[2] = bitcast<u32>(2.0);

    input_words[3] = bitcast<u32>(-3.0);

    input_words[4] = bitcast<u32>(4.0);

    input_words[5] = bitcast<u32>(1.0);

    input_words[6] = bitcast<u32>(5.0);
}

fn multiply_scalar(@builtin(global_invocation_id) id: vec3u) {
    let csr = CsrLayout(7u, 1u, 10u, 18u);

    csr_matvec(csr, &matrix, &x, 2u, &y, 1u, id.x);
}

@buffer(packed, 37u, 0x42000000u)
@buffer(input_words, 8u, 0x42000000u)
@buffer(y, 10u, 0x42000000u)
@buffer_view(matrix, packed)
@buffer_view(x, input_words)
@expects(array<f32, 10>(32.0, 0.0, 18.0, 0.0, 0.0, -7.0, -7.0, 0.0, 32.0, 32.0))
@setup(prepare_scalar)
@setup(multiply_scalar, 10, 1, 1)
fn test_matvec_scalar(lane: u32) -> array<f32, 10> {
    var actual: array<f32, 10>;
    for(var i = 0u; i < 10u; i++) {
        actual[i] = bitcast<f32>(y[i]);
    }
    return actual;
}

fn prepare_singleton(lane: u32) {
    if lane != 0u {
        return;
    }

    packed[1] = 0u;

    packed[2] = 1u;

    packed[10] = 0u;

    packed[18] = bitcast<u32>(-0.5);

    input_words[2] = bitcast<u32>(7.0);
}

fn multiply_singleton(@builtin(global_invocation_id) id: vec3u) {
    let csr = CsrLayout(1u, 1u, 10u, 18u);

    csr_matvec(csr, &matrix, &x, 2u, &y, 1u, id.x);
}

@buffer(packed, 37u, 0x42000000u)
@buffer(input_words, 8u, 0x42000000u)
@buffer(y, 4u, 0x42000000u)
@buffer_view(matrix, packed)
@buffer_view(x, input_words)
@expects(array<f32, 4>(32.0, -3.5, 32.0, 32.0))
@setup(prepare_singleton)
@setup(multiply_singleton, 4, 1, 1)
fn test_matvec_singleton(lane: u32) -> array<f32, 4> {
    var actual: array<f32, 4>;
    for(var i = 0u; i < 4u; i++) {
        actual[i] = bitcast<f32>(y[i]);
    }
    return actual;
}

fn prepare_cancellation(lane: u32) {
    if lane != 0u {
        return;
    }

    packed[1] = 0u;

    packed[2] = 3u;

    packed[10] = 0u;

    packed[11] = 1u;

    packed[12] = 2u;

    packed[18] = bitcast<u32>(1024.0);

    packed[19] = bitcast<u32>(7.0625);

    packed[20] = bitcast<u32>(-524286.0);

    input_words[2] = bitcast<u32>(1024.0);

    input_words[3] = bitcast<u32>(1.0);

    input_words[4] = bitcast<u32>(2.0);
}

fn multiply_cancellation(@builtin(global_invocation_id) id: vec3u) {
    let csr = CsrLayout(1u, 1u, 10u, 18u);

    csr_matvec(csr, &matrix, &x, 2u, &y, 1u, id.x);
}

@buffer(packed, 37u, 0x42000000u)
@buffer(input_words, 8u, 0x42000000u)
@buffer(y, 4u, 0x42000000u)
@buffer_view(matrix, packed)
@buffer_view(x, input_words)

// Exact products sum to 1048576 + 7.0625 - 1048572 = 11.0625.
// Adding the small term first to either large term can lose low bits.
// Allow one f32 spacing at 2^20. The final subtraction is exact.
@expects(vec4<bool>(true))
@setup(prepare_cancellation)
@setup(multiply_cancellation, 4, 1, 1)
fn test_matvec_cancellation(lane: u32) -> vec4<bool> {
    return vec4(
            bitcast<f32>(y[0]) == 32.0,
            approx_eq_abs_f32(bitcast<f32>(y[1]), 11.0625, 0.125),
            bitcast<f32>(y[2]) == 32.0,
            bitcast<f32>(y[3]) == 32.0,
        );
}

fn prepare_wide_repeated(lane: u32) {
    if lane != 0u {
        return;
    }

    packed[1] = 0u;

    packed[2] = 2u;

    packed[10] = 1u;

    packed[11] = 1u;

    packed[18] = bitcast<u32>(1.0);

    packed[19] = bitcast<u32>(2.0);

    packed[20] = bitcast<u32>(3.0);

    packed[21] = bitcast<u32>(-2.0);

    packed[22] = bitcast<u32>(1.0);

    packed[23] = bitcast<u32>(2.0);

    packed[24] = bitcast<u32>(2.0);

    packed[25] = bitcast<u32>(3.0);

    packed[26] = bitcast<u32>(-1.0);

    packed[27] = bitcast<u32>(1.0);

    packed[28] = bitcast<u32>(-1.0);

    packed[29] = bitcast<u32>(-2.0);

    input_words[2] = bitcast<u32>(5.0);

    input_words[3] = bitcast<u32>(6.0);

    input_words[4] = bitcast<u32>(7.0);

    input_words[5] = bitcast<u32>(2.0);

    input_words[6] = bitcast<u32>(-1.0);

    input_words[7] = bitcast<u32>(3.0);
}

fn multiply_wide_repeated(@builtin(global_invocation_id) id: vec3u) {
    let csr = CsrLayout(1u, 1u, 10u, 18u);

    block_csr_matvec(csr, vec2u(2u, 3u), &matrix, &x, 2u, &y, 1u, id.x);
}

@buffer(packed, 37u, 0x42000000u)
@buffer(input_words, 8u, 0x42000000u)
@buffer(y, 5u, 0x42000000u)
@buffer_view(matrix, packed)
@buffer_view(x, input_words)
@expects(array<f32, 5>(32.0, 7.0, -2.0, 32.0, 32.0))
@setup(prepare_wide_repeated)
@setup(multiply_wide_repeated, 5, 1, 1)
fn test_matvec_wide_repeated(lane: u32) -> array<f32, 5> {
    var actual: array<f32, 5>;
    for(var i = 0u; i < 5u; i++) {
        actual[i] = bitcast<f32>(y[i]);
    }
    return actual;
}

fn prepare_square(lane: u32) {
    if lane != 0u {
        return;
    }

    packed[1] = 0u;

    packed[2] = 1u;

    packed[10] = 0u;

    packed[18] = bitcast<u32>(1.0);

    packed[19] = bitcast<u32>(2.0);

    packed[20] = bitcast<u32>(-3.0);

    packed[21] = bitcast<u32>(4.0);

    input_words[2] = bitcast<u32>(5.0);

    input_words[3] = bitcast<u32>(-2.0);
}

fn multiply_square(@builtin(global_invocation_id) id: vec3u) {
    let csr = CsrLayout(1u, 1u, 10u, 18u);

    block_csr_matvec(csr, vec2u(2u, 2u), &matrix, &x, 2u, &y, 1u, id.x);
}

@buffer(packed, 37u, 0x42000000u)
@buffer(input_words, 8u, 0x42000000u)
@buffer(y, 5u, 0x42000000u)
@buffer_view(matrix, packed)
@buffer_view(x, input_words)
@expects(array<f32, 5>(32.0, 1.0, -23.0, 32.0, 32.0))
@setup(prepare_square)
@setup(multiply_square, 5, 1, 1)
fn test_matvec_square(lane: u32) -> array<f32, 5> {
    var actual: array<f32, 5>;
    for(var i = 0u; i < 5u; i++) {
        actual[i] = bitcast<f32>(y[i]);
    }
    return actual;
}

fn prepare_rectangular(lane: u32) {
    if lane != 0u {
        return;
    }

    packed[1] = 0u;

    packed[2] = 2u;

    packed[3] = 2u;

    packed[4] = 3u;

    packed[10] = 1u;

    packed[11] = 0u;

    packed[12] = 0u;

    packed[18] = bitcast<u32>(1.0);

    packed[19] = bitcast<u32>(2.0);

    packed[20] = bitcast<u32>(3.0);

    packed[21] = bitcast<u32>(4.0);

    packed[22] = bitcast<u32>(-1.0);

    packed[23] = bitcast<u32>(2.0);

    packed[24] = bitcast<u32>(2.0);

    packed[25] = bitcast<u32>(0.0);

    packed[26] = bitcast<u32>(1.0);

    packed[27] = bitcast<u32>(-2.0);

    packed[28] = bitcast<u32>(3.0);

    packed[29] = bitcast<u32>(1.0);

    packed[30] = bitcast<u32>(0.0);

    packed[31] = bitcast<u32>(3.0);

    packed[32] = bitcast<u32>(-1.0);

    packed[33] = bitcast<u32>(0.0);

    packed[34] = bitcast<u32>(2.0);

    packed[35] = bitcast<u32>(2.0);

    input_words[2] = bitcast<u32>(2.0);

    input_words[3] = bitcast<u32>(-1.0);

    input_words[4] = bitcast<u32>(3.0);

    input_words[5] = bitcast<u32>(4.0);
}

fn multiply_rectangular(@builtin(global_invocation_id) id: vec3u) {
    let csr = CsrLayout(3u, 1u, 10u, 18u);

    block_csr_matvec(csr, vec2u(3u, 2u), &matrix, &x, 2u, &y, 1u, id.x);
}

@buffer(packed, 37u, 0x42000000u)
@buffer(input_words, 8u, 0x42000000u)
@buffer(y, 12u, 0x42000000u)
@buffer_view(matrix, packed)
@buffer_view(x, input_words)
@expects(array<f32, 12>(32.0, 15.0, 29.0, 10.0, 0.0, 0.0, 0.0, -3.0, -2.0, 2.0, 32.0, 32.0))
@setup(prepare_rectangular)
@setup(multiply_rectangular, 12, 1, 1)
fn test_matvec_rectangular(lane: u32) -> array<f32, 12> {
    var actual: array<f32, 12>;
    for(var i = 0u; i < 12u; i++) {
        actual[i] = bitcast<f32>(y[i]);
    }
    return actual;
}

fn prepare_empty(lane: u32) {
    if lane != 0u {
        return;
    }

    packed[1] = 0u;

    packed[2] = 0u;

    packed[3] = 0u;

    packed[4] = 0u;
}

fn multiply_empty(@builtin(global_invocation_id) id: vec3u) {
    let csr = CsrLayout(3u, 1u, 10u, 18u);

    csr_matvec(csr, &matrix, &x, 2u, &y, 1u, id.x);
}

@buffer(packed, 37u, 0x42000000u)
@buffer(input_words, 8u, 0x42000000u)
@buffer(y, 6u, 0x42000000u)
@buffer_view(matrix, packed)
@buffer_view(x, input_words)
@expects(array<f32, 6>(32.0, 0.0, 0.0, 0.0, 32.0, 32.0))
@setup(prepare_empty)
@setup(multiply_empty, 6, 1, 1)
fn test_matvec_empty(lane: u32) -> array<f32, 6> {
    var actual: array<f32, 6>;
    for(var i = 0u; i < 6u; i++) {
        actual[i] = bitcast<f32>(y[i]);
    }
    return actual;
}

fn prepare_zero_rows(lane: u32) {
    if lane != 0u {
        return;
    }

    packed[1] = 0u;
}

fn multiply_zero_rows(@builtin(global_invocation_id) id: vec3u) {
    let csr = CsrLayout(0u, 1u, 10u, 18u);

    block_csr_matvec(csr, vec2u(3u, 5u), &matrix, &x, 2u, &y, 1u, id.x);
}

@buffer(packed, 37u, 0x42000000u)
@buffer(input_words, 8u, 0x42000000u)
@buffer(y, 3u, 0x42000000u)
@buffer_view(matrix, packed)
@buffer_view(x, input_words)
@expects(array<f32, 3>(32.0, 32.0, 32.0))
@setup(prepare_zero_rows)
@setup(multiply_zero_rows, 3, 1, 1)
fn test_matvec_zero_rows(lane: u32) -> array<f32, 3> {
    var actual: array<f32, 3>;
    for(var i = 0u; i < 3u; i++) {
        actual[i] = bitcast<f32>(y[i]);
    }
    return actual;
}

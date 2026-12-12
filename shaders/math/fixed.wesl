// Generated from src/shaders/math/fixed.wesl.j2. Do not edit.
//! Fixed-point interpolation of unsigned bytes.

/// Returns the bilinear blend of four bytes, rounded once to a byte.
///
/// Each corner must be in [0, 255]. As in [`nibe_gpu::math::interpolation::bilinear`],
/// `c00`, `c10`, `c01` and `c11` sit at (0, 0), (1, 0), (0, 1) and (1, 1).
/// Each component of `weight` must be in [0, 256] and gives the position
/// along that axis in steps of 1/256.
///
/// The blend is exact without overflow. If `round_nearest` is true, the
/// result rounds to the nearest integer with ties upward. Otherwise it
/// rounds down.
@must_use
public fn bilinear_byte(
    c00: u32,
    c10: u32,
    c01: u32,
    c11: u32,
    weight: vec2u,
    round_nearest: bool,
) -> u32 {
    // Keep both rows scaled by 256. The final sum is at most 255 × 65536.
    let row0 = c00 * (256u - weight.x) + c10 * weight.x;
    let row1 = c01 * (256u - weight.x) + c11 * weight.x;
    let sum = row0 * (256u - weight.y) + row1 * weight.y;
    return (sum + select(0u, 32768u, round_nearest)) >> 16u;
}

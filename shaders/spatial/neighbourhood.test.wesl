// Generated from src/shaders/spatial/neighbourhood.test.wesl.j2. Do not edit.
import nibe_gpu::spatial::neighbourhood::{neighbour_offset_2d, neighbour_offset_3d};

// Expected offsets list the block in nested loops, z outermost and x
// innermost, numbering cells as they are listed.

@expects(vec3i(-1i, -1i, -1i))
fn test_neighbour_offset_3d_0() -> vec3i {
    return neighbour_offset_3d(0u);
}

@expects(vec3i(0i, -1i, -1i))
fn test_neighbour_offset_3d_1() -> vec3i {
    return neighbour_offset_3d(1u);
}

@expects(vec3i(1i, -1i, -1i))
fn test_neighbour_offset_3d_2() -> vec3i {
    return neighbour_offset_3d(2u);
}

@expects(vec3i(-1i, 0i, -1i))
fn test_neighbour_offset_3d_3() -> vec3i {
    return neighbour_offset_3d(3u);
}

@expects(vec3i(0i, 0i, -1i))
fn test_neighbour_offset_3d_4() -> vec3i {
    return neighbour_offset_3d(4u);
}

@expects(vec3i(1i, 0i, -1i))
fn test_neighbour_offset_3d_5() -> vec3i {
    return neighbour_offset_3d(5u);
}

@expects(vec3i(-1i, 1i, -1i))
fn test_neighbour_offset_3d_6() -> vec3i {
    return neighbour_offset_3d(6u);
}

@expects(vec3i(0i, 1i, -1i))
fn test_neighbour_offset_3d_7() -> vec3i {
    return neighbour_offset_3d(7u);
}

@expects(vec3i(1i, 1i, -1i))
fn test_neighbour_offset_3d_8() -> vec3i {
    return neighbour_offset_3d(8u);
}

@expects(vec3i(-1i, -1i, 0i))
fn test_neighbour_offset_3d_9() -> vec3i {
    return neighbour_offset_3d(9u);
}

@expects(vec3i(0i, -1i, 0i))
fn test_neighbour_offset_3d_10() -> vec3i {
    return neighbour_offset_3d(10u);
}

@expects(vec3i(1i, -1i, 0i))
fn test_neighbour_offset_3d_11() -> vec3i {
    return neighbour_offset_3d(11u);
}

@expects(vec3i(-1i, 0i, 0i))
fn test_neighbour_offset_3d_12() -> vec3i {
    return neighbour_offset_3d(12u);
}

@expects(vec3i(0i, 0i, 0i))
fn test_neighbour_offset_3d_13() -> vec3i {
    return neighbour_offset_3d(13u);
}

@expects(vec3i(1i, 0i, 0i))
fn test_neighbour_offset_3d_14() -> vec3i {
    return neighbour_offset_3d(14u);
}

@expects(vec3i(-1i, 1i, 0i))
fn test_neighbour_offset_3d_15() -> vec3i {
    return neighbour_offset_3d(15u);
}

@expects(vec3i(0i, 1i, 0i))
fn test_neighbour_offset_3d_16() -> vec3i {
    return neighbour_offset_3d(16u);
}

@expects(vec3i(1i, 1i, 0i))
fn test_neighbour_offset_3d_17() -> vec3i {
    return neighbour_offset_3d(17u);
}

@expects(vec3i(-1i, -1i, 1i))
fn test_neighbour_offset_3d_18() -> vec3i {
    return neighbour_offset_3d(18u);
}

@expects(vec3i(0i, -1i, 1i))
fn test_neighbour_offset_3d_19() -> vec3i {
    return neighbour_offset_3d(19u);
}

@expects(vec3i(1i, -1i, 1i))
fn test_neighbour_offset_3d_20() -> vec3i {
    return neighbour_offset_3d(20u);
}

@expects(vec3i(-1i, 0i, 1i))
fn test_neighbour_offset_3d_21() -> vec3i {
    return neighbour_offset_3d(21u);
}

@expects(vec3i(0i, 0i, 1i))
fn test_neighbour_offset_3d_22() -> vec3i {
    return neighbour_offset_3d(22u);
}

@expects(vec3i(1i, 0i, 1i))
fn test_neighbour_offset_3d_23() -> vec3i {
    return neighbour_offset_3d(23u);
}

@expects(vec3i(-1i, 1i, 1i))
fn test_neighbour_offset_3d_24() -> vec3i {
    return neighbour_offset_3d(24u);
}

@expects(vec3i(0i, 1i, 1i))
fn test_neighbour_offset_3d_25() -> vec3i {
    return neighbour_offset_3d(25u);
}

@expects(vec3i(1i, 1i, 1i))
fn test_neighbour_offset_3d_26() -> vec3i {
    return neighbour_offset_3d(26u);
}

@expects(vec2i(-1i, -1i))
fn test_neighbour_offset_2d_0() -> vec2i {
    return neighbour_offset_2d(0u);
}

@expects(vec2i(0i, -1i))
fn test_neighbour_offset_2d_1() -> vec2i {
    return neighbour_offset_2d(1u);
}

@expects(vec2i(1i, -1i))
fn test_neighbour_offset_2d_2() -> vec2i {
    return neighbour_offset_2d(2u);
}

@expects(vec2i(-1i, 0i))
fn test_neighbour_offset_2d_3() -> vec2i {
    return neighbour_offset_2d(3u);
}

@expects(vec2i(0i, 0i))
fn test_neighbour_offset_2d_4() -> vec2i {
    return neighbour_offset_2d(4u);
}

@expects(vec2i(1i, 0i))
fn test_neighbour_offset_2d_5() -> vec2i {
    return neighbour_offset_2d(5u);
}

@expects(vec2i(-1i, 1i))
fn test_neighbour_offset_2d_6() -> vec2i {
    return neighbour_offset_2d(6u);
}

@expects(vec2i(0i, 1i))
fn test_neighbour_offset_2d_7() -> vec2i {
    return neighbour_offset_2d(7u);
}

@expects(vec2i(1i, 1i))
fn test_neighbour_offset_2d_8() -> vec2i {
    return neighbour_offset_2d(8u);
}

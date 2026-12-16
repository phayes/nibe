// Generated from src/shaders/collections/device/brick_grid.test.wesl.j2. Do not edit.
import nibe_gpu::collections::device::brick_grid::{
    RawDeviceBrickGrid,
    brick_grid_allocate,
    brick_grid_entry,
    brick_grid_load,
    brick_grid_lookup,
    brick_grid_reset_word,
    brick_grid_sample,
    brick_grid_word
};

@group(1) @binding(0)
var<storage, read_write> state: array<atomic<u32>>;
@group(1) @binding(1)
var<storage, read_write> voxels: array<u32>;

fn layout_for(limit: u32) -> RawDeviceBrickGrid {
    return RawDeviceBrickGrid(vec3u(2u), 2u, 3u, limit);
}

@expects(array<u32, 7>(18u, 0xffffffffu, 0xffffffffu, 115u, 0xffffffffu, 0xffffffffu, 0xffffffffu))
fn test_addresses() -> array<u32, 7> {
    let grid = RawDeviceBrickGrid(vec3u(3, 2, 4), 2u, 3u, 2u);
    return array<u32, 7>(
            brick_grid_entry(grid, vec3i(9, 0, 9)),
            brick_grid_entry(grid, vec3i(12, 0, 0)),
            brick_grid_entry(grid, vec3i(0, -1, 0)),
            brick_grid_word(grid, 1u, vec3i(4, 4, 3)),
            brick_grid_word(grid, 2u, vec3i(0)),
            brick_grid_word(grid, 0xfffffffeu, vec3i(0)),
            brick_grid_word(grid, 0xffffffffu, vec3i(0)),
        );
}

fn reset_0(lane: u32) {
    if lane != 0u {
        return;
    }
    for(var i = 0u; i < 10u; i++) {
        brick_grid_reset_word(&state, layout_for(0u), i);
    }
}

fn reset_1(lane: u32) {
    if lane != 0u {
        return;
    }
    for(var i = 0u; i < 10u; i++) {
        brick_grid_reset_word(&state, layout_for(1u), i);
    }
}

fn reset_2(lane: u32) {
    if lane != 0u {
        return;
    }
    for(var i = 0u; i < 10u; i++) {
        brick_grid_reset_word(&state, layout_for(2u), i);
    }
}

fn request_points(lane: u32, @builtin(workgroup_id) group: vec3u) {
    let p = vec3i(i32(lane % 4u), i32(group.x % 4u), 0);
    let grid = layout_for(1u);
    brick_grid_allocate(&state, &voxels, grid, p, -7.0);
    brick_grid_allocate(&state, &voxels, grid, p + vec3i(4, 0, 0), -7.0);
    brick_grid_allocate(&state, &voxels, grid, p + vec3i(0, 0, 8), -7.0);
}

// Every invocation requests the low brick first. A workgroup can pause
// after claiming it, so either brick may actually get the one ID.
@buffer(state, array(91u, 91u, 91u, 91u, 91u, 91u, 91u, 91u, 91u, 91u, 91u, 91u, 0xffffffffu))
@buffer(voxels, 68u, 92u)
@expects(true)
@setup(reset_1)
@setup(request_points, 8, 1, 1)
fn test_duplicates_and_exhaustion(lane: u32) -> bool {
    let a = atomicLoad(&state[4]);
    let b = atomicLoad(&state[5]);
    if !((a == 0u && b == 0xfffffffeu) || (b == 0u && a == 0xfffffffeu)) {
        return false;
    }
    let grid = layout_for(1u);
    let refused = select(0i, 4i, a == 0u);
    return atomicLoad(&state[2]) == 1u && atomicLoad(&state[3]) == 1u
        && brick_grid_load(&state, &voxels, grid, vec3i(refused, 0, 0), 6.0) == 6.0
        && bitcast<f32>(voxels[3u + lane % 64u]) == -7.0 && atomicLoad(&state[1]) == 91u
        && atomicLoad(&state[12]) == 0xffffffffu && voxels[2] == 92u && voxels[67] == 92u;
}

fn request_without_capacity(lane: u32) {
    if lane == 0u {
        brick_grid_allocate(&state, &voxels, layout_for(0u), vec3i(7), 5.0);
    }
}

@buffer(state, 13u, 91u)
@buffer(voxels, 4u, 92u)
@expects(vec4u(0u, 1u, 0xfffffffeu, 92u))
@setup(reset_0)
@setup(request_without_capacity)
fn test_zero_capacity() -> vec4u {
    return vec4u(atomicLoad(&state[2]), atomicLoad(&state[3]), atomicLoad(&state[11]), voxels[3]);
}

fn first_build(lane: u32) {
    if lane != 0u {
        return;
    }
    brick_grid_allocate(&state, &voxels, layout_for(1u), vec3i(0), 17.0);
    brick_grid_allocate(&state, &voxels, layout_for(1u), vec3i(7), 17.0);
}

fn rebuild(lane: u32) {
    if lane != 0u {
        return;
    }
    brick_grid_allocate(&state, &voxels, layout_for(1u), vec3i(7), -2.0);
}

@buffer(state, 13u, 91u)
@buffer(voxels, 68u, 92u)
@expects(true)
@setup(reset_1)
@setup(first_build)
@setup(reset_1)
@setup(rebuild)
fn test_rebuild() -> bool {
    let grid = layout_for(1u);
    for(var i = 3u; i <= 66u; i++) {
        if bitcast<f32>(voxels[i]) != -2.0 {
            return false;
        }
    }
    return atomicLoad(&state[2]) == 1u && atomicLoad(&state[3]) == 0u
        && brick_grid_lookup(&state, grid, vec3i(0)) == 0xffffffffu
        && brick_grid_lookup(&state, grid, vec3i(7)) == 66u
        && brick_grid_lookup(&state, grid, vec3i(5, 6, 4)) == 12u
        && brick_grid_load(&state, &voxels, grid, vec3i(8, 7, 7), 9.0) == 9.0
        && brick_grid_sample(&state, &voxels, grid, vec3f(3.5), 6.0) == 5.0
        && brick_grid_sample(&state, &voxels, grid, vec3f(7.25, 5, 5), 6.0) == 0.0;
}

// The eight corners around (3.5, 3.5, 3.5) live in eight different bricks.
// Each move to the next axis doubles, quadruples or multiplies by 16.
fn seed_corners(lane: u32) {
    if lane != 0u {
        return;
    }
    voxels[66] = bitcast<u32>(1.0);
    voxels[127] = bitcast<u32>(2.0);
    voxels[182] = bitcast<u32>(4.0);
    voxels[243] = bitcast<u32>(8.0);
    voxels[274] = bitcast<u32>(16.0);
    voxels[335] = bitcast<u32>(32.0);
    voxels[390] = bitcast<u32>(64.0);
    voxels[451] = bitcast<u32>(128.0);
}

@buffer(state, array(91u, 91u, 8u, 0u, 0u, 1u, 2u, 3u, 4u, 5u, 6u, 7u, 91u))
@buffer(voxels, 516u, 0u)
@expects(vec3f(38.28125, 128.0, 2.0))
@setup(seed_corners)
fn test_eight_brick_interpolation() -> vec3f {
    let grid = layout_for(8u);
    // At the first sample the three linear factors are 1.25, 2.5 and 12.25.
    return vec3f(
            brick_grid_sample(&state, &voxels, grid, vec3f(3.25, 3.5, 3.75), -4.0),
            brick_grid_load(&state, &voxels, grid, vec3i(4), -4.0),
            brick_grid_sample(&state, &voxels, grid, vec3f(-0.25, 0, 0), 8.0),
        );
}

fn allocate_pair(lane: u32, @builtin(workgroup_id) group: vec3u) {
    let x = i32(group.x % 2u) * 4 + i32(lane % 4u);
    brick_grid_allocate(&state, &voxels, layout_for(2u), vec3i(x, 0, 0), 3.5);
}

@buffer(state, 13u, 91u)
@buffer(voxels, 132u, 92u)
@expects(true)
@setup(reset_2)
@setup(allocate_pair, 8, 1, 1)
fn test_duplicate_points_fill_two_distinct_bricks(lane: u32) -> bool {
    let grid = layout_for(2u);
    let a = brick_grid_lookup(&state, grid, vec3i(3));
    let b = brick_grid_lookup(&state, grid, vec3i(7, 3, 3));
    return ((a == 66u && b == 130u) || (a == 130u && b == 66u)) && atomicLoad(&state[2]) == 2u
        && atomicLoad(&state[3]) == 0u && bitcast<f32>(voxels[3u + lane % 128u]) == 3.5
        && voxels[2] == 92u && voxels[131] == 92u;
}

fn request_four(lane: u32, @builtin(workgroup_id) group: vec3u) {
    // Two workgroups per brick, even at workgroup size one.
    let p = vec3i(i32(group.x * 4u), i32(group.y * 4u), i32(lane % 4u));
    brick_grid_allocate(&state, &voxels, layout_for(2u), p, 11.0);
}

@buffer(state, 13u, 91u)
@buffer(voxels, 132u, 92u)
@expects(true)
@setup(reset_2)
@setup(request_four, 2, 2, 2)
fn test_four_bricks_compete_for_two_slots(lane: u32) -> bool {
    let grid = layout_for(2u);
    var counts = vec3u(0u);
    for(var i = 0u; i < 4u; i++) {
        let id = atomicLoad(&state[4u + i]);
        let p = vec3i(i32(i % 2u) * 4, i32(i / 2u) * 4, 0);
        let value = brick_grid_load(&state, &voxels, grid, p, -3.0);
        if id == 0xfffffffeu {
            counts.z++;
            if value != -3.0 {
                return false;
            }
        } else if id < 2u {
            counts[id]++;
            if value != 11.0 {
                return false;
            }
        } else {
            return false;
        }
    }
    return all(counts == vec3u(1, 1, 2)) && atomicLoad(&state[2]) == 2u
        && atomicLoad(&state[3]) == 2u && atomicLoad(&state[8u + lane % 4u]) == 0xffffffffu
        && atomicLoad(&state[1]) == 91u && atomicLoad(&state[12]) == 91u && voxels[2] == 92u
        && voxels[131] == 92u;
}

fn seed_interior(lane: u32) {
    if lane == 0u {
        for(var i = 0u; i < 64u; i++) {
            voxels[3u + i] = bitcast<u32>(f32(i));
        }
    }
}

@buffer(
    state,
    array(
        91u,
        91u,
        1u,
        0u,
        0u,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        0xffffffffu,
        91u,
    ),
)
@buffer(voxels, 68u, 92u)
@expects(vec2f(35.25, -9.0))
@setup(seed_interior)
fn test_interior_and_missing_neighborhood() -> vec2f {
    let grid = layout_for(1u);
    // Inside the first brick the field is x + 4y + 16z. The second
    // sample straddles four absent bricks above it.
    return vec2f(
            brick_grid_sample(&state, &voxels, grid, vec3f(1.25, 1.5, 1.75), -9.0),
            brick_grid_sample(&state, &voxels, grid, vec3f(3.25, 3.5, 5.75), -9.0),
        );
}

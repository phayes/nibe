// Generated from src/shaders/device/weighted_runs.test.wesl.j2. Do not edit.
import workgroup::context::WORKGROUP_SIZE;
import nibe_gpu::device::weighted_runs::weighted_runs;
import nibe_gpu::dispatch::linear_invocation_index;

@group(1) @binding(0)
var<storage, read_write> seed: array<u32>;
@group(1) @binding(1)
var<storage, read> weights: array<u32>;
@group(1) @binding(2)
var<storage, read_write> work: array<u32>;
@group(1) @binding(3)
var<storage, read_write> cuts: array<u32>;

fn mixed_weight(i: u32) -> u32 {
    return (i * 13u + i / 17u) % 23u;
}

fn fill_mixed(lane: u32) {
    for(var i = lane; i < 4099u; i += WORKGROUP_SIZE) {
        seed[i] = mixed_weight(i);
    }
}

fn fill_edges(lane: u32) {
    if lane == 0u {
        seed[0] = 7u;
        seed[256] = 3u;
        seed[769] = 1u;
        seed[770] = 9u;
        seed[1023] = 10u;
        seed[1024] = 1u;
    }
}

fn fill_invalid(lane: u32) {
    if lane == 0u {
        seed[512] = 11u;
    }
}

// The reverse pass has already summarized the trailing zeros at failure.
fn fill_zero_cap(lane: u32) {
    if lane == 0u {
        seed[127] = 1u;
    }
}

fn fill_carry(lane: u32) {
    if lane == 0u {
        seed[255] = 0xfffffffeu;
        seed[256] = 1u;
        seed[259] = 1u;
    }
}

fn empty_0(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(0u, 0u, 0u, i, &weights, &work, &cuts);
}

fn empty_1(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(0u, 0u, 1u, i, &weights, &work, &cuts);
}

fn empty_2(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(0u, 0u, 2u, i, &weights, &work, &cuts);
}

@buffer(weights, 1u, 1u)
@buffer(work, 1u, 0xdeadbeefu)
@buffer(cuts, 3u, 0xdeadbeefu)
@expects(true)
@setup(empty_0, 1, 1, 1)
@setup(empty_1)
@setup(empty_2, 1, 1, 1)
fn test_empty(lane: u32) -> bool {
    if work[0] != 0xdeadbeefu || cuts[2] != 0xdeadbeefu {
        return false;
    }

    let expected = array(0u, 0u);
    for(var i = 0u; i < 2u; i++) {
        if cuts[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn singleton_0(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(1u, 7u, 0u, i, &weights, &work, &cuts);
}

fn singleton_1(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(1u, 7u, 1u, i, &weights, &work, &cuts);
}

fn singleton_2(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(1u, 7u, 2u, i, &weights, &work, &cuts);
}

@buffer(weights, 1u, 7u)
@buffer(work, 6u, 0xdeadbeefu)
@buffer(cuts, 4u, 0xdeadbeefu)
@expects(true)
@setup(singleton_0, 2, 1, 1)
@setup(singleton_1)
@setup(singleton_2, 2, 1, 1)
fn test_singleton(lane: u32) -> bool {
    if work[5] != 0xdeadbeefu || cuts[3] != 0xdeadbeefu {
        return false;
    }

    let expected = array(1u, 0u, 1u);
    for(var i = 0u; i < 3u; i++) {
        if cuts[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn full_tile_0(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(256u, 255u, 0u, i, &weights, &work, &cuts);
}

fn full_tile_1(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(256u, 255u, 1u, i, &weights, &work, &cuts);
}

fn full_tile_2(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(256u, 255u, 2u, i, &weights, &work, &cuts);
}

@buffer(weights, 256u, 1u)
@buffer(work, 771u, 0xdeadbeefu)
@buffer(cuts, 259u, 0xdeadbeefu)
@expects(true)
@setup(full_tile_0, 2, 1, 1)
@setup(full_tile_1)
@setup(full_tile_2, 2, 1, 1)
fn test_full_tile(lane: u32) -> bool {
    if work[770] != 0xdeadbeefu || cuts[258] != 0xdeadbeefu {
        return false;
    }

    let expected = array(2u, 0u, 255u, 256u);
    for(var i = 0u; i < 4u; i++) {
        if cuts[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn zero_cap_0(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(256u, 0u, 0u, i, &weights, &work, &cuts);
}

fn zero_cap_1(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(256u, 0u, 1u, i, &weights, &work, &cuts);
}

fn zero_cap_2(
    lane: u32,
    @builtin(workgroup_id) group: vec3u,
    @builtin(num_workgroups) grid: vec3u,
) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(256u, 0u, 2u, i, &weights, &work, &cuts);
}

@buffer(seed, 256u, 0u)
@buffer(work, 771u, 0xdeadbeefu)
@buffer(cuts, 259u, 0xdeadbeefu)
@buffer_view(weights, seed)
@expects(true)
@setup(fill_zero_cap)
@setup(zero_cap_0, 2, 1, 1)
@setup(zero_cap_1)
@setup(zero_cap_2, 2, 1, 1)
fn test_zero_cap(lane: u32) -> bool {
    if work[770] != 0xdeadbeefu || cuts[258] != 0xdeadbeefu {
        return false;
    }

    let expected = array(0u, 0u);
    for(var i = 0u; i < 2u; i++) {
        if cuts[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn carry_0(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(512u, 4294967295u, 0u, i, &weights, &work, &cuts);
}

fn carry_1(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(512u, 4294967295u, 1u, i, &weights, &work, &cuts);
}

fn carry_2(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(512u, 4294967295u, 2u, i, &weights, &work, &cuts);
}

@buffer(seed, 512u, 0u)
@buffer(work, 1541u, 0xdeadbeefu)
@buffer(cuts, 515u, 0xdeadbeefu)
@buffer_view(weights, seed)
@expects(true)
@setup(fill_carry)
@setup(carry_0, 3, 1, 1)
@setup(carry_1)
@setup(carry_2, 3, 1, 1)
fn test_carry(lane: u32) -> bool {
    if work[1540] != 0xdeadbeefu || cuts[514] != 0xdeadbeefu {
        return false;
    }

    let expected = array(2u, 0u, 259u, 512u);
    for(var i = 0u; i < 4u; i++) {
        if cuts[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn zeros_0(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(513u, 0u, 0u, i, &weights, &work, &cuts);
}

fn zeros_1(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(513u, 0u, 1u, i, &weights, &work, &cuts);
}

fn zeros_2(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(513u, 0u, 2u, i, &weights, &work, &cuts);
}

@buffer(weights, 513u, 0u)
@buffer(work, 1546u, 0xdeadbeefu)
@buffer(cuts, 516u, 0xdeadbeefu)
@expects(true)
@setup(zeros_0, 4, 1, 1)
@setup(zeros_1)
@setup(zeros_2, 4, 1, 1)
fn test_zeros(lane: u32) -> bool {
    if work[1545] != 0xdeadbeefu || cuts[515] != 0xdeadbeefu {
        return false;
    }

    let expected = array(1u, 0u, 513u);
    for(var i = 0u; i < 3u; i++) {
        if cuts[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn invalid_0(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(513u, 10u, 0u, i, &weights, &work, &cuts);
}

fn invalid_1(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(513u, 10u, 1u, i, &weights, &work, &cuts);
}

fn invalid_2(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(513u, 10u, 2u, i, &weights, &work, &cuts);
}

@buffer(seed, 513u, 2u)
@buffer(work, 1546u, 0xdeadbeefu)
@buffer(cuts, 516u, 0xdeadbeefu)
@buffer_view(weights, seed)
@expects(true)
@setup(fill_invalid)
@setup(invalid_0, 4, 1, 1)
@setup(invalid_1)
@setup(invalid_2, 4, 1, 1)
fn test_invalid(lane: u32) -> bool {
    if work[1545] != 0xdeadbeefu || cuts[515] != 0xdeadbeefu {
        return false;
    }

    let expected = array(0u, 0u);
    for(var i = 0u; i < 2u; i++) {
        if cuts[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn edges_0(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(1025u, 10u, 0u, i, &weights, &work, &cuts);
}

fn edges_1(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(1025u, 10u, 1u, i, &weights, &work, &cuts);
}

fn edges_2(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(1025u, 10u, 2u, i, &weights, &work, &cuts);
}

@buffer(seed, 1025u, 0u)
@buffer(work, 3086u, 0xdeadbeefu)
@buffer(cuts, 1028u, 0xdeadbeefu)
@buffer_view(weights, seed)
@expects(true)
@setup(fill_edges)
@setup(edges_0, 6, 1, 1)
@setup(edges_1)
@setup(edges_2, 6, 1, 1)
fn test_edges(lane: u32) -> bool {
    if work[3085] != 0xdeadbeefu || cuts[1027] != 0xdeadbeefu {
        return false;
    }

    let expected = array(4u, 0u, 769u, 1023u, 1024u, 1025u);
    for(var i = 0u; i < 6u; i++) {
        if cuts[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn maximum_0(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(513u, 4294967295u, 0u, i, &weights, &work, &cuts);
}

fn maximum_1(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(513u, 4294967295u, 1u, i, &weights, &work, &cuts);
}

fn maximum_2(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(513u, 4294967295u, 2u, i, &weights, &work, &cuts);
}

@buffer(weights, 513u, 4294967295u)
@buffer(work, 1546u, 0xdeadbeefu)
@buffer(cuts, 516u, 0xdeadbeefu)
@expects(true)
@setup(maximum_0, 4, 1, 1)
@setup(maximum_1)
@setup(maximum_2, 4, 1, 1)
fn test_maximum(lane: u32) -> bool {
    if work[1545] != 0xdeadbeefu || cuts[515] != 0xdeadbeefu {
        return false;
    }

    for(var i = lane; i <= 513u; i += WORKGROUP_SIZE) {
        if cuts[i + 1u] != i {
            return false;
        }
    }
    return cuts[0] == 513u;
}

fn ties_0(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(8u, 4294967295u, 0u, i, &weights, &work, &cuts);
}

fn ties_1(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(8u, 4294967295u, 1u, i, &weights, &work, &cuts);
}

fn ties_2(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(8u, 4294967295u, 2u, i, &weights, &work, &cuts);
}

@buffer(weights, array(0u, 0xfffffffeu, 1u, 0u, 0xffffffffu, 0u, 1u, 0u))
@buffer(work, 27u, 0xdeadbeefu)
@buffer(cuts, 11u, 0xdeadbeefu)
@expects(true)
@setup(ties_0, 2, 1, 1)
@setup(ties_1)
@setup(ties_2, 2, 1, 1)
fn test_ties(lane: u32) -> bool {
    if work[26] != 0xdeadbeefu || cuts[10] != 0xdeadbeefu {
        return false;
    }

    let expected = array(3u, 0u, 4u, 6u, 8u);
    for(var i = 0u; i < 5u; i++) {
        if cuts[i] != expected[i] {
            return false;
        }
    }
    return true;
}

fn mixed_0(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(4099u, 37u, 0u, i, &weights, &work, &cuts);
}

fn mixed_1(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(4099u, 37u, 1u, i, &weights, &work, &cuts);
}

fn mixed_2(lane: u32, @builtin(workgroup_id) group: vec3u, @builtin(num_workgroups) grid: vec3u) {
    let i = linear_invocation_index(group, grid, lane, WORKGROUP_SIZE);
    weighted_runs(4099u, 37u, 2u, i, &weights, &work, &cuts);
}

@buffer(seed, 4099u, 0u)
@buffer(work, 12332u, 0xdeadbeefu)
@buffer(cuts, 4102u, 0xdeadbeefu)
@buffer_view(weights, seed)
@expects(true)
@setup(fill_mixed)
@setup(mixed_0, 18, 1, 1)
@setup(mixed_1)
@setup(mixed_2, 18, 1, 1)
fn test_mixed(lane: u32) -> bool {
    if work[12331] != 0xdeadbeefu || cuts[4101] != 0xdeadbeefu {
        return false;
    }

    // Independent left-to-right packing, with small sums that cannot wrap.
    if lane != 0u {
        return true;
    }
    var runs = 1u;
    var sum = 0u;
    if cuts[1] != 0u {
        return false;
    }
    for(var i = 0u; i < 4099u; i++) {
        sum += mixed_weight(i);
        if sum > 37u {
            runs++;
            if cuts[runs] != i {
                return false;
            }
            sum = mixed_weight(i);
        }
    }
    return cuts[0] == runs && cuts[runs + 1u] == 4099u;
}

// Generated from src/shaders/graphs/components.test.wesl.j2. Do not edit.
import nibe_gpu::graphs::csr::CsrLayout;
import nibe_gpu::graphs::components::{component_hook, component_init, component_jump};

@group(1) @binding(0)
var<storage, read> csr: array<u32>;
@group(1) @binding(1)
var<storage, read_write> labels: array<u32>;
@group(1) @binding(2)
var<storage, read> labels_in: array<u32>;
@group(1) @binding(3)
var<storage, read_write> hooks: array<u32>;
@group(1) @binding(4)
var<storage, read> hooks_in: array<u32>;
@group(1) @binding(5)
var<storage, read_write> changed: array<atomic<u32>>;

@group(1) @binding(6)
var<storage, read_write> fixture_data: array<u32>;

// Each output has a guard word beyond the last node.
fn initialize(@builtin(global_invocation_id) id: vec3u) {
    component_init(arrayLength(&labels) - 1u, &labels, id.x);
}

fn hook(@builtin(global_invocation_id) id: vec3u) {
    let n = arrayLength(&labels_in) - 1u;
    let graph = CsrLayout(n, 1u, n + 3u, n + 3u + csr[n + 1u]);
    component_hook(graph, &csr, &labels_in, &hooks, id.x);
}

fn jump(@builtin(global_invocation_id) id: vec3u) {
    component_jump(arrayLength(&labels) - 1u, &hooks_in, &labels, &changed, id.x);
}

fn clear_change(lane: u32) {
    if lane == 0u {
        atomicStore(&changed[0], 0u);
    }
}

// Path 1-7-3-6-2 has three local minima. Also 4-8, isolated 0,
// and self-loops on 2 and 5. All weights are zero.
// Only node 2 changes in round four. Round five changes nothing.

@buffer(
    csr,
    array(
        999u,
        0u,
        0u,
        1u,
        3u,
        5u,
        6u,
        7u,
        9u,
        11u,
        12u,
        999u,
        7u,
        2u,
        6u,
        6u,
        7u,
        8u,
        5u,
        2u,
        3u,
        1u,
        3u,
        4u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
    ),
)
@buffer(labels, 10u, 999u)
@buffer(hooks, 10u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(array(0u, 1u, 2u, 3u, 4u, 5u, 2u, 1u, 4u, 999u, 888u, 1u))
@setup(initialize, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
fn test_local_minima(lane: u32) -> array<u32, 12> {
    return array(
            labels[0],
            labels[1],
            labels[2],
            labels[3],
            labels[4],
            labels[5],
            labels[6],
            labels[7],
            labels[8],
            labels[9],
            hooks[9],
            atomicLoad(&changed[0]),
        );
}

@buffer(
    csr,
    array(
        999u,
        0u,
        0u,
        1u,
        3u,
        5u,
        6u,
        7u,
        9u,
        11u,
        12u,
        999u,
        7u,
        2u,
        6u,
        6u,
        7u,
        8u,
        5u,
        2u,
        3u,
        1u,
        3u,
        4u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
    ),
)
@buffer(labels, 10u, 999u)
@buffer(hooks, 10u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(array(0u, 1u, 2u, 1u, 4u, 5u, 1u, 1u, 4u, 999u, 888u, 1u))
@setup(initialize, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
fn test_before_last_change(lane: u32) -> array<u32, 12> {
    return array(
            labels[0],
            labels[1],
            labels[2],
            labels[3],
            labels[4],
            labels[5],
            labels[6],
            labels[7],
            labels[8],
            labels[9],
            hooks[9],
            atomicLoad(&changed[0]),
        );
}

@buffer(
    csr,
    array(
        999u,
        0u,
        0u,
        1u,
        3u,
        5u,
        6u,
        7u,
        9u,
        11u,
        12u,
        999u,
        7u,
        2u,
        6u,
        6u,
        7u,
        8u,
        5u,
        2u,
        3u,
        1u,
        3u,
        4u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
    ),
)
@buffer(labels, 10u, 999u)
@buffer(hooks, 10u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(array(0u, 1u, 1u, 1u, 4u, 5u, 1u, 1u, 4u, 999u, 888u, 1u))
@setup(initialize, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
@setup(clear_change)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
fn test_single_change_after_reset(lane: u32) -> array<u32, 12> {
    return array(
            labels[0],
            labels[1],
            labels[2],
            labels[3],
            labels[4],
            labels[5],
            labels[6],
            labels[7],
            labels[8],
            labels[9],
            hooks[9],
            atomicLoad(&changed[0]),
        );
}

@buffer(
    csr,
    array(
        999u,
        0u,
        0u,
        1u,
        3u,
        5u,
        6u,
        7u,
        9u,
        11u,
        12u,
        999u,
        7u,
        2u,
        6u,
        6u,
        7u,
        8u,
        5u,
        2u,
        3u,
        1u,
        3u,
        4u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
    ),
)
@buffer(labels, 10u, 999u)
@buffer(hooks, 10u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(array(0u, 1u, 1u, 1u, 4u, 5u, 1u, 1u, 4u, 999u, 888u, 1u))
@setup(initialize, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
fn test_merged(lane: u32) -> array<u32, 12> {
    return array(
            labels[0],
            labels[1],
            labels[2],
            labels[3],
            labels[4],
            labels[5],
            labels[6],
            labels[7],
            labels[8],
            labels[9],
            hooks[9],
            atomicLoad(&changed[0]),
        );
}

@buffer(
    csr,
    array(
        999u,
        0u,
        0u,
        1u,
        3u,
        5u,
        6u,
        7u,
        9u,
        11u,
        12u,
        999u,
        7u,
        2u,
        6u,
        6u,
        7u,
        8u,
        5u,
        2u,
        3u,
        1u,
        3u,
        4u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
        0u,
    ),
)
@buffer(labels, 10u, 999u)
@buffer(hooks, 10u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(array(0u, 1u, 1u, 1u, 4u, 5u, 1u, 1u, 4u, 999u, 888u, 0u))
@setup(initialize, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
@setup(clear_change)
@setup(hook, 10, 1, 1)
@setup(jump, 10, 1, 1)
fn test_stable(lane: u32) -> array<u32, 12> {
    return array(
            labels[0],
            labels[1],
            labels[2],
            labels[3],
            labels[4],
            labels[5],
            labels[6],
            labels[7],
            labels[8],
            labels[9],
            hooks[9],
            atomicLoad(&changed[0]),
        );
}

// On 0-5-4-3-2-1, node 1 keeps its own label until round n - 1.

@buffer(
    csr,
    array(
        999u,
        0u,
        1u,
        2u,
        4u,
        6u,
        8u,
        10u,
        999u,
        5u,
        2u,
        1u,
        3u,
        2u,
        4u,
        3u,
        5u,
        0u,
        4u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
    ),
)
@buffer(labels, 7u, 999u)
@buffer(hooks, 7u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(array(0u, 1u, 0u, 0u, 0u, 0u))
@setup(initialize, 7, 1, 1)
@setup(hook, 7, 1, 1)
@setup(jump, 7, 1, 1)
@setup(hook, 7, 1, 1)
@setup(jump, 7, 1, 1)
@setup(hook, 7, 1, 1)
@setup(jump, 7, 1, 1)
@setup(hook, 7, 1, 1)
@setup(jump, 7, 1, 1)
fn test_descending_path_round_4(lane: u32) -> array<u32, 6> {
    return array(labels[0], labels[1], labels[2], labels[3], labels[4], labels[5]);
}

@buffer(
    csr,
    array(
        999u,
        0u,
        1u,
        2u,
        4u,
        6u,
        8u,
        10u,
        999u,
        5u,
        2u,
        1u,
        3u,
        2u,
        4u,
        3u,
        5u,
        0u,
        4u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
        1u,
    ),
)
@buffer(labels, 7u, 999u)
@buffer(hooks, 7u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(array(0u, 0u, 0u, 0u, 0u, 0u))
@setup(initialize, 7, 1, 1)
@setup(hook, 7, 1, 1)
@setup(jump, 7, 1, 1)
@setup(hook, 7, 1, 1)
@setup(jump, 7, 1, 1)
@setup(hook, 7, 1, 1)
@setup(jump, 7, 1, 1)
@setup(hook, 7, 1, 1)
@setup(jump, 7, 1, 1)
@setup(hook, 7, 1, 1)
@setup(jump, 7, 1, 1)
fn test_descending_path_round_5(lane: u32) -> array<u32, 6> {
    return array(labels[0], labels[1], labels[2], labels[3], labels[4], labels[5]);
}

// Offsets begin at 1 and columns at 260. The last 512 words
// hold unit weights. Both graphs have 256 undirected edges.
fn make_path(@builtin(global_invocation_id) id: vec3u) {
    let i = id.x;
    if i == 0u {
        fixture_data[1] = 0u;
        fixture_data[260] = 1u;
    } else if i <= 256u {
        let start = 2u * i - 1u;
        fixture_data[1u + i] = start;
        fixture_data[260u + start] = i - 1u;
        if i < 256u {
            fixture_data[261u + start] = i + 1u;
        } else {
            fixture_data[258] = 512u;
        }
    }
}

fn make_star(@builtin(global_invocation_id) id: vec3u) {
    let i = id.x;
    if i < 256u {
        fixture_data[1u + i] = i;
        fixture_data[260u + i] = 256u;
        fixture_data[516u + i] = i;
    } else if i == 256u {
        fixture_data[257] = 256u;
        fixture_data[258] = 512u;
    }
}

@buffer(fixture_data, 1284u, 1u)
@buffer(labels, 258u, 999u)
@buffer(hooks, 258u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(csr, fixture_data)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(true)
@setup(make_path, 257, 1, 1)
@setup(initialize, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
fn test_path_first_jump(lane: u32) -> bool {
    for(var i = 0u; i < 257u; i++) {
        if hooks[i] != max(i, 1u) - 1u || labels[i] != max(i, 2u) - 2u {
            return false;
        }
    }

    return labels[257] == 999u && hooks[257] == 888u && atomicLoad(&changed[0]) == 1u;
}

@buffer(fixture_data, 1284u, 1u)
@buffer(labels, 258u, 999u)
@buffer(hooks, 258u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(csr, fixture_data)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(true)
@setup(make_path, 257, 1, 1)
@setup(initialize, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
fn test_path(lane: u32) -> bool {
    for(var i = 0u; i < 257u; i++) {
        if labels[i] != 0u {
            return false;
        }
    }

    return labels[257] == 999u && hooks[257] == 888u && atomicLoad(&changed[0]) == 1u;
}

@buffer(fixture_data, 1284u, 1u)
@buffer(labels, 258u, 999u)
@buffer(hooks, 258u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(csr, fixture_data)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(true)
@setup(make_star, 257, 1, 1)
@setup(initialize, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
fn test_star_converged(lane: u32) -> bool {
    for(var i = 0u; i < 257u; i++) {
        if labels[i] != 0u {
            return false;
        }
    }

    return labels[257] == 999u && hooks[257] == 888u && atomicLoad(&changed[0]) == 1u;
}

@buffer(fixture_data, 1284u, 1u)
@buffer(labels, 258u, 999u)
@buffer(hooks, 258u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(csr, fixture_data)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(true)
@setup(make_star, 257, 1, 1)
@setup(initialize, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
@setup(hook, 258, 1, 1)
@setup(jump, 258, 1, 1)
fn test_star(lane: u32) -> bool {
    for(var i = 0u; i < 257u; i++) {
        if labels[i] != 0u {
            return false;
        }
    }

    // The hub changes in round one and leaves 1 through 255 in round two.
    // The stable third round must preserve the batch flag.

    return labels[257] == 999u && hooks[257] == 888u && atomicLoad(&changed[0]) == 1u;
}

@buffer(csr, array(999u, 0u, 0u, 999u))
@buffer(labels, 2u, 999u)
@buffer(hooks, 2u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(vec4u(0u, 0u, 999u, 0u))
@setup(initialize, 2, 1, 1)
@setup(hook, 2, 1, 1)
@setup(jump, 2, 1, 1)
fn test_single_isolate(lane: u32) -> vec4u {
    return vec4u(labels[0], hooks[0], labels[1], atomicLoad(&changed[0]));
}

@buffer(csr, array(999u, 0u, 999u))
@buffer(labels, 1u, 999u)
@buffer(hooks, 1u, 888u)
@buffer(changed, 1u, 0u)
@buffer_view(labels_in, labels)
@buffer_view(hooks_in, hooks)
@expects(vec3u(999u, 888u, 0u))
@setup(initialize, 1, 1, 1)
@setup(hook, 1, 1, 1)
@setup(jump, 1, 1, 1)
fn test_empty_padding(lane: u32) -> vec3u {
    return vec3u(labels[0], hooks[0], atomicLoad(&changed[0]));
}

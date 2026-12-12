// Generated from src/shaders/spatial/bvh_build.test.wesl.j2. Do not edit.
import nibe_gpu::geom::box::Box_3d_f32;
import nibe_gpu::spatial::lbvh::LbvhNodeRange;
import nibe_gpu::spatial::bvh_build::{
    BvhBranch,
    BvhItem,
    bvh_branch,
    bvh_item,
    bvh_node,
    bvh_subtree
};

@expects(vec4u(0x111u, 0xffffffffu, 0u, 9u))
fn test_bvh_item_centre_key() -> vec4u {
    // Centre (1.5, 2.5, 4.5) gives cells (1, 2, 4) with interleaved
    // bits 0, 4 and 8 set. Neither corner has that key.
    let bounds = Box_3d_f32(vec3f(0.0), vec3f(3.0, 5.0, 9.0));
    let scene = Box_3d_f32(vec3f(0.0), vec3f(1024.0));
    let item = bvh_item(bounds, 0xffffffffu, scene);
    return vec4u(item.key, item.id, u32(item.low.y), u32(item.high.z));
}

@expects(vec4u(0u, 1u, 2u, 3u))
fn test_bvh_branch_leaf_bits() -> vec4u {
    return vec4u(
            bvh_branch(LbvhNodeRange(0u, 3u, 1u), 0u).flags,
            bvh_branch(LbvhNodeRange(2u, 4u, 2u), 1u).flags,
            bvh_branch(LbvhNodeRange(0u, 2u, 1u), 1u).flags,
            bvh_branch(LbvhNodeRange(4u, 5u, 4u), 63u).flags,
        );
}

@expects(vec3u(63u, 32u, 0u))
fn test_bvh_branch_split_bit() -> vec3u {
    let span = LbvhNodeRange(0u, 1u, 0u);
    return vec3u(
            bvh_branch(span, 0u).level,
            bvh_branch(span, 31u).level,
            bvh_branch(span, 63u).level,
        );
}

@expects(array<f32, 6>(-2.0, 1.0, -9.0, 8.0, 7.0, 1.0))
fn test_bvh_subtree_encloses_both_children() -> array<f32, 6> {
    let a = BvhItem(vec3f(-2.0, 5.0, -9.0), 94u, vec3f(1.0, 7.0, 0.0), 0u);
    let b = BvhItem(vec3f(3.0, 1.0, -2.0), 19u, vec3f(8.0, 2.0, 1.0), 0u);
    let item = bvh_subtree(2u, bvh_node(BvhBranch(2u, 0u, 3u, 0u), a, b));
    return array<f32, 6>(item.low.x, item.low.y, item.low.z, item.high.x, item.high.y, item.high.z);
}

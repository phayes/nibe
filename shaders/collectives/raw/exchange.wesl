// Generated from src/shaders/collectives/raw/exchange.wesl.j2. Do not edit.
//! Exchange lane vectors in a caller-owned array of ordinary words.
//! Use [the default functions](collectives.md#module-collectivesexchange)
//! to allocate and release scratch automatically. See the
//! [layout diagram](../tutorial/exchange.md) for item order.

import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext, require_workgroup_config};
import workgroup::scratch::SCRATCH_SIZE;
import workgroup::arena::Allocation;

/// Converts blocked items to striped order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `2 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family blocked_to_striped
/// @variant type=vec2f
public fn blocked_to_striped_vec2f(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec2f,
    ctx: WorkgroupContext,
) -> vec2f {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 2u; k++) {
        (*pool)[region.first + ctx.index * 2u + k] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec2f;
    for(var k = 0u; k < 2u; k++) {
        result[k] = bitcast<f32>((*pool)[region.first + ctx.index + k * WORKGROUP_SIZE]);
    }
    workgroupBarrier();
    return result;
}

/// Converts blocked items to striped order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `2 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family blocked_to_striped
/// @variant type=vec2i
public fn blocked_to_striped_vec2i(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec2i,
    ctx: WorkgroupContext,
) -> vec2i {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 2u; k++) {
        (*pool)[region.first + ctx.index * 2u + k] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec2i;
    for(var k = 0u; k < 2u; k++) {
        result[k] = bitcast<i32>((*pool)[region.first + ctx.index + k * WORKGROUP_SIZE]);
    }
    workgroupBarrier();
    return result;
}

/// Converts blocked items to striped order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `2 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family blocked_to_striped
/// @variant type=vec2u
public fn blocked_to_striped_vec2u(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec2u,
    ctx: WorkgroupContext,
) -> vec2u {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 2u; k++) {
        (*pool)[region.first + ctx.index * 2u + k] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec2u;
    for(var k = 0u; k < 2u; k++) {
        result[k] = bitcast<u32>((*pool)[region.first + ctx.index + k * WORKGROUP_SIZE]);
    }
    workgroupBarrier();
    return result;
}

/// Converts blocked items to striped order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `3 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family blocked_to_striped
/// @variant type=vec3f
public fn blocked_to_striped_vec3f(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec3f,
    ctx: WorkgroupContext,
) -> vec3f {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 3u; k++) {
        (*pool)[region.first + ctx.index * 3u + k] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec3f;
    for(var k = 0u; k < 3u; k++) {
        result[k] = bitcast<f32>((*pool)[region.first + ctx.index + k * WORKGROUP_SIZE]);
    }
    workgroupBarrier();
    return result;
}

/// Converts blocked items to striped order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `3 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family blocked_to_striped
/// @variant type=vec3i
public fn blocked_to_striped_vec3i(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec3i,
    ctx: WorkgroupContext,
) -> vec3i {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 3u; k++) {
        (*pool)[region.first + ctx.index * 3u + k] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec3i;
    for(var k = 0u; k < 3u; k++) {
        result[k] = bitcast<i32>((*pool)[region.first + ctx.index + k * WORKGROUP_SIZE]);
    }
    workgroupBarrier();
    return result;
}

/// Converts blocked items to striped order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `3 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family blocked_to_striped
/// @variant type=vec3u
public fn blocked_to_striped_vec3u(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec3u,
    ctx: WorkgroupContext,
) -> vec3u {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 3u; k++) {
        (*pool)[region.first + ctx.index * 3u + k] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec3u;
    for(var k = 0u; k < 3u; k++) {
        result[k] = bitcast<u32>((*pool)[region.first + ctx.index + k * WORKGROUP_SIZE]);
    }
    workgroupBarrier();
    return result;
}

/// Converts blocked items to striped order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `4 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family blocked_to_striped
/// @variant type=vec4f
public fn blocked_to_striped_vec4f(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec4f,
    ctx: WorkgroupContext,
) -> vec4f {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 4u; k++) {
        (*pool)[region.first + ctx.index * 4u + k] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec4f;
    for(var k = 0u; k < 4u; k++) {
        result[k] = bitcast<f32>((*pool)[region.first + ctx.index + k * WORKGROUP_SIZE]);
    }
    workgroupBarrier();
    return result;
}

/// Converts blocked items to striped order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `4 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family blocked_to_striped
/// @variant type=vec4i
public fn blocked_to_striped_vec4i(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec4i,
    ctx: WorkgroupContext,
) -> vec4i {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 4u; k++) {
        (*pool)[region.first + ctx.index * 4u + k] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec4i;
    for(var k = 0u; k < 4u; k++) {
        result[k] = bitcast<i32>((*pool)[region.first + ctx.index + k * WORKGROUP_SIZE]);
    }
    workgroupBarrier();
    return result;
}

/// Converts blocked items to striped order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `4 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family blocked_to_striped
/// @variant type=vec4u
public fn blocked_to_striped_vec4u(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec4u,
    ctx: WorkgroupContext,
) -> vec4u {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 4u; k++) {
        (*pool)[region.first + ctx.index * 4u + k] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec4u;
    for(var k = 0u; k < 4u; k++) {
        result[k] = bitcast<u32>((*pool)[region.first + ctx.index + k * WORKGROUP_SIZE]);
    }
    workgroupBarrier();
    return result;
}

/// Converts striped items to blocked order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `2 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family striped_to_blocked
/// @variant type=vec2f
public fn striped_to_blocked_vec2f(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec2f,
    ctx: WorkgroupContext,
) -> vec2f {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 2u; k++) {
        (*pool)[region.first + ctx.index + k * WORKGROUP_SIZE] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec2f;
    for(var k = 0u; k < 2u; k++) {
        result[k] = bitcast<f32>((*pool)[region.first + ctx.index * 2u + k]);
    }
    workgroupBarrier();
    return result;
}

/// Converts striped items to blocked order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `2 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family striped_to_blocked
/// @variant type=vec2i
public fn striped_to_blocked_vec2i(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec2i,
    ctx: WorkgroupContext,
) -> vec2i {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 2u; k++) {
        (*pool)[region.first + ctx.index + k * WORKGROUP_SIZE] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec2i;
    for(var k = 0u; k < 2u; k++) {
        result[k] = bitcast<i32>((*pool)[region.first + ctx.index * 2u + k]);
    }
    workgroupBarrier();
    return result;
}

/// Converts striped items to blocked order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `2 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family striped_to_blocked
/// @variant type=vec2u
public fn striped_to_blocked_vec2u(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec2u,
    ctx: WorkgroupContext,
) -> vec2u {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 2u; k++) {
        (*pool)[region.first + ctx.index + k * WORKGROUP_SIZE] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec2u;
    for(var k = 0u; k < 2u; k++) {
        result[k] = bitcast<u32>((*pool)[region.first + ctx.index * 2u + k]);
    }
    workgroupBarrier();
    return result;
}

/// Converts striped items to blocked order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `3 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family striped_to_blocked
/// @variant type=vec3f
public fn striped_to_blocked_vec3f(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec3f,
    ctx: WorkgroupContext,
) -> vec3f {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 3u; k++) {
        (*pool)[region.first + ctx.index + k * WORKGROUP_SIZE] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec3f;
    for(var k = 0u; k < 3u; k++) {
        result[k] = bitcast<f32>((*pool)[region.first + ctx.index * 3u + k]);
    }
    workgroupBarrier();
    return result;
}

/// Converts striped items to blocked order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `3 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family striped_to_blocked
/// @variant type=vec3i
public fn striped_to_blocked_vec3i(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec3i,
    ctx: WorkgroupContext,
) -> vec3i {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 3u; k++) {
        (*pool)[region.first + ctx.index + k * WORKGROUP_SIZE] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec3i;
    for(var k = 0u; k < 3u; k++) {
        result[k] = bitcast<i32>((*pool)[region.first + ctx.index * 3u + k]);
    }
    workgroupBarrier();
    return result;
}

/// Converts striped items to blocked order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `3 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family striped_to_blocked
/// @variant type=vec3u
public fn striped_to_blocked_vec3u(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec3u,
    ctx: WorkgroupContext,
) -> vec3u {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 3u; k++) {
        (*pool)[region.first + ctx.index + k * WORKGROUP_SIZE] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec3u;
    for(var k = 0u; k < 3u; k++) {
        result[k] = bitcast<u32>((*pool)[region.first + ctx.index * 3u + k]);
    }
    workgroupBarrier();
    return result;
}

/// Converts striped items to blocked order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `4 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family striped_to_blocked
/// @variant type=vec4f
public fn striped_to_blocked_vec4f(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec4f,
    ctx: WorkgroupContext,
) -> vec4f {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 4u; k++) {
        (*pool)[region.first + ctx.index + k * WORKGROUP_SIZE] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec4f;
    for(var k = 0u; k < 4u; k++) {
        result[k] = bitcast<f32>((*pool)[region.first + ctx.index * 4u + k]);
    }
    workgroupBarrier();
    return result;
}

/// Converts striped items to blocked order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `4 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family striped_to_blocked
/// @variant type=vec4i
public fn striped_to_blocked_vec4i(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec4i,
    ctx: WorkgroupContext,
) -> vec4i {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 4u; k++) {
        (*pool)[region.first + ctx.index + k * WORKGROUP_SIZE] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec4i;
    for(var k = 0u; k < 4u; k++) {
        result[k] = bitcast<i32>((*pool)[region.first + ctx.index * 4u + k]);
    }
    workgroupBarrier();
    return result;
}

/// Converts striped items to blocked order, keeping the flattened sequence.
///
/// Compute only. All lanes call uniformly with the original context and
/// the same exclusive region of `pool` containing at least
/// `4 * WORKGROUP_SIZE` words. Only those words are overwritten.
/// The caller owns the region before and after this call. The last
/// workgroup barrier protects reuse. No allocation or release is performed.
/// @family striped_to_blocked
/// @variant type=vec4u
public fn striped_to_blocked_vec4u(
    pool: ptr<workgroup, array<u32, SCRATCH_SIZE>>,
    region: Allocation,
    items: vec4u,
    ctx: WorkgroupContext,
) -> vec4u {
    require_workgroup_config();
    workgroupBarrier();
    for(var k = 0u; k < 4u; k++) {
        (*pool)[region.first + ctx.index + k * WORKGROUP_SIZE] = bitcast<u32>(items[k]);
    }
    workgroupBarrier();
    var result: vec4u;
    for(var k = 0u; k < 4u; k++) {
        result[k] = bitcast<u32>((*pool)[region.first + ctx.index * 4u + k]);
    }
    workgroupBarrier();
    return result;
}

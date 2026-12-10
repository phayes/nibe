// Generated from src/shaders/spatial/hash.test.wesl.j2. Do not edit.
import nibe_gpu::spatial::hash::{cell_bucket_2d, cell_bucket_3d, cell_hash_2d, cell_hash_3d};

// Expected hashes come from an independent port of `hash_vec2u` and
// `hash_vec3u`, checked against that module's own reference values, applied
// to each coordinate's two's-complement bits. Buckets are the high word of
// `hash * bucket_count`. With `bucket_count = 0xffffffff` that is `hash - 1`
// for every nonzero hash, which checks that the high word is used.

@expects(vec4u(2145236065u, 499u, 0u, 2145236064u))
fn test_cell_hash_3d_origin() -> vec4u {
    let cell = vec3i(0i);
    return vec4u(
            cell_hash_3d(cell),
            cell_bucket_3d(cell, 1000u),
            cell_bucket_3d(cell, 1u),
            cell_bucket_3d(cell, 0xffffffffu),
        );
}

@expects(vec4u(4135505109u, 962u, 0u, 4135505108u))
fn test_cell_hash_3d_negative() -> vec4u {
    let cell = vec3i(-1i, -2i, -3i);
    return vec4u(
            cell_hash_3d(cell),
            cell_bucket_3d(cell, 1000u),
            cell_bucket_3d(cell, 1u),
            cell_bucket_3d(cell, 0xffffffffu),
        );
}

@expects(vec4u(1126854043u, 262u, 0u, 1126854042u))
fn test_cell_hash_3d_mixed_signs() -> vec4u {
    let cell = vec3i(5i, -7i, 2097152i);
    return vec4u(
            cell_hash_3d(cell),
            cell_bucket_3d(cell, 1000u),
            cell_bucket_3d(cell, 1u),
            cell_bucket_3d(cell, 0xffffffffu),
        );
}

@expects(vec4u(1120434150u, 260u, 0u, 1120434149u))
fn test_cell_hash_3d_most_negative_supported() -> vec4u {
    let cell = vec3i(-2097152i, 0i, 1i);
    return vec4u(
            cell_hash_3d(cell),
            cell_bucket_3d(cell, 1000u),
            cell_bucket_3d(cell, 1u),
            cell_bucket_3d(cell, 0xffffffffu),
        );
}

@expects(vec3u(817759070u, 190u, 1u))
fn test_cell_hash_2d_origin() -> vec3u {
    let cell = vec2i(0i);
    return vec3u(cell_hash_2d(cell), cell_bucket_2d(cell, 1000u), cell_bucket_2d(cell, 7u));
}

@expects(vec3u(2197766737u, 511u, 3u))
fn test_cell_hash_2d_negative_x() -> vec3u {
    let cell = vec2i(-1i, 0i);
    return vec3u(cell_hash_2d(cell), cell_bucket_2d(cell, 1000u), cell_bucket_2d(cell, 7u));
}

@expects(vec3u(2140164303u, 498u, 3u))
fn test_cell_hash_2d_negative_y() -> vec3u {
    let cell = vec2i(0i, -1i);
    return vec3u(cell_hash_2d(cell), cell_bucket_2d(cell, 1000u), cell_bucket_2d(cell, 7u));
}

@expects(vec3u(3337976454u, 777u, 5u))
fn test_cell_hash_2d_supported_extremes() -> vec3u {
    let cell = vec2i(-2097152i, 2097152i);
    return vec3u(cell_hash_2d(cell), cell_bucket_2d(cell, 1000u), cell_bucket_2d(cell, 7u));
}

@expects(vec3u(597570371u, 139u, 0u))
fn test_cell_hash_2d_mixed_signs() -> vec3u {
    let cell = vec2i(3i, -4i);
    return vec3u(cell_hash_2d(cell), cell_bucket_2d(cell, 1000u), cell_bucket_2d(cell, 7u));
}

// Generated from src/shaders/collections/device/packed_offsets.test.wesl.j2. Do not edit.
import workgroup::context::{WORKGROUP_SIZE, WorkgroupContext};
import workgroup::scratch::{
    SCRATCH_SIZE,
    scratch,
    scratch_acquire,
    scratch_max_missing,
    scratch_release
};
import workgroup::arena::allocation_ok;
import nibe_gpu::collections::device::packed_offsets::{
    OffsetBlock,
    offset_read,
    offset_read_only,
    pack_offsets,
    reduce_offset_block
};

@group(1) @binding(0)
var<storage, read> source: array<u32>;
@group(1) @binding(1)
var<storage, read_write> words: array<u32>;
@group(1) @binding(2)
var<storage, read> packed: array<u32>;

fn pack_neighbours(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    let start = select(1u, 36u, id.x == 1u);
    let count = select(35u, 3u, id.x == 1u);
    let first = select(1u, 7u, id.x == 1u);
    let block = reduce_offset_block(&source, start, count, ctx);
    pack_offsets(&source, start, block, &words, first, ctx);
}

// Interpret 0..31 followed by 7, 3, 31 as little-endian base-32 digits.
// The next block has range 2^31 and a nonzero minimum.
@buffer(
    source,
    array(
        0u,
        100u,
        101u,
        102u,
        103u,
        104u,
        105u,
        106u,
        107u,
        108u,
        109u,
        110u,
        111u,
        112u,
        113u,
        114u,
        115u,
        116u,
        117u,
        118u,
        119u,
        120u,
        121u,
        122u,
        123u,
        124u,
        125u,
        126u,
        127u,
        128u,
        129u,
        130u,
        131u,
        107u,
        103u,
        131u,
        0xffffffffu,
        0x7fffffffu,
        0x80000000u,
    ),
)
@buffer(words, 11u, 0xfeedfaceu)
@buffer_view(packed, words)
@expects(
    array(
        0xfeedfaceu,
        0x8a418820u,
        0xc5a92839u,
        0xca307b9au,
        0x38bdab49u,
        0xffbbcdebu,
        0x7c67u,
        0x80000000u,
        0u,
        1u,
        0xfeedfaceu,
        119u,
        131u,
        0xffffffffu,
    ),
)
@setup(pack_neighbours, 2, 1, 1)
fn test_adjacent_blocks(ctx: WorkgroupContext) -> array<u32, 14> {
    let narrow = OffsetBlock(100u, 5u, 35u, 6u);
    let wide = OffsetBlock(0x7fffffffu, 32u, 3u, 3u);
    return array(
            packed[0],
            packed[1],
            packed[2],
            packed[3],
            packed[4],
            packed[5],
            packed[6],
            packed[7],
            packed[8],
            packed[9],
            packed[10],
            offset_read_only(&packed, 1u, narrow, 19u),
            offset_read_only(&packed, 1u, narrow, 34u),
            offset_read_only(&packed, 7u, wide, 0u),
        );
}

// The last field straddles the last two words. Check each payload bit
// directly against its source digit, including the zero padding.
@buffer(
    source,
    array(
        501u,
        67838u,
        4103u,
        71440u,
        7705u,
        75042u,
        11307u,
        78644u,
        14909u,
        82246u,
        18511u,
        85848u,
        22113u,
        89450u,
        25715u,
        93052u,
        29317u,
        96654u,
        32919u,
        100256u,
        36521u,
        103858u,
        40123u,
        107460u,
        43725u,
        111062u,
        47327u,
        114664u,
        50929u,
        118266u,
        54531u,
        121868u,
        58133u,
        125470u,
        61735u,
        131572u,
    ),
)
@buffer(words, 20u, 0xaaaaaaaau)
@expects(vec3<bool>(true))
fn test_exact_capacity_17_bits(ctx: WorkgroupContext) -> vec3<bool> {
    let block = reduce_offset_block(&source, 0u, 36u, ctx);
    pack_offsets(&source, 0u, block, &words, 0u, ctx);
    storageBarrier();
    var matches = true;
    for(var bit = ctx.index; bit < 640u; bit += WORKGROUP_SIZE) {
        let i = bit / 17u;
        var expected = 0u;
        if i < 36u {
            expected = ((source[i] - 501u) >> (bit % 17u)) & 1u;
        }
        matches &= ((words[bit / 32u] >> (bit % 32u)) & 1u) == expected;
    }
    return vec3(
            block.minimum == 501u && block.width == 17u && block.count == 36u && block.words == 20u,
            matches,
            offset_read(&words, 0u, block, 35u) == 131572u,
        );
}

// The last field straddles the last two words. Check each payload bit
// directly against its source digit, including the zero padding.
@buffer(
    source,
    array(
        501u,
        7407870u,
        14815239u,
        22222608u,
        29629977u,
        37037346u,
        44444715u,
        51852084u,
        59259453u,
        66666822u,
        74074191u,
        81481560u,
        88888929u,
        96296298u,
        103703667u,
        111111036u,
        118518405u,
        125925774u,
        133333143u,
        140740512u,
        148147881u,
        155555250u,
        162962619u,
        170369988u,
        177777357u,
        185184726u,
        192592095u,
        199999464u,
        207406833u,
        214814202u,
        222221571u,
        229628940u,
        237036309u,
        244443678u,
        251851047u,
        2147484148u,
    ),
)
@buffer(words, 35u, 0xaaaaaaaau)
@expects(vec3<bool>(true))
fn test_exact_capacity_31_bits(ctx: WorkgroupContext) -> vec3<bool> {
    let block = reduce_offset_block(&source, 0u, 36u, ctx);
    pack_offsets(&source, 0u, block, &words, 0u, ctx);
    storageBarrier();
    var matches = true;
    for(var bit = ctx.index; bit < 1120u; bit += WORKGROUP_SIZE) {
        let i = bit / 31u;
        var expected = 0u;
        if i < 36u {
            expected = ((source[i] - 501u) >> (bit % 31u)) & 1u;
        }
        matches &= ((words[bit / 32u] >> (bit % 32u)) & 1u) == expected;
    }
    return vec3(
            block.minimum == 501u && block.width == 31u && block.count == 36u && block.words == 35u,
            matches,
            offset_read(&words, 0u, block, 35u) == 2147484148u,
        );
}

@buffer(source, array(0xffffffffu, 0xffffffffu, 0xffffffffu))
@buffer(packed, 1u, 123u)
@buffer(words, 1u, 77u)
@expects(array(0u, 0u, 0u, 0u, 0xffffffffu, 0u, 3u, 0u, 77u, 0xffffffffu, 0xffffffffu))
fn test_zero_width(ctx: WorkgroupContext) -> array<u32, 11> {
    let empty = reduce_offset_block(&source, 0u, 0u, ctx);
    let same = reduce_offset_block(&source, 0u, 3u, ctx);
    pack_offsets(&source, 0u, empty, &words, 0u, ctx);
    storageBarrier();
    pack_offsets(&source, 0u, same, &words, 0u, ctx);
    storageBarrier();
    return array(
            empty.minimum,
            empty.width,
            empty.count,
            empty.words,
            same.minimum,
            same.width,
            same.count,
            same.words,
            words[0],
            offset_read(&words, 0u, same, 2u),
            offset_read_only(&packed, 0u, same, 1u),
        );
}

@buffer(source, array(9u, 0u, 0xffffffffu, 9u, 10u, 10u, 9u, 10u))
@buffer(words, 5u, 99u)
@expects(array(0u, 32u, 3u, 3u, 9u, 0u, 0xffffffffu, 9u, 1u, 5u, 1u, 22u, 10u, 99u))
fn test_extreme_widths(ctx: WorkgroupContext) -> array<u32, 14> {
    let wide = reduce_offset_block(&source, 0u, 3u, ctx);
    let narrow = reduce_offset_block(&source, 3u, 5u, ctx);
    pack_offsets(&source, 0u, wide, &words, 0u, ctx);
    pack_offsets(&source, 3u, narrow, &words, 3u, ctx);
    storageBarrier();
    return array(
            wide.minimum,
            wide.width,
            wide.count,
            wide.words,
            words[0],
            words[1],
            words[2],
            narrow.minimum,
            narrow.width,
            narrow.count,
            narrow.words,
            words[3],
            offset_read(&words, 3u, narrow, 4u),
            words[4],
        );
}

@buffer(source, array(81u, 105u, 73u, 79u))
@expects(true)
fn test_nested_reuse(ctx: WorkgroupContext) -> bool {
    var ok = true;
    for(var iteration = 0u; iteration < 2u; iteration++) {
        let parent = scratch_acquire(SCRATCH_SIZE - 2u * WORKGROUP_SIZE, ctx);
        if !allocation_ok(parent) {
            return false;
        }
        scratch[parent.first + ctx.index] = 3000u + ctx.index + iteration;
        workgroupBarrier();
        let a = reduce_offset_block(&source, 0u, 4u, ctx);
        let b = reduce_offset_block(&source, 2u, 2u, ctx);
        let other = (ctx.index + 1u) % WORKGROUP_SIZE;
        ok &= scratch[parent.first + other] == 3000u + other + iteration;
        ok &= a.minimum == 73u && a.width == 6u && a.words == 1u;
        ok &= b.minimum == 73u && b.width == 3u && b.words == 1u;
        workgroupBarrier();
        let released = scratch_release(parent, ctx);
        ok &= released;
    }
    let missing = scratch_max_missing(ctx);
    return ok && missing == 0u;
}

@buffer(source, array(17u, 18u))
@expects(vec3<bool>(true))
fn test_one_word_short(ctx: WorkgroupContext) -> vec3<bool> {
    let parent = scratch_acquire(SCRATCH_SIZE - 2u * WORKGROUP_SIZE + 1u, ctx);
    if !allocation_ok(parent) {
        return vec3(false);
    }
    scratch[parent.first + ctx.index] = 4000u + ctx.index;
    workgroupBarrier();
    reduce_offset_block(&source, 0u, 2u, ctx);
    let other = (ctx.index + 1u) % WORKGROUP_SIZE;
    let kept = scratch[parent.first + other] == 4000u + other;
    workgroupBarrier();
    let released = scratch_release(parent, ctx);
    let missing = scratch_max_missing(ctx);
    return vec3(kept, released, missing == 1u);
}

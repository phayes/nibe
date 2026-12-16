// Generated from src/shaders/collections/device/packed_array.test.wesl.j2. Do not edit.
import nibe_gpu::collections::device::packed_array::{
    packed_block_start,
    packed_block_words,
    packed_extract,
    packed_field,
    packed_field_at,
    packed_insert,
    packed_read,
    packed_read_only,
    packed_write
};

@group(1) @binding(0)
var<storage, read_write> words: array<u32>;
@group(1) @binding(1)
var<storage, read> source: array<u32>;

@expects(vec4u(0u, 1u, 2u, 7u))
fn test_block_rounding() -> vec4u {
    return vec4u(
            packed_block_words(0u, 32u),
            packed_block_words(8u, 4u),
            packed_block_words(7u, 5u),
            packed_block_start(1u, 3u, 2u),
        );
}

@expects(vec4u(134217728u, 4160749568u, 0xffffffffu, 0xffffffffu))
fn test_large_blocks() -> vec4u {
    return vec4u(
            packed_block_words(0xffffffffu, 1u),
            packed_block_words(0xffffffffu, 31u),
            packed_block_words(0xffffffffu, 32u),
            packed_block_start(1u, 0x7fffffffu, 2u),
        );
}

@expects(vec4u(134217730u, 31u, 1u, 31u))
fn test_last_bit_offset() -> vec4u {
    let f = packed_field(3u, 0xffffffffu, 32u);
    return vec4u(f.word, f.shift, f.low_bits, f.high_bits);
}

@expects(vec4u(10u, 3u, 5u, 0u))
fn test_indexed_field() -> vec4u {
    let f = packed_field_at(4u, 39u, 5u);
    return vec4u(f.word, f.shift, f.low_bits, f.high_bits);
}

// Bit offset 5100273721 starts at bit 25 of relative word 159383553.
@expects(vec4u(159383560u, 25u, 7u, 12u))
fn test_indexed_field_beyond_u32_bits() -> vec4u {
    let f = packed_field_at(7u, 268435459u, 19u);
    return vec4u(f.word, f.shift, f.low_bits, f.high_bits);
}

// Copy individual bits independently of the split computed by packed_field.
@expects(true)
fn test_all_widths_and_positions() -> bool {
    let original = vec2u(0x69ac1357u, 0x8bed0246u);
    let value = 0xd3719ac5u;
    for(var start = 0u; start < 32u; start++) {
        var expected = original;
        var mask = vec2u(0u);
        var extracted = 0u;
        for(var i = 0u; i < 32u; i++) {
            let word = (start + i) / 32u;
            let pos = (start + i) % 32u;
            mask[word] |= 1u << pos;
            extracted |= ((original[word] >> pos) & 1u) << i;
            expected[word] = (expected[word] & ~(1u << pos)) | (((value >> i) & 1u) << pos);
            let field = packed_field(4u, 64u + start, i + 1u);
            // Force every field bit to change in both directions.
            if field.word != 6u || packed_extract(field, original) != extracted
                || any(packed_insert(field, original, value) != expected)
                || any(packed_insert(field, vec2u(0u), 0xffffffffu) != mask)
                || any(packed_insert(field, vec2u(0xffffffffu), 0u) != ~mask) {
                return false;
            }
        }
    }
    return true;
}

@buffer(source, array(0xaaaaaaaau, 0x12345678u, 0x9abcdef0u))
@expects(vec4u(0x12345678u, 0x3579bde0u, 0x9abcdef0u, 1u))
fn test_read_only() -> vec4u {
    return vec4u(
            packed_read_only(&source, packed_field(1u, 0u, 32u)),
            packed_read_only(&source, packed_field(1u, 31u, 32u)),
            packed_read_only(&source, packed_field(1u, 32u, 32u)),
            packed_read_only(&source, packed_field(1u, 63u, 1u)),
        );
}

@buffer(words, 3u, 0xaaaaaaaau)
@expects(vec4u(0xaaaaaaaau, 0x89abcdefu, 0x2aaaaaaau, 0x2aau))
fn test_write_last_word() -> vec4u {
    packed_write(&words, packed_field(1u, 0u, 32u), 0x89abcdefu);
    packed_write(&words, packed_field(1u, 63u, 1u), 0xfffffffeu);
    return vec4u(words[0], words[1], words[2], packed_read(&words, packed_field(1u, 52u, 12u)));
}

fn pack_blocks(lane: u32, @builtin(workgroup_id) id: vec3u) {
    if lane == 0u {
        let first = packed_block_start(1u, id.x, packed_block_words(3u, 12u));
        packed_write(&words, packed_field(first, 0u, 12u), 0x123u + id.x);
        packed_write(&words, packed_field(first, 24u, 12u), 0xfffff456u + id.x);
        packed_write(&words, packed_field(first, 12u, 12u), 0x789u);
    }
}

@buffer(words, 6u, 0xaaaaaaaau)
@expects(
    array<u32, 7>(
        0xaaaaaaaau,
        0x56789123u,
        0xaaaaaaa4u,
        0x57789124u,
        0xaaaaaaa4u,
        0xaaaaaaaau,
        0x457u,
    ),
)
@setup(pack_blocks, 2, 1, 1)
fn test_adjacent_blocks(lane: u32) -> array<u32, 7> {
    return array<u32, 7>(
            words[0],
            words[1],
            words[2],
            words[3],
            words[4],
            words[5],
            packed_read(&words, packed_field(3u, 24u, 12u)),
        );
}

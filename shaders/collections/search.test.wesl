// Generated from src/shaders/collections/search.test.wesl.j2. Do not edit.
import nibe_gpu::collections::search::{
    sorted_search_begin,
    sorted_search_done,
    sorted_search_lower_step_f32,
    sorted_search_lower_step_i32,
    sorted_search_lower_step_u32,
    sorted_search_probe,
    sorted_search_probe_count,
    sorted_search_result,
    sorted_search_step,
    sorted_search_upper_step_f32,
    sorted_search_upper_step_i32,
    sorted_search_upper_step_u32
};

// Each case supplies a name, key type, starting index, keys, and search values.
// Compute expected bounds by counting keys below each value (lower bound)
// or at or below it (upper bound), then adding the starting index.
// Also check that probes stay in range and that each search takes the exact
// expected number of probes, including zero for an empty range.

fn key_empty(i: u32) -> u32 {
    switch i {
        default { return 0u; }
    }
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_empty_lower(value: u32) -> vec2u {
    let start = 5u;
    let end = 5u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_lower_step_u32(search, key_empty(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_empty_upper(value: u32) -> vec2u {
    let start = 5u;
    let end = 5u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_upper_step_u32(search, key_empty(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Check both insertion indices and require exactly 0 probes
// for each search.
@expects(vec4u(5u, 5u, 0u, 0u))
fn test_sorted_search_empty_0() -> vec4u {
    let value = 0u;
    let lower = search_empty_lower(value);
    let upper = search_empty_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 0 probes
// for each search.
@expects(vec4u(5u, 5u, 0u, 0u))
fn test_sorted_search_empty_1() -> vec4u {
    let value = 7u;
    let lower = search_empty_lower(value);
    let upper = search_empty_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

fn key_single(i: u32) -> u32 {
    switch i {
        case 0u { return 4u; }
        default { return 0u; }
    }
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_single_lower(value: u32) -> vec2u {
    let start = 0u;
    let end = 1u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_lower_step_u32(search, key_single(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_single_upper(value: u32) -> vec2u {
    let start = 0u;
    let end = 1u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_upper_step_u32(search, key_single(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Check both insertion indices and require exactly 1 probes
// for each search.
@expects(vec4u(0u, 0u, 1u, 1u))
fn test_sorted_search_single_0() -> vec4u {
    let value = 3u;
    let lower = search_single_lower(value);
    let upper = search_single_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 1 probes
// for each search.
@expects(vec4u(0u, 1u, 1u, 1u))
fn test_sorted_search_single_1() -> vec4u {
    let value = 4u;
    let lower = search_single_lower(value);
    let upper = search_single_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 1 probes
// for each search.
@expects(vec4u(1u, 1u, 1u, 1u))
fn test_sorted_search_single_2() -> vec4u {
    let value = 5u;
    let lower = search_single_lower(value);
    let upper = search_single_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

fn key_duplicates(i: u32) -> u32 {
    switch i {
        case 0u { return 1u; }
        case 1u { return 3u; }
        case 2u { return 3u; }
        case 3u { return 3u; }
        case 4u { return 7u; }
        case 5u { return 9u; }
        case 6u { return 9u; }
        default { return 0u; }
    }
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_duplicates_lower(value: u32) -> vec2u {
    let start = 0u;
    let end = 7u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_lower_step_u32(search, key_duplicates(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_duplicates_upper(value: u32) -> vec2u {
    let start = 0u;
    let end = 7u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_upper_step_u32(search, key_duplicates(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(0u, 0u, 4u, 4u))
fn test_sorted_search_duplicates_0() -> vec4u {
    let value = 0u;
    let lower = search_duplicates_lower(value);
    let upper = search_duplicates_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(0u, 1u, 4u, 4u))
fn test_sorted_search_duplicates_1() -> vec4u {
    let value = 1u;
    let lower = search_duplicates_lower(value);
    let upper = search_duplicates_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(1u, 1u, 4u, 4u))
fn test_sorted_search_duplicates_2() -> vec4u {
    let value = 2u;
    let lower = search_duplicates_lower(value);
    let upper = search_duplicates_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(1u, 4u, 4u, 4u))
fn test_sorted_search_duplicates_3() -> vec4u {
    let value = 3u;
    let lower = search_duplicates_lower(value);
    let upper = search_duplicates_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(4u, 4u, 4u, 4u))
fn test_sorted_search_duplicates_4() -> vec4u {
    let value = 4u;
    let lower = search_duplicates_lower(value);
    let upper = search_duplicates_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(5u, 5u, 4u, 4u))
fn test_sorted_search_duplicates_5() -> vec4u {
    let value = 8u;
    let lower = search_duplicates_lower(value);
    let upper = search_duplicates_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(5u, 7u, 4u, 4u))
fn test_sorted_search_duplicates_6() -> vec4u {
    let value = 9u;
    let lower = search_duplicates_lower(value);
    let upper = search_duplicates_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(7u, 7u, 4u, 4u))
fn test_sorted_search_duplicates_7() -> vec4u {
    let value = 10u;
    let lower = search_duplicates_lower(value);
    let upper = search_duplicates_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

fn key_offset_base(i: u32) -> u32 {
    switch i {
        case 0u { return 1u; }
        case 1u { return 3u; }
        case 2u { return 3u; }
        case 3u { return 3u; }
        case 4u { return 7u; }
        case 5u { return 9u; }
        case 6u { return 9u; }
        default { return 0u; }
    }
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_offset_base_lower(value: u32) -> vec2u {
    let start = 100u;
    let end = 107u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_lower_step_u32(search, key_offset_base(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_offset_base_upper(value: u32) -> vec2u {
    let start = 100u;
    let end = 107u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_upper_step_u32(search, key_offset_base(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(100u, 100u, 4u, 4u))
fn test_sorted_search_offset_base_0() -> vec4u {
    let value = 0u;
    let lower = search_offset_base_lower(value);
    let upper = search_offset_base_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(101u, 104u, 4u, 4u))
fn test_sorted_search_offset_base_1() -> vec4u {
    let value = 3u;
    let lower = search_offset_base_lower(value);
    let upper = search_offset_base_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(105u, 107u, 4u, 4u))
fn test_sorted_search_offset_base_2() -> vec4u {
    let value = 9u;
    let lower = search_offset_base_lower(value);
    let upper = search_offset_base_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(107u, 107u, 4u, 4u))
fn test_sorted_search_offset_base_3() -> vec4u {
    let value = 10u;
    let lower = search_offset_base_lower(value);
    let upper = search_offset_base_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

fn key_high_keys(i: u32) -> u32 {
    switch i {
        case 0u { return 5u; }
        case 1u { return 2147483648u; }
        case 2u { return 2147483648u; }
        case 3u { return 4294967294u; }
        default { return 0u; }
    }
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_high_keys_lower(value: u32) -> vec2u {
    let start = 0u;
    let end = 4u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_lower_step_u32(search, key_high_keys(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_high_keys_upper(value: u32) -> vec2u {
    let start = 0u;
    let end = 4u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_upper_step_u32(search, key_high_keys(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Check both insertion indices and require exactly 3 probes
// for each search.
@expects(vec4u(1u, 1u, 3u, 3u))
fn test_sorted_search_high_keys_0() -> vec4u {
    let value = 2147483647u;
    let lower = search_high_keys_lower(value);
    let upper = search_high_keys_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 3 probes
// for each search.
@expects(vec4u(1u, 3u, 3u, 3u))
fn test_sorted_search_high_keys_1() -> vec4u {
    let value = 2147483648u;
    let lower = search_high_keys_lower(value);
    let upper = search_high_keys_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 3 probes
// for each search.
@expects(vec4u(3u, 4u, 3u, 3u))
fn test_sorted_search_high_keys_2() -> vec4u {
    let value = 4294967294u;
    let lower = search_high_keys_lower(value);
    let upper = search_high_keys_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 3 probes
// for each search.
@expects(vec4u(4u, 4u, 3u, 3u))
fn test_sorted_search_high_keys_3() -> vec4u {
    let value = 4294967295u;
    let lower = search_high_keys_lower(value);
    let upper = search_high_keys_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

fn key_ends_at_max_index(i: u32) -> u32 {
    switch i {
        case 0u { return 0u; }
        case 1u { return 2u; }
        case 2u { return 2u; }
        case 3u { return 4u; }
        case 4u { return 6u; }
        default { return 0u; }
    }
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_ends_at_max_index_lower(value: u32) -> vec2u {
    let start = 4294967290u;
    let end = 4294967295u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_lower_step_u32(search, key_ends_at_max_index(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_ends_at_max_index_upper(value: u32) -> vec2u {
    let start = 4294967290u;
    let end = 4294967295u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_upper_step_u32(search, key_ends_at_max_index(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(4294967290u, 4294967291u, 4u, 4u))
fn test_sorted_search_ends_at_max_index_0() -> vec4u {
    let value = 0u;
    let lower = search_ends_at_max_index_lower(value);
    let upper = search_ends_at_max_index_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(4294967291u, 4294967293u, 4u, 4u))
fn test_sorted_search_ends_at_max_index_1() -> vec4u {
    let value = 2u;
    let lower = search_ends_at_max_index_lower(value);
    let upper = search_ends_at_max_index_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(4294967294u, 4294967294u, 4u, 4u))
fn test_sorted_search_ends_at_max_index_2() -> vec4u {
    let value = 5u;
    let lower = search_ends_at_max_index_lower(value);
    let upper = search_ends_at_max_index_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(4294967294u, 4294967295u, 4u, 4u))
fn test_sorted_search_ends_at_max_index_3() -> vec4u {
    let value = 6u;
    let lower = search_ends_at_max_index_lower(value);
    let upper = search_ends_at_max_index_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(4294967295u, 4294967295u, 4u, 4u))
fn test_sorted_search_ends_at_max_index_4() -> vec4u {
    let value = 7u;
    let lower = search_ends_at_max_index_lower(value);
    let upper = search_ends_at_max_index_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

fn key_runs_of_three(i: u32) -> u32 {
    switch i {
        case 0u { return 0u; }
        case 1u { return 0u; }
        case 2u { return 0u; }
        case 3u { return 1u; }
        case 4u { return 1u; }
        case 5u { return 1u; }
        case 6u { return 2u; }
        case 7u { return 2u; }
        case 8u { return 2u; }
        case 9u { return 3u; }
        case 10u { return 3u; }
        case 11u { return 3u; }
        case 12u { return 4u; }
        case 13u { return 4u; }
        case 14u { return 4u; }
        case 15u { return 5u; }
        case 16u { return 5u; }
        case 17u { return 5u; }
        case 18u { return 6u; }
        case 19u { return 6u; }
        case 20u { return 6u; }
        case 21u { return 7u; }
        case 22u { return 7u; }
        case 23u { return 7u; }
        case 24u { return 8u; }
        case 25u { return 8u; }
        case 26u { return 8u; }
        case 27u { return 9u; }
        case 28u { return 9u; }
        case 29u { return 9u; }
        case 30u { return 10u; }
        case 31u { return 10u; }
        case 32u { return 10u; }
        case 33u { return 11u; }
        case 34u { return 11u; }
        case 35u { return 11u; }
        case 36u { return 12u; }
        default { return 0u; }
    }
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_runs_of_three_lower(value: u32) -> vec2u {
    let start = 17u;
    let end = 54u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_lower_step_u32(search, key_runs_of_three(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_runs_of_three_upper(value: u32) -> vec2u {
    let start = 17u;
    let end = 54u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_upper_step_u32(search, key_runs_of_three(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Check both insertion indices and require exactly 7 probes
// for each search.
@expects(vec4u(17u, 20u, 7u, 7u))
fn test_sorted_search_runs_of_three_0() -> vec4u {
    let value = 0u;
    let lower = search_runs_of_three_lower(value);
    let upper = search_runs_of_three_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 7 probes
// for each search.
@expects(vec4u(32u, 35u, 7u, 7u))
fn test_sorted_search_runs_of_three_1() -> vec4u {
    let value = 5u;
    let lower = search_runs_of_three_lower(value);
    let upper = search_runs_of_three_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 7 probes
// for each search.
@expects(vec4u(50u, 53u, 7u, 7u))
fn test_sorted_search_runs_of_three_2() -> vec4u {
    let value = 11u;
    let lower = search_runs_of_three_lower(value);
    let upper = search_runs_of_three_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 7 probes
// for each search.
@expects(vec4u(53u, 54u, 7u, 7u))
fn test_sorted_search_runs_of_three_3() -> vec4u {
    let value = 12u;
    let lower = search_runs_of_three_lower(value);
    let upper = search_runs_of_three_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 7 probes
// for each search.
@expects(vec4u(54u, 54u, 7u, 7u))
fn test_sorted_search_runs_of_three_4() -> vec4u {
    let value = 13u;
    let lower = search_runs_of_three_lower(value);
    let upper = search_runs_of_three_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

fn key_signed(i: u32) -> i32 {
    switch i {
        case 0u { return -2147483647i - 1i; }
        case 1u { return -5i; }
        case 2u { return -5i; }
        case 3u { return -1i; }
        case 4u { return 0i; }
        case 5u { return 0i; }
        case 6u { return 3i; }
        default { return 0i; }
    }
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_signed_lower(value: i32) -> vec2u {
    let start = 0u;
    let end = 7u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_lower_step_i32(search, key_signed(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_signed_upper(value: i32) -> vec2u {
    let start = 0u;
    let end = 7u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_upper_step_i32(search, key_signed(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(0u, 1u, 4u, 4u))
fn test_sorted_search_signed_0() -> vec4u {
    let value = (-2147483647i - 1i);
    let lower = search_signed_lower(value);
    let upper = search_signed_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(1u, 1u, 4u, 4u))
fn test_sorted_search_signed_1() -> vec4u {
    let value = -6i;
    let lower = search_signed_lower(value);
    let upper = search_signed_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(1u, 3u, 4u, 4u))
fn test_sorted_search_signed_2() -> vec4u {
    let value = -5i;
    let lower = search_signed_lower(value);
    let upper = search_signed_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(3u, 3u, 4u, 4u))
fn test_sorted_search_signed_3() -> vec4u {
    let value = -2i;
    let lower = search_signed_lower(value);
    let upper = search_signed_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(4u, 6u, 4u, 4u))
fn test_sorted_search_signed_4() -> vec4u {
    let value = 0i;
    let lower = search_signed_lower(value);
    let upper = search_signed_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(6u, 7u, 4u, 4u))
fn test_sorted_search_signed_5() -> vec4u {
    let value = 3i;
    let lower = search_signed_lower(value);
    let upper = search_signed_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(7u, 7u, 4u, 4u))
fn test_sorted_search_signed_6() -> vec4u {
    let value = 4i;
    let lower = search_signed_lower(value);
    let upper = search_signed_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

fn key_float(i: u32) -> f32 {
    switch i {
        case 0u { return -2.5; }
        case 1u { return -1.0; }
        case 2u { return 0.0; }
        case 3u { return 0.0; }
        case 4u { return 0.5; }
        case 5u { return 0.5; }
        case 6u { return 0.5; }
        case 7u { return 8.0; }
        default { return 0.0; }
    }
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_float_lower(value: f32) -> vec2u {
    let start = 3u;
    let end = 11u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_lower_step_f32(search, key_float(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_float_upper(value: f32) -> vec2u {
    let start = 3u;
    let end = 11u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_upper_step_f32(search, key_float(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(3u, 3u, 4u, 4u))
fn test_sorted_search_float_0() -> vec4u {
    let value = -3.0;
    let lower = search_float_lower(value);
    let upper = search_float_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(4u, 5u, 4u, 4u))
fn test_sorted_search_float_1() -> vec4u {
    let value = -1.0;
    let lower = search_float_lower(value);
    let upper = search_float_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(5u, 5u, 4u, 4u))
fn test_sorted_search_float_2() -> vec4u {
    let value = -0.5;
    let lower = search_float_lower(value);
    let upper = search_float_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(5u, 7u, 4u, 4u))
fn test_sorted_search_float_3() -> vec4u {
    let value = 0.0;
    let lower = search_float_lower(value);
    let upper = search_float_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(7u, 10u, 4u, 4u))
fn test_sorted_search_float_4() -> vec4u {
    let value = 0.5;
    let lower = search_float_lower(value);
    let upper = search_float_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(10u, 10u, 4u, 4u))
fn test_sorted_search_float_5() -> vec4u {
    let value = 7.0;
    let lower = search_float_lower(value);
    let upper = search_float_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(11u, 11u, 4u, 4u))
fn test_sorted_search_float_6() -> vec4u {
    let value = 9.0;
    let lower = search_float_lower(value);
    let upper = search_float_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

fn key_signed_zeros(i: u32) -> f32 {
    switch i {
        case 0u { return -1.0; }
        case 1u { return -0.0; }
        case 2u { return 0.0; }
        case 3u { return 0.0; }
        case 4u { return 2.0; }
        default { return 0.0; }
    }
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_signed_zeros_lower(value: f32) -> vec2u {
    let start = 0u;
    let end = 5u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_lower_step_f32(search, key_signed_zeros(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Returns the insertion index and probe count. Returns `0xffffffffu` in both
// components if a probe is out of range or the search exceeds 40 probes.
fn search_signed_zeros_upper(value: f32) -> vec2u {
    let start = 0u;
    let end = 5u;
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_upper_step_f32(search, key_signed_zeros(at - start), value);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(1u, 4u, 4u, 4u))
fn test_sorted_search_signed_zeros_0() -> vec4u {
    let value = -0.0;
    let lower = search_signed_zeros_lower(value);
    let upper = search_signed_zeros_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check both insertion indices and require exactly 4 probes
// for each search.
@expects(vec4u(1u, 4u, 4u, 4u))
fn test_sorted_search_signed_zeros_1() -> vec4u {
    let value = 0.0;
    let lower = search_signed_zeros_lower(value);
    let upper = search_signed_zeros_upper(value);
    return vec4u(lower.x, upper.x, lower.y, upper.y);
}

// Check that an empty range at the largest index finishes without a probe
// and returns that index.
@expects(vec2<bool>(true))
fn test_sorted_search_begin_empty() -> vec2<bool> {
    let search = sorted_search_begin(4294967295u, 4294967295u);
    return vec2(sorted_search_done(search), sorted_search_result(search) == 4294967295u);
}

// Searching eight keys takes four probes whether the value matches the
// first key or is greater than every key.
@expects(vec2u(4u, 4u))
fn test_sorted_search_probe_counts() -> vec2u {
    return vec2u(lower_probe_count(8u, 0u), lower_probe_count(8u, 99u));
}

// Counts lower-bound probes for keys equal to their indices, from zero up to
// `count - 1`. Stops after 40 probes so a broken search cannot loop forever.
fn lower_probe_count(count: u32, value: u32) -> u32 {
    var search = sorted_search_begin(0u, count);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        search = sorted_search_lower_step_u32(search, sorted_search_probe(search), value);
    }
    return probes;
}

// Supplies the descending sequence 9, 7, 7, 7, 2, 0 for custom comparisons.
fn descending_key(i: u32) -> u32 {
    switch i {
        case 0u { return 9u; }
        case 1u { return 7u; }
        case 2u, 3u { return 7u; }
        case 4u { return 2u; }
        default { return 0u; }
    }
}

// Searches descending keys for the first key <= `value`, or < `value` when
// `strict` is true. Returns 6 if no key qualifies.
fn search_descending(value: u32, strict: bool) -> u32 {
    var search = sorted_search_begin(0u, 6u);
    for(var probes = 0u; probes < 40u && !sorted_search_done(search); probes++) {
        let key = descending_key(sorted_search_probe(search));
        search = sorted_search_step(search, select(key > value, key >= value, strict));
    }
    return sorted_search_result(search);
}

@expects(vec4u(1u, 1u, 0u, 5u))
fn test_sorted_search_step_descending() -> vec4u {
    return vec4u(
            search_descending(7u, false),
            search_descending(8u, false),
            search_descending(10u, false),
            search_descending(1u, false),
        );
}

@expects(vec4u(4u, 0u, 6u, 5u))
fn test_sorted_search_step_descending_strict() -> vec4u {
    return vec4u(
            search_descending(7u, true),
            search_descending(10u, true),
            search_descending(0u, true),
            search_descending(1u, true),
        );
}

// Even with unsorted keys, every probe must stay in `[start, end)` and the
// result in `[start, end]`. Searching these 1000 keys must take 11 probes;
// the result need not be a valid insertion position.
@expects(vec3<bool>(true))
fn test_sorted_search_unsorted_keys_stay_in_range() -> vec3<bool> {
    let start = 4294966295u;
    let end = 4294967295u;
    var in_range = true;
    var exact_count = true;
    var result_in_range = true;
    for(var value = 0u; value < 64u; value++) {
        var search = sorted_search_begin(start, end);
        var probes = 0u;
        for(; probes < 40u && !sorted_search_done(search); probes++) {
            let at = sorted_search_probe(search);
            in_range = in_range && at >= start && at < end;
            let key = (at * 2654435761u) ^ (at >> 7u);
            search = sorted_search_upper_step_u32(search, key, value * 67108864u);
        }
        exact_count = exact_count && probes == 11u && sorted_search_done(search);
        let result = sorted_search_result(search);
        result_in_range = result_in_range && result >= start && result <= end;
    }
    return vec3(in_range, exact_count, result_in_range);
}

// Check probe counts against fixed expectations for empty, small, and large
// ranges, including lengths at and just above powers of two.
@expects(vec4<bool>(true))
fn test_sorted_search_probe_count() -> vec4<bool> {
    let small = vec4u(
            sorted_search_probe_count(0u),
            sorted_search_probe_count(1u),
            sorted_search_probe_count(2u),
            sorted_search_probe_count(3u),
        );
    let middle = vec4u(
            sorted_search_probe_count(4u),
            sorted_search_probe_count(5u),
            sorted_search_probe_count(8u),
            sorted_search_probe_count(9u),
        );
    let large = vec3u(
            sorted_search_probe_count(0x80000000u),
            sorted_search_probe_count(0x80000001u),
            sorted_search_probe_count(0xffffffffu),
        );
    return vec4(
            all(small == vec4u(0u, 1u, 2u, 3u)),
            all(middle == vec4u(3u, 4u, 4u, 5u)),
            all(large == vec3u(32u, 33u, 33u)),
            sorted_search_probe_count(1000u) == 11u,
        );
}

// Searches `[start, end)` with a comparison that is true below `boundary`
// and false from there onward. Returns the result index and probe count.
// Returns `0xffffffffu` in both components if a probe is out of range or
// the search has not finished after 40 probes.
fn search_threshold(start: u32, end: u32, boundary: u32) -> vec2u {
    var search = sorted_search_begin(start, end);
    var probes = 0u;
    for(; probes < 40u && !sorted_search_done(search); probes++) {
        let at = sorted_search_probe(search);
        if at < start || at >= end {
            return vec2u(0xffffffffu);
        }
        search = sorted_search_step(search, at < boundary);
    }
    if !sorted_search_done(search) {
        return vec2u(0xffffffffu);
    }
    return vec2u(sorted_search_result(search), probes);
}

// Searching `[10, 15)` must return 10 after four probes.
// The result is the first false comparison, or `end` if all are true.
@expects(vec2u(10u, 4u))
fn test_sorted_search_step_finds_first_false_10() -> vec2u {
    return search_threshold(10u, 15u, 10u);
}

// Searching `[10, 15)` must return 11 after four probes.
// The result is the first false comparison, or `end` if all are true.
@expects(vec2u(11u, 4u))
fn test_sorted_search_step_finds_first_false_11() -> vec2u {
    return search_threshold(10u, 15u, 11u);
}

// Searching `[10, 15)` must return 12 after four probes.
// The result is the first false comparison, or `end` if all are true.
@expects(vec2u(12u, 4u))
fn test_sorted_search_step_finds_first_false_12() -> vec2u {
    return search_threshold(10u, 15u, 12u);
}

// Searching `[10, 15)` must return 13 after four probes.
// The result is the first false comparison, or `end` if all are true.
@expects(vec2u(13u, 4u))
fn test_sorted_search_step_finds_first_false_13() -> vec2u {
    return search_threshold(10u, 15u, 13u);
}

// Searching `[10, 15)` must return 14 after four probes.
// The result is the first false comparison, or `end` if all are true.
@expects(vec2u(14u, 4u))
fn test_sorted_search_step_finds_first_false_14() -> vec2u {
    return search_threshold(10u, 15u, 14u);
}

// Searching `[10, 15)` must return 15 after four probes.
// The result is the first false comparison, or `end` if all are true.
@expects(vec2u(15u, 4u))
fn test_sorted_search_step_finds_first_false_15() -> vec2u {
    return search_threshold(10u, 15u, 15u);
}

// Search the largest supported range, `[0, 0xffffffff)`, in both directions.
// All true comparisons must return `end`; all false must return `start`.
// Both searches must finish after exactly 33 probes.
@expects(vec4u(4294967295u, 33u, 0u, 33u))
fn test_sorted_search_full_range() -> vec4u {
    return vec4u(
            search_threshold(0u, 0xffffffffu, 0xffffffffu),
            search_threshold(0u, 0xffffffffu, 0u),
        );
}

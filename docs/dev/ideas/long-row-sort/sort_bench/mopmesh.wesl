// MOPMesh's `sort_rows` from `runtime_shaders/build_patch_rows.wesl`, with its
// row bounds read from `offsets` and its output written at the row's own offset.
// One workgroup per row: each element's position is the number of smaller
// elements in its row, counted through 64-element tiles in workgroup memory.
// Keys must be distinct within a row.

@group(0) @binding(0) var<storage, read> offsets: array<u32>;
@group(0) @binding(1) var<storage, read_write> src: array<u32>;
@group(0) @binding(2) var<storage, read_write> dst: array<u32>;

var<workgroup> bounds: vec2<u32>;
var<workgroup> tile: array<u32, 64>;

@compute @workgroup_size(64)
fn main(@builtin(local_invocation_index) lane: u32, @builtin(workgroup_id) group: vec3<u32>) {
    let row = group.x;
    if (lane == 0u) { bounds = vec2(offsets[row], offsets[row + 1u]); }
    let range = workgroupUniformLoad(&bounds);

    for (var first = range.x; first < range.y; first += 64u) {
        let mine = first + lane;
        var value = 0xffffffffu;
        if (mine < range.y) { value = src[mine]; }
        var rank = 0u;
        for (var start = range.x; start < range.y; start += 64u) {
            var other = 0xffffffffu;
            if (start + lane < range.y) { other = src[start + lane]; }
            tile[lane] = other;
            workgroupBarrier();
            for (var k = 0u; k < 64u; k++) {
                rank += u32(tile[k] < value);
            }
            workgroupBarrier();
        }
        if (mine < range.y) { dst[range.x + rank] = value; }
    }
}

// Generated from src/shaders/geom/marching.wesl.j2. Do not edit.
//! Trace a contour in 2D or build a surface mesh in 3D with [marching squares
//! and marching cubes](https://en.wikipedia.org/wiki/Marching_cubes). Start
//! with a grid of numbers, such as heights or signed distances, and choose the
//! value `level` to trace.
//!
//! Work on one cell at a time. A cell is the square or cube between
//! neighbouring samples.
//!
//! 1. Find which corners lie inside with [`marching_case_2d`] or
//!    [`marching_case_3d`]. The resulting number identifies the cell's case.
//! 2. In 2D, use [`marching_segment_count`] and [`marching_segment_edges`] to
//!    find the edges each segment crosses. In 3D, use
//!    [`marching_triangle_count`] and [`marching_triangle_edges`] to find the
//!    edges that hold each triangle's vertices.
//! 3. Pass each edge to [`marching_vertex_2d`] or [`marching_vertex_3d`] to
//!    find the crossing point.
//!
//! Your shader supplies the buffers and textures and reads the corner samples.
//!
//! Use finite samples. If any corner is missing, skip the cell and record a
//! count of 0. This leaves an opening around the missing data.
//!
//! ### Inside and outside
//!
//! Only samples strictly below `level` are inside. Equality counts as outside.
//! For signed distances, use `0` as the level. If larger values mean higher
//! density inside the shape, negate both the samples and the level.
//!
//! - Follow a segment from start to end with +x right and +y up. The inside
//!   stays on your left, so contours run counterclockwise around inside
//!   regions.
//! - Viewed from outside, triangle vertices run counterclockwise. In
//!   right-handed coordinates, `cross(b - a, c - a)` points outward for
//!   vertices `a`, `b` and `c`.
//!
//! A negative scale on one axis reverses both orientations.
//!
//! ### Corners and edges
//!
//! - Number corners by `x + 2 * y + 4 * z`. Each coordinate is an offset of `0`
//!   or `1` from the cell's lowest corner. Omit `z` in 2D. This matches the
//!   corner order of `bilinear` and `trilinear` in
//!   `nibe_gpu::math::interpolation`.
//! - Follow each edge from its lower corner to its higher corner. In 2D, edges
//!   0 and 1 follow x, and 2 and 3 follow y. In 3D, edges 0 to 3 follow x, 4 to
//!   7 follow y and 8 to 11 follow z. Within each group, sort by lower corner
//!   number.
//!
//! Use [`marching_corner_2d`] or [`marching_corner_3d`] to look up an offset
//! and [`marching_edge_2d`] or [`marching_edge_3d`] to look up an edge's
//! corners.
//!
//! ### Closed surfaces
//!
//! Store each grid sample once. Every cell sharing that point must read exactly
//! the same value. If cells compute it independently, rounding can put the same
//! point on opposite sides of `level` and leave a hole.
//!
//! With shared samples, neighbouring cells agree on how to connect vertices
//! across their common face or edge. Identify each vertex by its grid edge.
//! Exactly two triangles then use each triangle side in opposite directions,
//! except at the grid boundary. To close a surface where it leaves the grid,
//! make all outermost samples outside.
//!
//! This guarantee applies to connectivity. Rounding can still move vertices
//! slightly. See the section on sharing vertices.
//!
//! If only two diagonally opposite corners are inside, the contour keeps them
//! separate. This rule applies to every square and every cube face. Use a finer
//! grid if thin diagonal features break apart.
//!
//! ### Pack triangles into a buffer
//!
//! Each cell produces 0 to 5 triangles. To store them consecutively, first find
//! where each cell should start writing.
//!
//! 1. Store each cell's [`marching_triangle_count`] in `offsets`. For cases 0
//!    and 255 you can write 0 directly.
//! 2. Run `exclusive_scan_sum_u32` from `nibe_gpu::device::scan` over
//!    `offsets`. It replaces each count with the sum of all preceding counts,
//!    the index of the cell's first triangle. The [scan
//!    tutorial](../tutorial/scan.md) shows how to plan and record the required
//!    dispatches.
//! 3. Visit each cell again and write its triangles starting at its offset.
//!
//! Element 0 of the scan workspace holds the total triangle count. For an
//! indirect draw without reading this count back to the CPU, write the draw
//! arguments to a separate buffer. Use 3 times the total as the vertex count.
//!
//! The total must fit in a `u32`. Otherwise offsets wrap and cells overwrite
//! one another. Even at 5 triangles per cell, the total fits for up to
//! 858993459 cells. If you store 3 separate vertices per triangle, their
//! indices are guaranteed to fit for up to 286331153 cells.
//!
//! This example writes three `vec4f` vertices per triangle in step 3. The grid
//! has `dims` samples with x varying fastest.
//!
//! ```wesl
//! import nibe_gpu::memory::index::flatten_3d;
//! import nibe_gpu::geom::marching::{
//!     marching_case_3d, marching_corner_3d, marching_triangle_count,
//!     marching_triangle_edges, marching_vertex_3d,
//! };
//!
//! @group(0) @binding(0) var<storage, read> samples: array<f32>;
//! @group(0) @binding(1) var<storage, read> offsets: array<u32>;
//! @group(0) @binding(2) var<storage, read_write> vertices: array<vec4f>;
//!
//! fn sample_at(cell: vec3u, corner: u32, dims: vec3u) -> f32 {
//!     return samples[flatten_3d(cell + marching_corner_3d(corner), dims)];
//! }
//!
//! // Call once for each cell below `dims - 1`.
//! fn write_triangles(cell: vec3u, dims: vec3u, level: f32) {
//!     let lower = vec4f(sample_at(cell, 0u, dims), sample_at(cell, 1u, dims),
//!                       sample_at(cell, 2u, dims), sample_at(cell, 3u, dims));
//!     let upper = vec4f(sample_at(cell, 4u, dims), sample_at(cell, 5u, dims),
//!                       sample_at(cell, 6u, dims), sample_at(cell, 7u, dims));
//!     let cell_case = marching_case_3d(lower, upper, level);
//!     let first = offsets[flatten_3d(cell, dims - 1u)];
//!     let count = marching_triangle_count(cell_case);
//!     for (var i = 0u; i < count; i++) {
//!         let edges = marching_triangle_edges(cell_case, i);
//!         for (var k = 0u; k < 3u; k++) {
//!             let vertex = marching_vertex_3d(cell, edges[k], lower, upper, level);
//!             vertices[3u * (first + i) + k] = vec4f(vertex, 1.0);
//!         }
//!     }
//! }
//! ```
//!
//! For 2D contours, follow the same steps with at most 2 segments per cell.
//! Cases 0 and 15 produce none.
//!
//! ### Skip empty cells
//!
//! If most cells are empty, build a list of cells that produce triangles before
//! counting them.
//!
//! 1. Flag cells with a case other than 0 or 255. List them with
//!    `nibe_gpu::device::compact` as shown in the [compaction
//!    tutorial](../tutorial/compact.md). Allow space for every grid cell. A
//!    cell's index in this list is its rank.
//! 2. Set all entries in `offsets` to 0, one per grid cell. Store the triangle
//!    count for the cell at rank `r` in `offsets[r]`.
//! 3. Scan `offsets`. If only the GPU knows the list length, scan the entire
//!    buffer. Unused entries contribute 0.
//! 4. Look up each cell by rank `r` and start writing its triangles at
//!    `offsets[r]`. Here the rank replaces the grid index used in the example.
//!
//! ### Share vertices between triangles
//!
//! To avoid hairline cracks, compute each shared vertex once and let triangles
//! refer to it by number. Up to four cells share an edge. Even with identical
//! samples, separate calculations can differ in the last bits because WGSL
//! allows different rounding.
//!
//! Combine the grid coordinates of the edge's lower corner with its axis to get
//! an integer vertex ID.
//!
//! ```wesl
//! let edge = marching_edge_3d(edges[k]);
//! let corner = cell + marching_corner_3d(edge.low);
//! let vertex_id = 3u * flatten_3d(corner, dims) + edge.axis;
//! ```
//!
//! Each crossed grid edge gets a unique `vertex_id` below 3 times the sample
//! count. IDs fit in a `u32` for up to 1431655765 samples and wrap beyond that.
//! In 2D use `2u * flatten_2d(corner, dims) + edge.axis` for up to 2147483648
//! samples.
//!
//! Mark each ID in use. Scan the marks to assign consecutive vertex numbers,
//! then write each vertex once.
//!
//! Keep distinct IDs even when positions coincide. Merging by position can
//! connect unrelated parts of the surface.
//!
//! ### Triangles with no area
//!
//! If a sample equals `level` and cell coordinates are below 16777216 (2^24),
//! every crossing on an edge meeting that sample lands exactly there. Each
//! crossing keeps its own ID. Segments can have zero length and triangles can
//! have zero area. A sample that just touches the level can produce a closed
//! surface of zero volume.
//!
//! The counts include these segments and triangles. Skip them for drawing and
//! normal calculations. Keep them in a mesh with shared vertices so that each
//! interior side still belongs to two triangles.

// Provenance: original Nibe code. The case tables were derived for this module
// by `misc/tools/references/geom/marching.py` and are not copied from a
// published table. To change a table, change the script and paste its output.
//
// The script traces a cut between inside and outside corners on each face. Each
// crossed edge ends one cut and starts another, forming closed loops. The
// script tries every triangulation of each loop. It excludes diagonals on cell
// faces because a neighbour could reuse one and leave four triangles sharing
// it. With crossings at edge midpoints, no selected triangle faces against the
// inside-to-outside direction of any edge it touches.

import nibe_gpu::math::interpolation::inverse_lerp_f32;

// Each case stores its segment count in two bits.
const segment_counts = 0x15596554u;

// Each word holds four eight-bit cases. Each segment stores the start edge in
// two bits followed by the end edge in two bits.
const segment_edges = vec4u(0x0b030800u, 0x07360406u, 0x0901d80du, 0x00020c0eu);

// Read each case's row from the least significant hexadecimal digit. Digits 0
// to 14 give the edges for up to five triangles. Digit 15 gives the count.
//
// On Metal, Naga and Tint place this module constant in constant memory. The
// Apple defect described in docs/dev/issues/metal-local-array affects arrays
// created inside functions. Its README confirms this form works. Each row uses
// just two words because Naga's SPIR-V output copies the table to a local
// variable on every lookup.
const triangle_table = array<vec2u, 256>(
        vec2u(0x00000000u, 0x00000000u),
        vec2u(0x00000840u, 0x10000000u),
        vec2u(0x00000590u, 0x10000000u),
        vec2u(0x00985584u, 0x20000000u),
        vec2u(0x000004a1u, 0x10000000u),
        vec2u(0x008a1810u, 0x20000000u),
        vec2u(0x004a1590u, 0x20000000u),
        vec2u(0x858a1581u, 0x30000009u),
        vec2u(0x00000b51u, 0x10000000u),
        vec2u(0x00b51840u, 0x20000000u),
        vec2u(0x00b91190u, 0x20000000u),
        vec2u(0x84b91941u, 0x30000009u),
        vec2u(0x00ab5a54u, 0x20000000u),
        vec2u(0xb58a0a50u, 0x3000000au),
        vec2u(0xb44b0b90u, 0x3000000au),
        vec2u(0x00ab9a98u, 0x20000000u),
        vec2u(0x00000682u, 0x10000000u),
        vec2u(0x00642240u, 0x20000000u),
        vec2u(0x00682590u, 0x20000000u),
        vec2u(0x94492642u, 0x30000005u),
        vec2u(0x006824a1u, 0x20000000u),
        vec2u(0xa0260a10u, 0x30000006u),
        vec2u(0x824a1590u, 0x30000006u),
        vec2u(0xa1261521u, 0x40005926u),
        vec2u(0x00682b51u, 0x20000000u),
        vec2u(0x51642240u, 0x3000000bu),
        vec2u(0x82b91190u, 0x30000006u),
        vec2u(0x92b61641u, 0x40006b2bu),
        vec2u(0xb5a54682u, 0x3000000au),
        vec2u(0xb2b52250u, 0x4000ab66u),
        vec2u(0xb44b0b90u, 0x4000682au),
        vec2u(0xb66b2b92u, 0x3000000au),
        vec2u(0x00000972u, 0x10000000u),
        vec2u(0x00972840u, 0x20000000u),
        vec2u(0x00572520u, 0x20000000u),
        vec2u(0x84572852u, 0x30000005u),
        vec2u(0x009724a1u, 0x20000000u),
        vec2u(0x728a1810u, 0x30000009u),
        vec2u(0xa1572520u, 0x30000004u),
        vec2u(0x727a1571u, 0x40008a2au),
        vec2u(0x00972b51u, 0x20000000u),
        vec2u(0x72b51840u, 0x30000009u),
        vec2u(0xb0b70720u, 0x30000001u),
        vec2u(0x71241721u, 0x4000842bu),
        vec2u(0xb5a54972u, 0x3000000au),
        vec2u(0xb58a0a50u, 0x4000972au),
        vec2u(0xa2a72420u, 0x4000ab74u),
        vec2u(0xb78a2a72u, 0x3000000au),
        vec2u(0x00897876u, 0x20000000u),
        vec2u(0x76960640u, 0x30000009u),
        vec2u(0x76780570u, 0x30000008u),
        vec2u(0x00765564u, 0x20000000u),
        vec2u(0x978764a1u, 0x30000008u),
        vec2u(0xa1971910u, 0x4000a767u),
        vec2u(0x76780570u, 0x40004a18u),
        vec2u(0x767a1571u, 0x3000000au),
        vec2u(0x97876b51u, 0x30000008u),
        vec2u(0x76960640u, 0x4000b519u),
        vec2u(0xb0780b70u, 0x40008761u),
        vec2u(0x76b61641u, 0x3000000bu),
        vec2u(0x76ab5a54u, 0x40008978u),
        vec2u(0xa0960a50u, 0x5976ab56u),
        vec2u(0xb0780b70u, 0x5876ab44u),
        vec2u(0x00ab7a76u, 0x20000000u),
        vec2u(0x00000a63u, 0x10000000u),
        vec2u(0x00a63840u, 0x20000000u),
        vec2u(0x00a63590u, 0x20000000u),
        vec2u(0x85584a63u, 0x30000009u),
        vec2u(0x00463431u, 0x20000000u),
        vec2u(0x61631810u, 0x30000008u),
        vec2u(0x63431590u, 0x30000004u),
        vec2u(0x93963531u, 0x40009865u),
        vec2u(0x00a63b51u, 0x20000000u),
        vec2u(0x63b51840u, 0x3000000au),
        vec2u(0x63b91190u, 0x3000000au),
        vec2u(0x84b91941u, 0x4000a639u),
        vec2u(0x54463b43u, 0x3000000bu),
        vec2u(0x60350630u, 0x4000b538u),
        vec2u(0x63690460u, 0x4000b939u),
        vec2u(0x86b93963u, 0x30000009u),
        vec2u(0x00a83382u, 0x20000000u),
        vec2u(0xa2a42240u, 0x30000003u),
        vec2u(0x83382590u, 0x3000000au),
        vec2u(0xa2492a42u, 0x40005943u),
        vec2u(0x83382431u, 0x30000004u),
        vec2u(0x00231210u, 0x20000000u),
        vec2u(0x82431590u, 0x40004833u),
        vec2u(0x93392531u, 0x30000005u),
        vec2u(0x83382b51u, 0x3000000au),
        vec2u(0xa2a42240u, 0x4000b513u),
        vec2u(0x82b91190u, 0x4000a833u),
        vec2u(0x42b91941u, 0x53a2492au),
        vec2u(0xb2582b52u, 0x40008543u),
        vec2u(0xb2b52250u, 0x30000003u),
        vec2u(0x824b0b90u, 0x5483b433u),
        vec2u(0x00b93392u, 0x20000000u),
        vec2u(0x00a63972u, 0x20000000u),
        vec2u(0x63972840u, 0x3000000au),
        vec2u(0x63572520u, 0x3000000au),
        vec2u(0x84572852u, 0x4000a635u),
        vec2u(0x72463431u, 0x30000009u),
        vec2u(0x61631810u, 0x40009728u),
        vec2u(0x31572520u, 0x40004634u),
        vec2u(0x81861631u, 0x55728525u),
        vec2u(0x63972b51u, 0x3000000au),
        vec2u(0x72b51840u, 0x4000a639u),
        vec2u(0xb0b70720u, 0x4000a631u),
        vec2u(0x71241721u, 0x5a63842bu),
        vec2u(0x63b43972u, 0x4000b544u),
        vec2u(0x60350630u, 0x5972b538u),
        vec2u(0xb0b70720u, 0x5463b434u),
        vec2u(0x83863872u, 0x40008b7bu),
        vec2u(0x97a83873u, 0x30000008u),
        vec2u(0x70340730u, 0x4000a439u),
        vec2u(0x73780570u, 0x4000a838u),
        vec2u(0xa4573a53u, 0x30000005u),
        vec2u(0x83873431u, 0x40008974u),
        vec2u(0x71731910u, 0x30000009u),
        vec2u(0x31780570u, 0x54838734u),
        vec2u(0x00573531u, 0x20000000u),
        vec2u(0x83873b51u, 0x4000897au),
        vec2u(0x70340730u, 0x5b51a439u),
        vec2u(0xb0780b70u, 0x5a838731u),
        vec2u(0x43b71741u, 0x4000473au),
        vec2u(0x83873b43u, 0x5897b544u),
        vec2u(0x70350730u, 0x4000b539u),
        vec2u(0x00b73480u, 0x20000000u),
        vec2u(0x00000b73u, 0x10000000u),
        vec2u(0x000007b3u, 0x10000000u),
        vec2u(0x007b3840u, 0x20000000u),
        vec2u(0x007b3590u, 0x20000000u),
        vec2u(0x855847b3u, 0x30000009u),
        vec2u(0x007b34a1u, 0x20000000u),
        vec2u(0xb38a1810u, 0x30000007u),
        vec2u(0xb34a1590u, 0x30000007u),
        vec2u(0x858a1581u, 0x40007b39u),
        vec2u(0x00753351u, 0x20000000u),
        vec2u(0x53351840u, 0x30000007u),
        vec2u(0x91371190u, 0x30000007u),
        vec2u(0x83843341u, 0x40009877u),
        vec2u(0x545a3753u, 0x3000000au),
        vec2u(0x83870750u, 0x40008a37u),
        vec2u(0x90370430u, 0x40004a37u),
        vec2u(0x878a3783u, 0x30000009u),
        vec2u(0x007b3682u, 0x20000000u),
        vec2u(0xb3642240u, 0x30000007u),
        vec2u(0xb3682590u, 0x30000007u),
        vec2u(0x94492642u, 0x40007b35u),
        vec2u(0xb36824a1u, 0x30000007u),
        vec2u(0xa0260a10u, 0x40007b36u),
        vec2u(0x824a1590u, 0x40007b36u),
        vec2u(0xa1261521u, 0x57b35926u),
        vec2u(0x82753351u, 0x30000006u),
        vec2u(0x51642240u, 0x40007533u),
        vec2u(0x91371190u, 0x40006827u),
        vec2u(0x91371941u, 0x54926427u),
        vec2u(0xa3753682u, 0x4000a545u),
        vec2u(0xa0260a50u, 0x55a37536u),
        vec2u(0x90370430u, 0x56824a37u),
        vec2u(0xa3793692u, 0x4000a969u),
        vec2u(0x009b3932u, 0x20000000u),
        vec2u(0xb3932840u, 0x30000009u),
        vec2u(0xb2b32520u, 0x30000005u),
        vec2u(0xb3843832u, 0x40005b44u),
        vec2u(0xb39324a1u, 0x30000009u),
        vec2u(0x328a1810u, 0x40009b39u),
        vec2u(0xb2b32520u, 0x40004a15u),
        vec2u(0x328a1581u, 0x55b2852bu),
        vec2u(0x53932351u, 0x30000009u),
        vec2u(0x32351840u, 0x40009539u),
        vec2u(0x00321120u, 0x20000000u),
        vec2u(0x43832341u, 0x30000008u),
        vec2u(0xa3953932u, 0x4000a545u),
        vec2u(0x328a0a50u, 0x55a39539u),
        vec2u(0xa2a32420u, 0x30000004u),
        vec2u(0x008a3832u, 0x20000000u),
        vec2u(0x969b3693u, 0x30000008u),
        vec2u(0x93960640u, 0x40009b36u),
        vec2u(0x80360530u, 0x40005b36u),
        vec2u(0xb44b3643u, 0x30000005u),
        vec2u(0xb36934a1u, 0x40008969u),
        vec2u(0xa0960a10u, 0x59b36936u),
        vec2u(0x80360530u, 0x54a15b36u),
        vec2u(0x536a1561u, 0x40005b36u),
        vec2u(0x93953351u, 0x40008966u),
        vec2u(0x51960640u, 0x56939533u),
        vec2u(0x81361180u, 0x30000006u),
        vec2u(0x00643341u, 0x20000000u),
        vec2u(0xa3693953u, 0x5896a545u),
        vec2u(0x006a3950u, 0x20000000u),
        vec2u(0x80360430u, 0x40004a36u),
        vec2u(0x000006a3u, 0x10000000u),
        vec2u(0x00ba77a6u, 0x20000000u),
        vec2u(0xa77a6840u, 0x3000000bu),
        vec2u(0xa77a6590u, 0x3000000bu),
        vec2u(0xa6985584u, 0x4000ba77u),
        vec2u(0xb66b1461u, 0x30000007u),
        vec2u(0xb1861810u, 0x40007b66u),
        vec2u(0xb1461590u, 0x40007b66u),
        vec2u(0xb1581861u, 0x57b69856u),
        vec2u(0xa6a71751u, 0x30000007u),
        vec2u(0x71751840u, 0x40007a6au),
        vec2u(0xa0690a60u, 0x40007961u),
        vec2u(0x91a71941u, 0x57a69847u),
        vec2u(0x00675654u, 0x20000000u),
        vec2u(0x86870750u, 0x30000007u),
        vec2u(0x96690460u, 0x30000007u),
        vec2u(0x00987786u, 0x20000000u),
        vec2u(0xa77a2a82u, 0x3000000bu),
        vec2u(0xa2a42240u, 0x4000ba77u),
        vec2u(0xa2a82590u, 0x4000ba77u),
        vec2u(0xa2492a42u, 0x5ba75947u),
        vec2u(0xb1271421u, 0x40004827u),
        vec2u(0xb0270b10u, 0x30000007u),
        vec2u(0x71421590u, 0x54827b12u),
        vec2u(0xb1271521u, 0x40005927u),
        vec2u(0x82a71751u, 0x40007a2au),
        vec2u(0x71751240u, 0x57a2a42au),
        vec2u(0x91a71190u, 0x57a2a827u),
        vec2u(0x00792a41u, 0x20000000u),
        vec2u(0x54582752u, 0x30000008u),
        vec2u(0x00752250u, 0x20000000u),
        vec2u(0x42790470u, 0x40004827u),
        vec2u(0x00000792u, 0x10000000u),
        vec2u(0xa69b2b62u, 0x3000000bu),
        vec2u(0xb2b62840u, 0x4000ba69u),
        vec2u(0xb2b62520u, 0x4000ba65u),
        vec2u(0xb2b62852u, 0x5ba65845u),
        vec2u(0x626b1461u, 0x40009b2bu),
        vec2u(0xb1861810u, 0x59b2b626u),
        vec2u(0xb1461520u, 0x55b2b626u),
        vec2u(0x008625b1u, 0x20000000u),
        vec2u(0x61251621u, 0x4000952au),
        vec2u(0x51621840u, 0x5952a612u),
        vec2u(0xa0a60620u, 0x30000001u),
        vec2u(0x61241621u, 0x4000842au),
        vec2u(0x54462942u, 0x30000009u),
        vec2u(0x52860650u, 0x40005629u),
        vec2u(0x00462420u, 0x20000000u),
        vec2u(0x00000862u, 0x10000000u),
        vec2u(0x00ba99a8u, 0x20000000u),
        vec2u(0xa49b0b40u, 0x3000000bu),
        vec2u(0xa55a0a80u, 0x3000000bu),
        vec2u(0x00ba55a4u, 0x20000000u),
        vec2u(0x949b1491u, 0x30000008u),
        vec2u(0x009b1910u, 0x20000000u),
        vec2u(0xb1481580u, 0x4000b858u),
        vec2u(0x000005b1u, 0x10000000u),
        vec2u(0x95a81851u, 0x30000008u),
        vec2u(0x91951940u, 0x40009a4au),
        vec2u(0x00a81180u, 0x20000000u),
        vec2u(0x00000a41u, 0x10000000u),
        vec2u(0x00895854u, 0x20000000u),
        vec2u(0x00000950u, 0x10000000u),
        vec2u(0x00000480u, 0x10000000u),
        vec2u(0x00000000u, 0x00000000u),
    );

/// Returns a case number that records which corners are inside. Bit `c` is set
/// only for a sample strictly below `level` at corner `c`.
///
/// Both extremes produce no geometry. Case 0 has all corners outside and the
/// highest case has all corners inside.
///
/// Supply the four samples at offsets `(0, 0)`, `(1, 0)`, `(0, 1)` and
/// `(1, 1)`, in that order. The case ranges from 0 to 15.
///
/// @family marching_case
/// @variant dim=2d
@must_use public fn marching_case_2d(samples: vec4f, level: f32) -> u32 {
    return inside_bits(samples, level);
}

/// Returns the grid offset from the lowest corner to `corner`. Add this offset
/// to the cell coordinates to locate the sample. Each component is 0 or 1.
///
/// `corner` must be below 4.
///
/// @family marching_corner
/// @variant dim=2d
@must_use public fn marching_corner_2d(corner: u32) -> vec2u {
    return vec2u(corner & 1u, corner >> 1u);
}

/// Returns the axis, start corner and end corner of the numbered cell edge.
///
/// `edge` must be below 4, as returned by [`marching_segment_edges`].
///
/// @family marching_edge
/// @variant dim=2d
@must_use public fn marching_edge_2d(edge: u32) -> MarchingEdge {
    return edge_corners(edge >> 1u, edge & 1u);
}

/// Returns the position where an edge reaches `level`. In grid units the first
/// sample is at the origin and adjacent samples are 1 unit apart. Multiply the
/// result by the sample spacing and add the grid origin to get world
/// coordinates.
///
/// Set `cell` to the grid coordinates of the lowest corner. Use an edge listed
/// for this case and the same samples and `level` that determined the case.
/// [`marching_crossing`] assumes the value varies linearly along the edge.
///
/// Neighbouring cells can compute slightly different last bits for the same
/// vertex. For identical positions, store it once using the ID described in the
/// module introduction.
///
/// If a sample equals `level`, the vertex lands exactly there when every
/// component of `cell` is below 16777216 (2^24). At 65536 (2^16), representable
/// positions are 2^-7 apart. Beyond 2^24, adjacent samples can coincide. Adding
/// a corner offset of 1 to 4294967295 wraps to 0. For large grids, use
/// coordinates relative to a smaller block and add its position afterwards.
///
/// Supply `samples` in corner order and an `edge` below 4.
///
/// Known issue: on Metal through wgpu, fast math makes such differences
/// between cells more likely. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family marching_vertex
/// @variant dim=2d
@must_use
public fn marching_vertex_2d(cell: vec2u, edge: u32, samples: vec4f, level: f32) -> vec2f {
    let along = marching_edge_2d(edge);
    let t = marching_crossing(samples[along.low], samples[along.high], level);

    // Add integer offsets before conversion so all cells convert the same
    // coordinate.
    let corner = vec2f(cell + marching_corner_2d(along.low));
    let axes = vec2u(0u, 1u);
    return corner + select(vec2f(0.0), vec2f(t), axes == vec2u(along.axis));
}

/// Returns a case number that records which corners are inside. Bit `c` is set
/// only for a sample strictly below `level` at corner `c`.
///
/// Both extremes produce no geometry. Case 0 has all corners outside and the
/// highest case has all corners inside.
///
/// Put the four samples at z offset 0 in `lower` and those at z offset 1 in
/// `upper`. For both, use xy offsets `(0, 0)`, `(1, 0)`, `(0, 1)` and `(1, 1)`
/// in order. The case ranges from 0 to 255.
///
/// @family marching_case
/// @variant dim=3d
@must_use public fn marching_case_3d(lower: vec4f, upper: vec4f, level: f32) -> u32 {
    return inside_bits(lower, level) | (inside_bits(upper, level) << 4u);
}

/// Returns the grid offset from the lowest corner to `corner`. Add this offset
/// to the cell coordinates to locate the sample. Each component is 0 or 1.
///
/// `corner` must be below 8.
///
/// @family marching_corner
/// @variant dim=3d
@must_use public fn marching_corner_3d(corner: u32) -> vec3u {
    return vec3u(corner & 1u, (corner >> 1u) & 1u, corner >> 2u);
}

/// Returns the axis, start corner and end corner of the numbered cell edge.
///
/// `edge` must be below 12, as returned by [`marching_triangle_edges`].
///
/// @family marching_edge
/// @variant dim=3d
@must_use public fn marching_edge_3d(edge: u32) -> MarchingEdge {
    return edge_corners(edge >> 2u, edge & 3u);
}

/// Returns the position where an edge reaches `level`. In grid units the first
/// sample is at the origin and adjacent samples are 1 unit apart. Multiply the
/// result by the sample spacing and add the grid origin to get world
/// coordinates.
///
/// Set `cell` to the grid coordinates of the lowest corner. Use an edge listed
/// for this case and the same samples and `level` that determined the case.
/// [`marching_crossing`] assumes the value varies linearly along the edge.
///
/// Neighbouring cells can compute slightly different last bits for the same
/// vertex. For identical positions, store it once using the ID described in the
/// module introduction.
///
/// If a sample equals `level`, the vertex lands exactly there when every
/// component of `cell` is below 16777216 (2^24). At 65536 (2^16), representable
/// positions are 2^-7 apart. Beyond 2^24, adjacent samples can coincide. Adding
/// a corner offset of 1 to 4294967295 wraps to 0. For large grids, use
/// coordinates relative to a smaller block and add its position afterwards.
///
/// Supply `lower` and `upper` in corner order and an `edge` below 12.
///
/// Known issue: on Metal through wgpu, fast math makes such differences
/// between cells more likely. See
/// [known issues](../known_issues.md#fast-math-on-metal).
///
/// @family marching_vertex
/// @variant dim=3d
@must_use
public fn marching_vertex_3d(
    cell: vec3u,
    edge: u32,
    lower: vec4f,
    upper: vec4f,
    level: f32,
) -> vec3f {
    let along = marching_edge_3d(edge);
    let low = select(lower, upper, along.low >= 4u)[along.low & 3u];
    let high = select(lower, upper, along.high >= 4u)[along.high & 3u];
    let t = marching_crossing(low, high, level);

    // Add integer offsets before conversion so all cells convert the same
    // coordinate.
    let corner = vec3f(cell + marching_corner_3d(along.low));
    let axes = vec3u(0u, 1u, 2u);
    return corner + select(vec3f(0.0), vec3f(t), axes == vec3u(along.axis));
}

/// A cell edge directed towards increasing coordinates along one axis.
public struct MarchingEdge {
    /// Corner number at the lower end.
    low: u32,

    /// Corner number at the higher end.
    high: u32,

    /// The edge follows x (0), y (1) or z (2).
    axis: u32,
}

/// Returns the fraction of the edge where the value reaches `level`, assuming a
/// linear change between samples. The low corner is 0 and the high corner is 1.
///
/// Pass samples in [`MarchingEdge`] order, from low to high corner. Exactly one
/// must be below `level`. Equality at the low or high corner gives exactly 0 or
/// 1 respectively.
///
/// Repeated calls on identical samples can differ in their last bits. Compute
/// and store the fraction once if cells must agree exactly.
///
/// Known issue: on Metal through wgpu, fast math makes such differences more
/// likely. See [known issues](../known_issues.md#fast-math-on-metal).
///
/// If both values can lie on the same side of `level`, use
/// [`inverse_lerp`](nibe_gpu::math::interpolation::inverse_lerp). Its result is
/// unbounded and its endpoints need not be exact.
///
/// Pass this fraction to `mix` to interpolate colours or gradients at the
/// vertex.
@must_use public fn marching_crossing(low_sample: f32, high_sample: f32, level: f32) -> f32 {
    let t = clamp(inverse_lerp_f32(low_sample, high_sample, level), 0.0, 1.0);

    // Handle equality explicitly because WGSL division can round x / x away
    // from 1.
    return select(t, 1.0, high_sample == level);
}

/// Returns how many contour segments the square contributes (0 to 2).
///
/// Pass a `cell_case` below 16 from [`marching_case_2d`].
@must_use public fn marching_segment_count(cell_case: u32) -> u32 {
    return (segment_counts >> (2u * cell_case)) & 3u;
}

/// Returns the start and end edges of segment `i` in the square. With +x right
/// and +y up, following the segment keeps the inside on your left.
///
/// Use [`marching_case_2d`] for `cell_case` and choose `i` below
/// [`marching_segment_count`] for that case. Find both endpoints with
/// [`marching_vertex_2d`].
@must_use public fn marching_segment_edges(cell_case: u32, i: u32) -> vec2u {
    let shift = 8u * (cell_case & 3u) + 4u * i;
    return (vec2u(segment_edges[cell_case >> 2u]) >> (vec2u(0u, 2u) + shift)) & vec2u(3u);
}

/// Returns how many triangles the cube contributes (0 to 5).
///
/// Pass a `cell_case` below 256 from [`marching_case_3d`].
@must_use public fn marching_triangle_count(cell_case: u32) -> u32 {
    return triangle_table[cell_case].y >> 28u;
}

/// Returns the three cube edges containing the vertices of triangle `i`, in
/// counterclockwise order when viewed from outside.
///
/// Use [`marching_case_3d`] for `cell_case` and choose `i` below
/// [`marching_triangle_count`] for that case. Find each vertex with
/// [`marching_vertex_3d`].
@must_use public fn marching_triangle_edges(cell_case: u32, i: u32) -> vec3u {
    let row = triangle_table[cell_case];
    let digit = 3u * i + vec3u(0u, 1u, 2u);
    let words = select(vec3u(row.x), vec3u(row.y), digit >= vec3u(8u));
    return (words >> (4u * (digit & vec3u(7u)))) & vec3u(15u);
}

// Pack the inside flags in sample order, starting at bit 0.
fn inside_bits(samples: vec4f, level: f32) -> u32 {
    return dot(select(vec4u(0u), vec4u(1u, 2u, 4u, 8u), samples < vec4f(level)), vec4u(1u));
}

// `others` stores offsets for the remaining axes in increasing axis order.
// Insert a zero bit at `axis` to select the lower corner.
fn edge_corners(axis: u32, others: u32) -> MarchingEdge {
    let step = 1u << axis;
    let below = others & (step - 1u);
    let low = below | ((others - below) << 1u);
    return MarchingEdge(low, low | step, axis);
}

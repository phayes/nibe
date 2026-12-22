// Generated from src/shaders/geom/marching.wesl.j2. Do not edit.
//! Extract contour lines and surface meshes from a scalar field sampled on a
//! grid, with [marching squares and marching cubes](https://en.wikipedia.org/wiki/Marching_cubes).
//!
//! Each square or cube between neighbouring samples is a cell. A cell is
//! handled on its own, in three steps:
//!
//! 1. [`marching_case_2d`] or [`marching_case_3d`] turns the samples at its
//!    corners into a case number.
//! 2. [`marching_segment_count`] and [`marching_segment_edges`], or
//!    [`marching_triangle_count`] and [`marching_triangle_edges`], list the
//!    output of that case as edges of the cell.
//! 3. [`marching_vertex_2d`] or [`marching_vertex_3d`] places a vertex where
//!    the field crosses each edge.
//!
//! Your shader owns the buffers and textures and reads the samples.
//!
//! Samples must be finite. If some are missing, skip every cell that has a
//! missing corner and give it a count of 0. The output is then open around
//! the gap.
//!
//! ### Inside and outside
//!
//! A sample below `level` is inside. A sample equal to `level` is outside.
//! For a signed distance pass the distances and a level of `0`. For a density
//! that is higher inside, negate both the samples and the level.
//!
//! - Contour segments keep the inside on their left with +x right and +y up,
//!   so a contour runs counterclockwise around an inside region.
//! - Triangles are counterclockwise seen from outside. For corners `a`, `b`
//!   and `c`, `cross(b - a, c - a)` points outward in right-handed axes.
//!
//! Scaling by a negative factor along one axis reverses both.
//!
//! ### Corners and edges
//!
//! - Corner `x + 2 * y + 4 * z` is at offset `(x, y, z)` from the cell's
//!   lowest corner, where each offset is `0` or `1`. In 2D leave out `z`. This
//!   is the order that `bilinear` and `trilinear` in
//!   `nibe_gpu::math::interpolation` take their corners in.
//! - Edges run from their lower corner to their higher corner. In 2D, edges 0
//!   and 1 run along x and 2 and 3 along y. In 3D, edges 0 to 3 run along x,
//!   4 to 7 along y and 8 to 11 along z. Within an axis they are in the order
//!   of their lower corners.
//!
//! [`marching_corner_2d`], [`marching_corner_3d`], [`marching_edge_2d`] and
//! [`marching_edge_3d`] convert these numbers to offsets and corners.
//!
//! ### Closed surfaces
//!
//! Every cell must read exactly the same value for the same grid point. Store
//! the samples and read them back. If each cell evaluates the field itself,
//! two cells can get slightly different values, disagree about which side of
//! `level` a point is on, and leave a real hole.
//!
//! With shared samples, neighbouring cells always agree about the face or edge
//! between them. Name each vertex by the grid edge it lies on. Then every side
//! of a triangle is used by exactly two triangles, in opposite directions,
//! except on the outer boundary of the grid. The surface is open where it
//! leaves the grid. To close it there, make the outermost samples outside.
//!
//! This is about which vertices are connected, and it is exact. Positions are
//! rounded: see the section on sharing vertices.
//!
//! When only two diagonally opposite corners of a square are inside, they
//! could be joined or separate. Here they are always **separate**, on every
//! square and every face of a cube. Thin diagonal features can break up as a
//! result. Sample more finely to keep them connected.
//!
//! ### Write triangles without gaps
//!
//! Cells produce from 0 to 5 triangles each. To pack them into one buffer:
//!
//! 1. Write [`marching_triangle_count`] for every cell into `offsets`. Cases 0
//!    and 255 have no triangles, so write 0 for them without calling it.
//! 2. Run `exclusive_scan_sum_u32` from `nibe_gpu::device::scan` over
//!    `offsets`. This takes several dispatches, which the
//!    [scan tutorial](../tutorial/scan.md) shows how to plan and record. Each
//!    count becomes the index of that cell's first triangle.
//! 3. Visit every cell again and write its triangles from its offset on.
//!
//! The scan leaves the total number of triangles in element 0 of its
//! workspace. That is only a count, not the arguments of an indirect draw. To
//! draw without reading it back, write a separate argument buffer with 3 times
//! the total as the vertex count.
//!
//! The total must fit in a `u32`, or the offsets wrap and cells overwrite each
//! other. Allowing for 5 triangles in every cell, that is certain up to
//! 858993459 cells. The indices of separate vertices, 3 per triangle, are
//! certain to fit up to 286331153 cells.
//!
//! This is the last step, for a grid of `dims` samples with x varying
//! fastest and three `vec4f` vertices per triangle:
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
//! The same steps work for contour segments, with at most 2 per cell. Cases 0
//! and 15 have none.
//!
//! ### Skip empty cells
//!
//! Most cells of a large grid are usually empty. To visit only the others,
//! add a step before the count:
//!
//! 1. Flag each cell whose case is neither 0 nor 255. Use
//!    `nibe_gpu::device::compact` to list the flagged cells, as the
//!    [compaction tutorial](../tutorial/compact.md) shows. A cell's place in
//!    the list is its **rank**. The list needs room for every cell of the
//!    grid, however few are selected.
//! 2. Clear `offsets`, with one entry per cell of the grid, to 0. Then write
//!    the triangle count of the cell at rank `r` to `offsets[r]`.
//! 3. Scan `offsets`. When the number of listed cells is known only on the
//!    GPU, scan all the entries: the cleared ones add nothing.
//! 4. For each rank `r`, look up the cell in the list and write its triangles
//!    from `offsets[r]` on. Use the rank here, not the cell's grid index as in
//!    the example above.
//!
//! ### Share vertices between triangles
//!
//! Up to four cells share an edge, and each can compute its vertex. The
//! positions can differ in their last bits even though the samples are the
//! same, because WGSL does not fix how arithmetic rounds. That can leave
//! hairline cracks. Compute and store each shared vertex once instead, and let
//! the triangles refer to it by number.
//!
//! Identify the vertex with integers: the grid position of the edge's lower
//! corner and the edge's axis.
//!
//! ```wesl
//! let edge = marching_edge_3d(edges[k]);
//! let corner = cell + marching_corner_3d(edge.low);
//! let vertex_id = 3u * flatten_3d(corner, dims) + edge.axis;
//! ```
//!
//! Every crossed edge of the grid has its own `vertex_id`, below 3 times the
//! number of samples. Ids fit in a `u32` for up to 1431655765 samples and wrap
//! beyond that. In 2D use `2u * flatten_2d(corner, dims) + edge.axis`, for up
//! to 2147483648 samples.
//!
//! Mark the ids in use, scan the marks to number the vertices, and write each
//! vertex once.
//!
//! Do not merge vertices by position. Different vertices can land on the same
//! point, as the next section explains, and merging them can join parts of the
//! surface that should stay separate.
//!
//! ### Triangles with no area
//!
//! Where a sample equals `level`, all the vertices on its crossed edges land
//! exactly on that sample, for cell coordinates below 16777216 (2^24). They
//! stay different vertices with different ids. Triangles and segments there
//! can have zero size, and a sample that touches the level without crossing it
//! can give a closed speck of zero volume.
//!
//! They are still counted. Skip them when drawing or computing normals, but
//! keep them in a mesh with shared vertices: without them some sides would
//! belong to only one triangle.

// Provenance: original Nibe code. The case tables were derived for this module
// by `misc/tools/references/geom/marching.py` and are not copied from a
// published table. To change a table, change the script and paste its output.
//
// The script works from the geometry of a cell. On each face it cuts every
// inside corner off from its outside neighbours, directing each cut by the side
// the inside is on. Each crossed edge ends a cut on one of its faces and starts
// one on the other, so the cuts join into closed loops. It then picks a
// triangulation of each loop, trying them all. No chosen diagonal lies in a
// face of the cell: the neighbour could use the same diagonal, and four
// triangles would share it. With crossings at the edge midpoints, no chosen
// triangle faces against the inside-to-outside direction of an edge it touches.

import nibe_gpu::math::interpolation::inverse_lerp_f32;

// Two bits per case: its number of segments.
const segment_counts = 0x15596554u;

// Eight bits per case, four cases per word. Each segment takes a two-bit start
// edge, then a two-bit end edge.
const segment_edges = vec4u(0x0b030800u, 0x07360406u, 0x0901d80du, 0x00020c0eu);

// One row per case, as hexadecimal digits from the lowest up. Digits 0 to 14
// are the edges of up to five triangles and digit 15 is their number.
//
// Naga and Tint keep a module-scope constant in constant memory for Metal. The
// Apple defect in docs/dev/issues/metal-local-array needs an array created
// inside a function, and its README lists this form as correct. Naga's SPIR-V
// output copies the table to a local variable at each lookup, so rows are kept
// to two words.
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

/// Returns which corners of a cell are inside, as a case number. Bit `c` is
/// set when the sample at corner `c` is below `level`.
///
/// Case 0 is entirely outside and has no output. So has the highest case,
/// with every corner inside.
///
/// Pass the four samples in corner order: offsets `(0, 0)`, `(1, 0)`,
/// `(0, 1)`, then `(1, 1)`. The result is from 0 to 15.
///
/// @family marching_case
/// @variant dim=2d
@must_use public fn marching_case_2d(samples: vec4f, level: f32) -> u32 {
    return inside_bits(samples, level);
}

/// Returns the offset of a corner from the cell's lowest corner. Each
/// component is 0 or 1. Add it to the cell's coordinates to find the sample.
///
/// `corner` must be below 4.
///
/// @family marching_corner
/// @variant dim=2d
@must_use public fn marching_corner_2d(corner: u32) -> vec2u {
    return vec2u(corner & 1u, corner >> 1u);
}

/// Returns the axis and the two corners of an edge of the cell.
///
/// `edge` must be below 4, as returned by [`marching_segment_edges`].
///
/// @family marching_edge
/// @variant dim=2d
@must_use public fn marching_edge_2d(edge: u32) -> MarchingEdge {
    return edge_corners(edge >> 1u, edge & 1u);
}

/// Returns the point where the field crosses `level` on one edge of a cell,
/// in grid units: sample `(0, 0)` is at the origin and samples are 1 apart.
/// Multiply by the sample spacing and add the grid's origin to place it.
///
/// `cell` is the coordinate of the cell's lowest corner. Pass the same samples
/// and `level` as for the cell's case, and an edge that the case uses. The
/// field is taken to vary linearly along the edge. See [`marching_crossing`].
///
/// Cells that share the edge get points that can differ in their last bits.
/// To make them identical, store the point once and refer to it by the id
/// described in the module introduction.
///
/// If a sample is equal to `level`, the point is exactly on that sample when
/// every component of `cell` is below 16777216 (2^24). Precision falls as
/// coordinates grow: at coordinate 65536 (2^16) points are 2^-7 apart, and
/// beyond 2^24 even samples cannot all be told apart. A coordinate of
/// 4294967295 wraps to 0 when the corner's offset is added. For large grids,
/// pass coordinates within a smaller block and add the block's position
/// afterwards.
///
/// `samples` is in corner order and `edge` is below 4.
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

    // Add the corner in integers, so that every cell converts the same number.
    let corner = vec2f(cell + marching_corner_2d(along.low));
    let axes = vec2u(0u, 1u);
    return corner + select(vec2f(0.0), vec2f(t), axes == vec2u(along.axis));
}

/// Returns which corners of a cell are inside, as a case number. Bit `c` is
/// set when the sample at corner `c` is below `level`.
///
/// Case 0 is entirely outside and has no output. So has the highest case,
/// with every corner inside.
///
/// Pass the samples in corner order. `lower` holds the four with a z offset
/// of 0, at x and y offsets `(0, 0)`, `(1, 0)`, `(0, 1)`, then `(1, 1)`.
/// `upper` holds the four with a z offset of 1 in the same order. The result
/// is from 0 to 255.
///
/// @family marching_case
/// @variant dim=3d
@must_use public fn marching_case_3d(lower: vec4f, upper: vec4f, level: f32) -> u32 {
    return inside_bits(lower, level) | (inside_bits(upper, level) << 4u);
}

/// Returns the offset of a corner from the cell's lowest corner. Each
/// component is 0 or 1. Add it to the cell's coordinates to find the sample.
///
/// `corner` must be below 8.
///
/// @family marching_corner
/// @variant dim=3d
@must_use public fn marching_corner_3d(corner: u32) -> vec3u {
    return vec3u(corner & 1u, (corner >> 1u) & 1u, corner >> 2u);
}

/// Returns the axis and the two corners of an edge of the cell.
///
/// `edge` must be below 12, as returned by [`marching_triangle_edges`].
///
/// @family marching_edge
/// @variant dim=3d
@must_use public fn marching_edge_3d(edge: u32) -> MarchingEdge {
    return edge_corners(edge >> 2u, edge & 3u);
}

/// Returns the point where the field crosses `level` on one edge of a cell,
/// in grid units: sample `(0, 0)` is at the origin and samples are 1 apart.
/// Multiply by the sample spacing and add the grid's origin to place it.
///
/// `cell` is the coordinate of the cell's lowest corner. Pass the same samples
/// and `level` as for the cell's case, and an edge that the case uses. The
/// field is taken to vary linearly along the edge. See [`marching_crossing`].
///
/// Cells that share the edge get points that can differ in their last bits.
/// To make them identical, store the point once and refer to it by the id
/// described in the module introduction.
///
/// If a sample is equal to `level`, the point is exactly on that sample when
/// every component of `cell` is below 16777216 (2^24). Precision falls as
/// coordinates grow: at coordinate 65536 (2^16) points are 2^-7 apart, and
/// beyond 2^24 even samples cannot all be told apart. A coordinate of
/// 4294967295 wraps to 0 when the corner's offset is added. For large grids,
/// pass coordinates within a smaller block and add the block's position
/// afterwards.
///
/// `lower` and `upper` are in corner order and `edge` is below 12.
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

    // Add the corner in integers, so that every cell converts the same number.
    let corner = vec3f(cell + marching_corner_3d(along.low));
    let axes = vec3u(0u, 1u, 2u);
    return corner + select(vec3f(0.0), vec3f(t), axes == vec3u(along.axis));
}

/// An edge of a cell, running in the positive direction of its axis.
public struct MarchingEdge {
    /// Number of the corner where the edge starts.
    low: u32,

    /// Number of the corner where the edge ends.
    high: u32,

    /// Axis the edge runs along: 0 for x, 1 for y or 2 for z.
    axis: u32,
}

/// Returns how far along an edge the field crosses `level`, from 0 at the
/// edge's low corner to 1 at its high corner. The field is taken to vary
/// linearly between the two samples.
///
/// One sample must be below `level` and the other must not. A sample equal to
/// `level` gives exactly 0 or 1. Pass the samples from low to high corner, as
/// [`MarchingEdge`] orders them.
///
/// Two calls with the same samples can differ in the last bits. Where cells
/// must agree exactly, compute the result once and store it.
///
/// Known issue: on Metal through wgpu, fast math makes such differences more
/// likely. See [known issues](../known_issues.md#fast-math-on-metal).
///
/// For values that need not lie on either side of `level`, use
/// [`inverse_lerp`](nibe_gpu::math::interpolation::inverse_lerp), which does
/// not limit its result or make the ends exact.
///
/// Use the result to interpolate other values at the vertex, such as
/// gradients or colours, with `mix`.
@must_use public fn marching_crossing(low_sample: f32, high_sample: f32, level: f32) -> f32 {
    let t = clamp(inverse_lerp_f32(low_sample, high_sample, level), 0.0, 1.0);

    // WGSL lets a division round x / x away from 1. Tied vertices must coincide.
    return select(t, 1.0, high_sample == level);
}

/// Returns the number of contour segments in a square cell, from 0 to 2.
///
/// `cell_case` comes from [`marching_case_2d`] and must be below 16.
@must_use public fn marching_segment_count(cell_case: u32) -> u32 {
    return (segment_counts >> (2u * cell_case)) & 3u;
}

/// Returns the edges that contour segment `i` of a square cell starts and
/// ends on. The inside is on the left from start to end, with +x right and
/// +y up.
///
/// `cell_case` comes from [`marching_case_2d`]. `i` must be below its
/// [`marching_segment_count`]. Pass each edge to [`marching_vertex_2d`].
@must_use public fn marching_segment_edges(cell_case: u32, i: u32) -> vec2u {
    let shift = 8u * (cell_case & 3u) + 4u * i;
    return (vec2u(segment_edges[cell_case >> 2u]) >> (vec2u(0u, 2u) + shift)) & vec2u(3u);
}

/// Returns the number of triangles in a cube cell, from 0 to 5.
///
/// `cell_case` comes from [`marching_case_3d`] and must be below 256.
@must_use public fn marching_triangle_count(cell_case: u32) -> u32 {
    return triangle_table[cell_case].y >> 28u;
}

/// Returns the edges that hold the three corners of triangle `i` of a cube
/// cell, counterclockwise seen from outside.
///
/// `cell_case` comes from [`marching_case_3d`]. `i` must be below its
/// [`marching_triangle_count`]. Pass each edge to [`marching_vertex_3d`].
@must_use public fn marching_triangle_edges(cell_case: u32, i: u32) -> vec3u {
    let row = triangle_table[cell_case];
    let digit = 3u * i + vec3u(0u, 1u, 2u);
    let words = select(vec3u(row.x), vec3u(row.y), digit >= vec3u(8u));
    return (words >> (4u * (digit & vec3u(7u)))) & vec3u(15u);
}

// Bit `c` is set when sample `c` is inside.
fn inside_bits(samples: vec4f, level: f32) -> u32 {
    return dot(select(vec4u(0u), vec4u(1u, 2u, 4u, 8u), samples < vec4f(level)), vec4u(1u));
}

// `others` holds the edge's offsets on the other axes, lowest axis first.
// Opening a zero bit at `axis` gives the low corner.
fn edge_corners(axis: u32, others: u32) -> MarchingEdge {
    let step = 1u << axis;
    let below = others & (step - 1u);
    let low = below | ((others - below) << 1u);
    return MarchingEdge(low, low | step, axis);
}

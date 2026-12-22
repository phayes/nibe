//! Tests `sampling::depth_pyramid` against mip chains stored in GPU textures.

mod common;

use common::{dispatch, link_fixture, mip_size, open_device, read_words};
use wgpu::{BindingResource, BufferUsages, Extent3d, TextureFormat, TextureUsages};

/// Cover odd and even dimensions, one-texel strips and a single texel.
const SIZES: [[u32; 2]; 8] = [
    [1, 1],
    [4, 1],
    [8, 8],
    [7, 5],
    [6, 7],
    [1, 13],
    [15, 1],
    [10, 3],
];

struct Gpu {
    device: wgpu::Device,
    queue: wgpu::Queue,
    shader: wgpu::ShaderModule,
}

impl Gpu {
    fn new() -> Self {
        let (device, queue, _) = pollster::block_on(open_device());
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(link_fixture("depth_pyramid_texture", false).into()),
        });
        Self {
            device,
            queue,
            shader,
        }
    }

    fn dispatch(&self, entry: &str, bindings: &[(u32, BindingResource<'_>)], groups: [u32; 2]) {
        dispatch(
            &self.device,
            &self.queue,
            &self.shader,
            entry,
            bindings,
            groups,
        );
    }

    /// Allocates a full `r32float` mip chain and initializes the first
    /// `levels.len()` levels.
    fn texture(&self, dims: [u32; 2], levels: &[Vec<f32>]) -> wgpu::Texture {
        let texture = self.device.create_texture(&wgpu::TextureDescriptor {
            label: None,
            size: extent(dims),
            mip_level_count: level_count(dims),
            sample_count: 1,
            dimension: wgpu::TextureDimension::D2,
            format: TextureFormat::R32Float,
            usage: TextureUsages::TEXTURE_BINDING
                | TextureUsages::STORAGE_BINDING
                | TextureUsages::COPY_DST,
            view_formats: &[],
            texture_binding_view_dimension: None,
        });
        for (level, depths) in (0u32..).zip(levels) {
            let size = mip_size(dims, level);
            let bytes: Vec<u8> = depths.iter().flat_map(|d| d.to_le_bytes()).collect();
            self.queue.write_texture(
                wgpu::TexelCopyTextureInfo {
                    mip_level: level,
                    ..texture.as_image_copy()
                },
                &bytes,
                wgpu::TexelCopyBufferLayout {
                    offset: 0,
                    bytes_per_row: Some(4 * size[0]),
                    rows_per_image: None,
                },
                extent(size),
            );
        }
        texture
    }

    fn buffer(&self, size: u64, usage: BufferUsages) -> wgpu::Buffer {
        self.device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size,
            usage,
            mapped_at_creation: false,
        })
    }

    /// Tests each query for occlusion with standard depth first and reversed
    /// depth second.
    fn hidden(
        &self,
        standard: &wgpu::TextureView,
        reversed: &wgpu::TextureView,
        queries: &[Query],
    ) -> Vec<[bool; 2]> {
        let bytes: Vec<u8> = queries
            .iter()
            .flat_map(|q| {
                let [x0, y0] = q.low;
                let [x1, y1] = q.high;
                [x0, y0, x1, y1, q.nearest[0], q.nearest[1]]
            })
            .flat_map(f32::to_le_bytes)
            .collect();
        let input = self.buffer(
            bytes.len() as u64,
            BufferUsages::STORAGE | BufferUsages::COPY_DST,
        );
        self.queue.write_buffer(&input, 0, &bytes);
        let results = self.buffer(
            8 * queries.len() as u64,
            BufferUsages::STORAGE | BufferUsages::COPY_SRC,
        );
        self.dispatch(
            "test_queries",
            &[
                (0, BindingResource::TextureView(standard)),
                (1, BindingResource::TextureView(reversed)),
                (2, input.as_entire_binding()),
                (3, results.as_entire_binding()),
            ],
            [(queries.len() as u32).div_ceil(64), 1],
        );
        read_words(&self.device, &self.queue, &results)
            .as_chunks::<2>()
            .0
            .iter()
            .map(|pair| pair.map(|word| word == 1))
            .collect()
    }
}

/// Pairs the object's UV rectangle with its nearest depths in standard and
/// reversed order.
struct Query {
    low: [f32; 2],
    high: [f32; 2],
    nearest: [f32; 2],
}

fn extent([width, height]: [u32; 2]) -> Extent3d {
    Extent3d {
        width,
        height,
        depth_or_array_layers: 1,
    }
}

fn level_count(dims: [u32; 2]) -> u32 {
    dims[0].max(dims[1]).ilog2() + 1
}

/// Generates repeatable depths from 0.25 up to but excluding 0.75.
fn scattered_depths(dims: [u32; 2]) -> Vec<f32> {
    (0..dims[0] * dims[1])
        .map(|i| {
            let bits = (i + 1).wrapping_mul(2_654_435_769);
            let bits = (bits ^ (bits >> 15)).wrapping_mul(2_246_822_519);
            0.25 + (bits >> 23) as f32 / 1024.0
        })
        .collect()
}

/// Computes each reference level directly from full resolution. Assign each
/// input texel to its unique coarse texel using the documented coverage rule.
fn expected_chain(dims: [u32; 2], base: &[f32], farthest: fn(f32, f32) -> f32) -> Vec<Vec<f32>> {
    (0..level_count(dims))
        .map(|level| {
            let size = mip_size(dims, level);
            let mut out = vec![None; (size[0] * size[1]) as usize];
            for (i, &depth) in (0u32..).zip(base) {
                let x = ((i % dims[0]) >> level).min(size[0] - 1);
                let y = ((i / dims[0]) >> level).min(size[1] - 1);
                let slot = &mut out[(y * size[0] + x) as usize];
                *slot = Some(slot.map_or(depth, |d| farthest(d, depth)));
            }
            out.into_iter().map(Option::unwrap).collect()
        })
        .collect()
}

#[test]
fn reduction_matches_full_resolution_coverage_at_every_level() {
    let gpu = Gpu::new();
    for dims in SIZES.into_iter().filter(|dims| *dims != [1, 1]) {
        let base = scattered_depths(dims);
        let standard = expected_chain(dims, &base, f32::max);
        let reversed = expected_chain(dims, &base, f32::min);
        let expected: Vec<u32> = standard[1..]
            .iter()
            .flatten()
            .zip(reversed[1..].iter().flatten())
            .flat_map(|(s, r)| [s.to_bits(), r.to_bits()])
            .collect();

        let results = gpu.buffer(
            4 * expected.len() as u64,
            BufferUsages::STORAGE | BufferUsages::COPY_SRC,
        );
        let standard = gpu
            .texture(dims, &standard)
            .create_view(&Default::default());
        let reversed = gpu
            .texture(dims, &reversed)
            .create_view(&Default::default());
        gpu.dispatch(
            "reduce_levels",
            &[
                (0, BindingResource::TextureView(&standard)),
                (1, BindingResource::TextureView(&reversed)),
                (3, results.as_entire_binding()),
            ],
            [1, 1],
        );
        assert_eq!(
            read_words(&gpu.device, &gpu.queue, &results),
            expected,
            "{dims:?}"
        );
    }
}

/// Checks every rectangle on a half-texel grid against the individual
/// full-resolution texels it touches, including partly off-screen cases.
#[test]
fn hidden_test_agrees_with_brute_force() {
    let gpu = Gpu::new();
    for dims in SIZES {
        let base = scattered_depths(dims);
        let standard = gpu.texture(dims, &expected_chain(dims, &base, f32::max));

        // Dispatch once per level to build the reversed chain on the GPU.
        let reversed = gpu.texture(dims, std::slice::from_ref(&base));
        for level in 1..level_count(dims) {
            let view = |level| {
                reversed.create_view(&wgpu::TextureViewDescriptor {
                    base_mip_level: level,
                    mip_level_count: Some(1),
                    ..Default::default()
                })
            };
            let [width, height] = mip_size(dims, level);
            gpu.dispatch(
                "build_reversed",
                &[
                    (1, BindingResource::TextureView(&view(level - 1))),
                    (4, BindingResource::TextureView(&view(level))),
                ],
                [width.div_ceil(8), height.div_ceil(8)],
            );
        }

        // Enumerate intervals at half-texel steps that intersect the screen on
        // each axis.
        let ranges = |size: u32| {
            let end = 2 * size as i32 + 1;
            (-1..end).flat_map(move |low| (low.max(0)..=end).map(move |high| (low, high)))
        };
        let mut queries = Vec::new();
        for (y0, y1) in ranges(dims[1]) {
            for (x0, x1) in ranges(dims[0]) {
                let uv = |x: i32, y: i32| {
                    [
                        x as f32 / (2 * dims[0]) as f32,
                        y as f32 / (2 * dims[1]) as f32,
                    ]
                };
                let (low, high) = (uv(x0, y0), uv(x1, y1));

                // Equality with the farthest touched texel keeps the object
                // visible. Use `f64` so multiplying an `f32` UV by these small
                // sizes is exact.
                let touches = |texel: u32, axis: usize| {
                    let edge = |uv: [f32; 2]| f64::from(uv[axis]) * f64::from(dims[axis]);
                    f64::from(texel) <= edge(high) && f64::from(texel + 1) >= edge(low)
                };
                let nearest = (0u32..)
                    .zip(&base)
                    .filter(|(i, _)| touches(i % dims[0], 0) && touches(i / dims[0], 1))
                    .map(|(_, &depth)| [depth; 2])
                    .reduce(|[s, r], [depth, _]| [s.max(depth), r.min(depth)])
                    .unwrap();
                queries.push((Query { low, high, nearest }, false));

                // Moving behind all depths must hide the object.
                let nearest = [0.875, 0.125];
                queries.push((Query { low, high, nearest }, true));
            }
        }

        let (queries, expected): (Vec<_>, Vec<_>) = queries.into_iter().unzip();
        let actual = gpu.hidden(
            &standard.create_view(&Default::default()),
            &reversed.create_view(&Default::default()),
            &queries,
        );
        for ((query, expected), actual) in queries.iter().zip(expected).zip(actual) {
            assert_eq!(
                actual, [expected; 2],
                "{dims:?} from {:?} to {:?}",
                query.low, query.high
            );
        }
    }
}

/// Tests an 8x8 wall with a gap at (5, 4). The rectangles need level 1. A
/// coarser level would include the gap even for a neighbouring rectangle.
#[test]
fn wall_hides_beside_a_gap_but_not_over_it() {
    let gpu = Gpu::new();
    let dims = [8, 8];
    let wall = |gap| (0..64).map(|i| if i == 37 { gap } else { 0.5 }).collect();
    let (standard, reversed): (Vec<f32>, Vec<f32>) = (wall(1.0), wall(0.0));
    let standard = gpu.texture(dims, &expected_chain(dims, &standard, f32::max));
    let reversed = gpu.texture(dims, &expected_chain(dims, &reversed, f32::min));

    let nearest = [0.75, 0.25];
    let query = |low, high| Query { low, high, nearest };
    let queries = [
        query([0.28125; 2], [0.71875; 2]),
        query([0.03125; 2], [0.46875; 2]),
        query([0.03125, 0.53125], [0.46875, 0.96875]),
        query([0.53125, 0.03125], [0.96875, 0.46875]),
    ];
    assert_eq!(
        gpu.hidden(
            &standard.create_view(&Default::default()),
            &reversed.create_view(&Default::default()),
            &queries,
        ),
        [[false; 2], [true; 2], [true; 2], [true; 2]]
    );
}

/// Checks rounding protection for a UV supplied at runtime. The closest `f32`
/// to 5/6 lies just below it in texel 4 of 6, yet multiplying by 6 rounds to
/// exactly 5.
#[test]
fn product_that_rounds_past_an_edge_keeps_the_texel() {
    let gpu = Gpu::new();
    let dims = [6, 1];
    let texel_4 = |gap: f32| vec![0.5, 0.5, 0.5, 0.5, gap, 0.5];
    let standard = gpu.texture(dims, &expected_chain(dims, &texel_4(1.0), f32::max));
    let reversed = gpu.texture(dims, &expected_chain(dims, &texel_4(0.0), f32::min));
    let query = |low| Query {
        low: [low, 0.0],
        high: [1.0, 1.0],
        nearest: [0.75, 0.25],
    };
    let below = 5.0f32 / 6.0;
    assert!(f64::from(below) * 6.0 < 5.0 && below * 6.0 == 5.0);
    assert_eq!(
        gpu.hidden(
            &standard.create_view(&Default::default()),
            &reversed.create_view(&Default::default()),
            &[query(below), query(0.9)],
        ),
        [[false; 2], [true; 2]]
    );
}

/// Expect the object to remain visible if only level 0 is bound and the
/// rectangle needs a coarser level.
#[test]
fn missing_levels_are_visible() {
    let gpu = Gpu::new();
    let texture = gpu.texture([8, 8], &[vec![0.5; 64]]);
    let view = texture.create_view(&wgpu::TextureViewDescriptor {
        mip_level_count: Some(1),
        ..Default::default()
    });
    let one_texel = Query {
        low: [0.3, 0.3],
        high: [0.35, 0.35],
        nearest: [0.875, 0.125],
    };
    // An out-of-bounds read can return zero. Put the object behind zero as well
    // so an accidental read would hide it.
    let first_missing_level = Query {
        low: [0.3, 0.3],
        high: [0.6, 0.6],
        nearest: [2.0, -1.0],
    };
    let whole_screen = Query {
        low: [0.0, 0.0],
        high: [1.0, 1.0],
        nearest: [2.0, -1.0],
    };
    assert_eq!(
        gpu.hidden(
            &view,
            &view,
            &[one_texel, first_missing_level, whole_screen]
        ),
        [[true; 2], [false; 2], [false; 2]]
    );
}

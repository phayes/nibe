mod common;

use common::{link_fixture, open_device, read_words};
use wgpu::{BindingResource, Extent3d, TextureDimension, TextureFormat, TextureUsages};

fn dispatch(
    device: &wgpu::Device,
    queue: &wgpu::Queue,
    shader: &wgpu::ShaderModule,
    entry: &str,
    bindings: &[(u32, BindingResource<'_>)],
    groups: [u32; 2],
) {
    let pipeline = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: Some(entry),
        layout: None,
        module: shader,
        entry_point: Some(entry),
        compilation_options: Default::default(),
        cache: None,
    });
    let entries: Vec<_> = bindings
        .iter()
        .map(|(binding, resource)| wgpu::BindGroupEntry {
            binding: *binding,
            resource: resource.clone(),
        })
        .collect();
    let group = device.create_bind_group(&wgpu::BindGroupDescriptor {
        label: None,
        layout: &pipeline.get_bind_group_layout(0),
        entries: &entries,
    });
    let mut encoder = device.create_command_encoder(&Default::default());
    {
        let mut pass = encoder.begin_compute_pass(&Default::default());
        pass.set_pipeline(&pipeline);
        pass.set_bind_group(0, &group, &[]);
        pass.dispatch_workgroups(groups[0], groups[1], 1);
    }
    queue.submit([encoder.finish()]);
}

fn output(device: &wgpu::Device, words: u64) -> wgpu::Buffer {
    device.create_buffer(&wgpu::BufferDescriptor {
        label: None,
        size: words * 4,
        usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC,
        mapped_at_creation: false,
    })
}

#[test]
fn two_pass_blur_matches_dense_kernel_at_every_pixel() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_blur", false).into()),
    });
    const W: u32 = 11;
    const H: u32 = 5;
    let size = Extent3d {
        width: W,
        height: H,
        depth_or_array_layers: 1,
    };
    let desc = wgpu::TextureDescriptor {
        label: None,
        size,
        mip_level_count: 1,
        sample_count: 1,
        dimension: TextureDimension::D2,
        format: TextureFormat::Rgba16Float,
        usage: TextureUsages::TEXTURE_BINDING | TextureUsages::STORAGE_BINDING,
        view_formats: &[],
        texture_binding_view_dimension: None,
    };
    let temp = device
        .create_texture(&desc)
        .create_view(&Default::default());
    let src = device.create_texture(&wgpu::TextureDescriptor {
        size: Extent3d {
            width: 2 * W,
            height: 2 * H,
            ..size
        },
        mip_level_count: 2,
        format: TextureFormat::Rgba8Unorm,
        usage: TextureUsages::TEXTURE_BINDING | TextureUsages::COPY_DST,
        ..desc
    });
    // Impulses in different channels at a corner, a workgroup seam and two edges.
    // The horizontal pass produces multiples of 1/64, exactly representable in f16.
    let impulses = [(0, 0), (8, 2), (3, 4), (10, 1)];
    let mut image = vec![0u8; (W * H * 4) as usize];
    for (c, (x, y)) in impulses.into_iter().enumerate() {
        image[((x + y * W) * 4) as usize + c] = 255;
    }
    queue.write_texture(
        wgpu::TexelCopyTextureInfo {
            mip_level: 1,
            ..src.as_image_copy()
        },
        &image,
        wgpu::TexelCopyBufferLayout {
            offset: 0,
            bytes_per_row: Some(4 * W),
            rows_per_image: None,
        },
        size,
    );
    let pixels = output(&device, u64::from(W * H * 4));
    let groups = [W.div_ceil(8), H.div_ceil(8)];
    let view = src.create_view(&Default::default());
    dispatch(
        &device,
        &queue,
        &shader,
        "horizontal",
        &[
            (0, BindingResource::TextureView(&view)),
            (1, BindingResource::TextureView(&temp)),
        ],
        groups,
    );
    dispatch(
        &device,
        &queue,
        &shader,
        "vertical",
        &[
            (0, BindingResource::TextureView(&temp)),
            (2, pixels.as_entire_binding()),
        ],
        groups,
    );

    let words = read_words(&device, &queue, &pixels);
    let weights = [1, 6, 15, 20, 15, 6, 1];
    for y in 0..H {
        for x in 0..W {
            let mut expected = [0; 4];
            for (j, wy) in weights.iter().enumerate() {
                for (i, wx) in weights.iter().enumerate() {
                    let sx = (x + i as u32).saturating_sub(3).min(W - 1);
                    let sy = (y + j as u32).saturating_sub(3).min(H - 1);
                    for (c, pos) in impulses.iter().enumerate() {
                        if (sx, sy) == *pos {
                            expected[c] += wx * wy;
                        }
                    }
                }
            }
            for (c, sum) in expected.into_iter().enumerate() {
                let actual = f32::from_bits(words[((y * W + x) * 4) as usize + c]);
                assert_eq!(actual, sum as f32 / 4096.0, "({x}, {y}) channel {c}");
            }
        }
    }

    // The two passes commute. Check Y alone so swapping X and Y fails.
    // A 1 × 2 RG view also exercises the missing blue and alpha channels.
    let column = device.create_texture(&wgpu::TextureDescriptor {
        size: Extent3d {
            width: 1,
            height: 2,
            ..size
        },
        format: TextureFormat::Rg8Unorm,
        usage: TextureUsages::TEXTURE_BINDING | TextureUsages::COPY_DST,
        ..desc
    });
    queue.write_texture(
        column.as_image_copy(),
        &[255, 0, 0, 255],
        wgpu::TexelCopyBufferLayout {
            offset: 0,
            bytes_per_row: Some(2),
            rows_per_image: None,
        },
        column.size(),
    );
    let view = column.create_view(&Default::default());
    let pair = output(&device, 8);
    dispatch(
        &device,
        &queue,
        &shader,
        "vertical",
        &[
            (0, BindingResource::TextureView(&view)),
            (2, pair.as_entire_binding()),
        ],
        [1, 1],
    );
    let values: Vec<_> = read_words(&device, &queue, &pair)
        .into_iter()
        .map(f32::from_bits)
        .collect();
    // At each end the repeated centre gets (1 + 6 + 15 + 20) / 64.
    assert_eq!(
        values,
        [
            42.0 / 64.0,
            22.0 / 64.0,
            0.0,
            1.0,
            22.0 / 64.0,
            42.0 / 64.0,
            0.0,
            1.0
        ]
    );
}

#[test]
fn texture_boundaries_and_volume_axes() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_load", false).into()),
    });
    let input = |format, depth| {
        let size = Extent3d {
            width: 4,
            height: 2,
            depth_or_array_layers: depth,
        };
        let texture = device.create_texture(&wgpu::TextureDescriptor {
            label: None,
            size,
            mip_level_count: 1,
            sample_count: 1,
            dimension: if depth == 1 {
                TextureDimension::D2
            } else {
                TextureDimension::D3
            },
            format,
            usage: TextureUsages::TEXTURE_BINDING | TextureUsages::COPY_DST,
            view_formats: &[],
            texture_binding_view_dimension: None,
        });
        let data: Vec<_> = (0..8 * depth)
            .flat_map(|i| match format {
                TextureFormat::R32Float => (64.0 * i as f32).to_le_bytes(),
                TextureFormat::R32Sint => (-10 - i as i32).to_le_bytes(),
                TextureFormat::R32Uint => (100 + i).to_le_bytes(),
                _ => unreachable!(),
            })
            .collect();
        queue.write_texture(
            texture.as_image_copy(),
            &data,
            wgpu::TexelCopyBufferLayout {
                offset: 0,
                bytes_per_row: Some(16),
                rows_per_image: Some(2),
            },
            size,
        );
        texture.create_view(&Default::default())
    };
    let results = output(&device, 37);
    dispatch(
        &device,
        &queue,
        &shader,
        "main",
        &[
            (
                0,
                BindingResource::TextureView(&input(TextureFormat::R32Sint, 1)),
            ),
            (
                1,
                BindingResource::TextureView(&input(TextureFormat::R32Uint, 1)),
            ),
            (
                2,
                BindingResource::TextureView(&input(TextureFormat::R32Sint, 2)),
            ),
            (
                3,
                BindingResource::TextureView(&input(TextureFormat::R32Uint, 2)),
            ),
            (
                4,
                BindingResource::TextureView(&input(TextureFormat::R32Float, 2)),
            ),
            (5, results.as_entire_binding()),
            (
                6,
                BindingResource::TextureView(&input(TextureFormat::R32Float, 1)),
            ),
        ],
        [1, 1],
    );
    let words = read_words(&device, &queue, &results);
    assert_eq!(&words[..4], &[(-14i32) as u32, 103, (-15i32) as u32, 112]);
    // At (0,1,0) the centre is 256. X gains 15 + 2*6 + 3*1.
    // The opposite Y and Z faces get 22/64 with steps of -256 and +512.
    assert_eq!(
        &words[4..7],
        &[286f32.to_bits(), 168f32.to_bits(), 432f32.to_bits()]
    );
    // On a width-four row, x=-1 wraps to 3, mirrors to 0 and reflects
    // to 1. The last two probes are outside and inside a constant border.
    for (chunk, row) in words[7..].as_chunks::<15>().0.iter().zip([4i32, 12]) {
        let indices = [row + 3, row, row + 1, 0, row + 1];
        let mut signed = indices.map(|i| (-10 - i) as u32);
        let mut unsigned = indices.map(|i| 100 + i as u32);
        let mut float = indices.map(|i| (64.0 * i as f32).to_bits());
        signed[3] = 77;
        unsigned[3] = 77;
        float[3] = 77f32.to_bits();
        assert_eq!(&chunk[..5], &signed);
        assert_eq!(&chunk[5..10], &unsigned);
        assert_eq!(&chunk[10..], &float);
    }
}

/// The boundary rules, in the order `texture_load_linear.wesl` stores them.
#[derive(Clone, Copy, Debug)]
enum Boundary {
    Clamped,
    Wrapped,
    Mirrored,
    Reflected,
    Border,
}

const BOUNDARIES: [Boundary; 5] = [
    Boundary::Clamped,
    Boundary::Wrapped,
    Boundary::Mirrored,
    Boundary::Reflected,
    Boundary::Border,
];

/// The border value in `texture_load_linear.wesl`.
const BORDER: [f64; 4] = [1000.0, -3.0, 17.0, 0.5];

/// The texel that index `k` reads on an axis of `n` texels, or `None` for the
/// border.
fn boundary_index(boundary: Boundary, k: i64, n: i64) -> Option<i64> {
    match boundary {
        Boundary::Clamped => Some(k.clamp(0, n - 1)),
        Boundary::Wrapped => Some(k.rem_euclid(n)),
        Boundary::Mirrored => {
            let phase = k.rem_euclid(2 * n);
            Some(phase.min(2 * n - 1 - phase))
        }
        Boundary::Reflected if n == 1 => Some(0),
        Boundary::Reflected => {
            let phase = k.rem_euclid(2 * (n - 1));
            Some(phase.min(2 * (n - 1) - phase))
        }
        Boundary::Border => (0..n).contains(&k).then_some(k),
    }
}

/// The size of mip level `level` of a texture of `dims` texels.
fn level_dims(dims: [u32; 3], level: u32) -> [u32; 3] {
    dims.map(|n| (n >> level).max(1))
}

/// The test texel in channel `c` at `p`: a whole number below 1021, different
/// at every position of a level.
fn texel_value(dims: [u32; 3], level: u32, p: [i64; 3], c: usize) -> f64 {
    let [width, height, _] = dims.map(i64::from);
    let index = p[0] + width * (p[1] + height * p[2]);
    ((387 * (index + 1) + 97 * i64::from(level) + 211 * c as i64) % 1021) as f64
}

/// The four channels of every texel of the first `level_count` levels of a
/// texture of `dims` texels, from [`texel_value`].
fn test_levels(dims: [u32; 3], level_count: u32) -> Vec<Vec<f32>> {
    (0..level_count)
        .map(|level| {
            let size = level_dims(dims, level);
            let [width, height, depth] = size.map(i64::from);
            let mut texels = Vec::new();
            for z in 0..depth {
                for y in 0..height {
                    for x in 0..width {
                        texels
                            .extend((0..4).map(|c| texel_value(size, level, [x, y, z], c) as f32));
                    }
                }
            }
            texels
        })
        .collect()
}

/// The filtered value at `texel` in a level of size `dims`: every texel within
/// one of `texel` on each of the first `axes` axes, weighted by one minus its
/// distance along each axis.
fn linear_reference(
    dims: [u32; 3],
    level: u32,
    axes: usize,
    texel: [f32; 3],
    boundary: Boundary,
) -> [f64; 4] {
    // The index and weight of each texel in reach, one list per axis.
    let taps: Vec<Vec<(i64, f64)>> = (0..3)
        .map(|axis| {
            if axis >= axes {
                return vec![(0, 1.0)];
            }
            let position = f64::from(texel[axis]);
            let near = position.floor() as i64;
            (near - 1..=near + 1)
                .map(|k| (k, 1.0 - (position - (k as f64 + 0.5)).abs()))
                .filter(|(_, weight)| *weight > 0.0)
                .collect()
        })
        .collect();

    let mut sum = [0.0; 4];
    for &(z, wz) in &taps[2] {
        for &(y, wy) in &taps[1] {
            for &(x, wx) in &taps[0] {
                let index = |k, axis: usize| boundary_index(boundary, k, dims[axis].into());
                let source = index(x, 0).zip(index(y, 1)).zip(index(z, 2));
                for (c, total) in sum.iter_mut().enumerate() {
                    let value = match source {
                        Some(((x, y), z)) => texel_value(dims, level, [x, y, z], c),
                        None => BORDER[c],
                    };
                    *total += wx * wy * wz * value;
                }
            }
        }
    }
    sum
}

/// Runs an entry point of `texture_load_linear.wesl` on the texture `view`,
/// bound at `binding`, and returns the five results of each probe. `samplers`
/// are bound from binding 4 onwards.
fn linear_loads(
    device: &wgpu::Device,
    queue: &wgpu::Queue,
    shader: &wgpu::ShaderModule,
    (entry, binding): (&str, u32),
    view: &wgpu::TextureView,
    samplers: &[wgpu::Sampler],
    probes: &[[f32; 4]],
) -> Vec<[[f32; 4]; 5]> {
    let input = device.create_buffer(&wgpu::BufferDescriptor {
        label: Some("probes"),
        size: 16 * probes.len() as u64,
        usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_DST,
        mapped_at_creation: false,
    });
    let bytes: Vec<_> = probes
        .iter()
        .flatten()
        .flat_map(|value| value.to_le_bytes())
        .collect();
    queue.write_buffer(&input, 0, &bytes);

    let results = output(device, 20 * probes.len() as u64);
    let mut bindings = vec![
        (binding, BindingResource::TextureView(view)),
        (2, input.as_entire_binding()),
        (3, results.as_entire_binding()),
    ];
    bindings.extend((4..).zip(samplers.iter().map(BindingResource::Sampler)));
    let groups = [(probes.len() as u32).div_ceil(64), 1];
    dispatch(device, queue, shader, entry, &bindings, groups);
    read_words(device, queue, &results)
        .as_chunks::<20>()
        .0
        .iter()
        .map(|words| {
            std::array::from_fn(|mode| std::array::from_fn(|c| f32::from_bits(words[4 * mode + c])))
        })
        .collect()
}

/// Creates a sampled texture of `dims` texels, three-dimensional if `volume`,
/// and fills each level with the matching entry of `levels`.
fn sampled_texture(
    device: &wgpu::Device,
    queue: &wgpu::Queue,
    volume: bool,
    dims: [u32; 3],
    format: TextureFormat,
    levels: &[Vec<f32>],
) -> wgpu::TextureView {
    let extent = |[width, height, depth_or_array_layers]: [u32; 3]| Extent3d {
        width,
        height,
        depth_or_array_layers,
    };
    let texture = device.create_texture(&wgpu::TextureDescriptor {
        label: None,
        size: extent(dims),
        mip_level_count: levels.len() as u32,
        sample_count: 1,
        dimension: if volume {
            TextureDimension::D3
        } else {
            TextureDimension::D2
        },
        format,
        usage: TextureUsages::TEXTURE_BINDING | TextureUsages::COPY_DST,
        view_formats: &[],
        texture_binding_view_dimension: None,
    });
    for (level, texels) in (0..).zip(levels) {
        let size = level_dims(dims, level);
        let bytes: Vec<_> = match format {
            TextureFormat::Rgba8Unorm => texels.iter().map(|v| *v as u8).collect(),
            _ => texels.iter().flat_map(|v| v.to_le_bytes()).collect(),
        };
        queue.write_texture(
            wgpu::TexelCopyTextureInfo {
                mip_level: level,
                ..texture.as_image_copy()
            },
            &bytes,
            wgpu::TexelCopyBufferLayout {
                offset: 0,
                bytes_per_row: Some(bytes.len() as u32 / (size[1] * size[2])),
                rows_per_image: Some(size[1]),
            },
            extent(size),
        );
    }
    texture.create_view(&Default::default())
}

#[test]
fn linear_loads_match_reference_across_every_edge() {
    let (device, queue, _) = pollster::block_on(open_device());
    let info = device.adapter_info();
    eprintln!("adapter: {} ({:?})", info.name, info.backend);
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_load_linear", false).into()),
    });

    // Sizes that aren't powers of two, a second mip level with its own size and
    // texels, and each axis in turn reduced to a single texel.
    let cases = [
        (2, [10, 6, 1], 2),
        (2, [1, 5, 1], 1),
        (2, [5, 1, 1], 1),
        (3, [6, 10, 7], 2),
        (3, [1, 3, 4], 1),
        (3, [3, 1, 4], 1),
        (3, [3, 4, 1], 1),
    ];
    for (axes, dims, level_count) in cases {
        let levels = test_levels(dims, level_count);
        let volume = axes == 3;
        let format = TextureFormat::Rgba32Float;
        let view = sampled_texture(&device, &queue, volume, dims, format, &levels);

        let mut probes = Vec::new();
        for level in 0..level_count {
            // Positions on both sides of each edge and up to two sizes beyond
            // it, including texel centres. Every one is a multiple of 1/8.
            let positions = level_dims(dims, level).map(|n| {
                let n = n as f32;
                [
                    -2.0 * n - 0.375,
                    -n - 0.875,
                    -1.25,
                    -0.5,
                    -0.125,
                    0.0,
                    0.375,
                    0.5,
                    n - 0.5,
                    n - 0.25,
                    n,
                    n + 0.125,
                    n + 1.25,
                    2.0 * n + 1.625,
                ]
            });
            let depths = if volume { &positions[2][..] } else { &[0.0] };
            for &z in depths {
                for y in positions[1] {
                    for x in positions[0] {
                        probes.push([x, y, z, level as f32]);
                    }
                }
            }

            // The ends of the documented range, on one axis at a time, and the
            // largest coordinates with a quarter-texel fraction.
            let quarter = 4194303.0 + 0.25;
            for far in [
                -8388607.5, -8388607.0, -quarter, quarter, 8388607.0, 8388607.5,
            ] {
                for axis in 0..axes {
                    let mut probe = [0.75, 0.125, 0.875, level as f32];
                    probe[axis] = far;
                    probes.push(probe);
                }
            }
        }

        // Whole texels and steps of 1/8 keep every product and sum exact in
        // `f32`, whichever form of `mix` the GPU uses, so compare exactly.
        let target = if volume {
            ("load_3d", 1)
        } else {
            ("load_2d", 0)
        };
        let results = linear_loads(&device, &queue, &shader, target, &view, &[], &probes);
        assert_eq!(results.len(), probes.len());
        for ([x, y, z, level], actual) in probes.into_iter().zip(results) {
            let level = level as u32;
            let size = level_dims(dims, level);
            for (boundary, actual) in BOUNDARIES.into_iter().zip(actual) {
                let expected = linear_reference(size, level, axes, [x, y, z], boundary);
                assert_eq!(
                    actual.map(f64::from),
                    expected,
                    "{boundary:?} {axes}D {dims:?} level {level} at ({x}, {y}, {z})"
                );
            }
        }
    }
}

#[test]
fn linear_loads_match_hand_computed_blends() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_load_linear", false).into()),
    });
    let format = TextureFormat::R32Float;

    // A row of texels 8, 16, 32. At -0.75, texel -2 has weight 1/4 and texel -1
    // has weight 3/4. A border blends every channel; elsewhere the view's
    // missing channels are 0, 0 and 1.
    let row = [vec![8.0, 16.0, 32.0]];
    let view = sampled_texture(&device, &queue, false, [3, 1, 1], format, &row);
    let probes = [[-0.75, 0.5, 0.0, 0.0], [0.25, 0.5, 0.0, 0.0]];
    let target = ("load_2d", 0);
    let results = linear_loads(&device, &queue, &shader, target, &view, &[], &probes);
    assert_eq!(
        results[0],
        [
            [8.0, 0.0, 0.0, 1.0],
            // Texels 1 and 2: 16 / 4 + 32 * 3 / 4.
            [28.0, 0.0, 0.0, 1.0],
            // Texels 1 and 0: 16 / 4 + 8 * 3 / 4.
            [10.0, 0.0, 0.0, 1.0],
            // Texels 2 and 1: 32 / 4 + 16 * 3 / 4.
            [20.0, 0.0, 0.0, 1.0],
            [1000.0, -3.0, 17.0, 0.5],
        ]
    );
    // At 0.25, texel -1 has weight 1/4 and texel 0 has weight 3/4.
    assert_eq!(
        results[1],
        [
            [8.0, 0.0, 0.0, 1.0],
            [14.0, 0.0, 0.0, 1.0],
            [8.0, 0.0, 0.0, 1.0],
            [10.0, 0.0, 0.0, 1.0],
            [256.0, -0.75, 4.25, 0.875],
        ]
    );

    // Texels 100x + 10y + z. A quarter of the way along x, half along y and
    // three quarters along z gives 25 + 5 + 0.75 under every rule.
    let cube = [vec![0.0, 100.0, 10.0, 110.0, 1.0, 101.0, 11.0, 111.0]];
    let view = sampled_texture(&device, &queue, true, [2, 2, 2], format, &cube);
    let probes = [[0.75, 1.0, 1.25, 0.0]];
    let target = ("load_3d", 1);
    let results = linear_loads(&device, &queue, &shader, target, &view, &[], &probes);
    assert_eq!(results[0], [[30.75, 0.0, 0.0, 1.0]; 5]);
}

/// Probes of mip level `level` whose fractions aren't exact in `f32`, from
/// beyond the low edge to beyond the high edge of each axis of `size`.
fn uneven_probes(size: [u32; 3], volume: bool, level: u32) -> Vec<[f32; 4]> {
    let steps = 400;
    (0..steps)
        .map(|i| {
            // Each axis sweeps its range at its own rate, so the fractions differ.
            let position = |axis: usize, stride: u32| {
                let along = (i * stride % steps) as f32 / steps as f32;
                let n = size[axis] as f32;
                -n - 1.3 + along * (3.0 * n + 2.6)
            };
            let z = if volume { position(2, 47) } else { 0.0 };
            [position(0, 1), position(1, 19), z, level as f32]
        })
        .collect()
}

#[test]
fn linear_loads_match_reference_at_uneven_fractions() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_load_linear", false).into()),
    });
    for (target, dims) in [(("load_2d", 0), [10, 6, 1]), (("load_3d", 1), [6, 10, 7])] {
        let volume = target.0 == "load_3d";
        let format = TextureFormat::Rgba32Float;
        let levels = test_levels(dims, 1);
        let view = sampled_texture(&device, &queue, volume, dims, format, &levels);

        // Just below the centre of texel 0, the fraction past texel -1 rounds
        // up to 1.
        let mut probes = uneven_probes(dims, volume, 0);
        let below_centre = 0.5f32.next_down();
        assert_eq!(below_centre - 0.5 + 1.0, 1.0);
        probes.push([below_centre, below_centre, below_centre, 0.0]);

        // Values reach about 1000, where one rounding is at most 2^-14. The
        // tolerance allows 32 of them, far less than any misplaced texel.
        let tolerance = 32.0 / 16384.0;
        let axes = if volume { 3 } else { 2 };
        let results = linear_loads(&device, &queue, &shader, target, &view, &[], &probes);
        for ([x, y, z, _], actual) in probes.into_iter().zip(results) {
            for (boundary, actual) in BOUNDARIES.into_iter().zip(actual) {
                let expected = linear_reference(dims, 0, axes, [x, y, z], boundary);
                for (a, e) in actual.into_iter().zip(expected) {
                    assert!(
                        (f64::from(a) - e).abs() <= tolerance,
                        "{boundary:?} {axes}D at ({x}, {y}, {z}): {actual:?}, expected {expected:?}"
                    );
                }
            }
        }
    }
}

#[test]
fn linear_loads_match_hardware_samplers() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_load_linear", false).into()),
    });
    let samplers = [
        wgpu::AddressMode::ClampToEdge,
        wgpu::AddressMode::Repeat,
        wgpu::AddressMode::MirrorRepeat,
    ]
    .map(|mode| {
        device.create_sampler(&wgpu::SamplerDescriptor {
            address_mode_u: mode,
            address_mode_v: mode,
            address_mode_w: mode,
            mag_filter: wgpu::FilterMode::Linear,
            min_filter: wgpu::FilterMode::Linear,
            ..Default::default()
        })
    });

    for (binding, load, sample, dims) in [
        (0, "load_2d", "sample_2d", [10, 6, 1]),
        (1, "load_3d", "sample_3d", [6, 10, 7]),
    ] {
        let volume = load == "load_3d";
        let format = TextureFormat::Rgba8Unorm;
        let levels: Vec<Vec<f32>> = test_levels(dims, 2)
            .into_iter()
            .map(|texels| texels.into_iter().map(|v| v % 256.0).collect())
            .collect();
        let view = sampled_texture(&device, &queue, volume, dims, format, &levels);
        let probes: Vec<_> = (0..2)
            .flat_map(|level| uneven_probes(level_dims(dims, level), volume, level))
            .collect();

        // A sampler may round positions to 1/16 of a texel, so by 1/32 on each
        // axis, and blend in 8 bits. Texel values run from 0 to 1.
        let axes = if volume { 3.0 } else { 2.0 };
        let tolerance = axes / 32.0 + 1.0 / 255.0;
        let loaded = linear_loads(
            &device,
            &queue,
            &shader,
            (load, binding),
            &view,
            &[],
            &probes,
        );
        let target = (sample, binding);
        let sampled = linear_loads(&device, &queue, &shader, target, &view, &samplers, &probes);
        for ((probe, loaded), sampled) in probes.iter().zip(loaded).zip(sampled) {
            for mode in 0..samplers.len() {
                for (a, b) in loaded[mode].into_iter().zip(sampled[mode]) {
                    assert!(
                        (a - b).abs() <= tolerance,
                        "{:?} {load} at {probe:?}: loaded {:?}, sampled {:?}",
                        BOUNDARIES[mode],
                        loaded[mode],
                        sampled[mode]
                    );
                }
            }
        }
    }
}

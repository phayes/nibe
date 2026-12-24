mod common;

use common::{dispatch, link_fixture, mip_size, open_device, read_words};
use wgpu::{BindingResource, Extent3d, TextureDimension, TextureFormat, TextureUsages};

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

/// Match the order of boundary rules in the output of
/// `texture_load_linear.wesl`.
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

/// Use the same border colour as `texture_load_linear.wesl`.
const BORDER: [f64; 4] = [1000.0, -3.0, 17.0, 0.5];

/// Maps index `k` to a texel on an axis of length `n`. Returns `None` when the
/// border supplies the value.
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

/// Assigns channel `c` at `p` an integer below 1021 that distinguishes
/// positions within a level.
fn texel_value(dims: [u32; 3], level: u32, p: [i64; 3], c: usize) -> f64 {
    let [width, height, _] = dims.map(i64::from);
    let index = p[0] + width * (p[1] + height * p[2]);
    ((387 * (index + 1) + 97 * i64::from(level) + 211 * c as i64) % 1021) as f64
}

/// Fills four channels per texel with [`texel_value`] for the first
/// `level_count` levels, starting at size `dims`.
fn test_levels(dims: [u32; 3], level_count: u32) -> Vec<Vec<f32>> {
    (0..level_count)
        .map(|level| {
            let size = mip_size(dims, level);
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

/// Computes the reference blend at `texel` for a level of size `dims`. Along
/// each of the first `axes` axes, include neighbours within one texel and
/// weight them by one minus their distance. Multiply the axis weights for each
/// neighbour.
fn linear_reference(
    dims: [u32; 3],
    level: u32,
    axes: usize,
    texel: [f32; 3],
    boundary: Boundary,
) -> [f64; 4] {
    // Group neighbouring indices and weights by axis.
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

/// Runs a `texture_load_linear.wesl` entry point and returns five values per
/// probe. Bind `view` at `binding` and `samplers` starting at binding 4.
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

/// Creates a sampled texture of size `dims` and fills each mip from the
/// corresponding entry in `levels`. Set `volume` for a 3D texture.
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
        let size = mip_size(dims, level);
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

    // Exercise non-power-of-two dimensions, a second mip with distinct size and
    // data, and each axis reduced in turn to one texel.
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
            // Probe both sides of each edge up to two axis lengths beyond it.
            // Use multiples of 1/8 including texel centres.
            let positions = mip_size(dims, level).map(|n| {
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

            // Try both range limits one axis at a time, then the largest
            // coordinates that retain a quarter-texel fraction.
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

        // Integer texel values and 1/8 steps make every sum and product exact
        // in `f32` for either form of `mix`. Require exact agreement.
        let target = if volume {
            ("load_3d", 1)
        } else {
            ("load_2d", 0)
        };
        let results = linear_loads(&device, &queue, &shader, target, &view, &[], &probes);
        assert_eq!(results.len(), probes.len());
        for ([x, y, z, level], actual) in probes.into_iter().zip(results) {
            let level = level as u32;
            let size = mip_size(dims, level);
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

    // Use the row 8, 16, 32. At -0.75, indices -2 and -1 contribute 1/4 and 3/4
    // respectively. The border blends all channels. The view fills missing
    // channels with 0, 0 and 1.
    let row = [vec![8.0, 16.0, 32.0]];
    let view = sampled_texture(&device, &queue, false, [3, 1, 1], format, &row);
    let probes = [[-0.75, 0.5, 0.0, 0.0], [0.25, 0.5, 0.0, 0.0]];
    let target = ("load_2d", 0);
    let results = linear_loads(&device, &queue, &shader, target, &view, &[], &probes);
    assert_eq!(
        results[0],
        [
            [8.0, 0.0, 0.0, 1.0],
            // Combining texels 1 and 2 gives 16 / 4 + 32 * 3 / 4.
            [28.0, 0.0, 0.0, 1.0],
            // Combining texels 1 and 0 gives 16 / 4 + 8 * 3 / 4.
            [10.0, 0.0, 0.0, 1.0],
            // Combining texels 2 and 1 gives 32 / 4 + 16 * 3 / 4.
            [20.0, 0.0, 0.0, 1.0],
            [1000.0, -3.0, 17.0, 0.5],
        ]
    );
    // At 0.25 the same weights of 1/4 and 3/4 apply to texels -1 and 0.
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

    // Store 100x + 10y + z. Moving a quarter step along x, half along y and
    // three quarters along z gives 25 + 5 + 0.75 for every boundary rule.
    let cube = [vec![0.0, 100.0, 10.0, 110.0, 1.0, 101.0, 11.0, 111.0]];
    let view = sampled_texture(&device, &queue, true, [2, 2, 2], format, &cube);
    let probes = [[0.75, 1.0, 1.25, 0.0]];
    let target = ("load_3d", 1);
    let results = linear_loads(&device, &queue, &shader, target, &view, &[], &probes);
    assert_eq!(results[0], [[30.75, 0.0, 0.0, 1.0]; 5]);
}

/// Probes `level` with fractions that round in `f32`. Each axis spans both
/// edges of `size` and extends past them.
fn uneven_probes(size: [u32; 3], volume: bool, level: u32) -> Vec<[f32; 4]> {
    let steps = 400;
    (0..steps)
        .map(|i| {
            // Sweep axes at different rates to give each a distinct fraction.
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

        // Just before texel 0's centre, the fraction from texel -1 rounds up to
        // 1.
        let mut probes = uneven_probes(dims, volume, 0);
        let below_centre = 0.5f32.next_down();
        assert_eq!(below_centre - 0.5 + 1.0, 1.0);
        probes.push([below_centre, below_centre, below_centre, 0.0]);

        // Near the maximum value of 1000, each rounding costs at most 2^-14.
        // Allow 32 such errors, still far below the effect of selecting a wrong
        // texel.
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
            .flat_map(|level| uneven_probes(mip_size(dims, level), volume, level))
            .collect();

        // Allow hardware to round positions to 1/16 texel (up to 1/32 per axis)
        // and blend with 8 bits of precision. Values range from 0 to 1.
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

/// Creates linear samplers that clamp, repeat and mirror, in the order of the
/// first three entries of [`BOUNDARIES`].
fn boundary_samplers(device: &wgpu::Device) -> [wgpu::Sampler; 3] {
    [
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
    })
}

/// Measures the largest error of this GPU's own linear filter along one axis,
/// as a fraction of the difference between two neighbouring texels. It includes
/// the rounding of sample positions and of the blend.
///
/// Panics if the error exceeds what Vulkan allows: positions rounded to 1/16 of
/// a texel, up to 1/32 away, and an 8-bit blend.
fn linear_filter_error(device: &wgpu::Device, queue: &wgpu::Queue, volume: bool) -> f64 {
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_load_linear", false).into()),
    });
    let samplers = boundary_samplers(device);
    let (target, axes) = if volume {
        (("sample_3d", 1), 3)
    } else {
        (("sample_2d", 0), 2)
    };

    let mut largest = 0.0f64;
    for axis in 0..axes {
        // Put a black texel beside a white one along `axis`.
        let mut dims = [1; 3];
        dims[axis] = 2;
        let texels = [[0.0; 4], [255.0; 4]].concat();
        let format = TextureFormat::Rgba8Unorm;
        let view = sampled_texture(device, queue, volume, dims, format, &[texels]);

        // Between their centres an exact filter returns the distance from the
        // black one. Take steps much finer than the hardware's.
        let distances: Vec<_> = (0..4096).map(|i| (i as f32 + 0.5) / 4096.0).collect();
        let probes: Vec<_> = distances
            .iter()
            .map(|distance| {
                let mut probe = [0.5, 0.5, 0.5, 0.0];
                probe[axis] += distance;
                probe
            })
            .collect();
        let sampled = linear_loads(device, queue, &shader, target, &view, &samplers, &probes);
        for (distance, sampled) in distances.into_iter().zip(sampled) {
            largest = largest.max(f64::from((sampled[0][0] - distance).abs()));
        }
    }
    assert!(
        largest <= 1.0 / 32.0 + 1.0 / 255.0,
        "linear filter error {largest}"
    );
    largest
}

/// Returns the cubic B-spline weight of a texel whose centre is `distance`
/// texels away.
fn cubic_bspline_kernel(distance: f64) -> f64 {
    match distance {
        d if d < 1.0 => 2.0 / 3.0 - d * d + d * d * d / 2.0,
        d if d < 2.0 => (2.0 - d).powi(3) / 6.0,
        _ => 0.0,
    }
}

/// Returns the Catmull–Rom weight of a texel whose centre is `distance` texels
/// away.
fn catmull_rom_kernel(distance: f64) -> f64 {
    match distance {
        d if d < 1.0 => 1.5 * d * d * d - 2.5 * d * d + 1.0,
        d if d < 2.0 => -0.5 * d * d * d + 2.5 * d * d - 4.0 * d + 2.0,
        _ => 0.0,
    }
}

/// Filters the `texels` of a level of size `dims` at `texel` by weighing every
/// texel within reach of `kernel` along each of the first `axes` axes. Supply
/// the values the shader sees, such as 0 to 1 for an 8-bit format.
fn cubic_reference(
    texels: &[f32],
    dims: [u32; 3],
    axes: usize,
    texel: [f32; 3],
    boundary: Boundary,
    kernel: fn(f64) -> f64,
) -> [f64; 4] {
    // Group texel indices and weights by axis.
    let taps: [Vec<(i64, f64)>; 3] = std::array::from_fn(|axis| {
        if axis >= axes {
            return vec![(0, 1.0)];
        }
        let position = f64::from(texel[axis]);
        let near = position.floor() as i64;
        (near - 2..=near + 2)
            .map(|k| {
                let index = boundary_index(boundary, k, dims[axis].into()).unwrap();
                (index, kernel((position - (k as f64 + 0.5)).abs()))
            })
            .collect()
    });

    let [width, height, _] = dims.map(i64::from);
    let mut sum = [0.0; 4];
    for &(z, wz) in &taps[2] {
        for &(y, wy) in &taps[1] {
            for &(x, wx) in &taps[0] {
                let first = 4 * (x + width * (y + height * z)) as usize;
                for (total, value) in sum.iter_mut().zip(&texels[first..first + 4]) {
                    *total += wx * wy * wz * f64::from(*value);
                }
            }
        }
    }
    sum
}

/// Entry point prefix, reference kernel and the largest sum of the magnitudes
/// of the weights on one axis, for each cubic filter.
type CubicFilter = (&'static str, fn(f64) -> f64, f64);

const CUBIC_FILTERS: [CubicFilter; 2] = [
    ("bspline", cubic_bspline_kernel, 1.0),
    ("catmull_rom", catmull_rom_kernel, 1.25),
];

/// Compares both cubic filters with [`cubic_reference`] at positions inside and
/// beyond every edge of each level of `view`. `levels` holds the values the
/// shader sees, `dims` is the size of the first level, and `range` is the
/// difference between the largest and smallest value. `filter_error` comes from
/// [`linear_filter_error`].
#[allow(clippy::too_many_arguments)]
fn check_cubic_samples(
    device: &wgpu::Device,
    queue: &wgpu::Queue,
    volume: bool,
    view: &wgpu::TextureView,
    dims: [u32; 3],
    levels: &[Vec<f32>],
    range: f64,
    filter_error: f64,
) {
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_cubic", false).into()),
    });
    let samplers = boundary_samplers(device);
    let axes = if volume { 3 } else { 2 };
    let probes: Vec<_> = (0..levels.len() as u32)
        .flat_map(|level| uneven_probes(mip_size(dims, level), volume, level))
        .collect();

    for (name, kernel, magnitude) in CUBIC_FILTERS {
        // Each axis adds at most the measured error, scaled by the range of the
        // texels, to each linear sample. The weights then scale it. Allow a
        // little more for `f32` rounding of positions.
        let tolerance =
            range * magnitude.powi(axes as i32) * (axes as f64 * filter_error + 1.0 / 1024.0);
        let entry = format!("{name}_{axes}d");
        let target = (entry.as_str(), u32::from(volume));
        let results = linear_loads(device, queue, &shader, target, view, &samplers, &probes);
        assert_eq!(results.len(), probes.len());
        for ([x, y, z, level], actual) in probes.iter().copied().zip(results) {
            let level = level as u32;
            let size = mip_size(dims, level);
            let texels = &levels[level as usize];
            for (boundary, actual) in BOUNDARIES.into_iter().zip(&actual[..3]) {
                let expected = cubic_reference(texels, size, axes, [x, y, z], boundary, kernel);
                for (a, e) in actual.iter().zip(expected) {
                    assert!(
                        (f64::from(*a) - e).abs() <= tolerance,
                        "{boundary:?} {entry} {dims:?} level {level} at ({x}, {y}, {z}): \
                         {actual:?}, expected {expected:?} within {tolerance}"
                    );
                }
            }
        }
    }
}

/// Returns the bits of the half-precision float equal to `value`.
///
/// Panics if `value` is neither zero nor a normal half-precision float.
fn half_bits(value: f32) -> u16 {
    let bits = value.to_bits();
    let sign = (bits >> 16) as u16 & 0x8000;
    if value == 0.0 {
        return sign;
    }
    let exponent = (bits >> 23 & 0xff) as i32 - 127 + 15;
    let mantissa = bits & 0x7f_ffff;
    assert!(
        (1..31).contains(&exponent) && mantissa.trailing_zeros() >= 13,
        "{value} is not a normal half-precision float"
    );
    sign | (exponent as u16) << 10 | (mantissa >> 13) as u16
}

/// Creates an `rgba16float` texture of size `dims` with one mip level holding
/// `texels`, which must satisfy [`half_bits`]. Set `volume` for a 3D texture.
fn half_float_texture(
    device: &wgpu::Device,
    queue: &wgpu::Queue,
    volume: bool,
    dims: [u32; 3],
    texels: &[f32],
) -> wgpu::TextureView {
    let size = Extent3d {
        width: dims[0],
        height: dims[1],
        depth_or_array_layers: dims[2],
    };
    let texture = device.create_texture(&wgpu::TextureDescriptor {
        label: None,
        size,
        mip_level_count: 1,
        sample_count: 1,
        dimension: if volume {
            TextureDimension::D3
        } else {
            TextureDimension::D2
        },
        format: TextureFormat::Rgba16Float,
        usage: TextureUsages::TEXTURE_BINDING | TextureUsages::COPY_DST,
        view_formats: &[],
        texture_binding_view_dimension: None,
    });
    let bytes: Vec<_> = texels
        .iter()
        .flat_map(|value| half_bits(*value).to_le_bytes())
        .collect();
    queue.write_texture(
        texture.as_image_copy(),
        &bytes,
        wgpu::TexelCopyBufferLayout {
            offset: 0,
            bytes_per_row: Some(8 * dims[0]),
            rows_per_image: Some(dims[1]),
        },
        size,
    );
    texture.create_view(&Default::default())
}

#[test]
fn cubic_samples_match_reference_across_every_edge() {
    let (device, queue, _) = pollster::block_on(open_device());
    let info = device.adapter_info();
    eprintln!("adapter: {} ({:?})", info.name, info.backend);

    // Exercise sizes that are not powers of two, a second mip with its own size
    // and data, and each axis reduced in turn to one texel.
    let cases = [
        (2, [10, 6, 1], 2),
        (2, [1, 5, 1], 1),
        (2, [5, 1, 1], 1),
        (3, [6, 10, 7], 2),
        (3, [1, 3, 4], 1),
        (3, [3, 1, 4], 1),
        (3, [3, 4, 1], 1),
    ];

    for volume in [false, true] {
        let axes = if volume { 3 } else { 2 };
        let filter_error = linear_filter_error(&device, &queue, volume);
        eprintln!("{axes}D linear filter error: {filter_error}");

        for (_, dims, level_count) in cases.into_iter().filter(|case| case.0 == axes) {
            let levels: Vec<Vec<f32>> = test_levels(dims, level_count)
                .into_iter()
                .map(|texels| texels.into_iter().map(|v| v % 256.0).collect())
                .collect();
            let format = TextureFormat::Rgba8Unorm;
            let view = sampled_texture(&device, &queue, volume, dims, format, &levels);
            let values: Vec<Vec<f32>> = levels
                .iter()
                .map(|texels| texels.iter().map(|v| v / 255.0).collect())
                .collect();
            check_cubic_samples(
                &device,
                &queue,
                volume,
                &view,
                dims,
                &values,
                1.0,
                filter_error,
            );
        }
    }
}

#[test]
fn cubic_samples_keep_negative_and_large_half_floats() {
    let (device, queue, _) = pollster::block_on(open_device());
    for (volume, dims) in [(false, [10, 6, 1]), (true, [6, 10, 7])] {
        // Spread texels from -8 to just below 8 in steps a half float holds
        // exactly.
        let levels: Vec<Vec<f32>> = test_levels(dims, 1)
            .into_iter()
            .map(|texels| texels.into_iter().map(|v| (v - 512.0) / 64.0).collect())
            .collect();
        assert!(levels[0].iter().any(|v| *v < -1.0) && levels[0].iter().any(|v| *v > 1.0));
        let view = half_float_texture(&device, &queue, volume, dims, &levels[0]);
        let filter_error = linear_filter_error(&device, &queue, volume);
        check_cubic_samples(
            &device,
            &queue,
            volume,
            &view,
            dims,
            &levels,
            16.0,
            filter_error,
        );
    }
}

/// Filtering equal texels must return their value wherever the samples fall.
/// This needs no allowance for the hardware's rounding of positions, so it
/// catches a small error in the sum of the weights.
#[test]
fn cubic_samples_leave_a_flat_texture_unchanged() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_cubic", false).into()),
    });
    let samplers = boundary_samplers(&device);
    let colour = [3.0, -0.5, 1.0, 0.25];
    for (volume, dims) in [(false, [5, 3, 1]), (true, [5, 3, 4])] {
        let axes = if volume { 3 } else { 2 };
        let texels = colour.repeat(dims.iter().product::<u32>() as usize);
        let view = half_float_texture(&device, &queue, volume, dims, &texels);
        let probes = uneven_probes(dims, volume, 0);
        for (name, ..) in CUBIC_FILTERS {
            let entry = format!("{name}_{axes}d");
            let target = (entry.as_str(), u32::from(volume));
            let results = linear_loads(&device, &queue, &shader, target, &view, &samplers, &probes);
            assert_eq!(results.len(), probes.len());
            for (probe, actual) in probes.iter().zip(results) {
                for (boundary, actual) in BOUNDARIES.into_iter().zip(&actual[..3]) {
                    for (a, e) in actual.iter().zip(colour) {
                        assert!(
                            (a - e).abs() <= 1.0 / 1024.0,
                            "{boundary:?} {entry} at {probe:?}: {actual:?}, expected {colour:?}"
                        );
                    }
                }
            }
        }
    }
}

/// Checks the weight of one white texel in the middle of a black texture. Every
/// probe reads only texels inside the texture, so all samplers must agree.
#[test]
fn cubic_samples_weigh_one_texel_as_computed_by_hand() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_cubic", false).into()),
    });
    let samplers = boundary_samplers(&device);

    // These probes place every sample that reads the white texel at a texel
    // centre or halfway between two, where sample positions need no rounding.
    // The smallest nonzero weight is over three times this tolerance.
    let exact = 1.0 / 128.0;
    for (volume, dims) in [(false, [8, 8, 1]), (true, [8, 8, 8])] {
        let [width, height, depth] = dims;
        let mut texels = vec![0.0; (4 * width * height * depth) as usize];
        let white = 4 + width * (4 + height * if volume { 4 } else { 0 });
        texels[4 * white as usize..][..4].fill(255.0);
        let format = TextureFormat::Rgba8Unorm;
        let view = sampled_texture(&device, &queue, volume, dims, format, &[texels]);

        // At the white texel's own centre the B-spline samples lie 1/5 of a
        // texel away from it, so allow for the hardware's rounding there.
        let axes = if volume { 3.0 } else { 2.0 };
        let rounded = axes * linear_filter_error(&device, &queue, volume) + 1.0 / 1024.0;
        let mut cases = vec![
            // Catmull–Rom weighs a texel 1 at its centre and 0 at the others.
            ("catmull_rom", [4.5, 4.5], 1.0, exact),
            ("catmull_rom", [3.5, 4.5], 0.0, exact),
            ("catmull_rom", [4.5, 5.5], 0.0, exact),
            ("catmull_rom", [5.5, 3.5], 0.0, exact),
            // One and a half texels away on one axis weighs -1/16, and half a
            // texel away on the other weighs 9/16.
            ("catmull_rom", [3.0, 4.0], -9.0 / 256.0, exact),
            ("catmull_rom", [5.0, 6.0], -9.0 / 256.0, exact),
        ];
        if volume {
            cases.push(("bspline", [4.5, 4.5], 8.0 / 27.0, rounded));
        } else {
            cases.push(("bspline", [4.5, 4.5], 4.0 / 9.0, rounded));
            cases.push(("bspline", [3.5, 3.5], 1.0 / 36.0, exact));
        }

        for (name, [x, y], expected, tolerance) in cases {
            assert!(expected == 0.0 || tolerance < 0.5 * f64::abs(expected));
            let entry = format!("{name}_{axes}d");
            let target = (entry.as_str(), u32::from(volume));
            let probes = [[x, y, 4.5, 0.0]];
            let results = linear_loads(&device, &queue, &shader, target, &view, &samplers, &probes);
            for (boundary, actual) in BOUNDARIES.into_iter().zip(&results[0][..3]) {
                for value in actual {
                    assert!(
                        (f64::from(*value) - expected).abs() <= tolerance,
                        "{boundary:?} {entry} at ({x}, {y}): {actual:?}, expected {expected}"
                    );
                }
            }
        }
    }
}

/// Creates a uniform buffer holding `values`, padded with zeros to a multiple
/// of 16 bytes.
fn uniform(device: &wgpu::Device, queue: &wgpu::Queue, values: &[f32]) -> wgpu::Buffer {
    let buffer = device.create_buffer(&wgpu::BufferDescriptor {
        label: Some("settings"),
        size: (4 * values.len() as u64).next_multiple_of(16),
        usage: wgpu::BufferUsages::UNIFORM | wgpu::BufferUsages::COPY_DST,
        mapped_at_creation: false,
    });
    let bytes: Vec<_> = values.iter().flat_map(|v| v.to_le_bytes()).collect();
    queue.write_buffer(&buffer, 0, &bytes);
    buffer
}

/// Runs a fixture entry point that filters one texel per probe, and returns the
/// results in the same order. Each probe holds integer texel coordinates
/// followed by a mip level.
///
/// Binds `view` at `binding`, `settings` as a uniform buffer at 2, the probes
/// at 4 and the results at 5, as in `texture_gaussian.wesl`. The entry point
/// needs a workgroup size of 64.
fn filter_texels(
    device: &wgpu::Device,
    queue: &wgpu::Queue,
    shader: &wgpu::ShaderModule,
    (entry, binding): (&str, u32),
    view: &wgpu::TextureView,
    settings: &[f32],
    probes: &[[i32; 4]],
) -> Vec<[f32; 4]> {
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

    let settings = uniform(device, queue, settings);
    let results = output(device, 4 * probes.len() as u64);
    let bindings = [
        (binding, BindingResource::TextureView(view)),
        (2, settings.as_entire_binding()),
        (4, input.as_entire_binding()),
        (5, results.as_entire_binding()),
    ];
    let groups = [(probes.len() as u32).div_ceil(64), 1];
    dispatch(device, queue, shader, entry, &bindings, groups);
    read_words(device, queue, &results)
        .as_chunks::<4>()
        .0
        .iter()
        .map(|words| words.map(f32::from_bits))
        .collect()
}

/// Returns a probe for [`filter_texels`] at every texel of mip level `level`,
/// which has size `size`. X varies fastest, then Y.
fn every_texel(size: [u32; 3], level: u32) -> Vec<[i32; 4]> {
    let [width, height, depth] = size.map(|n| n as i32);
    let mut probes = Vec::new();
    for z in 0..depth {
        for y in 0..height {
            for x in 0..width {
                probes.push([x, y, z, level as i32]);
            }
        }
    }
    probes
}

/// Returns the normalized weights of a Gaussian at offsets from `-radius` to
/// `radius`, with a radius of three standard deviations rounded up. Follows the
/// documented limits of `gaussian_blur`: no blur up to 0.16, and a width of at
/// most 32.
fn gaussian_reference_taps(sigma: f32) -> Vec<(i64, f64)> {
    if sigma <= 0.16 {
        return vec![(0, 1.0)];
    }
    let sigma = f64::from(sigma).min(32.0);
    let radius = (3.0 * sigma).ceil() as i64;
    let taps: Vec<_> = (-radius..=radius)
        .map(|i| (i, (-0.5 * (i as f64 / sigma).powi(2)).exp()))
        .collect();
    let total: f64 = taps.iter().map(|(_, weight)| weight).sum();
    taps.into_iter()
        .map(|(i, weight)| (i, weight / total))
        .collect()
}

/// Sums the `texels` of a level of size `dims` around `coord`, weighted by
/// `taps` along each axis listed in `axes`.
fn separable_reference(
    texels: &[f32],
    dims: [u32; 3],
    axes: &[usize],
    coord: [i64; 3],
    boundary: Boundary,
    taps: &[(i64, f64)],
) -> [f64; 4] {
    // Group texel indices and weights by axis.
    let taps: [Vec<(i64, f64)>; 3] = std::array::from_fn(|axis| {
        if !axes.contains(&axis) {
            return vec![(coord[axis], 1.0)];
        }
        taps.iter()
            .map(|(offset, weight)| {
                let index = boundary_index(boundary, coord[axis] + offset, dims[axis].into());
                (index.unwrap(), *weight)
            })
            .collect()
    });

    let [width, height, _] = dims.map(i64::from);
    let mut sum = [0.0; 4];
    for &(z, wz) in &taps[2] {
        for &(y, wy) in &taps[1] {
            for &(x, wx) in &taps[0] {
                let first = 4 * (x + width * (y + height * z)) as usize;
                for (total, value) in sum.iter_mut().zip(&texels[first..first + 4]) {
                    *total += wx * wy * wz * f64::from(*value);
                }
            }
        }
    }
    sum
}

/// Entry points of `texture_gaussian.wesl` with the texture binding and the
/// axis each one blurs, for images and for volumes.
const GAUSSIAN_PASSES: [&[(&str, u32, usize)]; 2] = [
    &[("x_2d", 0, 0), ("y_2d", 0, 1)],
    &[("x_3d", 3, 0), ("y_3d", 3, 1), ("z_3d", 3, 2)],
];

#[test]
fn gaussian_passes_match_reference_at_every_texel() {
    let (device, queue, _) = pollster::block_on(open_device());
    let info = device.adapter_info();
    eprintln!("adapter: {} ({:?})", info.name, info.backend);
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_gaussian", false).into()),
    });

    // Exercise a second mip with its own size and data, each axis reduced in
    // turn to one texel, and a row longer than the widest kernel.
    let cases = [
        (false, [10, 6, 1], 2),
        (false, [1, 5, 1], 1),
        (false, [5, 1, 1], 1),
        (false, [250, 2, 1], 1),
        (true, [6, 10, 7], 2),
        (true, [1, 3, 4], 1),
        (true, [3, 1, 4], 1),
        (true, [3, 4, 1], 1),
    ];
    for (volume, dims, level_count) in cases {
        let levels = test_levels(dims, level_count);
        let format = TextureFormat::Rgba32Float;
        let view = sampled_texture(&device, &queue, volume, dims, format, &levels);
        let probes: Vec<_> = (0..level_count)
            .flat_map(|level| every_texel(mip_size(dims, level), level))
            .collect();

        // The documented error is 2^-15 of the largest texel, which is below
        // 1024.
        let tolerance = 1.0 / 32.0;
        for &(entry, binding, axis) in GAUSSIAN_PASSES[usize::from(volume)] {
            for sigma in [-1.0, 0.0, 0.1, 0.3, 0.8, 2.5, 32.0, 100.0] {
                let taps = gaussian_reference_taps(sigma);
                let target = (entry, binding);
                let results =
                    filter_texels(&device, &queue, &shader, target, &view, &[sigma], &probes);
                assert_eq!(results.len(), probes.len());
                for ([x, y, z, level], actual) in probes.iter().copied().zip(results) {
                    let expected = separable_reference(
                        &levels[level as usize],
                        mip_size(dims, level as u32),
                        &[axis],
                        [x, y, z].map(i64::from),
                        Boundary::Clamped,
                        &taps,
                    );
                    for (a, e) in actual.into_iter().zip(expected) {
                        assert!(
                            (f64::from(a) - e).abs() <= tolerance,
                            "{entry} {dims:?} sigma {sigma} level {level} at ({x}, {y}, {z}): \
                             {actual:?}, expected {expected:?}"
                        );
                    }
                }
            }
        }
    }
}

/// Checks each axis against weights worked out by hand. At a standard deviation
/// of 1 / sqrt(2 ln 2) the weight at distance `d` is 2^-(d * d) of the centre's
/// and the radius is 3, so the weights are 512, 256, 32 and 1 out of
/// 512 + 2 * (256 + 32 + 1) = 1090.
#[test]
fn gaussian_passes_weigh_one_texel_as_computed_by_hand() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_gaussian", false).into()),
    });
    let sigma = 0.849_321_8;

    // Put one texel of 1090 in a line of nine zeros, in the middle or at the
    // start. At the start the taps before the edge repeat it, so the first
    // result adds the centre and one whole side.
    let lines = [
        (4, [0.0, 1.0, 32.0, 256.0, 512.0, 256.0, 32.0, 1.0, 0.0]),
        (0, [801.0, 289.0, 33.0, 1.0, 0.0, 0.0, 0.0, 0.0, 0.0]),
    ];
    for (volume, passes) in [false, true].into_iter().zip(GAUSSIAN_PASSES) {
        for &(entry, binding, axis) in passes {
            for (at, expected) in lines {
                let mut dims = [1; 3];
                dims[axis] = 9;
                let mut texels = vec![0.0; 9];
                texels[at] = 1090.0;
                let format = TextureFormat::R32Float;
                let view = sampled_texture(&device, &queue, volume, dims, format, &[texels]);
                let probes = every_texel(dims, 0);
                let target = (entry, binding);
                let results =
                    filter_texels(&device, &queue, &shader, target, &view, &[sigma], &probes);
                assert_eq!(results.len(), expected.len());

                // The view fills the missing channels with 0, 0 and 1.
                for (i, (actual, e)) in results.into_iter().zip(expected).enumerate() {
                    for (a, e) in actual.into_iter().zip([e, 0.0, 0.0, 1.0]) {
                        assert!(
                            (a - e).abs() <= 1.0 / 64.0,
                            "{entry} at {i}, texel {at} set: {actual:?}, expected {e}"
                        );
                    }
                }
            }
        }
    }
}

/// Runs the documented horizontal pass into an `rgba16float` texture, then the
/// vertical pass, and compares the result with one sum over both axes.
#[test]
fn gaussian_two_pass_blur_matches_dense_kernel() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_gaussian", false).into()),
    });
    let dims = [21, 13, 1];
    let bytes: Vec<f32> = test_levels(dims, 1)[0].iter().map(|v| v % 256.0).collect();
    let values: Vec<f32> = bytes.iter().map(|v| v / 255.0).collect();
    let format = TextureFormat::Rgba8Unorm;
    let view = sampled_texture(&device, &queue, false, dims, format, &[bytes]);

    for sigma in [0.8, 2.5] {
        let temp = device
            .create_texture(&wgpu::TextureDescriptor {
                label: None,
                size: Extent3d {
                    width: dims[0],
                    height: dims[1],
                    depth_or_array_layers: 1,
                },
                mip_level_count: 1,
                sample_count: 1,
                dimension: TextureDimension::D2,
                format: TextureFormat::Rgba16Float,
                usage: TextureUsages::TEXTURE_BINDING | TextureUsages::STORAGE_BINDING,
                view_formats: &[],
                texture_binding_view_dimension: None,
            })
            .create_view(&Default::default());
        let settings = uniform(&device, &queue, &[sigma]);
        dispatch(
            &device,
            &queue,
            &shader,
            "horizontal",
            &[
                (0, BindingResource::TextureView(&view)),
                (1, BindingResource::TextureView(&temp)),
                (2, settings.as_entire_binding()),
            ],
            [dims[0].div_ceil(8), dims[1].div_ceil(8)],
        );
        let probes = every_texel(dims, 0);
        let target = ("y_2d", 0);
        let results = filter_texels(&device, &queue, &shader, target, &temp, &[sigma], &probes);

        // Storing a value up to 1 as a half float can round it by 2^-11. Each
        // pass adds up to 2^-15.
        let tolerance = 1.0 / 2048.0 + 2.0 / 32768.0;
        let taps = gaussian_reference_taps(sigma);
        assert_eq!(results.len(), probes.len());
        for ([x, y, z, _], actual) in probes.into_iter().zip(results) {
            let coord = [x, y, z].map(i64::from);
            let expected =
                separable_reference(&values, dims, &[0, 1], coord, Boundary::Clamped, &taps);
            for (a, e) in actual.into_iter().zip(expected) {
                assert!(
                    (f64::from(a) - e).abs() <= tolerance,
                    "sigma {sigma} at ({x}, {y}): {actual:?}, expected {expected:?}"
                );
            }
        }
    }
}

/// Checks the documented blur over caller-loaded samples, which wraps the left
/// and right edges.
#[test]
fn gaussian_weights_blur_a_wrapped_row() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_gaussian", false).into()),
    });
    let dims = [10, 6, 1];
    let levels = test_levels(dims, 2);
    let format = TextureFormat::Rgba32Float;
    let view = sampled_texture(&device, &queue, false, dims, format, &levels);
    let probes: Vec<_> = (0..2)
        .flat_map(|level| every_texel(mip_size(dims, level), level))
        .collect();

    for sigma in [0.0, 0.8, 2.5, 32.0] {
        let taps = gaussian_reference_taps(sigma);
        let target = ("wrapped_x_2d", 0);
        let results = filter_texels(&device, &queue, &shader, target, &view, &[sigma], &probes);
        assert_eq!(results.len(), probes.len());
        for ([x, y, z, level], actual) in probes.iter().copied().zip(results) {
            let expected = separable_reference(
                &levels[level as usize],
                mip_size(dims, level as u32),
                &[0],
                [x, y, z].map(i64::from),
                Boundary::Wrapped,
                &taps,
            );
            for (a, e) in actual.into_iter().zip(expected) {
                // Texels are below 1024, so this allows an error of 2^-15.
                assert!(
                    (f64::from(a) - e).abs() <= 1.0 / 32.0,
                    "sigma {sigma} level {level} at ({x}, {y}): {actual:?}, expected {expected:?}"
                );
            }
        }
    }
}

/// Averages the `texels` of a level of size `dims` around `coord`, repeating
/// the edge texels. Each neighbour weighs the product of its `taps` weights
/// along the first `axes` axes and `similarity(neighbour, centre)`, which takes
/// the positions of two texels in x-fastest order.
fn similarity_reference(
    texels: &[f32],
    dims: [u32; 3],
    axes: usize,
    coord: [i64; 3],
    taps: &[(i64, f64)],
    similarity: impl Fn(usize, usize) -> f64,
) -> [f64; 4] {
    let still = [(0, 1.0)];
    let [xs, ys, zs] = std::array::from_fn(|axis| if axis < axes { taps } else { &still[..] });
    let index = |offset: [i64; 3]| {
        let [x, y, z]: [i64; 3] = std::array::from_fn(|axis| {
            let n = dims[axis].into();
            boundary_index(Boundary::Clamped, coord[axis] + offset[axis], n).unwrap()
        });
        (x + i64::from(dims[0]) * (y + i64::from(dims[1]) * z)) as usize
    };

    let centre = index([0; 3]);
    let mut sum = [0.0; 4];
    let mut total = 0.0;
    for &(z, wz) in zs {
        for &(y, wy) in ys {
            for &(x, wx) in xs {
                let at = index([x, y, z]);
                let weight = wx * wy * wz * similarity(at, centre);
                for (sum, value) in sum.iter_mut().zip(&texels[4 * at..][..4]) {
                    *sum += weight * f64::from(*value);
                }
                total += weight;
            }
        }
    }
    sum.map(|sum| sum / total)
}

/// Returns the bilateral weight between two values that differ by `a - b` in
/// each channel. A width of zero or less accepts only equal values.
fn range_weight_reference(a: &[f32], b: &[f32], range_sigma: f32) -> f64 {
    if range_sigma <= 0.0 {
        return if a == b { 1.0 } else { 0.0 };
    }
    let squared: f64 = a
        .iter()
        .zip(b)
        .map(|(a, b)| ((f64::from(*a) - f64::from(*b)) / f64::from(range_sigma)).powi(2))
        .sum();
    (-0.5 * squared).exp()
}

/// Computes the bilateral filter of `texels` at `coord`. Follows the documented
/// limits on `sigma`: 5 for an image and 2 for a volume.
fn bilateral_reference(
    texels: &[f32],
    dims: [u32; 3],
    axes: usize,
    coord: [i64; 3],
    [sigma, range_sigma]: [f32; 2],
) -> [f64; 4] {
    let taps = gaussian_reference_taps(sigma.min(if axes == 2 { 5.0 } else { 2.0 }));
    similarity_reference(texels, dims, axes, coord, &taps, |a, b| {
        range_weight_reference(&texels[4 * a..][..4], &texels[4 * b..][..4], range_sigma)
    })
}

/// Entry points of `texture_bilateral.wesl` with the texture binding, for an
/// image and for a volume.
const BILATERAL_FILTERS: [(&str, u32); 2] = [("filter_2d", 0), ("filter_3d", 3)];

#[test]
fn bilateral_filters_match_reference_at_every_texel() {
    let (device, queue, _) = pollster::block_on(open_device());
    let info = device.adapter_info();
    eprintln!("adapter: {} ({:?})", info.name, info.backend);
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_bilateral", false).into()),
    });

    // Exercise a second mip with its own size and data, each axis reduced in
    // turn to one texel, and an image wider than the largest kernel.
    let cases = [
        (false, [10, 6, 1], 2),
        (false, [1, 5, 1], 1),
        (false, [5, 1, 1], 1),
        (false, [40, 3, 1], 1),
        (true, [6, 10, 7], 2),
        (true, [1, 3, 4], 1),
        (true, [3, 1, 4], 1),
        (true, [3, 4, 1], 1),
    ];
    for (volume, dims, level_count) in cases {
        let axes = if volume { 3 } else { 2 };
        let levels = test_levels(dims, level_count);
        let format = TextureFormat::Rgba32Float;
        let view = sampled_texture(&device, &queue, volume, dims, format, &levels);
        let probes: Vec<_> = (0..level_count)
            .flat_map(|level| every_texel(mip_size(dims, level), level))
            .collect();

        // The documented error is 2^-14 of the largest texel, which is below
        // 1024.
        let tolerance = 1.0 / 16.0;
        let target = BILATERAL_FILTERS[usize::from(volume)];
        for sigma in [-1.0, 0.1, 0.8, 2.0, 100.0] {
            for range_sigma in [-1.0, 0.0, 60.0, 400.0, 1e18] {
                let widths = [sigma, range_sigma];
                let results =
                    filter_texels(&device, &queue, &shader, target, &view, &widths, &probes);
                assert_eq!(results.len(), probes.len());
                for ([x, y, z, level], actual) in probes.iter().copied().zip(results) {
                    let expected = bilateral_reference(
                        &levels[level as usize],
                        mip_size(dims, level as u32),
                        axes,
                        [x, y, z].map(i64::from),
                        widths,
                    );
                    for (a, e) in actual.into_iter().zip(expected) {
                        assert!(
                            (f64::from(a) - e).abs() <= tolerance,
                            "{axes}D {dims:?} widths {widths:?} level {level} at ({x}, {y}, {z}): \
                             {actual:?}, expected {expected:?}"
                        );
                    }
                }
            }
        }
    }
}

/// With a very large range width, the filter must match one Gaussian pass per
/// axis.
#[test]
fn bilateral_filters_approach_a_plain_gaussian() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_bilateral", false).into()),
    });
    for (volume, dims) in [(false, [10, 6, 1]), (true, [6, 5, 7])] {
        let axes: &[usize] = if volume { &[0, 1, 2] } else { &[0, 1] };
        let levels = test_levels(dims, 1);
        let format = TextureFormat::Rgba32Float;
        let view = sampled_texture(&device, &queue, volume, dims, format, &levels);
        let probes = every_texel(dims, 0);
        let target = BILATERAL_FILTERS[usize::from(volume)];
        for sigma in [0.8, 2.0] {
            let widths = [sigma, 1e18];
            let results = filter_texels(&device, &queue, &shader, target, &view, &widths, &probes);
            assert_eq!(results.len(), probes.len());
            let taps = gaussian_reference_taps(sigma);
            for ([x, y, z, _], actual) in probes.iter().copied().zip(results) {
                let coord = [x, y, z].map(i64::from);
                let expected =
                    separable_reference(&levels[0], dims, axes, coord, Boundary::Clamped, &taps);
                for (a, e) in actual.into_iter().zip(expected) {
                    assert!(
                        (f64::from(a) - e).abs() <= 1.0 / 16.0,
                        "{dims:?} sigma {sigma} at ({x}, {y}, {z}): {actual:?}, \
                         expected {expected:?}"
                    );
                }
            }
        }
    }
}

/// Checks each axis against weights worked out by hand. With both widths at
/// 1 / sqrt(2 ln 2), the distance weights are 512, 256, 32 and 1 out of 1090,
/// and a difference of 1 in value halves a weight.
#[test]
fn bilateral_filters_weigh_one_texel_as_computed_by_hand() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_bilateral", false).into()),
    });
    let widths = [0.849_321_8; 2];

    // One texel of 1 sits in the middle of eight zeros. Seen from itself, all
    // the others are halved. Seen from a zero, only that texel is.
    let from_zero = |weight: f64| 0.5 * weight / (1090.0 - 0.5 * weight);
    let half = [512.0 / (512.0 + 0.5 * 578.0)]
        .into_iter()
        .chain([256.0, 32.0, 1.0, 0.0].map(from_zero));
    let half: Vec<f64> = half.collect();

    for (volume, target) in [false, true].into_iter().zip(BILATERAL_FILTERS) {
        for axis in 0..if volume { 3 } else { 2 } {
            let mut dims = [1; 3];
            dims[axis] = 9;
            let mut texels = vec![0.0; 9];
            texels[4] = 1.0;
            let format = TextureFormat::R32Float;
            let view = sampled_texture(&device, &queue, volume, dims, format, &[texels]);
            let probes = every_texel(dims, 0);
            let results = filter_texels(&device, &queue, &shader, target, &view, &widths, &probes);
            assert_eq!(results.len(), 9);

            // The view fills the missing channels with 0, 0 and 1.
            for (i, actual) in results.into_iter().enumerate() {
                let expected = [half[i.abs_diff(4)], 0.0, 0.0, 1.0];
                for (a, e) in actual.into_iter().zip(expected) {
                    assert!(
                        (f64::from(a) - e).abs() <= 1.0 / 16384.0,
                        "{target:?} axis {axis} at {i}: {actual:?}, expected {expected:?}"
                    );
                }
            }
        }
    }
}

#[test]
fn bilateral_filters_leave_a_flat_texture_unchanged() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_bilateral", false).into()),
    });
    let colour = [3.0, -0.5, 1.0, 0.25];
    for (volume, dims) in [(false, [5, 3, 1]), (true, [5, 3, 4])] {
        let texels = colour.repeat(dims.iter().product::<u32>() as usize);
        let format = TextureFormat::Rgba32Float;
        let view = sampled_texture(&device, &queue, volume, dims, format, &[texels]);
        let probes = every_texel(dims, 0);
        let target = BILATERAL_FILTERS[usize::from(volume)];
        for widths in [
            [0.0, 0.0],
            [0.8, 0.0],
            [100.0, -1.0],
            [100.0, 1e-18],
            [100.0, 1e18],
        ] {
            let results = filter_texels(&device, &queue, &shader, target, &view, &widths, &probes);
            assert_eq!(results.len(), probes.len());
            for (probe, actual) in probes.iter().zip(results) {
                for (a, e) in actual.into_iter().zip(colour) {
                    assert!(
                        (a - e).abs() <= 3.0 / 16384.0,
                        "{target:?} {widths:?} at {probe:?}: {actual:?}, expected {colour:?}"
                    );
                }
            }
        }
    }
}

/// Smooths a checkerboard of noise on both sides of a large step. The noise
/// must shrink and the step must stay, although a plain Gaussian blurs it.
#[test]
fn bilateral_filters_smooth_noise_and_keep_a_hard_edge() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_bilateral", false).into()),
    });
    for (volume, dims) in [(false, [16, 12, 1]), (true, [12, 6, 6])] {
        let side = |x: i32| if x < dims[0] as i32 / 2 { 10.0 } else { 1000.0 };
        let probes = every_texel(dims, 0);
        let texels: Vec<f32> = probes
            .iter()
            .flat_map(|[x, y, z, _]| [side(*x) + if (x + y + z) % 2 == 0 { 1.0 } else { -1.0 }; 4])
            .collect();
        let format = TextureFormat::Rgba32Float;
        let view = sampled_texture(&device, &queue, volume, dims, format, &[texels]);
        let target = BILATERAL_FILTERS[usize::from(volume)];
        let run = |range_sigma| {
            let widths = [2.0, range_sigma];
            filter_texels(&device, &queue, &shader, target, &view, &widths, &probes)
        };

        // The sides differ by 99 range widths, so none of the far side may leak
        // in. At worst the noise halves, in a corner.
        let largest_error = |results: Vec<[f32; 4]>| {
            assert_eq!(results.len(), probes.len());
            let errors = probes.iter().zip(results).flat_map(|([x, ..], actual)| {
                let expected = side(*x);
                actual.map(|a| {
                    assert!(a.is_finite());
                    (a - expected).abs()
                })
            });
            errors.fold(0.0, f32::max)
        };
        let kept = largest_error(run(10.0));
        assert!(
            kept <= 0.5,
            "{target:?}: the edge or noise is off by {kept}"
        );
        let blurred = largest_error(run(1e18));
        assert!(
            blurred > 100.0,
            "{target:?}: a plain blur is off by {blurred}"
        );
    }
}

/// Runs the documented pass into an `rgba16float` texture and reads it back
/// with a filter too narrow to change it.
#[test]
fn bilateral_example_pass_matches_reference() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_bilateral", false).into()),
    });
    let dims = [21, 13, 1];
    let bytes: Vec<f32> = test_levels(dims, 1)[0].iter().map(|v| v % 64.0).collect();
    let values: Vec<f32> = bytes.iter().map(|v| v / 255.0).collect();
    let format = TextureFormat::Rgba8Unorm;
    let view = sampled_texture(&device, &queue, false, dims, format, &[bytes]);
    let filtered = device
        .create_texture(&wgpu::TextureDescriptor {
            label: None,
            size: Extent3d {
                width: dims[0],
                height: dims[1],
                depth_or_array_layers: 1,
            },
            mip_level_count: 1,
            sample_count: 1,
            dimension: TextureDimension::D2,
            format: TextureFormat::Rgba16Float,
            usage: TextureUsages::TEXTURE_BINDING | TextureUsages::STORAGE_BINDING,
            view_formats: &[],
            texture_binding_view_dimension: None,
        })
        .create_view(&Default::default());
    dispatch(
        &device,
        &queue,
        &shader,
        "denoise",
        &[
            (0, BindingResource::TextureView(&view)),
            (1, BindingResource::TextureView(&filtered)),
        ],
        [dims[0].div_ceil(8), dims[1].div_ceil(8)],
    );
    let probes = every_texel(dims, 0);
    let target = BILATERAL_FILTERS[0];
    let results = filter_texels(
        &device, &queue, &shader, target, &filtered, &[0.0; 2], &probes,
    );

    // Storing a value below 1/4 as a half float can round it by 2^-13. Each of
    // the two filters adds up to 2^-14 of that.
    let tolerance = 1.0 / 8192.0 + 1.0 / 32768.0;
    assert_eq!(results.len(), probes.len());
    for ([x, y, z, _], actual) in probes.into_iter().zip(results) {
        let coord = [x, y, z].map(i64::from);
        let expected = bilateral_reference(&values, dims, 2, coord, [1.5, 0.1]);
        for (a, e) in actual.into_iter().zip(expected) {
            assert!(
                (f64::from(a) - e).abs() <= tolerance,
                "at ({x}, {y}): {actual:?}, expected {expected:?}"
            );
        }
    }
}

/// Checks the documented loop that smooths lighting over each surface, guided by
/// textures of normals and positions.
#[test]
fn bilateral_weights_follow_edges_in_another_texture() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_bilateral", false).into()),
    });

    // A steep slope that rises 3 units per texel along x ends in a flat floor at
    // x = 5. At x = 9 the floor steps up by two plane widths and its normal
    // turns by about one normal width, so weights across that edge are partial.
    let dims = [13, 7, 1];
    let probes = every_texel(dims, 0);
    let normals: Vec<f32> = probes
        .iter()
        .flat_map(|[x, ..]| match x {
            0..5 => [-3.0 / 10f32.sqrt(), 0.0, 1.0 / 10f32.sqrt(), 0.0],
            5..9 => [0.0, 0.0, 1.0, 0.0],
            _ => [0.0, 0.2, 0.96f32.sqrt(), 0.0],
        })
        .collect();
    let positions: Vec<f32> = probes
        .iter()
        .flat_map(|[x, y, ..]| {
            let height = match x {
                0..5 => 3.0 * *x as f32,
                5..9 => 15.0,
                _ => 15.1,
            };
            [*x as f32, *y as f32, height, 0.0]
        })
        .collect();
    let lighting = test_levels(dims, 1).remove(0);
    let format = TextureFormat::Rgba32Float;
    let texture = |texels: &[f32]| {
        let levels = [texels.to_vec()];
        sampled_texture(&device, &queue, false, dims, format, &levels)
    };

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
    let results = output(&device, 4 * probes.len() as u64);
    dispatch(
        &device,
        &queue,
        &shader,
        "guided_2d",
        &[
            (0, BindingResource::TextureView(&texture(&lighting))),
            (4, input.as_entire_binding()),
            (5, results.as_entire_binding()),
            (6, BindingResource::TextureView(&texture(&normals))),
            (7, BindingResource::TextureView(&texture(&positions))),
        ],
        [(probes.len() as u32).div_ceil(64), 1],
    );
    let words = read_words(&device, &queue, &results);

    // Texels are below 1024, so this allows an error of 2^-14.
    let tolerance = 1.0 / 16.0;
    let taps = gaussian_reference_taps(1.0);
    let clamped = Boundary::Clamped;
    for ([x, y, z, _], actual) in probes.iter().copied().zip(words.as_chunks::<4>().0) {
        let coord = [x, y, z].map(i64::from);
        let actual = actual.map(|word| f64::from(f32::from_bits(word)));
        let expected = similarity_reference(&lighting, dims, 2, coord, &taps, |a, b| {
            let distance: f64 = (0..3)
                .map(|c| {
                    let offset = f64::from(positions[4 * a + c]) - f64::from(positions[4 * b + c]);
                    f64::from(normals[4 * b + c]) * offset
                })
                .sum();
            range_weight_reference(&normals[4 * a..][..3], &normals[4 * b..][..3], 0.2)
                * (-0.5 * (distance / 0.05).powi(2)).exp()
        });
        for (a, e) in actual.into_iter().zip(expected) {
            assert!(
                (a - e).abs() <= tolerance,
                "at ({x}, {y}): {actual:?}, expected {expected:?}"
            );
        }

        // Where the whole kernel lies on the slope, the result is a plain
        // Gaussian blur. Comparing heights with a fixed width would leave out
        // the neighbours along x and give something else.
        if x <= 1 {
            let plain = separable_reference(&lighting, dims, &[0, 1], coord, clamped, &taps);
            let columns = separable_reference(&lighting, dims, &[1], coord, clamped, &taps);
            for c in 0..4 {
                assert!(
                    (actual[c] - plain[c]).abs() <= tolerance,
                    "slope at ({x}, {y}): {actual:?}, expected {plain:?}"
                );
            }
            assert!((0..4).any(|c| (actual[c] - columns[c]).abs() > 1.0));
        }
    }
}

/// Combines each channel of every texel inside a level of size `dims` that is
/// within `radius` of `coord` along each axis in `axes`, using `pick`. Along the
/// other axes it stays at `coord`.
fn window_reference(
    texels: &[f32],
    dims: [u32; 3],
    axes: &[usize],
    coord: [i32; 3],
    radius: i32,
    pick: fn(f32, f32) -> f32,
) -> [f32; 4] {
    let [xs, ys, zs] = std::array::from_fn(|axis| {
        let reach = if axes.contains(&axis) { radius } else { 0 };
        (coord[axis] - reach).max(0)..(coord[axis] + reach + 1).min(dims[axis] as i32)
    });
    let [width, height, _] = dims.map(|n| n as i32);
    zs.flat_map(|z| ys.clone().map(move |y| (y, z)))
        .flat_map(|(y, z)| {
            xs.clone()
                .map(move |x| (x + width * (y + height * z)) as usize)
        })
        .map(|at| std::array::from_fn(|c| texels[4 * at + c]))
        .reduce(|a: [f32; 4], b: [f32; 4]| std::array::from_fn(|c| pick(a[c], b[c])))
        .unwrap()
}

/// Entry point prefix of `texture_morphology.wesl` and the function that picks
/// one of two values.
type MorphologyOperation = (&'static str, fn(f32, f32) -> f32);

const MORPHOLOGY: [MorphologyOperation; 2] = [("erosion", f32::min), ("dilation", f32::max)];

/// Entry point suffix, texture binding and axis of each pass of
/// `texture_morphology.wesl`, for images and for volumes.
const MORPHOLOGY_PASSES: [&[(&str, u32, usize)]; 2] = [
    &[("x_2d", 0, 0), ("y_2d", 0, 1)],
    &[("x_3d", 3, 0), ("y_3d", 3, 1), ("z_3d", 3, 2)],
];

#[test]
fn morphology_passes_match_reference_at_every_texel() {
    let (device, queue, _) = pollster::block_on(open_device());
    let info = device.adapter_info();
    eprintln!("adapter: {} ({:?})", info.name, info.backend);
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_morphology", false).into()),
    });

    // Exercise a second mip with its own size and data, each axis reduced in
    // turn to one texel, and a row longer than the largest window.
    let cases = [
        (false, [10, 6, 1], 2),
        (false, [1, 5, 1], 1),
        (false, [5, 1, 1], 1),
        (false, [150, 2, 1], 1),
        (true, [6, 10, 7], 2),
        (true, [1, 3, 4], 1),
        (true, [3, 1, 4], 1),
        (true, [3, 4, 1], 1),
    ];
    for (volume, dims, level_count) in cases {
        // Mix negative and positive values.
        let levels: Vec<Vec<f32>> = test_levels(dims, level_count)
            .into_iter()
            .map(|texels| texels.into_iter().map(|v| v - 512.0).collect())
            .collect();
        let format = TextureFormat::Rgba32Float;
        let view = sampled_texture(&device, &queue, volume, dims, format, &levels);
        let probes: Vec<_> = (0..level_count)
            .flat_map(|level| every_texel(mip_size(dims, level), level))
            .collect();

        for (operation, pick) in MORPHOLOGY {
            for &(pass, binding, axis) in MORPHOLOGY_PASSES[usize::from(volume)] {
                // The last radius is close to the largest `u32` and counts as
                // 64.
                for (radius, reach) in [(0.0, 0), (1.0, 1), (3.0, 3), (64.0, 64), (4.294967e9, 64)]
                {
                    let entry = format!("{operation}_{pass}");
                    let target = (entry.as_str(), binding);
                    let results =
                        filter_texels(&device, &queue, &shader, target, &view, &[radius], &probes);
                    assert_eq!(results.len(), probes.len());
                    for ([x, y, z, level], actual) in probes.iter().copied().zip(results) {
                        let expected = window_reference(
                            &levels[level as usize],
                            mip_size(dims, level as u32),
                            &[axis],
                            [x, y, z],
                            reach,
                            pick,
                        );
                        assert_eq!(
                            actual, expected,
                            "{entry} {dims:?} radius {radius} level {level} at ({x}, {y}, {z})"
                        );
                    }
                }
            }
        }
    }
}

/// Checks each axis with one texel that stands out from a row of -5, against
/// results worked out by hand.
#[test]
fn morphology_passes_spread_or_remove_one_texel() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_morphology", false).into()),
    });
    let flat = [-5.0; 9];

    // Dilation spreads a bright texel two steps each way and erosion removes
    // it. For a dark texel they swap. The last one sits on an edge.
    let cases = [
        (
            "dilation",
            4,
            -1.0,
            [-5.0, -5.0, -1.0, -1.0, -1.0, -1.0, -1.0, -5.0, -5.0],
        ),
        ("erosion", 4, -1.0, flat),
        ("dilation", 4, -9.0, flat),
        (
            "erosion",
            4,
            -9.0,
            [-5.0, -5.0, -9.0, -9.0, -9.0, -9.0, -9.0, -5.0, -5.0],
        ),
        (
            "dilation",
            0,
            3.0,
            [3.0, 3.0, 3.0, -5.0, -5.0, -5.0, -5.0, -5.0, -5.0],
        ),
    ];
    for (volume, passes) in [false, true].into_iter().zip(MORPHOLOGY_PASSES) {
        for &(pass, binding, axis) in passes {
            for (operation, at, value, expected) in cases {
                let mut dims = [1; 3];
                dims[axis] = 9;
                let mut texels = flat.to_vec();
                texels[at] = value;
                let format = TextureFormat::R32Float;
                let view = sampled_texture(&device, &queue, volume, dims, format, &[texels]);
                let entry = format!("{operation}_{pass}");
                let target = (entry.as_str(), binding);
                let probes = every_texel(dims, 0);
                let results =
                    filter_texels(&device, &queue, &shader, target, &view, &[2.0], &probes);

                // The view fills the missing channels with 0, 0 and 1.
                let expected = expected.map(|e| [e, 0.0, 0.0, 1.0]);
                assert_eq!(results, expected, "{entry} of {value} at {at}");
            }
        }
    }
}

/// Runs the documented horizontal pass into an `rgba16float` texture, then the
/// vertical pass, and compares the result with one 5 × 5 window.
#[test]
fn morphology_two_passes_match_square_window() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_morphology", false).into()),
    });

    // Half floats hold these whole numbers exactly.
    let dims = [21, 13, 1];
    let texels: Vec<f32> = test_levels(dims, 1)[0].iter().map(|v| v - 512.0).collect();
    let format = TextureFormat::Rgba32Float;
    let levels = std::slice::from_ref(&texels);
    let view = sampled_texture(&device, &queue, false, dims, format, levels);
    let temp = device
        .create_texture(&wgpu::TextureDescriptor {
            label: None,
            size: Extent3d {
                width: dims[0],
                height: dims[1],
                depth_or_array_layers: 1,
            },
            mip_level_count: 1,
            sample_count: 1,
            dimension: TextureDimension::D2,
            format: TextureFormat::Rgba16Float,
            usage: TextureUsages::TEXTURE_BINDING | TextureUsages::STORAGE_BINDING,
            view_formats: &[],
            texture_binding_view_dimension: None,
        })
        .create_view(&Default::default());
    dispatch(
        &device,
        &queue,
        &shader,
        "erode_horizontal",
        &[
            (0, BindingResource::TextureView(&view)),
            (1, BindingResource::TextureView(&temp)),
        ],
        [dims[0].div_ceil(8), dims[1].div_ceil(8)],
    );
    let probes = every_texel(dims, 0);
    let target = ("erosion_y_2d", 0);
    let results = filter_texels(&device, &queue, &shader, target, &temp, &[2.0], &probes);
    assert_eq!(results.len(), probes.len());
    for ([x, y, z, _], actual) in probes.into_iter().zip(results) {
        let expected = window_reference(&texels, dims, &[0, 1], [x, y, z], 2, f32::min);
        assert_eq!(actual, expected, "at ({x}, {y})");
    }
}

/// Checks the documented opening and closing on a 5 × 5 square with a speck
/// beside it or a hole in it.
#[test]
fn morphology_opening_removes_specks_and_closing_fills_holes() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_morphology", false).into()),
    });
    let dims = [13, 9, 1];
    let probes = every_texel(dims, 0);
    let run = |entries: [&str; 4], texels: &[f32]| {
        entries.into_iter().fold(texels.to_vec(), |texels, entry| {
            let format = TextureFormat::Rgba32Float;
            let view = sampled_texture(&device, &queue, false, dims, format, &[texels]);
            filter_texels(&device, &queue, &shader, (entry, 0), &view, &[1.0], &probes).concat()
        })
    };
    let image = |value: fn(i32, i32) -> bool| -> Vec<f32> {
        let texel = |[x, y, ..]: &[i32; 4]| [if value(*x, *y) { 8.0 } else { -2.0 }; 4];
        probes.iter().flat_map(texel).collect()
    };
    let square = image(|x, y| (2..7).contains(&x) && (2..7).contains(&y));
    let with_speck = image(|x, y| (2..7).contains(&x) && (2..7).contains(&y) || (x, y) == (10, 4));
    let with_hole = image(|x, y| (2..7).contains(&x) && (2..7).contains(&y) && (x, y) != (4, 4));

    let opening = [
        "erosion_x_2d",
        "erosion_y_2d",
        "dilation_x_2d",
        "dilation_y_2d",
    ];
    let closing = [
        "dilation_x_2d",
        "dilation_y_2d",
        "erosion_x_2d",
        "erosion_y_2d",
    ];
    assert_eq!(run(opening, &with_speck), square);
    assert_eq!(run(closing, &with_hole), square);

    // The other order keeps the speck, and the hole swallows the square.
    assert_eq!(run(closing, &with_speck), with_speck);
    assert_eq!(run(opening, &with_hole), image(|_, _| false));
}

/// Widens a small window with the documented two-load passes and compares the
/// result with one direct pass of the final radius.
#[test]
fn morphology_widening_passes_match_direct_pass() {
    let (device, queue, _) = pollster::block_on(open_device());
    let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(link_fixture("texture_morphology", false).into()),
    });

    // Each case lists the first radius, then the shift of each further pass.
    // The widest shift allowed equals the radius so far. The last case has
    // shifts far longer than its rows.
    let cases: [(u32, &[f32]); 4] = [
        (150, &[8.0, 8.0, 16.0, 32.0]),
        (150, &[3.0, 2.0, 1.0]),
        (150, &[1.0, 1.0]),
        (5, &[8.0, 8.0, 16.0, 32.0]),
    ];
    for (width, steps) in cases {
        // Put the brightest and darkest texels on, beside and far from the
        // edges, in a background from -512 to 508.
        let dims = [width, 3, 1];
        let [last, middle] = [width as i32 - 1, width as i32 / 2];
        let probes = every_texel(dims, 0);
        let mut texels: Vec<f32> = test_levels(dims, 1)[0].iter().map(|v| v - 512.0).collect();
        let extremes = [
            ([0, 0], 2000.0),
            ([last, 0], -2000.0),
            ([middle, 1], 2000.0),
            ([middle / 2, 1], -2000.0),
            ([last - 1, 2], 2000.0),
            ([1, 2], -2000.0),
        ];
        for ([x, y], value) in extremes {
            texels[4 * (x + width as i32 * y) as usize..][..4].fill(value);
        }

        let run = |entry: &str, texels: &[f32], setting: f32| {
            let format = TextureFormat::Rgba32Float;
            let view = sampled_texture(&device, &queue, false, dims, format, &[texels.to_vec()]);
            let target = (entry, 0);
            filter_texels(&device, &queue, &shader, target, &view, &[setting], &probes).concat()
        };
        for (operation, _) in MORPHOLOGY {
            let direct = format!("{operation}_x_2d");
            let widen = format!("{operation}_widen_x_2d");
            let first = run(&direct, &texels, steps[0]);
            let widened = steps[1..]
                .iter()
                .fold(first.clone(), |texels, shift| run(&widen, &texels, *shift));
            let expected = run(&direct, &texels, steps.iter().sum());
            assert_eq!(widened, expected, "{operation} {dims:?} steps {steps:?}");

            // One step past the limit, the windows miss the texel between them,
            // so an extreme value there is lost.
            if width == 150 {
                let shift = steps[0] + 1.0;
                let expected = run(&direct, &texels, steps[0] + shift);
                assert_ne!(
                    run(&widen, &first, shift),
                    expected,
                    "{operation} radius {} shift {shift}",
                    steps[0]
                );
            }
        }
    }
}

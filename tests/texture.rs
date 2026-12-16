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

//! Dense filters use storage pointers supported by the wgpu fork used by niffer.
//! See the grid window and convolution plan for the standalone test command.
#[path = "../../../tests/common/mod.rs"]
mod common;

use common::{link_fixture_at, open_device, read_words};
use wgpu::{BindingResource, Device, Queue, Texture, TextureUsages};

const TAPS: [f32; 7] = [1., 6., 15., 20., 15., 6., 1.];

struct Grid {
    dims: [u32; 3],
    axes: usize,
    groups: [u32; 3],
    textures: [Texture; 3],
    shader: wgpu::ShaderModule,
    weights: wgpu::Buffer,
}

impl Grid {
    fn new(device: &Device, queue: &Queue, dims: [u32; 3]) -> Self {
        let [width, height, depth] = dims;
        let volume = depth > 1;
        let axes = if volume { 3 } else { 2 };
        let shape = if volume { [8, 4, 4] } else { [16, 8, 1] };
        let size = wgpu::Extent3d {
            width,
            height,
            depth_or_array_layers: depth,
        };
        let textures = std::array::from_fn(|_| {
            device.create_texture(&wgpu::TextureDescriptor {
                label: None,
                size,
                mip_level_count: 1,
                sample_count: 1,
                dimension: if volume {
                    wgpu::TextureDimension::D3
                } else {
                    wgpu::TextureDimension::D2
                },
                format: wgpu::TextureFormat::Rgba32Float,
                usage: TextureUsages::TEXTURE_BINDING
                    | TextureUsages::STORAGE_BINDING
                    | TextureUsages::COPY_DST
                    | TextureUsages::COPY_SRC,
                view_formats: &[],
                texture_binding_view_dimension: None,
            })
        });
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(
                link_fixture_at(
                    &std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../../.."),
                    &format!("texture_filter_{axes}d"),
                    false,
                )
                .into(),
            ),
        });
        let weights = device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: 4 * 7u64.pow(axes as u32),
            usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let data: Vec<_> = (0..4 * width * height * depth)
            .flat_map(|i| sample(i / 4, i % 4).to_le_bytes())
            .collect();
        queue.write_texture(
            textures[0].as_image_copy(),
            &data,
            layout(width, height),
            size,
        );
        let mut kernel = vec![1.0f32];
        for _ in 0..axes {
            kernel = kernel
                .into_iter()
                .flat_map(|v| TAPS.map(|w| v * w / 64.))
                .collect();
        }
        queue.write_buffer(
            &weights,
            0,
            &kernel
                .into_iter()
                .flat_map(f32::to_le_bytes)
                .collect::<Vec<_>>(),
        );
        Self {
            dims,
            axes,
            groups: std::array::from_fn(|i| dims[i].div_ceil(shape[i])),
            textures,
            shader,
            weights,
        }
    }

    fn check(&self, device: &Device, queue: &Queue, entry: &str, axis: usize, expected: &[f32]) {
        let [w, h, d] = self.dims;
        // No expected value is zero. A missed store must not inherit a prior pass.
        let result = &self.textures[axis % 2 + 1];
        queue.write_texture(
            result.as_image_copy(),
            &vec![0; (w * h * d * 16) as usize],
            layout(w, h),
            result.size(),
        );
        let pipeline = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
            label: Some(entry),
            layout: None,
            module: &self.shader,
            entry_point: Some(entry),
            compilation_options: Default::default(),
            cache: None,
        });
        let src = self.textures[axis].create_view(&Default::default());
        let dst = result.create_view(&Default::default());
        let mut entries = vec![
            wgpu::BindGroupEntry {
                binding: 0,
                resource: BindingResource::TextureView(&src),
            },
            wgpu::BindGroupEntry {
                binding: 1,
                resource: BindingResource::TextureView(&dst),
            },
        ];
        if matches!(entry, "convolve" | "correlate") {
            entries.push(wgpu::BindGroupEntry {
                binding: 2,
                resource: self.weights.as_entire_binding(),
            });
        }
        let group = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &pipeline.get_bind_group_layout(0),
            entries: &entries,
        });
        let pitch = w.next_multiple_of(16);
        let out = device.create_buffer(&wgpu::BufferDescriptor {
            label: None,
            size: u64::from(pitch * h * d * 16),
            mapped_at_creation: false,
            usage: wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::COPY_SRC,
        });
        let mut encoder = device.create_command_encoder(&Default::default());
        {
            let mut pass = encoder.begin_compute_pass(&Default::default());
            pass.set_pipeline(&pipeline);
            pass.set_bind_group(0, &group, &[]);
            let [x, y, z] = self.groups;
            pass.dispatch_workgroups(x, y, z);
        }
        encoder.copy_texture_to_buffer(
            result.as_image_copy(),
            wgpu::TexelCopyBufferInfo {
                buffer: &out,
                layout: layout(pitch, h),
            },
            result.size(),
        );
        queue.submit([encoder.finish()]);
        let actual = read_words(device, queue, &out);
        for (i, &v) in expected.iter().enumerate() {
            let row = i / (4 * w as usize);
            let j = i + row * 4 * (pitch - w) as usize;
            assert_eq!(
                f32::from_bits(actual[j]),
                v,
                "{entry} axis {axis}, element {i} in {:?}",
                self.dims
            );
        }
    }
}

fn layout(width: u32, height: u32) -> wgpu::TexelCopyBufferLayout {
    wgpu::TexelCopyBufferLayout {
        offset: 0,
        bytes_per_row: Some(16 * width),
        rows_per_image: Some(height),
    }
}

// Small nonzero integers keep even the 343-tap reference exactly representable.
fn sample(i: u32, c: u32) -> f32 {
    ((i.wrapping_mul(13 + c * 2) ^ (i >> 2) ^ (c * 7)) % 31 + 1) as f32
}

fn shifted(i: u32, axis: usize, offset: i32, dims: [u32; 3]) -> u32 {
    let stride = dims[..axis].iter().product::<u32>();
    let p = i / stride % dims[axis];
    let q = (p as i32 + offset).clamp(0, dims[axis] as i32 - 1) as u32;
    i - p * stride + q * stride
}

#[test]
fn direct_and_dense_filters() {
    let (device, queue, _) = pollster::block_on(open_device());
    for dims in [[37, 19, 1], [17, 9, 5]] {
        let g = Grid::new(&device, &queue, dims);
        let count = dims.iter().product::<u32>() * 4;
        let mut input: Vec<_> = (0..count).map(|i| sample(i / 4, i % 4)).collect();
        for (axis, entry) in ["x", "y", "z"].into_iter().take(g.axes).enumerate() {
            let expected: Vec<f32> = (0..count)
                .map(|i| {
                    TAPS.iter()
                        .enumerate()
                        .map(|(k, w)| {
                            let pos = shifted(i / 4, axis, k as i32 - 3, dims);
                            input[(pos * 4 + i % 4) as usize] * w
                        })
                        .sum::<f32>()
                        / 64.
                })
                .collect();
            g.check(&device, &queue, entry, axis, &expected);
            input = expected;
        }
        g.check(&device, &queue, "convolve", 0, &input);
        // One off-centre tap distinguishes signs and x/y/z strides.
        let mut kernel = vec![0f32; 7usize.pow(g.axes as u32)];
        kernel[4 + 7 + if g.axes == 3 { 49 * 6 } else { 0 }] = 1.;
        queue.write_buffer(
            &g.weights,
            0,
            &kernel
                .into_iter()
                .flat_map(f32::to_le_bytes)
                .collect::<Vec<_>>(),
        );
        for (entry, sign) in [("convolve", -1), ("correlate", 1)] {
            let expected: Vec<_> = (0..count)
                .map(|i| {
                    let mut pos = i / 4;
                    for (axis, offset) in [1, -2, 3].into_iter().take(g.axes).enumerate() {
                        pos = shifted(pos, axis, sign * offset, dims);
                    }
                    sample(pos, i % 4)
                })
                .collect();
            g.check(&device, &queue, entry, 0, &expected);
        }
    }
}

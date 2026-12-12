mod common;

use common::{link_fixture, open_device, read_words};
use wgpu::util::DeviceExt;

#[test]
fn raw_bvh_links_on_released_naga_without_workgroup_memory() {
    let source = link_fixture("bvh_raw", false);
    assert!(!source.contains("var<workgroup>"));
    let module = naga::front::wgsl::parse_str(&source).unwrap();
    naga::valid::Validator::new(
        naga::valid::ValidationFlags::all(),
        naga::valid::Capabilities::empty(),
    )
    .validate(&module)
    .unwrap();
}

fn bytes(words: &[u32]) -> Vec<u8> {
    words.iter().copied().flat_map(u32::to_le_bytes).collect()
}

fn storage(device: &wgpu::Device, words: &[u32]) -> wgpu::Buffer {
    device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: None,
        contents: &bytes(words),
        usage: wgpu::BufferUsages::STORAGE
            | wgpu::BufferUsages::COPY_SRC
            | wgpu::BufferUsages::COPY_DST,
    })
}

fn dispatch(
    device: &wgpu::Device,
    encoder: &mut wgpu::CommandEncoder,
    pipeline: &wgpu::ComputePipeline,
    buffers: &[(u32, &wgpu::Buffer)],
    groups: u32,
) {
    let entries: Vec<_> = buffers
        .iter()
        .map(|&(binding, buffer)| wgpu::BindGroupEntry {
            binding,
            resource: buffer.as_entire_binding(),
        })
        .collect();
    let group = device.create_bind_group(&wgpu::BindGroupDescriptor {
        label: None,
        layout: &pipeline.get_bind_group_layout(0),
        entries: &entries,
    });
    let mut pass = encoder.begin_compute_pass(&Default::default());
    pass.set_pipeline(pipeline);
    pass.set_bind_group(0, &group, &[]);
    pass.dispatch_workgroups(groups, 1, 1);
}

#[test]
fn queries_uploaded_nodes_on_released_wgpu() {
    pollster::block_on(async {
        let (device, queue, _) = open_device().await;
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(link_fixture("bvh_raw", false).into()),
        });
        let pipeline = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
            label: None,
            layout: None,
            module: &shader,
            entry_point: Some("main"),
            compilation_options: Default::default(),
            cache: None,
        });
        // Leaf 1 and branch 1 share the same number. Branch 1 contains
        // leaves 0 and 2. All three points lie on the main diagonal.
        let a = 4f32.to_bits();
        let b = 6f32.to_bits();
        let c = 1f32.to_bits();
        let points = storage(&device, &[a, a, a, 0, b, b, b, 0, c, c, c, 0]);
        #[rustfmt::skip]
        let nodes = storage(&device, &[
            b, b, b, 1, b, b, b, 1, c, c, c, 0, a, a, a, 1,
            a, a, a, 0, a, a, a, 2, c, c, c, 0, c, c, c, 3,
        ]);
        let result = storage(&device, &[u32::MAX; 4]);
        let mut encoder = device.create_command_encoder(&Default::default());
        dispatch(
            &device,
            &mut encoder,
            &pipeline,
            &[(0, &nodes), (1, &points), (2, &result)],
            1,
        );
        queue.submit([encoder.finish()]);
        assert_eq!(&read_words(&device, &queue, &result)[..3], &[2, 1, 0b101]);
    });
}

// Compare all three queries against an exhaustive scan in integer arithmetic.
// Only IDs 10 and above are used, leaving zero for no hit in the fixture.
fn reference(i: i32, points: &[[i32; 3]]) -> [u32; 4] {
    let mut count = 0;
    let mut sum = 0;
    let mut ray = (i32::MAX, 0);
    let mut nearest = (i32::MAX, 0);
    for (j, &[x, y, z]) in points.iter().enumerate() {
        let id = j as u32 + 10;
        let dx = x - i % 32;
        let dy = y - i / 32;
        // Each box extends one unit beyond the object on the x axis.
        if (-3..=2).contains(&dx) && dy.abs().max(z.abs()) <= 2 {
            count += 1;
            sum += id;
        }
        if dy == 0 && z == 0 && (0..=16).contains(&dx) {
            ray = ray.min((dx, id));
        }
        nearest = nearest.min((dx * dx + dy * dy + z * z, id));
    }
    [count, sum, ray.1, nearest.1]
}

#[test]
#[ignore = "needs unrestricted_pointer_parameters (gfx-rs/wgpu#5158)"]
fn builds_and_refits_across_workgroups() {
    pollster::block_on(async {
        let (device, queue, _) = open_device().await;
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(link_fixture("bvh", false).into()),
        });
        let pipeline = |entry| {
            device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
                label: Some(entry),
                layout: None,
                module: &shader,
                entry_point: Some(entry),
                compilation_options: Default::default(),
                cache: None,
            })
        };
        let build = pipeline("build");
        let fit = pipeline("fit");
        let query = pipeline("query");
        const GUARD: u32 = 0xdeadbeef;
        for n in [0u32, 1, 2, 3, 8, 137] {
            let len = if n < 2 { n } else { n - 1 };
            let groups = len.div_ceil(64).max(1);
            let params: Vec<_> = (0..64).map(|level| storage(&device, &[n, level])).collect();
            let plan = storage(&device, &vec![GUARD; (len as usize + 2) * 4]);
            let nodes = storage(&device, &vec![GUARD; (len as usize + 2) * 16]);
            let results = storage(&device, &[GUARD; 256 * 4]);
            for moved in [false, true] {
                let mut input = vec![GUARD; 16];
                let mut points = vec![];
                for j in 0..n {
                    let k = if moved { j + 13 } else { j };
                    let point = [(k * 11 % 32) as i32, (k * 7 % 9) as i32, (k % 4) as i32];
                    points.push(point);
                    let xyz = point.map(|x| (x as f32).to_bits());
                    // Repeated keys and a split on the highest bit. No sorting
                    // is needed to move the objects between the two queries.
                    let key = match n {
                        3 => j,
                        8 => 0,
                        _ if j < 75 => j / 4,
                        _ => u32::MAX,
                    };
                    input.extend(xyz);
                    input.push(j + 10);
                    input.extend([((point[0] + 1) as f32).to_bits(), xyz[1], xyz[2]]);
                    input.push(key);
                }
                let items = storage(&device, &input);
                let mut encoder = device.create_command_encoder(&Default::default());
                if !moved {
                    dispatch(
                        &device,
                        &mut encoder,
                        &build,
                        &[(0, &params[0]), (1, &items), (2, &plan)],
                        groups,
                    );
                }
                // Use only the required levels for a singleton, distinct
                // keys or a tree split solely by the item position.
                let levels = match n {
                    1 | 2 => &params[..1],
                    3 => &params[32..],
                    8 => &params[..3],
                    _ => &params[..],
                };
                for level in levels {
                    dispatch(
                        &device,
                        &mut encoder,
                        &fit,
                        &[(0, level), (1, &items), (3, &plan), (4, &nodes)],
                        groups,
                    );
                }
                dispatch(
                    &device,
                    &mut encoder,
                    &query,
                    &[(0, &params[0]), (1, &items), (5, &nodes), (6, &results)],
                    4,
                );
                queue.submit([encoder.finish()]);
                let answers = read_words(&device, &queue, &results);
                for (i, got) in answers.as_chunks::<4>().0.iter().enumerate() {
                    assert_eq!(
                        *got,
                        reference(i as i32, &points),
                        "n={n}, moved={moved}, i={i}"
                    );
                }
                for (buffer, stride) in [(&nodes, 16), (&plan, 4)] {
                    let words = read_words(&device, &queue, buffer);
                    assert!(words[..stride].iter().all(|&x| x == GUARD));
                    assert!(words[words.len() - stride..].iter().all(|&x| x == GUARD));
                    if n == 137 && stride == 4 {
                        // Positions 0..=74 have the high bit clear. The
                        // rest share one key and split on index bit 7.
                        assert_eq!(&words[4..8], &[74, 63, 0, 0]);
                        assert_eq!(&words[76 * 4..77 * 4], &[127, 7, 0, 0]);
                    }
                }
            }
        }
    });
}

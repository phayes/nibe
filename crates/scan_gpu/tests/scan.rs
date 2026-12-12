//! Full multi-dispatch consumer tests against a serial prefix sum.
#[path = "../../../tests/common/mod.rs"]
mod common;

use nibe_plan::{Element, Layout, Limits, ScanPlan};
use std::{num::NonZeroU64, path::Path};
use wesl::Mangler;
use wgpu::util::DeviceExt;

const GUARD: u32 = 0xdead_beef;

fn pipeline_layout(device: &wgpu::Device, raw: bool) -> wgpu::PipelineLayout {
    let entries: Vec<_> = (0..if raw { 2 } else { 3 })
        .map(|binding| wgpu::BindGroupLayoutEntry {
            binding,
            visibility: wgpu::ShaderStages::COMPUTE,
            ty: wgpu::BindingType::Buffer {
                ty: if binding == 0 {
                    wgpu::BufferBindingType::Uniform
                } else {
                    wgpu::BufferBindingType::Storage { read_only: false }
                },
                has_dynamic_offset: binding == 0,
                min_binding_size: if binding == 0 {
                    NonZeroU64::new(16)
                } else {
                    None
                },
            },
            count: None,
        })
        .collect();
    let group = device.create_bind_group_layout(&wgpu::BindGroupLayoutDescriptor {
        label: None,
        entries: &entries,
    });
    device.create_pipeline_layout(&wgpu::PipelineLayoutDescriptor {
        label: None,
        bind_group_layouts: &[Some(&group)],
        immediate_size: 0,
    })
}

fn pipeline(
    device: &wgpu::Device,
    module: &wgpu::ShaderModule,
    raw: bool,
    inclusive: bool,
    lanes: u32,
) -> wgpu::ComputePipeline {
    let layout = pipeline_layout(device, raw);
    let size = wesl::mangler::EscapeMangler
        .mangle(&"workgroup::context".parse().unwrap(), "WORKGROUP_SIZE");
    device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: None,
        layout: Some(&layout),
        module,
        entry_point: Some(if inclusive {
            "scan_inclusive"
        } else {
            "scan_exclusive"
        }),
        compilation_options: wgpu::PipelineCompilationOptions {
            constants: &[(&size, lanes.into())],
            ..Default::default()
        },
        cache: None,
    })
}

fn bindings(
    device: &wgpu::Device,
    pipeline: &wgpu::ComputePipeline,
    plan: &ScanPlan,
    storage: &[&wgpu::Buffer],
) -> wgpu::BindGroup {
    let uniforms = device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: None,
        contents: plan.parameters(),
        usage: wgpu::BufferUsages::UNIFORM,
    });
    let mut entries = vec![wgpu::BindGroupEntry {
        binding: 0,
        resource: wgpu::BindingResource::Buffer(wgpu::BufferBinding {
            buffer: &uniforms,
            offset: 0,
            size: NonZeroU64::new(16),
        }),
    }];
    for (i, buffer) in storage.iter().enumerate() {
        entries.push(wgpu::BindGroupEntry {
            binding: i as u32 + 1,
            resource: buffer.as_entire_binding(),
        });
    }
    device.create_bind_group(&wgpu::BindGroupDescriptor {
        label: None,
        layout: &pipeline.get_bind_group_layout(0),
        entries: &entries,
    })
}

fn storage(device: &wgpu::Device, words: &[u32]) -> wgpu::Buffer {
    let bytes: Vec<_> = words.iter().copied().flat_map(u32::to_le_bytes).collect();
    device.create_buffer_init(&wgpu::util::BufferInitDescriptor {
        label: None,
        contents: &bytes,
        usage: wgpu::BufferUsages::STORAGE | wgpu::BufferUsages::COPY_SRC,
    })
}

fn check(
    device: &wgpu::Device,
    queue: &wgpu::Queue,
    pipeline: &wgpu::ComputePipeline,
    plan: &ScanPlan,
    inclusive: bool,
) {
    let width = if plan.element() == Element::U32 { 1 } else { 2 };
    let len = plan.count() as usize * width;
    let (first, aux) = match plan.layout() {
        Layout::Separate => (0, 0),
        Layout::Arena { data, workspace } => (data as usize * width, workspace as usize * width),
    };
    let work_len = plan.workspace_bytes() as usize / 4;
    let mut input = vec![GUARD; first + len + width];
    let mut expected = input.clone();
    let mut total = vec![0u32; width];
    for i in 0..len {
        let x = match i % 11 {
            0 => u32::MAX,
            1 => 0,
            _ => (i as u32).wrapping_mul(0x9e3779b9),
        };
        input[first + i] = x;
        let component = &mut total[i % width];
        let before = *component;
        *component = before.wrapping_add(x);
        expected[first + i] = if inclusive { *component } else { before };
    }
    let workspace = match plan.layout() {
        Layout::Separate => Some(storage(device, &vec![GUARD; work_len + width])),
        Layout::Arena { .. } => {
            input.resize(aux + work_len + width, GUARD);
            None
        }
    };
    let data = storage(device, &input);
    let mut buffers = vec![&data];
    buffers.extend(workspace.iter());
    let group = bindings(device, pipeline, plan, &buffers);
    let mut encoder = device.create_command_encoder(&Default::default());
    {
        let mut pass = encoder.begin_compute_pass(&Default::default());
        pass.set_pipeline(pipeline);
        for step in plan.dispatches() {
            let [x, y, z] = step.workgroups;
            pass.set_bind_group(0, &group, &[step.parameter_offset]);
            pass.dispatch_workgroups(x, y, z);
        }
    }
    queue.submit([encoder.finish()]);
    let result = common::read_words(device, queue, &data);
    for (i, &want) in expected.iter().enumerate() {
        assert_eq!(
            result[i],
            want,
            "word {i}, n={}, {:?}, {:?}, inclusive={inclusive}",
            plan.count(),
            plan.element(),
            plan.layout()
        );
    }
    let work = match workspace {
        Some(buffer) => common::read_words(device, queue, &buffer),
        None => result,
    };
    assert_eq!(&work[aux..aux + width], total);
    assert!(work[aux + work_len..].iter().all(|&v| v == GUARD));
}

fn fixture(
    device: &wgpu::Device,
    raw: bool,
    element: Element,
    subgroups: bool,
) -> wgpu::ShaderModule {
    let kind = if raw { "raw_" } else { "" };
    let ty = if element == Element::U32 {
        "u32"
    } else {
        "vec2u"
    };
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let code = common::link_fixture_at(&path, &format!("device_scan_{kind}{ty}"), subgroups);
    device.create_shader_module(wgpu::ShaderModuleDescriptor {
        label: None,
        source: wgpu::ShaderSource::Wgsl(code.into()),
    })
}

#[test]
fn scan_all_layouts() {
    let (device, queue, has_subgroups) = pollster::block_on(common::open_device());
    for subgroups in [false, true] {
        if subgroups && !has_subgroups {
            continue;
        }
        for raw in [false, true] {
            for element in [Element::U32, Element::Vec2u] {
                let module = fixture(&device, raw, element, subgroups);
                for inclusive in [false, true] {
                    for lanes in [1, 7, 256] {
                        let pipeline = pipeline(&device, &module, raw, inclusive, lanes);
                        for count in [
                            0,
                            1,
                            lanes - 1,
                            lanes,
                            lanes + 1,
                            8 * lanes - 1,
                            8 * lanes,
                            8 * lanes + 1,
                            // More block totals than lanes in the root group.
                            8 * lanes * lanes + 1,
                            // Three levels at one and seven lanes, including a partial tile.
                            if lanes <= 7 {
                                (8 * lanes) * (8 * lanes) + 1
                            } else {
                                lanes * lanes + 1
                            },
                            lanes * 17 + 3,
                        ] {
                            let layout = if raw {
                                Layout::Arena {
                                    data: 3,
                                    workspace: count + 4,
                                }
                            } else {
                                Layout::Separate
                            };
                            // Force excess groups and nonzero y and z coordinates.
                            let limits = Limits {
                                max_groups_per_dimension: if lanes == 7 { 4 } else { 7 },
                                ..Default::default()
                            };
                            let plan =
                                ScanPlan::new(count, lanes, element, layout, limits).unwrap();
                            check(&device, &queue, &pipeline, &plan, inclusive);
                        }
                    }
                }
            }
        }
    }
}

// Feed the tutorial's packing shader directly from the root scan.
#[test]
fn pack_vertices_after_scan() {
    let (device, queue, _) = pollster::block_on(common::open_device());
    let plan = ScanPlan::u32(4, 2).unwrap();
    let module = fixture(&device, false, Element::U32, false);
    let scan = pipeline(&device, &module, false, false, 2);
    let path = Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    let code = common::link_fixture_at(&path, "tutorial_scan_pack", false);
    let pack = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
        label: None,
        layout: None,
        module: &device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: None,
            source: wgpu::ShaderSource::Wgsl(code.into()),
        }),
        entry_point: Some("pack_vertices"),
        compilation_options: Default::default(),
        cache: None,
    });
    let counts = storage(&device, &[3, 0, 2, 4]);
    let workspace = storage(&device, &[GUARD]);
    let input: Vec<_> = (1..=64).map(|v| (v as f32).to_bits()).collect();
    let vertices = storage(&device, &input);
    let packed = storage(&device, &[GUARD; 40]);
    let scan_group = bindings(&device, &scan, &plan, &[&counts, &workspace]);
    let entries: Vec<_> = [&counts, &workspace, &vertices, &packed]
        .into_iter()
        .enumerate()
        .map(|(i, b)| wgpu::BindGroupEntry {
            binding: i as u32,
            resource: b.as_entire_binding(),
        })
        .collect();
    let pack_group = device.create_bind_group(&wgpu::BindGroupDescriptor {
        label: None,
        layout: &pack.get_bind_group_layout(0),
        entries: &entries,
    });
    let mut encoder = device.create_command_encoder(&Default::default());
    {
        let mut pass = encoder.begin_compute_pass(&Default::default());
        pass.set_pipeline(&scan);
        for step in plan.dispatches() {
            pass.set_bind_group(0, &scan_group, &[step.parameter_offset]);
            pass.dispatch_workgroups(step.workgroups[0], 1, 1);
        }
        pass.set_pipeline(&pack);
        pass.set_bind_group(0, &pack_group, &[]);
        pass.dispatch_workgroups(1, 1, 1);
    }
    queue.submit([encoder.finish()]);
    let expected = [&input[..12], &input[32..40], &input[48..64], &[GUARD; 4]].concat();
    assert_eq!(common::read_words(&device, &queue, &packed), expected);
}

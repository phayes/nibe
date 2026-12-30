//! Helpers shared by the GPU tests that run consumer fixtures from
//! `tests/shaders/`. Include with `mod common;`.

// Each test binary uses its own subset of these helpers.
#![allow(dead_code)]

use std::{path::Path, sync::mpsc};

#[path = "../../src/resolver.rs"]
pub(crate) mod resolver;

/// Links the fixture `tests/shaders/<fixture>.wesl` against the generated
/// library and the `workgroup` package, and returns its WGSL. `subgroups` sets
/// the WESL flag of that name.
///
/// Panics if the fixture or the library fails to link.
pub fn link_fixture(fixture: &str, subgroups: bool) -> String {
    link_fixture_at(Path::new(env!("CARGO_MANIFEST_DIR")), fixture, subgroups)
}

/// Also used by standalone verification crates with a separate manifest.
pub fn link_fixture_at(root: &Path, fixture: &str, subgroups: bool) -> String {
    let resolver = resolver::library_resolver(&root.join("shaders"), &root.join("tests/shaders"));
    let mut compiler = wesl::Compiler::new_with_resolver(Default::default(), resolver);
    let flags = &mut compiler.options.features.flags;
    flags.insert("subgroups".into(), subgroups.into());
    compiler
        .compile_module(&format!("package::{fixture}").parse().unwrap())
        .unwrap()
        .syntax
        .to_string()
}

/// Creates a wgpu instance that searches Vulkan, Metal and DX12, or the
/// backends that `WGPU_BACKEND` names.
///
/// Leaves OpenGL out by default. On Windows with an NVIDIA GPU, starting it
/// from several tests at once can overflow the stack of wgpu's OpenGL thread,
/// which ends the test process.
pub fn new_instance() -> wgpu::Instance {
    let mut descriptor = wgpu::InstanceDescriptor::new_without_display_handle_from_env();
    descriptor.backends = wgpu::Backends::PRIMARY.with_env();
    wgpu::Instance::new(descriptor)
}

/// Opens the default adapter's device, with `wgpu::Features::SUBGROUP`
/// enabled when the adapter supports it. Returns the device, its queue, and
/// whether subgroups are enabled.
///
/// Panics if no adapter is available or the device can't be opened.
pub async fn open_device() -> (wgpu::Device, wgpu::Queue, bool) {
    let instance = new_instance();
    let adapter = instance.request_adapter(&Default::default()).await.unwrap();
    let subgroups = adapter.features() & wgpu::Features::SUBGROUP;
    let (device, queue) = adapter
        .request_device(&wgpu::DeviceDescriptor {
            required_features: subgroups,
            ..Default::default()
        })
        .await
        .unwrap();
    (device, queue, !subgroups.is_empty())
}

/// Runs the compute entry point `entry` of `shader` once with
/// `groups[0] * groups[1]` workgroups. `bindings` pairs each binding number in
/// group 0 with its resource and must list exactly those that `entry` uses.
///
/// Submits the work without waiting for it to finish.
pub fn dispatch(
    device: &wgpu::Device,
    queue: &wgpu::Queue,
    shader: &wgpu::ShaderModule,
    entry: &str,
    bindings: &[(u32, wgpu::BindingResource<'_>)],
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

/// Returns the size in texels of mip level `level` of a texture whose level 0
/// has size `dims`, with one entry per axis.
pub fn mip_size<const N: usize>(dims: [u32; N], level: u32) -> [u32; N] {
    dims.map(|n| (n >> level).max(1))
}

/// Copies `buffer` back to the host as `u32` words, waiting for all earlier
/// GPU work on `queue`. `buffer` needs `wgpu::BufferUsages::COPY_SRC`.
///
/// Panics if the copy or the mapping fails.
pub fn read_words(device: &wgpu::Device, queue: &wgpu::Queue, buffer: &wgpu::Buffer) -> Vec<u32> {
    let readback = device.create_buffer(&wgpu::BufferDescriptor {
        label: Some("readback"),
        size: buffer.size(),
        usage: wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::MAP_READ,
        mapped_at_creation: false,
    });
    let mut encoder = device.create_command_encoder(&Default::default());
    encoder.copy_buffer_to_buffer(buffer, 0, &readback, 0, buffer.size());
    let submission = queue.submit([encoder.finish()]);
    let (send, receive) = mpsc::channel();
    readback.map_async(wgpu::MapMode::Read, .., move |result| {
        send.send(result).unwrap();
    });
    device
        .poll(wgpu::PollType::Wait {
            submission_index: submission,
            timeout: None,
        })
        .unwrap();
    receive.recv().unwrap().unwrap();
    let words = readback
        .get_mapped_range(..)
        .unwrap()
        .as_chunks::<4>()
        .0
        .iter()
        .map(|word| u32::from_le_bytes(*word))
        .collect();
    readback.unmap();
    words
}

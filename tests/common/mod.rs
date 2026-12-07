//! Helpers shared by the GPU tests that run consumer fixtures from
//! `tests/shaders/`. Include with `mod common;`.

// Each test binary uses its own subset of these helpers.
#![allow(dead_code)]

use std::{path::Path, sync::mpsc};
use wesl::resolver::{FileResolver, Router};

/// Links the fixture `tests/shaders/<fixture>.wesl` against the generated
/// library and returns its WGSL. The `unrestricted_pointer_parameters` flag is
/// always on; `subgroups` sets the flag of that name.
///
/// Panics if the fixture or the library fails to link.
pub fn link_fixture(fixture: &str, subgroups: bool) -> String {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let mut resolver = Router::new();
    resolver.mount_resolver(
        "nibe_gpu".parse().unwrap(),
        FileResolver::new(root.join("shaders")),
    );
    resolver.mount_resolver(
        "package".parse().unwrap(),
        FileResolver::new(root.join("tests/shaders")),
    );
    let mut compiler = wesl::Compiler::new_with_resolver(Default::default(), resolver);
    let flags = &mut compiler.options.features.flags;
    flags.insert("unrestricted_pointer_parameters".into(), true.into());
    flags.insert("subgroups".into(), subgroups.into());
    compiler
        .compile_module(&format!("package::{fixture}").parse().unwrap())
        .unwrap()
        .syntax
        .to_string()
}

/// Opens the default adapter's device, with `wgpu::Features::SUBGROUP`
/// enabled when the adapter supports it. Returns the device, its queue, and
/// whether subgroups are enabled.
///
/// Panics if no adapter is available or the device can't be opened.
pub async fn open_device() -> (wgpu::Device, wgpu::Queue, bool) {
    let instance =
        wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle_from_env());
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

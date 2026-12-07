use std::{path::Path, sync::mpsc};
use wesl::{
    Mangler,
    resolver::{FileResolver, Router},
};

#[test]
fn host_reads_independent_exhaustion_reports_and_retries_with_larger_pools() {
    pollster::block_on(async {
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
        for enable_subgroups in [false, true] {
            if enable_subgroups && subgroups.is_empty() {
                continue;
            }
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
            compiler
                .options
                .features
                .flags
                .insert("unrestricted_pointer_parameters".into(), true.into());
            compiler
                .options
                .features
                .flags
                .insert("subgroups".into(), enable_subgroups.into());
            let source = compiler
                .compile_module(&"package::arena_exhaustion".parse().unwrap())
                .unwrap()
                .syntax
                .to_string();
            let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
                label: Some("arena exhaustion readback"),
                source: wgpu::ShaderSource::Wgsl(source.into()),
            });
            let results = device.create_buffer(&wgpu::BufferDescriptor {
                label: Some("three reports and four results"),
                size: 28,
                usage: wgpu::BufferUsages::STORAGE
                    | wgpu::BufferUsages::COPY_SRC
                    | wgpu::BufferUsages::COPY_DST,
                mapped_at_creation: false,
            });
            let readback = device.create_buffer(&wgpu::BufferDescriptor {
                label: Some("arena report readback"),
                size: 28,
                usage: wgpu::BufferUsages::COPY_DST | wgpu::BufferUsages::MAP_READ,
                mapped_at_creation: false,
            });
            // Four workgroups need up to 4 + 8 ordinary words, 9 atomic words,
            // and 2 + 7 custom elements. Shortfalls are maxima, not sums/counts.
            // The second dispatch reuses and clears the same report buffer.
            for (ordinary, atomic, custom, seed, expected) in [
                (7, 3, 5, None, [5, 6, 4, 999, 999, 999, 999]),
                (12, 9, 9, None, [0, 0, 0, 8, 9, 10, 11]),
                // A successful workgroup must not clear another reporter's value.
                (12, 9, 9, Some([13u32, 17, 19]), [13, 17, 19, 8, 9, 10, 11]),
            ] {
                let constants: Vec<_> = [
                    ("nibe_gpu::workgroup::context", "WORKGROUP_SIZE", 8),
                    ("nibe_gpu::workgroup::scratch", "SCRATCH_SIZE", ordinary),
                    (
                        "nibe_gpu::workgroup::scratch",
                        "ATOMIC_SCRATCH_SIZE",
                        atomic,
                    ),
                ]
                .into_iter()
                .map(|(module, name, value)| {
                    (
                        wesl::mangler::EscapeMangler.mangle(&module.parse().unwrap(), name),
                        f64::from(value),
                    )
                })
                .chain([("CUSTOM_CAPACITY".to_owned(), f64::from(custom))])
                .collect();
                let constants: Vec<_> = constants
                    .iter()
                    .map(|(name, value)| (name.as_str(), *value))
                    .collect();
                let pipeline = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
                    label: Some("arena exhaustion retry"),
                    layout: None,
                    module: &shader,
                    entry_point: Some("main"),
                    compilation_options: wgpu::PipelineCompilationOptions {
                        constants: &constants,
                        ..Default::default()
                    },
                    cache: None,
                });
                let bindings = device.create_bind_group(&wgpu::BindGroupDescriptor {
                    label: None,
                    layout: &pipeline.get_bind_group_layout(0),
                    entries: &[wgpu::BindGroupEntry {
                        binding: 0,
                        resource: results.as_entire_binding(),
                    }],
                });
                let mut encoder = device.create_command_encoder(&Default::default());
                if let Some(seed) = seed {
                    let bytes: Vec<_> = seed.into_iter().flat_map(u32::to_le_bytes).collect();
                    queue.write_buffer(&results, 0, &bytes);
                } else {
                    encoder.clear_buffer(&results, 0, None);
                }
                {
                    let mut pass = encoder.begin_compute_pass(&Default::default());
                    pass.set_pipeline(&pipeline);
                    pass.set_bind_group(0, &bindings, &[]);
                    pass.dispatch_workgroups(4, 1, 1);
                }
                encoder.copy_buffer_to_buffer(&results, 0, &readback, 0, 28);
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
                {
                    let bytes = readback.get_mapped_range(..).unwrap();
                    let actual: Vec<_> = bytes
                        .as_chunks::<4>()
                        .0
                        .iter()
                        .map(|word| u32::from_le_bytes(*word))
                        .collect();
                    assert_eq!(actual, expected, "subgroups={enable_subgroups}");
                }
                readback.unmap();
            }
        }
    });
}

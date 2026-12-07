use std::{collections::BTreeSet, path::Path, sync::mpsc};
use wesl::resolver::{FileResolver, Router};

const BITS: u32 = 100;
const INVOCATIONS: u32 = 256;
const NONE: u32 = u32::MAX;
const WORD_COUNT: usize = 12;
const RESULT_WORDS: usize = 3 + INVOCATIONS as usize;

/// Compiles `tests/shaders/bitset_storage.wesl` with pointer parameters enabled.
fn shader_source() -> String {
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
        .compile_module(&"package::bitset_storage".parse().unwrap())
        .unwrap()
        .syntax
        .to_string()
}

/// Copies `buffer` back to the host as `u32` words.
fn read_words(device: &wgpu::Device, queue: &wgpu::Queue, buffer: &wgpu::Buffer) -> Vec<u32> {
    let readback = device.create_buffer(&wgpu::BufferDescriptor {
        label: Some("bitset readback"),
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

#[test]
fn storage_bitset_links_without_workgroup_memory() {
    let source = shader_source();
    assert!(!source.contains("var<workgroup>"), "{source}");
    assert!(!source.contains("ATOMIC_SCRATCH_SIZE"), "{source}");
}

#[test]
fn storage_bitset_gives_each_bit_to_one_invocation_across_workgroups() {
    pollster::block_on(async {
        let instance =
            wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle_from_env());
        let adapter = instance.request_adapter(&Default::default()).await.unwrap();
        let (device, queue) = adapter.request_device(&Default::default()).await.unwrap();
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("storage bitset"),
            source: wgpu::ShaderSource::Wgsl(shader_source().into()),
        });

        // Word 0 is a guard of ones; every other word starts at zero.
        let words = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("bitset words"),
            size: (WORD_COUNT * 4) as u64,
            usage: wgpu::BufferUsages::STORAGE
                | wgpu::BufferUsages::COPY_SRC
                | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });
        let mut initial = [0u32; WORD_COUNT];
        initial[0] = u32::MAX;
        let bytes: Vec<_> = initial.into_iter().flat_map(u32::to_le_bytes).collect();
        queue.write_buffer(&words, 0, &bytes);
        let results = device.create_buffer(&wgpu::BufferDescriptor {
            label: Some("bitset results"),
            size: (RESULT_WORDS * 4) as u64,
            usage: wgpu::BufferUsages::STORAGE
                | wgpu::BufferUsages::COPY_SRC
                | wgpu::BufferUsages::COPY_DST,
            mapped_at_creation: false,
        });

        // Run claim, then release, as two dispatches.
        let mut encoder = device.create_command_encoder(&Default::default());
        encoder.clear_buffer(&results, 0, None);
        for entry_point in ["claim", "release"] {
            let pipeline = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
                label: Some(entry_point),
                layout: None,
                module: &shader,
                entry_point: Some(entry_point),
                compilation_options: Default::default(),
                cache: None,
            });
            let layout = pipeline.get_bind_group_layout(0);
            let bindings = device.create_bind_group(&wgpu::BindGroupDescriptor {
                label: None,
                layout: &layout,
                entries: &[
                    wgpu::BindGroupEntry {
                        binding: 0,
                        resource: words.as_entire_binding(),
                    },
                    wgpu::BindGroupEntry {
                        binding: 1,
                        resource: results.as_entire_binding(),
                    },
                ],
            });
            let mut pass = encoder.begin_compute_pass(&Default::default());
            pass.set_pipeline(&pipeline);
            pass.set_bind_group(0, &bindings, &[]);
            pass.dispatch_workgroups(INVOCATIONS / 64, 1, 1);
        }
        queue.submit([encoder.finish()]);

        let words = read_words(&device, &queue, &words);
        let results = read_words(&device, &queue, &results);
        let (set_winners, clear_winners, from_zero_winners) = (results[0], results[1], results[2]);
        let claimed = &results[3..];

        // Exactly BITS invocations won, each a different bit below BITS.
        let won: Vec<(usize, u32)> = claimed
            .iter()
            .copied()
            .enumerate()
            .filter(|&(_, bit)| bit != NONE)
            .collect();
        assert_eq!(won.len(), BITS as usize, "claims: {claimed:?}");
        let distinct: BTreeSet<u32> = won.iter().map(|&(_, bit)| bit).collect();
        assert_eq!(distinct.len(), BITS as usize);
        assert!(distinct.iter().all(|&bit| bit < BITS));

        // The bitset is full, its unused bits are clear, and the guards are
        // unchanged.
        assert_eq!(
            words[0..6],
            [u32::MAX, u32::MAX, u32::MAX, u32::MAX, 0xf, 0]
        );

        // One invocation set and one cleared the shared bit.
        assert_eq!((set_winners, clear_winners, words[6]), (1, 1, 0));

        // Claims from bit 0 filled the second bitset exactly, without
        // touching its unused bits or the guard after it.
        assert_eq!(from_zero_winners, BITS);
        assert_eq!(words[7..12], [u32::MAX, u32::MAX, u32::MAX, 0xf, 0]);
    });
}

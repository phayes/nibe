mod common;

use common::{link_fixture, open_device, read_words};
use std::collections::BTreeSet;

const BITS: u32 = 100;
const INVOCATIONS: u32 = 256;
const NONE: u32 = u32::MAX;
const WORD_COUNT: usize = 12;
const RESULT_WORDS: usize = 3 + INVOCATIONS as usize;

#[test]
fn storage_bitset_links_without_workgroup_memory() {
    let source = link_fixture("bitset_storage", false);
    assert!(!source.contains("var<workgroup>"), "{source}");
    assert!(!source.contains("ATOMIC_SCRATCH_SIZE"), "{source}");
}

#[test]
#[ignore = "needs unrestricted_pointer_parameters (gfx-rs/wgpu#5158)"]
fn storage_bitset_gives_each_bit_to_one_invocation_across_workgroups() {
    pollster::block_on(async {
        let (device, queue, _) = open_device().await;
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("storage bitset"),
            source: wgpu::ShaderSource::Wgsl(link_fixture("bitset_storage", false).into()),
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

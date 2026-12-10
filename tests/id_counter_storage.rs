mod common;

use common::{link_fixture, open_device, read_words};
use std::collections::BTreeMap;
use wesl::Mangler;

// Must match `tests/shaders/id_counter_storage.wesl`.
const WORKGROUP_SIZE: usize = 64;
const WORKGROUPS: usize = 96;
const INVOCATIONS: usize = WORKGROUP_SIZE * WORKGROUPS;
const GUARD: u32 = 0x5a5a_5a5a;
const NONE: u32 = u32::MAX;

/// The subgroup settings to link fixtures with: off, and on when the adapter
/// supports subgroups.
fn subgroup_modes() -> Vec<bool> {
    let (_, _, subgroups) = pollster::block_on(open_device());
    if subgroups {
        vec![false, true]
    } else {
        vec![false]
    }
}

/// Runs `main` from the fixture `tests/shaders/<fixture>.wesl` as one dispatch
/// of `workgroups` workgroups of `WORKGROUP_SIZE`, with the pipeline overrides
/// `overrides` and one storage buffer per entry of `buffers`, bound in order
/// from binding 0 and filled with its words. Returns every buffer's words
/// afterwards.
fn dispatch(
    fixture: &str,
    subgroups: bool,
    overrides: &[(&str, u32)],
    buffers: &[&[u32]],
    workgroups: usize,
) -> Vec<Vec<u32>> {
    pollster::block_on(async {
        let (device, queue, _) = open_device().await;
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some(fixture),
            source: wgpu::ShaderSource::Wgsl(link_fixture(fixture, subgroups).into()),
        });
        let buffers: Vec<_> = buffers
            .iter()
            .map(|words| {
                let buffer = device.create_buffer(&wgpu::BufferDescriptor {
                    label: None,
                    size: (words.len() * 4) as u64,
                    usage: wgpu::BufferUsages::STORAGE
                        | wgpu::BufferUsages::COPY_SRC
                        | wgpu::BufferUsages::COPY_DST,
                    mapped_at_creation: false,
                });
                let bytes: Vec<_> = words.iter().copied().flat_map(u32::to_le_bytes).collect();
                queue.write_buffer(&buffer, 0, &bytes);
                buffer
            })
            .collect();

        let workgroup_size_name = wesl::mangler::EscapeMangler
            .mangle(&"workgroup::context".parse().unwrap(), "WORKGROUP_SIZE");
        let mut constants = vec![(workgroup_size_name.as_str(), WORKGROUP_SIZE as f64)];
        constants.extend(
            overrides
                .iter()
                .map(|&(name, value)| (name, f64::from(value))),
        );
        let pipeline = device.create_compute_pipeline(&wgpu::ComputePipelineDescriptor {
            label: Some(fixture),
            layout: None,
            module: &shader,
            entry_point: Some("main"),
            compilation_options: wgpu::PipelineCompilationOptions {
                constants: &constants,
                ..Default::default()
            },
            cache: None,
        });
        let entries: Vec<_> = buffers
            .iter()
            .enumerate()
            .map(|(binding, buffer)| wgpu::BindGroupEntry {
                binding: binding as u32,
                resource: buffer.as_entire_binding(),
            })
            .collect();
        let bindings = device.create_bind_group(&wgpu::BindGroupDescriptor {
            label: None,
            layout: &pipeline.get_bind_group_layout(0),
            entries: &entries,
        });
        let mut encoder = device.create_command_encoder(&Default::default());
        {
            let mut pass = encoder.begin_compute_pass(&Default::default());
            pass.set_pipeline(&pipeline);
            pass.set_bind_group(0, &bindings, &[]);
            pass.dispatch_workgroups(workgroups as u32, 1, 1);
        }
        queue.submit([encoder.finish()]);
        buffers
            .iter()
            .map(|buffer| read_words(&device, &queue, buffer))
            .collect()
    })
}

/// Counter operation assigned to an invocation of `id_counter_storage`.
///
/// Workgroups cycle through exact requests, partial requests, and collective
/// batch requests. The host uses this selection to check each grant against
/// the corresponding operation's rules.
#[derive(Clone, Copy, PartialEq, Debug)]
enum Operation {
    Take,
    TakeUpTo,
    Batch,
}

fn operation(id: usize) -> Operation {
    match (id / WORKGROUP_SIZE) % 3 {
        0 => Operation::Take,
        1 => Operation::TakeUpTo,
        _ => Operation::Batch,
    }
}

/// The number of IDs invocation `id` asks for.
fn requested(id: usize) -> u32 {
    (id % 5) as u32
}

/// The IDs all invocations ask for together.
fn total_requested() -> u32 {
    (0..INVOCATIONS).map(requested).sum()
}

/// Counter buffer contents and each invocation's granted ID range after one
/// dispatch of `id_counter_storage`.
///
/// `words` includes the counter state and surrounding guard words, allowing
/// tests to detect writes outside the counter. `grants[id]` contains that
/// invocation's first ID and grant count, used to check capacity limits and
/// verify that granted ranges do not overlap.
struct Outcome {
    words: Vec<u32>,
    grants: Vec<(u32, u32)>,
}

fn run(capacity: u32, subgroups: bool) -> Outcome {
    let mut buffers = dispatch(
        "id_counter_storage",
        subgroups,
        &[("CAPACITY", capacity)],
        &[&[GUARD, 0, 0, GUARD], &vec![GUARD; 2 * INVOCATIONS]],
        WORKGROUPS,
    );
    let grants = buffers[1]
        .as_chunks::<2>()
        .0
        .iter()
        .map(|&[first, count]| (first, count))
        .collect();
    Outcome {
        words: buffers.swap_remove(0),
        grants,
    }
}

/// Checks what holds at any capacity, and returns the IDs left unused.
fn check_invariants(capacity: u32, outcome: &Outcome) -> u32 {
    let next = outcome.words[1];
    let refused = outcome.words[2];
    assert_eq!((outcome.words[0], outcome.words[3]), (GUARD, GUARD));
    assert!(next <= capacity, "next {next} passed capacity {capacity}");
    let room = capacity - next;

    // Each grant has the shape its operation promises.
    let mut expected_refused = 0u32;
    for (id, &(first, granted)) in outcome.grants.iter().enumerate() {
        let asked = requested(id);
        assert!(granted <= asked, "invocation {id} got {granted} of {asked}");
        assert_eq!(
            first == NONE,
            granted == 0,
            "invocation {id}: {first} {granted}"
        );
        if operation(id) != Operation::TakeUpTo {
            assert!(
                granted == 0 || granted == asked,
                "invocation {id}: partial grant"
            );
        }
        expected_refused += asked - granted;
    }
    assert_eq!(refused, expected_refused);

    // A batch is all or nothing for its whole workgroup.
    for group in (2..WORKGROUPS).step_by(3) {
        let ids = group * WORKGROUP_SIZE..(group + 1) * WORKGROUP_SIZE;
        let asking: Vec<_> = ids.filter(|&id| requested(id) != 0).collect();
        let admitted = asking
            .iter()
            .filter(|&&id| outcome.grants[id].0 != NONE)
            .count();
        assert!(
            admitted == 0 || admitted == asking.len(),
            "workgroup {group}: {admitted} of {} admitted",
            asking.len()
        );
    }

    // The grants are disjoint and cover `0` up to `next` with no gaps.
    let mut ranges: Vec<_> = outcome
        .grants
        .iter()
        .filter(|&&(_, granted)| granted != 0)
        .map(|&(first, granted)| (first, first + granted))
        .collect();
    ranges.sort();
    let mut end = 0;
    for (start, stop) in ranges {
        assert_eq!(
            start, end,
            "IDs {end}..{start} were not handed out exactly once"
        );
        end = stop;
    }
    assert_eq!(end, next);

    // Room only shrinks, so a refused take asked for more than was left at
    // the end, and a partial or refused `take_up_to` saw no room left.
    for (id, &(_, granted)) in outcome.grants.iter().enumerate() {
        let asked = requested(id);
        if granted < asked {
            match operation(id) {
                Operation::TakeUpTo => assert_eq!(room, 0, "invocation {id}"),
                Operation::Take => assert!(asked > room, "invocation {id} asked {asked}"),
                Operation::Batch => {}
            }
        }
    }
    room
}

#[test]
#[ignore = "needs unrestricted_pointer_parameters (gfx-rs/wgpu#5158)"]
fn storage_id_counter_with_room_grants_every_request() {
    for subgroups in subgroup_modes() {
        let total = total_requested();
        let outcome = run(total + 10, subgroups);
        assert_eq!(check_invariants(total + 10, &outcome), 10);
        assert_eq!(outcome.words[2], 0);
    }
}

#[test]
#[ignore = "needs unrestricted_pointer_parameters (gfx-rs/wgpu#5158)"]
fn storage_id_counter_runs_out_across_workgroups() {
    for subgroups in subgroup_modes() {
        let capacity = total_requested() / 2 + 3;
        let outcome = run(capacity, subgroups);
        check_invariants(capacity, &outcome);
        assert!(outcome.words[2] >= total_requested() - capacity);
    }
}

/// Counts each value of `values`.
fn tally(values: impl IntoIterator<Item = u32>) -> BTreeMap<u32, usize> {
    let mut counts = BTreeMap::new();
    for value in values {
        *counts.entry(value).or_default() += 1;
    }
    counts
}

#[test]
#[ignore = "needs unrestricted_pointer_parameters (gfx-rs/wgpu#5158)"]
fn module_example_compacts_nonzero_values() {
    // Every third value is zero; `output` has room for exactly the rest.
    let input: Vec<u32> = (0..1000u32)
        .map(|i| if i % 3 == 0 { 0 } else { i * 7 })
        .collect();
    let kept: Vec<u32> = input.iter().copied().filter(|&v| v != 0).collect();
    for subgroups in subgroup_modes() {
        let buffers = dispatch(
            "id_counter_compaction",
            subgroups,
            &[],
            &[&input, &vec![0; kept.len()], &[0, 0]],
            input.len().div_ceil(WORKGROUP_SIZE),
        );
        assert_eq!(buffers[2], vec![kept.len() as u32, 0]);
        assert_eq!(
            tally(buffers[1].iter().copied()),
            tally(kept.iter().copied())
        );
    }
}

#[test]
#[ignore = "needs unrestricted_pointer_parameters (gfx-rs/wgpu#5158)"]
fn module_example_reports_a_short_output() {
    // Room for 100 of the 1000 values. Fifteen workgroups bring 64 values and
    // the last brings 40, so whichever arrives first is admitted whole and
    // every other is refused whole.
    let input: Vec<u32> = (1..=1000).collect();
    for subgroups in subgroup_modes() {
        let buffers = dispatch(
            "id_counter_compaction",
            subgroups,
            &[],
            &[&input, &vec![0; 100], &[0, 0]],
            input.len().div_ceil(WORKGROUP_SIZE),
        );
        let [next, refused] = buffers[2][..] else {
            panic!("two counter words")
        };
        assert!(next == 64 || next == 40, "next {next}");
        assert_eq!(next + refused, 1000);
        let copied: Vec<u32> = buffers[1][..next as usize].to_vec();
        assert!(copied.iter().all(|&v| (1..=1000).contains(&v)));
        assert_eq!(tally(copied.iter().copied()).len(), next as usize);
    }
}

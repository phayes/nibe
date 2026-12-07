use std::{
    collections::{BTreeMap, BTreeSet},
    path::Path,
    sync::mpsc,
};
use wesl::resolver::{FileResolver, Router};

// Must match `tests/shaders/hash_map_storage.wesl`.
const OFFSET: usize = 4;
const CAPACITY: usize = 256;
const TABLE_WORDS: usize = OFFSET + 2 * CAPACITY + 4;
const OLD_KEYS: usize = 100;
const NEW_KEYS: usize = 50;
const INVOCATIONS: usize = 256;
const RESULT_WORDS: usize = 1580;
const INSERT_ENTRY: usize = 0;
const INSERT_STATUS: usize = 256;
const NEW_COUNT: usize = 512;
const ERASE_WINNERS: usize = 612;
const ERASE_WINNER: usize = 712;
const ERASE_RESULT: usize = 812;
const EXCLUSIVE_ENTRY: usize = 1068;
const EXCLUSIVE_STATUS: usize = 1324;
const NEW_KEY_HASH: usize = 0;

const EMPTY: u32 = u32::MAX;
const ERASED: u32 = u32::MAX - 1;
const MISSING: u32 = u32::MAX;
const GUARD: u32 = 0x5a5a_5a5a;
const NEW: u32 = 0;
const PRESENT: u32 = 1;

/// Chris Wellons' `lowbias32`, written out on the host so the test doesn't
/// depend on the shader's hash.
fn lowbias32(mut x: u32) -> u32 {
    x ^= x >> 16;
    x = x.wrapping_mul(0x7feb_352d);
    x ^= x >> 15;
    x = x.wrapping_mul(0x846c_a68b);
    x ^= x >> 16;
    x
}

/// The entry where a key's search starts.
fn home(key: u32) -> usize {
    lowbias32(key) as usize & (CAPACITY - 1)
}

/// The buffer index of entry `slot`'s key word.
fn key_word(slot: usize) -> usize {
    OFFSET + 2 * slot
}

/// The entry of `key` found by linear probing over `words` from entry
/// `start`, or `None`.
fn host_find(words: &[u32], key: u32, start: usize) -> Option<usize> {
    (0..CAPACITY)
        .map(|step| (start + step) % CAPACITY)
        .map(|slot| (slot, words[key_word(slot)]))
        .take_while(|&(_, stored)| stored != EMPTY)
        .find(|&(_, stored)| stored == key)
        .map(|(slot, _)| slot)
}

/// The entries that inserting `keys` one at a time by linear probing fills.
/// Linear probing fills the same entries in any insertion order.
fn occupied_by_sequential_inserts(keys: &[u32]) -> BTreeSet<usize> {
    let mut used = BTreeSet::new();
    for &key in keys {
        let slot = (0..CAPACITY)
            .map(|step| (home(key) + step) % CAPACITY)
            .find(|slot| !used.contains(slot))
            .unwrap();
        used.insert(slot);
    }
    used
}

/// Compiles `tests/shaders/hash_map_storage.wesl` with pointer parameters
/// enabled.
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
        .compile_module(&"package::hash_map_storage".parse().unwrap())
        .unwrap()
        .syntax
        .to_string()
}

/// Copies `buffer` back to the host as `u32` words.
fn read_words(device: &wgpu::Device, queue: &wgpu::Queue, buffer: &wgpu::Buffer) -> Vec<u32> {
    let readback = device.create_buffer(&wgpu::BufferDescriptor {
        label: Some("hash map readback"),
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

fn storage_buffer(device: &wgpu::Device, label: &str, words: usize) -> wgpu::Buffer {
    device.create_buffer(&wgpu::BufferDescriptor {
        label: Some(label),
        size: (words * 4) as u64,
        usage: wgpu::BufferUsages::STORAGE
            | wgpu::BufferUsages::COPY_SRC
            | wgpu::BufferUsages::COPY_DST,
        mapped_at_creation: false,
    })
}

/// Old keys 1 to 100, then new keys 1000000 to 1000049. The shader inserts
/// the new keys with hash `NEW_KEY_HASH`, so their searches start at entry 0.
fn test_keys() -> Vec<u32> {
    (1..=OLD_KEYS as u32)
        .chain((0..NEW_KEYS as u32).map(|j| 1_000_000 + j))
        .collect()
}

/// Runs the three dispatches and returns the table and result words.
fn run(keys: &[u32]) -> (Vec<u32>, Vec<u32>) {
    pollster::block_on(async {
        let instance =
            wgpu::Instance::new(wgpu::InstanceDescriptor::new_without_display_handle_from_env());
        let adapter = instance.request_adapter(&Default::default()).await.unwrap();
        let (device, queue) = adapter.request_device(&Default::default()).await.unwrap();
        let shader = device.create_shader_module(wgpu::ShaderModuleDescriptor {
            label: Some("storage hash map"),
            source: wgpu::ShaderSource::Wgsl(shader_source().into()),
        });

        // Guards around the table; empty keys and zero values inside it.
        let mut initial = vec![GUARD; TABLE_WORDS];
        for slot in 0..CAPACITY {
            initial[key_word(slot)] = EMPTY;
            initial[key_word(slot) + 1] = 0;
        }
        let table = storage_buffer(&device, "hash map table", TABLE_WORDS);
        let bytes: Vec<_> = initial.into_iter().flat_map(u32::to_le_bytes).collect();
        queue.write_buffer(&table, 0, &bytes);
        let key_buffer = storage_buffer(&device, "hash map keys", keys.len());
        let bytes: Vec<_> = keys.iter().copied().flat_map(u32::to_le_bytes).collect();
        queue.write_buffer(&key_buffer, 0, &bytes);
        let results = storage_buffer(&device, "hash map results", RESULT_WORDS);

        // Each entry point is its own dispatch, so each is its own phase.
        let mut encoder = device.create_command_encoder(&Default::default());
        encoder.clear_buffer(&results, 0, None);
        for entry_point in ["insert", "erase", "insert_exclusive"] {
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
                        resource: table.as_entire_binding(),
                    },
                    wgpu::BindGroupEntry {
                        binding: 1,
                        resource: key_buffer.as_entire_binding(),
                    },
                    wgpu::BindGroupEntry {
                        binding: 2,
                        resource: results.as_entire_binding(),
                    },
                ],
            });
            let mut pass = encoder.begin_compute_pass(&Default::default());
            pass.set_pipeline(&pipeline);
            pass.set_bind_group(0, &bindings, &[]);
            pass.dispatch_workgroups((INVOCATIONS / 64) as u32, 1, 1);
        }
        queue.submit([encoder.finish()]);
        (
            read_words(&device, &queue, &table),
            read_words(&device, &queue, &results),
        )
    })
}

#[test]
fn storage_hash_map_races_across_workgroups() {
    let keys = test_keys();
    let (words, results) = run(&keys);
    let old = &keys[..OLD_KEYS];
    let new = &keys[OLD_KEYS..];
    let slot_of = |entry: u32| (entry as usize - OFFSET) / 2;

    // Insert: exactly one `new` per key, and every inserter of a key got the
    // same entry.
    let mut first_slot = BTreeMap::new();
    for id in 0..INVOCATIONS {
        let k = id % OLD_KEYS;
        let status = results[INSERT_STATUS + id];
        assert!(status == NEW || status == PRESENT, "status {status}");
        let slot = slot_of(results[INSERT_ENTRY + id]);
        assert_eq!(*first_slot.entry(k).or_insert(slot), slot, "key {}", old[k]);
    }
    for k in 0..OLD_KEYS {
        assert_eq!(results[NEW_COUNT + k], 1, "new count of key {}", old[k]);
    }

    // The keys filled the same entries as inserting them one at a time, each
    // key its own entry. A key alone at the start of its run of filled
    // entries, with no other key starting there, must sit at its own hash.
    let filled: BTreeSet<usize> = first_slot.values().copied().collect();
    assert_eq!(filled.len(), OLD_KEYS);
    assert_eq!(filled, occupied_by_sequential_inserts(old));
    let mut alone = 0;
    for (k, &key) in old.iter().enumerate() {
        let h = home(key);
        let starts_run = !filled.contains(&((h + CAPACITY - 1) % CAPACITY));
        let shares_home = old.iter().any(|&other| other != key && home(other) == h);
        if starts_run && !shares_home {
            assert_eq!(first_slot[&k], h, "key {key}");
            alone += 1;
        }
    }
    assert!(alone > 10, "only {alone} keys sit alone");

    // Erase: one winner per even key, whose result is the key's entry and
    // whose fill, `id + 1000`, is in the value word. Every other eraser
    // missed.
    for k in (0..OLD_KEYS).step_by(2) {
        assert_eq!(results[ERASE_WINNERS + k], 1, "winners of key {}", old[k]);
        let winner = results[ERASE_WINNER + k] as usize;
        assert_eq!((winner % 50) * 2, k);
        let word = key_word(first_slot[&k]);
        for id in (0..INVOCATIONS).filter(|id| (id % 50) * 2 == k) {
            let expected = if id == winner { word as u32 } else { MISSING };
            assert_eq!(results[ERASE_RESULT + id], expected, "erase by {id}");
        }
        assert_eq!(words[word + 1], winner as u32 + 1000, "key {}", old[k]);
    }

    // Exclusive insert: odd old key `2j + 1` (inserted again by invocation
    // `5j + 1`) is present at its first entry. New key j (invocation `5j`,
    // which spreads them over all four workgroups) is new, in an entry the
    // erase left erased or that was never used.
    let erased_slots: BTreeSet<usize> = (0..OLD_KEYS).step_by(2).map(|k| first_slot[&k]).collect();
    let new_slot = |j: usize| slot_of(results[EXCLUSIVE_ENTRY + 5 * j]);
    for j in 0..NEW_KEYS {
        let id = 5 * j + 1;
        assert_eq!(results[EXCLUSIVE_STATUS + id], PRESENT);
        assert_eq!(
            slot_of(results[EXCLUSIVE_ENTRY + id]),
            first_slot[&(2 * j + 1)]
        );
    }
    // All new keys start at entry 0, and none skips a free entry, so together
    // they take exactly the first 50 entries from entry 0 that were erased or
    // never used after the erase.
    let free_from_start: BTreeSet<usize> = (0..CAPACITY)
        .filter(|slot| erased_slots.contains(slot) || !filled.contains(slot))
        .take(NEW_KEYS)
        .collect();
    let taken: BTreeSet<usize> = (0..NEW_KEYS).map(new_slot).collect();
    assert_eq!(taken, free_from_start);
    assert!(
        taken
            .iter()
            .filter(|slot| erased_slots.contains(slot))
            .count()
            > 10,
        "too few erased entries reused: {taken:?}"
    );
    for (j, &key) in new.iter().enumerate() {
        assert_eq!(results[EXCLUSIVE_STATUS + 5 * j], NEW, "new key {key}");
        let slot = new_slot(j);
        assert_eq!(words[key_word(slot)], key);
        assert!(
            erased_slots.contains(&slot) || !filled.contains(&slot),
            "new key {key} took live entry {slot}"
        );
        // No erased or empty entry was passed on the way.
        let mut at = NEW_KEY_HASH;
        while at != slot {
            let stored = words[key_word(at)];
            assert!(
                stored != EMPTY && stored != ERASED,
                "new key {key} skipped entry {at}"
            );
            at = (at + 1) % CAPACITY;
        }
        // A reused entry keeps its erase fill; a never-used one keeps zero.
        let value = words[key_word(slot) + 1];
        if erased_slots.contains(&slot) {
            assert!(
                (1000..1000 + INVOCATIONS as u32).contains(&value),
                "value {value}"
            );
        } else {
            assert_eq!(value, 0);
        }
    }

    // The final table holds exactly the odd old keys and the new keys, once
    // each, every one found by host-side probing at its own entry; the even
    // old keys are gone. Inserts never wrote value words of untouched
    // entries, and the guards are unchanged.
    let live: Vec<u32> = (0..CAPACITY)
        .map(|slot| words[key_word(slot)])
        .filter(|&key| key != EMPTY && key != ERASED)
        .collect();
    let expected: BTreeSet<u32> = old.iter().skip(1).step_by(2).chain(new).copied().collect();
    assert_eq!(live.len(), expected.len());
    assert_eq!(live.iter().copied().collect::<BTreeSet<_>>(), expected);
    for k in (1..OLD_KEYS).step_by(2) {
        assert_eq!(
            host_find(&words, old[k], home(old[k])),
            Some(first_slot[&k]),
            "key {}",
            old[k]
        );
    }
    for (j, &key) in new.iter().enumerate() {
        assert_eq!(
            host_find(&words, key, NEW_KEY_HASH),
            Some(new_slot(j)),
            "new key {key}"
        );
    }
    for k in (0..OLD_KEYS).step_by(2) {
        assert_eq!(
            host_find(&words, old[k], home(old[k])),
            None,
            "erased key {}",
            old[k]
        );
    }
    for k in (1..OLD_KEYS).step_by(2) {
        assert_eq!(words[key_word(first_slot[&k]) + 1], 0);
    }
    assert_eq!(words[..OFFSET], [GUARD; OFFSET]);
    assert_eq!(words[OFFSET + 2 * CAPACITY..], [GUARD; 4]);
}

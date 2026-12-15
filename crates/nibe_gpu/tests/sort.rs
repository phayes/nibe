use nibe_gpu::plan::{Limits, PlanError, SortKey, SortLayout, SortOptions, SortPlan};
use serde::Deserialize;

#[derive(Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
struct Case {
    capacity: u32,
    lanes: u32,
    keys: Vec<[u32; 2]>,
    arena: Option<[u32; 2]>,
    count_at: Option<u32>,
    existing: bool,
    workspace: u64,
    atomic: u32,
    steps: Vec<([u32; 3], Vec<u32>)>,
}

#[test]
fn shared_sort_plans() {
    let cases: Vec<Case> =
        serde_json::from_str(include_str!("../../../tests/plans/sort.json")).unwrap();
    assert_eq!(cases.len(), 3);
    for c in cases {
        let keys: Vec<_> = c
            .keys
            .iter()
            .map(|&[offset, bits]| SortKey { offset, bits })
            .collect();
        let layout = c
            .arena
            .map_or(SortLayout::Separate, |[indices, workspace]| {
                SortLayout::Arena { indices, workspace }
            });
        let plan = SortPlan::new(
            c.capacity,
            c.lanes,
            SortOptions {
                keys: &keys,
                layout,
                count_at: c.count_at,
                existing_indices: c.existing,
                ..Default::default()
            },
        )
        .unwrap();
        assert_eq!(plan.workspace_bytes(), c.workspace);
        assert_eq!(plan.scratch_words(), c.lanes);
        assert_eq!(plan.atomic_scratch_words(), c.atomic);
        assert_eq!(plan.dispatches().len(), c.steps.len());
        let mut bytes = vec![0; c.steps.len() * 256];
        for (i, (grid, words)) in c.steps.iter().enumerate() {
            let step = plan.dispatches()[i];
            assert_eq!(step.workgroups, *grid);
            assert_eq!(step.parameter_offset as usize, 256 * i);
            for (dst, w) in bytes[256 * i..]
                .as_chunks_mut::<4>()
                .0
                .iter_mut()
                .zip(words)
            {
                dst.copy_from_slice(&w.to_le_bytes());
            }
        }
        assert_eq!(plan.parameters(), bytes);
    }
}

#[test]
fn full_width_and_limits() {
    let plan = SortPlan::u32(1025, 256).unwrap();
    assert_eq!(plan.dispatches().len(), 24);
    assert_eq!(plan.parameters()[23 * 256 + 32], 28);
    assert_eq!(plan.workspace_bytes(), 4424);
    let invalid = |options| SortPlan::new(12, 4, options).unwrap_err();
    assert_eq!(
        invalid(SortOptions {
            keys: &[],
            ..Default::default()
        }),
        PlanError::InvalidKeys
    );
    assert_eq!(
        invalid(SortOptions {
            count_at: Some(11),
            ..Default::default()
        }),
        PlanError::Overlap
    );
    assert_eq!(
        invalid(SortOptions {
            layout: SortLayout::Arena {
                indices: 12,
                workspace: 23
            },
            ..Default::default()
        }),
        PlanError::Overlap
    );
    assert_eq!(
        invalid(SortOptions {
            limits: Limits {
                max_groups_per_dimension: 1,
                ..Default::default()
            },
            ..Default::default()
        }),
        PlanError::DispatchSize
    );
    assert_eq!(
        SortPlan::u32(u32::MAX, 1).unwrap_err(),
        PlanError::StorageSize
    );
    assert_eq!(SortPlan::u32(4, 0).unwrap_err(), PlanError::WorkgroupSize);
}

#[test]
fn binding_extent_and_key_errors() {
    let options = SortOptions {
        count_at: Some(123),
        ..Default::default()
    };
    assert_eq!(
        SortPlan::new(100, 64, options)
            .unwrap()
            .index_binding_bytes(),
        496
    );
    let arena = SortPlan::new(
        100,
        64,
        SortOptions {
            layout: SortLayout::Arena {
                indices: 100,
                workspace: 201,
            },
            count_at: Some(200),
            ..Default::default()
        },
    )
    .unwrap();
    assert_eq!(arena.index_binding_bytes(), 1336);
    for bits in [0, 33] {
        let key = SortKey { bits, offset: 0 };
        assert_eq!(
            SortPlan::new(
                1,
                1,
                SortOptions {
                    keys: &[key],
                    ..Default::default()
                }
            )
            .unwrap_err(),
            PlanError::InvalidKeys
        );
    }
    let key = SortKey {
        bits: 32,
        offset: 1024,
    };
    assert_eq!(
        SortPlan::new(
            1,
            1,
            SortOptions {
                keys: &[key; 5],
                ..Default::default()
            }
        )
        .unwrap_err(),
        PlanError::InvalidKeys
    );
    assert_eq!(
        SortPlan::new(
            1,
            1,
            SortOptions {
                keys: &[key],
                limits: Limits {
                    max_storage_binding_bytes: 4096,
                    ..Default::default()
                },
                ..Default::default()
            }
        )
        .unwrap_err(),
        PlanError::StorageSize
    );
}

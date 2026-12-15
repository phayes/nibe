use nibe_gpu::plan::{Limits, PlanError, SegmentSortOptions, SegmentSortPlan, SortKey};

#[test]
fn rows() {
    let options = SegmentSortOptions {
        keys: &[
            SortKey { offset: 0, bits: 2 },
            SortKey { offset: 5, bits: 3 },
        ],
        first: 2,
        limits: Limits {
            max_groups_per_dimension: 2,
            ..Default::default()
        },
        existing_indices: false,
    };
    let p = SegmentSortPlan::new(5, 3, 7, options).unwrap();
    assert_eq!(
        (
            p.index_binding_bytes(),
            p.workspace_bytes(),
            p.scratch_words()
        ),
        (20, 20, 7)
    );
    let records = p
        .dispatches()
        .iter()
        .map(|d| {
            assert_eq!(d.workgroups, [2, 2, 1]);
            let i = d.parameter_offset as usize;
            p.parameters()[i..i + 32]
                .as_chunks::<4>()
                .0
                .iter()
                .map(|w| u32::from_le_bytes(*w))
                .collect::<Vec<_>>()
        })
        .collect::<Vec<_>>();
    assert_eq!(
        records,
        [[5, 3, 2, 5, 3, 1, 0, 0], [5, 3, 2, 0, 2, 0, 0, 0]]
    );
    let existing = SegmentSortPlan::new(
        5,
        3,
        7,
        SegmentSortOptions {
            existing_indices: true,
            ..options
        },
    )
    .unwrap();
    assert_eq!(&existing.parameters()[20..24], &[0; 4]);
    assert_eq!(
        SegmentSortPlan::u32(0, 0, 1).unwrap().index_binding_bytes(),
        4
    );
    assert_eq!(
        SegmentSortPlan::new(
            5,
            3,
            7,
            SegmentSortOptions {
                keys: &[],
                ..options
            }
        )
        .unwrap_err(),
        PlanError::InvalidKeys
    );
    assert_eq!(
        SegmentSortPlan::new(
            5,
            3,
            7,
            SegmentSortOptions {
                first: u32::MAX,
                ..options
            }
        )
        .unwrap_err(),
        PlanError::StorageSize
    );
}

#[test]
fn invalid_rows() {
    for bits in [0, 33] {
        let options = SegmentSortOptions {
            keys: &[SortKey { offset: 0, bits }],
            ..Default::default()
        };
        assert_eq!(
            SegmentSortPlan::new(5, 3, 7, options).unwrap_err(),
            PlanError::InvalidKeys
        );
    }
    assert_eq!(
        SegmentSortPlan::u32(5, 3, 0).unwrap_err(),
        PlanError::WorkgroupSize
    );
    let options = SegmentSortOptions {
        keys: &[SortKey {
            offset: u32::MAX,
            bits: 32,
        }],
        ..Default::default()
    };
    assert_eq!(
        SegmentSortPlan::new(5, 3, 7, options).unwrap_err(),
        PlanError::StorageSize
    );
    let options = SegmentSortOptions {
        limits: Limits {
            max_groups_per_dimension: 1,
            ..Default::default()
        },
        ..Default::default()
    };
    assert_eq!(
        SegmentSortPlan::new(5, 3, 7, options).unwrap_err(),
        PlanError::DispatchSize
    );
}

#[test]
fn packed_rows() {
    for (capacity, rows, lanes, groups) in [
        (0, 255, 64, 255),
        (0, 256, 64, 4),
        (3999, 256, 64, 128),
        (4000, 256, 64, 256),
        (262144, 32768, 64, 8704),
    ] {
        let plan = SegmentSortPlan::u32(capacity, rows, lanes).unwrap();
        assert_eq!(plan.dispatches()[0].workgroups, [groups, 1, 1]);
    }
    let options = SegmentSortOptions {
        keys: &[
            SortKey { offset: 0, bits: 5 },
            SortKey {
                offset: 512,
                bits: 32,
            },
        ],
        limits: Limits {
            max_groups_per_dimension: 4,
            ..Default::default()
        },
        ..Default::default()
    };
    let plan = SegmentSortPlan::new(512, 257, 7, options).unwrap();
    assert_eq!(plan.dispatches().len(), 2);
    for step in plan.dispatches() {
        assert_eq!(step.workgroups, [4, 4, 4]);
    }
    assert_eq!((plan.scratch_words(), plan.workspace_bytes()), (7, 2048));
}

use nibe_gpu::plan::{Limits, PlanError, Reduction, SegmentOptions, SegmentPlan, SegmentScan};

#[test]
fn embedded_rows() {
    let options = SegmentOptions {
        first: 1,
        limits: Limits {
            max_groups_per_dimension: 2,
            ..Limits::default()
        },
    };
    let p = SegmentPlan::reduce_with(11, 3, 7, Reduction::ArgMin, options).unwrap();
    assert_eq!(p.dispatches()[0].workgroups, [2, 2, 1]);
    assert_eq!(
        &p.parameters()[..16],
        &[11, 0, 0, 0, 3, 0, 0, 0, 1, 0, 0, 0, 4, 0, 0, 0]
    );
    assert_eq!((p.workspace_bytes(), p.scratch_words()), (24, 14));
    assert_eq!(
        SegmentPlan::reduce(0, 0, 1, Reduction::Sum)
            .unwrap()
            .workspace_bytes(),
        4
    );
    assert_eq!(
        SegmentPlan::reduce_with(0, 9, 1, Reduction::Min, options).unwrap_err(),
        PlanError::DispatchSize
    );
    assert_eq!(
        SegmentPlan::reduce_with(
            0,
            1,
            1,
            Reduction::Min,
            SegmentOptions {
                first: u32::MAX,
                ..options
            }
        )
        .unwrap_err(),
        PlanError::StorageSize
    );
}

#[test]
fn prefixes() {
    let p = SegmentPlan::scan(8, 3, 7, SegmentScan::ExclusiveMax).unwrap();
    assert_eq!(p.dispatches()[0].workgroups, [3, 1, 1]);
    assert_eq!(
        &p.parameters()[..16],
        &[8, 0, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0, 5, 0, 0, 0]
    );
    assert_eq!((p.workspace_bytes(), p.scratch_words()), (32, 7));
    let empty = SegmentPlan::scan_with(
        0,
        3,
        7,
        SegmentScan::InclusiveMin,
        SegmentOptions {
            first: 2,
            ..SegmentOptions::default()
        },
    )
    .unwrap();
    assert_eq!(empty.workspace_bytes(), 4);
    assert_eq!(
        &empty.parameters()[..16],
        &[0, 0, 0, 0, 3, 0, 0, 0, 2, 0, 0, 0, 1, 0, 0, 0]
    );
}

#[test]
fn packed_dispatches() {
    for (capacity, rows, lanes, groups) in [
        (0, 255, 64, 255),
        (0, 256, 64, 4),
        (8191, 256, 64, 256),
        (7936, 256, 64, 128),
        (7999, 256, 64, 128),
        (8000, 256, 64, 256),
        (1025, 257, 7, 53),
        (1, 256, 1, 256),
        (262144, 32768, 64, 4608),
    ] {
        let a = SegmentPlan::reduce(capacity, rows, lanes, Reduction::ArgMax).unwrap();
        let b = SegmentPlan::scan(capacity, rows, lanes, SegmentScan::ExclusiveSum).unwrap();
        for p in [a, b] {
            assert_eq!(p.dispatches()[0].workgroups, [groups, 1, 1]);
        }
    }
    let options = SegmentOptions {
        first: 3,
        limits: Limits {
            max_groups_per_dimension: 4,
            ..Default::default()
        },
    };
    let p = SegmentPlan::scan_with(1025, 257, 7, SegmentScan::InclusiveSum, options).unwrap();
    assert_eq!(p.dispatches()[0].workgroups, [4, 4, 4]);
    assert_eq!((p.workspace_bytes(), p.scratch_words()), (4100, 7));
    assert_eq!(
        &p.parameters()[..16],
        &[1, 4, 0, 0, 1, 1, 0, 0, 3, 0, 0, 0, 0, 0, 0, 0]
    );
}

use nibe_plan::{Element, Layout, Limits, PlanError, ScanPlan};

fn records(p: &ScanPlan) -> Vec<[u32; 4]> {
    p.dispatches()
        .iter()
        .enumerate()
        .map(|(i, d)| {
            assert_eq!(d.parameter_offset as usize, i * 256);
            let at = i * 256;
            std::array::from_fn(|j| {
                u32::from_le_bytes(
                    p.parameters()[at + j * 4..at + j * 4 + 4]
                        .try_into()
                        .unwrap(),
                )
            })
        })
        .collect()
}

#[test]
fn hierarchy_and_total() {
    let plan = ScanPlan::u32(1_000_000, 256).unwrap();
    assert_eq!(
        records(&plan),
        [[1_000_000, 0, 1, 0], [489, 1, 0, 5], [1_000_000, 0, 1, 2]]
    );
    assert_eq!(
        plan.dispatches()
            .iter()
            .map(|s| s.workgroups)
            .collect::<Vec<_>>(),
        [[489, 1, 1], [1, 1, 1], [489, 1, 1]]
    );
    assert_eq!(plan.workspace_bytes(), 1960);
    assert_eq!(
        records(&ScanPlan::u32(2048, 256).unwrap()),
        [[2048, 0, 0, 1]]
    );
    assert_eq!(
        records(&ScanPlan::u32(2049, 256).unwrap()),
        [[2049, 0, 1, 0], [2, 1, 0, 5], [2049, 0, 1, 2]]
    );
    assert_eq!(ScanPlan::vec2u(0, 7).unwrap().workspace_bytes(), 8);
    assert_eq!(records(&ScanPlan::u32(0, 7).unwrap()), [[0, 0, 0, 1]]);
    assert_eq!(records(&ScanPlan::u32(7, 7).unwrap()), [[7, 0, 0, 1]]);
}

#[test]
fn arena_and_grid() {
    let plan = |n, data, workspace| {
        ScanPlan::new(
            n,
            1,
            Element::Vec2u,
            Layout::Arena { data, workspace },
            Limits {
                max_groups_per_dimension: 2,
                max_storage_binding_bytes: 1024,
                ..Limits::default()
            },
        )
    };
    let p = plan(33, 9, 3).unwrap();
    assert_eq!(p.workspace_bytes(), 48);
    assert_eq!(p.dispatches()[0].workgroups, [2, 2, 2]);
    assert_eq!(records(&p), [[33, 9, 4, 0], [5, 4, 3, 5], [33, 9, 4, 2]]);
    assert_eq!(plan(33, 8, 3).unwrap_err(), PlanError::Overlap);
    assert_eq!(plan(33, 96, 0).unwrap_err(), PlanError::StorageSize);
    assert_eq!(plan(65, 0, 70).unwrap_err(), PlanError::DispatchSize);
    assert_eq!(plan(1, u32::MAX, 0).unwrap_err(), PlanError::StorageSize);
    assert_eq!(
        plan(9, 0, u32::MAX - 1).unwrap_err(),
        PlanError::StorageSize
    );
    for w in [0, 257] {
        assert_eq!(ScanPlan::u32(1, w).unwrap_err(), PlanError::WorkgroupSize);
    }
}

#[test]
fn three_levels() {
    let p = ScanPlan::u32(577, 3).unwrap();
    assert_eq!(p.workspace_bytes(), 112);
    assert_eq!(
        records(&p),
        [
            [577, 0, 1, 0],
            [25, 1, 26, 4],
            [2, 26, 0, 5],
            [25, 1, 26, 6],
            [577, 0, 1, 2],
        ]
    );
}

#[test]
fn large_grid_and_block_sizes() {
    let plan = ScanPlan::u32(8 * 65535 + 1, 1).unwrap();
    assert_eq!(plan.dispatches()[0].workgroups, [65535, 2, 1]);
    let lanes = 1 << 29;
    let plan = ScanPlan::new(
        17,
        lanes,
        Element::U32,
        Layout::Separate,
        Limits {
            max_lanes: lanes,
            ..Limits::default()
        },
    )
    .unwrap();
    assert_eq!(records(&plan), [[17, 0, 0, 1]]);
}

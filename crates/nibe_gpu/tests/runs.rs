use nibe_gpu::plan::{PlanError, RunLengthOptions, RunLengthPlan};
#[test]
fn indexed_runs_and_limits() {
    let plan = RunLengthPlan::new(
        8,
        2,
        RunLengthOptions {
            indexed: true,
            columns: 2,
            ..Default::default()
        },
    )
    .unwrap();
    assert_eq!(
        (plan.offsets, plan.unique, plan.lengths, plan.ids),
        (10, Some(19), Some(35), Some(1))
    );
    assert_eq!(plan.workspace_bytes(), 172);
    assert_eq!(plan.dispatches().len(), 4);
    for (i, phase) in [1, 0, 2, 3].into_iter().enumerate() {
        let row = plan.parameters()[256 * i..256 * i + 48]
            .as_chunks::<4>()
            .0
            .iter()
            .map(|x| u32::from_le_bytes(*x))
            .collect::<Vec<_>>();
        let expected = if phase == 0 {
            [8, 1, 9, 1, 0, 0, 0, 0, 0, 0, 0, 0]
        } else {
            [0, 0, 0, 0, 8, 2, 1, phase, 10, 19, 35, 1]
        };
        assert_eq!(row, expected);
        assert_eq!(
            plan.dispatches()[i].workgroups,
            [if phase == 0 { 1 } else { 4 }, 1, 1]
        );
    }
    let p = RunLengthPlan::unique(9, 1).unwrap();
    assert_eq!(
        (p.offsets, p.unique, p.lengths, p.ids, p.dispatches().len()),
        (13, Some(23), None, None, 5)
    );
    assert_eq!(RunLengthPlan::u32(0, 1).unwrap().workspace_bytes(), 12);
    assert!(matches!(
        RunLengthPlan::new(
            1,
            1,
            RunLengthOptions {
                columns: 5,
                ..Default::default()
            }
        ),
        Err(PlanError::InvalidKeys)
    ));
    assert!(matches!(
        RunLengthPlan::u32(u32::MAX, 64),
        Err(PlanError::StorageSize)
    ));
}

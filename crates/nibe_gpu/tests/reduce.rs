use nibe_gpu::plan::{Limits, PlanError, ReducePlan, Reduction};
#[test]
fn tree() {
    let p = ReducePlan::new(65, 1, Reduction::ArgMax).unwrap();
    assert_eq!(p.workspace_bytes(), 96);
    assert_eq!(p.dispatches().len(), 3);
    for (i, expected) in [[65, 0, 2, 5], [9, 2, 20, 5], [2, 20, 0, 5]]
        .iter()
        .enumerate()
    {
        let row = p.parameters()[i * 256..i * 256 + 16]
            .as_chunks::<4>()
            .0
            .iter()
            .map(|x| u32::from_le_bytes(*x))
            .collect::<Vec<_>>();
        assert_eq!(row, *expected);
        assert_eq!(
            p.dispatches()[i].workgroups,
            [[9, 1, 1], [2, 1, 1], [1, 1, 1]][i]
        );
    }
    assert_eq!(
        ReducePlan::new(0, 32, Reduction::Min)
            .unwrap()
            .workspace_bytes(),
        8
    );
    assert!(matches!(
        ReducePlan::new(0, 0, Reduction::Max),
        Err(PlanError::WorkgroupSize)
    ));
    assert!(matches!(
        ReducePlan::with_limits(
            1,
            1,
            Reduction::Sum,
            Limits {
                max_storage_binding_bytes: 4,
                ..Default::default()
            }
        ),
        Err(PlanError::StorageSize)
    ));
}

use nibe_gpu::plan::{Limits, PlanError, ReduceByKeyOptions, ReduceByKeyPlan, Reduction};

#[test]
fn composite_keys() {
    let p = ReduceByKeyPlan::with_options(
        6,
        4,
        Reduction::ArgMax,
        ReduceByKeyOptions {
            columns: 2,
            indexed: true,
            ..Default::default()
        },
    )
    .unwrap();
    assert_eq!(
        (
            p.offsets,
            p.unique,
            p.results,
            p.workspace_bytes(),
            p.scratch_words()
        ),
        (8, 15, 27, 156, 8)
    );
    assert_eq!(
        p.dispatches()
            .iter()
            .map(|d| d.workgroups[0])
            .collect::<Vec<_>>(),
        [2, 1, 2, 2]
    );
    let words = p.parameters()[768..832]
        .as_chunks::<4>()
        .0
        .iter()
        .map(|b| u32::from_le_bytes(*b))
        .collect::<Vec<_>>();
    assert_eq!(words, [0, 0, 0, 0, 6, 2, 1, 0, 8, 15, 0, 0, 27, 5, 2, 1]);
    assert_eq!(
        ReduceByKeyPlan::new(0, 7, Reduction::Sum)
            .unwrap()
            .workspace_bytes(),
        12
    );
    assert_eq!(
        ReduceByKeyPlan::with_options(
            6,
            4,
            Reduction::Sum,
            ReduceByKeyOptions {
                limits: Limits {
                    max_storage_binding_bytes: 128,
                    ..Default::default()
                },
                ..Default::default()
            }
        )
        .unwrap_err(),
        PlanError::StorageSize
    );
}

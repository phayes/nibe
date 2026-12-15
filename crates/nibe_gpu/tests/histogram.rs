use nibe_gpu::plan::{HistogramPlan, PlanError};

#[test]
fn ranges() {
    let p = HistogramPlan::new(17, 9, 1).unwrap();
    assert_eq!(
        (p.counts_bytes(), p.workspace_bytes(), p.scratch_words()),
        (36, 48, 1)
    );
    let steps: Vec<_> = p.dispatches().iter().map(|d| d.workgroups[0]).collect();
    assert_eq!(steps, [9, 3, 9, 2, 1, 2]);
    assert_eq!(
        &p.parameters()[272..288],
        &[17, 0, 0, 0, 9, 0, 0, 0, 2, 0, 0, 0, 0, 0, 0, 0]
    );
    assert_eq!(
        &p.parameters()[1024..1040],
        &[2, 0, 0, 0, 10, 0, 0, 0, 9, 0, 0, 0, 5, 0, 0, 0]
    );
    let p = HistogramPlan::new(0, 0, 64).unwrap();
    assert_eq!((p.counts_bytes(), p.workspace_bytes()), (4, 4));
    assert_eq!(
        HistogramPlan::new(0, u32::MAX, 1).unwrap_err(),
        PlanError::StorageSize
    );
}

#[test]
fn local_counters() {
    let p = HistogramPlan::new(12, 4, 64).unwrap();
    assert_eq!(
        &p.parameters()[272..288],
        &[12, 0, 0, 0, 4, 0, 0, 0, 2, 0, 0, 0, 1, 0, 0, 0]
    );
    assert_eq!(p.atomic_scratch_words(), 4);
    assert_eq!(
        HistogramPlan::new(17, 8, 1).unwrap().atomic_scratch_words(),
        8
    );
    assert_eq!(
        HistogramPlan::new(17, 9, 1).unwrap().atomic_scratch_words(),
        0
    );
}

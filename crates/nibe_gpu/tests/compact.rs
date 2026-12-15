use nibe_gpu::plan::{CompactLayout, CompactOptions, CompactPlan, Limits, PlanError};
use serde::Deserialize;

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Case {
    count: u32,
    lanes: u32,
    partition: bool,
    arena: Option<[u32; 3]>,
    consumer: Option<u32>,
    limit: Option<u32>,
    workspace: u64,
    #[serde(rename = "countOffset")]
    count_offset: u64,
    indirect: u64,
    steps: Vec<([u32; 3], Vec<u32>)>,
}

#[test]
fn shared_compaction_plans() {
    let cases: Vec<Case> =
        serde_json::from_str(include_str!("../../../tests/plans/compact.json")).unwrap();
    assert_eq!(cases.len(), 3);
    for c in cases {
        let layout = c
            .arena
            .map_or(CompactLayout::Separate, |[flags, indices, workspace]| {
                CompactLayout::Arena {
                    flags,
                    indices,
                    workspace,
                }
            });
        let limits = Limits {
            max_groups_per_dimension: c.limit.unwrap_or(65535),
            ..Default::default()
        };
        let p = CompactPlan::new(
            c.count,
            c.lanes,
            CompactOptions {
                partition: c.partition,
                consumer_lanes: c.consumer,
                layout,
                limits,
            },
        )
        .unwrap();
        assert_eq!(p.workspace_bytes(), c.workspace);
        assert_eq!(p.indirect_offset(), c.indirect);
        assert_eq!(p.count_offset(), c.count_offset);
        assert_eq!(p.dispatches().len(), c.steps.len());
        let mut bytes = vec![0; c.steps.len() * 256];
        for (i, (grid, words)) in c.steps.iter().enumerate() {
            let step = p.dispatches()[i];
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
        assert_eq!(p.parameters(), bytes);
    }
}

#[test]
fn single_block_and_errors() {
    let p = CompactPlan::partition(7, 7).unwrap();
    assert_eq!(p.parameters()[36], 3);
    assert_eq!(p.scratch_words(), 7);
    assert_eq!(p.workspace_bytes(), 16);
    let error = |o| CompactPlan::new(9, 16, o).unwrap_err();
    assert_eq!(
        error(CompactOptions {
            consumer_lanes: Some(1),
            limits: Limits {
                max_groups_per_dimension: 2,
                ..Default::default()
            },
            ..Default::default()
        }),
        PlanError::DispatchSize
    );
    assert_eq!(
        error(CompactOptions {
            consumer_lanes: Some(0),
            ..Default::default()
        }),
        PlanError::WorkgroupSize
    );
    for workspace in [1, 17] {
        assert_eq!(
            error(CompactOptions {
                layout: CompactLayout::Arena {
                    flags: 0,
                    indices: 9,
                    workspace
                },
                ..Default::default()
            }),
            PlanError::Overlap
        );
    }
    assert_eq!(
        error(CompactOptions {
            layout: CompactLayout::Arena {
                flags: 9,
                indices: 0,
                workspace: u32::MAX - 3
            },
            ..Default::default()
        }),
        PlanError::StorageSize
    );
}

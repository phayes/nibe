//! Hand-computed schedules shared with the TypeScript package.
use nibe_gpu::plan::{Element, Layout, Limits, PlanError, ScanPlan};
use serde::Deserialize;

#[derive(Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
struct Case {
    name: String,
    count: u32,
    lanes: u32,
    element: Option<String>,
    layout: Option<Arena>,
    #[serde(default)]
    limits: DeviceLimits,
    error: Option<String>,
    workspace_bytes: Option<u64>,
    scratch_words: Option<u32>,
    steps: Option<Vec<Step>>,
}

#[derive(Deserialize)]
struct Arena {
    data: u32,
    workspace: u32,
}

#[derive(Default, Deserialize)]
#[serde(rename_all = "camelCase", deny_unknown_fields)]
struct DeviceLimits {
    max_compute_workgroup_size_x: Option<u32>,
    max_compute_invocations_per_workgroup: Option<u32>,
    max_compute_workgroups_per_dimension: Option<u32>,
    max_storage_buffer_binding_size: Option<u64>,
}

#[derive(Deserialize)]
struct Step {
    grid: [u32; 3],
    record: [u32; 4],
}

#[test]
fn shared_scan_plans() {
    let cases: Vec<Case> =
        serde_json::from_str(include_str!("../../../tests/plans/scan.json")).unwrap();
    assert!(!cases.is_empty());
    for case in cases {
        let name = case.name;
        let element = match case.element.as_deref().unwrap_or("u32") {
            "u32" => Element::U32,
            "vec2u" => Element::Vec2u,
            other => panic!("unknown element {other}"),
        };
        let layout = match case.layout {
            Some(Arena { data, workspace }) => Layout::Arena { data, workspace },
            None => Layout::Separate,
        };
        let mut limits = Limits::default();
        let device = case.limits;
        limits.max_lanes = device
            .max_compute_workgroup_size_x
            .unwrap_or(limits.max_lanes)
            .min(
                device
                    .max_compute_invocations_per_workgroup
                    .unwrap_or(limits.max_lanes),
            );
        if let Some(max) = device.max_compute_workgroups_per_dimension {
            limits.max_groups_per_dimension = max;
        }
        if let Some(max) = device.max_storage_buffer_binding_size {
            limits.max_storage_binding_bytes = max;
        }
        let result = ScanPlan::new(case.count, case.lanes, element, layout, limits);
        if let Some(error) = case.error {
            let expected = match error.as_str() {
                "workgroup-size" => PlanError::WorkgroupSize,
                "storage-size" => PlanError::StorageSize,
                "dispatch-size" => PlanError::DispatchSize,
                "overlap" => PlanError::Overlap,
                _ => panic!("unknown error {error}"),
            };
            assert_eq!(result.unwrap_err(), expected, "{name}");
            continue;
        }
        let plan = result.unwrap();
        assert_eq!(
            plan.workspace_bytes(),
            case.workspace_bytes.unwrap(),
            "{name}"
        );
        assert_eq!(plan.scratch_words(), case.scratch_words.unwrap(), "{name}");
        let steps = case.steps.unwrap();
        assert_eq!(plan.dispatches().len(), steps.len(), "{name}");
        let mut expected = vec![0; steps.len() * 256];
        for (i, step) in steps.iter().enumerate() {
            let dispatch = plan.dispatches()[i];
            assert_eq!(dispatch.workgroups, step.grid, "{name}");
            assert_eq!(dispatch.parameter_offset as usize, i * 256, "{name}");
            for (j, word) in step.record.iter().enumerate() {
                let at = i * 256 + j * 4;
                expected[at..at + 4].copy_from_slice(&word.to_le_bytes());
            }
        }
        assert_eq!(plan.parameters(), expected, "{name}");
    }
}

#[test]
fn separate_pair_scan() {
    let plan = ScanPlan::vec2u(257, 32).unwrap();
    assert_eq!(plan.workspace_bytes(), 24);
    assert_eq!(plan.scratch_words(), 128);
    assert_eq!(plan.layout(), Layout::Separate);
    assert_eq!(plan.element(), Element::Vec2u);
    assert_eq!(plan.lanes(), 32);
    assert_eq!(plan.count(), 257);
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
    assert_eq!(plan.dispatches().len(), 1);
    assert_eq!(plan.dispatches()[0].workgroups, [1, 1, 1]);
    assert_eq!(
        &plan.parameters()[..16],
        &[17, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0]
    );
}

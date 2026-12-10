//! Pipeline specialization tests run on the CPU using the same Naga override
//! evaluator used by wgpu. No GPU adapter is needed in CI.
use crate::{generate, shader};
use naga::back::{PipelineConstants, pipeline_constants::process_overrides};
use std::{fs, path::Path};
use wesl::Mangler;

fn specialize(source: &str, values: &[(&str, f64)]) -> anyhow::Result<naga::Module> {
    specialize_with_features(source, values, &[])
}

fn link(source: &str, features: &[(&str, bool)]) -> anyhow::Result<String> {
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    let library = generate::render(root, generate::Templates::Library)?;
    let consumer = tempfile::tempdir()?;
    fs::write(consumer.path().join("main.wesl"), source)?;
    let linker = shader::Linker::with_features(library.path(), consumer.path(), features)?;
    linker.link(Path::new("main.wesl"))
}

fn specialize_with_features(
    source: &str,
    values: &[(&str, f64)],
    features: &[(&str, bool)],
) -> anyhow::Result<naga::Module> {
    let wgsl = link(source, features)?;
    let capabilities = if features.contains(&("subgroups", true)) {
        naga::valid::Capabilities::SUBGROUP
    } else {
        naga::valid::Capabilities::empty()
    };
    let (module, info) = shader::validate_with(&wgsl, capabilities)?;
    let mut constants = PipelineConstants::default();
    for &(name, value) in values {
        // WESL 0.6 mangles imported overrides, including public imports.
        // Use the declaration's actual linked name, never assume a host ABI.
        let names: Vec<_> = module
            .overrides
            .iter()
            .filter_map(|(_, o)| {
                o.name.as_deref().filter(|n| {
                    *n == name
                        || wesl::mangler::EscapeMangler
                            .unmangle(n)
                            .is_some_and(|(path, item)| {
                                (path == "workgroup::context".parse().unwrap()
                                    || path == "workgroup::scratch".parse().unwrap())
                                    && item == name
                            })
                })
            })
            .collect();
        anyhow::ensure!(
            names.len() == 1,
            "expected one override for {name}: {names:?}"
        );
        constants.insert(names[0].to_owned(), value);
    }
    let (resolved, _) = process_overrides(
        &module,
        &info,
        Some((naga::ShaderStage::Compute, "main")),
        &constants,
    )?;
    Ok(resolved.into_owned())
}

#[test]
#[ignore = "needs unrestricted_pointer_parameters (gfx-rs/wgpu#5158)"]
fn context_fields_and_reductions_follow_the_subgroup_feature() {
    let source = "public import workgroup::context::WORKGROUP_SIZE;
        import workgroup::context::WorkgroupContext;
        import nibe_gpu::collectives::reduce::reduce_sum_u32;
        @group(0) @binding(0) var<storage, read_write> result: array<u32>;
        @compute @workgroup_size(WORKGROUP_SIZE)
        fn main(ctx: WorkgroupContext) {
            result[ctx.index] = reduce_sum_u32(ctx.index, ctx);
        }";
    for enabled in [false, true] {
        let features = &[("subgroups", enabled)];
        let linked = link(source, features).unwrap();
        assert_eq!(linked.contains("@builtin(subgroup_id)"), enabled);
        assert_eq!(linked.contains("@builtin(num_subgroups)"), enabled);
        assert_eq!(linked.contains("subgroupAdd"), enabled);
        for size in [1, 7, 32, 127, 256, 1024] {
            let module =
                specialize_with_features(source, &[("WORKGROUP_SIZE", size as f64)], features)
                    .unwrap();
            // With `subgroups`, the reduction adds its two private variables.
            let mut expected = vec![
                ("scratch".to_owned(), size * 16),
                ("scratch_arena".to_owned(), 32),
            ];
            if enabled {
                expected.extend(reduction_subgroup_variables());
            }
            expected.sort();
            assert_eq!(workgroup_variables(&module), expected);
            assert!(module.overrides.iter().all(|(_, value)| {
                !value
                    .name
                    .as_deref()
                    .unwrap_or_default()
                    .contains("subgroup")
            }));
        }
    }
}

#[test]
#[ignore = "needs unrestricted_pointer_parameters (gfx-rs/wgpu#5158)"]
fn reduction_specializes_from_scalar_or_dimensional_configuration() {
    let dimensional = include_str!("../tests/shaders/reduce_sum_dimensional.wesl");
    for (x, y, z) in [(1, 1, 1), (3, 7, 1), (2, 3, 5), (8, 4, 1)] {
        let module = specialize(
            dimensional,
            &[
                ("WORKGROUP_SIZE_X", x as f64),
                ("WORKGROUP_SIZE_Y", y as f64),
                ("WORKGROUP_SIZE_Z", z as f64),
            ],
        )
        .unwrap();
        assert_eq!(module.entry_points[0].workgroup_size, [x, y, z]);
        assert_eq!(
            workgroup_variables(&module),
            [
                ("scratch".to_owned(), x * y * z * 16),
                ("scratch_arena".to_owned(), 32)
            ]
        );
    }
    assert!(specialize(dimensional, &[]).is_err());
    let source = "public import workgroup::context::WORKGROUP_SIZE;
        import workgroup::context::WorkgroupContext;
        import nibe_gpu::collectives::reduce::reduce_sum_u32;
        @group(0) @binding(0) var<storage, read_write> result: u32;
        @compute @workgroup_size(WORKGROUP_SIZE)
        fn main(ctx: WorkgroupContext) {
            let lane = ctx.index;
            let sum = reduce_sum_u32(lane, ctx);
            if lane == 0u { result = sum; }
        }";
    for size in [1.0, 7.0, 127.0, 256.0, 1024.0] {
        specialize(source, &[("WORKGROUP_SIZE", size)]).unwrap();
    }
    assert!(specialize(source, &[]).is_err());
    assert!(specialize(source, &[("WORKGROUP_SIZE", 0.0)]).is_err());
}

// Full names returned by `workgroup_variables` for the reductions' private
// 4-byte workgroup variables, present only with `subgroups`, in sorted order.
const REDUCTION_SUBGROUP_VARIABLES: [&str; 2] = [
    "nibe_gpu::collectives::reduce::subgroup_count",
    "nibe_gpu::collectives::reduce::subgroup_result",
];

// Return the reductions' private workgroup variables with their byte sizes,
// for appending to an expected `workgroup_variables` result.
fn reduction_subgroup_variables() -> impl Iterator<Item = (String, u32)> {
    REDUCTION_SUBGROUP_VARIABLES
        .iter()
        .map(|name| ((*name).to_owned(), 4))
}

// Return names and byte sizes of workgroup variables remaining after linking
// and specialization, sorted by name. Use short names for `workgroup::scratch`
// banks, such as `scratch_1a`, and full paths for other variables, such as
// `nibe_gpu::collectives::reduce::subgroup_count`.
fn workgroup_variables(module: &naga::Module) -> Vec<(String, u32)> {
    let scratch_module = "workgroup::scratch".parse().unwrap();
    let mut classes: Vec<_> = module
        .global_variables
        .iter()
        .filter(|(_, variable)| variable.space == naga::AddressSpace::WorkGroup)
        .map(|(_, variable)| {
            let name = variable.name.as_deref().unwrap();
            let item = match wesl::mangler::EscapeMangler.unmangle(name) {
                Some((path, item)) if path == scratch_module => item,
                Some((path, item)) => format!("{path}::{item}"),
                None => panic!("unexpected workgroup variable {name}"),
            };
            (item, module.types[variable.ty].inner.size(module.to_ctx()))
        })
        .collect();
    classes.sort();
    classes
}

#[test]
#[ignore = "needs unrestricted_pointer_parameters (gfx-rs/wgpu#5158)"]
fn entry_points_retain_only_used_pools_and_reuse_storage_across_types() {
    let source = "public import workgroup::context::WORKGROUP_SIZE;
        import workgroup::context::WorkgroupContext;
        import nibe_gpu::collectives::reduce::{reduce_sum_u32, reduce_sum_vec4u};
        @group(0) @binding(0) var<storage, read_write> result: vec4u;
        @compute @workgroup_size(WORKGROUP_SIZE)
        fn main(ctx: WorkgroupContext) {
            let scalar = reduce_sum_u32(ctx.index, ctx);
            let vector = reduce_sum_vec4u(vec4u(scalar), ctx);
            if ctx.index == 0u { result = vector; }
        }";
    let module = specialize(source, &[("WORKGROUP_SIZE", 7.0)]).unwrap();
    assert_eq!(
        workgroup_variables(&module),
        [
            ("scratch".to_owned(), 112),
            ("scratch_arena".to_owned(), 32)
        ]
    );
    assert!(!link(source, &[]).unwrap().contains("atomic_scratch"));
}

use anyhow::{Context, Result, bail, ensure};
use std::{fs, path::Path};

use crate::shader::{self, Linker};

/// WESL feature-flag combinations the library is analyzed under, so functions
/// behind `@if(...)` are checked too.
const FEATURE_SETS: &[&[(&str, bool)]] = &[
    &[],
    &[("subgroups", true)],
    &[(crate::POINTERS_FEATURE, true)],
    &[("subgroups", true), (crate::POINTERS_FEATURE, true)],
];

/// Checks generated sources, scratch contracts, consumer fixtures, and shader tests.
/// Uses `root` as the repository root and returns an error on the first failure.
/// No GPU is needed; successful compilation does not establish test correctness.
pub fn run(root: &Path) -> Result<()> {
    // Once shaders/ matches a fresh render, it can stand in for one below.
    crate::generate::check(root)?;
    let library = root.join("shaders");
    let registry = crate::types::Registry::load(&root.join("src/types.toml"))?;
    let scratch_functions = check_scratch_tags(&library, &crate::variant::type_names(&registry))?;
    let fixtures = root.join("tests/shaders");
    // Link fixtures as a consumer would, with and without the pointer feature.
    let mut count = 0;
    for pointers in [false, true] {
        let linker =
            Linker::with_features(&library, &fixtures, &[(crate::POINTERS_FEATURE, pointers)])?;
        for fixture in crate::generate::files(&fixtures)?
            .iter()
            .filter(|p| p.extension().is_some_and(|ext| ext == "wesl"))
        {
            let wgsl = linker.link(fixture)?;
            shader::validate(&wgsl).with_context(|| {
                format!(
                    "in {} ({}={pointers})",
                    fixture.display(),
                    crate::POINTERS_FEATURE
                )
            })?;
            if pointers {
                count += 1;
            }
        }
    }
    let plans = [
        crate::test_command::compile(root, &library)?,
        crate::test_command::compile_subgroups(root, &library)?,
    ];
    crate::test_command::ensure_every_module_tested(&plans.iter().collect::<Vec<_>>())?;
    let tests: usize = plans.iter().map(|plan| plan.tests().len()).sum();
    println!(
        "Generated sources are fresh. {scratch_functions} public function(s) match their @scratch tags. \
         {count} downstream shader fixture(s) and {tests} GPU test(s) compiled and validated."
    );
    Ok(())
}

/// Checks that every public function in the generated `library` carries an
/// `@scratch` tag listing exactly the `nibe_gpu::workgroup::scratch` pools it uses,
/// directly or through calls. `names` lists the registered type names that
/// `@variant` tags may use. Returns how many public functions were checked.
///
/// Fails on the first mismatch, on invalid doc tags, or if a module does not
/// link and validate.
fn check_scratch_tags(library: &Path, names: &[String]) -> Result<usize> {
    let linkers = FEATURE_SETS
        .iter()
        .map(|features| Linker::for_library(library, features))
        .collect::<Result<Vec<_>>>()?;
    let mut checked = 0;
    for path in crate::generate::files(library)?
        .iter()
        .filter(|p| p.extension().is_some_and(|ext| ext == "wesl"))
    {
        let module_path = path.with_extension("").to_string_lossy().replace('\\', "/");
        let source = fs::read_to_string(library.join(path))?;
        let documented = crate::doc::parse_module(&module_path, &source, names)
            .with_context(|| format!("documenting {module_path}"))?;
        if documented.functions.is_empty() {
            continue;
        }

        // Analyze the module under each feature set; @if can remove functions.
        // All capabilities are allowed: this checks scratch use, not portability.
        let mut analyses = Vec::new();
        for linker in &linkers {
            let wgsl = linker.link(path)?;
            let analysis = shader::validate_with(&wgsl, naga::valid::Capabilities::all())
                .with_context(|| format!("analyzing {module_path}"))?;
            analyses.push(analysis);
        }

        for function in &documented.functions {
            let mut found = false;
            for (module, info) in &analyses {
                let Some(used) = scratch_pools_used(module, info, &function.name, &module_path)
                else {
                    continue;
                };
                found = true;
                let mut tagged = function.scratch.clone();
                tagged.sort_unstable();
                if used != tagged {
                    bail!(
                        "{module_path}::{}: uses scratch pools {used:?} but its @scratch tag \
                         lists {tagged:?}; tag it with {{{{ scratch(...) }}}} listing exactly \
                         the pools it uses",
                        function.name
                    );
                }
            }
            ensure!(
                found,
                "{module_path}::{} is missing from the linked module under every feature set",
                function.name
            );
            checked += 1;
        }
    }
    Ok(checked)
}

/// Returns the sorted scratch pools the named function uses, directly or
/// through calls, or `None` if the module has no function with that name.
fn scratch_pools_used(
    module: &naga::Module,
    info: &naga::valid::ModuleInfo,
    function: &str,
    module_path: &str,
) -> Option<Vec<String>> {
    let (handle, _) = module
        .functions
        .iter()
        .find(|(_, f)| f.name.as_deref() == Some(function))?;
    let mut pools: Vec<_> = module
        .global_variables
        .iter()
        .filter(|(global, variable)| {
            variable.space == naga::AddressSpace::WorkGroup && !info[handle][*global].is_empty()
        })
        .filter_map(|(_, variable)| {
            let name = variable.name.as_deref()?;
            crate::scratch::linked_pool(name).or_else(|| {
                if module_path == "workgroup/scratch" {
                    match name {
                        "scratch" | "scratch_arena" => Some("bits".to_owned()),
                        "atomic_scratch" | "atomic_scratch_arena" => Some("atomic".to_owned()),
                        _ => None,
                    }
                } else {
                    None
                }
            })
        })
        .collect();
    pools.sort_unstable();
    pools.dedup();
    Some(pools)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::generate;

    // Renders the real library, adds `math/sample.wesl`, and checks its tags.
    fn check_sample(sample: &str) -> Result<usize> {
        let root = Path::new(env!("CARGO_MANIFEST_DIR"));
        let library = generate::render(root, generate::Templates::Library)?;
        fs::create_dir_all(library.path().join("math"))?;
        fs::write(library.path().join("math/sample.wesl"), sample)?;
        let registry = crate::types::Registry::load(&root.join("src/types.toml"))?;
        check_scratch_tags(library.path(), &crate::variant::type_names(&registry))
    }

    const HEADER: &str = "import nibe_gpu::workgroup::scratch::{scratch, atomic_scratch};\n";

    #[test]
    fn accepts_tags_matching_direct_and_transitive_use() {
        let sample = format!(
            "{HEADER}
            fn store(lane: u32) {{ atomicStore(&atomic_scratch[lane], lane); }}
            /// @scratch bits
            public fn direct(lane: u32) {{ scratch[lane] = lane; workgroupBarrier(); }}
            /// @scratch bits atomic
            public fn through_call(lane: u32) {{ store(lane); scratch[lane] = lane; workgroupBarrier(); }}
            public fn none() {{ }}"
        );
        // The rest of the library is checked too, including the reductions.
        assert!(check_sample(&sample).unwrap() > 3);
    }

    #[test]
    fn rejects_scratch_use_without_a_matching_tag() {
        for function in [
            "public fn f(lane: u32) { scratch[lane] = lane; workgroupBarrier(); }",
            "fn helper(lane: u32) { atomicStore(&atomic_scratch[lane], lane); }
             /// @scratch bits
             public fn f(lane: u32) { helper(lane); scratch[lane] = lane; }",
        ] {
            let error = format!(
                "{:#}",
                check_sample(&format!("{HEADER}{function}")).unwrap_err()
            );
            assert!(
                error.contains("math/sample::f: uses scratch pools"),
                "{error}"
            );
        }
    }

    #[test]
    fn rejects_tags_for_pools_the_function_does_not_use() {
        for function in [
            "/// @scratch atomic\npublic fn f() { }",
            "/// @scratch bits\npublic fn f(lane: u32) { atomicStore(&atomic_scratch[lane], lane); }",
            "fn helper(lane: u32) { atomicStore(&atomic_scratch[lane], lane); }
             /// @scratch bits\npublic fn f(lane: u32) { helper(lane); }",
            "/// @scratch bits atomic\npublic fn f(lane: u32) { scratch[lane] = lane; }",
        ] {
            let error = format!(
                "{:#}",
                check_sample(&format!("{HEADER}{function}")).unwrap_err()
            );
            assert!(
                error.contains("math/sample::f: uses scratch pools"),
                "{error}"
            );
        }
    }
}

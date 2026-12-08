//! Runs the repository's shader tests through niffer.
use crate::generate::{self, Templates};
use anyhow::{Result, ensure};
use niffer::{CompiledSuite, Filter, Mode, Runner, Suite, TestInput};
use std::path::Path;
use wesl::resolver::{FileResolver, Router};

/// Workgroup sizes every lane test must pass at.
const WORKGROUP_SIZES: &[u32] = &[1, 2, 3, 7, 8, 31, 32, 64, 127, 128, 255, 256];

/// Larger workgroup sizes, run when the GPU's limits allow them and skipped
/// otherwise.
const OPTIONAL_WORKGROUP_SIZES: &[u32] = &[257, 511, 512, 1023, 1024];

/// Returns the test suite for the repository: a `plain` mode and a `subgroups`
/// mode, both with the `unrestricted_pointer_parameters` flag on, at the
/// required and optional workgroup sizes. `WORKGROUP_SIZE` from
/// `nibe_gpu::workgroup::context` is set to each test's workgroup size.
fn suite() -> Result<Suite> {
    let mode = |name: &str, subgroups: bool| {
        let mut mode = Mode::new(name);
        mode.features.insert("subgroups".into(), subgroups);
        mode.features.insert(crate::POINTERS_FEATURE.into(), true);
        mode.enable_subgroups = subgroups;
        mode
    };
    Ok(Suite {
        modes: vec![mode("plain", false), mode("subgroups", true)],
        sizes: WORKGROUP_SIZES.to_vec(),
        optional_sizes: OPTIONAL_WORKGROUP_SIZES.to_vec(),
        size_overrides: vec![
            format!(
                "{}::workgroup::context::WORKGROUP_SIZE",
                crate::LIBRARY_PACKAGE
            )
            .parse()?,
        ],
    })
}

/// Compiles the repository's shader tests in every mode and workgroup size,
/// without a GPU.
///
/// `root` is the repository root, whose test templates are rendered first.
/// `library` is a directory of generated WESL that `nibe_gpu::` imports read.
/// Returns an error if a test fails to compile, or if a test module has no
/// tests in any mode, such as one whose `@if` names a flag that is never set.
pub fn compile(root: &Path, library: &Path) -> Result<CompiledSuite> {
    let tests = generate::render(root, Templates::Tests)?;
    let mut resolver = Router::new();
    resolver.mount_resolver(crate::LIBRARY_PACKAGE.parse()?, FileResolver::new(library));
    resolver.mount_resolver("package".parse()?, FileResolver::new(tests.path()));
    let modules = generate::files(tests.path())?
        .iter()
        .map(|path| {
            format!(
                "package::{}",
                path.with_extension("")
                    .to_string_lossy()
                    .replace(['/', '\\'], "::")
            )
            .parse()
        })
        .collect::<std::result::Result<Vec<_>, _>>()?;
    Ok(suite()?.compile(&TestInput {
        resolver: &resolver,
        modules,
    })?)
}

/// Renders and runs the repository's shader tests, printing failures, skips,
/// and totals. Passing tests are listed only when `verbose` is true.
///
/// When `filters` is non-empty, only tests whose full name, such as
/// `package::hash::integer::test_pcg_zero`, contains at least one filter run;
/// the whole suite still compiles. Matching nothing is not an error.
///
/// Returns an error for compilation errors, failed or errored tests, or an
/// unavailable GPU. Skipped tests don't cause an error.
pub fn run(root: &Path, filters: &[String], verbose: bool) -> Result<()> {
    let library = generate::render(root, Templates::Library)?;
    // Compile before opening the GPU, so missing hardware can't hide source errors.
    let compiled = compile(root, library.path())?;
    let runner = Runner::new()?;
    let report = compiled.run(&runner, &Filter::new(filters.to_vec()));
    niffer::write_report(&mut std::io::stdout().lock(), &report, verbose)?;
    ensure!(
        report.is_success(),
        "{} test(s) failed and {} errored",
        report.failed(),
        report.errored()
    );
    Ok(())
}

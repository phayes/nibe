//! Export the repository's shaders as WGSL for checks with other compilers.
//!
//! [`run`] implements `nibe emit-wgsl`, resolving shader imports into files
//! that can be checked independently. `tools/tint-check` checks these files
//! with Tint, Chrome's WGSL compiler, without opening a browser window, and
//! `nibe check --tint` checks them with a locally built `tint` executable. This
//! complements checks with Naga, the shader compiler used by Nibe's Rust tools.

use crate::{
    generate::{self, Templates},
    shader::Linker,
};
use anyhow::{Context, Result};
use std::{
    fs,
    path::{Path, PathBuf},
};

/// Name of the output directory, directly under the output root, that holds
/// the files emitted with the WESL `subgroups` feature enabled.
pub const SUBGROUPS_DIR: &str = "subgroups";

// Output directory names and WESL features for each emitted version.
const MODES: &[(&str, &[(&str, bool)])] =
    &[("plain", &[]), (SUBGROUPS_DIR, &[("subgroups", true)])];

// Whether linked `wgsl` turns on an extension that only wgpu supports. One
// `enable` directive can list several extensions.
fn uses_wgpu_extension(wgsl: &str) -> bool {
    wgsl.lines()
        .filter_map(|line| line.trim_start().strip_prefix("enable "))
        .flat_map(|names| names.split(','))
        .any(|name| name.trim_start().starts_with("wgpu_"))
}

/// Summarizes the WGSL files written and the shaders omitted from the export.
pub struct Exported {
    /// Number of files written across both feature settings.
    pub written: usize,

    /// Paths the export skipped because Tint cannot compile wgpu extensions
    /// such as ray queries. Each path is relative to the output directory.
    pub skipped: Vec<PathBuf>,
}

/// Writes standalone WGSL files from repository `root` to `out`. Returns the
/// number written and the paths skipped because they use wgpu extensions.
///
/// The export links the current templates even if `shaders/` is out of date.
/// It needs no GPU and does no Naga validation.
///
/// Use a new or empty directory. The export creates directories as needed
/// and replaces files it writes. It leaves all other files in place, including
/// older copies of shaders skipped because they use wgpu extensions.
///
/// Each shader has two versions. The `plain/` version disables the WESL
/// `subgroups` feature. The `subgroups/` version enables it so smaller groups
/// of invocations within a workgroup can cooperate. Both directories use
/// the same layout.
///
/// - `library/<module>.wgsl` includes all public functions in that module.
/// - `fixtures/<name>.wgsl` contains a consumer shader from `tests/shaders/`.
///
/// Use `niffer export-wgsl` separately for shader tests. With unchanged
/// templates, file names stay the same across runs. Declaration order can
/// vary, so comparing file contents byte for byte can show differences.
///
/// Returns an error before writing if it finds a symbolic link at `out` or
/// inside it. Rendering, linking and file access errors also stop the export.
/// Files written before an error remain in `out`.
pub fn run(root: &Path, out: &Path) -> Result<Exported> {
    // A symbolic link could redirect a write outside the output directory.
    generate::files(out).with_context(|| format!("cannot write into {}", out.display()))?;
    let library = generate::render(root, Templates::Library)?;
    let fixtures = root.join("tests/shaders");
    let mut exported = Exported {
        written: 0,
        skipped: Vec::new(),
    };
    for &(mode, features) in MODES {
        let mode_dir = Path::new(mode);

        // Export the full public API, including functions no fixture calls.
        let linker = Linker::for_library(library.path(), features)?;
        for path in wesl_files(library.path())? {
            let target = mode_dir.join("library").join(path.with_extension("wgsl"));
            exported.add(out, target, &linker.link(&path)?)?;
        }

        // Link each fixture with the same imports an application would see.
        let linker = Linker::with_features(library.path(), &fixtures, features)?;
        for path in wesl_files(&fixtures)? {
            let target = mode_dir.join("fixtures").join(path.with_extension("wgsl"));
            exported.add(out, target, &linker.link(&path)?)?;
        }
    }
    Ok(exported)
}

impl Exported {
    // An imported module can supply the extension directive. Check the
    // linked WGSL before writing and record the target path for each skip.
    fn add(&mut self, out: &Path, target: PathBuf, wgsl: &str) -> Result<()> {
        if uses_wgpu_extension(wgsl) {
            self.skipped.push(target);
        } else {
            write(&out.join(target), wgsl)?;
            self.written += 1;
        }
        Ok(())
    }

    /// Prints one `SKIP` line to standard output for each omitted file,
    /// with its relative path and the reason it was skipped.
    pub fn print_skipped(&self) {
        for path in &self.skipped {
            println!(
                "SKIP {}: uses a wgpu extension that is not standard WGSL",
                path.display()
            );
        }
    }
}

/// Exports WGSL from `root` to `out` using [`run`]. On success, prints the
/// skipped paths followed by the number of files written. Returns any export
/// error before printing the summary.
pub fn command(root: &Path, out: &Path) -> Result<()> {
    let exported = run(root, out)?;
    exported.print_skipped();
    println!(
        "Wrote {} WGSL file(s) to {}.",
        exported.written,
        out.display()
    );
    Ok(())
}

// List `.wesl` paths relative to `dir` in deterministic traversal order.
// A missing directory gives an empty list; symlinks and traversal errors fail.
fn wesl_files(dir: &Path) -> Result<Vec<PathBuf>> {
    Ok(generate::files(dir)?
        .into_iter()
        .filter(|path| path.extension().is_some_and(|ext| ext == "wesl"))
        .collect())
}

// Write `wgsl` to `target`, creating parent directories and replacing any file there.
fn write(target: &Path, wgsl: &str) -> Result<()> {
    if let Some(parent) = target.parent() {
        fs::create_dir_all(parent)
            .with_context(|| format!("could not create {}", parent.display()))?;
    }
    fs::write(target, wgsl).with_context(|| format!("could not write {}", target.display()))
}

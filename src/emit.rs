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

// How a directive that turns on one of wgpu's own shader extensions starts.
const WGPU_EXTENSION: &str = "enable wgpu_";

/// The files an export wrote and left out.
pub struct Exported {
    /// Number of files written.
    pub written: usize,

    /// Shaders left out because they use a wgpu extension, such as ray
    /// queries, that other WGSL compilers reject. Each path is where the file
    /// would have been, relative to the output directory.
    pub skipped: Vec<PathBuf>,
}

/// Writes the shaders from repository `root` into `out` as WGSL with imports
/// resolved.
///
/// Leaves out shaders that use wgpu's own extensions and lists them in the
/// result. `out` is created if needed. Existing files with the same names are
/// overwritten; other files are left alone, so pass an empty or new directory.
///
/// Output has two directories: `plain` disables the WESL `subgroups` feature;
/// `subgroups` enables it. Subgroups let smaller groups of shader invocations
/// cooperate within a workgroup. Each directory contains:
///
/// - `library/<module>.wgsl`: one library module with all its public functions.
/// - `fixtures/<name>.wgsl`: one consumer fixture from `tests/shaders/`.
///
/// Shader tests are not exported; `niffer export-wgsl` writes them.
///
/// Uses the current templates, so `shaders/` need not be up to date. Needs no
/// GPU, and no file is validated with Naga.
///
/// Unchanged templates produce the same file names on each run. Declaration
/// order can vary, so the files are not suitable for byte-for-byte comparisons.
///
/// Checks `out` and its contents for symbolic links before writing files;
/// a detected link returns an error without writing output. Also returns an
/// error if template rendering, import resolution, or file access fails. Files written before a later failure remain
/// in `out`.
pub fn run(root: &Path, out: &Path) -> Result<Exported> {
    // Check for existing symbolic links before writing: they could redirect
    // output outside `out`. Use the same check as `generate` uses for `shaders/`.
    generate::files(out).with_context(|| format!("cannot write into {}", out.display()))?;
    let library = generate::render(root, Templates::Library)?;
    let fixtures = root.join("tests/shaders");
    let mut exported = Exported {
        written: 0,
        skipped: Vec::new(),
    };
    for &(mode, features) in MODES {
        let mode_dir = Path::new(mode);

        // Keep public library functions even when no fixture or test calls them.
        let linker = Linker::for_library(library.path(), features)?;
        for path in wesl_files(library.path())? {
            let target = mode_dir.join("library").join(path.with_extension("wgsl"));
            exported.add(out, target, &linker.link(&path)?)?;
        }

        // Resolve fixture imports as for an application using Nibe.
        let linker = Linker::with_features(library.path(), &fixtures, features)?;
        for path in wesl_files(&fixtures)? {
            let target = mode_dir.join("fixtures").join(path.with_extension("wgsl"));
            exported.add(out, target, &linker.link(&path)?)?;
        }
    }
    Ok(exported)
}

impl Exported {
    // Write `wgsl` to `target` in `out`, or list it as skipped if it turns on a
    // wgpu extension.
    fn add(&mut self, out: &Path, target: PathBuf, wgsl: &str) -> Result<()> {
        if wgsl
            .lines()
            .any(|line| line.trim_start().starts_with(WGPU_EXTENSION))
        {
            self.skipped.push(target);
        } else {
            write(&out.join(target), wgsl)?;
            self.written += 1;
        }
        Ok(())
    }

    /// Prints the shaders that were left out, if any.
    pub fn print_skipped(&self) {
        for path in &self.skipped {
            println!(
                "SKIP {}: uses a wgpu extension that is not standard WGSL",
                path.display()
            );
        }
    }
}

/// Writes WGSL from repository `root` into `out`, then prints the file count
/// and any shaders left out. Uses [`run`]'s output layout and returns its errors.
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

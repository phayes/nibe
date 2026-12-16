use anyhow::{Context, Result, anyhow, bail, ensure};
use minijinja::{Environment, UndefinedBehavior, context};
use std::{
    collections::BTreeMap,
    fs,
    path::{Path, PathBuf},
};
use tempfile::TempDir;
use walkdir::WalkDir;

use crate::types::Registry;

/// Lists file paths relative to `root` in deterministic traversal order.
/// Returns an empty list for a missing root; rejects symlinks and traversal errors.
pub fn files(root: &Path) -> Result<Vec<PathBuf>> {
    let mut files = Vec::new();
    if !root.try_exists()? {
        return Ok(files);
    }
    for entry in WalkDir::new(root).follow_links(false).sort_by_file_name() {
        let entry = entry?;
        ensure!(
            !entry.file_type().is_symlink(),
            "symlinks are not supported: {}",
            entry.path().display()
        );
        if entry.file_type().is_file() {
            files.push(entry.path().strip_prefix(root)?.to_owned());
        }
    }
    Ok(files)
}

/// Selection of library or test templates under `src/shaders/` for [`render`].
///
/// Test outputs keep their `.test` filename marker, so
/// `math/integer/div_ceil.test.wesl.j2` renders to
/// `math/integer/div_ceil.test.wesl`, the name niffer looks for.
#[derive(Clone, Copy, PartialEq, Eq)]
pub enum Templates {
    /// Library modules: every `.wesl.j2` template except `.test.wesl.j2` ones.
    Library,
    /// Library and test modules together, as `nibe generate` writes them.
    All,
}

/// Returns whether `path`, a generated `.wesl` file, is a test module rather
/// than a library module.
pub fn is_test_module(path: &Path) -> bool {
    path.to_string_lossy().ends_with(".test.wesl")
}

/// Lists the generated library modules under `dir`, relative to it, in
/// deterministic order, leaving out test modules and non-WESL files.
/// Returns an empty list for a missing directory; rejects symlinks.
pub fn library_modules(dir: &Path) -> Result<Vec<PathBuf>> {
    Ok(files(dir)?
        .into_iter()
        .filter(|path| path.extension().is_some_and(|ext| ext == "wesl") && !is_test_module(path))
        .collect())
}

/// Renders selected templates from `root` into a temporary WESL tree.
///
/// Keep the returned directory alive while reading its files. The repository's
/// generated output is unchanged. Returns an error for invalid paths, registry
/// data, or templates, including an empty selection or unformattable WESL.
///
/// ```no_run
/// use crate::generate::{render, Templates};
/// use std::path::Path;
///
/// # fn main() -> anyhow::Result<()> {
/// let tree = render(Path::new("."), Templates::Library)?;
/// let source = std::fs::read_to_string(tree.path().join("dispatch.wesl"))?;
/// # Ok(())
/// # }
/// ```
pub fn render(root: &Path, templates: Templates) -> Result<TempDir> {
    let registry = Registry::load(&root.join("src/types.toml"))?;
    let source = root.join("src/shaders");
    let mut env = Environment::new();
    crate::literal::register(&mut env, &registry);
    crate::query::register(&mut env, &registry);
    let variants = crate::variant::register(&mut env, &registry);
    env.set_undefined_behavior(UndefinedBehavior::Strict);
    env.set_keep_trailing_newline(true);
    let mut outputs = BTreeMap::new();
    for path in files(&source)? {
        let name = path
            .to_str()
            .context("template paths must be UTF-8")?
            .replace('\\', "/");
        if name.ends_with(".j2") {
            let text = fs::read_to_string(source.join(&path))?
                .replace("\r\n", "\n")
                .replace('\r', "\n");
            env.add_template_owned(name.clone(), text)?;
            if let Some(stem) = name.strip_suffix(".wesl.j2") {
                // Keep only the selected kind.
                let is_test = stem.ends_with(".test");
                let selected = match templates {
                    Templates::Library => !is_test,
                    Templates::All => true,
                };
                if !selected {
                    continue;
                }
                ensure!(
                    outputs.insert(format!("{stem}.wesl"), name).is_none(),
                    "duplicate output path"
                );
            }
        }
    }
    ensure!(
        !outputs.is_empty(),
        match templates {
            Templates::Library => "no .wesl.j2 templates found",
            Templates::All => "no .wesl.j2 templates found",
        }
    );
    let stage = tempfile::tempdir()?;
    let context = context! {
        named_types => registry.by_name(),
        matrices => registry.matrices(),
        sampled_textures => registry.sampled_textures(),
    };
    for (output, template) in outputs {
        // Each module may reuse family names other modules use.
        variants.clear();
        let rendered = env
            .get_template(&template)?
            .render(&context)
            .with_context(|| format!("rendering {template}"))?;
        let formatted = format_wesl(&rendered).with_context(|| format!("formatting {template}"))?;
        let content = format!(
            "// Generated from src/shaders/{template}. Do not edit.\n{}\n",
            formatted.trim_end()
        );
        let destination = stage.path().join(output);
        fs::create_dir_all(destination.parent().unwrap())?;
        fs::write(destination, content)?;
    }
    Ok(stage)
}

/// Formats WESL source with wgslfmt's default style and returns the result.
///
/// Comments are kept verbatim. Fails, without returning partial output, if the
/// source does not parse as WESL or contains syntax the formatter does not support.
fn format_wesl(source: &str) -> Result<String> {
    // Parse with the WESL edition so `import`, `public`, and `@if` are accepted.
    let parsed = parser::parse_entrypoint_with_capabilities(
        source,
        parser::ParseEntryPoint::File,
        parser::Edition::Wesl2025Unstable,
        parser::Capabilities::default(),
    );
    // Report the first error with the rendered line, which the author never sees on disk.
    if let Some(error) = parsed.errors().first() {
        let start = usize::from(error.range.start());
        let line_start = source[..start].rfind('\n').map_or(0, |i| i + 1);
        let line_end = source[start..]
            .find('\n')
            .map_or(source.len(), |i| start + i);
        bail!(
            "invalid WESL in rendered line {:?}: {}",
            source[line_start..line_end].trim(),
            error.message
        );
    }

    // Lay out the syntax tree with the formatter's default options.
    wgsl_formatter::format_node(
        &parsed.syntax(),
        &wgsl_formatter::FormattingOptions::default(),
    )
    .map_err(|error| anyhow!("wgslfmt could not format the source: {error}"))
}

/// Checks that `root/shaders` matches a fresh render of the library and test
/// templates. Checks output for missing, extra, or changed files and returns an
/// error on a mismatch. Leaves output unchanged.
pub fn check(root: &Path) -> Result<()> {
    let stage = render(root, Templates::All)?;
    let output = root.join("shaders");
    let expected = files(stage.path())?;
    ensure!(
        expected == files(&output)?,
        "generated file set is stale; run nibe generate"
    );
    for path in expected {
        ensure!(
            fs::read(stage.path().join(&path))? == fs::read(output.join(&path))?,
            "{} is stale; run nibe generate",
            path.display()
        );
    }
    Ok(())
}

/// Regenerates `root/shaders` from the library and test templates, updating
/// changed files and removing obsolete ones. All templates must render
/// successfully before output files are changed.
pub fn run(root: &Path) -> Result<()> {
    // Finish all rendering and path validation before modifying the output.
    let stage = render(root, Templates::All)?;
    let output = root.join("shaders");
    let existing = files(&output)?;
    let expected = files(stage.path())?;
    for path in &expected {
        let content = fs::read(stage.path().join(path))?;
        let destination = output.join(path);
        if destination.is_file() && fs::read(&destination)? == content {
            continue;
        }
        fs::create_dir_all(destination.parent().unwrap())?;
        fs::write(destination, content)?;
    }
    for path in existing {
        if !expected.contains(&path) {
            fs::remove_file(output.join(path))?;
        }
    }
    let tests = expected.iter().filter(|path| is_test_module(path)).count();
    println!(
        "Generated {} WESL modules and {tests} test modules.",
        expected.len() - tests
    );
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::format_wesl;

    #[test]
    fn formatting_keeps_wesl_syntax_and_is_idempotent() {
        let source = "//! Module docs.\nimport workgroup::context::WORKGROUP_SIZE;\n\n\n\n\
            /// Doc line.\n/// @family square\n/// @variant type=f32\n@must_use\n\
            public fn square_f32(value: f32) -> f32 {\n        return value*value;\n}\n\n\
            @if(subgroups)\npublic override EXAMPLE_SIZE: u32;\n";
        let once = format_wesl(source).unwrap();
        assert_eq!(format_wesl(&once).unwrap(), once);
        for kept in [
            "//! Module docs.\n",
            "import workgroup::context::WORKGROUP_SIZE;\n\n///",
            "/// Doc line.\n/// @family square\n/// @variant type=f32\n",
            "@must_use public fn square_f32(value: f32) -> f32 {\n    return value * value;\n}",
            "@if(subgroups)\npublic override EXAMPLE_SIZE: u32;",
        ] {
            assert!(once.contains(kept), "missing {kept:?} in:\n{once}");
        }
    }

    #[test]
    fn formatting_rejects_invalid_wesl() {
        let error = format_wesl("fn ok() {}\n\nfn broken( {\n").unwrap_err();
        assert!(
            error.to_string().contains("rendered line \"fn broken( {\""),
            "{error}"
        );
    }
}

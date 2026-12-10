use anyhow::{Context, Result};
use std::{fs, path::Path};

use crate::shader::Linker;

/// Checks that generated sources are fresh, that documentation tags are valid,
/// and that every consumer fixture in `tests/shaders/` links. Uses `root` as the
/// repository root and returns an error on the first failure. Needs no GPU.
///
/// Linked fixtures are not validated with Naga; `niffer check` does that, and
/// compiles the shader tests.
pub fn run(root: &Path) -> Result<()> {
    // Once shaders/ matches a fresh render, it can stand in for one below.
    crate::generate::check(root)?;
    let library = root.join("shaders");
    let registry = crate::types::Registry::load(&root.join("src/types.toml"))?;
    let functions = check_doc_tags(&library, &crate::variant::type_names(&registry))?;
    let fixtures = root.join("tests/shaders");
    // Link fixtures as a consumer would.
    let linker = Linker::with_features(&library, &fixtures, &[])?;
    let mut count = 0;
    for fixture in crate::generate::files(&fixtures)?
        .iter()
        .filter(|p| p.extension().is_some_and(|ext| ext == "wesl"))
    {
        linker
            .link(fixture)
            .with_context(|| format!("in {}", fixture.display()))?;
        count += 1;
    }
    println!(
        "Generated sources are fresh. {functions} public function(s) have valid doc tags. \
         {count} downstream shader fixture(s) linked. Run `niffer check` to validate \
         fixtures and shader tests."
    );
    Ok(())
}

/// Checks the doc tags of every public function in the generated `library`.
/// `names` lists the registered type names that `@variant` tags may use.
/// Returns how many public functions were checked.
///
/// Fails on the first invalid doc tag or unreadable module.
fn check_doc_tags(library: &Path, names: &[String]) -> Result<usize> {
    let mut checked = 0;
    for path in crate::generate::library_modules(library)? {
        let module_path = path.with_extension("").to_string_lossy().replace('\\', "/");
        let source = fs::read_to_string(library.join(path))?;
        let documented = crate::doc::parse_module(&module_path, &source, names)
            .with_context(|| format!("documenting {module_path}"))?;
        checked += documented.functions.len();
    }
    Ok(checked)
}

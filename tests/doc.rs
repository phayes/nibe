use std::{
    fs,
    path::Path,
    process::{Command, Output},
};
use tempfile::TempDir;

fn fixture(source: &str) -> TempDir {
    let temp = tempfile::tempdir().unwrap();
    let root = Path::new(env!("CARGO_MANIFEST_DIR"));
    for name in ["Cargo.toml", "wesl.toml", "src/types.toml"] {
        let destination = temp.path().join(name);
        fs::create_dir_all(destination.parent().unwrap()).unwrap();
        fs::copy(root.join(name), destination).unwrap();
    }
    fs::create_dir_all(temp.path().join("src/shaders/math")).unwrap();
    fs::write(temp.path().join("src/shaders/math/example.wesl.j2"), source).unwrap();
    temp
}

fn run(root: &Path, command: &str) -> Output {
    Command::new(env!("CARGO_BIN_EXE_nibe"))
        .current_dir(root)
        .arg(command)
        .output()
        .unwrap()
}

/// Returns the source link block that follows the heading of `family`, pointing
/// at `line` of the generated `math/example` module.
fn family_link(line: usize, family: &str) -> String {
    format!(
        "<p class=\"nibe-source\"><a href=\"https://github.com/phayes/nibe/blob/master/shaders/math/example.wesl#L{line}\" \
         title=\"View the first implementation of {family} on GitHub\">Source</a></p>"
    )
}

fn success(output: Output) {
    assert!(
        output.status.success(),
        "{}",
        String::from_utf8_lossy(&output.stderr)
    );
}

const SOURCE: &str = r#"//! Module introduction with `code`.
{% for t in types(lanes=1) | reverse %}
/// Shared description.
///
/// Details for {{ t.name }}.
{{ variant("example", type=t) }}
@must_use
public fn example_{{ t.name }}(value: {{ t.wgsl }}) -> {{ t.wgsl }} { return value; }
{% endfor %}
{% for m in matrices %}
/// Matrix description.
{{ variant("matrix", type=m) }}
public fn matrix_{{ m.name }}(value: {{ m.wgsl }}) -> {{ m.wgsl }} { return value; }
{% endfor %}
/// Configuration requirement.
@if(subgroups)
public fn require_config() { }
fn private_helper() { }
"#;

#[test]
fn generates_sections_families_and_parsed_signatures_from_current_templates() {
    let repo = fixture(SOURCE);
    // No shaders/ directory is needed: doc works from the current sources.
    success(run(&repo.path().join("src/shaders"), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    assert!(page.contains("Module introduction with `code`."));
    assert!(page.contains("### example\n"));
    assert!(page.contains("### matrix\n"));
    assert!(page.contains("### require_config\n"));
    assert!(page.contains("data-family=\"example\" data-axes=\"type\""));
    assert!(page.contains("data-type=\"mat4x4f\""));
    assert!(page.contains("data-qualified-name=\"nibe_gpu::math::example::example_f32\""));
    assert!(page.contains("data-qualified-name=\"nibe_gpu::math::example::require_config\""));
    assert!(page.find("data-type=\"f32\"").unwrap() < page.find("data-type=\"i32\"").unwrap());
    assert!(page.find("data-type=\"i32\"").unwrap() < page.find("data-type=\"u32\"").unwrap());
    assert_eq!(page.matches("Shared description.").count(), 1);
    assert!(page.contains("Details for u32."));
    assert!(page.contains("@must_use\npublic fn example_f32(value: f32) -> f32"));
    assert!(page.contains("@if(subgroups)\npublic fn require_config()"));
    assert!(!page.contains("return value"));
    assert!(!page.contains("private_helper"));
    assert!(!page.contains("@family"));
    assert!(page.contains("</div>\n\n<div"));
    assert!(!repo.path().join("docs/lib/README.md").exists());
}

#[test]
fn source_links_point_at_each_declaration_in_the_generated_module() {
    let repo = fixture(SOURCE);
    success(run(repo.path(), "generate"));
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    let generated = fs::read_to_string(repo.path().join("shaders/math/example.wesl")).unwrap();
    let lines: Vec<_> = generated.lines().collect();
    let base = "https://github.com/phayes/nibe/blob/master/";

    // The module links to its template, which exists.
    assert!(page.contains(&format!(
        "## Module `math/example`\n\n<p class=\"nibe-source\"><a href=\"{base}src/shaders/math/example.wesl.j2\""
    )));

    // Each variant links to the line where its declaration, attributes
    // included, starts in the generated module.
    let marker = format!("<a href=\"{base}shaders/math/example.wesl#L");
    let mut variants = 0;
    for (index, _) in page.match_indices(&marker) {
        let rest = &page[index + marker.len()..];
        let (line, rest) = rest.split_once('"').unwrap();
        let line: usize = line.parse().unwrap();
        let title = rest
            .split_once("title=\"")
            .unwrap()
            .1
            .split_once('"')
            .unwrap()
            .0;
        let Some(name) = title
            .strip_prefix("View ")
            .and_then(|t| t.strip_suffix(" on GitHub"))
            .filter(|t| !t.starts_with("the first"))
        else {
            continue;
        };
        let declaration = lines[line - 1..]
            .iter()
            .find(|l| !l.starts_with('@') || l.contains(" fn "))
            .unwrap();
        assert!(
            declaration.contains(&format!("public fn {name}(")),
            "{name} links to line {line}: {:?}",
            lines[line - 1]
        );
        assert!(
            line == 1 || !lines[line - 2].starts_with('@'),
            "{name} skips an attribute"
        );
        variants += 1;
    }
    // Three scalar `example`s, nine `matrix` versions and `require_config`.
    assert_eq!(variants, 13, "{page}");

    // A family links to its version declared first in the module: the template
    // emits `u32` first, though the reference lists `f32` first.
    let first = lines
        .iter()
        .position(|l| l.contains("public fn example_"))
        .unwrap()
        + 1;
    assert!(lines[first - 1].contains("example_u32"));
    assert!(page.contains(&format!("### example\n\n{}", family_link(first, "example"))));
}

#[test]
fn parent_module_introduces_its_own_section_before_children() {
    let repo = fixture(SOURCE);
    fs::write(
        repo.path().join("src/shaders/math.wesl.j2"),
        "//! Parent introduction.\n//!\n//! @unstable\n//!\n//! Package may move.\n",
    )
    .unwrap();
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    assert!(page.contains(
        "# math (unstable)\n\n<p class=\"nibe-source\"><a href=\"https://github.com/phayes/nibe/blob/master/src/shaders/math.wesl.j2\" \
         title=\"View the template src/shaders/math.wesl.j2 on GitHub\">Source</a></p>\n\n\
         Parent introduction.\n\nPackage may move."
    ));
    assert!(
        page.find("Parent introduction.").unwrap() < page.find("## Module `math/example`").unwrap()
    );
    assert!(!page.contains("## Module `math`"));
    assert!(!page.contains("@unstable"));
    assert!(!repo.path().join("docs/lib/core.md").exists());
}

#[test]
fn module_guide_headings_render_as_html_outside_code_fences() {
    let repo = fixture(
        "//! Introduction.\n//! ### Use `a<b` & more\n//! Body text with `code`.\n//!\n\
         //! ```wesl\n//! ### not a heading\n//! ```\n//!\n//! #### Deeper\n\
         public fn f() {}\n",
    );
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    // Each heading becomes its own HTML block, so the following text stays Markdown.
    assert!(page.contains(
        "Introduction.\n\n<h3 id=\"math-example-use-a-b-more\">\
         Use <code>a&lt;b</code> &amp; more</h3>\n\nBody text with `code`."
    ));
    assert!(page.contains("```wesl\n### not a heading\n```"));
    assert!(page.contains("<h4 id=\"math-example-deeper\">Deeper</h4>"));
    assert!(!page.contains("### Use"));
}

#[test]
fn is_deterministic_and_removes_only_owned_stale_output() {
    let repo = fixture(SOURCE);
    fs::create_dir_all(repo.path().join("docs/lib")).unwrap();
    fs::write(repo.path().join("docs/lib/.gitkeep"), "").unwrap();
    fs::write(repo.path().join("docs/lib/README.md"), "hand-written index").unwrap();
    success(run(repo.path(), "doc"));
    assert!(repo.path().join("docs/lib/.gitkeep").exists());
    assert_eq!(
        fs::read_to_string(repo.path().join("docs/lib/README.md")).unwrap(),
        "hand-written index"
    );
    let path = repo.path().join("docs/lib/math.md");
    let before = fs::read(&path).unwrap();
    let modified = fs::metadata(&path).unwrap().modified().unwrap();
    fs::copy(&path, repo.path().join("docs/lib/obsolete.md")).unwrap();
    success(run(repo.path(), "doc"));
    assert_eq!(before, fs::read(&path).unwrap());
    assert_eq!(modified, fs::metadata(&path).unwrap().modified().unwrap());
    assert!(!repo.path().join("docs/lib/obsolete.md").exists());
    fs::write(repo.path().join("docs/lib/manual.md"), "keep this").unwrap();
    assert!(!run(repo.path(), "doc").status.success());
    assert_eq!(
        fs::read_to_string(repo.path().join("docs/lib/manual.md")).unwrap(),
        "keep this"
    );
}

#[test]
fn invalid_metadata_or_syntax_leave_existing_output_untouched() {
    let repo = fixture(SOURCE);
    success(run(repo.path(), "doc"));
    let before = fs::read(repo.path().join("docs/lib/math.md")).unwrap();
    for source in [
        "/// @family sample\npublic fn f() {}",
        "/// @variant type=u32\npublic fn f() {}",
        "/// @family sample\n/// @variant size=32\npublic fn f() {}",
        "/// @family sample\n/// @variant type=unknown\npublic fn f() {}",
        "/// @family sample\n/// @family other\n/// @variant type=u32\npublic fn f() {}",
        "/// @family sample\n/// @variant type=u32\n/// @variant type=f32\npublic fn f() {}",
        "/// @family sample\n/// @variant type=u32\npublic fn f() {}\n/// @family sample\n/// @variant type=u32\npublic fn g() {}",
        "{{ variant('sample', type='u32') }}\npublic fn f() {}\n{{ variant('sample', type='u32') }}\npublic fn g() {}",
        "{{ variant('sample', type='u32') }}\npublic const c = 1u;",
        "/// @family sample\npublic struct S { a: u32 }",
        "public struct S {\n/// @family sample\na: u32 }",
        "public struct S {\n/// @variant type=u32\na: u32 }",
        "public struct S {\n/// @unstable\na: u32 }",
        "/// @unstable soon\npublic fn f() {}",
        "/// @unstable\n/// @unstable\npublic fn f() {}",
        "//! @unstable\n//! @unstable\npublic fn f() {}",
        "/// @family sample\n/// @variant type=u32\npublic struct S { a: u32 }\n/// @family sample\n/// @variant type=u32\npublic struct T { a: u32 }",
        "{{ variant('sample', type='u32') }}\npublic struct S { a: u32 }\n{{ variant('sample', type='f32') }}\npublic fn f() {}",
        "//! ## Too shallow\npublic fn f() {}",
        "//! ### Repeated\n//!\n//! ### Repeated\npublic fn f() {}",
        "//! ### A *styled* heading\npublic fn f() {}",
        "//! ### Unclosed `code\npublic fn f() {}",
        "public fn broken( {",
    ] {
        fs::write(repo.path().join("src/shaders/math/example.wesl.j2"), source).unwrap();
        let result = run(repo.path(), "doc");
        assert!(!result.status.success(), "accepted {source}");
        assert_eq!(
            before,
            fs::read(repo.path().join("docs/lib/math.md")).unwrap()
        );
    }
}

#[test]
fn comments_do_not_leak_between_declarations_or_from_function_bodies() {
    let repo = fixture(
        r#"
/*
//! Not a module doc.
*/
/// Constant documentation.
const VALUE = 1u;
/// Private documentation.
fn helper() { }
public fn bare() { }
/// Public documentation.
public fn documented() {
    //! Not a module doc either.
}
"#,
    );
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    assert!(!page.contains("Not a module doc"));
    assert!(!page.contains("Constant documentation"));
    assert!(!page.contains("Private documentation"));
    assert!(page.contains("Public documentation."));
    assert!(page.contains("### bare\n"));
}

#[test]
fn public_constants_overrides_and_aliases_are_listed_with_their_source_text_and_docs() {
    let repo = fixture(
        r#"//! Module introduction.

/// First paragraph.
///
/// Second paragraph.
public const long = 3.14159265358979323846264338327950288;

public const bare: u32 = 7u;
/// Private documentation.
const hidden = 2u;
/// Override documentation.
public override tunable: u32 = 1u;
/// Private override documentation.
override secret: u32 = 1u;
/// Alias documentation.
public alias Buffer = array<u32, tunable>;
/// Private alias documentation.
alias Hidden = u32;
/// Function documentation.
public fn after() { }
"#,
    );
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    // The literal keeps every digit, beyond what an f64 round trip would print.
    assert!(page.contains(
        "#### `long`\n\n```wgsl\npublic const long = 3.14159265358979323846264338327950288;\n```\n\n\
         First paragraph.\n\nSecond paragraph.\n"
    ));
    assert!(page.contains("#### `bare`\n\n```wgsl\npublic const bare: u32 = 7u;\n```\n"));
    assert!(page.contains("### Constants\n\nModule: `nibe_gpu::math::example`\n"));
    assert_eq!(page.matches("### Constants").count(), 1);
    // Constants come after the module introduction and before the functions.
    let constants = page.find("### Constants").unwrap();
    assert!(page.find("Module introduction.").unwrap() < constants);
    assert!(constants < page.find("### after\n").unwrap());
    assert!(!page.contains("hidden"));
    assert!(!page.contains("Private documentation"));
    assert!(page.contains("Function documentation."));

    // Overrides and aliases get their own sections, in that order, after the
    // constants and before the functions. Private ones are left out.
    assert!(page.contains(
        "### Pipeline overrides\n\nModule: `nibe_gpu::math::example`\n\n\
         <div id=\"math-example--override-tunable\"></div>\n\n#### `tunable`\n\n```wgsl\npublic override tunable: u32 = 1u;\n```\n\n\
         Override documentation.\n"
    ));
    assert!(page.contains(
        "### Type aliases\n\nModule: `nibe_gpu::math::example`\n\n\
         <div id=\"math-example--alias-buffer\"></div>\n\n#### `Buffer`\n\n```wgsl\npublic alias Buffer = array<u32, tunable>;\n```\n\n\
         Alias documentation.\n"
    ));
    let overrides = page.find("### Pipeline overrides").unwrap();
    let aliases = page.find("### Type aliases").unwrap();
    assert!(constants < overrides && overrides < aliases);
    assert!(aliases < page.find("### after\n").unwrap());
    assert!(!page.contains("secret") && !page.contains("Private override documentation"));
    assert!(!page.contains("Hidden") && !page.contains("Private alias documentation"));
}

#[test]
fn the_unstable_macro_marks_modules_and_items_and_hides_its_tag() {
    let repo = fixture(
        r#"{% from "unstable.j2" import unstable -%}
//! Module introduction.
//!
{{ unstable("Module reason.", "//!") }}
//!
//! More introduction.

/// Returns one.
///
{{ unstable("Function reason.") }}
public fn shaky() -> u32 { return 1u; }

{{ unstable("Struct reason.") }}
public struct Shaky { a: u32 }

{{ unstable("Override reason.") }}
public override shaky_size: u32 = 1u;

/// Returns two.
public fn steady() -> u32 { return 2u; }
"#,
    );
    fs::copy(
        Path::new(env!("CARGO_MANIFEST_DIR")).join("src/shaders/unstable.j2"),
        repo.path().join("src/shaders/unstable.j2"),
    )
    .unwrap();
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    let warning = "**Unstable API:** may change incompatibly in any release.";
    // The tag line and the blank line after it are gone; the warning stays.
    assert!(!page.contains("@unstable"));
    let template = "<p class=\"nibe-source\"><a href=\"https://github.com/phayes/nibe/blob/master/src/shaders/math/example.wesl.j2\" title=\"View the template src/shaders/math/example.wesl.j2 on GitHub\">Source</a></p>";
    assert!(page.contains(&format!(
        "## Module `math/example` (unstable)\n\n{template}\n\nModule introduction.\n\n{warning} Module reason.\n\nMore introduction.\n"
    )));
    assert!(page.contains(&format!(
        "### shaky (unstable)\n\n{}\n\nReturns one.\n\n{warning} Function reason.\n",
        family_link(15, "shaky")
    )));
    assert!(page.contains(&format!(
        "### Shaky (unstable)\n\n{}\n\n{warning} Struct reason.\n",
        family_link(22, "Shaky")
    )));
    assert!(page.contains("#### `shaky_size` (unstable)\n"));
    assert!(page.contains(&format!("{warning} Override reason.\n")));
    assert!(page.contains(&format!(
        "### steady\n\n{}\n\nReturns two.\n",
        family_link(32, "steady")
    )));
}

#[test]
fn modules_without_public_constants_overrides_or_aliases_have_no_headings_for_them() {
    let repo = fixture(
        "const hidden = 2u;\noverride secret: u32 = 1u;\nalias Hidden = u32;\npublic fn only() { }",
    );
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    assert!(!page.contains("Constants"));
    assert!(!page.contains("Pipeline overrides"));
    assert!(!page.contains("Type aliases"));
}

#[test]
fn families_stay_under_their_module_even_without_module_comments() {
    let repo = fixture("public fn zebra() {}\npublic fn alpha() {}");
    fs::write(
        repo.path().join("src/shaders/math/other.wesl.j2"),
        "//! Other module.\npublic fn beta() {}",
    )
    .unwrap();
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    let headings: Vec<_> = page.lines().filter(|line| line.starts_with('#')).collect();
    assert_eq!(
        headings,
        vec![
            "# math",
            "## Module `math/example`",
            "### alpha",
            "#### `nibe_gpu::math::example::alpha`",
            "### zebra",
            "#### `nibe_gpu::math::example::zebra`",
            "## Module `math/other`",
            "### beta",
            "#### `nibe_gpu::math::other::beta`",
        ]
    );
    // A family name another module also uses stays under its own module.
    fs::write(
        repo.path().join("src/shaders/math/other.wesl.j2"),
        "public fn alpha() {}",
    )
    .unwrap();
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    let headings: Vec<_> = page.lines().filter(|line| line.starts_with('#')).collect();
    assert_eq!(
        &headings[headings.len() - 3..],
        [
            "## Module `math/other`",
            "### alpha",
            "#### `nibe_gpu::math::other::alpha`",
        ]
    );
}

#[test]
fn a_plain_public_struct_is_listed_with_its_declaration_and_docs() {
    let repo = fixture(
        r#"
/// A plain struct.
public struct Plain { a: u32, b: vec3f }
"#,
    );
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    assert_eq!(
        page,
        r#"<!-- Generated by nibe doc. Do not edit. -->

# math

## Module `math/example`

<p class="nibe-source"><a href="https://github.com/phayes/nibe/blob/master/src/shaders/math/example.wesl.j2" title="View the template src/shaders/math/example.wesl.j2 on GitHub">Source</a></p>

<div id="math-example--struct-plain"></div>

### Plain

<p class="nibe-source"><a href="https://github.com/phayes/nibe/blob/master/shaders/math/example.wesl#L3" title="View the first implementation of Plain on GitHub">Source</a></p>

A plain struct.

<div class="nibe-variants" data-family="Plain" data-axes="">

<div class="nibe-variant" data-qualified-name="nibe_gpu::math::example::Plain">

#### `nibe_gpu::math::example::Plain`

<p class="nibe-source"><a href="https://github.com/phayes/nibe/blob/master/shaders/math/example.wesl#L3" title="View Plain on GitHub">Source</a></p>

```wgsl
public struct Plain {
    a: u32,
    b: vec3f,
}
```

</div>

</div>

"#
    );
}

#[test]
fn struct_fields_are_listed_with_their_attributes_and_docs() {
    let repo = fixture(
        r#"
/// Struct documentation.
@if(subgroups)
public struct Mixed {
    /// First paragraph,
    /// continued.
    ///
    /// Second paragraph.
    documented: f32,
    bare: u32,
    // An ordinary comment is not documentation.
    plain: u32,
    /// Supplied by the implementation.
    @if(subgroups)
    @builtin(subgroup_id)
    id: u32,
}
"#,
    );
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    let expected = r#"#### `nibe_gpu::math::example::Mixed`

<p class="nibe-source"><a href="https://github.com/phayes/nibe/blob/master/shaders/math/example.wesl#L3" title="View Mixed on GitHub">Source</a></p>

```wgsl
@if(subgroups)
public struct Mixed {
    documented: f32,
    bare: u32,
    plain: u32,
    @if(subgroups) @builtin(subgroup_id) id: u32,
}
```

Fields:

- `documented: f32`

  First paragraph,
  continued.

  Second paragraph.

- `bare: u32`

- `plain: u32`

- `@if(subgroups) @builtin(subgroup_id) id: u32`

  Supplied by the implementation.

</div>
"#;
    assert!(page.contains(expected), "{page}");
    assert_eq!(page.matches("Struct documentation.").count(), 1);
    assert!(!page.contains("ordinary comment"));
}

#[test]
fn specialized_structs_render_one_variant_per_type() {
    let repo = fixture(
        r#"
{% for t in types(lanes=1, kind="integer") | reverse %}
/// Shared description.
///
/// Details for `{{ t.name }}`.
{{ variant("Pair", type=t) }}
public struct Pair_{{ t.name }} {
    /// The first value.
    first: {{ t.wgsl }},
    second: {{ t.wgsl }},
}
{% endfor %}
"#,
    );
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    // The reference should list `i32` before `u32`, following the type order in
    // `src/types.toml`, even though the template declares the `u32` version first.
    // The family links to the `u32` version, which comes first in the module.
    let expected = r#"<div id="math-example--struct-family-pair"></div>

### Pair

<p class="nibe-source"><a href="https://github.com/phayes/nibe/blob/master/shaders/math/example.wesl#L7" title="View the first implementation of Pair on GitHub">Source</a></p>

Shared description.

<div class="nibe-variants" data-family="Pair" data-axes="type">

<div class="nibe-variant" id="math-example--struct-pair_i32" data-type="i32" data-qualified-name="nibe_gpu::math::example::Pair_i32">

#### `nibe_gpu::math::example::Pair_i32`

<p class="nibe-source"><a href="https://github.com/phayes/nibe/blob/master/shaders/math/example.wesl#L18" title="View Pair_i32 on GitHub">Source</a></p>

```wgsl
public struct Pair_i32 {
    first: i32,
    second: i32,
}
```

Details for `i32`.

Fields:

- `first: i32`

  The first value.

- `second: i32`

</div>

<div class="nibe-variant" id="math-example--struct-pair_u32" data-type="u32" data-qualified-name="nibe_gpu::math::example::Pair_u32">

#### `nibe_gpu::math::example::Pair_u32`

<p class="nibe-source"><a href="https://github.com/phayes/nibe/blob/master/shaders/math/example.wesl#L7" title="View Pair_u32 on GitHub">Source</a></p>

```wgsl
public struct Pair_u32 {
    first: u32,
    second: u32,
}
```

Details for `u32`.

Fields:

- `first: u32`

  The first value.

- `second: u32`

</div>

</div>

"#;
    assert!(page.ends_with(expected), "{page}");
    assert!(!page.contains("@family"));
    assert!(!page.contains("@variant"));
}

#[test]
fn structs_sit_between_constants_and_functions_and_private_ones_are_omitted() {
    let repo = fixture(
        r#"
public fn alpha() { }
/// Private documentation.
struct Hidden { a: u32 }
public struct Zeta { a: u32 }
public struct Beta { a: u32 }
public const first = 1u;
"#,
    );
    fs::write(
        repo.path().join("src/shaders/math/example.test.wesl.j2"),
        "public struct OnlyInTests { a: u32 }",
    )
    .unwrap();
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    let headings: Vec<_> = page.lines().filter(|line| line.starts_with('#')).collect();
    assert_eq!(
        headings,
        vec![
            "# math",
            "## Module `math/example`",
            "### Constants",
            "#### `first`",
            "### Beta",
            "#### `nibe_gpu::math::example::Beta`",
            "### Zeta",
            "#### `nibe_gpu::math::example::Zeta`",
            "### alpha",
            "#### `nibe_gpu::math::example::alpha`",
        ]
    );
    assert!(!page.contains("Hidden"));
    assert!(!page.contains("Private documentation"));
    assert!(!page.contains("OnlyInTests"));
}

#[test]
fn dimension_families_render_dim_panels_in_dimension_order() {
    let repo = fixture(
        "/// Shared description.\n/// @family cell_64\n/// @variant dim=3d\n\
         public fn cell_3d_64(point: vec3f) -> vec3u { return vec3u(point); }\n\
         /// Shared description.\n/// @family cell_64\n/// @variant dim=2d\n\
         public fn cell_2d_64(point: vec2f) -> vec2u { return vec2u(point); }",
    );
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    assert!(page.contains("data-family=\"cell_64\" data-axes=\"dim\""));
    assert!(page.contains(
        "<div class=\"nibe-variant\" id=\"math-example--fn-cell_2d_64\" data-dim=\"2d\" \
         data-qualified-name=\"nibe_gpu::math::example::cell_2d_64\">"
    ));
    assert!(page.find("data-dim=\"2d\"").unwrap() < page.find("data-dim=\"3d\"").unwrap());
    assert!(!page.contains("data-type"));
    assert_eq!(page.matches("Shared description.").count(), 1);
}

#[test]
fn two_axis_families_render_both_values_in_dimension_then_type_order() {
    let version = |dim: &str, ty: &str| {
        format!(
            "/// Shared description.\n/// @family Cell\n/// @variant dim={dim} type={ty}\n\
             public struct Cell_{dim}_{ty} {{ low: {ty} }}\n"
        )
    };
    // Declared out of order: by type first, and 3D before 2D.
    let source = [("3d", "u32"), ("2d", "u32"), ("3d", "f32"), ("2d", "f32")]
        .map(|(dim, ty)| version(dim, ty))
        .concat();
    let repo = fixture(&source);
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    assert!(page.contains("data-family=\"Cell\" data-axes=\"dim type\""));
    assert!(page.contains(
        "<div class=\"nibe-variant\" id=\"math-example--struct-cell_3d_u32\" \
         data-dim=\"3d\" data-type=\"u32\" \
         data-qualified-name=\"nibe_gpu::math::example::Cell_3d_u32\">"
    ));
    let order: Vec<_> = ["Cell_2d_f32", "Cell_2d_u32", "Cell_3d_f32", "Cell_3d_u32"]
        .map(|name| page.find(&format!("example::{name}\">")).unwrap())
        .into();
    assert!(order.is_sorted(), "{order:?}");
    assert_eq!(page.matches("Shared description.").count(), 1);
}

#[test]
fn family_conflicts_name_the_module_and_both_declarations() {
    let repo = fixture("public fn alpha() {}");
    let other = repo.path().join("src/shaders/math/other.wesl.j2");
    for (example, expected) in [
        (
            "/// @family sample\n/// @variant type=u32\npublic struct S { a: u32 }\n\
             /// @family sample\n/// @variant type=f32\npublic fn f() {}",
            "math/example: family sample names both struct S and function f",
        ),
        (
            "/// @family sample\n/// @variant type=u32\npublic struct S { a: u32 }\n\
             /// @family sample\n/// @variant type=u32\npublic struct T { a: u32 }",
            "math/example: structs S and T are both the u32 variant of family sample",
        ),
        (
            "/// @family sample\n/// @variant type=u32\npublic fn f() {}\n\
             /// @family sample\n/// @variant type=u32\npublic fn g() {}",
            "math/example: functions f and g are both the u32 variant of family sample",
        ),
        (
            "public fn sample() {}\n/// @family sample\n/// @variant type=u32\npublic fn f() {}",
            "math/example: family sample mixes untagged and type variants: \
             functions sample and f",
        ),
        (
            "/// @family sample\n/// @variant type=vec2f\npublic fn f() {}\n\
             /// @family sample\n/// @variant dim=3d\npublic fn g() {}",
            "math/example: family sample mixes type and dim variants: functions f and g",
        ),
        (
            "/// @family sample\n/// @variant dim=2d\npublic fn f() {}\n\
             /// @family sample\n/// @variant dim=2d\npublic fn g() {}",
            "math/example: functions f and g are both the 2d variant of family sample",
        ),
        (
            "/// @family sample\n/// @variant type=u32\npublic fn sample_u32() {}",
            "math/example: function sample_u32 is the only version of family sample; \
             remove its @family and @variant tags and name it without `_u32`",
        ),
        (
            "/// @family sample\n/// @variant type=u32\npublic fn sample_u32() {}\n\
             /// @family sample\n/// @variant type=i32\npublic fn sample_int() {}",
            "math/example: function sample_int is the i32 version of family sample, \
             so its name must contain `_i32`",
        ),
        (
            "/// @family cell\n/// @variant dim=2d\npublic struct Cell_2d { a: u32 }\n\
             /// @family cell\n/// @variant dim=3d\npublic struct Cell_3dx { a: u32 }",
            "math/example: struct Cell_3dx is the 3d version of family cell, \
             so its name must contain `_3d`",
        ),
        (
            "/// @family sample\n/// @variant dim=2d type=f32\npublic fn sample_2d_f32() {}\n\
             /// @family sample\n/// @variant dim=3d type=f32\npublic fn sample_3d_f32() {}",
            "math/example: every version of family sample has type f32; tag only \
             what differs between them and name them without `_f32`",
        ),
        (
            "/// @family sample\n/// @variant dim=2d type=f32\npublic fn sample_2d_f32() {}\n\
             /// @family sample\n/// @variant dim=2d type=u32\npublic fn sample_2d_u32() {}",
            "math/example: every version of family sample has dim 2d; tag only \
             what differs between them and name them without `_2d`",
        ),
        (
            "/// @family sample\n/// @variant dim=2d type=f32\npublic fn sample_2d_f32() {}\n\
             /// @family sample\n/// @variant dim=3d type=u32\npublic fn sample_3d() {}",
            "math/example: function sample_3d is the 3d u32 version of family sample, \
             so its name must contain `_u32`",
        ),
        (
            "/// @family sample\n/// @variant dim=2d type=f32\npublic fn sample_2d_f32() {}\n\
             /// @family sample\n/// @variant dim=3d\npublic fn sample_3d() {}",
            "math/example: family sample mixes dim type and dim variants: \
             functions sample_2d_f32 and sample_3d",
        ),
        (
            "/// @family sample\n/// @variant type=f32 dim=2d\npublic fn f() {}",
            "f: expected @variant type=NAME, @variant dim=Nd, or @variant dim=Nd type=NAME",
        ),
        (
            "/// @family sample\n/// @variant dim=5d\npublic fn f() {}",
            "f: unknown variant dimension \"5d\"; use 1d, 2d, 3d or 4d",
        ),
        (
            "/// @family sample\n/// @variant lanes=2\npublic fn f() {}",
            "f: expected @variant type=NAME, @variant dim=Nd, or @variant dim=Nd type=NAME",
        ),
    ] {
        fs::write(
            repo.path().join("src/shaders/math/example.wesl.j2"),
            example,
        )
        .unwrap();
        let result = run(repo.path(), "doc");
        assert!(!result.status.success(), "accepted {example}");
        let stderr = String::from_utf8_lossy(&result.stderr);
        assert!(stderr.contains(expected), "{stderr}");
    }

    // Modules on one page may reuse a name: each module documents its own family,
    // and each member keeps its own qualified name and declaration.
    fs::write(
        repo.path().join("src/shaders/math/example.wesl.j2"),
        "/// Example alpha.\npublic fn alpha() {}",
    )
    .unwrap();
    fs::write(&other, "/// Other alpha.\npublic struct alpha { a: u32 }").unwrap();
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    let other_module = page.find("## Module `math/other`").unwrap();
    let (example_part, other_part) = page.split_at(other_module);
    assert!(example_part.contains("#### `nibe_gpu::math::example::alpha`"));
    assert!(example_part.contains("Example alpha."));
    assert!(!example_part.contains("Other alpha."));
    assert!(other_part.contains("#### `nibe_gpu::math::other::alpha`"));
    assert!(other_part.contains("Other alpha."));
    assert!(other_part.contains("struct alpha"));
}

#[test]
fn struct_fields_keep_nested_types_sizes_and_docs_across_a_blank_line() {
    let repo = fixture(
        r#"
/// Struct documentation.

public struct Layout {
    /// Four lanes.

    lanes: array<vec4<u32>, 4>,
    /// A shared counter.
    counter: atomic<u32>,
    /// Padded to 16 bytes.
    @size(16)
    padded: f32,
}
"#,
    );
    success(run(repo.path(), "doc"));
    let page = fs::read_to_string(repo.path().join("docs/lib/math.md")).unwrap();
    let expected = r#"### Layout

<p class="nibe-source"><a href="https://github.com/phayes/nibe/blob/master/shaders/math/example.wesl#L4" title="View the first implementation of Layout on GitHub">Source</a></p>

Struct documentation.

<div class="nibe-variants" data-family="Layout" data-axes="">

<div class="nibe-variant" data-qualified-name="nibe_gpu::math::example::Layout">

#### `nibe_gpu::math::example::Layout`

<p class="nibe-source"><a href="https://github.com/phayes/nibe/blob/master/shaders/math/example.wesl#L4" title="View Layout on GitHub">Source</a></p>

```wgsl
public struct Layout {
    lanes: array<vec4<u32>, 4>,
    counter: atomic<u32>,
    @size(16) padded: f32,
}
```

Fields:

- `lanes: array<vec4<u32>, 4>`

  Four lanes.

- `counter: atomic<u32>`

  A shared counter.

- `@size(16) padded: f32`

  Padded to 16 bytes.

</div>

</div>

"#;
    assert!(page.ends_with(expected), "{page}");
}

/// Writes `source` as the template of the library module at `path`, such as
/// `math/other`, in the fixture repository `repo`.
fn module(repo: &TempDir, path: &str, source: &str) {
    let file = repo.path().join(format!("src/shaders/{path}.wesl.j2"));
    fs::create_dir_all(file.parent().unwrap()).unwrap();
    fs::write(file, source).unwrap();
}

/// Returns the generated reference page `name`, such as `math.md`.
fn page(repo: &TempDir, name: &str) -> String {
    fs::read_to_string(repo.path().join("docs/lib").join(name)).unwrap()
}

const LINKED: &str = r#"//! Start with [`example`] or [`Pair`].
{% for t in types(lanes=1, kind="integer") | reverse %}
/// Returns `value`. See [`example`] for the family and [`Count`] for the alias.
///
/// The [`example_{{ t.name }}`] version.
{{ variant("example", type=t) }}
public fn example_{{ t.name }}(value: {{ t.wgsl }}) -> {{ t.wgsl }} { return value; }
{% endfor %}
{% for t in types(lanes=1, kind="integer") %}
/// A pair. Measure it with [area](nibe_gpu::geom::shape::area).
{{ variant("Pair", type=t) }}
public struct Pair_{{ t.name }} {
    /// Counted by [`LIMIT`].
    first: {{ t.wgsl }},
}
{% endfor %}
/// A count.
public alias Count = u32;
/// The largest count.
public const LIMIT = 4u;
/// Ties the [`example_i32`] version to [`Pair_u32`].
public fn solo() {}
"#;

#[test]
fn symbol_links_reach_families_variants_items_and_other_sections() {
    let repo = fixture(LINKED);
    module(
        &repo,
        "geom/shape",
        "/// Returns an area.\npublic fn area() -> f32 { return 1.0; }",
    );
    success(run(repo.path(), "doc"));
    let math = page(&repo, "math.md");

    // Each link points at the page and anchor of the target it names.
    for expected in [
        "Start with [`example`](math.md#math-example--fn-family-example) \
         or [`Pair`](math.md#math-example--struct-family-pair).",
        "See [`example`](math.md#math-example--fn-family-example) for the family \
         and [`Count`](math.md#math-example--alias-count) for the alias.",
        "The [`example_u32`](math.md#math-example--fn-example_u32) version.",
        "The [`example_i32`](math.md#math-example--fn-example_i32) version.",
        "Measure it with [area](geom.md#geom-shape--fn-area).",
        "  Counted by [`LIMIT`](math.md#math-example--const-limit).",
        "Ties the [`example_i32`](math.md#math-example--fn-example_i32) version \
         to [`Pair_u32`](math.md#math-example--struct-pair_u32).",
    ] {
        assert!(math.contains(expected), "missing {expected:?} in {math}");
    }

    // Each anchor sits just before its heading, or on its variant's panel.
    for expected in [
        "<div id=\"math-example--fn-family-example\"></div>\n\n### example\n",
        "<div id=\"math-example--struct-family-pair\"></div>\n\n### Pair\n",
        "<div id=\"math-example--alias-count\"></div>\n\n#### `Count`\n",
        "<div id=\"math-example--const-limit\"></div>\n\n#### `LIMIT`\n",
        "<div class=\"nibe-variant\" id=\"math-example--fn-example_u32\" data-type=\"u32\" \
         data-qualified-name=\"nibe_gpu::math::example::example_u32\">\n\n\
         #### `nibe_gpu::math::example::example_u32`",
        "<div class=\"nibe-variant\" id=\"math-example--struct-pair_u32\" data-type=\"u32\" \
         data-qualified-name=\"nibe_gpu::math::example::Pair_u32\">",
    ] {
        assert!(math.contains(expected), "missing {expected:?} in {math}");
    }
    assert!(
        page(&repo, "geom.md").contains("<div id=\"geom-shape--fn-area\"></div>\n\n### area\n")
    );
}

#[test]
fn shared_links_appear_once_and_variant_links_stay_with_their_variant() {
    let repo = fixture(LINKED);
    module(
        &repo,
        "geom/shape",
        "public fn area() -> f32 { return 1.0; }",
    );
    success(run(repo.path(), "doc"));
    let math = page(&repo, "math.md");
    let shared = "See [`example`](math.md#math-example--fn-family-example) for the family";
    assert_eq!(math.matches(shared).count(), 1);
    // The shared paragraph comes before the panels; each version's own link
    // is inside its own panel.
    let panels = math.find("data-family=\"example\"").unwrap();
    assert!(math.find(shared).unwrap() < panels);
    for ty in ["i32", "u32"] {
        let panel = math
            .find(&format!("id=\"math-example--fn-example_{ty}\""))
            .unwrap();
        let end = panel + math[panel..].find("</div>").unwrap();
        assert!(
            math[panel..end].contains(&format!(
                "The [`example_{ty}`](math.md#math-example--fn-example_{ty}) version."
            )),
            "{}",
            &math[panel..end]
        );
    }
}

#[test]
fn identical_names_in_different_modules_link_to_their_own_module() {
    let repo = fixture(
        "/// Calls [`twin`], not [the other](nibe_gpu::math::other::twin).\npublic fn twin() {}",
    );
    module(
        &repo,
        "math/other",
        "/// Calls [`twin`].\npublic fn twin() {}",
    );
    success(run(repo.path(), "doc"));
    let math = page(&repo, "math.md");
    assert!(math.contains(
        "Calls [`twin`](math.md#math-example--fn-twin), \
         not [the other](math.md#math-other--fn-twin)."
    ));
    assert!(math.contains("Calls [`twin`](math.md#math-other--fn-twin)."));
    assert!(math.contains("<div id=\"math-example--fn-twin\"></div>\n\n### twin\n"));
    assert!(math.contains("<div id=\"math-other--fn-twin\"></div>\n\n### twin\n"));
}

#[test]
fn a_singleton_family_and_its_declaration_are_one_target() {
    let repo = fixture("/// Pairs with [`single`].\npublic fn single() {}\n");
    success(run(repo.path(), "doc"));
    let math = page(&repo, "math.md");
    assert!(math.contains("Pairs with [`single`](math.md#math-example--fn-single)."));
    // The anchor is at the heading; the panel needs none of its own.
    assert!(math.contains("<div id=\"math-example--fn-single\"></div>\n\n### single\n"));
    assert!(math.contains(
        "<div class=\"nibe-variant\" data-qualified-name=\"nibe_gpu::math::example::single\">"
    ));
    assert_eq!(math.matches("id=\"math-example--fn-single\"").count(), 1);
}

#[test]
fn markdown_that_is_not_a_symbol_link_is_left_alone() {
    let text = "Plain `twin`, [0, `t`], [`t`, 1], [`a + b`], [prose] and \
                [issues](../known_issues.md#fast-math-on-metal), \
                [web](https://example.com), [ref][docs] and [`defined`].\n\
                ///\n\
                /// ```wgsl\n\
                /// let x = [`twin`];\n\
                /// ```\n\
                ///\n\
                /// [docs]: https://example.com/docs\n\
                /// [`defined`]: https://example.com/defined";
    let repo = fixture(&format!("/// {text}\npublic fn twin() {{}}"));
    success(run(repo.path(), "doc"));
    let math = page(&repo, "math.md");
    let expected = text.replace("\n///\n", "\n\n").replace("\n/// ", "\n");
    assert!(math.contains(&expected), "missing {expected:?} in {math}");
    assert!(!math.contains("](math.md#"));
}

#[test]
fn anchors_survive_reordering_and_unstable_labels() {
    const STABLE: &str = r#"
{% for t in types(lanes=1, kind="integer") %}
/// Doc.
{{ variant("example", type=t) }}
public fn example_{{ t.name }}() {}
{% endfor %}
/// Doc.
public struct Plain { a: u32 }
/// Doc.
public const LIMIT = 1u;
"#;
    const MOVED: &str = r#"{% from "unstable.j2" import unstable -%}
/// Doc.
///
{{ unstable("Reason.") }}
public const LIMIT = 1u;
{{ unstable("Reason.") }}
public struct Plain { a: u32 }
{% for t in types(lanes=1, kind="integer") | reverse %}
/// Doc.
///
{{ unstable("Reason.") }}
{{ variant("example", type=t) }}
public fn example_{{ t.name }}() {}
{% endfor %}
"#;
    let ids = |page: &str| -> Vec<String> {
        let mut ids: Vec<_> = page
            .match_indices(" id=\"")
            .map(|(index, _)| {
                let rest = &page[index + 5..];
                rest[..rest.find('"').unwrap()].to_owned()
            })
            .collect();
        ids.sort();
        ids
    };
    let repo = fixture(STABLE);
    fs::copy(
        Path::new(env!("CARGO_MANIFEST_DIR")).join("src/shaders/unstable.j2"),
        repo.path().join("src/shaders/unstable.j2"),
    )
    .unwrap();
    success(run(repo.path(), "doc"));
    let expected = [
        "math-example--const-limit",
        "math-example--fn-example_i32",
        "math-example--fn-example_u32",
        "math-example--fn-family-example",
        "math-example--struct-plain",
    ];
    assert_eq!(ids(&page(&repo, "math.md")), expected);
    module(&repo, "math/example", MOVED);
    success(run(repo.path(), "doc"));
    let math = page(&repo, "math.md");
    assert!(math.contains("### example (unstable)"));
    assert_eq!(ids(&math), expected);
    assert!(math.contains(
        "<div id=\"math-example--fn-family-example\"></div>\n\n### example (unstable)\n"
    ));
}

#[test]
fn broken_links_fail_doc_and_check_and_leave_output_untouched() {
    let repo = fixture("public fn f() {}");
    module(&repo, "math/other", "public fn elsewhere() {}");
    success(run(repo.path(), "generate"));
    success(run(repo.path(), "doc"));
    let before = fs::read(repo.path().join("docs/lib/math.md")).unwrap();
    for (source, expected) in [
        (
            "public fn f() {}\n/// Calls\n/// [`missing`].\npublic fn g() {}",
            "shaders/math/example.wesl:4: link [`missing`] in function g of module \
             math/example: cannot resolve `missing`: module math/example documents \
             nothing named missing",
        ),
        (
            "fn hidden() {}\n/// See [`hidden`].\npublic fn f() {}",
            "shaders/math/example.wesl:3: link [`hidden`] in function f of module \
             math/example: cannot resolve `hidden`: hidden is private to module \
             math/example",
        ),
        (
            "/// Uses [`sample`].\n{{ variant('sample', type='u32') }}\npublic fn f_u32() {}\n\
             {{ variant('sample', type='i32') }}\npublic fn f_i32() {}\n\
             public const sample = 1u;",
            "cannot resolve `sample`: sample is ambiguous in module math/example: \
             it names a constant and a function family",
        ),
        (
            "/// Uses [`elsewhere`].\npublic fn f() {}",
            "cannot resolve `elsewhere`: module math/example documents nothing named elsewhere",
        ),
        (
            "/// Uses [`workgroup::context::WORKGROUP_SIZE`].\npublic fn f() {}",
            "cannot resolve `workgroup::context::WORKGROUP_SIZE`: only items of this module \
             and nibe_gpu:: paths can be linked",
        ),
        (
            "//! See [it](nibe_gpu::math::nowhere::f).\npublic fn f() {}",
            "shaders/math/example.wesl:2: link [it](nibe_gpu::math::nowhere::f) in the module \
             introduction of module math/example: cannot resolve `nibe_gpu::math::nowhere::f`: \
             there is no library module math/nowhere",
        ),
        (
            "/// Part of [the module](nibe_gpu::math).\npublic fn f() {}",
            "cannot resolve `nibe_gpu::math`: links can name items, but not modules",
        ),
        (
            "public struct S {\n    /// Counted by [`N`].\n    a: u32,\n}",
            "shaders/math/example.wesl:3: link [`N`] in field S.a of module math/example",
        ),
        (
            "/// Same [x](f \"title\").\npublic fn f() {}",
            "write a link to f as [text](f)",
        ),
        (
            "public const X = 1u;\npublic const x = 2u;",
            "math.md: constant X in module math/example and constant x in module \
             math/example would share the anchor #math-example--const-x",
        ),
    ] {
        module(&repo, "math/example", source);
        let result = run(repo.path(), "doc");
        assert!(!result.status.success(), "doc accepted {source}");
        let stderr = String::from_utf8_lossy(&result.stderr);
        assert!(stderr.contains(expected), "{stderr}");
        assert_eq!(
            before,
            fs::read(repo.path().join("docs/lib/math.md")).unwrap()
        );

        // `check` reports the same problem in the generated library.
        success(run(repo.path(), "generate"));
        let result = run(repo.path(), "check");
        assert!(!result.status.success(), "check accepted {source}");
        let stderr = String::from_utf8_lossy(&result.stderr);
        assert!(stderr.contains(expected), "{stderr}");
        assert_eq!(
            before,
            fs::read(repo.path().join("docs/lib/math.md")).unwrap()
        );
    }
}

#[test]
fn every_broken_link_is_reported() {
    let repo = fixture("/// See [`one`] and [`two`].\npublic fn f() {}");
    let result = run(repo.path(), "doc");
    assert!(!result.status.success());
    let stderr = String::from_utf8_lossy(&result.stderr);
    assert!(
        stderr.contains("2 broken documentation link(s)"),
        "{stderr}"
    );
    assert!(stderr.contains("cannot resolve `one`") && stderr.contains("cannot resolve `two`"));
}

#[test]
fn indented_code_in_comments_is_not_a_link() {
    let repo = fixture("/// Example:\n///\n///     let x = [`missing`];\npublic fn f() {}");
    success(run(repo.path(), "doc"));
    assert!(page(&repo, "math.md").contains("Example:\n\n    let x = [`missing`];\n"));
}

#[test]
fn code_spans_with_longer_fences_or_padding_are_links() {
    let repo = fixture("/// See [``f``] and [`` f ``].\npublic fn f() {}");
    success(run(repo.path(), "doc"));
    assert!(page(&repo, "math.md").contains(
        "See [``f``](math.md#math-example--fn-f) and [`` f ``](math.md#math-example--fn-f)."
    ));
}

#[test]
fn links_in_constant_override_and_alias_docs_resolve() {
    let repo = fixture(
        "/// Sized by [`size`].\npublic const LIMIT = 1u;\n\
         /// At most [`LIMIT`].\npublic override size: u32 = 1u;\n\
         /// Holds [`size`] words.\npublic alias Words = array<u32, size>;\n",
    );
    success(run(repo.path(), "generate"));
    success(run(repo.path(), "check"));
    success(run(repo.path(), "doc"));
    let math = page(&repo, "math.md");
    for expected in [
        "Sized by [`size`](math.md#math-example--override-size).",
        "At most [`LIMIT`](math.md#math-example--const-limit).",
        "Holds [`size`](math.md#math-example--override-size) words.",
        "<div id=\"math-example--override-size\"></div>\n\n#### `size`\n",
    ] {
        assert!(math.contains(expected), "missing {expected:?} in {math}");
    }
}

#[test]
fn each_broken_link_reports_its_own_line() {
    let repo = fixture("/// See [`missing`].\n/// Again [`missing`].\npublic fn f() {}");
    let result = run(repo.path(), "doc");
    assert!(!result.status.success());
    let stderr = String::from_utf8_lossy(&result.stderr);
    assert!(
        stderr.contains("shaders/math/example.wesl:2: link"),
        "{stderr}"
    );
    assert!(
        stderr.contains("shaders/math/example.wesl:3: link"),
        "{stderr}"
    );
}

#[test]
fn conditional_items_with_one_name_share_one_anchor() {
    let repo = fixture(
        "/// With subgroups.\n@if(subgroups)\npublic const LIMIT = 1u;\n\
         /// Without subgroups.\n@else\npublic const LIMIT = 2u;\n\
         /// At most [`LIMIT`].\npublic fn f() {}\n",
    );
    success(run(repo.path(), "generate"));
    success(run(repo.path(), "check"));
    success(run(repo.path(), "doc"));
    let math = page(&repo, "math.md");
    // Both definitions are listed; the anchor is on the first.
    assert_eq!(math.matches("id=\"math-example--const-limit\"").count(), 1);
    let anchor = math
        .find("<div id=\"math-example--const-limit\"></div>")
        .unwrap();
    assert!(anchor < math.find("With subgroups.").unwrap());
    assert!(math.find("With subgroups.").unwrap() < math.find("Without subgroups.").unwrap());
    assert!(math.contains("At most [`LIMIT`](math.md#math-example--const-limit)."));
}

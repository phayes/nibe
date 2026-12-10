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
         #### `tunable`\n\n```wgsl\npublic override tunable: u32 = 1u;\n```\n\n\
         Override documentation.\n"
    ));
    assert!(page.contains(
        "### Type aliases\n\nModule: `nibe_gpu::math::example`\n\n\
         #### `Buffer`\n\n```wgsl\npublic alias Buffer = array<u32, tunable>;\n```\n\n\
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
    let expected = r#"### Pair

<p class="nibe-source"><a href="https://github.com/phayes/nibe/blob/master/shaders/math/example.wesl#L7" title="View the first implementation of Pair on GitHub">Source</a></p>

Shared description.

<div class="nibe-variants" data-family="Pair" data-axes="type">

<div class="nibe-variant" data-type="i32" data-qualified-name="nibe_gpu::math::example::Pair_i32">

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

<div class="nibe-variant" data-type="u32" data-qualified-name="nibe_gpu::math::example::Pair_u32">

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
            "math/example: family sample mixes typed and untyped variants: \
             functions sample and f",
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

use std::{
    fs,
    path::Path,
    process::{Command, Output},
};
use tempfile::TempDir;

fn fixture() -> TempDir {
    let temp = tempfile::tempdir().unwrap();
    let source = Path::new(env!("CARGO_MANIFEST_DIR"));
    for name in [
        "Cargo.toml",
        "wesl.toml",
        "src/types.toml",
        "src/shaders/testing/scratch.j2",
        "tests/shaders/workgroup.wesl",
        "tests/shaders/workgroup_dimensional.wesl",
        "tests/shaders/reduce_sum_dimensional.wesl",
        "src/shaders/math/integer/division.wesl.j2",
        "src/shaders/math/integer/div_ceil.test.wesl.j2",
        "src/shaders/math/float/comparison.wesl.j2",
        "src/shaders/math/float/comparison.test.wesl.j2",
        "src/shaders/collectives/reduce.wesl.j2",
        "src/shaders/collectives/reduce.test.wesl.j2",
        "src/shaders/collectives/scratch_words.j2",
        "src/shaders/collectives/ops.j2",
        "src/shaders/bits/float/ordered.wesl.j2",
        "src/shaders/bits/float/classify.wesl.j2",
        "src/shaders/testing/f32_bits.j2",
        "src/shaders/testing/long_division.j2",
        "src/shaders/identity.j2",
    ] {
        let destination = temp.path().join(name);
        fs::create_dir_all(destination.parent().unwrap()).unwrap();
        fs::copy(source.join(name), destination).unwrap();
    }
    temp
}

fn run(root: &Path, args: &[&str]) -> Output {
    Command::new(env!("CARGO_BIN_EXE_nibe"))
        .current_dir(root)
        .args(args)
        .output()
        .unwrap()
}

fn success(output: Output) {
    assert!(
        output.status.success(),
        "stdout: {}\nstderr: {}",
        String::from_utf8_lossy(&output.stdout),
        String::from_utf8_lossy(&output.stderr)
    );
}

#[test]
fn generation_is_deterministic_and_removes_stale_files() {
    let repo = fixture();
    success(run(repo.path(), &["generate"]));
    let generated = repo.path().join("shaders/math/integer/division.wesl");
    let content = fs::read(&generated).unwrap();
    let modified = fs::metadata(&generated).unwrap().modified().unwrap();
    fs::write(repo.path().join("shaders/obsolete.wesl"), "stale").unwrap();
    success(run(&repo.path().join("src/shaders/math"), &["generate"]));
    assert_eq!(content, fs::read(&generated).unwrap());
    assert_eq!(
        modified,
        fs::metadata(&generated).unwrap().modified().unwrap()
    );
    assert!(!repo.path().join("shaders/obsolete.wesl").exists());
    let mut math: Vec<_> = fs::read_dir(repo.path().join("shaders/math/integer"))
        .unwrap()
        .map(|entry| entry.unwrap().file_name())
        .collect();
    math.sort();
    assert_eq!(
        math,
        ["div_ceil.test.wesl", "division.wesl"],
        "test templates are generated beside the library with their .test marker"
    );
    success(run(repo.path(), &["check"]));
}

#[test]
fn freshness_checks_do_not_mutate_sources_and_packaging_rejects_stale_output() {
    let repo = fixture();
    success(run(repo.path(), &["generate"]));
    let generated = repo.path().join("shaders/math/integer/division.wesl");
    fs::write(&generated, "stale").unwrap();
    for args in [
        vec!["check"],
        vec!["package", "cargo"],
        vec!["package", "npm"],
    ] {
        let output = run(repo.path(), &args);
        assert!(!output.status.success());
        assert!(String::from_utf8_lossy(&output.stderr).contains("stale"));
        assert_eq!(fs::read_to_string(&generated).unwrap(), "stale");
        assert!(!repo.path().join("target/nibe-package").exists());
    }
}

#[test]
fn undefined_template_variables_leave_outputs_intact() {
    let repo = fixture();
    success(run(repo.path(), &["generate"]));
    let generated = repo.path().join("shaders/math/integer/division.wesl");
    let original = fs::read(&generated).unwrap();
    fs::write(
        repo.path().join("src/shaders/broken.wesl.j2"),
        "{{ missing }}",
    )
    .unwrap();
    assert!(!run(repo.path(), &["generate"]).status.success());
    assert_eq!(original, fs::read(generated).unwrap());
    assert!(!repo.path().join("shaders/broken.wesl").exists());
}

#[test]
fn includes_are_root_relative_and_not_emitted() {
    let repo = fixture();
    fs::write(repo.path().join("src/shaders/shared.j2"), "// included\r\n").unwrap();
    fs::write(
        repo.path().join("src/shaders/math/example.wesl.j2"),
        "{% include 'shared.j2' %}",
    )
    .unwrap();
    success(run(repo.path(), &["generate"]));
    let generated = fs::read_to_string(repo.path().join("shaders/math/example.wesl")).unwrap();
    assert!(generated.contains("// included\n"));
    assert!(!generated.contains('\r'));
    assert!(!repo.path().join("shaders/shared").exists());
}

#[test]
fn invalid_and_duplicate_types_are_rejected() {
    for invalid in [
        "bits = 16",
        "lanes = 0",
        "wgsl = \"wrong\"",
        "zero = \"wrong\"",
    ] {
        let repo = fixture();
        let path = repo.path().join("src/types.toml");
        let source = fs::read_to_string(&path).unwrap();
        let key = invalid.split(" = ").next().unwrap();
        let old = source
            .lines()
            .find(|line| line.starts_with(&format!("{key} =")))
            .unwrap();
        fs::write(path, source.replacen(old, invalid, 1)).unwrap();
        assert!(
            !run(repo.path(), &["generate"]).status.success(),
            "accepted {invalid}"
        );
    }
    let repo = fixture();
    let path = repo.path().join("src/types.toml");
    let source = fs::read_to_string(&path).unwrap();
    fs::write(path, format!("{source}\n[types.f32]\nwgsl = \"f32\"\n")).unwrap();
    assert!(!run(repo.path(), &["generate"]).status.success());
}

#[test]
fn check_fails_when_a_fixture_does_not_link() {
    let repo = fixture();
    success(run(repo.path(), &["generate"]));
    fs::create_dir_all(repo.path().join("tests/shaders")).unwrap();
    fs::write(
        repo.path().join("tests/shaders/missing_import.wesl"),
        "import nibe_gpu::no_such_module::nothing;\n@compute @workgroup_size(1) fn main() { nothing(); }",
    )
    .unwrap();
    assert!(!run(repo.path(), &["check"]).status.success());
}

// Read every file under `dir`, returning relative paths and contents sorted by path.
fn wgsl_files(dir: &Path) -> Vec<(String, String)> {
    let mut files: Vec<_> = walkdir::WalkDir::new(dir)
        .into_iter()
        .map(|entry| entry.unwrap())
        .filter(|entry| entry.file_type().is_file())
        .map(|entry| {
            let relative = entry.path().strip_prefix(dir).unwrap();
            (
                relative.to_string_lossy().replace('\\', "/"),
                fs::read_to_string(entry.path()).unwrap(),
            )
        })
        .collect();
    files.sort();
    files
}

#[test]
fn emit_wgsl_writes_every_module_and_fixture_in_both_modes() {
    let repo = fixture();
    let out = repo.path().join("out");
    let output = run(repo.path(), &["emit-wgsl", "out"]);
    assert!(String::from_utf8_lossy(&output.stdout).contains("Wrote 16 WGSL file(s)"));
    success(output);

    // Expect five library modules and three consumer fixtures in each mode.
    let files = wgsl_files(&out);
    let names: Vec<&str> = files.iter().map(|(name, _)| name.as_str()).collect();
    let per_mode = [
        "fixtures/reduce_sum_dimensional.wgsl",
        "fixtures/workgroup.wgsl",
        "fixtures/workgroup_dimensional.wgsl",
        "library/bits/float/classify.wgsl",
        "library/bits/float/ordered.wgsl",
        "library/collectives/reduce.wgsl",
        "library/math/float/comparison.wgsl",
        "library/math/integer/division.wgsl",
    ];
    let expected: Vec<String> = ["plain", "subgroups"]
        .iter()
        .flat_map(|mode| per_mode.iter().map(move |name| format!("{mode}/{name}")))
        .collect();
    assert_eq!(names, expected);

    // Enabling subgroups must include the subgroup reduction builtin and its
    // subgroup inputs; disabling subgroups must exclude both.
    let content = |name: &str| &files.iter().find(|(file, _)| file == name).unwrap().1;
    let reduction = "library/collectives/reduce.wgsl";
    assert!(!content(&format!("plain/{reduction}")).contains("subgroupAdd("));
    assert!(content(&format!("subgroups/{reduction}")).contains("subgroupAdd("));
    let fixture = "fixtures/reduce_sum_dimensional.wgsl";
    assert!(!content(&format!("plain/{fixture}")).contains("@builtin(num_subgroups)"));
    assert!(content(&format!("subgroups/{fixture}")).contains("@builtin(num_subgroups)"));

    // Check the functions that start shader execution: the reduction fixture
    // has one, and the library has none.
    assert_eq!(
        content(&format!("plain/{fixture}"))
            .matches("@compute")
            .count(),
        1
    );
    assert!(!content(&format!("plain/{reduction}")).contains("@compute"));

    // Repeating the command preserves file names. Declaration order can vary
    // when imports are resolved, so compare names.
    success(run(repo.path(), &["emit-wgsl", "out"]));
    let again = wgsl_files(&out);
    let names_again: Vec<&str> = again.iter().map(|(name, _)| name.as_str()).collect();
    assert_eq!(names_again, expected);
}

#[test]
fn emit_wgsl_leaves_out_and_lists_shaders_with_wgpu_extensions() {
    let repo = fixture();
    let library = "src/shaders/spatial/scene.wesl.j2";
    fs::create_dir_all(repo.path().join("src/shaders/spatial")).unwrap();
    fs::write(
        repo.path().join(library),
        "enable f16, wgpu_ray_query;\npublic fn far() -> f32 { return 1000.0; }\n",
    )
    .unwrap();
    // Only the library declares the extension. Linking the import should
    // bring that directive into the fixture's WGSL too.
    fs::write(
        repo.path().join("tests/shaders/scene.wesl"),
        "import nibe_gpu::spatial::scene::far;\n@compute @workgroup_size(1) fn main() { _ = far(); }",
    )
    .unwrap();
    let output = run(repo.path(), &["emit-wgsl", "out"]);
    let printed = String::from_utf8_lossy(&output.stdout).into_owned();
    success(output);

    // Both modes should still export the original five modules and three
    // fixtures. Each should list the two new shaders as skipped.
    assert!(printed.contains("Wrote 16 WGSL file(s)"), "{printed}");
    let files = wgsl_files(&repo.path().join("out"));
    assert_eq!(files.len(), 16);
    for mode in ["plain", "subgroups"] {
        for name in ["library/spatial/scene.wgsl", "fixtures/scene.wgsl"] {
            let path = format!("{mode}/{name}");
            assert!(printed.contains(&format!("SKIP {path}:")), "{printed}");
            assert!(files.iter().all(|(file, _)| *file != path), "{path}");
        }
    }
}

#[test]
fn emit_wgsl_fails_when_a_shader_does_not_link() {
    let repo = fixture();
    fs::write(
        repo.path().join("tests/shaders/missing_import.wesl"),
        "import nibe_gpu::no_such_module::nothing;\n@compute @workgroup_size(1) fn main() { nothing(); }",
    )
    .unwrap();
    let output = run(repo.path(), &["emit-wgsl", "out"]);
    assert!(!output.status.success());
    assert!(String::from_utf8_lossy(&output.stderr).contains("missing_import"));
}

#[test]
fn help_works_outside_repository_and_commands_fail_clearly() {
    let outside = tempfile::tempdir().unwrap();
    success(run(outside.path(), &["--help"]));
    let output = run(outside.path(), &["generate"]);
    assert!(!output.status.success());
    assert!(String::from_utf8_lossy(&output.stderr).contains("not inside a Nibe repository"));
}

#[cfg(unix)]
#[test]
fn symlinks_cannot_redirect_emitted_writes() {
    use std::os::unix::fs::symlink;
    // Try a symbolic link at each kind of output path: the output directory,
    // a nested directory, and a shader file. Each points outside the output tree.
    for case in ["output directory", "inner directory", "file"] {
        let repo = fixture();
        let outside = tempfile::tempdir().unwrap();
        let out = repo.path().join("out");
        let target = outside.path().join("target.wgsl");
        match case {
            "output directory" => symlink(outside.path(), &out).unwrap(),
            "inner directory" => {
                fs::create_dir_all(out.join("plain")).unwrap();
                symlink(outside.path(), out.join("plain/library")).unwrap();
            }
            _ => {
                fs::create_dir_all(out.join("plain/library")).unwrap();
                fs::write(&target, "untouched").unwrap();
                symlink(&target, out.join("plain/library/workgroup.wgsl")).unwrap();
            }
        }
        let output = run(repo.path(), &["emit-wgsl", "out"]);
        assert!(!output.status.success(), "{case}");
        assert!(
            String::from_utf8_lossy(&output.stderr).contains("symlinks are not supported"),
            "{case}"
        );

        // Check that the outside directory is unchanged, including the existing
        // file in the file-link case, and that no `subgroups` directory was created.
        let outside_files: Vec<_> = fs::read_dir(outside.path())
            .unwrap()
            .map(|entry| entry.unwrap().file_name())
            .collect();
        if case == "file" {
            assert_eq!(outside_files, ["target.wgsl"], "{case}");
            assert_eq!(fs::read_to_string(&target).unwrap(), "untouched", "{case}");
        } else {
            assert!(outside_files.is_empty(), "{case}");
        }
        assert!(!out.join("subgroups").exists(), "{case}");
    }
}

#[cfg(unix)]
#[test]
fn symlinks_cannot_redirect_generated_writes() {
    let repo = fixture();
    let outside = tempfile::tempdir().unwrap();
    std::os::unix::fs::symlink(outside.path(), repo.path().join("shaders")).unwrap();
    assert!(!run(repo.path(), &["generate"]).status.success());
    assert_eq!(fs::read_dir(outside.path()).unwrap().count(), 0);
}

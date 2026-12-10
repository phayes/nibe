//! Checks that the packaged library links into a downstream kernel together
//! with the `workgroup` package it depends on.

/// Links `tests/shaders/<name>.wesl` against the packaged library and the
/// `workgroup` package, and returns the WGSL or the compiler's message.
fn link(name: &str) -> Result<String, String> {
    let mut resolver = wesl::resolver::StandardResolver::new(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/tests/shaders"
    ));
    resolver.add_package(&nibe_gpu::nibe_gpu::PACKAGE);
    resolver.add_package(&workgroup::workgroup::PACKAGE);
    wesl::Compiler::new(wesl::CompileOptions::default())
        .with_resolver(resolver)
        .compile_module(&format!("package::{name}").parse().unwrap())
        .map(|wgsl| wgsl.to_string())
        .map_err(|e| e.to_string())
}

#[test]
fn package_depends_on_workgroup_instead_of_bundling_it() {
    let package = &nibe_gpu::nibe_gpu::PACKAGE;
    let dependencies: Vec<_> = package.dependencies.iter().map(|p| p.root.name).collect();
    assert_eq!(dependencies, ["workgroup"]);
    let names: Vec<_> = package.root.submodules.iter().map(|m| m.name).collect();
    assert!(names.contains(&"dispatch"), "{names:?}");
    assert!(!names.contains(&"workgroup"), "{names:?}");
}

#[test]
#[ignore = "needs unrestricted_pointer_parameters (gfx-rs/wgpu#5158)"]
fn consumer_links_and_validates() {
    let wgsl = link("consumer").expect("consumer links");
    let module = naga::front::wgsl::parse_str(&wgsl)
        .unwrap_or_else(|e| panic!("{}", e.emit_to_string(&wgsl)));
    naga::valid::Validator::new(
        naga::valid::ValidationFlags::all(),
        naga::valid::Capabilities::empty(),
    )
    .validate(&module)
    .expect("valid WGSL");
}

#[test]
fn consumer_shares_one_workgroup_instance_with_the_library() {
    // The consumer imports `workgroup::context` directly and reaches the
    // library's own `workgroup` imports through `reduce_sum_u32`.
    let wgsl = link("consumer").expect("consumer links");
    assert_eq!(
        wgsl.matches("var<workgroup> workgroup_scratch_scratch")
            .count(),
        1,
        "{wgsl}"
    );
    assert_eq!(
        wgsl.matches("struct workgroup_context_WorkgroupContext")
            .count(),
        1,
        "{wgsl}"
    );
}

//! Checks that the packaged library links into a downstream kernel, with and
//! without the `unrestricted_pointer_parameters` flag.

/// Links `tests/shaders/<name>.wesl` against the packaged library, with the
/// pointer flag on or off, and returns the WGSL or the compiler's message.
fn link(name: &str, pointers: bool) -> Result<String, String> {
    let mut options = wesl::CompileOptions::default();
    options
        .features
        .set("unrestricted_pointer_parameters", pointers);
    let mut resolver = wesl::resolver::StandardResolver::new(concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/tests/shaders"
    ));
    resolver.add_package(&nibe_gpu::nibe_gpu::PACKAGE);
    wesl::Compiler::new(options)
        .with_resolver(resolver)
        .compile_module(&format!("package::{name}").parse().unwrap())
        .map(|wgsl| wgsl.to_string())
        .map_err(|e| e.to_string())
}

#[test]
fn package_contains_the_workgroup_modules() {
    let root = &nibe_gpu::nibe_gpu::PACKAGE.root;
    let workgroup = root
        .submodules
        .iter()
        .find(|m| m.name == "workgroup")
        .expect("a workgroup module");
    let mut names: Vec<_> = workgroup.submodules.iter().map(|m| m.name).collect();
    names.sort_unstable();
    assert_eq!(names, ["arena", "context", "dispatch", "scratch"]);
}

#[test]
fn consumer_links_and_validates_with_the_pointer_flag() {
    let wgsl = link("consumer", true).expect("consumer links");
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
fn consumer_needs_the_pointer_flag() {
    let error = link("consumer", false).expect_err("bitset_try_set is gated");
    assert!(error.contains("bitset_try_set"), "{error}");
}

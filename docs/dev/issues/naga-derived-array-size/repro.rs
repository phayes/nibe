// Run with Naga from Nibe's pinned Cargo dependency; see README.md.
use naga::valid::{Capabilities, ValidationFlags, Validator};

fn main() {
    let path = std::env::args().nth(1).expect("WGSL file path");
    let source = std::fs::read_to_string(path).unwrap();
    let module = naga::front::wgsl::parse_str(&source)
        .unwrap_or_else(|e| panic!("{}", e.emit_to_string(&source)));
    for (handle, value) in module.overrides.iter() {
        println!(
            "override {handle:?}: name={:?} id={:?}",
            value.name, value.id
        );
    }
    let info = Validator::new(ValidationFlags::all(), Capabilities::all())
        .validate(&module)
        .unwrap();
    println!("Parsing and validation passed; specializing main...");
    naga::back::pipeline_constants::process_overrides(
        &module,
        &info,
        Some((naga::ShaderStage::Compute, "main")),
        &Default::default(),
    )
    .unwrap();
    println!("Specialization passed");
}

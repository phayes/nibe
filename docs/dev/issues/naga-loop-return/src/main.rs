//! Parses and validates `repro.wgsl` and `control.wgsl` with Naga, printing
//! each result. Exits with failure unless the reproducer is rejected and the
//! control is accepted.

use std::process::ExitCode;

/// Returns Naga's validation error for `source`, or `None` if it is valid.
fn validate(source: &str) -> Option<String> {
    let module = naga::front::wgsl::parse_str(source).expect("WGSL parses");
    let mut validator = naga::valid::Validator::new(
        naga::valid::ValidationFlags::all(),
        naga::valid::Capabilities::all(),
    );
    validator
        .validate(&module)
        .err()
        .map(|error| error.emit_to_string(source))
}

fn main() -> ExitCode {
    let repro = validate(include_str!("../repro.wgsl"));
    let control = validate(include_str!("../control.wgsl"));
    match &repro {
        Some(error) => println!("repro.wgsl rejected:\n{error}"),
        None => println!("repro.wgsl accepted"),
    }
    match &control {
        Some(error) => println!("control.wgsl rejected:\n{error}"),
        None => println!("control.wgsl accepted"),
    }
    if repro.is_some() && control.is_none() {
        ExitCode::SUCCESS
    } else {
        ExitCode::FAILURE
    }
}

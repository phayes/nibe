use std::{fs, path::Path};

fn main() {
    let output = std::env::args().nth(1).expect("pass an output directory");
    let output = Path::new(&output);
    fs::create_dir_all(output).unwrap();
    let source = include_str!("../repro.wgsl");
    for (name, source) in [
        ("repro", source.to_owned()),
        (
            "control",
            source
                .replace("store(index: u32)", "store(value: u32)")
                .replace("scratch = index", "scratch = value"),
        ),
    ] {
        let module = naga::front::wgsl::parse_str(&source).unwrap();
        let info = naga::valid::Validator::new(
            naga::valid::ValidationFlags::all(),
            naga::valid::Capabilities::all(),
        )
        .validate(&module)
        .unwrap();
        let (msl, _) = naga::back::msl::write_string(
            &module,
            &info,
            &naga::back::msl::Options::default(),
            &naga::back::msl::PipelineOptions::default(),
        )
        .unwrap();
        fs::write(output.join(format!("{name}.wgsl")), source).unwrap();
        fs::write(output.join(format!("{name}.metal")), msl).unwrap();
        println!("Validated {name}.wgsl and wrote {name}.metal");
    }
}

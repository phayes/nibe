//! Packages the repository's committed `shaders/` tree as the `nibe_gpu` WESL
//! package, so `src/lib.rs` can expose it.

fn main() {
    // The repository root holds `wesl.toml`, which names `shaders/` as the
    // package root.
    let repository = std::path::Path::new(env!("CARGO_MANIFEST_DIR")).join("../..");
    println!(
        "cargo:rerun-if-changed={}",
        repository.join("shaders").display()
    );
    println!(
        "cargo:rerun-if-changed={}",
        repository.join("wesl.toml").display()
    );

    // Package every module under `shaders/`, which import `workgroup::...`,
    // and write it to `OUT_DIR`.
    wesl::package::PackageBuilder::new("nibe_gpu")
        .add_package(&workgroup::workgroup::PACKAGE)
        .scan_toml(&repository)
        .expect("scan the Nibe shader package")
        .validate()
        .expect("validate the Nibe shader modules")
        .build_artifact()
        .expect("emit the Nibe shader package");
}

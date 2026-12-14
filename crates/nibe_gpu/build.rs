//! Packages the repository's committed `shaders/` tree as the `nibe_gpu` WESL
//! package, so `src/lib.rs` can expose it.

fn main() {
    println!("cargo:rerun-if-changed=../../shaders");
    println!("cargo:rerun-if-changed=wesl.toml");

    // Package every module under `shaders/`, which import `workgroup::...`,
    // and write it to `OUT_DIR`.
    wesl::package::PackageBuilder::new("nibe_gpu")
        .add_package(&workgroup::workgroup::PACKAGE)
        .scan_toml(".")
        .expect("scan the Nibe shader package")
        .validate()
        .expect("validate the Nibe shader modules")
        .build_artifact()
        .expect("emit the Nibe shader package");
}

//! The Nibe WESL shader library, built from the repository's `shaders/` tree,
//! for projects that take Nibe as a path or git dependency.
//!
//! Register [`nibe_gpu::PACKAGE`] with a `wesl` compiler or resolver, then
//! import modules in your shaders as `nibe_gpu::...`:
//!
//! ```
//! let options = wesl::CompileOptions::default();
//! let mut resolver = wesl::resolver::PackageResolver::new();
//! resolver.add_package(&nibe_gpu::nibe_gpu::PACKAGE);
//! // Nibe's shaders import `workgroup::...`; register the same package so
//! // your shaders and Nibe share one `workgroup` instance.
//! resolver.add_package(&workgroup::workgroup::PACKAGE);
//! let wgsl = wesl::Compiler::new(options)
//!     .with_resolver(resolver)
//!     .compile_module(&"nibe_gpu::hash::integer".parse().unwrap());
//! assert!(wgsl.is_ok());
//! ```
//!
//! A WESL package crate that depends on Nibe passes this package to its build
//! script's `wesl::package::PackageBuilder::add_package` and also lists
//! `nibe_gpu` as a normal dependency, because the code `wesl` generates for it
//! refers to `nibe_gpu::nibe_gpu::PACKAGE`.

pub mod plan;

wesl_core::wesl_pkg!(pub nibe_gpu);

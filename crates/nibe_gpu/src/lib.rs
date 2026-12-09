//! The Nibe WESL shader library, built from the repository's `shaders/` tree,
//! for projects that take Nibe as a path or git dependency.
//!
//! Register [`nibe_gpu::PACKAGE`] with a `wesl` compiler or resolver, then
//! import modules in your shaders as `nibe_gpu::...`:
//!
//! ```
//! let mut options = wesl::CompileOptions::default();
//! // Functions that take storage or workgroup pointers are compiled only
//! // with this flag on, and need a WGSL compiler that supports the language
//! // feature of the same name.
//! options.features.set("unrestricted_pointer_parameters", true);
//! let mut resolver = wesl::resolver::PackageResolver::new();
//! resolver.add_package(&nibe_gpu::nibe_gpu::PACKAGE);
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

wesl_core::wesl_pkg!(pub nibe_gpu);

//! Import resolution for linking Nibe's generated shaders with the `workgroup`
//! package they depend on.
//!
//! The GPU tests in `tests/` include this file with `#[path]`, so it depends only
//! on `wesl` and `workgroup`.

use std::{borrow::Cow, path::Path};
use wesl::{
    error::ResolveError,
    resolver::{FileResolver, PackageResolver, Resolver, Router},
    syntax::{ModulePath, PathOrigin},
};

/// Returns a resolver for linking against the Nibe library in `library`.
///
/// `nibe_gpu::...` imports read the generated WESL in `library`,
/// `package::...` imports read `package`, and `workgroup::...` imports read
/// the bundled `workgroup` package. A `workgroup` import inside the library
/// and one in the importing shader resolve to the same module, so a linked
/// shader has one scratch buffer, one `WorkgroupContext` and one set of
/// `workgroup` overrides.
pub fn library_resolver(library: &Path, package: &Path) -> SharedPackages<Router> {
    let mut router = Router::new();
    router.mount_resolver(
        "nibe_gpu".parse().expect("valid package name"),
        FileResolver::new(library),
    );
    router.mount_resolver(
        "package".parse().expect("valid package name"),
        FileResolver::new(package),
    );
    let mut packages = PackageResolver::new();
    packages.add_package(&workgroup::workgroup::PACKAGE);
    router.mount_fallback_resolver(packages);
    SharedPackages(router)
}

/// A resolver that treats every package as one shared instance, whichever
/// package imports it.
///
/// WESL names a package imported from inside another package `parent/child`.
/// This wrapper resolves `parent/child` as the top-level package `child`, so
/// both names link to the same declarations, as with Cargo packages that
/// share a dependency. Paths the wrapped resolver already canonicalizes are
/// left to it.
pub struct SharedPackages<R>(pub R);

impl<R: Resolver> SharedPackages<R> {
    /// Returns `path` with a nested package origin reduced to its last name.
    fn shared(&self, path: &ModulePath) -> ModulePath {
        let canonical = self.0.canonical_path(path);
        if canonical != *path {
            return canonical;
        }
        match &path.origin {
            PathOrigin::Package(name) if name.contains('/') => {
                let child = name.rsplit('/').next().unwrap_or(name).to_owned();
                ModulePath::new(PathOrigin::Package(child), path.components.clone())
            }
            _ => path.clone(),
        }
    }
}

impl<R: Resolver> Resolver for SharedPackages<R> {
    fn resolve_source<'a>(&'a self, path: &ModulePath) -> Result<Cow<'a, str>, ResolveError> {
        self.0.resolve_source(&self.shared(path))
    }
    fn display_name(&self, path: &ModulePath) -> Option<String> {
        self.0.display_name(&self.shared(path))
    }
    fn fs_path(&self, path: &ModulePath) -> Result<std::path::PathBuf, ResolveError> {
        self.0.fs_path(&self.shared(path))
    }
    fn module_path(&self, fs_path: &Path) -> Result<ModulePath, ResolveError> {
        self.0.module_path(fs_path)
    }
    fn canonical_path(&self, path: &ModulePath) -> ModulePath {
        self.shared(path)
    }
}

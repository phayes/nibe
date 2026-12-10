use clap::{Parser, Subcommand};
use std::path::PathBuf;

/// Arguments for the `nibe` command. Parse with [`Parser::parse`].
#[derive(Parser)]
#[command(name = "nibe", version, about = "WESL standard library tooling")]
pub struct Cli {
    /// Operation to perform in the discovered repository.
    #[command(subcommand)]
    pub command: Command,
}

/// Operations available from the command line.
#[derive(Subcommand)]
pub enum Command {
    /// Render the templates into shaders/.
    Generate,
    /// Generate Markdown API reference documentation in docs/lib/.
    Doc,
    /// Check that generated sources are fresh, that doc tags are valid, and
    /// that consumer fixtures link. Needs no GPU. Run `niffer check` to
    /// validate shader tests and fixtures with Naga.
    Check {
        /// Also compile every library module and fixture that `nibe emit-wgsl`
        /// exports with Tint, the WGSL compiler in Chrome and Dawn, which
        /// rejects some shaders Naga accepts. Give the
        /// path to a `tint` executable built from Dawn, or omit it to run
        /// `tint` from PATH.
        #[arg(long, value_name = "PATH", num_args = 0..=1, default_missing_value = "tint")]
        tint: Option<PathBuf>,
    },
    /// Export every library module and consumer fixture as WGSL with imports
    /// resolved, ready for another shader compiler to check.
    /// Includes versions with and without subgroup operations, which let smaller
    /// groups of shader invocations cooperate. Requires no GPU.
    EmitWgsl {
        /// Output directory, created if missing. Relative paths start from the
        /// current directory. Use a new or empty directory: matching files are
        /// overwritten, but other files are left in place.
        dir: PathBuf,
    },
    /// Check the library, then build the `nibe` WESL package for Cargo or npm
    /// under target/nibe-package/. Nothing is published; the command prints
    /// how to publish the result.
    Package {
        /// Package manager to build for.
        #[command(subcommand)]
        target: PackageTarget,
    },
}

/// Package managers `nibe package` can build for.
#[derive(Clone, Copy, Subcommand)]
pub enum PackageTarget {
    /// Build a crate that exposes the shaders to the Rust `wesl` crate, and
    /// archive it with `cargo package`.
    Cargo,
    /// Bundle the shaders with wesl-packager and archive them with `npm pack`.
    /// Needs Node.js 20 or later and network access for `npm install` and `npx`.
    Npm,
}

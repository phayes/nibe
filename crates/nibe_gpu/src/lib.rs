#![doc = include_str!("overview.md")]

pub mod plan;

wesl_core::wesl_pkg!(
    /// Bundled WESL shaders for use with the `wesl` compiler.
    ///
    /// Register [`PACKAGE`](crate::nibe_gpu::PACKAGE) to resolve `nibe_gpu::...` imports. The Rust
    /// modules mirror shader paths. For example, [`device::scan::MODULE`](crate::nibe_gpu::device::scan::MODULE)
    /// contains the source for the [device scan functions](https://phayes.github.io/nibe/lib/device.html#module-devicescan).
    pub nibe_gpu
);

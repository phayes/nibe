// Generated from src/shaders/workgroup.wesl.j2. Do not edit.
//! Coordinate workgroup execution and share temporary storage between libraries
//! and applications.
//!
//! `arena` provides a general-purpose arena allocator for caller-owned workgroup
//! arrays. `scratch` provides two built-in scratch buffers with independent
//! arenas: ordinary 4-byte words and atomic 4-byte words. Libraries and
//! applications can cooperatively acquire and release regions of these buffers,
//! reusing storage between calls to minimize workgroup memory pressure. Nested
//! calls can acquire their own regions while their caller's regions remain live.
//!
//! `context` supplies shared workgroup configuration and invocation builtins;
//! `dispatch` supplies dispatch sizing and indexing helpers.
//!
//! @unstable
//!
//! **Unstable API:** may change incompatibly in any release. This module will likely move out of Nibe into its own package. Nibe will then depend on that package.

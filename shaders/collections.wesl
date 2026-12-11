// Generated from src/shaders/collections.wesl.j2. Do not edit.
//! Collections and helpers for storing, finding and allocating items:
//!
//! - [WorkgroupHashMap](nibe_gpu::collections::workgroup::hash_map::WorkgroupHashMap):
//!   a map from `u32` keys to `u32` values, shared by one workgroup.
//! - [WorkgroupBitset](nibe_gpu::collections::workgroup::bitset::WorkgroupBitset):
//!   compact membership flags and claimable slots shared by one workgroup.
//! - [WorkgroupIdCounter](nibe_gpu::collections::workgroup::id_counter::WorkgroupIdCounter):
//!   a bounded counter that hands out unique IDs within one workgroup.
//! - [WorkgroupIdCounterSet](nibe_gpu::collections::workgroup::id_counter::WorkgroupIdCounterSet):
//!   two to four counters that allocate IDs together, such as vertex and edge
//!   IDs for one item.
//! - [Device bitset](#module-collectionsdevicebitset): atomic membership
//!   flags and claimable slots in a storage buffer shared across workgroups.
//! - [CsrRow](nibe_gpu::collections::csr::CsrRow): the range of entries in one
//!   variable-length row of a compressed sparse row structure, such as a
//!   vertex's neighbours.
//! - [SortedSearch](nibe_gpu::collections::search::SortedSearch): binary-search
//!   state for finding values and insertion positions in sorted data you provide.

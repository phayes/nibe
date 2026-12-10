// Generated from src/shaders/collections.wesl.j2. Do not edit.
//! Collections and helpers for storing, finding and allocating items:
//!
//! - [WorkgroupHashMap](#workgrouphashmap): a map from `u32` keys to `u32`
//!   values, shared by one workgroup.
//! - [WorkgroupBitset](#workgroupbitset): compact membership flags and
//!   claimable slots shared by one workgroup.
//! - [WorkgroupIdCounter](#workgroupidcounter): a bounded counter that hands
//!   out unique IDs within one workgroup.
//! - [WorkgroupIdCounterSet](#workgroupidcounterset): two to four counters
//!   that allocate IDs together, such as vertex and edge IDs for one item.
//! - [Device bitset](#module-collectionsdevicebitset): atomic membership
//!   flags and claimable slots in a storage buffer shared across workgroups.
//! - [CsrRow](#csrrow): the range of entries in one variable-length row of a
//!   compressed sparse row structure, such as a vertex's neighbours.
//! - [SortedSearch](#sortedsearch): binary-search state for finding values
//!   and insertion positions in sorted data you provide.

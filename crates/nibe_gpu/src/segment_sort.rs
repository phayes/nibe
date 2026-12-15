use super::{
    Dispatch, Limits, PlanError, Schedule, SortKey, SortOptions, grid, region, segment_groups,
};

// Match long_row in device/segment_sort.wesl.j2 and ts/src/segment_sort.ts.
const LONG_ROW: u32 = 32;

/// Options for [`SegmentSortPlan`]. Offsets count unsigned words.
#[derive(Clone, Copy, Debug)]
pub struct SegmentSortOptions<'a> {
    /// First offset word in the row table. Defaults to zero.
    pub first: u32,
    /// One to four columns in priority order. Defaults to one full word.
    pub keys: &'a [SortKey],
    /// Preserve the input ID order on ties. By default start with absolute positions.
    pub existing_indices: bool,
    /// Enabled device limits.
    pub limits: Limits,
}
impl Default for SegmentSortOptions<'_> {
    fn default() -> Self {
        Self {
            first: 0,
            keys: SortOptions::default().keys,
            existing_indices: false,
            limits: Limits::default(),
        }
    }
}

/// Stably sort IDs by unsigned keys within adjacent half-open ranges.
/// Use `device::segment_sort::segmented_radix_sort_indices`. Bind a
/// 32-byte dynamic uniform, immutable offsets and keys, then writable
/// index and workspace arrays of [`Self::workspace_bytes`] bytes **each**.
/// Use the exact dispatch grids and set `WORKGROUP_SIZE` to `lanes`. The
/// planner packs short rows automatically. A smaller width can skip rows.
/// Keep shader and host versions in sync.
/// Only rows between the first and last offsets are written. For full
/// bindings and the dispatch loop see the [tutorial](https://phayes.github.io/nibe/tutorial/segment_sort.html).
///
/// ```
/// use nibe_gpu::plan::{SegmentSortPlan, SegmentSortOptions, SortKey};
/// // Offsets [0, 3, 3, 5]. The primary key breaks the array into classes.
/// let plan = SegmentSortPlan::new(5, 3, 64, SegmentSortOptions {
///     keys: &[SortKey { offset: 0, bits: 2 }, SortKey { offset: 5, bits: 3 }],
///     ..Default::default()
/// })?;
/// assert_eq!(plan.dispatches().len(), 2);
/// assert_eq!(plan.index_binding_bytes(), 20);
/// let packed = SegmentSortPlan::u32(262144, 32768, 64)?;
/// assert_eq!(packed.dispatches()[0].workgroups, [8704, 1, 1]);
/// # Ok::<(), nibe_gpu::plan::PlanError>(())
/// ```
#[derive(Debug, Clone)]
pub struct SegmentSortPlan {
    capacity: u32,
    segments: u32,
    lanes: u32,
    scratch_words: u32,
    workspace_bytes: u64,
    schedule: Schedule,
}
impl SegmentSortPlan {
    /// Sort one full-width column with generated IDs. Supply `segments + 1`
    /// nondecreasing offsets bounded by `capacity` and match the pipeline's `lanes`.
    ///
    /// # Errors
    /// See [`Self::new`] for the size checks.
    pub fn u32(capacity: u32, segments: u32, lanes: u32) -> Result<Self, PlanError> {
        Self::new(capacity, segments, lanes, SegmentSortOptions::default())
    }
    /// Choose the offset table, key columns, initial order and device limits.
    /// Bind `capacity` words per column. Existing IDs must be below capacity.
    ///
    /// # Errors
    /// Returns [`PlanError::InvalidKeys`] for invalid column counts or bit widths,
    /// [`PlanError::StorageSize`] for binding or indexing overflow, and
    /// [`PlanError::WorkgroupSize`] or [`PlanError::DispatchSize`] for invalid grids.
    pub fn new(
        capacity: u32,
        segments: u32,
        lanes: u32,
        options: SegmentSortOptions<'_>,
    ) -> Result<Self, PlanError> {
        let SegmentSortOptions {
            first,
            keys,
            existing_indices,
            limits,
        } = options;
        if !(1..=4).contains(&keys.len()) || keys.iter().any(|k| !(1..=32).contains(&k.bits)) {
            return Err(PlanError::InvalidKeys);
        }
        if lanes == 0 || lanes > limits.max_lanes {
            return Err(PlanError::WorkgroupSize);
        }
        region(
            first,
            segments.checked_add(1).ok_or(PlanError::StorageSize)?,
            limits,
        )?;
        let words = capacity.max(1);
        region(0, words, limits)?;
        let groups = grid(
            segment_groups(capacity, segments, lanes, LONG_ROW),
            limits.max_groups_per_dimension,
        )?;
        let mut schedule = Schedule::default();
        for (i, key) in keys.iter().rev().enumerate() {
            region(key.offset, capacity, limits)?;
            let generate = u32::from(i == 0 && !existing_indices);
            schedule.record(
                groups,
                &[
                    capacity, segments, first, key.offset, key.bits, generate, 0, 0,
                ],
                0,
            );
        }
        Ok(Self {
            capacity,
            segments,
            lanes,
            scratch_words: lanes,
            workspace_bytes: u64::from(words) * 4,
            schedule,
        })
    }
    /// Number of addressable IDs and words per key column.
    pub fn capacity(&self) -> u32 {
        self.capacity
    }
    /// Row count, including empty rows.
    pub fn segments(&self) -> u32 {
        self.segments
    }
    /// Index input and output bytes including a dummy word for zero capacity.
    pub fn index_binding_bytes(&self) -> u64 {
        self.workspace_bytes
    }
    plan_accessors!();
}

use super::{Dispatch, Limits, PlanError, Reduction, Schedule, grid, region, segment_groups};

// Match long_row in device/segments.wesl.j2 and ts/src/segments.ts.
const LONG_ROW: u32 = 64;

/// Location of the offset table and limits of the target device.
#[derive(Clone, Copy, Debug, Default)]
pub struct SegmentOptions {
    /// Word index of the first offset, independent of the first value index.
    pub first: u32,
    /// Enabled device limits.
    pub limits: Limits,
}

/// Prefix operation for [`SegmentPlan::scan`].
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u32)]
pub enum SegmentScan {
    /// Running sum through this value.
    InclusiveSum = 0,
    /// Minimum through this value.
    InclusiveMin = 1,
    /// Maximum through this value.
    InclusiveMax = 2,
    /// Sum before this value, starting at zero.
    ExclusiveSum = 3,
    /// Minimum before this value, starting at the upper finite bound.
    ExclusiveMin = 4,
    /// Maximum before this value, starting at the lower finite bound.
    ExclusiveMax = 5,
}

/// Process rows defined by adjacent offsets. Repeated offsets give empty rows.
/// Bind `segments + 1` nondecreasing offsets in `0..=capacity`.
/// Set `lanes` to the pipeline workgroup width. `capacity` counts values and
/// `segments` counts rows. See the [binding and dispatch example](https://phayes.github.io/nibe/tutorial/segments.html).
/// The plan packs short rows when this saves at least half the groups on a
/// batch of 256 or more rows. Keep the host and shader versions in sync.
/// Use the exact dispatch grid and set `WORKGROUP_SIZE` to `lanes`. A smaller
/// width than planned can leave rows unprocessed.
/// Each reduction returns two words per row, as in [super::ReducePlan].
///
/// ```
/// use nibe_gpu::plan::{SegmentPlan, Reduction};
/// // Offsets [1, 4, 4, 6] describe three rows in six values.
/// let p = SegmentPlan::reduce(6, 3, 128, Reduction::ArgMax)?;
/// assert_eq!(p.workspace_bytes(), 24);
/// let packed = SegmentPlan::reduce(262144, 32768, 64, Reduction::Sum)?;
/// assert_eq!(packed.dispatches()[0].workgroups, [4608, 1, 1]);
/// # Ok::<(), nibe_gpu::plan::PlanError>(())
/// ```
#[derive(Clone, Debug)]
pub struct SegmentPlan {
    capacity: u32,
    segments: u32,
    lanes: u32,
    scratch_words: u32,
    workspace_bytes: u64,
    schedule: Schedule,
}

impl SegmentPlan {
    /// Reduce rows with `segmented_reduce_*`.
    ///
    /// # Errors
    /// See [Self::reduce_with] for workgroup, storage and dispatch limits.
    pub fn reduce(
        capacity: u32,
        segments: u32,
        lanes: u32,
        op: Reduction,
    ) -> Result<Self, PlanError> {
        Self::reduce_with(capacity, segments, lanes, op, SegmentOptions::default())
    }

    /// Reduce with an embedded offset table or custom limits.
    ///
    /// # Errors
    /// Returns [PlanError::WorkgroupSize] for invalid lanes, [PlanError::StorageSize]
    /// for a binding or indexing overflow, and [PlanError::DispatchSize] for an oversized grid.
    pub fn reduce_with(
        capacity: u32,
        segments: u32,
        lanes: u32,
        op: Reduction,
        options: SegmentOptions,
    ) -> Result<Self, PlanError> {
        Self::build(capacity, segments, lanes, op as u32, options, false)
    }

    /// Scan rows with `segmented_scan_*` into a separate array of the input type.
    /// Use [`Self::workspace_bytes`] for the output binding size.
    /// Always pair this plan with the scan shader. Operation codes overlap
    /// those of reductions.
    ///
    /// ```
    /// use nibe_gpu::plan::{SegmentPlan, SegmentScan};
    /// // Offsets [0, 3, 3, 6] and six values.
    /// let plan = SegmentPlan::scan(6, 3, 128, SegmentScan::ExclusiveSum)?;
    /// assert_eq!(plan.workspace_bytes(), 24);
    /// let packed = SegmentPlan::scan(262144, 32768, 64, SegmentScan::InclusiveSum)?;
    /// assert_eq!(packed.dispatches()[0].workgroups, [4608, 1, 1]);
    /// # Ok::<(), nibe_gpu::plan::PlanError>(())
    /// ```
    ///
    /// Bind `capacity` values and `segments + 1` offsets. Positions outside
    /// the rows keep their previous values. Use the same `lanes` in the pipeline.
    ///
    /// # Errors
    /// See [Self::reduce_with] for workgroup, storage and dispatch limits.
    pub fn scan(
        capacity: u32,
        segments: u32,
        lanes: u32,
        op: SegmentScan,
    ) -> Result<Self, PlanError> {
        Self::scan_with(capacity, segments, lanes, op, SegmentOptions::default())
    }
    /// Like [Self::scan] with an embedded offset table or custom limits.
    ///
    /// # Errors
    /// See [Self::reduce_with] for workgroup, storage and dispatch limits.
    pub fn scan_with(
        capacity: u32,
        segments: u32,
        lanes: u32,
        op: SegmentScan,
        options: SegmentOptions,
    ) -> Result<Self, PlanError> {
        Self::build(capacity, segments, lanes, op as u32, options, true)
    }

    fn build(
        capacity: u32,
        segments: u32,
        lanes: u32,
        op: u32,
        options: SegmentOptions,
        scan: bool,
    ) -> Result<Self, PlanError> {
        let SegmentOptions { first, limits } = options;
        if lanes == 0 || lanes > limits.max_lanes || lanes > u32::MAX / 2 {
            return Err(PlanError::WorkgroupSize);
        }
        region(0, capacity.max(1), limits)?;
        region(
            first,
            segments.checked_add(1).ok_or(PlanError::StorageSize)?,
            limits,
        )?;
        let words = if scan {
            capacity.max(1)
        } else {
            segments
                .checked_mul(2)
                .ok_or(PlanError::StorageSize)?
                .max(1)
        };
        region(0, words, limits)?;
        let groups = grid(
            segment_groups(capacity, segments, lanes, LONG_ROW),
            limits.max_groups_per_dimension,
        )?;
        let mut schedule = Schedule::default();
        schedule.record(groups, &[capacity, segments, first, op], 0);
        Ok(Self {
            capacity,
            segments,
            lanes,
            scratch_words: if scan { lanes } else { 2 * lanes },
            workspace_bytes: 4 * u64::from(words),
            schedule,
        })
    }
    /// Number of addressable values, including any unused prefix and tail.
    pub fn capacity(&self) -> u32 {
        self.capacity
    }
    /// Number of rows, including empty ones.
    pub fn segments(&self) -> u32 {
        self.segments
    }
    plan_accessors!();
}

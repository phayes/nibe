use super::{Dispatch, Limits, PlanError, Reduction, Schedule, grid, region};

/// Location of the offset table and limits of the target device.
#[derive(Clone, Copy, Debug, Default)]
pub struct SegmentOptions {
    /// Word index of the first offset, independent of the first value index.
    pub first: u32,
    /// Enabled device limits.
    pub limits: Limits,
}

/// Process rows defined by adjacent offsets. Repeated offsets give empty rows.
/// Bind `segments + 1` nondecreasing offsets in `0..=capacity`.
/// Set `lanes` to the pipeline workgroup width. `capacity` counts values and
/// `segments` counts rows. See the [binding and dispatch example](https://phayes.github.io/nibe/tutorial/segments.html).
/// Each reduction returns two words per row, as in [super::ReducePlan].
///
/// ```
/// use nibe_gpu::plan::{SegmentPlan, Reduction};
/// // Offsets [1, 4, 4, 6] describe three rows in six values.
/// let p = SegmentPlan::reduce(6, 3, 128, Reduction::ArgMax)?;
/// assert_eq!(p.workspace_bytes(), 24);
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
    /// Dispatch one workgroup per row with `segmented_reduce_*`.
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
        let words = segments
            .checked_mul(2)
            .ok_or(PlanError::StorageSize)?
            .max(1);
        region(0, words, limits)?;
        let groups = grid(segments.max(1), limits.max_groups_per_dimension)?;
        let mut schedule = Schedule::default();
        schedule.record(groups, &[capacity, segments, first, op as u32], 0);
        Ok(Self {
            capacity,
            segments,
            lanes,
            scratch_words: 2 * lanes,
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

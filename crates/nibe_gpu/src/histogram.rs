use super::{Dispatch, Element, Layout, Limits, PlanError, ScanPlan, Schedule, grid, region};

/// Count unsigned bin IDs and return a range for each bin.
/// Bind `HistogramStep` (32 dynamic bytes), immutable IDs, atomic counts
/// of [`Self::counts_bytes`] bytes and a separate offset buffer of
/// [`Self::workspace_bytes`] bytes. Use `device::histogram::histogram_u32`
/// for every dispatch. The first `bins + 1` offset words include the
/// accepted count as an end sentinel. No host clearing is needed.
/// See the [bindings and dispatch loop](https://phayes.github.io/nibe/tutorial/histogram.html).
/// Set `WORKGROUP_SIZE` to the plan width and reserve [`Self::scratch_words`]
/// ordinary words plus the optional [`Self::atomic_scratch_words`] atomic words.
///
/// ```
/// use nibe_gpu::plan::HistogramPlan;
/// let p = HistogramPlan::new(12, 4, 64)?;
/// assert_eq!((p.counts_bytes(), p.workspace_bytes()), (16, 20));
/// # Ok::<(), nibe_gpu::plan::PlanError>(())
/// ```
#[derive(Debug, Clone)]
pub struct HistogramPlan {
    capacity: u32,
    bins: u32,
    lanes: u32,
    scratch_words: u32,
    workspace_bytes: u64,
    schedule: Schedule,
}
impl HistogramPlan {
    /// Count up to `capacity` IDs below `bins` with `lanes` invocations per group.
    /// Zero bins give a single zero offset and a dummy counter.
    ///
    /// # Errors
    /// See [`Self::with_limits`] for the sizing checks.
    pub fn new(capacity: u32, bins: u32, lanes: u32) -> Result<Self, PlanError> {
        Self::with_limits(capacity, bins, lanes, Limits::default())
    }
    /// Build a histogram with the limits enabled on the target device.
    ///
    /// # Errors
    /// Returns [`PlanError::StorageSize`] for binding overflow,
    /// [`PlanError::WorkgroupSize`] for invalid lanes or
    /// [`PlanError::DispatchSize`] for oversized grids.
    pub fn with_limits(
        capacity: u32,
        bins: u32,
        lanes: u32,
        limits: Limits,
    ) -> Result<Self, PlanError> {
        if lanes == 0 || lanes > limits.max_lanes || lanes > u32::MAX / 8 {
            return Err(PlanError::WorkgroupSize);
        }
        region(0, capacity.max(1), limits)?;
        region(0, bins.max(1), limits)?;
        let scan = ScanPlan::new(
            bins,
            lanes,
            Element::U32,
            Layout::Arena {
                data: 0,
                workspace: bins,
            },
            limits,
        )?;
        let rows = grid(bins.div_ceil(lanes).max(1), limits.max_groups_per_dimension)?;
        let blocks = grid(
            capacity.div_ceil(8 * lanes).max(1),
            limits.max_groups_per_dimension,
        )?;
        let fields = |phase| [capacity, bins, phase, u32::from(bins <= 8 * lanes)];
        let mut schedule = Schedule::default();
        schedule.push(rows, &fields(1));
        schedule.push(blocks, &fields(2));
        schedule.push(rows, &fields(3));
        schedule.scan(&scan);
        Ok(Self {
            capacity,
            bins,
            lanes,
            scratch_words: lanes,
            workspace_bytes: u64::from(bins) * 4 + scan.workspace_bytes(),
            schedule,
        })
    }
    /// Maximum number of input IDs.
    pub fn capacity(&self) -> u32 {
        self.capacity
    }
    /// Number of counters, excluding a possible dummy word.
    pub fn bins(&self) -> u32 {
        self.bins
    }
    /// Size of the separate atomic counter binding in bytes.
    pub fn counts_bytes(&self) -> u64 {
        4 * u64::from(self.bins.max(1))
    }
    /// Free atomic words that enable local counting, or zero for direct counts.
    /// A smaller arena still works. Keep the atomic arena itself nonempty.
    pub fn atomic_scratch_words(&self) -> u32 {
        if self.bins <= 8 * self.lanes {
            self.bins
        } else {
            0
        }
    }
    plan_accessors!();
}

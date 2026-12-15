use super::{Dispatch, Limits, PlanError, Schedule, grid, region};

/// Operation code shared by scalar device reductions.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u32)]
pub enum Reduction {
    /// Sum in tree order. Integer arithmetic wraps.
    Sum = 0,
    /// Minimum value.
    Min = 1,
    /// Maximum value.
    Max = 2,
    /// Minimum and maximum.
    MinMax = 3,
    /// Minimum value and its first index.
    ArgMin = 4,
    /// Maximum value and its first index.
    ArgMax = 5,
}

/// Reduce a scalar stream to a pair of words at the start of the workspace.
/// Bind the matching `device::reduce` shader with a 16-byte dynamic uniform.
/// Reserve two ordinary scratch words per lane and keep the scalar input
/// immutable in a separate binding. Empty input produces the identity
/// and a missing index of `u32::MAX` for arg operations.
/// Word zero contains the value bits. Word one contains a maximum for
/// [Reduction::MinMax], the winning index for arg operations, or zero.
///
/// ```
/// use nibe_gpu::plan::{Reduction, ReducePlan};
/// let plan = ReducePlan::new(2049, 256, Reduction::ArgMin)?;
/// assert_eq!(plan.workspace_bytes(), 24);
/// assert_eq!(plan.dispatches().len(), 2);
/// # Ok::<(), nibe_gpu::plan::PlanError>(())
/// ```
#[derive(Clone, Debug)]
pub struct ReducePlan {
    count: u32,
    operation: Reduction,
    lanes: u32,
    scratch_words: u32,
    workspace_bytes: u64,
    schedule: Schedule,
}
impl ReducePlan {
    /// Use default limits and a contiguous input. Empty inputs write the identity.
    ///
    /// # Errors
    /// Returns [PlanError] if lanes, grids or buffers exceed limits.
    pub fn new(count: u32, lanes: u32, op: Reduction) -> Result<Self, PlanError> {
        Self::with_limits(count, lanes, op, Limits::default())
    }
    /// Use the limits enabled on your device.
    ///
    /// # Errors
    /// Rejects zero or excessive lanes, overflowing sizes and oversized grids.
    pub fn with_limits(
        count: u32,
        lanes: u32,
        op: Reduction,
        limits: Limits,
    ) -> Result<Self, PlanError> {
        if lanes == 0 || lanes > limits.max_lanes || lanes > u32::MAX / 8 {
            return Err(PlanError::WorkgroupSize);
        }
        region(0, count.max(1), limits)?;
        let mut end = region(0, 2, limits)?.end;
        let mut schedule = Schedule::default();
        let (mut n, mut first) = (count, 0);
        loop {
            let blocks = n.div_ceil(8 * lanes).max(1);
            let groups = grid(blocks, limits.max_groups_per_dimension)?;
            let dst = if blocks == 1 { 0 } else { end };
            schedule.record(groups, &[n, first, dst, op as u32], 0);
            if blocks == 1 {
                break;
            }
            end = region(end, 2 * blocks, limits)?.end;
            (n, first) = (blocks, dst);
        }
        Ok(Self {
            count,
            operation: op,
            lanes,
            scratch_words: 2 * lanes,
            workspace_bytes: u64::from(end) * 4,
            schedule,
        })
    }
    /// Scalar inputs, excluding the dummy binding for an empty reduction.
    pub fn count(&self) -> u32 {
        self.count
    }
    /// Operation encoded at every level.
    pub fn operation(&self) -> Reduction {
        self.operation
    }
    plan_accessors!();
}

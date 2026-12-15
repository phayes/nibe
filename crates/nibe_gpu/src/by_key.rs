use super::{
    Dispatch, Limits, PlanError, Reduction, RunLengthOptions, RunLengthPlan, Schedule, grid, region,
};

/// Key layout for [`ReduceByKeyPlan`]. The default is a single direct u32 column.
#[derive(Clone, Copy, Debug)]
pub struct ReduceByKeyOptions {
    /// Number of full u32 columns, one to four at stride capacity.
    pub columns: u32,
    /// Read both keys and payloads through an index list.
    pub indexed: bool,
    /// Enabled target limits.
    pub limits: Limits,
}
impl Default for ReduceByKeyOptions {
    fn default() -> Self {
        Self {
            columns: 1,
            indexed: false,
            limits: Limits::default(),
        }
    }
}

/// Group adjacent equal keys and reduce a scalar payload per run.
/// Sort first to collect all occurrences of a key. Bind a 64-byte
/// `ReduceByKeyStep` and use `device::by_key::reduce_by_key_*` or its
/// indexed form. Word 0 holds the run count. Result offsets count words.
/// Each pair uses [`super::ReducePlan`] layout. Ties choose the least
/// original source index. See the [dispatch example](https://phayes.github.io/nibe/tutorial/by_key.html).
///
/// ```
/// use nibe_gpu::plan::{ReduceByKeyPlan, Reduction};
/// let plan = ReduceByKeyPlan::new(6, 64, Reduction::Sum)?;
/// assert_eq!((plan.offsets, plan.unique, plan.results), (8, 15, 21));
/// # Ok::<(), nibe_gpu::plan::PlanError>(())
/// ```
#[derive(Clone, Debug)]
pub struct ReduceByKeyPlan {
    /// Starts in traversal order followed by the end sentinel.
    pub offsets: u32,
    /// Unique key columns at stride capacity.
    pub unique: u32,
    /// Two result words per live run.
    pub results: u32,
    operation: Reduction,
    capacity: u32,
    lanes: u32,
    scratch_words: u32,
    workspace_bytes: u64,
    schedule: Schedule,
}
impl ReduceByKeyPlan {
    /// Combine a direct u32 key column and scalar values, up to `capacity`
    /// items using the pipeline's `lanes` per group.
    ///
    /// # Errors
    /// See [`Self::with_options`] for size and grid limits.
    pub fn new(capacity: u32, lanes: u32, op: Reduction) -> Result<Self, PlanError> {
        Self::with_options(capacity, lanes, op, ReduceByKeyOptions::default())
    }
    /// Use multiple key columns or visit rows through a permutation.
    ///
    /// # Errors
    /// Returns [`PlanError`] for invalid key columns, lanes, storage size or grids.
    pub fn with_options(
        capacity: u32,
        lanes: u32,
        op: Reduction,
        options: ReduceByKeyOptions,
    ) -> Result<Self, PlanError> {
        let ReduceByKeyOptions {
            columns,
            indexed,
            limits,
        } = options;
        let scratch_words = lanes.checked_mul(2).ok_or(PlanError::WorkgroupSize)?;
        let runs = RunLengthPlan::new(
            capacity,
            lanes,
            RunLengthOptions {
                columns,
                indexed,
                limits,
                unique: true,
                lengths: false,
                ids: false,
            },
        )?;
        let unique = runs.unique.ok_or(PlanError::InvalidKeys)?;
        let results = (runs.workspace_bytes() / 4) as u32;
        let end = region(
            results,
            capacity.checked_mul(2).ok_or(PlanError::StorageSize)?,
            limits,
        )?
        .end;
        let stride = capacity.div_ceil(lanes).max(1);
        let groups = grid(stride, limits.max_groups_per_dimension)?;
        let mut schedule = runs.schedule;
        schedule.push(
            groups,
            &[
                capacity,
                columns,
                indexed as u32,
                0,
                runs.offsets,
                unique,
                0,
                0,
                results,
                op as u32,
                stride,
                1,
            ],
        );
        Ok(Self {
            operation: op,
            offsets: runs.offsets,
            unique,
            results,
            capacity,
            lanes,
            scratch_words,
            workspace_bytes: 4 * u64::from(end),
            schedule,
        })
    }
    /// Maximum input size and key column stride.
    pub fn capacity(&self) -> u32 {
        self.capacity
    }
    /// Operation applied to each run.
    pub fn operation(&self) -> Reduction {
        self.operation
    }
    plan_accessors!();
}

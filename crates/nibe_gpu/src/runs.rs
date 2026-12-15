use super::{Dispatch, Element, Layout, Limits, PlanError, ScanPlan, Schedule, grid, region};

/// Optional outputs for [RunLengthPlan]. The count and offsets are always written.
#[derive(Debug, Clone, Copy)]
pub struct RunLengthOptions {
    /// Full u32 columns per key, each with stride equal to capacity.
    pub columns: u32,
    /// Traverse an index list, for example the output of [super::SortPlan].
    pub indexed: bool,
    /// Copy the first key in each run.
    pub unique: bool,
    /// Emit one length per run.
    pub lengths: bool,
    /// Emit one zero-based run ID per input position.
    pub ids: bool,
    /// Target device limits.
    pub limits: Limits,
}

impl Default for RunLengthOptions {
    fn default() -> Self {
        Self {
            columns: 1,
            indexed: false,
            unique: true,
            lengths: true,
            ids: true,
            limits: Limits::default(),
        }
    }
}

/// Group consecutive equal keys. Supply sorted input for global deduplication.
/// Bind a 48-byte `RunLengthStep` and call `device::runs::run_length_encode`.
/// For indexed plans use `run_length_encode_indexed` with a read-only list
/// of row IDs below capacity. Bind the immutable column array and a separate
/// output of `workspace_bytes()` bytes. Pass a live count up to `capacity()`.
/// The first result word holds the live run count. All offsets here count words.
///
/// ```
/// use nibe_gpu::plan::RunLengthPlan;
/// let plan = RunLengthPlan::u32(8, 64)?;
/// assert_eq!(plan.offsets, 10); // nine slots, including the end
/// assert_eq!(plan.unique, Some(19));
/// # Ok::<(), nibe_gpu::plan::PlanError>(())
/// ```
#[derive(Debug, Clone)]
pub struct RunLengthPlan {
    /// First run start, followed by remaining starts and a final input length.
    pub offsets: u32,
    /// First unique column, with capacity words per column.
    pub unique: Option<u32>,
    /// First run length.
    pub lengths: Option<u32>,
    /// First traversal-order ID.
    pub ids: Option<u32>,
    capacity: u32,
    lanes: u32,
    scratch_words: u32,
    workspace_bytes: u64,
    pub(super) schedule: Schedule,
}
impl RunLengthPlan {
    /// Encode all outputs for one u32 column.
    ///
    /// # Errors
    /// Returns [PlanError] for unsupported sizes or grids.
    pub fn u32(capacity: u32, lanes: u32) -> Result<Self, PlanError> {
        Self::new(capacity, lanes, RunLengthOptions::default())
    }
    /// Emit unique keys, run count and offsets only.
    ///
    /// # Errors
    /// Returns [PlanError] for unsupported sizes or grids.
    pub fn unique(capacity: u32, lanes: u32) -> Result<Self, PlanError> {
        Self::new(
            capacity,
            lanes,
            RunLengthOptions {
                ids: false,
                lengths: false,
                ..Default::default()
            },
        )
    }
    /// Reuse this plan for any live input length up to `capacity`.
    ///
    /// # Errors
    /// Rejects invalid column counts, lane counts, grid sizes and binding overflow.
    pub fn new(capacity: u32, lanes: u32, options: RunLengthOptions) -> Result<Self, PlanError> {
        let RunLengthOptions {
            columns,
            indexed,
            unique,
            lengths,
            ids,
            limits,
        } = options;
        if !(1..=4).contains(&columns) {
            return Err(PlanError::InvalidKeys);
        }
        let words = capacity
            .checked_mul(columns)
            .ok_or(PlanError::StorageSize)?;
        region(0, words.max(1), limits)?;
        let work = region(1, capacity, limits)?.end;
        let scan = ScanPlan::new(
            capacity,
            lanes,
            Element::U32,
            Layout::Arena {
                data: 1,
                workspace: work,
            },
            limits,
        )?;
        let groups = grid(
            capacity.div_ceil(lanes).max(1),
            limits.max_groups_per_dimension,
        )?;
        let offsets = region(work, (scan.workspace_bytes() / 4) as u32, limits)?.end;
        let mut next = region(offsets, work, limits)?.end;
        let unique = unique.then_some(next);
        if unique.is_some() {
            next = region(next, words, limits)?.end;
        }
        let lengths = lengths.then_some(next);
        if lengths.is_some() {
            next = region(next, capacity, limits)?.end;
        }
        let fields = |phase| {
            [
                capacity,
                columns,
                indexed as u32,
                phase,
                offsets,
                unique.unwrap_or(0),
                lengths.unwrap_or(0),
                ids as u32,
            ]
        };
        let mut schedule = Schedule::default();
        schedule.push(groups, &fields(1));
        schedule.scan(&scan);
        schedule.push(groups, &fields(2));
        if lengths.is_some() || ids {
            schedule.push(groups, &fields(3));
        }
        Ok(Self {
            offsets,
            unique,
            lengths,
            ids: ids.then_some(1),
            lanes,
            capacity,
            scratch_words: lanes,
            workspace_bytes: u64::from(next) * 4,
            schedule,
        })
    }
    /// Maximum input rows and word stride of the key columns.
    pub fn capacity(&self) -> u32 {
        self.capacity
    }
    plan_accessors!();
}

use super::{
    Dispatch, Element, Layout, Limits, PlanError, ScanPlan, Schedule, disjoint, grid, region,
};

/// Storage bindings used by [`CompactPlan`]. All offsets count four-byte words.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum CompactLayout {
    /// Separate flags, indices and workspace bindings, all starting at zero.
    #[default]
    Separate,
    /// Use `device::raw::compact` with three disjoint regions in the same binding.
    Arena {
        /// Start of the immutable input flags.
        flags: u32,
        /// Start of the output IDs. IDs are relative to the flags base.
        indices: u32,
        /// Start of the count, indirect arguments and temporary data.
        workspace: u32,
    },
}

/// Settings for [`CompactPlan::new`]. The default selects into separate storage.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct CompactOptions {
    /// Append rejected IDs after selected IDs, preserving order in both groups.
    pub partition: bool,
    /// Lanes in the next pass, used to size the indirect grid for matches.
    /// Defaults to the compaction workgroup size.
    pub consumer_lanes: Option<u32>,
    /// Choose separate bindings or absolute word offsets in an arena.
    pub layout: CompactLayout,
    /// Limits enabled on the target device.
    pub limits: Limits,
}

/// Select or partition a stream in input order. The GPU writes a count and
/// dispatch arguments so the next pass can process just the matches.
///
/// For flags `[0, 7, 0, 1, 1]`, selection writes `[1, 3, 4]` and leaves the
/// tail untouched. Partition writes `[1, 3, 4, 0, 2]`. Both report three matches.
/// Use `compact_indices` for flags or `compact_position` for your own predicate.
///
/// ```
/// use nibe_gpu::plan::{CompactPlan, CompactOptions};
/// let plan = CompactPlan::select(1_000_000, 256)?;
/// assert_eq!(plan.workspace_bytes(), 15_656);
/// assert_eq!(plan.dispatches().len(), 5);
///
/// // Use 64 lanes for the consumer, regardless of the compaction pipeline.
/// let plan = CompactPlan::new(100, 128, CompactOptions {
///     partition: true, consumer_lanes: Some(64), ..Default::default()
/// })?;
/// assert_eq!(plan.dispatches().len(), 1);
/// assert_eq!(plan.indirect_offset(), 4);
/// # Ok::<(), nibe_gpu::plan::PlanError>(())
/// ```
///
/// See the [compaction tutorial](https://phayes.github.io/nibe/tutorial/compact.html)
/// for the entry points, buffer bindings and indirect consumer.
#[derive(Clone, Debug)]
pub struct CompactPlan {
    count: u32,
    lanes: u32,
    consumer_lanes: u32,
    partition: bool,
    layout: CompactLayout,
    workspace_bytes: u64,
    schedule: Schedule,
}

impl CompactPlan {
    /// Keep only matches. Use separate buffers and default device limits.
    ///
    /// # Errors
    ///
    /// Returns a [`PlanError`] if the grid, lane count or storage size is invalid.
    pub fn select(count: u32, lanes: u32) -> Result<Self, PlanError> {
        Self::new(count, lanes, CompactOptions::default())
    }

    /// Place matches first and rejected items second, both in input order.
    /// Uses the same bindings and limits as [`select`](Self::select).
    ///
    /// # Errors
    ///
    /// Returns a [`PlanError`] if the grid, lane count or storage size is invalid.
    pub fn partition(count: u32, lanes: u32) -> Result<Self, PlanError> {
        Self::new(
            count,
            lanes,
            CompactOptions {
                partition: true,
                ..Default::default()
            },
        )
    }

    /// Plan for `count` items with `lanes` invocations per workgroup.
    /// Reuse the plan when only the flags or input values change.
    /// Reserve `count` words each for flags and indices, even for sparse matches.
    /// Bind at least one word for each empty array. The empty plan clears the header.
    ///
    /// # Errors
    ///
    /// - [`PlanError::WorkgroupSize`] if either lane count is zero or too large.
    /// - [`PlanError::DispatchSize`] if any grid, including the worst-case
    ///   indirect dispatch, exceeds the enabled limits.
    /// - [`PlanError::StorageSize`] on word index or binding overflow.
    /// - [`PlanError::Overlap`] for overlapping arena regions.
    pub fn new(count: u32, lanes: u32, options: CompactOptions) -> Result<Self, PlanError> {
        let CompactOptions {
            partition,
            consumer_lanes,
            layout,
            limits,
        } = options;
        let consumer = consumer_lanes.unwrap_or(lanes);
        if lanes == 0 || consumer == 0 || lanes.max(consumer) > limits.max_lanes {
            return Err(PlanError::WorkgroupSize);
        }
        let limit = limits.max_groups_per_dimension;
        let blocks = count.div_ceil(lanes).max(1);
        let groups = grid(blocks, limit)?;
        grid(count.div_ceil(consumer).max(1), limit)?;
        let (flags, ids, work) = match layout {
            CompactLayout::Separate => (0, 0, 0),
            CompactLayout::Arena {
                flags,
                indices,
                workspace,
            } => (flags, indices, workspace),
        };
        let input = region(flags, count, limits)?;
        let output = region(ids, count, limits)?;
        let header = region(work, 4, limits)?;
        let record = |phase| [count, flags, ids, work, blocks, phase, limit, consumer];
        let mut schedule = Schedule::default();
        let mut workspace_bytes = 16;
        if blocks > 1 {
            let totals = region(header.end, blocks, limits)?.end;
            let scan = ScanPlan::new(
                blocks,
                lanes,
                Element::U32,
                Layout::Arena {
                    data: header.end,
                    workspace: totals,
                },
                limits,
            )?;
            workspace_bytes += u64::from(blocks) * 4 + scan.workspace_bytes();
            schedule.push(groups, &record(1));
            schedule.scan(&scan);
        }
        if matches!(layout, CompactLayout::Arena { .. }) {
            let temporary = region(work, (workspace_bytes / 4) as u32, limits)?;
            disjoint(&input, &output)?;
            disjoint(&input, &temporary)?;
            disjoint(&output, &temporary)?;
        }
        schedule.push(groups, &record(if partition { 3 } else { 2 }));
        Ok(Self {
            consumer_lanes: consumer,
            partition,
            count,
            lanes,
            layout,
            workspace_bytes,
            schedule,
        })
    }

    /// Number of input items, also the maximum output length.
    pub fn count(&self) -> u32 {
        self.count
    }

    /// Set the compaction shader's `WORKGROUP_SIZE` to this value.
    pub fn lanes(&self) -> u32 {
        self.lanes
    }

    /// Set the indirect consumer's `WORKGROUP_SIZE` to this value.
    pub fn consumer_lanes(&self) -> u32 {
        self.consumer_lanes
    }

    /// True when the output includes rejected items after all matches.
    pub fn is_partition(&self) -> bool {
        self.partition
    }

    /// Binding layout and the arena offsets if applicable.
    pub fn layout(&self) -> CompactLayout {
        self.layout
    }

    /// Free ordinary scratch words per workgroup. No atomic scratch is needed.
    pub fn scratch_words(&self) -> u32 {
        self.lanes
    }

    /// Bytes for the result header and temporary storage, excluding flags and output.
    pub fn workspace_bytes(&self) -> u64 {
        self.workspace_bytes
    }

    /// Byte position of the selected count relative to the bound range.
    pub fn count_offset(&self) -> u64 {
        match self.layout {
            CompactLayout::Separate => 0,
            CompactLayout::Arena { workspace, .. } => u64::from(workspace) * 4,
        }
    }

    /// Byte position of the indirect grid relative to the bound range.
    /// Add the binding's buffer offset before dispatching indirectly.
    pub fn indirect_offset(&self) -> u64 {
        self.count_offset() + 4
    }

    /// Upload once. Bind a 48-byte dynamic uniform at the start of each 256-byte slot.
    pub fn parameters(&self) -> &[u8] {
        &self.schedule.parameters
    }

    /// Record these commands in order with the same pipeline and bindings.
    pub fn dispatches(&self) -> &[Dispatch] {
        &self.schedule.dispatches
    }
}

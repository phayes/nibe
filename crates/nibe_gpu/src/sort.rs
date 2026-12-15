use super::{
    Dispatch, Element, Layout, Limits, PlanError, ScanPlan, Schedule, disjoint, grid, region,
};

/// A column of unsigned keys. Element `id` has key `keys[offset + id]`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct SortKey {
    /// First word in the key binding or arena.
    pub offset: u32,
    /// Compare this many low bits, from 1 to 32. Higher bits are ignored.
    pub bits: u32,
}

/// Where to place the sorted IDs and temporary storage.
#[derive(Clone, Copy, Debug, PartialEq, Eq, Default)]
pub enum SortLayout {
    /// Use `device::sort` with keys, indices and workspace bound separately.
    #[default]
    Separate,
    /// Use `device::raw::sort` with a single read-write array of words.
    Arena {
        /// First index word, also the start of the final result.
        indices: u32,
        /// First temporary word.
        workspace: u32,
    },
}

/// Customize [`SortPlan::new`]. Offsets are in four-byte words.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct SortOptions<'a> {
    /// One to four columns, **primary first**. Defaults to one full word at offset zero.
    pub keys: &'a [SortKey],
    /// Read the live count from this word in the index binding or arena.
    /// The shader clamps it to capacity. Omit to sort the whole capacity.
    pub count_at: Option<u32>,
    /// Sort IDs already in the index list. Otherwise generate IDs from zero.
    pub existing_indices: bool,
    /// Separate bindings by default.
    pub layout: SortLayout,
    /// Limits enabled on the target device.
    pub limits: Limits,
}

impl Default for SortOptions<'_> {
    fn default() -> Self {
        Self {
            keys: &[SortKey {
                offset: 0,
                bits: 32,
            }],
            count_at: None,
            existing_indices: false,
            layout: SortLayout::Separate,
            limits: Limits::default(),
        }
    }
}

/// Stable ascending radix sort of indices. The key buffer stays unchanged.
///
/// For keys `[8, 2, 8, 3]`, read `[1, 3, 0, 2]` from the index binding after
/// the last dispatch. No upload of initial indices is required.
///
/// ```
/// use nibe_gpu::plan::{SortKey, SortOptions, SortPlan};
/// let plan = SortPlan::u32(1_000_000, 256)?;
/// assert_eq!(plan.atomic_scratch_words(), 128);
///
/// // Group 100 triangles by mesh, then order by Morton code within a mesh.
/// // The two columns are stored consecutively in the key binding.
/// let plan = SortPlan::new(100, 64, SortOptions {
///     keys: &[SortKey { offset: 0, bits: 5 }, SortKey { offset: 100, bits: 30 }],
///     ..Default::default()
/// })?;
/// assert_eq!(plan.dispatches().len(), 30);
/// # Ok::<(), nibe_gpu::plan::PlanError>(())
/// ```
///
/// See the [sorting tutorial](https://phayes.github.io/nibe/tutorial/sort.html)
/// for the shader, binding sizes, GPU counts and dispatch loop.
#[derive(Clone, Debug)]
pub struct SortPlan {
    capacity: u32,
    layout: SortLayout,
    index_binding_bytes: u64,
    lanes: u32,
    workspace_bytes: u64,
    schedule: Schedule,
}

impl SortPlan {
    /// Sort every key using all 32 bits and separate bindings.
    /// Returns a [`PlanError`] if the workgroup, grid or storage exceeds default limits.
    pub fn u32(count: u32, lanes: u32) -> Result<Self, PlanError> {
        Self::new(count, lanes, SortOptions::default())
    }

    /// Plan an ascending stable sort of up to `capacity` IDs with `lanes` invocations
    /// per workgroup. Reuse this plan when only the keys or GPU count change.
    ///
    /// Reserve `capacity` words for each column and the index list. Keep all regions
    /// disjoint. Existing IDs must be below capacity, including with a shorter GPU count.
    /// Zero capacity is valid. Bind at least one word per binding even then.
    ///
    /// # Errors
    ///
    /// - [`PlanError::InvalidKeys`] for a key count outside 1 to 4 or width outside 1 to 32.
    /// - [`PlanError::Overlap`] when two regions share a word.
    /// - [`PlanError::StorageSize`] on binding or word index overflow.
    /// - [`PlanError::WorkgroupSize`] or [`PlanError::DispatchSize`] for an invalid grid.
    pub fn new(capacity: u32, lanes: u32, options: SortOptions<'_>) -> Result<Self, PlanError> {
        let SortOptions {
            keys,
            count_at,
            existing_indices,
            layout,
            limits,
        } = options;
        if !(1..=4).contains(&keys.len()) || keys.iter().any(|k| !(1..=32).contains(&k.bits)) {
            return Err(PlanError::InvalidKeys);
        }
        if lanes == 0 || lanes > limits.max_lanes {
            return Err(PlanError::WorkgroupSize);
        }
        let (ids, work) = match layout {
            SortLayout::Separate => (0, 0),
            SortLayout::Arena { indices, workspace } => (indices, workspace),
        };
        let blocks = capacity.div_ceil(lanes).max(1);
        let groups = grid(blocks, limits.max_groups_per_dimension)?;
        let bins = blocks.checked_mul(16).ok_or(PlanError::StorageSize)?;
        let hist = region(work, capacity, limits)?.end;
        let totals = region(hist, bins, limits)?.end;
        let scan = ScanPlan::new(
            bins,
            lanes,
            Element::U32,
            Layout::Arena {
                data: hist,
                workspace: totals,
            },
            limits,
        )?;
        let workspace_bytes = u64::from(totals - work) * 4 + scan.workspace_bytes();
        let mut regions = vec![region(ids, capacity, limits)?];
        if let Some(at) = count_at {
            regions.push(region(at, 1, limits)?);
        }
        let separate_bytes = u64::from(capacity.max(count_at.map_or(0, |at| at + 1)).max(1)) * 4;
        if matches!(layout, SortLayout::Arena { .. }) {
            regions.push(work..(totals + (scan.workspace_bytes() / 4) as u32));
        } else {
            if regions.len() == 2 {
                disjoint(&regions[0], &regions[1])?;
            }
            regions.clear();
        }
        for key in keys {
            regions.push(region(key.offset, capacity, limits)?);
        }
        for (i, a) in regions.iter().enumerate() {
            for b in &regions[..i] {
                disjoint(a, b)?;
            }
        }

        let index_binding_bytes = match layout {
            SortLayout::Separate => separate_bytes,
            SortLayout::Arena { .. } => u64::from(regions.iter().map(|r| r.end).max().unwrap()) * 4,
        };
        let mut schedule = Schedule::default();
        let passes: u32 = keys.iter().map(|k| k.bits.div_ceil(4)).sum();
        let dynamic = u32::from(count_at.is_some()) * 16;
        let mut implicit = !existing_indices;
        let mut temporary = implicit && passes % 2 == 1;
        for key in keys.iter().rev() {
            for shift in (0..key.bits).step_by(4) {
                let mode = dynamic + u32::from(temporary) * 4 + u32::from(implicit) * 8;
                let record = |phase| {
                    [
                        capacity,
                        ids,
                        work,
                        key.offset,
                        shift,
                        (key.bits - shift).min(4),
                        mode + phase,
                        count_at.unwrap_or(0),
                    ]
                };
                schedule.push(groups, &record(1));
                schedule.scan(&scan);
                schedule.push(groups, &record(2));
                implicit = false;
                temporary = !temporary;
            }
        }
        if temporary {
            schedule.push(
                groups,
                &[
                    capacity,
                    ids,
                    work,
                    0,
                    0,
                    0,
                    dynamic + 3,
                    count_at.unwrap_or(0),
                ],
            );
        }
        Ok(Self {
            capacity,
            layout,
            index_binding_bytes,
            lanes,
            workspace_bytes,
            schedule,
        })
    }

    /// Maximum number of IDs. A GPU count can reduce this at dispatch time.
    pub fn capacity(&self) -> u32 {
        self.capacity
    }

    /// Identifies which shader to use and the arena offsets, if any.
    pub fn layout(&self) -> SortLayout {
        self.layout
    }

    /// Required size of the binding containing the output indices, in bytes.
    ///
    /// Includes the optional count word and gaps. For an arena, this sizes
    /// the entire binding including key columns and temporary workspace.
    pub fn index_binding_bytes(&self) -> u64 {
        self.index_binding_bytes
    }

    /// Use this value for `WORKGROUP_SIZE` in every dispatch.
    pub fn lanes(&self) -> u32 {
        self.lanes
    }

    /// Free ordinary scratch words per workgroup. Add any live parent allocations.
    pub fn scratch_words(&self) -> u32 {
        self.lanes
    }

    /// Free atomic scratch words per workgroup for the 16 lane masks.
    pub fn atomic_scratch_words(&self) -> u32 {
        16 * self.lanes.div_ceil(32)
    }

    /// Temporary storage bytes, excluding the final index list. No clearing required.
    pub fn workspace_bytes(&self) -> u64 {
        self.workspace_bytes
    }

    /// Upload this uniform buffer once before recording the sort.
    /// Bind 48 bytes at each dynamic offset in this 256-byte-stride buffer.
    pub fn parameters(&self) -> &[u8] {
        &self.schedule.parameters
    }

    /// Record these commands in order with the same `radix_sort_indices` entry point and bindings.
    pub fn dispatches(&self) -> &[Dispatch] {
        &self.schedule.dispatches
    }
}

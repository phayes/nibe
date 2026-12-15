//! Schedule device-wide GPU algorithms.
//!
//! Use [`CompactPlan`] to select or partition items, [`SortPlan`] for a stable
//! permutation by unsigned keys and [`ScanPlan`] for prefix sums. Each planner
//! prepares one uniform upload and a list of dispatches for one pipeline.
//!
//! [`ReducePlan`] combines a whole stream. [`RunLengthPlan`] groups adjacent
//! keys, and [`ReduceByKeyPlan`] combines the values for each run.
//! [`HistogramPlan`] counts bins and builds an offset table. Once values
//! are grouped, [`SegmentPlan`] reduces or scans each range and
//! [`SegmentSortPlan`] stably orders IDs within each range.
//!
//! # Prefix sums
//!
//! A scan gives each input a position in a shared output buffer. Suppose four
//! cells emit `[3, 0, 2, 4]` vertices. The first cell writes three vertices,
//! the second writes none, and the third starts at offset 3.
//!
//! | Shader operation | Values after the scan | Meaning |
//! | --- | --- | --- |
//! | `exclusive_scan_sum_u32` | `[0, 3, 3, 5]` | Start of each cell's range |
//! | `inclusive_scan_sum_u32` | `[3, 3, 5, 9]` | End of each range, one past the last vertex |
//!
//! Both shaders overwrite the counts and write the total, `9`, to the first
//! workspace element. Sums wrap modulo 2^32. If you use the results as
//! offsets, make sure the total fits in a `u32`.
//!
//! ## Choose a scan plan
//!
//! - [`ScanPlan::u32`] scans one count per input, such as a vertex count.
//! - [`ScanPlan::vec2u`] scans two counts per input independently, such as
//!   vertex and index counts.
//! - [`ScanPlan::new`] lets you put both regions in one buffer or supply
//!   device-specific [`Limits`].
//!
//! The plan depends on the array length, element type, storage layout and
//! workgroup size. The same plan works for either scan operation. See
//! [`ScanPlan`] for a Rust example that prepares the buffers and dispatches.
//!
//! ## Match the shader to the scan plan
//!
//! This WESL entry point implements one step of a [`ScanPlan::u32`] scan.
//! Use it for **every** dispatch in the plan. All lanes must participate,
//! including those past the end of the input. The scan handles partial blocks.
//!
//! ```wesl
//! public import workgroup::context::WORKGROUP_SIZE;
//! import workgroup::context::WorkgroupContext;
//! import nibe_gpu::device::scan::{ScanStep, exclusive_scan_sum_u32};
//!
//! @group(0) @binding(0) var<uniform> params: ScanStep;
//! @group(0) @binding(1) var<storage, read_write> counts: array<u32>;
//! @group(0) @binding(2) var<storage, read_write> workspace: array<u32>;
//!
//! @compute @workgroup_size(WORKGROUP_SIZE)
//! fn scan(ctx: WorkgroupContext, @builtin(workgroup_id) group: vec3u,
//!         @builtin(num_workgroups) groups: vec3u) {
//!     exclusive_scan_sum_u32(params, &counts, &workspace, group, groups, ctx);
//! }
//! ```
//!
//! For [`Layout::Arena`], use the [single-buffer shader](https://phayes.github.io/nibe/lib/device.html#module-devicerawscan)
//! and `RawScanStep`. Both layouts require a shader compiler that supports
//! `unrestricted_pointer_parameters`. The [scan tutorial](https://phayes.github.io/nibe/tutorial/scan.html)
//! continues through the dispatch that packs the vertices.

use std::fmt;

// Shared host interface for one-pipeline schedules with an output workspace.
macro_rules! plan_accessors {
    () => {
        /// Pipeline workgroup width.
        pub fn lanes(&self) -> u32 {
            self.lanes
        }
        /// Free ordinary workgroup scratch in four-byte words.
        pub fn scratch_words(&self) -> u32 {
            self.scratch_words
        }
        /// Bytes for the workspace binding, including any results stored in it.
        pub fn workspace_bytes(&self) -> u64 {
            self.workspace_bytes
        }
        /// Upload once. Each dynamic uniform starts on a 256-byte boundary.
        pub fn parameters(&self) -> &[u8] {
            &self.schedule.parameters
        }
        /// Dispatch in order with the same pipeline and storage bindings.
        pub fn dispatches(&self) -> &[Dispatch] {
            &self.schedule.dispatches
        }
    };
}

#[path = "runs.rs"]
mod runs;
pub use runs::{RunLengthOptions, RunLengthPlan};

#[path = "reduce.rs"]
mod reduce;
pub use reduce::{ReducePlan, Reduction};

#[path = "segments.rs"]
mod segments;
pub use segments::{SegmentOptions, SegmentPlan, SegmentScan};

#[path = "histogram.rs"]
mod histogram;
pub use histogram::HistogramPlan;

#[path = "by_key.rs"]
mod by_key;
pub use by_key::{ReduceByKeyOptions, ReduceByKeyPlan};

#[path = "segment_sort.rs"]
mod segment_sort;
pub use segment_sort::{SegmentSortOptions, SegmentSortPlan};

#[path = "compact.rs"]
mod compact;
pub use compact::{CompactLayout, CompactOptions, CompactPlan};

#[path = "sort.rs"]
mod sort;
pub use sort::{SortKey, SortLayout, SortOptions, SortPlan};

/// One GPU command in a device plan.
///
/// For each step, select the uniform record at [`parameter_offset`](Self::parameter_offset)
/// and dispatch [`workgroups`](Self::workgroups). Keep the same pipeline and
/// storage bindings for the whole sequence.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Dispatch {
    /// Workgroup counts along X, Y and Z. Pass all three to the dispatch
    /// command. Large dispatches can use multiple rows and planes.
    pub workgroups: [u32; 3],
    /// Byte offset of this step's record in the plan's uniform buffer.
    /// Use this as the dynamic offset of the uniform binding.
    pub parameter_offset: u32,
}

/// Where the shader reads the input and writes its temporary data and total.
///
/// Choose the layout that matches the shader entry point. Both layouts
/// replace the input with the scanned values.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Layout {
    /// Bind two read-write arrays to `nibe_gpu::device::scan`. Both start at
    /// element zero. Read the total from `workspace[0]` after the last dispatch.
    #[default]
    Separate,
    /// Bind one read-write array to `nibe_gpu::device::raw::scan`.
    ///
    /// Both offsets count elements from the start of the binding. An offset
    /// of 1 skips four bytes for [`Element::U32`] or eight for [`Element::Vec2u`].
    /// Keep the regions disjoint until the last dispatch completes. See
    /// [`ScanPlan::new`] for an example that sizes the whole binding.
    Arena {
        /// Index of the first input element, also the start of the result.
        data: u32,
        /// Index of the total, followed by temporary block sums.
        workspace: u32,
    },
}

/// Device limits used by the planners to check buffer sizes and shape the grid.
///
/// The short constructors use the defaults below. For a specific device, use
/// the limits enabled on that device. Check the linked shader's workgroup
/// memory separately, including [scratch storage](ScanPlan::scratch_words),
/// allocator metadata and any other workgroup variables.
///
/// # Example
///
/// Limiting each axis to two groups forces five blocks onto a 3D grid.
/// The shader skips the three unused groups. Nine blocks exceed this limit.
///
/// ```
/// use nibe_gpu::plan::{Element, Layout, Limits, PlanError, ScanPlan};
///
/// let limits = Limits { max_groups_per_dimension: 2, ..Limits::default() };
/// let plan = |count| ScanPlan::new(count, 64, Element::U32, Layout::Separate, limits);
///
/// // Each workgroup can scan 64 × 8 = 512 counts.
/// assert_eq!(plan(2_049)?.dispatches()[0].workgroups, [2, 2, 2]);
/// assert!(matches!(plan(4_097), Err(PlanError::DispatchSize)));
/// # Ok::<(), PlanError>(())
/// ```
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Limits {
    /// Maximum lanes per workgroup. For a one-dimensional workgroup, use the
    /// smaller of the X size limit and the total invocation limit. Defaults to 256.
    pub max_lanes: u32,
    /// Maximum workgroups along each axis of one dispatch. Defaults to 65,535.
    pub max_groups_per_dimension: u32,
    /// Maximum bytes in any one storage binding. Defaults to 128 MiB.
    /// With [`Layout::Arena`], this must cover both regions and any gaps.
    pub max_storage_binding_bytes: u64,
}

impl Default for Limits {
    fn default() -> Self {
        Self {
            max_lanes: 256,
            max_groups_per_dimension: 65535,
            max_storage_binding_bytes: 128 << 20,
        }
    }
}

/// The type of each element in both the input and workspace arrays.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Element {
    /// One 32-bit count per element. Use a shader function ending in `_u32`.
    U32,
    /// Two independent 32-bit counts per element. Use a function ending in
    /// `_vec2u`. Overflow in one component never carries into the other.
    Vec2u,
}

/// Why a device algorithm cannot run with the requested layout, workgroup size or limits.
///
/// Planning checks sizes and offsets before you allocate buffers. It cannot
/// check input values, such as an index or a sum that must fit in `u32`.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum PlanError {
    /// Supply one to four key columns, each using 1 through 32 low bits.
    InvalidKeys,
    /// The lane count is zero, exceeds [`Limits::max_lanes`], or requires
    /// more scratch words than a `u32` can represent.
    WorkgroupSize,
    /// The workgroup grid exceeds [`Limits::max_groups_per_dimension`] even
    /// across three dimensions, or the limit is zero. Try more lanes per group.
    DispatchSize,
    /// A binding exceeds [`Limits::max_storage_binding_bytes`] or an end
    /// offset overflows `u32`. Check the element size and arena offsets.
    StorageSize,
    /// Two regions share words in a binding. Check the input, output,
    /// workspace and any count word when planning a scan, sort or compaction.
    Overlap,
}

impl fmt::Display for PlanError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(match self {
            Self::InvalidKeys => "expected 1 to 4 sort keys of 1 to 32 bits each",
            Self::WorkgroupSize => "invalid workgroup size or scratch word count",
            Self::DispatchSize => "plan exceeds the workgroup grid limit",
            Self::StorageSize => "plan exceeds storage binding or u32 indexing limits",
            Self::Overlap => "storage regions overlap",
        })
    }
}
impl std::error::Error for PlanError {}

/// The buffer sizes, uniform data and ordered dispatches for one device-wide scan.
///
/// Build a plan on the CPU before allocating GPU resources. Your application
/// creates the pipeline and buffers, uploads [`parameters()`](Self::parameters)
/// once and records [`dispatches()`](Self::dispatches) in order. Reuse the
/// plan when the input values change but the length and configuration stay
/// the same.
///
/// The shader decides whether to write **exclusive** starting offsets or
/// **inclusive** ends. For counts `[3, 0, 2, 4]` the results are `[0, 3, 3, 5]`
/// or `[3, 3, 5, 9]` respectively. Either operation replaces the input and
/// writes `9` to the first workspace element. Each sum wraps at 2^32.
///
/// # Plan a million counts
///
/// Use [`ScanPlan::u32`](Self::u32) for one count per item. The second
/// argument is the number of lanes **per workgroup**. Set the shader's
/// `WORKGROUP_SIZE` to that same value.
///
/// ```
/// use nibe_gpu::plan::ScanPlan;
/// use workgroup::config::WorkgroupConfig;
///
/// let plan = ScanPlan::u32(1_000_000, 256)?;
/// let config = WorkgroupConfig::linear(plan.lanes())
///     .with_scratch_words(plan.scratch_words());
///
/// // Use the same name mangler that linked the shader.
/// let constants = config.pipeline_constants(&wesl::mangler::EscapeMangler)?;
/// assert_eq!(plan.scratch_words(), 256);     // per workgroup
/// assert_eq!(plan.workspace_bytes(), 1_960); // shared by all workgroups
/// assert_eq!(plan.parameters().len(), 768);  // three uniform slots
/// # Ok::<(), Box<dyn std::error::Error>>(())
/// ```
///
/// Use `constants` when creating the compute pipeline. The
/// [example entry point](crate::plan#match-the-shader-to-the-scan-plan) uses these
/// bindings in group 0.
///
/// | Binding | Resource | Size for this example |
/// | --- | --- | --- |
/// | 0 | Uniform buffer with dynamic offsets | Upload 768 bytes and bind a 16-byte range at offset 0 |
/// | 1 | Read-write storage for counts, then results | 4,000,000 bytes |
/// | 2 | Read-write storage for the total and block sums | 1,960 bytes, no initialization needed |
///
/// # Record the scan
///
/// At 256 lanes, each workgroup handles up to 2,048 counts. The first
/// dispatch reduces the input to 489 block sums. One group scans those
/// sums, then 489 groups apply the offsets to the original counts.
///
/// Use a shader compiler with `unrestricted_pointer_parameters` support.
/// With a `wgpu` compute pass, set the pipeline once and change only the
/// dynamic uniform offset between dispatches. This example assumes
/// `bindings` contains the three resources above.
///
/// ```rust,ignore
/// pass.set_pipeline(&scan_pipeline);
/// for step in plan.dispatches() {
///     pass.set_bind_group(0, &bindings, &[step.parameter_offset]);
///     let [x, y, z] = step.workgroups;
///     pass.dispatch_workgroups(x, y, z);
/// }
/// ```
///
/// Read the scanned values and `workspace[0]` in a later dispatch. If you need
/// the original counts again, preserve a copy before running the scan.
/// See the [scan tutorial](https://phayes.github.io/nibe/tutorial/scan.html)
/// for a complete packing example.
#[derive(Debug)]
pub struct ScanPlan {
    lanes: u32,
    count: u32,
    layout: Layout,
    element: Element,
    dispatches: Vec<Dispatch>,
    parameters: Vec<u8>,
    workspace_bytes: u64,
    scratch_words: u32,
}

impl ScanPlan {
    /// Plans a scan of `count` scalar `u32` values using two storage bindings.
    ///
    /// Use `exclusive_scan_sum_u32` for starting offsets or
    /// `inclusive_scan_sum_u32` for ends. Each workgroup has `lanes` threads.
    /// A single dispatch suffices for up to `8 * lanes` values.
    ///
    /// Even when `count` is zero, bind at least one element to each array
    /// and run the dispatch. It writes a zero total without reading the input.
    ///
    /// ```
    /// use nibe_gpu::plan::ScanPlan;
    ///
    /// let plan = ScanPlan::u32(0, 64)?;
    /// assert_eq!(plan.workspace_bytes(), 4);
    /// assert_eq!(plan.dispatches().len(), 1);
    /// assert_eq!(plan.dispatches()[0].workgroups, [1, 1, 1]);
    /// # Ok::<(), nibe_gpu::plan::PlanError>(())
    /// ```
    ///
    /// # Errors
    ///
    /// Returns a [`PlanError`] if the lane count, grid or binding size
    /// exceeds the [default limits](Limits), or if `lanes` is zero.
    pub fn u32(count: u32, lanes: u32) -> Result<Self, PlanError> {
        Self::new(
            count,
            lanes,
            Element::U32,
            Layout::Separate,
            Limits::default(),
        )
    }

    /// Plans two independent sums over `count` pairs using two storage bindings.
    ///
    /// Each input and workspace element is one eight-byte `vec2u`. Use
    /// `exclusive_scan_sum_vec2u` or `inclusive_scan_sum_vec2u` with `lanes`
    /// threads per workgroup.
    ///
    /// For example, store each cell's vertex and index counts together.
    /// An exclusive scan of `[(3, 3), (4, 6), (0, 0)]` gives starting offsets
    /// `[(0, 0), (3, 3), (7, 9)]` and a total of `(7, 9)`.
    ///
    /// ```
    /// use nibe_gpu::plan::ScanPlan;
    ///
    /// let plan = ScanPlan::vec2u(3, 64)?; // three pairs, six scalar counts
    /// assert_eq!(plan.workspace_bytes(), 8); // just the total pair
    /// assert_eq!(plan.scratch_words(), 256); // four words per lane
    /// # Ok::<(), nibe_gpu::plan::PlanError>(())
    /// ```
    ///
    /// # Errors
    ///
    /// Returns a [`PlanError`] for zero lanes or when the workgroup,
    /// grid or either binding exceeds the [default limits](Limits).
    pub fn vec2u(count: u32, lanes: u32) -> Result<Self, PlanError> {
        Self::new(
            count,
            lanes,
            Element::Vec2u,
            Layout::Separate,
            Limits::default(),
        )
    }

    /// Plans a scan with a custom storage layout or device limits.
    ///
    /// Pass the number of elements as `count` and their type as `element`.
    /// Set `lanes` to the workgroup size of your compute pipeline. Choose [`Layout::Separate`]
    /// for two bindings or [`Layout::Arena`] for a single array.
    ///
    /// # Place the workspace after the input
    ///
    /// This example scans 1,000 pairs with `device::raw::scan`. Put the
    /// workspace at element 1,000, which is byte 8,000. After the last
    /// dispatch, read the total at `arena[1000]`.
    ///
    /// ```
    /// use nibe_gpu::plan::{Element, Layout, Limits, ScanPlan};
    ///
    /// let count = 1_000;
    /// let layout = Layout::Arena { data: 0, workspace: count };
    /// let plan = ScanPlan::new(count, 64, Element::Vec2u, layout, Limits::default())?;
    ///
    /// let input_bytes = u64::from(count) * 8;
    /// let binding_bytes = input_bytes + plan.workspace_bytes();
    /// assert_eq!(binding_bytes, 8_024); // input, total and two block sums
    /// # Ok::<(), nibe_gpu::plan::PlanError>(())
    /// ```
    ///
    /// # Errors
    ///
    /// - [`PlanError::WorkgroupSize`] if `lanes` is zero, exceeds the device
    ///   limit or makes the scratch word count overflow.
    /// - [`PlanError::DispatchSize`] if a dispatch cannot fit the grid limits.
    /// - [`PlanError::StorageSize`] if a binding is too large or an end
    ///   offset overflows `u32`.
    /// - [`PlanError::Overlap`] if the arena regions intersect.
    pub fn new(
        count: u32,
        lanes: u32,
        element: Element,
        layout: Layout,
        limits: Limits,
    ) -> Result<Self, PlanError> {
        if lanes == 0 || lanes > limits.max_lanes {
            return Err(PlanError::WorkgroupSize);
        }
        // Vector scans use four scratch words per lane even for two components.
        let scratch_words = match element {
            Element::U32 => lanes,
            Element::Vec2u => lanes.checked_mul(4).ok_or(PlanError::WorkgroupSize)?,
        };
        let (data, work) = match layout {
            Layout::Separate => (0, 0),
            Layout::Arena { data, workspace } => (data, workspace),
        };
        let bytes = match element {
            Element::U32 => 4u64,
            Element::Vec2u => 8,
        };
        let end = data.checked_add(count).ok_or(PlanError::StorageSize)?;
        let mut next = work.checked_add(1).ok_or(PlanError::StorageSize)?;
        let mut levels = Vec::new();
        let (mut n, mut first) = (count, data);
        loop {
            // Divide twice to avoid overflow in 8 * lanes for custom limits.
            let groups = n.div_ceil(8).div_ceil(lanes).max(1);
            let other = if groups == 1 { work } else { next };
            // Bit 2 selects workspace as the level's input. Low bits select
            // reduction (0), root scan (1) or scan with block offsets (2).
            let flags = u32::from(!levels.is_empty()) * 4;
            levels.push((
                [n, first, other, flags],
                grid(groups, limits.max_groups_per_dimension)?,
            ));
            if groups == 1 {
                break;
            }
            n = groups;
            first = next;
            next = next.checked_add(groups).ok_or(PlanError::StorageSize)?;
        }
        if u64::from(end.max(next)) * bytes > limits.max_storage_binding_bytes {
            return Err(PlanError::StorageSize);
        }
        if matches!(layout, Layout::Arena { .. }) && count != 0 && data < next && work < end {
            return Err(PlanError::Overlap);
        }
        let mut plan = Self {
            lanes,
            count,
            layout,
            element,
            dispatches: Vec::new(),
            parameters: Vec::new(),
            scratch_words,
            workspace_bytes: u64::from(next - work) * bytes,
        };
        let (root, lower) = levels.split_last().unwrap();
        for level in lower {
            plan.push(*level, 0);
        }
        plan.push(*root, 1);
        for level in lower.iter().rev() {
            plan.push(*level, 2);
        }
        Ok(plan)
    }

    fn push(&mut self, (mut words, workgroups): ([u32; 4], [u32; 3]), phase: u32) {
        // At most 21 steps for u32 counts and at least eight elements per block.
        let offset = self.parameters.len();
        self.dispatches.push(Dispatch {
            workgroups,
            parameter_offset: offset as u32,
        });
        self.parameters.resize(offset + 256, 0);
        words[3] |= phase;
        for (dst, word) in self.parameters[offset..]
            .as_chunks_mut::<4>()
            .0
            .iter_mut()
            .zip(words)
        {
            dst.copy_from_slice(&word.to_le_bytes());
        }
    }

    /// Returns the number of invocations per workgroup.
    ///
    /// Use this value for the shader's `WORKGROUP_SIZE` override. The number
    /// of groups to launch comes from [`Dispatch::workgroups`].
    pub fn lanes(&self) -> u32 {
        self.lanes
    }

    /// Returns the number of input elements, counting a pair as one element.
    ///
    /// If the GPU produces the length and the host only knows the capacity,
    /// plan for that capacity and zero the unused input before each scan.
    pub fn count(&self) -> u32 {
        self.count
    }

    /// Returns the binding layout and, for an arena, the two element offsets.
    pub fn layout(&self) -> Layout {
        self.layout
    }

    /// Returns the element type to use for both storage regions and the scan function.
    pub fn element(&self) -> Element {
        self.element
    }

    /// Returns the number of free four-byte scratch words required per workgroup.
    ///
    /// Allow one word per lane for `u32` or four for `vec2u`. Add any other
    /// allocations held across the call when setting `SCRATCH_SIZE`.
    /// If a group reports scratch exhaustion, discard the results and
    /// restore the input before retrying with more scratch.
    pub fn scratch_words(&self) -> u32 {
        self.scratch_words
    }

    /// Returns the storage bytes needed for the total and temporary block sums.
    ///
    /// Allocate this much for the second binding with [`Layout::Separate`].
    /// For [`Layout::Arena`], the size starts at the workspace offset. It
    /// excludes the input, gaps, uniforms and per-workgroup scratch.
    /// Even an empty scan needs room for one total.
    pub fn workspace_bytes(&self) -> u64 {
        self.workspace_bytes
    }

    /// Returns the complete uniform buffer to upload once for this plan.
    ///
    /// Each dispatch has a 16-byte `ScanStep` or `RawScanStep` record in a
    /// zero-padded 256-byte slot. The four little-endian `u32` fields are
    /// `count`, `first`, `other` and `flags`.
    ///
    /// Bind a 16-byte range and select each record with
    /// [`Dispatch::parameter_offset`]. Writing all records to the same
    /// address before submission can leave every step reading the last one.
    pub fn parameters(&self) -> &[u8] {
        &self.parameters
    }

    /// Returns the GPU commands in execution order, including the step that
    /// writes the total for an empty scan.
    ///
    /// Each step depends on the preceding dispatch's storage writes.
    /// Keep the pipeline and storage bindings fixed while advancing the
    /// uniform offset. For example, one element beyond a full block needs
    /// a reduction, a scan of two block sums and a final scan of the input.
    ///
    /// ```
    /// use nibe_gpu::plan::{Dispatch, ScanPlan};
    ///
    /// let plan = ScanPlan::u32(2_049, 256)?;
    /// assert_eq!(plan.dispatches(), &[
    ///     Dispatch { workgroups: [2, 1, 1], parameter_offset: 0 },
    ///     Dispatch { workgroups: [1, 1, 1], parameter_offset: 256 },
    ///     Dispatch { workgroups: [2, 1, 1], parameter_offset: 512 },
    /// ]);
    /// # Ok::<(), nibe_gpu::plan::PlanError>(())
    /// ```
    pub fn dispatches(&self) -> &[Dispatch] {
        &self.dispatches
    }
}

// Prefer one group per row for small batches or when packing cannot
// at least halve the grid. The probe count rounds down because an
// incomplete final interval cannot contain an entire long row.
fn segment_groups(capacity: u32, segments: u32, lanes: u32, interval: u32) -> u32 {
    let packed = segments.div_ceil(lanes).saturating_add(capacity / interval);
    if segments >= 256 && packed <= segments / 2 {
        packed
    } else {
        segments.max(1)
    }
}

fn grid(groups: u32, limit: u32) -> Result<[u32; 3], PlanError> {
    if limit == 0 {
        return Err(PlanError::DispatchSize);
    }
    let x = groups.min(limit);
    let rows = groups.div_ceil(x);
    let y = rows.min(limit);
    let z = rows.div_ceil(y);
    if z > limit {
        return Err(PlanError::DispatchSize);
    }
    Ok([x, y, z])
}

// Composite algorithms embed the raw scan record at the front of their
// uniforms. All following fields are zero in a scan dispatch.
#[derive(Clone, Debug, Default)]
struct Schedule {
    parameters: Vec<u8>,
    dispatches: Vec<Dispatch>,
}

impl Schedule {
    fn push(&mut self, workgroups: [u32; 3], fields: &[u32]) {
        self.record(workgroups, fields, 16);
    }

    fn record(&mut self, workgroups: [u32; 3], fields: &[u32], offset: usize) {
        let start = self.parameters.len();
        self.dispatches.push(Dispatch {
            workgroups,
            parameter_offset: start as u32,
        });
        self.parameters.resize(start + 256, 0);
        for (dst, value) in self.parameters[start + offset..]
            .as_chunks_mut::<4>()
            .0
            .iter_mut()
            .zip(fields)
        {
            dst.copy_from_slice(&value.to_le_bytes());
        }
    }

    fn scan(&mut self, scan: &ScanPlan) {
        let base = self.parameters.len() as u32;
        self.parameters.extend_from_slice(scan.parameters());
        self.dispatches
            .extend(scan.dispatches().iter().map(|step| Dispatch {
                workgroups: step.workgroups,
                parameter_offset: base + step.parameter_offset,
            }));
    }
}

fn region(first: u32, len: u32, limits: Limits) -> Result<std::ops::Range<u32>, PlanError> {
    let end = first.checked_add(len).ok_or(PlanError::StorageSize)?;
    if u64::from(end) * 4 > limits.max_storage_binding_bytes {
        return Err(PlanError::StorageSize);
    }
    Ok(first..end)
}

fn disjoint(a: &std::ops::Range<u32>, b: &std::ops::Range<u32>) -> Result<(), PlanError> {
    if a.start.max(b.start) < a.end.min(b.end) {
        return Err(PlanError::Overlap);
    }
    Ok(())
}

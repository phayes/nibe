//! Plan GPU prefix sums without a GPU dependency.
//!
//! Upload [`ScanPlan::parameters`] once, bind a 16-byte uniform range with
//! dynamic offsets, then record [`ScanPlan::dispatches`] in order. The same
//! plan works for inclusive and exclusive sums. Set `WORKGROUP_SIZE` to the
//! plan's lane count. Each scan overwrites its input. The total is the first
//! workspace element, including for empty inputs.
//!
//! ```
//! use nibe_gpu::plan::ScanPlan;
//! let plan = ScanPlan::u32(1_000_000, 256).unwrap();
//! assert_eq!(plan.scratch_words(), 256);
//! assert_eq!(plan.workspace_bytes(), 1_960);
//! assert_eq!(plan.dispatches().len(), 3);
//! ```

use std::fmt;

/// One dispatch and its byte offset into the uniform buffer.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Dispatch {
    pub workgroups: [u32; 3],
    pub parameter_offset: u32,
}

/// Binding layout. All offsets count elements, including for `vec2u`.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub enum Layout {
    /// Two storage bindings starting at element zero.
    #[default]
    Separate,
    /// One binding for `device::raw::scan`. Regions must be disjoint.
    Arena { data: u32, workspace: u32 },
}

/// Limits used to validate bindings and shape dispatches. Defaults to
/// WebGPU baseline limits. Also check available workgroup memory for the
/// linked entry point, including scratch metadata and other live claims.
#[derive(Clone, Copy, Debug)]
pub struct Limits {
    pub max_lanes: u32,
    pub max_groups_per_dimension: u32,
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

/// A scalar count or two independently scanned counts.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Element {
    U32,
    Vec2u,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum PlanError {
    WorkgroupSize,
    DispatchSize,
    StorageSize,
    Overlap,
}

impl fmt::Display for PlanError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(match self {
            Self::WorkgroupSize => "invalid scan workgroup size or scratch word count",
            Self::DispatchSize => "scan exceeds the workgroup grid limit",
            Self::StorageSize => "scan exceeds storage binding or u32 indexing limits",
            Self::Overlap => "scan input and workspace overlap",
        })
    }
}
impl std::error::Error for PlanError {}

/// Reusable schedule and padded, little-endian `ScanStep` records.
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
    /// Plan an in-place scalar scan with separate workspace.
    pub fn u32(count: u32, lanes: u32) -> Result<Self, PlanError> {
        Self::new(
            count,
            lanes,
            Element::U32,
            Layout::Separate,
            Limits::default(),
        )
    }

    /// Plan an in-place pair scan with separate workspace.
    pub fn vec2u(count: u32, lanes: u32) -> Result<Self, PlanError> {
        Self::new(
            count,
            lanes,
            Element::Vec2u,
            Layout::Separate,
            Limits::default(),
        )
    }

    /// Plan a scan for the given binding layout and device limits.
    /// Each workgroup processes up to eight elements per lane.
    /// Bind at least one element even for an empty runtime-sized array.
    /// For a GPU-produced length, plan for capacity and zero the unused tail.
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

    /// Pipeline override for WORKGROUP_SIZE.
    pub fn lanes(&self) -> u32 {
        self.lanes
    }
    /// Number of input elements.
    pub fn count(&self) -> u32 {
        self.count
    }
    /// Storage binding layout and offsets.
    pub fn layout(&self) -> Layout {
        self.layout
    }
    /// Select the matching shader specialization.
    pub fn element(&self) -> Element {
        self.element
    }

    /// Free ordinary workgroup scratch words required during the scan.
    /// Add any other allocations held across the call when sizing scratch.
    pub fn scratch_words(&self) -> u32 {
        self.scratch_words
    }

    /// Includes the total. Excludes the input, uniforms and workgroup scratch.
    pub fn workspace_bytes(&self) -> u64 {
        self.workspace_bytes
    }
    /// One 16-byte record per 256-byte slot, suitable for WebGPU dynamic offsets.
    pub fn parameters(&self) -> &[u8] {
        &self.parameters
    }
    /// Record these in order with the same pipeline and storage bindings.
    pub fn dispatches(&self) -> &[Dispatch] {
        &self.dispatches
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

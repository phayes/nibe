/** A scalar count or two independently scanned counts. */
export type Element = "u32" | "vec2u";

/** Use two storage bindings, or disjoint regions of one array with offsets in elements. */
export type Layout = "separate" | { readonly data: number; readonly workspace: number };

/** Pass device.limits directly. Omitted fields use WebGPU baseline values. */
export interface Limits {
  readonly maxComputeWorkgroupSizeX?: number;
  readonly maxComputeInvocationsPerWorkgroup?: number;
  readonly maxComputeWorkgroupsPerDimension?: number;
  readonly maxStorageBufferBindingSize?: number;
}

export interface ScanOptions {
  readonly element?: Element;
  readonly layout?: Layout;
  readonly limits?: Limits;
}

/** One dispatch and its byte offset into the uniform buffer. */
export interface Dispatch {
  readonly workgroups: readonly [number, number, number];
  readonly parameterOffset: number;
}

export type PlanErrorKind =
  | "invalid-value"
  | "workgroup-size"
  | "dispatch-size"
  | "storage-size"
  | "overlap";

/** A scan configuration that cannot be represented or exceeds a limit. */
export class PlanError extends RangeError {
  constructor(readonly kind: PlanErrorKind, message: string) {
    super(message);
    this.name = "PlanError";
  }
}

function u32(value: number): boolean {
  return Number.isInteger(value) && value >= 0 && value <= 0xffff_ffff;
}

interface Level {
  count: number;
  first: number;
  other: number;
  flags: number;
  workgroups: Dispatch["workgroups"];
}

/**
 * Reusable schedule for in-place inclusive or exclusive prefix sums.
 * Set WORKGROUP_SIZE to lanes. Upload parameters once and bind a 16-byte
 * uniform range with dynamic offsets. The first workspace element holds
 * the total even for an empty input. Bind at least one element per array.
 */
export class ScanPlan {
  readonly element: Element;
  readonly layout: Layout;
  /** Free ordinary workgroup scratch words needed during the scan. */
  readonly scratchWords: number;
  /** Includes the total. Excludes input, uniforms and workgroup scratch. */
  readonly workspaceBytes: number;
  /** Little-endian ScanStep records in zero-padded 256-byte slots. */
  readonly parameters: ArrayBuffer;
  /** Record in order with the same pipeline and storage bindings. */
  readonly dispatches: readonly Dispatch[];

  static u32(count: number, lanes: number): ScanPlan {
    return new ScanPlan(count, lanes);
  }

  static vec2u(count: number, lanes: number): ScanPlan {
    return new ScanPlan(count, lanes, { element: "vec2u" });
  }

  /** Defaults to u32 with separate data and workspace bindings. */
  constructor(
    readonly count: number,
    readonly lanes: number,
    { element = "u32", layout = "separate", limits = {} }: ScanOptions = {},
  ) {
    const maxX = limits.maxComputeWorkgroupSizeX ?? 256;
    const maxLanes = limits.maxComputeInvocationsPerWorkgroup ?? 256;
    const maxGroups = limits.maxComputeWorkgroupsPerDimension ?? 65535;
    const maxBytes = limits.maxStorageBufferBindingSize ?? 134217728;
    const data = layout === "separate" ? 0 : layout?.data;
    const work = layout === "separate" ? 0 : layout?.workspace;
    if (
      (element !== "u32" && element !== "vec2u") ||
      ![count, lanes, data, work, maxX, maxLanes, maxGroups].every(u32) ||
      !Number.isSafeInteger(maxBytes) || maxBytes < 0
    ) {
      throw new PlanError("invalid-value", "Invalid scan configuration");
    }
    this.element = element;
    this.layout = layout === "separate" ? layout : { data, workspace: work };
    this.scratchWords = lanes * (element === "u32" ? 1 : 4);
    if (!lanes || lanes > Math.min(maxX, maxLanes) || !u32(this.scratchWords)) {
      throw new PlanError("workgroup-size", "Invalid workgroup size or scratch word count");
    }
    // Check the end indices before shaping the grid, as the Rust planner does.
    const dataEnd = data + count;
    let next = work + 1;
    if (!u32(dataEnd) || !u32(next)) {
      throw new PlanError("storage-size", "Scan exceeds u32 indexing limits");
    }
    if (!maxGroups) {
      throw new PlanError("dispatch-size", "Empty workgroup grid");
    }

    // Reserve the total, then allocate each level's block sums consecutively.
    const levels: Level[] = [];
    let first = data;
    for (let n = count; ; ) {
      const groups = Math.max(1, Math.ceil(n / (8 * lanes)));
      const x = Math.min(groups, maxGroups);
      const y = Math.min(Math.ceil(groups / x), maxGroups);
      const z = Math.ceil(groups / (x * y));
      if (z > maxGroups) {
        throw new PlanError("dispatch-size", "Scan exceeds the workgroup grid limit");
      }
      levels.push({
        count: n, first, other: groups === 1 ? work : next,
        flags: levels.length ? 4 : 0, workgroups: [x, y, z],
      });
      if (groups === 1) break;
      first = next;
      next += groups;
      if (!u32(next)) {
        throw new PlanError("storage-size", "Scan exceeds u32 indexing limits");
      }
      n = groups;
    }
    const bytes = element === "u32" ? 4 : 8;
    if (Math.max(next, dataEnd) * bytes > maxBytes) {
      throw new PlanError("storage-size", "Scan exceeds storage binding limits");
    }
    if (layout !== "separate" && count && data < next && work < dataEnd) {
      throw new PlanError("overlap", "Scan input and workspace overlap");
    }
    this.workspaceBytes = (next - work) * bytes;

    this.parameters = new ArrayBuffer((2 * levels.length - 1) * 256);
    const view = new DataView(this.parameters);
    const dispatches: Dispatch[] = [];
    function add(level: Level, phase: number) {
      const parameterOffset = dispatches.length * 256;
      const words = [level.count, level.first, level.other, level.flags | phase];
      words.forEach((word, i) => view.setUint32(parameterOffset + 4 * i, word, true));
      dispatches.push({ workgroups: level.workgroups, parameterOffset });
    }
    // Reduce to the root, scan it once, then propagate offsets down the tree.
    const root = levels.pop()!;
    for (const level of levels) add(level, 0);
    add(root, 1);
    for (const level of levels.reverse()) add(level, 2);
    this.dispatches = dispatches;
  }
}

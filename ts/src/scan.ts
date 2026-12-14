/**
 * The type of each element in both the input and workspace arrays.
 *
 * - `"u32"` stores one count in four bytes. Use a scan function ending in `_u32`.
 * - `"vec2u"` stores two independent counts in eight bytes. Use a scan function
 *   ending in `_vec2u`. Overflow in one component never carries into the other.
 */
export type Element = "u32" | "vec2u";

/**
 * Where the shader reads the counts and writes the results.
 *
 * Use `"separate"` with `nibe_gpu::device::scan` for two read-write storage
 * bindings. Both arrays start at index zero. Read the total at `workspace[0]`.
 *
 * For a single binding, pass `{ data, workspace }` and use
 * `nibe_gpu::device::raw::scan`. Both offsets count **elements** from the
 * start of the binding. An offset of 1 skips four bytes for `"u32"` or
 * eight bytes for `"vec2u"`. Keep the regions disjoint until the scan finishes.
 */
export type Layout = "separate" | {
  /** First input element. The scan writes its results back here. */
  readonly data: number;
  /** Index of the total, followed by temporary block sums. */
  readonly workspace: number;
};

/**
 * Device limits used to size storage bindings and shape each dispatch.
 *
 * Pass `device.limits` directly or supply just the limits you need.
 * Omitted fields use the defaults below. Check the linked shader's workgroup
 * memory separately, including scratch, allocator metadata and other variables.
 *
 * @example
 * Limit each axis to two workgroups. At 64 lanes, each group handles up to
 * 512 counts. Five blocks fit on a 2 × 2 × 2 grid. The shader skips the
 * three unused groups.
 *
 * ```ts
 * import { ScanPlan } from "nibe_gpu";
 *
 * const plan = new ScanPlan(2_049, 64, {
 *   limits: { maxComputeWorkgroupsPerDimension: 2 },
 * });
 * console.log(plan.dispatches[0]?.workgroups); // [2, 2, 2]
 * ```
 */
export interface Limits {
  /** Maximum workgroup size along X. Defaults to 256. */
  readonly maxComputeWorkgroupSizeX?: number;
  /** Maximum threads per workgroup. The lane count must also fit the X limit. Defaults to 256. */
  readonly maxComputeInvocationsPerWorkgroup?: number;
  /** Maximum workgroup count along each of X, Y and Z. Defaults to 65,535. */
  readonly maxComputeWorkgroupsPerDimension?: number;
  /** Maximum bytes per storage binding, including any gaps in an arena. Defaults to 128 MiB. */
  readonly maxStorageBufferBindingSize?: number;
}

/** Options for constructing a {@link ScanPlan} with the layout and limits of your pipeline. */
export interface ScanOptions {
  /** Type of each input and workspace element. Defaults to `"u32"`. */
  readonly element?: Element;
  /** Storage bindings and base indices. Defaults to `"separate"`. */
  readonly layout?: Layout;
  /** Limits to check during planning. For WebGPU, pass `device.limits`. */
  readonly limits?: Limits;
}

/** One step of a {@link ScanPlan}. Select its uniform record before dispatching its grid. */
export interface Dispatch {
  /** Workgroup counts along X, Y and Z. Pass all three to `dispatchWorkgroups`. */
  readonly workgroups: readonly [number, number, number];
  /** Byte offset of this step's 16-byte record in {@link ScanPlan.parameters}. */
  readonly parameterOffset: number;
}

/**
 * Reasons a scan configuration can fail. Inspect {@link PlanError.kind} to handle each case.
 *
 * - `"invalid-value"` — An element type is unknown or a numeric argument is
 *   fractional, negative or out of range.
 * - `"workgroup-size"` — The lane count is zero, exceeds a device limit or
 *   requires more scratch words than a `u32` can represent.
 * - `"dispatch-size"` — The grid limit is zero or the groups do not fit across
 *   three dimensions. More lanes per group can reduce the number of groups.
 * - `"storage-size"` — A binding exceeds its byte limit or an end index
 *   overflows `u32`. Check the element size and arena offsets.
 * - `"overlap"` — The input and workspace share elements in the arena.
 */
export type PlanErrorKind =
  | "invalid-value"
  | "workgroup-size"
  | "dispatch-size"
  | "storage-size"
  | "overlap";

/**
 * Thrown when {@link ScanPlan} cannot schedule the requested scan.
 *
 * Planning checks sizes and offsets before you allocate buffers. It cannot
 * check the input values or whether their sum fits in a `u32`.
 *
 * @example
 * A workspace starting at element 999 would overwrite the last of 1,000 inputs.
 *
 * ```ts
 * import { PlanError, ScanPlan } from "nibe_gpu";
 *
 * try {
 *   new ScanPlan(1_000, 64, { layout: { data: 0, workspace: 999 } });
 * } catch (error) {
 *   if (!(error instanceof PlanError) || error.kind !== "overlap") throw error;
 *   console.log("Move the workspace to element 1,000 or later.");
 * }
 * ```
 */
export class PlanError extends RangeError {
  /**
   * @param kind - The reason planning failed.
   * @param message - A description of the invalid configuration.
   */
  constructor(
    /** Use this category to handle errors without parsing the message. */
    readonly kind: PlanErrorKind,
    message: string,
  ) {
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
 * Buffer sizes, uniform data and ordered dispatches for a device-wide prefix sum.
 *
 * Build a plan on the CPU with {@link ScanPlan.u32} or {@link ScanPlan.vec2u}.
 * Use `new ScanPlan(count, lanes, options)` for a single storage buffer or
 * custom device limits. Reuse the plan when only the input values change.
 *
 * The shader chooses the result. For counts `[3, 0, 2, 4]`, an exclusive scan
 * writes starting offsets `[0, 3, 3, 5]` and an inclusive scan writes ends
 * `[3, 3, 5, 9]`. Both overwrite the input and put 9 in the first workspace
 * element. Sums wrap modulo 2^32, so ensure the total fits when using offsets.
 *
 * @example
 * Plan a million counts and configure the pipeline for 256 lanes per workgroup.
 *
 * ```ts
 * import { ScanPlan } from "nibe_gpu";
 * import { WorkgroupConfig } from "workgroup";
 *
 * const plan = ScanPlan.u32(1_000_000, 256);
 * const constants = WorkgroupConfig.linear(plan.lanes)
 *   .withScratchWords(plan.scratchWords)
 *   .pipelineConstants();
 *
 * console.log(constants);                  // { WORKGROUP_SIZE: 256, SCRATCH_SIZE: 256 }
 * console.log(plan.scratchWords);          // 256 per workgroup
 * console.log(plan.workspaceBytes);        // 1,960 bytes of GPU storage
 * console.log(plan.parameters.byteLength); // 768 bytes for three uniform slots
 * ```
 *
 * Pass `constants` as `compute.constants` when creating the pipeline. If your
 * linker renames overrides, pass its name mapper to `pipelineConstants`.
 * Upload {@link ScanPlan.parameters} once and record {@link ScanPlan.dispatches}
 * in order. Read the total from the first workspace element after the last step.
 *
 * @see [Scan tutorial and WESL entry point](https://phayes.github.io/nibe/tutorial/scan.html)
 */
export class ScanPlan {
  /** Element type for both storage regions. Match the shader's `_u32` or `_vec2u` suffix. */
  readonly element: Element;

  /** Storage layout, including the input and workspace base indices for an arena. */
  readonly layout: Layout;

  /**
   * Free four-byte scratch words required **per workgroup**.
   *
   * Allow one word per lane for `"u32"` or four for `"vec2u"`. Add any
   * allocations held across the scan when setting `SCRATCH_SIZE`. If any
   * group reports exhaustion, restore the input before retrying with more scratch.
   */
  readonly scratchWords: number;

  /**
   * Storage bytes for the total and temporary block sums, shared by all groups.
   *
   * Allocate this many bytes for a separate workspace. In an arena, reserve
   * this many bytes starting at the workspace base. The size excludes the input,
   * any gaps, uniforms and workgroup scratch. No initialization is needed.
   */
  readonly workspaceBytes: number;

  /**
   * Uniform data to upload once with `device.queue.writeBuffer(buffer, 0, plan.parameters)`.
   *
   * Each 256-byte slot starts with a 16-byte `ScanStep` or `RawScanStep`
   * record. Its four little-endian `u32` fields are `count`, `first`, `other`
   * and `flags`. The rest of the slot is zero.
   *
   * Bind a 16-byte range at offset zero with dynamic offsets enabled.
   * Select each record with {@link Dispatch.parameterOffset}. Rewriting one
   * address before submission can leave every step reading the last record.
   */
  readonly parameters: ArrayBuffer;

  /**
   * GPU commands in execution order. Each step depends on the preceding writes.
   *
   * For a million counts and 256 lanes, 489 groups reduce the input to block
   * sums, one group scans the sums, then 489 groups apply the resulting offsets.
   *
   * @example
   * Record a WebGPU scan using the tutorial's group 0 bindings. Bind the
   * uniform at 0, the read-write counts at 1 and the read-write workspace
   * at 2. Use the same pipeline and buffers for every step.
   *
   * ```ts
   * import type { ScanPlan } from "nibe_gpu";
   *
   * function recordScan(
   *   pass: GPUComputePassEncoder,
   *   pipeline: GPUComputePipeline,
   *   bindings: GPUBindGroup,
   *   plan: ScanPlan,
   * ) {
   *   pass.setPipeline(pipeline);
   *   for (const step of plan.dispatches) {
   *     pass.setBindGroup(0, bindings, [step.parameterOffset]);
   *     pass.dispatchWorkgroups(...step.workgroups);
   *   }
   * }
   * ```
   *
   * Read the scanned values and the first workspace element in a later dispatch.
   */
  readonly dispatches: readonly Dispatch[];

  /**
   * Plans a scalar scan with separate input and workspace bindings.
   *
   * Use `exclusive_scan_sum_u32` for starting offsets or `inclusive_scan_sum_u32`
   * for ends. One dispatch handles up to `8 * lanes` counts.
   *
   * @param count - Number of input counts, including zero.
   * @param lanes - Threads per workgroup, from 1 to 256.
   * @throws {@link PlanError} if an argument is invalid or the scan exceeds the default limits.
   *
   * @example
   * Even for empty input, bind at least one element per array and run the
   * dispatch. It writes a zero total without reading any counts.
   *
   * ```ts
   * import { ScanPlan } from "nibe_gpu";
   *
   * const plan = ScanPlan.u32(0, 64);
   * console.log(plan.workspaceBytes); // 4
   * console.log(plan.dispatches[0]?.workgroups); // [1, 1, 1]
   * ```
   */
  static u32(count: number, lanes: number): ScanPlan {
    return new ScanPlan(count, lanes);
  }

  /**
   * Plans two independent sums with separate input and workspace bindings.
   *
   * Use `exclusive_scan_sum_vec2u` or `inclusive_scan_sum_vec2u`. Each element
   * of either array is an eight-byte pair.
   *
   * @param count - Number of pairs, including zero.
   * @param lanes - Threads per workgroup, from 1 to 256.
   * @throws {@link PlanError} if an argument is invalid or the scan exceeds the default limits.
   *
   * @example
   * Scan vertex and index counts together. An exclusive scan gives the starting
   * pairs `[(0, 0), (3, 3), (7, 9)]` and a total of `(7, 9)`.
   *
   * ```ts
   * import { ScanPlan } from "nibe_gpu";
   *
   * const counts = new Uint32Array([3, 3, 4, 6, 0, 0]);
   * const plan = ScanPlan.vec2u(counts.length / 2, 64);
   * console.log(plan.workspaceBytes); // 8 bytes for the total pair
   * console.log(plan.scratchWords);   // 256 words per workgroup
   * ```
   */
  static vec2u(count: number, lanes: number): ScanPlan {
    return new ScanPlan(count, lanes, { element: "vec2u" });
  }

  /**
   * Plans an in-place scan with a custom layout or device limits.
   *
   * @param count - Number of elements, from 0 to 4,294,967,295.
   * @param lanes - Positive number of threads per workgroup. Set the shader's
   *   `WORKGROUP_SIZE` to the same value.
   * @param options - Defaults to scalar counts, separate bindings and
   *   WebGPU baseline limits. Pass `{ limits: device.limits }` to use your device's limits.
   * @throws {@link PlanError} for invalid arguments, overlapping regions or
   *   workgroup, grid or storage sizes that exceed the limits.
   *
   * @example
   * Place the workspace immediately after 1,000 pairs in one array.
   * Use `device::raw::scan` and read the total at `arena[1000]` after the scan.
   *
   * ```ts
   * import { ScanPlan } from "nibe_gpu";
   *
   * const count = 1_000;
   * const plan = new ScanPlan(count, 64, {
   *   element: "vec2u",
   *   layout: { data: 0, workspace: count },
   * });
   * const bindingBytes = count * 8 + plan.workspaceBytes;
   * console.log(bindingBytes); // 8,024 bytes for input, total and two block sums
   * ```
   */
  constructor(
    /**
     * Number of input elements. Each pair counts as one. If only the GPU
     * knows the length, plan for capacity and zero the unused tail before each scan.
     */
    readonly count: number,
    /** Threads per workgroup. Use this value for the shader's `WORKGROUP_SIZE` override. */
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

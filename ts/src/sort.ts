import { PlanError, ScanPlan, u32, type Dispatch, type Limits } from "./scan.js";
import { Schedule, disjoint, grid, region } from "./schedule.js";

/** A column of unsigned keys. Compare the low bits of `keys[offset + id]`. */
export interface SortKey {
  /** Start of the column in four-byte words. */
  readonly offset: number;
  /** Number of significant low bits, 1 through 32. */
  readonly bits: number;
}

/** Use distinct bindings or specify both word offsets in a shared arena. */
export type SortLayout = "separate" | { readonly indices: number; readonly workspace: number };

/** Settings for {@link SortPlan}. All offsets count four-byte words. */
export interface SortOptions {
  /** One to four columns, primary first. Defaults to one full word at offset zero. */
  readonly keys?: readonly SortKey[];
  /** Word in the index binding or arena holding the live count. Clamped to capacity. */
  readonly countAt?: number;
  /** Read input IDs from the index list instead of generating consecutive IDs. */
  readonly existingIndices?: boolean;
  /** Separate key, index and workspace bindings by default. Use offsets with device/raw/sort. */
  readonly layout?: SortLayout;
  /** Pass device.limits or a subset of the enabled limits. */
  readonly limits?: Limits;
}

/**
 * Stable ascending radix sort. Keys `[8, 2, 8, 3]` produce IDs `[1, 3, 0, 2]`.
 * Keep the keys unchanged and read the sorted IDs from the index binding.
 *
 * @example
 * ```ts
 * import { SortPlan } from "nibe_gpu";
 * const plan = SortPlan.u32(1_000_000, 256);
 * console.log(plan.atomicScratchWords); // 128
 * // Group by mesh and break ties by Morton code.
 * const triangles = new SortPlan(100, 64, {
 *   keys: [{ offset: 0, bits: 5 }, { offset: 100, bits: 30 }],
 * });
 * ```
 * @see [Sorting tutorial](https://phayes.github.io/nibe/tutorial/sort.html)
 */
export class SortPlan {
  /** Determines which shader to use and where the result begins. */
  readonly layout: SortLayout;
  /** Bytes for the index binding including the optional count. Sizes the entire binding in arena mode. */
  readonly indexBindingBytes: number;
  /** Temporary storage bytes. No clearing required. */
  readonly workspaceBytes: number;
  /** Free ordinary scratch words per workgroup. */
  readonly scratchWords: number;
  /** Free atomic scratch words per workgroup. */
  readonly atomicScratchWords: number;
  /** Upload once. Bind 48 bytes at each dynamic offset. */
  readonly parameters: ArrayBuffer;
  /** Record in order with the same pipeline and bindings. */
  readonly dispatches: readonly Dispatch[];

  /** Sort the entire array by all 32 bits with separate bindings. */
  static u32(count: number, lanes: number): SortPlan {
    return new SortPlan(count, lanes);
  }

  /**
   * Reserve capacity words per key column and for the index list. Keep regions
   * disjoint and existing IDs below capacity. Bind at least a word for empty inputs.
   * @param capacity - Maximum ID count. A GPU count can shorten the list at dispatch time.
   * @param lanes - Invocations per workgroup, matching the pipeline override.
   * @param options - Key columns, input list, layout and device limits.
   * @throws {@link PlanError} for invalid arguments, overlap or exceeded limits.
   */
  constructor(
    /** Maximum number of IDs, including zero. */
    readonly capacity: number,
    /** Pipeline WORKGROUP_SIZE. */
    readonly lanes: number,
    options: SortOptions = {},
  ) {
    const { keys = [{ offset: 0, bits: 32 }], existingIndices = false, layout = "separate",
      countAt, limits = {} } = options;
    if (!u32(capacity) || !Array.isArray(keys) || !keys.length || keys.length > 4 ||
        typeof existingIndices !== "boolean" || (layout !== "separate" && !u32(layout?.workspace))) {
      throw new PlanError("invalid-value", "Expected a capacity, layout and one to four keys");
    }
    for (const key of keys) {
      if (!u32(key?.offset) || !u32(key?.bits) || !key.bits || key.bits > 32) {
        throw new PlanError("invalid-value", "Expected a word offset and 1 to 32 key bits");
      }
    }
    const ids = layout === "separate" ? 0 : layout.indices;
    const work = layout === "separate" ? 0 : layout.workspace;
    const blocks = Math.max(1, Math.ceil(capacity / lanes));
    const groups = grid(blocks, lanes, limits);
    const bins = 16 * blocks;
    const hist = region(work, capacity, limits)[1];
    const totals = region(hist, bins, limits)[1];
    const scan = new ScanPlan(bins, lanes, { layout: { data: hist, workspace: totals }, limits });
    this.workspaceBytes = (totals - work) * 4 + scan.workspaceBytes;
    this.scratchWords = lanes;
    this.atomicScratchWords = 16 * Math.ceil(lanes / 32);
    const ranges = [region(ids, capacity, limits)];
    if (countAt !== undefined) ranges.push(region(countAt, 1, limits));
    const columns = keys.map(key => region(key.offset, capacity, limits));
    if (layout === "separate") {
      disjoint(ranges);
      disjoint(columns);
    } else {
      disjoint([...ranges, ...columns, region(work, this.workspaceBytes / 4, limits)]);
    }
    this.layout = layout === "separate" ? layout : { indices: ids, workspace: work };
    this.indexBindingBytes = 4 * (layout === "separate"
      ? Math.max(1, ...ranges.map(r => r[1]))
      : Math.max(work + this.workspaceBytes / 4, ...[...ranges, ...columns].map(r => r[1])));
    const schedule = new Schedule();
    const passes = keys.reduce((n, key) => n + Math.ceil(key.bits / 4), 0);
    const dynamic = countAt === undefined ? 0 : 16;
    let implicit = !existingIndices;
    let temporary = implicit && passes % 2 === 1;
    for (const key of [...keys].reverse()) {
      for (let shift = 0; shift < key.bits; shift += 4) {
        const mode = dynamic + (temporary ? 4 : 0) + (implicit ? 8 : 0);
        const record = (phase: number) => [capacity, ids, work, key.offset, shift,
          Math.min(4, key.bits - shift), mode + phase, countAt ?? 0];
        schedule.push(groups, record(1));
        schedule.scan(scan);
        schedule.push(groups, record(2));
        implicit = false;
        temporary = !temporary;
      }
    }
    if (temporary) schedule.push(groups, [capacity, ids, work, 0, 0, 0, dynamic + 3, countAt ?? 0]);
    this.parameters = schedule.parameters();
    this.dispatches = schedule.dispatches;
  }
}

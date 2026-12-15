import { ScanPlan, PlanError, u32, type Dispatch, type Limits } from "./scan.js";
import { Schedule, disjoint, grid, region } from "./schedule.js";

/** Use separate bindings or give absolute offsets in four-byte words in one arena. */
export type CompactLayout = "separate" | {
  /** First flag. */
  readonly flags: number;
  /** First output index. */
  readonly indices: number;
  /** Start of the count, grid and temporary workspace. */
  readonly workspace: number;
};

/** Options for {@link CompactPlan}. Defaults select into a separate index binding. */
export interface CompactOptions {
  /** Append rejected items in input order. */
  readonly partition?: boolean;
  /** Lanes in the indirect consumer. Defaults to the compaction workgroup size. */
  readonly consumerLanes?: number;
  /** Separate bindings or disjoint regions of one arena. */
  readonly layout?: CompactLayout;
  /** Supply device.limits or just the limits you need. */
  readonly limits?: Limits;
}

/**
 * Select or partition items in input order. For flags `[0, 7, 0, 1, 1]`,
 * selection writes IDs `[1, 3, 4]`. Partition appends `[0, 2]`. Both
 * write a count of three and a dispatch grid covering the three matches.
 *
 * @example
 * ```ts
 * import { CompactPlan } from "nibe_gpu";
 * const plan = CompactPlan.select(1_000_000, 256);
 * console.log(plan.workspaceBytes); // 15656
 * const split = new CompactPlan(100, 128, { partition: true, consumerLanes: 64 });
 * console.log(split.indirectOffset); // 4
 * ```
 * @see [Compaction tutorial](https://phayes.github.io/nibe/tutorial/compact.html)
 */
export class CompactPlan {
  /** Lanes in the consumer covered by the indirect grid. */
  readonly consumerLanes: number;
  /** Whether rejected items follow the matches. */
  readonly isPartition: boolean;
  /** Storage layout and any arena offsets. */
  readonly layout: CompactLayout;
  /** Free ordinary scratch words per workgroup. */
  readonly scratchWords: number;
  /** Bytes for the result header and temporary data, excluding flags and output. */
  readonly workspaceBytes: number;
  /** Byte position of the selected count relative to the bound range. */
  readonly countOffset: number;
  /** Add the binding's byte offset before passing this to dispatchWorkgroupsIndirect. */
  readonly indirectOffset: number;
  /** Upload once. Bind a 48-byte dynamic uniform at the start of each 256-byte slot. */
  readonly parameters: ArrayBuffer;
  /** Record in order with one pipeline and one set of storage bindings. */
  readonly dispatches: readonly Dispatch[];

  /**
   * Write matching indices and leave the unused output tail unchanged.
   * @param count - Number of input items.
   * @param lanes - Invocations per workgroup for both passes.
   * @throws {@link PlanError} for invalid sizes or exceeded limits.
   */
  static select(count: number, lanes: number): CompactPlan {
    return new CompactPlan(count, lanes);
  }

  /**
   * Write matching indices followed by the rest, both in input order.
   * @param count - Number of input items.
   * @param lanes - Invocations per workgroup for both passes.
   * @throws {@link PlanError} for invalid sizes or exceeded limits.
   */
  static partition(count: number, lanes: number): CompactPlan {
    return new CompactPlan(count, lanes, { partition: true });
  }

  /**
   * Reserve count words each for flags and output. Bind at least one word for empty arrays.
   * @param count - Input length. Zero still writes a zero count and grid.
   * @param lanes - Set the compaction pipeline's WORKGROUP_SIZE to this value.
   * @param options - Operation, storage layout, consumer workgroup size and device limits.
   * @throws {@link PlanError} for invalid arguments, overlapping regions or exceeded
   * limits, including the worst-case indirect dispatch.
   */
  constructor(
    /** Number of inputs and maximum output length. */
    readonly count: number,
    /** Invocations per compaction workgroup. */
    readonly lanes: number,
    options: CompactOptions = {},
  ) {
    const { partition = false, consumerLanes = lanes, layout = "separate", limits = {} } = options;
    if (!u32(count) || typeof partition !== "boolean" ||
        (layout !== "separate" && !u32(layout?.workspace))) {
      throw new PlanError("invalid-value", "Invalid compaction configuration");
    }
    const limit = limits.maxComputeWorkgroupsPerDimension ?? 65535;
    const blocks = Math.max(1, Math.ceil(count / lanes));
    const groups = grid(blocks, lanes, limits);
    grid(Math.max(1, Math.ceil(count / consumerLanes)), consumerLanes, limits);
    const flags = layout === "separate" ? 0 : layout.flags;
    const ids = layout === "separate" ? 0 : layout.indices;
    const work = layout === "separate" ? 0 : layout.workspace;
    const input = region(flags, count, limits);
    const output = region(ids, count, limits);
    const first = region(work, 4, limits)[1];
    const schedule = new Schedule();
    const record = (phase: number) => [count, flags, ids, work, blocks, phase, limit, consumerLanes];
    this.workspaceBytes = 16;
    if (blocks > 1) {
      const totals = region(first, blocks, limits)[1];
      const scan = new ScanPlan(blocks, lanes, { layout: { data: first, workspace: totals }, limits });
      this.workspaceBytes += blocks * 4 + scan.workspaceBytes;
      schedule.push(groups, record(1));
      schedule.scan(scan);
    }
    if (layout !== "separate") {
      disjoint([input, output, region(work, this.workspaceBytes / 4, limits)]);
    }
    schedule.push(groups, record(partition ? 3 : 2));
    this.layout = layout === "separate" ? layout : { flags, indices: ids, workspace: work };
    this.isPartition = partition;
    this.consumerLanes = consumerLanes;
    this.countOffset = 4 * work;
    this.indirectOffset = this.countOffset + 4;
    this.scratchWords = lanes;
    this.parameters = schedule.parameters();
    this.dispatches = schedule.dispatches;
  }
}

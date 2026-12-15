import { PlanError, u32, type Dispatch, type Limits } from "./scan.js";
import { Schedule, grid, region, segmentGroups } from "./schedule.js";
import { operations, type Reduction } from "./reduce.js";

// Match long_row in device/segments.wesl.j2 and the Rust planner.
const LONG_ROW = 64;

const scans = ["inclusiveSum", "inclusiveMin", "inclusiveMax",
               "exclusiveSum", "exclusiveMin", "exclusiveMax"] as const;

/** Inclusive prefixes include the current item. Exclusive prefixes stop before it. */
export type SegmentScan = typeof scans[number];

/** Optional embedded table and device limits. */
export interface SegmentOptions {
  /** Word index of the first offset. Defaults to zero. */
  readonly first?: number;
  /** Enabled device limits. */
  readonly limits?: Limits;
}

/** Process rows described by segments + 1 nondecreasing offsets in [0, capacity].
 * Short rows share groups automatically for large batches. Match host and shader versions.
 * Use the exact grid and set WORKGROUP_SIZE to lanes. A smaller width can skip rows.
 * @example
 * ```ts
 * // Offsets [1, 4, 4, 6] describe three rows in six values.
 * const p = SegmentPlan.reduce(6, 3, 128, "argMax");
 * console.log(p.workspaceBytes); // 24
 * const packed = SegmentPlan.reduce(262144, 32768, 64, "sum");
 * console.log(packed.dispatches[0].workgroups); // [4608, 1, 1]
 * ```
 */
export class SegmentPlan {
  /** Bytes for the output including any required dummy word. */
  readonly workspaceBytes: number;
  /** Free ordinary scratch words per workgroup. */
  readonly scratchWords: number;
  /** Bind the first 16 bytes as SegmentStep. */
  readonly parameters: ArrayBuffer;
  /** One packed or full dispatch in x-fastest order. */
  readonly dispatches: readonly Dispatch[];

  /** Reduce each row to two words in ReducePlan format.
   * @param capacity - Addressable values including unused prefix and tail.
   * @param segments - Row count including empty rows.
   * @param lanes - Pipeline workgroup width.
   * @param operation - Operation applied to every row.
   * @param options - Table location and device limits.
   * @throws PlanError for invalid sizes, operations or exceeded limits. */
  static reduce(capacity: number, segments: number, lanes: number, operation: Reduction,
                options: SegmentOptions = {}): SegmentPlan {
    return new SegmentPlan(capacity, segments, lanes, operations.indexOf(operation), false, options);
  }

  /** Scan each row into a separate output array with the same type and capacity.
   * Bind workspaceBytes for the output. Use only with segmented_scan_* shaders.
   * Positions outside the rows remain untouched.
   * @param capacity - Number of addressable input and output values.
   * @param segments - Row count including empty rows.
   * @param lanes - Pipeline workgroup width.
   * @param operation - Prefix operation applied independently within each row.
   * @param options - Table location and device limits.
   * @throws PlanError for invalid sizes, operations or exceeded limits. */
  static scan(capacity: number, segments: number, lanes: number, operation: SegmentScan,
              options: SegmentOptions = {}): SegmentPlan {
    return new SegmentPlan(capacity, segments, lanes, scans.indexOf(operation), true, options);
  }

  private constructor(readonly capacity: number, readonly segments: number, readonly lanes: number,
                      op: number, scan: boolean, {first = 0, limits = {}}: SegmentOptions) {
    if (!u32(capacity) || !u32(segments) || op < 0) {
      throw new PlanError("invalid-value", "Invalid segment count, capacity or operation");
    }
    grid(1, lanes, limits);
    if (!u32(2 * lanes)) throw new PlanError("workgroup-size", "Scratch size overflow");
    region(0, Math.max(1, capacity), limits);
    region(first, segments + 1, limits);
    const words = Math.max(1, scan ? capacity : 2 * segments);
    region(0, words, limits);
    const groups = grid(segmentGroups(capacity, segments, lanes, LONG_ROW), lanes, limits);
    const schedule = new Schedule();
    schedule.record(groups, [capacity, segments, first, op]);
    this.workspaceBytes = 4 * words;
    this.scratchWords = scan ? lanes : 2 * lanes;
    this.parameters = schedule.parameters();
    this.dispatches = schedule.dispatches;
  }
}

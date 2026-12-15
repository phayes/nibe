import { PlanError, u32, type Dispatch } from "./scan.js";
import { Schedule, grid, region, segmentGroups } from "./schedule.js";
import type { SortOptions } from "./sort.js";
import type { SegmentOptions } from "./segments.js";

// Match long_row in device/segment_sort.wesl.j2 and the Rust planner.
const LONG_ROW = 32;

/** Embedded table, primary-first key columns, optional existing IDs and target limits. */
export type SegmentSortOptions = SegmentOptions & Pick<SortOptions, "keys" | "existingIndices">;

/** Stable unsigned index sort within rows. Bind segments + 1 nondecreasing
 * offsets bounded by capacity. Only the selected ranges change.
 * Short rows share groups automatically. Use matching host and shader versions.
 * Use the exact planned grid and set WORKGROUP_SIZE to lanes. A smaller width can skip rows.
 * @example
 * ```ts
 * import { SegmentSortPlan } from "nibe_gpu";
 * const p = new SegmentSortPlan(5, 3, 64, {
 *   keys: [{offset: 0, bits: 2}, {offset: 5, bits: 3}],
 * });
 * console.log(p.indexBindingBytes, p.workspaceBytes); // 20 20
 * const packed = SegmentSortPlan.u32(262144, 32768, 64);
 * console.log(packed.dispatches[0].workgroups); // [8704, 1, 1]
 * ```
 */
export class SegmentSortPlan {
  /** Writable ID list. Existing IDs must be below capacity. */
  readonly indexBindingBytes: number;
  /** Separate temporary storage in bytes. No clearing required. */
  readonly workspaceBytes: number;
  /** Free ordinary scratch words per workgroup. */
  readonly scratchWords: number;
  /** Upload once and bind 32 bytes at each dynamic offset. */
  readonly parameters: ArrayBuffer;
  /** One dispatch per column, least significant column first. */
  readonly dispatches: readonly Dispatch[];

  /** Generate absolute IDs and compare all 32 bits of one column.
   * @param capacity - Number of key words and list positions.
   * @param segments - Row count including empty rows.
   * @param lanes - Pipeline workgroup width. */
  static u32(capacity: number, segments: number, lanes: number): SegmentSortPlan {
    return new SegmentSortPlan(capacity, segments, lanes);
  }

  /** @param capacity - Number of addressable IDs and words per column.
   * @param segments - Row count, including empty rows.
   * @param lanes - Pipeline workgroup width.
   * @param options - Table start, columns, initial order and limits.
   * @throws PlanError for invalid keys, sizes, lanes, bindings or grids. */
  constructor(readonly capacity: number, readonly segments: number, readonly lanes: number,
              options: SegmentSortOptions = {}) {
    const {first = 0, keys = [{offset: 0, bits: 32}], existingIndices = false, limits = {}} = options;
    if (!u32(capacity) || !u32(segments) || !Array.isArray(keys) || keys.length < 1 ||
        keys.length > 4 || typeof existingIndices !== "boolean") {
      throw new PlanError("invalid-value", "Expected lengths, a traversal mode and one to four keys");
    }
    for (const key of keys) {
      if (!u32(key?.offset) || !u32(key?.bits) || !key.bits || key.bits > 32) {
        throw new PlanError("invalid-value", "Expected a word offset and 1 to 32 key bits");
      }
    }
    grid(1, lanes, limits);
    region(first, segments + 1, limits);
    this.indexBindingBytes = region(0, Math.max(1, capacity), limits)[1] * 4;
    this.workspaceBytes = this.indexBindingBytes;
    this.scratchWords = lanes;
    const groups = grid(segmentGroups(capacity, segments, lanes, LONG_ROW), lanes, limits);
    const schedule = new Schedule();
    for (let i = keys.length - 1; i >= 0; --i) {
      const key = keys[i];
      region(key.offset, capacity, limits);
      const generate = +(i === keys.length - 1 && !existingIndices);
      schedule.record(groups, [capacity, segments, first, key.offset, key.bits, generate, 0, 0]);
    }
    this.parameters = schedule.parameters();
    this.dispatches = schedule.dispatches;
  }
}

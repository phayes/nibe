import { ScanPlan, PlanError, u32, type Dispatch, type Limits } from "./scan.js";
import { Schedule, grid, region } from "./schedule.js";

/** Run output options. All three optional outputs default to enabled. */
export interface RunLengthOptions {
  /** One to four full u32 columns, each with capacity words. */
  readonly columns?: number;
  /** Traverse the index list from a SortPlan or another producer. */
  readonly indexed?: boolean;
  /** Copy the first key in each run. */
  readonly unique?: boolean;
  /** Emit one length per run. */
  readonly lengths?: boolean;
  /** Emit the inverse map in traversal order. */
  readonly ids?: boolean;
  /** Enabled target limits. */
  readonly limits?: Limits;
}

/** Encode adjacent equal keys with a 48-byte RunLengthStep. Word zero
 * holds the number of runs. Output offsets count words, sizes count bytes.
 * @example
 * ```ts
 * const p = RunLengthPlan.u32(8, 64);
 * // After dispatch, read the copied result as a Uint32Array.
 * const starts = data.subarray(p.offsets, p.offsets + data[0] + 1);
 * ```
 * @see [Encoding runs](https://phayes.github.io/nibe/tutorial/runs.html)
 */
export class RunLengthPlan {
  /** Run starts and a final sentinel containing the live input length. */
  readonly offsets: number;
  /** First unique column, at stride capacity. */
  readonly unique?: number;
  /** Length of each run. */
  readonly lengths?: number;
  /** Zero-based run ID of each traversal position. */
  readonly ids?: number;
  /** Combined result and temporary bytes. */
  readonly workspaceBytes: number;
  /** Ordinary scratch words per workgroup. */
  readonly scratchWords: number;
  /** Upload once, then bind 48 bytes at each dynamic offset. */
  readonly parameters: ArrayBuffer;
  /** Record in order with a single pipeline. */
  readonly dispatches: readonly Dispatch[];

  /** All outputs for a single u32 column. */
  static u32(capacity: number, lanes: number) {
    return new RunLengthPlan(capacity, lanes);
  }
  /** Unique keys, run count and offsets only. */
  static unique(capacity: number, lanes: number) {
    return new RunLengthPlan(capacity, lanes, { lengths: false, ids: false });
  }
  /** @throws PlanError for invalid options or device limits. */
  constructor(readonly capacity: number, readonly lanes: number, options: RunLengthOptions = {}) {
    const { columns = 1, indexed = false, unique = true, lengths = true, ids = true, limits = {} } = options;
    if (!u32(capacity) || !u32(columns) || columns < 1 || columns > 4 ||
        ![indexed, unique, lengths, ids].every(x => typeof x === "boolean")) {
      throw new PlanError("invalid-value", "Expected one to four key columns and valid run options");
    }
    region(0, Math.max(1, capacity * columns), limits);
    const workspace = region(1, capacity, limits)[1];
    const scan = new ScanPlan(capacity, lanes, { layout: { data: 1, workspace }, limits });
    const groups = grid(Math.max(1, Math.ceil(capacity / lanes)), lanes, limits);
    this.offsets = region(workspace, scan.workspaceBytes / 4, limits)[1];
    let next = region(this.offsets, workspace, limits)[1];
    if (unique) {
      this.unique = next;
      next = region(next, capacity * columns, limits)[1];
    }
    if (lengths) {
      this.lengths = next;
      next = region(next, capacity, limits)[1];
    }
    if (ids) this.ids = 1;
    const fields = (phase: number) => [capacity, columns, +indexed, phase,
      this.offsets, this.unique ?? 0, this.lengths ?? 0, +ids];
    const schedule = new Schedule();
    schedule.push(groups, fields(1));
    schedule.scan(scan);
    schedule.push(groups, fields(2));
    if (ids || lengths) schedule.push(groups, fields(3));
    this.workspaceBytes = next * 4;
    this.scratchWords = lanes;
    this.parameters = schedule.parameters();
    this.dispatches = schedule.dispatches;
  }
}

import { PlanError, u32, type Dispatch } from "./scan.js";
import { RunLengthPlan, type RunLengthOptions } from "./runs.js";
import { operations, type Reduction } from "./reduce.js";
import { Schedule, grid, region } from "./schedule.js";

/** Key columns, traversal order and enabled device limits. */
export type ReduceByKeyOptions = Pick<RunLengthOptions, "columns" | "indexed" | "limits">;

/** Combine adjacent equal keys into result pairs using ReducePlan layout.
 * Word zero holds the run count. Indexed ties choose the lowest source index.
 * @example
 * ```ts
 * import { ReduceByKeyPlan } from "nibe_gpu";
 * const p = new ReduceByKeyPlan(6, 64, "sum");
 * console.log(p.offsets, p.unique, p.results); // 8 15 21
 * ```
 */
export class ReduceByKeyPlan {
  /** Run starts and a final end sentinel, in traversal order. */
  readonly offsets: number;
  /** First word of the unique key columns, at stride capacity. */
  readonly unique: number;
  /** First output pair in words. */
  readonly results: number;
  /** Combined output and temporary storage in bytes. */
  readonly workspaceBytes: number;
  /** Ordinary scratch words per workgroup. */
  readonly scratchWords: number;
  /** Upload once and bind 64 bytes per step. */
  readonly parameters: ArrayBuffer;
  /** Record in order with a single pipeline. */
  readonly dispatches: readonly Dispatch[];

  /** @param capacity - Maximum input length and key column stride.
   * @param lanes - Pipeline workgroup width.
   * @param operation - Reduction to perform on each adjacent run.
   * @param options - Key layout, permutation mode and limits.
   * @throws PlanError for invalid operations, layouts, sizes or device limits. */
  constructor(readonly capacity: number, readonly lanes: number, readonly operation: Reduction,
              {columns = 1, indexed = false, limits = {}}: ReduceByKeyOptions = {}) {
    const op = operations.indexOf(operation);
    if (op < 0) throw new PlanError("invalid-value", "Invalid reduction");
    const runs = new RunLengthPlan(capacity, lanes, {
      columns, indexed, limits, unique: true, lengths: false, ids: false,
    });
    if (!u32(2 * lanes)) throw new PlanError("workgroup-size", "Scratch size overflow");
    this.offsets = runs.offsets;
    this.unique = runs.unique!;
    this.results = runs.workspaceBytes / 4;
    this.workspaceBytes = region(this.results, 2 * capacity, limits)[1] * 4;
    this.scratchWords = 2 * lanes;
    const stride = Math.max(1, Math.ceil(capacity / lanes));
    const schedule = new Schedule();
    schedule.append(runs);
    schedule.push(grid(stride, lanes, limits), [capacity, columns, +indexed, 0,
      this.offsets, this.unique, 0, 0, this.results, op, stride, 1]);
    this.parameters = schedule.parameters();
    this.dispatches = schedule.dispatches;
  }
}

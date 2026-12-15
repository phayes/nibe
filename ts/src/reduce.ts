import { PlanError, u32, type Dispatch, type Limits } from "./scan.js";
import { Schedule, grid, region } from "./schedule.js";

/** Numeric order matches ReduceStep.operation. */
export const operations = ["sum", "min", "max", "minMax", "argMin", "argMax"] as const;
/** Tree operation, independent of the shader input type. */
export type Reduction = typeof operations[number];

/** Reduce scalar values to one result at workspace word zero.
 * Word one holds the maximum for minMax or the first winning index for argMin/argMax.
 * @example
 * ```ts
 * const p = new ReducePlan(2049, 256, "minMax");
 * console.log(p.workspaceBytes); // 24
 * ```
 */
export class ReducePlan {
  /** Includes the two result words and all partial results. */
  readonly workspaceBytes: number;
  /** Free ordinary words per workgroup. */
  readonly scratchWords: number;
  /** Bind 16 bytes at each dynamic offset. */
  readonly parameters: ArrayBuffer;
  /** Record in order without changing storage bindings. */
  readonly dispatches: readonly Dispatch[];

  /** @param count - Scalar input length. Zero still writes the identity.
   * @param lanes - Workgroup size shared by all levels.
   * @param operation - Operation to encode in every step.
   * @param limits - Enabled device limits.
   * @throws PlanError for invalid operations, sizes or exceeded limits. */
  constructor(readonly count: number, readonly lanes: number, readonly operation: Reduction,
              limits: Limits = {}) {
    const op = operations.indexOf(operation);
    if (!u32(count) || op < 0) throw new PlanError("invalid-value", "Invalid reduction");
    grid(1, lanes, limits);
    if (!u32(8 * lanes)) throw new PlanError("workgroup-size", "Reduction tile too wide");
    region(0, Math.max(1, count), limits);
    let end = region(0, 2, limits)[1];
    const schedule = new Schedule();
    let n = count, first = 0;
    for (;;) {
      const blocks = Math.max(1, Math.ceil(n / (8 * lanes)));
      const dst = blocks === 1 ? 0 : end;
      schedule.record(grid(blocks, lanes, limits), [n, first, dst, op]);
      if (blocks === 1) break;
      end = region(end, 2 * blocks, limits)[1];
      n = blocks;
      first = dst;
    }
    this.workspaceBytes = end * 4;
    this.scratchWords = 2 * lanes;
    this.parameters = schedule.parameters();
    this.dispatches = schedule.dispatches;
  }
}

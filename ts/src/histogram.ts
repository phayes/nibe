import { ScanPlan, PlanError, u32, type Dispatch, type Limits } from "./scan.js";
import { Schedule, grid, region } from "./schedule.js";

/** Count unsigned IDs with device::histogram::histogram_u32. Bind IDs, atomic
 * counts and an independent workspace. The first bins + 1 workspace words
 * give each bin's start and a final accepted count. No clearing is needed.
 * @example
 * ```ts
 * const p = new HistogramPlan(12, 4, 64);
 * console.log(p.countsBytes, p.workspaceBytes); // 16 20
 * ```
 */
export class HistogramPlan {
  /** Atomic counters, including a dummy word for zero bins. */
  readonly countsBytes: number;
  /** Offset table and temporary scan storage. */
  readonly workspaceBytes: number;
  /** Ordinary scratch words. Atomic scratch is optional. */
  readonly scratchWords: number;
  /** Free atomic words for local counting. Zero selects direct counting.
   * Keep the arena nonempty even when no local counters are needed. */
  readonly atomicScratchWords: number;
  /** Bind 32 bytes at each dynamic offset. */
  readonly parameters: ArrayBuffer;
  /** Record in order with one pipeline. */
  readonly dispatches: readonly Dispatch[];

  /** @param capacity - Maximum input length.
   * @param bins - IDs at or above this bound are ignored.
   * @param lanes - Workgroup width.
   * @param limits - Enabled device limits.
   * @throws PlanError with kind invalid-value, workgroup-size, storage-size or dispatch-size. */
  constructor(readonly capacity: number, readonly bins: number, readonly lanes: number,
              limits: Limits = {}) {
    if (!u32(capacity) || !u32(bins)) throw new PlanError("invalid-value", "Invalid histogram size");
    grid(1, lanes, limits);
    if (!u32(8 * lanes)) throw new PlanError("workgroup-size", "Histogram tile too large");
    region(0, Math.max(1, capacity), limits);
    this.countsBytes = region(0, Math.max(1, bins), limits)[1] * 4;
    const scan = new ScanPlan(bins, lanes, { layout: { data: 0, workspace: bins }, limits });
    const rows = grid(Math.max(1, Math.ceil(bins / lanes)), lanes, limits);
    const blocks = grid(Math.max(1, Math.ceil(capacity / (8 * lanes))), lanes, limits);
    const fields = (phase: number) => [capacity, bins, phase, +(bins <= 8 * lanes)];
    const schedule = new Schedule();
    schedule.push(rows, fields(1));
    schedule.push(blocks, fields(2));
    schedule.push(rows, fields(3));
    schedule.scan(scan);
    this.scratchWords = lanes;
    this.atomicScratchWords = bins <= 8 * lanes ? bins : 0;
    this.workspaceBytes = bins * 4 + scan.workspaceBytes;
    this.parameters = schedule.parameters();
    this.dispatches = schedule.dispatches;
  }
}

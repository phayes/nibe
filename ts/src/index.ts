/**
 * Plan GPU compaction, sorting and prefix sums from JavaScript or TypeScript.
 *
 * Import {@link CompactPlan}, {@link SortPlan} or {@link ScanPlan} from `nibe_gpu` to size buffers and schedule dispatches.
 * You can prepare a plan without a GPU or WebGPU type definitions.
 * Import WESL shader bundles separately by module path, such as
 * `nibe_gpu/device/scan` or `nibe_gpu/device/raw/scan`. Running the shaders
 * requires a compiler that supports `unrestricted_pointer_parameters`.
 *
 * @example
 * Give each cell in a mesh a range of output vertices. An exclusive scan of
 * these counts writes starting offsets `[0, 3, 3, 5]` and a total of 9.
 * The host only needs the number of cells to plan the scan.
 *
 * ```ts
 * import { ScanPlan } from "nibe_gpu";
 *
 * const counts = new Uint32Array([3, 0, 2, 4]);
 * const plan = ScanPlan.u32(counts.length, 64);
 * console.log(plan.workspaceBytes); // 4 bytes for the total
 * ```
 *
 * @see [Device-wide prefix sums](https://phayes.github.io/nibe/tutorial/scan.html)
 * @see [Shader reference](https://phayes.github.io/nibe/lib/)
 * @module
 */

export {
  PlanError,
  ScanPlan,
  type Dispatch,
  type Element,
  type Layout,
  type Limits,
  type PlanErrorKind,
  type ScanOptions,
} from "./scan.js";
export { SortPlan, type SortKey, type SortLayout, type SortOptions } from "./sort.js";
export { CompactPlan, type CompactLayout, type CompactOptions } from "./compact.js";
export { RunLengthPlan, type RunLengthOptions } from "./runs.js";
export { ReducePlan, type Reduction } from "./reduce.js";
export { SegmentPlan, type SegmentOptions, type SegmentScan } from "./segments.js";
export { HistogramPlan } from "./histogram.js";
export { ReduceByKeyPlan, type ReduceByKeyOptions } from "./by_key.js";
export { SegmentSortPlan, type SegmentSortOptions } from "./segment_sort.js";

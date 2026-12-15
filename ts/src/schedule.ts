import { PlanError, u32, type Dispatch, type Limits, type ScanPlan } from "./scan.js";

export type Grid = Dispatch["workgroups"];
export type Region = readonly [number, number];

// Match segment_groups in the Rust planner. Call after validating lanes.
export function segmentGroups(capacity: number, segments: number, lanes: number, interval: number) {
  const packed = Math.ceil(segments / lanes) + Math.floor(capacity / interval);
  return segments >= 256 && packed <= segments / 2 ? packed : Math.max(1, segments);
}

export function grid(groups: number, lanes: number, limits: Limits): Grid {
  const max = limits.maxComputeWorkgroupsPerDimension ?? 65535;
  const xLimit = limits.maxComputeWorkgroupSizeX ?? 256;
  const invocations = limits.maxComputeInvocationsPerWorkgroup ?? 256;
  if (![lanes, max, xLimit, invocations].every(u32)) {
    throw new PlanError("invalid-value", "Invalid workgroup or grid limit");
  }
  if (!lanes || lanes > Math.min(xLimit, invocations)) {
    throw new PlanError("workgroup-size", "Invalid lane count");
  }
  const x = Math.min(groups, max);
  const y = Math.min(Math.ceil(groups / x), max);
  const z = Math.ceil(groups / (x * y));
  if (!max || z > max) throw new PlanError("dispatch-size", "Grid exceeds device limits");
  return [x, y, z];
}

export function region(first: number, length: number, limits: Limits): Region {
  const max = limits.maxStorageBufferBindingSize ?? 134217728;
  if (!u32(first) || !Number.isSafeInteger(max) || max < 0) {
    throw new PlanError("invalid-value", "Invalid offset or binding limit");
  }
  const end = first + length;
  if (!u32(end) || end * 4 > max) {
    throw new PlanError("storage-size", "Storage binding or indexing limit exceeded");
  }
  return [first, end];
}

export function disjoint(regions: Region[]) {
  regions.forEach(([a, b], i) => {
    for (const [c, d] of regions.slice(0, i)) {
      if (Math.max(a, c) < Math.min(b, d)) {
        throw new PlanError("overlap", "Storage regions overlap");
      }
    }
  });
}

// The first 16 bytes hold a raw scan record. Scan dispatches leave all
// other fields zero. Each slot is aligned for dynamic uniform offsets.
export class Schedule {
  readonly dispatches: Dispatch[] = [];
  private readonly slots: Uint8Array[] = [];

  push(workgroups: Grid, fields: number[]) {
    this.record(workgroups, fields, 16);
  }

  record(workgroups: Grid, fields: number[], offset = 0) {
    const slot = new Uint8Array(256);
    const view = new DataView(slot.buffer);
    fields.forEach((value, i) => view.setUint32(offset + 4 * i, value, true));
    this.dispatches.push({ workgroups, parameterOffset: this.slots.length * 256 });
    this.slots.push(slot);
  }

  scan(plan: ScanPlan) { this.append(plan); }

  append(plan: Pick<ScanPlan, "parameters" | "dispatches">) {
    for (const { workgroups, parameterOffset } of plan.dispatches) {
      this.dispatches.push({ workgroups, parameterOffset: this.slots.length * 256 });
      this.slots.push(new Uint8Array(plan.parameters, parameterOffset, 256));
    }
  }

  parameters(): ArrayBuffer {
    const buffer = new ArrayBuffer(this.slots.length * 256);
    const out = new Uint8Array(buffer);
    this.slots.forEach((slot, i) => out.set(slot, i * 256));
    return buffer;
  }
}

# Cooperative load, store and exchange

A workgroup can process several items per lane. Choose a **striped**
layout to give neighboring lanes neighboring addresses at each load.
Choose a **blocked** layout to give each lane a consecutive run, for
example to compute differences within that run.

## Where each item goes

Three lanes load the five scalars `[10, 20, 30, 40, 50]` with a padding
value of zero. Each lane holds a `vec2u`.

| Lane | Blocked indices | Blocked items | Striped indices | Striped items |
| --- | --- | --- | --- | --- |
| 0 | 0, 1 | 10, 20 | 0, 3 | 10, 40 |
| 1 | 2, 3 | 30, 40 | 1, 4 | 20, 50 |
| 2 | 4, 5 | 50, 0 | 2, 5 | 30, 0 |

For `W` lanes and `K` components, component `k` in lane `i` corresponds
to `K*i + k` in blocked order and `i + W*k` in striped order. Changing
the layout preserves all `W*K` items including the padding.
The suffix describes the **lane vector**. For example, `vec3i` means
three `i32` items per lane in a flat scalar array. There is no extra
padding between triples. Use `vec2`, `vec3` or `vec4` with `u`, `i` or `f`.

## Load across lanes and work on consecutive values

This entry point loads four neighboring stripes and forms consecutive
pairs. It replaces each second sample by its difference from the first.
For `[3, 8, 6, 10, 2]` it writes `[3, 5, 6, 4, 2]`.

```wesl
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::WorkgroupContext;
import nibe_gpu::collectives::exchange::{
    load_striped_vec4f, striped_to_blocked_vec4f, store_blocked_vec4f,
};

@group(0) @binding(0) var<storage, read> samples: array<f32>;
@group(0) @binding(1) var<storage, read_write> output: array<f32>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn differences(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    let width = 4u * WORKGROUP_SIZE;
    let first = id.x * width;
    let s = load_striped_vec4f(&samples, first, width, 0.0, ctx);
    let b = striped_to_blocked_vec4f(s, ctx);
    let result = vec4f(b.x, b.y - b.x, b.z, b.w - b.z);
    store_blocked_vec4f(&output, first, width, result, ctx);
}
```

Bind separate equal-length arrays. Dispatch `ceil(length / (4*W))`
workgroups along X within the grid limit. Keep differences finite.
Use `unrestricted_pointer_parameters`. Each load or store clamps the count to
the storage binding and tile width. For a shorter live prefix pass the
remaining live count to both load and store. Keep the exchange uniform
even for lanes with no live items. Use `blocked_to_striped_vec4f` followed
by `store_striped_vec4f` if you want striped writes.

## Scratch and synchronization

Loads and stores need no scratch. Use a later dispatch for consumers
in other workgroups. For storage communication inside a group, insert
`storageBarrier()` between stores and dependent reads. The exchanges
synchronize only workgroup memory.

Each exchange requires `K*W` free ordinary words. It releases them on
return, so sequential exchanges can use the same capacity. The example
uses the full default ordinary arena with no other live allocations. On
[exhaustion](../workgroup.md) discard the result. For explicit reuse,
import the same exchange name from `nibe_gpu::collectives::raw::exchange`
and pass `&scratch, region, items, ctx`. Acquire an exclusive region
of at least `K*W` words, check `allocation_ok(region)` before calling
and release the region after its last use.

## When to skip the exchange

For a pointwise transform, load and store in striped order. Each lane
can work on its vector independently. Use an exchange when lanes need
a different grouping, as with the consecutive pairs above. This matches
the distinction between [direct movement](https://rocm.docs.amd.com/projects/rocPRIM/en/docs-5.1.3/block_ops/data_mov_funcs.html)
and [block exchange](https://rocm.docs.amd.com/projects/rocPRIM/en/latest/block_ops/ops_classes/exchange.html)
in rocPRIM. Measure the whole kernel before choosing a layout.

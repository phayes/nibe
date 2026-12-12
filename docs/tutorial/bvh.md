# Building and querying a BVH

A bounding volume hierarchy (BVH) groups nearby objects inside boxes. When a
ray misses a box, you can skip every object in that subtree. Nibe walks the
tree and returns candidate IDs. You decide what each ID means and how to
test the object it identifies.

Suppose you have a million triangles and want to pick the closest triangle
under the mouse. Use triangle indices as IDs. Sorting boxes then leaves
the triangle buffer and every other reference to it alone.

## Pick a triangle

Given a tree at the start of a storage buffer, here is the query. The
triangle test returns a ray parameter, weights and a front-face flag.
Keep the weights only when the query accepts the hit.

```wesl
import nibe_gpu::spatial::bvh::{
    BvhNode, bvh_view, bvh_ray, bvh_ray_next, bvh_ray_accept,
};
import nibe_gpu::geom::triangle::triangle_ray_intersection;

struct Triangle {
    a: vec3f,
    b: vec3f,
    c: vec3f,
}

struct Pick {
    found: bool,
    id: u32,
    weights: vec3f,
}

@group(0) @binding(0) var<storage, read> nodes: array<BvhNode>;
@group(0) @binding(1) var<storage, read> triangles: array<Triangle>;

fn pick(count: u32, origin: vec3f, direction: vec3f, limit: f32) -> Pick {
    var q = bvh_ray(bvh_view(0u, count), origin, direction, 0.0, limit);
    var weights = vec3f(0.0);
    while bvh_ray_next(&q, &nodes) {
        let tri = triangles[q.id];
        let hit = triangle_ray_intersection(
            tri.a, tri.b, tri.c, origin, direction, 0.0, q.t_max,
        );
        if hit.hit && bvh_ray_accept(&q, hit.t) {
            weights = hit.weights;
        }
    }
    return Pick(q.found, q.best_id, weights);
}
```

Read the ID and weights only if `found` is true. Each accepted hit tightens
`q.t_max`. The interval includes both endpoints and equal hits favour the
smaller ID. For a shadow ray, return as soon as the triangle test hits.
For a one-sided surface, skip back faces before accepting a hit. The first
candidate can be a miss or farther away than a later hit.

Each query runs independently and needs no workgroup memory. The storage
pointer calls in this example require
[`unrestricted_pointer_parameters`](../workgroup.md#compiler-support).
On a compiler without it, load each requested node yourself. Import
`bvh_ray_step` in place of `bvh_ray_next` and start the loop like this.

```wesl
while !q.cursor.done {
    let node = nodes[q.cursor.index];
    if !bvh_ray_step(&q, node) {
        continue;
    }
    // Use q.id and test the triangle as above.
}
```

## Get a tree

You can upload a tree in the [node layout](../lib/spatial.md#spatial-bvh--struct-bvhnode)
or build one on the GPU. The GPU builder uses one item per object. For
each triangle, enclose the three corners in a box. Pad it enough to cover
rounding in your geometry, transforms and intersection tests. See the
[ray–triangle contract](../lib/geom.md#geom-triangle--fn-triangle_ray_intersection)
and [Metal limitations](../known_issues.md#fast-math-on-metal).

Call `bvh_item(bounds, triangle_index, scene)` from
`nibe_gpu::spatial::bvh_build` with the same scene box for every item.
Sort the items by their unsigned Morton key on the CPU or with your own GPU
sort. Ties are fine. For an easy first build, use
`BvhItem(bounds.low, triangle_index, bounds.high, 0u)` for every triangle
and skip sorting. The resulting tree groups consecutive items. Widely
scattered neighbours can make searches expensive.

For a single tree at offset zero, allocate these storage buffers. Let
`n = bvh_node_count(count)`, which is zero for an empty tree, one for a
singleton and `count - 1` otherwise.

| Buffer | Size | Keep it until |
| --- | ---: | --- |
| Items | 32 × count bytes | Last refit |
| Build plan | 16 × n bytes | Last refit |
| Nodes | 64 × n bytes | Last query |

For a million triangles this is about 107 MiB during the build and 61 MiB
to keep the tree, excluding the triangles and any sorting workspace.
Skip the build when empty. Bind at least one node if the query shader
needs the binding, even though it never reads that node for an empty tree.

### Build on the GPU

Here are the two entry points. Bind the same plan buffer for writing in
`build` and reading in `fit`. The query later reads the node buffer written
by `fit`.

```wesl
import nibe_gpu::spatial::bvh::{BvhNode, bvh_view};
import nibe_gpu::spatial::bvh_build::{
    BvhBranch, BvhItem, bvh_build_plan, bvh_refit,
};

@group(0) @binding(0) var<storage, read> params: vec2u;
@group(0) @binding(1) var<storage, read> items: array<BvhItem>;
@group(0) @binding(2) var<storage, read_write> output_plan: array<BvhBranch>;
@group(0) @binding(3) var<storage, read> plan: array<BvhBranch>;
@group(0) @binding(4) var<storage, read_write> nodes: array<BvhNode>;

@compute @workgroup_size(64)
fn build(@builtin(global_invocation_id) i: vec3u) {
    bvh_build_plan(bvh_view(0u, params.x), i.x, 0u, &items, &output_plan);
}

@compute @workgroup_size(64)
fn fit(@builtin(global_invocation_id) i: vec3u) {
    bvh_refit(bvh_view(0u, params.x), i.x, params.y, 0u, &items, &plan, &nodes);
}
```

1. Dispatch `build` with `ceil(n / 64)` workgroups and `params.x = count`.
2. Dispatch `fit` with that many workgroups for each level from 0 to 63
   in ascending order. Give each dispatch its own `(count, level)` parameter
   pair, for example by binding a different buffer range. Rewriting one
   address before submitting the commands can give every dispatch the same
   level. For a singleton, level 0 alone suffices. If all keys are equal and
   the count exceeds one, run only the first `ceil(log2(count))` levels.
3. Query the tree in a subsequent dispatch. To move the triangles, update
   the boxes in the same item order and repeat step 2. You can reuse the
   plan until you change the count or want to reorder the leaves.

The one-dimensional dispatch must fit the device's workgroup count limit.
For larger trees use a linear index across a multidimensional dispatch.
The [build reference](../lib/spatial.md#module-spatialbvh_build) describes
the offsets and the lower-level helpers for custom layouts.

## Other queries

- **Overlap** — start with `bvh_overlap(tree, region)`. Each successful
  `bvh_overlap_next(&q, &nodes)` gives the ID of a box touching or
  overlapping the region. For collision pairs, you can skip the object
  itself and avoid duplicate pairs by keeping only IDs larger than the
  querying object's unique ID.
- **Nearest** — start with `bvh_nearest(tree, point, radius * radius)`.
  After each `bvh_nearest_next(&q, &nodes)`, test the primitive and pass
  its squared distance to `bvh_nearest_accept(&q, distance_squared)`.
  Use `q.found`, `q.best_id` and `q.distance_squared` at the end. To
  enumerate every object in range, check the distances without accepting
  a winner.

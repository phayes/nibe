# BVH (Bounding Volume Hierarchy)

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
Use [stable radix sort](sort.md#4-use-the-result) to order the items by
unsigned Morton key on the GPU. Ties are fine. For an easy first build, use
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

## Overlap queries

Which triangles might collide with each other? Start by looking for pairs
whose boxes overlap. The tree can skip a whole branch when its box misses
the region you're searching.

Run one query per triangle. Pass its index as `id` and the same box you
used to build the tree as `region`. Reuse `nodes` and `bvh_view` from
[Pick a triangle](#pick-a-triangle).

```wesl
import nibe_gpu::geom::box::Box_3d_f32;
import nibe_gpu::spatial::bvh::{bvh_overlap, bvh_overlap_next};

fn count_candidate_pairs(count: u32, id: u32, region: Box_3d_f32) -> u32 {
    var q = bvh_overlap(bvh_view(0u, count), region);
    var pairs = 0u;
    while bvh_overlap_next(&q, &nodes) {
        if q.id <= id {
            continue;
        }
        pairs += 1u;
    }
    return pairs;
}
```

Each successful call to `bvh_overlap_next` gives you a triangle ID in
`q.id`. Its box overlaps the region, even if they only touch at a face,
edge or corner.

Suppose triangles 4 and 9 have overlapping boxes. With unique IDs, the
single check `q.id <= id` takes care of two cases.

- **Self-pairs.** Triangle 4 finds its own box and skips it.
- **Duplicate pairs.** Triangle 4 counts triangle 9. When triangle 9
  finds triangle 4, it skips the pair.

Two triangles can miss each other even when their boxes overlap. To count
actual collisions, test `triangles[id]` against `triangles[q.id]` before
incrementing `pairs`.

## Nearest queries

Suppose you want to snap a point to the mesh, but only if the surface is
within a given radius. The point could sit inside a triangle's bounding
box and still be too far from the triangle. Measure the distance to the
triangle itself before moving the point.

Reuse `nodes`, `triangles` and `bvh_view` from
[Pick a triangle](#pick-a-triangle). Pass a nonnegative `radius` in the
same units as the triangle coordinates.

```wesl
import nibe_gpu::geom::triangle::triangle_closest_point_3d;
import nibe_gpu::spatial::bvh::{
    bvh_nearest, bvh_nearest_next, bvh_nearest_accept,
};

struct Snap {
    found: bool,
    id: u32,
    position: vec3f,
    distance_squared: f32,
}

fn snap_to_mesh(count: u32, point: vec3f, radius: f32) -> Snap {
    var q = bvh_nearest(bvh_view(0u, count), point, radius * radius);
    var position = point;
    while bvh_nearest_next(&q, &nodes) {
        let tri = triangles[q.id];
        let hit = triangle_closest_point_3d(point, tri.a, tri.b, tri.c);
        if bvh_nearest_accept(&q, hit.distance_squared) {
            let w = hit.weights;
            position = w.x * tri.a + w.y * tri.b + w.z * tri.c;
        }
    }
    return Snap(q.found, q.best_id, position, q.distance_squared);
}
```

1. **Start with the squared radius.** A radius of 5 gives the query an
   initial squared distance of 25.
2. **Measure the distance to the triangle.**
   [`triangle_closest_point_3d`](../lib/geom.md#geom-triangle--fn-triangle_closest_point_3d)
   returns the squared distance and the weights of the closest point.
3. **Keep the best result.** If a triangle is 3 units away, accepting it
   lowers the limit to 9. The tree can now skip branches farther than
   3 units away. Equal distances favour the smaller ID.

If `found` is false, `position` stays at the original point. Otherwise,
`id` identifies the winning triangle and `sqrt(distance_squared)` tells you
how far the point moved.

### Find every triangle within the radius

For a spherical brush, you want every triangle the brush touches. Keep
the original radius throughout the search by leaving out
`bvh_nearest_accept`. Check each triangle against the squared radius
yourself, including triangles that touch the brush at its boundary.

```wesl
fn count_brush_hits(count: u32, point: vec3f, radius: f32) -> u32 {
    let limit = radius * radius;
    var q = bvh_nearest(bvh_view(0u, count), point, limit);
    var hits = 0u;
    while bvh_nearest_next(&q, &nodes) {
        let tri = triangles[q.id];
        let hit = triangle_closest_point_3d(point, tri.a, tri.b, tri.c);
        if hit.distance_squared <= limit {
            hits += 1u;
        }
    }
    return hits;
}
```

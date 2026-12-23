# Comparing bounding volume hierarchy layouts

This standalone program measures how the shape of a search tree affects build
time, memory and search time on the GPU. It compares Nibe's binary tree
(`spatial::bvh` and `spatial::bvh_build`) with prototypes. The prototypes are
in `shaders/` and are not part of the library.

```sh
LINDEN=/path/to/linden.bin cargo run --release --locked \
  --manifest-path misc/verification/bvh_layouts/Cargo.toml > results.csv
```

| Variable | Effect |
| --- | --- |
| `LINDEN` | Also test this mesh: nine little-endian `f32` values per triangle. |
| `MESHES`, `TREES` | Comma-separated names to test. All by default. |
| `ROUNDS`, `QUERIES` | Timed rounds (9) and searches per set (262,144). |
| `REQUIRE_GPU` | Stop unless the adapter's name contains this text. |

## Trees

| Name | Tree |
| --- | --- |
| `binary-1` | Nibe's tree and search today, one triangle per leaf. |
| `binary-1-coded` | The same tree with leaves that hold sorted positions. |
| `binary-runN` | Every `N` consecutive sorted triangles share a leaf. |
| `binary-foldN` | Each subtree of at most `N` triangles becomes a leaf. |
| `wideN-…` | Up to `N` children per node, made by opening the largest children of the binary tree. |
| `merged4` | The same as `wide4-1`, built on the GPU. |
| `implicitN-runM` | Every `N` consecutive nodes share a parent, as `spatial::wide_tree` plans for eight. |
| `skip-foldN` | One 32-byte box per node, with the node to continue from after a miss. |

`-stack` and `stackN` keep unvisited children in a small array. The others climb
back up through parent links and need no array.

## Checks

- GPU sorts and builds must match a CPU reference. Nodes of `merged4` can be
  numbered in any order, so its boxes are compared as a set and its links are
  checked by searching it.
- The `wrong` column counts searches that differ from `binary-1`, then searches
  that differ from testing every triangle, out of about 1,024.
- Every search stops after a fixed number of steps and reports a failure.

Times come from GPU timestamps. Each round runs every tree once, in a rotated
order, after one round that isn't counted. `ms` is the median and `low_ms` the
fastest.

## Results on an RTX 3050 Laptop

Vulkan on Windows 11, NVIDIA driver 621.47, 22 December 2026, with nothing else
running. Each number is today's search time divided by the tree's search time,
so **higher is faster**. It is the geometric mean over the four meshes with about
262,000 triangles, with the slowest and fastest case in brackets.

- **Rays** find the closest hit, for camera, random and short rays.
- **Boxes** find triangles whose bounding box overlaps a small or large box.
- **Boxes, then planes** also load each triangle and test its plane.

| Tree | Bytes per triangle | Rays | Boxes | Boxes, then planes |
| --- | ---: | ---: | ---: | ---: |
| `binary-1` | 64 | 1 | 1 | 1 |
| `binary-1-stack` | 64 | 1.46 (0.95–1.80) | 2.13 (1.80–2.48) | 1.46 (1.21–1.68) |
| `binary-run2` | 32 | 0.57 (0.46–0.74) | 0.81 (0.57–1.03) | 0.89 (0.61–1.41) |
| `binary-run4` | 16 | 0.38 (0.30–0.50) | 0.78 (0.42–1.44) | 0.92 (0.46–1.98) |
| `binary-fold2` | 40 | 0.94 (0.80–1.04) | 0.95 (0.83–1.11) | 1.07 (0.88–1.36) |
| `binary-fold2-stack` | 40 | 1.39 (0.88–1.64) | 1.45 (1.17–1.71) | 1.59 (1.25–2.04) |
| `binary-fold4` | 23 | 0.83 (0.64–0.99) | 1.03 (0.78–1.42) | 1.16 (0.89–1.76) |
| `binary-fold4-stack` | 23 | 1.17 (0.79–1.50) | 1.40 (1.00–1.96) | 1.60 (1.09–2.52) |
| `wide4-1` | 60 | 1.17 (1.01–1.36) | 1.10 (0.94–1.38) | 1.03 (0.82–1.41) |
| `stack4-1` | 60 | 1.79 (1.44–2.38) | 1.95 (1.55–2.47) | 1.35 (1.07–1.59) |
| `merged4-stack` | 60 | 1.53 (1.04–1.81) | 1.19 (0.85–1.69) | 0.99 (0.81–1.20) |
| `stack4-fold4` | 22 | 1.42 (1.09–1.87) | 1.43 (0.99–1.99) | 1.64 (1.11–2.64) |
| `implicit4-run1` | 43 | 0.54 (0.36–0.76) | 0.78 (0.38–1.83) | 0.83 (0.40–1.70) |
| `implicit8-run1` | 37 | 0.33 (0.22–0.50) | 1.35 (0.57–4.03) | 1.15 (0.56–2.95) |
| `skip-fold1` | 64 | 1.04 (0.39–1.80) | 2.03 (1.79–2.30) | 1.52 (1.23–1.70) |

On the two meshes with 2,048 triangles, `binary-1-stack` averaged 1.38, 2.01 and
1.66. Its worst case was 0.74, for camera rays at the uneven mesh.

Repeating every measurement in a second process changed it by 1.5% at the median
and by more than 8.4% in one case in twenty.

Build times in milliseconds for the 262,650-triangle linden, after 0.8 ms to
compute boxes and sort:

| Tree | Total | Of which |
| --- | ---: | --- |
| `binary-run1` (today) | 2.5 | 2.1 in the 64 refit passes |
| `binary-run2` | 1.4 | 1.1 in the refit passes |
| `binary-run4` | 0.6 | 0.4 in the refit passes |
| `merged4` | 3.4 | 0.9 to merge the binary tree |
| `implicit4-run1` | 0.5 | |

`merged4` holds the same nodes as `wide4-1`, but numbers them in the order the
GPU creates them. Depth-first order searches faster. The harness has no GPU
builder for the `fold`, `skip` or eight-child `wide` trees.

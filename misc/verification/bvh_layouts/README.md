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

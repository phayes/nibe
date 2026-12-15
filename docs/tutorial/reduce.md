# Device-wide reductions

Find the range of a height field, or the index of its highest point,
without writing a prefix per sample. With heights `[3, -2, 7, 7]`,
`MinMax` returns `[-2, 7]` and `ArgMax` returns `[7, 2]`.

```rust,ignore
use nibe_gpu::plan::{ReducePlan, Reduction};
let plan = ReducePlan::new(2049, 256, Reduction::MinMax)?;
```

```ts
import { ReducePlan } from "nibe_gpu";
const plan = new ReducePlan(2049, 256, "minMax");
```

Use the [entry point](https://github.com/phayes/nibe/blob/master/tests/shaders/device_reduce.wesl)
for f32 or substitute `reduce_i32` or `reduce_u32` and the matching
input type. Use a compiler with `unrestricted_pointer_parameters`. Reserve `plan.scratch_words()` ordinary words per group,
`plan.scratchWords` in TypeScript. No atomic scratch is needed.

| Binding | Resource for this example |
| --- | --- |
| 0 | Dynamic 16-byte `ReduceStep` at offsets 0 and 256 |
| 1 | Read-only array of 2,049 f32 heights |
| 2 | Read-write `array<u32>` of 24 bytes, including the result |

Upload the plan parameters once and use the [dispatch loop](scan.md).
The first two groups reduce 2,048 values and one value respectively.
The second dispatch combines the two partial answers. Only read the
first eight bytes after the last dispatch.

| Rust | TypeScript | Word 0 | Word 1 |
| --- | --- | --- | --- |
| `Sum` | `"sum"` | Sum | 0 |
| `Min` | `"min"` | Minimum | 0 |
| `Max` | `"max"` | Maximum | 0 |
| `MinMax` | `"minMax"` | Minimum | Maximum |
| `ArgMin` | `"argMin"` | Minimum | First input index |
| `ArgMax` | `"argMax"` | Maximum | First input index |

Use `bitcast<f32>(data[0])` or `f32::from_bits(words[0])` to read
float values. An index is always an unsigned integer. For no inputs,
bind a dummy element. The shader writes zero for a sum, the greatest
finite value for a minimum, the least finite value for a maximum and
`0xffffffff` for a missing index. Check the index before dereferencing.

## Order and reproducibility

Each lane visits up to eight values spaced one workgroup width apart.
A workgroup reduction combines the lane results. Each subsequent level
reads partial answers in block order. No floating-point atomic races
determine this order. The arithmetic tree still depends on workgroup
width, compiler and subgroup behavior. Keep every intermediate finite
and compare floating sums with an error budget appropriate to the data.
Integer sums wrap modulo 2³². Equal extrema choose the lowest original
index across the whole tree.

See also [NVIDIA's discussion of reduction determinism](https://developer.nvidia.com/blog/controlling-floating-point-determinism-in-nvidia-cccl/).

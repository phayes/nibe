# Fourier transforms in one workgroup

A Fourier transform splits a block of samples into the frequencies it
contains. Many operations are simpler there. To filter a signal, for example,
you multiply each frequency by a number and transform back.

[`fft`](../lib/collectives.md#collectives-fft--fn-fft) and
[`inverse_fft`](../lib/collectives.md#collectives-fft--fn-inverse_fft)
transform blocks that fit in one workgroup, up to four complex numbers per
lane. They need no host plan and no storage buffer of their own.

## Where each element goes

Each lane passes four complex numbers as the columns of a `mat4x2f`. For
real samples set the imaginary parts to zero.
[`fft_index`](../lib/collectives.md#collectives-fft--fn-fft_index) gives the
element that belongs in each column. Within a transform, neighbouring lanes
hold neighbouring elements. This is a 16-point transform on four lanes.

| Lane | Column 0 | Column 1 | Column 2 | Column 3 |
| --- | --- | --- | --- | --- |
| 0 | 0 | 4 | 8 | 12 |
| 1 | 1 | 5 | 9 | 13 |
| 2 | 2 | 6 | 10 | 14 |
| 3 | 3 | 7 | 11 | 15 |

The result uses the same table. If a column held sample 6 going in, it holds
frequency 6 coming out.

Frequency 0 is the sum of the samples. For `N` points at a rate of `R` samples
per second, frequency `f` is `f * R / N` cycles per second. Frequencies above
`N / 2` stand for negative ones, so `N - 1` is one cycle backwards.

`fft` uses the usual forward sign, $`e^{-2\pi i f s / N}`$, and does not scale
its result. `inverse_fft` divides by `N`, so it undoes `fft`.

## Filter each block of a signal

This entry point transforms each block, multiplies it by a filter's response
and transforms it back.

```wesl
public import workgroup::context::WORKGROUP_SIZE;
import workgroup::context::{WorkgroupContext, require_power_of_two_workgroup};
import nibe_gpu::collectives::fft::{fft, fft_index, inverse_fft};
import nibe_gpu::math::complex::complex_mul_vec2f;

@group(0) @binding(0) var<storage, read> samples: array<vec2f>;
@group(0) @binding(1) var<storage, read> response: array<vec2f>;
@group(0) @binding(2) var<storage, read_write> output: array<vec2f>;

@compute @workgroup_size(WORKGROUP_SIZE)
fn filter_blocks(ctx: WorkgroupContext, @builtin(workgroup_id) id: vec3u) {
    require_power_of_two_workgroup();
    let points = 4u * WORKGROUP_SIZE;
    let first = id.x * points;
    var x: mat4x2f;
    for (var k = 0u; k < 4u; k++) {
        x[k] = samples[first + fft_index(k, points, ctx)];
    }
    x = fft(x, points, ctx);
    for (var k = 0u; k < 4u; k++) {
        x[k] = complex_mul_vec2f(x[k], response[fft_index(k, points, ctx)]);
    }
    x = inverse_fft(x, points, ctx);
    for (var k = 0u; k < 4u; k++) {
        output[first + fft_index(k, points, ctx)] = x[k];
    }
}
```

`response` holds one complex number per frequency. Fill it with
`vec2f(1.0, 0.0)`, the complex number 1, to get the samples back. Bind whole
blocks and dispatch one workgroup per block.

The transform treats a block as if it repeated forever, so a filter mixes the
end of a block into its start. To filter a long signal with a filter of `M`
samples, end each block with at least `M - 1` zeros and add the overlapping
tails. To look at a spectrum, multiply the
samples by a [window](../lib/signal.md#module-signalwindow) first.

## Run several small transforms at once

`points` can be any power of two from 4 to `4 * WORKGROUP_SIZE`. A smaller
size runs separate transforms side by side, each on `points / 4` lanes. With
256 lanes you can run one transform of 1024 points, four of 256 or 64 of 16.
Any other size returns zeros in every lane.

The index from `fft_index` already includes the offset of the lane's transform.
To look up a value per frequency, such as `response` above, use
`fft_index(k, points, ctx) % points`.

If the workgroup size is not a multiple of `points / 4`, the last lanes have no
transform. `fft` returns zeros there and `fft_index` returns `FFT_NO_INDEX`.
Compare the result with it **before** you add an offset or take a remainder,
because either can turn it into the index of another element. Still call `fft`
in every lane.

`points` must be uniform to the compiler, like any value that decides
how many barriers run. A constant, an override or a uniform buffer value works.

## Memory

A transform borrows 16 bytes of workgroup memory for each lane it uses and
returns them before the call ends. Four-point transforms need none. With every
lane in use, this is the full default size of the shared scratch buffer. If your shader holds other scratch across the call, raise
[`SCRATCH_SIZE`](https://phayes.github.io/workgroup/scratch-memory.html).

| Lanes | Largest transform | Scratch |
| --- | --- | --- |
| 64 | 256 points | 1 KiB |
| 128 | 512 points | 2 KiB |
| 256 | 1024 points | 4 KiB |

On [exhaustion](../workgroup.md) the result is zeros and the shortfall is
recorded. To reuse one region for several transforms, call the
[raw functions](../lib/collectives.md#module-collectivesrawfft) with your
own allocation.

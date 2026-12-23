# Timing the packed real Fourier transform

This standalone program compares `real_fft` and `inverse_real_fft` with `fft`
and `inverse_fft` on the same real samples. The complex transforms get zero
imaginary parts. Run it from the repository root:

```sh
cargo run --release --locked --manifest-path misc/verification/fft/Cargo.toml
```

| Variable | Effect |
| --- | --- |
| `LANES` | Workgroup size (256). Must be a power of two of at least 16. |
| `ONLY` | `error` or `time` to run one part. Both by default. |
| `REQUIRE_GPU` | Stop unless the adapter's name contains this text. |
| `REST_MS` | Milliseconds to pause before each block size and pair count (0). |
| `ROUNDS` | Timed rounds (15). |
| `SUBGROUPS` | Set to `1` to compile with the `subgroups` flag. |
| `WARM_MS` | Milliseconds of untimed GPU work before each block size and pair count (1000). |

- **Error** compares each direction with a double-precision transform, on noise,
  samples from 0 to 1, single frequencies and single nonzero samples. It prints
  the largest error in units of 2^-20, relative to two sizes: `of_norm` divides
  by the square root of the sum of squared inputs in a block, and `of_peak`
  divides by the largest magnitude in the exact result. `complex` lines use
  complex samples. `zero_imag` lines give the complex transform the same real
  samples as `packed`. These numbers don't depend on how busy the machine is.
- **Time** uses GPU timestamps. Every dispatch transforms the same 2,097,152
  samples with one or 16 forward and inverse pairs. The packed transform runs
  in a workgroup of `LANES` and in one half as wide. The complex transform uses
  `LANES`, or a wider workgroup when a block would not fit. One untimed round
  checks the results, then the order rotates between rounds. Each line gives
  the median, lowest, quartile and highest times. `speedup` is the complex
  transform's median time divided by the variant's. Use a machine with nothing
  else running.

Keep the warm-up. Without it, short passes on the laptop below took up to ten
times longer after a two-second rest, and some longer passes took five times
longer.

## Time on an RTX 3050 Laptop

NVIDIA GeForce RTX 3050 Laptop GPU, Vulkan, driver 621.47, Windows 11,
23 December 2026, with subgroups off and nothing else running. No other GPU was
timed.

Each time is the median in milliseconds for one dispatch over all 2,097,152
samples. The number in brackets is how many times faster the packed transform
was. The complex transform used 256 lanes, or 512 for 2,048 samples.

| Samples per block | Pairs | Complex | Packed, 256 lanes | Packed, 128 lanes |
| --- | --- | --- | --- | --- |
| 64 | 1 | 0.268 | 0.254 (1.06) | 0.241 (1.11) |
| 64 | 16 | 3.046 | 2.590 (1.18) | 2.634 (1.16) |
| 256 | 1 | 0.354 | 0.227 (1.56) | 0.206 (1.72) |
| 256 | 16 | 4.298 | 2.593 (1.66) | 2.444 (1.76) |
| 512 | 1 | 0.434 | 0.246 (1.76) | 0.220 (1.97) |
| 512 | 16 | 5.168 | 2.710 (1.91) | 2.541 (2.03) |
| 1024 | 1 | 0.431 | 0.262 (1.64) | 0.240 (1.79) |
| 1024 | 16 | 5.351 | 3.163 (1.69) | 2.965 (1.80) |
| 2048 | 1 | 0.521 | 0.255 (2.04) | does not fit |
| 2048 | 16 | 6.582 | 3.163 (2.08) | does not fit |

- The gain depends on the block size. It was small at 64 samples and 1.5 to 2.1
  times from 256 samples up.
- One pair also includes loading and storing the samples, which takes a larger
  share of the time than with 16 pairs.
- Three runs agreed on every speedup to within 0.03.

## Error on an M1 Max

Apple M1 Max, Metal, subgroups off, with `LANES=1024`. Each number is the
largest over every block size from 8 to 8,192 samples, in units of 2^-20. The
complex transforms stop at 4,096. They get complex samples here, and the packed
transforms get only the real parts. The inverse starts from the spectrum of the
samples named.

| Samples | Transform | `of_norm`, complex | `of_norm`, packed | `of_peak`, complex | `of_peak`, packed |
| --- | --- | --- | --- | --- | --- |
| Noise from -1 to 1 | forward | 1.11 | 0.87 | 0.36 | 0.32 |
| Noise from -1 to 1 | inverse | 0.69 | 1.53 | 0.40 | 0.63 |
| Noise from 0 to 1 | forward | 3.86 | 7.70 | 0.11 | 0.16 |
| Noise from 0 to 1 | inverse | 0.46 | 0.70 | 0.27 | 0.38 |
| One frequency | forward | 16.85 | 15.19 | 0.26 | 0.26 |
| One frequency | inverse | 0.50 | 1.13 | 0.50 | 0.56 |
| One nonzero sample | forward | 0.58 | 0.52 | 0.58 | 0.37 |
| One nonzero sample | inverse | 14.31 | 16.00 | 0.22 | 0.25 |

`of_peak` stays below 1 for every kind of input, so all four functions document
their error relative to the largest result. `of_norm` stays small only when no
single result stands out.

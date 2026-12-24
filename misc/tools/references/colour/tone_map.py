# Expected values for the ACES (Hill) and AgX functions of `colour::tone_map`.
#
# Run with `python3 -I tone_map.py`. Needs NumPy. It prints:
#
# 1. The largest difference between the published ACES matrices and matrices
#    derived here from chromaticities, and between AgX's published output matrix
#    and the inverse of its input matrix.
# 2. The largest error of a single-precision evaluation, and the largest error
#    of a look when `log2` is as inaccurate as WGSL permits.
# 3. The double-precision results used as test literals, and other documented
#    numbers.
#
# The constants and formulas come from two MIT-licensed sources: Stephen Hill's
# ACES fit, from `ACES.hlsl` in https://github.com/TheRealMJP/BakingLab, and
# Benjamin Wrensch's "Minimal AgX Implementation",
# https://iolite-engine.com/blog_posts/minimal_agx_implementation. Their licence
# notices read:
#
#   Copyright (c) 2016 MJP
#   Copyright (c) 2024 Missing Deadlines (Benjamin Wrensch)
#
#   Permission is hereby granted, free of charge, to any person obtaining a copy
#   of this software and associated documentation files (the "Software"), to deal
#   in the Software without restriction, including without limitation the rights
#   to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
#   copies of the Software, and to permit persons to whom the Software is
#   furnished to do so, subject to the following conditions:
#
#   The above copyright notice and this permission notice shall be included in
#   all copies or substantial portions of the Software.
#
#   THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
#   IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
#   FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
#   AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
#   LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
#   OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
#   SOFTWARE.

import itertools

import numpy as np

# Published constants, as rows.
ACES_IN = [[0.59719, 0.35458, 0.04823], [0.07600, 0.90834, 0.01566], [0.02840, 0.13383, 0.83777]]
ACES_OUT = [[1.60475, -0.53108, -0.07367], [-0.10208, 1.10813, -0.00605], [-0.00327, -0.07276, 1.07602]]
AGX_IN = [
    [0.842479062253094, 0.0784335999999992, 0.0792237451477643],
    [0.0423282422610123, 0.878468636469772, 0.0791661274605434],
    [0.0423756549057051, 0.0784336, 0.879142973793104],
]
AGX_OUT = [
    [1.19687900512017, -0.0980208811401368, -0.0990297440797205],
    [-0.0528968517574562, 1.15190312990417, -0.0989611768448433],
    [-0.0529716355144438, -0.0980434501171241, 1.15107367264116],
]
AGX_POLY = [15.5, -40.14, 31.96, -6.868, 0.4298, 0.1191, -0.00232]
LUMA = [0.2126, 0.7152, 0.0722]


# The operators, evaluated in the precision of `dtype`.


def matmul(m, v, dtype):
    m = np.array(m, dtype)
    return np.stack([m[i, 0] * v[0] + m[i, 1] * v[1] + m[i, 2] * v[2] for i in range(3)])


def aces(rgb, dtype=np.float64):
    c = dtype
    v = matmul(ACES_IN, np.asarray(rgb, dtype), dtype)
    a = v * (v + c(0.0245786)) - c(0.000090537)
    b = v * (c(0.983729) * v + c(0.4329510)) + c(0.238081)
    return np.clip(matmul(ACES_OUT, a / b, dtype), c(0), c(1))


def poly(x, dtype=np.float64):
    total = np.zeros_like(x)
    for k in AGX_POLY:
        total = total * x + dtype(k)
    return total


# `log_ulps` moves each channel's logarithm by that many single-precision ULPs.
def agx(rgb, slope=(1, 1, 1), power=(1, 1, 1), sat=1, dtype=np.float64, look=True, log_ulps=None):
    c = dtype
    v = matmul(AGX_IN, np.maximum(np.asarray(rgb, dtype), c(0)), dtype)
    column = (3,) + (1,) * (v.ndim - 1)
    ev = np.log2(np.maximum(v, c(1e-10)))
    if log_ulps is not None:
        ev = ev + np.reshape(log_ulps, column) * np.spacing(np.abs(ev).astype(np.float32))
    x = (ev + c(12.47393)) / c(4.026069 + 12.47393)
    y = np.maximum(poly(np.clip(x, c(0), c(1)), dtype), c(0))
    if look:
        y = (y * np.array(slope, dtype).reshape(column)) ** np.array(power, dtype).reshape(column)
        luma = c(LUMA[0]) * y[0] + c(LUMA[1]) * y[1] + c(LUMA[2]) * y[2]
        y = luma + c(sat) * (y - luma)
    return np.clip(matmul(AGX_OUT, y, dtype), c(0), c(1)) ** c(2.2)


# 1. Matrices.


def xyz(x, y):
    return np.array([x / y, 1.0, (1 - x - y) / y])


def rgb_to_xyz(primaries, white):
    p = np.stack([xyz(*c) for c in primaries], axis=1)
    return p * np.linalg.solve(p, xyz(*white))


def bradford(src, dst):
    b = np.array([[0.8951, 0.2664, -0.1614], [-0.7502, 1.7135, 0.0367], [0.0389, -0.0685, 1.0296]])
    return np.linalg.inv(b) @ np.diag((b @ xyz(*dst)) / (b @ xyz(*src))) @ b


def saturation(s, weights):
    return (1 - s) * np.outer(np.ones(3), weights) + s * np.eye(3)


D65, D60 = (0.3127, 0.3290), (0.32168, 0.33767)
SRGB = [(0.64, 0.33), (0.30, 0.60), (0.15, 0.06)]
AP1 = [(0.713, 0.293), (0.165, 0.830), (0.128, 0.044)]

srgb, ap1 = rgb_to_xyz(SRGB, D65), rgb_to_xyz(AP1, D60)
aces_in = saturation(0.96, ap1[1]) @ np.linalg.inv(ap1) @ bradford(D65, D60) @ srgb
aces_out = np.linalg.inv(srgb) @ bradford(D60, D65) @ ap1 @ saturation(0.93, ap1[1])

print("Largest matrix difference")
for name, published, derived in [
    ("ACES input", ACES_IN, aces_in),
    ("ACES output", ACES_OUT, aces_out),
    ("AgX output", AGX_OUT, np.linalg.inv(np.array(AGX_IN))),
]:
    print(f"  {name}: {np.abs(np.array(published) - derived).max():.2e}")


# 2. Error bounds.

f32 = np.float32
rng = np.random.default_rng(1)
colours = 2.0 ** rng.uniform(-16, 8, (3, 1_000_000))
colours[:, :1000] = 2.0 ** rng.uniform(-60, 60, (3, 1000))
# Include colours with one or two black channels.
colours[rng.integers(0, 3, 300_000), np.arange(300_000)] = 0
colours[rng.integers(0, 3, 300_000), np.arange(300_000)] = 0
# A power below 1 is steepest where a channel is just above the black cutoff, so
# sweep pure red, green and blue finely through the inputs where that happens.
ramp = 2.0 ** np.linspace(-8.7, -7.5, 200_000)
cutoff = np.concatenate([np.outer(axis, ramp) for axis in np.eye(3)], axis=1).astype(f32)
colours = np.concatenate([cutoff, colours.astype(f32)], axis=1)

NEUTRAL = dict()
PUNCHY = dict(slope=(1, 1, 1), power=(1.35,) * 3, sat=1.4)
GOLDEN = dict(slope=(1, 0.9, 0.5), power=(0.8,) * 3, sat=1.3)
HIGH = dict(slope=(2,) * 3, power=(2,) * 3, sat=2)
LOW = dict(slope=(2,) * 3, power=(0.5,) * 3, sat=2)
MIXED = dict(slope=(1, 1, 1), power=(0.7, 1, 1.6), sat=0.5)
GREY = dict(slope=(1, 1, 1), power=(1.35,) * 3, sat=0)
NO_GREEN = dict(slope=(1, 0, 1), power=(1,) * 3, sat=1)
LOOKS = dict(neutral=NEUTRAL, punchy=PUNCHY, golden=GOLDEN, high=HIGH, low=LOW, mixed=MIXED, grey=GREY, no_green=NO_GREEN)

print("\nLargest error: single precision, then with `log2` off by 3 ULPs")
print(f"  aces {np.abs(aces(colours, f32) - aces(colours)).max():.2e}")
few = np.concatenate([cutoff, colours[:, cutoff.shape[1] :: 5]], axis=1)
for name, look in LOOKS.items():
    exact = agx(few, **look)
    single = np.abs(agx(colours, dtype=f32, **look) - agx(colours, **look)).max()
    permitted = max(np.abs(agx(few, log_ulps=signs, **look) - exact).max() for signs in itertools.product((-3, 3), repeat=3))
    print(f"  {name} {single:.2e} {permitted:.2e}")


# 3. Expected values.

show = lambda v: ", ".join(f"{float(c):.9g}" for c in v)
print("\nExpected values")
for case in [
    (0.18,) * 3,
    (1.0,) * 3,
    (4.0, 1.0, 0.25),
    (0.02, 0.1, 0.5),
    (0.0, 0.0, 1.0),
    (64.0, 0.0, 0.0),
    (64.0,) * 3,
    (0.002,) * 3,
    (0.0,) * 3,
    (0.005135632, 0.0, 0.0),
    (-0.1, 0.5, 0.5),
]:
    print(f"  {case}")
    if min(case) >= 0:
        print(f"    aces      {show(aces(case))}")
    for name, look in LOOKS.items():
        print(f"    {name:<9} {show(agx(case, **look))}")
print(f"  aces of 0.18 / 0.6 and 1 / 0.6: {show(aces((0.3,) * 3))}; {show(aces((1 / 0.6,) * 3))}")

grey = 2.0 ** np.linspace(-14, 8, 220001)
greys = np.stack([grey] * 3)
a, g = aces(greys), agx(greys)
print(f"  aces: greys below {grey[np.argmax(a.max(0) > 0)]:.5f} are black, above {grey[np.argmax(a.min(0) >= 1 - 1e-6)]:.3f} are white")
print(f"  agx: greys below {grey[np.argmax(g.max(0) > 0)]:.6f} are black; largest channel spread of a grey {np.ptp(g, axis=0).max():.2e}")

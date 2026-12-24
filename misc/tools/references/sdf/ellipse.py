"""High-precision signed distances to ellipses.

Prints the cases of `src/shaders/sdf/ellipse.test.wesl.j2`: for each group, rows of
`[x, y, x_radius, y_radius, distance]`. Inputs are rounded to `f32` first, so the
distances are those of the exact inputs the shader reads.

The nearest point is found by bisection with 80 decimal digits. Each distance is
then checked against a direct search over the points of the outline, which shares
no formula with it. Needs only the standard library:

    python3 -I misc/tools/references/sdf/ellipse.py
"""

import struct
from decimal import Decimal as D, getcontext

getcontext().prec = 80


def f32(x):
    """Return `x` rounded to the nearest `f32`."""
    return struct.unpack("f", struct.pack("f", x))[0]


def show(x):
    """Return a short decimal that reads back as the same `f32`."""
    for digits in range(1, 10):
        text = f"{x:.{digits}g}"
        if f32(float(text)) == f32(x):
            return repr(float(text))
    raise ValueError(x)


def distance(x, y, a, b):
    """Signed distance from (x, y) to the ellipse with radii (a, b)."""
    x, y, a, b = abs(D(x)), abs(D(y)), D(a), D(b)
    if a < b:
        x, y, a, b = y, x, b, a

    # A flat ellipse is a segment.
    if b == 0:
        return (max(x - a, D(0)) ** 2 + y * y).sqrt()

    # On the long axis between the centres of curvature of the ends.
    spread = a * a - b * b
    if y == 0 and a * x <= spread:
        along = x * x / spread if spread else D(0)
        return -b * (1 - along).sqrt()

    # Otherwise bisect for the multiplier of the nearest point.
    low, high = max(b * y, a * x - spread), a * x + b * y
    for _ in range(600):
        middle = (low + high) / 2
        if (a * x / (middle + spread)) ** 2 + (b * y / middle) ** 2 > 1:
            low = middle
        else:
            high = middle
    s = (low + high) / 2
    nearest_x = a * a * x / (s + spread)
    nearest_y = b * b * y / s if y else D(0)
    size = ((x - nearest_x) ** 2 + (y - nearest_y) ** 2).sqrt()
    return -size if (x / a) ** 2 + (y / b) ** 2 < 1 else size


def search(x, y, a, b):
    """Unsigned distance found by sampling the outline and refining."""
    x, y, a, b = abs(D(x)), abs(D(y)), D(a), D(b)

    # Rational parameterization of the positive quadrant, `t` from 0 to 1.
    def squared(t):
        w = 1 + t * t
        return (x - a * (1 - t * t) / w) ** 2 + (y - b * 2 * t / w) ** 2

    # Sample densely towards both ends, where flat shapes turn sharply.
    small = [D(10) ** (D(-k) / 20) / 2 for k in range(400)]
    samples = sorted({D(0), D(1), *small, *(1 - t for t in small)})
    best = min(range(len(samples)), key=lambda i: squared(samples[i]))
    low, high = samples[max(best - 1, 0)], samples[min(best + 1, len(samples) - 1)]
    for _ in range(200):
        third = (high - low) / 3
        if squared(low + third) < squared(high - third):
            high -= third
        else:
            low += third
    return squared((low + high) / 2).sqrt()


def beside(angle_cos, angle_sin, a, b, offset):
    """A point `offset` along the normal at (a cos, b sin)."""
    nx, ny = b * angle_cos, a * angle_sin
    size = (nx * nx + ny * ny) ** 0.5
    return a * angle_cos + offset * nx / size, b * angle_sin + offset * ny / size


def row(point, radii):
    return [f32(v) for v in (*point, *radii)]


groups = {
    # Radii that differ by one rounding step up to a few percent.
    "nearly_circular": [
        row((0.6, 0.7), (1.0, 1.0000001)),
        row((0.0, 0.0), (1.0000001, 1.0)),
        row((3.0, -4.0), (1.0, 1.0001)),
        row((1e-5, 2e-5), (1.0001, 1.0)),
        row((-0.3, 0.8), (1.03, 1.0)),
        row((0.05, 0.001), (1.03, 1.0)),
    ],
    # Radii 2 and 1, or 3 and 4, in general position.
    "moderate": [
        row((1.0, 1.0), (2.0, 1.0)),
        row((-0.5, 0.25), (2.0, 1.0)),
        row((3.0, -2.0), (2.0, 1.0)),
        row((1.9, 0.1), (2.0, 1.0)),
        row((1.0, 0.5), (3.0, 4.0)),
        row((-5.0, 6.0), (3.0, 4.0)),
    ],
    # Long and flat shapes, near the tip and beside the middle.
    "flat": [
        row((0.5, 0.02), (1.0, 0.01)),
        row((1.001, 0.0005), (1.0, 0.01)),
        row((0.9999, 0.00001), (1.0, 0.0001)),
        row((0.3, -0.00005), (1.0, 0.0001)),
        row((0.000001, 0.7), (0.000001, 1.0)),
        row((1.2, 0.3), (1.0, 1e-9)),
    ],
    # On the axes, inside and outside, and at the centre.
    "axes": [
        row((0.0, 0.0), (2.0, 1.0)),
        row((1.0, 0.0), (2.0, 1.0)),
        row((1.8, 0.0), (2.0, 1.0)),
        row((5.0, 0.0), (2.0, 1.0)),
        row((0.0, 0.5), (2.0, 1.0)),
        row((0.0, -3.0), (2.0, 1.0)),
    ],
    # On or beside the evolute, where nearest points merge. With radii 2 and
    # 1 it is the curve (1.5 cos³, 3 sin³), whose cusps are the centres
    # of curvature of the ends.
    "evolute": [
        row((1.5, 0.0), (2.0, 1.0)),
        row((1.5, 1e-6), (2.0, 1.0)),
        row((1.4999999, 1e-9), (2.0, 1.0)),
        row((1.5000001, 1e-9), (2.0, 1.0)),
        row((1.5 * 0.6**3, 3.0 * 0.8**3), (2.0, 1.0)),
        row((0.0, 3.0), (2.0, 1.0)),
        row((0.99, 1e-11), (1.0, 0.1)),
    ],
    # Close to the outline, on both sides.
    "near_outline": [
        row(beside(0.6, 0.8, 2.0, 1.0, 1e-6), (2.0, 1.0)),
        row(beside(0.6, 0.8, 2.0, 1.0, -1e-6), (2.0, 1.0)),
        row(beside(0.8, 0.6, 2.0, 1.0, 0.0), (2.0, 1.0)),
        row(beside(0.96, 0.28, 1.0, 0.02, 1e-5), (1.0, 0.02)),
        row(beside(0.96, 0.28, 1.0, 0.02, -1e-5), (1.0, 0.02)),
        row((2.0, 0.0), (2.0, 1.0)),
    ],
    # Far away, and at both ends of the supported magnitudes.
    "scales": [
        row((3e6, 4e6), (2.0, 1.0)),
        row((2.0**60, 2.0**59), (2.0**-60, 2.0**-59)),
        row((2.0**60, 0.0), (2.0, 1.0)),
        row((2.0**-60, 2.0**-60), (2.0**-59, 2.0**-60)),
        row((2.0**59, 2.0**58), (2.0**60, 2.0**59)),
        row((2.0**-60, 0.0), (2.0, 1.0)),
    ],
    # One zero radius: the distance to a segment.
    "segment": [
        row((1.0, 0.75), (2.0, 0.0)),
        row((5.0, 4.0), (2.0, 0.0)),
        row((3.0, 0.0), (2.0, 0.0)),
        row((6.0, 0.0), (1.0, 0.0)),
        row((1.0, 0.0), (2.0, 0.0)),
        row((0.0, -3.0), (0.0, 1.0)),
    ],
}

for name, cases in groups.items():
    print(f'    ("{name}", [')
    for case in cases:
        value = distance(*case)
        size = max(abs(D(v)) for v in case)
        assert abs(abs(value) - search(*case)) < size * D("1e-15"), (name, case)
        print(f"        [{', '.join(show(v) for v in (*case, float(value)))}],")
    print("    ]),")

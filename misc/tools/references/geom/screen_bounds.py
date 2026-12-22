"""Compute the reference bounds for geom::screen_bounds in double precision.

Run python3 misc/tools/references/geom/screen_bounds.py from the repository
root. It prints the `rects` and `depths` tables of
src/shaders/geom/screen_bounds.test.wesl.j2, then the largest margin that the
library documents for these cases, which the test's tolerance must exceed.
"""

import math
import struct


def f32(x):
    return struct.unpack("f", struct.pack("f", x))[0]


# The placements of the test: linear part (columns), translation, box low and
# high, sphere centre and radius.
TILT = [[0.5, 0.5, -0.25], [-0.25, 0.5, 0.5], [0.5, -0.25, 0.5]]
IDENTITY = [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
UNEVEN = [[-2 * x for x in TILT[0]], [0.5 * x for x in TILT[1]], TILT[2]]
PLACEMENTS = [
    (TILT, (0.25, -0.375, -8), (-1, -0.5, -2), (1, 0.5, 2), (0.5, 0.25, 0), 2),
    (TILT, (-6, 4, -15), (3, -1, -4), (6, 2, 3), (5, 1, -2), 3),
    (
        IDENTITY,
        (0, 0, 0),
        (f32(-0.3), f32(-0.2), -2),
        (f32(0.4), f32(0.1), -0.501953125),
        (0.25, -0.5, -1.501953125),
        1,
    ),
    (UNEVEN, (1, 1, -9), (-1, -2, -1.5), (1.5, 1, 1), (0.5, 1, -0.5), 1.5),
]

# The depth row (a, b) of each projection, for clip z of a * z + b.
PROJECTIONS = {
    "perspective": (-1.03125, -0.515625),
    "perspective_infinite": (-1, -0.5),
    "perspective_reversed": (0.03125, 0.515625),
    "perspective_infinite_reversed": (0, 0.5),
    "orthographic": (-0.0625, -0.03125),
    "orthographic_reversed": (0.0625, 1.03125),
}


def clip_rows(name, linear, translation):
    """Return the rows of clip_from_local."""
    a, b = PROJECTIONS[name]
    if name.startswith("orthographic"):
        clip = [[0.25, 0, 0, 0.125], [0, 0.5, 0, 0], [0, 0, a, b], [0, 0, 0, 1]]
    else:
        clip = [[0.75, 0, 0, 0], [0, 1.25, 0, 0], [0, 0, a, b], [0, 0, -1, 0]]
    view = [[linear[c][r] for c in range(3)] + [translation[r]] for r in range(3)]
    view.append([0, 0, 0, 1])
    return [[sum(row[j] * view[j][c] for j in range(4)) for c in range(4)] for row in clip]


def apply(row, point):
    return sum(row[i] * point[i] for i in range(3)) + row[3]


def magnitudes(rows, reach):
    return [sum(abs(row[i]) * reach[i] for i in range(3)) + abs(row[3]) for row in rows]


def box_bounds(rows, low, high):
    """Return the low and high ratios over the corners, and the largest margin."""
    corners = [[(high if i >> j & 1 else low)[j] for j in range(3)] for i in range(8)]
    size = magnitudes(rows, [max(abs(l), abs(h)) for l, h in zip(low, high)])
    ratios = [[apply(rows[k], c) / apply(rows[3], c) for k in range(3)] for c in corners]
    margin = 0
    for corner, ratio in zip(corners, ratios):
        w = apply(rows[3], corner)
        for k in range(3):
            clip = 2**-19 * (size[k] + abs(ratio[k]) * size[3]) / w
            margin = max(margin, total_margin(clip, ratio[k], k))
    lows = [min(r[k] for r in ratios) for k in range(3)]
    highs = [max(r[k] for r in ratios) for k in range(3)]
    return lows, highs, margin


def sphere_bounds(rows, centre, radius):
    """Return the ratios' documented low and high bounds, and the largest margin."""
    w = apply(rows[3], centre)
    linear_w = rows[3][:3]
    w_low = w - radius * math.hypot(*linear_w)
    size = magnitudes(rows, [abs(c) + radius for c in centre])
    lows, highs, margin = [], [], 0
    for k in range(3):
        ratio = apply(rows[k], centre) / w
        spread = radius * math.hypot(*(rows[k][i] - ratio * linear_w[i] for i in range(3))) / w_low
        lows.append(ratio - spread)
        highs.append(ratio + spread)
        clip = 2**-18 * (size[k] + (abs(ratio) + spread) * size[3]) / w_low
        margin = max(margin, total_margin(clip, abs(ratio) + spread, k))

        # The planes `x = t * w` that touch the sphere give the exact bounds,
        # which must lie inside these.
        xx = sum(rows[k][i] ** 2 for i in range(3))
        xw = sum(rows[k][i] * linear_w[i] for i in range(3))
        x = apply(rows[k], centre)
        a = w * w - radius**2 * sum(v * v for v in linear_w)
        b = x * w - radius**2 * xw
        root = math.sqrt(b * b - a * (x * x - radius**2 * xx))
        assert lows[-1] <= (b - root) / a + 1e-12 and (b + root) / a <= highs[-1] + 1e-12
    return lows, highs, margin


def total_margin(clip, ratio, axis):
    """Add the final margin on UV (axes 0 and 1) or depth (axis 2)."""
    if axis < 2:
        return 0.5 * clip + 2**-20 * (abs(ratio) + 1)
    return clip + 2**-19 * abs(ratio)


def screen(name, lows, highs):
    """Convert ratios to a rectangle in UV, with y down, and the nearest depth."""
    rect = (0.5 + 0.5 * lows[0], 0.5 - 0.5 * highs[1], 0.5 + 0.5 * highs[0], 0.5 - 0.5 * lows[1])
    return rect, highs[2] if name.endswith("reversed") else lows[2]


if __name__ == "__main__":
    largest = 0
    rects, depths = {}, {}
    for name in PROJECTIONS:
        for linear, translation, low, high, centre, radius in PLACEMENTS:
            rows = clip_rows(name, linear, translation)
            *box, box_margin = box_bounds(rows, low, high)
            *sphere, sphere_margin = sphere_bounds(rows, centre, radius)
            largest = max(largest, box_margin, sphere_margin)
            box_rect, box_depth = screen(name, *box)
            sphere_rect, sphere_depth = screen(name, *sphere)
            rects.setdefault(name.split("_")[0], []).append((box_rect, sphere_rect))
            depths.setdefault(name, []).append((box_depth, sphere_depth))
    for family, entries in rects.items():
        for index, (box, sphere) in enumerate(entries[:4]):
            print(family, index, "box", *("%.9g" % v for v in box), "sphere", *("%.9g" % v for v in sphere))
    for name, entries in depths.items():
        print(name, *("%.9g %.9g" % pair for pair in entries))
    print("largest margin %.3g, tolerance %.3g" % (largest, 2**-14))

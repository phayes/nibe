"""Expected values for geom/screen_barycentric.test.wesl.j2.

Works in view space with exact rationals: intersects the pixel's ray with the
triangle's plane and takes the weights from 3D triangle areas. Gradients are
central differences of those weights over 1e-9 of a pixel. Pixel positions are
in pixels with y down, and the camera looks down -z.
"""

import struct
from fractions import Fraction as F


def f32(value):
    return F(struct.unpack("f", struct.pack("f", float(value)))[0])


def sub(a, b):
    return tuple(p - q for p, q in zip(a, b))


def dot(a, b):
    return sum(p * q for p, q in zip(a, b))


def cross(a, b):
    return (
        a[1] * b[2] - a[2] * b[1],
        a[2] * b[0] - a[0] * b[2],
        a[0] * b[1] - a[1] * b[0],
    )


def weights(px, py, tri, scale, size):
    """Weights at a pixel position, with the view depth of the point it sees."""
    ray = ((2 * px / size[0] - 1) / scale[0], (1 - 2 * py / size[1]) / scale[1], F(-1))
    normal = cross(sub(tri[1], tri[0]), sub(tri[2], tri[0]))
    depth = dot(normal, tri[0]) / dot(normal, ray)
    hit = tuple(depth * r for r in ray)
    parts = [cross(sub(tri[(i + 1) % 3], hit), sub(tri[(i + 2) % 3], hit)) for i in range(3)]
    return [dot(normal, part) / dot(normal, normal) for part in parts], depth


def text(values):
    return "(" + ", ".join("%.9g" % float(v) for v in values) + ")"


def show(name, pixel, view, size=(8, 4), scale=(1, 2)):
    # Round the clip positions and UV to f32, then work from those exact values.
    clip = [(f32(scale[0] * F(x)), f32(scale[1] * F(y)), f32(-F(z))) for x, y, z in view]
    tri = [(x / scale[0], y / scale[1], -w) for x, y, w in clip]
    uv = [f32(F(p) / s) for p, s in zip(pixel, size)]
    px, py = (u * s for u, s in zip(uv, size))

    at = lambda dx, dy: weights(px + dx, py + dy, tri, scale, size)[0]
    centre, depth = weights(px, py, tri, scale, size)
    h = F(1, 10**9)
    ddx = [(p - q) / (2 * h) for p, q in zip(at(h, 0), at(-h, 0))]
    ddy = [(p - q) / (2 * h) for p, q in zip(at(0, h), at(0, -h))]

    print(f"{name}: uv {text(uv)}, visible depth {float(depth):.6g}")
    for corner in clip:
        print("  clip x, y, w     ", text(corner))
    print("  weights          ", text(centre))
    print("  ddx              ", text(ddx))
    print("  ddy              ", text(ddy))
    print("  next pixel - this", text(p - q for p, q in zip(at(1, 0), centre)))


def through(px, py, depth, size=(1920, 1080), scale=(1, 2)):
    """The view-space point at `depth` that projects to a pixel position."""
    x = (2 * F(str(px)) / size[0] - 1) / scale[0]
    y = (1 - 2 * F(str(py)) / size[1]) / scale[1]
    return (x * depth, y * depth, -depth)


floor = [(-4, -1, -6), (4, -1, -6)]
show("perspective", (4.5, 1.5), [(-2, -1, -2), (3, -1, -4), (0, 4, -8)])
show("corner behind eye", (4.5, 3.5), floor + [(0, -1, 2)])
show("outside triangle", (4.5, 2.5), floor + [(0, -1, 2)])
show("corner at zero w", (3.5, 3.5), floor + [(1, -1, 0)])
show("tilted behind eye", (5.5, 0.5), [(-1, 3, -3), (6, -1, -5), (-1, -2, 1)])
near = F(1, 1024)
show("near corner", (4.4, 1.798), [(0, near / 2, -near), (F(-7, 10), F(-3, 20), -1), (F(9, 10), F(1, 4), -1)])
show(
    "tiny distant",
    (1500.5, 200.5),
    [through(1500.44, 200.47, 1000), through(1500.55, 200.48, 1100), through(1500.51, 200.56, 1050)],
    size=(1920, 1080),
)
show(
    "huge",
    (700.5, 900.5),
    [(-60000, F(-7, 4), 40000), (50000, F(-7, 4), 30000), (3000, F(-7, 4), -90000)],
    size=(1920, 1080),
)

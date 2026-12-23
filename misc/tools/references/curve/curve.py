"""Expected values for the tests of curve::closest_point and curve::bezier_patch.

Independent of the shaders: roots come from mpmath at 50 digits, and surface
curvature from the first and second fundamental forms in exact rationals.
Run with `python3 -I curve.py`. Needs mpmath.
"""
from fractions import Fraction as Fr
from math import comb
from struct import pack, unpack
from mpmath import mp, mpf, polyroots, sqrt

mp.dps = 50


def f32(x):
    """The `f32` nearest to `x`."""
    return unpack("<f", pack("<f", x))[0]


def power_basis(points):
    """Power-basis coefficients, lowest degree first, of a Bezier curve."""
    n = len(points) - 1
    return [
        [sum(Fr(comb(n, k) * comb(k, i) * (-1) ** (k - i)) * points[i][a] for i in range(k + 1)) for a in range(len(points[0]))]
        for k in range(n + 1)
    ]


def value(coefs, t):
    return sum(mpf(c.numerator) / c.denominator * t**k for k, c in enumerate(coefs))


def closest(points, p):
    """All stationary points and ends as (distance, t, point), nearest first."""
    points = [[Fr(x) for x in q] for q in points]
    p = [Fr(x) for x in p]
    curve = power_basis(points)
    # The squared distance as a polynomial in t.
    squared = [Fr(0)] * (2 * len(curve) - 1)
    for a in range(len(p)):
        c = [curve[k][a] - (p[a] if k == 0 else 0) for k in range(len(curve))]
        for i, x in enumerate(c):
            for j, y in enumerate(c):
                squared[i + j] += x * y
    slope = [k * c for k, c in enumerate(squared)][1:]
    while slope and slope[-1] == 0:
        slope.pop()
    ts = [mpf(0), mpf(1)]
    if len(slope) > 1:
        roots = polyroots([mpf(c.numerator) / c.denominator for c in reversed(slope)], maxsteps=500, extraprec=400)
        ts += [r.real for r in roots if abs(r.imag) < mpf(10) ** -15 and 0 <= r.real <= 1]
    found = []
    for t in ts:
        point = [value([curve[k][a] for k in range(len(curve))], t) for a in range(len(p))]
        found.append((sqrt(abs(value(squared, t))), t, point))
    return sorted(found, key=lambda f: f[0])


def patch_curvature(grid, u, v):
    """Mean and Gaussian curvature of a bicubic patch with the normal du x dv."""
    def basis(t, order):
        b = [[1, -3, 3, -1], [0, 3, -6, 3], [0, 0, 3, -3], [0, 0, 0, 1]]
        for _ in range(order):
            b = [[(k + 1) * row[k + 1] if k + 1 < len(row) else 0 for k in range(len(row))] for row in b]
        return [sum(c * t**k for k, c in enumerate(row)) for row in b]

    def partial(i, j):
        bu, bv = basis(Fr(u), i), basis(Fr(v), j)
        return [sum(bv[r] * bu[c] * Fr(grid[r][c][a]) for r in range(4) for c in range(4)) for a in range(3)]

    dot = lambda a, b: sum(x * y for x, y in zip(a, b))
    du, dv = partial(1, 0), partial(0, 1)
    normal = [du[1] * dv[2] - du[2] * dv[1], du[2] * dv[0] - du[0] * dv[2], du[0] * dv[1] - du[1] * dv[0]]
    e, f, g = dot(du, du), dot(du, dv), dot(dv, dv)
    l, m, n = dot(normal, partial(2, 0)), dot(normal, partial(1, 1)), dot(normal, partial(0, 2))
    w = e * g - f * f
    mean = (e * n - 2 * f * m + g * l) / (2 * w)
    gauss = (l * n - m * m) / (w * w)
    return float(mpf(mean.numerator) / mean.denominator / sqrt(mpf(w.numerator) / w.denominator)), float(gauss)


CLOSEST = {
    # Two minima about 7% apart in distance, on either side of a parabola's axis.
    "quadratic two minima": ([(-2, 4), (0, -4), (2, 4)], ("0.0625", 3)),
    "quadratic far side": ([(-2, 4), (0, -4), (2, 4)], ("-0.0625", 3)),
    "quadratic 3d": ([(1, 0, 2), (3, 5, -1), (-2, 1, 4)], (1, 2, 1)),
    "quadratic 4d": ([(1, 0, 2, 1), (3, 5, -1, 0), (-2, 1, 4, 2)], (1, 2, 1, 1)),
    # Five stationary points: three minima and two maxima.
    "cubic three minima": ([(0, 0), (4, 3), (-3, 3), (1, 0)], ("0.4375", "1.5")),
    "cubic s shape": ([(0, 0), (6, 1), (-5, 2), (1, 3)], ("0.4375", "1.5")),
    "cubic 3d": ([(1, 0, 2), (3, 5, -1), (-2, 1, 4), (0, -3, 1)], (1, 1, 1)),
    "cubic 4d": ([(1, 0, 2, 1), (3, 5, -1, 0), (-2, 1, 4, 2), (0, -3, 1, 1)], (1, 1, 1, 1)),
    # A cusp at t = 1/2, the point (1/2, 3/4).
    "cubic near cusp": ([(0, 0), (1, 1), (0, 1), (1, 0)], ("0.5", "0.875")),
    # Points near a sharp bend, and near a strongly curved part of the curve.
    "quadratic sharp bend": ([(0, -4), (1, 2), (1, -1)], (1, -3)),
    "cubic beside bend": ([(3, 3), (4, 4), (-2, 3), (-4, 2)], (-1, 3)),
    # y = x^3 scaled by 15, then turned by the angle of the 3-4-5 triangle. `p` is
    # 5/2 along the normal at t = 1/2.
    "cubic power": ([(0, 0), (5, 0), (10, 0), (15, 15)], (6, "3.875")),
    "cubic power rotated": ([(0, 0), (3, 4), (6, 8), (-3, 21)], ("0.5", "7.125")),
    # The first two control points are 2^-20 apart.
    "cubic nearly coincident": ([(0, 0), (Fr(1, 2**20), 0), (4, 0), (4, 0)], (2, 3)),
    # Collinear points on a curve that overshoots and doubles back.
    "cubic collinear": ([(0, 0), (3, 3), (-2, -2), (1, 1)], (2, 0)),
    # Hairpins that turn almost at `p`. Expanding the polynomial for the slope of
    # the squared distance loses the small distance here.
    "quadratic hairpin": (
        [[f32(x) for x in q] for q in ((0.103620529, 0.876929283), (0.757304072, 0.329093575), (0.0456866398, 0.91844672))],
        [f32(x) for x in (0.416579872, 0.613011897)],
    ),
    "cubic hairpin": (
        [[f32(x) for x in q] for q in ((0.961334825, 0.742880702), (1.61873841, 0.0164834261), (0.901204765, 0.588612795), (1.62723398, 0.143199325))],
        [f32(x) for x in (1.26720715, 0.337450087)],
    ),
    "cubic diagonal hairpin": (
        [[f32(x) for x in q] for q in ((1.25, -1), (6.3269134, -6.0769134), (0.39213657, -0.14213657), (7.3297334, -7.0797334))],
        [f32(x) for x in (3.5907056, -3.3407056)],
    ),
    "cubic vertical hairpin": ([("1.5", "-0.5"), ("1.5", "0.5"), ("1.5", "-0.5"), ("1.5", "0.5")], [f32(x) for x in (1.5, 6.2343071e-7)]),
}

HEIGHT_FIELD = [
    [(0, 0, 1), (1, 0, 5), (2, 0, -3), (3, 0, 2)],
    [(0, 1, 0), (1, 1, 2), (2, 1, 4), (3, 1, 6)],
    [(0, 2, 3), (1, 2, -1), (2, 2, 0), (3, 2, 8)],
    [(0, 3, 2), (1, 3, 2), (2, 3, 2), (3, 3, 2)],
]
SKEWED = [[(x + y + (1 if (i, j) == (1, 2) else 0), 2 * y - (i * j) % 3, z) for i, (x, y, z) in enumerate(row)] for j, row in enumerate(HEIGHT_FIELD)]

# At (0, 0) the partial derivatives are 0.8 degrees apart.
NEARLY_PARALLEL = [
    [(0, 0, 0), (1, 0, Fr(1, 2)), (2, 1, -1), (3, 0, 2)],
    [(1, Fr(1, 64), Fr(1, 2)), (2, 1, 1), (3, 1, 0), (4, 1, 2)],
    [(2, 1, 3), (3, 2, 0), (4, 2, 1), (5, 2, 0)],
    [(3, 1, 1), (4, 2, 1), (5, 3, 2), (6, 3, 1)],
]

if __name__ == "__main__":
    for name, (points, p) in CLOSEST.items():
        print(name, points, p)
        for distance, t, point in closest(points, p):
            print("   distance %s  t %s  point %s" % (mp.nstr(distance, 12), mp.nstr(t, 12), [mp.nstr(x, 12) for x in point]))
    print("skewed", SKEWED)
    for name, grid in (("height field", HEIGHT_FIELD), ("skewed", SKEWED)):
        for u, v in (("1/4", "1/2"), ("1/2", "1/4"), (0, 0), (1, "3/4")):
            print(name, u, v, patch_curvature(grid, Fr(u), Fr(v)))
    print("nearly parallel", patch_curvature(NEARLY_PARALLEL, 0, 0))

"""Derives the case tables of `geom::marching` from the geometry of a cell.

Corner c sits at (c & 1, c >> 1 & 1, c >> 2 & 1). Bit c of a case is set when
corner c is inside. Edges run from their low to their high corner and are
grouped by axis: edge = axis * 2**(dim - 1) + the other two offsets, lower
axis in the lower bit.

1. On each face, cut every inside corner off from its outside neighbours.
   Two inside corners on a diagonal give two separate cuts. The rule reads
   only the four corners of the face, so both cells at a face agree.
2. Direct each cut so that the inside is on its right seen from outside the
   cube. Every crossed edge is on two faces: it ends the cut on one and
   starts the cut on the other. Following the cuts gives closed loops.
3. Try every triangulation of each loop, with crossings at edge midpoints,
   and keep the best by, in order:
   - fewest diagonals lying in a face of the cube, where the neighbouring
     cell could use the same diagonal;
   - fewest triangles facing against an inside-to-outside edge they touch;
   - largest smallest squared sine of a corner angle;
   - lowest edge numbers.

Prints the packed WESL constants. Needs only the Python standard library.
"""

from fractions import Fraction
from itertools import product


def corner(c):
    return tuple(c >> a & 1 for a in range(3))


def edge_index(a, b, dim):
    low, high = min(a, b), max(a, b)
    axis = {1: 0, 2: 1, 4: 2}[high - low]
    rest = [low >> k & 1 for k in range(dim) if k != axis]
    return axis * 2 ** (dim - 1) + sum(bit << k for k, bit in enumerate(rest))


EDGES = {}
for low, axis in product(range(8), range(3)):
    if not low >> axis & 1:
        EDGES[edge_index(low, low | 1 << axis, 3)] = (low, low | 1 << axis)


def sub(a, b):
    return tuple(x - y for x, y in zip(a, b))


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def dot(a, b):
    return sum(x * y for x, y in zip(a, b))


# Doubled midpoint of each edge, so all coordinates are integers.
MID = {e: tuple(x + y for x, y in zip(corner(a), corner(b))) for e, (a, b) in EDGES.items()}


def face_cycles():
    """Corners of each face, counterclockwise seen from outside the cube."""
    for axis, side in product(range(3), range(2)):
        u, v = 1 << (axis + 1) % 3, 1 << (axis + 2) % 3
        base = side << axis
        cycle = [base, base | u, base | u | v, base | v]
        yield cycle if side else cycle[::-1]


def cuts(cycle, case, dim):
    """Directed cuts with the inside on the right, for a counterclockwise cycle.

    Each run of inside corners is entered over one crossed edge and left over
    another. The inside is on the right going from the entry to the exit.
    """
    inside = [case >> c & 1 for c in cycle]
    out = []
    for i in range(4):
        if inside[i] and not inside[i - 1]:
            j = i
            while inside[(j + 1) % 4]:
                j += 1
            entry = edge_index(cycle[i - 1], cycle[i], dim)
            leave = edge_index(cycle[j % 4], cycle[(j + 1) % 4], dim)
            out.append((entry, leave))
    return out


def loops(case):
    follow = {}
    for cycle in face_cycles():
        for start, end in cuts(cycle, case, 3):
            assert start not in follow
            follow[start] = end
    assert set(follow) == set(follow.values())
    found = []
    while follow:
        loop = [min(follow)]
        while (following := follow.pop(loop[-1])) != loop[0]:
            loop.append(following)
        found.append(loop)
    return found


def triangulations(loop):
    if len(loop) < 3:
        yield []
        return
    for k in range(1, len(loop) - 1):
        for left in triangulations(loop[: k + 1]):
            for right in triangulations(loop[k:]):
                yield [(loop[0], loop[k], loop[-1])] + left + right


def share_face(e, f):
    corners = [corner(c) for c in EDGES[e] + EDGES[f]]
    return any(len({c[a] for c in corners}) == 1 for a in range(3))


def score(loop, triangles, case):
    sides = {frozenset((loop[i - 1], loop[i])) for i in range(len(loop))}
    diagonals = {frozenset(p) for t in triangles for p in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0]))} - sides
    flat = sum(share_face(*d) for d in diagonals)
    against, quality = 0, Fraction(1)
    for t in triangles:
        p = [MID[e] for e in t]
        normal = cross(sub(p[1], p[0]), sub(p[2], p[0]))
        for e in t:
            low, high = EDGES[e]
            outward = sub(corner(high), corner(low))
            facing = dot(normal, outward) * (1 if case >> low & 1 else -1)
            against += facing < 0
        for k in range(3):
            a, b = sub(p[k - 2], p[k]), sub(p[k - 1], p[k])
            quality = min(quality, Fraction(dot(normal, normal), dot(a, a) * dot(b, b)))
    return flat, against, -quality


def rotate(t):
    k = t.index(min(t))
    return t[k:] + t[:k]


def triangles_of(case):
    result, flat, against = [], 0, 0
    for loop in loops(case):
        options = [sorted(map(rotate, t)) for t in triangulations(loop)]
        best = min(options, key=lambda t: (score(loop, t, case), t))
        s = score(loop, best, case)
        flat, against = flat + s[0], against + s[1]
        result += best
    return result, flat, against


def main():
    # Squares: the cycle is counterclockwise seen from +z, so reversing each
    # cut puts the inside on the left.
    words = [0] * 4
    counts = 0
    for case in range(16):
        segments = sorted((b, a) for a, b in cuts([0, 1, 3, 2], case, 2))
        counts |= len(segments) << 2 * case
        for k, (a, b) in enumerate(segments):
            words[case >> 2] |= (a | b << 2) << 8 * (case & 3) + 4 * k
    print(f"const segment_counts = 0x{counts:08x}u;")
    print("const segment_edges = vec4u(" + ", ".join(f"0x{w:08x}u" for w in words) + ");")

    rows, most, flat, against = [], 0, 0, 0
    for case in range(256):
        triangles, f, g = triangles_of(case)
        most, flat, against = max(most, len(triangles)), flat + f, against + g
        packed = len(triangles) << 60
        for k, e in enumerate(e for t in triangles for e in t):
            packed |= e << 4 * k
        rows.append(f"vec2u(0x{packed & 0xffffffff:08x}u, 0x{packed >> 32:08x}u)")
    assert most <= 5
    print("const triangle_table = array<vec2u, 256>(")
    for i in range(0, 256, 4):
        print("    " + ", ".join(rows[i : i + 4]) + ",")
    print(");")
    print(f"// most triangles {most}, diagonals in a face {flat}, facing against an edge {against}")


if __name__ == "__main__":
    main()

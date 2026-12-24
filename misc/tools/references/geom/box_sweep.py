"""Expected values for geom/box_sweep.test.wesl.j2.

Works in exact rationals. Contact between two boxes can only begin or end when
two of their faces line up, so the script lists every such time and tests at
each one whether the boxes overlap there, by comparing corners. It never
intersects per-axis time ranges, which is how the shader finds the answer.

Prints the rows of the `sweeps` and `bounds` tables for each dimension.
"""

import random
import struct
from fractions import Fraction as F


def f32(value):
    """The `f32` nearest to `value`."""
    return F(struct.unpack("f", struct.pack("f", float(value)))[0])


def step(value, direction):
    """The next `f32` above or below a normal `f32`."""
    bits = struct.unpack("I", struct.pack("f", float(value)))[0]
    away = (value > 0) == (direction > 0)
    return F(struct.unpack("f", struct.pack("I", bits + (1 if away else -1)))[0])


def round_down(value):
    """The largest `f32` at most `value`."""
    near = f32(value)
    return near if near <= value else step(near, -1)


def round_up(value):
    """The smallest `f32` at least `value`."""
    return -round_down(-value)


def overlap(a, motion, b, t):
    """Whether box `a`, moved by `t * motion`, shares a point with box `b`."""
    return all(
        al + t * m <= bh and bl <= ah + t * m
        for al, ah, m, bl, bh in zip(*a, motion, *b)
    )


def sweep(a, motion, b):
    """The exact first contact time and the possible sides, or None on a miss."""
    if any(low > high for box in (a, b) for low, high in zip(*box)):
        return None

    # Every time at which two faces line up.
    events = {F(0)}
    for al, ah, m, bl, bh in zip(*a, motion, *b):
        if m != 0:
            events |= {(face - own) / m for face in (bl, bh) for own in (al, ah)}

    # Contact begins at one of them. Nothing changes between two neighbouring
    # events, so the middle of the gap before contact shows which axes were
    # still apart.
    times = sorted(events)
    for t in times:
        if 0 <= t <= 1 and overlap(a, motion, b, t):
            index = times.index(t)
            before = (times[index - 1] + t) / 2 if index else t - 1
            sides = []
            for al, ah, m, bl, bh in zip(*a, motion, *b):
                sides.append(-1 if ah + before * m < bl else 1 if al + before * m > bh else 0)
            return t, sides
    return None


def clear_margin(a, motion, b):
    """Whether the answer survives changes to every time by one part in 2^15."""
    exact = sweep(a, motion, b)
    grown, shrunk = [
        sweep(
            ([x - d for x, d in zip(a[0], pad)], [x + d for x, d in zip(a[1], pad)]), motion, b
        )
        for sign in (1, -1)
        for pad in [[sign * abs(m) / 2**15 for m in motion]]
    ]
    if exact is None:
        return grown is None
    return shrunk is not None and grown is not None and shrunk[1] == exact[1] == grown[1]


def random_sweeps(rng, lanes, hits, misses):
    """Boxes at uneven coordinates whose answer doesn't depend on rounding."""
    rows = []
    wanted = {True: hits, False: misses}
    while sum(wanted.values()):
        scale = 2.0 ** rng.randint(-20, 20)
        a_low = [f32(rng.uniform(-4, 4) * scale) for _ in range(lanes)]
        a_high = [f32(low + F(rng.uniform(0.1, 2) * scale)) for low in a_low]
        motion = [f32(rng.uniform(-8, 8) * scale) for _ in range(lanes)]
        b_low = [f32(rng.uniform(-6, 6) * scale) for _ in range(lanes)]
        b_high = [f32(low + F(rng.uniform(0.1, 4) * scale)) for low in b_low]
        case = ((a_low, a_high), motion, (b_low, b_high))
        result = sweep(*case)
        if (result and result[0] == 0) or not wanted[bool(result)] or not clear_margin(*case):
            continue
        wanted[bool(result)] -= 1
        rows.append(case)
    return rows


def end_contacts(rng, lanes, count):
    """Boxes that first touch at exactly t = 1, along each axis in turn."""
    rows = []
    for index in range(count):
        axis = index % lanes
        sign = rng.choice((-1, 1))
        face = F(rng.randint(1, 2**22), 2**10)
        travel = F(rng.randint(1, 2**22), 2**10)
        a = [[F(-1)] * lanes, [F(1)] * lanes]
        b = [[F(-3)] * lanes, [F(3)] * lanes]
        motion = [F(1, 2)] * lanes
        a[0][axis], a[1][axis] = face - 8192, face
        b[0][axis], b[1][axis] = face + travel, face + travel + 8192
        motion[axis] = travel
        if sign < 0:
            for box in (a, b):
                box[0][axis], box[1][axis] = -box[1][axis], -box[0][axis]
            motion[axis] = -travel
        rows.append(((a[0], a[1]), motion, (b[0], b[1])))
    return rows


def extreme_sweeps(lanes):
    """The ends of the supported range: a tiny gap crossed fast, and slowly."""
    tiny, huge = F(1, 2**60), F(2**60)
    one = [F(1)] * lanes
    rows = []
    for gap, speed in ((tiny, huge), (tiny, tiny), (huge, huge)):
        # The moving box is flat along x, so no difference exceeds 2^60.
        a = ([F(0)] + [-x for x in one[1:]], [F(0)] + one[1:])
        b = ([gap] + [-x for x in one[1:]], [huge] + one[1:])
        rows.append((a, [speed] + [F(0)] * (lanes - 1), b))
    return rows


def zero_bounds(lanes):
    """Paths whose moving side ends at exactly zero, from each direction."""
    one, two = [F(1)] * lanes, [F(2)] * lanes
    minus_one, minus_two = [F(-1)] * lanes, [F(-2)] * lanes
    return [(one, two, minus_one), (minus_two, minus_one, one)]


def random_bounds(rng, lanes, count):
    """Boxes and motions of mixed sizes, including zero motion on some axes."""
    rows = []
    for _ in range(count):
        low = [f32(rng.uniform(-1, 1) * 2.0 ** rng.randint(-12, 12)) for _ in range(lanes)]
        high = [f32(x + F(rng.uniform(0, 1) * 2.0 ** rng.randint(-12, 12))) for x in low]
        motion = [f32(rng.uniform(-1, 1) * 2.0 ** rng.randint(-12, 12)) for _ in range(lanes)]
        if rng.random() < 0.3:
            motion[rng.randrange(lanes)] = F(0)
        rows.append((low, high, motion))
    return rows


def vec(values):
    """A WESL vector literal; nine digits identify every `f32`."""
    parts = []
    for value in values:
        assert value == f32(value)
        text = "%.9g" % float(value)
        assert f32(float(text)) == value
        parts.append(text if any(c in text for c in ".e") else text + ".0")
    return f"vec{len(parts)}f({', '.join(parts)})"


def print_sweep(case):
    """A row: moving box, motion, still box, earliest and latest `t`, sides."""
    a, motion, b = case
    result = sweep(*case)
    if result is None:
        window, sides = "vec2f(1.0, 1.0)", [0] * len(motion)
    else:
        t, sides = result
        earliest = round_up(t * (1 - F(1, 2**19)))
        window = vec([earliest, round_down(t)])
    row = [vec(a[0]), vec(a[1]), vec(motion), vec(b[0]), vec(b[1]), window]
    row.append(vec([F(side) for side in sides]))
    hit = "true" if result else "false"
    print("    [" + ", ".join(f'"{item}"' for item in row + [hit]) + "],")


def print_bounds(case):
    """A row: box, motion, then the tightest `f32` bounds of the exact path."""
    low, high, motion = case
    exact_low = [round_down(x + min(m, 0)) for x, m in zip(low, motion)]
    exact_high = [round_up(x + max(m, 0)) for x, m in zip(high, motion)]
    row = [vec(v) for v in (low, high, motion, exact_low, exact_high)]
    print("    [" + ", ".join(f'"{item}"' for item in row) + "],")


def main():
    for lanes in (2, 3):
        rng = random.Random(lanes)
        print(f"sweeps {lanes}d")
        rows = random_sweeps(rng, lanes, 14, 6) + end_contacts(rng, lanes, 9)
        for case in rows + extreme_sweeps(lanes):
            print_sweep(case)
        print(f"bounds {lanes}d")
        for case in random_bounds(rng, lanes, 16) + zero_bounds(lanes):
            print_bounds(case)


if __name__ == "__main__":
    main()

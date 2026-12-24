"""Measures geom::box_fit on the GPU: how tight its boxes are, and whether they
really hold every point.

Writes a Niffer project that fits a box to many point sets, then reads the
fitted boxes back from Niffer's output and checks them:

- Tightness: the box's measure (volume, surface area, area or perimeter), without
  its padding, divided by that of the best box known.
  - In 2D, every hull edge is tried in float64, which is exact up to rounding.
  - In 3D, every pair of hull edges is tried in float64, since the best box has
    two neighbouring sides that each touch an edge. O'Rourke proved that for the
    volume. It holds for the surface area too: with one box axis fixed, both
    measures are concave in the angle between edge contacts, so a side parallel to
    each axis touches an edge. The angles are sampled, then the best 300 minima
    are refined, so this is a careful search and not a proof.
  - Large sets are compared with the box along the shape's own axes instead.
- Containment: every point is mapped into the box with the exact inverse of
  `linear`, in rational arithmetic. `slack` is the smallest distance from a point
  to the outside of the padded box, in units of the padding: 1 means the point
  touches the unpadded box, and a negative value means a point is outside. It is
  also listed by which box axis is longest, since each column of `linear` has its
  own rounding error.
- The axis-aligned box: the largest ratio of the fitted box to it.

Each seed draws, for every shape, one set at the origin, one moved by up to 100
times its size, one scaled by 2^-40 and one by 2^40. All are turned at random
except the `needle x`, `y` and `z` sets. One more copy of each shape is moved by
up to 2^20 times its size, for containment only. The table in the documentation
of geom::box_fit combines seeds 1, 2 and 3, with `--passes 2` and `--passes 3`.

Usage, with a new or empty output directory, from the repository root:

    python3 misc/tools/references/geom/box_fit_sweep.py DIRECTORY --seed 1
    niffer test --config DIRECTORY --sizes 1 > DIRECTORY/output.txt
    python3 misc/tools/references/geom/box_fit_sweep.py DIRECTORY --read

Every test fails on purpose, to make Niffer print the results. `--passes` sets
how many times the points are used to choose the orientation; the default is 3.
Pass `--workgroup PATH` if the shaders of the workgroup library are not in
../workgroup/shaders beside the repository.

To print the best box's measure and extents for a few 2D or 3D points instead:

    python3 misc/tools/references/geom/box_fit_sweep.py --extents="7,0 6,1 0,8"

Needs NumPy and SciPy.
"""
import argparse
import collections
import itertools
import json
import re
from fractions import Fraction
from pathlib import Path

import numpy as np
from scipy.spatial import ConvexHull

REPOSITORY = Path(__file__).resolve().parents[4]
GOALS = {3: ("volume", "surface_area"), 2: ("area", "perimeter")}
WORDS = {3: 18, 2: 10}
LARGE = 4096


def measure(extents, goal):
    """The measure of boxes with the given extents along the last axis."""
    if goal in ("volume", "area"):
        return extents.prod(-1)
    if goal == "perimeter":
        return 2 * extents.sum(-1)
    return 2 * (extents * np.roll(extents, 1, -1)).sum(-1)


def rotation(rng, dims):
    if dims == 2:
        angle = rng.uniform(0, 2 * np.pi)
        return np.array([[np.cos(angle), -np.sin(angle)], [np.sin(angle), np.cos(angle)]])
    q, r = np.linalg.qr(rng.normal(size=(3, 3)))
    q = q * np.sign(np.diag(r))
    return q * np.linalg.det(q)


def on_sphere(rng, count):
    points = rng.normal(size=(count, 3))
    return points / np.linalg.norm(points, axis=1)[:, None]


def shapes_3d(rng):
    corners = np.array(list(itertools.product([-1, 1], repeat=3)), float)
    angles = np.arange(12) * np.pi / 6
    sphere = on_sphere(rng, 30)
    ring = np.stack([np.cos(angles), np.sin(angles), 0 * angles], 1)
    bend = np.linspace(0, 1.5, 9)
    arc = np.stack([4 * np.cos(bend), 4 * np.sin(bend), 0 * bend], 1)
    up = np.array([0, 0, 1])
    return {
        "box": corners * rng.uniform(0.05, 1, 3),
        "filled box": np.vstack([rng.uniform(-1, 1, (20, 3)), corners]) * rng.uniform(0.05, 1, 3),
        "8 points": rng.normal(size=(8, 3)),
        "40 points": rng.normal(size=(40, 3)),
        "sphere": sphere,
        "ellipsoid": sphere * [1, 0.5, 0.2],
        "points in a box": rng.uniform(-1, 1, (40, 3)) * [1, 0.6, 0.3],
        "regular tetrahedron": np.array([[1, 1, 1], [1, -1, -1], [-1, 1, -1], [-1, -1, 1.0]]),
        "tetrahedron": rng.normal(size=(4, 3)),
        "thin tetrahedron": np.array([[-1, -0.1, 0], [-1, 0.1, 0], [1, 0, -0.1], [1, 0, 0.1]]),
        "cylinder": np.vstack([0.6 * ring - 1.5 * up, 0.6 * ring + 1.5 * up]),
        "wedge": np.array([[0, 0, 0], [1, 0, 0], [0, 0.6, 0], [0, 0, 2], [1, 0, 2], [0, 0.6, 2]]),
        "nearly flat": rng.normal(size=(30, 3)) * [1, 0.4, 1e-3],
        "needle": rng.normal(size=(20, 3)) * [1, 0.03, 0.01],
        "needle x": rng.normal(size=(20, 3)) * [1, 0.03, 0.01],
        "needle y": rng.normal(size=(20, 3)) * [0.01, 1, 0.03],
        "needle z": rng.normal(size=(20, 3)) * [0.03, 0.01, 1],
        "arc": np.vstack([k * arc + h * up for k in (1, 1.1) for h in (0, 0.7)]),
    }


def shapes_2d(rng):
    corners = np.array([[-1, -1], [1, -1], [1, 1], [-1, 1]], float)
    angles = np.sort(rng.uniform(0, 2 * np.pi, 40))
    circle = np.stack([np.cos(angles), np.sin(angles)], 1)
    return {
        "rectangle": corners * rng.uniform(0.02, 1, 2),
        "filled rectangle": np.vstack([rng.uniform(-1, 1, (20, 2)), corners]) * rng.uniform(0.02, 1, 2),
        "triangle": rng.normal(size=(3, 2)),
        "40 points": rng.normal(size=(40, 2)),
        "circle": circle,
        "ellipse": circle * [1, 0.2],
        "points in a rectangle": rng.uniform(-1, 1, (40, 2)) * [1, 0.4],
        "nearly straight": rng.normal(size=(30, 2)) * [1, 1e-3],
    }


def shapes_large(rng):
    """Dense clouds and surfaces of LARGE points, each along its own axes."""
    u, v = rng.uniform(0, 2 * np.pi, (2, LARGE))
    steps = np.linspace(0, 2 * np.pi, 64, endpoint=False)
    around, along = (g.ravel() for g in np.meshgrid(steps, np.linspace(-1, 1, 64)))
    sphere = on_sphere(rng, LARGE)
    bumps = 1 + 0.15 * np.sin(5 * sphere[:, :1]) * np.cos(4 * sphere[:, 1:2])
    ring = 1 + 0.3 * np.cos(v)
    return {
        "dense ellipsoid": sphere * [1, 0.6, 0.3],
        "torus": np.stack([ring * np.cos(u), ring * np.sin(u), 0.3 * np.sin(v)], 1),
        "64-sided cylinder": np.stack([0.4 * np.cos(around), 0.4 * np.sin(around), along], 1),
        "bumpy surface": sphere * bumps * [1, 0.5, 0.4],
        "solid box": rng.uniform(-1, 1, (LARGE, 3)) * [1, 0.7, 0.2],
        "long cloud": rng.normal(size=(LARGE, 3)) * [1, 0.05, 0.02],
    }


def best_2d(points, goal):
    hull = points[ConvexHull(points).vertices]
    sides = np.roll(hull, -1, 0) - hull
    sides /= np.linalg.norm(sides, axis=1)[:, None]
    across = np.stack([-sides[:, 1], sides[:, 0]], 1)
    extents = np.stack([np.ptp(hull @ sides.T, axis=0), np.ptp(hull @ across.T, axis=0)], -1)
    return extents[measure(extents, goal).argmin()]


def best_3d(points, goal, samples=48):
    """Extents of the smallest box with one side touching hull edge `i` and a
    neighbouring side touching edge `j`, over all pairs and all angles of the first
    side."""
    points = points - points.mean(0)
    hull = ConvexHull(points)
    corners = points[hull.vertices]
    pairs = {tuple(sorted(pair)) for face in hull.simplices for pair in itertools.combinations(face, 2)}
    edges = np.array([points[b] - points[a] for a, b in pairs])
    edges /= np.linalg.norm(edges, axis=1)[:, None]
    normals = hull.equations[:, :3]

    def plane(edge):
        a = np.cross(edge, np.eye(3)[np.abs(edge).argmin()])
        a /= np.linalg.norm(a)
        return a, np.cross(edge, a)

    def evaluate(basis, second, angle):
        n1 = np.cos(angle)[..., None] * basis[0] + np.sin(angle)[..., None] * basis[1]
        n2 = np.cross(n1, second)
        size = np.linalg.norm(n2, axis=-1, keepdims=True)
        n2 = n2 / np.maximum(size, 1e-30)
        extents = np.stack([np.ptp(n @ corners.T, axis=-1) for n in (n1, n2, np.cross(n1, n2))], -1)
        return np.where(size[..., 0] < 1e-9, np.inf, measure(extents, goal)), extents

    # Sample the angles evenly, and densely near the hull's faces, where a thin
    # shape has narrow minima.
    even = np.arange(samples) * np.pi / samples
    offsets = np.array([0, 1e-4, 1e-3, 5e-3, 0.02])
    offsets = np.concatenate([offsets, -offsets[1:]])
    candidates = []
    for edge in edges:
        basis = plane(edge)
        faces = normals[np.abs(normals @ edge) < 1e-7]
        near = (np.arctan2(faces @ basis[1], faces @ basis[0])[:, None] + offsets).ravel() % np.pi
        angles = np.unique(np.concatenate([even, near]))
        values, _ = evaluate(basis, edges[:, None, :], np.broadcast_to(angles, (len(edges), len(angles))))
        minimum = (values <= np.roll(values, 1, 1)) & (values <= np.roll(values, -1, 1))
        before = np.roll(angles, 1) - np.pi * (np.arange(len(angles)) == 0)
        after = np.roll(angles, -1) + np.pi * (np.arange(len(angles)) == len(angles) - 1)
        for j, k in zip(*np.nonzero(minimum)):
            candidates.append((values[j, k], basis, edges[j], before[k], after[k]))

    # Refine the most promising minima.
    candidates.sort(key=lambda candidate: candidate[0])
    best_value, best_extents = np.inf, None
    for _, basis, second, low, high in candidates[:300]:
        for _ in range(9):
            angles = np.linspace(low, high, 17)
            values, extents = evaluate(basis, second[None, :], angles)
            k = values.argmin()
            if values[k] < best_value:
                best_value, best_extents = values[k], extents[k]
            low, high = angles[max(k - 1, 0)], angles[min(k + 1, 16)]
    return best_extents


def best(points, goal):
    """Extents of the best box, in ascending order."""
    points = np.float64(points) - np.float64(points[0])
    size = np.abs(points).max()
    return np.sort((best_2d if points.shape[1] == 2 else best_3d)(points / size, goal)) * size


def make_cases(dims, seed):
    """Names, f32 points and best measures. Sets for containment only have no best
    measure."""
    rng = np.random.default_rng([seed, dims])
    cases = []
    for copy in range(5):
        for name, points in (shapes_3d if dims == 3 else shapes_2d)(rng).items():
            if name[:-1] != "needle ":
                points = points @ rotation(rng, dims).T
            move = rng.uniform(-1, 1, dims) * [0, 100, 1, 1, 2**20][copy]
            points = np.float32((points + move) * [1, 1, 2.0**-40, 2.0**40, 1][copy])
            if copy == 4:
                cases.append(("far away", points, [None, None]))
            else:
                cases.append((name, points, [float(measure(best(points, goal), goal)) for goal in GOALS[dims]]))
    return cases


def make_large_cases(seed):
    rng = np.random.default_rng([seed, LARGE])
    cases = []
    for name, points in shapes_large(rng).items():
        optima = [float(measure(np.ptp(points, axis=0), goal)) for goal in GOALS[3]]
        cases.append((name, np.float32(points @ rotation(rng, 3).T + rng.uniform(-9, 9, 3)), optima))
    return cases


SHADER = """
import nibe_gpu::geom::box::{box_empty_DIMSd_f32, box_expand_DIMSd_f32};
import nibe_gpu::geom::box_fit::{BoxFrame_DIMSd, box_frame_identity_DIMSd, box_frame_local_DIMSd, box_frame_pad_DIMSd, extreme_points_init_DIMSd, extreme_points_push_DIMSd, min_FIRST_frame, min_SECOND_frame};

@group(1) @binding(0) var<storage, read> records: array<u32>;
@group(1) @binding(1) var<storage, read_write> results: array<u32>;
@group(1) @binding(2) var<storage, read> request: array<u32>;

fn point_at(cloud: u32, i: u32) -> vecDIMSf {
    let at = (cloud * MAX_POINTSu + i) * DIMSu;
    var p = vecDIMSf(0.0);
    for (var axis = 0u; axis < DIMSu; axis++) {
        p[axis] = bitcast<f32>(records[at + axis]);
    }
    return p;
}

// Fits the requested set, for its first or second goal.
fn fit() {
    let cloud = request[0] / 2u;
    let second_goal = request[0] % 2u == 1u;
    var frame = box_frame_identity_DIMSd();
    for (var turn = 0u; turn < PASSESu; turn++) {
        var extremes = extreme_points_init_DIMSd(frame);
        for (var i = 0u; i < MAX_POINTSu; i++) {
            extreme_points_push_DIMSd(&extremes, point_at(cloud, i));
        }
        if second_goal {
            frame = min_SECOND_frame(&extremes);
        } else {
            frame = min_FIRST_frame(&extremes);
        }
    }
    var box = box_empty_DIMSd_f32();
    for (var i = 0u; i < MAX_POINTSu; i++) {
        box = box_expand_DIMSd_f32(box, box_frame_local_DIMSd(frame, point_at(cloud, i)));
    }
    box = box_frame_pad_DIMSd(box);

    var at = 0u;
    for (var column = 0u; column < DIMSu; column++) {
        for (var row = 0u; row < DIMSu; row++) {
            results[at] = bitcast<u32>(frame.linear[column][row]);
            at++;
        }
    }
    for (var axis = 0u; axis < DIMSu; axis++) {
        results[at + axis] = bitcast<u32>(frame.translation[axis]);
        results[at + DIMSu + axis] = bitcast<u32>(box.low[axis]);
        results[at + 2u * DIMSu + axis] = bitcast<u32>(box.high[axis]);
    }
}
"""

READER = """
@buffer(records, fixture(GROUP.records))
@buffer(results, WORDSu, 0u)
@buffer(request, 1u, RECORDu)
@setup(fit)
@expects(array<u32, 8>(NEVER))
fn test_read_RECORD_START() -> array<u32, 8> {
    return array<u32, 8>(LOADS);
}
"""


def write(output, workgroup, seed, passes):
    output.mkdir(parents=True, exist_ok=True)
    kept = {}
    for group, cases in (("flat", make_cases(2, seed)), ("solid", make_cases(3, seed)), ("large", make_large_cases(seed))):
        dims = cases[0][1].shape[1]
        most = max(len(points) for _, points, _ in cases)
        padded = np.stack([points[np.arange(most) % len(points)] for _, points, _ in cases])
        (output / (group + ".json")).write_text(json.dumps({"records": padded.view(np.uint32).ravel().tolist()}))
        kept[group] = [{"name": n, "points": p.tolist(), "optima": o} for n, p, o in cases]

        # Niffer prints up to eight values of a failed test, so read each box in parts.
        # Every test fits only the box that it reads.
        text = SHADER
        for record, start in itertools.product(range(2 * len(cases)), range(0, WORDS[dims], 8)):
            loads = ", ".join("results[%du]" % min(start + i, WORDS[dims] - 1) for i in range(8))
            text += READER.replace("RECORD", str(record)).replace("START", str(start)).replace("LOADS", loads)
        for key, value in {
            "NEVER": ", ".join(["0xffffffffu"] * 8),
            "GROUP": group,
            "MAX_POINTS": most,
            "PASSES": passes,
            "WORDS": WORDS[dims],
            "FIRST": GOALS[dims][0],
            "SECOND": GOALS[dims][1],
            "DIMS": dims,
        }.items():
            text = text.replace(key, str(value))
        (output / ("fit_%s.test.wesl" % group)).write_text(text)
    (output / "cases.json").write_text(json.dumps(kept))
    (output / "niffer.toml").write_text(
        '[library]\nname = "box_fit_sweep"\n[tests]\ndirs = ["."]\n[packages]\n'
        'nibe_gpu = "%s"\nworkgroup = "%s"\n[fixtures]\n%s\n'
        % (REPOSITORY / "shaders", workgroup, "\n".join('%s = "%s.json"' % (g, g) for g in kept))
    )


def exact_local(linear, offset):
    """Solves `linear * w = offset` exactly. `linear` is a list of columns."""
    if len(linear) == 2:
        (a, c), (b, d) = linear
        determinant = a * d - b * c
        return [(d * offset[0] - b * offset[1]) / determinant, (a * offset[1] - c * offset[0]) / determinant]

    def cross(u, v):
        return [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]

    def dot(u, v):
        return sum(x * y for x, y in zip(u, v))

    x, y, z = linear
    determinant = dot(x, cross(y, z))
    return [dot(cross(u, v), offset) / determinant for u, v in ((y, z), (z, x), (x, y))]


def read_values(text):
    """The words that Niffer printed, by group, box and position in the box."""
    values = collections.defaultdict(dict)
    group = record = start = None
    for line in text.splitlines():
        if found := re.search(r"fit_(flat|solid|large)", line):
            group = found[1]
        if found := re.search(r"FAIL test_read_(\d+)_(\d+)", line):
            record, start = int(found[1]), int(found[2])
        if found := re.search(r"Array\((\d+)\): expected \S+ received (\d+)", line):
            values[group][record, start + int(found[1])] = int(found[2])
    return values


def least_slack(points, linear, translation, low, high, margin):
    """The smallest slack, exactly. Float64 picks the eight points nearest to each
    side, whose exact positions are then compared."""
    offsets = np.float64(points) - [float(x) for x in translation]
    local = np.linalg.solve(np.float64([[float(x) for x in c] for c in linear]).T, offsets.T).T
    near = np.concatenate([np.argsort(k * local, axis=0)[:8].ravel() for k in (1, -1)])
    slack = np.inf
    for i in np.unique(near):
        w = exact_local(linear, [Fraction(float(x)) - t for x, t in zip(points[i], translation)])
        slack = min(slack, *(float(min(x - a, b - x)) / margin for a, x, b in zip(low, w, high)))
    return slack


def read(output):
    text = (output / "output.txt").read_text()
    print("\n".join(line for line in text.splitlines() if line.startswith("GPU")))
    values = read_values(text)
    for group, cases in json.loads((output / "cases.json").read_text()).items():
        dims = len(cases[0]["points"][0])
        wanted = list(itertools.product(range(2 * len(cases)), range(WORDS[dims])))
        missing = [i for i in wanted if i not in values[group]]
        if missing:
            raise SystemExit("%s: %d of %d values missing from the output" % (group, len(missing), len(wanted)))
        fitted = np.array([values[group][i] for i in wanted], np.uint32).view(np.float32)
        fitted = fitted.reshape(len(cases), 2, WORDS[dims])
        for g, goal in enumerate(GOALS[dims]):
            ratios, slacks = collections.defaultdict(list), collections.defaultdict(list)
            by_axis, against_aligned = collections.defaultdict(list), []
            for s, case in enumerate(cases):
                record = [Fraction(float(x)) for x in fitted[s, g]]
                linear = [record[c * dims : (c + 1) * dims] for c in range(dims)]
                translation, low, high = (record[dims * dims + k * dims :][:dims] for k in range(3))
                margin = np.linalg.norm([max(abs(float(a)), abs(float(b))) for a, b in zip(low, high)]) * 2**-17
                slack = least_slack(case["points"], linear, translation, low, high, margin)
                extents = np.float64([b - a for a, b in zip(low, high)]) - 2 * margin
                slacks[case["name"]].append(slack)
                by_axis["xyz"[extents.argmax()]].append(slack)
                if case["optima"][g] is not None:
                    fitted_measure = measure(extents, goal)
                    ratios[case["name"]].append(fitted_measure / case["optima"][g])
                    against_aligned.append(fitted_measure / measure(np.ptp(np.float64(case["points"]), axis=0), goal))
            everything = np.concatenate(list(ratios.values()))
            print(
                "%s %s: %d sets, mean %.4f, 95%% below %.3f, largest %.3f, smallest %.5f; least slack %.3f, "
                "by longest axis %s; largest against the axis-aligned box %.5f"
                % (group, goal, len(everything), everything.mean(), np.quantile(everything, 0.95), everything.max(),
                   everything.min(), min(map(min, slacks.values())),
                   " ".join("%s %.3f" % (axis, min(by_axis[axis])) for axis in sorted(by_axis)), max(against_aligned))
            )
            for name in slacks:
                tightness = "mean %.4f largest %.4f" % (np.mean(ratios[name]), max(ratios[name])) if name in ratios else " " * 26
                print("    %-22s %s slack %.3f" % (name, tightness, min(slacks[name])))


def main():
    parser = argparse.ArgumentParser(description="Measures geom::box_fit through Niffer.")
    parser.add_argument("directory", type=Path, nargs="?")
    parser.add_argument("--workgroup", type=Path, default=REPOSITORY.parent / "workgroup" / "shaders")
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--passes", type=int, default=3)
    parser.add_argument("--read", action="store_true", help="check the results in DIRECTORY/output.txt")
    parser.add_argument("--extents", help="print the best box around these points, such as '7,0 6,1 0,8'")
    arguments = parser.parse_args()
    if arguments.extents:
        points = np.array([[float(x) for x in point.split(",")] for point in arguments.extents.split()])
        for goal in GOALS[points.shape[1]]:
            extents = best(points, goal)
            print(goal, "%.9g" % measure(extents, goal), "extents", " ".join("%.9g" % x for x in extents))
        return
    if arguments.directory is None:
        parser.error("give a directory, or --extents")
    output = arguments.directory.resolve()
    if arguments.read:
        read(output)
    else:
        write(output, arguments.workgroup.resolve(), arguments.seed, arguments.passes)


if __name__ == "__main__":
    main()

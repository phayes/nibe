"""Measures the accuracy of curve::closest_point on the GPU.

Writes a Niffer project with three measurements for quadratic and cubic curves
in 2D, 3D and 4D:

- `general`: random curves, cusps, collinear and coincident control points, and
  points at centres of curvature, against distances computed in float64.
- `hairpin`: curves that turn back sharply at the given point, where the largest
  errors occur. The point is on the curve, so the true distance is 0 to within the
  rounding of the point. They are searched both one per lane and in a loop,
  because a compiler can round the two differently.
- `ends`: how often a point equal to an end of the curve is not found exactly.

Usage, with a new or empty output directory, from the repository root:

    python3 -I misc/tools/references/curve/closest_point_sweep.py DIRECTORY
    niffer test --config DIRECTORY --sizes 256

Pass `--workgroup PATH` if the shaders of the workgroup library are not in
../workgroup/shaders beside the repository. This searches about 5 million hairpins
for each kind of curve. For a larger search, repeat both commands with
`--seed 2`, `--seed 3` and so on, each of which draws new curves, and take the
largest values.

Every test fails on purpose, to make Niffer print its measured values:

- `general` and `hairpin`: the largest error of the returned distance, then the
  largest excess of the distance at the returned parameter. Both are in units of
  2^-20 times the distance from the point to the furthest control point, so the
  documented bounds of 2^-18 and 2^-16 are 4 and 16.
- `ends`: the inexact results for the first end, then for the last, out of
  262144 curves each.

Needs NumPy.
"""
import argparse
import json
from math import comb
from pathlib import Path

import numpy as np

REPOSITORY = Path(__file__).resolve().parents[4]
GENERAL_COUNT = 32768


def bezier(points, t):
    """Points of the curves `points[curve, control, axis]` at `t[curve, sample]`."""
    n = points.shape[1] - 1
    weights = [comb(n, k) * (1 - t) ** (n - k) * t**k for k in range(n + 1)]
    return sum(w[..., None] * points[:, None, k] for k, w in enumerate(weights))


def general_cases(rng, n, dims):
    """Control points and given points of the `general` curves, as f32 values."""
    count = GENERAL_COUNT
    points = rng.uniform(-1, 1, (count, n + 1, dims))
    given = rng.uniform(-1.5, 1.5, (count, dims))
    family = np.arange(count) % 8

    # Small integers, which make coincident and collinear points common.
    grid = family == 1
    points[grid] = rng.integers(-2, 3, points[grid].shape)
    given[grid] = rng.integers(-3, 4, given[grid].shape)

    # A coincident pair, nearly coincident pair, and collinear control points.
    points[family == 2, 1] = points[family == 2, 0]
    near = family == 3
    points[near, 1] = points[near, 0] + 1e-5 * points[near, 1]
    line = family == 4
    along = rng.uniform(-1, 1, (line.sum(), n + 1, 1))
    points[line] = points[line, :1] + along * points[line, 1:2]

    # Points on the curve, then at a centre of curvature.
    t = rng.uniform(0, 1, (count, 1))
    on_curve = bezier(points, t)[:, 0]
    given[family == 5] = on_curve[family == 5]
    step = 1e-4
    before, after = bezier(points, t - step)[:, 0], bezier(points, t + step)[:, 0]
    velocity = (after - before) / (2 * step)
    acceleration = (after - 2 * on_curve + before) / step**2
    speed2 = (velocity**2).sum(1, keepdims=True)
    with np.errstate(invalid="ignore", divide="ignore"):
        across = acceleration - velocity * (acceleration * velocity).sum(1, keepdims=True) / speed2
        centre = on_curve + across * speed2 / (across**2).sum(1, keepdims=True)
    usable = (family == 6) & (np.abs(centre) < 10).all(1)
    given[usable] = centre[usable]
    return points.astype(np.float32), given.astype(np.float32)


def nearest_distance(points, given):
    """Distance from each given point to its curve, in float64."""
    points = points.astype(np.float64) - given[:, None].astype(np.float64)
    n = points.shape[1] - 1

    # Coefficients of the squared distance's derivative, lowest degree first.
    power = np.stack(
        [sum(comb(n, k) * comb(k, i) * (-1) ** (k - i) * points[:, i] for i in range(k + 1)) for k in range(n + 1)],
        axis=1,
    )
    slope = np.zeros((len(points), 2 * n))
    for i in range(n + 1):
        for j in range(1, n + 1):
            slope[:, i + j - 1] += j * (power[:, i] * power[:, j]).sum(1)

    # The real part of every root is on the curve, so extra ones do no harm.
    best = np.minimum(np.linalg.norm(points[:, 0], axis=1), np.linalg.norm(points[:, n], axis=1))
    for index, coefficients in enumerate(slope):
        roots = np.roots(np.trim_zeros(coefficients[::-1], "f")).real
        roots = np.clip(roots, 0, 1)[None]
        if roots.size:
            best[index] = min(best[index], np.linalg.norm(bezier(points[index : index + 1], roots)[0], axis=1).min())
    return best


SHADER = """
import nibe_gpu::curve::bezier::{NAMEBezier_vecDIMSf, LOWER_bezier_point_vecDIMSf};
import nibe_gpu::curve::closest_point::LOWER_bezier_closest_point_vecDIMSf;
import nibe_gpu::hash::integer::pcg4d;

@group(1) @binding(0) var<storage, read> records: array<f32>;
@group(1) @binding(1) var<storage, read_write> results: array<atomic<u32>>;

alias Vector = vecDIMSf;
alias Curve = NAMEBezier_vecDIMSf;

// Records the error of the distance and the excess at the returned parameter,
// given the true distance.
fn record(curve: Curve, p: Vector, expected: f32) {
    let found = LOWER_bezier_closest_point_vecDIMSf(curve, p);
    let size = SIZE;
    let excess = distance(LOWER_bezier_point_vecDIMSf(curve, found.t), p) - expected;
    let scale = 1048576.0 / size;
    atomicMax(&results[0], bitcast<u32>(scale * abs(found.distance - expected)));
    atomicMax(&results[1], bitcast<u32>(scale * max(excess, 0.0)));
}

fn uniform_vector(index: u32, stream: u32) -> Vector {
    return Vector(vec4f(pcg4d(vec4u(index, stream, DIMSu, SEEDu)) >> vec4u(8u)).SWIZZLE) / 8388608.0 - 1.0;
}

// The two measured values.
fn measured() -> vec2f {
    return vec2f(bitcast<f32>(atomicLoad(&results[0])), bitcast<f32>(atomicLoad(&results[1])));
}

fn general(@builtin(workgroup_id) group: vec3u, @builtin(local_invocation_index) lane: u32) {
    let base = ((group.x * 256u + lane) % COUNTu) * STRIDEu;
    var v: array<Vector, CONTROLSu + 1u>;
    for (var i = 0u; i <= CONTROLSu; i++) {
        for (var axis = 0u; axis < DIMSu; axis++) {
            v[i][axis] = records[base + i * DIMSu + axis];
        }
    }
    record(Curve(VALUES), v[CONTROLSu], records[base + STRIDEu - 1u]);
}

@buffer(records, fixture(LOWERDIMS.records))
@buffer(results, 2u, 0u)
@setup(general, 128, 1, 1)
@expects(vec2f(-1.0))
fn test_general() -> vec2f {
    return measured();
}

// A curve whose velocity nearly vanishes at a random parameter, and a point on it
// at or beside the turn.
fn hairpin(index: u32) {
    let random = uniform_vector(index, 0u);
    let turn = 0.5 + 0.45 * random.x;
    let gap = pow(10.0, -3.5 - 2.5 * random.y);
    let start = uniform_vector(index, 1u);
    var a = uniform_vector(index, 2u);
    var b = 2.0 * uniform_vector(index, 3u);
    var c = gap * uniform_vector(index, 4u);

    // A quarter are straight lines, and a quarter lines along the first axis.
    if (index % 4u == 1u) {
        b = a * b.x;
        c = a * c.x;
    } else if (index % 4u == 2u) {
        a = Vector(1.0, VECTOR_ZEROS) * a.x;
        b = Vector(1.0, VECTOR_ZEROS) * b.x;
        c = Vector(1.0, VECTOR_ZEROS) * c.x;
    } else if (index % 8u == 3u) {
        b *= 4.0;
    }
    // Give `a` a length from 0.5 to 1. The rounding of `p` would dominate the
    // error of a much smaller curve.
    a = normalize(a) * (0.75 + 0.25 * random.x);

    // The control legs give the velocity (t - turn) (a + b t) + c.
    LEGS

    let offset = select(0.003 * uniform_vector(index, 5u).x, 0.0, index % 16u < 8u);
    record(curve, LOWER_bezier_point_vecDIMSf(curve, turn + offset), 0.0);
}

fn hairpins_direct(@builtin(workgroup_id) group: vec3u, @builtin(local_invocation_index) lane: u32) {
    hairpin((group.y * 256u + group.x) * 256u + lane);
}

fn hairpins_in_loop(@builtin(workgroup_id) group: vec3u, @builtin(local_invocation_index) lane: u32) {
    for (var i = 0u; i < 8u; i++) {
        hairpin((((group.y + 16u) * 256u + group.x) * 256u + lane) * 8u + i);
    }
}

@buffer(results, 2u, 0u)
@setup(hairpins_direct, 256, 4, 1)
@expects(vec2f(-1.0))
fn test_hairpin_direct() -> vec2f {
    return measured();
}

@buffer(results, 2u, 0u)
@setup(hairpins_in_loop, 256, 16, 1)
@expects(vec2f(-1.0))
fn test_hairpin_in_loop() -> vec2f {
    return measured();
}

fn ends(@builtin(workgroup_id) group: vec3u, @builtin(local_invocation_index) lane: u32) {
    for (var i = 0u; i < 8u; i++) {
        let index = (group.x * 256u + lane) * 8u + i;
        var v: array<Vector, CONTROLSu>;
        for (var k = 0u; k < CONTROLSu; k++) {
            v[k] = uniform_vector(index, 8u + k);
            // Half have small integer coordinates.
            v[k] = select(v[k], round(6.0 * v[k]), i < 4u);
        }
        let curve = Curve(VALUES);
        let first = LOWER_bezier_closest_point_vecDIMSf(curve, curve.p0);
        let last = LOWER_bezier_closest_point_vecDIMSf(curve, curve.pLAST);
        let closed = all(curve.p0 == curve.pLAST);
        if (!(first.distance == 0.0 && all(first.point == curve.p0) && first.t == 0.0)) {
            atomicAdd(&results[0], 1u);
        }
        if (!(last.distance == 0.0 && all(last.point == curve.pLAST) && (closed || last.t == 1.0))) {
            atomicAdd(&results[1], 1u);
        }
    }
}

@buffer(results, 2u, 0u)
@setup(ends, 128, 1, 1)
@expects(vec2u(4294967295u))
fn test_ends() -> vec2u {
    return vec2u(atomicLoad(&results[0]), atomicLoad(&results[1]));
}
"""

# The Bernstein coefficients of the velocity, divided by the degree.
LEGS = {
    2: """let p1 = start + 0.5 * (c - turn * a);
    let curve = Curve(start, p1, p1 + 0.5 * (c + (1.0 - turn) * a));""",
    3: """if (index % 16u >= 12u) {
        // The acceleration nearly vanishes at the turn too.
        a *= pow(10.0, -1.75 - 1.75 * random.y);
        b = normalize(b);
    }
    let v0 = c - turn * a;
    let v1 = v0 + 0.5 * (a - turn * b);
    let v2 = c + (1.0 - turn) * (a + b);
    let p1 = start + v0 / 3.0;
    let p2 = p1 + v1 / 3.0;
    let curve = Curve(start, p1, p2, p2 + v2 / 3.0);""",
}


def shader(name, n, dims, seed):
    """The measurements for one kind of curve."""
    distances = ["distance(curve.p%d, p)" % i for i in range(n + 1)]
    size = distances[0]
    for d in distances[1:]:
        size = "max(%s, %s)" % (size, d)
    text = SHADER
    for key, value in (
        ("VECTOR_ZEROS", ", ".join(["0.0"] * (dims - 1))),
        ("LEGS", LEGS[n]),
        ("SEED", str(seed)),
        ("SIZE", size),
        ("SWIZZLE", "xyzw"[:dims]),
        ("STRIDE", str((n + 2) * dims + 1)),
        ("COUNT", str(GENERAL_COUNT)),
        ("CONTROLS", str(n + 1)),
        ("VALUES", ", ".join("v[%d]" % i for i in range(n + 1))),
        ("LAST", str(n)),
        ("DIMS", str(dims)),
        ("NAME", name.capitalize()),
        ("LOWER", name),
    ):
        text = text.replace(key, value)
    return text


def main():
    parser = argparse.ArgumentParser(description="Writes the Niffer project that measures curve::closest_point.")
    parser.add_argument("directory", type=Path)
    parser.add_argument("--workgroup", type=Path, default=REPOSITORY.parent / "workgroup" / "shaders")
    parser.add_argument("--seed", type=int, default=1)
    arguments = parser.parse_args()
    output = arguments.directory.resolve()
    workgroup = arguments.workgroup.resolve()
    output.mkdir(parents=True, exist_ok=True)
    rng = np.random.default_rng(arguments.seed)
    fixtures = []
    for name, n in (("quadratic", 2), ("cubic", 3)):
        for dims in (2, 3, 4):
            points, given = general_cases(rng, n, dims)
            columns = [points.reshape(len(points), -1), given, nearest_distance(points, given)[:, None].astype(np.float32)]
            words = np.concatenate(columns, axis=1).astype(np.float32).view(np.uint32)
            case = "%s%d" % (name, dims)
            (output / (case + ".json")).write_text(json.dumps({"records": words.ravel().tolist()}))
            (output / (case + ".test.wesl")).write_text(shader(name, n, dims, arguments.seed))
            fixtures.append('%s = "%s.json"' % (case, case))
    (output / "niffer.toml").write_text(
        '[library]\nname = "closest_point_sweep"\n[tests]\ndirs = ["."]\n[packages]\n'
        'nibe_gpu = "%s"\nworkgroup = "%s"\n[fixtures]\n%s\n' % (REPOSITORY / "shaders", workgroup, "\n".join(fixtures))
    )


if __name__ == "__main__":
    main()

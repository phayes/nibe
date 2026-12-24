# Reference scripts

Host-side Python scripts that produced or checked expected values in the shader
tests. The `noise/`, `geom/` and `transforms/` scripts were added while porting from
procgena (see [the porting plan](../../../docs/dev/roadmap_procgena.md)). They are not
part of the build, and no check runs them. Use them to re-derive a test literal, or to
extend a test with new cases.

Each script prints its results. Most need only the Python standard library;
some use NumPy or mpmath.

## `noise/`

Run each script with this folder as its first argument, for example:

```sh
python3 -I tools/references/noise/fbm.py tools/references/noise
```

- `hash.py`: `pcg3d` and `pcg4d`, checked against `hash/integer.test.wesl.j2`.
- `gnoise.py`: 2D gradient noise (value, gradient and Hessian) and 3D gradient
  noise. `g12.py` uses the 12 cube-edge 3D gradients.
- `vnoise.py`: value noise. `cell.py`: cellular noise and its search limits.
- `snew.py`: Nibe's seeded simplex noise, with the output-scale derivation.
  `simplex.py` transcribes upstream webgl-noise to show its tie and kernel
  behaviour; it carries webgl-noise's MIT licence notice.
- `s4.py`, `s4geom.py`, `s4scale.py` and `s4tie.py`: 4D simplex noise, its
  kernel-radius check, output scale and tie cases.
- `fbm.py`, `ridged.py`, `eroded.py` and `warp.py`: the fractal sums and domain
  warp. `periodic.py`: periodic gradient noise. `curl.py`: curl noise and its
  typical speeds.
- `gmax.py` and `hmax.py`: the largest 2D gradient-noise gradient and Hessian
  norm over every choice of corner gradients.

## `geom/`

Run from inside the folder; some scripts read their siblings by relative path.

- `wide.py` and `w192.py`: 64-, 128- and 192-bit integer expectations for
  `math::integer::wide`.
- `preds.py`, `incircle_bound.py` and `insphere*.py`: signs and bounds for the
  exact grid predicates in `geom::predicates`.
- `marching.py`: derives the case tables of `geom::marching` and prints them as
  WESL constants.
- `screen_bounds.py`: double-precision bounds, and the largest documented margin,
  for the run-time test of `geom::screen_bounds`.
- `screen_barycentric.py`: weights and screen gradients for
  `geom::screen_barycentric`, from ray and plane intersections in exact
  rationals.
- `box_sweep.py`: contact times, sides and path bounds for the `box_sweep` and
  `box_sweep_bounds` tables, in exact rationals.
- `box_fit_sweep.py`: measures how tightly `geom::box_fit` fits on this machine's
  GPU, through niffer, and checks in exact rationals that every point is inside.
  With `--extents`, prints the best box for a list of points. Needs NumPy
  and SciPy.

## `transforms/`

Run from inside the folder; `qshort.py` reads `grid.py`.

- `mats.py`: exact cofactor, adjugate and inverse values for `linalg::matrix`.
- `gl.py`, `grid.py`, `cgrid.py`, `qlen.py` and `qshort.py`: arc-length
  references and the measured error of `curve`'s quadrature and quadratic
  length estimate.

## `colour/`

- `tone_map.py`: values, error bounds and matrix checks for the ACES (Hill) and
  AgX functions of `colour::tone_map`. Needs NumPy. It carries the MIT licence
  notices of the sources its constants come from.

## `curve/`

- `curve.py`: closest points for `curve::closest_point`, from polynomial roots at 50
  digits, and surface curvatures for `curve::bezier_patch`, from exact rationals.
  Needs mpmath.
- `closest_point_sweep.py`: measures the largest error of `curve::closest_point` on
  this machine's GPU, through niffer. Needs NumPy. Its generated tests fail on
  purpose, because that is how niffer prints the measurements.

## `light/`

- `ggx_energy.py`: integrals of the GGX highlight for the `light::ggx_energy` tests,
  and the errors its documentation states. Run it with `fit` to derive the
  coefficients again, or with `simulate` to compare the added light with a simulation
  of every bounce. Needs NumPy, and SciPy for `fit`.

## `sdf/`

- `ellipse.py`: exact distances for the test table of `sdf_ellipse` and
  `sdf_spheroid`.

## `signal/`

- `signal.py`: values for the `signal` tests, the fitted coefficients of the Kaiser
  window, and the error figures in the documentation. Needs mpmath and NumPy.

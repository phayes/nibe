# Porting plan: wgsl-fns

This page sorts every function in [koole/wgsl-fns](https://github.com/koole/wgsl-fns)
into one of four groups:

- already in Nibe;
- port directly;
- port from a reference implementation instead, because the upstream code is
  wrong, unsuitable or of unclear provenance;
- skip.

It supports item 4 of the [roadmap](roadmap.md), which asks for a review of the
wgsl-fns catalogue. Each function is listed under the roadmap domain it belongs
to, so a domain's wave can take its rows as a starting point.

- **Commit surveyed:** `e1068da8c1ad213842c6332440fe1308def091cc` (2025-07-25).
- **Catalogue size:** 110 functions.

| Group | Count |
| --- | --- |
| Already in Nibe | 9 |
| Port directly | 29 |
| Port from a reference instead | 34 |
| Skip | 38 |

Every port still follows the [contributor guide](../contributing/index.md):
generic types where they make sense, a documented contract covering valid
inputs and edge cases, and GPU tests. "Port directly" means the upstream
algorithm is correct and can be the starting point. It doesn't mean copying the
code unchanged.

## Licensing

Read this before porting anything.

- **The repository has no LICENSE file.** GitHub detects no licence, and
  `LICENSE` returns 404. MIT is declared only in `package.json` and in the
  README, neither of which names a copyright holder or includes the MIT text.
  Nibe's existing `pcg3d_vec3u` and `pcg4d_vec4u` attribution ("ported from
  `wgsl-fns`, which is licensed MIT") rests on that declaration.
- **Recommendation:** ask upstream to add a LICENSE file before porting more
  code. Until then, attribute direct ports as "koole/wgsl-fns, MIT as declared
  in `package.json`", and prefer the primary sources listed below wherever one
  exists.
- **Notices on individual functions in upstream:**
  - Perlin noise 2D/3D, value noise 3D, `mod289`, `perm4` and `taylorInvSqrt4`:
    "MIT License. © Stefan Gustavson, Munrocket".
  - Value noise 1D/2D: "WTFPL License". The code comes from a gist by Patricio
    Gonzalez Vivo that upstream doesn't credit. We rebuild these anyway, so no
    WTFPL code enters Nibe.
  - Simplex noise 2D/3D/4D: no notice, although the code is Ashima Arts and
    Stefan Gustavson's
    [webgl-noise](https://github.com/stegu/webgl-noise) (MIT).
  - `hash22`, `hash31` and `hash3D`: no notice, although the code is Dave
    Hoskins' "Hash without Sine" (MIT). We skip all three.
  - xxHash32: links to the xxHash repository (BSD-2-Clause) and to a Shadertoy
    snippet whose licence is unverified. Port it from the primary sources
    instead.
  - SDF primitives and operators: no notice. Most come from Inigo Quilez's
    distance-function articles; the chamfer operators come from Mercury's
    `hg_sdf`.
- **Reference sources to check before porting from them:**

  | Source | Used for | Licence |
  | --- | --- | --- |
  | [stegu/webgl-noise](https://github.com/stegu/webgl-noise) | Perlin and simplex noise | MIT (confirmed in its `LICENSE`) |
  | [xxHash](https://github.com/Cyan4973/xxHash) and Jarzynski and Olano, JCGT 9(3), 2020 | xxHash32 | BSD-2-Clause for xxHash. For JCGT, follow the precedent of the existing `pcg3d` port |
  | [Inigo Quilez's distance functions](https://iquilezles.org/articles/distfunctions/) | SDF primitives, smooth operators, twist, bend, repetition | Not verified. His Shadertoy versions usually carry MIT headers; confirm per function |
  | Mercury `hg_sdf` | Chamfer operators | Not verified |
  | Robert Penner's easing equations | Elastic and back easing | Not verified; commonly distributed under BSD |
  | IEC 61966-2-1 (sRGB) | sRGB transfer functions | A standard's formula; nothing to attribute |

## Already in Nibe

| Function | Nibe equivalent | Notes |
| --- | --- | --- |
| `pcg` | `hash::integer` `pcg_u32` | Same constants. |
| `pcg2d` | `hash::vector` `pcg2d_vec2u` | Identical. |
| `pcg3d` | `hash::integer` `pcg3d_vec3u` | Identical; ported from wgsl-fns. |
| `pcg4d` | `hash::integer` `pcg4d_vec4u` | Identical; ported from wgsl-fns. |
| `logisticCurve` | `math::float::stable` `sigmoid`, `sigmoid_derivative` | Written from the standard stable form, not upstream. No steepness parameter: callers pass `k * (x - m)`. |
| `xxhash32` | `hash::vector` `xxhash32_u32` | Ported from the JCGT 2020 listing and the xxHash reference, not upstream. |
| `xxhash322d` | `hash::vector` `xxhash32_vec2u` | Same. |
| `xxhash323d` | `hash::vector` `xxhash32_vec3u` | Same. |
| `xxhash324d` | `hash::vector` `xxhash32_vec4u` | Same. |
| `palette` | `colour::palette` `cosine_palette_vec3f` | Written from Quilez's formula, with the phase reduced to one cycle. |
| `linearToSrgb`, `srgbToLinear` | `colour::transfer` `srgb_encode`, `srgb_decode` | IEC 61966-2-1 curves, mirrored for negative values as in extended sRGB; not upstream's gamma 2.2. |
| `sdfSphere`, `sdfCircle` | `sdf::primitives` `sdf_sphere_vec3f`, `sdf_circle_vec2f` | Negative radius documented. |
| `sdfBox`, `sdfRoundBox` | `sdf::primitives` `sdf_box`, `sdf_rounded_box` | 2D and 3D. The rounded box keeps its outer size, as Quilez's does. |
| `sdfTorus`, `sdfCylinder` | `sdf::primitives` `sdf_torus_vec3f`, `sdf_capped_cylinder_vec3f` | Axis along y. |
| `sdfPlane` | `sdf::primitives` `sdf_plane_vec3f`, `sdf_line_vec2f` | `dot(point, normal) + offset`, unit normal required. |
| `sdfCapsule` | `sdf::primitives` `sdf_capsule` | Subtracts the radius once. |
| `sdfSmoothUnion`, `sdfSmoothSubtract`, `sdfSmoothIntersect` | `sdf::operators` `sdf_smooth_union_f32`, `sdf_smooth_subtraction_f32`, `sdf_smooth_intersection_f32` | Quadratic blend; positive `width` required. Blend factors added. |
| `sdfChamferUnion`, `sdfChamferSubtract`, `sdfChamferIntersect` | `sdf::operators` `sdf_chamfer_union_f32`, `sdf_chamfer_subtraction_f32`, `sdf_chamfer_intersection_f32` | √½ factor, as `hg_sdf` uses. |
| `sdfInfiniteRepeat`, `sdfFiniteRepeat` | `sdf::operators` `sdf_repeat`, `sdf_repeat_limited` | Exactly `count` copies; returns the cell index too. |
| `sdfMirror` | `sdf::operators` `sdf_mirror` | Unit normal and an offset, matching the plane convention. |
| `sdfRoundedCylinder` | `sdf::primitives` `sdf_rounded_cylinder_vec3f` | Written from the standard construction, not upstream. Keeps its outer size; the rounding radius is limited to the smaller of the radius and half-height. |
| `sdfPolarRepeat` | `sdf::operators` `sdf_repeat_polar_vec2f` | Written independently, not from upstream. Works in a 2D plane the caller chooses, requires `count ≥ 1`, and returns the sector index. |
| `sdfBoxFrame`, `sdfCappedTorus` | `sdf::primitives` `sdf_box_frame_vec3f`, `sdf_capped_torus_vec3f` | Written independently. The box frame takes `half_thickness` and is a bound inside, where bars meet; the capped torus lies in the xz plane and measures two lengths instead of one square root, for precision near the arc. |
| `sdfEllipsoid` | `sdf::primitives` `sdf_ellipsoid_vec3f` | A bound inside and out, exact at the centre and for spheres; the origin is handled. |
| `sdfGyroid` | `sdf::primitives` `sdf_gyroid_vec3f` | A signed field, not a distance: dividing by √3 gives a bound. Uses the opposite handedness from upstream (pass `point.yxz` to match), and the sign of `scale` doesn't change the result. |
| `easeIn`, `easeOut`, `easeInOut` | `math::interpolation` `ease_in`, `ease_out`, `ease_in_out` | `t` is clamped to [0, 1], and `0 < power <= 64`. |
| `backIn`, `backOut` | `math::interpolation` `ease_in_back`, `ease_out_back` | The overshoot is a parameter, and the ends are exactly 0 and 1. |
| `rotate2D` | `transforms::rotation` `rotate_2d`, `rotation_matrix_2d` | Adds a `mat2x2f` constructor. Requires an angle from −π to π for the stated accuracy. |
| `hslToRgb` | `colour::hsl_hsv` `hsl_to_rgb_vec3f`, `rgb_to_hsl_vec3f`, `hsv_to_rgb_vec3f`, `rgb_to_hsv_vec3f`, `hue_to_rgb_vec3f` | Written independently. Hue is in turns and wraps for any value; greys get hue and saturation 0. `rgb_to_hsl` has a fast-math known issue near white. |
| `sdfCone`, `sdfRoundedCone` | `sdf::primitives` `sdf_capped_cone_vec3f`, `sdf_round_cone_vec2f`, `sdf_round_cone_vec3f` | Written independently, exact. The round cone takes endpoints and handles equal radii, coincident ends and one end containing the other. |
| `sdfHexagonalPrism`, `sdfTriangularPrism` | `sdf::primitives` `sdf_hexagonal_prism_vec3f`, `sdf_triangular_prism_vec3f` | Written independently, exact, along y. Built on the public 2D `sdf_hexagon_vec2f` and `sdf_equilateral_triangle_vec2f`. |
| `sdfOctahedron`, `sdfPyramid`, `sdfRhombus` | `sdf::primitives` `sdf_octahedron_vec3f`, `sdf_square_pyramid_vec3f`, `sdf_rhombus_vec2f` | Written independently, exact. The octahedron's size is the distance to a corner; the pyramid takes any base and height. |
| `sdfTwist`, `sdfBend` | `sdf::operators` `sdf_twist_vec3f`, `sdf_bend_vec2f`, `sdf_bend_vec3f` | Written independently. The twist takes any unit axis and is defined on it. Both document the factor to divide the distance by. |
| `sdfToSmoothSolid`, `sdfToSmoothStroke` | `sdf::draw` `sdf_fill_coverage_f32`, `sdf_stroke_coverage_f32` and their `_fwidth` variants | Written independently. Require a positive width; the `fwidth` variants step when the width is zero. A thin stroke fades out instead of blurring. |
| `elasticIn`, `elasticOut` | `math::interpolation` `ease_in_elastic`, `ease_out_elastic`, `ease_in_out_elastic` | Written independently, with the 13π/2 frequency the row named. This is the glsl-easings form, not Penner's period-0.3 form, so values differ from easings.net. Bounce easing was added alongside. |

## Port directly

The upstream algorithm is correct. The notes list the contract decisions and
preconditions to add while porting.

### Phase 4: transforms

| Function | Notes |
| --- | --- |
| `sdfRotate` | Inverse Euler XYZ rotation about a pivot. The order isn't documented upstream: the code applies the inverse of `Rx·Ry·Rz`. Document the convention, or fold it into quaternion and matrix constructors. |

### Phase 5: signal

| Function | Notes |
| --- | --- |
| `triangleWave` | Low priority. Needs a contract for negative and very large `x`, where `fract` loses precision. |

### Phase 5: curve

| Function | Notes |
| --- | --- |
| `bezierCubic` | Generalize to `f32`/`vec2f`/`vec3f` control points, and return the derivative from a separate function. Decide whether to clamp `t`. |

## Port from a reference instead

These functions are worth having, but don't copy the upstream code. Each row
says what's wrong upstream and which source to implement from.

### Phase 5: noise

Port gradient noise from stegu/webgl-noise. Rebuild value noise and fBm on
Nibe's integer hashes, so noise needs no sine hashes or permutation
polynomials of its own.

| Function | Problem upstream | Implement from |
| --- | --- | --- |
| `perlinNoise2D` | Uses WGSL `%`, which truncates toward zero, where the reference's `mod289` floors. Results diverge from the reference for negative coordinates and lose the 289-cell period across zero. | webgl-noise `classicnoise2D`. Document precision at large coordinates. |
| `perlinNoise3D` | **Gradient sign bug:** `gx0` and `gy0` add `sz0 * (step(0, ·) - 0.5)` where the reference subtracts, so half the lattice uses skewed gradients. Same `%` problem as `perlinNoise2D`. | webgl-noise `classicnoise3D`. |
| `simplexNoise2D` | Same `%` problem as `perlinNoise2D`, and no attribution. | webgl-noise `noise2D`. |
| `simplexNoise3D` | Same as `simplexNoise2D`. | webgl-noise `noise3D`. |
| `simplexNoise4D` | Correct apart from missing attribution, a WGSL name (`snoise`) likely to collide, and a harmless read before write in `snoise_grad4`. | webgl-noise `noise4D`. |
| `valueNoise1D` | Uses a sine hash, interpolates linearly (C0 only), and is WTFPL. | Rebuild on `pcg_u32` and `hash_to_unit` with a selectable fade. |
| `valueNoise2D` | Uses a sine hash; WTFPL. | Rebuild on `pcg2d_vec2u` and `hash_to_unit`. |
| `valueNoise3D` | Uses a mod-289 permutation polynomial instead of a real hash. | Rebuild on `pcg3d_vec3u` and `hash_to_unit`. |
| `fbm2D` | Hard-wired to the defective `noise2D`, with fixed gain and lacunarity. | One fBm per base noise, or a templated fBm, with octaves, lacunarity and gain as parameters. WGSL has no function pointers. |
| `fbm3D` | The JSDoc documents an `octaves` parameter, but the signature takes `seed` and hard-codes 5 octaves. | The same fBm design as `fbm2D`. |
| `warpNoise3D` | Built on the fBm above, with magic channel offsets. | Rebuild on the new fBm, with the offsets as parameters. |

### Phase 6: sdf primitives

| Function | Problem upstream | Implement from |
| --- | --- | --- |
| `sdfTetrahedron` | No known reference; likely not a correct SDF. | A verified exact construction (to be sourced). |
| `sdfIcosahedron` | **Returns a sphere** of radius φ·`size`; every intermediate value is unused. | A verified exact construction (to be sourced). |

### Phase 6: animation

| Function | Problem upstream | Implement from |
| --- | --- | --- |
| `springPhysics` | Detects critical damping with an exact `zeta == 1.0` test, so values near 1 lose precision. Silently clamps parameters. | The analytic damped oscillator, with a tolerance band or series form near critical damping, and documented parameter ranges. |

## Skip

| Function | Domain | Reason |
| --- | --- | --- |
| `smoothStep` | math | Duplicates the `smoothstep` builtin, and divides by zero when the edges are equal. |
| `smoothStepVec2` | math | The `smoothstep` builtin already accepts vectors. |
| `exponentialRamp` | math | Application-specific. Silently replaces a base near 1 with e; a negative base gives NaN. |
| `hash1D` | hash | Nibe's `lowbias32_u32` with `hash_to_unit` is better. Upstream can return exactly 1.0, and gives different results for 0.0 and −0.0. |
| `hash22` | hash | `fract`-based hash whose quality collapses for large or integer-valued inputs. **Licensing:** uncredited Hoskins code (MIT). |
| `hash31` | hash | Same as `hash22`. |
| `hash3D` | hash | Same as `hash22`. |
| `rand11Sin` | hash | Sine hash: depends on the platform's `sin` precision and degrades as inputs grow. No licence stated. |
| `rand22Sin` | hash | Same as `rand11Sin`. |
| `sawtoothWave` | signal | A one-line `fract`. |
| `squareWave` | signal | A one-line `fract` and `select`. |
| `pulseWave` | signal | Application-specific shape. |
| `chirpWave` | signal | Mixes units in its phase, and jumps at each period wrap. |
| `elasticWave` | signal | Application-specific one-liner with silent clamping. |
| `noise2D` | noise | All gradients point into one quadrant, so the pattern is biased. Superseded by Perlin and simplex. |
| `noise3D` | noise | Trilinear with no fade (C0 only). Superseded by the value-noise rebuild. |
| `noiseWave` | noise | Duplicates 1D value noise and inherits `hash1D`'s 1.0 result. |
| `mod289` | noise | Internal helper of the noise ports. |
| `perm4` | noise | Internal helper of the noise ports. |
| `taylorInvSqrt4` | noise | Internal helper; inaccurate outside a narrow range. |
| `hueToRgb` | colour | Internal helper of `hslToRgb`. |
| `sdfJulia` | sdf | A fractal demo, too application-specific. Takes a float iteration count; `log(0)` gives −inf. |
| `sdfOpUnion` | sdf | Wraps `min`. Show the idiom in the module docs. |
| `sdfOpIntersect` | sdf | Wraps `max`. |
| `sdfOpSubtract` | sdf | Wraps `max(a, -b)`. Its argument order is the opposite of `sdfSubtraction`'s. |
| `sdfUnion` | sdf | Duplicates `sdfOpUnion`. |
| `sdfIntersection` | sdf | Duplicates `sdfOpIntersect`. |
| `sdfSubtraction` | sdf | Documented as A minus B, but computes B minus A. |
| `sdfTranslate` | sdf | A one-line subtraction. |
| `sdfScale` | sdf | Unsafe as published: callers must also scale the distance, and it doesn't say so. Document the idiom instead. |
| `sdfCylindricalRepeat` | sdf | Combines two other functions and inherits `sdfPolarRepeat`'s Z-only bug. |
| `sdfSphericalRepeat` | sdf | Not distance-preserving. Flips sign for negative θ. |
| `sdfTaper` | sdf | Non-standard. Its offset also moves the geometry; no Lipschitz bound. |
| `sdfDisplace` | sdf | Displaces by white noise, so the field isn't continuous. Rebuild as displacement by smooth noise after noise lands. |
| `sdfDomainRepeat` | sdf | An application-specific combination of two other functions. |
| `stepSequence` | animation | Its "next step" is always 0, and `steps = 1` divides by zero. |
| `sdfToSolid` | draw | Wraps `step`. |
| `sdfToStroke` | draw | A one-line `select`. |

## When to port

- **With Phase 4 (transforms):** the Euler rotation, folded into the rotation
  and quaternion design.
- **With Phase 5:** noise depends on the hash module and should be ported as one
  unit (gradient noise, value noise, fBm, domain warp). Also the cubic Bézier.
- **With Phase 6:** the tetrahedron and icosahedron, once an exact
  construction is sourced, and `springPhysics`. Rebuild `sdfDisplace` after
  noise.

Follow-ups noted while porting the Phase 5 and 6 rows, each waiting on a need:

- `sdf::primitives`: a capped cone between two endpoints, to pair with
  `sdf_oriented_cylinder_vec3f`, and an exact 2D trapezoid.
- `sdf::operators`: the smaller factor `sqrt(1 + k^2 r^2)` for twisted shapes
  whose distance doesn't change along the axis; an exact bend into a ring.
- `filtering::dither`: a cheaper variant that adds the centred offset and
  leaves the rounding to an 8-bit target; a strength parameter.
- `colour::hsl_hsv`: hue rotation and blending along the shorter arc, HWB,
  and `vec4f` variants that pass alpha through.

No wgsl-fns function targets bits, memory, compute, atomic, linalg, encoding,
rand, stats, diff, geom, collections, spatial, numerics, sampling, filtering, light
or debug. These domains, including most of what MOPMesh needs, have to be
written fresh or ported from other sources.

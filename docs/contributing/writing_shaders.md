# Writing shaders

[Contributor guide](index.md)

Write shaders as MiniJinja templates in `src/shaders/`. Nibe generates
ordinary WESL under `shaders/`; edit the templates and commit both.

## Choose a module

Use `domain/topic/module.wesl.j2`, or `domain/module.wesl.j2` when a topic
would add no useful grouping. Workgroup infrastructure lives in `workgroup/`, with separate context,
arena, scratch and dispatch modules.

For example, `math/integer/division.wesl.j2` groups ceiling, floor, and
Euclidean division. Callers import its functions as
`nibe_gpu::math::integer::division::div_ceil_u32`.

Library modules import each other through `nibe_gpu::...`. The npm packager
links each module's bundle to the bundles it
imports only through imports that name the package.

- Group related operations by purpose. They can have separate implementations,
  supported types, and test files.
- Use specific names. Avoid catch-all `utils` modules; split modules whose
  responsibilities become unrelated or hard to navigate.
- Start each module with a `//!` introduction, following the
  [style guide](style_guide.md#module-level-documentation).
- Share template code through `.j2` includes or macros. Paths resolve from
  `src/shaders/`; files ending only in `.j2` produce no shader module.

## Write a function

Select the types the operation supports, then use each record's `name` for
function suffixes and `wgsl` for WESL types:

```jinja2
//! Squares of floating-point scalars and vectors.

{% for t in types(kind="float") %}

/// Returns the square of `value`.
{{ variant("square", type=t) }}
@must_use
public fn square_{{ t.name }}(value: {{ t.wgsl }}) -> {{ t.wgsl }} {
    return value * value;
}
{% endfor %}
```

This produces `square_f32`, `square_vec2f`, `square_vec3f`, and `square_vec4f`.
See [naming versions](#name-versions) for when to use a type suffix, a
dimension suffix, or none. Use `@must_use` on pure functions to catch discarded results. Write the
[caller's contract](contracts.md) above the function and explain implementation
details in ordinary `//` comments.

For workgroup operations, use the shared [workgroup configuration](../workgroup.md).
Follow [writing collectives](collectives.md) when using the shared scratch
memory of `workgroup::scratch`.

### Name versions

A suffix exists to tell the versions of one family apart. Choose it by what
differs between them:

- **Type.** When the same operation applies to different value types, end each
  name in the type record's `name`: `square_f32`, `square_vec3f`,
  `pack_unorm_vec4f`. Component-wise maths, colours and packed values belong
  here. When a shape fixes the dimension and only the number type differs, the
  scalar type is enough: `circles_overlap_f32` and `circles_overlap_i32`.
- **Dimension.** When the versions are the same operation in different spatial
  dimensions, put `_1d`, `_2d`, `_3d` or `_4d` in each name as a whole
  underscore-separated part, usually at the end: `sdf_box_2d`,
  `simplex_noise_3d`, `value_noise_1d`, `morton_code_3d_64`. Use the record's
  `dim` for this. Name
  the dimension of the space, not the width of a vector that happens to carry
  the data: `sdf_smooth_union_grad_2d` takes a 2D distance and gradient packed
  into a `vec3f`.
- **Both.** When the versions differ by dimension and by number type, put the
  dimension first, then the scalar type: `Box_2d_f32`, `box_union_3d_i32`.
  Use the record's `dim` and `scalar`. Name only what differs within the
  family: `box_centre_2d` exists for float boxes alone, so it carries no type.
- **None.** A function or struct with no other version takes no type or
  dimension suffix and no `variant()` tag: `sdf_circle`, `Plane`, `luminance`.
  Keep a suffix that is part of the meaning, such as `rotate_2d`, or that
  avoids a WGSL builtin, such as `cross_2d`.

`nibe check` rejects a tagged version that is the only one in its family, a
tagged version whose name lacks its type or dimension, and a family tagged
with a dimension or type that all its versions share.

## Follow the geometry conventions

Functions that work with positions, shapes or directions share these
conventions, so callers can combine modules without converting between them.

- **Axes.** World coordinates are right-handed with +y up, so the ground is
  the xz plane, as in glTF and Bevy. View coordinates are right-handed with
  +x right, +y up and the camera looking down −z. After perspective division,
  depth runs from 0 to 1, as WebGPU defines it (see `transforms::projection`).
  A shape with an axis of symmetry, such as a cylinder, cone or torus, has
  that axis along y. Say so in the contract of any function that depends on
  which way is up. Local frames, parameterizations and encodings may use other
  axes, as tangent space and octahedral encoding put their pole on z; document
  how they map to these.

  To bring a right-handed z-up scene into this convention, rotate positions,
  directions and normals with `vec3f(v.x, v.z, -v.y)`, and convert back with
  `vec3f(v.x, -v.z, v.y)`. Don't use the swizzle `v.xzy`: it mirrors the
  scene.
- **Shape names.** Use the usual name of the shape: `circle` in 2D and
  `sphere` in 3D. Keep one name when it fits both dimensions, as `box`,
  `capsule`, `segment` and `triangle` do. A 3D function about an actual circle,
  such as the circumcircle of a 3D triangle, still says `circle`.
- **Planes.** Write a plane as `dot(normal, p) + offset`: positive on the side
  the normal points to, negative on the other side, and zero on the plane.
- **Rays.** Pass a ray as separate `origin`, `direction`, `t_min` and `t_max`
  arguments, covering the points `origin + t * direction` for `t` from `t_min`
  to `t_max` inclusive. A function that returns the range of `t` inside a shape
  is named `*_ray_interval` and returns `vec2f(t_enter, t_exit)`, with
  `vec2f(1.0, 0.0)` for every miss, as `box_ray_interval` does.

## Use types and literals

Keep shared type facts in `src/types.toml` and supported-type choices in the
template. The numeric registry contains `f32`, `i32`, and `u32`, plus their
two-, three-, and four-component vectors. It excludes booleans and `f16`.

### Select types

`types()` returns scalar and vector records in name order. Combine these
filters to select a subset:

- `kind="float"` or `kind="integer"`.
- `signed=true` or `signed=false`.
- `lanes=1`, `2`, `3`, or `4`.

Filters match exactly. Unknown arguments, invalid values, and queries with no
matches fail rendering. Use `named_types.vec3u` to select a single record.

### Read type properties

- `name` and `wgsl`: the suffix and WESL type spelling.
- `dim`: the dimension suffix for the component count: `1d` for a scalar and
  `2d`, `3d` or `4d` for vectors.
- `kind`, `signed`, `lanes`, and `bits`: numeric category, signedness, component
  count, and bits per component. `bits` is not the type's memory size.
- `scalar`: the component type's name.
- `zero` and `one`: typed WESL expressions, including vector splats.
- `mask`: the comparison result type, `bool` or `vecN<bool>`.
- `min` and `max`: integer component bounds, also shared by vectors of that
  integer type. Accessing these on a float record fails rendering.

`matrices` pairs the column counts and vector types in `[matrices]` to give
the nine `f32` shapes, ordered by columns then rows, from 2×2 through 4×4.
Each record has `name`, `wgsl`, `columns`, `rows` and `column`. The last is
the full vector record, so `m.column.zero` gives a zero column.

`sampled_textures` pairs the dimensions and sample types in `[textures]`,
ordered by dimension then scalar name. For `texture_2d<f32>` the record has
`wgsl` equal to `"texture_2d<f32>"`, `dim` equal to `"2d"` and four numeric
records:

- `coord` is the signed coordinate type (`vec2i`).
- `size` is the result of `textureDimensions` (`vec2u`).
- `scalar` is the sampled component type (`f32`).
- `texel` is the result of `textureLoad` (`vec4f`), even for a single-channel
  view. Use `t.texel.zero` for a zero border value.

For functions varying by both dimension and sample type, use
`{{ variant("load_clamped", dim=t.dim, type=t.scalar) }}`. Texture handles
have no literals. Keep bindings and the choice of view format with the caller.

### Write literals

Write fixed constants directly: `32u`, `0.5`, or `vec3u(1u, 2u, 3u)`.
Use `t.zero` and `t.one` for typed constants. Use `literal(type, value)` when
the type, shape, or value depends on template data:

```jinja2
{% for t in types(kind="integer") %}

const upper_half_{{ t.name }} = {{ literal(t, t.max // 2 + 1) }};
{% endfor %}
```

The type can be a numeric record, matrix record, or supported type-name string.

- For vectors, a scalar splats to every component; a list must match the lane
  count. `literal(t, [1, 2, 3, 4][:t.lanes])` supplies distinct components.
- For matrices, pass a list of columns, each with the required row count.
  `literal("mat2x3f", [[1, 2, 3], [4, 5, 6]])` has two columns of three values.
- Integers must be integral and in range. Floating-point fractions round to
  `f32`; whole numbers must be exactly representable.
- Non-numeric or non-finite values, overflow, underflow to zero, unsupported
  types, and mismatched dimensions fail rendering.

The helper preserves signed zero in the literal spelling and writes the
`i32` minimum as `(-2147483647i - 1i)`.

## Document families and structs

`nibe doc` combines public comments, parsed declarations, and template
metadata into the reference under `docs/lib/`. Follow the
[style guide](style_guide.md) for wording and the [contract guide](contracts.md)
for what to document.

### Group variants

Place `{{ variant("family_name", type=t) }}` at the end of a specialized
function or struct's doc comment, as in the square example above.

- The helper accepts numeric records, matrix records, or registered type names.
  Use it to emit validated `@family` and `@variant` tags.
- When the versions differ by spatial dimension rather than by type, pass
  `dim` instead of `type`, as in `{{ variant("grid_cell", dim=t.dim) }}`, and
  put `_1d` to `_4d` in the names. `dim` takes `"1d"`, `"2d"`, `"3d"` or `"4d"`.
  The reference then labels the versions by dimension. State the dimension
  yourself when it differs from the vector's component count, such as a 2D
  distance and gradient packed into a `vec3f`.
- When the versions differ by both, pass both, as in
  `{{ variant("Box", dim=t.dim, type=t.scalar) }}`. The reference labels each
  version with both values, such as `2d f32`.
- A family uses the same choice of `type`, `dim`, or both for all its versions.
- No two versions of a family may carry the same tag: the same type, the same
  dimension, or the same dimension and type together. Struct and function
  families cannot share a name within a module.
- Configure workgroup sizes through pipeline overrides.
- Public functions without tags appear as standalone families. Leave a
  function or struct untagged when it is the only version: a family needs at
  least two.

Use blank `///` lines between paragraphs. Identical paragraphs across variants
appear once in the family overview. Keep shared wording identical and put
requirements that vary by type in separate paragraphs. See
[type-specific paragraphs](style_guide.md#write-type-specific-paragraphs).

Functions that use shared scratch also state how much they need. See
[document scratch needs](collectives.md#document-scratch-needs).

### Link to other items

Refer to another documented item by name, as in Rust's intra-doc links.
`nibe doc` turns each reference into an ordinary Markdown link to the item's
entry in the reference. Links work in module introductions, item comments,
and field comments:

```jinja2
/// See [`div_euclid`] for the matching quotient.
/// See [`div_euclid_{{ t.name }}`] for this type's version.
/// See [ceiling division](nibe_gpu::math::integer::division::div_ceil).
```

- Write a code span in brackets, such as ``[`div_euclid`]``, or give a
  symbol path as the destination of an inline link.
- A single name refers to an item of the same module. Name items of other
  modules with their full `nibe_gpu::` path. A name is never looked up in
  other modules.
- Link targets are public functions, structs, constants, pipeline
  overrides, type aliases, and families. A family name links to the
  family's introduction; a declaration name such as `div_euclid_i32` links to
  that version. A family with one declaration of the same name is one target.
  So are constants, overrides or aliases that share a name, such as `@if` and
  `@else` versions; links go to the first one.
- A plain code span stays formatting. Links to URLs and files, reference-style
  links with a definition, bracketed prose such as `[0, t)`, and anything
  inside code blocks are left as written.
- Imported names, other packages, WGSL built-ins, and declarations in
  signatures cannot be linked yet.

`nibe doc` and `nibe check` fail on a link whose name is missing, private, or
ambiguous, such as a family that shares its name with a constant. The error
names the generated file and line, the module, and the declaration whose
comment holds the link.

A paragraph with a family link can be shared across versions and appears once.
A link that names each version's own declaration, such as
``[`div_euclid_{{ t.name }}`]``, makes its paragraph differ between versions,
so it stays with each version. Keep such links out of paragraphs that should be
shared.

### Document fields

Put field comments directly above the field's attributes, with no blank line
between them:

```jinja2
/// A running total with the number of values added to it.
{{ variant("Total", type=t) }}
public struct Total_{{ t.name }} {
    /// Sum of the values added so far.
    sum: {{ t.wgsl }},

    /// Number of values added so far.
    @align(16)
    count: u32,
}
```

Describe fields here. Field comments
cannot contain `variant(...)` or `unstable(...)` tags.

### Mark unstable APIs

A parent module such as `src/shaders/collections.wesl.j2` can introduce the whole
section. Its `//!` documentation appears before the child modules in the API
reference, and its unstable marker applies to the section heading.

Mark an API that may change incompatibly, for example because a planned WESL
feature could give it a better design, with the `unstable` macro. Pass one
string saying why and what may replace it:

```jinja2
{% from "unstable.j2" import unstable %}

/// Returns the next value.
///
{{ unstable("A better design may come from WESL [const generics](https://github.com/webgpu-tools/wesl-spec/issues/180).") }}
public fn next() -> u32 { ... }
```

- Put it in the doc comment of a public function, struct, constant, override
  or alias, or pass `"//!"` as a second argument to mark a whole module from
  its introduction. Mark a module when all of it may change, and leave its
  items untagged.
- It writes an `@unstable` tag line and a paragraph that starts with the
  standard warning. `nibe doc` hides the tag and adds "(unstable)" to the
  heading.
- Nothing checks that stable code avoids unstable code. Mark a stable-looking
  function unstable too when its signature or behavior depends on an unstable
  API, as `collectives::sort::bucket_rank` does.
- Remove the macro once the API is settled; the style guide asks for current
  behavior only.

## Format and generate

Write templates for people reading the algorithm and Jinja control flow.
Nibe formats every rendered library and test module with wgslfmt.

- Put Jinja block tags on their own lines, indented to match the surrounding
  code. The formatter removes leftover blank lines and fixes indentation.
- Keep a blank line before each declaration in a loop body. The formatter
  does not add separation between declarations.
- Use whitespace control (`{%-`, `-%}`) only when it changes meaningful text,
  such as preventing an empty line from splitting a doc comment.
- Keep comments readable as written; the formatter does not rewrap them.

Rendering errors name the template and offending WESL line. The pinned
formatter does not support `public import` re-exports in generated modules.
Consumer fixtures in `tests/shaders/` are not formatted and may use them.

After editing templates or the registry:

1. Add or update [tests](testing.md) for each supported specialization.
2. Run `cargo run --locked -- generate` and inspect the generated WESL.
3. Run `cargo run --locked -- doc`, so the reference's source links match the
   generated line numbers. Commit the generated reference too.
4. Run the [contributor checks](index.md#check-your-change).

Library `.wesl.j2` files map to `.wesl` files under `shaders/`, preserving
subdirectories. Test templates render separately and stay out of that tree.

Add new top-level reference sections to `docs/SUMMARY.md`. To preview the
book, install the mdBook version listed in the repository README and run
`mdbook build`; the output is in `target/book/`.

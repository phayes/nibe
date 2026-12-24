# Nibe architecture

[Contributor guide](index.md)

Nibe separates shader authoring from shader consumption. Contributors write
MiniJinja templates; the Rust CLI generates concrete WESL modules. Applications
import those modules without depending on the CLI, its template engine, or its
GPU test runner.

## Source and generated library

The four main paths are:

- `src/shaders/`: library templates, shader test templates, and shared includes.
- `src/types.toml`: the scalar, vector, matrix and sampled texture registry.
- `shaders/`: generated, committed library modules, with the shader tests
  rendered beside them as `*.test.wesl`.
- `src/`: the Rust CLI and supporting tooling.

`wesl.toml` names `shaders/` as the WESL root. Specialization happens offline
by type; workgroup sizes are supplied at pipeline creation through the
`workgroup::context` module of the [`workgroup`](https://phayes.github.io/workgroup/)
package, which Nibe depends on. See [writing templates](writing_shaders.md) for
module organization and helpers, and [workgroup integration](../workgroup.md)
for the pipeline contract.

The registry holds reusable facts about types. Each template selects the types
its operation supports. This keeps operation-specific rules next to the
algorithm while allowing literal formatting and type queries to share one
validated source of truth.

## CLI and generation

[`src/main.rs`](../../src/main.rs) dispatches the commands defined in
[`src/cli.rs`](../../src/cli.rs). Repository discovery is handled by
[`src/repository.rs`](../../src/repository.rs). Commands find the repository
from the current directory and its ancestors, and return nonzero on failure.

[`src/generate.rs`](../../src/generate.rs) discovers and renders templates.
[`src/types.rs`](../../src/types.rs) loads and validates the registry;
[`src/query.rs`](../../src/query.rs) and
[`src/literal.rs`](../../src/literal.rs) provide template helpers. MiniJinja
runs with strict undefined-variable handling. Each rendered module is then
formatted by wgslfmt, the formatter from wgsl-analyzer, pinned to one commit as
a git dependency. All commands render through this one path, so `generate`,
`check`, `doc`, and `emit-wgsl` all see the same formatted WESL.

The generator owns the entire output tree. It renders a complete temporary
tree, then updates changed files and removes obsolete ones. Output uses UTF-8
with LF endings and a generated-source header, without timestamps or
machine-specific paths.

Render errors leave existing output untouched; unchanged files retain their
modification times. The final update is not transactional against I/O failures
or concurrent generators. Template and output trees cannot contain symlinks.

## Library documentation

`nibe doc` renders the current library templates and parses the WESL to
extract public constants, pipeline overrides, type aliases, struct
declarations, and function signatures. It
combines source `///` and `//!` comments with family and type or dimension metadata emitted by
the `variant()` template helper, then writes a deterministic Markdown reference
under `docs/lib/`. Each module lists its constants, pipeline overrides and type
aliases, then its structs, then its functions. Common paragraphs appear once per family; type-specific paragraphs
remain with their variants. Each module links to its generated `shaders/` module on GitHub, each
family to the line of its first version there, and
each variant to its own line there. The links point at `master`.
See [documenting function families](writing_shaders.md#group-variants),
[documenting structs](writing_shaders.md#document-fields) and
[linking to other items](writing_shaders.md#link-to-other-items) for
authoring guidance.

[`src/doc.rs`](../../src/doc.rs) builds the reference in stages. It parses
every module, groups structs and functions into families, and indexes every
link target before it renders any page. A target is a public function,
struct, constant, override, alias, or family. Each target gets an explicit,
lowercase anchor made from its module path, kind, and name, such as
`math-integer-division--fn-div_ceil_u32`. The anchor does not depend on
declaration order or the "(unstable)" label, and anchors that would collide
are rejected. Families, constants, overrides and aliases have their anchor in
an empty `<div>` before the heading. A version's anchor is the `id` of its
variant panel, so the book's script can open the right type or dimension tab. Anchors are
lowercase because GitHub lowercases ids when it renders Markdown, and adds a
`user-content-` prefix to them.

[`src/doc/links.rs`](../../src/doc/links.rs) finds symbol links with
pulldown-cmark, the Markdown parser mdBook uses. It reads byte offsets
rather than re-rendering, so `nibe doc` rewrites only each link's destination
to a relative `.md` link with a fragment, and leaves the rest of the text
unchanged. Links resolve before family paragraphs are compared, so shared
paragraphs still appear once. `nibe check` runs the same build on the committed
`shaders/` tree without writing anything, and both commands fail with every
broken link before any output changes.

[`src/doc/numbers.rs`](../../src/doc/numbers.rs) also reads pulldown-cmark
offsets, to turn plain-text numbers in prose, such as `2^-31` or `1.7e38`, into
inline math as each paragraph is written. Code spans, code blocks and existing
math are left as they are.

`book.toml` and `docs/SUMMARY.md` configure mdBook rendering into
`target/book/`. The assets in `docs/assets/` typeset math, show a number's
decimal value when a reader hovers over it, add progressive type and dimension
tabs and move source links into their headings as icons, without changing the
Markdown output. When changing these assets, check keyboard navigation, fragment
links, and the copy and source controls in a browser. All
variants should remain visible without JavaScript and when printing.

## Validation and GPU execution

[`src/check.rs`](../../src/check.rs) compares generated output with the
committed `shaders/` tree, checks the documentation as `nibe doc` would build
it (doc tags, families, anchors, and symbol links), and links
each consumer fixture under `tests/shaders/`. It needs no GPU and does not run
Naga. [`src/shader.rs`](../../src/shader.rs) provides shared WESL linking;
[`src/resolver.rs`](../../src/resolver.rs) mounts `nibe_gpu`, the package being
linked, and the `workgroup` package, and makes a package imported by both a
consumer and Nibe resolve to one copy. Fixtures exercise entry points, resource
bindings, and consumer imports.

Shader tests are compiled and run by the [niffer](https://github.com/phayes/niffer)
command-line tool, configured by [`niffer.toml`](../../niffer.toml). It reads the
rendered `shaders/**/*.test.wesl` files and describes the suite: a `plain` mode
and a `subgroups` mode, the required and optional workgroup sizes, and
`workgroup::context::WORKGROUP_SIZE` set to each test's workgroup size. It finds
the `workgroup` package through Cargo, and its `[compile]` section links and
validates every fixture in `tests/shaders/` in both modes without running it.

- `niffer check` validates every test configuration and fixture with Naga,
  without a GPU.
- `niffer test` also runs the tests on the GPU. GPU runs report the
  `subgroups` mode as skipped on adapters without subgroup support.

Many library functions pass pointers into functions, which needs WGSL's
`unrestricted_pointer_parameters` language feature. Released Naga does not
support it yet ([gfx-rs/wgpu#5158](https://github.com/gfx-rs/wgpu/issues/5158)),
so niffer is built on a wgpu fork that does. Nibe itself uses released wgpu;
its Rust GPU tests that reach such functions are marked `#[ignore]` until Naga
supports the feature. For shader authors, [writing tests](testing.md) describes
the supported test format and execution behavior.

[CI](../../.github/workflows/ci.yml) runs formatting, Clippy, the Rust tests
that need no GPU, `nibe check`, and `niffer check`. It runs no GPU tests: the
Rust GPU tests and `niffer test` must be run locally on a machine with a GPU
adapter. Passing CI establishes that the code builds and the shaders validate,
not that they compute correct results.

The CI and Tint workflows do not run on pushes, pull requests or release tags.
Start them by hand from the repository's Actions tab, or with
`gh workflow run ci.yml` and `gh workflow run tint.yml`.

### Checking with Tint

Naga, which niffer uses, accepts some shaders that
Tint, the WGSL compiler in Chrome and Dawn, rejects. The main case is a barrier
that not every invocation reaches. A second workflow,
[Tint](../../.github/workflows/tint.yml), compiles the exported shaders with
Tint to catch these errors. It performs compilation checks only.

- `nibe emit-wgsl <dir>` ([`src/emit.rs`](../../src/emit.rs)) resolves imports
  for library modules and consumer fixtures. It writes WGSL under `plain/`
  with the `subgroups` feature off and under `subgroups/` with it on.
  Tint cannot compile wgpu extensions such as ray queries. The exporter
  skips shaders that enable them, even through an import. After a successful
  export, both `nibe emit-wgsl` and `nibe check --tint` print a `SKIP` line
  for each omitted path. A passing Tint check covers only the exported files.
- `niffer export-wgsl <dir>` writes every shader test module the same way,
  under `plain/` and `subgroups/`, with workgroup sizes left as `override`
  declarations without values.
- [`tools/tint-check/check.py`](../../tools/tint-check/check.py) compiles each
  file in headless Chrome, using a software adapter, so no GPU is needed. It
  adds the `enable subgroups;` directive to files under `subgroups/`, which
  Tint requires and Naga does not yet accept.

To run it locally, with Python 3.8 or later and Chrome or Chromium installed:

```sh
cargo run --locked -- emit-wgsl target/wgsl
python3 tools/tint-check/check.py target/wgsl
niffer export-wgsl target/wgsl-tests
python3 tools/tint-check/check.py target/wgsl-tests
```

Use a new or empty output directory, since leftover files are checked too. Set
`CHROME` to choose the browser executable. The exit status is `0` when every
file compiles, `1` when a shader has an error, and `2` when the check could not
run or cannot be trusted, such as when Chrome or its adapter is missing. A
status of `2` in CI points at the runner.

Library modules have no entry points, so the fixtures and tests are what expose
uniformity errors. Add a fixture under `tests/shaders/` for any pattern that
only Tint can reject.

#### Checking with a local Tint build

`nibe check --tint` ([`src/tint.rs`](../../src/tint.rs)) runs the same
check without Chrome, using a `tint` executable built from
[Dawn](https://dawn.googlesource.com/dawn). It first confirms that the
executable compiles a valid shader and rejects a barrier that only some
invocations reach, and stops if either fails. After the usual `nibe check`, it
exports the library modules and fixtures as WGSL to a temporary directory,
adds `enable subgroups;` to the `subgroups/` files, and compiles each file
with `tint --format wgsl`. It does not check the shader tests. A Tint
that hangs also hangs the check; there is no timeout.

To build `tint` with CMake, Ninja, Python 3, Go, and a C++20 compiler:

```sh
git clone --depth 1 https://dawn.googlesource.com/dawn
cmake -S dawn -B dawn/out/Release -GNinja -DCMAKE_BUILD_TYPE=Release \
  -DDAWN_FETCH_DEPENDENCIES=ON -DDAWN_BUILD_SAMPLES=OFF -DTINT_BUILD_TESTS=OFF
ninja -C dawn/out/Release tint
```

Then put `dawn/out/Release/tint` on `PATH` and run `nibe check --tint`, or
pass its location with `nibe check --tint <PATH>`. Tint's WGSL support changes
with each Dawn commit, so a local build can disagree with the Chrome release
that CI uses. CI keeps the Chrome-based check above.

## Shader primitives and host coordination

The library exposes reusable operations without fixing an application's
bindings or host GPU API. Invocation-local functions and workgroup collectives
can be composed within a shader. Device-wide algorithms may also need multiple
kernels, temporary buffers, and host scheduling.

The [Rust planner](https://github.com/phayes/nibe/blob/master/crates/nibe_gpu/src/plan.rs) and
[TypeScript planner](https://github.com/phayes/nibe/blob/master/ts/src/scan.ts) calculate the same workspace size,
workgroup scratch requirement, uniform bytes and ordered dispatches for a
[device scan](../tutorial/scan.md). Both run without a GPU. The application
owns the buffers, entry points, bindings and command submission.
[Shared test cases](https://github.com/phayes/nibe/blob/master/tests/plans/scan.json) specify the expected schedule
and errors independently of either implementation.

## Distribution boundary

[`src/package.rs`](../../src/package.rs) builds the `nibe_gpu` WESL package for
each package manager. Both commands first run `nibe check`, then package the
committed `shaders/` tree under `target/nibe-package/`. Neither publishes;
each ends by printing the exact `cargo publish` or `npm publish` command to
run next.
Both packages ship the shaders and host planner. Downstream applications
need neither the CLI nor the template engine. Both take their version from
`Cargo.toml` and ship `LICENSE-MIT`, `LICENSE-APACHE`, and the README in
[`src/package/README.md`](../../src/package/README.md). Third-party notices
stay in the module sources, which both packages ship unchanged. The manifests,
the npm `wesl.toml`, and the crate's `src/lib.rs` are rendered from the
MiniJinja templates beside that README; `metadata.j2` holds the description,
license, repository, and homepage both manifests share.

- `nibe package cargo` stages a crate named `nibe_gpu` in
  `target/nibe-package/cargo/` and runs `cargo package`, which also builds it.
  The Rust `wesl` crate does not read dependencies from `wesl.toml`; it links
  only packages registered in code. So the crate's generated `src/lib.rs`
  exposes `nibe_gpu::nibe_gpu::PACKAGE`, a `wesl::package::StaticPackage` whose
  modules read the staged `.wesl` files with `include_str!`. That path matches
  what `wesl`'s package generator emits for dependencies, so another WESL
  crate can depend on Nibe. The crate depends on `wesl` and `workgroup`, lists
  `workgroup::workgroup::PACKAGE` as its package dependency, and has no build
  script. The packager copies `crates/nibe_gpu/src/plan.rs` into the staged
  crate so both the published and git crates expose `nibe_gpu::plan`.
- `nibe package npm` stages `target/nibe-package/npm/`, runs
  `wesl-packager --multiBundle` through `npx`, and archives the result with
  `npm pack` into `target/nibe-package/`. Before bundling, it runs
  `npm install` so the packager can resolve imports of the `workgroup` npm
  package, which `package.json` lists as a dependency. It needs Node.js 20 or
  later and network access. Each module becomes its own bundle, exported as
  `nibe_gpu/<module path>`. In single-bundle mode, `wesl-packager` 0.7.30 fails on
  the whole library (about 1.4 MB) because its formatter, Biome, ignores the
  output file; smaller subsets bundle fine. `package.json` declares its `./*` export
  before the packager runs, so bundles that import other Nibe modules import
  those modules' bundles. wesl-js 0.7.31 cannot parse `public` or `private`
  and treats every declaration as public, so the staged copy drops those
  keywords from declarations and imports. Comment lines are left unchanged.
  After bundling, the packager runs `npm ci` in the private [TypeScript
  project](https://github.com/phayes/nibe/blob/master/ts/package.json) and compiles its JavaScript and declarations
  into `dist/host/`. The package root exports the host API. It requires no
  WebGPU declarations or additional runtime dependencies.

For path and git dependencies, [`crates/nibe_gpu`](../../crates/nibe_gpu)
is a crate named `nibe_gpu` whose build script packages the committed
`shaders/` tree with `wesl`'s `PackageBuilder`, so it always matches the
checkout and needs no staging. It exposes the same
`nibe_gpu::nibe_gpu::PACKAGE` path as the published crate. Its build script
registers the `workgroup` package as a dependency. Its tests check that a
consumer and Nibe share one `workgroup` package when linked.

The CLI and the path crate share the root Cargo workspace and lockfile.
From the repository root, run `cargo test --locked -p nibe_gpu` to test
the library or `cargo doc --open -p nibe_gpu` to browse its Rust API.
The staged publication crate stays outside the workspace so Cargo verifies
it independently. Keep the path crate's version in step with the root
`Cargo.toml`.

Neither package is tested automatically in a clean consumer project. See the
[roadmap](https://github.com/phayes/nibe/blob/master/docs/dev/roadmap.md) for outstanding distribution work.

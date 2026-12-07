<p align="center">
  <img src="https://raw.githubusercontent.com/phayes/nibe/master/misc/nibe.svg" alt="Nibe logo" width="250">
</p>

Nibe is a library of reusable algorithms, data structures, and mathematical
functions for GPU shaders. It covers everyday operations such as hashing,
interpolation, and random number generation, as well as geometry, noise,
statistics, and cooperative algorithms such as workgroup reductions, scans,
and sorting.

You use Nibe by importing functions into your own WESL shaders. The WESL
linker combines your code and the library functions it uses into WGSL, which
you load through your GPU API. Nibe is independent of any engine or host
GPU API; your application owns its shader entry points, resources, and
dispatches.

The library is designed to let small operations compose into larger kernels.
Functions document their supported types, input requirements, numerical
behavior, and execution rules. Cooperative operations share conventions for
workgroup configuration, invocation context, and temporary memory, so they
can work together within the same shader.

## Stability

Nibe is pre-release software. Expect major revisions and breaking API changes
as WESL evolves, especially around generics and application overrides that
let applications override constants and globals. The current API is not a
long-term compatibility guarantee; upgrading Nibe may require changes to
your shaders and host integration.

## How to read this book

Start with **Getting started** and **Workgroup integration**. These are the
recommended reading for understanding the unifying concepts used throughout
Nibe. Then use the library reference as you build.

1. **[Getting started](getting-started.md)** walks through adding Nibe to
   your project and importing your first functions. Follow the tutorials in
   order: [First shaders](tutorial/first_shaders.md),
   [Workgroup configuration](tutorial/workgroups.md), and
   [Subgroups](tutorial/subgroups.md). They move from independent function
   calls to cooperation across a workgroup and optional subgroup support.
2. **[Workgroup integration](workgroup.md)** explains the shared foundation
   in more depth: how the host configures workgroup dimensions, how invocation
   context reaches library functions, and how algorithms share scratch memory.
   Read it when connecting Nibe's cooperative operations to your application,
   and return to it when configuring pipelines or composing kernels.
3. **[Library reference](lib/README.md)** is organized by domain. Browse for
   the operations you need, then check each function's supported types and
   contract before calling it. You can read these sections in any order;
   there is no need to work through the reference from beginning to end.

Keep [Known issues](known_issues.md) nearby when checking behavior on your
target platform. It records compiler and platform defects that can affect
documented guarantees and identifies the affected functions.

## Working on Nibe

To add functions, improve documentation, or change the tooling, start with
the [contributor guide](contributing/index.md). It links to the development
workflow and guides for shader templates, contracts, tests, and architecture.
Nibe includes Rust tools for generating, validating, testing, and documenting
the library.

The [roadmap](dev/roadmap.md) describes planned work. Use the tutorials and
reference for what the library supports today.

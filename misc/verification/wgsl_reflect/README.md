# Race checking with wgsl_reflect

These scripts run Nibe's consumer fixtures through the data-race detector of
[wgsl_reflect](https://github.com/brendan-duncan/wgsl_reflect), a WGSL
interpreter written in JavaScript. The detector runs every invocation of one
workgroup together on the CPU, pausing all of them at each barrier. It reports
two invocations that access the same memory, with no barrier for that memory's
address space between them, when at least one of them writes:
`workgroupBarrier()` orders only `var<workgroup>` memory and `storageBarrier()`
only storage buffers.

The detector is only as reliable as the interpreter's arithmetic, so each run is
repeated on a real GPU and the output buffers are compared. Trust a run's race
result only when its output matches the GPU.

This is an experiment and needs the fork described in
`/opt/wgsl_reflect/NIBE_HANDOFF.md`, which holds the current status, known gaps
and next steps. Released wgsl_reflect lacks the fixes these scripts rely on.

## Requirements

- Node.js 22. The default Node 18 is too old; with nvm, run
  `source ~/.nvm/nvm.sh && nvm use 22`.
- A built checkout of the wgsl_reflect fork (branch `nibe-race-fixes`), with
  `npm install` and `npm run build` run in it. The scripts look for it at
  `/opt/wgsl_reflect`; set `WGSL_REFLECT_DIR` to use another path.
- A GPU for the comparison. It runs through Dawn, from the fork's `webgpu`
  dependency.

## Running

From the repository root, export the fixtures as WGSL with imports resolved:

```sh
cargo run --locked -- emit-wgsl verification/wgsl_reflect/emit
```

Then, from this directory:

```sh
node sweep.mjs          # every fixture, both modes, workgroup sizes 1, 3, 64; writes sweep.jsonl
python3 summarize.py sweep.jsonl
node case.mjs emit/plain/fixtures/scan_offsets.wgsl main 64   # one run; prints JSON
```

### Nibe's shader tests

The workgroup tests in `src/shaders/**/*.test.wesl.j2` can be race-checked
too. Each test's `@expects` value is the check that the interpreter ran it
correctly, so no GPU is needed. This needs a niffer whose `export-wgsl` writes
a `.tests.json` manifest beside each module (niffer branch
`export-test-manifest`, at `/opt/niffer`). From the repository root, after
`nibe generate`:

```sh
/opt/niffer/target/release/niffer export-wgsl verification/wgsl_reflect/tests-export
```

Then, from this directory:

```sh
node sweep_tests.mjs    # every workgroup test in plain mode at sizes 3 and 8, and 64 for tests with storage buffers; writes tests_sweep_plain.jsonl
node sweep_tests.mjs tests-export subgroups   # the same in subgroups mode; writes tests_sweep_subgroups.jsonl
python3 summarize_tests.py
node test_module.mjs tests-export/plain/package/collectives/sort.wgsl 3,8   # one module; prints JSON per test and size
```

Each test runs its `@setup` steps and then the test through `detectRaces`, on
fresh `@buffer` allocations shared by the steps, with the manifest's override
values. A run reports `races` and `sites` (`step: buffer function@line /
function@line`), `pass` and `wrongLanes` (lanes whose result differs from
`@expects`), and `threw`, `errors` and `console` as for fixtures. Tests that
run on a single invocation are skipped, since they can't race.
`summarize_tests.py` trusts a race result only when the run was clean and every
lane passed.

### Fixture runs

Each run of `case.mjs` reports:

- `races`: how many conflicting access pairs were found, with `raceSites` as
  buffer@line/line.
- `errors`: detector errors, such as invocations reaching different barriers.
- `console`: interpreter messages. Treat any as a failure of that run.
- `threw`: a crash in the interpreter.
- `gpu`: `"ok"`, an error message, or `CRASH` (Dawn sometimes crashes; retry).
- `mismatch`: output words that differ between the interpreter and the GPU.

## Files

- `case.mjs`: runs one fixture entry point at one workgroup size.
  - It fills every storage buffer with small inputs.
  - It applies input rules for fixtures whose preconditions random data
    breaks, currently `bucket_rank_scatter`.
  - It runs `detectRaces`, then the same dispatch on the GPU, and compares the
    two.
- `gpu.mjs`: dispatches a compute shader through Dawn and reads every buffer
  back.
- `sweep.mjs`: runs `case.mjs` for every fixture, mode and size, each in its
  own process with a time limit.
- `summarize.py`: tabulates `sweep.jsonl`.
- `test_module.mjs`, `sweep_tests.mjs` and `summarize_tests.py`: the same for
  Nibe's shader tests, from a niffer export in `tests-export/`.
- `controls/sort_multitile.mjs`: runs `detectRaces` on a sort_segment fixture,
  or an edited copy of one, with a 10-key segment at workgroup size 3, so the
  sort spans several tiles and its `storageBarrier()` calls matter. Prints the
  race count, race sites and sorted output.

`summarize.py` counts a run with detector `errors` or any `console` output as
a failure, whatever its race count, and lists those runs' first messages.

## Limits

- Only one workgroup is dispatched.
- Subgroups behave as single-lane in the interpreter.
- `read_write` buffers start zeroed, so a GPU match can be a comparison of
  zeros, and stores that depend on that data may not run.
- Output is compared word for word, so a fixture whose output order depends on
  which lane wins an atomic, such as `id_counter_compaction`, mismatches at
  larger sizes without being wrong.

See the handoff file for the full list.

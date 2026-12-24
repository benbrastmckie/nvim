# The Nine-Stage Port Pipeline

A module-by-module shell-to-TypeScript port follows the same nine stages every time. Stages 1-3
are per-module setup; 4-9 are the implementation phase sequence a single module task runs
through, in order, each stage its own committed phase (see `shared-registration-census.md` and
the port-planning context on phase sizing for why each stage is its own commit).

| # | Stage | What it produces |
|---|---|---|
| 1 | **Governing record first** | A layering table, a subprocess policy, a test strategy, a budget table, a gate, and a migration order -- all ruled before any module task runs. See `standards/module-map-schema.md` for the layering table's own schema. |
| 2 | **Machine-readable layering** | The module map itself (`module-map.json` or the target repository's equivalent): layer names, per-module `imports` and `import_layers`, with the import-direction invariant. |
| 3 | **Research reads the reference revision** | The algorithm and its behaviour cases, read via `git show <rev>:<path>` against a named reference revision -- never the live tree, which an early-deletion task may already have emptied. |
| 4 | **Pure core first** | Types, vocabularies, and pure decision functions -- the lowest layer, no I/O. |
| 5 | **Read, then decide, then apply** | The operation split into reading, deciding, and writing phases, each separately committed. |
| 6 | **End-to-end on a real-size fixture** | The operation whole, plus its failure paths, exercised against a *generated* real-size fixture -- never a copied one (see `test-strategy-translation.md`). |
| 7 | **Native wiring plus composition** | The module wired into the native entry point, with the composition site updated to prefer the native implementation. |
| 8 | **The shell-backed side removed** | The entry struck from the shell-operations list, its argument-parsing helper and its shell-side tests deleted -- in the same task that lands stage 7, never deferred. See `shell-native-seam.md` for the mechanism that makes this safe. |
| 9 | **Benchmark, then docs, then the gate** | A benchmark entry plus its budget-registry row; a module README carrying the carried/dropped case list; the full verification battery. |

## Why Stage Order Matters

Stages 4-6 build and prove the native replacement in isolation, before stage 7 makes it load-
bearing and stage 8 removes the fallback. Reversing 7 and 8 -- wiring the native side in without
removing the shell side in the same task -- leaves both implementations live simultaneously with
no forcing function to ever finish the removal; a port that defers stage 8 systematically never
completes it.

## Evidence on Timing

Code-side stages (4-8) typically run a few minutes each per sub-phase; the closing trio (stage 9)
is frequently the longest and the one most likely to be interrupted mid-run by a dropped
dispatch -- which is exactly why the port-planning discipline places it as separate, individually
committed phases rather than one large closing phase (see the port-planning context on
dropped-dispatch survival).

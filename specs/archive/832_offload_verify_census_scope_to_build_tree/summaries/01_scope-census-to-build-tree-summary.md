# Implementation Summary: Task #832

- **Task**: 832 - Scope the offload verify step's process census to the corroborating build's own process tree, and preserve the verify step's outputs on success as well as on failure
- **Status**: [COMPLETED]
- **Started**: 2026-12-12T22:50:00Z
- **Completed**: 2026-12-13T01:15:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_scope-census-to-build-tree.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The offload verify step's process census previously matched `lean`/`cvc5` processes by name
across the whole machine with a bare `pgrep -x`, even though the enclosing loop already held the
corroborating build's own pid. This failed a run whenever any unrelated Lean language server was
alive elsewhere on the machine, and the step preserved no evidence on a passing run or on two of
its failure branches. All five plan phases landed: a new sourced census library scoping the
match to the build's own process tree via a `/proc` ppid-chain walk, two mutation-checked tests,
the wiring into `solver-offload-run.sh`, three new `runstate_preserve_evidence` call sites, and
the `cloud-offload.md` correction plus redeploy.

## What Changed

- `agent-system/extensions/solver/scripts/lib/solver-offload-census-lib.sh` — New. Internal
  ancestry helper `_census_is_descendant_of` (walks `/proc/<pid>/stat`'s ppid chain, reading the
  ppid after the LAST `)` in the line) and public entry point `census_descendant_hits <root_pid>
  <name>...`, which counts a `pgrep -x` match as a hit only when it is a descendant of
  `<root_pid>`, emitting `<name> pid=<pid> ppid=<parent> cmdline=<cmdline>` per hit. Header
  records the ppid-walk-vs-cgroup-v2 decision and the walk's re-parenting blind spot.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-census.sh` — New. Test (a): a
  double-fork-detached foreign `lean`-named process registers no hit. Test (b): a genuine
  grandchild-depth descendant registers a hit with pid/parent/cmdline. Both mutation-checked
  (Mutant A: restored bare-pgrep behavior turned (a) RED; Mutant B: hop-limit-1 walk turned (b)
  RED); neither mutant remains.
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — Sources the new library;
  replaced the bare `pgrep -x` sampling loop body with one `census_descendant_hits "$_build_pid"
  lean cvc5` call per sample; `CENSUS_HITS` now derives the short name list from field 1 of each
  record; added three `runstate_preserve_evidence` call sites (`verify-pass`,
  `verify-corroborating-build-failure`, `verify-census-hit`); declared `LOCAL_PINS_LOG=""`
  unconditionally so the three new call sites are safe under this script's `set -u` whether or
  not `check-pins.sh` exists; updated the dry-run echo and surrounding comments.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — Corrected the
  "a passing gate's output and census are not preserved" sentence to name all five distinct
  evidence labels, and the census description to state the descendant-of-build-pid scoping, the
  ppid-walk mechanism, its blind spot, and the cgroup v2 alternative with the reason it was not
  taken.
- `agent-system/extensions/solver/index-entries.json` — `line_count` for the cloud-offload.md
  entry reconciled 973 -> 991 via the narrowed `--only` form.
- `agent-system/extensions/solver/manifest.json` — Registered the two new Phase 1 files in
  `provides.scripts` (found missing by `check-extension-docs.sh` during Phase 5's redeploy).
- Deployed `.claude/` mirrors regenerated via `deploy-headless.sh`.

## Decisions

- Took the `/proc` ppid-chain walk over a cgroup v2 scope: it is the task's own literal FIX text,
  changes nothing about how the corroborating build is launched (a cgroup v2 scope would need a
  `systemd-run --user --scope` wrapper around an already-`flock`-backgrounded invocation), and its
  blind spot (a descendant that re-parents to init) is narrow for this workload since neither
  `lean` nor `cvc5` daemonizes away from a `lake build`.
- `README.md`'s table row and `index-entries.json`'s `summary` field both name "where a replay is
  read from" only at a high level and assert neither the now-corrected "not preserved" claim nor
  the unscoped-census description — reviewed on that test and left unchanged (NO CHANGE
  REQUIRED), recorded explicitly rather than silently skipped.

## Plan Deviations

- **Task 4.4** altered: the plan's "no extra existence guard" instruction addressed
  `runstate_preserve_evidence`'s own best-effort file-argument contract. It did not anticipate
  that `solver-offload-run.sh` runs under `set -u`, and `LOCAL_PINS_LOG` was previously assigned
  only inside an existence-gated block — referencing it unconditionally at the three new call
  sites would have aborted the script with an unbound-variable error whenever `check-pins.sh` did
  not exist. Added `LOCAL_PINS_LOG=""` unconditionally before that block so the variable is always
  bound; the best-effort contract itself is unchanged.
- Beyond the plan's literal task list: found and fixed a shellcheck SC2034 (unused `state` local
  in two functions) and a `test-solver-offload-census.sh` executable-bit regression (the Write
  tool creates files non-executable; `run-all.sh`'s suite auto-discovery requires the exec bit
  and silently `[SKIP]`s a non-executable suite rather than running it) — both caught during
  Phase 5's own verification passes, both fixed and re-verified.

## Verification

- Build: N/A (shell scripts; `bash -n` clean on every edited/new file)
- Tests: `test-solver-offload-census.sh` 2/2 passing, both mutation-checked. The seven
  consumer/baseline suites the plan names
  (`test-orchestrate-build-dispatch.sh`, `test-solver-offload-candidate-check.sh`,
  `test-solver-offload-dispose.sh`, `test-solver-offload-provider-seam.sh`,
  `test-solver-offload-replay-gate.sh`, `test-solver-offload-run-dryrun.sh`,
  `test-solver-offload-runstate.sh`) plus the new census suite: 8 passed, 0 failed, 0 skipped
  (`run-all.sh --jobs 1`, final confirming run).
- `bash .claude/scripts/generate-context-line-counts.sh --check`: CHECK PASSED, no drift.
- `diff` between source-store and deployed mirrors: identical for `solver-offload-run.sh`,
  `lib/solver-offload-census-lib.sh`, `tests/test-solver-offload-census.sh`, and
  `context/project/solver/domain/cloud-offload.md`.
- `bash .claude/scripts/deploy-headless.sh`: final run `[verify-deploy] PASS -- 43 check(s), 0
  failure(s)`, `RESULT=landed_verify_clean`.
- `verify-touched.sh --task-dir ... <this phase's touched paths>`: 101 passed / 1 failed (1
  unrelated transient flake, confirmed non-reproducing standalone — see Follow-ups) out of 102;
  `cloud-offload.md` itself had no suite mapping and was recorded OWED to the once-per-batch
  close in `specs/832_offload_verify_census_scope_to_build_tree/records/full-sweep-owed.jsonl`,
  per the dispatch's Batch Gate Deferral directive.
- Files verified: Yes (all new/modified files read back and confirmed as expected).

## Impacts

- A corroborating build run alongside any other Lean language server process on the machine (for
  example a `lean-lsp-mcp` session) no longer fails the offload `verify` step; only genuine
  descendants of the build's own process count as a census hit.
- Every outcome of the verify step's real-build/census arm (pass, corroborating-build failure,
  census hit, plus the two pre-existing gate-refusal branches) now leaves its gate output, gate
  mappings, pin log, build log, and census result in the durable run record under a distinguishing
  label — a passing witness is no longer evidence-free.

## Follow-ups

- Two transient suite failures were observed during this dispatch under load from concurrent
  sibling `/orchestrate` dispatches on this shared tree, neither reproducing standalone or under
  `--jobs 1`, and neither touching any file this task edited: `test-solver-offload-run-dryrun.sh`
  case (21) (swap-provisioning `/proc/swaps` assertion) under `--jobs auto`, and
  `test-lint-state-writer-boundary.sh` (a Python JSON-write-boundary lint) inside the 102-suite
  `verify-touched.sh` scoped run. Both recorded in `issues.jsonl`, class `foreign-flake`. No
  action needed on this task; flagged in case either recurs on an unrelated task.

## References

- `specs/832_offload_verify_census_scope_to_build_tree/plans/01_scope-census-to-build-tree.md`
- `specs/832_offload_verify_census_scope_to_build_tree/reports/01_scope-census-to-build-tree.md`
- `specs/826_offload_replay_artifact_pinning/records/replay-witness.md` (the measured defect this
  task fixes)

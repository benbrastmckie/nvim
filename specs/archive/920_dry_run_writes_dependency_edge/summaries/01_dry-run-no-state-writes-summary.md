# Implementation Summary: Task #920

- **Task**: 920 - Stop `orchestrate-cycle-plan.sh --dry-run` from writing to the task store
- **Status**: [COMPLETED]
- **Started**: 2026-12-23T19:00:00Z
- **Completed**: 2026-12-24T06:55:00Z
- **Effort**: ~3 hours (resumed from a session-restart interruption partway through Phase 1)
- **Dependencies**: None
- **Artifacts**: plans/01_dry-run-no-state-writes.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`auto_serialization_edge()` in `orchestrate-cycle-plan.sh` called `update-task-status.sh
--depends-on-add` unconditionally, so a documented-as-read-only `--dry-run` over a colliding
in-batch task pair wrote a durable `dependencies[]` edge to the live `specs/state.json`. Phase 1
adds a `dry_run` guard that reports the proposed edge and returns before the write, backed by a
failing-first fixture; Phase 2 adds `--state-file` support to `update-task-status.sh` so a live
run pointed at a non-default state file routes its edge write there instead of the hardcoded
live path.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` -- `auto_serialization_edge()`
  gained a `dry_run` branch (between the existing `already_edged` pre-check and the live write)
  that emits a `DRY-RUN-EDGE` report line naming both task numbers and the overlapping path, then
  returns before reaching `update-task-status.sh`. The live arm now passes
  `--state-file "$STATE_FILE"` to that call.
- `agent-system/extensions/core/scripts/update-task-status.sh` -- new `--state-file=<path>` flag
  (equals-joined, matching this script's existing single-token `for arg in "$@"` arg-parsing
  convention) overrides the global `$STATE_FILE` this whole script reads from, not just one write
  call. Threaded through all 9 `state-write.sh` call sites in `update_state_json()`; `--regen-todo`
  is now passed conditionally (only when the resolved target is the default live path), since
  `state-write.sh` hard-refuses `--regen-todo` combined with a non-default `--state-file`.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` -- Group 6b
  (failing-first: a colliding-pair `--dry-run` leaves the `specs/` tree byte-identical and
  reports the proposed edge, never an `AUTO-EDGE` line) and Group 48 Case F (a live run pointed
  at a non-default `--state-file` target adds the edge there, with the sandbox's own
  default/live `state.json` byte-identical across the run).

## Decisions

- Guarded at the SUT's own call site inside `auto_serialization_edge()`, not inside the callee
  (`update-task-status.sh`'s `--depends-on-add` write), keeping the fix in this task's declared
  territory.
- `--state-file` is a general, script-wide override (affecting every read and write
  `update-task-status.sh` makes), not a narrow passthrough wired only into the one
  `--depends-on-add` call path -- a half-wired flag that silently used the live default for 8 of
  9 write branches would be a footgun for any future caller combining `--state-file` with a
  different flag.

## Plan Deviations

- **Task 2.2** (`--state-file` flag syntax) altered: `--state-file=<path>` (equals-joined)
  rather than the space-separated `--state-file <path>` form `orchestrate-cycle-plan.sh` and
  `state-write.sh` both use, because `update-task-status.sh`'s own arg loop is a single-token
  `for arg in "$@"` with no lookahead/shift -- every other flag on this script already uses the
  same `=`-joined convention for the same structural reason.

## Verification

- Build: N/A (shell scripts)
- Tests: `test-orchestrate-cycle-plan.sh` and `test-update-task-status.sh` both green when run
  directly from the source store (the authoritative evidence, per the plan's own Risk
  Mitigation, since the deployed `.claude/` mirror was stale for `core` for most of this
  dispatch). A final direct, un-wrapped run of `test-orchestrate-cycle-plan.sh` (bypassing
  `run-all.sh`'s 600s per-suite ceiling, which a concurrent sibling's own additions to the same
  file had pushed the combined suite past under heavy concurrent load) completed in ~766s with
  748 passed, 0 failed -- confirming this task's additions coexist correctly with a concurrent
  sibling's own test additions to the same file.
- `verify-touched.sh` (the dispatch's Batch Gate Deferral narrowing for Phase 2's declared `full`
  tier) was run twice against the stale deployed mirror; both runs' only "NEW" failures were a
  suite-level contamination/baseline-vs-final `specs/`-tree self-check tripped by unrelated
  concurrent sibling tasks writing to `specs/` during the run, never a functional assertion.
- Final `deploy-headless.sh` run landed successfully; `verify-deploy.sh`'s fast-gate set reported
  3 failures, none attributable to this task (two are "deployed script content drift" findings
  for `deploy-headless.sh`/`test-deploy-orphans.sh`, both currently mid-edit by a different,
  unrelated concurrent sibling task; the third, `lint-scoped-commit-boundary.sh`, was explicitly
  flagged by the tool itself as load-correlated contention). Confirmed by direct `grep` that the
  deployed copies of all three of this task's own touched files correctly reflect its edits.
- Files verified: Yes.

## Impacts

- An operator or agent running `orchestrate-cycle-plan.sh --dry-run` over a multi-task batch can
  now trust that nothing is written to `specs/state.json`, matching the documented contract in
  `commands/orchestrate.md` and `skill-orchestrate/SKILL.md` -- the dry-run preview still reports
  the edge a live run would add.
- `update-task-status.sh` now supports pointing an entire invocation (every read and write) at a
  non-default state file via `--state-file=<path>`, available to any future caller needing an
  isolated target, not only this one call site.

## Follow-ups

- None for this task's own declared scope. Two observations surfaced during this dispatch may be
  of interest to other in-flight work: (1) `test-orchestrate-cycle-plan.sh` now reliably exceeds
  `run-all.sh`'s hardcoded 600s per-suite timeout under concurrent batch load even on a clean
  pass -- directly relevant to concurrent sibling task 907's own scope (flaky suites under
  concurrent sweep); (2) two concurrent sibling tasks' own scoped commits each absorbed one of
  this task's own file-level edits (to `update-task-status.sh` and to
  `test-orchestrate-cycle-plan.sh`) because `git add <path>` stages whatever is currently on
  disk for that path, not a hunk-level subset -- both were verified intact post-merge, but this
  is a standing hazard whenever two tasks are concurrently dispatched against the same declared
  file.

## References

- `specs/920_dry_run_writes_dependency_edge/plans/01_dry-run-no-state-writes.md`
- `specs/920_dry_run_writes_dependency_edge/progress/phase-1-progress.json`
- `specs/920_dry_run_writes_dependency_edge/progress/phase-2-progress.json`
- `specs/920_dry_run_writes_dependency_edge/issues.jsonl`

# Implementation Summary: Task #879

- **Task**: 879 - slice: append a milestone to a series while an earlier slice is in review
- **Status**: [COMPLETED]
- **Started**: 2026-12-17T17:18:00Z
- **Completed**: 2026-12-17T17:57:00Z
- **Effort**: ~40 minutes
- **Dependencies**: None
- **Artifacts**: plans/01_append-milestone-to-series.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added an APPEND path to `/slice`: a milestone that completes while an earlier slice is in review
can now be stacked on it, with the existing series document gaining exactly one slice and nothing
already in it changing. The work landed in two source-store files under
`agent-system/extensions/git/` plus a redeploy; no change to `slice-series.sh` was needed,
because the script already admits an append candidate, stacks it through the existing
`depends_on`/`ss_resolve_unmerged_base` edge, and reports a drifted locked slice without
rebuilding it.

## What Changed

- `agent-system/extensions/git/commands/slice.md` — four edit sites: a new `STEP 4c` append arm
  (candidate built as a jq add over the durable document's own bytes, path derivation by
  subtraction with `_ss_path_matches_glob` semantics, full-overlap pre-approval stop, stacking on
  the last unmerged slice that has a commit, mandatory `build --only <new-id>`, work-ref
  bookkeeping, one approval); `STEP 5`'s Decision D8 site branched from a terminal STOP into an
  append-or-refuse decision that prints the locked-slice diagnosis on both branches; a new FIRST
  bullet in `STEP 6` item 3 computing the ready-and-undeclared milestone set in the command file
  with no `slice-series.sh next` call; and a shared-path disclosure block below `STEP 4`'s
  proposal table and above the approve question.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — two fixture helpers
  (`append_slice`, `install_open_sliceA`), six behavioural cases (append happy path, two exit-29
  refusals at the append call shape, drift, directory-shaped overlap refusing 24, full overlap),
  and six static assertions over the command file's new arms.
- `.claude-extensions.json` and the regenerated `.claude/**` deploy tree — rewritten by
  `deploy-headless.sh`.

## Decisions

- The full-overlap disposition is a command-file pre-approval stop, not a script refusal
  (plan Decision D-1). Case (f) pins the unchanged script-level behaviour it rests on: `check`
  still passes `files=0 lines=0` and `build --only` still writes an empty commit.
- Exit 29 was not widened to cover a locked slice's `state`, `request_url`, `ref`, or `commit`
  (plan Decision D-2). The hazard is closed structurally for this arm instead — the candidate is
  a jq add over the durable document's own bytes, and case (a) asserts the locked slice's full
  record byte-identical before and after.
- The ready-and-undeclared filter lives in the command file, not as a fourth predicate in
  `milestone-maturity-lib.sh` (plan Decision D-3), and the continue-step entry point is a new
  `STEP 6` bullet rather than an edit to a `declared=no` branch that does not exist on that path
  (plan Decision D-4). The single existing `slice-series.sh next` invocation is untouched, and a
  static assertion pins its count at one.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A
- Tests: `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` — **176 passed,
  0 failed, exit 0**, a true read after the redeploy. Plan-time baseline was 164; the twelve new
  cases are the six behavioural plus six static assertions.
- Gates 3 (doc-lint), 5 (content-hash equality) and 13 (whole-tree orphans): **all PASS** after
  the redeploy. Gate 3's single `core` drift and gate 5's two `core` content differences recorded
  in the plan's baseline table are cleared by the regeneration, as predicted.
- `deploy-headless.sh` reported `RESULT=landed_verify_clean` with its own `verify-deploy`
  reporting 43 checks, 0 failures.
- Scoped batch-stage discharge: `verify-touched.sh --task-dir ... <three touched paths>` was run
  as this phase's narrowed verification; the complete gate set is deferred to the
  once-per-invocation batch close, per the dispatch's Batch Gate Deferral directive, never
  independently re-run here.
- Files verified: Yes.

## Impacts

- Operators can stack a completed milestone onto a series with an open request without closing
  that request, running `abandon`, and re-cutting.
- A draft that changes or drops a pushed or open slice is refused exactly as before; exits 29 and
  33 keep their meanings for every existing caller, asserted by the pre-existing cases continuing
  to pass unchanged alongside two new append-shaped exit-29 assertions.
- A shared path between an open slice and the new milestone is disclosed before approval,
  including the second-order `--force-with-lease` consequence when that path has drifted.

## Follow-ups

- `ss_check_locked_slice_paths` compares only `paths` and `old_path_claims`, never `state`,
  `commit`, `ref`, `base_commit`, `base_slice`, or `request_url`. A re-draft that agrees on paths
  but resets `state` and drops `request_url` passes `check` with exit 0. The append arm is closed
  against this structurally; the hole remains open for other callers and wants its own named exit
  code rather than a widened 29.
- `test-batch-admission-lib.sh` case (21e) fails reproducibly on this shared working tree
  (git-subprocess count versus dirty-path count). Its subject is outside this work's edit
  surface; reported rather than fixed, per the dispatch's concurrency note.
- A `context/contracts/slice-series.md` contract file was recommended by research and
  deliberately left out of scope here.

## References

- `specs/879_slice_append_milestone_to_series_in_review/plans/01_append-milestone-to-series.md`
- `specs/879_slice_append_milestone_to_series_in_review/reports/01_append-milestone-to-series.md`
- `agent-system/extensions/git/commands/slice.md`
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh`

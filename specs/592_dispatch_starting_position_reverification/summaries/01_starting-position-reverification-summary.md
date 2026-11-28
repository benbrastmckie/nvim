# Implementation Summary: Task #592

- **Task**: 592 - Re-verify or timestamp a task's recorded starting position at dispatch composition
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T02:47:00Z
- **Completed**: 2026-11-28T04:10:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: 520, 565, 599 (all completed)
- **Artifacts**: plans/01_starting-position-reverification.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a new `## Recorded Starting Position` section to the `/orchestrate` dispatch composer
(`orchestrate-build-dispatch.sh`). It states the task record's `created` timestamp and its age
at the current run's start, flagged explicitly as not independently re-verified, so a research,
plan, or implement agent is told the description snapshot's age up front — the change request's
own named fallback for the case the existing Premise Re-Validation block excludes (a task's
first dispatch, with no prior artifact to drive the lexical check). The composer's
EMITS-not-ADJUDICATES ruling is preserved: the section reports an already-stored value and an
elapsed interval, and adjudicates nothing about whether the description is still accurate.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — new gatherer
  (reads `created` from the in-process `TASK_DATA`, converts via the codebase's existing
  fail-soft `date -u -d` idiom, derives the age against the per-run-stable epoch embedded in
  `session_id`) and a new renderer (the `## Recorded Starting Position` heading, a `recorded_at`
  line, an optional `age_at_run_start` line, and a caveat paragraph), placed immediately after
  `## Description`, ahead of the Batch Gate Deferral block.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` — new
  Group 26 (six cases, 16 assertions): created+conforming session (both lines present, with the
  exact computed age), created absent (byte-identical to pre-feature output), created malformed
  (section absent, exit 0), created+non-conforming session (recorded_at present, age absent,
  pinning D3), a hash-stability companion pin (equal digests across differing `--seq`/
  `--dispatch-start-ts` with the block present), and a negative control (differing digests
  across differing session epochs with `--seq`/`--dispatch-start-ts` held fixed).
- `agent-system/extensions/core/context/formats/report-format.md` — one new paragraph in
  `## Carried-Figure Discipline`, between "**Cost**" and "**Enumeration completeness.**",
  naming this emission as the fallback for the first-dispatch gap, the two carrier exclusions
  (`last_updated`, a commit SHA), and the `session_id`-based reference-epoch ruling.
- The deployed tree under `.claude/` (regenerated via `deploy-headless.sh`).

## Decisions

- The age is computed against the run-start epoch embedded in `session_id`, never against
  `dispatch_start_ts` — `session_id` is per-run stable, so the rendered line adds no
  per-cycle-varying content to the composed dispatch body and does not trip
  `cycle_plan_dispatch_hash()`'s STANDING OBLIGATION (pinned mechanically by Group 26 cases
  (e) and (f), reusing the real normalizer byte-extracted from `orchestrate-cycle-plan.sh`).
- The section degrades to complete absence (never an "unknown" placeholder) when `created` is
  absent or unparseable; the `age_at_run_start` clause degrades independently of the section
  when `session_id` does not conform to the expected per-run-epoch shape.
- The one known foreign uncommitted hunk flagged at plan time (the `--task-dir` addition to the
  implement body's `verify-touched.sh` invocation) landed as a normal, well-attributed commit
  (`eacee3b19`) between plan authoring and this dispatch, confirmed non-overlapping with both of
  this task's edit regions; no action was taken on it.

## Plan Deviations

- None (implementation followed plan). One test-authoring bug was found and fixed within Phase 2
  before landing: Group 26 case (a)'s no-adjudication-vocabulary assertions initially checked
  the whole dispatch body and false-failed on "stale" (matching the sibling Deploy Ordering
  section's unrelated "re-stales the tree"); fixed by scoping the assertions to the new block's
  own extracted text via a `sed`-range helper.

## Verification

- Build: N/A (shell script change)
- Tests: `test-orchestrate-build-dispatch.sh` — 279 passed / 0 failed (263 baseline + 16 new
  Group 26 assertions)
- `lint-shellcheck.sh` over both edited scripts: 0 findings
- `validate-artifact.sh report` over the edited format file: 0 warnings
- Scoped `verify-touched.sh --task-dir <task_dir> <3 touched paths>`: 9 suites selected, 9
  passed, 0 failed, 0 owed, 0 no-suite-by-class — matching the plan-time baseline exactly
- `git diff --stat` over `orchestrate-cycle-plan.sh`: empty (unmodified, as D1 requires)
- Deployed mirror confirmed to carry all three edits
- Files verified: Yes

## Impacts

- A research, plan, or implement agent now sees, immediately after `## Description` in every
  composed dispatch, how old the task record's description snapshot is and an explicit flag that
  it has not been independently re-verified — closing the gap the two cited incidents (stale
  dispatch-composition-time snapshots silently acted on) illustrated.
- No behavioral change for any dispatch whose task record carries no parseable `created` (the
  entire existing corpus of 88 test fixtures, and in practice most legacy task records):
  byte-identical output is preserved.
- `cycle_plan_dispatch_hash()`'s IDENTICAL DISPATCH HALT convergence guard remains live and
  unmodified; no new per-cycle-varying content was added to the composed dispatch body.

## Follow-ups

- None required for this task's scope. A deliberately deferred follow-on (recorded in the
  plan's `## Reasoned Exclusions`) is a fingerprint-plus-first-seen-at sidecar for a more precise
  age signal than `created` provides — excluded here as the third independent mechanism the
  change request itself warned against; revisit only on evidence that `created`-based age
  produces false-positive flags often enough to be ignored.
- The complete gate set (deferred under this task's Batch Gate Deferral directive) remains owed
  to the once-per-batch orchestration close; deploy-headless.sh's own built-in full battery
  reported 2 pre-existing, unrelated findings during this task's mandatory redeploy step (a
  stray task-number reference in an untracked root-level file outside this task's scope, and a
  load-correlated gate timeout) — recorded via `issue-record.sh`, not fixed here as out of scope.

## References

- Plan: `specs/592_dispatch_starting_position_reverification/plans/01_starting-position-reverification.md`
- Research report: `specs/592_dispatch_starting_position_reverification/reports/01_starting-position-reverification.md`
- Phase commits: `5bd34d8d1` (Phase 1), `4c2f53c74` (Phase 2), `370e9bed4` (Phase 3), `1c681681f` (Phase 4)
- Handoffs: `specs/592_dispatch_starting_position_reverification/handoffs/`

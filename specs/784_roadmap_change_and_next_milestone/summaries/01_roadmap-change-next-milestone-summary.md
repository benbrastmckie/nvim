# Implementation Summary: Task #784

- **Task**: 784 - Roadmap tracks what changed and names the next natural milestone
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T18:46:00Z
- **Completed**: 2026-12-06T20:45:00Z
- **Effort**: 7 hours (plan estimate)
- **Dependencies**: None
- **Artifacts**: plans/01_roadmap-change-next-milestone.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Three existing source-store mechanisms gained the behaviors the task's GOAL named, with no new
file created and no new data-tracking infrastructure invented. `orchestrate-conclusion-roadmap.sh`
now attributes its `roadmap_previous_batch` record to roadmap milestones and renders a
`changes:` line and a `next milestone:` line on every verdict arm. `lint-roadmap-batch-proposals.sh`
defaults to a touched-milestone scope and a remedy-bearing class filter, with `--full` restoring
the prior unconditional whole-state, all-classes scan. `orchestrate-suggest-next-batch.sh` gained
a stable-partition preference for the milestone `milestone_maturity_candidate()` names. All six
phases are complete; the deployed tree reflects every source-store edit.

## What Changed

- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` — added
  `--touched-milestones <csv>` and `--full`; a named `REMEDY_BEARING_CLASSES=(a c f i)` array;
  `finding_emit_allowed()` gating all six finding sites; a scope-aware `Scan complete.` summary
  line.
- `agent-system/extensions/core/scripts/tests/test-lint-roadmap-batch-proposals.sh` — 7 new
  cases covering the default scope, `--touched-milestones` scoping, (g)/(h)'s unconditional
  suppression, and the unknown-milestone-id refusal (32 passed / 0 failed total).
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` — sources
  `milestone-maturity-lib.sh`; `read_roadmap_batches()` applies a stable partition preferring
  the candidate milestone's own batches.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` — 3 new
  fixtures (milestone-completing preference, no-candidate-batch no-op, every-milestone-closed
  no-op; 43 passed / 0 failed total).
- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` — sources
  `milestone-maturity-lib.sh`/`task-classification-lib.sh`/`task-readiness-lib.sh`; builds a
  task-to-milestone map; extends `roadmap_previous_batch` with `milestones`/`route_verdicts`/
  `spawned_tasks`; renders `changes:` and `next milestone:` on every verdict arm; wires the
  lint call site to `--touched-milestones`, naming the active scope in the advisory header and
  an explicit "(no touched milestone this invocation)" line when nothing was touched.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` — 15 new
  cases (NM-A/B/C/D for the outcome lines, P4-A/B/C for the scoped lint wiring; 85 passed / 0
  failed total).
- `agent-system/extensions/core/context/patterns/roadmap-update.md` — extended "## The Advisory
  Batch Lint's Disposition" with the default scope/class filter; added "## The `changes:` and
  `next milestone:` Outcome Lines"; updated "## Related".
- `agent-system/extensions/core/index-entries.json` — reconciled the `line_count` row for
  `patterns/roadmap-update.md` (201 -> 263).
- Deployed `.claude/**` tree regenerated via `deploy-headless.sh` to carry all of the above.

## Decisions

- Route verdicts and spawned tasks are read defensively from the multi-task state file
  (`.route_verdicts // []`, `.spawned_tasks // []`); neither field has a producer anywhere in
  this codebase yet, so `changes:` renders "none recorded this invocation" for either until a
  sibling series task starts populating them.
- The remedy-bearing class filter is ruled at class level ((a)/(c)/(f)/(i) remedy-bearing;
  (g)/(h) diagnostic, suppressed by default regardless of scope), never per instance.
- A finding (or `changes:`/`next milestone:` member) with no determinable milestone attribution
  is excluded from every scoped lint run by construction and rendered in neither the ready nor
  blocked list for `next milestone:` when terminal/absent.
- The suggester's stable partition at `read_roadmap_batches()` is implemented exactly as
  planned but is empirically and mathematically a no-op for every well-formed milestone-shape
  store today, since `milestone_maturity_candidate()`'s "first non-closed in array order"
  predicate already coincides with the walk's own natural ordering; kept as forward-compatible
  scaffolding against a future, more sophisticated candidate predicate (recorded as a win via
  `issue-record.sh`).
- Every pre-redeploy phase ran its own source-store suite file directly under
  `CORE_TEST_SUBJECT_MODE=source-store` (Decision 3), since `verify-touched.sh`'s deployed-mode
  runner cannot see a phase's own newly-added fixture in a source-store suite file before
  redeploy.

## Plan Deviations

- Phase 6: `verify-touched.sh`'s "every selected suite passing" criterion was not literally met
  (`test-validate-handoff-location.sh` fails 4 of 14 cases) — closed `[COMPLETED WITH
  EXCLUSIONS]` rather than `[COMPLETED]` after confirming via byte-for-byte diff against the
  pre-task commit that the failing test, its validator, and the hook under test are all
  unchanged by this task; the defect predates this task and belongs to sibling tasks' own
  landed work. Full detail in the plan's own `#### Reasoned Exclusions` record under Phase 6.

## Verification

- Build: N/A (bash/jq scripts; no compiled build step)
- Tests: Passed — `test-lint-roadmap-batch-proposals.sh` 32/0, `test-orchestrate-suggest-next-batch.sh`
  43/0, `test-orchestrate-conclusion-roadmap.sh` 85/0, `test-task-readiness-lib.sh` 24/0,
  `test-milestone-review-handoff.sh` 43/0, `test-orchestrate-recap.sh` 11/0, plus the eight
  Phase 5 context/index suites (`test-context-reachability.sh` 15/0,
  `test-deploy-orphans.sh` 8/0, `test-engine-written-state-paths-lib.sh` 14/0,
  `test-generate-context-line-counts.sh` 22/0, `test-index-entries-schema.sh` 9/0,
  `test-install-uninstall-extension.sh` 17/0, `test-manifest-scripts-sync.sh` 37/0,
  `test-roadmap-command-registration.sh` 14/0) — all against the deployed tree with no
  environment override after Phase 6's redeploy. One unrelated pre-existing failure
  (`test-validate-handoff-location.sh`) is excluded per Phase 6's Reasoned Exclusions record.
- Files verified: Yes — `deploy-headless.sh` landed; `verify-deploy.sh --only-gate 3,5,13` passes
  (the three drift gates Decision 4 deferred); shellcheck clean (one own-caused SC2034 finding
  fixed mid-phase).

## Impacts

- A reader of an `/orchestrate` conclusion now sees what changed (attributed to milestones) and
  what remains open in the next natural milestone, without reading `specs/state.json` by hand.
- The advisory batch lint no longer presents an unscoped, all-classes wall by default; a caller
  that wants the old behavior back has `--full`.
- The suggester's milestone-completing preference is in place as forward-compatible scaffolding,
  ready to become load-bearing the moment `milestone_maturity_candidate()` gains a genuine
  maturity predicate rather than pure array-position.
- One pre-existing eager-load context-budget overage and one pre-existing
  `test-validate-handoff-location.sh` content-check regression were surfaced and reported (via
  `issue-record.sh`) during this task's own verification passes; neither originates from this
  task's work.

## Follow-ups

- A future task should investigate and fix the `test-validate-handoff-location.sh` content-check
  regression (4 failing cases, traced to sibling tasks "task 337 phase 3" and "task 777 phase
  4"'s own landed work) and the eager-load context-budget overage (75398 B vs a 72700 B
  baseline, traced to sibling task "task 753 phase 7"'s own landed documentation work) — both
  recorded via `issue-record.sh` in this task's own `issues.jsonl` with full evidence.
- The orchestration route-policy series' route-verdict infrastructure (a concurrent sibling) will
  make `route_verdicts`/`spawned_tasks` non-empty once it lands; no further change is needed here
  when that happens — the defensive read already picks up real values automatically.

## References

- `specs/784_roadmap_change_and_next_milestone/plans/01_roadmap-change-next-milestone.md`
- `specs/784_roadmap_change_and_next_milestone/reports/01_roadmap_change_and_next_milestone.md`
- `specs/784_roadmap_change_and_next_milestone/handoffs/phase-1-handoff-20261206T185900Z.md`
  through `phase-6-handoff-20261206T204500Z.md`

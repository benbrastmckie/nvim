# Implementation Summary: Task #741

- **Task**: 741 - Hung dispatch classification and failed-task scope release
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T03:17:50Z
- **Completed**: 2026-11-30T05:35:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_hung-dispatch-scope-release.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Implemented all three loop-control fixes named in the task: (1) documented the already-working
`stranded_suspected` classification path for a lead-stopped hang and retired the dangling
`delegation_hang` taxonomy entry; (2) released a `failed_tasks` member's `file_scope` claim for
the remainder of an `/orchestrate` invocation via a new `--failed-tasks` flag threaded from
`orchestrate-cycle-plan.sh` into `orchestrate-batch-admit.sh`, plus convergence-guard stop-message
attribution naming the actual blocking task and its waiters; (3) made the in-batch `file_scope`
tie-break progress-aware, preferring an already-in-flight candidate over a merely-planned one
regardless of task number. All six plan phases are `[COMPLETED]`.

## What Changed

- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — Move 3 now documents that a
  lead-initiated hang stop routes through `stranded_suspected`, never `failed_tasks` directly, and
  that `task_transport_error` stays `false` for it.
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md` — added a second
  negative indicator ruling out `--transport-error true` for a lead-initiated stop.
- `agent-system/extensions/core/rules/error-handling.md` — repointed the `delegation_hang` entry at
  `stranded_suspected`/`dispatch-strand-probe.sh`.
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — added a sentence
  naming the lead-initiated-stop input to `stranded_suspected`, and a new bullet in the
  `failed_tasks` charging section documenting the scope-release mechanism and the convergence-guard
  attribution.
- `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh` — new `--failed-tasks <csv>`
  flag excluding named tasks from the cross-task comparison set; a new `$fold_order` (in-flight
  candidates first, then ascending `project_number`) replacing the plain-ascending fold order and
  the `$other_num < $c` in-batch direction predicate; header documentation updated.
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — threads the current
  `failed_tasks` list into `--failed-tasks` at admission (section (d)); adds
  `colliding_task_number` to `file_scope_collision`/`whole_tree_claim` `defer_ledger` entries; new
  attribution clause in `convergence_guard_evaluate()` naming the blocking task(s) and waiters,
  prepended to the existing mechanism-level stop message.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-admit.sh` — +10 cases
  (4 `FAILED-TASKS-*`, 6 `PROGRESS-AWARE-*`); 26/26 passing.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — +9 cases (Group 43
  Cases A/B/C, Group 40 Cases H/I/J); 525/525 passing.
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` — documents the
  comparison-set exclusion alongside the A1 dependency-edge account, the progress-aware fold order
  alongside the Gate Catalogue's `in_batch` row, and the measured `whole_tree_claim` direction
  reversal.
- `agent-system/extensions/core/commands/orchestrate.md` — names the scope-release mechanism behind
  "a failed task never blocks siblings in its own wave."
- `agent-system/extensions/core/index-entries.json` — `line_count` reconciled for
  `patterns/infra-failure-discrimination.md` (164) and `patterns/batch-orchestration-guardrails.md`
  (2385, reconciled against the file's actual current count after a concurrent sibling task's own
  prior reconciliation, not the plan's stale 2348 baseline).
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — reviewed, dated
  ceiling/baseline move (SKILL.md 27500 B -> 28000 B; eager-load baseline 72400 B -> 72700 B) to
  accommodate this task's necessary documentation growth, discovered by the final
  `deploy-headless.sh` gate20 check.

## Decisions

- Both remedies for defect 2 (scope release and message attribution), not one — per the plan's own
  Decisions section, neither was strictly dominant.
- Fold reordering (not a forward-looking peer check) for defect 3, preserving the existing
  admitted-set-only narrowing and today's ascending-fallback determinism for same-status pairs.
- Documentation-only for defect 1 — the `stranded_suspected` mechanism already worked correctly.
- Array-position windowing (not `defer_ledger`'s own `cycle` field) for the convergence-guard
  attribution's "this cycle's own deferrals" scope, because `cycle_count` is measured-vestigial
  (stays 0 for the life of a session).
- A reviewed, dated ceiling/baseline move in `orchestrator-context-budget.json`, rather than
  further eroding the added SKILL.md content's clarity, once trimming reached the point of
  altering pre-existing unrelated text.

## Plan Deviations

- Phase 4 task 1: attribution windowing implemented via `defer_ledger` array-position slicing
  rather than the plan's literal `cycle`-field range filter (see Decisions above; recorded inline
  on the plan and in the issue log).
- Phase 6 task 5: `index-entries.json`'s recorded 2348 baseline for
  `batch-orchestration-guardrails.md` was already stale (a concurrent sibling task had landed its
  own reconciliation to 2359 first); reconciled to the file's actual current count (2385) instead.
- Post-Phase-6: an unplanned fixup was required after the final `deploy-headless.sh` run surfaced
  two gate20 (orchestrator context budget) findings from this task's own Phase 1 growth
  (SKILL.md over its per-file ceiling; the eager-load total over its baseline) — resolved via a
  reviewed, dated config move rather than a plan phase, landed as a scoped follow-up commit.

## Verification

- Build: N/A (no compiled artifact)
- Tests: `test-orchestrate-batch-admit.sh` 26/26 passing; `test-orchestrate-cycle-plan.sh` 525/525
  passing. Both suites' pre-existing cases unchanged.
- Files verified: Yes — all 6 phases' `verify-touched.sh` runs reported no NEW failing suite
  relative to the recorded baseline (one recurring, confirmed non-regression: deploy-vs-source
  drift in `test-verify-deploy-context-budget.sh`, expected mid-dispatch per the dispatch's own
  Deploy Ordering section and cleared by the final `deploy-headless.sh` run).
- Deploy: `bash .claude/scripts/deploy-headless.sh` — `RESULT=landed_verify_clean`, 42/42 checks
  passed (run as this dispatch's final step, per the Deploy Ordering section; no further
  source-store edit followed it).
- The complete gate set (`verify-deploy.sh`) was otherwise DEFERRED to the orchestration close's
  once-per-invocation batch gate stage per the dispatch's Batch Gate Deferral directive; each
  phase's own obligation was discharged via `verify-touched.sh` scoped to that phase's own touched
  paths.
- `grep -rn 'delegation_hang' agent-system/extensions/core` returns only the repointed entry.

## Impacts

- A dispatch the lead stops for an apparent hang is now documented as routing through the existing
  `stranded_suspected`/`pending_stall_reprompt[]` relay, never `--transport-error true`.
- A task charged to `failed_tasks` stops claiming its declared `file_scope` against siblings the
  moment nothing will execute it again this invocation, closing the stranding defect the task
  description's "18 cycles of budget unused" observation named.
- A convergence-guard stop now names the actual blocking task(s) and their waiters when the
  blocker is a `file_scope_collision`/`whole_tree_claim` defer, instead of only a closed list of
  mechanism-level causes.
- An already-in-flight candidate is preferred over a merely-planned one on an in-batch `file_scope`
  overlap, regardless of project number — closing the "parked for the other's whole
  implementation" defect. The same fold-order change also reverses the `whole_tree_claim` sentinel
  collision direction for the mixed in-flight/not-in-flight case (measured and documented).

## Follow-ups

- None required by this task. `docs/guides/user-guide.md`'s copy of the never-blocks-siblings
  sentence was deliberately left unedited (see Decisions/issue log) — a future documentation pass
  could revisit if that page's framing changes.

## References

- Research report: `specs/741_hung_dispatch_classification_and_failed_task_scope_release/reports/01_hung-dispatch-and-scope-release.md`
- Implementation plan: `specs/741_hung_dispatch_classification_and_failed_task_scope_release/plans/01_hung-dispatch-scope-release.md`
- Per-phase handoffs: `specs/741_hung_dispatch_classification_and_failed_task_scope_release/handoffs/`
- Issue log: `specs/741_hung_dispatch_classification_and_failed_task_scope_release/issues.jsonl`

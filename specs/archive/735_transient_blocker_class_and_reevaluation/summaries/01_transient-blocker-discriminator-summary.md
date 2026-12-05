# Implementation Summary: Task #735

- **Task**: 735 - Distinguish a transient blocker from a permanent one instead of length-counting both
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T09:15:24Z
- **Completed**: 2026-12-01T14:55:00Z
- **Effort**: ~5.5 hours
- **Dependencies**: 473 (completed), 518 (completed), 556 (completed), 577 (completed)
- **Artifacts**: plans/01_transient-blocker-discriminator.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added `clears_when`, an optional, bounded, enumerated, read-only predicate array on a
`blockers[]` entry, so a self-clearing concurrency or territory stop can be re-evaluated by
`orchestrate-triage-classify.sh`'s `partial` branch and route to `implement` once the condition
verifiably clears — instead of stranding the task at `needs_human` forever. A new shared library
(`transient-blocker-lib.sh`) is the single evaluator both the triage classifier and the
`blocker-research` aux-emission guard call. All 7 plan phases completed and the change is
redeployed and verified.

## What Changed

- `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` — added
  `clears_when` to `blockers.items.properties` as a two-branch `oneOf` array (`task_status_is`,
  `path_absent`).
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` — new `clears_when`
  subsection: predicate vocabulary, fail-closed satisfaction rule, one-directional invariant,
  relation-to-supersession table, excluded predicate classes with reasons.
- `agent-system/extensions/core/context/contracts/wrap-up.md` — authoring guidance in the
  `### blocked vs. partial-with-blockers` subsection: prefer `clears_when` over leaving a
  self-clearing re-check in prose; prefer omitting the field over guessing a predicate.
- `agent-system/extensions/core/scripts/lib/transient-blocker-lib.sh` — new Class C sourced-only
  library; `transient_blocker_discharged_count` plus the `task_status_is` and `path_absent`
  predicate evaluators, the latter with a containment guard (no absolute path, no `..` segment,
  must resolve inside the project root).
- `agent-system/extensions/core/scripts/tests/test-transient-blocker-lib.sh` — new unit suite,
  14 cases.
- `agent-system/extensions/core/manifest.json` — registered both new files under
  `provides.scripts`.
- `agent-system/extensions/core/scripts/orchestrate-triage-classify.sh` — sources the new
  library; computes `transient_discharged_count` per `partial`/`blocked` candidate; the `partial`
  arm's branch order is now `continuation -> blockers -> superseded -> transient_cleared ->
  empty/absent`, composing `eff_bc = max((blocker_count - transient_discharged_count) -
  (superseded ? 1 : 0), 0)`; header tables updated (precedence, emitted-field documentation,
  Context Flatness Constraint note).
- `agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh` — 10 new
  fixtures (a)-(j) through a new `check_fixture_transient` wrapper, asserted for both engines (92
  total cases); RED evidence against the pre-change classifier recorded in the phase-4 commit
  body.
- `agent-system/extensions/core/scripts/validate-handoff.sh` — Check 7 now validates
  `clears_when` when present (non-empty array, each element a recognized kind with required
  fields), stays entirely silent when absent, aggregate restated as a non-blocking `[WARN]`.
- `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` — 8 new cases.
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — sources the new library via
  the guarded-source idiom; the `blocker-research)` aux-emission arm now suppresses the aux
  signal (clearing `aux_pending[t]` without emitting a row, without touching
  `blocker_escalation_count`) when every handoff blocker is already discharged.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — 5 new cases
  (Group 46: suppressed-path and non-suppressed-control).
- `agent-system/extensions/core/scripts/tests/test-force-phases.sh`,
  `agent-system/extensions/core/scripts/tests/test-orchestrate-unwind-dispatch.sh` — extended
  each suite's own independent sandbox lib-copy list with the new library (sandbox-wiring fix,
  not a scope change).
- `agent-system/extensions/core/index-entries.json` — regenerated line-count metadata for
  `wrap-up.md`, a side effect of its own edit.
- Deployed via `deploy-headless.sh` (gitignored `.claude/` mirror; produced, never committed).

## Decisions

- **Candidate B (a re-evaluated predicate) over Candidate A (a trusted label)**: a trusted label
  converts a visible failure (stranded at `needs_human`, an operator sees it) into an invisible
  one (a mislabelled-transient blocker re-dispatches forever, since the read-only classifier
  cannot maintain a retry counter). A predicate the classifier re-evaluates is self-bounding: an
  uncleared condition still routes to `needs_human`.
- **Presence of `clears_when` is the transience declaration** — no separate `kind: "permanent"`
  label was added; absence already means permanent and is the pre-change-handoff behavior.
- **Candidate D (age/expiry) rejected** as both mechanism and secondary bound: an unsatisfied
  predicate already routes to `needs_human` (no runaway to bound), and a satisfied predicate is
  evidence that does not decay.
- **Composes with, rather than replaces, the existing plan-revision supersession path**: two
  independent routes to the same `implement` outcome, with `superseded` kept ahead of
  `transient_cleared` in branch order so a fixture exercising both reports `superseded`.
- **Predicate vocabulary bounded to exactly two kinds**, both read-only against data the
  classifier already reads; no shell/command string, no git-invoking predicate, no
  return-metadata-status predicate (each excluded with a stated reason in the architecture doc).

## Plan Deviations

- **Phase 2 verification**: the full `suite_selection_select` narrowed batch for `manifest.json`
  (39 suites) exceeded a 540s bound under `tail`-pipe buffering; substituted the plan's own
  named direct-behavioral-cover suites run individually (all green), recorded via
  `issue-record.sh`.
- **Phase 3**: the `git-commit-phase.sh` call initially omitted two edited test-suite files
  (missing from the phase's `files_touched` record); caught via `git show --stat` and landed in
  a scoped follow-up commit. Also required extending two test suites' sandbox setups
  (`test-orchestrate-triage-classify.sh`, `test-orchestrate-cycle-plan.sh`) to copy the new
  library into their synthetic sandboxes.
- **Phase 4**: the RED-evidence breakdown is reported at the routing level
  (`handoff_state`/`group`) rather than a literal 4-field match, since the pre-change classifier
  never emitted the new field at all (reads as `null`, which trivially mismatches any expected
  value including `0`).
- **Phase 6**: the same class of sandbox-wiring gap recurred in two OTHER suites not named by
  the phase's own "Files to modify" (`test-force-phases.sh`, `test-orchestrate-unwind-dispatch.sh`),
  surfaced by running the full narrowed suite set rather than a hand-trimmed subset; fixed by
  extending each suite's own lib-copy mechanism. `file_scope` was widened twice
  (`update-task-status.sh preflight --file-scope-add`) for these out-of-plan but
  task-caused files.
- **Phase 7**: the first `deploy-headless.sh` run found two lint failures, both this task's own
  Phase 2 defects (a false-positive-triggering comment string, a missing
  `common_test_declare_subject` call) — fixed before the final, clean redeploy. The post-redeploy
  `verify-touched.sh` run found two suite failures unrelated to this task
  (`test-lint-agent-contracts.sh`, `test-stall-reprompt-wiring.sh` — both fail specifically under
  `run-all.sh`'s own harness, including alone, but pass standalone; a pre-existing
  `run-all.sh`-harness defect), recorded and left unfixed per the phase's own instruction.

## Verification

- Build: N/A (shell scripts; `bash -n` syntax-checked on every edited file)
- Tests: `test-transient-blocker-lib.sh` 14/0; `test-orchestrate-triage-classify.sh` 92/0 (72
  baseline + 20 new); `test-validate-handoff.sh` 28/0 (20 baseline + 8 new);
  `test-orchestrate-cycle-plan.sh` 556/0 (551 baseline + 5 new); `test-force-phases.sh` 36/0;
  `test-orchestrate-unwind-dispatch.sh` 21/0; `test-manifest-scripts-sync.sh` 21/0;
  `test-script-inventory.sh` 32/0; `test-validate-handoff-location.sh` 14/0.
- Deploy: `deploy-headless.sh` RESULT=landed_verify_clean, 42/42 checks, after fixing two
  this-task-caused lint findings.
- Files verified: Yes — both new files confirmed present in the deployed mirror.

## Impacts

- A `partial` task whose `blockers[]` entry carries a satisfied `clears_when` predicate set now
  resumes automatically on the next `/orchestrate` cycle instead of requiring human
  intervention, for the two predicate kinds this change ships (`task_status_is`, `path_absent`).
- The `blocker-research` aux chain no longer double-dispatches a task that became
  `implement`-eligible in the same cycle via this new discharge route.
- No existing handoff's routing changes: a handoff with no `clears_when` (every handoff written
  before this change) routes exactly as it did before.

## Follow-ups

- None required by this task. The architecture doc names git-invoking predicates and a
  return-metadata-status predicate as possible, deliberately-excluded future extensions,
  conditional on revisiting the classifier's read-only charter first.
- Two pre-existing, unrelated `run-all.sh`-harness suite failures
  (`test-lint-agent-contracts.sh`, `test-stall-reprompt-wiring.sh`) were observed and recorded
  via `issue-record.sh`; not this task's to fix.

## References

- Plan: `specs/735_transient_blocker_class_and_reevaluation/plans/01_transient-blocker-discriminator.md`
- Research report: `specs/735_transient_blocker_class_and_reevaluation/reports/01_transient-blocker-reevaluation.md`
- Progress files: `specs/735_transient_blocker_class_and_reevaluation/progress/phase-{1..7}-progress.json`
- Handoffs: `specs/735_transient_blocker_class_and_reevaluation/handoffs/phase-{1..7}-handoff-*.md`

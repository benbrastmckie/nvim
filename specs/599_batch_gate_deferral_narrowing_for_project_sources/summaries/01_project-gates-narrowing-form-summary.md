# Implementation Summary: Task #599

- **Task**: 599 - Batch Gate Deferral Narrowing for Project Sources
- **Status**: [COMPLETED]
- **Started**: 2026-11-27T06:13:45Z
- **Completed**: 2026-11-27T06:39:28Z
- **Effort**: ~1.5 hours
- **Dependencies**: None blocking. Shared file territory with concurrent sibling 452
  (`plan-format.md`), re-read fresh before each edit per the Cross-Task Territory protocol; no
  overlap was found inside the "Batch-aware deferral" subsection this task owns. Stayed clear of
  sibling 726's four files throughout (`suite-selection-map.data`, `suite-selection-noclass.data`,
  `unmapped-fallback-lib.sh`, `report-suite-coverage.sh`).
- **Artifacts**: plans/01_project-gates-narrowing-form.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Resolved `verification_scope.project_gates` -- previously a reserved, unread field name -- as a
third narrowing form the composed `## Batch Gate Deferral` directive resolves from the consumer
repository's own declaration, following the already-landed `closing_gate` precedent on the same
object. Alongside it, fixed an independently-evidenced defect in the same directive: it
previously instructed the *no-argument* `verify-touched.sh` invocation, whose default derivation
(working tree plus everything committed since the determined base) is the mechanism behind a
measured branch-wide suite-count widening under batch concurrency. Finally, reconciled the three
surfaces the task required to agree: the composed directive, `batch-gate-stage.md`, and
`plan-format.md`'s "Batch-aware deferral" subsection -- one of which had drifted to naming a
narrowing form the composer no longer emits.

The non-negotiable invariant survives untouched: the complete gate set still runs exactly once
per `/orchestrate` invocation, at the orchestration close, deferred and never forgiven.

## What Changed

- `agent-system/extensions/core/scripts/lib/verification-scope-lib.sh` -- added
  `verification_scope_project_gates` as the library's sixth exported function (modeled on
  `verification_scope_closing_gate`); updated the header's declaration-point JSON block,
  reservation paragraph (now a resolution paragraph), function count, and Consumers list.
- `agent-system/extensions/core/scripts/tests/test-verification-scope-lib.sh` -- narrowed the
  reserved-fields-ignored case to `closing_gate` alone; added 8 new `project_gates` cases
  (absent, undeclared, legacy reserved-string placeholder, empty array, well-formed two-entry
  array, malformed-beside-good, `accepts_paths` normalization, non-array value). 38/38 pass
  against the source-store copy.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` -- rewrote the
  Entry Schema `project_gates` bullet and JSON block into the full field writeup (shape,
  per-field defaults, `accepts_paths` semantics, consumer), added the matching fail-open table
  rows, and rewrote the "Decisions Settled" `project_gates` bullet to `closing_gate`'s depth
  (consumer, invocation contract, fail-open row, explicit no-loud-failure-exception statement).
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` -- replaced the
  no-argument `verify-touched.sh` wording with an explicit-touched-path-arguments instruction
  and the widening hazard explanation; sourced `verification-scope-lib.sh` inside the
  `batch_gate_deferral_flag` conjunct and resolved `project_gates`/`closing_gate`; added the
  `DECLARED PROJECT GATE(S)` third-form emission (name/command/input_corpus per entry, with the
  `accepts_paths`-dependent append-paths-vs-run-detached instruction) and the unconditional
  `NO APPLICABLE NARROWING FORM` fallback clause.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` -- 8 new Group
  19 assertions: 2 in the existing deployed-candidates block (fallback clause present; no dead
  third form when none declared) and 6 in a new planted-`project_gates`-entry case (third-form
  heading, entry name/command/input_corpus named, `accepts_paths: false` DETACHED instruction,
  fallback clause still present alongside the third form). 249/249 pass against source-store.
- `agent-system/extensions/core/context/formats/plan-format.md` -- replaced the stale
  no-arguments sentence in "Batch-aware deferral" with the explicit-touched-path wording; added
  "A third, declaration-resolved narrowing form" and "No applicable narrowing form" paragraphs,
  the latter explicitly reconciled with the pre-existing "Unmappable criterion" paragraph as two
  distinct, both never-forgiven conditions.
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` -- replaced the stale
  `run-all.sh --only` form and candidate paths in "Narrowing-invocation paths are resolved, not
  hardcoded" with the `verify-touched.sh` pair the composer actually resolves; stated the third
  `project_gates` form and its own resolution mechanism; re-anchored "The narrowing invocations
  are not flag-symmetric" on `verify-touched.sh`; added a new "Mechanism A does not invoke
  `verify-touched.sh` with no arguments" paragraph.

## Decisions

- **The FACE 2 fork (prior abandoned record `per_phase_generated_surface_gates_and_batch_defer`,
  #885) is settled in favor of resolving `project_gates` from the target repository's own
  declared gate set**, not declining to supersede -- following `closing_gate`'s own resolution on
  the same object. See the plan's `## Decisions` section for the two rejected alternatives
  (decline-to-supersede; hardcoding well-known project-check names into the composer) and why
  each was rejected.
- **The NO APPLICABLE NARROWING FORM clause is a fallback rung BELOW `project_gates`, not an
  alternative to it.** `verify-touched.sh`'s own OWED-NOT-PAID classification plus the
  once-per-batch close already give an unreachable touched path a durable, never-forgiven debt
  record; the clause's job is to name that path explicitly, not to substitute a weaker check.
- **Unlike `closing_gate`, no loud-failure exception applies to `project_gates`.** An undeclared
  or unmatched entry falls to the existing OWED-NOT-PAID-plus-once-per-batch-close path, which is
  itself never-forgiven, so there is nothing for a synthetic finding to protect against that the
  existing fallback does not already cover.

## Plan Deviations

- None (implementation followed plan in full across all 5 phases; every phase's own progress
  file `deviations` array is empty).

## Verification

- Build: N/A (shell/markdown project; no build step)
- Tests: `test-verification-scope-lib.sh` 38/38 and `test-orchestrate-build-dispatch.sh` 249/249,
  both run directly against the source-store copy (`CORE_TEST_SUBJECT_MODE=source-store`) -- the
  authoritative check for this task's own edits. The Tier Justification's wider covering sets
  (13, 9, and 17 suites across Phases 2, 3, and 5 respectively) were additionally run via
  `verify-touched.sh` with this task's own touched paths as explicit arguments; all passed, with
  the caveat (recorded in the issue log) that `run-all.sh`/`verify-touched.sh` resolve suites
  deploy-tree-first against the currently-stale `.claude/scripts/tests/` mirror, so those wider
  runs are necessary-but-not-sufficient corroboration rather than the authoritative check.
- `lint-shellcheck.sh`: 0 findings across all 4 edited shell files.
- Files verified: Yes -- all 7 edited files exist, are non-empty, and contain the expected
  content (confirmed via targeted greps for residual stale wording and invariant-text intactness
  in Phase 5's audit).

## Impacts

- A future `/orchestrate --batch-gate-deferral` implement dispatch in a multi-task batch, whose
  full-tier phase touches files outside the deploy tree's own shell suites, now gets a positive,
  declaration-resolved narrowing form to run instead of either silently reaching for the
  unnarrowed `verify-touched.sh` (the measured 118-suite-widening failure mode) or finding no
  applicable form at all and having to guess.
- `verify-touched.sh` is no longer instructed with no arguments anywhere in the composed
  directive or in `plan-format.md`'s documentation of it, closing the measured branch-wide
  suite-count widening mechanism under batch concurrency.
- This repository itself declares no `project_gates` today and is behaviorally unchanged apart
  from the Phase 2 wording fix and the new (always-present) fallback clause -- the fail-open
  guarantee holds byte-for-byte, confirmed directly: `verification_scope_project_gates
  /home/benjamin/.config/nvim` prints nothing.

## Follow-ups

- None. Declaring a `project_gates` value for this repository, extending
  `scripts/gate-registry.data`, and touching sibling 726's four files
  (`suite-selection-map.data`, `suite-selection-noclass.data`, `unmapped-fallback-lib.sh`,
  `report-suite-coverage.sh`) were all explicit Non-Goals and remain untouched by design.

## References

- Plan: `specs/599_batch_gate_deferral_narrowing_for_project_sources/plans/01_project-gates-narrowing-form.md`
- Research: `specs/599_batch_gate_deferral_narrowing_for_project_sources/reports/01_project-gates-narrowing-form.md`
- Per-phase handoffs: `specs/599_batch_gate_deferral_narrowing_for_project_sources/handoffs/`
- Issue/win log: `specs/599_batch_gate_deferral_narrowing_for_project_sources/issues.jsonl`

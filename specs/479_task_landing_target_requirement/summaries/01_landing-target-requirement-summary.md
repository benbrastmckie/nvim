# Implementation Summary: Task #479

- **Task**: 479 - Require every task to name a landing target: a creation-time gate on
  report-only task descriptions, and a research-phase completion contract naming where findings
  land
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T08:41:00Z
- **Completed**: 2026-11-29T09:45:00Z
- **Effort**: ~1 hour (plan estimated 6.5 hours)
- **Dependencies**: 360 (`validate_carried_unverified_names_a_source`) and 438
  (`dependency_edge_rationale_semantic_check`) — both terminal; neither blocked this round. The
  declared edge served only to serialize this task's `context/formats/report-format.md` edit
  against the other record's edit to the same file.
- **Artifacts**: plans/01_landing-target-requirement.md, summaries/01_landing-target-requirement-summary.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md,
  source-store-deploy-boundary.md, no-task-references-in-deliverables.md,
  no-record-versioning-in-deliverables.md

## Overview

Implemented a single new concept, **landing target**, and wired it into the two places a task's
destination can be declared: a creation-time gate on report-only descriptions, and a
research-phase completion contract naming where findings will land. The concept is defined
exactly once in a new source-store standard, `context/standards/task-creation-standard.md`;
every other touched file points at that definition by path and section name. All five plan
phases completed as scoped, with one in-phase correction (see Plan Deviations) and one
pre-existing, unrelated repo-wide lint finding deferred to the orchestration close (see
Verification).

## What Changed

- `agent-system/extensions/core/context/standards/task-creation-standard.md` — new file (133
  lines): the single definition of "landing target" (four admissible kinds: library module,
  theorem-index-or-ledger-row, document-or-manual-section, tracked probe under
  `specs/evidence/`), the report non-example, the creation-time gate contract (three admissible
  resolutions, no fourth silent path), the declared-abandonment escape hatch, the located-
  obstruction outcome's required content, and the worked-example ruling on
  `cross_task_traceability_and_changelog_verdict`.
- `agent-system/extensions/core/index-entries.json` — new row for the standard above
  (`load_when.commands`: `/task`, `/meta`); `line_count` reconciled across all four phases that
  touched an indexed file (613/613 exact throughout).
- `agent-system/extensions/core/commands/task.md` — new Step 5.6 (Landing Target Declaration)
  between Step 5.5 and Step 6, with the same non-interactive escape-valve shape Step 5.5
  carries; Step 6's `state-write.sh` jq filter extended to write
  `declared_abandon_on_completion`/`declared_abandon_reason` on the escape-hatch path (set, then
  `del` when absent, mirroring `topic`'s existing pattern).
- `agent-system/extensions/core/context/workflows/meta-interview.md` — new Interview Stage 4.7
  (LandingTargetDeclaration) between Stage 4.6 and Stage 5; a new Landing Target column on
  Stage 5's confirmation table and legend.
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md` — a
  new Landing Target Gate column in the Current Compliance Status table, recording `/meta` and
  `/task` Create Task Mode as wired, and `/review`, `/fix-it`, `/task --review`, `/spawn`, and
  `/task` Expand Mode as not yet wired.
- `agent-system/extensions/core/context/formats/report-format.md` — `- **Landing Target**:`
  added to the `## Metadata (required)` list (ninth sibling), with its prose-requirement
  enforcement level stated explicitly (no new `##` heading; no `validate-artifact.sh` check).
- `agent-system/extensions/core/context/formats/return-metadata-file.md` — new
  `### landing_target (optional)` field section (Type/Include if/field table/Consumer), added
  to the `## Schema` JSON block and the `### Research Success` example.
- `agent-system/extensions/core/context/contracts/phase-closure.md` — a short cross-reference
  pointer beside "Why `[PARTIAL]` is costly" to the new standard and the new field, without
  restating either.
- `agent-system/extensions/core/context/schemas/state-schema.json` — two new
  `definitions.projectEntry.properties` entries, `declared_abandon_on_completion` (boolean) and
  `declared_abandon_reason` (string), bringing the property count from 32 to 34.
- `agent-system/extensions/core/scripts/validate-state.sh` — the same two field names added to
  `KNOWN_ENTRY_FIELDS`, keeping the schema/array drift test green.
- `agent-system/extensions/core/context/patterns/task-abandon-mode.md` — the unconditional
  "`specs/archive/` is gitignored" sentence corrected to a repository-conditional form, with a
  pointer to the new standard's Escape Hatch section.
- `agent-system/extensions/core/commands/todo.md` — Step 3 (Prepare Archive List) now collects a
  per-task `landing_target_warnings[]` disposition alongside the existing
  `deferred_expanded_detail[]` collection: a task carrying the declared-abandonment mark
  archives silently; a task carrying neither the mark nor any non-report artifact (plan/
  implementation/summary) draws a named, non-blocking warning, rendered in Step 4's dry-run
  output and Step 7's summary. Archival is never refused on this basis.
- A regenerated `.claude/**` deploy tree (via `deploy-headless.sh`; freshness confirmed green).

## Decisions

- The definition lives exactly once in `task-creation-standard.md`; every other file points at
  it by path and section name (D1).
- The landing-target gate reuses the existing numbered-component precedent
  (`multi-task-creation-standard.md`'s Components 0/4a/4b) rather than inventing a new
  cross-surface mechanism, and is prose executed by an agent, not a script (D2).
- **Ruling on `cross_task_traceability_and_changelog_verdict`** (this task's explicit
  acceptance criterion): the new definition **admits** that record's realized outcome under
  admissible kind 3 (a document or manual section) — its work landed the Cross-Record Decision
  Citation convention as prose in `report-format.md`. No corrective action is owed on it; it
  needs neither a retrofitted landing target nor the declared-abandonment mark. The new standard
  cites it as a worked example of a description that would trip the gate at creation time yet
  whose eventual work still landed in an admissible kind (D3) — see
  `cross_task_traceability_and_changelog_verdict`'s report 01, Decision 5.
- `specs/evidence/` is defined as a narrow, repository-conditional admissible kind, not a
  framework universal — the archival-loss risk it hedges against is a property of a repository
  whose `.gitignore` excludes `specs/archive/`, which this repository's does not (D4).
- The escape hatch imitates `[HOLD]`'s paired-fields shape:
  `declared_abandon_on_completion` + `declared_abandon_reason` (D5).
- Archival behaviour is non-blocking by design: a declared mark archives silently; an undeclared,
  landing-target-less task draws a named warning but is never refused (D6).

## Plan Deviations

- **Phase 1**: the plan's Task bullet 2 claimed `SORRY_REGISTRY.md`/`TACTIC_REGISTRY.md` are
  named in `commands/task.md`'s "Command Integration section". That section does not exist in
  `commands/task.md` (verified via grep of its headings). The registries are actually named in
  `context/standards/task-management.md`'s own Command Integration section (line 92); the new
  standard cites that correct location instead. Recorded via `issue-record.sh` and annotated
  inline on the plan checklist.
- **Phase 5**: this phase's own acceptance-criterion grep (four admissible kinds enumerated only
  in `task-creation-standard.md`) found a residual literal enumeration of the four kind names in
  `return-metadata-file.md`'s `landing_target.kind` field-table row, added during Phase 3 before
  this single-definition discipline was checked mechanically. Fixed in place during Phase 5
  (replaced with a bare pointer); re-verified clean. `line_count` and record-versioning
  baselines for `return-metadata-file.md` were unaffected by the fix.

## Verification

- Build: N/A (prose/JSON edits under `agent-system/extensions/core/**`).
- Tests: `test-validate-state.sh` 103/103 passed (schema/`KNOWN_ENTRY_FIELDS` drift test
  included). Scoped `verify-touched.sh` runs over each phase's own touched paths, and a final
  run over all 12 touched paths, passed 101/101 with 0 failures each time (two transient,
  non-reproducing flakes during Phase 4 attributed to concurrent sibling dispatches in this
  session, confirmed by clean re-runs in isolation and in aggregate).
- `generate-context-line-counts.sh --check` exits 0 throughout (613/613 exact after every
  phase that touched an indexed file).
- `check-task-references.sh --quiet` reports 0 occurrences, repo-wide.
- `check-record-versioning.sh --quiet` reports 0 BLOCKING for every touched path, at or below
  its recorded per-path baseline, throughout.
- `check-deploy-freshness.sh` exits 0 after the Phase 5 redeploy.
- Files verified: Yes (all 12 touched paths confirmed present and non-empty with the required
  content).
- **Deploy fast-gate note**: `deploy-headless.sh`'s internal fast-gate pass reported
  `RESULT=landed_verify_red` on gate 24 (`lint-dead-command-recommendations.sh`): 99 findings
  across 30 files, none of which this task touched. `git blame` on the one finding checked
  (`return-metadata-file.md:979`) confirmed it predates this task by months (a Feb 2026 commit).
  Per this dispatch's Batch Gate Deferral directive, the complete gate set — including this
  pre-existing, unrelated finding — is deferred to the once-per-invocation orchestration close,
  not required as this phase's own criterion; this phase's own obligation (scoped
  `verify-touched.sh`, `check-deploy-freshness.sh`, `check-task-references.sh`,
  `check-record-versioning.sh` baselines) is independently green.

## Impacts

- Every future task created via `/task` or `/meta` now runs the landing-target gate before
  anything is persisted, closing the lifecycle-terminus gap the task's motivating evidence
  described (a research-only task with no declared destination).
- A research dispatch's `.return-meta.json` and report both now carry a machine- and
  human-readable landing target (or a located obstruction), giving the planner a concrete target
  to plan toward.
- `/todo` now surfaces, non-blockingly, any task about to be archived with neither a declared
  landing target nor the declared-abandonment mark — visible before the loss happens, never
  refusing the archival run.
- `cross_task_traceability_and_changelog_verdict` is formally cleared against the new gate, in
  writing, with no retrofit owed.

## Follow-ups

- `stranded_research_task_detector` (a separate, not-yet-built record) is the backlog-wide,
  periodic version of the `/todo`-time check added here; this task deliberately built only the
  narrow, single-task-at-archival-time signal (Non-Goals).
- `/review`, `/fix-it`, `/task --review`, `/spawn`, and `/task` Expand Mode remain unwired to the
  landing-target gate, recorded explicitly (not silently) in
  `multi-task-creation-standard.md`'s compliance table.
- The gate-24 pre-existing finding noted under Verification is unrelated to this task's scope
  and is left for the once-per-invocation orchestration close or a separately scoped record.

## References

- `specs/479_task_landing_target_requirement/plans/01_landing-target-requirement.md`
- `specs/479_task_landing_target_requirement/reports/01_landing-target-requirement.md`
- `specs/479_task_landing_target_requirement/progress/phase-{1..5}-progress.json`
- `specs/479_task_landing_target_requirement/handoffs/phase-{1..4}-handoff-*.md`

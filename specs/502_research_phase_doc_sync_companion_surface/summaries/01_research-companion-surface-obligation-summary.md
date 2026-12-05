# Implementation Summary: Task #502

- **Task**: 502 - Require research reports to enumerate generated doc-sync companion surfaces
- **Status**: [COMPLETED]
- **Started**: 2026-12-05T17:24:00Z
- **Completed**: 2026-12-05T17:48:00Z
- **Effort**: 2.5 hours
- **Dependencies**: None blocking
- **Artifacts**: plans/01_research-companion-surface-obligation.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a mandatory research-phase obligation to enumerate the generated/derived companion
surface a source-file edit forces stale, closing a gap that had twice forced a late plan-time or
mid-implementation retrofit. The obligation lands in both research-phase contract files
(`context/processes/research-workflow.md`, `agents/general-research-agent.md`) as prose, with
an optional advisory consult of `.claude-extensions.json`'s existing `coupled_generated_surfaces`
declaration where a repository has populated it. The Lean-specific `render_block`
Description-column-preservation fact is written down as an addressed proposal for the LEAN
extension's own plan-authoring-gate-collision record, not absorbed into the core contract. A
final whole-tree redeploy closed the two drift gates (3 and 5) that the source-store edits had
deferred.

## What Changed

- `agent-system/extensions/core/context/processes/research-workflow.md` — added a
  companion-surface identification sub-bullet plus the `coupled_generated_surfaces` advisory
  consult statement under Step 2's "Synthesize findings"; noted the `## Findings`
  subsection placement under Step 3; added one bullet to both of the file's two identical
  quality lists (verified byte-identical after the edit).
- `agent-system/extensions/core/index-entries.json` — corrected the
  `processes/research-workflow.md` entry's `line_count` (570 -> 586) via the narrowed
  `generate-context-line-counts.sh --write --only` call, so this task's own commit carries only
  that one entry's correction.
- `agent-system/extensions/core/agents/general-research-agent.md` — added research question
  item 7 to Stage 2's "Identify Research Questions"; added the `coupled_generated_surfaces`
  consult step to Stage 3's "Step 2: Context File Review"; added the
  `### Generated/Derived Companion Surfaces` subsection (with a "None identified" placeholder)
  to the Stage 6 report skeleton, nested under the existing `## Findings` heading.
- `specs/502_research_phase_doc_sync_companion_surface/records/01_lean-render-block-caveat-proposal.md` —
  new file: an addressed proposal recording that `check-module-invariants.sh`'s `render_block`
  preserves a module-inventory block's Description column across regeneration (only Lines are
  refreshed), confirming the receiving file
  (`agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md`)
  exists on disk before naming it.
- Deployed `.claude/**` tree — regenerated via `deploy-headless.sh` (gitignored, not committed).

## Decisions

- Both halves of the Step 2 / Stage 2-3 obligation (the prose identification requirement and the
  `coupled_generated_surfaces` consult) were added together at the same location per the plan's
  "In the same place" instruction, rather than split across two edits.
- The Lean `render_block` fact was kept out of the core contract entirely and written as an
  addressed proposal in this task's own `specs/**` record, per the task's binding SCOPE
  BOUNDARIES (the LEAN extension's plan-authoring-gate-collision record is a separate, open
  record not owned here).
- No change was made to `scripts/plan-file-scope-harvest.sh`, `context/standards/repo-level-declarations.md`,
  `scripts/validate-artifact.sh`, or `context/formats/report-format.md`'s five required
  headings — all explicitly out of scope per the plan's Non-Goals.

## Plan Deviations

- **Phase 2 verification**: the narrowed Tier Justification suite's `test-lint-agent-contracts.sh`
  measured 21 failures (classified NEW). Confirmed unrelated to this phase's edit — the suite
  runs `lint-agent-contracts.sh` against its own isolated scratch `REPO_ROOT` fixtures and never
  reads the real `general-research-agent.md`; every failing assertion names an unrelated agent
  fixture. Recorded via `issue-record.sh` as pre-existing sibling-territory drift (likely recent
  `task 521` lint/fixture churn). The other 2 of 3 named suites passed clean.
- **Phase 3 verification**: `deploy-headless.sh`'s bundled 42-check battery measured 1 FAIL
  (Gate 20, eager-load context budget: 75013 B vs. baseline 72700 B) and `verify-touched.sh`'s
  derived suite run surfaced the same `test-lint-agent-contracts.sh` failure as Phase 2. Both
  confirmed pre-existing and unrelated to this task's two touched files, which are declared
  `on_demand: true` and never part of the eager-load corpus; `git log` on the budget config
  shows only unrelated prior tasks as recent touchers. Recorded via `issue-record.sh`. Gates 3
  and 5 — this phase's own named obligation, deferred by name from Phases 1 and 2 — both
  measured a clean 0-finding PASS, strictly better than the baseline-relative criterion of
  <=1 finding each.

## Verification

- Build: N/A (prose/doc task)
- Tests: Phase 1's narrowed suite (8 suites) — 8 passed, 0 failed. Phase 2's narrowed suite —
  2 of 3 passed clean, the third a confirmed pre-existing/unrelated failure (see Plan
  Deviations). Phase 3's `verify-touched.sh` run — 101 of 102 passed, same confirmed
  pre-existing/unrelated failure.
- `generate-context-line-counts.sh --check`: 604/604 exact after every phase.
- Gates 3 and 5 (`verify-deploy.sh --only-gate 3,5`): PASS, 0 findings, after the Phase 3
  redeploy.
- Files verified: Yes — `git diff --stat` for Phase 1 showed exactly the two declared files;
  Phase 2 showed exactly 3 hunks in `general-research-agent.md` plus the new records file;
  Phase 3 introduced no unexpected source-store modification (`git status --short` unchanged
  across the deploy).

## Impacts

- A future research-phase dispatch is now contractually required to inventory the
  generated/derived companion surface for every source-file class it expects to edit, naming
  each surface's owning generator and any hand-authored sub-region — closing the specific gap
  (`iss_1793913951546_jLdhm5`, `iss_1793927811619_YMJoHw`) that had twice forced a late
  plan-time or mid-implementation retrofit in a prior repository's Lean/typst workflow.
- The LEAN extension's plan-authoring-gate-collision record now has an addressed, confirmed-
  receivable proposal to document the `render_block` Description-column-preservation fact,
  without this task having written into that record's own declared files.

## Follow-ups

- The LEAN extension's own owning record should decide whether to accept the addressed
  `render_block` proposal (`records/01_lean-render-block-caveat-proposal.md`) into
  `plan-authoring-gate-collisions.md`.
- `test-lint-agent-contracts.sh`'s 21 pre-existing failures (likely from recent `task 521`
  lint/fixture churn) and `verify-deploy.sh` Gate 20's eager-load budget overage (75013 B vs.
  72700 B baseline) are both unrelated to this task and were recorded via `issue-record.sh` for
  separate follow-up; neither was fixed here as both are out of this task's declared scope.

## References

- Report: `specs/502_research_phase_doc_sync_companion_surface/reports/01_doc-sync-companion-surface-obligation.md`
- Plan: `specs/502_research_phase_doc_sync_companion_surface/plans/01_research-companion-surface-obligation.md`
- Proposal record: `specs/502_research_phase_doc_sync_companion_surface/records/01_lean-render-block-caveat-proposal.md`
- Issue log: `specs/502_research_phase_doc_sync_companion_surface/issues.jsonl`

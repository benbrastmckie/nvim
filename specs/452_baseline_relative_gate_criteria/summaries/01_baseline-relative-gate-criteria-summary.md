# Implementation Summary: Task #452

- **Task**: 452 - Require a verification criterion over a repo-wide gate with standing pre-existing findings to be baseline-relative, not absolute
- **Status**: [COMPLETED]
- **Started**: 2026-11-26T00:00:00Z
- **Completed**: 2026-11-26T01:05:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: 328, 360, 385, 435, 446, 448, 451 (all confirmed implemented/archived)
- **Artifacts**: plans/01_baseline-relative-gate-criteria.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added one new `###` subsection to `context/formats/plan-format.md`, sited as a direct sibling of
`### Naming a tool's entry point in verification criteria`, stating when a phase's verification
criterion must be phrased baseline-relative rather than absolute, and propagated a pointer to it
across the plan-format enforcement checklist, the planner agent's own contract, and the Lean
plan-compliance rule. Enforcement was ruled advisory prose only, with the two reasoned-exclusion
grounds recorded in the landed text. All five phases completed; the source-store edits were
deployed and verified byte-identical to the deployed tree.

## What Changed

- `agent-system/extensions/core/context/formats/plan-format.md` — added `### Baseline-relative
  criteria for a gate that is not green at the starting commit`, covering WHEN the rule binds,
  WHAT the criterion must say for both the count-gate and aggregator-gate shapes, WHERE the
  baseline comes from and the dispatch-prose asymmetry argument, how a recorded baseline relates
  to the counts-are-hypotheses and carried-figure obligations without forking either, the
  preserved anti-vacuity constraint, the companion-scoping-facility paragraph, the escape hatch,
  and the section's own enforcement-level line.
- `agent-system/extensions/core/index-entries.json` — corrected the `line_count` for the
  `formats/plan-format.md` entry (incidental, mechanically required after the above edit added
  lines to a line-count-tracked file).
- `agent-system/extensions/core/rules/plan-format-enforcement.md` — added one echo paragraph
  with its own enforcement-level line, immediately after the existing entry-point-rule paragraph.
- `agent-system/extensions/core/agents/planner-agent.md` — added one instruction bullet and one
  `MUST NOT` bullet to step 8 ("Assign a Verification Tier per Phase").
- `agent-system/extensions/lean/rules/plan-compliance.md` — added one pointer bullet to
  `## Related Context` for the Lean-domain multi-check aggregator case.
- Regenerated deployed `.claude/` tree (whole-tree deploy artifact, gitignored).
- Re-dispatch (seq 30), after a prior postflight attempt refused completion (exit 6, deploy
  stale): landed a scoped follow-up commit correcting `index-entries.json`'s stale `line_count`
  for `standards/orchestrator-runtime-files.md` (unrelated file, sibling task 618's own doc; the
  entry had drifted during an earlier phase-5 regeneration and was never committed), re-ran
  `deploy-headless.sh` to re-sync `.claude-extensions.json`'s `core`/`lean` `source_git_head`
  after intervening sibling commits had re-staled it, and committed `.claude-extensions.json`
  (global ledger, outside any single task's own `file_scope`, matching the precedent set by
  task 709's own prior sync commits).

## Decisions

- Enforcement is advisory prose only (registry-coverage boundary; undecidability at lint time of
  green-at-HEAD and of a deliberate in-scope cleanup) — matches the sibling entry-point rule's
  own posture; `validate-artifact.sh` and its test are deliberately untouched.
- A recorded baseline is a third object, distinct from and pointing at (never forking) both the
  counts-are-hypotheses obligation and the Carried-Figure Discipline.
- The rule binds at the point a full-scope gate is owed, never at the point of non-final-phase
  scoping — the existing narrowing facilities and the new wording convention are companions
  solving disjoint problems.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (prose-only documentation change)
- Tests: N/A for the landed prose itself; `verify-deploy.sh --skip-slow --only-gate 3,4` run
  after each of Phases 1-4 (doc-lint and task-reference lint both pass for this task's own edits;
  residual FAILs attributable to concurrent sibling tasks 618/551's in-flight edits, confirmed via
  `git status`/`git log`, not this task's regression)
- Files verified: Yes — all four edited source-store files are byte-identical to their deployed
  `.claude/` counterparts; `check-task-references.sh --quiet` exits 0 repo-wide
  (baseline-unchanged at 0); `validate-artifact.sh`/its test confirmed untouched
- Re-dispatch (seq 30) re-verification: `deploy_freshness_status` for `core` and `lean` both
  report FRESH after the re-sync commits above; `verify-touched.sh`'s full run (97+98 suites
  across two passes) reports 0 NEW failures (1 expected/pre-existing timeout on
  `test-gate-cache-equivalence.sh` under concurrent batch load, 2 skips attributable to sibling
  in-flight edits); the repo-wide task-reference lint's one finding is the unrelated root
  `.return-meta.json` residue named under Follow-ups, not a regression from this task

## Impacts

- Future plans naming a repo-wide or multi-check-aggregator gate not green at the starting
  commit now have an authoritative, pointed-to rule for phrasing the criterion baseline-relative,
  closing the live-symptom gap the originating incidents exhibited.
- The planner agent's own contract now instructs this phrasing at plan-authoring time, so new
  plans should not reproduce the gap going forward.

## Follow-ups

- `validate-artifact.sh` mechanization and a `## Verification Tiers` subsection index were both
  explicitly out of scope per the plan's Reasoned Exclusions and Non-Goals.
- Not fixed here (another task's own named open finding, not this task's scope): a bare,
  untracked `.return-meta.json` at the repository root (an orphaned `/meta` task-creation scratch
  file, commit `a838ced44`) trips the repo-wide task-reference lint. Already recorded as an open,
  unattributed finding in `context/standards/working-tree-residue-disposition.md`'s own table.

## References

- Plan: `specs/452_baseline_relative_gate_criteria/plans/01_baseline-relative-gate-criteria.md`
- Report: `specs/452_baseline_relative_gate_criteria/reports/01_baseline-relative-gate-criteria.md`
- Landed section: `agent-system/extensions/core/context/formats/plan-format.md`'s "Baseline-relative
  criteria for a gate that is not green at the starting commit"

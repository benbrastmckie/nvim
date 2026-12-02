# Implementation Summary: Task #588

- **Task**: 588 - Plan-authoring guidance for a step whose subject resolves from the deployed tree
- **Status**: [COMPLETED]
- **Started**: 2026-12-02T00:00:00Z
- **Completed**: 2026-12-02T00:45:00Z
- **Effort**: ~0.75 hours
- **Dependencies**: redeploy_phase_declaration_and_gate_criterion (landed; its rule was reused, never restated or re-decided)
- **Artifacts**: plans/01_deploy-tree-first-subject-rule.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Landed one new sibling subsection in `context/formats/plan-format.md` (source-store, core
extension) stating the true-read obligation for a plan step -- verification criterion or task
instruction -- whose subject's content resolves from the deployed `.claude/**` tree before the
plan's own redeploy phase has run. Propagated pointers to it from
`rules/plan-format-enforcement.md` and `agents/planner-agent.md`, then redeployed. The change is
pure guidance prose plus one coupled bookkeeping regeneration (`index-entries.json` line_count);
no new mechanical check was built, consistent with the plan's recorded advisory-prose-only
ruling.

## What Changed

- `agent-system/extensions/core/context/formats/plan-format.md` -- added
  `### True-read obligation for a pre-redeploy step naming a deployed-tree subject`, sited
  between the landed drift-gate clause's enforcement paragraph and
  `### Verification sweep independence`. States WHEN the rule binds (a subject's content
  resolving under `deployed`/default `deploy-tree-first` semantics, borrowing
  `common_test_resolve_subject`'s vocabulary verbatim), WHAT the step must do instead (run at or
  after redeploy, or declare one of three named true-read mechanisms), how it differs from and
  stays separate from the sibling drift-gate clause, WHERE it is legitimately asserted, and its
  advisory-prose-only enforcement level with the misfire reasoning.
- `agent-system/extensions/core/index-entries.json` -- regenerated the `formats/plan-format.md`
  entry's `line_count` (1497 -> 1536) via `generate-context-line-counts.sh --write`, confirmed as
  the sole diffed line.
- `agent-system/extensions/core/rules/plan-format-enforcement.md` -- appended one checklist
  paragraph in the established shape, pointing at the new subsection by name.
- `agent-system/extensions/core/agents/planner-agent.md` -- added a parallel MUST/MUST-NOT bullet
  pair to item 8's existing numbered authoring-obligations list, pointing at the new subsection
  by name.
- Deployed `.claude/**` tree -- regenerated via `deploy-headless.sh`; all three source-store
  edits confirmed present in the deployed mirror.

## Decisions

- Two sibling clauses, not one generalized rule (carried from the plan's Research Integration
  section): the landed drift-gate clause is anchored to a gate-registry-identified comparison
  GATE and reports loudly; this record's guise has no registry entry and fails silently (a clean
  exit overwriting a phase's own edit). Folding both into one rule would require rewriting the
  landed clause's gate-registry anchor, which was out of scope.
- Advisory prose only, no `scripts/validate-artifact.sh` check: distinguishing a path resolved
  for its current content from a path named descriptively as the deployed mirror of the phase's
  own edit target is a semantic judgment a text scan cannot make, and the descriptive case is the
  overwhelming common case in every meta-task plan -- a check would false-flag the common case
  rather than the rare hazard.

## Plan Deviations

- **Phase 3, task "Commit any deploy-side bookkeeping ... if the deploy produces any"** altered:
  the redeploy regenerated `.claude-extensions.json` with a different extension loadout than
  before the run (extension entries reordered, one removed, one added, `source_git_head` values
  updated). That change is not an effect of this task's own source-store edits and is not in its
  declared `file_scope`, so it was left uncommitted and reported via `issue-record.sh` rather
  than absorbed -- most likely a concurrent sibling dispatch's own extension load/unload activity
  under this multi-task batch.

## Verification

- Build: N/A (prose/bookkeeping-only task)
- Tests: Passed -- `verify-touched.sh` Phase 1 selection (14 suites, all PASS); Phase 2 selection
  (1 suite, PASS); gate 4 absolute PASS at both Phase 1 and Phase 2; gate 3,4 discharge PASS (3
  checks, 0 failures) at Phase 3; `deploy-headless.sh`'s own full verification PASS (42 checks,
  0 failures, `RESULT=landed_verify_clean`)
- Files verified: Yes -- all three source-store edits confirmed present in both the source store
  and the redeployed `.claude/**` mirror by direct grep

## Impacts

- A plan author or the planner agent authoring a future meta-task plan now has a named,
  cross-referenced rule covering a pre-redeploy step whose subject resolves from the deployed
  tree -- closing the gap the two originating issues (`iss_1794369082643_5NQvbe`,
  `iss_1794369662047_4YqXde`) identified, without touching the sibling drift-gate rule those
  issues' first guise already covers.

## Follow-ups

- The plan's own recorded future-hook candidate: a narrower cross-reference check keyed on
  whether an earlier phase of the same plan edited an invoked script's source-store mirror,
  requiring per-extension `source_dir` mirroring resolution and cross-phase state threading the
  validator does not have today -- not built here, consistent with the advisory-prose-only
  ruling.
- The `.claude-extensions.json` churn observed during the Phase 3 redeploy (see Plan Deviations)
  was reported but not investigated further; if it recurs across other concurrent-batch
  dispatches it may warrant its own look.

## References

- specs/588_plan_deploy_tree_first_subject_rule/plans/01_deploy-tree-first-subject-rule.md
- specs/588_plan_deploy_tree_first_subject_rule/reports/01_deploy-tree-first-subject-rule.md
- agent-system/extensions/core/context/formats/plan-format.md
- agent-system/extensions/core/rules/plan-format-enforcement.md
- agent-system/extensions/core/agents/planner-agent.md

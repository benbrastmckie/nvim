# Implementation Summary: Task #509

- **Task**: 509 - Make a redeploy phase declarable without polluting `file_scope`, and bar a
  pre-redeploy phase from asserting a deployed-vs-source drift gate
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T19:40:00Z
- **Completed**: 2026-12-01T20:35:00Z
- **Effort**: ~1 hour
- **Dependencies**: Task 446 (completed/archived), Task 452 (completed/archived)
- **Artifacts**: plans/01_redeploy-phase-gate-criterion.md
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Closed both halves of this record. Half (i) (an honest redeploy phase polluting its own
`file_scope`) was already ruled and implemented by a prior, archived record; this task closed
only the dispatch's remaining VERIFY residue by adding one combined fixture that pins the exact
three-entry shape (sentinel, real source path, enumerated deployed paths) the citing incident
hit. Half (ii) (a pre-redeploy phase asserting an unsatisfiable deployed-vs-source drift-gate
criterion) was genuinely open: a new sibling subsection was added to `plan-format.md`'s
Verification Tiers, propagated to `plan-format-enforcement.md` and `planner-agent.md`, with
mechanical enforcement ruled advisory-prose-only for two named reasons. The plan was authored in
the shape its own new rule prescribes and is the rule's first worked instance.

## What Changed

- `agent-system/extensions/core/scripts/tests/test-plan-file-scope-harvest.sh` — Added Case 33:
  a single `Files to modify` block declaring `__WHOLE_TREE__`, a real source-store path, and
  three deployed `.claude/**` paths, asserting the harvested array is exactly the sentinel and
  real path (in declared order), exit 0, and all three deployed entries refused and named on
  stderr. Suite raised from 53 to 56 passing assertions, 0 failed.
- `agent-system/extensions/core/context/formats/plan-format.md` — Inserted
  `### Pre-redeploy criteria for a deployed-vs-source drift gate` (42 lines), sited between
  `### Baseline-relative criteria for a gate that is not green at the starting commit` and
  `### Verification sweep independence`. States WHEN the rule binds (a gate comparing deployed
  tree against source store, per `gate-registry.data`'s `input_corpus`, with a later
  `__WHOLE_TREE__` phase in the same plan), WHAT the criterion must say instead, the
  two-discharge-point distinction (content drift vs. a fixable `line_count` staleness), WHERE
  it is legitimately asserted, that an up-front deferral is not a deviation, and the
  advisory-only enforcement ruling with two named misfire mechanisms.
- `agent-system/extensions/core/index-entries.json` — Regenerated `line_count` for
  `formats/plan-format.md`: 1446 -> 1488 (the only entry that changed).
- `agent-system/extensions/core/rules/plan-format-enforcement.md` — Appended an echo paragraph
  pointing at the new subsection by name, closing with its own
  `**Current enforcement level**:` line.
- `agent-system/extensions/core/agents/planner-agent.md` — Inserted one `MUST`/`MUST NOT` bullet
  pair into Stage 4 item 8, directly before item 9 (left untouched).
- Redeployed the `.claude/` tree via `deploy-headless.sh`, publishing all five edits.

## Decisions

- Half (i) ruling: option (3) was already implemented by a prior record (the harvester refuses
  every `.claude/**` entry and the `__WHOLE_TREE__` sentinel carries the whole-tree-regeneration
  declaration) — no new rule was written; only the missing combined-shape regression fixture was
  added.
- Half (ii) mechanical enforcement: ruled advisory-prose-only, for two concrete misfire reasons
  recorded in the new subsection itself — absolute-vs-deferred phrasing is a natural-language
  judgment a static scan cannot reliably classify, and a criterion naming a tool directly
  (`check-extension-docs.sh`) rather than a gate number would evade a check keyed on gate
  numbers.
- The drift-gate set (gates 3, 5, 13) was derived directly from `gate-registry.data`'s
  `input_corpus` column rather than frozen in prose, per the rule's own WHEN clause.

## Plan Deviations

- None (implementation followed plan exactly across all four phases).

## Verification

- Build: N/A (documentation and test-fixture task)
- Tests: Passed — `test-plan-file-scope-harvest.sh` 56/56 passed, 0 failed; scoped
  `run-all.sh --only` runs (Phase 1) and `verify-touched.sh` (Phase 4, 13 suites) both 100%
  green.
- Files verified: Yes — all five edited source files confirmed byte-identical to their deployed
  copies after redeploy; `generate-context-line-counts.sh --check` 613/613 exact both before and
  after redeploy.
- Gate 3 (doc-lint, the deployed-vs-source drift gate): PASS, 0 FAIL post-redeploy — better than
  the measured 1-FAIL starting-commit baseline, whose cause (a concurrent sibling task's
  undeployed script) was independently cleared by that sibling's own redeploy before this
  task's Phase 4 ran.
- Gate 6 (agent contracts lint): PASS, 0 failures, matching baseline.
- `check-task-references.sh`: no finding for any of the five edited files.

## Impacts

- A future plan author who writes a redeploy phase now has an explicit, sited rule for how to
  phrase a pre-redeploy phase's drift-gate criterion, with a worked example in this very plan.
- `plan-format-enforcement.md`'s checklist and `planner-agent.md`'s own authoring contract both
  carry the propagated rule, so the planning agent itself is bound by it going forward.
- No change to any gate's own pass/fail logic; gate 3 continues to report drift correctly.

## Follow-ups

- `deploy-headless.sh`'s own internal `--skip-slow` sanity pass surfaced one unrelated,
  pre-existing finding (gate 4, task-reference lint) traced to a stray untracked file at the
  repo root left over from an unrelated prior dispatch, outside this task's `file_scope`. Not
  addressed here; recorded in `issues.jsonl` for visibility. No action required by this task.
- The complete gate battery is deferred to the orchestration close per the Batch Gate Deferral
  directive in this task's dispatch, not independently run by this task.

## References

- Plan: `specs/509_redeploy_phase_declaration_and_gate_criterion/plans/01_redeploy-phase-gate-criterion.md`
- Report: `specs/509_redeploy_phase_declaration_and_gate_criterion/reports/01_redeploy-phase-gate-criterion.md`
- Progress files: `specs/509_redeploy_phase_declaration_and_gate_criterion/progress/phase-{1,2,3,4}-progress.json`
- Handoffs: `specs/509_redeploy_phase_declaration_and_gate_criterion/handoffs/`

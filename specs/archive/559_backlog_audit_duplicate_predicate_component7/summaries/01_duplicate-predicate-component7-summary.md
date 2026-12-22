# Implementation Summary: Task #559

- **Task**: 559 - Stop one low-specificity shared path from producing duplicate-of-open, and settle Component 7 under /orchestrate
- **Status**: [COMPLETED]
- **Started**: 2026-12-18T00:28:00Z
- **Completed**: 2026-12-18T00:40:00Z
- **Effort**: ~45 minutes
- **Dependencies**: `corroboration_gated_backlog_prompt` (the `--audit-verdict` argv-overflow record) — discharged: completed and archived, argv ceiling landed at `959ad3db1`
- **Artifacts**: plans/01_duplicate-predicate-component7.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Both plan phases are complete. Research had already refuted the record's own premise — the
measured miscalibration was repaired by the IDF-weighted Jaccard scorer and the Component 7
"open question" is categorically answered by an existing section of the same standard — so the
work was a regression fixture plus a documentation reconciliation, **not** a predicate change.
`audit-task-proposals.sh` is unmodified, as the plan's Non-Goals required.

## Carried-Figure Check (premise re-validation)

The dispatch flagged two description lines. Both were re-checked against live state, and the
plan's own discharge is confirmed unchanged:

1. "`meta-builder-agent` cannot call `AskUserQuestion` at all (withheld from dispatched
   subagents)" — **confirmed still accurate**, and now load-bearing: it is the stated ground of
   the new Component 7 clause's "who may pre-authorize: nobody" point.
2. "dropped edge(s) on source-repository task(s) 858" — **provenance only**, no step depended on
   it.

One figure in the plan itself was re-measured and corrected: Phase 1's Scope Hypothesis predicted
a suite green at 31/31; the measured result is 37/37. The pre-existing count was exact at 30, so
the hypothesis's error was conflating one new fixture with one new assertion.

## What Changed

- `agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh` — added Fixture I
  (+116 lines): a proposal sharing exactly one catch-all `README.md` path with an open record at
  a sub-threshold semantic score. Seven assertions pin `overlaps-open`, `mechanical_class:
  overlap`, `shared_paths` exactly the one README, `semantic_score < 0.4` (measured 0), that
  `duplicate-of-open` is NOT emitted, and that the record still appears — demoted, never
  suppressed. Paired with Fixture A's 310-analog case, it pins both sides of `record_verdict`'s
  open-side branch boundary. The corpus file is named `hermetic_corpus.json`, never
  `*state.json`, per the plan's Risks mitigation.
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md` —
  Component 7: replaced the `**Open question, not settled here**` paragraph with a settled
  clause pointing at the `Requesting a Proposal Packet, Not Filing, From an Autonomous Dispatch`
  section, and stated the three points that section entails: who may pre-authorize (nobody —
  the constraint is tool-level and categorical, so neither description wording nor
  `/orchestrate` context suffices); where the confirmation table goes when not prompted
  (nowhere as a confirmation — evidence goes to the issue log via `suggested_channel` plus the
  dispatch's own artifacts); and that a fold is foreground-only by the same entailment. Also
  corrected the stale reference-implementation pointer.
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md` — added a "Measured
  outcome of the low-specificity case" passage to the Pass 1 Disclosed Residual, and retired the
  `Fold Into Existing` "Foreground-only today" deferral bullet in favour of the now-settled
  Component 7 clause.
- `agent-system/extensions/core/index-entries.json` — regenerated the coupled `line_count` for
  `patterns/backlog-reconciliation.md`, 355 → 370. Exactly one of 621 entries changed; every
  hand-authored field untouched.
- `agent-system/extensions/core/README.md` — **no change** (review target; confirmed to carry no
  row for this note).

## Decisions

- The `index-entries.json` `summary` was reviewed against the new content and left unchanged:
  both additions are verdict-vocabulary content the existing wording already covers.
- `meta-builder-agent` Stage 3D does not exist (only 3A/3B/3C do). Rather than bare-dropping the
  stale citation, substituted its real Stages 5-6, labelled "Task Creation/Status Updates" at
  `meta-builder-agent.md:92`. `skill-meta` likewise has no "Stage 2.5"; its real heading is
  section 2, "Run the Interview (Pre-Delegation — `AskUserQuestion` Runs Here)".
- No task number appears in any edited deliverable; the new prose cites durable anchors (fixture
  names, section names) only.

## Plan Deviations

- **Redeploy declined, and reported rather than silently skipped.** The dispatch's Deploy
  Ordering section asks for a final `deploy-headless.sh` run because this task's `modified_files`
  overlap `agent-system/extensions/**`, warning that an un-redeployed tree defers completion to
  the next cycle's Inter-Cycle Redeploy Checkpoint. This dispatch did not redeploy: the plan's
  Non-Goals exclude it and no phase claims `__WHOLE_TREE__`; concurrent sibling 878 DOES declare
  `__WHOLE_TREE__`, making the redeploy that sibling's declared territory this cycle; and at
  phase close 878 held an in-flight uncommitted edit to
  `agent-system/extensions/core/scripts/validate-state.sh`, so redeploying here would have
  shipped a sibling's half-finished, unverified script into the deployed tree. **This is the one
  decision the orchestration layer may want to revisit.**
- **Phase 2's named `line_count` command is unrunnable as written**, in two independent ways: it
  named the source-store script copy (which refuses, requiring a deployed `scripts/` tree), and
  its `--only` value carried a spurious `context/` prefix (`--only` validates repo-root-relative
  source paths). Ran the byte-identical deployed copy with the corrected path.
- **Phase 1's Scope Hypothesis** predicted 31/31; measured 37/37 (see Carried-Figure Check).
- **`meta-builder-agent` Stage 3D citation** substituted rather than bare-dropped (see Decisions).

## Verification

- Build: N/A
- Tests: PASSED. `test-audit-task-proposals.sh` 37 passed / 0 failed (baseline 30/0 at HEAD
  before the edit). `run-all.sh --only test-audit-task-proposals.sh,test-backlog-prompt-filter.sh`
  2 passed / 0 failed.
- `generate-context-line-counts.sh --check`: 621 entries, 0 mismatch, CHECK PASSED.
- `check-task-references.sh`: PASS, 0 unexempted occurrences, on each of the three edited files.
- `audit-task-proposals.sh` confirmed unmodified.
- Scoped touched-path check (Batch Gate Deferral): `verify-touched.sh --task-dir ...` over Phase
  2's three touched paths, exit 0 — 10 suites selected, 102 passed, 0 failed, 0 project gates,
  1 OWED, 0 no-suite-by-class. **The complete gate set was deferred to the once-per-invocation
  batch close, not independently run here**, per the dispatch's Batch Gate Deferral directive.
- OWED path: `multi-task-creation-standard.md` (no map row, no class row). The `--cost-class
  free` fallback set ran as substitute coverage and the durable record was written to
  `records/full-sweep-owed.jsonl` — deferred to the once-per-batch `verify-deploy.sh` close,
  never forgiven.
- Files verified: Yes.
- Baseline note: the deployed `.claude/` tree was already stale for the core extension before
  this dispatch began, per the dispatch's own deploy-freshness context. Not this task's
  regression.

## Impacts

- A caller reading `backlog-reconciliation.md` can now see, without re-deriving it, that a lone
  low-specificity shared path at a sub-threshold semantic score yields `overlaps-open` and is
  rendered as a count — and that nothing is dropped at either step.
- The Component 7 / Fold two-document deferral loop is closed: neither document now defers to
  the other on the non-foreground case.
- Fixture I makes the branch boundary a regression surface, so a future threshold or
  classification change that re-promotes the uncorroborated case fails a test rather than
  silently reaching callers.

## Follow-ups

- The deployed tree still needs a core redeploy before this task's completion write, or the
  completion defers to the next cycle's Inter-Cycle Redeploy Checkpoint. Deliberately left to the
  orchestration layer (see Plan Deviations).
- The research phase's Recommendation 6 — wiring `backlog-prompt-filter.sh`'s Corroboration Bar
  into the two `/meta` surfaces — remains an explicit Non-Goal here and is still unfiled.
- `multi-task-creation-standard.md` has no suite map row or class row in the verification map;
  it is reached only by the OWED fallback. Worth a map row.

## References

- `specs/559_backlog_audit_duplicate_predicate_component7/plans/01_duplicate-predicate-component7.md`
- `specs/559_backlog_audit_duplicate_predicate_component7/reports/01_duplicate-predicate-component7.md`
- `specs/559_backlog_audit_duplicate_predicate_component7/handoffs/phase-2-handoff-20261218T003919Z.md`
- `specs/559_backlog_audit_duplicate_predicate_component7/records/full-sweep-owed.jsonl`

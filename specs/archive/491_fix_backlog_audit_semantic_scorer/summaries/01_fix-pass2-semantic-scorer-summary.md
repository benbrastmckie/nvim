# Implementation Summary: Task #491

- **Task**: 491 - Fix the Pass-2 semantic scorer whose normalization inflates against verbose corpus records
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T00:00:00Z
- **Completed**: 2026-11-29T02:15:00Z
- **Effort**: ~2 hours
- **Dependencies**: None (task 492 depends on this task; out of scope here)
- **Artifacts**: plans/01_fix-pass2-semantic-scorer.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md, source-store-deploy-boundary.md

## Overview

Replaced the Pass-2 semantic scorer's `$inter / min($la, $lb)` overlap coefficient in
`audit-task-proposals.sh` with IDF-weighted Jaccard — a corpus-derived document-frequency
weighting over a union-normalized overlap ratio — removing both the corpus-verbosity dependence
that caused the original false positive and the house-boilerplate inflation plain Jaccard alone
would not have fixed. Added two hermetic regression fixtures proven red against the pre-fix
scorer, and updated both rationale surfaces (the script's own comment block and
`backlog-reconciliation.md`) to describe the new metric, its measured scores, and a disclosed
residual trade-off.

## What Changed

- `agent-system/extensions/core/scripts/audit-task-proposals.sh` — added `document_frequency($corpus)`
  and `idf($w; $df; $N)` defs; replaced `token_overlap_score` with an IDF-weighted Jaccard form
  taking the DF table and corpus size; threaded the DF table/`$N` through `proposal_result`/
  `record_verdict`; left `tokenize`, `stopwords`, and every mechanical branch
  (`mech_class`/`covered`/`all_covered`/`any_overlap`/`shared_paths`) byte-for-byte unchanged;
  rewrote the `SEMANTIC_THRESHOLD` comment block to document the new metric, measured scores,
  rejected alternatives, and the disclosed residual.
- `agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh` — added Fixture F
  (long verbose record, structural vocabulary only, single-document corpus) and Fixture G
  (boilerplate-only sharing at comparable length, 7-document corpus using the repo's real house
  boilerplate paragraph), each asserting the verdict, `mechanical_class`, and a numeric
  `semantic_score` below threshold via a `probe_pair()` helper that re-invokes the script's own
  `record_verdict` def with its threshold argument forced to 0 (only flips the emit-or-suppress
  branch, never the score computation).
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md` — Pass 2's metric
  description (:81, now shifted) rewritten to describe IDF-weighted Jaccard; False-Negative
  Posture section updated with a "Disclosed residual" paragraph on the extreme-length-asymmetry
  false negative.
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` for the
  `backlog-reconciliation.md` entry (199 -> 217); incidentally also corrected one pre-existing,
  unrelated drift (`formats/issue-log.md`: 376 -> 391) produced by the same `--write` run.
- Deployed `.claude/**` mirror regenerated via `deploy-headless.sh`; `.claude-extensions.json`'s
  `core` entry no longer reports stale.

## Decisions

- Adopted IDF-weighted Jaccard (union-normalized, corpus-derived document-frequency weighting)
  over plain Jaccard or proposal-side normalization — the latter is mathematically identical to
  the defective metric whenever the proposal is the smaller side, and plain Jaccard alone still
  clears threshold on a boilerplate-only-sharing pair at comparable length.
- Kept `SEMANTIC_THRESHOLD` at 0.4: the measured true-positive margins (0.4447 hermetic, 0.4410
  under the live corpus's DF table) are comparable to the plan-time estimates, so no narrowing
  demonstrated a need to lower it.
- Disclosed, rather than attempted to close, the extreme-length-asymmetry false negative: any
  union-normalized measure under-scores a terse genuine duplicate against a ~40x-longer record;
  no measured Jaccard-shaped candidate closes this without reopening a false-positive shape this
  task fixes.
- Landed the metric fix (Phase 1) before the regression fixtures (Phase 2) so no concurrently
  dispatched sibling task's own Gate 8 run observed a transiently red shell suite; obtained the
  red proof against the pre-fix scorer as a one-time, out-of-band scratchpad measurement instead
  of wiring a `git show` dependency into the permanent hermetic suite.

## Plan Deviations

- **Phase 2** (caught and corrected within the phase, before closing it): a first draft wired the
  pre-Phase-1 red-proof demonstration (`git show` + probe) directly into
  `test-audit-task-proposals.sh` as a permanent per-run step. The plan's own Risks & Mitigations
  decision note explicitly requires this to stay a one-time, non-wired step since the hermetic
  suite must not depend on git history. Removed the git-dependent setup/probe calls and the
  now-unused helpers before closing the phase; re-confirmed the suite still passes
  git-independently. Recorded in `issues.jsonl` (class: "plan deviation caught and corrected").

## Verification

- Build: N/A (bash/jq script, no build step)
- Tests: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh` -> 24 passed, 0 failed. Re-confirmed in default (deployed-tree) mode post-redeploy: 24 passed, 0 failed.
- Files verified: Yes — deployed copies of all three edited deployable source-store files diff IDENTICAL against source; `generate-context-line-counts.sh --check` clean (613/613 exact).

## Impacts

- The Pass-2 shortlist no longer fires on proposals sharing only this repo's structural
  vocabulary or house boilerplate with a verbose or boilerplate-bearing corpus record, which
  should materially reduce non-genuinely-new, non-mechanically-corroborated verdict volume on a
  live backlog-reconciliation run (the motivating incident's proposal drew 56 such verdicts under
  the pre-fix scorer).
- Task 492's precondition (re-measure verdict volume against the corrected scorer before
  implementing its consumer-side confirm-contract work) is now satisfiable.
- The mechanically-corroborated path (`exact`/`subset`/`superset`/`overlap` verdicts) is
  unaffected — confirmed via Fixture A's existing assertions and a targeted diff-grep showing no
  mechanical-branch or tokenizer line changed.

## Follow-ups

- Task 492 (consumer-side confirm contract in `commands/task.md`/`review.md`/`errors.md`) can now
  proceed, re-measuring verdict volume against this corrected scorer per its own precondition.
- The post-fix `audit_verdict` blob size in `specs/state.json` is now measurable; still unfiled
  as its own task per the dispatch's deliberate out-of-scope decision — measure first, file only
  if still warranted.
- One pre-existing, unrelated repo-wide lint failure was observed during this task's redeploy
  (`lint-dead-command-recommendations.sh`, 99 violations across 30 files this task never
  touched) and is flagged for operator follow-up — not fixed here, out of this task's territory.

## References

- Plan: `specs/491_fix_backlog_audit_semantic_scorer/plans/01_fix-pass2-semantic-scorer.md`
- Research report: `specs/491_fix_backlog_audit_semantic_scorer/reports/01_fix-pass2-semantic-scorer.md`
- Phase notes: `specs/491_fix_backlog_audit_semantic_scorer/.phase-notes/phase-{1,2,3,4}.md`

# Phase 1 Notes — IDF-weighted Jaccard replacement

- Pre-edit HEAD sha (Phase 2 red-proof source): 9c26c7c981ef0b6313ca0d842c4940f96cae4300
- Scoped suite: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh`
  -> 16 passed, 0 failed (matches starting-commit baseline count; deploy-tree-first default mode
     verifies the stale deployed copy, so CORE_TEST_SUBJECT_MODE=source-store is required until
     Phase 4's redeploy).
- Diff touches no `mech_class`/`covered`/`all_covered`/`any_overlap`/`shared_paths`/`tokenize`/
  `stopwords` line (confirmed via targeted grep over `git diff`).

## Measured scores (both DF regimes)

Must-catch true positive (310-analog "session heartbeat never fires..." vs 272-analog
"task-lock heartbeat never fires..."):
- Hermetic Fixture A corpus (N=2 documents, 302 + 272): semantic_score = 0.4447 — clears 0.4,
  ~11% margin. Matches the plan-time prediction (0.4447) exactly.
- Live corpus DF table (N=758 documents, same two text bodies): semantic_score = 0.4410 —
  clears 0.4, ~10% margin. Close to the plan-time prediction (0.428); the live corpus has grown
  since the research measurement, which perturbs DF slightly without changing the outcome.

Original false-positive shape (short proposal vs. long record 390,
`migrate_mis_sited_agent_system_tasks`, 933 unique tokens), measured against the CURRENT live
corpus (N=758 — record 390 is still live, not yet archived):
- Using a short proxy proposal text (9 tokens; the original 195-token proposal text from the
  2026-11-05 incident was not preserved anywhere accessible, so this is an approximation, not a
  byte-identical replay): semantic_score = 0.0047 — far below 0.4. The proposal no longer even
  appears in `record_verdict` output for 390 (mechanical_class "none", score below threshold, not
  scope-blind since 390 declares a file_scope) — `else empty` branch, i.e. no spurious verdict
  line at all. Qualitatively confirms the union-normalized, DF-weighted metric no longer inflates
  against a verbose, unrelated record.

## Threshold decision

Kept `--argjson threshold 0.4` (line unchanged structurally, now further down due to added defs).
Both measured true-positive margins (~10-11%) are comparable to the plan-time estimates — no
narrowing that would justify lowering the threshold. Not raised either (dispatch prohibits raising
to quiet output).

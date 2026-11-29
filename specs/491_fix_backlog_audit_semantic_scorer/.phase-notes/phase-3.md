# Phase 3 Notes — Rationale surfaces updated

- `agent-system/extensions/core/scripts/audit-task-proposals.sh`: `SEMANTIC_THRESHOLD` comment
  block rewritten (comment-only; confirmed via targeted `git diff` grep that every changed line
  in this phase starts with `#`). Names IDF-weighted Jaccard, the measured scores from Phases
  1-2 (both DF regimes, both regression fixtures), the two rejected alternatives with their
  reasons, and the disclosed extreme-length-asymmetry residual.
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md`: Pass 2 bullet (:81)
  rewritten to describe IDF-weighted Jaccard; False-Negative Posture section (:104) updated to
  name the corrected metric and add a "Disclosed residual" paragraph (recall-biased framing
  retained unchanged, per the plan's instruction).
- `agent-system/extensions/core/index-entries.json`: regenerated via
  `REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`
  (the script refuses to run from the source-store tree unless `REPO_ROOT` is set, same
  bypass pattern as `check-extension-docs.sh`). `patterns/backlog-reconciliation.md`'s
  `line_count` moved 199 -> 217. `--check` now reports all 613 entries exact.
  - Incidental fix: the same `--write` run also corrected one PRE-EXISTING, unrelated drift
    (`formats/issue-log.md`: `line_count` 376 -> 391) that this task did not cause. Left in
    place rather than hand-reverted: `index-entries.json` is wholly within this task's declared
    `file_scope`, the fix is purely mechanical (derived from `wc -l`, no judgment call), and
    selectively reverting it would require re-introducing a known-stale value on purpose.
  - Summary field for the `backlog-reconciliation.md` entry ("Two-pass ... semantic
    token-overlap ...") was left unchanged — still an accurate description of the entry at the
    level that field operates (IDF-weighted Jaccard is itself a form of token-overlap scoring);
    no edit was needed per the plan's "update the summary only if the edits made it inaccurate"
    instruction.
- Confirmed no other surface carries a normalization claim: fresh grep for
  `smaller side|smaller token set` over `agent-system/extensions/core/` returns no hit
  describing the live metric (the only two hits are inside this phase's own new comment block,
  describing the PRIOR, now-fixed metric by way of explaining the fix — exactly the content the
  plan's own task list asks this comment block to carry: "record that proposal-side
  normalization was rejected..."). `docs/reference/standards/multi-task-creation-standard.md:359`
  still reads "a recall-biased token-overlap shortlist" — accurate, unchanged.
- No new `context/patterns/` file added (per Non-Goals).

## Verification

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh`
  -> 24 passed, 0 failed (unchanged from Phase 2 — this phase touches no executable line).
- `bash .claude/scripts/verify-touched.sh --task-dir "<task-dir>" agent-system/extensions/core/scripts/audit-task-proposals.sh agent-system/extensions/core/context/patterns/backlog-reconciliation.md agent-system/extensions/core/index-entries.json`
  -> 7/7 selected suites passed. Ran against the still-STALE deployed mirror (core's redeploy is
  Phase 4's job), so this is the scoped discharge appropriate to this phase per the dispatch's
  Batch Gate Deferral directive — the actual validation of this task's source-store edits is the
  `CORE_TEST_SUBJECT_MODE=source-store` run above, plus Phase 1/2's own measurements.
- `REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check`
  -> clean, 613/613 exact.

# Implementation Summary: Task #703

- **Task**: 703 - delete_review_stack_inference_route
- **Status**: [COMPLETED]
- **Started**: 2026-11-26T15:49:10Z
- **Completed**: 2026-11-26T18:10:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: narrow_handoff_to_print_slice (satisfied, completed)
- **Artifacts**: plans/01_delete-review-stack-route.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md, source-store-deploy-boundary.md, no-task-references-in-deliverables.md, no-record-versioning-in-deliverables.md

## Overview

Deleted the review-stack inference route from the source store: the 1,572-line
`scripts/review-stack-prepare.sh` and its 1,136-line test suite, their two `manifest.json` rows
and one `suite-classification.data` row, the whole `review_base` declaration surface in
`context/standards/repo-level-declarations.md`, and the review-stack manifest row in
`context/standards/orchestrator-runtime-files.md`. The `git commit-tree` + compare-and-swap
`git update-ref` idiom the deleted script was cited as implementing is kept and re-pointed to
`scripts/slice-series.sh`'s `ss_cmd_build()` in both documents that cite it. All four plan phases
completed and are committed; the deployed `.claude/` tree is regenerated without the two deleted
files.

## What Changed

- `agent-system/extensions/core/scripts/review-stack-prepare.sh` — deleted outright (all four subcommands).
- `agent-system/extensions/core/scripts/tests/test-review-stack-prepare.sh` — deleted outright.
- `agent-system/extensions/core/manifest.json` — removed the two rows naming the deleted files.
- `agent-system/extensions/core/scripts/tests/suite-classification.data` — removed the one classification row.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — deleted the whole
  `review_base` Declaration section and the two Overview clauses that introduced the key.
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — deleted the
  review-stack manifest Class Table row; repaired the adjacent slice-series row's two dangling
  cross-references to it, stating the commit-between-pushes hazard inline instead.
- `agent-system/extensions/core/context/patterns/ref-plumbing-landing.md` — re-pointed the
  Audience line and the Landing Mechanism closing sentence to `scripts/slice-series.sh`'s
  `ss_cmd_build()`/`ss_overlay_slice_tree()`, keeping the `git commit-tree`/compare-and-swap
  `git update-ref` technique.
- `agent-system/extensions/core/context/standards/git-workflow-narrative.md` — re-pointed the
  compare-and-swap citation (and its companion sentence describing what the cited section
  covers, kept internally consistent) the same way; corrected the stale "Milestone Completion:
  Prepare, Never Push" paragraph to match the live `milestone-review-handoff.sh` (`review.state`/
  `review.updated` only, no `review.ref`, a single `/slice` line, never `/please`/`/merge`).
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` fields for the
  three edited prose files plus `orchestrator-runtime-files.md` (exactly 3 fields changed, all
  `line_count`; `ref-plumbing-landing.md`'s count happened to stay net-zero).
- Deployed `.claude/` tree — the two deleted scripts removed directly (gitignored, disposable
  deploy artifact; targeted orphan removal per the sanctioned remedy for narrow drift), then
  `deploy-headless.sh` re-run to a clean `RESULT=landed_verify_clean`.

## Decisions

- Widened Phase 3's `git-workflow-narrative.md` edit slightly beyond the plan's literal "closing
  sentence" framing: the immediately-preceding sentence also described the (now-deleted) review
  ref, and leaving it unedited would have made it inconsistent with the just-rewritten
  `ref-plumbing-landing.md` section it cites. Rewrote it to describe a slice ref instead, inside
  the same paragraph the plan already scoped.
- Phase 4's redeploy task was altered: `deploy-headless.sh`'s default resync mode is
  additive-only by design and never deletes a file whose source was removed, so the first
  redeploy landed but failed gate 13 (orphan detection) on the two deleted scripts still present
  in `.claude/`. Removed them directly from the gitignored `.claude/` tree — the documented,
  sanctioned remedy for narrow, known drift (as opposed to a full `--wipe` regenerate) — then
  re-verified and re-deployed, both clean.
- `verify-touched.sh` was invoked with each phase's own declared paths as explicit arguments
  throughout, rather than its bare no-argument form, because this shared working tree currently
  carries many uncommitted sibling-task edits from a concurrent multi-task `/orchestrate` batch;
  the default derivation would have pulled in a much larger, unrelated suite set.

## Plan Deviations

- **Phase 4, redeploy task** altered: targeted orphan removal interposed between two
  `deploy-headless.sh` invocations (see Decisions above and the plan's own inline
  `*(deviation: altered — ...)*` annotation).
- No other deviations; all four phases otherwise followed the plan as written.

## Verification

- Build: N/A (markdown/shell source-store edits, no build step).
- Tests: `test-manifest-scripts-sync.sh` green; each phase's scoped `verify-touched.sh` run green
  for every suite this task's own edits could affect; `generate-context-line-counts.sh --check`
  clean; `verify-deploy.sh --skip-slow` 41/41 clean; `deploy-headless.sh` reports
  `RESULT=landed_verify_clean`.
- Files verified: Yes — both deletions confirmed absent from both the source store and the
  deployed tree; all VERIFY BY greps (script name, `review_base`, `--review-base`) return exactly
  the expected sets.

## Impacts

- Any consumer repository that still has its own builder analogous to the deleted script is
  unaffected by this change — those are retired by their own repositories, not by this one.
- A future backlog or proposal audit that flags this deletion as duplicating the restack
  subcommand's own prior removal is the reversal of that already-closed deliverable, not a
  duplicate — the restack subcommand was deleted along with the rest of this script.

## Follow-ups

- Two pre-existing, unrelated issues surfaced repeatedly during this task's `verify-touched.sh`
  runs and were logged non-fatally rather than acted on (out of this task's `file_scope`):
  `test-gate-cache-equivalence.sh`'s pre-baselined EXPECTED timeout, and
  `test-lint-unit-integration-boundary.sh`'s live-corpus check naming four already-committed
  suites with no bearing on `review_base`/`review-stack-prepare.sh`
  (`test-lean-challenge-observe.sh`, `test-sapience-remember.sh`, `test-sapience-tag-pending.sh`,
  `test-slice-series.sh`).

## References

- Plan: `specs/703_delete_review_stack_inference_route/plans/01_delete-review-stack-route.md`
- Report: `specs/703_delete_review_stack_inference_route/reports/01_delete-review-stack-route.md`
- `context/patterns/deploy-orphan-detection.md` — the additive-only redeploy property and the
  targeted-removal remedy used in Phase 4.

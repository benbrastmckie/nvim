# Implementation Summary: Pre-dispatch surfaces share dirty-tree admission verdict

- **Task**: 753 - pre_dispatch_surfaces_share_dirty_tree_admission_verdict
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T00:00:00Z
- **Completed**: 2026-12-06T05:45:00Z
- **Effort**: ~6 hours
- **Dependencies**: None
- **Artifacts**: plans/01_shared-admission-verdict-and-dirty-tree-warning.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Converted `batch_admission_evaluate`'s `dirty_primary_tree` refusal into a non-blocking,
once-per-invocation warning carried into every dispatch file of an invocation, added a
three-layer bounded cause guess plus a `/meta` follow-up suggestion for a known-writer path,
routed every batch-presenting surface (pre-dispatch review, next-batch suggester, roadmap-batch
lint) through one shared presentation wrapper, moved the two surviving refusals
(`off_integration_branch`, `isolation_unimplemented`) ahead of session mint, and made an
authored roadmap batch's rendered command state exactly why each omitted member is omitted. All
7 plan phases completed; the deployed tree was regenerated and verified clean against source.

## What Changed

- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` — `BATCH_ADMISSION_DIRTY_WARNING` result variable; warn-and-proceed conversion of step 5; first-cycle computation + batch-record persistence + later-cycle replay (never re-reading the tree); `batch_admission_dirty_warning_render` (operator/dispatch audiences); `_bal_refusal_message` (shared refusal-text helper); `_bal_classify_path`/`_bal_known_writer_lookup`/`_bal_layer3_last_commits`/`_bal_compose_dirty_paths_json` (the three-layer cause guess); `batch_admission_present_verdict` (presentation-only wrapper, `dry_run` hardcoded internally)
- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` — additive `READY_REASON` array and `task_readiness_reason()` accessor
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` — `_render_omission_reasons()` naming each omitted member's reason and flagging a terminal member as a FINDING; `snb_present_verdict_or_exit()` shared preamble for both Mode A and Mode B
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — `invocation_dirty_warning` capture + stderr render in `cycle_plan_admission()`; additive `dirty_tree_warning` key on `plan_json`; `--dirty-warning` threaded into every live dispatch row and the `--dry-run` row builder
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — `--dirty-warning` flag; additive `## Dirty Tree Warning` section
- `agent-system/extensions/core/commands/orchestrate.md` — new session-free early-refusal block in STAGE 0, ahead of session mint
- `agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh` — up-front whole-invocation-verdict preamble before the Class A-K walk
- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` — same preamble, ad hoc (empty session_id)
- Seven test suites updated/extended: `test-batch-admission-lib.sh` (141 cases), `test-task-readiness-lib.sh` (24), `test-orchestrate-suggest-next-batch.sh` (40), `test-orchestrate-cycle-plan.sh` (563), `test-orchestrate-build-dispatch.sh` (301), `test-orchestrate-predispatch-review.sh` (52), `test-lint-roadmap-batch-proposals.sh` (25), plus `test-lint-fixture-dependency-declaration.sh`'s seeded fixture (18)
- Four prose surfaces updated: `context/standards/repo-level-declarations.md`, `context/standards/git-workflow-narrative.md`, `rules/git-workflow.md`, `context/standards/orchestrator-runtime-files.md`
- `agent-system/extensions/core/index-entries.json` — `line_count` entries auto-repaired by the Phase 7 redeploy
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — reviewed, dated ceiling move for `commands/orchestrate.md` (22,000 B -> 23,500 B), following that file's own established house convention

## Decisions

- The warning object's `state_territory` field is a JSON array (not the refusal message's old comma-joined string), since it is now a structured artifact threaded into dispatch files, not prose
- `batch_admission_present_verdict` hardcodes `dry_run="true"` internally and accepts no such parameter, so no presentation call site can accidentally write or pre-empt the live cycle's batch record
- Layer 2's known-writer table stays a one-row static lookup (`slice-plan-dir` -> `/slice --plan` STEP 4a), matching the task's own writer-sweep measurement; no discovery mechanism or registration convention was built
- `isolation_unimplemented` moved early alongside `off_integration_branch` (both session-free, both now checked ahead of session mint)

## Plan Deviations

- None against the plan's own phase tasks. Two production bugs were found and fixed by the plan's own fixtures during Phase 5 and Phase 6 (not deviations from the plan, but necessary closures the plan's test-writing tasks surfaced):
  - Two `jq` calls in the warning-construction path were missing `-c` (compact), leaking pretty-printed JSON into a shell variable — invisible to every `jq`-based test assertion, caught only when a fixture grepped a single line out of a captured argv log.
  - `orchestrate-suggest-next-batch.sh`'s new preamble helper branched on a result variable set inside a `$(...)` command substitution, which forks a subshell and discards the assignment — the refuse branch was dead code until fixed.
- A seeded fixture in `test-lint-fixture-dependency-declaration.sh` needed updating for the new `batch-admission-lib.sh` dependency; not a deviation, a necessary consequence of the real dependency the lint correctly detected.

## Verification

- Build: N/A (shell/markdown repository)
- Tests: Passed — all 7 suites the plan names as "must be green at the end" pass directly against the now-redeployed tree: `test-batch-admission-lib.sh` 141/0, `test-orchestrate-cycle-plan.sh` 563/0, `test-orchestrate-build-dispatch.sh` 301/0, `test-task-readiness-lib.sh` 24/0, `test-orchestrate-suggest-next-batch.sh` 40/0, `test-orchestrate-predispatch-review.sh` 52/0, `test-lint-roadmap-batch-proposals.sh` 25/0
- Files verified: Yes
- Gates 3/5/13 (deployed-vs-source drift, deferred by every phase before Phase 7): `verify-deploy.sh --only-gate 3,5,13` — PASS, 4 checks, 0 failures
- `check-extension-docs.sh`: PASS, all 25 extensions
- `check-task-references.sh agent-system/`: PASS, 0 occurrences
- End-to-end synthetic dirty-tree fixture (manual, against the deployed library): admit, one warning naming the dirty path with a layer-1 classification, do-not-stage instruction present — the DONE WHEN criterion, confirmed directly
- `shellcheck`/`bash -n`: clean (no new findings) on every touched shell file

## Impacts

- An operator's `/orchestrate` invocation over a repository with pre-existing uncommitted work outside the state territory now dispatches normally with a named, scoped warning, instead of refusing the whole invocation (the two measured incidents this task was created to close)
- Every batch-presenting surface (pre-dispatch review, next-batch suggester, roadmap-batch lint) now agrees with the live cycle's own admission verdict
- A doomed invocation (wrong branch, unimplemented isolation mode) is refused before session mint, queue registration, and Pre-Dispatch Review, rather than after a full Move 4/Move 5 pass

## Follow-ups

- Pre-existing, out-of-scope: Gate 20's eager-load TOTAL (rules/*.md + CLAUDE.md parent chain) was already over its fixed baseline before this task started, and this task's own required `rules/git-workflow.md` edit added a small further increment. Both per-file ceilings stay green; fixing the total would mean trimming unrelated content accumulated by other work over this session — recorded via `issue-record.sh`, left for separate attention.

## References

- Plan: `specs/753_pre_dispatch_surfaces_share_dirty_tree_admission_verdict/plans/01_shared-admission-verdict-and-dirty-tree-warning.md`
- Research report: `specs/753_pre_dispatch_surfaces_share_dirty_tree_admission_verdict/reports/01_shared-admission-verdict-and-dirty-tree-warning.md`
- Per-phase handoffs: `specs/753_pre_dispatch_surfaces_share_dirty_tree_admission_verdict/handoffs/`

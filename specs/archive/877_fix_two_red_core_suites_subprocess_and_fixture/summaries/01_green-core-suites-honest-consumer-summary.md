# Implementation Summary: Task #877

- **Task**: 877 - Make the core suite battery green in the source store and honest in a deploy consumer
- **Status**: [COMPLETED]
- **Started**: 2026-12-23
- **Completed**: 2026-12-24
- **Effort**: ~6 hours (6 phases)
- **Dependencies**: None
- **Artifacts**: plans/01_green-core-suites-honest-consumer.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Fixed one red core suite and three honesty defects in a deploy consumer: `test-batch-admission-lib.sh`'s
case 21e was flaky due to its own counting instrument, not the library under test; a context-budget
fixture was coupled to the live deployed tree; a mixed-posture `.gitignore` case made a repo-wide check
misreport; and the source-store-only skip channel needed extending plus a deployed-tree orphan prune so a
consumer's redeploy honestly reflects what the source store still owns.

## What Changed

- `agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` — case 21e's `real_git`
  capture switched from `command -v git` to `type -P git`. Root cause: `common.sh:682` defines a
  `git()` safety-guard FUNCTION whenever a test script's basename matches `test-*.sh`; `command -v`
  on a defined function returns the bare function name, not a path, so the case's fakebin shim's
  `exec "$real_git" "$@"` re-resolved via PATH straight back to itself — a same-PID self-exec loop
  bounded only by the surrounding `timeout 5`. The library's own guarantee (one `git log` call
  regardless of path count) was never broken.
- `agent-system/extensions/core/scripts/tests/test-verify-deploy-context-budget.sh` — replaced a
  wholesale `ln -s "$REPO_ROOT/.claude" "$FIXTURE/.claude"` with a point-in-time `cp -a` of the whole
  tree. A narrower, 4-gate-scoped copy was tried first and found insufficient: the suite's own
  baseline runs the full `--max-cost moderate` gate set, and other free/moderate gates (manifest
  parity, postflight-boundary lint) also read deep into `.claude/` independently of Gate 20.
- `agent-system/extensions/core/scripts/lib/specs-ignore-lib.sh` — `specs_tree_is_gitignored()`
  switched to `git check-ignore --no-index -q -- specs`, which correctly reports a mixed posture
  (tree excluded, one or more files force-tracked beneath it) as ignored; the index-aware default
  form wrongly reports "not ignored" the instant any path beneath `specs/` is tracked.
  `path_is_gitignored()` stays index-aware on purpose (deliberate asymmetry, documented in the
  header and pinned by a regression fixture).
- `agent-system/extensions/core/scripts/check-runtime-file-tracking.sh` — Check C's FAIL-branch
  remediation text now distinguishes "remove the offending line" (it targets only the provenance
  probe) from "narrow the pattern instead" (it also legitimately excludes other content).
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md`,
  `agent-system/extensions/core/index-entries.json` — added a clarifying paragraph confirming the
  posture split stays two-way (the mixed shape is a variant within "whole-tree-ignored", not a third
  posture); corrected a stale `line_count` field.
- `agent-system/extensions/core/scripts/tests/run-all.sh` — `SOURCE_STORE_REQUIRED_BASENAMES`
  extended with four confirmed-by-measurement entries (not six, as the task description assumed):
  `test-deploy-propagation.sh`, `test-gate-cache-equivalence.sh`, `test-routing-resolution.sh`,
  `test-verify-deploy-gate-selection.sh`.
- `agent-system/extensions/core/scripts/verify-touched.sh` — confirmed (with an explanatory
  comment) that it already honours the roster by pure delegation to the resolved `run-all.sh`.
- `agent-system/extensions/core/scripts/tests/known-failures.txt` — repointed
  `test-gate-cache-equivalence.sh`'s failure mode (1) at the new roster channel; failure mode (2)
  (genuine load-sensitivity) stays recorded.
- `agent-system/extensions/core/scripts/deploy-headless.sh` — default (non-`--wipe`) mode now runs a
  post-regeneration orphan prune: calls the pre-existing `manager.find_orphans()` detection path
  (the same one `verify-deploy.sh` gate 13 already uses) and deletes every path it returns, reporting
  each removal by name. `find_orphans()` already excludes runtime artifacts, merged/generated paths
  (including `settings.json`/`settings.local.json`), and every `.syncprotect`-listed path, so this
  step adds no new exclusion logic.
- `agent-system/extensions/core/scripts/tests/test-specs-ignore-lib.sh`,
  `test-runtime-file-tracking.sh`, `test-run-all-selection.sh`, `test-deploy-orphans.sh` — new
  regression cases for the mixed posture, the roster SKIP/RUN behaviour, and the actual prune
  (unowned file removed, `.syncprotect`-listed file preserved).

## Decisions

- Case 21e's verdict: the library honours its guarantee (measured: 13 batched `git log` calls across
  a 312-invocation whole-suite trace); the defect was entirely in the test's own counting
  instrument. The library was left unchanged.
- Context-budget fixture isolation: a full `cp -a` of `.claude/` at setup time, not a narrower
  per-gate copy, because the suite's own baseline exercises every free/moderate gate, not just the
  four named in the original research.
- The source-store-required roster addition is four suites, not six, by direct measurement in the
  consumer — the task description's premise was followed only insofar as it told me to measure, not
  to trust its own count.
- `/home/benjamin/Projects/Sapience` (the originally-named consumer) has no `.git` at its root and
  `deploy-headless.sh` refuses to deploy outside a git repository. Rather than `git init`-ing a
  directory outside this task's declared scope on my own authority, substituted the nested
  git-backed consumer `/home/benjamin/Projects/Sapience/sapience-app` for every Phase 6 consumer
  confirmation.

## Plan Deviations

- **Task 4.1** altered: measured FOUR source-store-required suites, not six as the plan's Scope
  Hypothesis assumed — `test-git-commit-scoped.sh` and `test-source-store-path-lib.sh` genuinely
  pass in the consumer.
- **Task 5.5** deferred: consumer confirmation of the prune, per this phase's own Verification
  section's explicit "deferred by name to Phase 6" instruction — completed in Phase 6.
- **Task 6.2** altered: redeployed `/home/benjamin/Projects/Sapience/sapience-app` instead of
  `/home/benjamin/Projects/Sapience` itself (no `.git` at that root).

## Verification

- Build: N/A (shell scripts + Lua)
- Tests: `test-batch-admission-lib.sh` 145/145, `test-verify-deploy-context-budget.sh` 15/15,
  `test-specs-ignore-lib.sh` 15/15, `test-runtime-file-tracking.sh` 19/19, `test-deploy-orphans.sh`
  12/12, `test-run-all-selection.sh` 45/49 (4 pre-existing unrelated failures). DONE WHEN bar
  (`test-batch-admission-lib.sh` + `test-verify-deploy-context-budget.sh`): 2 passed, 0 failed.
- Files verified: Yes — every edit confirmed against the source-store copy directly
  (`CORE_TEST_SUBJECT_MODE=source-store` or a temporary resolution-order swap, reverted before
  commit) before relying on deployed-tree behaviour, consistent with the plan's True-Read
  obligation.
- Consumer confirmation (`sapience-app`, substituted per the deviation above): Check C SKIPPED
  (not FAILED), exit 0; all four rostered suites print the named SKIP line, 0 passed/4 skipped;
  `implement.md`/`plan.md`/`research.md` absent from deployed `commands/`; `test-common-lib.sh`
  74/74 passing.

## Impacts

- `test-batch-admission-lib.sh` and `test-verify-deploy-context-budget.sh` are reliably green in the
  source store (no flake).
- A consumer repository with a mixed-posture `specs/` tree gets an honest Check C SKIP instead of a
  false FAILED.
- A consumer redeploy now honestly removes deployed files no loaded extension owns, instead of
  accumulating orphans indefinitely (the additive-only copy engine's one gap).
- Four genuinely source-store-only suites now SKIP (not fail) in a deploy consumer, through the
  channel `run-all.sh` and `verify-touched.sh` both already honour.

## Follow-ups

- The plan's description named this consumer path as `/home/benjamin/Projects/Sapience`; that
  directory has no `.git` at its root despite carrying its own deployed `.claude` tree from
  2026-12-16. Worth a owner decision on whether to `git init` it, or whether it was never meant to
  be a git-tracked deploy target in the first place.
- `test-run-all-selection.sh`'s 4 pre-existing PART 1 failures (`case1`, `case1b`, `case3`,
  `case-fixture-b`, all against `suite-selection-lib.sh`/`coupled-surface-lib.sh`) are unrelated to
  this task and were not investigated further.
- Two NEW failures surfaced in Phase 6's final union touched-path check
  (`test-gate-lock.sh` timeout, `test-lint-unit-integration-boundary.sh` classification-data
  coverage gaps for suites named by other concurrently-landing tasks) are both unrelated to this
  task's file_scope; recorded via `issue-record.sh`, not acted on here.

## References

- `specs/877_fix_two_red_core_suites_subprocess_and_fixture/plans/01_green-core-suites-honest-consumer.md`
- `specs/877_fix_two_red_core_suites_subprocess_and_fixture/progress/phase-{1..6}-progress.json`

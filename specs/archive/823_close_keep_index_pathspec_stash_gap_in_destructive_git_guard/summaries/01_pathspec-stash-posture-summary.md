# Implementation Summary: Task #823

- **Task**: 823 - Close keep-index pathspec stash gap in destructive-git guard
- **Status**: [COMPLETED]
- **Started**: 2026-12-13T14:24:01Z
- **Completed**: 2026-12-13T15:10:00Z
- **Effort**: ~45 minutes
- **Dependencies**: None
- **Artifacts**: plans/01_pathspec-stash-posture.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Adopted Option (a): `guard-destructive-git.sh`'s `stash_revert` detector now blocks a
pathspec-bearing `git stash push` on a dirty tree — with or without `--keep-index` — under the
existing `stash_revert` class, so the snapshot and grant exemptions release it with no new
wiring. `rules/git-workflow.md` moved the pathspec form out of "Not blocked" into "Forbidden on
a dirty tree", and `context/standards/git-workflow-narrative.md` records the adopted posture and
the three rejected alternatives on their own merits.

## What Changed

- `agent-system/extensions/core/hooks/guard-destructive-git.sh` — the `push)` arm's
  `stash_has_path_after_sep` branch now sets `MATCHED=1` (class `stash_revert`) with a
  pathspec-specific `REASON` instead of falling through; the header comment, the inline
  rationale comment ahead of the detector, and the stderr guidance block were all rewritten to
  state the current posture on its own merits.
- `agent-system/extensions/core/scripts/tests/test-guard-destructive-git.sh` — the two
  pre-existing pathspec `assert_allowed_dirty` cases flipped to `assert_blocked_dirty`; added the
  measured incident's literal command (`git stash push --keep-index -- import_history.py`) and a
  flag-mixed multi-file case; added a clean-tree no-over-block case and a `stash_revert`
  grant-release case for the pathspec form.
- `agent-system/extensions/core/rules/git-workflow.md` — the pathspec-stash bullet moved from
  "Not blocked" to "Forbidden on a dirty tree", stating what it discards and that `--keep-index`
  doesn't change that for an unstaged edit.
- `agent-system/extensions/core/context/standards/git-workflow-narrative.md` — the Item 7 verdict
  region rewritten to record the adopted posture (block, same class as whole-tree) and all three
  rejected alternatives (`--keep-index`-only, path-content-aware predicate, rule-text-only)
  argued on their own merits.
- `agent-system/extensions/core/index-entries.json` — `line_count` for
  `standards/git-workflow-narrative.md` refreshed to 425 (measured `wc -l`); `summary` reviewed
  and left unchanged (content revision within an already-named topic, not a new topic).

## Decisions

- Blocked the pathspec form unconditionally rather than keying the predicate to `--keep-index`:
  the flag is inert for an unstaged edit (the measured incident's own shape), so a flag-keyed fix
  would close one spelling and leave the mechanically identical flagless form open.
- Ran `deploy-headless.sh` as this phase's own final step (per the dispatch's Deploy Ordering
  directive) despite a concurrent sibling task's uncommitted source-store edits on the shared
  tree — judged safe because the default mode is a non-destructive resync, and running it is the
  directive's expected per-dispatch behavior whenever a task's `modified_files` overlap
  `agent-system/extensions/**`.
- `index-entries.json`'s `summary` field needs no edit for this change: the posture revision
  lands inside the file's already-named "git-workflow" topic and its existing "Bare git stash
  Incident and Full Detail" section, not a new topic. `core/README.md` carries no row for this
  file, confirmed by grep, matching the research's own finding.

## Plan Deviations

- **Task 2.6** (`line_count` refresh) altered: `generate-context-line-counts.sh` refuses to run
  from the source-store `scripts/` directory (it requires a deployed `.claude/scripts/` or
  `.opencode/scripts/` tree, which does not yet exist pre-deploy). Set `line_count` directly to
  the measured `wc -l` (425) instead, then confirmed correct by `deploy-headless.sh`'s own
  internal regeneration pass and by `test-generate-context-line-counts.sh` /
  `test-index-entries-schema.sh` both passing in verification.

## Verification

- Build: N/A (no build step for this task type)
- Tests: Passed — `test-guard-destructive-git.sh` 112/112; the Phase 1 Tier Justification's
  11-suite source-store `run-all.sh --only ...` battery 11/11; `deploy-headless.sh`'s own
  internal `verify-deploy.sh` pass, 43/43 gate checks, `RESULT=landed_verify_clean`.
- Files verified: Yes

## Impacts

- `git stash push -- <path>` and `git stash push --keep-index -- <path>` now exit 2 on a dirty
  tree under `guard-destructive-git.sh`, same as the whole-tree form; both are releasable via a
  fresh `git-snapshot.sh` marker or a `stash_revert` grant, with no new exemption wiring.
- The deployed `.claude/` mirror reflects this change immediately (verified: the deployed hook
  and rule text match the source-store edits byte-for-byte post-deploy).

## Follow-ups

- Phase 2's scoped touched-path check (`verify-touched.sh`) surfaced one failing suite,
  `test-manifest-scripts-sync.sh`, attributable to a concurrent sibling task's pre-existing
  uncommitted `manifest.json` / `test-validate-load-generator.sh` work on this shared tree —
  confirmed unrelated to this task's own three touched files by a standalone run and by
  `git log`/`git status`. Recorded via `issue-record.sh` (class: concurrent sibling interference,
  severity: minor); no action owed by this task.
- The research-flagged archived memory candidate recommending the now-blocked pattern remains
  un-retired — explicitly out of scope per the plan's Non-goals.

## References

- Plan: `specs/823_close_keep_index_pathspec_stash_gap_in_destructive_git_guard/plans/01_pathspec-stash-posture.md`
- Research: `specs/823_close_keep_index_pathspec_stash_gap_in_destructive_git_guard/reports/01_keep-index-pathspec-stash-gap.md`
- Handoffs: `specs/823_close_keep_index_pathspec_stash_gap_in_destructive_git_guard/handoffs/phase-1-handoff-20261213T142500Z.md`, `.../phase-2-handoff-20261213T150500Z.md`

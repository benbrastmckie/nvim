# Implementation Summary: Task #736

- **Task**: 736 - Fix three stacked-series correctness defects in /slice
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T00:00:00Z
- **Completed**: 2026-11-28T02:50:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_stacked-series-base-and-drift.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Fixed three stacked-series correctness defects in `/slice`: the open step opened every slice
against the target regardless of its real base; `status` never compared a built slice's own
declared paths against the work ref, so own-path drift went unreported; and two or more unmerged
dependencies refused a base unconditionally even when one was an unambiguous descendant-most
tip. All three are fixed in `scripts/slice-series.sh` by deriving the base once there and
persisting/reporting it as data (`base_slice`), with `commands/slice.md` reading that field
rather than recomputing the logic in prose.

## What Changed

- `agent-system/extensions/core/scripts/slice-series.sh` — new shared `ss_resolve_unmerged_base`
  helper (ancestor-based resolution over `git merge-base --is-ancestor`, shared by `build` and
  `status` via a `<commit-map-name>` nameref parameter); `ss_cmd_build`'s dependency arms
  reworked onto it; new `base_slice` field persisted and printed on the built line; new
  `ss_slice_content_matches_work_ref` own-path-drift helper; `ss_cmd_status` reworked to resolve
  `base_state`/`base_slice` via the shared helper, compute `own_path_drift`, and widen
  `rebuild_due`; three new `STATUS` fields (`own_path_drift`, `base_slice`, `base_state`);
  header schema block extended.
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` — relabeled the existing
  genuine-diamond case to the new `blocked ambiguous_base=` outcome; added a resolvable
  linear-chain case (`a <- b`, `c` depends on both, resolves to `b`); added an own-path-drift
  case (positive and negative halves); added `base_slice`/`base_state` assertions to existing
  build and status cases; moved the `status_field` helper earlier in the file so earlier cases
  can use it.
- `agent-system/extensions/core/commands/slice.md` — STEP 7 (renamed "The open and retarget
  step") now derives the base from the series document's `base_slice` field on both the GitHub
  and GitLab arms, and gained a retarget action (`gh pr edit` / `glab mr update`); STEP 6 gained
  a "A base retarget due" bullet and reports the three new fields; STEP 4's proposal-table
  "opens against" column reflects the derived base; the visible-stack section states the
  retarget behavior.
- `agent-system/extensions/core/docs/guides/user-guide.md` — `/slice` section's retarget,
  visible-stack-cost, and continue-step paragraphs updated to match.
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` —
  series-document row's per-slice field enumeration gains `base_slice`.
- Deployed `.claude/` tree regenerated; all five source-store/deployed pairs confirmed
  byte-identical.

## Decisions

- Shared the ancestor-based resolution helper between `build` and `status` via a bash nameref
  parameter (`<commit-map-name>`, or `"-"` for no live map), so `status` (which never builds
  anything) falls back cleanly to the document's recorded `.commit` field for every candidate.
- Computed `current_base`/`base_state`/`base_slice` in `ss_cmd_status` unconditionally (not only
  inside the `merged != yes` branch), so the `STATUS` line always carries a well-formed value
  for those three fields; only `rebuild_due` itself stays gated on `merged != yes`.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (bash scripts, no compile step)
- Tests: Passed — `test-slice-series.sh` source-store mode: 91 passed, 0 failed (up from 85 at
  the starting commit); deployed mode after redeploy: 1 passed, 0 failed (narrowed run); scoped
  touched-path check across all five edited files: 101 passed, 0 failed, 1 owed,
  1 no-suite-by-class.
- Files verified: Yes — all five source-store/deployed pairs byte-identical by `md5sum`.
- shellcheck: clean on `slice-series.sh`.
- Static assertions: no-push/no-checkout/no-merge/no-forge assertion passing throughout; grep
  confirms every `gh`/`glab` mutation occurrence inside STEP 7's range, hit count rising by
  exactly the two new retarget invocations; repo-agnosticism grep (`sf1`/`integration/work`/
  `basework`/`featwork`) returns no hit outside the suite's own fixtures across all five files.
- `check-task-references.sh`: 0 findings on every touched file.

## Impacts

- A stacked slice's pull/merge request now opens against its dependency's own branch (on both
  the GitHub and GitLab arms) instead of always the target, matching what a stack of reviewable
  slices is supposed to look like.
- An already-open stacked request's base is now retargeted to the target once its dependency
  merges, via an explicit operator "yes" at the continue step.
- `status` now reports when a built slice's own declared paths have drifted on the work ref,
  which previously went silently unreported while `rebuild_due` stayed `no`.
- A series with two or more unmerged dependencies in a linear chain now builds successfully onto
  the resolved descendant-most tip instead of refusing unconditionally; a genuine diamond still
  refuses, now reported distinctly (`blocked ambiguous_base=`) from plain `waiting`.

## Follow-ups

- Two non-blocking, pre-existing findings were recorded via `issue-record.sh` during this task
  (both confirmed unrelated to this task's five edited files): (1) `commands/slice.md`'s STEP 2
  already carried read-only `gh`/`glab` occurrences outside STEP 7 at the starting commit; (2) a
  repo-wide gate (`lint-dead-command-recommendations.sh`, 99 violations across 30 files)
  surfaced during Phase 5's redeploy verification, deferred to the once-per-batch orchestration
  close per the dispatch's Batch Gate Deferral directive.
- The four sibling records sharing this territory (durable division, greenness check, reviewer
  selection, submission ergonomics) remain to be dispatched; this record's own scope (base
  resolution, drift reporting, the open/retarget step) is the foundation they depend on.

## References

- Plan: specs/736_slice_stacked_series_correctness/plans/01_stacked-series-base-and-drift.md
- Research: specs/736_slice_stacked_series_correctness/reports/01_stacked_series_correctness.md
- Progress files: specs/736_slice_stacked_series_correctness/progress/phase-{1..5}-progress.json
- Handoffs: specs/736_slice_stacked_series_correctness/handoffs/phase-{1..5}-handoff-*.md

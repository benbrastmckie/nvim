# Implementation Summary: Task #752

- **Task**: 752 - Slice next series-order fallback
- **Status**: [COMPLETED]
- **Started**: 2026-12-09T11:30:00Z
- **Completed**: 2026-12-09T14:50:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: territory-serialization edge onto the sibling record sharing
  `scripts/slice-series.sh`, `commands/slice.md` and `scripts/tests/test-slice-series.sh`
- **Artifacts**: plans/01_next-series-order-fallback.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`ss_cmd_next` (in `agent-system/extensions/git/scripts/slice-series.sh`) selected the next slice
to build solely by walking `specs/state.json`'s open `roadmap_milestones` in array order and
testing each milestone id for literal equality against `.slices[].id`. A series document whose
slice ids are content names (not milestone ids) therefore passed `check` but could never be
driven: every milestone reported `declared=no`, and `/slice` STEP 5's `declared=no` branch
stopped the operator without building. This implementation adds the operator-ruled,
document-level fallback: a single guard boolean (computed once, never per milestone) decides
whether any slice id in the document matches any open milestone id; when none does, selection
falls back to the first non-merged slice in the document's own array order. A milestone-keyed
or mixed document keeps the pre-existing milestone-walk behaviour byte-identical.

## What Changed

- `agent-system/extensions/git/scripts/slice-series.sh` — `ss_cmd_next` now computes one
  document-level guard (single `jq` call comparing the declared slice-id set against the open
  milestone-id set) before either loop. True: the existing milestone walk runs unchanged. False:
  a new array-order fallback pass over `.slices[]` reports the first non-`merged` slice. An
  empty/absent `roadmap_milestones` is explicitly routed onto the milestone-walk branch (not the
  fallback) to preserve the pre-existing D5 "prints nothing" convention for that case. The
  function's docstring documents the fallback rule.
- `agent-system/extensions/git/commands/slice.md` — STEP 5 item 2's preamble now describes the
  fallback, and the `declared=no` bullet's prose is corrected: it now means this one milestone
  lacks a matching slice while the document still holds some other milestone-matching slice id
  (which is why the fallback did not engage) — not that the series has run out of slices. The
  `declared=yes` and "prints nothing" bullets are untouched.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — four new cases at the end
  of the existing `next` block: a content-keyed document is driven by array order; the answer is
  unchanged when `roadmap_milestones` is reordered; an all-merged content-keyed document prints
  nothing; a mixed document (one milestone-matching id, one content-keyed id) still reproduces
  `declared=no` via the unchanged milestone walk, pinning the rejected per-milestone fallback
  reading out. Every pre-existing `next` case, including the empty-`roadmap_milestones` D5 case,
  passes unchanged.
- Redeployed via `deploy-headless.sh`; all three touched files confirmed byte-identical between
  the source store and the deployed tree.

## Decisions

- The fallback guard additionally special-cases `milestone_ids` being empty: without this, the
  pre-existing "empty `roadmap_milestones` array prints nothing and exits 0" test regressed,
  because an empty milestone set is vacuously "no slice id matches any milestone id" under the
  operator's stated rule. The guard now routes that case onto the milestone-walk branch (which
  trivially returns nothing), not the fallback.
- Spot-checked, rather than assumed, that the two new fallback-vs-milestone-walk test cases
  genuinely discriminate the adopted design from the rejected one: reverting Phase 1's edit
  entirely fails the three pure-fallback cases (as expected); a hand-built mutant implementing
  the *rejected* per-milestone fallback (falling back inline the moment one milestone lacks a
  match, instead of a document-level guard before the loop) fails specifically the mixed-document
  case, confirming it is the discriminating test for that rejected reading.

## Plan Deviations

- Phase 4's redeploy task: `deploy-headless.sh` landed the deploy, but its own internal
  `verify-deploy.sh` fast-gate #20 (orchestrator context budget lock) stays red on
  `skills/skill-orchestrate/SKILL.md` exceeding its configured ceiling (31917 B vs 31500 B).
  This is pre-existing, already committed before this dispatch started, and unrelated to this
  task's three touched files (all confirmed byte-identical between source store and deployed
  tree). Per this dispatch's Batch Gate Deferral directive, the complete gate set is deferred to
  the once-per-batch orchestration close and attributed by `modified_files`, so it is not
  attributed to this task.

## Verification

- Build: N/A (bash/markdown, no build step)
- Tests: Passed — `test-slice-series.sh` 133 passed, 0 failed, both pre-redeploy
  (`CORE_TEST_SUBJECT_MODE=source-store`) and post-redeploy (deployed tree, no override).
  `verify-touched.sh` over the three touched paths selected 5 suites, 0 failed, 0 owed.
- Files verified: Yes

## Impacts

- A hand-authored `/slice` series plan using content-keyed slice ids (rather than one slice per
  milestone) can now be driven to completion by `ss_cmd_next` / `/slice` STEP 5, closing the gap
  where `check` passed but `next` could never select a slice.
- Every milestone-keyed and mixed-document series plan is unaffected: selection output is
  byte-identical to before this change.

## Follow-ups

- `test-slice-greenness.sh` fails when run directly against the source store (missing
  `agent-system/extensions/git/scripts/deploy-root-guard.sh` alongside the resolved subject) —
  pre-existing, confirmed unrelated to this task via `git stash`, and resolves cleanly against
  the deployed tree (`deploy-tree-first` resolution). Not fixed here; out of this task's scope.
- `skills/skill-orchestrate/SKILL.md`'s context-budget-ceiling overage (see Plan Deviations
  above) remains open and is deferred to the once-per-batch orchestration close.

## References

- Plan: specs/752_slice_next_series_order_fallback/plans/01_next-series-order-fallback.md
- Report: specs/752_slice_next_series_order_fallback/reports/01_next-series-order-fallback.md

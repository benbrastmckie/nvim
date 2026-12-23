# Implementation Summary: Task #914

- **Task**: 914 - slice_plan_post_merge_lifecycle_and_defect_vocab
- **Status**: [COMPLETED]
- **Started**: 2026-12-23T20:28:00Z
- **Completed**: 2026-12-23T22:05:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: 913 (discharged)
- **Artifacts**: plans/01_plan-lifecycle-defect-vocab.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Gave a `/slice` plan document a post-merge lifecycle (a `retired` verdict, computed once in
`slice-series.sh` and consumed by `commands/slice.md`'s lookups), fixed the `landing_mode`
writer-side defect so the stored value is never the flag token `"stack"`, and split the
defect-vocabulary fold so a declared-but-not-yet-ready milestone's content is counted and
reported apart from genuinely unclaimed content -- resolving five of the twelve measured `/slice`
defects. All three phases completed, redeployed, and verified.

## What Changed

- `agent-system/extensions/git/scripts/slice-series.sh` -- added `_ss_plan_is_spent` (the
  two-limb spent-plan predicate: all slices merged, or every slice's content already
  byte-identical on the target) and a plan-layer pass inside `ss_cmd_reconcile` that retires a
  spent plan document in place (`retired: {at, reason}`) and reports it by tracked path; extended
  both the subcommand's top-of-file doc comment and its function comment for the two-layer
  contract.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` -- five new `reconcile`
  plan-layer cases (all-merged retirement, content-landed retirement, one-unlanded-slice
  untouched, already-retired skip, malformed-plan degrade-and-skip).
- `agent-system/extensions/git/commands/slice.md` -- STEP 1's `reconcile` block now covers two
  layers and the commit pathspec names every reported `PLAN ... retired ... path=...` file
  explicitly; the plan-resume short-circuit and STEP 4's plan lookup both add a `retired`-absence
  conjunct; STEP 4 gained a retired-match reporting branch (the real fact plus the route out, in
  the same invocation, never `22 target_not_ancestor`); STEP 4a/STEP 5 both re-identify via a
  `<series_id>-<n>` suffix when the derived path is retired, and both attach the STORED
  `landing_mode` value only, never `"stack"`; STEP 1's `refused_ids` is now carried forward to
  STEP 4's defect-detector fold, which partitions into a `pending` (claimed by a declared,
  not-yet-ready milestone) and `defect` (genuinely unclaimed) half, with trigger (B) armed only
  by the latter.
- `.claude-extensions.json` -- redeploy digest and `source_git_head` updated by
  `deploy-headless.sh` itself (Phase 3).

## Decisions

- The spent-plan verdict is computed once, in `slice-series.sh`, and read by both `reconcile`
  and `slice.md`'s lookups -- never duplicated as a second, driftable copy.
- `retired` is a recorded field (`{at, reason}`), not a deletion or rename, keeping the lookup's
  new conjunct a one-key read.
- Re-identification by suffix (`<series_id>-<n>`) keeps `series_id`'s derivation inputs unchanged
  -- (work ref, target), never content -- the suffix is a collision discriminator only.
- STEP 2's own carve-out lookup (an admission-refusal bypass, distinct from STEP 4's own lookup)
  needed the identical `retired`-absence conjunct even though the plan's task list named only
  STEP 4: STEP 4's own prose already says it reuses STEP 2's match unchanged when one already
  ran, so leaving STEP 2 unfixed would have let a retired plan reach STEP 4 as the candidate
  through that side door.
- This file already uses "Decision D4"/"Decision D5" for two different, pre-existing decisions
  (the plan lookup itself; the `--plan` re-run refusal handling). This task's own plan-local D4
  (re-identification) and D5 (defect-vocabulary partition) labels were deliberately NOT injected
  into `slice.md`'s prose as a second, colliding "(Decision D4)"/"(Decision D5)" -- the behavior
  is described in plain prose instead, to avoid confusing a reader who encounters both usages
  within the same STEP 4/4a/5 block.

## Plan Deviations

- Phase 1's Verification bullet named `verify-deploy.sh --only-gate 3,4 agent-system/extensions`
  as the target; that directory has no deployed `.claude/` tree, so gate0 refuses it regardless
  of `--only-gate` (per the script's own TARGET_REPO CONTRACT). Corrected to the repo root.
  Separately, gate 3 (`check-extension-docs.sh`) legitimately reports deployed-vs-source content
  drift for the two edited scripts pre-redeploy -- a sub-finding of gate 3 the plan did not
  separately defer by name (unlike gate 5, which it does defer). Deferred those two named drift
  findings to Phase 3's redeploy by the same mechanism; all other gate 3/4 output passed cleanly
  both in Phase 1 and again in Phase 2. Recorded via `issue-record.sh`.
- Phase 2 additionally fixed STEP 2's own carve-out lookup (see Decisions above) -- required for
  correctness, not separately itemized in the plan's task list.
- An unrelated, pre-existing failure in `test-batch-admission-lib.sh` (case 21e, a git-subprocess
  count assertion) surfaced in both Phase 2's and Phase 3's wider verification runs. This file is
  never touched by this task; the failure reproduces identically pre- and post-redeploy and is
  out of scope. Recorded via `issue-record.sh`.

## Verification

- Build: N/A (no compiled artifact)
- Tests: `test-slice-series.sh` (273 assertions, all passing, including the 5 new plan-layer
  cases) plus the Tier Justification's wider suite sets for Phases 1 and 2, all green except the
  one unrelated pre-existing failure noted above.
- Files verified: Yes -- deployed `commands/slice.md`, `scripts/slice-series.sh`, and
  `scripts/tests/test-slice-series.sh` confirmed byte-identical to their source-store originals
  after Phase 3's redeploy; Gate 5 (manifest-driven parity) confirmed clean.

## Impacts

- An all-merged `/slice` plan can no longer hijack a fresh cut; `reconcile` now reports the plan
  layer's own state instead of claiming nothing is stale; a second cut of the same (work ref,
  target) pair gets its own plan identity instead of silently overwriting a spent one;
  `landing_mode` is written as the stored value only; the proposal table and trigger (B) now
  distinguish not-yet-ready milestone content from genuinely unclaimed content.

## Follow-ups

- None. The other seven of the twelve measured `/slice` defects (text corrections) are filed
  separately, per the plan's own Non-Goals.

## References

- `specs/914_slice_plan_post_merge_lifecycle_and_defect_vocab/plans/01_plan-lifecycle-defect-vocab.md`
- `agent-system/extensions/git/scripts/slice-series.sh`
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh`
- `agent-system/extensions/git/commands/slice.md`

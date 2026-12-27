# Implementation Summary: Task #915

- **Task**: 915 - slice_auto_target_and_declared_edge_stacking
- **Status**: [COMPLETED]
- **Started**: 2026-12-23
- **Completed**: 2026-12-23
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_auto-target-declared-edges.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`/slice` STEP 2 used to ask "Choose Target" on every invocation even when the suppression rules
already resolved it, and STEP 4's drafter declared `depends_on` naming only the immediately
preceding slice/group unconditionally. Both are now fixed in
`agent-system/extensions/git/commands/slice.md`: STEP 2's question is reordered below both
suppression rules and made explicitly conditional, and both drafter branches declare `depends_on`
dependency-minimally, from a member task's own recorded `dependencies[]` projected onto the
milestone/goal layer, rather than from series position.

## What Changed

- `agent-system/extensions/git/commands/slice.md` (source store; deployed via
  `deploy-headless.sh`) —
  - STEP 2: moved the free-text-match and single-candidate print-and-continue suppression
    paragraphs above the `Ask via AskUserQuestion:` block, and reworded that block's lead-in as
    `**Otherwise** (ask only when neither suppression rule above applies ...)`.
  - Milestone-grain drafter branch: replaced the "immediately preceding slice" `depends_on` rule
    with a dependency-minimal rule — an edge from slice B to slice A exists only when a member
    task of B's milestone carries a recorded `dependencies[]` predecessor that is a member task
    of A's milestone, and A's milestone is itself included in the draft. Named the two
    membership stores (`active_projects[]` and the archive's flattened arrays) and the
    `roadmap_milestones[].batches[].task_ids` union as the member-enumeration source; stated
    series position is never a dependency declaration.
  - Goal-grain drafter branch: the same dependency-minimal policy, adjusted for
    `goal_maturity_member_groups`' group-of-milestone-ids grain.
  - The `26`/`27` bullet: `26 depends_on_unknown` stays impossible by construction (for the new
    reason — an edge's predecessor milestone/group must itself be included in the draft);
    `27 depends_on_cycle` is now reachable (a task-layer acyclic pair can project onto a
    milestone/goal-layer two-cycle) and is already detected by `check` (exit `27`) and handled by
    trigger (A)'s existing shared loop. Also updated trigger (A)'s "reachable refusal set" list
    (now `24`, `25`, `27`, `36`) and extended the "three reachable codes" sentence to four.
  - STEP 5's dependent-chain retarget-cost paragraph: the printed cost is now bounded by the
    number of slices carrying a declared edge to a still-unmerged predecessor — at most one
    retarget per declared edge, commonly zero — rather than `n-1` for every series of `n` slices.
- `.claude-extensions.json` — redeploy digest (`source_content_digest`, `source_git_head`)
  updated by `deploy-headless.sh` itself.

## Decisions

- Array position is never a dependency declaration; the sole carrier is a member task's own
  recorded `dependencies[]`, read from `active_projects[]` and the archive's flattened arrays —
  matching the plan's own Decisions section and `roadmap-format.md`'s "array position is order
  only" ruling.
- `scripts/slice-series.sh` was read-only, as the plan specified: its check codes and the
  proposal table's `depends on` column already admitted independent slices.
- No new cycle detector was added to the command; `check`'s existing exit-`27` detection and
  trigger (A)'s existing response loop already cover the newly-reachable projected cycle.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (markdown command file; no build step)
- Tests: `run-all.sh --only test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-suite-selection-dual-copy.sh` — passed before and after redeploy, except `test-batch-admission-lib.sh`'s pre-existing/environmental case (21e) git-subprocess-count flake (confirmed unrelated to this task's edits: the test file is untouched, spins up its own fresh fixture, and produced wildly different counts across repeated standalone runs independent of this diff). `verify-touched.sh agent-system/extensions/git/commands/slice.md .claude-extensions.json` against the redeployed tree: 44/45 suites passed, same known flake as the only failure.
- Files verified: Yes — `diff -q .claude/commands/slice.md agent-system/extensions/git/commands/slice.md` reports no difference after redeploy; `verify-deploy.sh --skip-slow --only-gate 3,4` (Phase 1) and `--only-gate 5 --skip-unchanged` (Phase 2) both pass; full `deploy-headless.sh` run reported `RESULT=landed_verify_clean` (43/43 checks).
- Read-through: confirmed no remaining "immediately preceding"/"immediately before it in this
  series order" text, and STEP 2's `AskUserQuestion` block is reached only via the new
  `**Otherwise**` condition.

## Impacts

- An operator running `/slice` against an unambiguous work ref no longer retypes the target by
  hand every run.
- A drafted series no longer forces a blind linear retarget chain; dependency cost is now
  proportional to actual cross-milestone/cross-goal dependency edges, commonly zero.
- `27 depends_on_cycle` moves from an unreachable to a reachable, already-handled refusal code.

## Follow-ups

- None.

## References

- `agent-system/extensions/git/commands/slice.md`
- `specs/915_slice_auto_target_and_declared_edge_stacking/plans/01_auto-target-declared-edges.md`

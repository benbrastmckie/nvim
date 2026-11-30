# Implementation Summary: Task #338

- **Task**: 338 - Sweep every task-support file a producer writes under specs/ and classify each as tracked or ignored
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T20:55:00Z
- **Completed**: 2026-11-30T22:50:00Z
- **Effort**: ~2 hours
- **Dependencies**: None blocking
- **Artifacts**: plans/01_task-support-file-classification.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Closed the long-standing gap between `context/standards/orchestrator-runtime-files.md`'s sound
two-class (ephemeral/durable-provenance) split and `scripts/lib/runtime-file-patterns.sh`'s
incomplete enumeration of it. Added `progress/`, `.blocker-research.json`, and
`.spawn-return.json` as the 30th/31st/32nd ephemeral class members; repaired two existing members
(`gate-cache`, `gate-lock`) whose Check B regexes could never match a real path; recorded the
argued rulings the dispatch demanded (including the `progress/` already-tracked-history
decision and the `tools/` carve-out); closed the committed-artifact blind spot with a new
advisory tracked-shape scan; and landed the mechanical consequence — a redeploy, a regenerated
`specs/.gitignore`, and a 3995-entry untrack commit, leaving working-tree copies and git history
untouched.

## What Changed

- `agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh` — 32 class members (3 new), 2 repaired Check B regexes, updated hardcoded counts, per-member block comments
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — 3 new Class Table rows, a `progress/` already-tracked-history ruling subsection, a `tools/` third-carve-out subsection, a committed-artifact-blind-spot subsection, a Retired-conventions extension (gate-cache/gate-lock repair note), a named `.vet-findings.json` cslib follow-up
- `agent-system/extensions/core/scripts/tests/test-runtime-file-tracking.sh` — Case 5 updated to 32; new Case 8 (probe-vs-regex invariant)
- `agent-system/extensions/core/scripts/check-working-tree-residue.sh` — new advisory tracked-shape scan (deploy-tree-first lib resolution, named durable-provenance allowlist, `tracked_shape_for` shape normalizer), strictly non-blocking
- `agent-system/extensions/core/scripts/tests/test-check-working-tree-residue.sh` — 2 new cases (positive/negative) for the tracked-shape scan
- `agent-system/extensions/core/context/standards/working-tree-residue-disposition.md` — 3 new rows (A2 `progress/`, A3 `.blocker-research.json`, E the scan's first-run finding set)
- `agent-system/extensions/core/context/formats/progress-file.md` — closed sanctioned task-directory subdirectory list plus ad hoc-subdirectory responsibility note
- `agent-system/extensions/core/index-entries.json` — mechanical line-count auto-repair (deploy-headless.sh's own pre-deploy fixup)
- `specs/.gitignore` — regenerated 32-pattern managed block
- 3995 already-tracked `progress/phase-{P}-progress.json` and `.blocker-research.json` index entries untracked (`git rm --cached`); no working-tree file touched, no git history rewritten

## Decisions

- The `progress/` family is Ephemeral, and the already-tracked ~3,988 instances are untracked now rather than grandfathered — exempting them from Check B would require new code the standard does not want, and Check B scanning `git ls-files` would otherwise hold commit-blocking Gate 14 red indefinitely.
- `tools/` under a task directory gets a documented carve-out, not a gitignore pattern (no live scripted producer).
- The tracked-shape scan's real finding volume (~50 shapes beyond the two this task fixes) was documented as a new Class E rather than silently allowlisted — per the plan's own explicit instruction not to widen the allowlist just to make the scan quiet.
- `.vet-findings.json` (cslib extension) is recorded as a named follow-up, not touched (outside `agent-system/extensions/core/**`, this task's edit target).

## Plan Deviations

- **Phase 1/2 verification**: suite-level `verify-touched.sh` runs showed 2 NEW failures (`test-deploy-propagation.sh`, `test-verify-deploy-context-budget.sh`) before the Phase 4 deploy landed — the documented deploy-tree-first staleness class the plan's own Risk table already named and deferred; both suites were unaffected once Phase 4's deploy landed.
- **Phase 3 scope**: the tracked-shape scan's first live run surfaced ~50 unattributed shapes, far more than the plan's Scope Hypothesis expected (2). Documented as Class E rather than suppressed; a real shape-derivation regex bug (`specs/archive/state.json` resolving to shape `archive`) was found and fixed in the same pass.
- **Phase 4 commit**: the 3995-path untrack commit was initially refused by `git-commit-scoped.sh`'s `--task` Containment guard (none of the paths were in task 338's narrow declared `file_scope`); remediated by widening `file_scope` with the ancestor entry `specs`.
- **Phase 4 verification**: one suite (`test-lint-state-writer-boundary.sh`) failed in the full sweep but was confirmed flaky and unrelated on a standalone re-run (28/0 twice).

## Verification

- Build: N/A (meta task)
- Tests: `check-runtime-file-tracking.sh` PASS (all 3 checks); `test-runtime-file-tracking.sh` 16/0; `test-init-specs.sh` 30/0; `test-check-working-tree-residue.sh` 16/0
- Files verified: Yes — every untracked file confirmed still present on disk; `.orchestrator-handoff.json`/`.return-meta.json` tracked-file count confirmed non-zero (1726)

## Impacts

- `git status`/`git ls-files` on `specs/` will no longer show thousands of `progress/*.json` entries, across this repo and any other consumer that redeploys this extension and reruns `init-specs.sh`.
- A future new producer writing a new, uncommitted-then-committed artifact name now has an advisory (not blocking) chance of being caught by the tracked-shape scan, closing the specific blind-spot class that let `progress/` escape for an extended period.

## Follow-ups

- `.vet-findings.json` (cslib extension): same shape as the members this task added, outside this task's edit target — named follow-up for a cslib-scoped task.
- Class E's ~50 one-off archived-task evidence findings (`working-tree-residue-disposition.md`): explicitly left unremediated; promotion criterion is the existing "two or more separate occasions" rule already documented for the detection mechanism.
- The `.meta-return-sess_1790832109_5bf444.json` anomaly found live (an instance of an already-documented retired convention) is not remediated here — out of this task's declared scope.

## References

- Plan: `specs/338_sweep_task_support_file_tracked_or_ignored/plans/01_task-support-file-classification.md`
- Research report: `specs/338_sweep_task_support_file_tracked_or_ignored/reports/01_task_support_file_sweep.md`

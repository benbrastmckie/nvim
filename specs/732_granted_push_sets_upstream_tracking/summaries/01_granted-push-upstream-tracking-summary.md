# Implementation Summary: Task #732

- **Task**: 732 - Granted push leaves branches untracked
- **Status**: [COMPLETED]
- **Started**: 2026-11-26T09:10:55Z
- **Completed**: 2026-11-26T13:06:51Z
- **Effort**: ~1.5 hours across 4 phases
- **Dependencies**: None
- **Artifacts**: plans/01_granted-push-upstream-tracking.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

A push performed through `/please` wrote the remote ref but left the local branch untracked.
This task gives a granted branch push the default outcome of tracking configuration: after a
successful `git push`, the wrapper repoints (or sets) `branch.<name>.remote`/`branch.<name>.merge`
to the pushed ref, reports a repoint by name on stdout, and treats a tracking-call failure as
non-fatal so a push that actually succeeded is never reported as a failure. Tag pushes are
unaffected (`is_tag`/`push_tag` already discriminated the ref class). `/please`'s pre-push
summary now states that tracking will be set/repointed for a branch push.

## What Changed

- `agent-system/extensions/core/scripts/git-push-granted.sh` — post-push `git branch
  --set-upstream-to` call for branch (not tag) pushes; repoint detection and stdout naming of the
  prior upstream; tracking-call failure is caught and warned on stderr without affecting the
  wrapper's own exit status.
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` — five new assertions
  covering: first-push tracking set, tag push sets no tracking, `--force-with-lease` on an
  already-tracking branch leaves tracking unchanged, repoint-and-report on a differently-tracking
  branch, and non-fatal tracking-call failure after a successful push; plus a defensive quoting
  fix (`feature-x@{u}` → `"feature-x@{u}"`) on the repoint assertion's own probe.
- `agent-system/extensions/core/commands/please.md` — STEP 2's pre-push summary states the
  tracking effect, on lines distinct from the record-707-owned remote-sha probe snippet.

## Decisions

- Tracking is set by a distinct post-push `git branch --set-upstream-to` call rather than `-u` in
  the push argv itself, so a tracking failure can be made non-fatal without touching the
  push-success/grant-consumption path.
- An already-tracking branch is silently repointed to the newly pushed ref (matching plain
  `git push -u` semantics), but the repoint is named on stdout — the prior upstream is reported,
  not silently discarded — since `/please` is the one surface built for checking an irreversible
  action.
- No new ref-class guard was needed beyond the existing `is_tag` discrimination; no other
  non-branch, non-tag ref form is reachable through `/please`'s usage grammar.

## Plan Deviations

- Phase 4's checklist item "confirm `test-please-grant.sh`/`test-guard-git-push.sh` clean and
  `deploy-headless.sh` reported a clean verify" is altered: both named suites are clean (32 and
  55 assertions respectively), but `deploy-headless.sh`'s full verify reported
  `RESULT=landed_verify_red` on gate 20 (orchestrator context budget: eager-load 71832 B vs.
  baseline 71800 B). `git log` attributes that growth to a different task's commit
  (`EXTENSION.md` edit), outside this task's file_scope. Deferred to the batch-level full gate
  close per the dispatch's own Batch Gate Deferral directive rather than independently chased
  here.

## Verification

- Build: N/A (shell scripts and markdown)
- Tests: Passed — `test-please-grant.sh` 32/32, `test-guard-git-push.sh` 55/55,
  `verify-touched.sh --task-dir ...` over the task's three touched paths: 98/98 (4 suites
  selected, 1 owed path discharged via the `--cost-class free` fallback)
- Files verified: Yes — `git-push-granted.sh` and `please.md` diff byte-identical against their
  deployed `.claude/` counterparts after redeploy

## Impacts

- Every branch pushed through the sanctioned `/please` wrapper (in every repository using this
  agent system) now leaves `git status`/`git branch -vv` reporting the correct upstream, instead
  of appearing indistinguishable from a purely local scratch branch.
- No new outward-facing capability: the set of refs pushed, remote written to, and grant
  consumption path are all unchanged — this is local repository metadata only.

## Follow-ups

- The gate-20 orchestrator-context-budget collision (eager-load 71832 B vs. baseline 71800 B,
  attributed to a foreign `EXTENSION.md` edit) remains open and is not this task's to fix; it was
  already recorded in the issue log by a prior dispatch attempt and is discharged once at the
  batch-level full gate close.
- A standalone verify-touched.sh run flagged `test-lint-state-writer-boundary.sh` as a transient,
  non-reproducing failure (two immediate re-runs both clean), attributed to concurrent sibling
  dispatches sharing this repo this session; recorded as an issue, no action needed.

## References

- Plan: `specs/732_granted_push_sets_upstream_tracking/plans/01_granted-push-upstream-tracking.md`
- Report: `specs/732_granted_push_sets_upstream_tracking/reports/01_granted_push_upstream_tracking.md`
- Progress: `specs/732_granted_push_sets_upstream_tracking/progress/phase-1-progress.json` through
  `phase-4-progress.json`
- Handoffs: `specs/732_granted_push_sets_upstream_tracking/handoffs/`

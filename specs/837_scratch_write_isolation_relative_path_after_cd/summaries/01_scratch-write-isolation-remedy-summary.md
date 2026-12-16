# Implementation Summary: Task #837

- **Task**: 837 - Diagnose and contain relative-path writes that reach the primary repository's root after a mid-script cd into a scratch directory
- **Status**: [COMPLETED]
- **Started**: 2026-12-16T08:47:00Z
- **Completed**: 2026-12-16T09:18:00Z
- **Effort**: ~0.75 hours
- **Dependencies**: None
- **Artifacts**: plans/01_scratch-write-isolation-remedy.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Landed the documented-recipe-change remedy the research round settled on: a decision record
naming all three considered options and their verdicts, a new source-store pattern file carrying
the reproduced H1-safe/H2-hazard mechanism and the absolute-path rule, its context-index
registration, and a point-of-use pointer in `shared-worktree-discipline.md`'s `## Mutable copy`
and `## Detached worktree` sections. No guard hook was built — the research round reproduced the
dispatch's own same-call framing as safe and settled on the cross-call mechanism instead, with the
hook explicitly rejected on measured grounds (22 of this repository's own test scripts use the
same-call idiom safely). Both phases closed `[COMPLETED]` and the source-store edits were
redeployed.

## What Changed

- `specs/decisions/scratch-repository-write-isolation-remedy.md` — Created. Decision record naming
  the chosen option (documented recipe change) and the two rejected alternatives (the dispatch's
  own same-call guard-hook shape, and a correctly-targeted but stateful cross-call guard hook),
  each with a measured basis, plus the deferral condition for revisiting a hook.
- `agent-system/extensions/core/context/patterns/scratch-repository-write-isolation.md` — Created.
  States the rule (absolute or scratch-prefix-variable path in every Bash call, regardless of any
  `cd`), explicitly distinguishes the safe same-call idiom from the cross-call hazard, names the
  harness's cwd-reset-between-Bash-calls behavior as the underlying cause, and points to the
  decision record for the hook rejection.
- `agent-system/extensions/core/index-entries.json` — Registered the new pattern file (domain
  `core`, subdomain `patterns`) against the same broad implementation-agent roster + `/orchestrate`
  that `shared-worktree-discipline.md` itself uses, for the same discoverability reason that
  entry's own summary gives.
- `agent-system/extensions/core/context/standards/shared-worktree-discipline.md` — Added a
  point-of-use pointer to the new pattern file in both `## Mutable copy` (the moment an agent is
  about to write to a scratch location) and `## Detached worktree` (a command run against a
  detached worktree's own path is subject to the same rule).
- Deployed mirrors of the two context files, plus `.claude/context/index.json`'s registration of
  the new entry, via `deploy-headless.sh`.

## Decisions

- Documented recipe change chosen; both the dispatch's own same-call guard-hook shape and a
  correctly-targeted stateful cross-call hook rejected — full reasoning and measured basis in the
  decision record.
- No second surface needed a point-of-use pointer: the HEAD-time point-of-use survey (re-run per
  the plan's Scope Hypothesis) found `shared-worktree-discipline.md` is the only existing surface
  instructing scratch-repository construction; `general-implementation-agent.md`'s own
  shared-worktree bullet already one-hop-chains to it, so the declared contingency file was not
  touched.
- `README.md` confirmed (at authoring time and re-confirmed at HEAD) to carry no per-pattern row,
  so no change was owed there.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A
- Tests: Passed — Phase 1's 31-suite baseline-relative selection: 30 passed, 1 failed (1
  expected, 0 NEW), matching the starting-commit baseline exactly; `verify-deploy.sh --skip-slow
  --only-gate 3,4` PASS, 3 checks, 0 failures; `context-reachability.sh` confirmed the new pattern
  file `reachable: true` with `index` among `reachable_styles`; `check-task-references.sh` and
  `check-record-versioning.sh` both 0 BLOCKING on the two new/edited `agent-system/**` files.
  Phase 2: `deploy-headless.sh` exit 0 with its own internal full `verify-deploy.sh` run reporting
  PASS, 43 checks, 0 failures (includes Gate 5); `verify-touched.sh --task-dir ...` over the 3
  declared paths: 102 passed, 0 failed, 0 NEW, RC=0 (8 suites selected, 2 owed, recorded to this
  task's own `records/full-sweep-owed.jsonl`, deferred to the once-per-batch close per the
  dispatch's Batch Gate Deferral directive).
- Files verified: Yes — both context files confirmed byte-identical between source store and
  deployed tree; the new index-entries.json entry present in `.claude/context/index.json`.

## Impacts

- Any future agent building a disjoint scratch repository (or inspecting history via a detached
  worktree) now meets the absolute-path rule at the exact point `shared-worktree-discipline.md`
  already directs them to that activity, rather than only being able to discover it independently.
- The harness's own cwd-reset-between-Bash-calls fact now has a durable, source-controlled
  statement in this codebase, previously stated only in per-agent harness-injected boilerplate.

## Follow-ups

- A repeat incident of this same cross-call mechanism, despite the documentation landing and being
  reachable, is the recorded signal to reconsider a stateful, cross-call guard hook — not a
  retrofit of the single-command hook shape this round rejected. See the decision record's
  "Deferral Condition" section.
- During Phase 2's redeploy, a standalone `verify-deploy.sh --only-gate 5` re-check (run minutes
  after this task's own redeploy, for the record) surfaced one finding on
  `agent-system/extensions/core/scripts/lib/task-reference-patterns.sh` — a file outside this
  task's `file_scope`, never touched by this dispatch, confirmed uncommitted and corroborated by
  `specs/central-errors.jsonl` entries from an unrelated repository (`sf1-engine`, task 244's own
  `sf2` fixture exemption) plus multiple concurrent `run-all.sh` processes observed active in this
  repository at the time. Gate 5 was independently confirmed green at this task's own redeploy
  completion point (via `deploy-headless.sh`'s internal full run, PASS 43/0). This foreign drift
  was flagged to the team lead and recorded via `issue-record.sh` rather than touched, reverted,
  or papered over; it is not a residual item for this task.

## References

- `specs/837_scratch_write_isolation_relative_path_after_cd/reports/01_scratch-write-isolation-cwd-reset.md`
- `specs/837_scratch_write_isolation_relative_path_after_cd/plans/01_scratch-write-isolation-remedy.md`
- `specs/decisions/scratch-repository-write-isolation-remedy.md`

# Implementation Summary: Task #794

- **Task**: 794 - Reduce orchestrate per phase overhead
- **Status**: [COMPLETED]
- **Started**: 2026-12-14T04:30:00Z
- **Completed**: 2026-12-14T05:40:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: Task 795, Task 796, Task 809
- **Artifacts**: plans/01_phase-overhead-and-sizing.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Installed an explicit ordering/territory boundary rule for phase decomposition in
`planner-agent.md` and `task-breakdown.md`, replacing the time-ceiling and thematic-grouping
framing that drove phase counts out of proportion to the dependency edges actually present. Made
`general-implementation-agent.md`'s phase-end handoff write conditional on the dispatch actually
ending, removing a redundant write when a dispatch continues straight into its next phase. Both
phases closed with the deployed tree regenerated and verified clean.

## What Changed

- `agent-system/extensions/core/agents/planner-agent.md` — Stage 4 steps 2-3 now require a
  stated ordering or file-territory constraint for any phase boundary, with an explicit negative
  (a thematic/feature grouping alone is insufficient); Stage 3's complexity table gets a caveat
  that Phase Count is illustrative, not a target; MUST NOT item 2 rewritten from a duration cap
  to the same ordering/territory requirement.
- `agent-system/extensions/core/context/workflows/task-breakdown.md` — the same rule applied at
  its four named sites (`Identify Major Phases`/`Break Into Tasks`, `Keep Tasks Small`, `Group
  Related Work`, the closing Quick Reference bullet), plus a fifth unenumerated occurrence in the
  top-of-file Quick Reference block found during implementation; added a new
  "Ordering-vs-Thematic Worked Contrast" section showing the same three-file-edit-plus-regenerate
  work split into 4 thematic phases versus 2 edge-driven phases.
- `agent-system/extensions/core/agents/general-implementation-agent.md` — Stage 4D-iii's
  phase-end handoff write is now conditional on the dispatch actually ending (final phase, or an
  imminent Stage 4C context-pressure stop); explicitly skipped when the dispatch continues
  straight into the next phase. Stage 4D step 4's restatement reconciled to match. The
  staged-into-the-phase-commit/no-separate-commit constraint, the `handoff_count`
  non-increment rule, and the phase-heading-marker convention are all preserved verbatim.
- `agent-system/extensions/core/index-entries.json` — `workflows/task-breakdown.md` `line_count`
  regenerated from 312 to 345 via the deployed `generate-context-line-counts.sh --write --only`
  copy (the source-store copy refuses to run outside a deployed tree); `summary` field re-read
  against the new content and left unchanged (still accurate — the new rule and worked contrast
  are additions within the same "task breakdown and decomposition" scope); the extension
  `README.md` registration row confirmed absent both before and after, consistent with every
  other `core` context-workflow entry.
- Deployed `.claude/` tree regenerated via `deploy-headless.sh` (`RESULT=landed_verify_clean`,
  43 checks, 0 failures) to carry all four source-store edits forward.

## Decisions

- **Per-investigation-target disposition** (plan Phase 2's own required record):
  - **(a) Per-phase artifacts**: the phase-end handoff (Stage 4D-iii) is NARROWED to fire only
    when the dispatch is ending, not on every phase close — this was the one artifact the prior
    research confirmed is written unconditionally with no successor reliably reading it when the
    same dispatch continues. The phase heading marker, `progress/phase-{P}-progress.json`, and
    the phase commit/`--no-revert` snapshot are all KEPT unchanged: each is mechanically read by
    a resuming dispatch or a script (the heading by `update-phase-status.sh` and Stage 3 resume
    scan; the progress file by Stage 3.5/4D-ii self-review and any successor; the commit by
    `git log`/`git show` recovery). "Prediction record" and `records/phaseN-logs/` get NO
    ACTION: research found zero repository-wide matches for either as a core-mandated artifact,
    so there was nothing in current core to narrow or remove.
  - **(b) Phase-sizing guidance**: CHANGED. The new rule, installed verbatim in both
    `planner-agent.md` and `task-breakdown.md`: a phase boundary requires a real ordering
    constraint (a later step genuinely cannot start or be verified until an earlier one lands)
    or a real file-territory constraint (non-overlapping ownership permitting concurrent
    dispatch in the same wave); a thematic or feature-based grouping alone is not sufficient
    grounds. The `1-2 hours max` time ceiling and the `What are the logical groupings?` /
    `Organize by feature or component` framings are removed from both files (five sites across
    `task-breakdown.md`, three across `planner-agent.md`).
  - **(c) Single-phase-per-dispatch convention**: KEPT with no narrowing. The prior research
    report already established `phase-closure.md`'s own text already permits a dispatch to close
    more than one phase when phases share file territory and verification regime; the
    one-phase-per-dispatch pattern observed in the motivating run is an emergent habit of how
    plans were sized, not a hard contract this task needed to change. This implementation's own
    plan is the demonstration: a 2-phase plan whose only genuine edge (redeploy after
    source-store edits) produces exactly 2 phases, each closed in the same dispatch.
  - **(d) Per-cycle admission cost**: NO INDEPENDENT CHANGE. `orchestrate-cycle-plan.sh`'s
    admission/routing pass cost is derived from phase count times dispatch granularity, not an
    independently fixable defect — reducing the phase count (via (b)) and the dispatch count
    (already possible via (c)) is the whole lever; no change to the cycle-plan script itself was
    in scope or made.
- **Projected per-phase reduction against the measured baseline** (9 phases / 7 waves,
  186k-294k tokens and 32-82 tool calls per dispatch, 11 cycles, from the motivating
  `/orchestrate --hard --fable` run): the single genuine ordering edge in that work (generated
  artifacts regenerated after the code edits that stale them) supports roughly 4 phases, not 9 —
  a reduction to under half the phase count. Combined with (c)'s already-permitted multi-phase
  dispatch, a plan sized to that edge could in principle close in as few as 2 dispatches (one per
  wave) instead of 9, cutting the per-dispatch scaffolding (heading transition, progress file,
  phase commit, and now a correctly-skipped handoff on every non-terminal phase close) from 9
  repetitions to roughly 2-4. This is a projection stated against the carried baseline figures,
  not a re-verification of them — no part of this task re-ran or re-measured that original
  9-phase run.

## Plan Deviations

- **Task 1.2** (task-breakdown.md) altered: a fifth, unenumerated occurrence of the old ceiling
  (`(1-2h)` in the top-of-file Quick Reference block, written in a form the plan's cited grep
  patterns did not match) was found during implementation and edited for consistency with the
  new rule, per the plan's own Scope Hypothesis instruction to edit what is actually there.
- **Task 1.6** (regenerate line count) altered: the plan's literal invocation path
  (`agent-system/extensions/core/scripts/generate-context-line-counts.sh`) refuses to run from
  the source-store tree by design (it requires a deployed `scripts/` tree to derive repo root);
  ran the deployed `.claude/scripts/` copy instead, which is the script's own documented
  sanctioned usage and updates the same `index-entries.json`.

## Verification

- Build: N/A (prose/guidance + registry edit; no build step)
- Tests: Passed — Phase 1's declared scoped suite
  (`run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lint-agent-contracts-heartbeat.sh,test-lint-agent-contracts.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-roadmap-command-registration.sh`)
  ran 12/13 passing; the 1 failing suite (`test-manifest-scripts-sync.sh`) fails on an unrelated,
  pre-existing foreign condition (an untracked `scripts/tests/test-validate-load-generator.sh`
  declared in a clean, committed `manifest.json` — not created by this dispatch, not in this
  task's `file_scope`, unrelated to any of the four files this task edited) — recorded via
  `issue-record.sh` rather than fixed, per Observation Duty. Phase 2's redeploy
  (`deploy-headless.sh`) reported `RESULT=landed_verify_clean`, 43 checks, 0 failures — this is
  the complete gate set's once-per-batch discharge point, run clean here.
- Files verified: Yes — `grep` confirms no remaining unqualified `1-2 hour`/`1-2h` ceiling or
  `Organize by feature or component` boundary wording in either sizing file; `git diff` confirms
  the heading-marker convention, the progress-file mechanics, the `handoff_count` non-increment
  rule, and the staged-into-the-phase-commit constraint are all byte-identical to before this
  task; the deployed tree's `index.json` entry and the two deployed agent files carry the new
  text verbatim.

## Impacts

- Future plans authored via `planner-agent.md`/`task-breakdown.md` are sized to genuine ordering
  and territory edges rather than to a time ceiling or thematic grouping, which is the direct
  lever on the measured 9-phase/7-wave over-fragmentation.
- Future multi-phase dispatches that close more than one phase in one turn no longer write a
  phase-end handoff for every non-terminal phase close, cutting one redundant file write and the
  reasoning about it per intermediate phase — without touching any of the three mechanisms
  (heading marker, progress file, phase commit) crash recovery actually reads.

## Follow-ups

- None. The three separately-actionable items the task description explicitly carved out (the
  ~180s foreground-Bash-backgrounding harness behavior, the `setsid nohup ... & pid=$!` pid-capture
  trap, and the consumer-repo-only `verify-touched.sh` fallback set) remain out of this task's
  subject, as declared, and are not followed up here.

## References

- specs/794_reduce_orchestrate_per_phase_overhead/reports/01_phase-overhead-and-sizing.md
- specs/794_reduce_orchestrate_per_phase_overhead/plans/01_phase-overhead-and-sizing.md
- specs/794_reduce_orchestrate_per_phase_overhead/progress/phase-1-progress.json
- specs/794_reduce_orchestrate_per_phase_overhead/progress/phase-2-progress.json

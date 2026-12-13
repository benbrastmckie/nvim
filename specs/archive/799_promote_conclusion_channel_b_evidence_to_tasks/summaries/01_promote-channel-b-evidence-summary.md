# Implementation Summary: Promote Conclusion Channel (b) Evidence to Tasks

- **Task**: 799 - Promote conclusion channel (b) evidence to tasks
- **Status**: [COMPLETED]
- **Started**: 2026-12-10T22:00:00Z
- **Completed**: 2026-12-10T23:10:00Z
- **Effort**: ~2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_promote-channel-b-evidence.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Gave the orchestration conclusion stage's channel (b) ("agent-system change") evidence a route
into open work. The conclusion stage already recorded every channel (b) proposal as a
`conclusion_proposal_recorded` event, but nothing read back across invocations, so a reproducible
defect recorded as evidence in two separate sessions stayed two separate, un-linked events,
fixed in neither. All six plan phases landed: a shared jq class-normalization module, a new
cross-invocation reader ranked by recurrence, a curated alias seed closing the
class-string-fragmentation gap, a new structured citation field on `meta-builder-agent`, the full
discovery/reconciliation/delegation wiring into `/telemetry --meta`, and a redeploy that closed
every deferred gate.

## What Changed

- `agent-system/extensions/core/scripts/lib/class-fold.jq` — new: the single jq-side home for the
  class-string fold, the curated alias table, canonical-class resolution, and the
  most-frequent-raw-spelling picker.
- `agent-system/extensions/core/scripts/orchestrate-conclusion-aggregate.sh` — imports the new
  module instead of carrying its own inline fold/alias logic; byte-identical output confirmed
  against a fixture before/after the extraction.
- `agent-system/extensions/core/scripts/issue-record.sh` — reciprocal SHARED FRAGILITY comment
  updated to point at the new module (comment only).
- `agent-system/extensions/core/scripts/conclusion-promotion-candidates.sh` — new: reads every
  channel (b) `conclusion_proposal_recorded` event via `events-query.sh`, groups by canonical
  class, and ranks by recurrence (ties broken by severity, then class). No suppression — a
  count-1 group is always present, ranked lowest.
- `agent-system/extensions/core/scripts/tests/test-conclusion-promotion-candidates.sh` — new
  regression suite (5 cases).
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-aggregate.sh` — 3 new
  cases (module load/fold equivalence, curated alias family, scope-tail negative control);
  `build_scratch()` now also provisions `class-fold.jq`.
- `agent-system/extensions/core/manifest.json` — registered the 3 new files.
- `agent-system/extensions/core/agents/meta-builder-agent.md` — documents `evidence_issue_citations`
  (`{task, entry_id}` array), a field structurally distinct from `evidence_event_ids[]`, optional
  and absent-tolerant.
- `agent-system/extensions/core/context/patterns/telemetry-meta-submode.md` — grew from 196 to
  320 lines: a second discovery source, an updated two-source Edge Case Checks condition, a new
  BacklogReconciliation step (mirroring `meta-interview.md`'s Interview Stage 4.6), a Backlog
  Check cell on Interactive Selection, the extended delegation payload
  (`backlog_audit_result` + `evidence_issue_citations`), and a new "Relationship to the
  Conclusion Stage" section stating the conclusion stage is unaffected.
- `agent-system/extensions/core/index-entries.json` — summary updated to name all discovery
  sources; `line_count` regenerated (196 -> 320).
- `agent-system/extensions/core/commands/telemetry.md` — `<execution_errors>` zero-signal message
  text updated to match the new two-source early-return condition (a staleness this phase's own
  rewrite introduced, found and fixed during review).
- Deployed `.claude/` tree regenerated via `deploy-headless.sh` (43 checks, 0 failures).

## Decisions

- Phase 1's `class-fold.jq` shipped with an EMPTY alias table (preserving byte-identical
  aggregator output); Phase 3 seeded the gate-collision family afterward, as a deliberate,
  evidenced data edit, not an automatic semantic merge.
- `evidence_issue_citations` is kept structurally separate from `evidence_event_ids[]` throughout
  (never merged into one field or one code path), per the task's explicit constraint.
- The de-duplication path reuses `audit-task-proposals.sh` / `backlog-prompt-filter.sh` verbatim,
  mirroring `meta-interview.md`'s existing Interview Stage 4.6 shape rather than inventing a
  parallel reconciliation mechanism.
- Promotion remains a later, separate, user-invoked foreground command (`/telemetry --meta`),
  never a fourth channel inside the conclusion stage; the stage's own recording shape, channel
  semantics, and approval ledger are unchanged (confirmed by an empty diff against the plan's
  starting commit for `conclusion-stage.md`).

## Plan Deviations

- Phase 5: `commands/telemetry.md` was edited despite the plan's plan-time measurement expecting
  no change — live review found the file's zero-signal message text had gone stale against this
  same phase's own Edge Case Checks rewrite; the plan's own task text explicitly permits editing
  "if the review finds otherwise."
- Phase 5: Treated the plan's own Verification-section claim that `verify-deploy.sh --only-gate
  3,4` is an absolute pass criterion as internally inconsistent with the plan's own Measured
  Plan-Time Baselines note (gates 3/5/13 deferred by name to Phase 6 by every other phase).
  Verified gate 4 (clean) directly and deferred gate 3's drift to Phase 6 by name instead, like
  every other phase.
- Phase 6: substituted a targeted `check-extension-docs.sh` check for the plan's literal
  `verify-deploy.sh --only-gate 3,5,13` re-invocation, since `deploy-headless.sh`'s own pipeline
  had already run the complete, unflagged gate set (0 failures) as part of the redeploy itself —
  running it again would have been a redundant second full sweep.
- Added one test case beyond each phase's literal enumeration where it strengthened coverage
  without replacing anything asked for (Phase 2's channel-(b)-only negative control).

## Verification

- Build: N/A (bash/jq scripts and markdown context files).
- Tests: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-conclusion-aggregate.sh,test-conclusion-promotion-candidates.sh,test-issue-record.sh,test-manifest-scripts-sync.sh,test-lint-agent-contracts.sh,test-orchestrate-conclusion-roadmap.sh,test-orchestrate-suggest-next-batch.sh,test-lint-agent-contracts-handoff-section.sh` — Passed (all suites green).
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 --skip-unchanged` post-redeploy — Passed (4 checks, 0 failures).
- `check-task-references.sh` / `check-record-versioning.sh` against every touched `agent-system/**` file — Passed (0 findings each).
- Files verified: Yes (all 11 touched files exist, deployed copies byte-identical to source).

## Impacts

- `/telemetry --meta` now surfaces a second, independent discovery source (cross-invocation
  channel (b) recurrence) alongside its pre-existing deviation/blocker/reflection source, and both
  sources now carry real backlog-reconciliation audit evidence into `meta-builder-agent`, closing
  a pre-existing gap where task creation from `--meta` would otherwise fail `state-write.sh`'s
  audit-evidence gate.
- A future class-alias curation pass is a one-line data edit in a single file
  (`scripts/lib/class-fold.jq`) rather than three independent copies.
- The conclusion stage itself remains exactly as it was: no new channel, no new auto-firing path.

## Follow-ups

- Channel (c) promotion (same shape, different decision) is deliberately left out, per the task's
  own LEFT OUT clause.
- The individual defects the channel (b) evidence names (the `orchestrate-cycle-plan.sh` pair,
  the dotfiles batch-gate false-blocking verdict) remain unfixed — they were cited only as
  motivating evidence for this task, never as work items it bundled.
- A future, better-evidenced semantic-merge pass over the long tail of singleton/low-count
  channel (b) classes remains deliberately out of scope (Decision: read-time fold + curated
  alias table only, never automatic semantic merging).

## References

- Plan: `specs/799_promote_conclusion_channel_b_evidence_to_tasks/plans/01_promote-channel-b-evidence.md`
- Report: `specs/799_promote_conclusion_channel_b_evidence_to_tasks/reports/01_promote-channel-b-evidence.md`
- Progress files: `specs/799_promote_conclusion_channel_b_evidence_to_tasks/progress/phase-{1..6}-progress.json`
- Handoffs: `specs/799_promote_conclusion_channel_b_evidence_to_tasks/handoffs/phase-{1..6}-handoff-*.md`

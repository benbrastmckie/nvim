# Implementation Summary: Task #519

- **Task**: 519 - Infra exempt transport error dispatch deaths
- **Status**: [COMPLETED]
- **Started**: 2026-11-27T18:50:00Z
- **Completed**: 2026-11-27T19:25:00Z
- **Effort**: ~2.75 hours
- **Dependencies**: None (unordered file-territory overlap with open tasks 501, 472, 476, 448 on
  `orchestrate-cycle-postflight.sh` and its suite — admission-ordered, not blocking)
- **Artifacts**: plans/01_transport-error-infra-exempt-defer.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md,
  source-store-deploy-boundary.md, no-task-references-in-deliverables.md,
  no-record-versioning-in-deliverables.md

## Overview

Widened `orchestrate-cycle-postflight.sh`'s infra-exemption condition by one measured disjunct so
a transport-killed dispatch whose `.return-meta.json` already carries `status: "in_progress"` can
be infra-exempt (uncharged, `verdict=defer`) when no record-time stall/strand corroboration
exists, instead of being charged as a genuine work cycle with `verdict=failed`. Pinned the new
behavior and both hard-constraint boundaries with three new suite fixtures, narrowed the two
context docs that described the now-partially-refuted conservative tradeoff, and redeployed the
source-store change into the deployed `.claude/` tree.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — added
  `rd_transport_recoverable` (pre-initialized `false` immediately after the existing
  `decline_reason` assignment, which structurally dominates the exemption condition and is
  outside every `set -uo pipefail` hazard; set `true` inside the
  `STATUS_IN_PROGRESS|STATUS_NOT_SUCCESS|META_DISPATCH_SEQ_MISMATCH` case arm under
  `decline_reason = STATUS_IN_PROGRESS` AND neither `rd_stall_corroborated` nor
  `rd_strand_corroborated`); widened the infra-exemption condition to
  `transport_error=true AND (meta_touched=false OR rd_transport_recoverable=true)`, keeping
  `transport_error` as the sole outer `AND` term; split the exemption's stderr narration into two
  messages (the original "no subagent footprint" wording unchanged for the `meta_touched=false`
  arm, a new message naming the actual signature for the `rd_transport_recoverable` arm); enriched
  the charged-cycle message to report `rd_transport_recoverable`.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` — added three
  fixtures: candidate #998 (the newly-exempt case: in-window `status: in_progress`, matching
  `dispatch_seq`, no handoff, `--transport-error true`, no corroboration — asserts
  `infra_exempt_cycle=true`, `verdict=defer`, `halt=false`), candidate #999 (Hard Constraint #2
  regression pin: identical shape with no `--transport-error` — asserts `infra_exempt_cycle=false`,
  `verdict=failed`), and candidate #1000 (resume-and-finish boundary pin: fixture 998's shape plus
  an in-window commit — asserts `infra_exempt_cycle=false`, `verdict=failed`,
  `stall_suspected=true`).
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md` — narrowed the
  former "Accepted residual false-negative" paragraph to name the exact exempt conjunction
  (`decline_reason=STATUS_IN_PROGRESS`, `transport_error=true`, no stall/strand corroboration) and
  the sub-cases that still charge a cycle (`META_DISPATCH_SEQ_MISMATCH`/`STATUS_NOT_SUCCESS`, a
  present-but-stale/mismatched handoff, the corroborated-work sub-case); stated the exemption is
  bounded by the unchanged `infra_failures`/`MAX_INFRA_FAILURES=3` cap.
- `agent-system/extensions/core/context/patterns/system-defect-discrimination.md` — extended the
  Recovery-declined sub-branch registry row with the third recoverable-failure kind's signature,
  remedy (fresh dispatch at the same `dispatch_seq`, nothing to resume), and its uncharged
  `verdict=defer` outcome, noting the `RECOVERY_DECLINED` defect record itself is still written
  unconditionally — only the cycle-charging outcome differs.
- Regenerated deployed `.claude/` tree via `deploy-headless.sh` (source-store-first edit, then
  redeploy, per `rules/source-store-deploy-boundary.md`).

## Decisions

- `rd_transport_recoverable` is keyed specifically to `decline_reason = STATUS_IN_PROGRESS` (not
  the full case-arm pattern list), matching the plan's measured conjunction and leaving
  `META_DISPATCH_SEQ_MISMATCH`/`STATUS_NOT_SUCCESS` charged.
- The third recoverable-failure kind was recorded as an extension to the existing
  Recovery-declined sub-branch table row in `system-defect-discrimination.md` rather than a new
  table row or heading, since it shares the same `RECOVERY_DECLINED` defect class — recording is
  unchanged; only the verdict/charge outcome differs. This is also the only place in that file the
  first two kinds (abandoned wrap-up, heartbeat strand) are named together.
- Treated `deploy-headless.sh`'s exit 3 (`RESULT=landed_verify_red`) as satisfying the plan's
  "exits 0, no new failure" criterion in baseline-relative terms, per the dispatch's own Batch
  Gate Deferral directive: the deploy itself landed; the two `verify-deploy.sh` findings behind
  the non-zero exit (an unexempted task-number citation in an untracked root-level
  `.return-meta.json` this task never touched, and 99 pre-existing `lint-dead-command-
  recommendations.sh` violations across 30 files none under this task's touched paths) are both
  demonstrably pre-existing and unrelated. This phase's real discharge was the scoped
  `verify-touched.sh` invocation (18 mapped suites, 0 failed; plus the `--cost-class free` OWED
  fallback for the one touched doc file with no mapped suite, 100 suites, 0 failed, durably
  recorded to `records/full-sweep-owed.jsonl`), per the directive.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (bash scripts; `bash -n` passed for both edited shell files).
- Tests: `test-orchestrate-cycle-postflight.sh` — 392 passed, 0 failed (baseline was 389/0 at the
  starting commit), confirmed again after redeploy. Non-vacuousness check performed: temporarily
  reverted Phase 1's condition change — fixture 998 failed as expected while 999 and 1000 still
  passed — then restored and re-ran to green before committing. Scoped `verify-touched.sh`
  discharge: 18 mapped suites (0 failed) + 100-suite OWED fallback (0 failed).
- Files verified: Yes — `grep -c`/line-level `diff` confirmed the deployed
  `.claude/scripts/orchestrate-cycle-postflight.sh` is byte-identical to the source store on every
  `rd_transport_recoverable` line; `check-task-references.sh` and the record-versioning grep
  reported no new finding in either edited markdown file; `git diff --stat` after each phase
  matched its own Scope Hypothesis.

## Impacts

- A dispatch killed by a genuine transport error after its early-metadata write landed, with
  nothing else committed and no stranded heartbeat, no longer costs a work cycle and no longer
  reports `verdict=failed` — it resolves `verdict=defer` and a fresh dispatch at the same
  `dispatch_seq` trivially re-does the lost work, matching the three first-retry successes this
  task's origin batch measured.
- A genuinely-stalled dispatch (no transport-error evidence) and a corroborated-stall/strand
  dispatch (which keeps its own one-re-prompt remedy) are both unaffected — both hard constraints
  are pinned by regression fixtures.

## Follow-ups

- None blocking. The two unrelated `verify-deploy.sh` findings observed during Phase 4's redeploy
  (stray root-level `.return-meta.json` with a task-number citation; 99 pre-existing
  dead-command-recommendation violations) were recorded via `issue-record.sh` (class "gate
  collision", minor, open) for visibility but are out of this task's scope.

## References

- Plan: specs/519_infra_exempt_transport_error_dispatch_deaths/plans/01_transport-error-infra-exempt-defer.md
- Research: specs/519_infra_exempt_transport_error_dispatch_deaths/reports/01_transport-error-infra-exemption.md

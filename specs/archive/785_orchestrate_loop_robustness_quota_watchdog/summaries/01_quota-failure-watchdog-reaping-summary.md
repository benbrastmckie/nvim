# Implementation Summary: Task #785

- **Task**: 785 - Loop robustness: quota failures and watchdog reaping
- **Status**: [COMPLETED]
- **Started**: 2026-12-07T17:03:00Z
- **Completed**: 2026-12-07T22:30:00Z
- **Effort**: ~5.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_quota-failure-watchdog-reaping.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Fixed two independent orchestration-loop robustness defects. GOAL (a): a dispatch that dies to a
model usage-limit wall is now classified INFRASTRUCTURE rather than `RECOVERY_DECLINED` — the
task's pre-dispatch status is restored and the whole run stops cleanly with a resume line, instead
of leaving the task stranded in-progress with a spurious system-defect record. GOAL (b): the
dispatch watchdog now launches under `setsid` with an independent recorded-inner-pid fallback, and
reaps a prior cycle's watchdog (both the process-group pid and the inner `timeout` child) before
the next cycle's launch overwrites the shared pidfile.

## What Changed

- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — Move 2 watchdog launch under
  `setsid` with a reap-before-launch snippet; Move 4's reap becomes a process-group signal plus
  the recorded inner pid; Move 2's Idle-Notice rule gained a quota branch
  (`task_quota_exhausted`); Move 3's postflight invocation gained
  `--quota-exhausted`/`--quota-reset-hint`/`--quota-model`/`--quota-alternatives` plus a
  `quota_halt` read/log; the stop-reason exit-status list gained `quota_exhausted` and dropped the
  never-emitted `max_infra_failures`.
- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` — records the inner
  `timeout`-wrapped re-exec child's own pid to a sibling file (setsid-independent fallback);
  updated header contract.
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — `--quota-exhausted` flag
  (plus the three narrated sub-field flags); a new QUOTA_EXHAUSTED classification arm sited ahead
  of the `decline_reason` switch (modeled on `META_SUPERSEDED_NOOP`'s shape: no defect record, no
  artifact-round advance); restores the task's pre-dispatch status from the loop guard's
  `pending_dispatch` pre-image via `state-write.sh`; increments `infra_failures` and sets
  `infra_exempt_cycle=true` independently of the existing `transport_error` exemption; writes
  `quota_halt` to `mt_state_file` and both JSON emit branches.
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — consumes `quota_halt` from
  `mt_state_file` immediately after `cycle_plan_admission`, before `orchestrate_cycle_plan_main`;
  composes a graceful-degrade resume line and emits `stop={reason: "quota_exhausted", message}`.
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — new "Quota
  Branch" subsection under the Idle-Notice Variant; `quota_halt` field documentation;
  `quota_exhausted` added to the Roadmap-Update Stage's invocation-shape narrative.
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md` — new "The Quota
  Class: A Third, Independent Signal" section (positive/negative indicators, differing
  consequences, MUST NOT list), with the existing two-signal `AND` conjunction's must-not-weaken
  warning left intact and explicitly noted as not joined by the new signal.
- `agent-system/extensions/core/index-entries.json` — `line_count` reconciled for
  `infra-failure-discrimination.md` (164 → 202).
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — two dated
  gate-20 ceiling moves for `skills/skill-orchestrate/SKILL.md` (29500 B → 30500 B → 31500 B),
  following this file's own established house convention.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` — two new
  fixtures (single-launch reap; two-cycle reap-before-launch), 17/17 total.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` — quota-flagged
  and default-false fixtures (candidates #1100/#1101), 450/450 total.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — marker-present and
  marker-absent fixtures (Group 53, candidates #9601/#9602), 689/689 total.
- `agent-system/extensions/core/scripts/tests/test-validate-handoff-location.sh` — fixed a
  pre-existing, unrelated SC2155 shellcheck finding (declare-then-export split) that was blocking
  a clean `deploy-headless.sh` verification.

## Decisions

- `dispatch_quota_exhausted` is a new, orthogonal narrated signal — never folded into the existing
  `dispatch_was_transport_error`/`meta_touched` conjunction, which stays unweakened.
- The quota classification arm reuses `pending_dispatch`'s pre-image data (never
  `orchestrate-unwind-dispatch.sh`, which is by-hand-only).
- A quota hit halts the whole run immediately rather than consuming the 3x `MAX_INFRA_FAILURES`
  budget (a usage limit binds account-wide; spending more cycles rediscovering it would contradict
  the clean-stop goal).
- Both watchdog-reap mechanisms (`setsid` process-group signal, recorded inner pid) are
  implemented and maintained independently, since `setsid` behavior is not assumed reliable.

## Plan Deviations

- Phase 1: SKILL.md's addition required a dated gate-20 ceiling move (29500 B → 30500 B) and a
  fourth touched file (`orchestrator-context-budget.json`) beyond the Scope Hypothesis's declared
  3 files.
- Phase 2: added `--quota-reset-hint`/`--quota-model`/`--quota-alternatives` flags to
  `orchestrate-cycle-postflight.sh` (same file, 2-file Scope Hypothesis unaffected) since the plan
  named `quota_halt`'s shape but no mechanism for the caller to supply its values.
- Phase 3: fixtures were renamed from "Group 51" to "Group 53" before landing to avoid colliding
  with a pre-existing, unrelated Group 51 already in `test-orchestrate-cycle-plan.sh`.
- Phase 4: a second dated gate-20 ceiling move for SKILL.md (30500 B → 31500 B); `index-entries.json`
  deliberately NOT edited (deferred to Phase 5 as the plan's own Scope Hypothesis specifies).
- Phase 5: one additional, out-of-plan-scope source-store fix
  (`test-validate-handoff-location.sh`'s pre-existing SC2155 finding, confirmed via `git log` to
  predate this task) was required to reach `RESULT=landed_verify_clean`.

## Verification

- Build: N/A (meta task)
- Tests: `test-orchestrate-dispatch-watchdog.sh` 17/17; `test-orchestrate-cycle-postflight.sh`
  450/450; `test-orchestrate-cycle-plan.sh` 689/689; `test-stall-reprompt-wiring.sh` 24/24
  standalone (intermittently flaky under concurrent sibling-agent write pressure on SKILL.md;
  static content verified correct every time).
- `verify-touched.sh` run per phase, each green modulo the pre-existing, documented gate3/5 drift
  (cleared by Phase 5's redeploy) and the one unrelated pre-existing shellcheck finding (also
  fixed by Phase 5).
- Redeploy: `deploy-headless.sh` RESULT=landed_verify_clean, 42/42 checks. Gates 3 and 5
  re-measured PASS against the recorded baseline (both 2 pre-existing findings cleared, no new
  finding).
- `check-task-references.sh` and the record-versioning check: 0 unexempted findings across every
  edited file.
- Files verified: Yes.

## Impacts

- A usage-limit/quota dispatch failure no longer strands a task at an in-progress status with a
  spurious `RECOVERY_DECLINED` defect; the run now stops cleanly with an actionable resume line.
- A watchdog process (and its `timeout`-wrapped child) can no longer be orphaned by a reap, and a
  prior cycle's watchdog is reaped before the next cycle's launch, closing a process-leak class.
- `skills/skill-orchestrate/SKILL.md`'s gate-20 budget ceiling moved twice within this task
  (29500 B → 31500 B total), consistent with its own established, dated house convention.

## Follow-ups

- None.

## References

- Plan: `specs/785_orchestrate_loop_robustness_quota_watchdog/plans/01_quota-failure-watchdog-reaping.md`
- Report: `specs/785_orchestrate_loop_robustness_quota_watchdog/reports/01_quota-failure-watchdog-reaping.md`
- Handoffs: `specs/785_orchestrate_loop_robustness_quota_watchdog/handoffs/phase-{1,2,3,4}-handoff-*.md`
- Issue log: `specs/785_orchestrate_loop_robustness_quota_watchdog/issues.jsonl`

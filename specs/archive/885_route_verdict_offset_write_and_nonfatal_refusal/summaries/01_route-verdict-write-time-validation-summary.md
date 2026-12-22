# Implementation Summary: Task #885

- **Task**: 885 - Route verdict offset write and nonfatal refusal
- **Status**: [COMPLETED]
- **Started**: 2026-12-17T07:24:00Z
- **Completed**: 2026-12-17T08:29:46Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_route-verdict-write-time-validation.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

An off-set route verdict (not a member of its own round's closed set) used to reach
`update-task-status.sh`'s fatal wrong-set gate, which correctly refused it — but the refusal fired
ahead of the status-transition write, so the refused verdict silently took the status transition
down with it. This task moved the membership check upstream to `skill-base.sh`'s
`skill_postflight_update`, the sole mechanical chokepoint between a dispatched agent's write and
that fatal gate, so a bad verdict now degrades to "omit `--route-verdict`/`--dispatch-seq`" with a
named warning and a durable defect record, and the status-transition write proceeds
unconditionally.

## What Changed

- `agent-system/extensions/core/scripts/skill-base.sh` — added `_skill_route_verdict_precheck`
  (validate-before-forward pre-check against `route-verdict-vocabulary.sh`'s wrong-set rule plus
  shape checks) and wired it into both `_rv_args` construction sites in
  `skill_postflight_update` (the `researched|planned|implemented` arm and the `needs_research`
  arm). `update-task-status.sh`'s own fatal gate is untouched.
- `agent-system/extensions/core/scripts/tests/test-skill-base-lifecycle.sh` — added Group 4e: a
  red-first off-set case (`next.verdict: "full_plan"`, reproducing the incident) asserting the
  status transition lands and no `route_verdict`/`route_verdict_history` entry is written for the
  bad value, plus an on-set companion case (`next.verdict: "light_plan"`) proving a valid verdict
  still forwards and is recorded.
- `agent-system/extensions/core/context/contracts/route-verdict.md` — new "Write-time validation
  surface" subsection naming `skill_postflight_update`/`_skill_route_verdict_precheck` as the
  owning surface and documenting the degrade-not-abort behavior.
- `agent-system/extensions/core/context/formats/return-metadata-file.md` — new "Single-Read
  Invariant (Postflight)" subsection stating that postflight reads `.return-meta.json` exactly
  once, synchronously, and a later rewrite by a resumed/woken dispatch is never re-ingested,
  cross-referencing `dispatch-report-not-termination.md`.
- `agent-system/extensions/core/index-entries.json` — `line_count` corrected for the two edited
  context entries via `generate-context-line-counts.sh --write --only`.
- Whole deployed `.claude/**` tree regenerated via `deploy-headless.sh` (`verify-deploy.sh`:
  43 checks, 0 failures, `RESULT=landed_verify_clean`).

## Decisions

- Write-time validation lives in `skill-base.sh`, not in the return-metadata contract (prose
  enforces nothing by itself) and not in an agent-run validator (advisory, skippable by
  construction) — it is the only one of the three candidate surfaces that is mechanical, shell-
  level code executing identically on every postflight call.
- The route-verdict write and the status-transition write stay coupled in one call to
  `update-task-status.sh`; splitting them would trade this hazard for a worse one (a verdict
  recorded against a status transition that never happened). The caller is responsible for only
  ever including `--route-verdict` when it is already known-good.
- `update-task-status.sh`'s own fatal wrong-set gate is retained unchanged as the backstop for any
  future non-`skill-base.sh` caller — scope item 3 forbade weakening it, and it is never
  exercised in the live path once the upstream fix lands.
- The on-set companion case uses `next.verdict: "light_plan"` exercised on the research arm
  (operation=research, status=researched), not a plan-round target_status as the plan's task text
  literally read — `light_plan` is a member of `ROUTE_VERDICT_RESEARCH_VALUES` only, so pairing it
  with the plan-round set would itself be off-set, defeating the case's purpose as a
  non-regression proof.

## Plan Deviations

- **Task 1.3** altered: the on-set companion case exercises `next.verdict: "light_plan"` on the
  research arm rather than literally "the `plan` arm" — see Decisions above for why the literal
  reading would itself be a wrong-set case.
- **Task 2.4** altered: `generate-context-line-counts.sh` was invoked via its deployed entry point
  (`.claude/scripts/generate-context-line-counts.sh`) rather than the source-store path the plan
  named literally — the source-store copy structurally refuses to run from that location by
  design (a guard against resolving a bogus repo root). It still rewrites the source
  `index-entries.json` per its own documented contract; confirmed clean by `--check` afterward.

## Verification

- Build: N/A (bash scripts; `bash -n` clean on both edited scripts)
- Tests: Passed — red output captured for the off-set case before the fix (3 failures: exit code,
  status-transition, WARNING text), green after (91/91 in `test-skill-base-lifecycle.sh`
  standalone post-redeploy); the plan's 23-suite scoped `run-all.sh --only` set green (23/23,
  including `test-update-task-status.sh` Case 21 a-n unchanged); `test-route-verdict-vocabulary.sh`
  green; post-redeploy `verify-touched.sh` over the phase's 5 touched paths green (33 suites,
  0 failed, 0 owed).
- Files verified: Yes
- One transient failure observed and recorded (non-blocking, not a regression): a standalone
  `test-skill-base-lifecycle.sh` run during Phase 1 verification hit its own contamination guard
  once (real `specs/` tree changed mid-suite), attributable to concurrently-running sibling
  `/orchestrate` dispatches in this shared repo writing to other tasks' files — cleared on every
  other run of the same suite.

## Impacts

- Any research or plan dispatch that writes an off-set `next.verdict` now has its status
  transition land cleanly instead of silently stalling in a mid-flight-looking status requiring
  manual repair.
- `update-task-status.sh`'s fatal wrong-set gate is no longer exercised on the live path (the
  sole caller, `skill-base.sh`, no longer forwards a bad value) but remains in place as a
  backstop for any future caller.

## Follow-ups

- None.

## References

- `specs/885_route_verdict_offset_write_and_nonfatal_refusal/plans/01_route-verdict-write-time-validation.md`
- `specs/885_route_verdict_offset_write_and_nonfatal_refusal/reports/01_route-verdict-offset-write.md`
- `agent-system/extensions/core/context/contracts/route-verdict.md`
- `agent-system/extensions/core/context/formats/return-metadata-file.md`

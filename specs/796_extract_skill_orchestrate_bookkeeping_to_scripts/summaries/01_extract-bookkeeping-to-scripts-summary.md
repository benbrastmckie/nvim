# Implementation Summary: Task #796

- **Task**: 796 - Move skill-orchestrate's inline loop bookkeeping into tested scripts
- **Status**: [COMPLETED]
- **Started**: 2026-12-09T13:00:00Z
- **Completed**: 2026-12-09T23:40:00Z
- **Effort**: ~5 hours across 4 dispatches
- **Dependencies**: None blocking
- **Artifacts**: plans/01_extract-bookkeeping-to-scripts.md, reports/01_extraction-homes-and-ordering.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Moved three blocks of `/orchestrate`'s inline loop bookkeeping out of
`skill-orchestrate/SKILL.md` and into tested sibling scripts, behavior-preserving throughout: the
Move 3 postflight bookkeeping (watchdog-alert/idle-notice fold-in, `pending_ask_user`
accumulation, the infra-failure charge, and the stall/strand jq routing) into
`orchestrate-cycle-postflight.sh`; the watchdog launch/reap blocks into two new
`orchestrate-dispatch-watchdog.sh` subcommands (`reap-before-launch`, `reap`); and the complete
Move 4 finalization sequence (the three-branch `exit_status` precedence, the
`.return-meta-multi` write, the residue check, session-release, queue-finish, and the
`completed_tasks`-only `.dispatch/` removal) into a new third sibling script,
`orchestrate-conclusion-finalize.sh`. The Move 1 flag-splicing extraction (part D of the task
description) was descoped — see Plan Deviations. `SKILL.md` landed at 25,172 B, the deployed
tree was regenerated, and `ceiling_bytes` was lowered from 31,500 B to 25,500 B with a dated
derivation entry.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — gained the Move 3
  bookkeeping block: watchdog-alert/idle-notice fold-in into `mv3_extra_signals`,
  `pending_ask_user` accumulation, the infra-failure charge against `max_infra_failures`
  (mirrored at both its QUOTA_EXHAUSTED and generic-transport-error call sites), and the
  stall/strand jq program routing to `pending_stall_reprompt[]`/`stall_ledger` or `failed_tasks`.
- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` — gained two new
  subcommands, `reap-before-launch` and `reap`, modelled on `task-lock.sh`'s own `reap`
  subcommand; the default (no-subcommand) positional grammar is preserved unchanged.
- `agent-system/extensions/core/scripts/orchestrate-conclusion-finalize.sh` — new script (251
  lines); implements items 2, 3, 6, 7, 8, 9 of `orchestrate-state-machine.md`'s "Consolidated
  Output and Exit-Status Resolution" sequence plus `task-lock.sh queue-finish`; takes
  `--session`/`--state-file`/`--dry-run`; prints `exit_status` on stdout.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-finalize.sh` — new
  test suite (26 cases: one per `exit_status` branch plus negative controls, finalization side
  effects, residue/session-release/queue-finish/`.dispatch/`-removal behavior, `--dry-run`
  no-op verification, usage errors).
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` — extended
  with cases covering the newly-landed Move 3 bookkeeping.
- `agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh` — re-pointed at the
  new `orchestrate-cycle-postflight.sh` home (previously sed-extracted the jq program from
  `SKILL.md`).
- `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` — its two
  hand-transcribed reap re-implementations re-pointed at the new subcommands.
- `agent-system/extensions/core/scripts/tests/suite-classification.data` — gained one mandatory
  row for the new suite (`test-orchestrate-conclusion-finalize.sh unit -`).
- `agent-system/extensions/core/manifest.json` — `provides.scripts`/`provides.tests` regenerated
  via `sync-manifest-scripts.sh --write` to register the new script and suite.
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — all three extractions'
  fenced bash/finalization prose replaced with one-script-call pointers; the Move 4
  `exit_status` block's trailing unfinished-precedence comment deleted; every test-pinned
  heading (`### Move 2: Dispatch`, `### Move 3: Postflight`, `### Move 4: Branch`,
  `## MUST NOT (Postflight Boundary)`) and the
  `orchestrate-record-decision.sh` -> `orchestrate-retract-blocked-phase.sh` -> "Clear" ordering
  preserved exactly. Landed at 25,172 B (from a 28,716 B pre-task baseline).
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — names all three
  new scripts/subcommands as the executable sources of truth for their respective blocks, and
  states explicitly which items stay lead-side and why.
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` —
  `skills/skill-orchestrate/SKILL.md`'s `measured_bytes`/`measured_at`/`ceiling_bytes` refreshed
  (25,172 B / 2026-12-09 / 25,500 B, down from 31,500 B) with one dated, append-only derivation
  entry; `eager_load.baseline_bytes` left unmoved.
- Deployed tree regenerated via `deploy-headless.sh`.

## Decisions

- Sited the Move 4 finalize-script call AFTER the batched `AskUserQuestion`/stall-reprompt
  relays and after the Batch Gate Stage/Roadmap-Update Stage calls, immediately before the
  consolidated-output render-and-hold — a stall re-prompt's own follow-up postflight can move a
  task into `completed_tasks`/`failed_tasks`, which the finalize script's own fresh reads from
  `--state-file` must see.
- `.opencode/skills/skill-orchestrate/SKILL.md` needs no mirrored change: confirmed by grep that
  it uses a structurally diverged Stage-0-through-8 / Stage-MT-1-through-5 design with zero
  occurrences of `Move 2`/`Move 3`/`Move 4`, `pending_stall_reprompt`, `stall_ledger`, or
  `watchdog` anywhere in the file — it never received the Four-Move Loop or any of the
  bookkeeping this task relocated, so there is nothing in it to mirror.
- The run-all.sh `SOURCE_STORE_REQUIRED_BASENAMES` roster contingency for the new suite was
  skipped: gate 33 (`lint-source-store-suite-roster.sh`) passed clean without a roster entry,
  confirming the new suite does not resolve its subject in literal source-store mode.

## Plan Deviations

- **Move 1 flag splicing (task description part D)** descoped: the research report decided this
  sub-extraction was not worth the interface change, so it was never promoted into a plan phase.
  No file named in the plan's own "Files to modify" lists was left half-edited by this decision.
- **Phase 3, task 3.7** (run-all.sh roster contingency) skipped by design — see Decisions above.
- **Phase 3's deploy-headless.sh run surfaced a real, unplanned shellcheck regression** (SC2034,
  `LAST_EXIT` assigned and never read in `test-orchestrate-conclusion-finalize.sh`), inherited
  uncommitted from an earlier interrupted dispatch on this same task. Fixed by deleting the dead
  assignment; not a plan deviation in scope, but worth naming since it was not anticipated by any
  phase's own task list.

## No-Content-Lost Audit

| Moved Block | New Home | Covering Test |
|---|---|---|
| Watchdog-alert fold-in (`mv3_extra_signals` from `--alert-file`'s `outer_bound_reached` verdict) | `orchestrate-cycle-postflight.sh` (~line 3096) | `test-orchestrate-cycle-postflight.sh` |
| Idle-notice fold-in (`mt_state_file.idle_notice_observed` match) | `orchestrate-cycle-postflight.sh` (~line 3104) | `test-orchestrate-cycle-postflight.sh` |
| `pending_ask_user` accumulation | `orchestrate-cycle-postflight.sh` (~line 3107-3113) | `test-orchestrate-cycle-postflight.sh` |
| Infra-failure charge against `max_infra_failures` (both QUOTA_EXHAUSTED and generic-transport-error sites) | `orchestrate-cycle-postflight.sh` (~lines 1164-1185, 1412-1428) | `test-orchestrate-cycle-postflight.sh` |
| Stall/strand jq routing to `pending_stall_reprompt[]`/`stall_ledger` or `failed_tasks` | `orchestrate-cycle-postflight.sh` (~lines 3134-3144) | `test-orchestrate-cycle-postflight.sh`, `test-stall-reprompt-wiring.sh` |
| Reap-before-launch block (Move 2) | `orchestrate-dispatch-watchdog.sh reap-before-launch` subcommand | `test-orchestrate-dispatch-watchdog.sh` |
| Move 4 reap prose (inner-pid then group-signal, best-effort) | `orchestrate-dispatch-watchdog.sh reap` subcommand | `test-orchestrate-dispatch-watchdog.sh` |
| `forward_progress_violated` (item 2) | `orchestrate-conclusion-finalize.sh` | `test-orchestrate-conclusion-finalize.sh` |
| Three-branch `exit_status` precedence (item 3, the fidelity-hazard closure) | `orchestrate-conclusion-finalize.sh` | `test-orchestrate-conclusion-finalize.sh` (Branches 1-4 plus negative controls) |
| `.return-meta-multi-${session_id}.json` write (item 6) | `orchestrate-conclusion-finalize.sh` | `test-orchestrate-conclusion-finalize.sh` |
| Non-blocking `specs/` residue check (item 7) | `orchestrate-conclusion-finalize.sh` | `test-orchestrate-conclusion-finalize.sh` |
| Session-registry release (item 8) | `orchestrate-conclusion-finalize.sh` | `test-orchestrate-conclusion-finalize.sh` |
| `task-lock.sh queue-finish` (archive, never `rm -f`) | `orchestrate-conclusion-finalize.sh` | `test-orchestrate-conclusion-finalize.sh` |
| `completed_tasks`-only `.dispatch/` removal (item 9) | `orchestrate-conclusion-finalize.sh` | `test-orchestrate-conclusion-finalize.sh` |

## Verification

- Build: N/A (bash/markdown/JSON only)
- Tests:
  - `test-orchestrate-conclusion-finalize.sh`: 26 passed, 0 failed.
  - `sync-manifest-scripts.sh --check`: CHECK PASSED, 0 missing, 0 absent.
  - `lint-postflight-boundary.sh SKILL.md`: 0 violations.
  - `verify-deploy.sh --only-gate 27,29,30,33`: PASS, 4 checks, 0 failures.
  - `test-lint-unit-integration-boundary.sh` live-corpus baseline: exactly 3 violations, unchanged
    (pre-existing, none of them this task's new suite).
  - `deploy-headless.sh`: landed_verify_red both passes, but the only failing check both times is
    the pre-existing, out-of-scope eager-load total (75,642 B vs. 75,600 B baseline) — explicitly
    not this plan's to fix. First pass additionally caught a real SC2034 shellcheck finding
    (fixed; see Plan Deviations); re-deployed clean of it.
  - `verify-deploy.sh --only-gate 20` (per-check read): `commands/orchestrate.md` and
    `skills/skill-orchestrate/SKILL.md` both PASS at their (lowered, for SKILL.md) ceilings; the
    eager-load check fails baseline-unchanged, as above.
  - `verify-deploy.sh --only-gate 3,5,9,13`: PASS, 6 checks, 0 failures — absolute discharge of
    the deployed-vs-source drift-gate deferrals Phases 1-3 stated.
  - `orchestrate-cycle-plan.sh --dry-run`: exit 0, admission report produced, confirmed
    no-mutation via an unchanged `git status --porcelain` file count before/after.
  - Phase 3's `verify-touched.sh` scoped batch-gate-deferral run (67-suite SELECT): 64 passed, 3
    failed (1 expected baseline, 2 non-blocking — a concurrent-load TIMEOUT in
    `test-gate-cache-equivalence.sh` with every printed sub-case already PASSED, and the expected
    pre-redeploy drift in `test-verify-deploy-context-budget.sh`, both recorded via
    `issue-record.sh`). The 102-suite OWED fallback sweep: 102 passed, 0 failed.
- Files verified: Yes

## Impacts

- `SKILL.md` shrank from 28,716 B to 25,172 B (3,544 B reclaimed), and its `ceiling_bytes` moved
  from 31,500 B to 25,500 B, locking the saving in against future regrowth.
- The lead no longer hand-transcribes and runs ~4-5 KB of Move 3 bash, ~2.2 KB of watchdog
  launch/reap prose, or ~1.5 KB of Move 4 finalization bash from prose; each is now one tested
  script call.
- The Move 4 `exit_status` fidelity hazard (an inline block whose comment handed the lead an
  unfinished three-branch precedence) is closed: `orchestrate-conclusion-finalize.sh` implements
  the complete precedence as its one fixed, tested implementation.

## Follow-ups

- None required by this task. The Move 1 flag-splicing extraction (task description part D) was
  evaluated by research and descoped as not worth the interface change — see Plan Deviations; a
  future task could revisit it if the interface-change cost is reassessed.
- Record 769 (`orchestrator-context-budget.json` + `__WHOLE_TREE__`, `not_started`) and record
  794 (`SKILL.md`/`orchestrate-cycle-plan.sh`, `not_started`) both declare file-scope overlap
  with this task but were not dispatched concurrently; no action needed, but a future dispatch on
  either should re-read this task's own landed state before editing the same files.

## References

- Plan: `specs/796_extract_skill_orchestrate_bookkeeping_to_scripts/plans/01_extract-bookkeeping-to-scripts.md`
- Research: `specs/796_extract_skill_orchestrate_bookkeeping_to_scripts/reports/01_extraction-homes-and-ordering.md`
- Progress: `specs/796_extract_skill_orchestrate_bookkeeping_to_scripts/progress/phase-{1,2,3,4}-progress.json`
- Prior art: `specs/archive/316_trim_skill_orchestrate_under_gate20_ceiling/`,
  `specs/archive/289_clear_orchestrator_context_budget_gate/`,
  `specs/archive/147_build_orchestrate_cycle_plan/`

# Implementation Summary: Task #609

- **Task**: 609 - Stop a pending user question from charging its own task into failed_tasks and killing its dependents
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T16:38:00Z
- **Completed**: 2026-11-30T18:53:00Z
- **Effort**: ~3.5 hours
- **Dependencies**: 534, 543, 547, 577 (all resolved out of `active_projects`)
- **Artifacts**: plans/01_ask-user-charge-remaining-hardening.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The `failed_tasks` charge-site defect itself was already closed in the source store before this
dispatch began (confirmed, not assumed, in Phase 1). This implementation closed the remaining
hardening the task record exists for: a regression test proving a dependent is not declared
unreachable while its predecessor's user question is pending, a new script that retracts the
`[BLOCKED]` phase marker an escalating dispatch leaves behind once the question is answered, and
the documented rule for both the complement case and the retraction mechanism.

## What Changed

- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — appended Group 45
  (3 cases, 10 assertions) proving a `blocked`-but-not-charged predecessor is classified as live
  by batch membership, never as `has_failed_pred`; a negative control proving the assertion
  discriminates; and a variant proving a `pending_ask_user[]` entry changes nothing.
- `agent-system/extensions/core/scripts/orchestrate-retract-blocked-phase.sh` — new. Retracts
  every `[BLOCKED]` phase heading in a task's current plan to `[NOT STARTED]`, delegating the
  actual write to `update-phase-status.sh`. Resolution/dispatch only, no heading write of its own.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-retract-blocked-phase.sh` — new,
  6 cases / 17 assertions: one/no/two `[BLOCKED]` headings, an unresolvable task, `--dry-run`, and
  a static wiring assertion over the real `SKILL.md` (negative-control verified).
- `agent-system/extensions/core/manifest.json` — `provides.scripts` regenerated via
  `sync-manifest-scripts.sh --write` to declare both new scripts.
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — Move 4's batched
  `AskUserQuestion` relay now calls the retraction script after
  `orchestrate-record-decision.sh` succeeds and before `pending_ask_user` is cleared (non-fatal
  on a non-zero exit); Move 3's bookkeeping comment cross-references it.
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — states the
  complement rule (a `blocked`-but-not-charged predecessor is live, not a propagation cause) and
  the phase-marker retraction rule (D1/D2) in the "What may be charged to `failed_tasks`, and by
  whom" section; reconciled an unqualified sentence that read as though any `blocked` predecessor
  propagates.
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — unplanned: the
  SKILL.md edit tripped Gate 20's per-file byte ceiling (45 B of headroom pre-edit); after
  trimming to this file's established pointer-dense floor, a dated ceiling move (29000 B) was
  recorded in the derivation ledger.
- Deployed `.claude/` tree regenerated via `deploy-headless.sh` (`RESULT=landed_verify_clean`).

## Decisions

- **D1** — Answering a blocking question retracts the `[BLOCKED]` phase marker to `[NOT STARTED]`.
  Taken at plan time rather than escalated: `phase_is_enterable()` excludes `[BLOCKED]`, so a task
  correctly un-charged and re-dispatched would otherwise have no enterable phase.
- **D2** — The retraction is a new single-purpose script called from Move 4, not an extension of
  `orchestrate-record-decision.sh`'s single-responsibility contract and not inline `SKILL.md`
  shell. It delegates the actual write to the existing sanctioned writer, `update-phase-status.sh`.
- **D3** — Acceptance's "fails on today's code" bar is carried by the phase-marker retraction
  suite (genuinely red before this work existed), not the dependent-propagation group (already
  correct, confirmed by Phase 1's re-derivation; the group is a confirming regression lock).

## Plan Deviations

- **Phase 4**: unplanned edit to `orchestrator-context-budget.json` — the SKILL.md addition
  tripped Gate 20's per-file ceiling; fixed via trim-then-dated-ceiling-move, with `file_scope`
  widened via the sanctioned `--file-scope-add` call before committing.
- **Phase 5**: the plan's own literal verification text names a bare
  `verify-deploy.sh --gate8-touched ...` invocation; running it as written acquired the
  batch-wide `specs/.gate-lock` and began the full, un-narrowed gate battery (slow gate 31) —
  exactly what this dispatch's own Batch Gate Deferral section forbids per-phase under a
  multi-task batch. Caught mid-run, killed, and the lock released properly via
  `task-lock.sh gate-release <token>`; re-ran via the sanctioned `--only-gate 8` narrowing
  instead, then via `run-all.sh`'s own named roster directly to get past a transient load spike.

## Verification

- Build: N/A (meta task)
- Tests: `test-orchestrate-cycle-plan.sh` 551 passed / 0 failed (baseline 541); discrimination
  (Case B) confirmed to fail when its seed is removed. `test-orchestrate-retract-blocked-phase.sh`
  17 passed / 0 failed; the wiring case confirmed to fail with the Move 4 edit reverted.
  `test-stall-reprompt-wiring.sh` and `test-askuserquestion-rehome.sh` both green (the former has
  a pre-existing, independently-reproduced SIGPIPE-under-`pipefail` flake unrelated to this work).
- Files verified: Yes — `orchestrate-retract-blocked-phase.sh` confirmed present and
  byte-identical in the deployed tree.
- `deploy-headless.sh`: `RESULT=landed_verify_clean`, 42/42 fast-gate checks.
- `sync-manifest-scripts.sh --check`: 0 missing / 0 absent. `check-extension-docs.sh --quiet`: no
  Rule Q finding for either new script.
- Scoped gate 8 (`verify-deploy.sh --only-gate 8 --gate8-touched ...` plus the gate's own named
  60-suite roster via `run-all.sh --only`): 60 passed, 0 failed.
- The complete, unnarrowed gate set is deferred to the once-per-invocation batch close, per this
  dispatch's Batch Gate Deferral section — never run independently by this task.

## Impacts

- A blocking `AskUserQuestion` no longer kills its own task or its dependents once answered: the
  charge-site exemption (already in place) stays correct, and the phase marker it leaves behind is
  now retracted automatically instead of requiring a manual `[NOT STARTED]` flip.
- `docs/architecture/orchestrate-state-machine.md` now states both halves of the rule explicitly,
  closing the gap between the charge-site fix and its documentation.

## Follow-ups

- Two environmental flakes were diagnosed and recorded (not fixed, out of this task's scope):
  `test-stall-reprompt-wiring.sh`'s pre-existing SIGPIPE-under-`pipefail` race in its
  `move3_region | grep -q` idiom, and `test-gate-cache-equivalence.sh` / the gate-8 battery's
  sensitivity to heavy concurrent multi-task load on this host.

## References

- `specs/609_pending_ask_user_charged_to_failed_tasks/plans/01_ask-user-charge-remaining-hardening.md`
- `specs/609_pending_ask_user_charged_to_failed_tasks/reports/01_ask-user-charge-remaining-gaps.md`
- `specs/609_pending_ask_user_charged_to_failed_tasks/issues.jsonl`

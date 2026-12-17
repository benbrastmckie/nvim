# Implementation Summary: Task #871

- **Task**: 871 - Never bill for an idle or ownerless rented machine: a standing sweep that fetches and destroys, and a cost limit that holds during a run
- **Status**: [COMPLETED]
- **Started**: 2026-12-16T17:46:00Z
- **Completed**: 2026-12-16T23:20:00Z
- **Effort**: ~15 hours (6 phases)
- **Dependencies**: 870 (landed)
- **Artifacts**: plans/01_standing-sweep-and-run-ceiling.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Built the two checks that did not exist before this task: a standing sweep (`solver-offload-sweep.sh`) that runs on a schedule and reconciles every open cloud-offload run record against the remote machine's own state, and an in-run cost ceiling enforced in code both by the driver during a run and by the sweep between runs. The destroying action ships off by default, switched on only by the owner editing `offload-policy.json`'s `sweep_destroy_enabled` field.

## What Changed

- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` — candidate exclusion in `runstate_list_open()`; `root_package`/`ceiling_usd_in_force` fields plus their setters
- `agent-system/extensions/solver/scripts/lib/solver-offload-policy-lib.sh` — `solver_offload_sweep_destroy_enabled()` reader, fail-closed in both directions
- `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json` — `sweep_destroy_enabled: false` field
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` — corrected the stale refusal message naming a nonexistent local-fallback arm
- `agent-system/extensions/solver/scripts/lib/solver-offload-notify-lib.sh` — new: `offload_notify()`, a fire-and-forget desktop-notification seam degrading to a log line when `notify-send` is absent
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — `--offload-ceiling` flag; `ceiling_usd_in_force`/`root_package` resolved and stamped at `preflight`; `inrun_ceiling_exceeded()` called from all three build-poll loops (and once, synchronously, from the dry-run synthetic path), always salvaging whatever is staged rather than discarding it
- `agent-system/extensions/solver/scripts/solver-offload-sweep.sh` — new: the standing sweep, four ruled states (build ended; over its ceiling; still building under its ceiling; address unknown or unreachable), gated on the owner's own policy switch, routing every destroy through `solver-offload-reap.sh`
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh` — `reap_one_run()` also gained its own candidate-record check, covering an explicit `reap <candidate_id>` target that bypasses the enumeration-side fix
- `agent-system/extensions/solver/scripts/install-solver-offload-sweep-timer.sh` — new: `--uninstall`/`--status`/`--help`, generating the `.service` from a template and copying the `.timer` verbatim; never enables or starts the timer itself
- `agent-system/extensions/solver/systemd/solver-offload-sweep.{timer,service}` — new: 15-minute `OnCalendar`, `Persistent=true`
- `agent-system/extensions/solver/manifest.json` — `provides.scripts` entries for every new file; new `provides.systemd` array (hand-authored)
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — new "The Standing Sweep" section: the fourth disposal owner, the four ruled states, cheap host resolution, the default-off switch, the timer commands, and the accepted no-laptop residual stated plainly
- `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md` — new "The In-Run Ceiling" subsection under the ladder; corrected a now-stale sentence claiming no code compares an estimate against `ceiling_usd`
- `agent-system/extensions/solver/README.md`, `agent-system/extensions/solver/index-entries.json` — registration descriptions amended for both touched domain notes
- Five new/extended test suites: `test-solver-offload-notify.sh` (new, 3 cases), `test-solver-offload-sweep.sh` (new, 13 cases), `test-solver-offload-sweep-timer.sh` (new, 14 cases), plus extensions to `test-solver-offload-runstate.sh`, `test-solver-offload-policy.sh`, `test-solver-offload-ledger.sh`, `test-solver-offload-dispose.sh` (S4 now covers the sweep as a fourth teardown site), `test-solver-offload-run-dryrun.sh` (5 new ceiling cases)

## Decisions

- The owner's own, prior decision to accept the no-laptop gap (recorded in `.decisions.json`) is honored throughout: no remote self-destroy/deadman mechanism and no deletion-capable Hetzner token on a rented machine appear anywhere in this work.
- The sweep and the driver's in-run check each compute the ceiling independently (no shared function, since they run in separate processes), reading the same `ceiling_usd_in_force`/policy fallback.
- The sweep routes every destroy through `solver-offload-reap.sh` as a subprocess rather than calling `dispose_owned_by_label` itself — a stronger form of "one disposal authority" than the other three teardown sites, since the sweep holds no copy of the dispatch logic that decides when to destroy.
- The installer never calls `systemctl --user enable`/`start`; it writes the unit files and reloads the daemon, printing the enable command as the owner's own next step — consistent with the destroying action's own default-off posture.

## Plan Deviations

- **Task 3** (driver-side ceiling): the in-run ceiling check was also added to the `--dry-run` synthetic build path (synchronously, once, rather than inside a poll loop) so it is exercisable through the existing hermetic dry-run test harness, in addition to the three real poll loops the plan named.
- **Task 4** (Phase 6, re-discovered against the plan's own Testing & Validation checklist): `reap_one_run()` gained its own candidate-record check. Phase 1's `runstate_list_open()` fix alone did not cover an explicit `reap <candidate_id>` target, which bypasses enumeration entirely by calling `reap_one_run()` directly.
- **Task 1** (Phase 6): a genuinely new dead-command-recommendation lint finding, caused by this task's own Phase 3 prose ("the /orchestrate-level flag"), was reworded to "the --offload-ceiling flag /orchestrate itself accepts".

## Verification

- Build: N/A (bash scripts, no compiled build)
- Tests: Passed — every phase's narrowed suite set green; full redeploy verification green for the two gates every phase deferred (Gate 5: manifest-driven category parity; Gate 13: whole-tree orphan detection), in both this repository and the consumer (`sapience-hackathon`)
- Files verified: Yes

## Impacts

- A rented cloud-offload machine whose build has ended, or that has run over its ceiling, is now fetched and destroyed automatically once the owner enables `sweep_destroy_enabled` and installs the systemd timer — closing the exact gap the motivating incident (a run that billed for over five hours after its build ended, crossing its ceiling unnoticed) exposed.
- Until the owner takes those two explicit steps, nothing about this work changes runtime behavior: the new record fields are additive and null-initialized, the policy field defaults to `false`, the sweep script is inert until its timer is installed, and the timer is installed only by an explicit manual invocation this work never performs.

## Follow-ups

- **The destroying action is still off.** To enable it: set `"sweep_destroy_enabled": true` in `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json`, redeploy, then install and enable the timer: `bash .claude/scripts/install-solver-offload-sweep-timer.sh` followed by `systemctl --user enable --now solver-offload-sweep.timer`.
- A pre-existing, unrelated `lint-hook-registration-paths.sh` finding (the solver local-solve guard's deliberate two-matcher registration, predating this task) remains outstanding — out of this task's scope; recorded in `issues.jsonl`.
- No real-machine confirmation of the sweep's destroy path was performed (by design — every test runs under a stub provider and the dry-run remote seam, per the plan's own non-goals).

## References

- `specs/871_offload_no_unattended_billing/plans/01_standing-sweep-and-run-ceiling.md`
- `specs/871_offload_no_unattended_billing/reports/01_standing-sweep-and-run-ceiling.md`
- `specs/871_offload_no_unattended_billing/.decisions.json`
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` ("The Standing Sweep")
- `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md` ("The In-Run Ceiling")

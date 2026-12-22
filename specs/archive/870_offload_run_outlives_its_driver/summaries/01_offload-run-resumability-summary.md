# Implementation Summary: Task #870

- **Task**: 870 - Let a rented run survive the death of the session driving it: stage per batch, attach, and fetch before destroying
- **Status**: [COMPLETED]
- **Started**: 2026-12-16T22:43:00Z
- **Completed**: 2026-12-17T04:15:00Z
- **Effort**: ~5.5 hours
- **Dependencies**: Task 860 (landed)
- **Artifacts**: plans/01_offload-run-resumability.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Six changes make a rented offload run resumable by a process other than the one that started it,
all landed in the solver extension's source store and redeployed to both this repository and the
consuming repository: per-batch staging (so an interrupted batched run has already banked
whatever built), `--attach <run_id>` (a second process taking over an abandoned run's existing
stage machine), `solver-offload-reap.sh --fetch <run_id> --package <root_pkg>` (bringing home
staged content before destroying an orphan), a deadline expiry that salvages instead of
discarding, a bounded destroy retry in the disposal authority, and two new run-record fields
(`host_ip`, `build_dispatched_at`). All seven plan phases closed; the seventh carries a full
Reasoned Exclusions record for the real-machine confirmation, which four genuine rental attempts
could not reach due to a pre-existing, out-of-scope environmental gap in the consuming
repository's warm snapshot.

## What Changed

- `agent-system/extensions/solver/scripts/lib/solver-offload-dispose-lib.sh` — bounded
  consecutive-failure retry (`SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS`/`..._SLEEP_SECONDS`) around
  the single `provider_destroy` call; new `[RETRY]` message line.
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` — two new nullable
  run-record fields (`host_ip`, `build_dispatched_at`) and their setters
  (`runstate_record_host_ip`, `runstate_mark_build_dispatched`); a new `runstate_set_owner`
  setter for `--attach`'s disposal-owner handoff.
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — the two new setters called at
  provision/resume/build-dispatch; per-batch `lake cache stage` folded into a running manifest
  with per-batch guard re-stamp (pre-predicate batches stay unstaged, preserving the first-batch
  spend gate's own guarantee); `--attach <run_id>` as a pre-step-loop short-circuit (three-rung
  host resolution, sentinel resolved from `offload-predicate.log`'s own presence, disposal-owner
  handoff); a deadline expiry now salvages (falls through to stage/return/unstage/verify) instead
  of breaking, distinguished from a genuine non-zero remote exit via a new `BUILD_DEADLINE_EXPIRED`
  flag; `_remote_exec`/`_remote_copy_to`/`_remote_copy_from` extracted out to a shared library.
- `agent-system/extensions/solver/scripts/lib/solver-offload-remote-lib.sh` (new) — the three
  extracted remote-seam functions, shared by the run script and the reaper's `--fetch` mode.
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh` — `--fetch <run_id> --package
  <root_pkg>` mode: three-rung host resolution, explicit remote-guard/transfer/local-marker/
  unstage ordering, destroy-nothing-on-failure, best-effort evidence fetch; refuses combined with
  `--all`.
- `agent-system/extensions/solver/scripts/lib/solver-offload-guard-lib.sh` — header note recording
  that `guard_check_staging_dir`'s ownership derivation needs no logic change for a partly-filled
  directory.
- `agent-system/extensions/solver/manifest.json` — registers the new remote-seam library.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — new
  takeover-procedure, per-batch-staging, and destroy-retry-bound subsections; a cross-reference in
  the Lifetime and Disposal-Owner Specification confirming `--attach` is a second disposal owner,
  not an escape.
- `agent-system/extensions/solver/README.md`, `index-entries.json` — registration descriptions
  amended and reviewed; derived line count reconciled.
- Six test files updated or extended (`test-solver-offload-dispose.sh`,
  `test-solver-offload-runstate.sh`, `test-solver-offload-guard.sh`,
  `test-solver-offload-run-dryrun.sh`) with new cases for every WORK item, plus two
  shellcheck-driven fixes surfaced by the final redeploy's own fast-gate battery.
- Both repositories redeployed (`deploy-headless.sh`); `.claude-extensions.json` regenerated.

## Decisions

- A deadline expiry salvages, then destroys — it never leaves the machine up; the takeover case
  is served separately by `--attach`.
- `--attach` is a short-circuit before the main step loop, never a tenth step and never a
  `phase_reached` resume.
- The three `_remote_*` seam functions move into a shared library rather than being duplicated
  into the reaper.
- `lake cache stage` is always invoked against the same, growing `outputs.jsonl` manifest the
  final reconciliation stage already uses, never a per-batch-numbered manifest name, since `lake
  cache stage` always deposits its manifest at that fixed filename.
- Batches destined for a pre-first-batch-predicate segment stay unstaged (a BARE piece, never the
  staged variant), preserving the predicate gate's own "nothing staged on refusal" guarantee.
- `--fetch` requires an explicit `--package <root_pkg>` argument: the run record persists no
  package name, only the Lake target name, which is not always the same thing.
- `build_dispatched_at` rather than a locally-tracked build-completion state, matching the one
  instant a timestamp can honestly answer.

## Plan Deviations

- **Phase 2**: setter return-code corrected from `0` to `1` on a missing record, to actually
  match `runstate_record_resource`'s own posture as required.
- **Phase 3**: rejected staging against a per-batch-numbered manifest file in favor of folding
  each batch into one running manifest, and rejected unconditional per-batch staging in favor of
  a BARE/STAGED variant split that preserves the first-batch spend gate's guarantee — see the
  plan's own Phase 3 task annotations for the full reasoning.
- **Phase 4**: rejected inferring `--fetch`'s root package from `.target`/`.targets` in favor of
  a required, explicit `--package` argument.
- **Phase 5**: split the extended deadline-expiry dry-run case into three independent,
  self-contained extractions rather than one combined extraction, after the combined form broke
  if/fi balance; documented a known limitation for a split-dispatch run whose driver died before
  ever dispatching the predicate check (attach resolves the correct sentinel for every dispatch
  already issued, but does not re-drive one that was never issued).
- **Phase 7**: the real-machine confirmation of both takeover entrances is excluded (see
  `[COMPLETED WITH EXCLUSIONS]` record in the plan's own Phase 7 section) — blocked by a
  pre-existing, out-of-scope environmental gap in the consuming repository's warm snapshot
  (stale dependency cache leading to a missing cvc5 binary, which the repository's own
  `check-pins.sh` refuses on, before any stage call). Four real rental attempts were made ($1.7724
  total spend), each destroying correctly with no leaked resource, independently evidencing this
  task's own disposal/retry correctness under real failure even though the takeover path itself
  could not be reached.

## Verification

- Build: N/A (bash/markdown source-store task)
- Tests: Passed — every phase's own tier-justification suite set green (Phase 1: 3 suites; Phase
  2: 14; Phase 3: 9; Phase 4: 10 direct + manifest-sync; Phase 5: 8); gates 3, 5, 13 discharged
  clean after the final redeploy; both repositories' own deploy verification landed clean.
- Files verified: Yes

## Impacts

- An offload run's driver dying mid-build no longer strands a rented machine for hours: a later
  process can take over (`--attach`) or at minimum recover what finished and destroy
  (`solver-offload-reap.sh --fetch`), and a deadline expiry salvages rather than discards.
- A single transient destroy failure (the measured DNS-lookup case) no longer loses a machine.
- The real-machine confirmation step remains genuinely open for a follow-up once the consuming
  repository's own warm snapshot is rebuilt or its staleness is otherwise resolved.

## Follow-ups

- Rebuild (or diagnose) the consuming repository's warm snapshot (`469253918`) so Lake reuses its
  dependency cache instead of re-materializing every dependency from scratch on each boot, and the
  cvc5 native binary `scripts/check-pins.sh` requires is actually present — this unblocks the
  real-machine confirmation this task could not complete.
- Once that snapshot is fixed, confirm both takeover entrances (`--attach`, `--fetch`) on a real
  machine with the driver killed on purpose, per this task's own original DONE WHEN.
- A standing orphan sweep remains deliberate follow-up work (out of this task's scope); Phases 1
  and 2 supply two of its prerequisites.

## References

- `specs/870_offload_run_outlives_its_driver/reports/01_offload-run-resumability.md`
- `specs/870_offload_run_outlives_its_driver/plans/01_offload-run-resumability.md`
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`

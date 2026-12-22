# Implementation Summary: Task #860

- **Task**: 860 - Make the confirm-before-paying gate on a rented solve mechanical
- **Status**: [COMPLETED]
- **Started**: 2026-12-16T18:15:00Z
- **Completed**: 2026-12-16T20:25:00Z
- **Effort**: ~2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_first-batch-spend-gate.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Implemented a caller-declared first-batch success predicate for the solver extension's cloud
offload transport (`solver-offload-run.sh`), so the confirm-before-paying step on a rented solve
is mechanical rather than dependent on a plan author remembering to write it into phase prose.
All four phases of the plan landed: the durable refusal outcome record, the gate itself inside
the transport's batch dispatch, the documentation with its honest limit statement, and a
whole-tree redeploy.

## What Changed

- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` — added
  `runstate_record_predicate_refusal`, an additive-only recorder writing `predicate_refused` and
  `predicate_refusal: {cmd, batch, at}` onto a run's own record.
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` — added a `PREDICATE-REFUSED`
  flag to `cmd_view()`'s non-`CANDIDATE` arm, composing with `STALE`/`COST-UNKNOWN`/`NO-RESOURCE`
  rather than replacing any of them.
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — added `--first-batch-predicate
  CMD` and `--predicate-after-batch N` (default 1) with their parse-time refusal contract; split
  the batch branch's single remote dispatch into two when a predicate is declared (first: exports,
  `cd`, the one failed-modules-file truncation, the controls-regeneration clause, and batches
  `1..N`'s segment; second: exports, `cd`, the remaining batches' segment, the merge segment, the
  pin gate, and the single `lake cache stage`), each polled on its own sentinel; evaluates the
  predicate between the two dispatches through the same `_remote_exec` seam and the same
  bounded-poll/deadline idiom the build sentinel itself uses (never a bare synchronous call); on
  refusal, destroys the machine immediately through the existing `EXIT`-trap-routed disposal path
  and stages nothing. The absent-flag path is byte-identical to pre-change behavior.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh`,
  `test-solver-offload-ledger.sh`, `test-solver-offload-run-dryrun.sh` — new cases covering the
  recorder, the ledger flag's composition and absence, the two parse-time refusal contracts, a
  passing predicate's two-command/one-truncation/one-stage/N-marker shape, a failing predicate's
  single-command/no-staging/non-zero-exit shape, and the absent-flag byte-identity guarantee
  against this task's own pre-change captures.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — new
  "The first-batch spend gate" subsection documenting the two flags, the caller-declared (never
  inferred) predicate, the split-dispatch evaluation point, the machine and staging dispositions
  with their reasons, the declaration-surface choice, and an explicit limit statement: the gate
  catches a uniformly-broken target the first batch reveals, never a later-only failure or an
  unrepresentative first batch. Added a review note to the existing Lifetime and
  Disposal-Owner Specification section confirming it still holds unchanged.
- `agent-system/extensions/solver/index-entries.json` — amended the `cloud-offload.md` entry's
  `summary` to name the spend gate; regenerated `line_count` (1089 -> 1145).
- `agent-system/extensions/solver/README.md` — amended the `cloud-offload.md` Context Tree row's
  `Registration description` and `Review conclusion` cells; reviewed (no change needed) the
  `solver-offload-run.sh` and `solver-offload-ledger.sh` purpose lines in the Cloud Offload
  Scripts table, since neither names a specific flag or step count this task's phases altered.

## Decisions

- **Declaration surface**: a run-invocation CLI argument (`--first-batch-predicate`, following
  `--batch-list`'s run-scoped precedent), not an `offload-policy.json` field and not a
  per-target field — a success predicate has no sensible repository-wide standing default,
  unlike the `ceiling_usd` standing-policy-plus-override shape `offload-authorization.md`
  documents for the cost ceiling.
- **Machine disposition on refusal**: destroy immediately through the existing disposal
  authority. Billing is whole hours with no partial-hour refund; the first hour is bought the
  instant the machine is created, so an immediate destroy costs nothing beyond what the predicate
  batch already cost, while holding idle risks a second full hour for a target already judged
  broken.
- **Staging disposition on refusal**: stage nothing, deliberately unlike the already-landed
  keep-going batch behavior (absent for a failed module there; present-but-possibly-wrong here —
  the measured incident motivating this gate was exactly a tactic sequence that built while
  silently discarding the satisfiable model it was supposed to report).
- **Outcome recording**: an additive run-record field plus one ledger `view` flag, with
  `cost_basis` left untouched (a predicate-refused run still rented a real machine and is still
  billed `billed-hours`).

## Plan Deviations

- None (implementation followed plan)

## Verification

- Build: N/A (bash scripts)
- Tests: Passed — Phase 1: 2 suites (runstate, ledger) green, 54+32 cases; Phase 2: 8-suite
  narrowed battery green including the 99-case dry-run suite; Phase 3: 30-suite narrowed battery,
  29 passed / 1 expected-failed (0 NEW); Phase 4: 41-suite union over all nine touched paths, 40
  passed / 1 expected-failed (0 NEW) — same pre-existing `test-gate-cache-equivalence.sh`
  baseline carried from Phase 3. `generate-context-line-counts.sh --check`: 621/621 exact.
  `deploy-headless.sh`: `RESULT=landed_verify_clean`.
- Files verified: Yes

## Impacts

- A run of `solver-offload-run.sh --batch-list FILE --first-batch-predicate CMD` now stops before
  provisioning further billed hours when `CMD` is unmet on the declared first batch, with the
  stop recorded in the ledger as `PREDICATE-REFUSED` — a distinct outcome from both a completed
  run and a transport failure.
- A run that declares no predicate is unaffected: confirmed byte-identical via this task's own
  dry-run test cases against captures taken before this change.

## Follow-ups

- None

## References

- specs/860_offload_first_batch_spend_gate/plans/01_first-batch-spend-gate.md
- specs/860_offload_first_batch_spend_gate/reports/01_first-batch-spend-gate.md
- agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md

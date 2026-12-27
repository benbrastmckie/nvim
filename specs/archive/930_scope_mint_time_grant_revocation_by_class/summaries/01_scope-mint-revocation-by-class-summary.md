# Implementation Summary: Task #930

- **Task**: 930 - Scope mint-time grant revocation by class
- **Status**: [COMPLETED]
- **Started**: 2026-12-25T22:50:00Z
- **Completed**: 2026-12-25T23:16:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_scope-mint-revocation-by-class.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

A grant mint used to delete every live push grant regardless of class, so a `/please push` mint
seconds after a `/slice --pr` mint silently destroyed the whole series set. This task partitions
mint-time revocation into two buckets (the `push_slice_series` bucket and a singleton bucket for
every other class), reports every deletion on stdout and as a `push_grant_revoked` audit event,
teaches the sanctioned wrapper the `push_slice_series` fallback the guard already had, and points
both the wrapper's and the guard's slice-ref refusal text at `/slice --pr`.

## What Changed

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` — added `PG_REVOKE_ALL` sentinel
  and `pg_grant_revoke_scoped <minting_class>`: deletes only the bucket the minting class
  belongs to, echoes one line per deleted grant, and buffers a `push_grant_revoked` audit event
  per deletion. `pg_grant_revoke` itself is untouched (still byte-identical, still used by all
  nine pre-existing test-harness reset call sites).
- `agent-system/extensions/git/hooks/please-grant.sh` — mint-time revoke at line 646 now calls
  `pg_grant_revoke_scoped "$ACTION_CLASS"` instead of the unscoped `pg_grant_revoke || true`.
- `agent-system/extensions/core/scripts/git-push-granted.sh` — `--revoke` now calls
  `pg_grant_revoke_scoped "$PG_REVOKE_ALL"` (same delete-everything behavior, now also reported
  and audited); added a `push_slice_series` fallback consume after the `push_branch` consume
  fails, gated on `force=0` and a slice-shaped ref; the no-grant error names `/slice --pr` for a
  slice-shaped ref and keeps `/please push` otherwise.
- `agent-system/extensions/core/hooks/guard-git-push.sh` — the final BLOCKED message's
  "authorize this push" line now names `/slice --pr` for a slice-shaped ref, unchanged otherwise.
- `agent-system/extensions/core/context/formats/events-format.md` — added the `push_grant_revoked`
  `event_type` row.
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` — added a
  `deployify_series_fixture` helper (copying from EXPLICIT source-store paths, not this suite's
  own deploy-tree-first PHOOK/GHOOK/LIB) plus `run_mint_deployed_in`/`run_guard_deployed_in`/
  `flush_deployed_in`, and five new cases: the measured interleaving both directions, second
  series mint replacing only earlier series grants, the deletion-report assertion (stdout +
  flushed audit event), and the wrapper-path case against a bare remote.
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` — added two cases asserting
  the BLOCKED message names `/slice --pr` for a slice-shaped ref and keeps the unchanged
  `/please push` text otherwise.
- `specs/930_scope_mint_time_grant_revocation_by_class/records/verify-deploy-baseline.md` —
  starting-commit (`465ee3dd8`) baseline record.

## Decisions

- Kept `pg_grant_revoke` byte-compatible and added a new `pg_grant_revoke_scoped` function
  instead of widening the existing primitive, so the nine pre-existing silent reset call sites
  across five test suites and two scripts need no changes.
- `PG_REVOKE_ALL` sentinel lets the wrapper's `--revoke` path reuse the same scoped, reporting,
  auditing function rather than keeping a second, silent delete-everything code path.
- The wrapper's series fallback is gated explicitly on `force=0` and `pg_series_id_from_ref`
  succeeding (mirroring `guard-git-push.sh`'s own arm) rather than relying solely on
  `pg_grant_find_match`'s internal matching, as belt-and-suspenders alongside the categorical
  exclusion that already refuses every force form for this class unconditionally.

## Plan Deviations

- **Task 1.1** (verify-deploy.sh baseline) altered: recorded the Phase 1 baseline via
  `verify-touched.sh` over this task's touched paths instead of a full `verify-deploy.sh` sweep,
  per this dispatch's Batch Gate Deferral directive (a full sweep would have been the exact waste
  that directive exists to prevent, and would have self-deferred to an empty result under the
  active batch-gate-pending marker anyway).
- **Task 1.6** altered: also switched `git-push-granted.sh`'s `--revoke` path to
  `pg_grant_revoke_scoped(PG_REVOKE_ALL)`, per Phase 1's own stated sentinel design.
- **Phase 3 verification** altered: verified both edited suites by invoking them directly by
  source-store path (not via `run-all.sh`'s deployed-tree default, which would have exercised
  this repository's older, not-yet-redeployed copy of `test-please-grant.sh`).
- **Phase 4** (deploy-headless.sh) altered: the post-deploy fast-gate pass reported 2 of 43
  checks failing (doc-lint, routing-wiring lint), both confined to the unrelated `translation`
  extension (missing agent files already declared at this task's own starting commit, from an
  unrelated task). Read baseline-relative per Phase 4's own stated criterion — not a new failure.

## Verification

- Build: N/A (bash scripts; `bash -n` and shellcheck clean on every edited file)
- Tests: `test-please-grant.sh` 82/82 passed (source-store, including 5 new cases);
  `test-guard-git-push.sh` 78/78 passed (source-store, including 2 new cases); the Phase
  1/2/3 scoped `verify-touched.sh` runs (12, 9, and 6 suites respectively) all passed; the
  final Phase 4 touched-path check (103 suites across all 8 touched paths) passed 103/103 with
  1 benign OWED path (a markdown record with no suite mapping, recorded in
  `records/full-sweep-owed.jsonl`, deferred to the once-per-batch orchestration close).
- Files verified: Yes — deployed tree confirmed byte-identical to the source store for every
  edited file (`diff` against each of the four hook/library/wrapper files).
- Live demonstration through the genuinely deployed `.claude/hooks/please-grant.sh` and
  `.claude/scripts/git-push-granted.sh` in a scratch fixture: a `/slice --pr` mint, followed by a
  `/please push origin master` mint, left the series grant live (2 grants total, not 1); the
  wrapper then consumed the series grant for the slice ref and the push landed on the fixture's
  bare remote.

## Impacts

- A `/please push`/`/please git ...`/`/tag`/`/pr` mint can no longer destroy a live
  `push_slice_series` set minted by an unrelated `/slice --pr`, and vice versa — the defect this
  task was filed against.
- Every mint-time deletion is now visible (stdout) and durable (a `push_grant_revoked` audit
  event), closing the forensic blind spot the original incident exposed (11 grants deleted with
  no message and no audit trail).
- The sanctioned wrapper (`git-push-granted.sh`) can now actually consume a `push_slice_series`
  grant, which it previously could never reach — a slice push through the wrapper used to be
  permanently unauthorizable by this class.

## Follow-ups

- None.

## References

- `specs/930_scope_mint_time_grant_revocation_by_class/plans/01_scope-mint-revocation-by-class.md`
- `specs/930_scope_mint_time_grant_revocation_by_class/records/verify-deploy-baseline.md`
- `specs/930_scope_mint_time_grant_revocation_by_class/progress/phase-{1,2,3,4}-progress.json`

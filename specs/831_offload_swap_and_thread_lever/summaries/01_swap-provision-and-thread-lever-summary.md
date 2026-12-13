# Implementation Summary: Task #831

- **Task**: 831 - Offload transport: provision swap and land the LEAN_NUM_THREADS lever
- **Status**: [COMPLETED]
- **Started**: 2026-12-12T22:48:14Z
- **Completed**: 2026-12-13T03:55:00Z
- **Effort**: ~5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_swap-provision-and-thread-lever.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

A provisioned offload machine shipped with no swap, so a module whose elaboration demand
exceeded physical RAM died at `exit code 137` remotely while completing locally by paging. All
four plan phases are complete: idempotent swap provisioning plus a post-create assertion in
`solver-offload-run.sh`'s `provision` step, a `--lean-num-threads` passthrough the transport did
not previously carry, an honest remote-memory-profile account in `cloud-offload.md`, and a
redeploy of the `.claude/**` tree from the source store.

## What Changed

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — idempotent 32 GiB swap
  provisioning with a post-create assertion in the `provision` step's real-mode branch, gated
  behind an explicit `DRY_RUN` check (announce-only under dry-run, never routing
  fallocate/mkswap/swapon through `_remote_exec` unconditionally); `--lean-num-threads N` /
  `SOLVER_OFFLOAD_LEAN_NUM_THREADS` flag with parse-time refusal on non-digit/zero, exporting
  `LEAN_NUM_THREADS` at the head of both `BUILD_CMD` construction sites when set, no export when
  unset.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` — six new
  cases (21)-(26): the swap dry-run branch creates nothing locally; the real branch's assembled
  commands carry the idempotency check, the creation chain, and a separate post-create assertion
  (verified via the extracted-logic technique already used for the deadline-poll case); an
  injected assertion failure fails the run; `--lean-num-threads` absent/present/invalid.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — new
  `## Remote Memory Profile` section (swap figure and derivation, the provision-and-assert
  decision, the thread lever's bounded framing with the carried-not-re-measured Lake-concurrency
  caveat named explicitly) and a new "Batch mode" paragraph under `## The Run Script`.
  `line_count` regenerated (923 → 973).
- `agent-system/extensions/solver/index-entries.json` and
  `agent-system/extensions/solver/README.md` — registration descriptions updated to name the two
  new subjects (remote memory profile, batch mode).
- `.claude-extensions.json` — redeploy side effect (Phase 4's `__WHOLE_TREE__` regeneration).

## Decisions

- Swap is provisioned unconditionally and idempotently, then asserted in the same `provision`
  step, rather than made a `solver-offload-preflight.sh` precondition — preflight runs before
  any machine exists and cannot assert this run's own swap state.
- 32 GiB sized from the measured shortfall (a module's true demand exceeding 43.7 GiB against a
  61 GiB-usable, swapless shape), confirmed to fit within the default shape's own local disk via
  a read-only provider describe, with the figure's derivation commented in place rather than a
  separate policy field.
- `--lean-num-threads` is documented strictly as an intra-process elaboration thread-pool-size
  lever; the external claim that it also sets Lake's own build-job concurrency is named as
  carried, not re-measured here, alongside this repository's own controlled A/B finding no change
  in Lake's job count.
- A bare `/swapfile` path literal was moved under `/root/swapfile`, discovered via
  `deploy-headless.sh`'s own verification: the lint's `FS_PATH_PREFIXES` whitelist is for
  top-level Unix directory names, not arbitrary root-level filenames, so widening it would have
  been the wrong fix.

## Plan Deviations

- Phase 4's "discharge drift gates 3, 5, 13" task was altered: per this dispatch's own Batch Gate
  Deferral directive (a multi-task `/orchestrate` batch), gates 3, 5 and 13 are deferred to the
  once-per-invocation batch close rather than run independently via `verify-deploy.sh --only-gate
  3,5,13`; `deploy-headless.sh`'s own internal full gate pass already covered them once, at the
  deploy step itself.

## Verification

- Build: N/A (shell scripts; `bash -n` syntax-checked after every edit)
- Tests: Passed — `test-solver-offload-run-dryrun.sh` 78/78; each phase's own narrowed suite set
  (7 suites for Phases 1-2, 26/27 for Phase 3 with 1 pre-existing EXPECTED baseline failure)
  green; `verify-touched.sh` over this task's 5 touched paths (two suite batches, 33 and 102
  suites) reports 0 NEW failures, the sole failure (a `test-gate-cache-equivalence.sh` TIMEOUT,
  unrelated to this work) classified `(EXPECTED)` by run-all.sh's own baseline tracking
- Files verified: Yes — deployed `.claude/**` mirrors confirmed (by grep) to carry this task's
  edits after the redeploy; `generate-context-line-counts.sh --check` exits 0

## Impacts

- A build on a provisioned machine that previously died silently at `exit code 137` on a
  memory-bound module now has swap to page into, with a loud, pre-build failure if swap
  provisioning itself did not succeed.
- A caller can now bound one `lean` process's own peak memory via `--lean-num-threads`, composable
  with the existing `--batch-list` memory-calibrated partition lever.
- `cloud-offload.md` no longer lets a reader compare a swap-backed local memory figure against a
  swapless remote one without knowing the difference exists.

## Follow-ups

- None from this task's own scope. A pre-existing, unrelated flake
  (`test-gate-cache-equivalence.sh` intermittently timing out at its own 600s per-suite bound) was
  observed twice during this dispatch and is already tracked as a standing baseline entry by
  run-all.sh; no new follow-up task is warranted from this dispatch alone.

## References

- Plan: specs/831_offload_swap_and_thread_lever/plans/01_swap-provision-and-thread-lever.md
- Report: specs/831_offload_swap_and_thread_lever/reports/01_swap-provision-and-thread-lever.md
- Dispatch: specs/831_offload_swap_and_thread_lever/.dispatch/3.md

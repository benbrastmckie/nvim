# Implementation Summary: Task #834

- **Task**: 834 - Make a failed module non-fatal to an offload run, so the run stages what built and names what did not
- **Status**: [COMPLETED]
- **Started**: 2026-12-13T16:44:11Z
- **Completed**: 2026-12-13T17:45:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_keep-going-batch-chain.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Replaced the remote batch-build command's all-or-nothing `&&`-chain with a keep-going chain in
`solver-offload-run.sh`, so a single `--batch-list` module's build failure no longer
short-circuits `lake cache stage` and no longer makes the local step loop `break` before staged
artifacts are fetched home. The run still ends failed when any module failed; what changed is
what it returns. `cloud-offload.md`'s batch-mode documentation, and the matching registration
descriptions in `README.md` and `index-entries.json`, were updated to describe the new behavior.

## What Changed

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — `BATCH_BUILD_SEGMENT` is now
  `;`-joined with a per-batch `|| echo "batch N: <modules>" >> ${REMOTE_FAILED_MODULES_FILE}`
  fork instead of a bare `&&`; the failed-modules file is truncated once, at the head of the
  batch branch's `BUILD_CMD`, inside the exported-environment prologue;
  `MERGE_OUTPUTS_SEGMENT` is now defensive (`[ -s "outputs-${_bi}.jsonl" ]` existence-and-
  nonempty test per batch, header kept from the first batch that produced output, never
  batch 1); `lake cache stage` is now reached unconditionally after the merge, still inside the
  exported `LAKE_ARTIFACT_CACHE`/`LAKE_RESTORE_ARTIFACTS` environment and still `&&`-joined
  behind the existence-gated pin check. Locally, a new `BUILD_PARTIAL_FAILED` variable (distinct
  from `BUILD_REMOTE_FAILED`) is set when the remote failed-modules file is non-empty (best
  effort, skipped under `DRY_RUN`); its own branch sets `RUN_FAILED=1` and prints a `[FAIL]
  build:` line naming the failed modules, but does not `break` — the run falls through into
  `stage`/`return`/`unstage`/`verify`. The failed-modules file also rides home as run-record
  evidence beside `controls-regen.log` and `pins.log`. The non-batch `BUILD_CMD` branch and the
  `BUILD_REMOTE_FAILED` break branch were verified byte-identical to the starting commit.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` — case 19a's
  extraction regex widened from `[^&]*` to `[^&;]*` (the new chain's batch boundary is `;`, not
  `&`); six new cases (19f-19l) covering the keep-going join shape, the per-batch
  failure-marker construct, the truncation site, the defensive merge guard, the unconditional
  pin-gate-ahead-of-staging shape, the non-batch branch's unchanged `BUILD_CMD`, and
  batch-count invariance of the single staging call (tested at N=3).
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — the
  "Batch mode" paragraph rewritten to describe the keep-going chain, the defensive merge, the
  unconditional staging call, the failed-modules evidence file, and the non-breaking
  partial-failure fall-through.
- `agent-system/extensions/solver/README.md` — the `cloud-offload.md` table row's batch-mode
  parenthetical and its Review conclusion column amended to name the keep-going behavior.
- `agent-system/extensions/solver/index-entries.json` — the matching `summary` field amended
  identically; `line_count` regenerated 1042 -> 1055.

## Decisions

- Keep-going join is `||`-fork-then-`;`, never `&&`, exactly per the plan.
- The merge's kept manifest header comes from the first batch that produced non-empty output,
  never hardcoded to batch 1 (which may itself be the failing batch) — this makes Lake's actual
  partial-batch-output behavior moot rather than requiring an experiment to determine it.
- `BUILD_PARTIAL_FAILED` detection is deliberately skipped under `DRY_RUN`, since `BUILD_CMD`
  never actually executes there and the remote failed-modules file would never be populated for
  a real reason.
- Both registration descriptions (README.md's table row, index-entries.json's summary) needed
  the same amendment; neither was left as "no change required" without being read.

## Plan Deviations

- **Task 2.3** (regenerate `line_count`) altered: the plan named the source-store script path
  (`agent-system/extensions/core/scripts/generate-context-line-counts.sh`), which refuses to run
  directly from the source store (bogus repo-root resolution). Ran the deployed
  `.claude/scripts/` copy instead, per the script's own error-message remedy, and re-ran
  `deploy-headless.sh` afterward as the genuinely new final deploy step (its own verify-deploy
  pass: 43 checks, 0 failures), since the `--write` call itself was a further source-store edit
  landing after the first deploy.

## Verification

- Build: N/A (no build step for this shell-script change; `bash -n` clean on both edited
  shell files)
- Tests: Passed — all eight suites named in Phase 1's Tier Justification: 571 total cases, 0
  failed (91 + 49 + 22 + 14 + 2 + 20 + 8 + 365)
- shellcheck: no new finding relative to the Phase 1 starting commit
  (`abeb429c1b2fff32501d06e9bd0b64c9c0bf237b`) on either edited shell file (0 findings before
  and after on `solver-offload-run.sh`; 7 findings before and after on
  `test-solver-offload-run-dryrun.sh`, all pre-existing info-level `SC2016`/`SC2329`)
- `generate-context-line-counts.sh --check`: CHECK PASSED, 617/617 exact
- Files verified: Yes
- Phase 2's scoped touched-path check (`verify-touched.sh`) surfaced one unrelated,
  pre-existing failure in `test-manifest-scripts-sync.sh` (a `core`-extension manifest/disk
  mismatch caused by another task's uncommitted work, already named in this dispatch's own
  Dirty Tree Warning); the `solver` extension itself reported 0 missing, 0 absent in the same
  run. Recorded via `issue-record.sh`, not fixed here (out of scope). The complete gate set is
  deferred to the once-per-invocation orchestration close per this dispatch's Batch Gate
  Deferral directive.
- Acceptance test (owner's Obligation): **deferred and not dischargeable here**, as the plan
  states — a whole-suite rented run returning the artifacts of every control that builds and
  naming every control that does not is checkable only by a real rental in the renting
  repository, which this task does not perform. This task owes the code path; the rental
  confirms it.

## Impacts

- A whole-suite rented `--batch-list` run that hits one failing module now stages, returns, and
  names what built instead of discarding everything with the machine when it is destroyed.
- `BUILD_PARTIAL_FAILED` is a new, independently-observable run outcome (distinct from
  `BUILD_REMOTE_FAILED`) that downstream tooling (e.g. the ledger, the reaper) may eventually
  want to key on; no such consumer was added or changed here.

## Follow-ups

- The owner's Obligation is confirmed only by a real whole-suite rental in the renting
  repository, not by this task.
- Three related, already-known defects in `solver-offload-run.sh` were deliberately left out of
  this task's scope (the cold-path elan bootstrap gap, `solver-offload-snapshot.sh --create`
  reaping its own product, and the remote `--dry-run` joined with `;` rather than `&&`) — each
  is its own item, not bundled here.
- The pre-existing `core`-extension manifest/disk mismatch surfaced by Phase 2's touched-path
  check (recorded via `issue-record.sh`) is another task's uncommitted work and remains
  unresolved here.

## References

- `specs/834_offload_failed_module_non_fatal_stage_what_built/plans/01_keep-going-batch-chain.md`
- `specs/834_offload_failed_module_non_fatal_stage_what_built/reports/01_keep-going-batch-chain.md`
- `specs/834_offload_failed_module_non_fatal_stage_what_built/progress/phase-1-progress.json`
- `specs/834_offload_failed_module_non_fatal_stage_what_built/progress/phase-2-progress.json`
- `specs/834_offload_failed_module_non_fatal_stage_what_built/handoffs/phase-1-handoff-20261213T171200Z.md`
- `specs/834_offload_failed_module_non_fatal_stage_what_built/handoffs/phase-2-handoff-20261213T174000Z.md`

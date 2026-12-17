# Implementation Summary: Task #872

- **Task**: 872 - Stop a batch that cannot finish: memory, swap and time limits
- **Status**: [COMPLETED]
- **Started**: 2026-12-16
- **Completed**: 2026-12-17
- **Effort**: ~16 hours (7 phases)
- **Dependencies**: None blocking (870, 871 already landed)
- **Artifacts**: plans/01_offload-batch-limits.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The cloud offload transport's `--batch-list` mode now accepts two optional, per-batch keys --
`wall_limit_s` and `memory_limit_bytes` -- each giving that one batch its own kernel-enforced
containment boundary (a transient `systemd-run` unit when the provisioned image supports it,
confirmed once per run by a capability probe; a `setsid`+`timeout` process group otherwise,
with memory left explicitly unenforced on that fallback) plus a periodic memory/swap sampler
feeding a sustained-exhaustion thrashing verdict. A fired limit or verdict stops only that one
batch, through its own containment boundary (never a whole-run command-line match), lets the
chain continue, and records wall time, peak memory, peak swap and a four-value outcome
(`built`/`failed`/`stopped_at_limit`/`killed_by_kernel`, pinned apart by the declared limit
alone, never by timing) on the run's own ledger, readable as JSON Lines via
`solver-offload-ledger.sh batches <run_id>`. A batch declaring neither key is byte-for-byte
unchanged from before this task.

## What Changed

- `agent-system/extensions/solver/scripts/lib/solver-offload-memwatch-lib.sh` (new) --
  `memwatch_sampler_snippet` (the per-batch sampler's shell text) and `memwatch_thrash_verdict`
  (the sustained-exhaustion verdict, defaults derived from and validated against two copied
  historical memory logs) and `memwatch_measure_batch` (cgroup-peak-or-sampler-min measurement,
  called on the remote).
- `agent-system/extensions/solver/scripts/tests/fixtures/offload/mem-ph8-clean.log`,
  `mem-ph9-thrash.log`, `batch-list-memory-hog.jsonl` (new fixtures).
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-memwatch.sh` (new) -- 14
  cases covering the library above.
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` -- `--batch-list` validation
  for the two new keys; a provision-step capability probe (with a `SOLVER_OFFLOAD_TEST_
  CONTAINMENT_MODE` test-only override); per-batch containment wrapping (a base64-encoded
  payload decode, never a second nested quote level) triggered per batch by its own declared
  keys; per-batch sampler start/stop and measurement read; `inrun_batch_limit_exceeded()`
  (self-sufficient from remote state alone, so it also works from the `--attach` resume loop)
  wired at all five driver poll sites, including `--attach`, which also gained the pre-existing
  `inrun_ceiling_exceeded()` call it never had; `batch_stop()` (mode-discovered per call, no
  parameter); a post-build classification+recording loop.
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` --
  `runstate_classify_batch_result` and `runstate_record_batch_outcome` (appends to a new
  `batches[]` array).
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` -- `batches <run_id>`
  subcommand (JSON Lines).
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` -- 48 new
  cases ((23)-(70) in the per-case numbering used throughout the file), including a real,
  seam-stubbed end-to-end execution of the fallback containment path (fake `elan`/`lake` under a
  fake `$HOME`, `/root/` substituted for a scratch directory, the real poll loop firing via a
  pre-seeded thrashing fixture) and a byte-precise cgroup-peak pass-through check.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh`,
  `test-solver-offload-ledger.sh` -- unit coverage for the new library/subcommand.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` -- extended
  "Remote Memory Profile" with the per-batch mechanism, what a stopped batch means and does not
  mean, the measurement's own attribution limits, and a standing caution (near "The Standing
  Sweep") against reusing the whole-run `pkill -f 'lake build'` idiom per batch.
- `agent-system/extensions/solver/README.md`, `index-entries.json` -- registration descriptions
  extended; `line_count` corrected to 1359.
- `agent-system/extensions/solver/manifest.json` -- all new scripts/fixtures registered.
- Both repositories redeployed (`deploy-headless.sh`); the consumer landed clean.

## Decisions

- **Per-batch triggering, not per-run.** Containment, sampling, measurement and recording all
  activate per batch, driven by that batch's own declared keys -- never for the whole run and
  never for an unlimited batch sharing a batch list with a limited one. This is what keeps a
  batch declaring neither key byte-for-byte unchanged, and it is a narrower scope than the
  original task description's literal "record, for each batch" wording; documented as a
  deliberate boundary in Phases 2 and 6, not a silent omission.
- **Base64-encoded inner build command, never a second nested quote level.** The containment
  wrapper (`systemd-run`/`setsid`) passes the inner `elan run ... lake build ...` command as a
  base64 payload decoded via a fixed `bash -c 'echo <payload> | base64 -d | bash'` shape, rather
  than embedding the command's own pre-existing single quotes inside a new quoted layer nested
  within `BUILD_CMD`'s own outer single-quote dispatch wrapper. Verified correct by actually
  running the extracted, fully-nested dispatch text through `bash -n` and, separately, by real
  execution in Phase 6's own test.
- **`inrun_batch_limit_exceeded()` is self-sufficient from remote state alone** (no local
  `LIMITED_BATCH_NUMS`-style array), discovering the active batch and its own declared
  `wall_limit_s` purely from the remote's own measurement file. This is what lets the identical
  function also work correctly from the `--attach` resume loop, which never re-runs the
  batch-assembly loop a dead process already ran.
- **A driver-initiated stop overrides the Result-based outcome classifier.** `STOPPED_BATCH_NUMS`
  forces `stopped_at_limit` directly for a batch the poll loop itself stopped, rather than
  re-classifying from that unit's own ambiguous systemd `Result` (a clean `systemctl stop` can
  read back as `success` or `signal` depending on how promptly the process honored SIGTERM).

## Plan Deviations

- **Phase 1**: recomputed the thrashing-threshold margins directly from the copied fixtures
  (50s/7704s, AND-combined) rather than carrying the plan's own prose estimate (150s/90s,
  4210s/7630s), per that phase's own Scope Hypothesis instruction.
- **Phase 2**: the primary-path build command is passed via a base64 payload rather than literal
  inline text (see Decisions above).
- **Phase 3**: the `systemctl show`/attribution-limits logic lives in a new library function
  (`memwatch_measure_batch`, added to Phase 1's own library) rather than hand-rolled inline
  bash, per that phase's own "copy the library to the remote and source it" instruction.
- **Phase 4**: added the driver's own post-build classification+recording call site, which the
  plan's task list named the setter and vocabulary for but not the call site that invokes them.
- **Phase 5**: `inrun_batch_limit_exceeded()` reads remote state only (see Decisions); the dry-run
  suite extension covers the five-site reachability and a direct unit test of the extracted
  function rather than a full dispatch-path fire (which cannot execute `BUILD_CMD` for real
  under `--dry-run`'s print-only path for the ordinary dispatch forms).
- **Phase 6**: used the plan's own named contingency (`systemd-run` unusable as a non-root test
  user here) -- a real, seam-stubbed execution on the fallback containment path, triggered via a
  pre-seeded thrashing fixture rather than a `wall_limit_s` race against the real `timeout`
  wrapper (tried first, found irreducibly racy against the identical threshold). The
  byte-precision assertion for a recorded peak is tested as an exact cgroup-peak pass-through
  against a fake `systemctl`, isolated from whether a real systemd unit is reachable here, rather
  than against the full pipeline's own (machine-wide, noisy) sampler-min measurement.

## Verification

- Build: N/A (bash scripts; `bash -n` syntax-checked throughout)
- Tests: `test-solver-offload-memwatch.sh` (14/14), `test-solver-offload-run-dryrun.sh`
  (151/151), `test-solver-offload-runstate.sh` (85/85), `test-solver-offload-ledger.sh` (37/37),
  `test-manifest-scripts-sync.sh`, shellcheck lint (0 findings) -- all passed. Two pre-existing,
  unrelated failures were observed and confirmed NOT caused by this task (see Follow-ups).
- Files verified: Yes (all new files exist, registered in `manifest.json`, `jq`/`bash -n`
  validated)

## Impacts

- A consuming repository's own `--batch-list` can now declare `wall_limit_s`/`memory_limit_bytes`
  per batch to bound a runaway module without losing the rest of a multi-batch run, and can read
  `solver-offload-ledger.sh batches <run_id>` into its own cost table.
- `cloud-offload.md` now documents the per-batch containment mechanism, its measurement
  attribution limits, and the whole-run-vs-per-batch stop hazard for any future reader or editor
  of the sweep/run scripts.

## Follow-ups

- Two pre-existing, unrelated defects were observed during this task's own verification and
  issue-logged, neither touched here: (1) `agent-system/extensions/solver/settings-hooks.json`
  registers `hooks/guard-local-solve.sh` under two `PreToolUse` matchers (`Bash` and
  `mcp__lean-lsp__.*`), flagged by `lint-hook-registration-paths.sh`, confirmed present verbatim
  at this task's own starting commit; (2) `test-solver-offload-provider-seam.sh`'s own
  provider-name leak lint fails against `cloud-offload.md`'s pre-existing prose mentions of
  "Hetzner" (lines 23, 575, 577 -- outside the adapter file, not newly introduced here),
  confirmed present at the starting commit too.
- How a consuming repository partitions its own batches or sizes its own modules remains
  entirely that repository's own decision, as scoped out from the start.
- The CPU-low clause named in the original task description is recorded as explicitly NOT
  decided on: neither historical run's logs carry a CPU time series sufficient to validate it.

## References

- `specs/872_offload_batch_memory_and_time_limits/reports/01_offload_batch_limits.md`
- `specs/872_offload_batch_memory_and_time_limits/plans/01_offload-batch-limits.md`
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`

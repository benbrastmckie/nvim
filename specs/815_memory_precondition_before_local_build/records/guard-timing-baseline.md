# `lake-build-guard.sh` invocation-to-verdict timing baseline

Measures the cost of the guard's pre-launch memory-pressure check (`preflight` mode, which runs
the identical `check_memory_pressure()` path `build` mode consults before launching). Each run is
`bash lake-build-guard.sh preflight --dir <fixture>` against a minimal `lakefile.toml` fixture
with no other `.lean` sources, timed end-to-end from process start to exit.

## Plan-time baseline (Decision 5), commit `7d51115c6`

Seven consecutive runs: 40, 40, 42, 40, 42, 40, 41 ms. All exit 0 (no pressure detected).

Machine state at measurement: `MemTotal` 62.1 GiB, `MemAvailable` 35.7 GiB (57%), swap-in-use 36%
of 31.5 GiB, PSI `some`/`full` avg10 both 0.00.

## Phase 1 re-measurement (source-store script, this phase's own edits applied, all three new
parameters unset)

Re-run at implementation time, before the redeploy, against
`agent-system/extensions/core/scripts/lake-build-guard.sh` directly (source-store copy, not the
deployed mirror -- the deployed mirror is still pre-edit at this point in the plan; Phase 3's
redeploy is what brings it current). Same fixture shape, same seven-run protocol.

Seven consecutive runs: 40, 42, 43, 43, 40, 39, 40 ms. All exit 0 (no pressure detected) --
verdicts above the threshold are unchanged from the plan-time baseline, and the new
`--min-available-gib`/`--target-peak-gib`/floor-comparison code path (inert when both are unset)
adds no measurable overhead: the re-measured range (39-43 ms) overlaps the plan-time range
(40-42 ms) rather than shifting it.

Machine state at this measurement:
- `MemTotal`: 65102900 kB (62.1 GiB)
- `MemAvailable`: 37207832 kB (35.5 GiB, 57.2%)
- `SwapTotal`: 33052920 kB (31.5 GiB); `SwapFree`: 21373648 kB -> swap-in-use 35.3%
- PSI `some`/`full` avg10: both 0.00
- Measured at: 2026-12-30T06:31:19Z

This machine state is comparable to the plan-time measurement's machine state (same host, no
material memory pressure in either measurement), so the two timing figures are measuring the same
thing under comparable conditions, not conflating a timing change with an ambient-load change.

## Phase 3 after-timings

Recorded separately below once the redeploy (`bash .claude/scripts/deploy-headless.sh`) has
landed and the comparison is run against the DEPLOYED `.claude/scripts/lake-build-guard.sh`.

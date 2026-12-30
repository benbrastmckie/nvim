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

## Phase 3: `.claude-extensions.json` working-tree state before deploying

Re-read before regenerating, per this phase's own first task. The plan's Decision 3 assumption
("a pure content-identical key reordering from another actor's deploy") no longer held by the
time this phase ran: a normalized (`jq -S`) diff against the committed HEAD copy showed not only
`loaded_at` timestamp churn but real `source_git_head`/`source_content_digest` changes for the
`core`, `git`, and `lean` extensions, tracing to two OTHER sibling tasks' own already-landed
source-store commits (`94cbc21bd` = "task 940 phase 2: correct the two prose surfaces documenting
the old behavior"; `80b52a48` = "task 936 phase 3.4: the three design-record and standard
surfaces") picked up by an earlier, uncommitted regeneration this task did not perform. This is
the plan's own named risk ("Another task regenerates the whole deployed tree concurrently"),
observed rather than merely anticipated. It did not block this phase: `deploy-headless.sh`
regenerates the WHOLE tree unconditionally, so running it now superseded that stale, uncommitted
state with a single fresh snapshot covering every loaded extension's current HEAD -- including
this task's own Phase 1/2 commits.

## Phase 3: redeploy

`bash .claude/scripts/deploy-headless.sh` ran clean: `[deploy-headless] RESULT=landed_verify_clean`,
43 check(s), 0 failure(s) (shell test suite deferred via the deploy's own `--skip-slow` default,
unrelated to this task). Gate 3 (Doc-lint) and Gate 5 (manifest-driven category parity +
content-hash equality) both report `[PASS]`. The deployed
`.claude/scripts/lake-build-guard.sh` is now byte-identical to the source-store copy (`diff`
against `git show HEAD:agent-system/extensions/core/scripts/lake-build-guard.sh` is empty).

## Phase 3 after-timings (against the DEPLOYED `.claude/scripts/lake-build-guard.sh`)

Same seven-run protocol, same fixture, now against `.claude/scripts/lake-build-guard.sh`.

Seven consecutive runs: 43, 40, 41, 41, 39, 41, 42 ms. All exit 0 (no pressure detected).

Machine state at this measurement:
- `MemTotal`: 65102900 kB (62.1 GiB)
- `MemAvailable`: 37340168 kB (35.6 GiB, 57.4%)
- `SwapTotal`: 33052920 kB (31.5 GiB); `SwapFree`: 21374776 kB -> swap-in-use 35.3%
- PSI `some`/`full` avg10: both 0.00
- Measured at: 2026-12-30T06:41:12Z

## Comparison: plan-time baseline vs. Phase 1 re-measurement vs. Phase 3 after-timings

| Measurement | Runs (ms) | Range |
|---|---|---|
| Plan-time baseline (commit `7d51115c6`) | 40, 40, 42, 40, 42, 40, 41 | 40-42 |
| Phase 1 (source-store, edits applied, unset params) | 40, 42, 43, 43, 40, 39, 40 | 39-43 |
| Phase 3 (deployed, post-redeploy) | 43, 40, 41, 41, 39, 41, 42 | 39-43 |

No measurable regression: all three ranges overlap (39-43 ms), and all 21 runs across the three
measurements exit 0 under a comparable, unpressured machine state. This is reported as a
comparison of printed figures, not asserted from the arithmetic alone.

## Verdicts above the threshold: confirmed unchanged

With all three new parameters (`--min-available-gib`, `--target-peak-gib`,
`LAKE_BUILD_GUARD_PEAK_BUFFER_GIB`) unset, every measurement above returned the same exit code (0)
and the same (empty) `PRESSURE_REASONS` content as the plan-time baseline -- the new code paths are
genuinely inert when unset, not merely assumed to be. Separately, re-running the deployed guard
against a deliberately pressured fixture (`MemAvailable` 5% of `MemTotal`, swap-in-use 86%)
confirms `build` mode now defers by default: exit 76, with
`lake-build-guard: deferring build due to memory pressure (default; pass --proceed-on-pressure to
proceed anyway):` on stderr, naming both the `MemAvailable/MemTotal` and `swap-in-use` reasons --
the same verdict shape test-lake-build-guard.sh's case 37 pins against the source-store copy, now
reconfirmed against the deployed one.

## What a refusal costs

A guard refusal (exit 76) means exactly one thing: the local build does not start. Nothing in
this task routes a refusal to rented or cloud hardware -- that remains a separate,
explicitly-authorized path (the solver extension's own cloud-offload transport), never an
implicit consequence of this exit code. This closes the task's DONE WHEN clause asking the record
to state what a refusal costs, in this durable record rather than only in script comments.

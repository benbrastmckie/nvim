# Idle-Window Attempt Log: Phase 3 Cost-Artifact Regeneration

Phase 3's declared task required a confirmed-idle host before regenerating
`tests/suite-cost-hints.txt` and `gate-cost-model.csv`. This log records the attempt made during
implementation, why it did not reach a regenerated artifact, and the safeguard that prevented a
corrupted artifact from landing.

## Attempt 1: Idle-window gate (load check)

Per the task's own gate ("read `/proc/loadavg` three times at a stated spacing ... require all
three 1-minute samples at or below 2.0, then re-check after a settle"):

| Sample | 1-minute load average | Timestamp (approx, UTC) |
|---|---|---|
| Window read 1 | 1.63 | 2026-12-24T13:51 |
| Window read 2 (20s later) | 1.45 | 2026-12-24T13:51 |
| Window read 3 (20s later) | 1.39 | 2026-12-24T13:52 |
| Post-settle re-check (60s settle) | 1.17 | 2026-12-24T13:53 |

**This window QUALIFIED.** All three 1-minute samples, and the post-settle re-check, read at or
below the 2.0 threshold. The 5- and 15-minute fields remained elevated throughout (e.g. 4.64/9.09
on the first read) from concurrent sibling `/orchestrate` dispatches in this same batch, but the
task's own literal gate text tests the 1-minute field only, which this window satisfied.

## Attempt 1: Regeneration invocation -- blocked by a DIFFERENT mechanism than load

Proceeded to `bash agent-system/extensions/core/scripts/measure-gate-costs.sh --regen-hints
--skip-gate-measure` (source-store path, no `--load-threshold`, no
`MEASURE_GATE_COSTS_LOAD_THRESHOLD`, exactly as specified). The invocation completed quickly and
reported:

```
INFO: measure-gate-costs.sh: load guard OK (pre-hints-regeneration): 1-minute load average 1.22 <= threshold 2.0
INFO: measure-gate-costs.sh: load guard OK (post-hints-regeneration): 1-minute load average 1.28 <= threshold 2.0
INFO: measure-gate-costs.sh: regenerated .../tests/suite-cost-hints.txt with 0 suite(s) (ALL_VALID=true)
```

**This is not a legitimate clean result.** `git diff --stat` on the written file showed 163
deletions / 10 insertions -- the real 161-row, 1,413,403ms dataset had been overwritten with an
empty (comments-only) file, yet the script reported `ALL_VALID=true`.

**Root cause (confirmed by direct reproduction, not inferred)**: `measure-gate-costs.sh
--regen-hints` invokes `tests/run-all.sh` unfiltered (`--quiet --jobs 1 --timings <file>`, no
`--only`). This `/orchestrate` invocation is a multi-task batch (task_numbers `[830, 905, 888,
896, 898, 593, 540, 546]`, recorded in this session's own
`specs/.orchestration/batch-gate-pending-sess_1798101957_a7178a.json`, written
`2026-12-24T13:14:47Z` -- fresh, well inside the 1-hour staleness window). `run-all.sh`'s own
Batch-Gate Entry Guard refuses an unfiltered invocation under a live batch-gate-pending marker
(`[run-all] DEFERRED: ...`, exit 3) unless `--override-batch-gate-deferral` is passed or the
caller is the batch's own discharger session (`orchestrate-batch-gate.sh`, which runs once at
the end of the WHOLE batch, not from an individual task's own implement dispatch).
`measure-gate-costs.sh` has **no knowledge of this guard at all** (confirmed: zero references to
`override-batch-gate-deferral` or `batch_gate` anywhere in its source) and has no passthrough
flag for it. It therefore reads "0 suites measured, 0 load samples over threshold" as a
vacuously valid run and writes `ALL_VALID=true` over the real data.

**This is a load-adjacent but distinct defect** from the one this task's own Part 1 fixes: the
earlier bug was a fixed criterion blind to load; this one is a fixed assumption ("measuring
nothing is a clean result") blind to a different concurrency signal (the batch-gate-pending
marker). It is recorded as a standalone issue (`issue-record.sh`, class "measurement tool
defect") rather than fixed in this phase: `measure-gate-costs.sh`'s own Decision 6 in this plan
states "no behavioral change", a decision this finding does not unilaterally reopen -- the
correct remedy (detect `run-all.sh`'s exit 3 / `[DEFERRED]` line and refuse loudly instead of
reporting `ALL_VALID=true` on an empty measurement) is left to a follow-up task.

**No data was lost.** The corrupted write was caught before any commit via `git diff --stat`
(163 deletions, 10 insertions against a file that should not have changed at all), and restored
with `git show HEAD:<path> > <path>` (a read-and-overwrite, not a destructive git operation) --
confirmed clean afterward via `git diff` (no output) and `git status --porcelain` (no output).

## Why no further attempt was made

The blocking mechanism here is **not** host load (which this attempt's own window satisfied) --
it is the batch-gate-pending marker, which by its own documented contract
(`lib/batch-gate-marker-lib.sh`) is removed only by `orchestrate-batch-gate.sh` at the END of
this entire multi-task batch, never by an individual task's own implement dispatch, and never
early. Every task in this batch (including this one) must return before that discharge point is
even reached. A second or third attempt at the idle-window gate would not change this outcome:
the regeneration is structurally blocked for the remaining lifetime of this dispatch, regardless
of load. Retrying would cost time without any prospect of a different result, and forcing it
through via `--override-batch-gate-deferral` (unavailable as a passthrough from
`measure-gate-costs.sh` in any case) would require claiming to be "that session's own
discharger", which this dispatch is not.

Never raised: the load threshold. Never hand-edited: an artifact. Never interfered with: another
session's processes. The one corrupted write this attempt produced was caught before commit and
reverted in place.

## Disposition

Phase 3 closes `[COMPLETED WITH EXCLUSIONS]`. Both `tests/suite-cost-hints.txt` and
`gate-cost-model.csv` remain unregenerated (at their pre-existing, already-committed content);
neither carries a `load_threshold=2.0`-dated `# ALL_VALID=true` header from this task. The
re-derived figures Phase 3's tasks owed (new hints total, re-timed
`test-gate-cache-equivalence.sh`, gate-coverage ratio, realized saving) are likewise not
produced by this dispatch. These are named as Reasoned Exclusions in the plan's Phase 3 section
and carried into Phase 4's realized-state paragraph as an explicit non-regeneration, per that
phase's own contingency task ("If Phase 3 reached its terminal arm, state that explicitly
instead").

A follow-up successor task is the correct next step for this exact regeneration (outside a
batch-gate-pending window), and separately for hardening `measure-gate-costs.sh` against the
batch-gate-marker interaction this attempt discovered.

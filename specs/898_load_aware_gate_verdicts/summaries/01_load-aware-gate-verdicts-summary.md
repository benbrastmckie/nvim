# Implementation Summary: Task #898

- **Task**: 898 - Make gate verdicts and cost measurements load-aware
- **Status**: [COMPLETED]
- **Started**: 2026-12-24T05:30:00Z
- **Completed**: 2026-12-24T08:45:00Z
- **Effort**: ~4 hours
- **Dependencies**: task 900 (battery tier changes) — landed, satisfied
- **Artifacts**: plans/01_load-aware-gate-verdicts.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Gave every one of `verify-deploy.sh`'s 32 registered gates a chosen, load-aware verdict shape: 31
content-correctness gates (plus shellcheck) now decline to charge a load-correlated timeout-kill
as a failure, reporting `[INDETERMINATE]` instead; Gate 8 additionally scales its inner per-suite
bound with measured load. `orchestrate-cycle-postflight.sh`'s already-correct advisory handling
of the watchdog's fixed outer bound was annotated with a cross-reference, not changed.
Cost-artifact regeneration (Part 2) was attempted under a confirmed-idle host window but could
not complete: a different, newly-discovered mechanism (a live multi-task `/orchestrate` batch's
own batch-gate-pending marker) deferred the internal measurement pass and `measure-gate-costs.sh`
silently reported a 0-row result as `ALL_VALID=true`, corrupting the real data. The corruption
was caught before commit and reverted; Phase 3 closed `[COMPLETED WITH EXCLUSIONS]` and the
decision record was amended to state this precisely.

## What Changed

- `agent-system/extensions/core/scripts/verify-deploy.sh` — hoisted the per-gate contention
  computation above the CHECKS/FAILURES increment; added an `[INDETERMINATE]` verdict branch
  (CHECKS increments, FAILURES does not, the gate is dirty-listed, a non-blocking WARN-FINDING
  replaces the blocking FINDING) for a load-correlated `rc=124` kill; added a new `INDETERMINATE`
  tally named in the run summary; rewrote the stale "never reclassifies this kill" policy comment
  to state the new policy and its rationale; in `gate8_run()`, added a load-scaled
  `RUN_ALL_SUITE_TIMEOUT_S` (`max(1, min(3, ceil(load/2.0))) * 600`, env-restored after the call,
  caller-override-respecting) with a `[LOAD-SCALED]` stderr line.
- `agent-system/extensions/core/scripts/tests/test-gate-contention-tagging.sh` — fully rewritten
  around the new verdict shape: 6 cases / 13 assertions covering the high-load INDETERMINATE
  path (verdict text, WARN-FINDING channel, absence of the blocking FINDING, exit 0, summary
  clause), the low-load FAIL path (unchanged), the exit-status/summary distinction, the
  still-dirty-listed cache-invalidation behavior, the concurrent-pool path, and gate 8's own
  untouched bespoke annotation.
- `agent-system/extensions/core/scripts/tests/test-gate8-suite-selection.sh` — added a stub
  marker recording the inherited `RUN_ALL_SUITE_TIMEOUT_S`, plus Cases P1/P2/P3 proving the
  scaled 1800s bound under high seeded load, the unscaled 600s default under low load, and a
  caller override winning unconditionally.
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — one comment-only
  cross-reference at the `mv3_extra_signals` watchdog fold-in; no executable line moved.
- `specs/decisions/suite-cost-delete-keep-verdict.md` — appended a dated amendment paragraph
  recording the chosen gate-verdict shapes, three corrected carried figures (hints total
  1,413,403 ms/161 rows, gate coverage 1-of-32, the hints file's missing `ALL_VALID` header), and
  the Phase 3 terminal-arm outcome (the batch-gate-pending-marker blocker, not a load failure).
- `specs/898_load_aware_gate_verdicts/records/idle-window-log.md` — new; records the qualifying
  idle-load window and the batch-gate-pending-marker blocker that prevented regeneration.
- `gate-cost-model.csv`, `tests/suite-cost-hints.txt` — **not modified**: regeneration excluded
  (see Plan Deviations).

## Decisions

- Gates 1–7, 9–22, 23–32 (31 gates) take the decline-and-report-indeterminate shape; gate 22
  (shellcheck) joins them despite its `slow` cost class, since cost class describes duration, not
  the kind of criterion.
- Gate 8 additionally scales its inner per-suite bound (the layer where the task's own
  reproduction actually lands), capped at 3x (1800s), never unbounded; its outer 1500s bound is
  NOT scaled — measurement already shows it is not the binding constraint, and scaling it would
  require editing a file outside this task's declared edit targets.
- `orchestrate-cycle-postflight.sh` and `measure-gate-costs.sh`'s own already-compliant behavior:
  no behavioral change, annotation only.

## Plan Deviations

- **Phase 3** (cost-artifact regeneration): closed `[COMPLETED WITH EXCLUSIONS]`. The idle-load
  window qualified (1-minute samples 1.63/1.45/1.39, post-settle 1.17, all ≤ 2.0), but
  `measure-gate-costs.sh --regen-hints`'s internal unfiltered `run-all.sh` invocation was DEFERRED
  by `run-all.sh`'s own Batch-Gate Entry Guard (this dispatch ran inside a live multi-task
  `/orchestrate` batch). `measure-gate-costs.sh` has no awareness of that guard and silently wrote
  `ALL_VALID=true` over the real 161-row dataset; caught via `git diff --stat` before any commit
  and reverted (`git show HEAD:<path> > <path>`). Neither `gate-cost-model.csv` nor
  `tests/suite-cost-hints.txt` was regenerated. Full account: `records/idle-window-log.md`.
- **Phase 4** (realized-state paragraph): completed in full per its own explicit contingency
  branch — states Phase 3's terminal-arm outcome explicitly rather than inventing a saving figure.

## Verification

- Build: N/A (shell scripts)
- Tests: `test-gate-contention-tagging.sh` (13/13) and `test-gate8-suite-selection.sh` (47/47)
  both green. Phase 1's 41-suite dependent set: 36 passed / 5 failed — `test-run-all-selection.sh`
  matches the measured baseline exactly (45/4, same four case names); the other three NEW
  failures were each independently root-caused as non-regressions (expected deployed-vs-source
  drift; a concurrent sibling task's unrelated lint violation; a host-load suite timeout that
  passed cleanly on retry under Phase 2's own 21-suite run, which was fully green). Phase 2's
  21-suite dependent set: 21/21 green. Phase 3's 8-suite Tier Justification set: 6 passed / 2
  failed, both expected (the same `test-run-all-selection.sh` baseline and the same deploy-drift
  suite). Phase 4's scoped touched-path check correctly hit the documented NO APPLICABLE
  NARROWING FORM path (exit 3, OWED record written) rather than a suite failure.
- `shellcheck`: `verify-deploy.sh`, `orchestrate-cycle-postflight.sh`, and both edited test files
  all carry an identical SC-code tally against the starting commit — no new diagnostic.
- Files verified: Yes (all edits read back and diffed).

## Impacts

- A load-correlated gate timeout no longer masquerades as a code defect in `verify-deploy.sh`'s
  output; a reader sees `[INDETERMINATE]` and the summary's indeterminate count instead of an
  unexplained `[FAIL]`.
- Gate 8's own concurrent battery gets more headroom under real load (up to 3x its inner
  per-suite bound) without ever touching the outer bound or any other gate's criterion.
- A previously-unknown interaction between `measure-gate-costs.sh` and the batch-gate-pending
  marker is now documented and recorded as a standalone issue, preventing a future silent
  corruption of the cost artifacts under the same conditions.

## Follow-ups

- A successor task to actually regenerate `gate-cost-model.csv` and `tests/suite-cost-hints.txt`,
  run outside any live `/orchestrate` batch window, with a confirmed-idle host throughout.
- A second, independent follow-up to harden `measure-gate-costs.sh` itself: detect `run-all.sh`'s
  exit-3 `[DEFERRED]` case (or thread through `--override-batch-gate-deferral`) and refuse loudly
  rather than reporting `ALL_VALID=true` on a zero-suite measurement.

## References

- specs/898_load_aware_gate_verdicts/plans/01_load-aware-gate-verdicts.md
- specs/898_load_aware_gate_verdicts/reports/01_load-aware-gate-verdicts.md
- specs/898_load_aware_gate_verdicts/records/idle-window-log.md
- specs/decisions/suite-cost-delete-keep-verdict.md

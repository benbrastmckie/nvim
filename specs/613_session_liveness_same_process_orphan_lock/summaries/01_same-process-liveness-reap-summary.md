# Implementation Summary: Task #613

- **Task**: 613 - Make session liveness distinguish a dead same-process session from a live one, so an orphaned lock stops blocking acquire forever
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T03:12:00Z
- **Completed**: 2026-11-28T07:55:00Z
- **Effort**: ~5 hours
- **Dependencies**: None (ancestry only — tasks 272, 81, 310, all closed)
- **Artifacts**: plans/01_same-process-liveness-reap.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Closed the same-process orphaned-lock defect in `task-lock.sh`: `session_liveness()` reused one
240-minute freshness band across callers whose natural timescales differ by roughly 8x, so a
Claude Code session's shared `pid_source: ancestor-claude` pid could rescue an orphaned lock
from an earlier, already-finished command for up to four hours. All six plan phases landed:
a caller-supplied freshness band on `session_liveness()`, adoption of that tight band at every
task-lock-side registry consumer, a new `holder_is_live()` helper replacing both raw-pid holder
checks, a read-only cross-task diagnostic on `check`, a per-cycle self-healing `reap` call in
`orchestrate-cycle-plan.sh`, and a full documentation update to `context/patterns/task-lock.md`.

## What Changed

- `agent-system/extensions/core/scripts/task-lock.sh` — new `TASK_LOCK_LIVENESS_BAND_MIN`
  constant (60 min); `session_liveness()` gained an optional `band_min` second argument
  (default `SESSION_REGISTRY_REAP_MIN`, byte-identical when omitted); `cmd_check`'s `held-live`
  branch, `cmd_acquire`'s cross-task overlap escalation, and a new `cmd_session_list
  --liveness-band-min` flag (consumed by `cmd_acquire`'s session-registry contention pass) all
  adopt the tight band; a new shared `holder_is_live <lock_dir>` helper (session_id-keyed via
  the registry when an entry exists, `pid_source`-gated raw-pid fallback otherwise) replaces
  the raw `kill -0` at `cmd_acquire`'s own-task stale-override and `cmd_reap`'s pid floor;
  `cmd_check` restructured internally so a new `cmd_check_cross_task_note` read-only diagnostic
  (stderr-only `NOTE:` lines, composing `cmd_acquire`'s own primitives independently) runs on
  every verdict branch including `free`, with stdout and all exit codes byte-identical;
  `cmd_reap`'s header comment corrected to name both reap call sites.
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — a best-effort, `|| true`
  per-cycle `task-lock.sh reap` call co-sited with the existing session-heartbeat/queue-heartbeat
  refreshes in section (a), filtered to `reaped:` lines and sent to stderr (never stdout, which
  is a single parsed JSON blob).
- `agent-system/extensions/core/scripts/test-session-registry.sh` — Case 13a/13b/13c for
  `session_liveness()`'s band parameter, extracted via the same sed-range technique
  `test-orchestrate-cycle-plan.sh` already established for unit-testing an internal function
  without a dedicated CLI exposure.
- `agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh` — Cases 8-17: the
  incident reproduction and its 45-minute mirror across `check`, the cross-task overlap pass,
  the session-registry contention pass, and the own-task stale-override; the free+overlap
  diagnostic and free+no-overlap cases.
- `agent-system/extensions/core/scripts/test-task-lock-reap.sh` — Cases G/H/I/J for
  `holder_is_live()`'s reap-side behavior across both `pid_source` classes and the
  corrupt-`holder.json` fallback's unchanged verdict.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — Group 41
  (Cases A/B/C): the per-cycle reap call fires outside `--dry-run`, is suppressed under it, is
  silent on a no-op sweep, and never corrupts the script's JSON stdout contract.
- `agent-system/extensions/core/scripts/tests/test-reconcile-demote-stranded.sh` — Cases 4/6
  fixture ages changed from 120 to 50 minutes (unplanned fix; see Plan Deviations).
- `agent-system/extensions/core/context/patterns/task-lock.md` — seven sections updated:
  `session_liveness()`, Threshold Constants, the `session_id`-not-`pid` paragraph (now also
  naming the inverse hazard), the Pid-Liveness Floor (rewritten around `holder_is_live()`), the
  Reap Contract (corrected call-site claim), `check`'s contract (new stderr diagnostic), and the
  Consumers wiring list (now "Seven Distinct Wiring Paths").
- `agent-system/extensions/core/index-entries.json` — `patterns/task-lock.md`'s `line_count`
  auto-repaired to 1945 by `deploy-headless.sh`.

## Decisions

- Tested `session_liveness()`'s new band argument by extracting the function (plus its
  `now_epoch`/`age_minutes` dependencies) via sed-range extraction into an isolated `bash -c`,
  since no CLI subcommand exposed a caller-chosen band at Phase 1 (that arrived at Phase 2) —
  mirrors precedent already in `test-orchestrate-cycle-plan.sh`.
- `holder_is_live()` prints a reason token on stdout and returns 0/1; capturing that exit code
  safely under `task-lock.sh`'s `set -euo pipefail` required the `var=$(fn) || rc=$?` idiom
  (`rc` pre-initialized to 0) rather than a bare assignment followed by `$?`, since the
  function's own non-zero return is the routine, expected not-live case.
- Restructured `cmd_check` to decide its verdict into local variables and defer the single
  trailing `echo`/`return` to the end, so the new cross-task diagnostic could run once,
  unconditionally, covering every verdict branch (including `free`) without triplicating the
  diagnostic call at three separate early-return sites.
- The per-cycle `reap` call's filtered `reaped:` output goes to stderr, not stdout as the
  plan's literal wording might suggest — `orchestrate-cycle-plan.sh`'s stdout is a single JSON
  blob (`emit_and_exit`, at the very end) every consumer parses as such, and the reap call sits
  early in the script (section (a)); an interleaved plain-text line would corrupt that contract
  on any cycle that actually reaps something.
- Added the per-cycle reap call as a new, separate item 7 in `task-lock.md`'s Consumers list
  (rather than folding it into the existing reap item) so the heading's own count genuinely
  reflects seven wiring paths, as the plan's task explicitly asked for.
- Measured the reap sweep's wall-clock cost in this repository (0.045s real, 1 lock scanned via
  `task-lock.sh reap --dry-run`) — well under any cycle-noticeable budget, so the call stays
  unconditional per the plan's own contingency clause (no cycle-count gate added).

## Plan Deviations

- **Unplanned fix, not in any phase's declared Files to modify**: Phase 2's band tightening
  broke `test-reconcile-demote-stranded.sh` Cases 4/6, which used a 120-minute same-pid fixture
  to exercise `reconcile-task-status.sh`'s `dispatch-strand-probe.sh` consultation path (the
  `held-live` state). Under the new 60-minute band, a 120-minute-stale same-pid entry now
  correctly resolves to `held-stale` instead (the fix working as intended), bypassing that
  probe path entirely. Fixed by changing the fixture ages to 50 minutes (still above
  `TASK_LOCK_STALE_MIN`=30, still within `TASK_LOCK_LIVENESS_BAND_MIN`=60) so the suite keeps
  exercising the path it exists to test. Landed as a separate, correctly-scoped follow-up
  commit (`task 613: fix test-reconcile-demote-stranded.sh fixture ages for the tightened
  liveness band`) after the Containment Self-Check dropped it from the Phase 2 phase commit as
  out-of-scope for this task's declared `file_scope`. See `issues.jsonl` for the full record.

## Verification

- Build: N/A (bash scripts)
- Tests: Passed — every phase's own scoped `verify-touched.sh` battery against a freshly
  redeployed tree: 48, 48, 49, 48, 61, 13 suites respectively (Phases 1-6), all 0 failed. Direct
  source-store suite runs: `test-session-registry.sh` 16/16, `test-task-lock-liveness.sh` 33/33,
  `test-task-lock-reap.sh` 10/10, `test-conflict-predicate.sh` 35/35,
  `test-orchestrate-cycle-plan.sh` 495/495 (including the new Group 41), `test-reconcile-demote-stranded.sh`
  7/7, `test-redeploy-checkpoint-promotion.sh` 26/26.
- Files verified: Yes
- Deploy: Five `deploy-headless.sh` runs across this dispatch, all landed clean. Each run's
  `verify-deploy` fast-gate check reports the same two pre-existing, unrelated findings (the
  stray root `.return-meta.json` tripping `check-task-references.sh`, and gate 24's 99
  pre-existing dead-command-recommendation findings) — neither is from this task's work,
  confirmed by direct re-running of `check-task-references.sh` after this task's own edits.

## Impacts

- An orphaned same-process lock (e.g. from a pre-`/clear` invocation in the same `claude`
  process) now self-heals within a single `/orchestrate` run instead of blocking every
  overlapping acquire indefinitely.
- `task-lock.sh check N` no longer silently disagrees with what `acquire N` would do: an
  operator now sees a `NOTE:` line on stderr naming the cross-task overlap or session-registry
  contention that would cause `acquire` to refuse.
- Every task-lock-side liveness decision now operates on a 30-60-120-240-minute threshold
  family instead of conflating a 30-minute stale threshold with a 240-minute registry-housekeeping
  band.

## Follow-ups

- None required by this task. `context/patterns/task-lock.md`'s own residue note (pre-existing,
  not introduced by this task) continues to flag the "SIX command files sourcing
  command-gate-in.sh" count as needing re-derivation — unrelated to this task's own "Seven
  Distinct Wiring Paths" heading, which is now internally consistent.

## References

- Plan: `specs/613_session_liveness_same_process_orphan_lock/plans/01_same-process-liveness-reap.md`
- Research report: `specs/613_session_liveness_same_process_orphan_lock/reports/01_same-process-liveness-gap.md`
- Phase handoffs: `specs/613_session_liveness_same_process_orphan_lock/handoffs/phase-{1..6}-handoff-*.md`
- Updated doc: `agent-system/extensions/core/context/patterns/task-lock.md`

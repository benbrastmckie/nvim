# Implementation Summary: Task #737

- **Task**: 737 - Make Move 4's batch gate stage non-blocking
- **Status**: [COMPLETED]
- **Started**: 2026-11-26T05:00:00Z
- **Completed**: 2026-11-26T07:30:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_nonblocking-move4-batch-gate.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Move 4's batch gate stage (`scripts/orchestrate-batch-gate.sh`) already launched its complete
`verify-deploy.sh` battery detached, but a bounded `kill -0` wait immediately after the launch
blocked the consolidated report on that battery finishing — twice (Capture and Confirm
snapshots), costing the orchestrator repeated re-issued waits with nothing reportable in between.
This task removes that wait and makes the detached gate self-sufficient for everything it used to
guarantee: it now binds a red close's verdict to task status from its own tail, serializes its
own battery against a sibling session's via the existing `specs/.gate-lock` mutex, and warns
loudly if its write target vanishes under a reap window. The consolidated-output renderer gains a
three-way discriminator so "`batch_gate` absent" no longer conflates "trigger never fired" with
"battery still running detached."

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` — tail invocation of
  `orchestrate-close-status-bind.sh` (guarded, never strands the marker), a reap-window guard
  on the final state-file write, and a `specs/.gate-lock` serialization bracket around the
  Capture/Confirm battery with `GATE_MUTEX_HELD=1` exported while held.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` — 16 new cases
  (22-28, with sub-cases) covering the tail bind call, its failure tolerance, its dry-run
  absence, the reap-window warning, mutex acquire/release, the exported reentrancy flag, and
  fail-open on acquire failure. 65/65 total, including all 49 pre-existing cases unchanged.
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — Move 4's batch-gate
  paragraph replaced with a fire-and-forget `nohup ... &` launch, never awaited.
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` — the
  Batch Gate Stage Result section's gating condition is now a three-way precedence read
  (present / pending-marker-live / neither), with a pending-render line naming four result
  channels and a provisional-verdict statement, plus a new `close_battery_obligations`
  startup-scan sub-result.
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` — Executable Stage Body
  rewritten for the fire-and-forget launch with the tail bind folded in, a new Detachment
  Mechanics subsection, the Open Close Obligations section's new concurrency-resolution
  paragraph (gate-lock bracket, two rejected alternatives), a corrected readership claim, and a
  new Decisions Carried as Contract subsection.
- `agent-system/extensions/core/context/formats/return-metadata-file.md` — a new subsection
  recording that `metadata.batch_gate` is legitimately absent on the multi-task return-meta
  file, never backfilled.
- `agent-system/extensions/core/context/patterns/bounded-build-waiter.md` — the batch gate
  stage added as a second no-waiter-by-design conforming example.
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count` values (608/608
  exact after `generate-context-line-counts.sh --write`).

## Decisions

- A task can be reported `[COMPLETED]` and later demoted by a red close arriving after the
  report (and possibly after the session ends) — accepted by design; `specs/state.json` is the
  authoritative source from that point, stated explicitly in both the contract and the
  renderer's own pending-branch prose.
- Concurrency between two detached batteries is resolved by serialization via the existing
  `specs/.gate-lock` mutex (reusing `task-lock.sh gate-acquire`/`gate-release` and the
  `GATE_MUTEX_HELD` guest-reentrancy flag already wired into `verify-deploy.sh`/`run-all.sh`),
  not by skip-and-defer (forfeits coverage) or a marker-based wait (deadlocks).
- `.return-meta-multi-<session>.json` stays write-once; `metadata.batch_gate` is simply absent
  when the detached battery has not written back, never backfilled.
- A cleanly-completed detached battery appears in no later roster by design; its consequential
  output reaches an operator through three durable channels (the implicated task's own
  `records/close-battery-red.jsonl`, the `[COMPLETED]`-to-`[PARTIAL]` demotion, and the
  battery's own log).

## Plan Deviations

- **Task 1.2/1.3 (Phase 1) and Phase 2** altered: Phase 1's and Phase 2's source edits to
  `orchestrate-batch-gate.sh` (and their test coverage) were authored and verified together in
  one pass since both are fully sequential and touch the same file/adjoining regions. Each
  phase's own new cases are independently attributable (22-25 for Phase 1, 26-28 for Phase 2).
- **Task 3.3/3.4 (Phase 3)** altered: Phase 6's redeploy found `skill-orchestrate/SKILL.md` over
  its 27500B orchestrator context budget ceiling with the original inline detachment-mechanics
  prose (the file was already within 6 bytes of that ceiling before this task's edits). Resolved
  by trimming SKILL.md's paragraph to a minimal pointer plus the launch snippet and relocating
  the full explanation (plain-nohup requirement, `Bash(run_in_background: true)` prohibition,
  watchdog-reap boundary) to `context/contracts/batch-gate-stage.md`'s Detachment Mechanics
  subsection (already present from Phase 5). Final SKILL.md size: 27283B, under ceiling.
- **Task 6.8 (Phase 6)** altered: the first `verify-touched.sh` run exposed a real
  test-isolation bug in Phase 1/2's own new test cases (26-28 inherited ambient
  `GATE_MUTEX_HELD` from the calling environment rather than stripping it). Fixed with
  `env -u GATE_MUTEX_HELD` in `run_sut()`, confirmed against a deliberately contaminated
  environment, redeployed, and re-verified (65/65 held under the contamination scenario).

## Verification

- Build: N/A (shell scripts and markdown contracts)
- Tests: `test-orchestrate-batch-gate.sh` 65/65; `test-orchestrate-close-status-bind.sh` 12/12;
  `test-orchestrate-cycle-plan.sh` 472/472; `test-lint-postflight-boundary.sh` 6/6;
  `test-index-entries-schema.sh` 9/9; `test-context-reachability.sh` 15/15;
  `test-validate-return-meta.sh` 21/21. `generate-context-line-counts.sh --check` clean (608/608).
  `deploy-headless.sh` clean verify (41 checks, 0 failures). `verify-deploy.sh --only-gate 3,4`
  clean (3 checks, 0 failures; gate numbering confirmed live: gate3=doc-lint, gate4=task-reference
  lint). This dispatch's own scoped obligation, `verify-touched.sh` over this task's own touched
  paths, surfaced and this dispatch FIXED a real test-isolation bug (Cases 26-28 inherited
  ambient `GATE_MUTEX_HELD` rather than stripping it via `env -u`, reproducible only inside the
  real unnarrowed battery environment, fixed and confirmed). A re-run after the fix reported
  97/98 passed with one unrelated, reproducibly-flaky failure
  (`test-lint-state-writer-boundary.sh`, confirmed standalone-reliable 28/28 across 3 runs, not
  touched by this task, recorded as a non-blocking pre-existing issue). The complete gate set
  remains deferred to this orchestration's own close (Move 4's batch gate stage), per the Batch
  Gate Deferral directive, never independently run as this phase's own criterion.
- Files verified: Yes

## Impacts

- `/orchestrate` invocations no longer wait on the complete gate set before the consolidated
  report is emitted; the report may render a provisional "`[COMPLETED]`" that a later red close
  demotes. Operators should treat `specs/state.json`/`TODO.md` as authoritative over an
  already-emitted report under the pending render branch.
- Two sibling `/orchestrate` sessions' detached batteries now queue behind `specs/.gate-lock`
  instead of potentially running concurrently and unserialized against one tree.

## Follow-ups

- The genuine end-to-end observation (a real single-task implement-only `/orchestrate`
  invocation emitting its report with the battery still in flight) was not run inside this
  dispatch; it is left to the operator's next ordinary invocation, per the dispatch's own
  instruction not to claim it without having run it.
- `test-lint-state-writer-boundary.sh` has a pre-existing, load-sensitive flaky case
  (`--verbose` naming the read-only-open exempt reason for the explicit `'r'` mode) that
  surfaces only under concurrent/duplicate-scheduling load; confirmed standalone-reliable
  (28/28 across 3 runs) and unrelated to this task's touched files. Left unfixed as out of
  this task's declared scope.
- The standing suite/gate wall-clock-cost consumer record remains open and untouched by this
  task, by design (making the gate cheaper was explicitly out of scope here).

## References

- Plan: `specs/737_nonblocking_move4_batch_gate/plans/01_nonblocking-move4-batch-gate.md`
- Report: `specs/737_nonblocking_move4_batch_gate/reports/01_nonblocking-move4-batch-gate.md`
- Progress files: `specs/737_nonblocking_move4_batch_gate/progress/phase-{1..6}-progress.json`

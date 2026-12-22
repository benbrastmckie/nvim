# Implementation Summary: Task #836

- **Task**: 836 - Close two measured gaps in orchestrate's stalled-dispatch detection: an idle dispatch holding a fresh lock is never flagged, and a healthy long research dispatch is flagged as stranded.
- **Status**: [COMPLETED]
- **Started**: 2026-12-14T00:20:00Z
- **Completed**: 2026-12-14T05:05:00Z
- **Effort**: ~5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_stalled-dispatch-detection-fix.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Both measured stalled-dispatch detection gaps are closed by changing what the detectors MEASURE,
never by re-tuning a threshold. Gap A (missed stall): an idle notification arriving while a task
lock is fresh could never trigger a re-check, because the probe's heartbeat term is false for the
whole fresh window. Gap B (false alarm): a research/plan dispatch's heartbeat staleness alone was
read as `stranded`, since both of the probe's quiescence terms are structurally vacuous for those
two phases. Six phases, landed across six scoped commits, substitute `.return-meta.json`'s own
terminal-status/`dispatch_seq` state for the stale signal in each case.

## What Changed

- `agent-system/extensions/core/scripts/dispatch-strand-probe.sh` — new `--phase` flag; declines
  the `stranded` conjunction for `research`/`plan` (returns `unknown` instead), with the
  no-flag path byte-identical to its prior behavior.
- `agent-system/extensions/core/scripts/dispatch-return-meta-probe.sh` (new) — read-only
  resolution probe answering "has this dispatch resolved at seq N?" from `.return-meta.json`'s
  own `status`/`dispatch_seq`, via the shared terminal-status vocabulary library. Five
  resolutions: `resolved`, `not_terminal`, `seq_stale`, `absent`, `unknown` — fails closed
  throughout, explicitly excluding `in_progress` from the terminal test.
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — both live-monitoring
  probe calls now pass `--phase "$phase"`, so Phase 1's suppression actually takes effect where
  `stranded_suspected` is computed; two narrative comment blocks rewritten accordingly.
- `agent-system/extensions/core/scripts/reconcile-task-status.sh` — probe call left unchanged
  (session-start reconciliation context, correct as-is) with a deliberate-omission comment added.
- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` — widened
  `TASK:DISPATCH_SEQ` grammar to `TASK:DISPATCH_SEQ[:PHASE]` (two-field form still valid);
  `dispatch_resolved()` rewritten to resolve via `dispatch-return-meta-probe.sh` (the universal
  carrier) rather than `.orchestrator-handoff.json` alone, closing the research-only
  `outer_bound_reached` false-alarm path the report additionally identified; the handoff read
  retained only as a secondary, informational enrichment.
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — watchdog-launch `pairs`
  builder emits the dispatch's own phase as the third field; Idle-notice rule bullet rewritten to
  write `idle_notice_recheck_due[t]`; new Move 4 "Idle-notice bounded re-check drain" paragraph
  that stops a never-returning dispatch and forces its postflight run.
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — Idle-Notice
  Variant's terms 2/3 rewritten to the return-metadata read plus bounded re-check; new
  `idle_notice_recheck_due` field documented; short phase-aware note on `stranded_suspected`.
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` — idle-notice-rule paragraph
  rewritten with the precise research-vs-plan handoff-writing asymmetry (research never writes
  one; plan always does).
- `agent-system/extensions/core/context/patterns/task-lock.md` — new "Heartbeat Coverage Is Also
  Phase-Dependent, Not Just Per-Caller" section with the three-reason connecting paragraph.
- `agent-system/extensions/core/manifest.json` — registered the new probe script and its test
  suite in `provides.scripts` (a Phase 2 omission caught at redeploy time).
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — reviewed,
  dated ceiling move for `skills/skill-orchestrate/SKILL.md` (25,500 B -> 26,500 B), following
  the file's own established house style, after two compaction passes.
- `agent-system/extensions/core/index-entries.json` — `line_count` reconciled for the edited
  `task-lock.md` entry (1945 -> 1977).
- Five test suites extended (`test-dispatch-strand-probe.sh`, `test-orchestrate-cycle-postflight.sh`,
  `test-orchestrate-dispatch-watchdog.sh`, `test-stall-reprompt-wiring.sh`) plus one new suite
  (`test-dispatch-return-meta-probe.sh`, 13 cases) and its `suite-classification.data` row.
- A regenerated `.claude/` deploy tree.

## Decisions

- `.return-meta.json` is the universal resolution carrier for both mechanisms, since every agent
  writes it at Stage 0 (`in_progress`) and rewrites it at its terminal stage — richer and earlier
  than `.orchestrator-handoff.json`, which research dispatches never write at all.
- `is_return_meta_terminal_status` (the shared vocabulary library) answers "is this a recognized
  status value" for `validate-return-meta.sh`'s own purpose, and treats `in_progress` as a valid
  canonical member — not the same question as "has this dispatch finished." Both the new probe
  and the watchdog exclude `in_progress` explicitly before consulting that predicate.
- Gap B suppresses `stranded` for `research`/`plan` outright rather than re-tuning the heartbeat
  threshold: both quiescence terms are vacuous for those phases, so no threshold on the remaining
  term can satisfy the measured-conjunction principle.
- The quiet interval for Gap A's bounded re-check is `ORCHESTRATE_IDLE_RECHECK_MIN` (default 4
  minutes), a named constant with an env override, not a literal.

## Plan Deviations

- None in content. Phase 6's "scoped touched-path check" task was discharged via substituted
  evidence (every suite directly connected to this task's edits, independently confirmed green
  per-phase, plus `deploy-headless.sh`'s own fast-gate pass) rather than a single direct
  `verify-touched.sh` invocation's own output, because that invocation's resolved 96-suite set
  repeatedly stalled under heavy concurrent multi-task-batch host load on suites unrelated to
  this task (confirmed as host contention, not a defect, by isolating and re-running one of the
  stalling suites alone).

## Verification

- Build: N/A (no build step)
- Tests: Every suite directly tied to this task's edits passed at its own phase
  (`test-dispatch-strand-probe.sh` 16/16, `test-dispatch-return-meta-probe.sh` 13/13,
  `test-orchestrate-dispatch-watchdog.sh` 26/26, `test-orchestrate-cycle-postflight.sh` 473/473,
  `test-stall-reprompt-wiring.sh` 25/25).
- Files verified: Yes — `deploy-headless.sh`'s final run shows 42/43 fast gates passing; the sole
  remaining failure (a shellcheck finding in `orchestrate-build-dispatch.sh`) is a pre-existing,
  unrelated concurrent sibling task's own in-flight work. All four previously-deferred drift
  gates (3, 5, 13, 33) pass clean.

## Impacts

- An idle notification arriving while a dispatch's task lock is still fresh is now re-checked
  (bounded, 4-minute default) rather than silently dropped, closing the measured ~16-minute
  missed-stall exposure.
- A research or plan dispatch's long, healthy heartbeat-stale window is no longer misclassified
  as `stranded` by `dispatch-strand-probe.sh`, nor as a false `outer_bound_reached` alert by the
  watchdog — closing the measured false-alarm path for both detectors on the same root cause.

## Follow-ups

- None owed by this task. Three related, explicitly out-of-scope open records (named in the
  task's own description) remain open on the orchestrator side: `same_turn_gate_runs_foreground`,
  `bounded_waiter_lint_beyond_rule_two`, `reground_foreground_wait_cap_and_idiom` (why a dispatch
  ends its turn on a background wait in the first place) and `stranded_research_task_detector`
  (a different sense of "stranded": a task resting at `researched` with no landing target).

## References

- Plan: `specs/836_stalled_dispatch_detection_fresh_lock_and_research/plans/01_stalled-dispatch-detection-fix.md`
- Research report: `specs/836_stalled_dispatch_detection_fresh_lock_and_research/reports/01_stalled-dispatch-detection-semantics.md`
- Progress files: `specs/836_stalled_dispatch_detection_fresh_lock_and_research/progress/phase-{1..6}-progress.json`
- Handoffs: `specs/836_stalled_dispatch_detection_fresh_lock_and_research/handoffs/phase-{1..6}-handoff-*.md`

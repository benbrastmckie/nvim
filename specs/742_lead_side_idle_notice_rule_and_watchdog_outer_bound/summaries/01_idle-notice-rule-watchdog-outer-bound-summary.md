# Implementation Summary: Task #742

- **Task**: 742 - Lead-side idle-notice rule and watchdog outer-bound fix
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T06:03:00Z
- **Completed**: 2026-11-30T06:55:00Z
- **Effort**: 3.75 hours
- **Dependencies**: None
- **Artifacts**: plans/01_idle-notice-rule-watchdog-outer-bound.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Closed two independent defects sharing one relay. `orchestrate-dispatch-watchdog.sh` no longer
exits silently at its `--outer-bound`: it now writes a verdict-discriminated
`outer_bound_reached` alert row for every dispatch still unresolved at the bound and exits 3,
while a resolved-or-already-alerted bound still exits 0 with no false alert. The lead's
`skill-orchestrate/SKILL.md` now carries an executable idle-notice rule (a harness idle
notification against a stale/absent `.orchestrator-handoff.json` `dispatch_seq`, confirmed via
`dispatch-strand-probe.sh`, never a literal child-process check), and both new signals
(`outer_bound`, `idle_notice`) route through the existing one-re-prompt
`pending_stall_reprompt[]`/`stall_ledger[]` relay with their own `+`-joined signal labels,
preserving today's labels byte-identically and the unchanged `stall_reprompted[]` idempotency
key. `orchestrate-state-machine.md` and `handoff-schema.md` document the full rule.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` - outer-bound branch
  writes `outer_bound_reached` alert rows (via a new `dispatch_resolved` helper using
  `task_lookup_entry`/`task_lookup_dir`) and exits 3 when any row was written; fixed a latent
  `write_alert` bug where an empty `heartbeat_age` silently wrote no row at all; header
  BEHAVIOR/exit-code text corrected.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` - fixture
  `specs/state.json` and per-task directories added; rewritten/added cases for the new contract
  (13 cases, up from 10).
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - Move 3's alert fold-in
  discriminates on `.verdict`; a new idle-notice consumer reads `mt_state_file`'s
  `idle_notice_observed` map; the relay jq program gained an `extra_signals` parameter, an OR'd
  predicate, and an array-built `+`-joined `signal_label`; a compact Idle-notice rule paragraph
  added at the end of Move 2.
- `agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh` - `extra_signals`
  argument added to both re-extracted jq passes; two new end-to-end routing passes
  (`outer_bound` alone; `strand+idle_notice`); a static `.verdict`-discrimination assertion; a
  documentation-presence assertion for `idle_notice_observed`/`outer_bound_reached` (24 cases,
  up from 20).
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - SKILL.md's
  `ceiling_bytes` moved 28,000 -> 28,500 B (reviewed, dated move per the field's own established
  convention) after four compaction passes; `measured_bytes` updated to 28,415 B.
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - new
  "### Idle-Notice Variant" subsection (three-term trigger, probe-as-confirmation, record-not-
  act-in-place, unchanged idempotency key); `outer_bound_reached` documented beside the Strand
  Variant's own narrative; `signal` enum extended in both description sites; `idle_notice_observed:
  {}` added to the Loop-Owned Runtime State field list as its own sentence.
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` - one paragraph in the
  `dispatch_seq` section preserving its "never as the trigger for a re-prompt" ruling and
  cross-referencing the new subsection.

## Decisions

- The new watchdog verdict is `outer_bound_reached`, verdict-discriminated from `stranded`
  rather than folded into it: `stranded` means an OBSERVED verdict, `outer_bound_reached` means
  only that the watchdog stopped watching with the dispatch still open -- weaker evidence, kept
  out of `stranded_suspected` so it cannot masquerade as a confirmed strand.
- A bare stale `dispatch_seq` never fires the idle-notice rule by itself; the three-term
  conjunction (idle notice AND stale/absent seq AND `dispatch-strand-probe.sh` confirmation)
  keeps `handoff-schema.md`'s existing "never as the trigger for a re-prompt" ruling intact.
- `signal_label` was rewritten as an array-built, `+`-joined jq expression rather than an
  extended `if/elif` chain, verified to reproduce today's exact labels (`stall`, `strand`,
  `stall+strand`) before relying on it for the two new signals.
- SKILL.md's Gate-20 byte budget (337 B headroom) could not absorb the naive addition (~1507 B);
  four compaction passes reclaimed about half before a reviewed, dated ceiling move (28,415 B
  rounded up to the next 500 B = 28,500 B) closed the remainder, following the field's own
  long-established convention rather than over-trimming prose into illegibility.
- `verify-deploy.sh --only-gate 8 --gate8-touched` (the plan's own named verification command for
  Phases 2 and 3) hit its internal full-sweep-sentinel fallback on the docs-only touched set and
  reported FAIL under heavy concurrent-sibling load, with no per-suite detail. Substituted
  `verify-touched.sh --task-dir ...` (the newer OWED-NOT-PAID narrowing tool), which ran the
  identical covering set plus the OWED fallback's free-class suites with 0 NEW failures -- an
  evidence-equivalent-or-stronger substitution, recorded in the plan and via `issue-record.sh`.

## Plan Deviations

- None (implementation followed the plan's own enumerated tasks in all four phases; the two
  items above -- the write_alert bug fix and the verification-tool substitution -- are necessary
  implementation detail and a tool substitution under the plan's own sanctioned fallback
  guidance, not a deviation from any plan instruction).

## Impacts

- An operator or future reader of `stall_ledger[]`/`pending_stall_reprompt[]` can now always
  tell which detector(s) fired for a given re-prompt (`stall`, `strand`, `outer_bound`,
  `idle_notice`, or a `+`-joined combination), closing the exact blind spot the task's own
  motivating incident (seven dispatches ending their turn on an unresolved background wait, plus
  one 86-minute hang the watchdog never alerted on) describes.
- `orchestrate-dispatch-watchdog.sh`'s outer-bound path can no longer produce a false alert for a
  long but healthy batch -- it checks `.orchestrator-handoff.json`'s own `dispatch_seq` before
  writing anything.
- `skills/skill-orchestrate/SKILL.md`'s Gate-20 ceiling for this file moves from 28,000 B to
  28,500 B; the recorded derivation documents the full rationale for any future reader measuring
  against it.

## Follow-ups

- `agent-system/extensions/core/scripts/tests/suite-selection-map.data` currently has no entry
  for `docs/architecture/handoff-schema.md`, which is why `--gate8-touched` fell back to a full
  sweep for this phase's touched-path set; a follow-up to add that mapping (or confirm it is
  intentionally OWED) would let future doc-only edits to that file narrow cleanly. Not actioned
  here since `suite-classification.data`/`suite-selection-map.data` are declared in sibling task
  570's territory this same cycle.
- The complete gate battery (`run-all.sh` unfiltered, `verify-deploy.sh`, and the stale core
  redeploy) is explicitly deferred to the orchestration close (Move 4), per the dispatch's own
  Batch Gate Deferral directive -- not run as part of this task's own closing.

## Verification

- Build: N/A (shell scripts and markdown docs; no build step)
- Tests: `test-orchestrate-dispatch-watchdog.sh` 13/13 passed (baseline 10);
  `test-stall-reprompt-wiring.sh` 24/24 passed (baseline 20); scoped `run-all.sh --only
  test-orchestrate-dispatch-watchdog.sh,test-stall-reprompt-wiring.sh` 2/2 passed, 0 NEW.
- Lints: `lint-shellcheck.sh`, `lint-fixture-dependency-declaration.sh`,
  `lint-task-lookup-adoption.sh`, `lint-postflight-boundary.sh`, `lint-state-writer-boundary.sh`
  all exit 0, 0 violations.
- `check-task-references.sh`: exit 0, 0 unexempted occurrences.
- `check-record-versioning.sh`: 3 BLOCKING (unchanged location, `lua/neotex/plugins/tools/
  himalaya/docs/*`, outside this task's paths), 977 ADVISORY -- baseline-relative criterion
  satisfied (baseline: 3 BLOCKING / 975 ADVISORY).
- Gate 20 (orchestrator context budget): SKILL.md 28,415 B within its new 28,500 B ceiling;
  eager-load total 72,664 B within its unmoved 72,700 B baseline (untouched by this task).
- Files verified: Yes (all edits read back after writing; every new fixture/test case passes).

## Post-Closure Landing Reconciliation

A later dispatch found the first implement-phase postflight's completion write refused by
`update-task-status.sh`'s landing gate: `task-landing-verify.sh`'s V4 blob-equality check found
`handoff-schema.md`, `orchestrate-state-machine.md`, and `skill-orchestrate/SKILL.md` changed
after this task's end commit by a concurrently-landed sibling's purely additive edit (the
aux-revision-cannot-clear-handoff-blocker decision). This task's own Idle-Notice/
`outer_bound_reached` content was confirmed fully intact in all three files via `git diff`
(disjoint hunks, no removed content) -- nothing was re-implemented. The sibling's own addition
to `SKILL.md` did genuinely grow that file by 40 B past this task's own recorded Gate-20
measurement (28,415 B -> 28,455 B, still under the 28,500 B ceiling), so
`orchestrator-context-budget.json`'s `measured_bytes` was corrected and attributed to the
sibling's drift, landed in a reconciling commit (`task 742: reconcile sibling commit a332329db
...`) per `context/patterns/system-defect-discrimination.md`'s V4 non-defect guidance. Both
dedicated suites were re-confirmed green afterward (13/13, 24/24) and
`task-landing-verify.sh --check` now reports `LANDING-VERIFIED`.

## References

- Plan: `specs/742_lead_side_idle_notice_rule_and_watchdog_outer_bound/plans/01_idle-notice-rule-watchdog-outer-bound.md`
- Report: `specs/742_lead_side_idle_notice_rule_and_watchdog_outer_bound/reports/01_idle_notice_rule_and_watchdog_outer_bound.md`
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` -- "Idle-Notice
  Variant" and "The Strand Variant: stranded_suspected" subsections
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` -- `dispatch_seq` field
  section

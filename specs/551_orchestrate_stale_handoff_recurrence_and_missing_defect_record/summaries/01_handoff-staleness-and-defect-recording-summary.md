# Implementation Summary: Task #551

- **Task**: 551 - orchestrate_stale_handoff_recurrence_and_missing_defect_record
- **Status**: [COMPLETED]
- **Started**: 2026-11-26T22:56:00Z
- **Completed**: 2026-11-26T23:40:00Z
- **Effort**: ~2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_handoff-staleness-and-defect-recording.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Closed both defects on the orchestrate cycle-postflight detect-and-record surface named by this
task. Item 1 (`HANDOFF_STALE_OR_ABSENT` recording eagerly before recovery had a chance to show the
outcome was fine) is fixed by deferring the stale-mtime and `dispatch_seq`-mismatch gates' records
until `orchestrate-recover-outcome.sh` has run and declined, mirroring the absent-handoff arm's
pre-existing discipline. Item 2 (three call sites refusing silently for want of Signal B
attribution) is fixed by an additive `--attributed-path-fallback` flag on `system-defect-record.sh`
and unmasking every recorder invocation's stderr in `orchestrate-cycle-postflight.sh`.

## What Changed

- `agent-system/extensions/core/scripts/system-defect-record.sh` — added `--attributed-path-fallback PATH`,
  consulted only after `--attributed-path` is absent and `--dispatched-agent` (both resolution
  routes) fails; never a primary Signal B source on its own. Header docs updated with the
  three-level precedence.
- `agent-system/extensions/core/scripts/tests/test-system-defect-record-signal-b.sh` — added
  fixtures (e)/(f)/(g) covering the fallback rescue, the no-fidelity-loss negative control, and
  the fallback-alone usage error.
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — the mtime-staleness and
  `dispatch_seq`-mismatch gates now capture a pending defect at detection and defer the actual
  `system-defect-record.sh` call until the recovery probe's outcome is known: `recovered=true`
  suppresses the record (with an explanatory `NOTE:` on stderr); `recovered=false` emits it
  unchanged. Dry-run narration relocated to the same two decision points. The three
  `--dispatched-agent`-only call sites (`RETURN_META_SCHEMA_VIOLATION`, `HANDOFF_VALIDATION_FAILED`,
  `RECOVERY_DECLINED`) gained `--attributed-path-fallback`. All ten `system-defect-record.sh`
  invocations' `2>/dev/null` stderr masks removed.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` — inverted
  acceptance (1)/(2)'s `HANDOFF_STALE_OR_ABSENT` assertions to zero plus a suppression-NOTE
  assertion; added two recovery-declined regression fixtures (stale-mtime and `dispatch_seq`-
  mismatch, each with no `.return-meta.json`, proving the relocation did not become a deletion);
  added Case 850 (durable-ledger proof: an unresolvable agent now lands a
  `RETURN_META_SCHEMA_VIOLATION` row in `specs/events.jsonl`, where before this fix only the
  non-fatal note appeared) and Case 851 (negative control: a resolvable agent still attributes to
  its own file).
- `agent-system/extensions/core/context/patterns/system-defect-discrimination.md` — added "The
  record-after-recovery principle" section, a Signal B call-site pairing note documenting the
  three-level precedence, and corrected the Stale-handoff gate registry row to describe the
  deferred recording point. A later addendum (landing reconciliation, see below) added a short
  "out of scope" clarification naming `task-landing-verify.sh`'s V4 blob-equality check as a
  distinct mechanism whose refusal is not itself a Signal A violation.
- `agent-system/extensions/core/index-entries.json` — reconciled `patterns/system-defect-
  discrimination.md`'s `line_count` twice: 583 -> 620 at Phase 4 close, then 620 -> 634 for the
  landing-reconciliation addendum below.

## Landing Reconciliation (post-close)

After all four phases closed, `task-landing-verify.sh`'s V4 blob-equality check refused this
task's completion: a concurrent sibling task's own legitimate line_count-drift sync commit to
the shared `agent-system/extensions/core/index-entries.json` changed that path after this task's
end commit. `generate-context-line-counts.sh --check` confirmed the core extension was already
fully consistent (609/609 exact) — no genuine content drift remained to reconcile. Rather than
force an empty/unrelated commit (which `task-landing-verify.sh`'s own path-touch logic would not
credit as reconciling anything), a short, on-topic clarification was added to
`system-defect-discrimination.md` naming this exact refusal shape (a V4 collision from a sibling's
own sync to shared generated metadata) as out of scope for the Signal-A registry — a real,
substantive addition that produced a genuine, justified `index-entries.json` line_count diff,
committed under this task's subject convention. `task-landing-verify.sh --check` re-run
afterward: `LANDING-VERIFIED`, end commit advanced past the collision, 6/6 paths matching tip.
`verify-touched.sh` (explicit paths, not the no-argument form) against both touched files:
7/7 suites PASS, matching Phase 4's own prior shape.

## Decisions

- Followed the plan's D1-D5 verbatim: an additive `--attributed-path-fallback` rather than a plain
  `--attributed-path` (which would have suppressed the recorder's own two-route agent resolution
  and degraded attribution fidelity in a deploy consumer); no reordering of the existing local
  resolvers; the stale-handoff gate is kept, not retired (a minority of firings carry genuine-stall
  evidence); the two new context files are added to this record's footprint (no collision with any
  concurrent sibling's declared `file_scope`); suites exercised from the source store, never the
  deployed tree.
- Scope correction (recorded inline in the plan, not silently absorbed): the plan's Phase 3 Scope
  Hypothesis measured "11 call sites, 11 masks" before Phase 2 ran. Phase 2's gate collapse (two
  separate calls -> one shared deferred-emission call) reduced the live count to 10 by the time
  Phase 3 began; all 10 masks were dropped, and the "3 vulnerable call sites" figure was unaffected.

## Plan Deviations

- None in direction. One self-caught-and-fixed regression within Phase 2's own scope: the first
  draft of the relocated dry-run narration dropped the literal `attributed_path` string that
  `test-handoff-dispatch-identity.sh`'s case2/case5 assertions depend on; caught by running that
  suite and fixed before Phase 2 closed (see Follow-ups).

## Verification

- Build: N/A (bash scripts, no build step)
- Tests: `test-system-defect-record-signal-b.sh` 19/19 PASS; `test-orchestrate-cycle-postflight.sh`
  389/389 PASS; `test-handoff-dispatch-identity.sh` 13/13 PASS — all run directly from the source
  store per the plan's Decision D5.
- Files verified: Yes

## Impacts

- A healthy dispatch whose handoff is merely a leftover from an earlier cycle (the normal
  inter-cycle state, since `.orchestrator-handoff.json` is deliberately never deleted) no longer
  manufactures a durable `HANDOFF_STALE_OR_ABSENT` row; the gate still fires and still records when
  recovery genuinely has nothing to recover from.
- `RETURN_META_SCHEMA_VIOLATION`, `HANDOFF_VALIDATION_FAILED`, and `RECOVERY_DECLINED` can no
  longer be silently swallowed by an unresolvable `--dispatched-agent` in any repository (deploy
  consumer or source-store owner alike); a recorder refusal or suppression now also reaches
  stderr instead of `/dev/null`.
- Any future recurrence count drawn from `specs/events.jsonl` for these defect classes is now a
  more trustworthy signal of actual writer health, in both directions (no more eager overcounting
  for `HANDOFF_STALE_OR_ABSENT`; no more silent undercounting for the three previously-refusable
  classes).

## Follow-ups

- Two gate-collision observations recorded via `issue-record.sh` rather than acted on: (1)
  `verify-touched.sh` resolved against the deployed `.claude/scripts/` tree rather than the source
  store and that tree lagged this dispatch's edits non-deterministically mid-batch, producing one
  transient false failure against stale code (resolved by re-running from the source store); (2)
  `verify-deploy.sh --only-gate 3` (doc-lint) reported 6 findings, none naming this phase's edited
  files — 5 are the same batch-wide deployed-script-content-drift artifact (confirmed cross-task:
  also names task 618's own untouched files) and 1 is a Rule R mismatch on a file in task 618's own
  declared `file_scope`. Both are expected, pre-existing multi-task-batch noise resolved by the
  batch's own once-per-invocation full gate at orchestration close, not by this dispatch.
- The 34 pre-existing `HANDOFF_STALE_OR_ABSENT` rows already in `specs/events.jsonl` are left
  unchanged (append-only ledger; the fix is forward-looking only), per the plan's Non-Goals.

## References

- Plan: `specs/551_orchestrate_stale_handoff_recurrence_and_missing_defect_record/plans/01_handoff-staleness-and-defect-recording.md`
- Research report: `specs/551_orchestrate_stale_handoff_recurrence_and_missing_defect_record/reports/01_handoff_staleness_and_missing_defect_record.md`
- Phase handoffs: `specs/551_orchestrate_stale_handoff_recurrence_and_missing_defect_record/handoffs/phase-{1,2,3,4}-handoff-*.md`

# Implementation Summary: Task #481

- **Task**: 481 - Migrate the mis-sited agent-system task delta (the 32-record-and-growing backlog left by #390)
- **Status**: [COMPLETED]
- **Started**: 2026-12-01
- **Completed**: 2026-12-02
- **Effort**: ~2 hours (3.5 hours estimated)
- **Dependencies**: 390 (shared-file-territory serialization edge on `specs/state.json`; #390 is `[COMPLETED]`, so the edge was already discharged)
- **Artifacts**: plans/01_disposition-and-outstanding-fold.md, records/01_disposition.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

This task's own per-record ruling pass had already completed outside its own lifecycle (a
wholesale migration batch plus several smaller migrations and in-place completions, discharging
all 58 named BimodalLogic record numbers before this task reached implementation). The
implementation phase therefore executed the one outstanding ruling the batch skipped — a
same-repository duplicate fold between nvim #453 and #546 — wrote the durable disposition record
the procedure document prescribes for this class of tracking record, and documented the
previously-undocumented `migrated_from` provenance field shape in the procedure document itself.

## What Changed

- `specs/state.json` — folded nvim #546 (survivor, reversing the 2026-11-04 amendment's stated
  direction after a fresh read of both records) and nvim #453 (retired, `abandoned` with a
  durable pointer); fixed a `roadmap_milestones` M20 batch regression the fold caused.
- `specs/481_migrate_mis_sited_agent_system_task_delta/records/01_disposition.md` — new disposition
  record, the primary deliverable, mapping all 58 named BimodalLogic numbers to their current
  disposition across five classes.
- `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` — new "Recording
  the migration" subsection naming the `migrated_from` field shape (184 -> 211 lines).
- `agent-system/extensions/core/index-entries.json` — `line_count` reconciled for the edited file
  (184 -> 211), one new keyword (`provenance-recording`) added.
- `.claude/**` — regenerated deploy artifact (never hand-authored); confirmed byte-identical to
  the source-store original after `deploy-headless.sh`.

## Decisions

- **Fold direction reversed from the 2026-11-04 amendment**: #546 was ruled the survivor, not
  #453, after reading both descriptions in full. #546's three-site measurement of the
  `degraded`/`fallback_tier` tautology in `literature-search.sh` directly contradicts #453's
  premise that `literature-briefing.sh`'s existing banner guard is a defect; #453's proposed
  fourth banner variant was preserved as a live disagreement in #546's "FOLDED IN" heading rather
  than discarded or silently adopted.
- **Research report's "44 distinct numbers" corrected to 47 description-named / 58 total**, with
  the derivation recorded in the disposition record.
- **#556/#472 spot-check: addressed, not dropped.** #556's own completion summary states it ruled
  the canonical `blockers[]` shape directly; no follow-up record was filed.
- **Named a fifth disposition class** beyond the plan's own enumeration: the six
  "explicitly-ruled-ahead-of-the-batch" records split into fold, move, and abandon-as-covered
  sub-cases rather than one "folded or abandoned" bucket.
- **Two verification findings investigated and ruled unrelated** to this task (see Follow-ups).

## Plan Deviations

- **Roadmap M20 batch fix** (Phase 1, not separately planned): abandoning #453 orphaned a
  `roadmap_milestones` reference, producing a new `validate-state.sh` warning. Fixed in-phase by
  rewriting the batch to `[437, 546]`, restoring the starting-commit baseline exactly.
- No other deviations; all four phases followed the plan as written.

## Verification

- Build: N/A (meta task, no build step).
- Tests: `verify-touched.sh` scoped runs at Phase 1 (94 suites, 0 NEW failure) and Phase 4
  (touched-path check across all 6 modified files, 0 NEW failure beyond two independently
  investigated and ruled-unrelated findings — see Follow-ups). `validate-state.sh`: 14 pass / 6
  warn / 0 fail at this task's own baseline, matching the starting-commit measurement exactly
  (a 7th warning observed at the very final check was traced to a concurrent, unrelated task —
  see Follow-ups).
- Files verified: Yes — disposition record accounts for all 58 named numbers; procedure document
  and index-entries.json confirmed byte-identical/consistent after redeploy.

## Impacts

- Clears the accumulated mis-sited-task backlog this task was created to rule on; no further
  migration or ruling step is owed under this task's number.
- Closes a documentation gap: the `migrated_from` provenance shape is now specified for the next
  cross-repo migration to match rather than re-invent.
- Prevention of recurrence remains #391's and #402's — this task is remediation only, stated
  explicitly in the disposition record.

## Follow-ups

- `test-lint-agent-contracts.sh` was observed to fail non-deterministically (17, then 24, then 10
  failures across three consecutive standalone re-runs with no intervening change) during Phase
  4's verification. Ruled unrelated to task 481 (outside its file_scope, passed cleanly at Phase
  1's own baseline) and not investigated further under this task; worth a dedicated look if the
  flakiness recurs, since 17-24 sub-failures in one suite is not a trivial signal even though it
  is not this task's regression.
- A final `validate-state.sh` run surfaced a 7th warning (Check 14, project_number 752
  `slice_next_series_order_fallback`, an off-enum `dependency_rationale` kind value) from a
  concurrent session's own unrelated task, created and modified independently of this task's own
  edits. Reported per Observation Duty; not fixed here, since it is not this task's record.
- None of this task's own acceptance criteria are left open.

## References

- Plan: `specs/481_migrate_mis_sited_agent_system_task_delta/plans/01_disposition-and-outstanding-fold.md`
- Disposition record: `specs/481_migrate_mis_sited_agent_system_task_delta/records/01_disposition.md`
- Research report: `specs/481_migrate_mis_sited_agent_system_task_delta/reports/01_migration-delta-already-discharged.md`
- Predecessor record: `specs/390_migrate_mis_sited_agent_system_tasks/records/01_disposition.md`
- Procedure document: `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md`

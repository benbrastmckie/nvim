# Implementation Summary: Task #473

- **Task**: 473 - Strip record-versioning language from the boundary-owned architecture docs
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T04:53:00Z
- **Completed**: 2026-12-01T06:15:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_strip-record-versioning-architecture-docs.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Rewrote 43 of the 45 record-versioning occurrences the mechanical detector found across five
core architecture documents (`handoff-schema.md`, `orchestrate-state-machine.md`,
`batch-admit-schema.md`, `extension-system.md`, `orchestrate-cycle-postflight.md`), restating
each offending phrase's surrounding assertion in the present tense rather than relative to an
unstated past. The remaining 2 occurrences (both the live engine term `withdrawn` in
`handoff-schema.md`) are accepted residuals, attributed in the plan's Deferral Ledger under
Decision 4 rather than renamed or silently skipped. The source store was redeployed to
`RESULT=landed_verify_clean`, and the three `handoff-schema.md` co-claimant tasks (518, 571, 735)
were ordered onto this record via `dependencies[]` edges rather than excluded.

## What Changed

- `agent-system/extensions/core/docs/architecture/extension-system.md` — 2 rewrites (Category B:
  `unmerge_settings()` table cell, overwrite-vs-merge tracking-data hazard)
- `agent-system/extensions/core/docs/architecture/orchestrate-cycle-postflight.md` — 1 rewrite
  (Category A: unified Move 3 call site, dropped the parenthetical naming the consolidated sites)
- `agent-system/extensions/core/docs/architecture/batch-admit-schema.md` — 12 rewrites (Category
  A/B mix: "no longer defers/blocks" admission-rule family restated positively; "previously-lowest"
  restated as "lowest"; two cross-session-blindness gap claims restated as present-tense statements
  of what the verdict now carries)
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` — 15 rewrites plus 2 accepted
  residuals (the deleted-nested-form-writer / consolidated-Move-3-call-site cluster restated to
  state the present arrangement directly; `withdrawn` at lines 325/333 deferred per Decision 4 —
  live engine vocabulary mirrored in `scripts/orchestrate-cycle-plan.sh`, not renamed)
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — 13 rewrites,
  including a heading rename (`No Longer Exit` → `Dispatch Rather Than Exit`) and its 2 in-file
  cross-references
- `specs/state.json` / `specs/TODO.md` — three ordering edges: 518, 571, and 735 each gained a
  `dependencies[]` entry naming 473
- `specs/473_strip_record_versioning_from_architecture_docs/plans/01_strip-record-versioning-architecture-docs.md`
  — gained the Phase 1 Re-measurement block, the Phase 6 Closing Measurement block, and 2
  Deferral Ledger rows
- The deployed `.claude/` tree — regenerated via `deploy-headless.sh` (`RESULT=landed_verify_clean`)

## Decisions

- All five in-scope files were claimed by this record; the 468-era boundary-owned set (431,
  374, 378, 387, 420, 428, 438, 450) is no longer in `active_projects[]` (431 `completed`, the
  rest absent), leaving `handoff-schema.md`'s three co-claimants (518, 571, 735, all
  `not_started`) as the only live overlap, resolved by ordering rather than exclusion.
- `withdrawn` is live engine vocabulary (mirrored in `scripts/orchestrate-cycle-plan.sh`'s own
  `--team`/`--team-size` error message) and was not renamed; the two occurrences are accepted
  residuals in the Deferral Ledger.
- No `version-ok` marker was applied anywhere; no supersession table, disposition mapping, or
  `(v1 Decision N)` attribution was introduced.
- Every verification criterion read the detector's printed `N BLOCKING, M ADVISORY` summary line,
  never its exit status (the detector exits 0 on an advisory-only result).

## Plan Deviations

- Phase 6's Scope Hypothesis expected an empty Deferral Ledger at closing; the final ledger
  carries 2 rows (both admissible under the plan's own acceptance bar — see the Phase 6 Closing
  Measurement block).

## Verification

- Build: N/A
- Tests: Passed — all 10 mapped suites across the five touched paths passed clean (confirmed
  twice for `orchestrate-state-machine.md`'s 8 mapped suites after an initial transient flake did
  not reproduce on re-run or standalone invocation); `extension-system.md`'s OWED free-cost-class
  fallback (102 suites) showed one different, non-reproducing flaky-suite failure on each of 3
  repeated runs, each confirmed passing standalone and unrelated to this task's edits — deferred
  to the once-per-batch close via the existing owed record
- Files verified: Yes — `check-record-versioning.sh` reports `0 BLOCKING, 2 ADVISORY` over
  `agent-system/extensions/core/docs/architecture` (both survivors attributed); `deploy-headless.sh`
  reported `RESULT=landed_verify_clean`; the deployed mirror was spot-checked byte-identical to
  source on the rewritten heading hunk

## Impacts

- Future readers of these five architecture docs see present-tense assertions about current
  engine behavior rather than draft-history narration, with no loss of the underlying claims.
- Tasks 518, 571, and 735 (all `not_started`, all touching `handoff-schema.md`) now run after
  this record, authoring their own work against the cleaned text rather than racing it.
- The repository-wide sweep (941 advisory findings outside these five files, plus 3 repo-wide
  BLOCKING findings) remains untouched, as declared in the plan's Non-Goals.

## Follow-ups

- None within this record's scope. The repository-wide sweep and `system-overview.md` (zero
  findings) remain explicit Non-Goals for a future record.

## References

- Plan: `specs/473_strip_record_versioning_from_architecture_docs/plans/01_strip-record-versioning-architecture-docs.md`
- Progress files: `specs/473_strip_record_versioning_from_architecture_docs/progress/phase-{1..6}-progress.json`
- Phase 6 handoff: `specs/473_strip_record_versioning_from_architecture_docs/handoffs/phase-6-handoff-20261201T061500Z.md`
- Issue log: `specs/473_strip_record_versioning_from_architecture_docs/issues.jsonl`

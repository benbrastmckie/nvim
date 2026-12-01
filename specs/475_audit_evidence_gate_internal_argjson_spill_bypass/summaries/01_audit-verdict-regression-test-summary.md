# Implementation Summary: Task #475

- **Task**: 475 - Audit-evidence gate internal --argjson spill bypass
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T01:30:00Z
- **Completed**: 2026-12-01T01:52:00Z
- **Effort**: ~30 minutes
- **Dependencies**: 435 (serializing-only file-territory edge; no content dependency)
- **Artifacts**: plans/01_audit-verdict-regression-test.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The task's original premise -- that the audit-evidence gate's internal jq calls pass the whole
`--audit-verdict` as a single oversized `--argjson` argument -- was already false at implement
time: all three gate call sites in `agent-system/extensions/core/scripts/state-write.sh` (lines
794, 926, 978) bind the normalized verdict via `--slurpfile verdicts
"$AUDIT_VERDICT_NORMALIZED_FILE"`, confirmed by re-reading the source store immediately before
editing, as the plan's Phase 1 first task required. The implementation therefore carried no
`state-write.sh` change and instead closed the regression-test gap the plan identified: neither
spill suite exercised `--audit-verdict` at all.

## What Changed

- `agent-system/extensions/core/scripts/test-state-write-large-payload.sh` -- added one new
  regression case ("Case G") plus a case-local NDJSON verdict-fixture generator
  (`gen_audit_verdict_file`). The case drives a ~200KB `--audit-verdict` file (well above the
  131,072-byte MAX_ARG_STRLEN ceiling) through both the `--dry-run` and live-write halves of the
  audit-evidence gate, asserting exit 0 on both, that `specs/state.json` is unchanged after the
  dry run, and that the live write records `.audit_verdict.proposal.id` matching the fixture's
  proposal id with no `.audit_override` present.
- `.claude/scripts/test-state-write-large-payload.sh` -- regenerated via `deploy-headless.sh`;
  confirmed byte-identical to the source-store file above.

## Decisions

- No `state-write.sh` change: the task's premise was stale; editing an already-correct script
  would be churn. Confirmed by re-reading all three call sites before any edit, per the plan's
  stop-and-report trigger (which did not fire).
- A case-local fixture generator rather than reusing the suite's existing `gen_payload`, since
  the gate's coverage check reads `.proposal.id` off each normalized verdict record -- a shape
  `gen_payload`'s flat `{i, text}` array never carries.
- No "fails before" demonstration staged (no revert or hand-break of a `state-write.sh` copy):
  the live tree already passes, and doing so would violate the suite's byte-for-byte-copy
  discipline. The case's value is as a durable forward guard -- reintroducing
  `--argjson verdicts "$BASH_VAR"` would make the gate's own internal jq a fresh `execve`
  carrying an oversized argument, failing the case loudly on reintroduction.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A
- Tests: Passed -- `test-state-write-large-payload.sh` reports 8 passed, 0 failed (was
  7 passed, 0 failed before this change) from both the source store and the deployed mirror.
- Scoped touched-path check (`verify-touched.sh`): `test-state-write-large-payload.sh` and
  `test-state-write-spill-names.sh` both passed (2 passed, 0 failed). Full gate set deferred to
  the once-per-batch orchestration close per this dispatch's Batch Gate Deferral directive.
- `deploy-headless.sh`: RESULT=landed_verify_clean (42 checks, 0 failures in its own
  verify-deploy pass).
- Deployed mirror confirmed byte-identical to the source store via `diff`.
- `git diff` / `git status --short` confirmed exactly one source-store file modified
  (`test-state-write-large-payload.sh`); no hunk landed in `state-write.sh`.
- Files verified: Yes.

## Impacts

- Closes a regression-test gap: neither spill suite previously exercised `--audit-verdict` at
  all, so the gate's correct `--slurpfile` binding was unlocked by nothing. A future regression
  reintroducing `--argjson verdicts "$BASH_VAR"` for the verdict now fails this suite loudly.

## Follow-ups

- None.

## References

- Plan: specs/475_audit_evidence_gate_internal_argjson_spill_bypass/plans/01_audit-verdict-regression-test.md
- Research report: specs/475_audit_evidence_gate_internal_argjson_spill_bypass/reports/01_argjson-spill-already-fixed.md

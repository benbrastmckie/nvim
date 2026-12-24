# Implementation Summary: Task #896

- **Task**: 896 - Admission reads what a dispatch will write: a subtractive `file_scope` correction (Part 1 only; Part 2 archived, out of scope)
- **Status**: [COMPLETED]
- **Started**: 2026-12-24T08:00:00Z
- **Completed**: 2026-12-24T14:15:00Z
- **Effort**: ~4 hours across multiple dispatches
- **Dependencies**: 798, 877
- **Artifacts**: plans/01_reviewed-subtractive-file-scope-correction.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a reviewed, recorded, attributable removal path to the `file_scope` field, closing the gap
left by its additive-only write contract: a wrong entry named at creation time previously stayed
in the array forever, honoured by admission collision, commit containment, and staging
derivation alike. The mechanism is a `--file-scope-remove` / `--file-scope-remove-reason` flag
pair on `update-task-status.sh` performing a genuine set-subtraction on `.file_scope` plus an
append-only `file_scope_removed` audit array on the same entry, in one `state-write.sh` call.

## What Changed

- `agent-system/extensions/core/scripts/validate-state.sh` — added `file_scope_removed` to
  `KNOWN_ENTRY_FIELDS` so a removal never produces an `Unknown per-entry field` warning.
- `agent-system/extensions/core/context/schemas/state-schema.json` — modeled `file_scope_removed`
  under `definitions.projectEntry.properties` as an array of `{path, reason, session_id,
  dispatch_seq, removed_at}` objects.
- `agent-system/extensions/core/scripts/update-task-status.sh` — added the `--file-scope-remove`
  / `--file-scope-remove-reason` flag pair: validation mirroring `--file-scope-add`, a mandatory
  non-empty reason, mutual exclusion with `--file-scope-add` and with
  `--external-prereq-set`/`--external-prereq-clear`, and the set-subtraction plus append-only
  audit write mirrored across the dry-run preview, the status-no-op branch, and the
  real-status-transition branch, each via `emit_file_scope_removal_notice()`.
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` — Case 27 (sub-cases
  27a-27i): malformed value, missing reason, combined with `--file-scope-add`, bare reason,
  disqualified operation/target_status, a real removal with audit-record assertions, idempotent
  repeat, the `preflight:implement` status-no-op branch, and a `validate-state.sh` pass against a
  populated `file_scope_removed`.
- `agent-system/extensions/core/context/reference/state-management-schema.md` — added a
  "Removal is subtractive, reviewed, and recorded" paragraph to the "File Scope Field" section
  documenting the full two-directional contract.
- `agent-system/extensions/core/index-entries.json` — refreshed the
  `reference/state-management-schema.md` `line_count` row (1016 -> 1042); reviewed its `summary`
  field against the new content and concluded no amendment is needed.
- Deployed `.claude/` tree regenerated via `deploy-headless.sh` to carry every source-store edit
  above to its consumers.

Part 2 of the originally combined task description (phase-aware batch collision admission) is
archived with no artifacts and was out of scope for this dispatch.

## Decisions

- A removal is a reviewed, attributable act, not a silent inverse of `--file-scope-add`: the
  reason is mandatory, the audit record is permanent and append-only (never pruned, mirroring
  `artifacts`), and the flag refuses combination with `--file-scope-add` on one invocation
  (two calls, never one, for opposite intents).
- No per-entry provenance/tombstone marker was added to `file_scope` itself — the live array
  stays flat strings at all times; the audit trail lives entirely in the sibling
  `file_scope_removed` array, so every existing consumer (`orchestrate-batch-admit.sh`,
  `task-lock.sh`, commit containment, staging derivation) needed zero code change to honour a
  genuine subtraction.
- The `core` extension's registration description for `state-management-schema.md`
  (`index-entries.json`'s `summary` field, "Schema for state.json and TODO.md") was reviewed
  against the new paragraph and judged to remain accurate at its existing file-level altitude; no
  amendment was made.

## Plan Deviations

- None (implementation followed plan). Phase 2's script-side and test-side work (objectives 6-8)
  had already been fully implemented and green by the time this dispatch resumed — the prior
  dispatch's own progress file had understated completion as `in_progress`/`not_started`; this
  dispatch verified the actual code and test content directly, re-ran the full suite to confirm,
  and corrected the progress file and plan checklist to match reality before committing.

## Verification

- Build: N/A (bash scripts)
- Tests: `test-update-task-status.sh` 204 passed, 0 failed; `test-validate-state.sh` 139 passed,
  0 failed; Phase 1 interface-tier and Phase 2 local-tier selector-resolved suites (15 and 27
  suites respectively, run via the project's own `run-all.sh --only` invocations as the plan
  itself names) all green; Phase 3's scoped `verify-touched.sh` discharge over its 2 touched
  paths: 10 suites selected, 10 passed, 0 failed; `generate-context-line-counts.sh --check`:
  CHECK PASSED.
- Files verified: Yes — the deployed tree was spot-checked post-redeploy (new paragraph, new
  schema field, new flag pair, and the corrected `line_count` all present in `.claude/`).
- Outstanding: `deploy-headless.sh`'s own fast-gate verification (`verify-deploy.sh`) reported 2
  of 43 checks failing after this task's redeploy — both attributed to a pre-existing, unrelated
  `translation` extension defect (missing `scripts/translation-verify.sh`,
  `scripts/typescript-verify.sh`, `scripts/books-observe.sh`, and missing
  `agents/port-research-agent.md`/`port-implementation-agent.md`, introduced by a different task
  and never present in this repository's history). Recorded as a Reasoned Exclusion on Phase 3;
  zero overlap with this task's `file_scope`.

## Impacts

- A wrong `file_scope` entry can now be removed through a path that records who removed it and
  why; a removal without that record is refused; no consumer needs a code change to honour the
  removed entry, because every consumer already reads `.file_scope` fresh with no secondary
  lookup.
- A sibling task's own pre-existing `translation` extension drift (missing agent/script files) is
  now visible in `verify-deploy.sh`'s fast-gate output and should be addressed as its own task;
  it was out of scope here.

## Follow-ups

- File or route a fix for the `translation` extension's missing `port-research-agent.md` /
  `port-implementation-agent.md` agent files and missing `translation-verify.sh` /
  `typescript-verify.sh` / `books-observe.sh` scripts (pre-existing, unrelated to this task).
- Part 2 (phase-aware batch collision admission) remains archived with no artifacts if it is ever
  picked back up.

## References

- specs/896_reviewed_subtractive_file_scope_correction/reports/01_reviewed-subtractive-file-scope-correction.md
- specs/896_reviewed_subtractive_file_scope_correction/plans/01_reviewed-subtractive-file-scope-correction.md
- specs/896_reviewed_subtractive_file_scope_correction/progress/phase-1-progress.json
- specs/896_reviewed_subtractive_file_scope_correction/progress/phase-2-progress.json
- specs/896_reviewed_subtractive_file_scope_correction/progress/phase-3-progress.json

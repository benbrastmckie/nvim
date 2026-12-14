# Implementation Summary: Task #816

- **Task**: 816 - Return metadata should carry state-claim freshness
- **Status**: [COMPLETED]
- **Started**: 2026-12-14T00:00:00Z
- **Completed**: 2026-12-14T01:50:00Z
- **Effort**: ~2.5 hours (3 phases)
- **Dependencies**: None
- **Artifacts**: plans/01_state-claim-freshness.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a producer-owned, optional `state_claim_reads` field to the return-metadata contract so a
dispatched agent can record the read a claim about shared mutable file content (concretely
`specs/state.json`) rests on. Wired a non-blocking `STATE_CLAIM_STALE` comparator into
`skill_read_metadata` that warns and records a durable defect when a returned claim's recorded
read predates the live file's current mtime, and wrote the complementary lead-side rule (a
returning agent's assertion about `specs/state.json` is unverified until re-read) into the
unconditionally-loaded `CLAUDE.md` surface. All edits landed in the source store
(`agent-system/extensions/core/**`) and were redeployed.

## What Changed

- `agent-system/extensions/core/context/formats/return-metadata-file.md` — new
  `### state_claim_reads (optional)` field section (`path`, `read_mtime`, `read_at`, `claim`),
  modeled on the `claim_invalidations` section.
- `agent-system/extensions/core/context/contracts/state-claim-freshness.md` — new contract file:
  the field's full rationale, the comparator's contract, the `STATE_CLAIM_STALE` pointer, the
  lead-side rule's full prose, and an explicit discrimination from dispatch-identity freshness
  (`dispatch-freshness-precheck.md`).
- `agent-system/extensions/core/context/patterns/system-defect-discrimination.md` — new Signal A
  table row and Class (a) ("loud but unactioned") detection-point registry row for
  `STATE_CLAIM_STALE`.
- `agent-system/extensions/core/merge-sources/claudemd.md` — the lead-side rule's operative
  sentence, placed near the existing State Synchronization section, pointing at the new contract
  file by name.
- `agent-system/extensions/core/index-entries.json` — new index entry for the contract file;
  regenerated `line_count` values for all three edited/created context files.
- `agent-system/extensions/core/scripts/skill-base.sh` — new comparator block in
  `skill_read_metadata`, immediately after the existing `ARTIFACTS_SHAPE_MISMATCH` block: for
  each `state_claim_reads[]` entry naming `specs/state.json`, compares the live mtime against the
  entry's `read_mtime` using the existing portable `stat` idiom, emitting a loud stderr warning
  and a non-blocking `system-defect-record.sh` call on staleness. Never touches
  `SUBAGENT_STATUS`; silent when the field is absent/empty or names a different path.
- `agent-system/extensions/core/scripts/system-defect-record.sh` — added `STATE_CLAIM_STALE` to
  the script's hardcoded `--defect-class` enum (usage text, case statement, and the error
  message's instance count, now nineteen); not in the plan's originally declared file list for
  Phase 2, but mechanically required for the comparator's recorder call to succeed rather than
  refuse (see Plan Deviations).
- `agent-system/extensions/core/scripts/tests/test-skill-base-lifecycle.sh` — new Group 7 (4
  cases): absent field (silent), fresh entry (silent), stale entry (a real warning-plus-record
  round trip through a fixtured `system-defect-record.sh`, with `SUBAGENT_STATUS` left
  untouched), and a non-`specs/state.json` path entry (carried through unexamined). Resolved
  source-store-first throughout, matching the suite's existing `skill_read_artifact_number` group
  convention, since the comparator predated its own redeploy for most of this task's run.
- `.claude/**` (deployed mirror) — regenerated via `deploy-headless.sh`; not independently
  tracked by git (gitignored), so no separate commit.

## Decisions

- Scoped the mechanical comparator narrowly to `specs/state.json` while keeping the field's shape
  generic (`path`, not hardcoded) — the research report's own recommendation, carried through
  unchanged: `specs/state.json` is the one shared file postflight already has standing and access
  to authoritatively re-check, while the lead-side rule (which carries no such narrowing) covers
  any shared-mutable-state assertion.
- Sited the comparator inside `skill_read_metadata` (reached by every skill's postflight, not
  only `/orchestrate`), reusing the `ARTIFACTS_SHAPE_MISMATCH` block's exact warn-then-record
  idiom rather than inventing a new one.

## Plan Deviations

- **Phase 2, task 2** altered: widened this phase's edit scope to include
  `scripts/system-defect-record.sh` (not in the plan's declared Files to modify), adding
  `STATE_CLAIM_STALE` to its hardcoded `--defect-class` enum. Without this, every comparator
  recorder call would refuse with "invalid --defect-class" and the "stale entry produces warning
  and record" verification criterion could never actually pass. `file_scope` was widened first
  via the sanctioned `update-task-status.sh preflight --file-scope-add` call before the edit
  landed; a scope-excursion drop from the phase's first commit (the path was initially missing
  from the progress file's own `files_touched`, independent of the `file_scope` widening) was
  caught and corrected with a scoped follow-up commit.

## Verification

- Build: N/A (shell scripts + markdown)
- Tests: `test-skill-base-lifecycle.sh` 83/83 passing (new Group 7: 4/4), both standalone and via
  `run-all.sh`, source-store copy before redeploy and deployed copy after.
- `generate-context-line-counts.sh --check`: 619/619 exact after Phase 1's edits.
- `verify-touched.sh` run three times (once per phase) against this task's own touched paths:
  every run passed except one pre-existing, unrelated failure (`test-manifest-scripts-sync.sh`,
  attributable to another task's own leftover uncommitted files — see Follow-ups).
- `verify-deploy.sh --skip-slow --only-gate 3,5,13`: all three deferred drift gates PASS after
  Phase 3's redeploy.
- `deploy-headless.sh`: `RESULT=landed_verify_clean`, 43 checks / 0 failures.
- `check-task-references.sh` / `check-record-versioning.sh`: 0 unexempted occurrences across
  every file this task touched under `agent-system/**`.
- Files verified: Yes (all six items in the plan's own Testing & Validation section verified and
  checked off).

## Impacts

- A dispatched agent now has a cheap, optional way to make a claim about `specs/state.json`
  content self-report its own freshness; a lead reading a return carries a durable, written rule
  (in the always-loaded `CLAUDE.md` surface) that such a claim is unverified until re-read,
  independent of whether the field was populated.
- `system-defect-record.sh`'s `--defect-class` enum now accepts a nineteenth value,
  `STATE_CLAIM_STALE`, available to any future detector in this same class.

## Follow-ups

- Three untracked files observed during this task's phase-1 and phase-2 verification runs
  (`agent-system/extensions/core/hooks/validate-load-generator.sh`,
  `agent-system/extensions/core/scripts/tests/test-validate-load-generator.sh`,
  `agent-system/extensions/core/context/patterns/self-cleaning-load-generator.md`) are another
  task's leftover uncommitted work; their absence from git tracking makes
  `test-manifest-scripts-sync.sh` fail against core's `manifest.json` (which already declares the
  test file, committed separately). Not fixed here — foreign work, out of this task's
  containment — but repeatedly observed and recorded via `issue-record.sh` across all three
  phases; worth a committer's attention independent of this task.
- The mechanical comparator's scope remains `specs/state.json` only, as the research report
  scoped it; a claim about any other shared mutable file (a directory listing, a commit-order
  assertion) is covered only by the lead-side rule, not mechanically re-checked — a stated,
  deliberate limitation, not a gap this task left open by oversight.

## References

- `specs/816_return_metadata_state_claim_freshness/reports/01_state-claim-freshness.md`
- `specs/816_return_metadata_state_claim_freshness/plans/01_state-claim-freshness.md`
- `agent-system/extensions/core/context/contracts/state-claim-freshness.md`

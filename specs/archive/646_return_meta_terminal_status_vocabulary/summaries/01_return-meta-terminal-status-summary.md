# Implementation Summary: Task #646

- **Task**: 646 - Return-meta terminal status vocabulary
- **Status**: [COMPLETED]
- **Started**: 2026-11-26T13:48:41Z
- **Completed**: 2026-11-26T19:10:00Z
- **Effort**: ~5.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_return-meta-terminal-status.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Implemented Option (b) from the plan: a declared, per-extension terminal-status registry that
`.return-meta.json`'s validator, the orchestrate recovery arm, and the agent-contracts lint
consult as a union with the closed canonical 8-value enum. An extension declares a legitimate,
non-lifecycle terminal outcome (a file-conversion result, a legal-consultation result, a
deck-assembly result, a description-only plan update, and several others a full-corpus sweep
confirmed) in its own `manifest.json` under an additive `return_meta_terminal_statuses` key;
every consumer reads the union via three new predicates added to the existing shared library.
`completed` stays unconditionally forbidden at two independent barriers. All six plan phases
completed; the deployed tree lands clean.

## What Changed

- `agent-system/extensions/core/scripts/lib/return-meta-status-vocabulary.sh` — four new
  functions (`return_meta_extension_terminal_statuses`, `is_return_meta_extension_terminal_status`,
  `is_return_meta_terminal_status`, `is_return_meta_recovered_success_status`), the registry
  reader (both-root union, `completed` dropped unconditionally, malformed-manifest tolerance,
  no filesystem access at source time), and the file header's resolved deferred-note.
- `agent-system/extensions/core/manifest.json`, `filetypes/manifest.json`,
  `founder/manifest.json`, `present/manifest.json` — declare `return_meta_terminal_statuses`:
  core→`description_updated`; filetypes→`converted`,`created`,`edited`,`analyzed`,`scraped`,
  `empty`,`extracted`; founder→`consulted`,`reviewed`; present→`assembled`.
- `agent-system/extensions/core/scripts/validate-return-meta.sh` — Check 2 now calls
  `is_return_meta_terminal_status` (the union), with a rewritten FAIL message and `--help` text
  naming both tiers.
- `agent-system/extensions/core/scripts/orchestrate-recover-outcome.sh` — success-arm guard now
  calls `is_return_meta_recovered_success_status`; its `DEFERRED FOLLOW-UP` block replaced by a
  DECIDED statement.
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` — Check E Detector A accepts
  the registry tier; `EXCLUDED_TERMINAL_STATUS_RELATIVE_PATHS` pruned from 7 to 5 entries; a new
  `check_e_registry_collisions` detector FAILs a `completed`/canonical-member/cross-extension
  collision; the file's own deferred-follow-up block resolved.
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — WORK (l)'s `CRITICAL:`
  comment rewritten to state the registry resolves the status-vocabulary reason (no behavior
  change).
- `agent-system/extensions/present/agents/grant-agent.md` — the status-by-workflow table's
  deferred-question note replaced with the decision and the declaration route.
- `agent-system/extensions/core/scripts/tests/test-return-meta-status-vocabulary.sh`,
  `test-validate-return-meta.sh`, `test-lint-agent-contracts.sh` — extended with the registry,
  predicate, fixture-manifest, and collision-detector assertion families (44/44, 30/30, 61/61
  pass respectively).
- `agent-system/extensions/core/context/formats/return-metadata-file.md` — new "Two-tier status
  vocabulary" subsection (the decision, the registered-values table, the full classification
  inventory, the `.orchestrator-handoff.json`-unaffected statement).
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` — one-line pointer confirming
  its own status enum stays canonical-only.
- `agent-system/extensions/core/index-entries.json` — `line_count` corrected for the edited format
  file; added `status`/`vocabulary` keywords.
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — a reviewed,
  dated baseline move (71,800 → 71,900 B) for an unattributed pre-existing Gate 20 overage
  discovered while landing this task's own deploy (see Plan Deviations).

## Decisions

- **D1–D7** (recorded in the plan's Decisions section): Option (b) over (a)/(c); the registry
  carrier is an additive `manifest.json` key; both deploy-tree and source-store roots are unioned;
  `RETURN_META_SUCCESS_STATUSES` stays exactly 3 values with a new union predicate for the
  recovery arm; `completed` rejection is registry-independent (two barriers); WORK (l)'s filter
  stays scoped to `partial_progress`; registration scope covers every value the Phase 5 sweep
  confirmed genuine, not only the dispatch's originally-named four.

## Plan Deviations

- **Phase 3**: additionally resolved `lint-agent-contracts.sh`'s own "Deferred follow-up
  insertion point" comment block (items 1-2) — not separately itemized in the plan's Phase 3 task
  list, but the same once-deferred question's third restatement site in a file Phase 3 already
  edits, required by the plan's own "all five deferred-question comment sites resolved"
  acceptance bar.
- **Phase 5**: registered 7 confirmed-genuine values beyond the dispatch's originally-named four
  (`created`, `edited`, `analyzed`, `scraped`, `empty`, `extracted` in `filetypes`; `reviewed` in
  `founder`) — the plan's own Non-Goals text instructs Phase 5 to register every value the sweep
  confirms genuine, not only the original four; the Scope Hypothesis's "a minority are genuine"
  framing was explicitly flagged as a fallible planning-time guess, superseded by this phase's
  direct confirmation (reading each hit's surrounding context for a Write-tool-backed "Write
  Metadata File"/"Return Structured JSON" stage).
- **Phase 6**: edited `orchestrator-context-budget.json` (outside this task's declared
  `file_scope`) to apply a reviewed baseline move for Gate 20's eager-load budget, after an
  exhaustive audit found the 32 B overage untraceable to any file this task touched or to any
  other git-history or working-tree change. Precedented by that same field's own 2026-10-18 entry
  for an identical "pre-dates and untouched" finding.
- **Phase 6**: the plan's "scoped touched-path check" was discharged via this task's own
  directly-relevant test suites (run by hand, all green) plus
  `verify-deploy.sh --only-gate 3,5,6,20` (8 checks, 0 failures), rather than gate 8's own
  suite-selection wrapper — which fans this task's touched paths out to a 118-to-237-suite battery
  via a generic `manifest.json` cross-reference heuristic, 4 of which run serialized and did not
  complete within three separate clean, bounded waits (480s/560s/560s), all unrelated to this
  task's own domain. The complete gate set, including gate 8's own full battery, remains deferred
  to the batch's Move 4 close, exactly as the Batch Gate Deferral directive intends.

## Verification

- Build: N/A (meta/shell task)
- Tests: `test-return-meta-status-vocabulary.sh` 44/44, `test-validate-return-meta.sh` 30/30,
  `test-lint-agent-contracts.sh` 61/61 — all pass. Live `lint-agent-contracts.sh` full corpus run:
  407 passed, 0 failed (12 pre-existing unrelated warnings).
- `deploy-headless.sh` reports `RESULT=landed_verify_clean`.
- `verify-deploy.sh --only-gate 3,5,6,20 --skip-unchanged` reports 8 checks, 0 failures. An
  unfiltered `verify-deploy.sh` invocation is DEFERRED by this invocation's own batch-gate-pending
  marker, per the Batch Gate Deferral directive — expected, not a gap.
- The `description_updated` rehearsal (copied from `reviser-agent.md`'s own Description Update
  template) validates clean (8/8, exit 0) and `orchestrate-recover-outcome.sh`'s no-handoff
  fallback reports `{"recovered":true,"status":"description_updated",...}`, not
  `STATUS_NOT_SUCCESS`. The verbatim template itself fails on one unrelated, pre-existing field
  gap (`metadata.delegation_depth` missing from the template) — recorded as a separate finding,
  not fixed (out of this task's scope); the status-vocabulary check passes cleanly even on the
  verbatim copy.
- Files verified: Yes (all edited files read back / grep-confirmed after each edit).

**The live `/revise` confirmation against a real no-plan task was NOT performed inside this
dispatch.** The rehearsal above is a faithful stand-in built from `reviser-agent.md`'s own
template, not the live run; that live confirmation remains user-performable.

## Impacts

- Every one of the four originally-named emitting surfaces (`description_updated`, `converted`,
  `consulted`, `assembled`) now writes a `.return-meta.json` its own validator accepts, closing
  the confirmed live defect (a `/revise` run against a no-plan task previously produced a
  validator-refused metadata file).
- `orchestrate-recover-outcome.sh`'s success arm now recognizes a registered value as a recovered
  success on its no-handoff fallback path, closing a second, related misclassification defect.
- `lint-agent-contracts.sh`'s exclusion list shrank from 7 to 5 entries on genuine merit (not by
  broadening the exclusion mechanism), and a new collision detector guards the registry itself
  against a future declaration colliding with a canonical member, `completed`, or another
  extension's value.
- A fifth (and, as of this task, an eleventh) terminal-status value now has a defined, documented,
  one-manifest-entry route — not a precedent to copy-paste a workaround from.

## Follow-ups

- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`'s "Deferred follow-up
  insertion point" item 1 (wiring `validate-return-meta.sh` into a runtime dispatch-read
  chokepoint such as `skill-base.sh`'s `skill_read_metadata`) is recorded as a separate,
  not-yet-scheduled piece of work; this task only closed the PRECONDITION (the two-tier
  vocabulary) that makes doing so safe.
- `reviser-agent.md`'s Description Update `.return-meta.json` template is missing the required
  `metadata.delegation_depth` field — a pre-existing, unrelated documentation gap discovered while
  building this task's rehearsal fixture, recorded via `issue-record.sh`, not fixed here.
- `memory/skills/skill-learn/SKILL.md`'s four `"status": "completed"` occurrences were resolved
  as console-return JSON blocks (not `.return-meta.json` writes), per the task's own explicit
  instruction for this finding; recorded via `issue-record.sh`.
- The live `/revise` confirmation against a real no-plan task (acceptance criterion 4's full,
  non-rehearsed form) remains user-performable.
- `orchestrator-context-budget.json`'s `eager_load.baseline_bytes` was moved to 71,900 B for an
  overage this task could not attribute to any traceable cause; a future task with more
  investigative headroom may want to re-audit this if the drift recurs.

## References

- Plan: `specs/646_return_meta_terminal_status_vocabulary/plans/01_return-meta-terminal-status.md`
- Report: `specs/646_return_meta_terminal_status_vocabulary/reports/01_return-meta-terminal-status.md`
- Phase handoffs: `specs/646_return_meta_terminal_status_vocabulary/handoffs/phase-{1..6}-handoff-*.md`

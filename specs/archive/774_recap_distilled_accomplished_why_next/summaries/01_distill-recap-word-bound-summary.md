# Implementation Summary: Task #774

- **Task**: 774 - Distill the orchestration recap to accomplished, why, and next under a checked word bound
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T07:00:00Z
- **Completed**: 2026-12-06T09:15:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_distill-recap-word-bound.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The spoken recap `/orchestrate` writes at its conclusion stage (Move 5 Step 6) was asked for only
two elements under a tone hint, with wordy, shapeless mechanical fallback prose and no mechanical
bound. This task rewrote the composition contract to three elements (accomplished, why, next)
under an explicit 60-word bound, enforced that bound mechanically at the one chokepoint the recap
text durably passes through (`orchestrate-recap.sh --write`), and distilled the script's fallback
sentences on the same contract, annotating honestly the one branch that structurally cannot carry
a "why". All four phases completed; the source store was redeployed and the deferred drift gates
discharged.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-recap.sh` — added `RECAP_WORD_BOUND=60`;
  added a `cmd_write()` guard that refuses (exit 3, nothing stored) an over-bound text, with an
  inline comment recording the D3 distinction; documented exit code 3 in the header and `usage()`;
  distilled `recap_text_from_multi_meta()`'s two sentences (dropped the "N task or tasks"
  construction and the verbatim `${status}` echo, closed on a named next action) with a
  no-why-by-construction header comment; shortened `GENERIC_SENTENCE`.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-recap.sh` — added Case 10
  (at-bound pass) and Case 11 (over-bound refusal, exit 3, no file written); re-pointed Case 3's
  assertion from the literal `partial` substring to the completed/failed counts with no raw
  status token. Suite is now 11 cases, all green.
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` — rewrote Step 6's
  composition instruction as the three-element distillation contract (accomplished/why/next, the
  60-word bound, the forbidden-moves list, omission-over-negation); recorded the why-source
  (`task_summaries`), the failure posture (exit 3, warn-and-refuse-to-store), and the fallback's
  no-why-by-construction limit; added a "D3 addendum" paragraph adjacent to disposition D3
  recording that this mechanical check is additive, not a reversal.
- `agent-system/extensions/core/commands/recap.md` — updated the Purpose line's two-element
  framing to three elements.
- `agent-system/extensions/core/index-entries.json` — reconciled the `conclusion-stage.md`
  `line_count` entry (650 -> 678) via a narrowed `--write --only` call.
- `agent-system/extensions/core/skills/skill-recap/SKILL.md` and
  `agent-system/extensions/core/context/standards/postflight-tool-restrictions.md` — checked for
  element-count/exit-status framing; confirmed expected no-ops, unedited.
- Deployed `.claude/` tree — redeployed via `deploy-headless.sh`; not committed (gitignored).

## Decisions

- D-A/D-B/D-C/D-D/D-E/D-F/D-G/D-H from the plan were followed verbatim: 60-word bound via
  `wc -w`; warn-and-refuse-to-store on a new exit code 3; the "why" composed from
  `mt_state_file.task_summaries`; the speak-mode fallback annotated as structurally incapable of
  a "why" rather than given one; pre-redeploy suite runs carried
  `CORE_TEST_SUBJECT_MODE=source-store`; `index-entries.json` reconciled via the deployed
  `generate-context-line-counts.sh --write --only`; the bound-check and fallback-distillation
  phases kept separate with the Case 3 update sharing the fallback-distillation phase; and
  `postflight-tool-restrictions.md` was checked, not pre-emptively edited.
- The D3 distinction was recorded as a new paragraph physically adjacent to D3's own disposition
  paragraph (per the plan's explicit instruction), with Step 6's own prose cross-referencing it
  rather than duplicating the full explanation.

## Plan Deviations

- The Phase 4 "Verification" bullet's literal seven-path `verify-touched.sh` invocation (all
  "Files to modify" paths, including the two confirmed-unedited no-ops) ballooned to 38 selected
  suites and exceeded the foreground timeout; stopped via `TaskStop` and replaced with an
  equivalent, correctly-scoped five-path invocation covering only the paths this task's own `git
  diff` shows changed. Resolved to 12 suites, all PASS. Recorded in the plan's own Phase 4
  "Verification notes" section and via `issue-record.sh`.
- No other deviations; all four phases followed the plan as written.

## Verification

- Build: N/A (shell scripts and markdown; `bash -n` parses cleanly on both edited scripts, no new
  shellcheck finding).
- Tests: `test-orchestrate-recap.sh` — 11 passed, 0 failed, both under
  `CORE_TEST_SUBJECT_MODE=source-store` (Phases 1-3) and with no override after the redeploy
  (Phase 4), confirming deployed and source copies agree.
- Drift gates: `verify-deploy.sh --only-gate 3,4,5,13` — PASS, 5/5 sub-checks, improving on the
  recorded 2-of-5-failed starting baseline.
- Scoped touched-path check (corrected five-path form): 12 suites selected, all PASS, 0 owed, 0
  no-suite-by-class.
- `generate-context-line-counts.sh --check`: 0 mismatches (604/604 exact) — better than the
  recorded 1-mismatch baseline, because a concurrent sibling task (772) independently fixed the
  pre-existing `plan-format.md` entry during this batch window (not this task's own fix).
- `check-task-references.sh`: 0 findings (absolute pass, matching baseline).
- Files verified: Yes — all six declared source paths exist and carry the expected content;
  `git status --porcelain -- .claude/` confirms nothing under `.claude/**` was committed.
- One pre-existing, out-of-scope gate 20 (orchestrator context budget) RED finding was surfaced
  by `deploy-headless.sh`'s own fast-gate sweep and confirmed, via a full commit-window `git log`
  audit, to predate this task and this batch entirely — not remediated here (see Follow-ups).

## Impacts

- `/orchestrate`'s spoken recap now states three elements (what was accomplished, why it
  mattered, what's next) under a mechanically enforced 60-word bound, matching the operator's
  stated aim of a concise, reliable recap that wastes no words.
- The mechanical speak-mode fallback (used when `/recap` finds no recap file, or when a future
  `--write` call is refused) is shorter and more direct, and is now explicitly documented as
  unable to carry a "why" by construction, rather than silently omitting one.
- A future change to disposition D3 has an adjacent addendum explaining why the Step 6 bound
  check does not reverse it, reducing the risk of that distinction being lost or re-litigated.

## Follow-ups

- Gate 20 (orchestrator context budget lock) is RED at 75,013 B against a 72,700 B baseline,
  confirmed pre-existing and unattributable to any commit in this task's or this batch's window.
  Recorded via `issue-record.sh` for the orchestration close or a future dedicated task; fixing it
  needs a deliberate, reviewed baseline move or redistribution trim outside this task's declared
  `file_scope`.
- None of this task's own scope is otherwise outstanding.

## References

- Plan: `specs/774_recap_distilled_accomplished_why_next/plans/01_distill-recap-word-bound.md`
- Report: `specs/774_recap_distilled_accomplished_why_next/reports/01_recap-distillation-contract.md`
- Handoffs: `specs/774_recap_distilled_accomplished_why_next/handoffs/phase-{1,2,3,4}-handoff-*.md`
- Issues/wins log: `specs/774_recap_distilled_accomplished_why_next/issues.jsonl`

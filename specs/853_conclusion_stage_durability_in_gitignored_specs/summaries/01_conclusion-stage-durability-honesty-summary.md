# Implementation Summary: Task #853

- **Task**: 853 - Conclusion stage durability in gitignored specs
- **Status**: [COMPLETED]
- **Started**: 2026-12-15T06:30:00Z
- **Completed**: 2026-12-15T07:45:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_conclusion-stage-durability-honesty.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Corrected a contract-honesty gap, not a behaviour change: `conclusion-stage.md`'s Steps 4b/4c and
three format files overstated git-backed durability for `specs/events.jsonl`, `issues.jsonl`,
and `metrics.jsonl` as if they were unconditionally durable, when a repository that applies the
whole-tree `specs/` gitignore opt-in makes the commit calls a correctly-classified no-op and
makes those files gitignored too. All four documents now state the actual, posture-conditional
guarantee and cross-reference `orchestrator-runtime-files.md`'s existing durability section
rather than restating it.

## What Changed

- `agent-system/extensions/core/context/contracts/conclusion-stage.md` — added a shared paragraph
  after each of Step 4b and Step 4c stating that under the whole-tree gitignore opt-in the
  `git-commit-scoped.sh` call reliably exits 8/9 (a benign, expected no-op) and that persistence
  in that posture comes from the immediately-preceding `events-append.sh` disk write; qualified
  the Overview's "durable evidence store" phrase and the "Relationship to the Approval Ledger"
  section's "durable ledger" claim with the two named durability classes (git-history-backed vs.
  local-disk-only), noting the approval ledger under `specs/.orchestration/` is subject to the
  same posture. Both Step 4b/4c shell blocks are byte-identical to before.
- `agent-system/extensions/core/context/formats/issue-log.md`,
  `agent-system/extensions/core/context/formats/events-format.md`,
  `agent-system/extensions/core/context/formats/dispatch-metrics.md` — renamed the shared
  `## Lazy Creation and Never-Gitignored` heading to `## Lazy Creation and Gitignore Posture` in
  all three (consistent treatment, not a partial rename), and made each "never gitignored"
  sentence posture-conditional: true under the default and ephemeral-class-only postures, false
  under the whole-tree opt-in, citing `orchestrator-runtime-files.md`'s Ignore Posture and
  Durability sections.
- `agent-system/extensions/core/index-entries.json` — repaired `line_count` for the four edited
  entries (`events-format.md` 308→315, `conclusion-stage.md` 679→711, `issue-log.md` 391→397,
  `dispatch-metrics.md` 290→296). No `summary` field needed a content change: none of the four
  made a durability/gitignore claim.
- Redeployed the `.claude/**` tree from the corrected source store (`deploy-headless.sh`).

## Decisions

- Scoped the Evidence-Base/Approval-Ledger qualification to the two places the unqualified
  "durable" claim actually appears (the Overview's "durable evidence store" phrase and the
  Approval Ledger section's "durable ledger" phrase) rather than the literal `## The Evidence
  Base` heading, which contains no durability claim of its own.
- README registration review and `index-entries.json` summary review concluded no edit was
  needed at either site (zero per-context-file README rows; no summary field makes a durability
  claim) — recorded as an explicit conclusion rather than silently skipped.

## Plan Deviations

- **Task 1.5** (line_count repair) altered: the plan's narrowed
  `generate-context-line-counts.sh --write --only PATH[,...]` form refuses to run from the
  source-store `scripts/` tree (by design — it must run from a deployed copy). Ran
  `deploy-headless.sh` (full-corpus `--write`) instead, the only way to reach a working copy of
  the tool. Verified via `git diff` that only the four target `index-entries.json` entries
  changed — no sibling drift was swept in, so the deviation had no scope-widening effect in
  practice.

## Verification

- Build: N/A (markdown/JSON only)
- Tests: Passed — Phase 1's declared 15-suite `run-all.sh --only` set: 15/15 PASS.
  `generate-context-line-counts.sh --check`: exact match, 0 drift (619/619 entries).
  `verify-deploy.sh --skip-slow --only-gate 3,4`: gate 4 PASS; gate 3's one FAIL was confirmed
  (via `git log` and `specs/state.json`) to be concurrent sibling task 850's own in-flight,
  declared-scope edits to `transient-blocker-lib.sh`/`validate-handoff.sh`, not this task's
  files. Phase 2: `deploy-headless.sh` → `landed_verify_clean`, full gate set 43/43 PASS;
  `verify-deploy.sh --only-gate 5` PASS; `verify-touched.sh` over the 5 declared paths → 15
  suites selected, 0 owed, all 15 PASS.
- Files verified: Yes — both shell blocks in Steps 4b/4c confirmed byte-identical to HEAD; no
  conditional, gate, or skip was introduced.

## Impacts

- A reader of `conclusion-stage.md` or any of the three format files now sees the actual
  per-posture guarantee instead of an unconditional overclaim, with a single cross-reference to
  `orchestrator-runtime-files.md` rather than duplicated prose.
- No script, gate, exit-code, or runtime behaviour changed.

## Follow-ups

- None.

## References

- specs/853_conclusion_stage_durability_in_gitignored_specs/reports/01_conclusion-stage-gitignored-durability.md
- specs/853_conclusion_stage_durability_in_gitignored_specs/plans/01_conclusion-stage-durability-honesty.md
- agent-system/extensions/core/context/standards/orchestrator-runtime-files.md

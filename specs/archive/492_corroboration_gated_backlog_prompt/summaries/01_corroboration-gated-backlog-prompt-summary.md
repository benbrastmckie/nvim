# Implementation Summary: Task #492

- **Task**: 492 - Key the backlog-audit confirmation prompt to corroboration rather than to the verdict label, and define that bar once instead of re-deriving it at each consumer
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T10:58:00Z
- **Completed**: 2026-11-29T12:20:00Z
- **Effort**: ~10 hours
- **Dependencies**: 479 (completed), 491 (completed)
- **Artifacts**: plans/01_corroboration-gated-backlog-prompt.md, records/bar-calibration.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Defined a single "Corroboration Bar" in `context/patterns/backlog-reconciliation.md` that keys
the backlog-audit confirmation prompt to mechanical corroboration (a specific, non-catch-all
shared file at a non-trivial dilution ratio, or a semantically strong Pass-2-only hit) rather
than to the verdict label alone. Implemented the bar once as `scripts/backlog-prompt-filter.sh`,
with a 14-fixture test suite, and repointed all five live consumer sites — `commands/task.md`,
`commands/review.md`, `skills/skill-fix-it/SKILL.md`, `skills/skill-spawn/SKILL.md`, and
`context/workflows/meta-interview.md` (two invocations) — at the shared filter. Wired
`--file-scope` at the two command-layer sites that were starved of it, added a non-automatic
Fold-Into-Existing remediation to every confirmation surface, reconciled
`docs/reference/standards/multi-task-creation-standard.md`'s Non-Silence Obligation into a
two-part split, and retired `commands/review.md`'s weaker `project_name`-substring duplicate
check. Deployed the source store and closed, with two reasoned exclusions recorded (both
pre-existing and unrelated to this task's content).

## What Changed

- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md` — new `## The
  Corroboration Bar` and `## Fold Into Existing` sections, a Pass 1 Disclosed Residual note, and
  an updated `## Consumers` list naming the new filter script.
- `agent-system/extensions/core/scripts/backlog-prompt-filter.sh` — new; the bar's single
  mechanical implementation (fail-closed, environment-variable-overridable constants, exact-path
  corpus-wide catch-all frequency rather than bare basename).
- `agent-system/extensions/core/scripts/tests/test-backlog-prompt-filter.sh` — new; 14 fixtures
  (all three strengths, directory-level and catch-all weakness, dilution, fail-closed cases, the
  `covered-by-closed` discharging-artifact preservation, and one end-to-end real-matcher
  integration fixture).
- `agent-system/extensions/core/scripts/tests/suite-classification.data` — one new row.
- `agent-system/extensions/core/manifest.json` — `provides.scripts` gains the two new script
  entries (a missed Phase 3 mechanical step, caught and fixed at Phase 6).
- `agent-system/extensions/core/commands/task.md` — Step 5.5: `--file-scope` derived by
  extraction (path-shaped tokens from the description that exist on disk), filter call replacing
  the inline predicate, count rendering, one added Fold option (2→3).
- `agent-system/extensions/core/commands/review.md` — Section 3.5: `--file-scope` from the
  candidate's own finding paths, filter call, count rendering, one added Fold option (2→3);
  Section 5.6.4 "Duplicate Prevention" deleted outright, with its cross-reference corrected.
- `agent-system/extensions/core/skills/skill-fix-it/SKILL.md`, `skills/skill-spawn/SKILL.md`,
  `context/workflows/meta-interview.md` — all three repointed at the Corroboration Bar;
  `meta-interview.md`'s Stage 5 gate gains the Fold option (3→4, at the option-count ceiling).
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md` — the
  Non-Silence Obligation rewritten as a two-part split (visibility vs. prompt trigger), the
  worked example updated, the Component 4b checklist line updated, the Fold action named in
  Component 7's own option vocabulary, the non-foreground pre-authorization question left
  explicitly open for the record that owns it.
- `specs/492_corroboration_gated_backlog_prompt/records/bar-calibration.md` — new; the three
  measured constants (`DILUTION_MIN_RATIO=0.13`, `CATCHALL_PATH_FREQ_THRESHOLD=0.10`,
  `PROMPT_SEMANTIC_THRESHOLD=0.6`) with their full corpus measurement and a predicted
  prompt/no-prompt split for all three probes, later confirmed against the deployed path.
- A serializing `dependencies` edge added to the sibling backlog-audit predicate record (task
  559), ordering it behind this task.

## Decisions

- The dilution-and-specificity test applies uniformly across all four non-trivial mechanical
  classes (`exact`/`subset`/`superset`/`overlap`), not only `overlap` as the plan's Phase 2 task
  list literally worded it — Phase 1's own corpus measurement showed 8 of 9 `subset`-class
  verdicts in one probe were false positives sharing only a common infrastructure file against a
  large, diffuse record scope. Recorded as a measured correction, not a silent one.
- The catch-all test uses exact-path corpus-wide frequency, not bare basename — the real overlap
  predicate matches full paths, so a basename-level test would wrongly flag every individual
  skill's own `SKILL.md`.
- `DILUTION_MIN_RATIO` was corrected from an initial `0.15` to `0.13` after Phase 3's own fixture
  suite (via its end-to-end integration fixture) caught that `0.15` would have demoted one of the
  two measured true positives (task 644, ratio 0.133) to weakly-corroborated.
- The Fold action is one added option per confirmation gate, branching on verdict class after
  selection, per the plan's Decision 4 — never a second top-level menu.
- `PROMPT_SEMANTIC_THRESHOLD=0.6` is the least corpus-grounded of the three measured constants
  (no live corpus hit in any probe crossed even the matcher's base 0.4 threshold) and is recorded
  honestly as an estimate rather than a corpus measurement.

## Plan Deviations

- **Phase 2** altered: the plan's literal "exact/subset/superset are unconditionally
  Corroborated" wording was corrected to apply the specificity/dilution test uniformly — see
  Decisions above.
- **Phase 3** altered: `DILUTION_MIN_RATIO` was corrected mid-phase from `0.15` to `0.13` based on
  the phase's own verification step; a third measured constant (`CATCHALL_PATH_FREQ_THRESHOLD`)
  was introduced beyond the plan's named two.
- **Phase 3 → Phase 6** (bookkeeping): the new script's `manifest.json` registration was missed
  in Phase 3 and caught at Phase 6's gate-3 re-verification; fixed via `sync-manifest-scripts.sh
  --write` and landed as a scoped follow-up commit outside Phase 3's own commit (the path was not
  in this task's declared `file_scope`, correctly dropped by the phase-commit wrapper's own
  Containment Self-Check and landed via `git-commit-scoped.sh` directly).
- **Phase 3's own `lint-unit-integration-boundary.sh` criterion and Phase 6's `verify-deploy.sh
  --only-gate 3,4` criterion** altered from absolute to baseline-relative: each carries one
  pre-existing, unrelated finding, documented in-place in the plan.
- **Phase 7** closed `[COMPLETED WITH EXCLUSIONS]`: two reasoned exclusions recorded (a
  load-correlated gate-24 timeout inside `deploy-headless.sh`'s own internal battery, and one
  `test-issue-record.sh` concurrency-flavored failure) — full evidence in the plan's Phase 7
  Reasoned Exclusions table. Neither names a file this task's own `modified_files` touched.

## Impacts

- A proposal's audit prompt now fires only on mechanical corroboration meeting the measured bar,
  or a semantically strong Pass-2-only hit — restoring the escape hatch for the common
  genuinely-new case that a label-only filter over a lenient threshold had defeated.
- Every creation surface now computes the mechanical pass at all (two previously-starved command
  sites now pass `--file-scope`), so a genuine near-duplicate with a real shared file footprint
  is caught rather than silently missed.
- A redundancy verdict now has an operator-selectable remediation (Fold Into Existing) instead of
  only "create the duplicate anyway" or "discard the finding entirely."
- `scripts/audit-task-proposals.sh` and its own test suite remain byte-identical to the starting
  commit — the sibling backlog-audit predicate record's territory (task 559, now serialized
  behind this one) is untouched.

## Follow-ups

- Task 559 (serialized behind this task) still owns the `duplicate-of-open`-mislabeling angle and
  the Component 7 non-foreground pre-authorization question — this task leaves both explicitly
  open for that record, citing it by component/section name only.
- `PROMPT_SEMANTIC_THRESHOLD`'s estimate (`0.6`) should be re-measured once a real near-duplicate
  Pass-2-only hit is observed in the live corpus; it is environment-variable-overridable without
  a code change.
- The persisted `audit_verdict` blob-size question remains deliberately unfiled, per the original
  dispatch's own instruction, pending measurement of the post-fix-scorer blob size.

## References

- `specs/492_corroboration_gated_backlog_prompt/plans/01_corroboration-gated-backlog-prompt.md`
- `specs/492_corroboration_gated_backlog_prompt/reports/01_corroboration-gated-backlog-prompt.md`
- `specs/492_corroboration_gated_backlog_prompt/records/bar-calibration.md`
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md`
- `agent-system/extensions/core/scripts/backlog-prompt-filter.sh`

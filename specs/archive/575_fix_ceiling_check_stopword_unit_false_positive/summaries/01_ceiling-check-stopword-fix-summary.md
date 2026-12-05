# Implementation Summary: Task #575

- **Task**: 575 - Stop the cross-phase ceiling check reading a stop-word as a unit and false-positiving on N-of-M prose
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T00:00:00Z
- **Completed**: 2026-12-01T03:45:00Z
- **Effort**: ~3.75 hours
- **Dependencies**: None filed (territory overlap only)
- **Artifacts**: plans/01_ceiling-check-stopword-fix.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Closed both root causes of `validate-artifact.sh`'s cross-phase ceiling-consistency check
misreading ordinary "N of M `<noun>`" statistical prose as a bogus per-phase quantity estimate: a
closed-set stop-word exclusion keeps a bare function word ("of," "is," "was," and 19 others) from
ever being read as a unit noun, and a syntactic ratio-shape strip removes an N-of-M proportion's
two digit runs before extraction so neither its N-side nor its M-side figure enters the
accumulation. Both fixes land at the token-admission step only, leaving the surrounding
three-condition whole-document gate untouched. Four phases: stop-word exclusion, ratio-shape
exclusion, a residue re-measurement and documentation update, and redeploy.

## What Changed

- `agent-system/extensions/core/scripts/validate-artifact.sh` — a closed-set, pre-stem stop-word
  membership guard (`of, in, to, out, and, or, than, per, through, across, from, by, with, as,
  at, is, are, was, were, the, a, an` — 22 words) at the token-admission site, plus a syntactic
  ratio-shape `sed` strip ahead of the extraction `grep`, plus extended inline comments recording
  both exclusions as narrowings, not weakenings, of the existing lossy-heuristic, advisory-first
  posture.
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` — a new
  `make_ceiling_freeform_fixture` helper (sibling to the existing `make_ceiling_fixture`, left
  untouched) plus four new fixtures: (a) the exact N-of-M reproduction, (b) a non-ratio
  same-unit contradiction in plan-format.md's own worked-example shape (still warns), (c) all 22
  closed-set stop-words exercised against a cited ceiling for one of them, (d) an N-of-M clause
  whose M-side noun coincides with a real cited unit alongside a genuine estimate. Existing cases
  f/g/h/i/j re-confirmed unchanged.
- `agent-system/extensions/core/context/formats/plan-format.md` — one new "Authoring consequence
  (stop-words and N-of-M ratios)" paragraph in the obligation subsection, and a replaced residue
  figure (0 of 14 → 0 of 3, re-measured) in the paired Enforcement level subsection.
- `agent-system/extensions/core/index-entries.json` — mechanical `line_count` update for
  `plan-format.md`, landed via a scoped follow-up commit after the phase-commit wrapper's
  Containment Self-Check correctly dropped it from the phase 4 commit as outside the then-current
  declared `file_scope` (widened before the follow-up commit).
- Deployed `.claude/**` tree regenerated via `deploy-headless.sh` (gitignored, not staged).

## Decisions

- Adopted the task description's own enumerated stop-word list verbatim (22 distinct words), not
  the "21-word" count label the plan's own prose uses for it — the enumerated list, not the
  count, is what the plan says is authoritative.
- The stop-word check runs strictly before the existing `%s` singular-stem strip, since the stem
  mangles several members (`was` → `wa`, `is` → `i`); a post-stem check would silently fail to
  exclude exactly those.
- The ratio-shape strip removes only the two digit runs and the connective, deliberately stopping
  short of the M-side noun — verified sufficient (no digit remains adjacent to the noun) and
  strictly safer than a wider strip that would risk damaging a genuine, later estimate in the
  same sentence.
- Residue re-measured as **0 of 3** (tasks 506, 575, 586 — this task's own plan now qualifies,
  since it gained a plan artifact since research time), confirmed by two independently-shaped
  queries (state.json-driven and filesystem-driven) agreeing. The promotion criterion's literal
  text is numerically satisfied, but the check is explicitly **not promoted** here — promotion is
  a separate decision with its own consumers, and a denominator this small is itself a reason for
  caution.
- Fixed two incidental fast-gate lint findings caused by this task's own new code rather than
  treating them as out of scope: an inline `shellcheck disable=SC2194` (with a one-line reason)
  on the deliberate stop-word `case` guard, and a sed delimiter swap (`/` → `#`, functionally
  identical) so the ratio-strip's trailing flags never read as an undefined slash-command
  reference to `lint-dead-command-recommendations.sh`.

## Plan Deviations

- **Task 1.5 (stop-word enumeration)**: the plan calls the set "21-word"; the task description's
  own enumerated list is 22 distinct words. Implemented and tested all 22, per the plan's own
  instruction to adopt the description's enumeration exactly.
- **Task 2.2 (fixture (b))**: built as a dedicated inline 7-phase fixture rather than via either
  shared two-phase helper, since plan-format.md's worked example needs seven phases.
- **Task 4.2 (two incidental lint fixes)**: not named by any plan checklist item; recorded in
  Phase 4's own progress file and handoff.

## Verification

- Build: N/A (shell script / markdown, no compiled artifact)
- Tests: `bash agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` — `PASSED:
  186`, `FAILED: 0` (up from a measured starting baseline of 176; 10 new assertions across
  fixtures (a)-(d)). Re-confirmed against the deployed copy post-redeploy with the same result.
- `verify-touched.sh --task-dir <task dir> .claude/scripts/validate-artifact.sh
  .claude/scripts/tests/test-validate-artifact.sh .claude/context/formats/plan-format.md`: 11
  suites selected, 0 failed, 0 owed.
- Live reproduction (`Measured: 92 of 155 run_sut call sites already pass the fixture root
  explicitly.` plus `a cap of 0`) against the deployed script: zero ceiling-check warnings
  (confirmed failing-first against the unmodified script before this task's edits landed).
- `deploy-headless.sh`: deploy landed; final fast-gate sweep reports 1 of 42 checks failing,
  attributable solely to a foreign, pre-existing, untracked repo-root artifact unrelated to this
  task (see Follow-ups).
- Files verified: Yes.

## Impacts

- An author may now state an ordinary "N of M `<noun>`" statistic, or a bare integer followed by
  an ordinary function word, near ceiling-citing or conformance-asserting prose in a plan's Scope
  Hypothesis block without inducing a false cross-phase-ceiling-consistency warning.
- A genuine same-unit contradiction (the shape plan-format.md's own worked example describes)
  still warns — the predicate was narrowed, not disabled.
- The check's documented promotion criterion is now numerically satisfiable against a
  measured-fresh, 3-task corpus, but promotion itself remains a future, separate decision.

## Follow-ups

- An untracked, repo-root-level `.return-meta.json` left over from an unrelated meta-builder-agent
  session (tasks 748-750) causes `check-task-references.sh` to fail during
  `deploy-headless.sh`'s fast-gate sweep. Not this task's artifact, not in its file_scope or
  territory; reported via `issue-record.sh` rather than fixed or deleted here — worth a future
  cleanup pass by whichever process owns repo-root hygiene.
- Phase 3's own stated Tier Justification (4 named suites for `plan-format.md`) under-names a
  live `suite_selection_select` measurement (5 suites, additionally `test-validate-artifact.sh`)
  — the same class of defect the open sentinel-path-set Tier Justification record already owns;
  recorded as an issue, not fixed here (non-goal: no edit to `suite-selection-lib.sh`).
- The promotion decision for this check (warning → error) is deliberately left open, per this
  task's own non-goals.

## References

- Plan: `specs/575_fix_ceiling_check_stopword_unit_false_positive/plans/01_ceiling-check-stopword-fix.md`
- Report: `specs/575_fix_ceiling_check_stopword_unit_false_positive/reports/01_ceiling-check-stopword-fix.md`
- Progress: `specs/575_fix_ceiling_check_stopword_unit_false_positive/progress/phase-{1,2,3,4}-progress.json`
- Handoffs: `specs/575_fix_ceiling_check_stopword_unit_false_positive/handoffs/phase-{1,2,3,4}-handoff-*.md`

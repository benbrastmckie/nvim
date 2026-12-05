# Implementation Summary: Task #511

- **Task**: 511 - Require git grep, not plain grep, for scope-hypothesis counts
- **Status**: [COMPLETED]
- **Started**: 2026-12-05T18:00:00Z
- **Completed**: 2026-12-05T20:25:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_git-grep-enumeration-standard.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Fixed `census-count.sh occurrences`'s directory-walk bug class — a plain `find` sweep that
silently counted gitignored and vendored content as part of a repository corpus measurement —
by adding a `--walk auto|git|find` option whose default (`auto`) uses a git-aware enumeration
(`git ls-files --cached --others --exclude-standard`) whenever the target path is inside a git
work tree, with `--walk find` preserved as a deliberate, named escape hatch. Established the
corresponding rule as a fourth named bug class in `context/standards/census-methodology.md`
(correcting the document's own "three bug classes" count to four), and added one pointer each
from `context/formats/plan-format.md`'s Scope Hypothesis guidance and
`context/formats/report-format.md`'s Carried-Figure Discipline to that new rule. Redeployed and
verified the whole change set against its own touched-path scope.

## What Changed

- `agent-system/extensions/core/scripts/census-count.sh` — added `--walk auto|git|find` to
  `cmd_occurrences()`; the directory branch now resolves `auto` to a git-aware walk inside a
  work tree (falling back to `find` outside one) or refuses loudly under `--walk git` outside a
  work tree; the record block gained a `walk_mode:` field and `produced_cmd` gained `--walk
  <value>`; header/usage docs updated.
- `agent-system/extensions/core/scripts/tests/test-census-count.sh` — new bug-class-4 fixture
  group (a throwaway `git init`-ed repo inside the suite's `mktemp -d` workdir, asserting the
  inflated `find` count vs. the correct `auto`/git-aware count on one fixture; the `--walk git`
  loud-refusal case; the `auto`-outside-a-work-tree-pins-`find` case); extended the existing
  record-block fixture to assert `walk_mode:` and `--walk` in `command:`.
- `agent-system/extensions/core/context/standards/census-methodology.md` — new `### Bug class 4`
  subsection (two-part shape: the failure, then `**Addressed by**:`), corrected the "Three Bug
  Classes" heading and opening-paragraph count to four, and extended `## Tool Boundaries` with
  the `occurrences` walk boundary.
- `agent-system/extensions/core/context/formats/plan-format.md` — one cross-reference in
  `### Counts-are-hypotheses obligation` pointing at bug class 4.
- `agent-system/extensions/core/context/formats/report-format.md` — one cross-reference beside
  `## Carried-Figure Discipline`'s "Enumeration completeness" subsection, naming bug class 4 as
  the sibling (over-counting) failure.
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` rows for the
  three edited context files (201→234, 1536→1541, 424→430).
- Deployed `.claude/**` tree — regenerated via `deploy-headless.sh` to match the source store.

## Decisions

- `walk_mode:` in the record block reports the RESOLVED walk (`git`/`find`) for a directory
  `--path`, not merely the literal `--walk` flag value — this is what makes the method "recorded
  rather than inferred." For a file `--path` (no resolution occurs), it echoes the literal flag
  value.
- Adopted the plan's amendment over the research report's original recommendation: `git
  ls-files --cached --others --exclude-standard` (not bare `git ls-files`) so a new,
  untracked-but-not-ignored file is still counted.
- Folded the "one legitimate plain-filesystem case" (confirming a provisioned runtime artifact's
  on-disk existence) into bug class 4's closing sentence rather than a separate subsection,
  matching the document's existing prose density per bug class.

## Plan Deviations

- **Phase 2/3 verification** (altered): `check-extension-docs.sh --quiet` reported 2 FAIL
  findings (deployed script content drift for `census-count.sh`/`test-census-count.sh`) beyond
  the plan's single recorded baseline, between Phase 1's source-store commit and Phase 4's
  redeploy. Confirmed as this task's own not-yet-redeployed edits — the same class the plan's
  Deploy Ordering section already defers to Phase 4 for verify-deploy gate 5 — rather than a
  regression. Cleared incidentally by Phase 4's redeploy.
- **Phase 4** (altered): `deploy-headless.sh`'s own embedded fast-gate check reported 1 FAIL
  (Gate 20, orchestrator context budget / eager-load total) unrelated to any file this task
  edited or to any sibling commit landed since this task's starting commit — confirmed via
  `measure-eager-context.sh --check`'s file list and `git log`. Treated as pre-existing,
  out-of-scope drift, same class as the recorded `test-milestone-maturity-lib.sh` baseline
  (which this redeploy cleared incidentally).
- **Phase 4** (altered): `verify-touched.sh`'s OWED free-cost-class fallback (triggered by
  `census-methodology.md`'s unmapped sentinel path, exactly as the plan's own Scope Hypothesis
  anticipated) showed non-reproducible failures across repeated identical invocations. Confirmed
  via standalone runs and a `--jobs 1` serial re-run (102 passed, 0 failed) that this is
  parallel-execution race-condition flakiness in this specific free-cost-class suite set under
  heavy parallel load, not a regression from this task's edits. The 19 MAPPED suites (the plan's
  own predicted set) passed cleanly and deterministically on every run.

## Verification

- Build: N/A (shell/markdown task)
- Tests: Passed — `test-census-count.sh` 13/13; the 19-suite touched-path selector set (Phase 4)
  all PASS; `generate-context-line-counts.sh --check` 604/604 exact;
  `check-extension-docs.sh --quiet` PASS: all extensions OK (post-redeploy);
  `verify-deploy.sh --only-gate 5` PASS, 0 failures
- Files verified: Yes — all edits confirmed present via `git show`/`git grep`, deployed tool
  confirmed to reproduce the source-store control case (`files_scanned: 1483` find vs. `7` auto)

## Impacts

- Any future repo-wide count, file-set enumeration, or audit-result table authored under this
  agent system now has a named, discoverable rule (and a shipped, tested mechanism via
  `census-count.sh occurrences --walk`) preventing the gitignored/vendored-sweep inflation bug
  class that originally motivated this task.
- `plan-format.md`'s Scope Hypothesis guidance and `report-format.md`'s Carried-Figure Discipline
  both now point at the rule from the two places an author is most likely to need it.

## Follow-ups

- None in scope for this task. Out-of-scope, pre-existing findings recorded for visibility only
  (not actioned): Gate 20's eager-load budget overage (~2349 B drift from an unrelated cause
  between 2026-11-30 and this run), and a parallel-execution flakiness in
  `test-lint-agent-contracts.sh`/`test-lint-state-writer-boundary.sh` under the free-cost-class
  suite set's full parallel load.

## References

- Plan: `specs/511_enumeration_grep_sweeps_gitignored_venv/plans/01_git-grep-enumeration-standard.md`
- Report: `specs/511_enumeration_grep_sweeps_gitignored_venv/reports/01_git-grep-enumeration-standard.md`
- Progress files: `specs/511_enumeration_grep_sweeps_gitignored_venv/progress/phase-{1,2,3,4}-progress.json`
- Handoffs: `specs/511_enumeration_grep_sweeps_gitignored_venv/handoffs/phase-{1,2,3,4}-handoff-*.md`
- Issue log: `specs/511_enumeration_grep_sweeps_gitignored_venv/issues.jsonl`

# Implementation Summary: Task #565

- **Task**: 565 - Resolve archived prior-art paths when composing dispatch
- **Status**: [COMPLETED]
- **Started**: 2026-11-27T19:57:00Z
- **Completed**: 2026-11-27T21:03:00Z
- **Effort**: ~4.8 hours (matches plan estimate)
- **Dependencies**: None
- **Artifacts**: plans/01_resolve-archived-priorart-paths.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added archive-aware resolution of literal `specs/{NNN}_{SLUG}/...` prior-art citations embedded
in free-text task descriptions and prompts, so a citation to a task that has since been
archived by `/todo` resolves to its real `specs/archive/...` location when a dispatch is
composed, and a citation that cannot be resolved at all is annotated with an explicit inline
marker rather than passed through as a plausible dead path. Wired into the only two scripts that
compose a task's free-text description/prompt into a dispatch prompt
(`orchestrate-build-dispatch.sh`, `orchestrate-build-aux-dispatch.sh`), backed by a new dedicated
unit suite and end-to-end coverage in both composers' own test suites, then redeployed.

## What Changed

- `agent-system/extensions/core/scripts/lib/task-lookup-lib.sh` — added
  `task_lookup_resolve_path <literal_path> <repo_root>` (resolves a single literal citation
  through `task_lookup_dir`'s existing active-then-archive precedence, with a three-way return:
  0 resolved, 1 genuinely unresolvable, 2 directory-correct-but-trailing-segment-not-yet-written)
  and `task_lookup_resolve_text <text> <repo_root>` (scans free text for every such citation,
  substituting the resolved form or appending an inline `[UNRESOLVED PRIOR-ART PATH: ...]`
  marker). `task_lookup_dir` itself is untouched (confirmed via `git diff`: zero removed lines).
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — sources
  `task-lookup-lib.sh`; resolves `$description` and `$focus_prompt` into separate `*_resolved`
  variables at their two emission points, leaving the raw variables as the sole input to
  `description_fingerprint`, `sapience-retrieve.sh`, and `literature-briefing-invoke.sh`.
- `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh` — same wiring for its
  `$description`/`$prompt` emission points.
- `agent-system/extensions/core/scripts/tests/test-task-lookup-lib.sh` — new unit suite, 13
  PASS cases covering VERIFY fixtures (a)-(d) plus plan-added fixtures (e)-(h) and a negative
  control.
- `agent-system/extensions/core/scripts/tests/suite-classification.data`,
  `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` — one row each for the new
  suite.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` — new Group 25
  (6 assertions: archived-citation resolution, no double-marking, unresolvable-citation marker,
  active byte-identity, `--focus` resolution, fingerprint negative control).
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-aux-dispatch.sh` — new
  resolve-on-compose group (6 assertions covering `## Description`/`## Prompt`, including the
  `${TASK_DIR_ABS}`-embedded-match byte-identity case).
- `agent-system/extensions/core/manifest.json` — added the missing `provides.scripts` row for
  the new test suite (a Phase 2 gap surfaced at redeploy time).
- Regenerated deployed tree (mechanical, gitignored, not hand-authored).

## Decisions

- The shared text-scanning pass lives in `task-lookup-lib.sh` as a single function used
  identically by both composers, not duplicated per-composer.
- A resolvable citation is emitted silently at its resolved location; only a genuinely
  unresolvable one is annotated — the common case (an active task's citation) is byte-identical.
- `task_lookup_resolve_path` returns a THREE-WAY code, not the two-way code originally planned:
  distinguishing "genuinely unresolvable" (directory absent on both sides, or redirected and
  still dead) from "directory already correct, trailing segment simply not yet written" (e.g.
  the plan-revision aux prompt's own `${TASK_DIR_ABS}/.plan-revised.json` output-file
  instruction). Collapsing both into one failure code would force marking a legitimate
  forward-reference as unresolved, which direct testing against the real repo proved was
  happening under the original two-way design.
- Resolution happens into SEPARATE variables at the emission point only; the raw description
  stays the input to the fingerprint/memory/literature consumers (confirmed unchanged by `git
  diff` and pinned by a negative-control test).
- In-phase verification (Phases 1-4) invoked the SOURCE-STORE `run-all.sh` directly rather than
  `verify-touched.sh`, since the latter resolves the runner deploy-tree-first and would exercise
  the stale, not-yet-redeployed mirror.

## Plan Deviations

- **Phase 3** altered `task_lookup_resolve_path`'s return contract from Phase 1's original
  two-way (0/1) design to a three-way (0/1/2) design, after direct testing against the real
  repo showed the plan-revision aux prompt's `${TASK_DIR_ABS}`-embedded output-file instruction
  did NOT survive the resolve-on-compose pass unchanged under the original design. This touched
  `task-lookup-lib.sh` and its test suite, outside Phase 3's own declared `Files to modify`, and
  added fixture (h) to Phase 2's suite. Re-verified: 13/13 fixtures PASS,
  `lint-unit-integration-boundary.sh` unchanged at 2 violations across 187 discovered suites.
- **Phase 4**'s Verification criterion for `lint-fixture-dependency-declaration.sh` passes (exit
  0) for a different reason than the plan stated: neither composer suite copies the composer
  script into a sandbox (both invoke it directly via a `SKILL_REPO_ROOT` override), so neither
  is in the lint's selection population at all, rather than both correctly declaring
  `task-lookup-lib.sh` in an existing copy list.
- **Phase 5** found and fixed two real gaps during redeploy, not anticipated by the plan: a
  missing `manifest.json` `provides.scripts` row for the new test suite, and a missing
  executable bit on that same file in the source store.

## Verification

- Build: N/A (shell/bash extension, no build step)
- Tests: Passed — `test-task-lookup-lib.sh` 13/13; `test-orchestrate-build-dispatch.sh` 263/263;
  `test-orchestrate-build-aux-dispatch.sh` 29/29; the per-phase narrowed `run-all.sh --only ...
  --fail-on-new` batteries for Phases 1-4 all passed within their declared baselines; Phase 5's
  scoped `verify-touched.sh` run over all 9 touched paths showed exactly the three
  baseline-permitted failures (`test-verify-deploy-context-budget.sh` EXPECTED,
  `test-gate-slow-bucket-split.sh` and `test-lint-unit-integration-boundary.sh` NEW but each
  failing the same pre-existing case as at the starting commit), with no fourth failure.
- Files verified: Yes — `diff -q` confirms all 9 touched files are byte-identical between the
  source store and the deployed tree after the final redeploy.

## Impacts

- Every future `/orchestrate` dispatch whose composed description or prompt cites a prior task's
  artifact by its live `specs/{NNN}_{SLUG}/...` path now resolves that citation if the cited task
  has since been archived, or carries an explicit `[UNRESOLVED PRIOR-ART PATH: ...]` marker if it
  cannot be resolved at all — closing the silent-failure mode where a dispatched agent reads a
  dead path, gets nothing, and proceeds without reporting the miss.
- `description_fingerprint`-driven decision-supersession matching, memory retrieval, and
  literature-briefing queries are unaffected (confirmed by a negative-control test): they
  continue to read the raw, unresolved description.

## Follow-ups

- A stray, untracked `.return-meta.json` at the bare repository root (not under `specs/`, not
  written by this task) was observed during Phase 5's deploy verification and is almost
  certainly a concurrent sibling dispatch's artifact landed in the wrong place. Not touched by
  this task; flagged for the orchestrator/operator to investigate, since it causes
  `check-task-references.sh`'s repo-wide scan to report one unexempted finding
  (`Tasks #738 and #739 added to TODO.md...`) that is not reproducible from any file this task
  wrote.
- `lint-dead-command-recommendations.sh` reports 99 pre-existing violations across 30 files, none
  of which this task touched. Out of this task's scope; noted for a future dedicated cleanup
  task if desired.

## References

- Plan: `specs/565_resolve_archived_priorart_paths_when_composing_dis/plans/01_resolve-archived-priorart-paths.md`
- Report: `specs/565_resolve_archived_priorart_paths_when_composing_dis/reports/01_resolve-archived-priorart-paths.md`
- Progress files: `specs/565_resolve_archived_priorart_paths_when_composing_dis/progress/phase-{1..5}-progress.json`
- Handoffs: `specs/565_resolve_archived_priorart_paths_when_composing_dis/handoffs/phase-{1..5}-handoff-*.md`

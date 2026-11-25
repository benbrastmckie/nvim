# Implementation Summary: Task #714

- **Task**: 714 - Derive the slice request body from its milestone
- **Status**: [COMPLETED]
- **Started**: 2026-11-25
- **Completed**: 2026-11-25
- **Effort**: ~1.5 hours
- **Dependencies**: 710 (completed), 711 (completed), 716 (completed)
- **Artifacts**: plans/01_slice-request-body-from-milestone.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`ss_write_pr_body_if_absent` in `slice-series.sh` previously wrote a three-line pull-request-body
stub carrying only its own internal slice id and series id. It now assembles a reviewable body
mechanically (jq reads plus `printf`, no agent dispatch, no model call) from the roadmap
milestone the slice id names: the milestone's own title, aim, and gate; one entry per member
task's title; and the repository's declared closing-gate command, with the two internal ids
reduced to a single trailing provenance line. A build with no resolvable milestone degrades to
the original stub, byte-identical, and the write-only-if-absent guard is unchanged.

## What Changed

- `agent-system/extensions/core/scripts/slice-series.sh` — `ss_write_pr_body_if_absent` rewritten
  to resolve the milestone by slice id (inlined jq read of `specs/state.json`), resolve member
  titles in declared `batches[].task_ids` order from `active_projects` then the flattened
  `specs/archive/state.json` (two-source lookup, de-duplicated without re-sorting), resolve the
  closing-gate command from `.claude-extensions.json`'s `verification_scope.closing_gate` with
  the documented `bash .claude/scripts/verify-deploy.sh` fallback, and render the new template.
  Degrades to the original byte-identical three-line stub when no milestone resolves or no
  member resolves. The absence guard is restructured from a wrapping `if/fi` to an early
  `return 0` guard (behavior unchanged; see Plan Deviations).
- `agent-system/extensions/core/scripts/tests/test-slice-series.sh` — added
  `install_milestone_fixture` (seeds `specs/state.json` and `specs/archive/state.json` with one
  milestone and two members, one resolvable only from the archive) and `milestone_doc` (a
  one-slice document whose slice id equals the fixture milestone's id), plus 8 new assertions
  covering body content (title/aim/gate/member entries), the no-task-reference constraint
  (sourcing `scripts/lib/task-reference-patterns.sh`'s own pattern), the no-bare-id constraint
  above the trailing provenance line, the how-to-check line's resolved gate command, the
  write-once contract, and the D5 degrade path (compared against a literal expected string).
- The deployed `.claude/` tree (gitignored build artifact) was regenerated via
  `deploy-headless.sh` to carry both edits forward; this produced no git-trackable diff since
  `.claude/` is not tracked in this repository.

## Decisions

- Per-member entries use the member's `title`, not its `description` — the report measured 0 of
  141 live task titles matching the task-reference pattern, versus widespread task-number
  citations in `description`/`rationale` fields.
- The how-to-check line always discloses "No per-slice check ran" per the owning design record
  (`specs/decisions/slice-command-one-path-to-review.md`), since no per-slice self-check command
  exists yet.
- The gate-command fallback mirrors `verification_scope_closing_gate`'s own documented default
  (`bash .claude/scripts/verify-deploy.sh`) exactly, inlined rather than sourced for the same
  static-source-assertion reason the file's other inlined lookups already use.

## Plan Deviations

- **Task 1.6** (absence guard) altered: restructured `if [ ! -f "$path" ]; then ... fi` into an
  early `[ -f "$path" ] && return 0` guard immediately followed by the same `mkdir -p "$dir"`, to
  avoid nesting the much larger lookup/assembly block inside one `if`. The write-only-if-absent
  behavior itself is unchanged and is directly covered by the suite's write-once assertion.

## Verification

- Build: N/A (shell scripts; no compiled build step)
- Tests: Passed — `test-slice-series.sh` reports 76 passed, 0 failed (up from 68 before this
  task, exactly the 8 new cases added)
- Files verified: Yes — both changed files diff-clean between the source store and the
  redeployed `.claude/` tree
- Scoped touched-path check (`verify-touched.sh` over both changed files): green (1 suite
  selected, 1 passed, 0 failed, 0 owed)
- `deploy-headless.sh`: `RESULT=landed_verify_clean`, `verify-deploy PASS -- 41 check(s), 0
  failure(s)`
- A scratch build against this repository's own live `specs/state.json` (milestone id matching
  this task's own milestone) rendered the title, aim, gate, and all six member entries correctly,
  including this task's own title, with no task-number reference and no bare id above the
  provenance line

## Impacts

- A pull request `gh pr create --body-file` submits for a built slice is now reviewable on its
  own terms: a reviewer sees what the request changes, why, what it belongs to, and how CI
  checks it, instead of two internal identifiers.
- No schema change: a slice's `id` already equals its milestone's `id`, so no new field was
  added anywhere.

## Follow-ups

- Re-deriving `ss_cmd_build`'s `--title` argument live from the milestone (rather than the
  slice document's own cached title) is a legitimate, separable follow-up noted in the plan's
  Non-Goals; this task's VERIFY BY does not reach it.
- A per-slice self-check command remains a separately-tracked gap this task's how-to-check line
  explicitly discloses rather than papers over.

## References

- Plan: `specs/714_slice_request_body_from_milestone/plans/01_slice-request-body-from-milestone.md`
- Report: `specs/714_slice_request_body_from_milestone/reports/01_slice-request-body-from-milestone.md`
- Progress files: `specs/714_slice_request_body_from_milestone/progress/phase-{1,2,3}-progress.json`
- Handoffs: `specs/714_slice_request_body_from_milestone/handoffs/`

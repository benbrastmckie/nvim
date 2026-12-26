# Implementation Summary: Task #833

- **Task**: 833 - Let a phase commit leave out a path its plan declares uncommittable
- **Status**: [COMPLETED]
- **Started**: 2026-12-26T18:00:00Z
- **Completed**: 2026-12-26T19:30:00Z
- **Effort**: ~2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_declared-uncommittable-path.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`git-commit-phase.sh` derived its phase-commit pathspec solely from a progress file's
`files_touched`, with no channel for a plan to declare "this path is touched, lives in this
repository, and must still never be staged" — a run-output artifact whose content is a
measurement of the run that produced it, not a checked-in derived surface to keep fresh. Phase 1
added `scripts/lib/uncommittable-path-lib.sh`, a fail-open reader for a new
`.claude-extensions.json` sibling key `uncommittable_paths`, modelled structurally on
`derived-artifact-probe-lib.sh`. Phase 2 wired it into `git-commit-phase.sh`'s pre-Containment
classification region (placed before the Containment Self-Check's own derived-output-prefix
widening, so the drop always wins over that widening for a path declared under both keys),
with a distinct drop message, its own `uncommittable path` issue class, a third refusal arm on
`propose_file_scope_addition()`, and documentation in `repo-level-declarations.md` and
`git-staging-scope.md`.

## What Changed

- `agent-system/extensions/core/scripts/lib/uncommittable-path-lib.sh` — new library: exports
  `uncommittable_entries <repo_root>` and `uncommittable_match <repo_root> <path>` (exact-match
  or directory-prefix containment, trailing slashes normalized, no glob/ancestor matching),
  fail-open on every absence/malformation path.
- `agent-system/extensions/core/scripts/tests/test-uncommittable-path-lib.sh` — new suite, 12
  cases covering absence, malformed entries/paths, exact match, directory-prefix match (with and
  without a declared trailing slash), a same-named-prefix sibling that must NOT match, and a path
  declared under both `uncommittable_paths` and `derived_artifact_probes.derived_output_dirs`.
- `agent-system/extensions/core/scripts/git-commit-phase.sh` — new Uncommittable-Path
  Classification block, placed immediately after the Repository Classification block and before
  the Containment Self-Check; a third explicit refusal arm on `propose_file_scope_addition()`
  (the function the plan calls `_fsa_deposit_proposed_file_scope`, a stale name — see Plan
  Deviations); a new `UNCOMMITTABLE-PATH CLASSIFICATION` header subsection.
- `agent-system/extensions/core/scripts/tests/test-git-commit-phase.sh` — Cases 60-62: a basic
  drop (distinct message, issue row, no `proposed_file_scope` entry), precedence over the
  derived-output-prefix widening when declared under both keys, and a no-declaration fixture
  demonstrating byte-identical fallthrough to the pre-existing scope-excursion path.
- `agent-system/extensions/core/manifest.json`, `agent-system/extensions/core/scripts/tests/suite-selection-map.data`
  — registration for the two new Phase 1 files (via `sync-manifest-scripts.sh --write` and a new
  map row), closing the `__FULL_SWEEP__` gap `suite_selection_select` would otherwise return for
  this phase's own new surfaces.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — new
  `uncommittable_paths` Sibling-Key Index row, Overview sentence, and a full entry-schema section
  (shape, fail-open table, precedence rule, why it is not unified with `derived_artifact_probes`).
- `agent-system/extensions/core/context/standards/git-staging-scope.md` — a new "third drop
  class" subsection beside the existing `scope excursion` / `source store excursion` write-ups.

## Decisions

- The declaration lives in `.claude-extensions.json`'s `uncommittable_paths` key (plan's own
  Decisions section), not the progress file or the dispatch directive — the repository-level,
  loader-survived declaration point, matching `derived_artifact_probes`'s precedent.
- The drop always wins over the derived-output-prefix widening for a path declared under both
  keys: the classification runs before the Containment Self-Check's widening is ever consulted.
- No `proposed_file_scope` deposit for a declared-uncommittable path, enforced in two places: the
  classification sits in the pre-Containment region whose drops never reach the deposit helper,
  and `propose_file_scope_addition()` carries its own defensive third refusal arm.

## Plan Deviations

- **Phase 2, Task 1 (re-read at HEAD) / Task 5 (third refusal arm)**: the plan's Decisions and
  Scope Hypothesis sections cite the deposit-refusal function as `_fsa_deposit_proposed_file_scope`
  at `git-commit-phase.sh:527-556`. At HEAD the function at that location is actually named
  `propose_file_scope_addition` — same two pre-existing refusal arms (deployed-tree,
  repository-classification), same shape. The third refusal arm was added there under its real
  name; no behavioral deviation, a plan-authoring-time citation mismatch only. Recorded via
  `issue-record.sh` (class `stale plan citation`).

## Verification

- Build: N/A (bash scripts)
- Tests: `test-uncommittable-path-lib.sh` 12/12 pass; `test-git-commit-phase.sh` 149/149 pass
  (142 pre-existing + 3 new cases/7 new assertions), including Case 35 (regenerated derived
  surface still staged) and Case 62 (no-declaration, byte-identical fallthrough).
  `test-manifest-scripts-sync.sh` and `test-suite-selection-data-shape.sh` both green; the latter
  confirmed `suite_selection_select` no longer returns `__FULL_SWEEP__` for this phase's own new
  path set once the map row landed. All suites re-confirmed green from the deployed tree after
  the mid-phase redeploy.
- Files verified: Yes
- Deploy: `deploy-headless.sh` run mid-Phase-2 per the Deploy Ordering requirement (all
  source-store edits land before the phase's final redeploy run). `verify-deploy.sh`'s own
  43-check battery reported 1 unrelated, pre-existing finding (see Impacts below); not fixed
  here, out of this task's scope. The complete gate set is otherwise deferred to the
  once-per-invocation orchestration close per this task's own Batch Gate Deferral directive.

## Impacts

- A future plan can now declare a generator-owned run-output path uncommittable without
  resorting to excluding it from `files_touched` entirely (which would also defeat the
  completeness check) or accepting it being silently staged every run.
- Unrelated, pre-existing finding surfaced by the mid-phase redeploy's own `verify-deploy.sh`
  pass: `agent-system/extensions/typescript/skills/skill-typescript-research/SKILL.md` is
  missing a `## MUST NOT (Postflight Boundary)` section (confirmed via `git log` to have been
  last touched by a different, unrelated task). Recorded via `issue-record.sh`, left unfixed —
  out of this task's declared scope.

## Follow-ups

- None required for this task's own DONE WHEN criteria. The `skill-typescript-research/SKILL.md`
  postflight-boundary finding above is a candidate for a separate, narrowly-scoped follow-up task.

## References

- `specs/833_declared_uncommittable_path_in_phase_commit/plans/01_declared-uncommittable-path.md`
- `agent-system/extensions/core/scripts/lib/uncommittable-path-lib.sh`
- `agent-system/extensions/core/scripts/git-commit-phase.sh`
- `agent-system/extensions/core/context/standards/repo-level-declarations.md`
- `agent-system/extensions/core/context/standards/git-staging-scope.md`

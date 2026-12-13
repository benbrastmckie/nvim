# Implementation Summary: Task #802

- **Task**: 802 - Rule on the diverged .opencode/extensions/z3 copy and land the ruling as either its removal or its coverage
- **Status**: [COMPLETED]
- **Started**: 2026-12-10T18:00:00Z
- **Completed**: 2026-12-10T19:20:00Z
- **Effort**: 1.25 hours
- **Dependencies**: None
- **Artifacts**: plans/01_opencode-z3-divergence-ruling.md, reports/01_opencode-z3-divergence-ruling.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Landed the ruling on `.opencode/extensions/z3` as a scoped deletion of that one directory,
per the recorded `.decisions.json` answer. The frozen-tree policy in `.opencode/README.md`
(`## Status: Frozen`) now carries a narrow, present-tense carve-out limited to a directory whose
name corresponds to no extension directory in `agent-system/extensions/`; every other
`.opencode/extensions/` sibling stays covered by the blanket "nothing is deleted" default.

## What Changed

- `.opencode/README.md` — added the carve-out to the `## Status: Frozen` section's "Nothing is
  deleted" bullet; removed the `z3` extension-table row, its prose extension-list mention, and
  its parenthetical extension-context note; updated the stale "11 language/domain-specific
  extensions" count to 10 to match the removed row.
- `.opencode/extensions/README.md` — removed the `z3` directory-list entry.
- Deleted the 14 git-tracked files under `.opencode/extensions/z3/` (`git rm -r`): `EXTENSION.md`,
  `README.md`, `agents/z3-implementation-agent.md`, `agents/z3-research-agent.md`,
  `context/project/z3/README.md`, `context/project/z3/domain/smt-patterns.md`,
  `context/project/z3/domain/z3-api.md`, `context/project/z3/patterns/bitvector-operations.md`,
  `context/project/z3/patterns/constraint-generation.md`, `index-entries.json`, `manifest.json`,
  `opencode-agents.json`, `skills/skill-z3-implementation/SKILL.md`,
  `skills/skill-z3-research/SKILL.md`.

## Decisions

- **Ruling**: scoped deletion of `.opencode/extensions/z3` only, per the recorded
  `.decisions.json` answer. Grounds (also recorded in the Phase 2 commit body): the directory's
  name corresponds to no extension directory in `agent-system/extensions/` (its identity was
  fully retired by the solver rename); nothing in the copy was salvaged, because every
  difference from the current source store is explained by the source store's own schema
  evolution past the copy's last touch (file mtimes March-May 2026); and the remaining
  `.opencode/extensions/` siblings are explicitly out of scope for this task.
- **Nothing-salvaged disposition**: none of the 8 differing files (of the 14 total) carried a
  fix, correction, or improvement absent from the current `agent-system/extensions/solver`
  source — every difference was strictly an artifact of the copy predating later schema changes
  (`task_type` -> `language`, `routing_agents` -> `routing`, `Agent tool` -> `Task tool`,
  `.claude/agents/...` -> `.opencode/agent/subagents/...` paths). Nothing was carried forward.
- **Sibling scope-out**: this ruling covers `z3` only. The research report's sibling census
  (`specs/802_opencode_z3_divergence_ruling/reports/01_opencode-z3-divergence-ruling.md`,
  Findings -> "Sibling divergence is pervasive, not z3-specific") shows every one of the 13 other
  shared-name `.opencode/extensions/*` directories diverges from its `agent-system/extensions/`
  counterpart by a comparable or larger file-count delta, and `.opencode/extensions/memory` is
  fully orphaned (its upstream was deleted in task 706 with no mention of the `.opencode/` copy).
  That table is the starting census for a separate follow-up task; this task does not rule on,
  audit, or touch any sibling.
- **Why deletion rather than regeneration+gate-coverage**: regeneration would reverse the frozen
  policy's "not generated" default for one directory only, require building an OpenCode-dialect
  translation of the now much larger `solver` extension (including cloud-offload tooling with no
  precedent in the old `z3` shape), and buy no systemic drift protection since 13 other siblings
  would remain exactly as uncovered as before. Scoped deletion is reversible via git history and
  leaves the frozen policy's blanket default intact for every other directory.

## Plan Deviations

- **Task 1.4** altered: also updated the stale "11 language/domain-specific extensions" prose
  count to 10 in `.opencode/README.md`, as a direct consistency consequence of removing the `z3`
  table row from the same file in the same edit.

## Verification

- Build: N/A (markdown/config-only change).
- Tests: `bash .claude/scripts/verify-touched.sh` (narrowed per the dispatch's Batch Gate
  Deferral directive) — Phase 1's two touched README files: 20 of 21 suites passed (1 expected
  baseline failure, `test-gate-cache-equivalence.sh`). Phase 2's 14 deleted paths: 83 mapped
  suites (81 passed, 1 expected baseline failure, 1 NEW) plus 102 OWED-fallback suites (all
  passed). The one NEW failure (`test-verify-deploy-context-budget.sh`) reported findings
  exclusively about `agent-system/extensions/solver/**` deployed-vs-source drift and an
  `index-entries.json` line-count mismatch for `project/solver/domain/cloud-offload.md` — both
  inside sibling task 800's declared, concurrently uncommitted file_scope at the time of the run
  (confirmed via `git status`), not inside this task's own touched paths. Recorded via
  `issue-record.sh` as a sibling in-flight artifact, not a regression from this deletion. The
  complete gate set (`verify-deploy.sh`) is deferred by name to the once-per-batch
  orchestration close, per the dispatch's Batch Gate Deferral directive.
- Files verified: Yes — `git ls-files .opencode/extensions/z3` returns nothing and the directory
  is absent from disk; a repo-wide `git grep -n "extensions/z3"` shows every remaining hit
  confined to `specs/**` (archived task records, exempt from the deliverable rules) or a
  pre-existing `install-extension.sh`/`uninstall-extension.sh` usage-example comment naming the
  unrelated `.claude/extensions/z3` path; no dangling link into the deleted directory survives.

## Impacts

- `.opencode/extensions/` now holds 10 extension directories instead of 11; nothing else in the
  frozen tree references the removed directory.
- The frozen-tree policy (`.opencode/README.md`'s `## Status: Frozen` section) now documents a
  checkable, present-tense carve-out condition (a directory whose name corresponds to no live
  `agent-system/extensions/` identity) for any future directory that reaches the same state,
  without reopening the blanket "nothing is deleted" default for anything else.

## Follow-ups

- A separate follow-up task should survey and rule on the remaining 13 diverged
  `.opencode/extensions/*` siblings plus the fully-orphaned `.opencode/extensions/memory`, using
  the file-count census in `specs/802_opencode_z3_divergence_ruling/reports/01_opencode-z3-divergence-ruling.md`'s
  Findings section as its starting point. This task deliberately does not create that follow-up
  task itself.

## References

- `specs/802_opencode_z3_divergence_ruling/reports/01_opencode-z3-divergence-ruling.md`
- `specs/802_opencode_z3_divergence_ruling/plans/01_opencode-z3-divergence-ruling.md`
- `specs/802_opencode_z3_divergence_ruling/.decisions.json`

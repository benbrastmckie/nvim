# Implementation Summary: Task #797

- **Task**: 797 - A command that answers which batch to run next, scoped to a goal and ranked by priority
- **Status**: [COMPLETED]
- **Started**: 2026-12-15T23:03:00Z
- **Completed**: 2026-12-16T00:30:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: 480 (completed), 605 (completed), 745 (completed), 789 (completed/archived)
- **Artifacts**: plans/01_next-batch-command-ranking.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a `READY_PRIORITY_RANK` accessor to the readiness library, a `--goal` scoping argument
and within-group priority ordering to `orchestrate-suggest-next-batch.sh`, and a new cold-start
`/next` command (backed by a direct-execution `skill-next`) that wraps the suggester read-only
and gates its `--write-edges` path behind one approval. All five plan phases completed and are
deployed; the deployed tree verifies clean.

## What Changed

- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` — added `READY_PRIORITY_RANK`
  (populated inside `build_ready_set()`'s existing single `jq` pass, every entry read) and
  `task_priority_rank()`. Switched the jq/read field delimiter from a literal tab to `\x01`
  after discovering a real bug: bash collapses adjacent tab (IFS-whitespace) delimiters, which
  silently misread every declared priority as "unset" the moment a 4th field followed the
  empty-capable `dep_pairs_csv` field.
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` — added `--goal
  <value>` (resolved once against `active_topics` then `roadmap_milestones[].id`, case-insensitive,
  rejected for `--alternatives`), the `_priority_order_stdin()` within-group ordering primitive
  wired into the territory/topic/width doctrines, three distinct goal-outcome messages, a new
  header section (g), and a fix to `mode_alternatives()`'s own subshell-scoping footgun
  (it built its ready pool via a process substitution that never populated
  `READY_PRIORITY_RANK` in the right shell scope, matching `mode_next_batch()`'s own
  already-documented fix for the identical footgun).
- `agent-system/extensions/core/commands/next.md` (new) — the `/next` command.
- `agent-system/extensions/core/skills/skill-next/SKILL.md` (new) — the direct-execution skill.
- `agent-system/extensions/core/manifest.json`, `merge-sources/claudemd.md`, `README.md`,
  `index-entries.json` — registration.
- `agent-system/extensions/core/context/reference/state-management-schema.md` — corrected the
  `priority` field's stale "no script consumes this field" clause.
- `agent-system/extensions/core/context/patterns/batch-orchestration-guardrails.md` — new
  "Within-group priority ordering and goal scoping" subsection.
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — a reviewed,
  dated `eager_load.baseline_bytes` move (80,600 -> 80,700) for the new discoverability rows'
  floor cost, after two trim passes recovered most of the initial overage.
- Both test suites (`test-task-readiness-lib.sh`, `test-orchestrate-suggest-next-batch.sh`)
  extended with fixtures for every new behavior.
- A regenerated deployed `.claude/` tree.

## Decisions

- `--goal` scopes which candidate sets get probed, never what establishes admissibility; it is
  accepted for `--next-batch` only.
- Priority ordering is strictly within a selection-doctrine group, never across groups or
  doctrines — this is what preserves the territory-mandatory `--max-tasks` guarantee.
- The DONE-WHEN edge-landing and priority-reorder demonstrations run in the test harness's own
  scratch project root (via a new `set_shared_record_paths()` fixture helper for the
  territory-reorder case, since a real file_scope collision's rendering is always ascending by
  task number regardless of priority), never against the live `specs/state.json`.

## Plan Deviations

- **Task 1.1** altered: the jq/bash field delimiter is `\x01`, not a literal tab, after a real
  bug was caught by this phase's own new test fixtures (see What Changed).
- **Task 2.7** altered: additionally fixed `mode_alternatives()`'s latent subshell-scoping
  footgun (see What Changed) — not asked for literally, but required for `--goal`'s priority
  ordering to actually take effect under Mode B.
- **Task 5.1** altered: `deploy-headless.sh` ran six times, not once — see Verification below.
- **Task 5.5** altered: `--goal M31` resolved to "matched, zero ready members in scope" rather
  than a nonempty narrowed set (the live store's current state), still a valid demonstration of
  narrowing; `--goal M17` was additionally run to show the nonempty case.
- Phase 3's `skill-next/SKILL.md` first draft used an inline session-id generator instead of the
  canonical `common_session_id()`, caught by `test-common-lib.sh` during Phase 5's own
  verification and fixed before this task completed — not a plan deviation per se, but a defect
  introduced and corrected within this same implementation.

## Verification

- Build: N/A (bash/markdown)
- Tests: `test-task-readiness-lib.sh` and `test-orchestrate-suggest-next-batch.sh` both green in
  source-store mode (Phases 1-2) and in deployed mode (Phase 5, post-redeploy) — 35 and 56 cases
  respectively, 0 failures.
- `verify-deploy.sh` (unscoped): PASS, 43 checks, 0 failures, after six `deploy-headless.sh`
  runs. The first run's only failure was gate 20 (eager-load total over baseline), caused by
  this task's own new discoverability rows and resolved with a trim plus a reviewed, dated
  baseline move. Runs 2-3 caught and fixed a real regression (skill-next's inline session-id
  generator). Runs 4-5 each hit a transient, unrelated drift finding
  (`agent-system/extensions/git/scripts/slice-series.sh`) caused by a live, concurrently-dirty
  sibling dispatch in the same `/orchestrate` batch — confirmed via `git status`, not
  remediated by this task, resolved on its own by the next run.
- `verify-deploy.sh --only-gate 3,5,13` (the deferred drift gates): PASS.
- `check-extension-docs.sh --quiet`: zero Rule A/R/T/V findings.
- All five DONE-WHEN cold-start demonstrations (cold-start render, byte-identical default form,
  goal narrowing for both a topic and two milestones, unmatched-goal messaging, `--goal` rejected
  for Mode B) ran against the real deployed command and passed.
- `.claude/CLAUDE.md` (regenerated) carries the `/next` Command Reference row and the
  `skill-next` Skill-to-Agent Mapping row.

## Impacts

- An operator or agent can now get a next-batch suggestion from a cold start via `/next`,
  optionally scoped to a goal, without first choosing a batch by hand.
- A declared `priority` field now has a real, narrow, documented effect (within-group ordering
  in the mechanical selection doctrines) for the first time since the field was introduced.
- `orchestrator-context-budget.json`'s `eager_load.baseline_bytes` moved from 80,600 B to
  80,700 B — a durable, reviewed record, not a rolling target.

## Follow-ups

- Observed during this task, not remediated: `test-batch-admission-lib.sh`'s case (21e) ("layer
  3 issues exactly one git subprocess") fails reproducibly in this environment even though both
  the test file and the library it exercises are byte-identical to this task's own starting
  commit — confirmed pre-existing and unrelated to any of this task's five phases.
- A Phase 1 commit (`8bb8cbbbc`) unintentionally swept in unrelated, pre-existing dirty content
  (tasks 862-868 creation, a dependency edge for task 837) via `git-commit-phase.sh`'s
  unconditional `specs/state.json`/`specs/TODO.md` staging, caused by concurrent sibling
  dispatch activity already present in the working tree before this dispatch began. Reported to
  the team lead at the time; no data was lost, only commit attribution.

## References

- `specs/797_next_batch_command_and_priority_ranking/plans/01_next-batch-command-ranking.md`
- `specs/797_next_batch_command_and_priority_ranking/reports/01_next-batch-command-ranking.md`
- `specs/797_next_batch_command_and_priority_ranking/progress/phase-{1..5}-progress.json`

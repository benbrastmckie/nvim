# Implementation Summary: Task #881

- **Task**: 881 - Propose a milestone for every new task, with none as an explicit choice
- **Status**: [COMPLETED]
- **Started**: 2026-12-17T00:00:00Z
- **Completed**: 2026-12-17T02:35:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: 559 (serialization, shares `multi-task-creation-standard.md`)
- **Artifacts**: plans/01_milestone-assignment-at-creation.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Every task-creation surface now proposes a milestone from showable evidence, records `none` as a
deliberate disposition when there is none, and writes membership in the same `state-write.sh`
call that creates the task. The judgment lives exactly once, in a new
`context/patterns/milestone-assignment-pattern.md`; the five surfaces carry a path reference and
a capture variable, never a copy of the ranking rules. All seven phases completed, the source
store redeployed, and `verify-deploy.sh` passes.

## What Changed

- `agent-system/extensions/core/context/patterns/milestone-assignment-pattern.md` — Created. The
  one home of the judgment: the store probe, the three ranked signals (dependency on a member;
  a path shared with a member; a topic resolving to exactly one non-closed milestone), the
  `clear`/`ambiguous`/`none` verdict rule, the evidence-line format, the never-on-wording rule,
  Mode B inheritance, Mode C's non-interactive default, the non-interactive escape valve, the
  fused write with its join-or-form bounds, and the `none` disposition.
- `agent-system/extensions/core/index-entries.json` — New entry for the pattern plus reconciled
  `line_count` values for every context file this task moved.
- `agent-system/extensions/core/context/schemas/state-schema.json` — New
  `definitions.projectEntry.properties.milestone_disposition`: an object with a single-value
  `disposition` enum, `decided_at`, `decided_by`, and an optional 140-character `rationale`.
- `agent-system/extensions/core/scripts/validate-state.sh` — `KNOWN_ENTRY_FIELDS` gains
  `milestone_disposition`; the inline comment claiming no drift test exists for the
  schema/validator pair is corrected to name the test that does.
- `agent-system/extensions/core/context/reference/state-management-schema.md` — Project Entry
  Fields table row for the new field.
- `agent-system/extensions/core/commands/task.md` — New Step 5.8 with the escape valve and the
  store probe; the membership write fused into Step 6's existing single filter; Step 7's
  pathspec gains the resolved roadmap output path; Step 8 states a no-question assignment.
- `agent-system/extensions/core/context/workflows/meta-interview.md` — Interview Stage 4.9 and
  the mirrored Prompt Mode Step 4.7, both automatic with no gate of their own; a Milestone
  column and explanatory paragraph in Stage 5's existing confirmation table.
- `agent-system/extensions/core/skills/skill-meta/SKILL.md` — `milestone_cells[]` threaded
  through `collected_answers` into the delegation context.
- `agent-system/extensions/core/agents/meta-builder-agent.md` — Stage 6 step 2.6 reads the
  already-derived cell with no judgment of its own; the write fused into the existing per-task
  filter; the commit pathspec gains the roadmap path on a membership write.
- `agent-system/extensions/core/skills/skill-fix-it/SKILL.md` — Derivation on Step 8.2d where the
  audit verdicts already land, rendered into the existing confirmation and Step 10's results;
  fused write at Step 9.1; regeneration and pathspec at Steps 9.4 and 11.
- `agent-system/extensions/core/skills/skill-spawn/SKILL.md` — Stage 10.6 applies Mode B
  (inherit from the blocked parent); fused write at Stage 11; regeneration and `stage_paths` at
  Stages 14b and 15.
- `agent-system/extensions/core/skills/skill-fix/SKILL.md` — One paragraph recording that `/fix`
  inherits Step 5.8 through the same escape valve, plus the one caveat inheritance does not
  cover: a task sited in a different repository must read THAT repository's own
  `roadmap_milestones`.
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md` —
  Component 9 (Milestone Assignment, Required), a `Milestone Assignment (9)` compliance column
  with a per-surface cell, the checklist entry, and the reference-implementation row.
- `specs/state.json`, `specs/TODO.md`, `specs/ROADMAP.md` — Task 899 created to record the
  `/review` exclusion, and placed in milestone M22.
- A regenerated `.claude/**` deployed tree and the deploy-rewritten `.claude-extensions.json`.

## Decisions

- **`milestone_disposition` is negative-only.** It records a deliberate `none` and never a
  positive membership, because the positive answer already has exactly one home in
  `roadmap_milestones[].batches[].task_ids` and a second copy would diverge the first time
  `roadmap-agent` moved the task. Absent means never asked; present means decided.
- **The write is fused, never a helper script.** Membership goes into the same jq filter, under
  the same mutex, as the task creation, so `task_ids` can never name a not-yet-existing task.
- **A non-unique first non-empty rank is `ambiguous`, never `clear`.** In this repository the
  topic `agent-system` alone spans eight open milestones, so a topic-only signal is almost never
  decisive; treating it as clear would place tasks on the strength of nothing.
- **The `/review` follow-up was itself placed by the new pattern**, not filed unplaced. Its
  backlog audit returned `overlaps-open` against #881 with `shared_paths` naming
  `multi-task-creation-standard.md` — exactly the pattern's rank (b) evidence — giving a `clear`
  verdict for M22 with no judgment call. M22's first batch already held 8 task ids, so the
  pattern's own join conditions declined the join and formed a new batch at the end.

## Plan Deviations

- **Task 3.4** altered: `/task` Step 5.8's description of its proposal input was reworded to pass
  `$backlog_audit` to the pattern rather than naming the audit field the pattern ranks on. The
  literal field name made Phase 6's own restated-rule grep fire on a surface, which DONE WHEN
  forbids; the reworded form carries the same information without restating a rule.
- **Task 5.1** altered: `/fix-it`'s existing batch confirmation at Step 8.2d is conditional (it is
  skipped entirely when `prompt_worthy_count` is 0), so rendering the milestone cell only there
  would leave it unshown in the common case. The cell renders in that question's body when it
  fires and in Step 10's results display always — still no new question, and never silent.
- **Task 4.4** widened: `skill-meta/SKILL.md`'s `collected_answers` table did not document
  `entry_route_cells` at all despite `meta-builder-agent` consuming it, so threading
  `milestone_cells[]` "exactly as `entry_route_cells` is threaded" would have meant documenting
  nothing. Both rows were added, making the chain explicit rather than implicit.
- Phase 4 additionally reconciled the `line_count` drift its own Phase 2 edits introduced, rather
  than carrying known drift forward to Phase 7's reconciliation step.

## Verification

- Build: N/A (no compiled surface)
- Tests: Passed. Per-phase narrowed `verify-touched.sh` runs: Phase 1 102/102, Phase 2 14/14,
  Phase 3 5/5 (1 skipped), Phase 4 39/40, Phase 5 30/31, Phase 7 185/187 across two batches.
  Every Phase 4 and Phase 5 failure was `test-verify-deploy-context-budget.sh`'s baseline-fixture
  cleanliness assertion — a gate-3/gate-5 consumer whose 8 findings all named source-store paths
  this task had edited but not yet redeployed. After the Phase 7 redeploy it passes 15/15.
- Gates: `verify-deploy.sh` PASS, 43 checks, 0 failures, after the redeploy. Gates 3, 5 and 13
  re-probed with `--only-gate 3,5,13 --skip-unchanged`: PASS, 4 checks, 0 failures. The
  baseline recorded in the plan (gates 3 and 5 FAIL with 5 and 3 findings, every one attributable
  to a concurrent task's uncommitted edits) is now superseded: no finding names any path, foreign
  or otherwise.
- `check-task-references.sh` exits 0 over every path this task touched.
- `lint-option-rendering.sh` exits 0.
- `generate-context-line-counts.sh --check`: 0 mismatch, 0 null across all 622 entries.
- `test-validate-state.sh`'s two set-equality drift assertions pass from the source store,
  confirming the schema and the validator's hardcoded roster were edited together.
- `validate-state.sh specs/state.json` reports no `Unknown entry field: milestone_disposition`
  against the post-redeploy deployed validator, and Check 13 PASS after the task-899 placement.
- The restated-rule grep over all eight surfaces returns only two hits, both inside the pattern
  file itself.
- `grep -c 'AskUserQuestion'` unchanged from its recorded pre-edit value in
  `skill-fix-it/SKILL.md` (8) and `skill-spawn/SKILL.md` (1); Stage 5 of `meta-interview.md`
  still offers exactly four options. `commands/task.md` gains exactly one question, on the
  ambiguous branch only.
- Deployed mirror of the new pattern file is byte-identical to source, and
  `.claude/context/index.json` carries its row.
- Batch gate deferral honoured: this task's `full` tier was discharged against the scoped
  narrowing form throughout, never an independent full battery.

## Premise Re-Validation

Checked against live state at implement time, as the dispatch requires, and stated even where it
only confirms the record:

- **Confirmed, re-measured.** The record's `38 of 79` unplaced-task figure and the research
  report's `41 of 92` both measure a moving population; the live count at implement time is
  **40 of 89 open tasks in no non-closed milestone**. The defect is real and the direction is
  unchanged; the figure is not a fixed quantity.
- **Confirmed unchanged.** No task-creation surface mentioned a milestone before this work:
  `grep -ci milestone` returned 0 for all of `commands/task.md`, `skills/skill-fix-it/SKILL.md`,
  `skills/skill-spawn/SKILL.md`, `skills/skill-fix/SKILL.md`, `agents/meta-builder-agent.md` and
  `context/workflows/meta-interview.md`.
- **Confirmed.** The source store resolves to
  `/home/benjamin/.config/nvim/agent-system/extensions/core` via
  `.extensions.core.source_dir`. No file was hand-authored under `.claude/**`.
- **Confirmed.** `validate-state.sh` does hardcode `KNOWN_ENTRY_FIELDS` rather than reading the
  schema, and the set-equality drift test does exist and does fail on a one-sided edit. The
  plan's correction of the research report stands.
- **Confirmed.** The plan's Scope Hypotheses both held: `context/workflows/meta-interview.md`
  carries an `index-entries.json` entry (summary reviewed against the new content; no change
  required, since it names the file's role rather than its stage roster), and neither
  `skill-fix-it/SKILL.md` nor `skill-spawn/SKILL.md` is in the context index. Core's `README.md`
  carries no per-file row for any of them.

## Impacts

- A task created by any of the five surfaces from now on either belongs to a milestone or carries
  a recorded reason it does not, so later counts can distinguish "decided" from "never asked".
- `roadmap-agent` keeps every judgment it had: order, batch shape, descriptions, milestone
  creation and reordering, and moving any task placed at creation time.
- A repository with no milestone layer is unaffected — every surface probes
  `roadmap_entries_shape` first and skips silently on `none`.
- Non-interactive and programmatic creations complete without a prompt, through the same escape
  valve `/task` Steps 5.5 and 5.6 already established.

## Follow-ups

- **Pre-existing, outside this task's scope, reported not absorbed**:
  `.claude/scripts/tests/test-batch-admission-lib.sh` case (21e) fails — "layer 3 issues exactly
  one git subprocess, regardless of dirty-path count", `count_1=1632` vs `count_10=1863`
  (140 passed, 1 failed). Its subject is `scripts/lib/batch-admission-lib.sh`, which this task
  never touched, and whose most recent commit belongs to an unrelated task. It reproduces
  identically when the suite runs in isolation, so it is not an artifact of the shared tree, and
  `run-all` classifies it NEW — it is not on the expected-failures roster. `verify-deploy.sh`
  reports PASS because its slow-suite gate is skipped under `--skip-slow`, which is why only a
  touched-path run surfaces it. It will trip any future `verify-touched.sh` run that selects this
  suite.
- Task 899 records the `/review` exclusion and is placed in M22, depending on this task.
- `/task --review` and `/task` Expand Mode remain unwired for Component 9, recorded honestly as
  `No (not yet wired)` in the compliance table rather than left blank.
- `verify-touched.sh` recorded 1 owed path during Phase 1, deferred to the once-per-invocation
  batch-gate close rather than forgiven; the record is in this task's
  `records/full-sweep-owed.jsonl`.

## References

- `specs/881_propose_milestone_for_every_new_task/plans/01_milestone-assignment-at-creation.md`
- `specs/881_propose_milestone_for_every_new_task/reports/01_milestone-assignment-at-creation.md`
- `specs/881_propose_milestone_for_every_new_task/progress/phase-{1..7}-progress.json`
- `specs/881_propose_milestone_for_every_new_task/issues.jsonl`
- `agent-system/extensions/core/context/patterns/milestone-assignment-pattern.md`

# Research Report: Task #390

**Task**: 390 - Migrate seven mis-sited agent-system tasks out of BimodalLogic and retire one
duplicated upstream
**Started**: 2026-12-01T23:00:00Z
**Completed**: 2026-12-01T23:29:00Z
**Effort**: ~1.5 hours (verification-heavy; no write work required)
**Dependencies**: 391 (agent_system_task_siting_and_target_root) — confirmed archived/terminal
**Sources/Inputs**: this repository's `specs/state.json`/`specs/archive/**`, BimodalLogic's
`specs/state.json`/`specs/TODO.md`/`specs/archive/**`/git history (`~/Projects/BimodalLogic`),
`agent-system/extensions/core/context/patterns/cross-repo-task-migration.md`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The migration this task describes has already happened, in full, through an independent
  mechanism — not through this task's own dispatch lifecycle.** Every one of the eleven
  candidate records this task's description names, plus the `#753` transplant case, already
  carries a terminal, verified disposition, dated between 2026-11-05 and 2026-11-16 — all of it
  before this research dispatch ever ran, and none of it attributable to a prior research/plan/
  implement cycle of task #390 itself (this task's own `reports/`, `plans/`, `summaries/`
  directories were empty before this dispatch).
- BimodalLogic's seven original records (`730`, `741`, `752`, `767`, `768`, `769`, `770`) are all
  terminal and archived there: `768` and `769` are `completed` (their work landed directly in
  this repository's source store via absolute paths, from dispatches run while sitting in
  BimodalLogic — migration was never needed for those two), and `730`, `741`, `752`, `767`, `770`
  are `abandoned` with the exact durable-pointer discipline (project_name, number-at-time,
  edit target, repository) this task's acceptance criteria call for.
- The three "leaked-in" items `772` and `774` are likewise `completed` directly in BimodalLogic
  (no migration needed); `777` and `783` are `abandoned` there with durable pointers, matching
  `730`/`741`/`752`/`767`/`770`'s pattern. `778` (correctly excluded by this task's own
  description as a split-scope record) remains untouched in BimodalLogic and reached its own
  normal `completed`/archived terminus independently.
- The transplant case (`753`) was handled exactly per this task's own specified fail-safe: by
  the time of migration the absorbing record here (`373`,
  `null_resolution_entries_unreachable_by_conclusion_stage`) was **already terminal
  (`implemented`, archived)**, so the migrated copy was **not** abandoned into it — it was kept
  open under a new number (`562`, `conclusion_stage_drops_null_resolution_entries`) and closed on
  its own remaining narrow item instead, with a durable note recording why.
- `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` (159 lines) exists
  and documents exactly this procedure, including the "already complete" and "absorbing record
  terminal/unamendable" cases this task's description anticipated.
- **Recommendation**: close task #390 as superseded by already-completed work, with a durable
  pointer to the migrated records and the procedure document, rather than running a plan/
  implement phase that would re-do work already done. Three of the migrated records (`529`
  formal_logic routing, `530` cslib context extensions, `533` lake-build-guard) remain
  `not_started` here and need their own ordinary research→plan→implement lifecycle — but that is
  those records' own future work, not task #390's.

## Context & Scope

This task's description (written 2026-10-11, with three further appendings through 2026-10-14)
directs a one-shot, hand-followed procedure to move eleven task records that name
agent-system-source-store edit targets out of `~/Projects/BimodalLogic` into this repository's
own task space, transplant two unique items from a twelfth record (`#753`) into an existing
absorbing record here, and document the followed procedure. The dispatch's own "Recorded
Starting Position" flags the description as 51 days old at run start and explicitly requires
re-deriving every claim about external state rather than trusting it (per
`report-format.md`'s Carried-Figure Discipline). This research phase accordingly re-verified,
from scratch, the live state of every named record in both repositories rather than planning
from the description's premises.

The scope of this research covered: (1) BimodalLogic's `specs/state.json`, `specs/TODO.md`,
`specs/archive/**`, and git history for all eleven+one named records and the frozen-record
tracker that turned out to govern their disposition; (2) this repository's `specs/state.json`
and `specs/archive/**` for any records matching the candidate slugs; (3) the procedure document
this task was to author; (4) the `#753`/`#373` transplant-or-fail-safe outcome; (5) the
`#391` dependency's own terminal status; (6) the BimodalLogic ROADMAP.md deferral-paragraph
drop and `#778`'s untouched status, as negative controls.

## Findings

### The central finding: migration already executed, outside this task's own lifecycle

Searching BimodalLogic's `active_projects` and TODO.md by project_number for all eleven original/
leaked-in numbers (`730 741 752 753 767 768 769 770 772 774 777 783`) returned **nothing** — none
exist there as active records. Searching by `project_name` slug in the same file also returned
nothing. Git history resolved the mystery: BimodalLogic task numbers are **reused** after
archival (confirmed directly — e.g. "task 767" in `git log` resolves to an unrelated,
later-created "TTS/STT integration" task, and "task 777" resolves to an unrelated Feb-2026
"complete_weak_completeness_sorry" task). Resolving by slug instead of number in git's path
history found exactly two records that were ever git-tracked under their own directory
(`768_lean_challenge_snapshot_chunk_and_unicode_defects`,
`769_plan_format_blocked_gate_and_status_ownership`), consistent with this task's own
observation that most of the eleven never had a populated directory.

The actual resolution mechanism was BimodalLogic task `784`
(`retire_migrated_source_store_bound_records`, created 2026-10-13, two days after this task's own
creation), a "FROZEN-RECORD TRACKER" whose description explicitly names this repository's
migration record ("numbered 390 there on 2026-10-13, topic orchestrator") as the place the real
transplant work was tracked, and whose own four-step job was: verify the seven landed here, then
remove them from BimodalLogic's `active_projects`, regenerate its TODO.md, and drop the stale
ROADMAP.md deferral paragraph. Diffing the commit immediately before BimodalLogic's
`ab7497f3bc1325e03bea9e745db8db244a004a6b` ("todo: archive 70 tasks and move 2 misplaced
directories", 2026-11-08) shows all seven already carrying terminal status at that point:

| BimodalLogic # | project_name | status (pre-archive, 2026-11-08) |
|---|---|---|
| 730 | formal_logic_implement_routing_lean_capable_agent | abandoned |
| 741 | agent_system_context_extensions_cslib_survey | abandoned |
| 752 | roadmap_integration_regenerate_silent_abort | abandoned |
| 767 | lake_build_guard_stale_replay_env_lean_file | abandoned |
| 768 | lean_challenge_snapshot_chunk_and_unicode_defects | completed |
| 769 | plan_format_blocked_gate_and_status_ownership | completed |
| 770 | postflight_detail_free_blocking_partial_issue_entry | abandoned |

That same commit archived (removed from `active_projects`) all seven, plus task `784` itself
(status `abandoned`, i.e. closed as a tracker once its job was done). Each `abandoned` record's
description carries a `=== MIGRATED OUT OF THIS REPOSITORY -- ABANDONED HERE, NOT DROPPED ===`
section with a durable pointer in the exact shape this task's acceptance criterion (4) demands
(repository, `project_name`, "number there" at migration time, edit target), and an explicit
"WHY ABANDONED RATHER THAN EXPANDED" justification matching criterion (4)'s deliberateness
requirement. Example (BimodalLogic `#730`, verified verbatim):

```
DURABLE POINTER (a bare cross-repo number is unstable under vault renumbering, so it is paired with
anchors that do not move):
  repository:   /home/benjamin/.config/nvim
  project_name: formal_logic_implement_routing_lean_capable_agent
  number there: 529 (at time of migration)
  edit target:  agent-system/extensions/formal/manifest.json
```

The leaked-in items follow the identical pattern: `772` and `774` reached `completed` directly in
BimodalLogic (confirmed via their archived `.return-meta.json` `status: "implemented"` and
summaries, which show real edits landing at absolute paths under
`/home/benjamin/.config/nvim/agent-system/...` from dispatches run while sitting in
BimodalLogic — the premise that such a dispatch "can read nothing it is meant to edit" is false
in practice once absolute paths are used, though the *risk* the description names, around
git-commit-scoped.sh's relative-pathspec staging, is real and is why these are the exception
rather than the rule). `777` (`phase_commit_drops_own_plan_artifact`) and `783`
(`bounded_block_edit_index_and_assert`) are `abandoned` in BimodalLogic with the same durable-
pointer shape. `778` (`residue_index_modulus_convention_record`), correctly excluded by this
task's own description as a split-scope record, is untouched by any of this and reached its own
ordinary `completed`/archived terminus in BimodalLogic independently.

### This repository's side: the migrated records, confirmed present and compliant

This repository's `specs/state.json` and `specs/archive/**` carry exactly the records
BimodalLogic's pointers name, under the numbers each pointer cites:

| This repo # | project_name | status here | BimodalLogic origin |
|---|---|---|---|
| 529 | formal_logic_implement_routing_lean_capable_agent | not_started (active) | #730 |
| 530 | agent_system_context_extensions_cslib_survey | not_started (active) | #741 |
| 532 | roadmap_integration_regenerate_silent_abort | implemented (archived) | #752 |
| 533 | lake_build_guard_stale_replay_env_lean_file | not_started (active) | #767 |
| 534 | postflight_detail_free_blocking_partial_issue_entry | implemented (archived) | #770 |
| 535 | phase_commit_drops_own_plan_artifact | implemented (archived) | #777 |
| 538 | bounded_block_edit_index_and_assert | implemented (archived) | #783 |
| 562 | conclusion_stage_drops_null_resolution_entries | implemented (archived) | #753 |

Spot-checking `#533`'s live description confirmed every acceptance criterion this task's
description demands was actually discharged at migration time: the description is a verbatim
carry of BimodalLogic `#767`'s content (10,658 chars; both cited issue ids
`iss_1791710205724_8rTs68` / `iss_1791711671927_8rTs68` present verbatim, plus a third
`iss_1792362861192_o99zDu` picked up from a later independent re-observation); citation
resolvability (criterion 3) is discharged via an explicit repo-qualified `grep` command rather
than a bare relative path; `file_scope` is source-store-only
(`agent-system/extensions/core/scripts/lake-build-guard.sh` and its test); the title is non-null;
and the record's one permitted addition states how criterion 3 was discharged, exactly as
specified. `#529` and `#530` carry non-null titles and populated `file_scope` (criterion 6), and
`#530`'s `dependencies` is `[]` — the dangling edge onto BimodalLogic's archived `#736` (criterion
8) was dropped, not re-pointed, consistent with `#736` being long-completed prior art rather than
an active blocker. `#533` depends on `[410]`, a `completed` record here — not a dangling edge.

No duplicate `project_number` was found across any of the records inspected, and
`next_project_number` here currently reads `752` (collision-free with the 529–562 and 390/391
ranges already allocated).

### The `#753` transplant: handled via the dispatch's own named fail-safe, not via amendment

This task's description anticipated exactly this outcome and named the fail-safe for it: *"IF
AMENDING THE ABSORBING RECORD IS NOT POSSIBLE for any reason encountered, do NOT abandon #753 --
report it and leave it open."* By the time migration ran, the absorbing record here (`#373`,
`null_resolution_entries_unreachable_by_conclusion_stage`, described in this task's dispatch as
"already [planned] and further along") had itself already reached `implemented` and was
archived — i.e. terminal and, per this record-system's conventions, not a safe target for a
later description amendment. `#373`'s own archived report/plan do **not** contain the `#753`
transplant content (the second-reproduction corroboration or the `suggested_channel` open
question) — confirming the amendment was correctly withheld rather than silently skipped.

Instead, the migrated `#753` (this repo's `#562`) was kept open and closed independently: its
summary states the `resolution`-field fix was "already fixed and verified by a prior, now-archived
record" (i.e. `#373` discharged that much on its own, coincidentally), and `#562`'s own
implementation closed the one item `#373` had left genuinely open — the `suggested_channel`
documentation question `#753` raised as a live disagreement — by adding the "acceptable by
design" paragraph to `conclusion-stage.md` and `issue-log.md`. `#562` additionally recorded a
durable note (`specs/562_.../records/01_settled-disposition.md`, per its summary) stating
explicitly that the duplicate-transplant obligation is discharged and why `#373` was correctly
left unamended, citing `cross-repo-task-migration.md`'s fail-safe by name.

### The procedure document

`agent-system/extensions/core/context/patterns/cross-repo-task-migration.md` exists (159 lines)
and documents the "When a record must move" readability test, the three non-movable classes
(split-scope, observed-case-citations-are-not-edit-targets, already-complete) — each of which
this research independently rediscovered as live cases above (`778` is split-scope; `768`/`769`/
`772`/`774` are already-complete) — confirming the document was genuinely derived from, and
matches, the actual migration rather than written as a stub.

### Negative controls

- BimodalLogic's `specs/ROADMAP.md` carries no "Not batched, and why" section naming `730, 741,
  752, 767, 768, 769, 770` today — consistent with task `784`'s step 3 (drop the stale deferral
  paragraph) having run.
- This task's own `#391` dependency (`agent_system_task_siting_and_target_root`, the record
  diagnosing the authoring hole that let new mis-sited tasks leak into BimodalLogic) is archived
  here — terminal, consistent with the hole this task's description warned would keep leaking new
  candidates being closed.
- This task (`#390`) itself currently shows `status: "researching"` with empty `reports/`,
  `plans/`, `summaries/` directories prior to this dispatch — confirming none of the above
  migration work was performed by a prior cycle of this task's own lifecycle. It happened through
  some other channel (most plausibly: the individual migrated records — `529` created
  2026-10-04, `530` created 2026-10-08, both *before* this task's own 2026-10-11 creation —
  already existed as independently-filed records in this repository, and BimodalLogic's `#784`
  tracker plus ordinary per-record `/orchestrate` cycles completed the rest piecemeal between
  2026-11-05 and 2026-11-16, each citing this task's number as "where the real work is tracked"
  without ever dispatching this task itself).

## Decisions

- **This research treats the migration goal as already achieved**, not as a premise to re-plan
  from. Re-doing any of the acceptance criteria (renumbering, verbatim-copy, citation
  resolution, terminal disposition, file_scope rewrite, dependency resolution, title supply) would
  create duplicate records colliding with `529`/`530`/`532`/`533`/`534`/`535`/`538`/`562`, which
  already satisfy every one of those criteria under verification above.
- **The `#753`/`#373` transplant is treated as correctly discharged**, not as an outstanding
  obligation of this task. The dispatch's own fail-safe clause was followed to the letter; forcing
  an amendment onto an already-terminal `#373` now would violate this repository's own convention
  against amending archived records and would not improve on `#562`'s resolution.
- **No new write action was taken against BimodalLogic or this repository's `state.json`/
  `TODO.md`/`agent-system/**` from this research dispatch.** Every fact above was gathered
  read-only; this task's own `file_scope` (`context/patterns/cross-repo-task-migration.md`,
  `specs/state.json`, `specs/TODO.md`) was not touched because the file it names already exists
  in its finished form and the two state files need no further edit to reflect a migration that
  already completed under other numbers.

## Recommendations

- **Close task #390 without a plan/implement phase**, as superseded-by-already-completed-work,
  rather than proceeding to `/orchestrate 390 --plan`. The appropriate terminal status is a
  judgment call for whoever applies it (ABANDONED, pointing at the eight migrated/implemented
  records plus `cross-repo-task-migration.md`, parallels this task's own criterion (4) treatment
  of the BimodalLogic originals) — this report does not perform that status transition itself.
- If the operator wants a single durable anchor for "where this task's goal actually landed,"
  point future readers at `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md`
  plus the eight project_names in the table above, rather than at task #390's own (nonexistent)
  artifacts.
- The three still-`not_started` migrated records (`#529`, `#530`, `#533`) remain genuinely open
  work — each needs its own ordinary research → plan → implement cycle. That is *their* future
  work, independent of task #390's own disposition; no action on them is implied by closing #390.
- Before closing #390, a maintainer may want to spot-check `#562`'s
  `records/01_settled-disposition.md` directly (this research confirmed its existence and content
  only via the implementation summary's description of it, not by opening the file itself) if an
  independent read of the fail-safe's exact wording is wanted.

## Risks & Mitigations

- **Risk**: closing #390 without ever having produced a plan/implementation under its own number
  could look, to a future auditor relying only on this task's own artifacts, like the work was
  never done. **Mitigation**: this report documents the full cross-reference chain (BimodalLogic
  commit SHAs, this repo's project numbers, the procedure document) so the trail is reconstructible
  without relying on task #390's own number.
- **Risk**: the "already complete" finding rests on reading BimodalLogic's git history and
  `state.json` at one point in time (2026-12-01); if either repository's records change again
  before #390 is formally closed, this report's table could drift. **Mitigation**: the table above
  cites commit SHAs and `.return-meta.json` statuses, not just prose, so re-verification is cheap.
- **Risk**: `#562`'s durable note was described but not independently opened and read in this
  research pass. **Mitigation**: flagged explicitly above as a recommended follow-up rather than
  asserted as independently confirmed.

## Context Extension Recommendations

- **Topic**: cross-repo migration outcomes that complete independently of the tracking task.
- **Gap**: `cross-repo-task-migration.md` documents the move procedure and its three non-movable
  classes well, but does not yet address the case this research surfaced — a migration whose
  *tracking* record (here, `#390` itself) is superseded because the individual migrated records
  were independently created and carried through their own lifecycle before or without the
  tracking task ever being dispatched. A short addendum naming this as a fourth expected outcome
  (alongside "not movable", "already complete", and "moves cleanly") would help a future research
  pass reach this report's conclusion faster.
- **Recommendation**: add a brief section to `cross-repo-task-migration.md` under a heading other
  than the three non-movable classes, describing how to recognize and report a tracking task whose
  goal was achieved by independently-numbered records, without proposing wording here (that
  belongs to whichever task next touches that file).

## Appendix

- Search queries/commands used (all read-only): `jq` queries against both repositories'
  `specs/state.json` by `project_number` and `project_name`; `find`/`ls` against both
  repositories' `specs/archive/`; `git log --all -S<string>` and `git log --all --diff-filter=A
  --name-only` pickaxe searches against BimodalLogic's `specs/state.json`/`specs/TODO.md` for
  every candidate slug and number; `git show <sha>^:specs/state.json` / `git show
  <sha>:specs/state.json` diffs around BimodalLogic commit `ab7497f3bc1325e03bea9e745db8db244a004a6b`
  ("todo: archive 70 tasks and move 2 misplaced directories") and `cd6eacb750023fbff5c2080f1c902412b1a2d274`
  ("task 784: create frozen-record tracker for the source-store migration").
- Key external references: BimodalLogic commits `cd6eacb750023fbff5c2080f1c902412b1a2d274`,
  `ab7497f3bc1325e03bea9e745db8db244a004a6b`; this repository's
  `agent-system/extensions/core/context/patterns/cross-repo-task-migration.md`; this repository's
  archived task directories `373`, `391`, `532`, `534`, `535`, `538`, `562`.

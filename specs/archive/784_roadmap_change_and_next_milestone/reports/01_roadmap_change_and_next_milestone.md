# Research Report: Task #784

**Task**: 784 - Roadmap tracks what changed and names the next natural milestone
**Started**: 2026-12-06T16:52:30Z
**Completed**: 2026-12-06T17:40:00Z
**Effort**: medium (4 edit targets, each read in full; no code changed — research only)
**Dependencies**: None declared. Cross-dependency identified below on the as-yet-unbuilt
route-verdict infrastructure (route_verdict_contract / research_agents_emit_route_verdict in the
same orchestration route-policy series).
**Sources/Inputs**: Codebase read (the four declared `file_scope` targets in full, plus their
sourced libraries, test suites, and the conclusion-stage/template contracts that call them); no
web search was needed (this is an internal-mechanism task with no external API surface).
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The four `file_scope` targets already exist (this is an enhancement, not greenfield): a
  "previous-work" record (`roadmap_previous_batch`) already captures per-invocation task
  outcomes, the lint already scans the whole state unconditionally, and the suggester already
  walks authored batches in order — but none of the three DONE WHEN behaviors (a changes line
  naming route verdicts/spawned tasks, default-scoped+remedy-filtered lint findings, and a
  suggester that explicitly prefers a milestone-completing batch) is implemented yet.
- A ready-made building block for "the next natural milestone" already exists and is unused by
  any of this task's three target behaviors: `milestone_maturity_candidate()` in
  `scripts/lib/milestone-maturity-lib.sh` already returns "the first non-closed milestone in
  array order" — today consumed only by the renderer and the push/review handoff script, never
  by the conclusion report or the suggester.
- Two of the three "changes" ingredients the task's GOAL names (route verdicts that re-routed
  work, and new tasks spawned) have **no durable, machine-readable record anywhere in the
  codebase today** — not in `events.jsonl`'s event-type vocabulary, not on
  `mt_state_file`/`roadmap_previous_batch`, and not in `issues.jsonl`'s schema. The route-verdict
  half is explicitly a sibling, not-yet-built task in the same series
  (`route_verdict_contract`, `research_agents_emit_route_verdict`); task-spawn tracking has no
  owner anywhere in the series.
- The task description's own cited figure ("the last run emitted 92 findings nobody acted on")
  is stale: a live run of the lint against the current `specs/state.json` emits **58** findings
  (53 finding-(a) territory under-inclusion, 3 finding-(g) zero-ready-member, 2 finding-(h)
  non-dependency-closed) — not 92. The planning stage should not hard-code either number; it
  should design the scoping/remedy-filter generically and verify the fixture against the live
  count at implementation time, not the number carried in this description.

## Context & Scope

Task 784 is one entry in an explicitly named ten-task orchestration route-policy series. Its own
scope, per the task description, is three mechanisms:

1. A per-run "changes" record/line at `/orchestrate`'s conclusion stage, naming tasks completed,
   route verdicts that re-routed work, and new tasks spawned, tracked against roadmap
   milestones.
2. The conclusion naming "the next natural milestone" with its remaining ready and blocked
   tasks.
3. `lint-roadmap-batch-proposals.sh` scoped by default to milestones the run touched and to
   findings bearing a concrete remedy, with a full scan available behind a flag; and
   `orchestrate-suggest-next-batch.sh` preferring the batch that completes the next natural
   milestone.

The edit target is the source store (`agent-system/extensions/core/**`), never the deployed
`.claude/` mirror, per the task description's own instruction and
`rules/source-store-deploy-boundary.md`. This research read the source-store copies of all four
declared `file_scope` files in full, plus every library each one sources for the relevant
behavior, the two governing contracts (`context/contracts/conclusion-stage.md`,
`context/patterns/orchestrate-batch-results-template.md`), the per-mode caller contract
(`context/patterns/roadmap-update.md` — one of the four targets), and each target's existing
test suite. No code was changed; this is a research-only dispatch.

## Findings

### Codebase Patterns

**1. `orchestrate-conclusion-roadmap.sh` (655-ish actual lines, read in full) already has a
"changes" record, but it is narrower than the GOAL's three-part spec.** Before the
classify/regenerate branch runs at all, it composes and writes `roadmap_previous_batch` on
`specs/state.json` (via `state-write.sh`, a plain REPLACE, gated on the current invocation's own
`.dispatch_start_ts` being non-empty): `{session_id, recorded_at, tasks: [{number, title,
outcome}]}`, where `outcome` is `completed` / `failed` / the task's live `current_statuses`
value / `unknown`. This covers "tasks completed" (and failed/other-outcome) but has no field for
a route verdict or a spawned-task count, and the record is not milestone-scoped at all — it is a
flat task list for the invocation, not something joined against `roadmap_milestones`.

**2. Neither "route verdicts that re-routed work" nor "new tasks spawned" has any durable
record anywhere in this codebase today.** Confirmed by direct search:
   - `events.jsonl`'s live event-type vocabulary (checked against the actual file) is exactly:
     `artifact_auto_repair`, `artifact_write`, `conclusion_proposal_recorded`, `error`,
     `index_line_count_auto_repair`, `lifecycle_stage`, `orchestrator_status`,
     `push_grant_consumed`, `push_grant_issued`, `reflection`, `session_stop`, `subagent_stop`,
     `system_defect`. No `route_verdict` or `task_created`/`task_spawned` type exists.
   - No file in the source store matches `route_verdict`, `route-verdict`, `reroute`, or
     `rerouted` except one unrelated comment in `validate-state.sh` and one unrelated mention in
     `batch-orchestration-guardrails.md`. `context/contracts/route-verdict.md` (named as a
     `file_scope` target of sibling task 777, currently in concurrent research per this
     dispatch's own Territory block) does not exist yet.
   - No script or schema tracks "a new task was created during this /orchestrate invocation" —
     `/task` creation has no `events-append.sh` call and no field on `mt_state_file` accumulates
     a spawned-task list.
   - **Consequence for planning**: the "route verdicts" ingredient of the changes line is a hard
     cross-dependency on a sibling, not-yet-landed task in this same series
     (`route_verdict_contract` / `research_agents_emit_route_verdict`); the "new tasks spawned"
     ingredient has no existing data source at all anywhere in the series. The plan should either
     (a) scope 784's own changes line to read these two fields defensively — rendering "none
     recorded this invocation" when absent, exactly the degrade-gracefully posture this codebase
     uses everywhere else (see `orchestrate-conclusion-roadmap.sh`'s own absent/classic/stage
     degrade arm) — so 784 does not block on 777 landing first, or (b) explicitly declare a
     dependency edge on the route-verdict series task and narrow 784's own done-when to the
     milestone-tracking and next-milestone-naming halves only, deferring the route-verdict half.
     This is a real scope decision for planning, not something this research report should
     resolve unilaterally.

**3. A ready-made "next natural milestone" primitive already exists and is unused by any of
this task's three behaviors.** `scripts/lib/milestone-maturity-lib.sh`'s
`milestone_maturity_candidate(state_file)` returns "the `id` of the first `roadmap_milestones`
entry in array order whose `progress.status` is not `closed`" — exactly the "next natural
milestone" concept this task needs, with no ranking or scoring, matching the task's own "next
natural milestone" phrasing closely. It is sourced today by exactly two callers
(`scripts/roadmap-integration.sh` for rendering, `scripts/milestone-review-handoff.sh` for the
push/review handoff) — never by `orchestrate-conclusion-roadmap.sh` or
`orchestrate-suggest-next-batch.sh`, the two scripts this task's DONE WHEN criteria target. The
same file's `milestone_maturity_member_report(state_file, archive_file, milestone_id)` gives
`<id> status=<status> title=<title>` per declared member, in declared order — a status string,
not a ready/blocked classification; combining it with `scripts/lib/task-readiness-lib.sh`'s
`task_is_ready()` / `task_readiness_reason()` (already the shared readiness predicate used by
both the suggester and the lint — never a second copy) is the natural way to produce the "its
remaining ready and blocked tasks" line the task's GOAL/DONE WHEN ask for, without writing a
third readiness classifier.

**4. The lint (`lint-roadmap-batch-proposals.sh`, read in full, 609 lines) has no scoping and no
remedy-concreteness distinction today.** It is invoked with no state-subset argument from
`orchestrate-conclusion-roadmap.sh` (`bash "$LINT_SCRIPT" 2>&1`, no flags) and scans **every**
non-closed milestone's batches unconditionally, emitting all six finding classes ((a) territory
under-inclusion, (c) MAX_TASKS overflow, (f) unresolved path citation, (g) zero-ready-member, (h)
non-dependency-closed, (i) milestone-ordering) with no `--touched-milestones`/`--full` flag pair
and no field distinguishing "this finding names a concrete, actionable fix" from "this finding is
purely observational." Live measurement against the current `specs/state.json` (not the stale
92 figure in the task description — see Executive Summary): **58 findings total — 53× (a), 3×
(g), 2× (h)**, zero (c)/(f)/(i) this run. Of the six classes, (a) (add the named task to the
batch), (c) (trim, territory-first), (f) (fix the citation), and (i) (reorder the milestone) each
state an action a human could take directly from the finding text. (g) (zero-ready-member) and
(h) (non-dependency-closed) are purely diagnostic — they describe a state the batch is
structurally in (not runnable yet / blocked on an out-of-batch predecessor) with nothing to "do"
about it except wait; a "remedy-bearing findings only" default would plausibly exclude (g)/(h)
by class, independent of any milestone-touched filter, though this is itself a planning judgment
call, not a mechanical fact — see Risks & Mitigations.

**5. "Milestones the run touched" is a derivable quantity, not something this task needs to
invent from scratch.** Finding (i)'s own jq program in the lint already builds a
`task_to_mid` map (`{task_id: milestone_id}`) from `roadmap_milestones[].batches[].task_ids`;
`orchestrate-conclusion-roadmap.sh`'s own `resolved_task_dirs` loop already has this invocation's
task-number roster (`mt_json | jq -r '(.task_numbers // [])[]'`). Joining the two — this
invocation's task numbers against the milestone membership map — yields "milestones touched"
with no new data structure, reusing exactly the map finding (i) already builds.

**6. The suggester (`orchestrate-suggest-next-batch.sh`, read in full, 1433 lines) walks
authored batches in *authored array order* and renders the first ready one — it has no concept
of "which batch, if dispatched, would complete (close out every remaining batch of) a
milestone."** Grepping the whole file for `next_milestone`, `next-milestone`, `completes the`,
and `milestone-completing` returns zero hits; every `milestone` occurrence in the file is either
a comment about the TSV read-loop's milestone-id field or the per-batch
`(milestone ID, batch N)` display line — never a selection criterion. Because authored order is
the roadmap-author's own judgment call (not necessarily "earliest-milestone-first" — finding (i)
above explicitly checks, but never enforces, ordering against the dependency graph), today's
"first ready authored batch" and "the batch that completes the next natural milestone" can
diverge: e.g. if the roadmap's array lists a batch from milestone B before the last remaining
batch of milestone A (the `milestone_maturity_candidate()` answer), and B's batch is ready while
A's last batch is not yet (or vice versa), the suggester renders whichever is ready first in
array order, with no bias toward closing out A first. Implementing the preference the task wants
means: compute `milestone_maturity_candidate()`'s milestone id, and when walking authored
batches, prefer (or exclusively probe first) the ready batch(es) belonging to that milestone
before falling through to plain authored order for any other milestone's batch — a small,
additive change to `suggest_from_roadmap_batches()`'s existing walk (around
`agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh:521-607`), not a rewrite
of the admission-probe machinery, per the file's own binding constraint that admissibility is
established exclusively by `orchestrate-batch-admit.sh` and never re-derived locally.

### Generated/Derived Companion Surfaces

- `specs/ROADMAP.md` is wholly generated from `specs/state.json` by `roadmap-integration.sh
  --regenerate` (never hand-edited; `roadmap-update.md`'s own Refusal Predicate enforces this).
  Any change to what the conclusion stage records on `roadmap_previous_batch`, or to how the
  lint/suggester read `roadmap_milestones`, does not itself force a `ROADMAP.md` regeneration
  beyond the one `orchestrate-conclusion-roadmap.sh` already triggers unconditionally each
  invocation; no new hand-authored region of `ROADMAP.md` is implicated.
- `specs/milestones/<id>-review-handoff.md` files (two of which — `M5-review-handoff.md`,
  `M9-review-handoff.md` — are currently untracked in this working tree per the session's git
  status) are generated by `milestone-review-handoff.sh`, which already consumes
  `milestone_maturity_candidate()`-adjacent logic but is a distinct generator from any of this
  task's four edit targets; no coupling to this task's planned changes was found.
- No other generated/derived companion surface (lint report, index, cache) was identified as
  forced stale by this task's anticipated edits.

## Recommendations

1. **Design the changes-line schema defensively against the two missing data sources** (route
   verdicts, spawned tasks) rather than inventing new tracking machinery inside this task's own
   scope: extend `roadmap_previous_batch` (or a sibling field written at the same site) to carry
   optional `route_verdicts: []` / `spawned_tasks: []` arrays that render "none recorded this
   invocation" when absent, matching this codebase's universal degrade-gracefully convention
   (see `orchestrate-conclusion-roadmap.sh`'s own absent/classic/stage/unknown arm). This lets
   784 land independently of whether `route_verdict_contract`/`research_agents_emit_route_verdict`
   have shipped, and avoids 784 becoming the accidental owner of task-creation-event tracking
   (which no task in the series currently claims).
2. **Reuse `milestone_maturity_candidate()` for "the next natural milestone," do not re-derive
   it.** Both the changes-line/next-milestone report and the suggester's milestone-completing
   preference should call this existing function (sourcing
   `scripts/lib/milestone-maturity-lib.sh`, already a sibling of `roadmap-entries-lib.sh` in the
   same `scripts/lib/` directory both target scripts already source) rather than writing a
   second "first non-closed milestone" predicate.
3. **For "remaining ready and blocked tasks," compose from existing primitives**: resolve the
   candidate milestone's member task ids via `roadmap_entries_batches`/the milestone's own
   `batches[].task_ids`, then classify each with `task_is_ready()`/`task_readiness_reason()`
   (already sourced by both the lint and the suggester) — never a third readiness classifier.
4. **Scope the lint's default run by joining this invocation's task-number roster against the
   existing `task_to_mid` derivation** (already present inside finding (i)'s jq program) rather
   than building a second milestone-membership map. Add an explicit `--full` (or similarly named)
   flag that reverts to today's whole-state scan, preserving the current unconditional behavior
   as an opt-in rather than removing it.
5. **Decide the remedy-bearing filter at the finding-class level, not per-instance**, and record
   that decision explicitly in the plan: (a)/(c)/(f)/(i) each state an action; (g)/(h) are
   diagnostic-only. Verify this four-vs-two split is still correct against the live finding mix
   at plan time (today: 53×(a), 3×(g), 2×(h), 0×(c)/(f)/(i) — so a default scoped+remedy-filtered
   run today would show the 53 (a) findings touched-milestone-scoped, and would suppress all 5
   of the (g)/(h) findings regardless of scope, unless the plan instead chooses to keep (g)/(h)
   visible when they fall inside a touched milestone specifically — a real design choice, not a
   foregone one).
6. **Change the suggester's authored-batch walk, not its admission machinery.** The only change
   needed in `orchestrate-suggest-next-batch.sh` is an ordering/preference tweak inside
   `suggest_from_roadmap_batches()`'s existing loop (prefer the current milestone-candidate's own
   batches before falling through to plain array order) — the file's own binding constraint
   (admissibility is established exclusively by `orchestrate-batch-admit.sh`) must be preserved
   untouched.
7. **Document the new behavior in `roadmap-update.md`** (one of the four edit targets) under a
   new subsection, following its existing "Per-Mode Contract" / "Live Callers" style, rather than
   appending prose that duplicates `conclusion-stage.md`'s Step 5 narrative — the existing
   cross-reference convention between the two files (roadmap-update.md states caller contracts;
   conclusion-stage.md states the step's place in the four-move loop) should be preserved for the
   new behavior too.
8. **Update the three existing test suites** (`test-orchestrate-conclusion-roadmap.sh`,
   `test-lint-roadmap-batch-proposals.sh`, `test-orchestrate-suggest-next-batch.sh`) rather than
   adding parallel new ones, since each target script already has a dedicated suite; a fixture
   asserting "the suggester prefers the milestone-completing batch" belongs in the existing
   suggester suite, built against a small synthetic `roadmap_milestones` state rather than this
   live repository's 58-finding, 19-batch state (which will keep changing under future
   `/orchestrate` runs and would make the fixture flaky).

## Decisions

- This report does not resolve whether 784 declares a hard dependency on the route-verdict
  series task or instead degrades gracefully in its absence (Recommendation 1); that choice
  belongs to the planning stage, since it changes 784's own done-when scope and possibly its
  `dependencies[]` field.
- This report does not resolve the exact remedy-bearing/class split for the lint's default
  scoping (Recommendation 5 names the two-way split observed in the current finding mix but
  defers the final ruling — e.g. whether a touched-milestone (g)/(h) finding should still show —
  to planning).
- No file was edited and no state was written by this research dispatch beyond the mandated
  `.return-meta.json` and this report, per the dispatch's own research-only phase.

## Risks & Mitigations

- **Risk**: hard-coding the task description's "92 findings" figure into a plan or a test
  fixture. **Mitigation**: this report already re-measured the live figure (58, with a 53/3/2
  class breakdown) and recommends the plan re-verify at its own time rather than trusting either
  number, and recommends a synthetic fixture for the suggester test rather than one keyed to the
  live repository's finding count.
- **Risk**: 784 silently becomes the de facto owner of route-verdict or task-spawn tracking
  infrastructure that properly belongs to sibling series tasks, ballooning its own scope.
  **Mitigation**: Recommendation 1's defensive-degrade design keeps 784's own edit surface
  limited to the four declared `file_scope` files; a plan that instead tries to also design the
  route-verdict schema itself should be flagged as scope creep against the stated series
  division.
- **Risk**: the three concurrent sibling tasks in this cycle (777, 783, both in research per this
  dispatch's own Territory block) touch overlapping files. 777's own `file_scope` includes
  `context/contracts/route-verdict.md` (which does not exist yet) and `state-schema.json`/
  `return-metadata-file.md`/`update-task-status.sh`/`state-write.sh` — none of which are also in
  784's `file_scope`, so no direct file collision was found at research time. 783's `file_scope`
  includes `orchestrate-batch-admit.sh`, `skill-orchestrate/SKILL.md`,
  `batch-orchestration-guardrails.md`, `git-commit-scoped.sh` — also disjoint from 784's four
  targets. **Mitigation**: none needed at research time beyond the standing territory
  discipline (re-read before editing, commit only own hunks) already named in this dispatch's
  own Territory block; flag at plan/implement time if either sibling's landed changes alter
  `roadmap-entries-lib.sh`, `task-readiness-lib.sh`, or `milestone-maturity-lib.sh` before 784
  implements, since all three are read-shared dependencies this task's recommended design reuses.

## Context Extension Recommendations

None — this is a `meta` task operating entirely within `agent-system/extensions/core/**`'s own
existing context tree; no undocumented external topic was surfaced.

## Appendix

**Search queries / commands used**:
- `jq -r '.active_projects[] | select(.project_number==784)' specs/state.json` — task record
- Full reads of the four `file_scope` targets: `orchestrate-conclusion-roadmap.sh` (473 lines),
  `orchestrate-suggest-next-batch.sh` (1433 lines, read through line 1013; remaining lines
  scanned via targeted `grep` for `milestone`/`next_milestone`/`completes` rather than a second
  full read, since the relevant walk logic was already covered by line 1013),
  `lint-roadmap-batch-proposals.sh` (609 lines), `roadmap-update.md` (201 lines).
- `grep -n "milestone" scripts/orchestrate-suggest-next-batch.sh` — confirmed no
  milestone-completion selection logic exists.
- `grep -rn "rerout\|re-rout\|route_verdict\|reroute"` and a `find` for `route-verdict`/
  `route_verdict` across the source store — confirmed no route-verdict infrastructure exists yet.
- `jq -r '.event_type' specs/events.jsonl | sort -u` — confirmed the live event-type vocabulary
  has no task-creation or route-verdict event type.
- `bash .claude/scripts/lint/lint-roadmap-batch-proposals.sh --state specs/state.json` (run twice:
  once from the source-store location, which correctly refused via its own root-resolution
  fallback failing to find `specs/`, then from the deployed `.claude/scripts/lint/` copy against
  the real repo root) — live finding count 58 (53× (a), 3× (g), 2× (h)), superseding the task
  description's stale "92" figure.
- `scripts/lib/milestone-maturity-lib.sh` read in full for `milestone_maturity_candidate`,
  `milestone_maturity_member_report` signatures and existing caller list
  (`grep -rln "milestone_maturity_candidate\|milestone-maturity-lib"`).
- `find scripts/tests -iname "*roadmap*" -o -iname "*suggest-next-batch*" -o -iname
  "*conclusion-roadmap*"` — confirmed each of the three scripts already has a dedicated test
  suite to extend rather than duplicate.

# Research Report: Task #733

**Task**: 733 - Slice submission ergonomics and branch readiness
**Started**: 2026-11-28T00:00:00Z
**Completed**: 2026-11-28T00:00:00Z
**Effort**: Research only (no implementation)
**Dependencies**: Task 723 (implemented), Task 724 (implemented)
**Sources/Inputs**: - Codebase (agent-system/extensions/core/commands/slice.md,
  scripts/slice-series.sh, scripts/lib/milestone-maturity-lib.sh,
  scripts/lib/push-grant-lib.sh, scripts/lib/batch-admission-lib.sh,
  context/standards/repo-level-declarations.md, context/contracts/slice-greenness-check.md,
  agents/scout-agent.md, agents/code-reviewer-agent.md, commands/review.md, commands/spawn.md),
  specs/decisions/slice-command-one-path-to-review.md, specs/TODO.md (tasks 723-725, 727),
  specs/state.json
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The dispatch's premise about adjacent record 724 is **stale**: 724 (per-slice greenness) is
  already `[COMPLETED]` and already landed inside `commands/slice.md` (STEP 5 item 4, STEP 6's
  "Per-slice greenness" bullet). Only 725 (reviewer offering) is still open, and it now formally
  depends on this task (733) in `specs/TODO.md` — so item 6's "composition" concern is really
  733-vs-future-725, not a three-way simultaneous design.
- Item 1 (whether one-at-a-time must be amended) resolves cleanly: STEP 5 (build) and the
  `/please push` grant already operate one slice at a time, and the push-grant library already
  binds a `push_branch` grant to the **named ref's own commit**, not `HEAD` — the exact fix the
  governing decision record listed as an unbuilt "recommended first" successor is already in
  place. STEP 7 (open) is the only forge-calling step and is already architecturally separate
  from build/push. Batching **only** the STEP 6 "request to open" bullet into one
  `multiSelect` `AskUserQuestion` over every slice currently eligible to open requires no
  amendment to the one-at-a-time build/push decision at all.
- Item 2 (where branch-review judgment lives): the maturity predicate
  (`milestone-maturity-lib.sh`) is confirmed, by reading its own header comment, to be
  state.json-only and explicitly non-judgmental about the free-prose `gate` field. A
  judgment-bearing review is architecturally distinct. Three real options exist and are detailed
  below; `scout-agent` is a plausible but imperfect fit (its five-section schema is aim-oriented,
  not branch-delineation-oriented), and the executing command's own model-driven narration
  (already the mechanism behind STEP 4's milestone-derived proposal) is a lower-cost alternative
  that needs no new tool grant.
- Item 3 (task spawning): `/spawn` is not marked user-only, but every current caller of
  `skill-spawn`/`spawn-agent` is the human-typed `/spawn N [blocker]` command itself — nothing in
  the agent-system dispatches it autonomously. `/spawn`'s own blocker-decomposition model maps
  cleanly onto exactly one maturity-refusal clause (`member_partial_or_blocked`); the other
  clauses (`member_not_done`, `milestone_not_dispatched`, `no_declared_members`,
  `milestone_not_found`) have no natural `/spawn` remedy and need a different printed route
  (continuing the existing task's lifecycle, or a `/roadmap` fix).
- Item 4 (what "revise" may mean): confirmed directly in `slice-series.sh`'s own comments —
  `ss_write_pr_body_if_absent` is "assembled mechanically (jq reads plus printf; no agent
  dispatch, no model call, no summarization)" and is write-once (`[ -f "$path" ] && return 0`),
  which is exactly the existing-but-invisible hand-edit affordance item (c) names. The command's
  existing `revise` option (STEP 4, over the *proposal*) is free text the model interprets and
  acts on — that mechanism, reused verbatim for the *body*, would reintroduce a model call on the
  body path. The two "revise" verbs must not share a mechanism.
- Item 5 (deferred-slice representation): `state` is a documented-but-unenforced five-value
  field (`proposed`/`built`/`pushed`/`open`/`merged`) — every live comparison in
  `slice-series.sh` tests only for `"merged"` or `"proposed"`, with no exhaustive `case` anywhere.
  A new value is schema-additive and low-risk.

## Context & Scope

Researched: the current `/slice` command and `scripts/slice-series.sh` mechanism, the governing
decision record (`specs/decisions/slice-command-one-path-to-review.md`), the push-grant model,
the maturity predicate contract, the body-generation mechanism, and the adjacent open/closed
task records (723, 724, 725, 727) this record is ordered against. No implementation was
attempted; this is the research phase the task record explicitly front-loads ("RESEARCH-FIRST").

Out of scope (per the task record): deciding the final design. This report surfaces facts and
narrows the option set the WHAT TO SETTLE items name; it does not pre-decide them.

## Findings

### Codebase Patterns

**The current command's five relevant steps** (`agent-system/extensions/core/commands/slice.md`):

- STEP 1: the admission check — branch-declared-mature refusal, printed not asked, driven by
  `milestone_maturity_evaluate` (one line on refusal, `MILESTONE_MATURITY_MESSAGE`, and **STOP**).
  This is exactly observed problem (d): one verdict line, no route onward.
- STEP 4: the proposal prompt. Its response handling already has an `AskUserQuestion` with
  `approve` / `adjust bar` / `revise` / `cancel`, where `revise` is **free text the model
  interprets** ("say what to change... re-draft the candidate document accordingly"). This is
  the pre-existing "revise" idiom in this command, and it is model-driven by design — it is NOT
  a safe template to copy for the request body (see Decisions below).
- STEP 5: on approval, builds exactly one slice (`build --only <id>`), runs
  `slice-greenness.sh check --only <id>` (724's integration, already landed), and prints exactly
  one `/please push <remote> slice/<series_id>/<id>` line. **Never pushes, never opens.**
- STEP 6: the continue step. Its "A request to open" bullet is where observed problem (b) lives:
  it iterates "for each slice whose remote ref equals its recorded commit... show base, head, and
  title, and offer to open it" — one slice, one offer, sequentially; there is no `multiSelect`
  question bundling the whole eligible set. Its "Per-slice greenness" bullet (724) already
  bundles the whole series into one call, which is the exact batching shape item (b) wants for
  the *open* decision too.
- STEP 7: the **only** step, in the whole command or script, that calls a forge CLI (`gh pr
  create` / `glab mr create` / `gh pr edit` / `glab mr update`). It currently passes
  `--body-file <path>` without ever printing or asking about that file's content — this is
  observed problem (a), confirmed by direct reading of the `gh pr create` line.

**The body-generation mechanism** (`scripts/slice-series.sh`, `ss_write_pr_body_if_absent`,
lines ~570-650): called once per slice from `ss_cmd_build` (line 888) immediately after a slice
transitions `proposed` → `built`. Its own header comment states the acceptance criterion
verbatim: "The body is assembled mechanically (jq reads plus printf; no agent dispatch, no model
call, no summarization)". The function is write-once — `[ -f "$path" ] && return 0` — so a
hand-edited file at `specs/.orchestration/slices/<series_id>/<id>.md` survives every subsequent
rebuild. This is precisely the "affordance that already exists but is invisible" item (c)
names; nothing in `commands/slice.md` currently prints this path or offers to view/edit it.

**The push-grant model** (`scripts/lib/push-grant-lib.sh`): confirmed one grant live at a time
("every mint revokes the previous grant first"), 600-second expiry
(`PG_EXPIRY_WINDOW`). Critically, line 32-34's header comment states: "`HEAD_SHA` holds the
named ref's own commit (resolved via `refs/heads/<REF>`) for `ACTION_CLASS push_branch`, and
`HEAD`'s commit for every other action class." This means the governing decision record's
"Grants" section item 1 — "Bind a grant for a ref other than the checked-out branch to that
ref's commit instead of to `HEAD`. ... the one recommended first" — is **already implemented**
for the `push_branch` class a slice push uses. Both hazards that successor was meant to remove
(an unrelated commit killing the grant; the grant not pinning what is actually pushed) are
already closed. This directly strengthens item 1's "prefer the arrangement that leaves [one-at-
a-time] standing" instruction: the mechanism one-at-a-time rests on has gotten *more* precise
since the decision record was written, not less.

**The maturity predicate** (`scripts/lib/milestone-maturity-lib.sh`): its header comment states
the ruling directly ("THE MATURITY PREDICATE (D1's ruling)") — computed only from
`specs/state.json` / `specs/archive/state.json`, never from git, never a heuristic, and
explicitly: "This predicate verifies that the declared work is done; it never verifies that the
free-prose `gate` field is semantically satisfied — no stored verdict, no percentage, no score,
and nothing written back to state." Five named refusal clauses, checked in a fixed ladder order
so the refusal always names the single most substantive obstruction:
`milestone_not_found` → `no_declared_members` → `member_partial_or_blocked` →
`member_not_done` → `milestone_not_dispatched`. This confirms the task record's framing of item 2
exactly: the predicate's own contract is narrow and intentionally so; a semantic "are these
features cleanly delineated" review cannot be folded into it without breaking that contract.

**Candidate homes for a judgment-bearing branch review** (item 2), with their actual fit:
- `scout-agent` (`agents/scout-agent.md`): read-only by construction (tools `Read, Grep, Glob,
  Bash`, plus an explicit body-level no-mutation constraint beyond the tool grant), dispatched
  "on demand... only directly via the `Agent` tool from a command body such as `/review`'s
  strategic-brief mode" — never through `skill-orchestrate`'s dispatch tables. It is genuinely
  reachable from a user-only command: `/review`'s own `allowed-tools` line includes `Agent`,
  proving the precedent that a user-only(-ish) command can hold an `Agent` grant.
  **Mismatch**: its return format is a *fixed* five-section strategic brief (WHAT HAPPENED / WHY
  / WHERE WE ARE / GAINS AND LOSSES / NEXT STRATEGIC GOALS) oriented at "position against the
  stated aim" — not at "are this branch's features cleanly delineated for cutting." Dispatching
  it as-is would force an awkward reinterpretation of its schema; it is not a drop-in fit, though
  its read-only dispatch *pattern* is directly reusable for a new, narrower agent if one is
  built.
  `commands/slice.md`'s current `allowed-tools` has **no** `Agent` entry — adopting this option
  means adding one, a visible frontmatter change.
- **A separate reporting step inside the command itself**: `/slice` already exercises model
  judgment every time it executes (STEP 4's milestone-to-slice drafting is performed by the
  executing model reading `roadmap_milestones`, even though the record is explicit that "no
  inference code is written" in the *script*). A prose branch-delineation note, read from `git
  log`/`git diff` via the `Bash(git:*)` grant the command already holds, written by the same
  already-running model session rather than a newly dispatched agent, needs **no new tool
  grant** and introduces no second model call in the sense the body-generation constraint cares
  about (that constraint is scoped to the request-body path, not to the command's own narration,
  which has always been model-authored). This is the cheapest-to-wire of the three options.
- **Out of this record's scope**: deferring the judgment-bearing review entirely (printing only
  the mechanical predicate's refusal, enriched per item 2's "route onward" but not with a
  narrative judgment) is also a legitimate closing position per the task record's own wording —
  "or out of this record's scope entirely."

**`/spawn` and task creation** (item 3): `commands/spawn.md`'s `allowed-tools` is `Skill,
Bash(jq:*), Bash(git:*), Read, Edit` — it dispatches `skill-spawn` → `spawn-agent` via the
`Skill` tool. A repo-wide search for every caller of `skill-spawn`/`spawn-agent` outside
`commands/spawn.md`, `agents/spawn-agent.md`, and `skills/skill-spawn/` turned up only
documentation/reference files (README.md, docs/*, context/patterns/*) — no lifecycle script or
skill invokes it autonomously. `/spawn`'s own purpose line is "Recover from blocked
implementations by analyzing the blocker ... and establishing proper dependency relationships" —
this maps precisely onto the `member_partial_or_blocked` maturity-refusal clause (a declared
member sitting in `[BLOCKED]` or `[PARTIAL]`), and not onto the other four clauses:
`member_not_done` names a member simply not yet finished (the remedy is continuing that task's
own lifecycle via `/orchestrate`, not spawning a new task); `milestone_not_dispatched` and
`no_declared_members` are roadmap-authoring facts (`/roadmap`'s territory, not a task-spawn);
`milestone_not_found` is a data error. `commands/slice.md` does not currently hold the `Skill`
tool in `allowed-tools`.

**The `state` field is an unenforced five-value enum** (item 5): every literal comparison against
`.slices[].state` in `scripts/slice-series.sh` tests for exactly `"merged"` (coverage in `next`
and dependency-closure checks) or `"proposed"` (the one build-time transition,
`[ "$new_state" = "proposed" ] && new_state="built"`). No `case` statement or validator anywhere
enumerates the full five-value set exhaustively, and `context/contracts/slice-greenness-check.md`
makes no `state`-value assumption either. A sixth value (e.g. a `deferred` marker, or a sibling
boolean/timestamp field) would not collide with any existing branch.

**Composition with adjacent records** (item 6, re-verified against live `specs/state.json` and
`specs/TODO.md` rather than trusted from the task description, per the Carried-Figure
Discipline obligation): 723 (`[COMPLETED]`, adds `--plan`) and 724 (`[COMPLETED]`, adds
per-slice greenness) are both already landed inside the current `commands/slice.md` — I read
both integrations directly (STEP 1's `batch_admission_slice_plan_dir`/STEP 4's plan-lookup
branch for 723; STEP 5 item 4 and STEP 6's "Per-slice greenness" bullet for 724). Only 725
(reviewer offering on open) is `[NOT STARTED]`, and `specs/TODO.md`'s own dependency line for
725 now reads "Task 581, Task 711, Task 723, Task 724, Task **733**" — 725 depends on this
record, not the reverse. 725's own description explicitly flags the same ceiling 733's selection
surface will also need to respect: "`AskUserQuestion` requires 2-4 options" (confirmed verbatim
in `context/patterns/topic-assignment-pattern.md`), and names this record's own territory
(`commands/slice.md`'s open prompt) as a shared one needing "the shared option renderer rather
than hand-rolling a sixth one." There is a documented precedent elsewhere in this codebase for a
`multiSelect: true` `AskUserQuestion` with a "Select all" option once the candidate count
exceeds a handful (`context/patterns/task-review-mode.md` STEP 7, used for follow-up task
selection over >20 candidates) — a directly relevant precedent for item (b)'s selection surface,
though that pattern's own candidate count appears to exceed the "2-4 options" ceiling 725's
description calls load-bearing; this is a live inconsistency in the existing convention set, not
something this report resolves.

### External Resources

Not applicable — this is a closed, repo-internal research question about an existing in-repo
command's design and its own governing decision records. No external library or API research
was needed.

## Recommendations

- **Item 1**: batch only STEP 6's "A request to open" bullet into one `multiSelect`
  `AskUserQuestion` over every slice currently eligible to open (every slice with
  `remote_matches_recorded=yes` and no `request_url`), leaving STEP 5 (build) and the
  `/please push` grant exactly one-at-a-time, unamended. The evidence above (push-grant already
  ref-bound, STEP 7 already the sole forge-calling step, STEP 6 already a single combined ask
  for "what is due") supports this as deliverable with zero amendment to the landed one-at-a-time
  decision.
- **Item 2**: prefer the in-command narration option (no new `Agent`/`Skill` grant,
  reuses the model already executing the command) over dispatching `scout-agent` as-is, unless
  the planning phase independently decides the review needs a fresh, isolated read uncontaminated
  by the ongoing command session's own context — in which case a *new*, narrowly-scoped read-only
  agent (not a forced reuse of `scout-agent`'s five-section schema) is the cleaner fit, sited
  beside the maturity predicate exactly as item 2 requires, never inside it.
- **Item 3**: have the maturity-refusal report name, per clause, whether a `/spawn` route applies
  — printed guidance only (e.g. `member_partial_or_blocked` → "run /spawn <id> to decompose this
  blocker"), never an automatic hand-off, preserving `/slice`'s user-only, no-autonomous-dispatch
  character without adding `Skill` to its `allowed-tools`.
- **Item 4**: keep the two "revise" verbs mechanically distinct. The existing STEP 4 "revise"
  (model-interpreted free text acting on the *structured* candidate document) must not be reused
  for the *body* file. A body "revise" should either (a) print the body's existing path and
  direct the operator to edit it in their own editor before re-running — the already-existing,
  merely-invisible affordance, now surfaced — or (b) accept literal replacement text from the
  operator and transcribe it byte-for-byte via `Write`, with no paraphrasing, summarization, or
  model-authored filling-in. Option (a) is structurally safer because it requires no judgment
  call at all about where the line between "transcription" and "editing" sits.
- **Item 5**: add a schema-additive `state` value (or an additive side field) for "built,
  deliberately held back this round" distinct from "built, not yet considered" — confirmed
  non-colliding with every existing literal state comparison in `slice-series.sh`.
- **Item 6**: design 733's STEP 6/7 reshaping so that 725's future reviewer picker can add one
  more `AskUserQuestion` (or fold into a shared renderer) without needing a second redesign of
  the same open-prompt territory; flag the "2-4 options" vs. `task-review-mode.md`'s >20-option
  precedent inconsistency to whoever designs 725 ahead of implementation, since 733's own
  selection surface (item b) will hit the same candidate-count problem on any series with more
  than a handful of built slices (the real, measured case was nine).

## Decisions

- None — this task record is explicitly RESEARCH-FIRST and defers every WHAT TO SETTLE item to
  the planning phase. No implementation or design choice was made here.

## Risks & Mitigations

- **Risk**: treating the task description's claim that "724 and 725... modify the same open
  prompt" at face value would have led planning to needlessly re-coordinate with an
  already-`[COMPLETED]` record (724). **Mitigation**: re-verified live against `specs/state.json`
  and `specs/TODO.md`; 724 is done and already integrated, 725 is the only still-open adjacent
  record and it now depends on 733.
- **Risk**: reusing STEP 4's existing "revise" idiom (free-text, model-interpreted) for the
  request body would silently reintroduce a model call on the body path, violating a landed
  acceptance criterion. **Mitigation**: flagged explicitly above; planning should treat the two
  "revise" mechanisms as structurally different, not as one shared pattern.
- **Risk**: a selection surface over a multi-slice series (item b) can exceed `AskUserQuestion`'s
  option ceiling on exactly the measured real-world case (nine slices). **Mitigation**: named the
  existing `task-review-mode.md` "Select all" precedent as a starting point for planning, while
  flagging that its own candidate count appears to exceed the ceiling 725's description states as
  load-bearing — this needs resolving in planning, not assumed away.

## Context Extension Recommendations

- **Topic**: the "2-4 options" `AskUserQuestion` ceiling documented in
  `context/patterns/topic-assignment-pattern.md` vs. the >20-candidate `multiSelect` + "Select
  all" precedent in `context/patterns/task-review-mode.md`.
  **Gap**: no single document states whether the ceiling applies identically to `multiSelect`
  and single-select questions, or how a candidate set larger than the ceiling should be chunked
  when `multiSelect` is in play.
  **Recommendation**: a short standard reconciling the two existing patterns (or confirming they
  already address different cases) would remove ambiguity before 733 and 725 both need to answer
  it independently.

## Appendix

- Files read in full or in relevant part: `agent-system/extensions/core/commands/slice.md`,
  `scripts/slice-series.sh` (both the schema comment block and `ss_write_pr_body_if_absent`,
  `ss_cmd_next`, `ss_cmd_abandon`, `ss_main`), `scripts/lib/milestone-maturity-lib.sh` (header
  comment), `scripts/lib/push-grant-lib.sh` (header comments on grant binding and one-grant
  invariant), `context/standards/repo-level-declarations.md` (`slice_plan_dir` and
  maturity-predicate cross-references), `agents/scout-agent.md`, `agents/code-reviewer-agent.md`,
  `commands/review.md`, `commands/spawn.md`,
  `specs/decisions/slice-command-one-path-to-review.md` (full read of the first ~790 lines:
  evidence, command surface, mechanism, basis, rejected alternatives, grants, verdict table).
- Searches used: `grep -rl` for every `skill-spawn`/`spawn-agent` caller;
  `grep -n '"\(proposed\|built\|pushed\|open\|merged\)"'` over `slice-series.sh` for exhaustive
  state-comparison sites; `jq`/`grep` lookups against `specs/state.json` and `specs/TODO.md` for
  723/724/725/727's live status and dependency edges, rather than trusting the task description's
  own framing of "adjacent open records."
- `specs/state.json` was queried directly with the correct field name (`project_number`, not
  `number`) rather than assumed: 723 and 724 are `status: "completed"` in `active_projects`
  (terminal, not yet archived), 725 is `status: "not_started"`, and 733 itself is
  `status: "researching"`. `specs/TODO.md` was cross-checked for 725's full description and its
  dependency line naming 733.

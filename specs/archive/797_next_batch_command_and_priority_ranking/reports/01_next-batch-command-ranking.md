# Research Report: Task #797

**Task**: 797 - A command that answers which batch to run next, scoped to a goal and ranked by priority
**Started**: 2026-12-15
**Completed**: 2026-12-15
**Effort**: ~3 hours (research)
**Dependencies**: Task 480 (completed), Task 605 (completed), Task 745 (completed — the declared
topic-taxonomy ruling), Task 789 (archived/completed)
**Sources/Inputs**: Codebase (`agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh`,
`scripts/lib/task-readiness-lib.sh`, `commands/*.md`, `skills/skill-refresh/SKILL.md`,
`context/contracts/conclusion-stage.md`, `context/reference/state-management-schema.md`,
`context/patterns/batch-orchestration-guardrails.md`), `specs/state.json`, task 745's own
artifacts
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The gaps are exactly as measured: zero command exposes `orchestrate-suggest-next-batch.sh`
  from a cold start, and neither it nor `task-readiness-lib.sh` reads the task `priority` field
  anywhere today (confirmed: `grep -rln '\.priority\b'` over `scripts/*.sh scripts/lib/*.sh`
  returns only the unrelated `issue-grouping.sh`).
- **Command name**: `/next`, backed by a new `skill-next` **direct-execution** skill (no
  subagent) — the same shape as `skill-refresh`/`skill-recap`/`skill-roadmap` (`allowed-tools:
  Bash, AskUserQuestion`, `Layer 1`). `next` collides with nothing: a repo-wide scan of every
  `commands/*.md` basename across every loaded extension (core, approvals, email, git, lean,
  literature, nix, nvim, sapience, solver, plus the extra command-bearing extensions this
  install carries) turns up no existing `next`. `agent-system/extensions/core/manifest.json`'s
  `provides.commands` array already has exactly 15 non-README entries (`fix-it.md`, `fix.md`,
  `meta.md`, `orchestrate.md`, `recap.md`, `refresh.md`, `review.md`, `revise.md`, `roadmap.md`,
  `spawn.md`, `task.md`, `telemetry.md`, `todo.md`, `zulip.md`, `project-overview.md`), matching
  the dispatch's "fifteen" count exactly.
- Task 797's own `file_scope` in `specs/state.json` already names
  `agent-system/extensions/core/commands/next.md` — pre-staged at task-creation time by whoever
  wrote the description, not asserted by this report, but independently confirmed sound by the
  naming-convention survey above.
- **Topic taxonomy is no longer unsettled.** Task 745 ruled disposition (b): `core-agent-system`
  was folded into a single flat `agent-system` topic, and `active_topics` is now the documented,
  canonical roster (12 flat values today: `extensions, literature, neovim,
  file-scope-lifecycle, orchestrator, agent-system, sapience, agent-system-git-surface,
  solver-extension, git, cloud-offload, nix-extension`). This resolves one of the three research
  questions the dispatch posed outright: a goal argument should match topic strings against
  this flat `active_topics` roster, not against a two-member split that no longer exists.
- **Goal argument**: match against **either** a flat `topic` string (exact, case-insensitive,
  checked against `active_topics`) **or** a milestone id (exact, case-insensitive, `M\d+` shape,
  checked against `roadmap_milestones[].id`) — never free-text, never a title substring match.
  An unmatched value renders one explicit zero-candidate line naming both rosters it checked,
  never a silent fall-through to the unscoped pool.
- **Priority ranking**: extend `task-readiness-lib.sh`'s `build_ready_set()` — not
  `orchestrate-suggest-next-batch.sh` itself — with one additional `READY_PRIORITY_RANK`
  associative array, populated from the *same* existing `jq` call (one more `@tsv` field, no
  second pass), mirroring exactly how `READY_REASON` was already added "additively inside
  `build_ready_set()`'s existing single loop — no second jq pass" per that library's own header.
  `select_candidates_for_criterion()` in the suggester then sorts **members within** each
  territory group, each topic group, and the flat width list by `(priority rank, task number)`
  instead of plain `sort -n` — never changing which doctrine runs, which group a member belongs
  to, or which group is visited first.
- **Unset-vs-medium ordering, decided**: `critical > high > medium > unset > low`. Current data
  (measured 2026-12-15): 14 `high`, 12 `medium`, 44 unset among non-terminal tasks; `critical`
  and `low` are declared in the schema's enum but zero tasks currently use either. Rationale
  below (Recommendations).
- The field is salvageable; this report does not recommend removing it.
- One latent staleness this change creates: `context/reference/state-management-schema.md:153`'s
  `priority` row currently states *"No script consumes this field for ordering today"* — true
  now, false the moment this feature ships. That file is **not** in task 797's declared
  `file_scope` and must be added (one-line edit) or the ruling itself goes stale.

## Context & Scope

Researched how to expose `orchestrate-suggest-next-batch.sh`'s Mode A (`--next-batch`) as a
cold-start command, how to scope its candidate pool to an operator-stated goal, and how to rank
candidates by the task `priority` field inside the existing readiness/selection machinery,
without duplicating or altering `orchestrate-batch-admit.sh`'s admission predicate. Read the full
suggester script (1,466 lines) and the readiness library (133 lines) end to end, plus the
conclusion-stage contract's existing edge-approval gate, the state-management schema's `priority`
and `topic` field rows, task 745's ruling artifacts, and the command/skill file-naming and
`manifest.json`/`index-entries.json` registration conventions via several existing "direct
execution" commands.

## Findings

### Codebase Patterns

**No entry point today.** `grep -rn "orchestrate-suggest-next-batch.sh"` across the whole core
extension (excluding the script's own file and its test) resolves to exactly: `commands/
orchestrate.md`'s Mode B refusal path (`--alternatives`), `context/contracts/conclusion-stage.md`'s
Step 7 (`--next-batch` then, gated, `--write-edges`), `scripts/orchestrate-recap.sh` (shape
comment only), `agents/roadmap-agent.md` (authority note), the lint
(`lint-roadmap-batch-proposals.sh`), `docs/architecture/batch-admit-schema.md`, and the two
pattern files already cited in the Executive Summary. None of these is reachable from a cold
start outside an in-flight orchestration.

**`priority` field, fully unread for ordering.** `scripts/lib/task-readiness-lib.sh`'s
`build_ready_set()` jq query (line ~93-102) emits `project_number`, `status`, and a `dependencies`
tuple only — no `priority`. `orchestrate-suggest-next-batch.sh`'s `select_candidates_for_criterion()`
(territory/topic/width) sorts every group with a plain `sort -n` (ascending task number); its own
shared `jq` population of `fs_of`/`topic_of` (lines 746-758) likewise omits `priority`. The
`candidate_size_units()`/`effective_target_for()` sizing logic (Decision 5a) reads a task's plan
phase-count or `file_scope` length, never `priority`. Confirmed independently via
`grep -rln '\.priority\b' scripts/*.sh scripts/lib/*.sh`: only `issue-grouping.sh` matches, and
that is an unrelated *issue*-priority field, not the task-record `priority` this task means.

**`priority` field schema** (`context/reference/state-management-schema.md:153`): optional
string enum `critical|high|medium|low`; "absent means unranked, NOT `low`" — an explicit guard
against code treating an unset value as if it were the lowest declared tier. Written today by
`/review`'s severity mapping and by task-creation paths carrying an explicit urgency signal. The
same row carries an existing ruling that a *different* consumer — roadmap-batch **array
position** — is deliberately NOT keyed off this field ("two independent axes, not one reused for
the other"); that ruling is about batch ordering inside `roadmap_milestones[].batches[]`, a
wholly different surface from the mechanical selection-doctrine member-ordering this task adds,
so the two do not conflict. The row's trailing sentence ("No script consumes this field for
ordering today") is the one clause this task's own work falsifies.

**Current distribution** (measured 2026-12-15, non-terminal `active_projects` only):
14 `high`, 12 `medium`, 44 unset, 0 `critical`, 0 `low`. The dispatch's own GROUND figures ("10
high, 11 medium, 40 unset", measured 2026-12-09) are six days stale by task-count drift alone —
expected, and this report's own figures should be re-measured again at implementation time
rather than carried forward as a frozen count.

**Topic field and roster.** `topic` (`state-management-schema.md:149`) is a documented-optional,
free-text string, aggregated into the top-level `active_topics` array; also a binding
dispatch-matching key for extension "observers" (a *different*, prefix-aware matching contract —
not this one). Task 745's summary states the roster-agreement invariant explicitly: "the
documented roster is `active_topics` itself, not a second hardcoded enumeration" — any future
consumer (this one included) should treat `active_topics` as the single source of valid topic
values, matched exactly, never a second parallel list.

**Milestone id shape.** `roadmap_milestones[].id` values observed in this store: `M31`, `M28`,
`M30`, `M17`, `M12`, `M4`, `M27`, `M2`, `M7`, `M18`, `M21`, `M22`, `M14`, `M29`, `M13`, … — a
short `M<digits>` token, read through `scripts/lib/roadmap-entries-lib.sh`'s
`roadmap_entries_batches` (which already filters out any milestone whose `progress.status` is
`"closed"`, exactly the "non-closed milestone" the suggester's Mode A already walks).

**Existing approval-gate precedent, directly reusable.** `context/contracts/conclusion-stage.md`'s
Step 7 "Edge-write gate" is the *exact* mechanism this command's own single approval gate should
mirror in spirit (though not its session-scoped ledger machinery, which belongs to the
in-flight-orchestration conclusion stage, not a cold-start command): run the suggester
read-only; if its output contains at least one `proposed edge:` line, ask **one**
`AskUserQuestion` showing only the proposed-edge / ordered-sequence lines (never the joint-batch
option lines, which carry no edge to approve); on "yes", **re-invoke the unmodified suggester
with `--write-edges`** (never re-implement the write or the re-probe) and fold its re-probe
evidence into the same render. A run with zero proposed edges skips the gate entirely — no
question asked. This is also exactly Decision 2's own propose-by-default / `--write-edges` split
already built into the script; the new command adds nothing to that contract, it only adds the
one place a human can trigger it outside an orchestration.

**"Direct execution" skill convention.** `skill-refresh/SKILL.md`'s frontmatter
(`allowed-tools: Bash, AskUserQuestion`, "executes inline without spawning a subagent", "Layer 1
(Direct execution)" per `commands/recap.md`'s own `**Layer**:` line) is the template this new
skill should copy: no agent dispatch, a plain Bash invocation of the real script, then a direct
`AskUserQuestion` call in the same turn when (and only when) a `proposed edge:` line appears.
This matches the existing Skill-to-Agent Mapping table's convention of listing several skills as
`(direct execution)` with no agent row at all.

**Self-modification-hazard exclusion, already settled by precedent.** `orchestrate-batch-admit
-critical-paths.json`/`batch-orchestration-guardrails.md`'s Exclusion Table already excludes
`orchestrate-suggest-next-batch.sh` itself on the grounds that it "runs strictly AFTER, or
entirely independently of, the admission/wave/lock decisions of the invocation it reports on."
A thin command/skill wrapper that calls that same script and, at most, writes one serializing
`dependencies[]` edge through the already-sanctioned `update-task-status.sh --depends-on-add`
path inherits the identical reasoning — no new row is needed in
`orchestrator-critical-paths.json` for the new command, and this report recommends none.

### External Resources

Not applicable — this is a pure in-repo mechanism question; no external library or API is
involved.

### Generated/Derived Companion Surfaces

- `specs/TODO.md` is generated from `specs/state.json` (`generate-todo.sh`) — unaffected by this
  feature directly, but any `--write-edges` path this new command exercises already regenerates
  it the same way the conclusion stage's own gated write does today; no new coupling.
- `index-entries.json`'s per-file `line_count` fields are a generated companion of each
  `context/**/*.md` file's own line count (regenerated via
  `scripts/generate-context-line-counts.sh`, confirmed by task 745's own summary, which
  regenerated exactly this field for its two edited context files). Any edit this task makes to
  `context/patterns/batch-orchestration-guardrails.md` (declared in `file_scope`) must be
  followed by that regeneration, the same way 745 did it — `index-entries.json` is not
  hand-authored for that field.
- `index-entries.json` does **not** index `commands/*.md` files at all (confirmed:
  `jq -r '.entries[].path' index-entries.json | grep -c '^commands/'` → `0`). "Register the new
  command in manifest.json and index-entries.json" therefore resolves to two different actions:
  `manifest.json`'s `provides.commands`/`provides.skills` arrays gain the new `next.md`/
  `skill-next` entries (a plain registration, no generator involved); `index-entries.json` is
  touched only insofar as an *existing context doc* this task edits
  (`batch-orchestration-guardrails.md`) needs its `line_count` regenerated — there is no
  "register the command in the context index" step because commands are not context-index
  members.
- `context/reference/state-management-schema.md`'s `priority` row (line 153) is a
  **hand-authored prose claim about the codebase's own behavior**, not a generated artifact, but
  it is a companion surface in the sense that it will silently go false the moment
  `task-readiness-lib.sh`/`orchestrate-suggest-next-batch.sh` start consuming the field — nothing
  regenerates this file; a human/agent edit is the only way it stays truthful. It is not
  currently in task 797's declared `file_scope`.

## Recommendations

1. **Command**: `agent-system/extensions/core/commands/next.md` (already named correctly in
   `file_scope`), frontmatter `allowed-tools: Skill`, delegating to a new direct-execution
   `skills/skill-next/SKILL.md` (frontmatter `allowed-tools: Bash, AskUserQuestion`, "Layer 1").
   Register `next.md` in `manifest.json`'s `provides.commands` and `skill-next` in
   `provides.skills`; add the `skill-next -> (direct execution)` row to CLAUDE.md's Skill-to-Agent
   Mapping table and the `/next` row to its Command Reference table, and the command to
   `merge-sources/claudemd.md`'s own command table (the declared `file_scope` member) so the
   generated root `CLAUDE.md` carries it. No new agent file, no `routing_agents` entry (this is
   not a task-type route — it is a utility command in the same class as `/roadmap`/`/refresh`).

2. **Behavior shape** (read-only default, one approval gate): generate a fresh session id the
   same way other direct-invocation commands do (`sess_$(date +%s)_$(od -An -N3 -tx1
   /dev/urandom | tr -d ' ')`), call
   `orchestrate-suggest-next-batch.sh --next-batch --session-id "$sid" [--goal <value>]`
   unmodified, render its output verbatim (it already states the admissible-when-suggested
   caveat itself — Decision 6 in the script's own header — so the new command adds no second
   copy of that caveat). If the rendered output contains a `proposed edge:` line, ask exactly one
   `AskUserQuestion` offering to land it; on acceptance, re-invoke the same script with
   `--write-edges` added and fold the re-probe evidence into the final render, exactly mirroring
   `context/contracts/conclusion-stage.md`'s Step 7 Edge-write gate (minus that stage's
   session-scoped ledger bookkeeping, which has no cold-start analog and is not needed here — a
   single same-turn `AskUserQuestion` is sufficient since there is no multi-stage session to
   persist the answer across). On decline, or when zero edges are proposed, the command ends
   having left `specs/state.json` byte-identical, exactly as the dispatch's own DONE-WHEN
   criterion requires.

3. **Goal argument** (`--goal <value>`, optional, `$1` of `/next [goal]`): resolved against two
   rosters, in this order, both exact-match case-insensitive, never a substring/fuzzy match:
   - a value matching an entry of `active_topics` scopes the **ready pool itself** (computed
     once from `READY_SET`, intersected with `{t : active_projects[t].topic == goal}`) before
     either candidate source runs. This narrows both the roadmap walk (an authored batch's
     non-matching members are treated as an additional, separately-labelled omission reason
     alongside the existing readiness-omission rendering in `_render_omission_reasons()` —
     extend its reason vocabulary with a `goal:<value>` case rather than forking a second
     omission renderer) and the three mechanical criteria (which already pass an explicit
     `ready` array into `select_candidates_for_criterion()` — hand it the goal-filtered array
     instead of the full one; topic-cohesion's own existing per-task `topic` lookup becomes a
     trivial single-group case under a topic goal, which is expected, not a defect).
   - failing that, a value matching a `roadmap_milestones[].id` (case-insensitive `M\d+`) scopes
     Mode A's roadmap walk to **only that milestone's own batches** (a filter stage on
     `read_roadmap_batches()`'s output, keyed on the `milestone_id` TSV field already emitted)
     and scopes the mechanical fallback's ready pool to the union of that milestone's own
     batches' `task_ids` (so a goal stated by milestone id stays effective even if every one of
     that milestone's authored batches defers and execution falls through to the mechanical
     doctrines — never silently reverting to the full unscoped pool).
   - a value matching neither prints one explicit line naming both rosters checked (e.g. `No
     candidate matches goal 'xyz': not a topic in active_topics and not a milestone id in
     roadmap_milestones[].id.`) and exits 0 with no probe attempted at all — never a silent
     fall-through to the unscoped pool, per the dispatch's own explicit requirement.
   - This is additive scoping only: it changes which task numbers ever reach
     `probe_candidate_set()`/`orchestrate-batch-admit.sh`, never what that predicate itself
     decides — the same seam disposition (f) in the script's own header already states for the
     roadmap candidate source, extended to cover the new filter rather than drawing a second,
     inconsistent line.

4. **Priority ranking — placement, mechanism, and the decided tie-break order.** Add
   `READY_PRIORITY_RANK` to `scripts/lib/task-readiness-lib.sh`'s `build_ready_set()`, populated
   from the *same* existing `jq` call that already emits `project_number`/`status`/dependency
   pairs (append one more `@tsv` field, `.priority // ""`), exactly mirroring how `READY_REASON`
   was added there "additively... no second jq pass" per that file's own header comment. Export
   one new accessor, `task_priority_rank(<task_num>)`, returning an integer rank — absent-from-
   `active_projects` resolves the same way `task_readiness_reason()` already resolves `absent`
   (lowest rank, since an absent task is never actually a selection candidate anyway).
   `orchestrate-suggest-next-batch.sh`'s `select_candidates_for_criterion()` then replaces its
   three `sort -n` member-orderings (territory's `sorted_members`, topic's `sorted_tmembers`,
   width's plain ascending loop) with a stable sort on `(task_priority_rank, task_number)` —
   **never** touching which territory/topic group is visited first (that stays the existing
   ascending-root / associative-iteration order, unchanged), and never touching which of the
   three doctrines (territory/topic/width) is tried, in what order, or whether a member moves
   between groups. This is "ranking candidates within a doctrine, never across one," read
   literally: the group-partition logic is completely untouched; only the within-group emission
   order changes.
   - **Decided rank order**: `critical(0) > high(1) > medium(2) > unset(3) > low(4)`. Rationale:
     the schema's own existing guard — "absent means unranked, NOT `low`" — is a direct,
     pre-existing instruction against treating an unset value as equivalent to the worst
     declared tier; placing `unset` strictly above `low` in the rank order is the literal,
     mechanical reading of that guard, not a new policy invented for this task. Placing it below
     `medium` (rather than above, or interleaved) means the field stays "opt-in bump," never
     "opt-out penalty" for the 44 tasks (of 70 non-terminal, measured 2026-12-15) that currently
     carry no `priority` at all: an unset task's position relative to its ready-pool peers is
     unchanged from today's plain-ascending order except when a *sibling in the same group*
     carries an explicit `high`/`critical`, in which case that sibling is pulled forward — exactly
     the declared high-priority effect the dispatch's DONE-WHEN criterion asks for, with the
     least possible disruption to the common (unset) case.
   - **Case considered and rejected**: `unset` sorting between `medium` and `low` has no
     candidate members to distinguish it from today in the *current* corpus (zero `low` tasks
     exist), so the decided order and this rejected alternative are currently behaviorally
     identical; the decision is recorded for when a `low` value is first used, not because today's
     data can discriminate between them.
   - The field is not "unsalvageable" — it reads cleanly, the enum is small and closed, and the
     existing schema guard already answers the one ambiguous ordering question — so this report
     does not recommend the removal alternative the dispatch named as the fallback.

5. **The one stale-claim edit this task's own `file_scope` is currently missing**:
   `context/reference/state-management-schema.md:153`'s trailing clause, "No script consumes
   this field for ordering today," becomes false the moment recommendation 4 ships. The
   surrounding ruling ("kept as-is and never read for roadmap batch ordering... two independent
   axes") stays true and needs no change — only that one trailing sentence needs a replacement
   naming `orchestrate-suggest-next-batch.sh`'s mechanical-selection-doctrine member ordering as
   the (sole, narrow) consumer, explicitly preserving the "never for roadmap batch ordering"
   half of the ruling. Add `context/reference/state-management-schema.md` to this task's
   `file_scope` (currently absent) before planning, or the plan will under-declare its own
   territory.

6. **Tests**: extend, never fork, `scripts/tests/test-orchestrate-suggest-next-batch.sh` (goal
   scoping cases: topic match, milestone match, unmatched goal, territory-group member reorder
   under priority, topic-group member reorder under priority, width-list reorder under priority,
   zero-disruption case when every candidate is unset) and
   `scripts/tests/test-task-readiness-lib.sh` (`READY_PRIORITY_RANK`/`task_priority_rank()`
   fixtures: `critical`/`high`/`medium`/`low`/unset/absent, case-insensitivity, and an explicit
   assertion that `READY_SET`/`READY_REASON`'s own existing contract is unchanged by the
   addition — the same "re-asserted after the READY_REASON fixtures... to confirm no shared
   state leaked" style check that file already uses for its own prior addition).

## Decisions

- Command name: `/next` (`commands/next.md`, matching the pre-staged `file_scope` entry,
  independently confirmed collision-free).
- Direct-execution skill (`skill-next`), no subagent, mirroring `skill-refresh`/`skill-recap`.
- Goal argument resolves against `active_topics` (exact) or `roadmap_milestones[].id` (exact,
  case-insensitive), in that order; no third matching mode, no substring/fuzzy matching.
- Priority rank order: `critical > high > medium > unset > low`, implemented as a new
  `READY_PRIORITY_RANK` array inside `task-readiness-lib.sh`'s `build_ready_set()` (not as new
  logic inside the suggester script's own selection functions beyond the sort-key swap).
- `context/reference/state-management-schema.md` must be added to task 797's `file_scope`; its
  `priority` row's trailing sentence needs a one-line correction, not a rewrite of the row's
  ruling.
- No change recommended to `orchestrate-batch-admit.sh`, no new row in
  `orchestrator-critical-paths.json`, no new selection doctrine beyond the existing three — all
  consistent with the dispatch's own LEFT OUT list.

## Risks & Mitigations

- **Risk**: a goal-scoped ready pool that happens to be empty (goal matches a real topic/milestone
  with zero currently-ready members) could be misread as "goal didn't match anything." Mitigation:
  three textually distinct messages are required — (a) goal matched but zero ready members in
  scope, (b) goal matched but every matched candidate deferred this round, (c) goal matched
  neither roster at all — never collapsed into one generic "no suggestion" line.
- **Risk**: adding a field to the single shared `jq` call in `build_ready_set()` could silently
  break a caller relying on the exact current tuple shape. Mitigation: the existing convention
  (`READY_REASON` was added the same way, to the same loop, without changing `READY_SET`'s or
  `build_ready_pool()`'s own output contract) is the proof this is safe when done additively;
  the new tests in recommendation 6 should explicitly re-assert that `READY_SET`/`build_ready_pool()`
  output is byte-identical to before the change, the same re-assertion style the existing test
  file already uses.
- **Risk**: scoping logic duplicating readiness/territory logic inline inside the new command
  instead of inside the suggester script would create a second, drifting copy. Mitigation: all
  goal-scoping and priority-ranking logic belongs inside `task-readiness-lib.sh` and
  `orchestrate-suggest-next-batch.sh` themselves (consumed unmodified by the new command via a
  `--goal` flag on the existing script), never duplicated into `skill-next`/`commands/next.md`.

## Context Extension Recommendations

- **Topic**: none required beyond the one-line `state-management-schema.md` correction already
  covered in Recommendation 5/Decisions above (not a new context file, an edit to an existing,
  already-known staleness point).

## Appendix

- Search queries / commands used: `grep -rn "orchestrate-suggest-next-batch.sh"`,
  `grep -rln '\.priority\b' scripts/*.sh scripts/lib/*.sh`,
  `jq -r '.active_projects[] | select(...) | .priority // "UNSET"' specs/state.json | sort | uniq -c`,
  `jq -r '.active_topics'`/`'.roadmap_milestones[]? | {id, title}'` against `specs/state.json`,
  `find . -name "*.md" -path "*/commands/*"` across every loaded extension, `jq` queries against
  `manifest.json`'s `provides.commands`/`provides.skills` and `index-entries.json`'s `entries[].path`.
- Key files read in full: `scripts/orchestrate-suggest-next-batch.sh` (1,466 lines),
  `scripts/lib/task-readiness-lib.sh` (133 lines), `skills/skill-refresh/SKILL.md` (header +
  Pass Inventory), `commands/recap.md`, `commands/fix-it.md` (partial), `context/contracts/
  conclusion-stage.md` (Edge-write gate section), `context/patterns/batch-orchestration-
  guardrails.md` (Exclusion Table + Shared Readiness Concept sections), `context/reference/
  state-management-schema.md` (`priority`/`topic` rows), `scripts/lib/roadmap-entries-lib.sh`,
  task 745's own research report and summary.

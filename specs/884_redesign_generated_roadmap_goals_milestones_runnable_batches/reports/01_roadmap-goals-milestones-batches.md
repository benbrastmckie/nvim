# Research Report: Task #884

**Task**: 884 - Redesign the generated roadmap: goals, milestones, runnable batches
**Started**: 2026-12-17T20:40:00Z
**Completed**: 2026-12-17T21:05:00Z
**Effort**: large (renderer rewrite + shared-predicate extension + one state-shape migration across five repositories)
**Dependencies**: None open. `milestone_slice_candidacy_verdict_at_completion` waits on this task, per the operator ruling at creation.
**Sources/Inputs**:
- Source store: `agent-system/extensions/core/scripts/{roadmap-integration.sh,validate-state.sh,state-write.sh,orchestrate-conclusion-roadmap.sh,check-working-tree-residue.sh}`, `.../scripts/lib/{task-readiness-lib.sh,roadmap-entries-lib.sh,milestone-maturity-lib.sh,engine-written-state-paths-lib.sh,batch-admission-lib.sh}`, `.../scripts/lint/lint-roadmap-batch-proposals.sh`, `.../agents/roadmap-agent.md`, `.../context/standards/user-decision-contract.md`, `.../context/schemas/state-schema.json`
- Live state and rendered output in five repositories: `/home/benjamin/.config/nvim`, `/home/benjamin/Projects/Sapience/sf1-engine`, `/home/benjamin/Projects/Sapience/sapience-app`, `/home/benjamin/Projects/BimodalLogic`, `/home/benjamin/.dotfiles`
- Cross-repository reader: `sf1-engine/sf1-v2/kernel/src/{dashboard-export/derive.ts,check/roadmap.ts,check/shape.ts}`
- No web search was used: every question was answerable from the codebase and live state.
**Artifacts**:
- `specs/884_redesign_generated_roadmap_goals_milestones_runnable_batches/reports/01_roadmap-goals-milestones-batches.md`
**Standards**: report-format.md, subagent-return.md, source-store-deploy-boundary.md

## Executive Summary

- **Every measured premise in the task description re-derived live and held.** The sharpest
  restatement of the defect: in sf1-engine the generated roadmap prints exactly four
  `/orchestrate` lines — `10` (partial, carrying a live blocking `user_decision`), `213`, `64`,
  `239` (all `hold`, three of them also `roadmap_ext_blocked`) — so **100% of the commands it
  prints cannot run**, while the **one** task that actually is ready (`263`, the sole member of a
  49-task open set) prints no command at all. 52 `roadmap_context` items over 394 lines, as
  described.
- **The readiness predicate the task asks for is one field short of already existing.**
  `lib/task-readiness-lib.sh` already covers hold, blocked, implementing, partial, and
  unsatisfied predecessors, and already has two consumers (`orchestrate-suggest-next-batch.sh`,
  `lint/lint-roadmap-batch-proposals.sh`). It does **not** read `roadmap_ext_blocked`, which is
  live in three repositories (sapience-app 4 tasks, sf1-engine 7, BimodalLogic 1). Adding that
  one clause to the lib fixes the next-batch suggester's identical hole at the same time — a
  declared behaviour change, not a silent one.
- **"A partial task waiting on a decision" needs no new readiness clause.** `partial` is already
  a blunt status exclusion. The durable pending-decision surface matters only for *ranking
  blockers* in "Available now", and it is `specs/{NNN}_{SLUG}/.return-meta.json`'s
  `user_decision` with `blocking: true` — measured present for sf1-engine task 10, with the
  `.orchestrator-handoff.json` mirror **absent** and `state.json` carrying nothing. The handoff
  is not a reliable mirror; `.decisions.json` records only *answered* decisions and is the
  cross-check for pending-ness.
- **Two coupled surfaces the description does not name.** `lib/engine-written-state-paths-lib.sh`
  explicitly *rejects* `specs/ROADMAP.md` from the engine-written allowlist on the stated ground
  that "no dispatched task writes it inside a phase commit" — rendering at every status change
  falsifies that rationale in the library's own comment. And sf1-engine's kernel reads
  `primary_goals` through a `strings()` filter that keeps only string entries, so migrating that
  repository's goals to goal objects silently empties its dashboard export's `goals` array.
- **The stated exit condition for completed milestones has no writer.** 15 of this repository's
  29 milestones are `closed`; **none** is `review.state == "merged"` (14 `prepared`, 1 `none`).
  Nothing drives that transition — `roadmap-agent` writes `review` only on explicit operator
  instruction. Without a mechanical writer, requirement (2) moves the pile-up from the body to
  the top of the file rather than removing it.
- **Recommended approach**: extend the shared predicate by one field; rewrite
  `MS_RENDER_JQ`'s render plan around four sections (goals, Available now, open-milestone
  bodies, unscheduled-ids line); hang automatic re-render off `state-write.sh`'s existing
  `--regen-todo` seam (measured cost **+1.67 s** against TODO.md's own 9.6 s, a 17% increase);
  add a merged-ness writer or state plainly that closed milestones persist until the operator
  says otherwise.

## Context & Scope

Researched: what the current generator renders and from which state fields; which readers and
validators depend on the fields the task proposes to stop rendering; whether the readiness
predicate the task asks for can be shared rather than rewritten; where a pending user decision is
durably recorded; the cost and git consequences of re-rendering on every status change; and the
state of the goal→milestone link across every repository that has a generated roadmap.

Constraints honoured: every edit target is a source-store path under
`agent-system/extensions/core/`, never `.claude/**`. No task-number references and no
record-versioning language may appear in any file landing under `agent-system/**`. This report
lives under `specs/**` and is exempt from both.

Not researched (deliberately out of scope): the slice-candidacy verdict itself, which the
operator ruled runs *after* this task; and whether the dropped rules and conventions belong in
each repository's own documents, which the task description already rules is listed, not done,
here.

## Findings

### Codebase Patterns

**The generator, in one pass.** `scripts/roadmap-integration.sh` (666 lines) renders the whole
file from `specs/state.json` in one large jq program, `MS_RENDER_JQ`, which emits a
unit-separator line protocol (`L`/`BS`/`O`/`X`/`BE`) that the shell loop turns into text. Render
order today: sentinel, `# Roadmap`, goal bullets with derived maturity, a four-column milestone
table, a "Previous work" block, a derived "Dispatch order" wave list, a "See also" link, one
`## {id}: {title}` section per milestone in array order, then "Rules, conventions and repo
context" (`roadmap_context.overview`/`rules`/`conventions`) and an "Open tasks in no batch"
block. The script exercises no judgment and reads nothing back out of the file it writes.

**Where the unrunnable command comes from.** `bsection` inside `MS_RENDER_JQ` has exactly three
arms: all-members-done ("(done)"), non-empty `blockers` (suppress the command, name the
out-of-batch predecessors), and otherwise print `/orchestrate {open ids}`. `blockers` is computed
as the set of open task numbers *outside* the batch's own `task_ids` that an open member names as
a `dependencies[]` predecessor. A member's own `hold`, `partial`, `blocked`, `implementing`, or
`roadmap_ext_blocked` state is never consulted at any point in that arm selection. This is the
whole of the defect; `status_token`/`token_rank` do render those states, but only as a per-member
annotation *beside* a command that was already decided to print.

**Byte-identical second render holds today**, verified by two consecutive `--print` runs
compared with `cmp`. The property is preserved by the generator reading no clock: every timestamp
it renders (`roadmap_previous_batch.recorded_at`, `progress.closed`, `review.updated`) is
write-time and stored. **Any render-time computation this task adds must keep that discipline** —
"Available now" must derive from state and nothing else.

**The readiness predicate already exists and is already shared.**
`scripts/lib/task-readiness-lib.sh` exports `build_ready_set()` / `READY_SET` / `task_is_ready()`
/ `READY_REASON` / `task_readiness_reason()` / `READY_PRIORITY_RANK`. Its exclusions:
`is_terminal_status()` (completed/abandoned/expanded), then a status exclusion set of
`hold|implementing|blocked|partial`, then every `dependencies[]` entry must be `completed` or
absent from `active_projects`. Two consumers source it today:
`orchestrate-suggest-next-batch.sh:544` and `lint/lint-roadmap-batch-proposals.sh:166` (findings
(g) zero-ready-member and (h) non-dependency-closed). The renderer would be the third consumer,
not a second implementation.

Coverage against what the task requires of the predicate:

| Required coverage | `task-readiness-lib.sh` today |
|---|---|
| hold | covered (status exclusion) |
| blocked | covered |
| in flight (`implementing`) | covered |
| `roadmap_ext_blocked` | **not covered — never read** |
| open predecessor outside the batch | covered too broadly: *any* non-completed predecessor disqualifies, including an in-batch one. A batch-level verdict must not count an intra-batch edge, since `/orchestrate` dispatches dependency-aware waves. `lint-roadmap-batch-proposals.sh` finding (h) already composes the batch-scoped variant correctly and is the model to copy. |
| partial waiting on a decision | covered by the blunt `partial` exclusion; the decision fact is needed only for blocker ranking |

`roadmap_ext_blocked` is live, not theoretical: sapience-app `83,81,80,65`; sf1-engine
`213,169,64,61,60,5,239`; BimodalLogic `257`. `orchestrate-suggest-next-batch.sh` reads it
nowhere, so the next-batch suggester shares the renderer's hole; one lib change closes both.

**Where a pending user decision lives, measured.** For sf1-engine task 10:
`.return-meta.json` carries `status: "partial"` and a `user_decision` object with
`blocking: true` and a three-option question; `.orchestrator-handoff.json` carries **no**
`user_decision` key at all; `.decisions.json` holds two *answered* entries, neither matching the
pending question; `state.json` carries nothing for the task beyond `status: "partial"` and 27
dependencies. `orchestrate-cycle-postflight.sh:2457-2464` reads the field handoff-first,
return-meta-fallback, and nothing anywhere clears it. `.return-meta.json` is deliberately kept
git-tracked (see `specs/.gitignore`'s managed block, which names it as durable provenance). Its
self-clearing property is that each new dispatch's Stage 0 overwrites the file — so "pending"
means *the latest dispatch's return-meta still carries a `blocking: true` `user_decision`, and
`.decisions.json` holds no entry answering that question*.

**The automatic-update seam.** `scripts/state-write.sh`'s `--regen-todo` flag is the single
mechanical chokepoint: it runs `generate-todo.sh` after releasing the `specs/.scope-lock` mutex
(owned-here mode) or inside the outer caller's bracket (guest mode), treats a regen failure as a
loud warning rather than a hard failure, and is refused outright against a non-default
`--state-file`. Every status-changing path passes it: `update-task-status.sh` (five call sites),
`reconcile-task-status.sh`, `commands/review.md`, `commands/task.md`. Adding the roadmap render at
that same point reaches every status change with no second writer and no new race — the roadmap
is a generated view whose own write is already atomic (tempfile + `mv`), so last-writer-wins is
the same accepted trade-off TODO.md already carries, documented verbatim in `state-write.sh`'s
own header at lines 80-89.

**Measured cost.** `roadmap-integration.sh --print` against this repository's live state (83
active tasks, 29 milestones, 18 open batches): **1.67 s real**. `generate-todo.sh` against the
same state: **9.60 s real**. Adding the render to the `--regen-todo` seam therefore costs about
**+17%** on a surface that already takes nearly ten seconds. Note that the render's own cost
includes a shell-out to `generate-task-order.sh --dispatch-queue`, which the redesign **deletes**
(requirement 5 drops the wave list), so the post-redesign render should be cheaper than 1.67 s,
not more expensive.

**Git consequence of rendering mid-dispatch.** `specs/ROADMAP.md` is tracked in this repository
and wholly gitignored in sf1-engine (`/specs/` at `.gitignore:47`; `git ls-files specs/` returns
0 entries there). Three facts decide the disposition:
1. `check-working-tree-residue.sh:261` already allowlists `ROADMAP.md` as durable-tracked, so an
   uncommitted render is not flagged as residue.
2. `lib/batch-admission-lib.sh:145` sets `BATCH_ADMISSION_STATE_TERRITORY=("specs" ...)` — the
   whole `specs` directory — so a dirty `specs/ROADMAP.md` produces **no** admission dirty-path
   warning.
3. `git-commit-scoped.sh`'s V10 containment *drops* an out-of-`file_scope` path from the commit
   with an observability exit code (7), never a refusal.
Net: a mid-dispatch render leaves `specs/ROADMAP.md` modified-and-unstaged, breaking no gate.
Inside an `/orchestrate` run the trailing `orchestrate-conclusion-roadmap.sh` commit absorbs it.
Outside a run — a hand-invoked `update-task-status.sh`, a `/todo` pass — it stays modified until
something next commits it.

**The pile-up at the top, measured.** This repository: 15 of 29 milestones `closed`; review states
are 14 × `prepared` and 1 × `none`; **zero** `merged`. `agents/roadmap-agent.md:119-121` requires
`review` to be written "ONLY on an explicit instruction that states the new value", and
`milestone-review-handoff.sh` acts only on the `none -> prepared` transition. So nothing in the
system ever sets `merged`.

A second candidate signal exists but is weaker: `scripts/slice-series.sh` maintains a durable
series document at `specs/.orchestration/slices/<series_id>.json` whose `slices[].state` reaches
`"merged"` via a content-based test, and **a slice id is a milestone id** (`slice-series.sh:882`
resolves the milestone by that id out of `state.json`). But `specs/.orchestration/` is gitignored
(`specs/.gitignore:33`), and the only live series document in this repository
(`master-origin.json`) uses a legacy letter id `"a"`, not a milestone id — the milestone-keyed
flow is exactly what the open M22 batch is still building.

**Field bounds, as they actually stand.** `context/schemas/state-schema.json` is documentation
only: no script validates state against it (grep over `scripts/` finds only prose references).
The sole live enforcement is `validate-state.sh` Check 13, WARN-only, `--strict`-promotable.
Check 13 bounds: batch `description` ≤ 100, milestone `title` ≤ 80 / `aim` ≤ 300 / `gate` ≤ 400,
goal `title` ≤ 80 / `aim` ≤ 500 / `gate` ≤ 400. It bounds **none** of: `progress.note` (schema
says 140), `roadmap_annotation` (schema says 140), `review.request`,
`roadmap_context.*` items (schema says 300). Requirement (6) therefore needs new Check 13 clauses
for every authored string that survives the redesign, not merely a schema edit.

**What stops being rendered, and who notices.** `lint/lint-roadmap-batch-proposals.sh`'s finding
(f) iterates `roadmap_context.overview|rules|conventions` at lines 595-596 via
`($c[$k] // [])` — once those arrays stop being written the block degrades to a silent no-op, so
the lint needs no code change, only its stale header comments at lines 46 and 94 corrected.
`validate-state.sh` Check 13 never reads `roadmap_context` at all. `general-research-agent.md:98`
and `planner-agent.md:161` `Read` the rendered file for context and explicitly must not write it;
`planner-agent.md:174-177` additionally mandates two roadmap phases when a roadmap flag is set,
whose last phase runs `--regenerate` by hand — that phase becomes redundant once the render is
automatic and should be removed rather than left to double-write. `scout-agent.md:46,62` reports
on the file and maintains nothing.

**The goal→milestone link exists in exactly one repository.** Measured `primary_goals` shapes:

| Repository | goals | shape | milestones | `roadmap_context` items | `ROADMAP.md` lines |
|---|---|---|---|---|---|
| `/home/benjamin/.config/nvim` | 5 | **all objects** (G1–G5; `milestone_ids` counts 5,4,1,0,4) | 29 | 34 | 519 |
| `sf1-engine` | 6 | all bare strings | 10 | 52 | 394 |
| `sapience-app` | 9 | all bare strings | 37 | 115 | 716 |
| `BimodalLogic` | 5 | all bare strings | 19 | 44 | 429 |
| `.dotfiles` | 1 | all bare strings | 1 | 13 | 106 |

In the four string-shaped repositories **every** milestone would fall under the "no goal" line of
the redesigned top section until a migration pass runs. Even in this repository the link is
partial: 14 of 29 milestone ids are named by some goal; **15 are unlinked**
(`M22,M31,M28,M12,M2,M7,M18,M21,M14,M29,M13,M20,M19,M16,M11`), and `G4` carries no
`milestone_ids` at all. `agents/roadmap-agent.md:124-126` states a bare string "remains a fully
valid, permanent entry shape — never rewrite one into an object without an explicit instruction",
and `milestone_ids` is "a membership JUDGMENT this agent owns — no mechanism derives it". So the
migration is an authored `/roadmap` pass per repository, not a script.

**The cross-repository reader, characterized.** `sf1-engine/sf1-v2/kernel/src/dashboard-export/
derive.ts:189` reads `strings(state.primary_goals).map(truncate)`, and `strings()`
(`src/check/shape.ts:44`) is
`Array.isArray(list) ? list.filter(v => typeof v === "string") : []`. Migrating sf1-engine's
goals to objects therefore yields `goals: []` in that repository's dashboard export — silently,
with no error. Separately, `src/check/roadmap.ts` mirrors Check 13's milestone and flat clauses
but has **no goal-shape clauses at all**, so any new bound added to `validate-state.sh` does not
propagate there and the two validators diverge. Both are another repository's call, listed here
and not done.

**The archive convention already exists.** `scripts/migrate-roadmap-to-milestones.sh:110`
establishes `specs/archive/roadmap-retained-prose-YYYYMMDD.md` as the retained-prose path shape,
with a refusal (exit 2) when the target already exists. Requirement "written once to that
repository's `specs/archive/`" should reuse that exact shape rather than invent a second one.

**The blocker ranking is computable in one jq pass, and the correctness clause matters a great
deal.** Run against sf1-engine's live state, a naive "how many open tasks name this blocker as a
predecessor, with no other unsatisfied predecessor" count reports **six** blockers worth clearing,
with task 247 "freeing 2". Adding the two clauses the task's own wording demands — exclude a
dependent that is itself `hold`/`blocked`/`partial`/`implementing` or `roadmap_ext_blocked`
(a task behind a second hold is not freed) — collapses that to **two honest entries**: unholding
213 frees task 208; unholding 60 frees task 166. Both of 247's "freed" tasks (251, 248) are
themselves held. Without that filter the new section would be noise of exactly the kind the task
exists to remove. The ranking needs the *full* predecessor set, not `READY_REASON`'s
`waiting:<first unsatisfied>` value, which names only the first — that is an additional
computation, not a read of the existing field.

### External Resources

None consulted. Every question this task raises was answerable from the source store, the live
state of five repositories, and one cross-repository TypeScript reader. No web search was run and
no external documentation is relevant: the design is wholly internal to this agent system.

### Generated/Derived Companion Surfaces

The anticipated edits force the following surfaces stale. Each names its owning generator and
flags any hand-authored region that survives regeneration.

| Surface | Owning generator | Hand-authored region surviving regeneration |
|---|---|---|
| `specs/ROADMAP.md` (every repository with one) | `scripts/roadmap-integration.sh` | None — the whole file is generated; the sentinel first line gates overwrite |
| `.claude/**` deployed mirror of every edited source file | `scripts/deploy-headless.sh` | None; `.syncprotect` members only, none of which are in scope here |
| `agent-system/extensions/core/index-entries.json` line counts and the roadmap entries' `summary` text | `scripts/generate-context-line-counts.sh --write` (line counts only) | **Yes** — the `summary` field of each entry is hand-authored and is *not* regenerated. `index-entries.json:1284` currently summarizes `roadmap-update.md` as naming "the four live callers" and "the stderr marker"; both change here and the summary must be hand-edited. |
| `specs/TODO.md` | `scripts/generate-todo.sh` | None (fully generated from `state.json`) |
| `.claude/context/index.json` | the deploy's index merge from `index-entries.json` | None directly; inherits the hand-authored `summary` above |
| `agent-system/extensions/core/context/formats/roadmap-format.md` | hand-authored contract document, **not generated** | The whole file. It is the generation contract the script implements (its own header says so) and must be rewritten in step with the renderer, not regenerated. |
| `agent-system/extensions/core/context/patterns/roadmap-update.md` | hand-authored caller contract, **not generated** | The whole file; its "four live callers" list changes when the render becomes automatic. |
| `sf1-engine`'s dashboard export JSON | `sf1-v2/kernel/src/dashboard-export/derive.ts` | Another repository's generator; not regenerated from here. Listed, not done. |

`.claude-extensions.json` declares no `coupled_generated_surfaces` array in this repository, so
the fail-open advisory consult contributed nothing; the table above comes from reading each
generator's own source.

## Recommendations

1. **Extend `lib/task-readiness-lib.sh` by exactly one clause**, not a second predicate: read
   `roadmap_ext_blocked` in `build_ready_set()`'s existing single `jq` pass (it already selects
   `status`, `dependencies`, `priority` — add the boolean as a fifth field) and emit
   `READY_REASON` value `status:ext_blocked`. Declare in the plan that this changes
   `orchestrate-suggest-next-batch.sh`'s output in the three repositories where the field is live:
   it will stop suggesting those tasks, which is the correct behaviour and the reason to do it
   here rather than in a separate task.

2. **Compute the batch-level "can really run" verdict by composition, in the renderer, copying
   `lint-roadmap-batch-proposals.sh` finding (h)**: a batch runs when at least one member is
   `task_is_ready()` *and* no open member names an open predecessor outside the batch's own
   `task_ids`. Do not re-derive readiness; do not treat an intra-batch edge as disqualifying.
   When the verdict is false, print one line naming the single most substantive reason, using the
   same clause-ladder discipline `milestone_maturity_evaluate` already establishes (hold >
   ext-blocked > in flight > blocked > partial-with-decision-owed > out-of-batch predecessor).

3. **Rank "Available now" blockers with the two-clause filter measured above.** The honest count
   is "open tasks that would become ready if this one blocker cleared, excluding any dependent
   that is itself held/blocked/partial/in-flight/ext-blocked or that has a second unsatisfied
   predecessor". Measured on sf1-engine's live state this turns 6 inflated entries into 2 honest
   ones, which is the difference between the section being useful and being the next thing the
   operator stops reading. Blockers of two kinds: a `hold` (or `roadmap_ext_blocked`) and a
   decision owed.

4. **Read a decision owed from `.return-meta.json`, cross-checked against `.decisions.json`.**
   A task owes a decision when its `specs/{NNN}_{SLUG}/.return-meta.json` carries
   `user_decision.blocking == true` and `.decisions.json` holds no entry whose `question` matches
   it. Do **not** rely on `.orchestrator-handoff.json` as a mirror — measured absent for the one
   real occurrence. Do not add a `state.json` field for this: the per-task file is already
   git-tracked durable provenance and already self-clears on the next dispatch's Stage 0 write.

5. **Hang the automatic render off `state-write.sh`'s `--regen-todo` block** (the lines that
   already run `generate-todo.sh` after releasing the mutex), either by widening that flag's
   contract or by adding a sibling `--regen-roadmap` that the same call sites pass. Same
   non-fatal posture, same last-writer-wins trade-off, same refusal against a non-default
   `--state-file`. Then **remove the now-redundant callers**: `planner-agent.md`'s mandated
   "Regenerate ROADMAP.md" last phase, and whichever of `commands/todo.md:940` /
   `commands/review.md:848` / `orchestrate-conclusion-roadmap.sh` can be shown redundant once
   every status change renders. Keep `skill-roadmap`'s own call — it renders after an *entry*
   edit, which is not a status change.

6. **Decide the ROADMAP.md git disposition explicitly rather than by omission.** The measured
   facts leave it harmless (no gate refuses, no warning fires), but the rationale comment in
   `lib/engine-written-state-paths-lib.sh` becomes false the moment a status change renders the
   file mid-dispatch. Two coherent options: add `specs/ROADMAP.md` to
   `engine_written_state_paths` so a phase commit may carry it, or leave it out and correct that
   comment to say the file is deliberately left dirty for a later scoped commit. The second is
   smaller and matches the existing `check-working-tree-residue.sh` allowlist; the first is
   tidier. Either way the comment must change — leaving a false rationale in place is the defect
   this bullet exists to prevent.

7. **Add a merged-ness writer, or say plainly that closed milestones persist.** Requirement (2)'s
   exit condition rests on `review.state == "merged"`, which nothing writes and which is `merged`
   for zero of this repository's 15 closed milestones. Recommended: gate the rendering on
   `review.state == "merged"` (state-resident, byte-stable, and exactly the operator's own
   ruling), **and** add one mechanical writer in the slice-merge path, which already knows the
   answer — `slice-series.sh` tracks `slices[].state == "merged"` keyed by a slice id that *is* a
   milestone id. Do not derive merged-ness by reading `specs/.orchestration/slices/*.json` at
   render time: that directory is gitignored and no milestone-keyed series exists yet.

8. **Treat the goal→milestone migration as authored work, repository by repository, and sequence
   it after the renderer.** Four of five repositories store every goal as a bare string. Render
   the "no goal" line honestly from day one so an unmigrated repository degrades to a readable
   file rather than an empty one, then run one `/roadmap` pass per repository with an explicit
   instruction naming the goal objects and their `milestone_ids` — `roadmap-agent` is forbidden
   from doing it unprompted and no mechanism can infer membership. Before migrating sf1-engine,
   either change its kernel's `strings(state.primary_goals)` read or accept that its dashboard
   export's `goals` array goes empty.

9. **Put the new bounds in `validate-state.sh` Check 13, not only in the schema.** The schema is
   documentation no script enforces. Every authored string that still renders after the redesign
   needs a Check 13 clause: milestone `progress.note`, `review.request`, `roadmap_annotation`
   (if it survives requirement 5's cut), and the goal/milestone/batch fields already bounded.
   **Territory note**: `validate-state.sh` is the declared sole `file_scope` of a sibling task
   dispatched in this same cycle — see Risks below.

10. **Keep the renderer clock-free.** The byte-identical property survives only because the
    generator reads no clock. "Available now", the blocker ranking, and the completed-milestone
    line must all derive from stored state. If a timestamp is ever wanted, store it at write time
    as `roadmap_previous_batch.recorded_at` already does.

## Decisions

- **The readiness predicate is extended, not rewritten.** `lib/task-readiness-lib.sh` gains one
  `roadmap_ext_blocked` clause; the batch-level verdict is composed in the renderer from
  `task_is_ready()` plus the out-of-batch-predecessor test, exactly as the lint already composes
  it. Rejected: a new roadmap-specific predicate, which would make a third implementation of a
  rule two consumers already share.
- **The pending-decision surface is `.return-meta.json`'s `user_decision`, not a new state
  field.** Decided on measured evidence that the handoff mirror is absent in the one real
  occurrence and that `.decisions.json` records only answered decisions. Rejected: a
  `state.json` task field, which would need a writer, a clearer, and a migration for a fact two
  tracked files already carry.
- **`partial` needs no decision-aware readiness clause.** The blunt status exclusion already
  suppresses the command; the decision fact is used only for blocker ranking. This narrows the
  task's READINESS paragraph from five clauses to four plus a ranking input.
- **The automatic-update seam is `state-write.sh`'s `--regen-todo` block.** It is the one place
  every status-changing path already funnels through, it already has the non-fatal posture and
  the mutex-release ordering this needs, and using it adds no second writer. Rejected: a call
  inside `update-task-status.sh` (misses `reconcile-task-status.sh`, `/review` and `/task`), and
  a hook (adds a surface with no freshness gate).
- **The retained-prose archive path reuses
  `specs/archive/roadmap-retained-prose-YYYYMMDD.md`**, the shape
  `migrate-roadmap-to-milestones.sh` already established, rather than a new convention.
- **The dispatch-order wave list is deleted, and with it the `generate-task-order.sh
  --dispatch-queue` shell-out.** Requirement (5) drops it, and it is one of the three measured
  defects (held and partial tasks in wave 1). Deleting it also makes the post-redesign render
  cheaper than the 1.67 s measured today, which matters for recommendation 5.

## Risks & Mitigations

- **`validate-state.sh` is a concurrent sibling's declared sole `file_scope` this cycle.** The
  territory block names task 878 with `file_scope:
  ["agent-system/extensions/core/scripts/validate-state.sh"]`, research phase, dispatched in this
  same `/orchestrate` cycle. Recommendation 9 edits that exact file. *Mitigation*: the plan must
  either order this task's Check 13 work behind that sibling with an explicit dependency edge
  (`update-task-status.sh --depends-on-add`), or carve the bounds work into its own phase that
  re-reads the file immediately before editing and stages only its own hunks. Batching is the
  default here; a bare exclusion is not the answer.
- **The pile-up moves rather than disappears.** If requirement (2) ships without a merged-ness
  writer, all 15 closed milestones stay at the top of this repository's file indefinitely —
  precisely the accumulation the task exists to end, relocated. *Mitigation*: recommendation 7,
  or an explicit statement in the plan that the operator accepts marking them merged by hand.
- **Four repositories render an empty goal section on day one.** *Mitigation*: render the "no
  goal" line honestly (requirement 1 already demands a milestone under no goal be shown, never
  dropped), and sequence the authored `/roadmap` migration passes after the renderer lands, as
  recommendation 8 sets out. Verify the full sf1-engine render with the operator before rollout,
  as DONE WHEN requires.
- **Migrating sf1-engine's goals silently empties its kernel dashboard export.** `strings()`
  keeps only string entries. *Mitigation*: change that reader first, or accept and record the
  empty array; it is another repository's call and is listed, not done, here.
- **The automatic render adds ~17% to an already-slow seam.** 1.67 s on top of 9.60 s per status
  change. *Mitigation*: deleting the `generate-task-order.sh --dispatch-queue` shell-out should
  recover much of it; measure the post-redesign render and report the figure rather than assuming.
  If it remains material, the render is a candidate for the same mutex-release-first treatment
  `generate-todo.sh` already gets.
- **A mid-dispatch render leaves `specs/ROADMAP.md` modified outside an `/orchestrate` run.** No
  gate refuses and no warning fires (measured), but a hand-run status change now dirties a tracked
  file. *Mitigation*: recommendation 6 — pick a disposition and correct the now-false rationale
  comment in `lib/engine-written-state-paths-lib.sh` either way.
- **The deployed tree is stale for the `core` extension right now.** The dispatch context reports
  it, and every measurement above was taken by reading the source store directly or by running
  the deployed script and cross-checking its source. *Mitigation*: implementation must redeploy
  (`timeout 540 bash .claude/scripts/deploy-headless.sh`) before exercising any deployed copy, and
  must not hand-patch `.claude/**`.

## Context Extension Recommendations

Task type is `meta`; this section is reported as `none`. The three existing roadmap context files
(`formats/roadmap-format.md`, `formats/roadmap-entry-template.md`, `patterns/roadmap-update.md`)
already cover the domain and are themselves in this task's edit scope, so no new context file is
warranted — those three are rewritten rather than supplemented.

## Appendix

**Commands run (no web search):**
- `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh <task_dir> 5 884` → `FRESH`
- `bash .claude/scripts/roadmap-integration.sh --print` in `/home/benjamin/.config/nvim` and in
  `sf1-engine`; two consecutive runs compared with `cmp` (byte-identical)
- `bash .claude/scripts/generate-task-order.sh --dispatch-queue` (wave-1 membership vs. held set)
- `build_ready_set()` sourced and run directly against sf1-engine's `specs/state.json`
  → `READY: 263`, `count=1`
- `jq` passes over all five repositories' `specs/state.json` for goal shape, milestone counts,
  `roadmap_context` sizes, review states, `roadmap_ext_blocked` membership, and the two blocker-
  ranking variants
- `git check-ignore -v` / `git ls-files specs/` in `/home/benjamin/.config/nvim` and `sf1-engine`
- `time` on `roadmap-integration.sh --print` (1.665 s) and `generate-todo.sh` (9.600 s)

**Key source references:**
- `agent-system/extensions/core/scripts/roadmap-integration.sh` — `bsection` (the three arms and
  the `blockers` derivation), `status_token`, `MS_RENDER_JQ`'s render plan
- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` — `build_ready_set()` and its
  single `jq` pass
- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh:161-166, 334-414` —
  the existing second consumer and finding (h)'s batch-scoped composition
- `agent-system/extensions/core/scripts/state-write.sh:80-89, 1234-1252` — the `--regen-todo`
  seam, its mutex ordering and its non-fatal posture
- `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh:43-47` — the
  `specs/ROADMAP.md` rejection and its rationale
- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh:145` — the state-territory
  exclusion that keeps a dirty roadmap from warning
- `agent-system/extensions/core/scripts/validate-state.sh:1249-1415` — Check 13's full clause set
- `agent-system/extensions/core/scripts/migrate-roadmap-to-milestones.sh:110` — the retained-prose
  archive path shape
- `agent-system/extensions/core/agents/roadmap-agent.md:115-160` — the `review` write rule and the
  `milestone_ids` judgment rule
- `/home/benjamin/Projects/Sapience/sf1-engine/sf1-v2/kernel/src/dashboard-export/derive.ts:189`
  and `src/check/shape.ts:44` — the string-only goal read

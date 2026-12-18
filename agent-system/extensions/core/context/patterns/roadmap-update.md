# Roadmap Update Pattern

**Purpose**: The caller contract for `scripts/roadmap-integration.sh` — who invokes which mode,
when, and what each promises. What the rendered file contains lives in
`context/formats/roadmap-format.md` and is **not duplicated here** — read that file first for
*what* is rendered; this file states *who calls which mode, when, and what it promises*.

---

## Responsibility Split

- **Judgment** belongs to `roadmap-agent`, dispatched by `skill-roadmap` for `/roadmap`: which
  milestones exist, their aims and gates, batch membership and order, descriptions, and missing
  dependency edges. It writes those decisions to `specs/state.json` through `state-write.sh` and
  never writes `specs/ROADMAP.md` by hand.
- **Rendering** belongs to `roadmap-integration.sh`: it renders the whole file from state and
  exercises no judgment. `--regenerate` is the one write operation, called by four surfaces (see
  "## Live Callers

The roadmap is re-rendered AUTOMATICALLY wherever `specs/TODO.md` is: `scripts/state-write.sh`'s
`--regen-todo` block, after the mutex release in owned-here mode and inside the outer caller's
bracket in guest mode. That block is the one chokepoint every status-changing path funnels
through -- `update-task-status.sh`'s preflight and postflight writes,
`reconcile-task-status.sh`, `orchestrate-unwind-dispatch.sh` -- so a status change made by ANY
route, not only one inside an `/orchestrate` run, leaves the file current. The render is gated on
the store having adopted the milestone layer at all (a non-empty `roadmap_milestones`), is
non-fatal (a failure is a named warning and the state write still succeeds), and adds no second
writer: its own write is atomic (tempfile + `mv`) and last-writer-wins under concurrency, exactly
as `TODO.md`'s already is.

Three paths regenerate `TODO.md` WITHOUT going through `state-write.sh`, and so do not render the
roadmap: `scripts/orchestrator-postflight.sh`'s Stage 8a, `scripts/orchestrate-cycle-plan.sh`'s
divide verdict, and `scripts/reconcile-task-status.sh`'s own regeneration. Each follows a state
write that did pass through the seam, so the roadmap is current at those points anyway; the
explicit callers below are what land it in history.

`--regenerate` has four explicit callers besides the automatic one, each independent:

1. `scripts/orchestrate-conclusion-roadmap.sh`, the mechanical executor of `/orchestrate`'s
   conclusion-stage roadmap-update step (Step 5 — see `context/contracts/conclusion-stage.md`).
   It fires once per invocation, unconditionally, from Move 4's finalize sequence
   (`skills/skill-orchestrate/SKILL.md`'s Move 4, immediately after the Batch Gate Stage) and
   commits the resolved output path alone. **Arm**: non-interactive — it regenerates on
   `generated`, and on `absent`/`classic`/`stage`/`unknown` degrades loudly with durable
   evidence, naming the migration for a hand-authored file, since this surface has no approver.
2. `roadmap-agent.md`'s own Write Contract, dispatched by `skill-roadmap/SKILL.md` for every
   `/roadmap` invocation. `skill-roadmap/SKILL.md`'s Stage 1 preflight runs before the agent is
   dispatched, so the agent's `--regenerate` call lands on a `generated` or `absent` path.
   **Arm**: interactive — one `AskUserQuestion` offering the migration on a hand-authored file.
   This caller renders after an ENTRY edit, which is not a status change and so does not reach
   the automatic seam at all.
3. `/todo` (`commands/todo.md`, Stage 6.6), which classifies, regenerates, and commits the
   roadmap alone after Stage 6's archival commit and Stage 6.5's metrics sync. **Arm**:
   interactive, the same single-question shape as `/roadmap`.
4. `/review` (`commands/review.md`, Section 6.8), which classifies, regenerates, and commits the
   roadmap alone after Section 5's task creation and Section 6.7's Task Order management;
   `--brief` mode (Section 1.1) exits before reaching it and performs no roadmap write. **Arm**:
   interactive, for the same reason as `/todo`.

**Why callers 1, 3 and 4 are kept even though the render is automatic.** Each pairs its render
with the COMMIT that lands the file, which the automatic render does not do: the seam renders and
leaves the result in the working tree. Removing the render from a caller while keeping its commit
would leave the commit staging a file nothing rendered in that invocation. The render itself is
cheap when the file is already current -- `roadmap-integration.sh` compares content and reports
`left ... unchanged`, and the commit then stages nothing.

Both `/todo` and `/review` are direct-execution command bodies that never delegate to a
subagent, so neither is governed by `context/standards/postflight-tool-restrictions.md`'s base
tables — those tables, and `scripts/lint/lint-postflight-boundary.sh`'s enforcement of them, are
scoped to skills that delegate via the Agent tool.

`--prune` has no live caller.

**Rollout order.** Once a repository's deployed scripts render the whole file, a hand-authored
roadmap stops regenerating at the conclusion stage until the migration has run. Run the
migration in the same sitting as the deploy that introduces the generator.

## The Advisory Batch Lint's Disposition

`scripts/lint/lint-roadmap-batch-proposals.sh` is **retargeted at state**, and that is its
single disposition:

- **Input**: the authored entries in `specs/state.json` — the batches under
  `roadmap_milestones[].batches[]` of every non-closed milestone (read through
  `scripts/lib/roadmap-entries-lib.sh`, which falls back to a flat `roadmap_batches` array in a
  store that carries no `roadmap_milestones` key), plus the bounded roadmap prose fields for its
  path-citation finding. It never opens `specs/ROADMAP.md`: the rendered file holds no authored
  text to check.
- **Call site**: `scripts/orchestrate-conclusion-roadmap.sh`, the `LINT_SCRIPT` invocation, run
  on every preflight verdict — the lint's input is state, so a roadmap file that could not be
  regenerated does not silence it.
- **Contract**: advisory. Its exit code is never affected by findings, and it validates a batch
  that was already authored; it never authors, suggests, ranks or corrects one. Member integrity
  (abandoned, expanded or unresolvable members) is `validate-state.sh` Check 13's finding, not
  this lint's.

Retiring the lint was the alternative. It was rejected on its merits: an under-inclusive batch
is caught at dispatch time by the admission gate regardless, but only the lint reports it when
the batch is authored, and that finding is as meaningful over state entries as it was over
rendered lines.

**Default scope and remedy-bearing class filter.** Findings split into two groups: (a)
territory under-inclusion, (c) `MAX_TASKS` overflow, (f) unresolved path citation, and (i)
milestone-ordering each state an action a reader can take directly from the finding text
(remedy-bearing); (g) zero-ready-member and (h) non-dependency-closed each describe a
structural state the batch is in, with nothing to do about it but wait (diagnostic). The
ruling is at class level, never per instance: a per-instance remedy heuristic would be
unfalsifiable, where a fixed class list is auditable in one read. The grounds are the defect
this scoping exists to fix — a findings wall nobody acted on.

- **Default (no flag)**: emits only remedy-bearing findings ((a)/(c)/(f)/(i)), and only for a
  milestone named in `--touched-milestones`. Omitting `--touched-milestones` entirely means "no
  milestone touched": the default run then emits zero findings — not "every milestone", which
  would silently reproduce the unscoped wall. A finding with no determinable milestone (a
  citation in `primary_goals`, `roadmap_context.*`, or a task's `roadmap_annotation` for a task
  outside every milestone's batches) is never "in the touched set" either, so it is excluded
  from every scoped run regardless.
- **`--touched-milestones <csv>`**: the caller's own touched-milestone set (see "The `changes:`
  and `next milestone:` Outcome Lines" below for how `orchestrate-conclusion-roadmap.sh` derives
  it). An id absent from the store's `roadmap_milestones` is refused loudly, never silently
  matched against nothing.
- **`--full`**: restores the unconditional whole-state, all-classes scan byte-for-byte —
  (g)/(h) included, no milestone filter — exactly the lint's pre-scoping behavior. The diagnostic
  classes (g)/(h) are suppressed by default regardless of scope; only `--full` shows them.
- The `Scan complete.` summary line always names the active `scope=` and `classes=` so a reader
  can never mistake a scoped count for a full one.

## The `changes:` and `next milestone:` Outcome Lines

`orchestrate-conclusion-roadmap.sh` renders two additional lines inside its outcome block, on
every verdict arm alike (including the degrade arms, since both read authored
`roadmap_milestones` entries in `specs/state.json` directly, exactly like the advisory lint
above, never the rendered file):

- **`changes:`** names what this invocation changed: tasks completed, route verdicts that
  re-routed work, and new tasks spawned, each attributed to a milestone where one applies.
  Route verdicts and spawned tasks are read defensively from the multi-task state file (absent
  means an empty array, never a failure) — neither has a durable machine-readable record
  elsewhere in this codebase yet, so this line renders "none recorded this invocation" for
  either ingredient until a producer exists. The backing record is `roadmap_previous_batch`,
  which `orchestrate-conclusion-roadmap.sh` writes via `state-write.sh` whenever this
  invocation's own multi-state `.dispatch_start_ts` is non-empty (the ruled definition of
  "dispatching"), with its own second, separate scoped commit of `specs/state.json` that never
  widens the roadmap-regenerate commit. It is extended with a `milestones` field (the touched
  set) and a per-task `milestone` attribution, alongside the `route_verdicts`/`spawned_tasks`
  arrays. The record backs THIS outcome line only -- the rendered roadmap carries no
  previous-work section, so the record's sole reader is this block.
- **`next milestone:`** resolves `scripts/lib/milestone-maturity-lib.sh`'s
  `milestone_maturity_candidate()` — the roadmap's own "first non-closed milestone in array
  order" predicate, never re-derived a second time — and classifies that milestone's remaining
  members through `scripts/lib/task-readiness-lib.sh`'s `task_is_ready()`/
  `task_readiness_reason()` into a ready list and a blocked list naming each blocked member's
  reason. A terminal or stale-roadmap-member is rendered in neither list (not "remaining"
  work). When every milestone is closed, this line reads `next milestone: none (every milestone
  closed)`.

The touched-milestone set backing both the `changes:` line's attribution and the lint's
`--touched-milestones` call above is derived once, from this invocation's own dispatch roster
joined against the task-to-milestone map (`roadmap_milestones[].batches[].task_ids` inverted —
the same derivation the lint's own finding (i) uses), and reused at both sites rather than
re-derived.

---

## Related

- `context/formats/roadmap-format.md` — the generation contract: section order, field bounds,
  the pruning ledger, the migration. This file is the caller contract only.
- `context/contracts/conclusion-stage.md` — Step 5, the non-interactive caller.
- `scripts/roadmap-integration.sh` — the generator.
- `scripts/lib/milestone-maturity-lib.sh` — the candidate-milestone predicate the suggester, the
  conclusion stage's `next milestone:` line, and the roadmap renderer's own done-ness rule all
  share.
- `scripts/lib/task-readiness-lib.sh` — the readiness predicate the suggester, the advisory
  lint's (g)/(h) findings, and the conclusion stage's `next milestone:` line all share.

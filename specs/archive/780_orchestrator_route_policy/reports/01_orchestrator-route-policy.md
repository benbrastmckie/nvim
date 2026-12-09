# Research Report: Orchestrator next-move policy consumes stored route verdicts

**Task Type**: meta
**Dependencies**: route_verdict_contract (write-side infra, complete)
**Sources/Inputs**: Codebase read (orchestrate-cycle-plan.sh, orchestrate-cycle-postflight.sh,
orchestrate-triage-classify.sh, orchestrate-build-dispatch.sh, skill-base.sh,
update-task-status.sh, context/contracts/route-verdict.md, context/schemas/state-schema.json,
docs/architecture/orchestrate-state-machine.md, commands/orchestrate.md)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The write side of the route-verdict contract is already fully built and live: `skill-base.sh`
  (research/plan/needs_research postflight arms) already reads `next` off a dispatch's
  `.return-meta.json` and forwards `--route-verdict`/`--dispatch-seq` to `update-task-status.sh`,
  which overwrites `route_verdict` and appends-and-trims `route_verdict_history` on the
  `specs/state.json` task entry. No agent emits `next` yet (778/779's scope), but the persistence
  pipe is proven end-to-end.
- `orchestrate-cycle-plan.sh` — the file this task's GOAL names as the policy's home — has **zero**
  references to `route_verdict` today (grep-confirmed). The entire missing piece is the read/act
  side: nothing in the decision pass consults a task's already-persisted verdict to influence
  this cycle's dispatch; routing is purely status-derived via `orchestrate-triage-classify.sh`.
- The codebase already has an exact structural precedent for the kind of override this task
  needs: a "post-triage override" block (`orchestrate-cycle-plan.sh` lines ~2039-2062) that
  mutates `triage_group[$t]` after the classifier runs, for an unrelated reason (withholding
  implement readmission during an outstanding blocker-research obligation). The new named policy
  function should be a sibling of that block, not a replacement for the classifier.
- Two concrete execution gaps block `implement_direct` specifically: (1) the existing
  "no plan artifact" admission refusal (line ~2367) only fires for forced dispatches, so it will
  not block an `implement_direct`-routed candidate — no change needed there — but (2)
  `orchestrate-build-dispatch.sh` resolves `plan_path` unconditionally from `plans/*.md` for
  `phase=implement` (line ~343) with **no branch** for composing a no-plan, research-report-as-spec
  dispatch. This is new code, not a toggle on existing code.
- `depth_budget`/`effort_budget` do not exist anywhere in this codebase (only cited in
  `route-verdict.md` as SF-1 kernel field names). They must be introduced from scratch as new,
  documented-optional `specs/state.json` task-entry fields if the policy is to validate against
  them literally; the nearest existing precedent (`cycle_counts`/`batch_cycle_budget`) is a
  per-RUN shared pool on the ephemeral multi-task state file, not a durable per-task field, and is
  not a drop-in substitute.
- A "refused" `route_verdict_history` disposition has **no write path today** —
  `update-task-status.sh`'s own comment states disposition is hardcoded `"accepted"` because "a
  refused disposition is never reachable here." This task must add that write path; the obvious
  precedent is `orchestrate-cycle-plan.sh`'s own existing direct `state-write.sh` call (the IDH
  restore filter, line ~3424), which already shows this script performing its own state.json
  writes outside the preflight/postflight chokepoints.
- `commands/orchestrate.md` confirms the single-task engine has already been folded into the
  same multi-task decision pass ("The former single-task engine's own CHECKPOINT 1 ... no
  checkpoint sequence of its own any more") — so one policy function in
  `orchestrate-cycle-plan.sh` genuinely covers both single- and batch-task invocations, matching
  the GOAL's "One named policy function" framing literally.

## Context & Scope

This is the fourth task in the orchestration route-policy series and the first to consume what
`route_verdict_contract` (task-predecessor, complete) built. Two siblings are concurrently
researching adjacent territory this same cycle and must not be touched here:

- Research-agent verdict *emission* (`agents/*-research-agent.md`,
  `context/contracts/research-route-rubric.md`) — out of scope, a declared sibling's file_scope.
- Plan-tier/plan-verdict *emission* (`agents/planner-agent.md`, `agents/reviser-agent.md`,
  `context/formats/plan-format.md`, `rules/plan-format-enforcement.md`, `scripts/validate-artifact.sh`)
  — out of scope, a declared sibling's file_scope.

This task's own scope is therefore squarely the **orchestrator's own consumption** of a verdict
once persisted: `orchestrate-cycle-plan.sh`'s decision pass (the named policy function itself),
the admission changes `implement_direct` requires, the dispatch-composition change
`orchestrate-build-dispatch.sh` needs for a no-plan implement dispatch, the refusal-write path,
and the `docs/architecture/orchestrate-state-machine.md` narrative describing all of it. None of
the files above collide with either sibling's declared scope.

A third sibling (roadmap-conclusion work) touches `__WHOLE_TREE__` for its own `implement` phase
this same cycle; per the territory contract, that is a whole-tree CLAIM for admission-serialization
purposes only, not evidence that any specific file this task would touch is contested.

**Recorded Starting Position caveat honored**: the task record's description was written under a
day before this dispatch and asserts facts about current code (e.g. "postflight reads `next`...
and persists it") that this report re-derived directly from source rather than trusting — see the
Findings below for exactly which description claims checked out as already-true versus still
needing new code.

## Findings

### Already built (task 777's write side) — re-verified by direct read, not assumed

- `context/contracts/route-verdict.md` defines the two closed sets (5 research-round, 6
  plan-round), the verdict payload shape (`verdict`/`rationale`/`evidence`/`condition`), the
  `hold_until` condition vocabulary (5 kinds), the SF-1 mapping table, and the
  route-verdict-history bound (append, trim to last 10).
- `scripts/lib/route-verdict-vocabulary.sh` is the sole executable anchor for both sets and the
  wrong-set predicate.
- `update-task-status.sh` accepts `--route-verdict=<json-object>` (postflight-only,
  `target_status` restricted to `research`/`plan`/`needs_research`) plus a companion
  `--dispatch-seq=<int>` (required together); it overwrites `route_verdict` and
  appends-and-trims `route_verdict_history` with a hardcoded `disposition: "accepted"`.
- `skill-base.sh`'s `researched|planned|implemented` postflight arm (~line 1124) and its
  `needs_research` arm (~line 1180) both already read `.return-meta.json`'s `next` key and
  `dispatch_seq`, and forward `--route-verdict`/`--dispatch-seq` into the
  `update-task-status.sh postflight` call that already runs at that site. **No new write-on-receipt
  code is needed for a research or plan round that proposes a verdict** — that pipe already
  exists and already fires on every research/plan postflight where `.return-meta.json` carries
  `next`.
- `context/schemas/state-schema.json` already declares `route_verdict` and
  `route_verdict_history` on the task-entry schema (documented-optional).

Net: the GOAL line "`orchestrate-cycle-postflight.sh` reads `next` from `.return-meta.json` and
persists it through the route_verdict_contract write path" is **already true today**, not new
work this task must build. The task's real, remaining work is entirely on the *read* side.

### The missing read/act side — exact integration point

`orchestrate-cycle-plan.sh`'s decision pass currently computes `triage_group[$t]` purely from
`orchestrate-triage-classify.sh`'s status-derived table (`not_started`/`researching` →
`research`; `researched`/`planning` → `plan`; `planned`/`implementing`/`partial` → `implement`;
etc. — see that script's own header table, lines 80-115). A stored `route_verdict` on the task's
`specs/state.json` entry is never read anywhere in `orchestrate-cycle-plan.sh` (confirmed by
grep: zero hits for `route_verdict` in that file).

The codebase already contains the right *shape* of fix as a working precedent, immediately after
the triage-classify call (`orchestrate-cycle-plan.sh` lines 2039-2062): a "Post-triage override"
block that loops `eligible_tasks`, checks an orthogonal per-task condition
(`aux_pending[$t].kind == "blocker-research"`), and overrides `triage_group[$t]` in place when it
fires, with a reason string explaining why. The new named policy function (suggested name:
`route_verdict_policy_apply` or `apply_route_verdict_policy`, called once per eligible task in
this same seam, after classification and before the Phase 3 force-phase consumption step) should
follow this exact pattern:

1. Read `route_verdict.verdict` for task `$t` off `specs/state.json` (a single `mt_get`/direct
   `jq` read against the already-loaded `$all` array this script's callees already slurp — no new
   read-site plumbing needed, `task-lookup-lib.sh` already provides this kind of access).
2. If no `route_verdict` is present, or it was already acted on in a prior cycle (needs a
   "consumed" marker — see Risks below for the re-dispatch-loop hazard this raises), leave
   `triage_group[$t]` exactly as the classifier set it — this is the "no verdict written, every
   suite passes unchanged" DONE-WHEN guarantee.
3. Otherwise, map the verdict onto an override, validate it against admission/budget, and either
   apply the override (recording `disposition: "accepted"`, already covered — the *overridden
   triage_group assignment itself* is the "acceptance") or refuse it (recording
   `disposition: "refused"` plus the refusing gate's name — **new write path, see below**) and
   fall back to whatever `triage_group[$t]` already was (the "default linear move").

Verdict → override table (research-round and plan-round values; `divide`/`probe`/`hold_until`
share one refusal path since none of their target machinery — `divide_probe_hold_moves` — exists
yet):

| Verdict | Override | New code required |
|---|---|---|
| `implement_direct` | force `triage_group[$t] = "implement"` regardless of status, **and** signal the dispatch composer to use the research report as spec with no plan artifact | Yes — `orchestrate-build-dispatch.sh` composition branch (below) |
| `needs_more_research` | force `triage_group[$t] = "research"` (even from `researched`/`planning`), gated by a per-task research-round budget | Yes — budget field + counting logic (below) |
| `light_plan` / `phased_plan` | leave `triage_group[$t] = "plan"` (already correct for a `researched` status); thread the tier onto the composed dispatch for the planner to read | Partial — tier must be threaded into the dispatch file by `orchestrate-build-dispatch.sh`, a core-infra file not claimed by the planner-tier sibling |
| `revise` | leave `triage_group[$t] = "plan"`; `resolve_agent()`'s existing plan-arm already auto-selects reviser-agent over planner-agent whenever `plans/*.md` already exists (Phase 5 comment, line ~2517-2519) — this verdict mostly *confirms* existing behavior rather than requiring new routing | Minimal — verify, do not assume, that every `revise`-bearing task actually already has a plan file by the time this fires |
| `probe` / `divide` / `hold_until` | refused BY NAME (target machinery does not exist); fall back to the default linear move | Yes — refusal write path (below) |

### Admission for `implement_direct` — narrower gap than the description implies

The existing "no plan artifact; run --plan first" refusal (`orchestrate-cycle-plan.sh`
line ~2367-2372) is gated on `[ "$g" = "implement" ] && [ "${forced_this_cycle[$t]:-false}" = "true" ]`
— it fires **only** for an explicit `--implement` forcing flag, never for the ordinary
status/verdict-derived `implement` route. An `implement_direct`-routed candidate reaching
`triage_group[$t] = "implement"` through the new policy override therefore sails straight past
this gate with **no code change needed there**. The GOAL's phrase "Implement admission becomes a
plan OR an accepted `implement_direct` verdict" is accurate as an *intent* statement but should
not be read as implying this specific gate needs editing — it does not; the gate is already
scoped narrowly enough.

What *does* need new code: `orchestrate-build-dispatch.sh` resolves `plan_path` unconditionally
for `phase="implement"` (`plan_path=$(ls -1 "${TASK_DIR}/plans/"*.md ... )`, line ~343) with no
fallback. An `implement_direct` dispatch with no `plans/` directory needs a new branch that
resolves the latest `reports/*.md` instead and composes the dispatch so
`general-implementation-agent` receives it as the spec — a genuinely new composition path, not a
toggle on an existing one. `resolve_agent()`'s `implement` arm (unlisted in the function-name
grep but structurally parallel to the `plan` arm's existing plan-vs-revise branch) likely needs
no change — `general-implementation-agent` is already the implement-phase agent for `task_type:
meta`/`general`/`markdown` regardless of spec source.

Secondary consumer check: `update-task-status.sh`'s `--phase-check` backstop
(`resolve_plan_file_for_phase_check`) already degrades gracefully to "no plan file resolved —
inconclusive, passing through" when no plan exists (line ~1072) — this is **not** a blocker for
`implement_direct`; it was already built to tolerate a plan-less implement completion.

### Budget/depth validation — no existing mechanism to wire into

Grep across the entire `agent-system/extensions/core` tree found `depth_budget`/`effort_budget`
nowhere except `context/contracts/route-verdict.md`'s own citation of SF-1 kernel's
`OPTIONAL_TASK_FIELDS` (an external repository's task-model field names, read there for
cross-harness compatibility reasoning, not as an existing mechanism in *this* codebase). This
task's GOAL text ("Every proposal is validated against depth budget, effort budget and
admission") therefore requires introducing the concept fresh, as new documented-optional
`specs/state.json` task-entry fields — there is no existing switch to flip.

The closest existing *mechanism* is `cycle_counts[$t]`/`batch_cycle_budget` inside
`orchestrate-cycle-plan.sh`'s own per-run multi-task state file (`mt`): a SHARED pool across the
whole batch for one `/orchestrate` invocation, reset every run. It is structurally the wrong
shape for "a per-task effort budget" spanning potentially many separate `/orchestrate`
invocations across days (a `needs_more_research` loop could legitimately span several runs) —
reusing it directly would silently reset the budget on every fresh invocation, defeating the
purpose. A durable counter needs to live on the `specs/state.json` task entry itself (e.g. a
`research_rounds_used` integer, incremented each time the policy accepts `needs_more_research`,
compared against a fixed constant or an optional `effort_budget` field) — mirroring the naming
SF-1's `OPTIONAL_TASK_FIELDS` already uses (`effort_budget`, `depth_budget`) is the natural choice
given this series' binding SF-1 compatibility ground, and costs nothing extra since those names
are not already in use for anything else in this codebase.

### Refusal disposition — no write path exists

`update-task-status.sh`'s own route-verdict write-back comment states plainly: disposition is
"the CONSTANT 'accepted' ... a 'refused' disposition is never reachable here." This is correct as
of task 777 — refusal was always out of scope for that task's write-on-receipt call site, by
design (accept-on-receipt is a structurally different event from "the orchestrator later declines
to act on an already-accepted verdict"). This task must add a **second** writer: either (a) a new
`update-task-status.sh` flag (`--route-verdict-refuse=<json>` carrying `gate` name and `verdict`),
reusable from a non-dispatch context, or (b) a direct `state-write.sh` call from
`orchestrate-cycle-plan.sh` itself, following the exact precedent already in that same file at
the IDH (identical-dispatch-halt) restore filter (`state-write.sh` call, line ~3424) — this file
already performs its own direct `specs/state.json` writes outside the preflight/postflight
chokepoints, so option (b) has a working precedent to copy rather than invent.

### `--fast` and the `needs_research` fork — what actually needs deciding

`docs/architecture/orchestrate-state-machine.md` already documents the current `--fast` behavior
in full ("The `needs_research` Fork (the `--fast` Escape Hatch)" section): `--fast` changes ONLY
`not_started` routing (plan-first instead of research-first for that one status), and the
planner's own `needs_research` return is the existing escape hatch back to research when a
plan-first task's description does not suffice. `orchestrate-triage-classify.sh`'s header
explicitly flags this exact row ("`--fast` changes ONLY the `not_started` routing ... preserving
the pre-research-first behavior as `--fast`'s escape hatch") as one of **four sites that must
change together** if the row's semantics ever change.

Once a research round can propose `implement_direct` (778's scope) and the orchestrator can act
on it (this task), `--fast`'s plan-first shortcut becomes largely redundant for the case it exists
to serve: a self-contained-spec task no longer needs a flag to *skip* research — it can go
*through* a (cheap) research round that immediately proposes `implement_direct`, reaching the same
place (no plan artifact) via the verdict path instead of a flag-forced status-table row. This
task's description explicitly defers the actual removal decision ("Decide and document whether
`--fast` survives as an alias that only lowers reasoning effort or is removed") rather than
mandating one outcome — the research finding here is that **removal is defensible once
`implement_direct` is live**, but cannot land in the same change as this task's own work, because
778 (verdict emission) has not shipped yet; `--fast` must keep its current behavior until a
research agent can actually emit `implement_direct`, or removing it strands every un-researched
task with no fast path at all for a transitional period. Recommendation: keep `--fast` unchanged
in this task, document the planned deprecation path in
`docs/architecture/orchestrate-state-machine.md`, and file the actual removal as a follow-up gated
on 778 shipping.

### Fixture/DONE-WHEN mapping

The description's four required end-to-end fixtures map onto existing test infrastructure
patterns in `scripts/tests/test-orchestrate-cycle-plan.sh` (which already uses a `Group N` /
`Case X` naming convention for scenario fixtures, confirmed by in-file comments referencing
"Group 13", "Group 27 Case F"):

- (a) research twice then plan — exercises `needs_more_research` within budget, then the
  no-verdict/exhausted-budget fallback to the ordinary `researched → plan` row.
- (b) research → `implement_direct` → completed with no plan artifact — exercises the full new
  path end to end: policy override, `orchestrate-build-dispatch.sh`'s new no-plan composition
  branch, and `update-task-status.sh`'s existing phase-check graceful degradation.
- (c) `light_plan` → implement — exercises the (mostly already-correct) plan-tier pass-through
  plus whatever minimal tier-threading this task adds to the composed dispatch.
- (d) a refused proposal falling back to the linear move — exercises the new refusal write path
  (`probe`/`divide`/`hold_until` are the only refusable verdicts today) and confirms
  `route_verdict_history` carries the refusing gate's name.

## Decisions

- **Scope the new policy function as a post-triage override, not a classifier replacement.**
  `orchestrate-triage-classify.sh`'s status-derived table stays the fallback/no-verdict path
  verbatim (satisfying "with no verdict written, every orchestration suite passes unchanged");
  the new function only overrides `triage_group[$t]` after that table runs, mirroring the existing
  blocker-research override block's placement and shape.
- **Do not touch the forced-implement "no plan artifact" gate.** It is already scoped to
  `forced_this_cycle` only and does not need to change for `implement_direct` to work; editing it
  would be scope creep against a gate that already does the right thing for the case it governs.
- **New durable per-task budget fields are required** (no existing mechanism substitutes); name
  them `effort_budget`/`depth_budget` (optional) plus a `research_rounds_used` counter on the
  `specs/state.json` task entry, matching SF-1's own `OPTIONAL_TASK_FIELDS` naming for the binding
  cross-harness compatibility ground this series already committed to.
- **Refusal disposition needs a new, second writer**, separate from the existing accept-on-receipt
  path in `update-task-status.sh`; the direct `state-write.sh` precedent already in
  `orchestrate-cycle-plan.sh` (IDH restore filter) is the model to follow rather than inventing a
  new call shape.
- **`--fast` removal is deferred, not decided here.** Document the planned deprecation path but
  keep current behavior unchanged in this task; the actual removal is gated on 778 (verdict
  emission) shipping, since removing the escape hatch before any agent can emit
  `implement_direct` would strand un-researched tasks.

## Recommendations

- Implement the policy function as a single, named bash function in `orchestrate-cycle-plan.sh`
  (e.g. `apply_route_verdict_policy`), invoked once per eligible task immediately after the
  existing post-triage blocker-research override block (~line 2062), before Phase 3's
  force-phase consumption — so an explicit forcing flag still structurally bypasses it exactly as
  it already bypasses the blocker-research override, with no separate carve-out needed.
- For `implement_direct`, add the research-report fallback branch to
  `orchestrate-build-dispatch.sh`'s `plan_path`/implement composition (~line 342-343): when
  `plan_path` is empty and the policy function flagged this dispatch as verdict-driven
  no-plan-implement, resolve the latest `reports/*.md` and compose the dispatch body so the spec
  section points at it instead of a plan.
- Add `effort_budget`/`depth_budget` (optional, SF-1-compatible names) and a
  `research_rounds_used` counter to `context/schemas/state-schema.json` and
  `context/reference/state-management-schema.md`'s Route Verdict Field section, with a sane
  default budget (e.g. 3 research rounds) when the optional field is absent — never an unbounded
  loop by default.
- Add the refusal write (new `update-task-status.sh` flag or a direct `state-write.sh` call from
  `orchestrate-cycle-plan.sh`) appending a `disposition: "refused"` entry naming the refusing gate
  (e.g. `"orchestrator_route_policy: probe unsupported pending divide_probe_hold_moves"`) to
  `route_verdict_history`, trimmed to the same last-10 bound the accept path already uses.
- Extend `docs/architecture/orchestrate-state-machine.md` with a new section describing the
  policy function, its verdict→override table, the budget fields, the refusal path, and the
  `--fast` deprecation-pending-778 note — placed as a sibling section to the existing "The
  `needs_research` Fork" section, which it supersedes in spirit but does not yet replace (per the
  no-record-versioning rule, state this as the current design, not as a diff against the prior
  section).
- Scope the plan phase of this task to size at minimum two phases: (1) the policy function +
  admission/budget/refusal plumbing, (2) the `orchestrate-build-dispatch.sh` composition branch +
  state-machine doc update + the four DONE-WHEN fixtures — these touch disjoint files and could
  run as two waves if a phased plan verdict is chosen for this task itself.

## Risks & Mitigations

- **Re-dispatch loop risk**: if the policy function re-reads the same `route_verdict` every
  cycle with no "already acted on" marker, a single accepted verdict could re-trigger its
  override indefinitely (e.g. repeatedly forcing `research` after the task has already moved on).
  Mitigation: the override must consult `route_verdict_history`'s most recent entry's
  `dispatch_seq` against the task's current `dispatch_seq` (or an explicit "consumed" flag written
  alongside the override) so a verdict is acted on exactly once.
- **Budget field absence on legacy tasks**: every existing `specs/state.json` task entry lacks
  `effort_budget`/`depth_budget`/`research_rounds_used` today. The policy function must treat
  their absence as "use the default budget", never as "budget is zero/exhausted" — an inverted
  default would silently block every pre-existing task's first verdict-driven research round.
- **`divide`'s dual-set membership**: `divide` is valid in both the research-round and plan-round
  sets with the *same* refusal disposition (pending `divide_probe_hold_moves`) — the refusal write
  must record which round produced it (already captured by the existing `phase` field on a
  `route_verdict_history` entry), so a later audit can distinguish a research-round divide refusal
  from a plan-round one.
- **Composing a no-plan implement dispatch changes a downstream assumption**: any later code that
  assumes `plans/*.md` always exists for a `completed`/`implementing` task (none found in this
  research pass beyond the already-tolerant `--phase-check` backstop) must be re-checked during
  implementation, not assumed clear from this research alone — the grep performed here was
  targeted, not exhaustive over every possible plan-path consumer in the tree.

## Context Extension Recommendations

- **Topic**: per-task durable budget fields (`effort_budget`/`depth_budget`).
- **Gap**: `context/reference/state-management-schema.md` documents `route_verdict`/
  `route_verdict_history` (from task 777) but has no section yet for a durable per-task budget
  counter, which this task must introduce.
- **Recommendation**: add a "Route Verdict Budget Fields" subsection alongside the existing
  "Route Verdict Field" section in that same reference file when this task's plan lands the new
  fields, rather than scattering the definition only into the schema file's inline `description`
  strings.

## Appendix

- Search queries used: `grep -rn 'route_verdict\|needs_research\|--fast\|implement_direct\|depth_budget\|effort_budget'` across
  `agent-system/extensions/core/scripts/*.sh` and `context/contracts/route-verdict.md`;
  function-name scan of `orchestrate-cycle-plan.sh` (`grep -n '^[a-zA-Z_]*()\s*{'`);
  `jq`/`python3` lookups against `specs/state.json` and `specs/TODO.md` for task 780's own
  description text.
- Key files read: `context/contracts/route-verdict.md` (full), `scripts/skill-base.sh`
  (lines ~1090-1300), `scripts/update-task-status.sh` (route-verdict flag parsing and write
  sites), `scripts/orchestrate-cycle-plan.sh` (triage/override/admission/dispatch-hash sections),
  `scripts/orchestrate-triage-classify.sh` (header table), `scripts/orchestrate-build-dispatch.sh`
  (plan_path/implement composition), `docs/architecture/orchestrate-state-machine.md` (`--fast`/
  `needs_research` sections), `commands/orchestrate.md` (single-task engine retirement
  confirmation), `context/schemas/state-schema.json` (route_verdict schema entries).

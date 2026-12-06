# Research Report: Task #779

**Task**: 779 - Tiered plans sized to the research verdict, ending in a plan verdict
**Started**: 2026-12-06T18:47:00Z
**Completed**: 2026-12-06T19:40:00Z
**Effort**: Research only (~1 hour)
**Dependencies**: 777 (route-verdict contract; completed, verdict vocabulary and the `next`
schema already live) — sibling 778 (research-side verdict emission) is concurrent, same cycle,
no file overlap with this task's declared scope
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/context/contracts/route-verdict.md`,
  `scripts/lib/route-verdict-vocabulary.sh`, `scripts/update-task-status.sh`,
  `scripts/validate-return-meta.sh`, `scripts/validate-handoff.sh`, `scripts/validate-artifact.sh`,
  `agents/planner-agent.md`, `agents/reviser-agent.md`, `context/formats/plan-format.md`,
  `rules/plan-format-enforcement.md`, `scripts/tests/test-validate-return-meta.sh`,
  `context/formats/return-metadata-file.md`
- No external/web research performed — this is a purely internal orchestration-mechanics task
  with no external API, library, or spec dependency
**Artifacts**:
- This report: `specs/779_planner_tiers_and_plan_verdict/reports/01_planner-tiers-plan-verdict.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The route-verdict surface this task builds on top of (two closed value sets, the `next`
  payload shape, `scripts/lib/route-verdict-vocabulary.sh`, validator checks in
  `validate-return-meta.sh`/`validate-handoff.sh`, and `specs/state.json`'s persisted
  `route_verdict`/`route_verdict_history` fields) is already fully built and shipped — but no
  agent anywhere emits `next` yet. This task is the first to wire a producer (`planner-agent`,
  `reviser-agent`) on the plan side.
- `validate-artifact.sh` is markdown-content-only: it never reads `specs/state.json`. The
  planner's "read the task's stored research verdict" step must therefore be a direct
  `jq`/Bash read of `specs/state.json`'s `.route_verdict` field for the task number, done inside
  `planner-agent.md`'s own prompt — not a new dispatch-builder-injected section, because
  `scripts/orchestrate-build-dispatch.sh` is **not** in this task's declared `file_scope`.
- **A real, previously-undocumented validator gap was found**: `validate-return-meta.sh`'s Check
  7 (the `next` wrong-set check) infers the dispatch's phase from
  `metadata.delegation_path[1]`, but `reviser-agent.md`'s own documented `delegation_path` is
  literally `["orchestrator", "revise", "reviser-agent"]` on *both* its call paths (plan-revision
  and description-update). `"revise"` is neither `"research"` nor `"plan"`, so the moment
  `reviser-agent` emits a `next` plan-round verdict, Check 7 hard-fails it with "neither
  'research' nor 'plan'" — this would make `reviser-agent`'s half of this task's own DONE WHEN
  bar ("planner and reviser return contracts require `next`") mechanically unsatisfiable without
  touching a file outside the declared `file_scope`. `validate-handoff.sh`'s parallel check does
  **not** have this problem (it reads the handoff's own `.phase` field, not `delegation_path`).
  `scripts/update-task-status.sh`'s `route_verdict`/`route_verdict_history` state.json write path
  also does **not** have this problem (it derives phase from the postflight `target_status`
  argument, which `scripts/command-gate-out.sh` already maps `"revise"` -> `"plan"`). See
  Findings and Decisions below for the recommended one-line fix and the resulting file_scope
  question.
- `validate-artifact.sh`'s plan checks are driven entirely by two flat arrays
  (`PLAN_METADATA`, `PLAN_SECTIONS`) and a whole-document `grep -qF` existence test — there is no
  existing notion of a plan *tier* anywhere in the validator, and no byte-size check anywhere in
  the codebase to model a light-plan size gate on. Both are net-new mechanisms for this task.
- A pre-existing, unrelated "Verification Tier" vocabulary (`prose`/`local`/`interface`/`full`,
  a **per-phase** in-phase-strictness label) already occupies the word "Tier" in
  `plan-format.md`. The new plan-level light/phased tier must use a visibly distinct field name
  (recommend `**Plan Tier**:`) to avoid a human-readability collision, even though the two field
  names do not collide at the mechanical `grep -qF` level.
- The "no baseline measurement, implementer measures at HEAD" requirement is largely already
  served by an existing, general-purpose mechanism (`**Scope Hypothesis**:`, "Counts-are-
  hypotheses obligation") rather than needing a new one — recommend stating the light-tier rule
  as a *clarification* of that existing obligation, not a parallel mechanism.

## Context & Scope

This task is the plan-side half of the orchestration route-verdict series. Task 777 (completed,
dependency) defined the two closed route-verdict sets, the `next` payload shape, the
`hold_until` condition vocabulary, and validator + state.json plumbing — but deliberately wired
no producer. Task 778 (concurrent sibling, no file overlap with this task) wires the
research-side producer (`general-research-agent` and friends emitting `needs_more_research |
implement_direct | light_plan | phased_plan | divide`). This task's job is narrower than the full
task description's framing might suggest at first read: it is **emission + tiering**, not
**action**. Nothing in `context/contracts/route-verdict.md` or in this task's own declared
`file_scope` asks for an orchestrator script to branch on the verdict — that is explicitly
deferred ("no orchestrator script acts on one yet") to a later series member
(`orchestrator_route_policy`, not yet researched). This report therefore does not propose changes
to `scripts/orchestrate-cycle-plan.sh`, `scripts/orchestrate-build-dispatch.sh`, or
`scripts/orchestrate-triage-classify.sh` — none of the three are in this task's `file_scope`, and
the route-verdict contract's own framing confirms that omission is intentional, not an oversight
to flag.

The task's declared `file_scope` (from `specs/state.json`'s task 779 entry) is exactly five
files: `agents/planner-agent.md`, `agents/reviser-agent.md`, `context/formats/plan-format.md`,
`rules/plan-format-enforcement.md`, `scripts/validate-artifact.sh`. This report's
recommendations are organized around that boundary, and the one place a recommendation requires
stepping outside it (`validate-return-meta.sh`) is called out explicitly as a scope decision for
the planner, not silently assumed.

## Findings

### Codebase Patterns

**The route-verdict surface is fully built, zero producers.** `context/contracts/route-verdict.md`
defines the two closed sets (5 research-round values, 6 plan-round values —
`research | probe | revise | divide | hold_until | implement`, matching this task's description
verbatim), the `{verdict, rationale, evidence[], condition?}` payload shape, the five-kind
`hold_until` condition vocabulary, and a verdict-history bound (last 10 entries, append-and-trim).
`scripts/lib/route-verdict-vocabulary.sh` is the single sourced executable anchor for both sets
and the wrong-set predicate (`is_route_verdict_value_for_phase`) plus a shape validator for
`hold_until` conditions (`route_verdict_hold_condition_shape_ok`). `validate-return-meta.sh`
Check 7 and `validate-handoff.sh` Check 3c both already shape-validate an optional `next` key
against this vocabulary. `scripts/update-task-status.sh`'s `--route-verdict`/`--dispatch-seq`
flags already write `route_verdict` (overwrite) and `route_verdict_history` (append + trim to 10)
onto a task's `specs/state.json` entry, gated to `operation=postflight` and
`target_status in {research, plan, needs_research}`. **None of this is reachable today**: no
agent's prompt instructs it to populate `next`, so the entire mechanism is inert infrastructure
until a producer exists. This task is that producer, for the plan side.

**`validate-artifact.sh` never reads `specs/state.json` or any JSON file — it is pure markdown
text analysis** against two flat arrays per artifact type (`PLAN_METADATA` for metadata-field
existence, `PLAN_SECTIONS` for required `##`-heading existence) plus a separate per-phase-block
loop for per-phase fields (`**Verification Tier**:`, `**Files to modify**:`). There is no
existing branch point for "which required-section list applies" — introducing plan tiers means
adding exactly that branch point, keyed off a new markdown-visible field (see Recommendations).

**How the planner reads "the task's stored research verdict."** `planner-agent.md`'s Stage 1
delegation-context fields are rendered prose/paths in the dispatch file
(`research_path`, `prior_plan_path`, etc.) — the agent never currently runs a raw `jq` query
against `specs/state.json` for task-entry fields; those are supplied by the dispatch builder.
`scripts/orchestrate-build-dispatch.sh` is **not** in this task's `file_scope`, and grepping it
confirms it has no existing `route_verdict`-surfacing section (unlike, e.g., the
"## Recorded Starting Position" block it already composes for every dispatch). Given the
file_scope boundary, the correct mechanism **within scope** is for `planner-agent.md` itself to
read `specs/state.json`'s `.active_projects[] | select(.project_number==N) | .route_verdict`
directly via Bash/jq during its own Stage 1/1.5 — the task number and task_dir are already
ordinary delegation-context fields every agent receives, and reading `specs/state.json` directly
from an agent prompt is not a novel pattern in this codebase (planner-agent.md already does the
equivalent for `ROADMAP.md`'s underlying data in its roadmap-aware phase). The route-verdict
contract's own prose supports this reading: it states the verdict "lands on `specs/state.json`'s
task entry as `route_verdict`/`route_verdict_history`" as the durable record, precisely so a
later consumer (this task's planner) can read it back without depending on the transient
`.return-meta.json` from the research round, which is overwritten dispatch-to-dispatch and not
guaranteed to still exist by the time the plan round runs.

**The delegation_path/phase mismatch for `reviser-agent` (validator gap).**
`validate-return-meta.sh` Check 7 derives the dispatch's own phase as
`jq -r '.metadata.delegation_path[1] // ""'` and accepts `next` only when that value is exactly
`"research"` or `"plan"` (`validate-return-meta.sh:409-417`). `reviser-agent.md` documents its
own `delegation_path` as `["orchestrator", "revise", "reviser-agent"]` in **three** places
(Stage 0's early-metadata instruction, and both Stage 6 JSON examples — plan revision and
description update), consistently, because `"revise"` is the load-bearing operation/phase label
`scripts/command-gate-in.sh`, `scripts/command-gate-out.sh`, `scripts/skill-base.sh`, and
`skills/skill-reviser/SKILL.md` all key off (e.g. `command-gate-out.sh`'s own
`"revise" -> "plan"` *target_status* mapping, and `command-gate-in.sh`'s terminal-status-guard
exemption keyed specifically on `operation == "revise"`). Changing that literal value anywhere in
`reviser-agent.md` would risk desynchronizing it from `skill-reviser/SKILL.md`'s identical,
independently-documented `delegation_path` (not in this task's `file_scope`) and from the
gate-in/gate-out scripts that key off the string `"revise"` as an *operation*, not as this one
field — a materially riskier change than fixing the one validator check that actually has the
narrow signal wrong. Two other consumers of a "what phase is this" signal were checked and found
**not** to have the same bug: `validate-handoff.sh` Check 3c reads the handoff's own top-level
`.phase` field directly (not `delegation_path`), and that field is set correctly to `"plan"` on
the one orchestrator-mode call path that matters (`orchestrate-cycle-plan.sh`'s artifact-based
admission resolving an existing `plans/*.md` to `reviser-agent` under a `dispatch[]` `plan`-phase
row). `update-task-status.sh`'s `route_verdict`/`route_verdict_history` write path derives phase
from the postflight `target_status` CLI argument (`research`/`plan`/`needs_research`), which
`command-gate-out.sh` already maps `/revise` completions onto `"plan"` — also correct, no fix
needed there. The one real gap is `validate-return-meta.sh` Check 7 alone, and it is outside this
task's declared `file_scope`. See Decisions below.

**Naming-collision risk between "plan tier" and the existing "Verification Tier."**
`plan-format.md`'s `## Verification Tiers` section already defines a **per-phase**,
named-not-numeric vocabulary (`prose < local < interface < full`) governing in-phase
verification strictness — an orthogonal concept to the plan-level light/phased tier this task
introduces. The existing field is spelled `**Verification Tier**:` (never bare `**Tier**:`), so a
new plan-level field spelled `**Tier**:` would not collide at `validate-artifact.sh`'s literal
`grep -qF "**Tier**:"` match level (the substring `**Tier**:` does not occur inside
`**Verification Tier**:`, because the two asterisks immediately precede `Verification`, not
`Tier`). The risk is purely human-readability: two same-named "Tier" concepts at different grains
in one document is a standing source of confusion for every future planner-agent prompt-writer
and plan author. Recommend a visibly distinct name (`**Plan Tier**:`) precisely to keep the
mechanical safety margin from being the only thing standing between the two vocabularies.

**No existing byte-size check anywhere in this codebase.** Searched `validate-artifact.sh`,
`plan-format.md`, and `report-format.md` for any `wc -c`/KB-threshold precedent (report size,
summary size, or plan size) — none exists. The light-tier "~10KB" target is a net-new validator
mechanism, with no existing idiom to reuse beyond the general advisory-first-then-promote pattern
already established for every other recently-added plan check (see next finding).

**Established "advisory-first, promote later" pattern for new plan-format checks.**
`plan-format.md` carries five separate `### Enforcement level` subsections (Verification Tier,
cross-phase ceiling consistency, Files to modify, Files to modify authoring shape, Tier
Justification measurement), and `rules/plan-format-enforcement.md` states the same posture
explicitly for `**Verification Tier**` itself: "advisory (warn), not error... plans authored
before this vocabulary existed continue to pass... This is deliberate, not an oversight." Every
new structural check this codebase has added to the plan format in its recent history shipped as
a WARN under default-mode validation (errors only under `--strict`), promoted later once the
check was battle-tested against real plans. This is directly reusable precedent for both new
mechanisms this task needs (the plan-tier required-sections branch, and the light-tier size
gate): ship both as WARN-level under default validation, matching the codebase's own stated
promotion criterion, rather than introducing the first hard-error-on-day-one plan check.

**The "no baseline measurement" requirement is mostly already covered by an existing mechanism.**
`plan-format.md`'s "Counts-are-hypotheses obligation" already establishes that *any* count, file
list, or scope estimate in *any* plan (not just light-tier ones) is a hypothesis for
implementation-time confirmation, carried via a `**Scope Hypothesis**:` line — explicitly
designed so the plan does not need to measure now what the implementer will measure at HEAD
anyway. Separately, "Baseline-relative criteria for a gate that is not green at the starting
commit" only applies conditionally, when a phase's verification criterion invokes a *specific*
gate that is not green at the task's starting commit — a condition that will rarely arise for a
genuinely light-tier (small-scope) task in the first place. This means the task description's
"NO baseline measurement and NO re-verification of research" directive for light-tier plans is
less a new rule to invent than a **clarifying restatement** of behavior the existing Scope
Hypothesis mechanism and the conditional baseline-relative rule already produce for a small-scope
plan — recommend stating it in `plan-format.md` as an explicit light-tier reminder/cross-reference
rather than a parallel obligation, to avoid two mechanisms asserting the same thing with room to
drift apart.

**"Files to modify" and "Verification Tier" (per-phase) should stay required for both tiers.**
`validate-artifact.sh`'s own header comment states the harvest-criticality reason for "Files to
modify": `plan-file-scope-harvest.sh` reads only that field, and a phase omitting it is literally
invisible to the admission-overlap gate (escalated to a hard ERROR when *every* phase omits it).
This is independent of plan size or tier — a one-phase light plan still needs its phase's file
list harvestable. Per-phase `**Verification Tier**:` likewise governs in-phase strictness
regardless of how many phases a plan has. Neither should become tier-conditional.

**Scope boundary confirmed: emission only, no orchestrator action wiring in this task.**
Rereading `context/contracts/route-verdict.md`'s own framing ("No agent emits a route verdict yet
and no orchestrator script acts on one yet — this contract defines the surface; later tasks in
the orchestration route-policy series wire emission and action") against this task's declared
`file_scope` (no `orchestrate-*.sh` file listed) confirms the scope split: 779 wires emission
(planner/reviser producing `next`) and the tiering mechanism; a later series member
(`orchestrator_route_policy`, not yet researched at this task's dispatch time) is expected to
wire the orchestrator's own branching on a stored plan verdict.

### External Resources

Not applicable. This is a purely internal orchestration-mechanics task (markdown-format
contracts, bash validator logic, agent-prompt return-contract wiring) with no external API,
library, or published specification to consult. No web search was performed.

### Generated/Derived Companion Surfaces

None identified. `rules/plan-format-enforcement.md` reads as a hand-authored checklist that
mirrors `context/formats/plan-format.md`'s structure in prose, but no generator script produces
it from `plan-format.md` (searched for any script referencing
`rules/plan-format-enforcement.md` by path — none found), and the root `.claude-extensions.json`
declares no `coupled_generated_surfaces` entry matching any of this task's five in-scope files.
`scripts/tests/test-validate-artifact.sh` is a hand-authored test suite that exercises
`scripts/validate-artifact.sh` via synthetic fixture builders (`make_plan_fixture` and similar) —
it is not a generated/derived artifact either, but it is the natural, expected companion edit
whenever `validate-artifact.sh`'s plan-checking logic changes (its fixtures will need a tier
dimension), even though it is not itself listed in this task's declared `file_scope`. This is
flagged as expected ancillary maintenance, not a scope gap, consistent with
`context/reference/state-management-schema.md`'s description of `file_scope` as
"descriptive/anticipated... not filesystem-validated."

## Recommendations

1. **Plan-tier field**: add an **optional** (not newly hard-required) plan-level metadata field,
   `**Plan Tier**:` with value `light` or `phased`, distinct in name from the existing per-phase
   `**Verification Tier**:` field. Keep it optional in `PLAN_METADATA` (or check it outside that
   array the same way `**Verification Tier**` and `**Files to modify**` already are, via the
   dedicated per-phase-style existence check) with a default of `phased` when absent — so every
   already-valid plan, which by construction already satisfies the full (current) required-
   sections list, is retroactively classified as `phased` and requires no change. Only a plan
   that explicitly opts into `light` gets the relaxed required-sections list. This keeps the
   change additive and avoids retroactively failing any existing plan.

2. **Required-sections-by-tier branch in `validate-artifact.sh`**: replace the single
   `PLAN_SECTIONS` array with a tier-keyed selection (`PLAN_SECTIONS_LIGHT`,
   `PLAN_SECTIONS_PHASED`, where phased == today's unchanged `PLAN_SECTIONS`), selected by the
   new field (default `phased`). Starting proposal for the light set — present it to the
   planning phase as a recommendation to finalize, not a mandate:
   - Keep required: `Implementation Phases` (with per-phase `Files to modify`,
     `Verification Tier`), `Testing & Validation` (the "acceptance checks" the task description
     names).
   - Keep required but allow a 1-2 sentence minimum: `Overview` (cheap, always valuable; H1 title
     is checked independently regardless of tier).
   - Make optional for `light` only: `Goals & Non-Goals`, `Risks & Mitigations`,
     `Artifacts & Outputs`, `Rollback/Contingency`. A light-tier plan is, by the task
     description's own framing, trivial enough that these either collapse into the phase body or
     genuinely do not apply; a phased-tier plan keeps all seven sections unchanged, preserving
     every existing behavior for that path.
   - `Dependency Analysis` (the wave table) is not currently validator-enforced at all (not a
     `PLAN_SECTIONS` member today) — no validator change needed; state in `plan-format.md` prose
     that it is expected for `phased` tier and may be trivially a single-row table or omitted
     outright for a genuinely single-phase `light` plan.

3. **Light-tier size gate**: add a WARN-level (not error, per the advisory-first-then-promote
   precedent documented in `rules/plan-format-enforcement.md` for every other recently-added plan
   check) `wc -c` check in `validate-artifact.sh`, gated on `Plan Tier == light`, against the
   ~10KB figure the task description cites as its evidence-derived target. Promote to `--strict`
   enforcement later, matching the existing promotion-criterion pattern, rather than shipping it
   as a hard error immediately.

4. **`planner-agent.md` reads the stored research verdict directly via Bash/jq** against
   `specs/state.json`'s `.route_verdict` field for the task number (not via a new
   dispatch-builder-injected section, since `orchestrate-build-dispatch.sh` is outside
   `file_scope`) — add this as an explicit new early stage (or an addition to existing Stage 1/
   1.5), mapping `light_plan` -> `Plan Tier: light`, `phased_plan` -> `Plan Tier: phased`, and
   stating the fallback behavior when `route_verdict` is absent (e.g. a `--fast` dispatch with no
   research round at all, or a task created before 778 shipped a producer) — default to
   `phased` (today's unchanged behavior) in that case, consistent with recommendation 1's
   backward-compatible default.

5. **`next` emission in both agents' return contracts**: add a `next` object
   (`{verdict, rationale, evidence[], condition?}`) to:
   - `planner-agent.md` Stage 6b (the ordinary `planned` return) — verdict drawn from the
     plan-round set per the planner's own assessment of what should happen next (most commonly
     `implement`, but genuinely `research`/`probe`/`revise`/`divide`/`hold_until` when the
     planner's own judgment calls for it).
   - `planner-agent.md` Stage 6c (the `needs_research` return) — this is a natural pairing:
     `needs_research` (the informal status) and `next.verdict: "research"` (the formal route
     verdict) describe the same event from two angles, and `update-task-status.sh`'s own
     `ROUTE_VERDICT_PHASE` derivation already treats `target_status in {plan, needs_research}`
     identically (both map to phase `"plan"`), confirming this pairing is the intended shape, not
     a mismatch.
   - `reviser-agent.md` Stage 6, both the "For Plan Revision" and "For Description Update"
     shapes.

6. **Open validator gap, needs a planning-time decision**: `validate-return-meta.sh` Check 7 will
   hard-reject any `next` that `reviser-agent` emits, because it reads
   `metadata.delegation_path[1]` (which `reviser-agent.md` documents as the literal string
   `"revise"`) rather than the dispatch's actual research/plan phase. The minimal, low-risk fix
   is a one-line change to that check's phase-derivation: treat `delegation_path[1] == "revise"`
   as the plan-round phase, exactly mirroring `update-task-status.sh`'s own
   `target_status in {plan, needs_research}` -> phase `"plan"` precedent (and leaving
   `validate-handoff.sh`'s Check 3c untouched, since it reads the correct signal already). This
   file is **not** in this task's declared `file_scope`. Recommend the planning phase either (a)
   request a `file_scope` amendment adding `scripts/validate-return-meta.sh` (and its paired test
   file `scripts/tests/test-validate-return-meta.sh`), scoped narrowly to this one check, or
   (b) explicitly descope `reviser-agent`'s `next` emission to "document the contract in prose
   now, land the validator fix in a follow-up task" if widening `file_scope` is judged
   undesirable. Shipping `reviser-agent.md` documentation that instructs an emission the live
   validator will reject is a foreseeable, named risk either way the plan resolves it — it must
   not be shipped silently.

7. **Fixtures for each plan-verdict value**: `scripts/tests/test-validate-return-meta.sh` already
   carries one shape-fixture per plan-round value (`next-plan-accept-{research,probe,revise,
   divide,hold_until-*,implement}`, added by task 777) at the *validator* level — those are not
   this task's gap. What is still missing is *agent-contract*-level coverage: a worked example in
   `planner-agent.md`'s own prompt text showing, for at least one or two representative values
   (e.g. `implement` for the ordinary case, `hold_until` for the conditional case), what a
   complete `next` object looks like in context — mirroring how Stage 6c already shows a
   complete worked `needs_research` JSON example rather than only describing the shape in prose.
   Recommend the plan require one worked example per agent (not necessarily per value — six
   near-duplicate JSON blocks per agent would bloat the prompt for low marginal clarity beyond
   what the validator's own fixtures already lock down).

## Decisions

- **Scope boundary**: this task covers emission (planner/reviser produce `next`) and plan
  tiering; it does not touch `orchestrate-*.sh` or wire any orchestrator-side branching on the
  stored verdict — confirmed consistent with `route-verdict.md`'s own stated deferral and this
  task's declared `file_scope`, which names no orchestrator script.
- **Tier signal location**: the plan tier must be a markdown-visible field
  (`validate-artifact.sh` never reads `specs/state.json`), not solely a `specs/state.json`
  `plan_metadata.tier` value — the latter may additionally mirror the markdown field for
  programmatic consumers, but the markdown field is the one the validator can actually see.
- **Backward compatibility default**: absence of the new `Plan Tier` field defaults to `phased`
  (today's unchanged required-sections list), so no already-authored plan is retroactively
  broken by this change.
- **No new baseline-measurement mechanism**: recommend reusing/clarifying the existing
  `**Scope Hypothesis**:` ("Counts-are-hypotheses") mechanism for the light-tier "measure at HEAD,
  not at plan time" requirement, rather than inventing a second, parallel mechanism that could
  drift from the first.

## Risks & Mitigations

- **Risk**: `reviser-agent.md` documents `next` emission, but `validate-return-meta.sh` rejects
  it on the `"revise"` vs `"research"/"plan"` phase-signal mismatch described above (a hard
  validation FAIL, not a warning), landing a documented-but-broken contract.
  **Mitigation**: resolve explicitly at planning time per Recommendation 6 — either widen
  `file_scope` by the one validator file (and its test file) or descope the live emission for
  `reviser-agent` to a documented-but-not-yet-validated state, stated as such.
- **Risk**: a new hard-required plan-level field, if added to `PLAN_METADATA` outright (rather
  than defaulted), would retroactively fail every plan authored by every other core and
  extension task type (lean4, nix, neovim, email, etc. all route through the same shared
  `planner-agent`/`validate-artifact.sh`), since `validate-artifact.sh` is the one shared
  validator across all task types. **Mitigation**: keep the field optional with a safe default,
  per Recommendation 1 — confirmed no suite re-validates historical real plan files (only
  synthetic fixtures), so the practical blast radius of getting this wrong would be future plans
  only, but the optional-with-default design avoids the question entirely.
- **Risk**: naming the new field ambiguously (e.g. bare `**Tier**:`) invites future confusion
  with the unrelated per-phase `**Verification Tier**:` vocabulary, even though the two do not
  collide mechanically today. **Mitigation**: use `**Plan Tier**:` (Recommendation 1), and name
  the collision risk explicitly in `plan-format.md` prose for future editors.
- **Risk**: shipping the light-tier size gate as a hard error on day one could fail a plan for a
  task that is genuinely light-weight but needed a few hundred extra bytes of legitimate prose
  (e.g. an unusually detailed `Testing & Validation` section), before the ~10KB figure has been
  validated against real usage. **Mitigation**: WARN-level only initially, per Recommendation 3
  and the codebase's own established promotion pattern.

## Context Extension Recommendations

- **Topic**: Plan-tier sizing and the required-sections-by-tier table.
- **Gap**: `plan-format.md` is already 1547 lines; adding a full required-sections-by-tier table,
  the light-tier Scope-Hypothesis clarification, and the size-gate rationale inline risks growing
  an already-large format document further. No dedicated "plan-tier-sizing" standard page exists
  today under `context/standards/`.
- **Recommendation**: during planning, consider whether the tier-selection table and its
  rationale belong in a new `context/standards/plan-tier-sizing.md` (cross-referenced from
  `plan-format.md`, mirroring how `context/contracts/route-verdict.md` itself lives as a
  separate, focused contract file rather than being inlined into `return-metadata-file.md`) —
  this is a judgment call for the planning phase, not a blocking requirement, but is flagged here
  because `plan-format.md`'s own size is already large enough that further organic growth is
  worth a deliberate decision rather than a default "just add a section" choice.

## Appendix

### Search queries / commands used

- `grep -rln "route_verdict"` across `agent-system/extensions/core` to map every existing
  consumer of the route-verdict surface before assuming any part of it still needed building.
- `grep -n "ROUTE_VERDICT_PHASE" scripts/update-task-status.sh` and the surrounding case
  statement, to confirm the state.json write path's phase derivation (`target_status`, not
  `delegation_path`) and rule it out as a second instance of the delegation_path bug.
- `grep -rn '"orchestrator", "revise"'` across the repo to confirm `"revise"` as
  `delegation_path[1]` is used consistently (not a typo isolated to one spot) and is independently
  load-bearing in `command-gate-in.sh`/`command-gate-out.sh`/`skill-base.sh`/
  `skill-reviser/SKILL.md`, before recommending against changing it.
- `jq '.active_projects[] | select(.project_number==779)' specs/state.json` to read this task's
  own declared `file_scope`, `dependencies`, and `dependency_rationale` directly from the
  authoritative source rather than relying on the dispatch file's prose paraphrase alone.
- Line-count (`wc -l`) and targeted greps (`grep -n "^#\|^##"`) over `plan-format.md`,
  `validate-artifact.sh`, `planner-agent.md`, and `reviser-agent.md` to locate section boundaries
  efficiently in large files rather than reading them in full.

### References

- `agent-system/extensions/core/context/contracts/route-verdict.md`
- `agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh`
- `agent-system/extensions/core/scripts/validate-return-meta.sh` (Check 7, lines ~398-452)
- `agent-system/extensions/core/scripts/validate-handoff.sh` (Check 3c, lines ~288-346)
- `agent-system/extensions/core/scripts/update-task-status.sh` (`--route-verdict`/
  `--dispatch-seq`, lines ~540-640, ~1409-1640)
- `agent-system/extensions/core/scripts/validate-artifact.sh` (PLAN_METADATA/PLAN_SECTIONS,
  lines 62-104; per-phase Verification Tier / Files to modify loops, lines ~732-1140)
- `agent-system/extensions/core/context/formats/plan-format.md` (Structure, lines 65-95;
  Verification Tiers, lines 407-456+; Counts-are-hypotheses obligation, lines 704-737)
- `agent-system/extensions/core/rules/plan-format-enforcement.md` (full file, 85 lines)
- `agent-system/extensions/core/agents/planner-agent.md` (Stages 0-1.5, lines 22-96; Stage
  6b/6c return shapes, lines 539-613)
- `agent-system/extensions/core/agents/reviser-agent.md` (Stage 6 return shapes, lines 127-167;
  handoff section, lines 169-236)
- `agent-system/extensions/core/scripts/tests/test-validate-return-meta.sh` (existing per-value
  `next` fixtures, lines ~400-537)

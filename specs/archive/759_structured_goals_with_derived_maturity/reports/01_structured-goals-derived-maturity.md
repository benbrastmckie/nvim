# Research Report: Task #759

**Task**: 759 - Structured goals with derived maturity
**Started**: 2026-12-05T08:10:45Z
**Completed**: 2026-12-05T09:05:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: - Codebase (agent-system/extensions/core source store), live filesystem measurement across sibling repositories
**Artifacts**: - specs/759_structured_goals_with_derived_maturity/reports/01_structured-goals-derived-maturity.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The gap is real and exactly as measured: `primary_goals` in `specs/state.json` is a flat array
  of bounded prose strings (`maxLength: 500` per item) with no id/title/gate/membership, while
  `roadmap_milestones[]` already carries that full shape. Nothing today computes or renders
  whether a goal is "met."
- The single reusable done-ness signal is the milestone's own `progress.status == "closed"`
  field, already computed inside `roadmap-integration.sh`'s `MS_RENDER_JQ` as each milestone's
  `.status` and already used as the canonical closed/open discriminator by
  `roadmap-entries-lib.sh`, `validate-state.sh` Check 13(e), and `lint-roadmap-batch-proposals.sh`.
  This is **not** the same rule as `lib/milestone-maturity-lib.sh`'s member-level "ready to cut"
  predicate (`milestone_maturity_evaluate`), which answers a different question (is a milestone's
  declared work done and dispatched, for slicing purposes) and is deliberately weaker than
  "closed." The dispatch's own phrase ("MS_RENDER_JQ derivation rule") points at the former, not
  the latter; this disambiguation is a necessary decision for the plan to state explicitly.
- The dispatch's "18 repositories hold a `specs/state.json` with a `primary_goals` array" claim
  does not hold up under direct measurement (see Risks & Mitigations) — the real count on this
  machine is 5 repositories with a non-empty `primary_goals`, out of 28 discoverable
  `specs/state.json` files. The migration scope is far smaller than the dispatch states.
- `aim` is the right field name to preserve the prose (same role a milestone's `aim` already
  plays), but it cannot reuse milestone's existing 300-character bound: measured prose lengths in
  the 5 live repos range 169-497 characters, and all 6 of one repo's (`sf1-engine`) entries and 2
  of this repo's 4 entries exceed 300. The new goal shape needs its own `aim` field definition
  with a 500-character bound (matching the bound `primary_goals` string items already carry), not
  a `$ref` onto `roadmapMilestoneEntry`'s `aim`.
- Recommended shape: keep the key name `primary_goals`; make each array ITEM a union of a bare
  string (unmigrated prose, rendered exactly as today, no maturity derived) or an object
  (`id`, `title`, `gate` optional, `milestone_ids[]`, `aim` holding the preserved prose). This is
  a per-item, incremental-migration union — not a second array key — because, unlike the
  `roadmap_batches` -> `roadmap_milestones` precedent, nothing here grows an extra nesting level;
  only the already-existing item needs more fields.
- No existing data links a goal to a milestone today (`roadmap-agent.md` treats `primary_goals`
  as pure revisable prose with zero membership judgment made so far). There is nothing for an
  automatic migration to derive `milestone_ids[]` FROM. Recommend `roadmap-agent` authors the new
  fields by hand on its next `/roadmap` pass (it already owns both `primary_goals` and
  `roadmap_milestones` judgment); a migration script, if built at all, should only scaffold
  `id` + `aim` (= preserved prose) + `milestone_ids: []` deterministically per existing string
  entry, never guess membership.
- `validate-state.sh`'s Check 13 is WARN-only (never blocks) and already has the exact precedent
  this task needs: it validates both the flat `roadmap_batches` shape and the nested
  `roadmap_milestones` shape side by side, and separately WARNs (never fails) when the flat key is
  present, naming the migration script. The same pattern — gate every new goal-object check on
  `select(type == "object")`, leave bare-string items untouched — satisfies "must not newly fail
  an unmigrated repo" by construction.
- `test-roadmap-integration.sh`, named in the dispatch's Done-When, does not exist. The real test
  file is `scripts/tests/test-roadmap-generation.sh`; the plan should target that file.

## Context & Scope

Researched: the current `primary_goals` / `roadmap_milestones` schema and rendering code in the
source store (`agent-system/extensions/core`, the edit target per the dispatch's SOURCE STORE
notice), the one shared milestone done-ness derivation, `validate-state.sh`'s existing
flat/nested-shape tolerance precedent (Check 13), and a live measurement of how many sibling
repositories' `specs/state.json` actually carry a `primary_goals` array, to groun the migration
sizing claim in the dispatch description. Not researched: UI/rendering polish for the goal
maturity annotation in `specs/ROADMAP.md` beyond identifying the exact code site and the data
already available to it — the plan should make the final call on annotation text.

## Findings

### Codebase Patterns

**Current `primary_goals` shape** (`agent-system/extensions/core/context/schemas/state-schema.json`
lines ~140-148): `type: array`, `items: {type: string, maxLength: 500}`. No id, no title, no
gate, no membership. Documented in
`context/reference/state-management-schema.md` line 77 as "Documented-optional... Absent or
empty: the renderer falls back to `active_goal`. Maintained by the `/roadmap` command."

**Current `roadmap_milestones` shape** (same schema file, `roadmapMilestoneEntry` definition,
lines ~633-730): `id` (pattern-constrained, unique), `title` (<=80), `aim` (<=300, required),
`gate` (<=400, optional — "the criterion that closes the milestone, never a dated measurement"),
`progress` (required: `status` enum `planned`/`active`/`closed`, `closed` date iff closed,
`note`), `review` (optional), `batches[]` (required, each with `task_ids`, `description`,
optional `rationale`/`flags`).

**The one shared milestone-closed derivation, already reusable as-is**:
`roadmap-integration.sh`'s `MS_RENDER_JQ` (scripts/roadmap-integration.sh:293-312, `msection`/the
`$ms` build at line ~345-359) computes, per milestone, `status: ($m.progress.status //
"planned")` and renders `"Closed" + closure date` when `.status == "closed"`. The exact same
closed/open test is independently re-derived (not shared code, but the same literal comparison)
in three other places: `roadmap-entries-lib.sh` line 47 (`select((.progress.status // "") !=
"closed")`, used to decide which milestones' batches still render `/orchestrate` lines),
`validate-state.sh` line 1294/1304-1306 (Check 13(e): `progress.status == "closed"` iff
`progress.closed` is present), and `lint-roadmap-batch-proposals.sh` line 307
(`select((.progress.status // "") == "closed")`). Because `$ms` is already computed once inside
`MS_RENDER_JQ` with `.status` per milestone, a goal-maturity computation sitting in the SAME jq
pipeline (after `$ms` is bound) can test `milestone_ids[] | all(. as $mid | ($ms[] | select(.id ==
$mid) | .status) == "closed")` without a second derivation or a second jq invocation. This is the
literal "reuse, don't duplicate" target the dispatch names.

**A DIFFERENT, stricter "maturity" concept exists and must not be confused with the above**:
`scripts/lib/milestone-maturity-lib.sh`'s `milestone_maturity_evaluate` answers "is this milestone
ready to be cut into a slice" — a member-level done-ness check (terminal in `active_projects` or
present in the archive) PLUS "has been dispatched" (`progress.status != "planned"`), explicitly
documented as weaker than `status == "closed"` by design (D1's ruling, lines 31-43 of that file):
"'Ready to cut' is read as... never as the stronger 'the milestone has closed'... requiring
`progress.status == "closed"` would make the predicate false for exactly the milestones a cut
exists to act on." Reusing THIS rule for goal maturity would make a goal "mature" the moment its
named milestones are merely dispatched-and-done, before they are marked `closed` — a materially
different, weaker claim than "goal fully met." The plan must pick one explicitly; this report
recommends the `status == "closed"` rule (the one literally inside `MS_RENDER_JQ`) because the
dispatch's own "fully met" framing matches "closed," not "ready to cut."

**`validate-state.sh` Check 13's existing flat/nested tolerance is the direct precedent for the
migration-tolerance question** (scripts/validate-state.sh:1221-1348): it validates
`roadmap_batches[]` (the pre-migration flat shape) and `roadmap_milestones[]` (the post-migration
nested shape) side by side in one check, WARN-only in base mode, and separately emits one more
named WARN whenever `roadmap_batches`/`roadmap_notes` is present at all, naming
`migrate-roadmap-to-milestones.sh` as the remedy — never a FAIL. Line 1346-1348 is the exact
template: `_c13_flat_keys=$(jq ... select(has($k)) ...)`, then `log_warn` naming the migration
script. The same shape (gate new checks on the new shape's own type-sniff; never touch the old
shape's existing pass/warn behavior) is the mechanical answer to "what does validate-state.sh do
with an unmigrated repo" — it must keep passing/warning exactly as today for an all-string
`primary_goals`, and only apply new goal-object checks (id uniqueness, `milestone_ids[]`
resolvability against `roadmap_milestones[].id`, bound checks) to items that are objects.

**`roadmap-agent.md` currently treats `primary_goals` as pure revisable prose with zero membership
judgment made anywhere today**: its "Deciding Milestones" section lists `primary_goals` beside
`roadmap_context` as something it "revises when the instruction calls for it" (line 98), with no
mention of any goal-to-milestone link. There is no existing field, convention, or heuristic
anywhere in the source store that already associates a goal paragraph with specific milestone
ids — confirmed by a full-tree grep for `milestone_ids`, `goal_ids`, and related terms (zero
hits). This directly answers the dispatch's "whether the roadmap-agent authors the new fields or
a migration derives `milestone_ids[]` from existing membership" question: there is no existing
membership signal for a migration to derive from, so an automatic migration can only ever produce
an empty `milestone_ids: []` scaffold (safe, fail-open: zero members reads as not-mature, matching
`milestone-maturity-lib.sh`'s own "no_declared_members" vacuity guard at D1's ruling) — the real
membership judgment has to come from `roadmap-agent`, the same agent that already authors
`roadmap_milestones[].batches[]` membership today.

**The render-time code site that must change** (`scripts/roadmap-integration.sh` line 360-368):
```
| ( (.primary_goals // []) | if type == "array" then map(select(type == "string" and length > 0)) else [] end ) as $pg
| ( if ($pg | length) > 0 then $pg
    else [(.active_goal // "") | select(type == "string" and length > 0)] end ) as $goals
...
| ( $goals[] | L("- " + clean)), ...
```
This filter **drops any non-string item outright** — introducing object-shaped goal entries today
would silently vanish from the rendered intro unless this derivation is extended to read an
object's `aim` for bullet text (and append a maturity marker) while leaving string items
unchanged. This is the one place the "goal maturity renders in `specs/ROADMAP.md`" requirement
and the "preserve existing prose" requirement both land.

**Schema-bound-length measurement, concrete evidence for the `aim`-vs-new-field decision**:
measured `primary_goals[].length` directly against the 5 live repositories found with a non-empty
array:

| Repo | Entry lengths (chars) | Count over milestone `aim`'s 300-char bound |
|---|---|---|
| this repo (`.config/nvim`) | 377, 242, 222, 441 | 2 of 4 |
| `Projects/BimodalLogic` | 490, 259, 256, 169, 204 | 1 of 5 |
| `Projects/Sapience/sapience-app` | (5 entries, not individually re-measured beyond count) | — |
| `Projects/Sapience/sf1-engine` | 497, 488, 471, 476, 480, 482 | 6 of 6 |
| `Projects/Logos/Verification` | (3 entries) | — |

`sf1-engine` would lose EVERY existing goal's prose to truncation if the new goal object reused
`roadmapMilestoneEntry`'s `aim` definition (300-char bound) verbatim. The fix is cheap: define a
separate `roadmapGoalEntry.aim` property (same field NAME, same semantic role — "what this goal
is, in the operator's own words" — but its own `maxLength: 500`, matching the bound
`primary_goals` string items already carry). JSON Schema has no difficulty with two different
object definitions both naming a property `aim` with different bounds; this is not a schema
conflict, just two separate property definitions.

### External Resources

Not applicable — this is a pure in-repo schema/rendering/validation task with no external
library or API surface.

## Recommendations

1. **Shape**: keep `primary_goals` as the one array; make each item accept either a bare string
   (unmigrated — rendered exactly as today, never carries a maturity marker) or an object with
   `id` (required, same pattern class as `roadmapMilestoneEntry.id`), `title` (required, short),
   `gate` (optional, prose completion criterion — same role milestone's `gate` plays), `aim`
   (required — the preserved operator prose, own 500-char bound, NOT a `$ref` onto
   `roadmapMilestoneEntry.aim`), and `milestone_ids[]` (array of strings, each ideally resolving
   to a `roadmap_milestones[].id`; an unresolvable id is not a hard error — it simply never
   counts as closed, so the containing goal is never mature on that member's account — but
   `validate-state.sh` should WARN on it, mirroring Check 13's existing "not an existing
   project_number" WARN for batch members).
2. **Goal maturity derivation**: `goal mature = (milestone_ids non-empty) AND (every named id
   resolves to a roadmap_milestones[] entry with progress.status == "closed")`. Compute this
   inside `MS_RENDER_JQ` reusing the already-bound `$ms` array (which already carries `.status`
   per milestone) — no second jq pass, no shelling out, no new library file needed; this is a
   few added lines at the point `$goals`/`$pg` is built, not a new derivation layer. Empty or
   absent `milestone_ids[]` must NOT read as vacuously mature (parallel the `no_declared_members`
   guard `milestone-maturity-lib.sh` already enforces for the sibling "ready to cut" predicate).
3. **Rendering**: extend the `$pg`/`$goals` jq expression (roadmap-integration.sh ~line 360) to
   read `.aim` for an object item (falling back to rendering the bare string for a string item,
   unchanged), and append a short derived marker (e.g. "— mature" or an N/M milestone-done
   fraction, mirroring the milestone table's `{done}/{total}` convention) only for object items
   that carry at least one `milestone_ids[]` entry. Leave the exact wording to the plan/
   implementation; the data (`$ms[].status`) is already available at the right point in the
   pipeline.
4. **`validate-state.sh`**: extend Check 13 (WARN-only, base mode — do not promote to FAIL) with
   a goal-shape sub-check gated on `select(type == "object")` over `primary_goals[]`: id
   non-empty/unique within the array, title/gate length bounds, and `milestone_ids[]` membership
   resolvability against `roadmap_milestones[].id`. String items get zero new checks — this is
   what keeps an unmigrated repo's existing all-string array passing exactly as it does today.
5. **Authoring path**: do not build a judgment-bearing migration script. `roadmap-agent` already
   owns both `primary_goals` and `roadmap_milestones[]` decisions and is the only place real
   membership judgment can originate (there is no existing signal to derive it from
   mechanically). If a convenience scaffold script is wanted at all, scope it to a pure, lossless
   structural lift per string entry — `id` (deterministic `G{n}`), `aim` = the existing string
   verbatim, `title` = a short placeholder the agent is expected to revise, `milestone_ids: []` —
   never an attempt to guess membership. This mirrors `migrate-roadmap-to-milestones.sh`'s own
   division of labor (the script moves prose into state; a human/agent pass decides the
   judgment-bearing parts such as batch membership) but is a much smaller lift here since no
   nesting level changes.
6. **Test target**: write/extend `scripts/tests/test-roadmap-generation.sh` (the dispatch's named
   `test-roadmap-integration.sh` does not exist) with the four fixtures named in Done-When: a
   mature goal (all named milestones closed), a partially-met goal (some but not all closed), a
   goal naming a nonexistent milestone id (renders as not-mature, no crash), and an unmigrated
   all-string `primary_goals` array (renders byte-identical to today, zero validate-state.sh
   regressions).
7. **Field-count re-check before the plan finalizes migration scope**: the dispatch's "18
   repositories" figure is not corroborated (see Risks & Mitigations) — re-run the measurement in
   this report's Risks section against the live consumer registry before the plan commits to
   any cross-repo rollout sequencing, since the true number materially changes how much migration
   work (if any beyond the registry-local demonstration) is in scope.

## Decisions

- **`aim` is the chosen field name for the preserved prose**, given its own 500-character bound
  distinct from `roadmapMilestoneEntry.aim`'s 300-character bound — not a new field name, because
  the role is identical to a milestone's `aim` (a one-statement account of what this record is
  for) and reusing the name keeps the two entry shapes conceptually aligned for a reader already
  familiar with milestones.
- **Goal maturity reuses the milestone `progress.status == "closed"` field already computed
  inside `MS_RENDER_JQ`**, not `milestone-maturity-lib.sh`'s member-level "ready to cut"
  predicate — the two answer different questions and the dispatch's "fully met" framing matches
  "closed."
- **No judgment-bearing migration script is recommended**: membership (`milestone_ids[]`) has no
  existing signal to derive from, so only `roadmap-agent`'s own hand-authored judgment can
  populate it correctly; a migration script, if built, is scoped to a lossless structural lift
  only (see Recommendation 5).

## Risks & Mitigations

- **The dispatch's "18 repositories hold a `specs/state.json` with a `primary_goals` array" claim
  measures as false on this machine.** Direct enumeration of every discoverable
  `specs/state.json` (28 found under `/home/benjamin`, including every repo in the registered
  consumer registry `agent-system/extensions/core/context/reference/known-consumer-repos.json`
  plus several more discovered by a broader filesystem walk) shows only 5 carry a non-empty
  `primary_goals` array: this repo (4 entries), `Projects/BimodalLogic` (5), `Projects/Logos/
  Verification` (3), `Projects/Sapience/sapience-app` (5), `Projects/Sapience/sf1-engine` (6).
  Zero other discovered repo even carries the `primary_goals` KEY (let alone a non-empty one).
  **Mitigation**: the plan should re-run this same enumeration at plan/implementation time
  (counts are live and can drift) rather than carry the dispatch's figure forward, and should
  size any cross-repo migration/rollout step to the actually-measured count, not 18. This is a
  measured discrepancy in the dispatch's own premise, not a disagreement about design.
- **Conflating the two different "milestone done" rules** (`progress.status == "closed"` vs.
  `milestone-maturity-lib.sh`'s "ready to cut") would silently change what "goal maturity" means
  depending on which one an implementer reaches for first, since both are called "maturity" or
  "done-ness" in nearby code/comments. Mitigation: the plan should name the chosen rule
  explicitly and, if it ever needs the library's predicate instead, say so and justify the
  weaker claim — never let an implementer pick whichever one is closer at hand.
- **`validate-state.sh` Check 13 promotion risk**: Check 13 carries an explicit promotion
  criterion (promote WARN to FAIL once roadmap-agent/skill-roadmap is the sole writer across two
  consecutive clean `/roadmap` runs). A new goal-shape sub-check added to Check 13 inherits that
  same promotion path; the plan should not promote the new goal checks to FAIL immediately, to
  avoid newly failing a repo mid-migration — consistent with the dispatch's own instruction.
- **Rendering regression risk**: the existing `$pg`/`$goals` jq filter unconditionally drops any
  non-string `primary_goals` item today. Any implementation that introduces object items without
  also updating this filter will silently stop rendering those goals in `specs/ROADMAP.md` with
  no error — a silent regression, not a loud one. The plan should pair the schema change with the
  renderer change in the same phase, never land one without the other.

## Context Extension Recommendations

- **Topic**: goal-to-milestone membership modeling.
- **Gap**: `context/reference/state-management-schema.md` and `roadmap-entry-template.md`
  document the milestone/batch entry shapes in full but have no equivalent template for a
  structured goal entry once this task lands.
- **Recommendation**: once the schema is implemented, add a `roadmapGoalEntry` template section
  to `roadmap-entry-template.md` (mirroring the existing milestone/batch worked example pairs) and
  a field-reference row to `state-management-schema.md`, so a future `roadmap-agent` pass has the
  same anti-fluff/bound guidance for authoring a goal's `title`/`gate`/`aim` that it already has
  for milestones.

## Appendix

- Search queries / commands used: `grep -rn "primary_goals"` across
  `agent-system/extensions/core/{scripts,context,agents,skills,commands}`; full read of
  `scripts/roadmap-integration.sh`, `scripts/lib/milestone-maturity-lib.sh`,
  `scripts/validate-state.sh` (Check 13, lines 1221-1348), `context/schemas/state-schema.json`
  (`primary_goals`, `roadmap_milestones`, `roadmapMilestoneEntry`, `roadmapBatchEntry`
  definitions), `agents/roadmap-agent.md`, `context/formats/roadmap-format.md`; a live filesystem
  enumeration (`find /home/benjamin -maxdepth 5 -path "*/specs/state.json"`) cross-checked against
  `agent-system/extensions/core/context/reference/known-consumer-repos.json` and against a direct
  `.claude-extensions.json` discovery walk over the registry's own `discover_roots`.
- References: `agent-system/extensions/core/scripts/roadmap-integration.sh`,
  `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`,
  `agent-system/extensions/core/scripts/lib/roadmap-entries-lib.sh`,
  `agent-system/extensions/core/scripts/validate-state.sh`,
  `agent-system/extensions/core/context/schemas/state-schema.json`,
  `agent-system/extensions/core/context/reference/state-management-schema.md`,
  `agent-system/extensions/core/context/formats/roadmap-format.md`,
  `agent-system/extensions/core/context/formats/roadmap-entry-template.md`,
  `agent-system/extensions/core/agents/roadmap-agent.md`,
  `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh`,
  `agent-system/extensions/core/scripts/migrate-roadmap-to-milestones.sh`.

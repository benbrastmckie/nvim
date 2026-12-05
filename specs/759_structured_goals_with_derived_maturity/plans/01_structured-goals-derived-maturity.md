# Implementation Plan: Task #759

- **Task**: 759 - Structured primary_goals with maturity derived from member milestones
- **Status**: [IMPLEMENTING]
- **Effort**: 7 hours
- **Dependencies**: None
- **Research Inputs**: specs/759_structured_goals_with_derived_maturity/reports/01_structured-goals-derived-maturity.md
- **Artifacts**: plans/01_structured-goals-derived-maturity.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: d0175d27e3dd7240dda156556a1c942a5cc5dfc7
- **Edit target**: `agent-system/extensions/core/**` (the source store resolved from
  `.claude-extensions.json`'s `extensions.core.source_dir`), never a deployed `.claude/**` path.
  The source store lives in this same repository, so task siting is correct.

## Overview

Give each `primary_goals` entry the structured shape a `roadmap_milestones[]` entry already has
(`id`, `title`, `gate`, `milestone_ids[]`) while preserving the operator's existing paragraph as
an `aim` field, then derive goal maturity at render time from the member milestones' own
already-bound done-ness inside `roadmap-integration.sh`'s `MS_RENDER_JQ` pipeline — one added
expression over the existing `$ms` array, never a second derivation. `primary_goals` stays one
array whose items accept either a bare string (unmigrated, rendered exactly as today) or a goal
object, so no repository that has not been regenerated is newly broken or newly failed. The work
lands as schema, renderer-plus-fixtures, validator, docs, redeploy, then a live migration of this
repository's own four goals that proves the renderer end to end.

### Premise Re-Validation (dispatch Carried-Figure Discipline)

Every trigger-class claim in the dispatch `## Description` was re-measured at plan time against
live state at commit `d0175d27e`, not carried forward from the research report:

| Dispatch claim | Plan-time measurement | Verdict |
|---|---|---|
| `primary_goals` is a flat array of prose strings, 4 entries in this repo, no id/title/gate/members/state | `state-schema.json:140-147` — `type: array`, `items: {type: string, maxLength: 500}`; `jq '.primary_goals \| length'` = 4 | **Confirmed unchanged** |
| `roadmap_milestones[]` carries id, title, aim, gate, batches[], progress, review | `state-schema.json` `roadmapMilestoneEntry`: `id` (pattern `^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$`), `title` (<=80), `aim` (<=300, required), `gate` (<=400, optional), `progress` (required), `review`, `batches` (required) | **Confirmed unchanged** |
| `MS_RENDER_JQ` owns the done-ness derivation rule | `roadmap-integration.sh`: `$ms` is bound at line ~345-359 carrying `.status`, `.t`, `.t_done` per milestone; `$pg`/`$goals` is built at lines 360-362, strictly AFTER `$ms`. The reuse site is real and sits at the exact point the goal bullets are computed | **Confirmed unchanged** |
| The `$pg` filter drops non-string items | `roadmap-integration.sh:360` — `map(select(type == "string" and length > 0))`. An object item would silently vanish from the rendered intro | **Confirmed unchanged** (and it is why Phase 2 pairs renderer and fixtures) |
| `validate-state.sh` validates the schema | Confirmed with one material correction: `validate-state.sh` does **not** parse `state-schema.json`; its checks are hand-written mirrors of it (`validate-state.sh:847` — "Mirrors ... Hardcoded"). Schema and validator must therefore be changed consistently by hand; neither implies the other | **Confirmed with correction** |
| `validate-state.sh` must not newly fail an unmigrated repo | Check 13 (`validate-state.sh:1221-1348`) is WARN-only in base mode via `log_warn`, and already validates the flat `roadmap_batches` shape beside the nested `roadmap_milestones` shape in one pass. The precedent the task needs already exists | **Confirmed unchanged** |
| "18 repositories hold a `specs/state.json` with a `primary_goals` array" | **False.** `find /home/benjamin -maxdepth 5 -path "*/specs/state.json" -not -path "*/archive/*"` = 28 files; exactly **5** carry a non-empty `primary_goals`: this repo (4), `Projects/BimodalLogic` (5), `Projects/Sapience/sapience-app` (5), `Projects/Sapience/sf1-engine` (6), `Projects/Logos/Verification` (3). No other discovered store carries the key at all | **Refuted — 5, not 18** |
| `test-roadmap-integration.sh` pins the four cases | **False.** No such file exists. `scripts/tests/` holds `test-roadmap-generation.sh` (1259 lines), which is the real target | **Refuted — file does not exist** |

Both refuted claims shrink the work rather than growing it: there is no 18-repository rollout to
sequence, and the test target is an existing, well-structured suite rather than a new file.

### Research Integration

The report's seven recommendations are adopted as follows, with every measurable one re-measured
here rather than inherited:

- **Per-item union in one array** (Rec 1) — adopted as Phase 1. Unlike the
  `roadmap_batches` -> `roadmap_milestones` precedent, no nesting level is added, so a second
  array key would be pure cost.
- **`aim` as the preserved-prose field, with its own 500-character bound** (Rec 1, Decision 1) —
  adopted. Re-measured at plan time: across the 5 live stores there are 23 non-empty goal
  entries; the longest is 497 characters and **12 of 23 exceed 300**, including all 6 of
  `sf1-engine`'s. A `$ref` onto `roadmapMilestoneEntry.aim` (bound 300) would truncate or
  invalidate half the corpus, so `roadmapGoalEntry` gets its own `aim` property definition at
  bound 500 — the same bound `primary_goals` string items already carry.
- **Reuse `progress.status == "closed"`, not `milestone-maturity-lib.sh`** (Rec 2, Decision 2) —
  adopted, and extended; see Decision D2 below for how the plan satisfies the dispatch's
  "already-derived done-ness" wording without introducing a second rule.
- **Vacuity guard** (Rec 2) — adopted as D4.
- **Renderer and schema must not land apart** (Risks) — honored by Phase 2's pairing, and made
  harmless in Phase 1 by the fact that no live store carries an object item until Phase 6.
- **Check 13 extension, WARN-only, gated on `select(type == "object")`** (Rec 4) — adopted as
  Phase 3, with no promotion to FAIL.
- **No judgment-bearing migration script** (Rec 5, Decision 3) — adopted as D7.
- **Target `test-roadmap-generation.sh`** (Rec 6) — adopted; confirmed above.
- **Re-measure the repository count** (Rec 7) — done above: 5, not 18.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

This task is the first member of milestone **M23** ("The living model: goal maturity computed,
checked, and shown in Neovim"), Batch 1, whose gate opens with "A goal carries an id, a gate and
member milestones, its maturity derived by the one existing done-ness rule" — precisely this
plan's scope. Two M23 siblings depend on it: the gate-evidence checker (blocked on this task) is
the consumer of the `gate` field this plan stores, and the mature-goal review handoff (blocked on
this task and on the checker) is the consumer of the maturity verdict. That dependency shape is
why `gate` is stored and only lightly rendered here: authoring the field is this task's job,
mechanically checking it is the next task's.

## Goals & Non-Goals

**Goals**:

- A `primary_goals` entry can carry `id`, `title`, `gate`, `milestone_ids[]` and its preserved
  operator prose as `aim`, modelled in `state-schema.json`.
- Goal maturity is computed at render time from the member milestones' own already-bound
  done-ness inside `MS_RENDER_JQ`, with no second derivation and no second jq pass.
- `specs/ROADMAP.md` renders a goal's maturity, demonstrated both by fixture and on this
  repository's own live goals.
- `validate-state.sh` accepts a migrated and an unmigrated `primary_goals` without failing
  either, and WARNs (never FAILs) on a malformed goal object or an unresolvable member id.
- `test-roadmap-generation.sh` pins a mature goal, a partially-met goal, a goal naming a
  milestone that does not exist, and an unmigrated prose-only array.

**Non-Goals**:

- A mechanical check that a goal's `gate` prose is met by named evidence — that is the M23
  sibling task's whole scope, and this plan deliberately stores the field without judging it.
- A cross-repository migration run. Each of the other 4 stores carrying a non-empty
  `primary_goals` adopts the shape through its own `/roadmap` pass, fail-open on absence; see D7.
- A judgment-bearing migration script that guesses `milestone_ids[]` membership. There is no
  existing signal to derive membership from (confirmed: a full source-store grep for
  `milestone_ids`/`goal_ids` returns zero hits), so such a script could only fabricate.
- Promoting any new goal check to FAIL, or changing Check 13's existing promotion criterion.
- Rendering `gate` into the milestone dashboard or anywhere outside the intro bullets.

## Decisions

These are recorded here because the plan commits to them and the implementer must not re-decide
them mid-phase.

- **D1 — the preserved prose becomes `aim`, with its own 500-character bound.** Same field name
  as a milestone's `aim` because the role is identical (one bounded statement of what this record
  is for), but a separate property definition inside `roadmapGoalEntry` rather than a `$ref`,
  because the milestone bound of 300 would truncate 12 of the 23 live entries. Two object
  definitions naming a property `aim` with different bounds is ordinary JSON Schema, not a
  conflict.
- **D2 — the done-ness rule is `roadmap_milestones[].progress.status == "closed"`, read through
  the already-bound `$ms[].status`.** It is the canonical closed/open discriminator in four
  independent places (`MS_RENDER_JQ`'s own `.status == "closed"` test,
  `roadmap-entries-lib.sh`, `validate-state.sh` Check 13(e), `lint-roadmap-batch-proposals.sh`),
  and "a goal is fully met" matches "closed", not the weaker claim below. The implementer MUST
  NOT reach for `scripts/lib/milestone-maturity-lib.sh`'s `milestone_maturity_evaluate`: that
  predicate answers "is this milestone ready to be cut into a slice" and is **documented as
  deliberately weaker than closed** (its own header: requiring `progress.status == "closed"`
  "would make the predicate false for exactly the milestones a cut exists to act on"). Using it
  would silently make a goal mature while its milestones were merely dispatched-and-done.
  **The dispatch's "already-derived done-ness" wording is satisfied in full**, not traded away:
  alongside the binary mature marker (from `status`, a deliberate operator assertion), the
  rendered annotation also carries the member milestones' **derived** task fraction, summed from
  `$ms[].t_done`/`$ms[].t` — values `MS_RENDER_JQ` already computes from real task terminal state
  via `milestone_maturity_done_open`. Both numbers come from `$ms` as already bound; neither adds
  a derivation.
- **D3 — `primary_goals` stays one array; the ITEM becomes a union** of a bare string
  (unmigrated) or a goal object. Not a second array key: no nesting level is added here, so the
  `roadmap_batches` -> `roadmap_milestones` two-key precedent does not apply.
- **D4 — vacuity guard: a goal with `milestone_ids` absent or `[]` is NOT mature.** It renders
  its title and aim with no maturity annotation at all — a goal that declares no members makes no
  maturity claim. This mirrors the `no_declared_members` guard `milestone-maturity-lib.sh`
  already enforces for its sibling predicate, and is the fail-open behavior the dispatch asks for.
- **D5 — an unresolvable `milestone_ids[]` entry never counts as closed.** It counts in the
  denominator, never in the numerator, so the containing goal is simply never mature on that
  member's account. The renderer must not crash, must not omit the goal, and must not treat the
  id as closed. `validate-state.sh` WARNs on it.
- **D6 — the new validator checks live inside Check 13, WARN-only, gated on
  `select(type == "object")`.** A string item receives zero new checks; that is what keeps an
  unmigrated store's behavior byte-identical. The new findings inherit Check 13's existing
  promotion criterion and are NOT promoted now.
- **D7 — no migration script, and no cross-repository rollout in this task.** `roadmap-agent`
  already owns both `primary_goals` and `roadmap_milestones[]` judgment and is the only place
  real membership can originate. The other 4 stores adopt the shape through their own `/roadmap`
  pass; an unmigrated store keeps rendering and validating exactly as today, indefinitely.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Renderer lands without the schema (or vice versa) and object goals silently vanish from the intro — `roadmap-integration.sh:360` drops non-string items with no error | H | L | Phase 2 changes renderer and fixtures together; Phase 1's schema change alone cannot expose the bug because no live store carries an object item until Phase 6, which depends on both |
| Implementer reaches for `milestone-maturity-lib.sh`'s weaker "ready to cut" predicate because both concepts are called "maturity" in nearby code | H | M | D2 names the chosen rule, names the rejected one, quotes its own header on why it is weaker, and forbids the substitution explicitly |
| `validate-state.sh` newly fails or newly warns on an unmigrated store | H | L | D6 gates every new check on `select(type == "object")`; Phase 3's verification includes an explicit unmigrated-store fixture asserting byte-identical findings |
| Gate 5 (manifest-driven content-hash parity) goes red across Phases 1-4 because the source store moves ahead of the deployed tree | M | H (expected) | Measured green at `d0175d27e` before any edit. Phases 1-4 defer gate 5 by name to Phase 5, the `__WHOLE_TREE__` redeploy phase; no phase before it claims a clean gate-5 pass |
| A pre-redeploy step reads the stale deployed `.claude/scripts/roadmap-integration.sh` and silently renders with the old code | M | M | Resolved structurally rather than by discipline: the redeploy (Phase 5) is ordered BEFORE the live migration (Phase 6), so no step ever needs a true-read mechanism against a stale deployed tree. Phases 1-4 run their suites from the source-store path (`agent-system/extensions/core/scripts/tests/run-all.sh`), never the deployed copy |
| A jq rewrite of `specs/state.json` reflows every unrelated record (CLAUDE.md's jq-reflow hazard) | M | M | Phase 6 edits the `primary_goals` block with the `Edit` tool on an exact, freshly-read string — never a whole-file jq pipe |
| Concurrent sibling tasks 758 and 762 are dispatched this same cycle on this shared tree, and the orchestrator writes `specs/state.json` for all three | M | M | Neither sibling's `file_scope` intersects this plan's. Phase 6 re-reads `specs/state.json` immediately before editing; an interleaved orchestrator write makes the `Edit` fail loudly rather than corrupt, and the implementer re-reads. No `git add` of a directory or glob; no `git-snapshot.sh` in its reverting default mode |
| Membership authored in Phase 6 is imperfect roadmap judgment | L | M | Membership is a reading task over 21 milestone titles/aims, checked mechanically for resolvability by Phase 3's new WARN. `roadmap-agent` retains standing ownership and revises it on any later `/roadmap` pass; an imperfect `milestone_ids[]` under-reports maturity (fail-open) rather than over-reporting it |

## The Rendered Shape (normative for Phase 2)

A **string** item renders exactly as today, byte-identical: `- {prose}`. No maturity annotation
is ever attached to a string item.

An **object** item renders:

```
- **{title}**: {aim}
  - **Maturity**: mature -- {c}/{n} milestones closed, {td}/{tt} tasks done
  - **Gate**: {gate}
```

with these rules:

- `n` = `milestone_ids | length`. `c` = the count of those ids that resolve to a
  `roadmap_milestones[]` entry **and** carry `.status == "closed"`.
- `td`/`tt` = the sums of `$ms[].t_done` and `$ms[].t` over the **resolving** ids only.
- The `**Maturity**` sub-bullet is omitted entirely when `n == 0` (D4).
- The literal `mature -- ` prefix appears only when `n > 0 && c == n`; otherwise the sub-bullet
  carries the fractions alone.
- The `, {td}/{tt} tasks done` clause is omitted when no id resolves (`tt` would be meaningless).
- The `**Gate**` sub-bullet is rendered only when `gate` is non-empty **and** the goal is not
  mature — a met criterion no longer needs restating, mirroring how a closed milestone collapses
  to a single line.
- Every value comes from `$ms` as already bound at `roadmap-integration.sh:345-359`. No second jq
  invocation, no new library file, no shelling out.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 1, 2, 3 |
| 4 | 5 | 4 |
| 5 | 6 | 5 |

Phases within the same wave can execute in parallel. Phases 2 and 3 touch disjoint files
(`roadmap-integration.sh` + `test-roadmap-generation.sh` versus `validate-state.sh` +
`test-validate-state.sh`) and are genuinely parallel.

---

### Phase 1: Model the goal entry shape in the schema [COMPLETED]

**Goal**: `state-schema.json` describes a goal object and permits `primary_goals` to hold either
shape, so later phases have one authoritative field reference to implement against.

**Tasks**:

- [x] Add a `definitions.roadmapGoalEntry` object beside `roadmapMilestoneEntry`, with
      `required: ["id", "title", "aim"]` and `additionalProperties: false`. *(completed)*
- [x] `id`: `type: string`, `pattern: "^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$"` (the same pattern class
      `roadmapMilestoneEntry.id` uses), described as unique across `primary_goals`. *(completed)*
- [x] `title`: `type: string`, `maxLength: 80`, matching the milestone title bound. *(completed)*
- [x] `aim`: `type: string`, `maxLength: 500` — its own property definition, NOT a `$ref` onto
      `roadmapMilestoneEntry.aim`. The description must state that this field carries the
      operator's own ranking and reasoning and is the same prose a bare-string item holds.
      *(completed)*
- [x] `gate`: `type: string`, `maxLength: 400`, optional, described as the criterion that marks
      the goal met — the criterion itself, never a dated measurement against it (the same wording
      `roadmapMilestoneEntry.gate` already uses). *(completed)*
- [x] `milestone_ids`: `type: array`, `items: {type: string}`, optional, described as naming
      member `roadmap_milestones[].id` values; absent or empty means the goal asserts no maturity
      (D4), and an id that resolves to no milestone never counts as closed (D5). *(completed)*
- [x] Change `primary_goals.items` from `{"type": "string", "maxLength": 500}` to
      `{"oneOf": [{"type": "string", "maxLength": 500}, {"$ref": "#/definitions/roadmapGoalEntry"}]}`.
      *(completed)*
- [x] Rewrite the `primary_goals` description to state both accepted item shapes, that a string
      item renders exactly as before and derives no maturity, and that goal maturity is derived at
      render time from member milestones and is never stored. *(completed)*
- [x] Confirm no manifest change is needed: `manifest.json`'s `provides.context` declares the
      `schemas` directory wholesale, this phase adds no new file, and `manifest.json` carries no
      `line_count` field (measured: `grep -c line_count` = 0). *(completed: confirmed, grep -c
      line_count returns 0)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `verify-touched.sh` over this phase's single declared path resolves to
`test-validate-state.sh`, `test-assess-repo-health.sh` and `test-status-vocabulary.sh`, which
together are the only suites covering `state-schema.json`; no caller parses the schema at runtime
(`validate-state.sh:847` hand-mirrors it instead), so the edit has no surface beyond that set.

**Scope Hypothesis**: this phase asserts that exactly one file changes and that no
`manifest.json` edit is required. Confirm by running the final verification with
`git status --short` and checking that `agent-system/extensions/core/context/schemas/state-schema.json`
is the only modified path.

**Files to modify**:

- `agent-system/extensions/core/context/schemas/state-schema.json` - add
  `definitions.roadmapGoalEntry`; widen `primary_goals.items` to the two-shape union; rewrite the
  `primary_goals` description

**Verification**:

- `jq empty agent-system/extensions/core/context/schemas/state-schema.json` exits 0 (the file
  still parses).
- `jq -e '.definitions.roadmapGoalEntry.properties.aim.maxLength == 500 and (.definitions.roadmapGoalEntry.properties.aim | has("$ref") | not)'`
  exits 0 — the bound is 500 and it is a real property, not a `$ref`.
- `jq -e '.properties.primary_goals.items.oneOf | length == 2'` exits 0.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only test-validate-state.sh,test-assess-repo-health.sh,test-status-vocabulary.sh`
  reports `3 passed, 0 failed`. Measured green at `d0175d27e` before any edit, so this is an
  absolute criterion, not a baseline-relative one.
- `bash agent-system/extensions/core/scripts/validate-state.sh specs/state.json` emits no new
  finding against this repository's own still-unmigrated array.
- Gate 5 (manifest-driven content-hash parity) is expected RED from this phase onward and is
  **deferred by name to Phase 5**, the `__WHOLE_TREE__` redeploy phase. It was measured PASS at
  `d0175d27e` before any edit, so its going red is attributable to this source-store edit and
  nothing else. Do not claim a clean gate-5 pass in this phase.

---

### Phase 2: Derive and render goal maturity, with its four fixtures [COMPLETED]

**Goal**: `roadmap-integration.sh` renders an object goal with its derived maturity annotation
while rendering a string goal byte-identically to today, and `test-roadmap-generation.sh` pins all
four cases the Done-When names.

**Tasks**:

- [x] At `roadmap-integration.sh:360`, replace the `$pg` filter so it keeps **both** item shapes
      instead of dropping non-strings: a non-empty string, or an object carrying a non-empty
      `title` and `aim`. An object missing either is dropped (same posture the current filter
      takes toward an empty string). *(completed)*
- [x] Keep the `active_goal` fallback semantics unchanged: the fallback fires only when the
      surviving item list is empty, exactly as today. *(completed: unchanged, confirmed by the
      "falls back to active_goal when primary_goals is absent" fixture still passing)*
- [x] Add one jq expression, after `$ms` is bound and inside the same pipeline, computing per
      object goal: `n`, `c`, `td`, `tt` per the normative rules in "The Rendered Shape" above,
      resolving each `milestone_ids[]` entry against `$ms[]` by `.id`. Reuse `$ms[].status`,
      `$ms[].t` and `$ms[].t_done` as already bound — add no second jq invocation, no new library
      file, and no `milestone-maturity-lib.sh` call (D2). *(completed: `goal_render($ms)`)*
- [x] Extend the `($goals[] | L("- " + clean))` emission at line ~367 to emit the string form
      unchanged and the object form per "The Rendered Shape", reusing the existing `frac` and
      `clean` helpers rather than reimplementing either. *(completed: emission now calls
      `goal_render($ms)`, which handles both shapes)*
- [x] Add fixture **(a) mature goal**: a `primary_goals` object naming only closed milestones;
      assert the rendered intro carries `**Maturity**: mature -- ` with the expected fractions.
      *(completed)*
- [x] Add fixture **(b) partially-met goal**: an object naming one closed and one active
      milestone; assert the rendered line carries the fractions and does NOT carry the literal
      `mature`. *(completed)*
- [x] Add fixture **(c) goal naming a milestone that does not exist**: assert `--print` exits 0,
      the goal still renders, the dangling id counts in the denominator and never in the
      numerator, and the line does not carry `mature` (D5). *(completed)*
- [x] Add fixture **(d) unmigrated prose-only array**: capture a `--print` of the existing
      all-string fixture BEFORE the renderer edit, then assert the post-edit render is
      byte-identical via `cmp -s`. This is the regression lock for every unmigrated store.
      *(completed: the "before" render is produced by git-show-ing roadmap-integration.sh at the
      plan's recorded starting commit `d0175d27e` into a deploy-shaped scratch and running it
      against the existing milestone fixture, compared via `cmp -s` against the post-edit
      renderer's own earlier capture of that same fixture)*
- [x] Add a fifth, cheap fixture for D4: an object goal with `milestone_ids: []` renders its
      title and aim with no `**Maturity**` sub-bullet at all. *(completed)*
- [x] Follow the suite's existing idioms — `build_scratch`, a
      `write_state_fixture_*` writer, `run_ri "$scratch" --print`, `line_of`, and
      `common_test_pass`/`common_test_fail` — rather than introducing a new harness shape.
      *(completed)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `verify-touched.sh` over this phase's two declared paths resolves to
`test-roadmap-generation.sh`, `test-orchestrate-conclusion-roadmap.sh`,
`test-migrate-roadmap-to-milestones.sh`, `test-migrate-roadmap-next-to-state.sh`,
`test-skill-base-lifecycle.sh` and `test-sweep-invalidated-claims.sh`; `roadmap-integration.sh`
exports no symbol to another module and the edit is confined to one jq program inside it, so that
suite set covers the blast radius.

**Scope Hypothesis**: this phase asserts the derivation needs no new library file and no second
jq invocation, because `$ms` is already bound with `.status`/`.t`/`.t_done` before `$pg` is
computed. Confirm by checking that the diff adds no new `jq ` invocation and no new
`source .../lib/` line to `roadmap-integration.sh`
(`git diff -- agent-system/extensions/core/scripts/roadmap-integration.sh | grep -E '^\+.*(jq |source )'`
returns nothing).

**Files to modify**:

- `agent-system/extensions/core/scripts/roadmap-integration.sh` - widen the `$pg` filter to admit
  object items; add the maturity derivation over the already-bound `$ms`; extend the goal-bullet
  emission
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` - add the five fixtures
  above

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only test-roadmap-generation.sh,test-orchestrate-conclusion-roadmap.sh,test-migrate-roadmap-to-milestones.sh,test-migrate-roadmap-next-to-state.sh,test-skill-base-lifecycle.sh,test-sweep-invalidated-claims.sh`
  reports `6 passed, 0 failed`. All six were measured green at `d0175d27e` before any edit, so
  this is an absolute criterion.
- Fixture (d) passes: the unmigrated all-string render is byte-identical to the pre-edit capture.
- `bash agent-system/extensions/core/scripts/roadmap-integration.sh --print` against this
  repository's own still-unmigrated `specs/state.json` is byte-identical to `specs/ROADMAP.md`
  (this repo carries four string goals, which must render unchanged).
- Each of the five new fixtures fails loudly when its own assertion is inverted — confirm at
  least fixture (a) and fixture (c) by temporarily inverting the expected string, observing
  `common_test_fail`, and reverting. A fixture that cannot fail pins nothing.
- Gate 5 remains expected RED and **deferred by name to Phase 5**, as in Phase 1.

---

### Phase 3: Validate the goal shape without failing an unmigrated store [COMPLETED]

**Goal**: Check 13 reports a malformed goal object and an unresolvable member id as WARNs, and
reports nothing new at all for an all-string `primary_goals`.

**Tasks**:

- [x] Inside `validate-state.sh`'s existing `_check13_prog` jq program (not a new check, not a new
      jq invocation), add a goal sub-check over `(.primary_goals // [])`, every clause gated on
      `select(type == "object")` so a string item contributes zero findings (D6). *(completed)*
- [x] Findings to emit, each as a `primary_goals[i].<field>`-prefixed string matching Check 13's
      existing finding-text style: `id` missing/empty; `id` duplicated within `primary_goals`;
      `title` missing/empty or over 80; `aim` missing/empty or over 500; `gate` over 400;
      `milestone_ids` present but not an array; a `milestone_ids[]` member that resolves to no
      `roadmap_milestones[].id`. *(completed)*
- [x] Reuse the already-bound `$ms` variable inside `_check13_prog` for the resolvability test
      rather than re-reading `.roadmap_milestones`. *(completed: `$ms_ids` derived from the
      already-bound `$ms`)*
- [x] Extend Check 13's header comment block with a `Goal shape -- primary_goals[i]` subsection
      listing the new clauses, matching the existing `Milestone shape` / `Flat shape` lettering
      style, and state in it that string items are deliberately unchecked and that the new
      clauses inherit Check 13's existing promotion criterion without being promoted now.
      *(completed)*
- [x] Update `KNOWN_TOP_LEVEL_FIELDS` only if measurement shows `primary_goals` is absent from it
      (it should already be present; confirm rather than assume). *(completed: confirmed present
      at line 859, no addition needed)*
- [x] Add fixtures to `test-validate-state.sh`: a well-formed goal object yields no finding; a
      goal object with a duplicate `id` yields exactly one new WARN; a goal naming a nonexistent
      milestone id yields exactly one new WARN; an all-string `primary_goals` yields a finding set
      byte-identical to the pre-edit run; and no new clause ever produces a `log_fail` or changes
      the script's exit status in base mode. *(completed: plus title/aim/gate bound and
      milestone_ids-not-array fixtures beyond the plan's named minimum)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `verify-touched.sh` over this phase's two declared paths resolves to a
ten-suite set (`test-validate-state.sh`, `test-deploy-baseline-lib.sh`, `test-init-specs.sh`,
`test-lint-roadmap-batch-proposals.sh`, `test-migrate-roadmap-next-to-state.sh`,
`test-migrate-roadmap-to-milestones.sh`, `test-orchestrate-suggest-next-batch.sh`,
`test-roadmap-command-registration.sh`, `test-specs-artifact-corpus.sh`,
`test-update-task-status.sh`) that covers every caller of `validate-state.sh`; the edit is
confined to one jq program plus one comment block inside a single script with no exported symbol.

**Scope Hypothesis**: this phase asserts that `primary_goals` is already a member of
`KNOWN_TOP_LEVEL_FIELDS` and so needs no addition there. Confirm with
`grep -n 'primary_goals' agent-system/extensions/core/scripts/validate-state.sh` before editing,
and add it only if the grep shows it absent.

**Files to modify**:

- `agent-system/extensions/core/scripts/validate-state.sh` - add the goal sub-check inside
  `_check13_prog`; extend Check 13's header comment with the goal-shape subsection
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` - add the five fixtures
  above

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only test-validate-state.sh,test-deploy-baseline-lib.sh,test-init-specs.sh,test-lint-roadmap-batch-proposals.sh,test-migrate-roadmap-next-to-state.sh,test-migrate-roadmap-to-milestones.sh,test-orchestrate-suggest-next-batch.sh,test-roadmap-command-registration.sh,test-specs-artifact-corpus.sh,test-update-task-status.sh`
  reports `10 passed, 0 failed`. All ten were measured green at `d0175d27e` before any edit, so
  this is an absolute criterion.
- `bash agent-system/extensions/core/scripts/validate-state.sh specs/state.json`, run against
  this repository's own still-unmigrated array, produces output byte-identical to a pre-edit
  capture of the same command (the unmigrated-store guarantee, measured rather than argued).
- `bash agent-system/extensions/core/scripts/validate-state.sh` exits 0 on a fixture carrying a
  duplicate goal `id` and on a fixture carrying a dangling `milestone_ids[]` member — each
  reports a WARN and neither fails.
- `git diff -- agent-system/extensions/core/scripts/validate-state.sh | grep -c '^+.*log_fail'`
  returns `0` — no new clause can fail a store.
- Gate 5 remains expected RED and **deferred by name to Phase 5**, as in Phase 1.

---

### Phase 4: Document the goal entry shape and its authoring rules [COMPLETED]

**Goal**: the field reference, the generation contract, the entry template and `roadmap-agent`'s
own authoring guidance all describe the landed behavior, so the next `/roadmap` pass can author a
goal object without reading the renderer.

**Tasks**:

- [x] `context/reference/state-management-schema.md`: rewrite the `primary_goals` row to document
      both item shapes, every goal-object field with its bound, the derived-at-render-time
      maturity rule, the D4 vacuity guard, the D5 dangling-id behavior, and the Check 13
      validation pointer — matching the depth and phrasing style of the adjacent
      `roadmap_milestones` row.
- [x] `context/formats/roadmap-format.md`: update the Part 1 source column to name the goal
      object beside `primary_goals`; update the intro bullet illustration (around lines 46-47) and
      the one-bullet-per-entry prose (around line 77) to show both the string form and the object
      form with its `**Maturity**` sub-bullet; add the goal-object field bounds to the field-bound
      table (around line 210) beside the existing `primary_goals[] | 500 characters per entry`
      row.
- [x] `context/formats/roadmap-entry-template.md`: add a goal-entry worked example pair
      (compliant and non-compliant), mirroring the existing milestone/batch examples, and bring
      `title`/`gate`/`aim` under the Anti-Fluff Rule's "every bounded field is one statement"
      enumeration.
- [x] `agents/roadmap-agent.md`: replace the single `primary_goals` bullet (around line 98) with
      authoring guidance for the structured shape — how to choose `id` and `title`, that `gate`
      states the criterion and never a dated measurement against it, that `milestone_ids[]` is a
      membership judgment this agent owns and no mechanism derives, that maturity is never stored,
      and that a bare string remains valid and must not be rewritten into an object without an
      instruction to do so.
- [x] Check every edited file against `rules/no-task-references-in-deliverables.md` and
      `rules/no-record-versioning-in-deliverables.md`: no task-number citation and no
      "previously"/"no longer"/"supersedes" framing anywhere under `agent-system/**`. State the
      current design only. *(deviation: altered -- gate 4 task-reference lint PASS; the
      record-versioning scan caught two past-relative "as before" phrases this task had authored,
      in the schema-doc row and in state-schema.json's own description, both corrected to
      "verbatim"; index-entries.json line counts regenerated as the derived surface these doc
      edits staled)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3

**Verification Tier**: prose

**Tier Justification**: `verify-touched.sh` over this phase's four declared paths resolves to
`test-roadmap-generation.sh`, `test-roadmap-command-registration.sh` and
`test-orchestrate-build-dispatch.sh`, none of which executes a line of these markdown files; the
real covering check is the gate subset `verify-deploy.sh --only-gate 3,4 .` (doc-lint and
task-reference lint), run with this repository root as TARGET because it holds the deployed
`.claude/` tree and the `agent-system/extensions` source store simultaneously.

**Files to modify**:

- `agent-system/extensions/core/context/reference/state-management-schema.md` - rewrite the
  `primary_goals` field-reference row
- `agent-system/extensions/core/context/formats/roadmap-format.md` - Part 1 source column, intro
  bullet illustration and prose, field-bound table
- `agent-system/extensions/core/context/formats/roadmap-entry-template.md` - goal-entry worked
  example pair; Anti-Fluff Rule field enumeration
- `agent-system/extensions/core/agents/roadmap-agent.md` - goal authoring guidance replacing the
  single `primary_goals` bullet

**Verification**:

- Diff read-through confirming every changed hunk lies in prose or a fenced illustration, with no
  executable surface touched (the `prose` tier's own in-phase check).
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,4 .` reports `3 check(s), 0 failure(s)`.
  Measured PASS at `d0175d27e` before any edit, so this is an absolute criterion.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only test-roadmap-generation.sh,test-roadmap-command-registration.sh,test-orchestrate-build-dispatch.sh`
  reports `3 passed, 0 failed`.
- Every bound stated in the docs matches the schema as landed in Phase 1 — compare each quoted
  number against `jq '.definitions.roadmapGoalEntry'` rather than against this plan.
- Gate 5 remains expected RED and **deferred by name to Phase 5**, as in Phase 1.

---

### Phase 5: Redeploy the source store into the working tree [COMPLETED WITH EXCLUSIONS]

**Goal**: the deployed `.claude/**` tree carries the Phases 1-4 changes, which closes the drift
every earlier phase deferred and makes the live migration in Phase 6 a true read.

**Tasks**:

- [x] Re-read `git status --short` first. Confirm the only modified source-store paths are the
      nine declared by Phases 1-4, and that any other modification belongs to a concurrent
      sibling task (check `git log` before concluding anything is your own). If a foreign commit,
      a foreign uncommitted modification, or a build you did not start is observed, STOP and
      report it rather than redeploying over it. *(deviation: altered -- ten source-store paths,
      not nine: the predicted nine plus `index-entries.json`, the derived line-count surface
      Phase 4's doc edits staled. Confirmed by per-commit provenance over this task's own commit
      SHAs, not a diff against the moving branch tip. Foreign uncommitted modifications observed
      and attributed before redeploying: `docs/AI_TOOLING.md`, `docs/MAPPINGS.md`,
      `lua/neotex/config/keymaps.lua`, three `lua/**/README.md` files and `which-key.lua`
      (siblings 758/762, matching their declared file_scope); `specs/central-errors.jsonl` and
      `specs/events.jsonl` (orchestrator runtime stores); `.claude-extensions.json` (the deploy
      manifest `deploy-headless.sh` writes itself -- its active-extension set is identical to
      HEAD's, so it is bookkeeping, not a load-set change). None lies in the deployed `.claude/**`
      tree this phase regenerates.)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` in its default non-destructive resync mode.
      Do not pass `--minimal-init` (this repository is the nvim config repo and needs no
      escape hatch). *(completed: ran in bounded foreground, `timeout 540`; `RESULT=landed_verify_red`
      -- the deploy landed, see the Reasoned Exclusions record below for the exit code)*
- [x] Confirm the regeneration landed by content hash, not by inspection: gate 5 must pass.
      *(completed: `verify-deploy.sh --only-gate 3,4,5 .` reports `PASS -- 4 check(s), 0 failure(s)`,
      gate 5 `[PASS] declared-vs-deployed parity and content-hash equality (all loaded extensions)`)*
- [x] Spot-check that the deployed copies now match source for the two scripts whose behavior
      Phase 6 depends on: `cmp -s` of `.claude/scripts/roadmap-integration.sh` and
      `.claude/scripts/validate-state.sh` against their source-store originals.
      *(completed: both `cmp` PASS, plus three extra `cmp` PASSes on
      `tests/test-roadmap-generation.sh`, `tests/test-validate-state.sh` and
      `context/schemas/state-schema.json`)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Verification criterion "`bash .claude/scripts/deploy-headless.sh` exits 0" | The deploy itself landed; the non-zero exit (3, `RESULT=landed_verify_red`) comes from `deploy-headless.sh`'s own post-deploy fast-gate sweep flagging gate 20 (orchestrator context budget), a condition measurably not created by this task. Every eager-load input is byte-identical to this task's starting commit `d0175d27e`, no extension `merge-sources/claudemd.md` changed, and the active extension set matches HEAD -- so the eager-load total was already 75013 B against the 72700 B baseline before this task's first edit. None of this task's ten source-store paths is in the eager-load set. The baseline is documented in `context/config/orchestrator-context-budget.json` as "the regression ceiling, not a rolling target", re-derived only as a deliberate reviewed decision, so re-deriving it is neither this phase's work nor a future dispatch's. The criterion's substance -- that the regeneration landed -- is independently and more strongly evidenced by gate 5. | `deploy-headless.sh` output: `[verify-deploy] FAIL -- 1 of 42 check(s) failed`, whose sole `[FAIL]` line is `eager-load total (75013 B) exceeds recorded baseline (72700 B)`. `measure-eager-context.sh` breakdown: `TOTAL 75013` from `parent_chain 2982` + `claudemd 35101` + `rules 36930`, none of which is a path this task touched. Byte-identity check over all ten eager-load inputs against `d0175d27e` printed no `CHANGED` line; `git diff --stat d0175d27e..HEAD -- 'agent-system/extensions/*/merge-sources/claudemd.md'` is empty. Substance evidence: `verify-deploy.sh --only-gate 3,4,5 .` -> `PASS -- 4 check(s), 0 failure(s)`, plus five `cmp -s` PASSes. |

**Timing**: 0.5 hours

**Depends on**: 4

**Verification Tier**: full

**Tier Justification**: whole-tree regeneration rewrites every file in the deployed `.claude/**`
tree, a cross-cutting surface no suite subset can scope — and the only check that confirms the
regeneration actually landed is gate 5 (manifest-driven category parity and content-hash
equality), a `verify-deploy.sh` gate rather than a `run-all.sh` suite, so no narrower tier can
express this phase's criterion at all.

**Scope Hypothesis**: this phase asserts that Phases 1-4 together modified exactly nine
source-store files (1 schema + 2 renderer/fixture + 2 validator/fixture + 4 docs). Confirm with
`git status --short -- agent-system/` against the actual set before redeploying; a tenth modified
source-store path is either a scope excursion to record or a concurrent sibling's work to check
against `git log` first, never something to redeploy over silently.

**Files to modify**:

- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/**` tree from
  the source store; declared with the reserved sentinel rather than a real wide path so it stays
  inert against every real-path scope predicate while still serializing against another
  whole-tree claimant

**Verification**:

- `bash .claude/scripts/deploy-headless.sh` exits 0.
- `bash .claude/scripts/verify-deploy.sh --only-gate 5 .` reports
  `1 check(s), 0 failure(s)` — this is the discharge of the gate-5 deferral Phases 1-4 each
  recorded by name. It was measured PASS at `d0175d27e` before any edit, so restoring it to PASS
  is an absolute criterion.
- `cmp -s .claude/scripts/roadmap-integration.sh agent-system/extensions/core/scripts/roadmap-integration.sh`
  exits 0, and likewise for `validate-state.sh`.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,4 .` still reports
  `3 check(s), 0 failure(s)` after the regeneration.

---

### Phase 6: Migrate this repository's own goals and render their maturity [COMPLETED WITH EXCLUSIONS]

**Goal**: this repository's four `primary_goals` entries carry the structured shape with their
prose preserved verbatim, and `specs/ROADMAP.md` renders their derived maturity — the end-to-end
demonstration on real data.

**Tasks**:

- [x] Read `jq -r '.primary_goals[]' specs/state.json` and `jq -r '.roadmap_milestones[] | "\(.id): \(.title) -- \(.aim)"' specs/state.json`
      together. *(completed: G1 = M5, M9, M10, M8, M4; G2 = M15, M6, M17; G3 = M23; G4 = no
      members -- a standing prioritisation rubric has no completion criterion, so it carries
      neither `milestone_ids` nor `gate`, exercising the D4 vacuity guard on live data.
      Under-claimed deliberately: M11, M22 and M18 were each considered and left out.)* For each of the four goals, decide which milestone ids are its members by reading
      each milestone's own title and aim against the goal's prose. Prefer under-claiming: a
      milestone whose membership is genuinely unclear is left out, because omitting a member
      under-reports maturity (fail-open) while a wrong member can report a goal mature when it is
      not.
- [x] Re-read `specs/state.json` immediately before editing (a concurrent sibling or the
      orchestrator may have written it since the read above). *(completed: re-read the raw
      `primary_goals` block immediately before the edit; the Scope Hypothesis was re-confirmed
      against live state as exactly 4 bare-string goals and 21 milestones)*
- [x] Convert each of the four string entries to an object using the `Edit` tool on the exact,
      freshly-read `primary_goals` block. *(deviation: altered -- applied as a targeted text
      replacement of exactly that six-line block, reusing the file's OWN bytes for each `aim`
      literal rather than retyping up to 441 characters by hand. The plan's stated hazard --
      piping the whole file through `jq`, which reflows every unrelated record -- is avoided
      identically; retyping was the larger risk to the phase's own verbatim criterion.)* **Do not** pipe the whole file through `jq` — that
      reflows every unrelated record in the file. Per entry: `aim` is the existing string
      **verbatim, character for character**; `id` is `G1`..`G4` in array order; `title` is a short
      (<=80) name drawn from the prose, not a new claim; `gate` states the criterion that marks
      the goal met, in the prose's own terms; `milestone_ids[]` is the membership decided above.
- [x] Verify the prose survived: for each entry, confirm the new `aim` equals the pre-edit string
      exactly. A paraphrase is a failure of this phase's whole purpose. *(completed: `cmp -s` of
      the pre-edit `.primary_goals[]` capture against the post-edit `.primary_goals[].aim` exits
      0 -- byte-identical)*
- [x] Regenerate the roadmap with `bash .claude/scripts/roadmap-integration.sh --regenerate`
      (the deployed copy, now current as of Phase 5 — this is why the redeploy is ordered first).
      *(completed: exit 0, `content changed`; a second `--regenerate --dry-run` reports `no
      content change`, confirming idempotency)*
- [x] Read the regenerated intro and confirm each goal's rendered maturity annotation matches
      what the member milestones' own state implies, by hand, against
      `jq -r '.roadmap_milestones[] | "\(.id) \(.progress.status)"' specs/state.json`.
      *(completed: G1 `4/5 milestones closed, 6/11 tasks done` -- M5/M9/M10/M8 closed, M4 active
      contributing its own 6/11; G2 `2/3, 0/8` -- M15/M6 closed, M17 active at 0/8; G3 `0/1, 0/6`
      -- M23 planned at 0/6; G4 no annotation at all. No `mature -- ` prefix anywhere, correct
      since no goal is fully closed.)*
- [x] Stage and commit only this task's own hunks — `git add -- specs/state.json specs/ROADMAP.md`
      and the task's own artifacts, never a directory or glob pathspec, and never
      `git-snapshot.sh` in its reverting default mode while siblings are in flight.
      *(completed via `git-commit-phase.sh`, which derives its pathspec from this phase's own
      progress-file `files_touched`; no directory or glob pathspec, no `git-snapshot.sh`)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Verification criterion "`bash .claude/scripts/verify-touched.sh specs/state.json specs/ROADMAP.md` passes" | The scoped run reported 2 failures of 94 suites, neither attributable to this phase's work. `test-gate-cache-equivalence.sh` is flagged `(EXPECTED)` by the harness itself -- a pre-declared standing failure, not this task's. `test-git-commit-scoped.sh` is flagged `(NEW)`, but its SOLE failing assertion is a fixture-containment self-check that hashes this repository's own `specs/events.jsonl` before and after its AA8/AA9/AA10 cases; that file is appended to continuously by the concurrent sibling dispatches sharing this working tree, is not in this task's `modified_files`, and no assertion about `git-commit-scoped.sh`'s actual behaviour failed. Nothing remains for a future dispatch on this task's account: the suite's containment self-check is fragile under multi-task batch orchestration, which belongs to that suite's owner. | `[run-all] 91 passed, 2 failed (1 expected, 1 NEW), 1 skipped, 94 total`, with `test-gate-cache-equivalence.sh (EXPECTED)` and `test-git-commit-scoped.sh (NEW)`. Sibling attribution: the tail of `specs/events.jsonl` carries `task=762` and `task=758` entries timestamped inside the run window, and none for 759. Reproduction: a standalone re-run of `test-git-commit-scoped.sh` produced the same single assertion with a DIFFERENT hash pair (`52b309d0...` -> `d5b6bec6...` versus `c4d79776...` -> `1e4ded0d...`), the signature of continuous external appends rather than a stable regression. Coverage of this task's own work is green: `test-roadmap-generation.sh`, `test-validate-state.sh`, `test-roadmap-entries-lib.sh`, `test-milestone-maturity-lib.sh` and `test-orchestrate-conclusion-roadmap.sh` all `[PASS]`. The 1 skipped suite is `test-check-working-tree-residue.sh`, skipped for a pre-existing exec-bit regression this task did not touch. |

**Timing**: 1.25 hours

**Depends on**: 5

**Verification Tier**: full

**Scope Hypothesis**: this phase asserts that `specs/state.json` carries exactly four
`primary_goals` entries, all of them bare strings, and 21 `roadmap_milestones[]` entries —
measured at plan time against commit `d0175d27e`. Confirm with
`jq '{goals: (.primary_goals | length), strings: ([.primary_goals[] | select(type == "string")] | length), milestones: (.roadmap_milestones | length)}' specs/state.json`
before deciding membership. `roadmap-agent` may have revised either array in the interval; the
phase's procedure is per-entry and generalizes to a different count, but the `G1`..`G4` id
assignment and the membership reading must be redone against whatever is actually there.

**Files to modify**:

- `specs/state.json` - convert the four `primary_goals` string entries to goal objects, prose
  preserved verbatim as `aim`
- `specs/ROADMAP.md` - the coupled generated surface: its intro bullets derive directly from
  `primary_goals`, so it is regenerated in this same phase rather than deferred

**Verification**:

- `jq empty specs/state.json` exits 0, and
  `jq -e '[.primary_goals[] | select(type == "object")] | length == 4'` exits 0.
- Prose preservation, measured not asserted: each new `aim` string equals the corresponding
  pre-edit `primary_goals` string exactly — compare against a capture taken before the edit
  (`jq -r '.primary_goals[]' specs/state.json > <scratch>/goals-before.txt`, then the same
  command over `.primary_goals[].aim` after, then `cmp -s`).
- `bash .claude/scripts/validate-state.sh specs/state.json` exits 0 and reports no WARN naming
  `primary_goals` — in particular no duplicate goal `id` and no unresolvable `milestone_ids[]`
  member.
- `specs/ROADMAP.md` carries one `**Maturity**` sub-bullet per goal that declares members, and
  each rendered fraction matches the member milestones' own `progress.status` values checked by
  hand.
- `bash .claude/scripts/roadmap-integration.sh --regenerate --dry-run` reports no content change
  on a second run (idempotent, the property the suite's existing scaffold-then-regenerate fixture
  already pins).
- Scoped touched-path check for this phase's own edit:
  `bash .claude/scripts/verify-touched.sh specs/state.json specs/ROADMAP.md` passes. Under
  `/orchestrate`, the **complete gate set is explicitly deferred to the orchestration close**
  (Move 4), which owns the once-per-invocation full battery; this phase does not invoke an
  independent full battery as its own criterion. Run standalone, outside `/orchestrate`, this
  phase runs `bash .claude/scripts/verify-deploy.sh .` and
  `bash agent-system/extensions/core/scripts/tests/run-all.sh` directly instead.

---

## Testing & Validation

- [x] A mature goal (every named milestone closed) renders with the `mature` marker and the
      correct fractions — Phase 2 fixture (a). *(verified: fixture (a) in `test-roadmap-generation.sh`, `[PASS]`)*
- [x] A partially-met goal renders its fractions and never the `mature` marker — fixture (b). *(verified: fixture (b), `[PASS]`; also live -- all four migrated goals render fractions with no `mature -- ` prefix)*
- [x] A goal naming a milestone that does not exist renders without crashing, counts the dangling
      id in the denominator only, and is never mature — fixture (c). *(verified: fixture (c), `[PASS]`)*
- [x] An unmigrated prose-only `primary_goals` array renders byte-identically to today —
      fixture (d), locked by `cmp -s` against a pre-edit capture. *(verified: fixture (d), `[PASS]`)*
- [x] A goal with `milestone_ids: []` renders no maturity annotation at all — the D4 guard. *(verified: fixture `[PASS]`, and live -- G4 renders title and aim with no `**Maturity**` and no `**Gate**` sub-bullet)*
- [x] `validate-state.sh` produces output byte-identical to its pre-edit run against an
      all-string `primary_goals`, and WARNs without failing on a duplicate goal `id` and on a
      dangling member id. *(verified: `test-validate-state.sh` `[PASS]`; live run exits 0 with 0 failures and no finding naming `primary_goals`)*
- [x] No new `log_fail` clause was added to `validate-state.sh`. *(verified: `git diff d0175d27e..HEAD -- .../validate-state.sh | grep -c '^+.*log_fail'` = 0)*
- [x] The 17 suites measured green at `d0175d27e` are still green: `test-assess-repo-health.sh`,
      `test-status-vocabulary.sh`, `test-validate-state.sh`,
      `test-migrate-roadmap-next-to-state.sh`, `test-migrate-roadmap-to-milestones.sh`,
      `test-orchestrate-conclusion-roadmap.sh`, `test-roadmap-generation.sh`,
      `test-skill-base-lifecycle.sh`, `test-deploy-baseline-lib.sh`, `test-init-specs.sh`,
      `test-lint-roadmap-batch-proposals.sh`, `test-orchestrate-suggest-next-batch.sh`,
      `test-roadmap-command-registration.sh`, `test-specs-artifact-corpus.sh`,
      `test-update-task-status.sh`, `test-sweep-invalidated-claims.sh`,
      `test-orchestrate-build-dispatch.sh`. *(verified: all 17 `[PASS]` this dispatch -- 15 inside the 94-suite `verify-touched.sh` run, `test-roadmap-command-registration.sh` in the Phase 4 three-suite run, `test-deploy-baseline-lib.sh` run individually)*
- [x] Gates 3, 4 and 5 all PASS after Phase 5, each having been measured PASS at `d0175d27e`
      before any edit. *(verified: `verify-deploy.sh --only-gate 3,4,5 .` reports `PASS -- 4 check(s), 0 failure(s)` after Phase 5)*
- [x] This repository's four goals carry their original prose verbatim as `aim`, and
      `specs/ROADMAP.md` renders their maturity. *(verified: `cmp -s` of the pre-edit prose capture against the post-edit `aim` values exits 0; `specs/ROADMAP.md` renders maturity for the three member-declaring goals)*

## Artifacts & Outputs

- `agent-system/extensions/core/context/schemas/state-schema.json` — `roadmapGoalEntry`
  definition and the two-shape `primary_goals.items` union
- `agent-system/extensions/core/scripts/roadmap-integration.sh` — goal maturity derived over the
  already-bound `$ms` and rendered into the intro
- `agent-system/extensions/core/scripts/validate-state.sh` — Check 13's goal-shape sub-check,
  WARN-only
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` — five renderer fixtures
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` — five validator fixtures
- `agent-system/extensions/core/context/reference/state-management-schema.md`,
  `context/formats/roadmap-format.md`, `context/formats/roadmap-entry-template.md`,
  `agents/roadmap-agent.md` — field reference, generation contract, entry template and authoring
  guidance
- A regenerated deployed `.claude/**` tree
- `specs/state.json` and `specs/ROADMAP.md` — this repository's four goals migrated and their
  maturity rendered

## Rollback/Contingency

Phases 1-4 are confined to eight source-store files, each committed separately, so any one is
revertable with `git revert` of its own phase commit followed by Phase 5's redeploy to restore
parity. Phase 5 is idempotent and non-destructive by construction (`deploy-headless.sh`'s default
resync mode never removes anything), so a failed redeploy is retried rather than rolled back.
Phase 6 is the only phase touching `specs/**` state; if the migration must be undone, revert its
single commit and re-run
`bash .claude/scripts/roadmap-integration.sh --regenerate` — the unmigrated string array is a
fully supported shape after this work, so reverting Phase 6 alone leaves a coherent repository
rather than a half-migrated one. That property is deliberate: it is the same fail-open guarantee
the other four stores carrying a non-empty `primary_goals` rely on indefinitely.

Before any intentional rollback that a guard would otherwise block, run
`bash .claude/scripts/git-snapshot.sh 759` first. For an ordinary defensive checkpoint before
risky work, use `bash .claude/scripts/git-snapshot.sh 759 --no-revert` instead — concurrent
sibling tasks are live on this tree this cycle, and the reverting default mode must not be used
as a routine checkpoint.

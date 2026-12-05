# Research Report: Task #765

**Task**: 765 - Rule on the maturity predicate family and give it one documented home
**Started**: 2026-12-05T17:00:00Z
**Completed**: 2026-12-05T17:20:00Z
**Effort**: small (documentation consolidation; no library code changes expected)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`,
  `agent-system/extensions/core/scripts/roadmap-integration.sh`,
  `agent-system/extensions/core/scripts/milestone-review-handoff.sh`,
  `agent-system/extensions/git/commands/slice.md`,
  `agent-system/extensions/core/context/standards/repo-level-declarations.md`,
  `agent-system/extensions/core/context/reference/state-management-schema.md`,
  `agent-system/extensions/core/context/patterns/roadmap-update.md`
- Live data: `specs/state.json` (`.roadmap_milestones`)
- Test inventory: `agent-system/extensions/core/scripts/tests/`
**Artifacts**: this report (`specs/765_maturity_predicate_family_one_home/reports/01_maturity-predicate-family.md`)
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- All three predicates named in the task description were verified directly against live
  code and live `specs/state.json`, not quoted from a comment. Each is a different, genuinely
  necessary question over the same milestone ids — no collapse is warranted.
- The "all 8 closed milestones declared zero batches" claim that `milestone-review-handoff.sh`'s
  own header asserts was re-measured against live `specs/state.json` and holds exactly: 8
  closed `roadmap_milestones` entries (`M5`, `M6`, `M8`, `M9`, `M10`, `M11`, `M15`, `M16`), every
  one with `batches: []`.
- The durable-standards surface this family already lives on is
  `agent-system/extensions/core/context/standards/repo-level-declarations.md`. Two of the three
  predicates already have dedicated, well-reasoned sections there ("The Maturity Predicate" for
  predicate (1); "The Goal Review-Readiness Predicate" for predicate (3)). The third (predicate
  (2), rendered maturity) is currently documented only as one dense paragraph inside
  `context/reference/state-management-schema.md`'s `primary_goals` row — it has no section of
  its own on that surface and is not set beside the other two anywhere.
- No side-by-side comparison table and no explicit forbidden-substitution list exist on any
  surface today. The gap this task closes is consolidation, not discovery: the per-predicate
  reasoning already exists and is sound; what is missing is a single table a future reader can
  check the code against, plus the explicit "never substitute X for Y" statement the task
  description asks for.
- Recommended ruling: **all three predicates stay**, each answering a question the other two
  structurally cannot answer. Land the comparison table and forbidden-substitution list as a new
  section in `repo-level-declarations.md`, positioned to introduce the existing "The Maturity
  Predicate" / "The Goal Review-Readiness Predicate" sections (which already carry the detailed
  per-pair reasoning) and to carry predicate (2)'s own short dedicated writeup, which does not
  yet exist at that level of ceremony anywhere.

## Context & Scope

The task asks for a ruling on whether three maturity-shaped predicates that all range over
`roadmap_milestones[].id` values can collapse to fewer than three, and for that ruling's record
to live on one durable standards surface as a comparison table plus an explicit list of
forbidden substitutions. The task description explicitly accepts "all three stay, now
documented together" as a correct outcome, not a failure to converge, and specifically asks that
one claim already asserted in the review-handoff script's own header (that all 8 closed
milestones declare zero batches) be re-verified against live state rather than carried forward
from the comment.

Scope was: (a) read each predicate's implementation directly, (b) confirm each predicate's
actual consumer(s) by reading the consuming file, not just the predicate's own comments, (c)
re-run the "8 closed milestones, 0 batches" check against the live `specs/state.json`, (d)
locate whatever existing documentation already covers this family, to avoid duplicating
reasoning that is already sound, and (e) identify the one durable surface and the shape of the
missing table/list, as input to the planning phase. This report does not implement the
documentation change — this dispatch is the research phase; the recommendation below is specific
enough that an implementation phase should need no further discovery.

## Findings

### Codebase Patterns

**Predicate (1) — `milestone_maturity_evaluate` (milestone-grain "ready to cut")**

- Home: `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`, lines 154-249.
  Single library, single function; `milestone_maturity_candidate` (lines 146-152) picks the
  first non-closed `roadmap_milestones` entry in array order as the default candidate.
- Rule: dispatched (`progress.status != "planned"`) AND every declared member (union of
  `batches[].task_ids`) is "done" by the shared `milestone_maturity_done_open` rule AND no
  declared member is `partial`/`blocked`. Explicitly NOT `progress.status == "closed"` — the
  function's own header (lines 31-43) states the reason: a milestone is cut into a slice
  *before* it closes, so requiring `closed` would make the predicate false for exactly the
  milestones a cut targets, and the closing convention would also empty the member clause into
  vacuous truth.
- Consumer, verified by reading the consuming file directly (not the predicate's own docstring):
  `agent-system/extensions/git/commands/slice.md`. STEP 1 (lines 73-82) sources the library and
  calls `milestone_maturity_candidate` to resolve the cut target, then `milestone_maturity_evaluate`
  on it (line 104). STEP 4 (lines 273-280) calls `milestone_maturity_evaluate` again, walking
  forward through array order to find the contiguous run of `ready` milestones for a multi-slice
  series, and calls `milestone_maturity_member_file_scope` for each included milestone's `paths`.
  This is the only caller of the whole library today.
- Already documented, in depth, at `context/standards/repo-level-declarations.md`'s "## The
  Maturity Predicate" section (lines 391-432): library home, single caller, the five-clause
  enum table, and the "D1's ruling" explanation of why `closed` is deliberately not used.

**Predicate (2) — rendered goal/milestone maturity (`progress.status == "closed"`)**

- Home: `agent-system/extensions/core/scripts/roadmap-integration.sh`'s `MS_RENDER_JQ` (defined
  starting line 234). Two distinct uses inside the same jq program:
  - Per-milestone: `status: ($m.progress.status // "planned")` (line ~375), rendered directly as
    the milestone's status in both the summary table row and its own `## {id}` section — a
    direct field read, not a derived predicate with its own name.
  - Per-goal maturity (the actual "predicate" of the three): `goal_render` (lines 254-277)
    derives `$mature` as `$n > 0 and $c == $n`, where `$n = milestone_ids | length` and `$c` =
    count of resolved ids whose `.status == "closed"`. A dangling id (resolving to no
    `roadmap_milestones` entry) counts in `$n`, never in `$c`. `$n == 0` omits the Maturity
    sub-bullet entirely (vacuity guard).
- Consumer: `specs/ROADMAP.md`, generated offline/deterministically by `roadmap-integration.sh`
  — confirmed by reading the generator directly rather than inferring from the task description.
- Documentation found: `context/reference/state-management-schema.md`'s `primary_goals` schema
  row states the rule in prose ("Goal maturity is NEVER stored: it is derived at render time
  inside `roadmap-integration.sh`'s `MS_RENDER_JQ`...") but this is one paragraph inside a much
  larger schema reference table, not a dedicated section comparable in ceremony to predicates
  (1) and (3)'s sections, and it is never set beside them.

**Predicate (3) — Goal review-readiness**

- Home: `agent-system/extensions/core/scripts/milestone-review-handoff.sh`'s `GOAL_DERIVE_JQ`
  (lines 241-265), consumed by the guard at line 477: `select((.status == "closed") or
  (.b >= 1 and .b_done == .b) | not)` — i.e. a member is review-ready iff
  `status == "closed" OR (b >= 1 AND b_done == b)`.
- Consumer: the goal review handoff, `specs/goals/<gid>-review-handoff.md`, drafted by the same
  script when every member resolves review-ready (verified by reading the script's goal loop,
  lines ~460-680).
- Already documented, in depth, at `context/standards/repo-level-declarations.md`'s "## The
  Goal Review-Readiness Predicate" section (lines 537-611), including the explicit statement
  "THAT PREDICATE IS NOT THE GOAL MATURITY THE ROADMAP RENDERS, and must never be called
  maturity," and the grounds for why the `closed` disjunct is load-bearing in each direction.

### Re-verification of the carried claim

The task description asked that the review-handoff script's own header claim ("all 8 closed
milestones declared zero batches when last measured") be re-derived rather than carried. Ran
directly against the live task-management `specs/state.json`:

```
jq -c '[.roadmap_milestones[] | select(.progress.status=="closed") |
       {id, batches_count: ((.batches // []) | length)}]' specs/state.json
```

Result: 8 entries (`M8`, `M16`, `M6`, `M5`, `M10`, `M11`, `M15`, `M9`), every one with
`batches_count: 0`. The claim holds, measured fresh, not carried.

### Consumer test coverage

Grepping `agent-system/extensions/core/scripts/tests/` found direct coverage for all three
predicates' homes: `test-milestone-maturity-lib.sh` (predicate 1), `test-roadmap-generation.sh`
(predicate 2's `MS_RENDER_JQ` rendering, including goal maturity), and
`test-milestone-review-handoff.sh` (predicate 3's `GOAL_DERIVE_JQ` and review-readiness guard).
`test-orchestrate-conclusion-roadmap.sh` and the migration tests also touch related surfaces.
Since the recommendation below is "no collapse, consolidate documentation only," none of these
suites are expected to need changes — but they are the suites an implementation phase should run
green after any edit to `repo-level-declarations.md` is paired with a (not expected to be
needed) code change.

### Why no collapse is warranted (cross-checked against the existing written grounds)

- **(1) vs (2)/(3)**: (1) is milestone-grain and asks "has every declared member finished its
  own work", independent of whether the milestone itself has closed — indeed it is specifically
  designed to be true *before* closing. (2) and (3) are goal-grain aggregates that both consume
  `progress.status == "closed"` as one disjunct, but for opposite structural reasons tied to one
  fact: closing a milestone empties its `batches` (`roadmap-agent.md`'s own closing convention).
  Substituting (1) for either would ask "is this one milestone ready to cut" where the goal-grain
  callers need "do all N member milestones qualify" — wrong arity, not just wrong wording.
- **(2) vs (3)**: this is the pair the codebase already reasons about explicitly (both in
  `milestone-review-handoff.sh`'s own header, lines 60-78, and in
  `repo-level-declarations.md`'s "## The Goal Review-Readiness Predicate" section). (2) is
  `closed`-only; because closing empties `batches`, a closed-only predicate is the *only* one
  that can be computed purely from each milestone's own terminal `progress.status` without ever
  looking at its batches — which is exactly what the roadmap renderer needs, since it is a
  byte-identical, purely state-derived render with no notion of "declared work" beyond status.
  (3) adds the `b >= 1 AND b_done == b` disjunct specifically so an *open* milestone with fully
  done batches can also qualify — needed because the review handoff's entire value is listing
  each member task's landing proof, which is impossible to do for a closed milestone (no batches
  left to enumerate) and would otherwise be impossible for a still-open-but-fully-done milestone
  under a closed-only rule. Using (2) in place of (3) would make the handoff vacuous for every
  goal with an open-but-done member; using (3) in place of (2) would make the roadmap's "mature"
  badge trigger on milestones that have finished their batches but never actually closed, which
  conflates "work done" with "process complete" — the same distinction (1)'s own header draws
  for the single-milestone case.
- No profitable unification surfaced. The three really do answer three different questions
  ("can I cut a slice from this one milestone now", "has this goal's member set fully closed",
  "can I draft a review handoff for this goal's member set"), and two of the three differences
  are already load-bearing in a way the codebase's own test suites would catch if violated
  (the vacuity guards in both `MS_RENDER_JQ`'s `goal_render` and `GOAL_DERIVE_JQ`'s member
  derivation are both exercised by `test-roadmap-generation.sh` / `test-milestone-review-handoff.sh`
  respectively).

## Decisions

- **Ruling: keep all three predicates.** No unification is implemented. This is an explicit,
  evidence-based decision, not a default — see Findings' "Why no collapse is warranted" above
  for the per-pair grounds, each independently checked against the live code rather than taken
  on the existing comments' word.
- **Durable home for the family-level documentation: `context/standards/repo-level-declarations.md`.**
  This is where two of the three predicates are already documented at the correct level of
  ceremony (dedicated `##` sections with decision grounds), so adding the family comparison
  table and predicate (2)'s own short writeup there keeps the family on one surface rather than
  splitting it across `repo-level-declarations.md` and `state-management-schema.md`.
- **The 8-closed-milestones/0-batches claim is confirmed, not carried**, by direct `jq` query
  against live `specs/state.json` (see Findings above). The review-handoff script's header
  comment may continue to state it as fact.

## Recommendations

1. Add one new section to `context/standards/repo-level-declarations.md`, positioned immediately
   before "## The Maturity Predicate" (so a reader meets the family overview before the two
   existing deep-dive sections), tentatively titled "## The Milestone Maturity Predicate Family"
   containing:
   - A comparison table with exactly the columns the task's DELIVERABLE names: predicate name /
     rule / home (file + function or jq var name) / consumer(s) / one-sentence reason it is not
     one of the others. Draft rows (ready for the implementation phase to use verbatim or adapt):

     | Predicate | Rule | Home | Consumer(s) | Why it is not one of the others |
     |---|---|---|---|---|
     | Milestone ready-to-cut | dispatched AND every declared member done AND none partial/blocked (never `closed`) | `scripts/lib/milestone-maturity-lib.sh`: `milestone_maturity_evaluate` | `commands/slice.md` STEP 1, STEP 4 | Milestone-grain, and deliberately true *before* closing — a cut precedes the merge that closing follows |
     | Rendered goal maturity | `milestone_ids` fully resolve AND every resolved entry's `progress.status == "closed"` | `scripts/roadmap-integration.sh`: `MS_RENDER_JQ`'s `goal_render` | `specs/ROADMAP.md` (offline, deterministic render) | Goal-grain and `closed`-only by necessity: it is the one predicate that needs no batch data at all, which is the only kind of signal still available once closing has emptied a milestone's batches |
     | Goal review-readiness | every member milestone is `closed` OR (`b >= 1` AND `b_done == b`) | `scripts/milestone-review-handoff.sh`: `GOAL_DERIVE_JQ` + its goal-loop guard | the goal review handoff (`specs/goals/<gid>-review-handoff.md`) | Goal-grain but admits an open-and-fully-done milestone too, because the handoff must list member landing proofs, which a closed (batch-emptied) milestone cannot supply |
   - An explicit **Forbidden Substitutions** list, e.g.:
     - Never use the rendered-maturity `closed`-only test (predicate 2) to gate the goal review
       handoff — it is vacuous for any goal whose member milestones are open-but-fully-done,
       which is the exact case the handoff exists to catch.
     - Never use the goal review-readiness disjunction (predicate 3) to compute the roadmap's
       rendered "mature" badge — it would mark a goal mature before any member milestone has
       actually closed, conflating "batches done" with "process complete."
     - Never use `milestone_maturity_evaluate` (predicate 1, milestone-grain) as a goal-grain
       substitute for either (2) or (3) — it has no aggregation semantics over multiple
       milestone ids and is not called anywhere outside `commands/slice.md`.
2. Expand predicate (2)'s own writeup to parallel the ceremony of the other two (short "## ..."
   subsection or a clearly marked paragraph within the new family section), since today it is
   demoted to a single dense sentence inside an unrelated schema-reference table entry. Keep the
   authoritative field-level schema description in `state-management-schema.md` (it still needs
   to live there for schema purposes) but cross-reference the new family section from it rather
   than duplicating the reasoning twice.
3. No code change to any of the three predicate implementations is recommended — the plan phase
   should scope this as a documentation-only change, with the one exception that if the planner
   decides to also add a short code comment cross-reference (pointing each of the three
   implementations' headers at the new family section by name), that is additive and does not
   change behavior. Any such comment edit still falls under
   `rules/no-task-references-in-deliverables.md` / `rules/no-record-versioning-in-deliverables.md`
   — no task-number or draft-history language in the landed text.
4. Edit at the source store, not the deployed tree: `context/standards/repo-level-declarations.md`
   resolves to `agent-system/extensions/core/context/standards/repo-level-declarations.md` via
   `.claude-extensions.json`'s `extensions.core.source_dir`. Redeploy via
   `bash .claude/scripts/deploy-headless.sh` under the bounded-wait idiom afterward (the deploy
   freshness context flagged for this dispatch already notes `core` is currently stale relative
   to its source store, independent of this task).
5. After landing, re-run `test-milestone-maturity-lib.sh`, `test-roadmap-generation.sh`, and
   `test-milestone-review-handoff.sh` to confirm the doc-only change leaves all three consumers'
   suites green (expected, since no behavior changes).

## Risks & Mitigations

- **Risk**: a future editor reads the new family table in isolation and treats it as the
  authoritative rule text, letting it drift from the actual implementation. **Mitigation**: the
  table should explicitly cite each predicate's home (file + function/variable name) so a reader
  is pointed back at the implementation, matching the existing two sections' own practice of
  naming the exact function.
- **Risk**: placing the new section before the two existing ones could visually imply the new
  section supersedes them. **Mitigation**: write the new section as a short index/table that
  defers all per-pair detailed reasoning to the two existing sections by name (they already
  carry that reasoning well and should not be duplicated), rather than restating their content.
- **Risk**: `state-management-schema.md`'s predicate (2) paragraph could fall out of sync with
  the new family section's description of the same rule if edited independently later.
  **Mitigation**: recommendation 2 above explicitly asks for a cross-reference rather than a
  duplicate description.

## Context Extension Recommendations

- **Topic**: Family-level cross-reference for predicates that range over the same underlying
  ids but live in different files.
- **Gap**: there is no existing convention file in `context/standards/` or `context/patterns/`
  for "here is how to document a predicate family" generally — this task's new section would be
  the first instance of the pattern.
- **Recommendation**: not urgent enough to spin out as its own context file now; if a fourth such
  family shows up in a future task, consider extracting the table-plus-forbidden-list shape into
  a short reusable pattern file at that point rather than before there is a second instance to
  generalize from.

## Appendix

- Search/verification commands used:
  - `grep -n "MS_RENDER_JQ" -A 60 roadmap-integration.sh` and surrounding reads of
    `roadmap-integration.sh` lines 220-495.
  - `grep -n "GOAL_DERIVE_JQ" -B5 -A 80 milestone-review-handoff.sh` and surrounding reads of
    `milestone-review-handoff.sh` lines 1-135, 460-680.
  - `jq -c '[.roadmap_milestones[] | select(.progress.status=="closed") | {id, batches_count: ((.batches // []) | length)}]' specs/state.json`
    — re-verification of the carried claim; result: 8 entries, all `batches_count: 0`.
  - `grep -rln "milestone_maturity_evaluate|milestone_maturity_candidate|..." --include="*.sh" --include="*.md" .`
    inside `agent-system/extensions/core` to confirm predicate (1) has exactly one external
    caller outside its own library/tests, resolved to be in the `git` extension
    (`commands/slice.md`), not `core`.
  - `grep -rl` over `agent-system/extensions/core/scripts/tests/` for each predicate's
    identifying symbol, to inventory existing test coverage.
- References: `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`,
  `agent-system/extensions/core/scripts/roadmap-integration.sh`,
  `agent-system/extensions/core/scripts/milestone-review-handoff.sh`,
  `agent-system/extensions/git/commands/slice.md`,
  `agent-system/extensions/core/context/standards/repo-level-declarations.md` (lines 391-611),
  `agent-system/extensions/core/context/reference/state-management-schema.md` (`primary_goals`
  row).

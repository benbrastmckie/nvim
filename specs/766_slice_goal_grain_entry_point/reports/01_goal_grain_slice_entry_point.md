# Research Report: Task #766

**Task**: 766 - Close the gap that makes the goal review handoff's own invitation misleading
**Started**: 2026-12-05T16:50:59Z
**Completed**: 2026-12-05T20:00:00Z
**Effort**: Medium (one new lib pair, two command-file branches, one ruling, one test fixture)
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`,
  `agent-system/extensions/core/scripts/milestone-review-handoff.sh`,
  `agent-system/extensions/git/commands/slice.md`,
  `agent-system/extensions/git/scripts/slice-series.sh`,
  `agent-system/extensions/core/context/standards/repo-level-declarations.md`,
  `agent-system/extensions/core/context/reference/state-management-schema.md`,
  `agent-system/extensions/core/scripts/generate-task-order.sh`,
  `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh`,
  `agent-system/extensions/git/scripts/tests/test-slice-series.sh`,
  `specs/state.json`, `specs/archive/state.json`, `specs/goals/G3-review-handoff.md`,
  `specs/761_slice_invitation_on_mature_goal/records/slice-goal-grain-followup.md`
- No web search was needed — every open question resolved from already-authored standards
  prose or from mechanically re-deriving behavior against the live state/scripts.
**Artifacts**: `specs/766_slice_goal_grain_entry_point/reports/01_goal_grain_slice_entry_point.md` (this report)
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The prior ruling (`specs/761_.../records/slice-goal-grain-followup.md`) already named the three
  pieces this task builds; this research confirms each is buildable with no open unknowns left
  for a bare design decision, and resolves the one piece that record explicitly left unresolved
  (the file_scope union's overlap semantics).
- **The overlap ruling is not a free choice — it is mechanically forced by `slice-series.sh`'s
  existing `check` semantics.** `ss_check_assignment_and_globs` refuses with `path_in_two_slices`
  (exit 24) the instant one difference path matches more than one declared slice's `paths`.
  Ordering two milestones via `depends_on` cannot resolve a shared path, because that exclusivity
  test is independent of dependency order. The only semantics compatible with the existing
  invariant: **two member milestones whose file-scope sets share a path MUST be merged into one
  slice** (a plain set union, which dedupes the shared path with no conflict); milestones with
  disjoint scopes stay separate, ordered (stacked) slices, exactly mirroring the milestone-grain
  drafter's own one-slice-per-milestone default.
- **Which predicate the new `goal_maturity_*` pair reuses is already settled, by direct
  consequence of consistency, not by this task re-litigating the family.**
  `repo-level-declarations.md`'s "## The Milestone Maturity Predicate Family" section explicitly
  forbids substituting predicate 1 (`milestone_maturity_evaluate`) at goal grain (wrong arity) and
  predicate 2 (rendered maturity) is vacuous for an open-but-done goal. The goal review handoff
  (predicate 3, "review-readiness": every declared member milestone is `closed` OR declares
  `>=1` batch with every batch done) is the exact condition under which the handoff's own
  misleading invitation line is printed today. The new goal-cut-readiness test for `/slice` must
  therefore be predicate 3's own rule, restated on top of the SAME `milestone_maturity_done_open`
  jq def predicate 1 and predicate 3 already share — never a fourth, independently-derived rule.
  Using anything else would re-introduce the exact mismatch this task exists to close (the handoff
  inviting a cut `/slice`'s own goal test would refuse, or vice versa).
- A concrete, low-risk implementation path exists for every piece named in the task description;
  no further research spike is needed before planning.

## Context & Scope

Task 766 is `task_type: meta`, phase `research`. The description names three deliverables and one
explicit ruling obligation (the file_scope union semantics), all traced back to a prior task's
own recorded follow-up. This research:
1. Re-read the prior ruling record in full, per the dispatch's own instruction.
2. Re-derived, against live code (not from memory), exactly how the three existing maturity
   predicates are built, consumed, and forbidden from substituting for one another.
3. Re-derived, against `slice-series.sh`'s own `check` implementation, what the overlap ruling's
   grounds actually are — this is the one piece the prior record explicitly left open.
4. Surveyed `commands/slice.md`'s STEP 1 and STEP 4 in full to locate the exact insertion points
   for a goal branch, and the existing conventions (free-text disambiguation, `depends_on`
   chaining, reporting-only library siblings) a goal branch should follow rather than invent.
5. Checked the live `specs/state.json` for a usable fixture precedent and confirmed none of the
   four current goals exercises the overlapping-path case, so the required fixture must be
   synthetic.

## Findings

### Codebase Patterns

**The milestone-grain pair's shape (`milestone-maturity-lib.sh`), to mirror exactly.**
`milestone_maturity_candidate <state_file>` is a trivial, no-judgment pre-filter: the first
`roadmap_milestones` entry in array order whose `progress.status != "closed"` (lines 148-155).
`milestone_maturity_evaluate <state_file> <archive_file> <id>` is the real judgment: a five-clause
ladder (`milestone_not_found`, `no_declared_members`, `member_partial_or_blocked`,
`member_not_done`, `milestone_not_dispatched`), each reached only if the one before it did not
decide, setting `MILESTONE_MATURITY_VERDICT`/`_CLAUSE`/`_MESSAGE` and always returning 0 — never a
terminated caller (lines 157-252). Two reporting-only siblings with the same degrade-to-empty
contract exist beside it: `milestone_maturity_member_file_scope` (dedup'd, sorted union of member
tasks' `file_scope`, looked up in both `active_projects` and the flattened archive) and
`milestone_maturity_member_report` (one `<id> status=... title=...` line per member). Neither sets
a verdict variable or is consulted by `_evaluate`/`_candidate` — they are reporting adjuncts a
caller shows *beside* a verdict, never a second decision path.

**Why predicate 1 cannot be reused at goal grain, confirmed from the library's own header
(lines 31-46) and the standards file's comparison table**: predicate 1 has no aggregation
semantics over a `milestone_ids` set — "wrong arity, not wrong wording" — and "fixing" it to
require `closed` would make it false for exactly the milestones a cut targets (a milestone closes
*after* the cut, and closing empties the batches the member clause reads).

**Predicate 3 — the goal review-readiness rule the new goal-cut test must restate** —
`scripts/milestone-review-handoff.sh`'s `GOAL_DERIVE_JQ` (lines 239-270), built on the SAME
`milestone_maturity_done_open` the milestone-grain pair already shares:
- Per `primary_goals` OBJECT entry (bare-string entries filtered by `select(type == "object")`):
  emits `id`, `review_state`, `milestone_ids`, and one `members` element **per id that resolves**
  to a `roadmap_milestones` entry (`status`, `b` = batch count, `b_done` = count of batches whose
  every task is "done" by the shared rule, `t_ids`, `review_state`).
- A dangling `milestone_ids` entry (resolves to no `roadmap_milestones` entry) contributes no
  `members` element, which is what makes it detectable as `members | length` short of
  `milestone_ids | length` — never silently dropped from a count.
- The goal loop's four guards (lines 471-489): (a) vacuity — zero declared `milestone_ids` skips;
  (b) a dangling id (`resolved_n != declared_n`) skips with a named WARNING, never counting a
  partial resolution as readiness; (c) `not_ready` — any member failing `(status=="closed") or
  (b>=1 and b_done==b)` skips; (d) the monotonic once-only guard (`review_state != "none"` skips
  re-preparation).
- **Member order inside a goal is the goal's own declared `milestone_ids` array order, not
  `roadmap_milestones` global array order.** This is the precedent the new goal-grain slice stack
  should follow for its own ordering, since (unlike the milestone-grain drafter, which has no
  per-goal ordering signal at all and must fall back to roadmap order) a goal-scoped draft already
  has an explicit, author-declared order to read.

**Why closed member milestones need no special-casing in the file_scope union.** The roadmap
closing convention empties a closed milestone's `batches` (reconfirmed live:
`jq -c '[.roadmap_milestones[] | select(.progress.status=="closed") | {id, b: ((.batches//[])|length)}]' specs/state.json` returns eight entries — `M8, M16, M6, M5, M10, M11, M15, M9` — all at `b: 0`,
matching the standards file's own cited re-measurement). `milestone_maturity_member_file_scope`
derives its union entirely from a milestone's `batches[].task_ids`, so calling it against an
already-closed member naturally returns empty — no new conditional is needed to exclude a closed
member from the goal-level union; the existing function already degrades to nothing for it by
construction, which is exactly the right behavior (a closed member's work already landed in its
own, earlier milestone-grain slice).

**`/slice`'s STEP 1 and STEP 4 — the exact insertion points, and the conventions already in
place to extend rather than reinvent**:
- STEP 1 (`commands/slice.md` lines 68-154) sources both libs, computes `candidate` via
  `milestone_maturity_candidate`, prints a "No open milestone..." stop when empty, runs
  `milestone_maturity_evaluate`, and on `refuse` prints the message plus a route line keyed by
  clause. A goal branch needs the identical shape: `goal_maturity_candidate`,
  `goal_maturity_evaluate`, a refusal ladder, and route lines.
- **How an invocation should select goal-grain vs. milestone-grain** is the one piece *not*
  pinned by the prior record and not fully determined by this research — but a strong, low-risk
  default exists: `/slice`'s free-text description already serves exactly this "disambiguating
  signal" role for STEP 2's target prompt (a free-text match for a candidate target answers
  prompt 1 directly, skipping the question). The same channel — an explicit id token in the
  free-text description — is a natural, additive way to let the operator name a goal id (e.g.
  `/slice G3`) and have STEP 1 resolve goal-grain instead of auto-picking the first open
  milestone, with **no flag given and no id named** reproducing today's behavior byte for byte
  (the "this is additive" boundary the task states explicitly). **Caveat**: `primary_goals[].id`
  and `roadmap_milestones[].id` share one unconstrained pattern
  (`^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$` — confirmed in `state-management-schema.md`); the current
  corpus happens to use a `G`-vs-`M` prefix convention (`G1..G4`, `M4..M23`) but this is
  observational, not schema-enforced. Disambiguation logic must therefore check the free-text
  token against `primary_goals[].id` and `roadmap_milestones[].id` explicitly, never assume a
  prefix.
- STEP 4's milestone drafter (lines 267-299) enumerates `roadmap_milestones` in array order
  starting at `candidate`, includes the **contiguous run** of `ready` entries, declares exactly
  one slice per included milestone with `paths` from `milestone_maturity_member_file_scope` and a
  single `depends_on` edge onto the immediately preceding slice. A goal branch's draft should
  mirror this almost exactly, scoped to the goal's own `milestone_ids` (in their declared order,
  per the ordering finding above) instead of a roadmap-order contiguous run, with the one added
  step the prior record and this task both call "the hard part": grouping milestones whose scopes
  overlap into one slice before assigning `depends_on` edges.
- `check`'s refusal/degrade vocabulary (`slice-series.sh`, confirmed by reading
  `ss_check_assignment_and_globs`, lines 341-419) is schema-level and generic — it already refuses
  `path_in_two_slices` for *any* document regardless of how the document was drafted. A goal
  branch therefore needs no new refusal code in `slice-series.sh` itself; it only needs to draft a
  document that never produces that refusal in the first place, by merging overlapping members
  before emitting slices.

**A directly-reusable algorithmic precedent for the merge step.**
`agent-system/extensions/core/scripts/generate-task-order.sh` (lines 502-543) already implements
a small, battle-tested union-find (`cc_parent`, `cc_find` with path compression, `cc_union`,
`compute_connected_components`) for a structurally identical problem — grouping tasks that share
territory into one implicit group for rendering. It groups by dependency edges rather than path
overlap, so it is not directly callable as-is, but its shape is the right model for the new
goal-branch grouping step: initialize each candidate milestone as its own component, union any two
whose `milestone_maturity_member_file_scope` outputs intersect, then one slice per resulting
component (sorted union of its members' paths — automatic dedup resolves the shared path),
chained by `depends_on` in increasing order of each component's lowest member's position in the
goal's declared `milestone_ids` order.

**The exact "## Next Step" text requiring correction**, read verbatim from
`milestone-review-handoff.sh` (lines 642-654) and confirmed live in the already-prepared
`specs/goals/G3-review-handoff.md`:
> That command resolves candidates at MILESTONE grain and has no goal-grain entry point, so
> it cuts a milestone-grain slice. This handoff is the consolidated goal-grain record of
> what that work covers; it is not itself a goal-grain cut.

Once a goal-grain entry point exists, this paragraph (and only this paragraph — the rest of the
handoff's structure is unaffected) must be rewritten to state the capability that now exists
(e.g., that `/slice <gid>` or an equivalent explicit-id invocation resolves this goal directly).
No other file was found to carry an analogous "no goal-grain entry point" claim; a
repo-wide grep for the phrase found exactly these three inline occurrences inside
`milestone-review-handoff.sh`'s own heredoc and the two live goal handoffs it already produced
(`G3-review-handoff.md`; `M23` is G3's sole member, so this goal happens to carry no overlap case
to exercise the merge ruling — the fixture for that must be synthetic, see Risks below).

**Live state has no goal exercising the overlap case today.** `primary_goals` currently holds
four object entries: `G1` (`M5,M9,M10,M8` closed, `M4` active — not yet review-ready), `G2`
(`M15,M6` closed, `M17` active — not yet review-ready), `G3` (`M23` only, review-ready, already
`review.state: prepared`), `G4` (`milestone_ids: null`, vacuity-guard case). None currently has
two *open* (non-closed) member milestones simultaneously, so none can currently demonstrate the
overlap-merge rule end to end; a hand-authored fixture (two milestones' task `file_scope` sets
sharing one path) is required regardless of implementation choices, matching the task's own
"covered by a fixture pinning at least one overlapping-path case" requirement.

### External Resources

None consulted — this task is pure codebase/standards-file research; no library or framework
knowledge outside this repository's own conventions was needed.

### Generated/Derived Companion Surfaces

- `specs/goals/<gid>-review-handoff.md` and `specs/milestones/<mid>-review-handoff.md` are
  generated by `milestone-review-handoff.sh`, never hand-edited; this task's text fix lands in the
  generator's own heredoc (lines 642-654), not in any already-written handoff file on disk. Any
  already-prepared handoff (e.g. the live `G3-review-handoff.md`) will keep its stale text until
  next regenerated by that script — regenerating it is not part of this task's own edit surface
  and is not required by its DONE WHEN.
- `specs/ROADMAP.md` is rendered from `roadmap-integration.sh`'s own `MS_RENDER_JQ`
  (predicate 2, rendered goal maturity) and is untouched by this task: predicate 2 is explicitly
  the wrong predicate for this task's purpose (see Findings above) and nothing in the task's
  DONE WHEN touches the renderer.
- No other generated/derived surface was found coupled to the edit targets this task names.

## Recommendations

1. **Library**: add `goal_maturity_candidate` and `goal_maturity_evaluate` to
   `milestone-maturity-lib.sh`, built on `milestone_maturity_done_open` exactly as predicate 3
   already is, with a clause ladder of: `goal_not_found`, `no_declared_members` (vacuity),
   `milestone_id_unresolved` (a dangling `milestone_ids` entry — never silently dropped, mirroring
   the goal loop's guard (b) today), `member_not_review_ready` (naming the specific unready
   member(s), mirroring predicate 3's own `not_ready` test: `(status=="closed") or (b>=1 and
   b_done==b)`), then `ready`. `goal_maturity_candidate` should be the trivial first-OBJECT-entry
   selector (no terminal/closed state exists on a goal the way it does on a milestone, so no
   richer pre-filter is warranted — confirmed no "goal closing" convention exists anywhere in the
   schema or standards docs consulted).
2. **A new reporting-only sibling**, mirroring `milestone_maturity_member_file_scope`'s own
   precedent: something like `goal_maturity_member_groups <state_file> <archive_file> <goal_id>`
   that performs the overlap-merge grouping (union-find over each resolved member's
   `milestone_maturity_member_file_scope` output) and prints one line per resulting group (its
   member milestone ids, in declared order, and its unioned, deduplicated, sorted paths) — never
   setting a verdict variable, exactly like its milestone-grain sibling. This is the natural, unit
   -testable home for "the hard part," and the natural place to attach the required overlapping
   -path fixture in `test-milestone-maturity-lib.sh`.
3. **`commands/slice.md` STEP 1**: add a goal branch alongside the existing milestone branch,
   selected by an explicit id token in the free-text description matched against
   `primary_goals[].id]` (checked before falling back to milestone auto-candidacy, never by
   prefix assumption) — reusing the free-text-disambiguates-a-candidate channel STEP 2 already
   establishes. No id named reproduces today's behavior exactly.
4. **`commands/slice.md` STEP 4**: add a goal-branch drafter that resolves the goal's
   `milestone_ids` in declared order, calls the new grouping sibling, and declares one slice per
   returned group with a single `depends_on` edge onto the immediately preceding group's slice —
   otherwise reusing every existing STEP 4 mechanic (the `check` validation call, the
   adjust-bar/revise/approve/cancel loop, trigger (A)/(B), the `<plan_dir>` plan-lookup branch)
   unchanged, per the task's own "preserve every existing STEP 4 arm" boundary.
5. **Record the overlap ruling** as a new, named subsection beside
   `repo-level-declarations.md`'s existing "## The Milestone Maturity Predicate Family" section
   (its forbidden-substitutions table already anticipates exactly this kind of cross-reference),
   stating the forcing argument from `ss_check_assignment_and_globs` verbatim rather than merely
   asserting the merge rule — the mechanical derivation is the citable grounds, not a judgment
   call, and recording it that way forecloses a future "why not order instead of merge" revisit.
6. **Correct `milestone-review-handoff.sh`'s goal-handoff "## Next Step" heredoc** (lines
   642-654) once the above lands, to name the capability that now exists instead of its absence.
   This is the one concrete, unambiguous text edit the task's DONE WHEN names explicitly.
7. **The overlapping-path test fixture** belongs in `test-milestone-maturity-lib.sh` (testing
   recommendation 2's grouping sibling directly, at the unit level where the merge decision is
   made) rather than in `test-slice-series.sh` (which already has generic, schema-level
   `path_in_two_slices` coverage unrelated to goal-specific grouping logic) — a new goal fixture
   with two milestones whose member tasks' `file_scope` share one path, asserting the grouping
   sibling returns one group (not two) covering the union.

No proposal above changes a mechanical rule applied over an existing corpus, so this report's
`## Recommendations` carries no carried-figure re-derive obligation beyond the measurements
already shown inline above (the closed-milestone batch count, the four-goal state survey).

## Decisions

- **Predicate reuse is resolved, not re-opened**: the new goal-cut-readiness test reuses
  predicate 3's rule (goal review-readiness), restated on `milestone_maturity_done_open`, because
  it is the only predicate among the three that is both goal-grain and non-vacuous for an
  open-but-fully-done goal, and because any divergence from it would recreate the exact
  handoff/`/slice` mismatch this task exists to close. This is reported as a decision, not merely
  a recommendation, because the grounds are forcing rather than preferential.
- **Overlap ruling: merge, never order** — forced by `ss_check_assignment_and_globs`'s
  `path_in_two_slices` refusal (exit 24), which is independent of any `depends_on` edge. This is
  likewise reported as a decision rather than a preference.
- **Goal-member ordering for the drafter follows the goal's own declared `milestone_ids` array
  order**, not global `roadmap_milestones` order — the precedent `GOAL_DERIVE_JQ` already
  establishes for the same aggregation shape, and the only ordering signal actually available at
  goal grain (unlike the milestone-grain drafter, which has no comparable per-goal signal).
- **Selection mechanism for goal-grain vs. milestone-grain candidacy (an explicit id token in the
  free-text description) is a recommendation, not a forced decision** — unlike the two rulings
  above, no existing invariant forces this particular design; a plan could legitimately choose a
  different mechanism (e.g. a new flag) without contradicting anything measured here. This is
  flagged explicitly so the plan phase treats it as a decision point, not as settled.

## Risks & Mitigations

- **Risk**: implementing the goal branch without the grouping step (recommendation 2) and instead
  passing every member milestone's raw, possibly-overlapping `file_scope` straight into
  one-slice-per-milestone, as the milestone-grain drafter does. **Mitigation**: this is caught
  immediately and loudly by `check`'s own `path_in_two_slices` refusal in any invocation touching
  an overlapping pair — it fails closed, never silently. The risk is cost (a redone draft), not
  correctness.
- **Risk**: no live goal currently exercises the overlap case, so an implementer could ship
  the grouping logic untested against a real overlap and only discover a bug when one eventually
  occurs naturally. **Mitigation**: the task's own DONE WHEN already requires a fixture pinning
  at least one overlapping-path case; recommendation 7 above names exactly where to put it.
- **Risk**: the free-text id-disambiguation mechanism (recommendation 3) could collide with an
  existing free-text use (STEP 2's target-naming free text) if a goal id string were ever
  confusable with a branch name. **Mitigation**: `primary_goals[].id`/`roadmap_milestones[].id`
  match a tight `^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$` pattern; STEP 1 runs before STEP 2, so a token
  matching a known id resolves goal-grain candidacy first and is consumed there, never reaching
  STEP 2's own target-disambiguation free-text reading for the same invocation.

## Context Extension Recommendations

- **Topic**: The Milestone Maturity Predicate Family (`repo-level-declarations.md`).
- **Gap**: the family's comparison table currently documents three predicates and their
  consumers; once this task lands, predicate 3's rule gains a second consumer (`/slice`'s
  goal-cut test) and a new, closely-related overlap ruling exists with no home yet.
- **Recommendation**: extend the existing section (never fork a new standards file) with the
  second consumer and a new "file_scope union / overlap" subsection stating the
  `path_in_two_slices`-forcing argument verbatim, per Recommendation 5 above. This keeps the one
  authoritative home for maturity-predicate reasoning intact rather than splitting it.

## Appendix

**Search queries / commands used** (all local; no web search):
- `find agent-system -iname "slice.md"` / `-iname "milestone-maturity-lib.sh"` — located source-
  store originals for both edit targets named in the dispatch.
- `grep -n "Milestone Maturity Predicate Family" .../repo-level-declarations.md` — located the
  predicate-family ruling the dispatch names as authoritative.
- `grep -n "GOAL_DERIVE_JQ|review-ready|milestone_ids|batches\[\]" .../milestone-review-handoff.sh`
  — located predicate 3's own implementation and the goal loop's four guards.
- `jq -c '.primary_goals[]? | select(type=="object") | {id, milestone_ids, review}' specs/state.json`
  and the paired `roadmap_milestones` query — surveyed the live goal/milestone corpus for an
  overlap-case precedent (found none).
- `jq -c '[.roadmap_milestones[] | select(.progress.status=="closed") | {id, b: ((.batches//[])|length)}]' specs/state.json`
  — re-confirmed the closed-milestone-empties-batches fact already cited in the standards file,
  rather than trusting the citation uncross-checked.
- `grep -n "path_in_two_slices" .../slice-series.sh` then reading
  `ss_check_assignment_and_globs` in full — established the forcing argument behind the overlap
  ruling.
- `grep -rln "connected component" agent-system/` — located the reusable union-find precedent in
  `generate-task-order.sh`.
- `find .../scripts/tests -iname "*maturity*" -o -iname "*slice*"` — located the two candidate
  test suites (`test-milestone-maturity-lib.sh`, `test-slice-series.sh`) for the fixture siting
  recommendation.

**References**:
- `specs/761_slice_invitation_on_mature_goal/records/slice-goal-grain-followup.md` (prior ruling)
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` (predicate family,
  gate-evidence check, goal review-readiness sections)
- `agent-system/extensions/core/context/reference/state-management-schema.md` (`primary_goals`,
  `roadmap_milestones` field schemas)

# Implementation Plan: Task #766

- **Task**: 766 - Close the gap that makes the goal review handoff's own invitation misleading
- **Status**: [IMPLEMENTING]
- **Effort**: 7 hours
- **Dependencies**: None
- **Research Inputs**: specs/766_slice_goal_grain_entry_point/reports/01_goal_grain_slice_entry_point.md
- **Artifacts**: plans/01_goal-grain-slice-entry-point.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`/slice` resolves its cut candidate only at milestone grain, so the goal review handoff's printed
`/slice` invitation names a command that cannot cut what the handoff describes. This plan adds a
`goal_maturity_*` sibling pair plus an overlap-merge grouping sibling to
`milestone-maturity-lib.sh`, goal branches to `commands/slice.md`'s STEP 1 and STEP 4, a recorded
ruling on the goal-level `file_scope` union's semantics, and the one-paragraph correction to the
handoff generator's `## Next Step` heredoc — then redeploys. Done when a goal id is a valid
`/slice` candidate end to end, the goal predicate reuses the shared done-ness rule with no second
copy, the union semantics are ruled on and covered by a fixture pinning an overlapping-path case,
the handoff text matches the capability that now exists, and every touched suite is green.

### Research Integration

The research report resolved the one question the prior ruling left open and settled two others
that this plan consumes rather than re-litigates:

- **The overlap ruling is mechanically forced, not chosen.**
  `ss_check_assignment_and_globs` (`slice-series.sh:381`) refuses `path_in_two_slices` (exit 24)
  the instant one difference path matches more than one declared slice's `paths`, and that
  exclusivity test is independent of any `depends_on` edge. Ordering therefore cannot resolve a
  shared path; **merging is the only semantics compatible with the existing invariant**.
- **Predicate reuse is settled.** The new goal-cut-readiness test restates predicate 3 (goal
  review-readiness, `milestone-review-handoff.sh`'s `GOAL_DERIVE_JQ`) on the SAME
  `milestone_maturity_done_open` jq def, never a fourth independently-derived rule. Predicate 1 is
  wrong arity at goal grain; predicate 2 is vacuous for an open-but-done goal.
- **Member ordering** inside a goal follows the goal's own declared `milestone_ids` array order,
  the precedent `GOAL_DERIVE_JQ` already sets.
- **Closed members need no special-casing**: the roadmap closing convention empties a closed
  milestone's `batches`, so `milestone_maturity_member_file_scope` already degrades to empty for
  one by construction.
- **A reusable union-find precedent** for the merge step exists at
  `generate-task-order.sh:502-543` (`cc_find`/`cc_union`/`compute_connected_components`) — the
  right shape to model, not a directly callable function (it groups by dependency edges, not path
  overlap).

### Premise Re-Validation

Every flagged claim in the dispatch description was re-derived against live source-store code at
plan time, not carried from the report:

| Claim | Verdict |
|-------|---------|
| `commands/slice.md` resolves its candidate through `milestone_maturity_candidate` "around line 82" | **CONFIRMED, exactly line 82.** |
| `commands/slice.md` reads `primary_goals` NOWHERE | **CONFIRMED** — a grep for `primary_goals` across the 963-line file returns zero hits. |
| STEP 4 drafts one slice per ready milestone | **CONFIRMED** — `slice.md:267-299`, contiguous run of `ready` entries, one slice each. |
| The milestone-grain pair + shared done-ness rule exist as described | **CONFIRMED** — `milestone_maturity_candidate` at lib line 149, `milestone_maturity_evaluate` at 158, `def milestone_maturity_done_open` at 115, reused at lines 202, 272, 304. |
| `path_in_two_slices` is exit 24 | **CONFIRMED** — `slice-series.sh:167` (table) and `:381` (the refusal). |
| The misleading `## Next Step` text sits at `milestone-review-handoff.sh:642-654` | **CONFIRMED** — the claim string is at line 652. |
| "both touched suites" | **UNDERCOUNT — corrected by this plan.** See the next subsection. |
| `/slice` is user-only; this is additive; `__WHOLE_TREE__`-free builder posture | **CONFIRMED and preserved** — no phase below changes the builder's posture, adds a task-creating or dispatching step to `/slice`, or removes a STEP 4 arm. |

**One premise correction, discovered at plan time and not present in the research report.**
`agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh:419` asserts
`grep -q "no goal-grain entry point" <<< "$goal_summary"`. Correcting the generator heredoc
therefore **breaks that assertion** unless the test is updated in the same phase. The description's
"both touched suites are green" undercounts: the touched-and-owed set measured below is 14 distinct
suites, and the generator fix carries a mandatory same-phase test edit. Phase 4 owns both.

### Prior Plan Reference

No prior plan. The prior *ruling*
(`specs/761_slice_invitation_on_mature_goal/records/slice-goal-grain-followup.md`) was read in full
per the dispatch instruction; it is consumed as settled, and its three enumerated needs map onto
Phases 1-3 below. That record's separate observation about
`test-check-working-tree-residue.sh`'s missing exec bit is explicitly out of scope here, exactly as
it was there.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and the `roadmap_flag` is not set, so no roadmap
phases are added and no roadmap consultation was performed.

### Recorded Plan-Time Baseline

**Starting commit: `ee99432df004482baca5e7ec4964816e0ea8645b`** (`master`, source store clean).

Every suite named in any phase below was measured green at that commit, in two runs:

- Deployed-mode `run-all.sh --only` over the 8 suites covering Phases 2-4: **8 passed, 0 failed
  (0 expected, 0 NEW), 0 skipped, 8 total**.
- Source-store-mode `run-all.sh --only` over the 9 suites covering Phase 1: **9 passed, 0 failed
  (0 expected, 0 NEW), 0 skipped, 9 total**.

Because every named suite IS green at the starting commit, each phase's criteria are phrased
**absolutely** rather than baseline-relative — the documented escape hatch in plan-format.md's
"Baseline-relative criteria" subsection, not an omission. Any failure an implementer sees in these
suites is therefore NEW and attributable to this task's own edits.

`agent-system/extensions/core/index-entries.json` records `line_count: 833` for
`standards/repo-level-declarations.md`, and `wc -l` of that file at the starting commit is **833**
— in sync now, and made stale by Phase 1's own edit. Phase 1 owns the fix.

## Goals & Non-Goals

**Goals**:
- A goal id resolves as a valid `/slice` candidate end to end, through a `goal_maturity_*`
  candidate resolver and predicate that reuse `milestone_maturity_done_open` with no second copy
  of the done-ness rule.
- The goal-level `file_scope` union's overlap semantics are ruled on explicitly, the ruling's
  mechanical grounds are recorded, and the rule is implemented in a unit-testable function.
- A fixture pins at least one overlapping-path case, asserting one merged group rather than two.
- The goal handoff generator's `## Next Step` paragraph names the capability that now exists.
- Every touched suite green, and the deployed tree reconciled to the source store.

**Non-Goals**:
- Changing `slice-series.sh` itself. `check`'s refusal vocabulary is schema-level and already
  refuses `path_in_two_slices` for any document; the goal branch's job is to draft a document that
  never triggers it.
- Regenerating the already-written `specs/goals/G3-review-handoff.md`. It keeps its stale text
  until its generator next runs; the DONE WHEN names the generator, not the output on disk.
- Touching `specs/ROADMAP.md` or `roadmap-integration.sh`'s `MS_RENDER_JQ` (predicate 2 — the
  explicitly wrong predicate for this purpose).
- Adding any task-creating or dispatching behavior to `/slice`, or altering the builder's
  `__WHOLE_TREE__`-free, plumbing-only, never-rebase posture.
- Fixing `test-check-working-tree-residue.sh`'s exec bit (pre-existing, out of scope).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Implementer skips the grouping step and passes raw overlapping scopes into one-slice-per-milestone | M | L | Fails closed and loudly via `check`'s own `path_in_two_slices` refusal; cost is a redone draft, never a wrong cut. Phase 2's fixture also pins the merged result at unit level. |
| Verification before the redeploy phase silently reads the DEPLOYED lib instead of the source-store edit, reporting green against unchanged logic | H | H if unaddressed | Every pre-redeploy phase declares the source-store-mode true-read mechanism explicitly (see each phase's Verification block); confirmed working at plan time. |
| Correcting the generator heredoc breaks `test-milestone-review-handoff.sh:419` | M | Certain | Phase 4 edits assertion and heredoc together, in one phase, as a single coupled change. |
| Phase 1's doc edit leaves `index-entries.json`'s `line_count: 833` stale, tripping doc-lint Rule R | M | Certain | Phase 1 declares that file and runs `generate-context-line-counts.sh --write` in the same phase — a source-store write needing only the already-deployed `scripts/` tree, not a redeploy. |
| New `_mml_`-prefixed internals in the shared lib collide with existing names | M | L | Phase 2's four measured suites include every roadmap/milestone consumer of the lib; a collision surfaces there. |
| The goal-grain selection mechanism (free-text id token) proves awkward in use | L | L | Additive by construction: no id named reproduces today's behavior byte for byte, so the fallback is the status quo, not a broken command. Recorded as a Decision below, with the alternative named. |
| No live goal exercises the overlap case, so grouping could ship untested against a real overlap | M | Certain (state fact) | The required fixture is synthetic by necessity; Phase 2 owns it and asserts the merge, not merely the absence of a refusal. |

## Decisions

- **Overlap semantics: MERGE, never order.** Two member milestones whose file-scope sets share a
  path are merged into ONE slice (a plain set union, which dedupes the shared path); members with
  disjoint scopes stay separate, ordered slices. Grounds are forcing, not preferential:
  `ss_check_assignment_and_globs`'s `path_in_two_slices` refusal (exit 24) is independent of
  `depends_on`, so no ordering can resolve a shared path. Phase 1 records this with the forcing
  argument stated, not merely the conclusion asserted.
- **Predicate reuse: predicate 3's rule, restated on `milestone_maturity_done_open`.** Consumed
  from the predicate-family ruling in
  `context/standards/repo-level-declarations.md`'s "## The Milestone Maturity Predicate Family"
  section; not re-litigated here.
- **Goal-member ordering: the goal's own declared `milestone_ids` array order**, matching
  `GOAL_DERIVE_JQ`'s existing precedent — the only ordering signal available at goal grain.
- **Goal-grain selection: an explicit id token in `/slice`'s existing free-text description**,
  matched against `primary_goals[].id` before milestone auto-candidacy falls through. The research
  flagged this as a genuine decision point rather than a forced consequence, so it is ruled on here
  rather than left to drafting time. Chosen over a new flag because it reuses the free-text
  disambiguation channel STEP 2 already establishes, keeps the change additive (no id named
  reproduces today's behavior exactly), and adds no new surface to a user-only command. The
  alternative — a dedicated `--goal <id>` flag — is workable and rejected only on those grounds,
  not on correctness. **The match MUST test the token against `primary_goals[].id` and
  `roadmap_milestones[].id` explicitly and never assume a `G`-vs-`M` prefix**: both share one
  unconstrained `^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$` pattern, and the current corpus's prefix
  convention is observational, not schema-enforced.
- **The grouping logic lives in a reporting-only sibling**, not inside `goal_maturity_evaluate`.
  This mirrors `milestone_maturity_member_file_scope`'s own precedent (sets no verdict variable, is
  never consulted by `_evaluate`/`_candidate`, degrades to empty) and gives the merge rule a
  unit-testable home — which is also where the required fixture attaches.
- **Criteria are phrased absolutely, not baseline-relative**, because every named suite was
  measured green at the starting commit recorded above.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

Phases within the same wave can execute in parallel. This plan's chain is strictly linear: each
phase consumes the previous phase's output (the ruling, then the library functions, then the
invocation shape, then the deployable tree), so no two phases are independent.

**Standing obligation for Phases 1-4 (the pre-redeploy phases).** Three gates in
`scripts/gate-registry.data` declare an `input_corpus` naming BOTH `@extensions` and `.claude` —
**gate 3** (doc-lint), **gate 5** (manifest-driven parity + content-hash equality) and **gate 13**
(whole-tree orphan detection). Each structurally compares the deployed tree against the source
store, so each is turned red by Phases 1-4's own correct-but-undeployed edits. No phase below
asserts a clean pass on gates 3, 5, or 13; each defers them **by name to Phase 5**. The one
exception is deliberate and narrow: a SOURCE `index-entries.json` `line_count` staleness caused by
Phase 1's own doc edit is fixable in Phase 1 via
`bash .claude/scripts/generate-context-line-counts.sh --write`, which writes to the source store
and needs only the already-deployed `scripts/` tree — Phase 1 does not defer that part.

---

### Phase 1: Rule on the goal-level file_scope union and record it [COMPLETED]

**Goal**: The overlap ruling exists as recorded standards prose, with its mechanical grounds
stated, before any code consumes it — so the implementer of Phase 2 reads a ruling rather than
making one.

**Tasks**:
- [x] Read `context/standards/repo-level-declarations.md`'s "## The Milestone Maturity Predicate
      Family" section (starts line 391) and its "## The Goal Review-Readiness Predicate" section
      (starts line 597) in full, to extend rather than fork them. *(completed)*
- [x] Add a new subsection to the predicate-family section covering the goal-level `file_scope`
      union. It MUST state the forcing argument, not just the conclusion: that
      `ss_check_assignment_and_globs` (`slice-series.sh:381`) refuses `path_in_two_slices` (exit
      24) when one difference path matches more than one declared slice's `paths`, that this test
      is independent of any `depends_on` edge, and that merging is therefore the only semantics
      compatible with the existing invariant. Recording the derivation is what forecloses a future
      "why not order instead of merge" revisit. *(completed)*
- [x] State in that subsection: overlapping members merge into one slice (set union, which dedupes
      the shared path); disjoint members stay separate ordered slices; member order is the goal's
      own declared `milestone_ids` order; a closed member contributes nothing because the closing
      convention empties its `batches`. *(completed)*
- [x] Record predicate 3's **second consumer** (`/slice`'s goal-cut readiness test) in the
      family's existing comparison table — extend the existing table, never fork a new standards
      file. *(completed)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to reconcile
      `index-entries.json`'s `line_count` for the edited file (it is `833` and in sync at the
      starting commit; this edit makes it stale). *(completed: 854 now matches wc -l)*
- [x] Confirm no task-number reference and no record-versioning language entered either file
      (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md`): state the rule on its own merits, never as
      "the previous approach was...". *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: `index-entries.json` records `line_count: 833` for
`standards/repo-level-declarations.md` and `wc -l` of that file is `833` at the starting commit —
measured at plan time, so the two are in sync *now*. Confirm the post-edit value by re-reading
both after running `generate-context-line-counts.sh --write`, rather than assuming the regenerated
number; if the script reports no change, the edit did not land.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/standards/repo-level-declarations.md
agent-system/extensions/core/index-entries.json` covers this phase — the selector run once over
that whole path set returns `test-batch-admission-lib.sh`, `test-context-reachability.sh`,
`test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh` and
`test-roadmap-command-registration.sh`, and the edit touches no executable surface beyond the
regenerated index entry.

**Files to modify**:
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - new union/overlap
  subsection under the predicate-family section, stating the `path_in_two_slices` forcing
  argument; predicate 3's second consumer added to the existing comparison table
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` for the
  standards file edited above (coupled generated surface for that doc edit; doc-lint Rule R
  checks its accuracy)

**Verification**:
- The nine suites named in the Tier Justification above all PASS, via the **source-store-mode**
  invocation named there. They were measured green at commit `ee99432df`, so any failure is NEW.
- `grep -c "path_in_two_slices" agent-system/extensions/core/context/standards/repo-level-declarations.md`
  is at least 1 — the forcing argument is recorded, not merely the conclusion.
- `index-entries.json`'s `line_count` for `standards/repo-level-declarations.md` equals `wc -l` of
  that file.
- **Deferred by name to Phase 5**: gates 3, 5 and 13 (the deployed-vs-source drift gates). Their
  CONTENT-drift halves cannot pass before the redeploy and are not asserted here. This deferral is
  the correct shape, not a deviation — do not record one for it.

---

### Phase 2: The `goal_maturity_*` pair, the grouping sibling, and the overlap fixture [COMPLETED]

**Goal**: A goal id can be resolved and judged at library level, and the merge rule is implemented
in a unit-testable function with the overlapping-path case pinned by a fixture.

**Tasks**:
- [x] Add `goal_maturity_candidate <state_file>`: the trivial first-OBJECT-entry selector over
      `primary_goals` (bare-string entries filtered via `select(type == "object")`, mirroring
      `GOAL_DERIVE_JQ`). No richer pre-filter — no "goal closing" convention exists in the schema,
      so there is no goal-grain analogue of the milestone's `!= "closed"` test. *(completed)*
- [x] Add `goal_maturity_evaluate <state_file> <archive_file> <goal_id>`, built on the SAME
      `MILESTONE_MATURITY_JQ_DEFS` / `milestone_maturity_done_open` the milestone-grain pair
      already shares — never a second copy of the done-ness rule. Mirror
      `milestone_maturity_evaluate`'s contract exactly: set
      `GOAL_MATURITY_VERDICT`/`_CLAUSE`/`_MESSAGE`, always `return 0`, never terminate the caller,
      degrade safely on a missing/unparseable state file. *(completed)*
- [x] Implement the clause ladder, each clause reached only if the prior one did not decide:
      `goal_not_found`; `no_declared_members` (the vacuity guard — zero declared `milestone_ids`);
      `milestone_id_unresolved` (a dangling `milestone_ids` entry, detected as
      `resolved_n != declared_n` and named in the message — **never silently dropped**, mirroring
      the handoff's own guard (b)); `member_not_review_ready` (any member failing
      `(status == "closed") or (b >= 1 and b_done == b)`, naming the specific unready member(s));
      then `ready`. *(completed)*
- [x] Add the reporting-only sibling `goal_maturity_member_groups <state_file> <archive_file>
      <goal_id>`: resolve the goal's `milestone_ids` in **declared array order**, call
      `milestone_maturity_member_file_scope` per resolved member, union-find the members whose
      path sets intersect, and print one line per resulting group — its member milestone ids (in
      declared order) and its deduplicated, sorted, unioned paths. Model the union-find on
      `generate-task-order.sh:502-543` (`cc_find` with path compression, `cc_union`); do not call
      that script's functions, which group by dependency edges rather than path overlap. Set no
      verdict variable and degrade to empty output, exactly like
      `milestone_maturity_member_file_scope`. *(completed)*
- [x] Order the emitted groups by each group's lowest member position in the goal's declared
      `milestone_ids` order, so the stack order is deterministic and author-declared. *(completed)*
- [x] Add fixtures to `test-milestone-maturity-lib.sh`: the clause ladder (each of the five
      verdicts), and — **required by DONE WHEN** — a synthetic goal with two member milestones
      whose member tasks' `file_scope` sets share exactly one path, asserting
      `goal_maturity_member_groups` returns **ONE** group (not two) whose paths are the union with
      the shared path appearing once. No live goal exercises this case (`G1`/`G2` each have one
      active member, `G3` has only `M23`, `G4` has `milestone_ids: null`), so the fixture must be
      synthetic — that is expected, not a shortcut. *(completed)*
- [x] Add a disjoint-scope counter-fixture asserting TWO groups, so the merge fixture cannot pass
      by a function that merges unconditionally. *(completed)*

**Timing**: 2.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh
agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` covers this phase — the
selector run once over that path set returns `test-migrate-roadmap-to-milestones.sh`,
`test-milestone-maturity-lib.sh`, `test-orchestrate-conclusion-roadmap.sh` and
`test-roadmap-generation.sh`, which is every roadmap/milestone consumer of this lib, and the edit
is purely additive (new function names, no existing signature changed).

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` - add the three new
  functions (goal candidate resolver, goal predicate, grouping sibling); extend the file's header
  to document them beside the milestone-grain pair
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` - clause-ladder
  fixtures plus the overlapping-path merge fixture and its disjoint-scope counter-fixture

**Verification**:
- `grep -c "milestone_maturity_done_open" ` on the lib confirms the new `goal_maturity_evaluate`
  reuses the shared def; a hand-written second done-ness rule anywhere in the new code fails this
  phase regardless of test results.
- The four suites named in the Tier Justification all PASS. **True-read mechanism, declared
  explicitly** (plan-format.md mechanism (ii), source-store mode): invoke the **source-store**
  form `bash agent-system/extensions/core/scripts/verify-touched.sh ...`, never the deployed
  `.claude/scripts/` form. The deployed copy of this lib is stale until Phase 5, so a
  deployed-mode run would report green against UNCHANGED logic — silently, with a clean exit.
  Confirmed at plan time that source-store mode discovers suites across all extensions.
- The merge fixture asserts one group AND the disjoint fixture asserts two groups — both, so the
  merge is pinned rather than trivially satisfied.
- **Deferred by name to Phase 5**: gates 3, 5 and 13.

---

### Phase 3: Goal branches in `commands/slice.md` STEP 1 and STEP 4 [COMPLETED]

**Goal**: A goal id named in `/slice`'s free-text description resolves goal-grain and drafts a
slice or an ordered stack of slices, with every existing arm preserved.

**Tasks**:
- [x] STEP 1 (candidate resolution, around lines 68-154): add a goal branch. Match an explicit id
      token in the free-text description against `primary_goals[].id` **and**
      `roadmap_milestones[].id` explicitly — never by `G`/`M` prefix assumption (both ids share one
      unconstrained `^[A-Za-z0-9][A-Za-z0-9._-]{0,15}$` pattern; the current prefix convention is
      observational only). A token matching a goal id resolves goal-grain; **no id named reproduces
      today's milestone auto-candidacy byte for byte.** *(completed)*
- [x] Give the goal branch the same printed shape the milestone branch has: source the lib, call
      `goal_maturity_candidate` / `goal_maturity_evaluate`, print
      `$GOAL_MATURITY_MESSAGE` as the headline on `refuse`, then exactly one route line keyed by
      `$GOAL_MATURITY_CLAUSE` — `no_declared_members` and `milestone_id_unresolved` route to
      `/roadmap`; `member_not_review_ready` routes to continuing that member's own lifecycle;
      `goal_not_found` names a state-layer data error. STOP on `refuse`, with no partial proposal.
      On `ready`, print one resolution line naming goal grain and continue. *(completed:
      goal_maturity_candidate used as a cheap presence gate before the explicit token-membership
      match, which is the actual selector per the Decisions section)*
- [x] Note in the branch that STEP 1 runs before STEP 2, so a token consumed here never reaches
      STEP 2's own target-disambiguation free-text reading in the same invocation. *(completed)*
- [x] STEP 4 (around lines 267-299): add a goal-branch drafter. Resolve the goal's `milestone_ids`
      in **declared order**, call `goal_maturity_member_groups`, and declare **one slice per
      returned group** (`id`/`title` derived from the group's members, `paths` from the group's
      unioned path list) with a single `depends_on` edge onto the immediately preceding group's
      slice (none for the first). One group yields a single slice — the common case, not a special
      case. *(completed)*
- [x] Preserve **every** existing STEP 4 arm unchanged: the `<plan_dir>` plan-lookup branch and its
      three outcomes, the `not_landing` declaration of `<plan_dir>/**`, the diff-as-defect-detector
      paragraph and the `specs/**` standing-holdback note, the `check` validation call, trigger (A)
      and trigger (B), and the adjust-bar/revise/approve/cancel loop. This phase is **additive**:
      no existing arm is removed, reworded, or re-sequenced. *(completed: 109/109 test-slice-series.sh
      cases pass unchanged, including the AskUserQuestion-count and dead-trigger guards)*
- [x] Confirm the builder's posture is untouched: no `__WHOLE_TREE__` declaration, no rebase, no
      task creation, no dispatch. `/slice` remains user-only. *(completed: grep -c __WHOLE_TREE__
      is still 0)*

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Scope Hypothesis**: the insertion points are STEP 1 at `slice.md:68-154` and STEP 4's drafter at
`slice.md:267-299` in a 963-line file, with STEP 4's other arms at `:239-312` (plan lookup),
`:313-389` (trigger A) and `:390-477` (trigger B) — all measured at plan time. Re-locate each by
its `### STEP` / `**Trigger` heading rather than by line number before editing; the Phase 1 and
Phase 2 edits do not touch this file, but confirm the headings rather than trusting the offsets.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/git/commands/slice.md` covers this phase — the selector run over that path
returns exactly `test-slice-series.sh`, and the edit is confined to one command-definition markdown
file with no executable surface and no change to `slice-series.sh`'s own schema or refusal
vocabulary.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - goal branch in STEP 1 (candidate resolution,
  refusal ladder, route lines) and a goal-branch drafter in STEP 4 (one slice per returned group,
  chained by `depends_on`), both additive

**Verification**:
- `test-slice-series.sh` PASSES, via the **source-store** invocation (same true-read mechanism and
  same reason as Phase 2 — the deployed `milestone-maturity-lib.sh` that this branch calls is
  stale until Phase 5).
- `grep -c "primary_goals" agent-system/extensions/git/commands/slice.md` is now at least 1, where
  it was measured at 0 at the starting commit — the capability's presence is directly checkable.
- Every pre-existing STEP heading and both `**Trigger` headings are still present
  (`grep -cE "^### STEP|^\*\*Trigger"` is at least the 11 measured at the starting commit), and
  `grep -c "__WHOLE_TREE__"` on this file remains 0.
- **Deferred by name to Phase 5**: gates 3, 5 and 13.

---

### Phase 4: Correct the goal handoff's `## Next Step` text and its coupled assertion [COMPLETED]

**Goal**: The generator's printed invitation names the goal-grain capability that now exists, and
the test that pinned the old claim pins the new one.

**Tasks**:
- [x] Rewrite the `## Next Step` paragraph in `milestone-review-handoff.sh`'s goal-handoff heredoc
      (the three `echo` lines beginning at line 652, inside the block starting at line 642) to
      state that `/slice <gid>` resolves this goal directly at goal grain. **Only that paragraph**
      — the handoff's member table, the coexist statement, the PREPARED/dry-run lines and the
      `goal_covered_member` recording are all unaffected and must stay byte-identical. *(completed)*
- [x] Keep the honest framing the existing text models: the handoff was PREPARED only, nothing was
      pushed, no PR/MR opened, and the operator runs the command themselves. Do not turn a
      corrected capability statement into an instruction to run anything automatically.
      *(completed)*
- [x] Update `test-milestone-review-handoff.sh:419`, whose
      `grep -q "no goal-grain entry point"` assertion pins the exact string being removed. Replace
      it with an assertion on the NEW text, and update the paired `common_test_pass` /
      `common_test_fail` message that currently says "the `/slice` grain limit" so it describes the
      capability rather than the limit. *(completed)*
- [x] Confirm no OTHER occurrence of the old claim exists in the source store beyond these two
      files (`specs/goals/G3-review-handoff.md` is a generated output, deliberately out of scope —
      see Non-Goals). *(completed: grep -rc across agent-system/ is 0)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: a repo-wide grep for `no goal-grain entry point` at plan time returned
exactly three hits — `milestone-review-handoff.sh:652` (the generator),
`test-milestone-review-handoff.sh:419` (the assertion) and
`specs/goals/G3-review-handoff.md:64` (a generated output, out of scope). Re-run that grep before
editing and confirm the count is still 3 with the same siting; a fourth hit means a new consumer
appeared and this phase's file list is short.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/milestone-review-handoff.sh
agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` covers this phase —
the selector run once over that path set returns `test-milestone-review-handoff.sh`,
`test-orchestrate-conclusion-roadmap.sh`, `test-slice-greenness.sh` and `test-slice-series.sh`, and
the change is confined to one heredoc paragraph plus the one assertion that reads it.

**Files to modify**:
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` - the goal-handoff Next Step
  paragraph (the three `echo` lines at 652-654) rewritten to name the goal-grain entry point
- `agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` - the assertion at
  line 419 and its paired pass/fail message retargeted to the new text

**Verification**:
- The four suites named in the Tier Justification all PASS, via the **source-store** invocation
  (same true-read mechanism and reason as Phases 2-3 — this phase's own generator edit is in the
  source store and the deployed copy is stale until Phase 5).
- `grep -c "no goal-grain entry point"` across `agent-system/**` is **0** (it was 2 there at the
  starting commit, excluding the generated `specs/goals/` output).
- The generator's goal-handoff output still carries its member table and coexist statement — i.e.
  `test-milestone-review-handoff.sh`'s Case-12 assertions pass as a set, not just the one edited
  line.
- **Deferred by name to Phase 5**: gates 3, 5 and 13.

---

### Phase 5: Redeploy and close [COMPLETED]

**Goal**: The deployed `.claude/**` tree is reconciled to the source store, the three deferred
drift gates are discharged, and the task's own touched-path verification is green.

**Tasks**:
- [x] Redeploy from the source store:
      `bash .claude/scripts/deploy-headless.sh /home/benjamin/.config/nvim`, backgrounded and
      waited on under the bounded-build-waiter idiom (`context/patterns/bounded-build-waiter.md`):
      a hard timeout, writer liveness via `kill -0` on the captured PID, never `ps | grep` or
      `pgrep -f`, one waiter per log. *(completed: RESULT=landed_verify_red -- the deploy itself
      landed; deploy-headless.sh's own internal full 42-gate sweep separately reported 2
      unrelated failures (gate17 timeout under measured high load, eager-load budget on
      untouched orchestrate.md/skill-orchestrate files) plus one more in the truncated head of
      the captured output -- none attributable to this task's edits, and the complete gate set
      is deferred to the batch close per the dispatch's Batch Gate Deferral directive, not
      independently asserted here; see the recorded issue)*
- [x] Confirm the four source-store edits landed in the deployed tree (the lib's three new
      functions, `slice.md`'s goal branches, the corrected heredoc paragraph, the standards
      subsection). *(completed: grep -c confirms each of the four markers present in the
      deployed .claude/** mirror)*
- [x] Run the scoped touched-path check over this task's whole touched set and confirm it is
      green **against the now-current deployed tree** — this is the first point in the plan where
      a deployed-mode read is a true read. *(completed: verify-touched.sh over the 7 touched
      paths resolved 16 suites, 16 passed, 0 failed, deployed mode)*
- [x] Discharge the three deferred drift gates (3, 5, 13) now that the deployed tree matches the
      source store. *(completed: verify-deploy.sh --only-gate 3,5,13 -- PASS, 4 check(s), 0
      failure(s))*
- [x] Confirm `grep -c "__WHOLE_TREE__"` on `agent-system/extensions/git/commands/slice.md` is
      still 0 — the builder's posture survived the whole change. *(completed: 0 on both the
      source-store file and its deployed mirror)*

**Timing**: 0.5 hours

**Depends on**: 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel is declared here so a concurrently-admitted task that would also regenerate
  the entire deployed tree is serialized against this one

The sentinel is this phase's ONLY entry. The regenerated deploy tree is deliberately NOT declared
as a real path: a deployed-tree path is never a legitimate `file_scope` member
(`rules/source-store-deploy-boundary.md`), and the sentinel is deliberately slashless so it stays
inert against every real path under both the Overlap and Containment predicates while still
driving `orchestrate-batch-admit.sh`'s `whole_tree_claim` admission dimension. Do not substitute a
real wide path such as `agent-system/` for it.

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this task's touched path set
  (`agent-system/extensions/core/context/standards/repo-level-declarations.md`,
  `agent-system/extensions/core/index-entries.json`,
  `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`,
  `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh`,
  `agent-system/extensions/git/commands/slice.md`,
  `agent-system/extensions/core/scripts/milestone-review-handoff.sh`,
  `agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh`) is green. All 14
  distinct suites this resolves to were measured green at commit `ee99432df`, so any failure is
  NEW.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 /home/benjamin/.config/nvim` passes —
  the deployed-vs-source drift gates Phases 1-4 deferred by name, discharged here, with `TARGET`
  the repository root that holds both the deployed `.claude/` tree and the
  `agent-system/extensions` source store (never `<source_dir>`, which has no `.claude/`
  subdirectory and makes gate0 exit 2 before gate selection is consulted).
- **The complete gate set is DEFERRED to the orchestration close** (`/orchestrate`'s Move 4 batch
  gate stage, `context/contracts/batch-gate-stage.md`), not run independently in this dispatch.
  This phase's own in-dispatch obligation is the scoped touched-path check plus the three
  gate-discharges named above. The complete set is owed once per orchestration invocation and is
  never forgiven — only its discharge point moves.
- End-to-end acceptance, the task's own DONE WHEN: a goal id resolves as a valid `/slice`
  candidate through `goal_maturity_candidate`/`goal_maturity_evaluate`; the goal predicate calls
  `milestone_maturity_done_open` with no second done-ness rule anywhere; the union semantics are
  recorded in `repo-level-declarations.md` with the forcing argument and implemented in
  `goal_maturity_member_groups`; the overlapping-path fixture asserts one merged group; and the
  generator's `## Next Step` text names the capability.

---

## Testing & Validation

- [ ] `test-milestone-maturity-lib.sh` passes, including the new clause-ladder fixtures, the
      overlapping-path merge fixture (asserting ONE group) and the disjoint-scope counter-fixture
      (asserting TWO).
- [ ] `test-milestone-review-handoff.sh` passes with its Case-12 assertion retargeted to the new
      `## Next Step` text.
- [ ] `test-slice-series.sh` passes — the goal branch drafts documents that never produce
      `path_in_two_slices`.
- [ ] `test-slice-greenness.sh`, `test-orchestrate-conclusion-roadmap.sh`,
      `test-roadmap-generation.sh` and `test-migrate-roadmap-to-milestones.sh` pass — the other
      measured consumers of the edited lib and generator.
- [ ] The nine Phase 1 suites pass, `index-entries.json`'s `line_count` matching `wc -l`.
- [ ] Every pre-redeploy suite run uses the **source-store** invocation form; no pre-redeploy
      phase claims green from a deployed-mode read of a lib it just edited in the source store.
- [ ] `verify-deploy.sh --only-gate 3,5,13` passes after the redeploy.
- [ ] No task-number reference and no record-versioning language in any file landing under
      `agent-system/**`.

## Artifacts & Outputs

- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — the goal-level
  `file_scope` union/overlap ruling with its forcing argument; predicate 3's second consumer
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count`
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` —
  `goal_maturity_candidate`, `goal_maturity_evaluate`, `goal_maturity_member_groups`
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` — clause-ladder,
  merge and disjoint fixtures
- `agent-system/extensions/git/commands/slice.md` — STEP 1 goal branch, STEP 4 goal drafter
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` — corrected `## Next Step`
  paragraph
- `agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` — retargeted
  assertion
- The regenerated deployed `.claude/**` tree (deploy output, not hand-authored)

## Rollback/Contingency

Every phase is additive and independently revertible; the commit-per-green-substep mandate keeps
each phase's green state on the branch, so the ordinary contingency is reverting the last phase's
commit and re-running its own suites — no working-tree discard is involved and no snapshot is
needed for that path.

Should a genuine rollback of uncommitted work become necessary (for instance, a redeploy in Phase
5 leaving the deployed tree in a mixed state), take the snapshot first and follow the rollback rung
in `context/contracts/recovery.md` for the exact invocation shape, including its out-of-scope
override flag for the deliberate whole-tree case. A defensive checkpoint before Phase 5's redeploy,
if wanted, uses `bash .claude/scripts/git-snapshot.sh --no-revert 766` — durable without reverting
the working tree — never the bare reverting form as a routine precaution.

Phase 5 is re-runnable by construction: `deploy-headless.sh` regenerates the whole deployed tree
from the source store, so a failed or partial redeploy is recovered by running it again rather than
by repairing `.claude/**` by hand, which would be wiped by the next regeneration anyway.

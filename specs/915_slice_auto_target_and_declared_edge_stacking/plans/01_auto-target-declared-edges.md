# Implementation Plan: Task #915

- **Task**: 915 - slice_auto_target_and_declared_edge_stacking
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Research Inputs**: None (no research report; stored route verdict is `light_plan`, and the
  description carries the defect, the work list and the acceptance bar)
- **Artifacts**: plans/01_auto-target-declared-edges.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Two standing operator answers are retyped into `/slice` by hand every run: resolve the target
without asking, and stack only where a slice genuinely builds on an earlier one. Both are text
defects in one file, `agent-system/extensions/git/commands/slice.md`; `slice-series.sh` needs no
change, since its check codes and the proposal table's `depends on` column already admit
independent slices. The edit sites share one file and carry no ordering edge among them, so they
are one phase, not three, followed by a redeploy.

Two facts from reading the edit target shape the phases.

**Part (1) is almost entirely landed.** STEP 2 already carries a **Single-candidate
print-and-continue** paragraph (commit `9a2475c5c`) implementing exactly the described
conditional: no in-flight series for this work ref, exactly one selectable candidate,
non-ancestor and empty-difference candidates excluded from that count, question still asked when
the set is empty or holds two or more. The description was authored against the earlier text. The
real residual is presentational: the unconditional `Ask via AskUserQuestion:` imperative and its
JSON block sit *above* both suppression rules, so an agent executing STEP 2 top-to-bottom asks
and only then reads the rule that would have suppressed the question. Part (1) narrows to
reordering STEP 2's own text — never to re-implementing a landed rule.

**A missing edge is already backstopped.** `slice-greenness.sh`'s `[UNDECLARED-DEPENDENCY]`
classification, surfaced as its own named line in STEP 6, already covers the case a
dependency-minimal rule can produce.

## Decisions

**Array position is not a dependency declaration.** The description's rule admits two carriers — a
member task's recorded edge, "or the milestone/goal layer declares that order". Read against
`roadmap-format.md` ("Array position is order, for milestones and for the batches inside one. No
priority field exists"), the second clause would make every array position a declared order and
collapse the rule back into the blind chain it removes. Resolved: array position is render and
series order only; the sole carrier today is a task's own `dependencies[]`, read from
`active_projects[]` and the archive's flattened arrays — the two stores
`milestone_maturity_member_file_scope` already reads, both of which retain the field.

**`26` stays impossible, `27` does not.** `depends_on_unknown` remains impossible for a new
reason: an edge is declared only when its predecessor milestone is itself included in *this*
draft. `depends_on_cycle` genuinely becomes reachable — a task in milestone A depending on a task
in B while a different task in B depends on a different task in A is acyclic at the task layer but
a two-cycle once projected onto milestones. `27` therefore moves into the reachable set, where
`check` already detects it (exit 27, covered by `test-slice-series.sh`) and trigger (A)'s existing
shared loop already handles the refusal. No cycle detector is added to the command.

**`slice-landing-modes.md` is not edited.** Its dependent-chain paragraph is conditional and
stays true; only how often the drafter *produces* a chain changes. Its `index-entries.json`
summary was read against the new behaviour and needs no change either. STEP 5's sentence is
amended rather than deleted: the description asks for the new shape to be stated, not for the
conditional fact to be dropped.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: The conditional question and the declared edge [COMPLETED]

**Goal**: `slice.md` asks for a target only when it is genuinely ambiguous, declares a
`depends_on` edge only where a task-layer dependency crosses a milestone boundary, and carries the
two consequence statements that change with it.

**Tasks**:
- [x] **STEP 2 reordering.** State the resolution-first shape above the `Ask via AskUserQuestion:`
      block and make that imperative conditional ("ask only when neither suppression rule above
      applies"). Keep both existing suppression paragraphs (free-text match, single-candidate
      print-and-continue) as the normative rules they already are — do not restate, renumber, or
      reword their conditions. *(completed)*
- [x] **Milestone-grain edge rule.** Replace "`depends_on` naming only the slice immediately before
      it in this series order (none for the first included slice)" with: declare an edge from slice
      B to slice A only when some member task of B's milestone carries, in its own recorded
      `dependencies[]`, a predecessor that is a member task of A's milestone *and* A's milestone is
      itself included in this draft. Name the two stores the edge is read from, give member
      enumeration as the `batches[].task_ids` union it already is, and state that series position
      alone is never such a declaration. Otherwise no edge: the slice opens against the target.
      *(completed)*
- [x] **Goal-grain edge rule.** Same rule for the goal branch's "`depends_on` naming only the
      **immediately preceding group's** slice", with the one adjustment its grain needs:
      `goal_maturity_member_groups` returns groups of *milestone* ids, so an edge from group B to
      group A holds when a member task of any milestone in B depends on a member task of any
      milestone in A. Keep the branch's "different grouping INPUT, never a different grouping
      POLICY" framing — both branches now share one policy. *(completed)*
- [x] **The `26`/`27` restatement.** Rewrite the bullet claiming both codes are "impossible by
      construction ... at most one `depends_on` edge per slice" per Decisions above, and extend the
      "All three reachable codes are task-*declaration* data-quality problems" sentence to four,
      routing the mutual cross-milestone edge pair to the same STEP 4b prep-task remedy as
      `24`/`25`/`36`. *(completed: also updated trigger (A)'s "reachable refusal set" sentence to
      list 27, since that sentence makes the same now-superseded claim)*
- [x] **STEP 5 retarget shape.** Amend the dependent-chain cost paragraph so the printed count is
      the number of slices carrying a declared edge whose predecessor is still unmerged — at most
      one retarget per declared edge, commonly zero — rather than `n-1` for every series of `n`
      slices. Leave the conditional fact and the "print this cost, with the actual count for this
      series" instruction intact. *(completed)*
- [x] Leave STEP 4c's append-arm stacking and the commit-cut branch's no-edges rule untouched (see
      Non-Goals). *(confirmed untouched)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-suite-selection-dual-copy.sh`
is `suite_selection_select`'s verbatim output over this phase's whole declared `Files to modify`
set, called once over the set rather than per path.

**Scope Hypothesis**: no static assertion in `test-slice-series.sh` or `test-slice-greenness.sh`
keys on the chain prose this phase removes — a grep over both returned only `depends_on` fixture
JSON and exit-code assertions (`26`, `27`), nothing over the drafter's "immediately preceding" /
"impossible by construction" text. Confirm at implementation time by re-grepping both files at
HEAD for `immediately preceding`, `impossible by construction` and `nine retargets`; if an
assertion does key on removed text, amend it in this same phase (its path is declared below for
exactly that contingency), never deferred.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - STEP 2's conditional and ordering; both
  drafter branches' `depends_on` rule; the `26`/`27` bound and the reachable-code sentence; STEP
  5's retarget accounting
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - contingency only, if the
  Scope Hypothesis proves wrong and a static assertion keys on removed text

**Verification**:
- The suite set named in `Tier Justification` shows no failure not already present at HEAD.
  Measure at HEAD at implementation time and phrase the comparison against that measurement — this
  is a `light` plan and no baseline was taken at plan time.
- **A pre-redeploy suite run cannot see this phase's new text.** Both slice suites resolve their
  `commands/slice.md` subject deploy-tree-first, so until Phase 2 lands they read the OLD deployed
  copy. The run above attests only that nothing else regressed; the new text's own static coverage
  is meaningful from Phase 2 onward, where it is re-run.
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4
  /home/benjamin/.config/nvim` — the source-store-repository `TARGET` form (this root holds both a
  deployed `.claude/` tree and `agent-system/extensions`), covering doc-lint and the
  task-reference lint over the edited markdown.
- Gate 5 (manifest parity and content-hash equality) is DEFERRED BY NAME to Phase 2, which
  declares `__WHOLE_TREE__`; it necessarily goes red the moment a source-store file is edited, so a
  clean pass on it is not a criterion here.
- A read-through confirming STEP 2's question block is reached only through an explicit condition
  and that neither drafter branch names series position as an edge source.

---

### Phase 2: Redeploy and close [COMPLETED]

**Goal**: the deployed `.claude/**` tree carries Phase 1's text and the deferred drift gate is
clean.

**Tasks**:
- [x] Redeploy: `bash .claude/scripts/deploy-headless.sh`. *(completed: RESULT=landed_verify_clean,
      43/43 checks passed)*
- [x] Confirm `diff -q .claude/commands/slice.md agent-system/extensions/git/commands/slice.md`
      reports no difference — the first point in this plan at which reading the deployed copy is
      meaningful. *(completed: confirmed no difference)*
- [x] Re-run Phase 1's `Tier Justification` suite set now that the deployed subject carries the new
      text, so the deploy-tree-first static assertions actually exercise it. *(completed: 6/7
      suites pass; the 7th, test-batch-admission-lib.sh, fails only its pre-existing/environmental
      case (21e) subprocess-count flake, unrelated to this task's edits and present before this
      task's phases ran -- see progress file and issues.jsonl)*
- [x] Confirm gate 5 is clean, closing the drift Phase 1 deferred here:
      `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 5 --skip-unchanged`.
      *(completed: PASS -- 1 check(s), 0 failure(s))*
- [x] Record the redeploy digest in `.claude-extensions.json` only if `deploy-headless.sh` does not
      write it itself (it normally does, updating `source_content_digest` and `source_git_head`).
      *(confirmed: deploy-headless.sh wrote it itself; no separate hand-edit needed)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration: the deploy script rewrites the entire deployed tree,
  so this phase serializes against any other task that would do the same
- `.claude-extensions.json` - the redeploy digest, if the deploy path does not write it itself

**Verification**:
- The scoped touched-path check over this task's own edits:
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md
  .claude-extensions.json` (adding the test path if Phase 1's contingency was taken), against the
  now-redeployed tree.
- Gate 5 clean, per the task above.
- The complete gate set is DEFERRED to the orchestration close (Move 4), which owns the
  once-per-invocation full battery. This phase invokes no independent full battery as its own
  criterion; `deploy-headless.sh`'s built-in post-deploy verification is part of landing the
  deploy, not a second sweep.

---

## Goals & Non-Goals

**Goals**: an unambiguous work ref prints its resolved target and proposes with no question asked;
the proposal table shows `-` under `depends on` for every slice whose milestone members declare no
edge; the two statements the edge rule invalidates are restated honestly in the same file.

**Non-Goals**: `scripts/slice-series.sh` (read-only by the description's ruling); STEP 4c's
append-arm stacking (an appended slice is cut from a tip already containing the series' earlier
slices, so its edge is separately motivated by `ss_resolve_unmerged_base`); the commit-cut branch,
which already declares no edges; `context/contracts/slice-landing-modes.md` and its index summary
(see Decisions); any new cycle detector in the command.

## Testing & Validation

- [ ] The `Tier Justification` suite set shows no failure absent at HEAD, both before (Phase 1) and
      after (Phase 2) the redeploy.
- [ ] Gates 3 and 4 pass over the edited markdown; gate 5 is clean after the redeploy.
- [ ] `diff -q` confirms the deployed `slice.md` matches its source-store original.
- [ ] A read-through confirms STEP 2's question is conditional and neither drafter branch names
      series position as an edge source.

## Rollback/Contingency

Both phases are text edits plus a regeneration, each committed separately. Reverting means
`git revert` of the phase commit followed by a re-run of `deploy-headless.sh`; no working-tree
discard is involved, so no snapshot-then-rollback recipe applies. If the edge rule proves wrong in
practice, the operator's route is already documented: amend the series document's `depends_on` and
re-run `/slice`.

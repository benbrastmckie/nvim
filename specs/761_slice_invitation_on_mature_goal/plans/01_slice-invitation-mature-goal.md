# Implementation Plan: Task #761

- **Task**: 761 - Slice invitation on a mature goal
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: 759 (structured goals with derived maturity, landed), 760 (maturity gate evidence check, landed)
- **Research Inputs**: `specs/761_slice_invitation_on_mature_goal/reports/01_slice-invitation-mature-goal.md`
- **Artifacts**: plans/01_slice-invitation-mature-goal.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`scripts/milestone-review-handoff.sh` already prepares-and-invites on a milestone's
batch-done transition; nothing fires at goal grain, which is the coarser and more valuable
moment because a goal spans several milestones and is what the operator ranks by. This plan
extends that same script with a second loop over `primary_goals`, keyed to a new and separately
named predicate — *goal review-readiness* — drafts `specs/goals/<gid>-review-handoff.md`,
carries (never gates on) the gate-evidence verdict for the goal and each member, and limits each
pass to exactly one printed `/slice` invitation. Six phases: schema and residue classification
first, then the goal loop, then verdict rendering, then the printed-invitation rule, then the
written-down decision record, then the redeploy that discharges the deferred drift gates.

### Research Integration

Eight decisions from the research report are carried into phases verbatim and are not re-derived
here: the trigger must be a second predicate rather than 759's rendered maturity (because the
roadmap closing convention empties a closed milestone's `batches`, so a closed-based trigger
could list no task at all); member review-readiness needs the `closed` disjunct; goal and
milestone handoffs coexist and the duplicate rule governs what is *printed*; the goal handoff
cites member handoffs by path for work it cannot list; the `/slice` line is kept with its grain
stated; verdicts come from sourcing `lib/gate-evidence-lib.sh` rather than shelling out to the
whole-corpus CLI; `specs/goals/<gid>-review-handoff.md` is the landing path; and the goal gets
its own `review` object. Recommendation 9 (extending `/slice` itself) is deliberately NOT folded
in — it lives in another extension and nothing in DONE WHEN requires it.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no roadmap flag was
set, so no roadmap consultation was performed and no roadmap phases are included.

## Premise Re-Validation

Every trigger-class line the dispatch extracted was checked against live state and the prior
research artifact. All four confirm the description unchanged; nothing was found stale.

| Dispatch claim | Check run | Result |
|---|---|---|
| Source store is the edit target (`agent-system/extensions/core/**`), redeploy via `deploy-headless.sh` | `jq -r '.extensions.core.source_dir' .claude-extensions.json`; `find -name deploy-headless.sh` | CONFIRMED — `source_dir` is `/home/benjamin/.config/nvim/agent-system/extensions/core`; the deploy entry point resolves at `.claude/scripts/deploy-headless.sh` |
| `milestone-review-handoff.sh`'s whole mechanism already exists and must not be rebuilt | read the script (332 lines) and its suite (380 lines) | CONFIRMED — the monotonic `none -> prepared` guard, `resolve_integration_branch`, `proof_for_task`, `task_review_line`, the drafted `specs/milestones/<id>-review-handoff.md`, the printed `/slice` line, and the `PREPARED:` stdout contract are all present and untouched by this plan |
| The gate-evidence check is advisory by its own record and must not be promoted to blocking | read `lib/gate-evidence-lib.sh` header and `repo-level-declarations.md`'s Gate Strength section | CONFIRMED — the library is sourced-never-executed, calls no `exit`, and produces exactly three verdicts; the standards file states advisory-only |
| Fixtures must pin four cases, and the suite's no-push assertion must still pass | read `test-milestone-review-handoff.sh` Cases 10 and 11 | CONFIRMED — Case 10 greps the script for push-shaped calls, filtering only comments at column 0 and the literal `NEVER CALLS`; Case 11 forbids any `review.ref` occurrence. Both constrain this plan's new code and are reflected in the phases below |

Supporting live figures, re-derived rather than carried: all 8 closed milestones (`M5`, `M6`,
`M8`, `M9`, `M10`, `M11`, `M15`, `M16`) declare zero batches; `G1` -> `M5, M9, M10, M8, M4`,
`G2` -> `M15, M6, M17`, `G3` -> `M23`, `G4` -> no `milestone_ids` and no `gate`; no goal carries
a `review` key today; `definitions.roadmapGoalEntry` has no `review` property and declares
`additionalProperties: false`; `specs/goals/` does not exist and is not gitignored
(`git check-ignore` exits 1).

## Recorded Baseline (starting commit `d4fd31e9db10a07ee481144eb8550b565785e7b1`)

Measured at plan time so the implementer compares against a number this plan committed to.
**Every gate this plan's criteria name is GREEN at the starting commit**, so the criteria below
are phrased absolutely rather than baseline-relative — which is the correct and preferred shape
exactly when the named gate is green.

| Gate / suite | Invocation measured | Baseline |
|---|---|---|
| `test-milestone-review-handoff.sh` | deployed copy, and `bash agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` | 21 passed, 0 failed (both) |
| `test-orchestrate-conclusion-roadmap.sh` | deployed copy, and source-store copy under `CORE_TEST_SUBJECT_MODE=source-store` | 65 passed, 0 failed (both) |
| `test-check-working-tree-residue.sh` | explicit `bash <path>`, deployed and source-store-mode | 16 passed, 0 failed (both) |
| `test-validate-state.sh` | deployed copy | 116 passed, 0 failed |
| Phase 1's 18-suite narrowed pass | `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only <18>` | 17 passed, 0 failed, 1 skipped, 18 total |
| Phase 5's 9-suite narrowed pass | same form, 9 suites | 9 passed, 0 failed |
| Phases 2-4's three remaining selector suites | `bash .claude/scripts/tests/run-all.sh --quiet --only test-slice-greenness.sh,test-slice-series.sh,test-orchestrate-recap.sh` (default mode) | 3 passed, 0 failed |
| `test-check-gate-evidence.sh` (Phase 3's set) | deployed copy | 30 passed, 0 failed |
| `test-gate-evidence-lib.sh` (Phase 3's set) | deployed copy | 29 passed, 0 failed |
| `validate-state.sh` | `bash .claude/scripts/validate-state.sh` | PASS — 13 passed, 10 warnings, 0 failed |
| Doc-lint + task-reference lint | `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` | PASS — 3 checks, 0 failures |

### Two measured gate collisions the phases below are written around

1. **`verify-touched.sh` resolves the DEPLOYED `run-all.sh` first** (its own DUAL-MODE header:
   deployed mirror before source-store copy), so naming it as a pre-redeploy in-phase check
   would execute the *stale* deployed suites against source-store edits. Phases 1-5 therefore
   name the source-store `run-all.sh --only` form, or the source-store suite file directly.
   Phase 6 — after the redeploy — is the first phase where `verify-touched.sh` is a true read.
2. **A blanket `CORE_TEST_SUBJECT_MODE=source-store` override is not safe across every selected
   suite.** `test-slice-greenness.sh` (git extension) fails under it with
   `ERROR: deploy-root-guard.sh not found alongside resolved slice-greenness.sh` — a core script
   absent from the git extension's source store — while being green 41/0 in default mode. The
   override is therefore scoped PER SUITE below, never per phase.

Separately and pre-existing, not this task's defect: `test-check-working-tree-residue.sh` carries
no exec bit in either tree, so `run-all.sh` SKIPS it with its own
`not executable (exec-bit regression?)` notice. Phase 1 invokes it explicitly as `bash <path>`
instead of relying on battery discovery.

## Goals & Non-Goals

**Goals**:
- A goal's review-readiness transition prepares exactly one invitation, carrying its own and
  each member milestone's gate verdict as rendered evidence.
- Duplicate invitations for one body of work are prevented by a stated, written-down rule.
- Ruling R8's prepare-only posture is intact: nothing pushes, opens a PR/MR, or mints a push
  grant, and the suite's static no-push assertion still passes.
- Fixtures pin a goal maturing with all gates met, with a gate unmet, with a gate
  cannot-determine, and a milestone maturing alone with no goal naming it.
- The two distinct goal predicates (rendered maturity vs. review-readiness) are written down
  with their grounds, so the divergence reads as a decision rather than a bug.

**Non-Goals**:
- Extending `/slice` with a goal-grain entry point. It resolves only through
  `milestone_maturity_candidate`, lives in the git extension, and is recorded as a follow-up.
- Changing `roadmap-integration.sh`'s `goal_render` or 759's rendered maturity definition.
- Changing `orchestrate-conclusion-roadmap.sh` itself — the `PREPARED:` stdout extension is
  additive and that script's existing parse already picks goal paths up.
- Introducing a shared gate-verdict cache. The duplicated probe execution is disclosed, not
  optimized away.
- Fixing the pre-existing `test-check-working-tree-residue.sh` exec-bit gap.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The two goal predicates get confused and someone "fixes" the divergence by unifying them | H | M | Never use the word "maturity" for the trigger; Phase 5 writes the grounds into both the script header and the standards file, with the live figure (8 of 8 closed milestones declare zero batches) |
| The carried gate verdict quietly becomes a gate | H | M | Phase 3 places the verdict fetch structurally after the last `continue`, plus a static test asserting no `continue`/`return`/`exit` between the fetch and the loop end, plus behavioural `unmet`/`cannot-determine` fixtures asserting the handoff IS prepared |
| The operator reads the goal `/slice` line as a goal-grain cut | M | H | One explicit sentence in the handoff's `## Next Step`, and the same statement in Phase 5's standards section with the follow-up named |
| The no-push static assertion fails on new comment text | M | M | Every new comment mentioning a push-shaped command stays at column 0 in the header, never indented inside a loop body (the filter drops only column-0 comments); the suite runs at the end of each of Phases 2-4 |
| A goal handoff lists nothing useful because most members closed long ago (live `G1` would list only `M4`'s tasks) | M | H | Inherent to the data, not the design. The `## Already Prepared` section converts it from a silent gap into a stated one, and names the `M15`-shaped case (closed, `review.state: "none"`, no handoff file) where even the citation is unavailable |
| `test-orchestrate-conclusion-roadmap.sh` Case H's exact-set path assertion breaks on a mixed pass | M | M | Phase 4 treats it as a planned, expected test update, and checks first whether Case H's own fixture declares any `primary_goals` (if not, a new case is the correct home rather than an edit to Case H) |
| `/roadmap` clobbers the new goal `review` field | M | M | Phase 5 reads `agents/roadmap-agent.md`'s goal-authoring guidance and adds the preserve-`review` instruction; the risk is an implementation-time check, not a settled finding |
| A goal id collides with a milestone id and overwrites that milestone's handoff | H | L | `specs/goals/` is the landing path precisely to make the collision structurally impossible; `specs/milestones/<goal_id>-...` is rejected on this ground |
| Probe execution doubles at the conclusion stage | L | H | Bounded to `1 + |milestone_ids|` (at most 6 on live data) under the library's own 30 s cap; disclosed in the script header |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 2, 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |

Phases within the same wave can execute in parallel. This plan is fully serial: Phases 2, 3 and
4 all edit the same two files, so they are sequenced deliberately rather than parallelized.

---

### Phase 1: Goal `review` Schema Property and `specs/goals/` Residue Classification [COMPLETED]

**Goal**: make the state write Phase 2 performs schema-valid, and make the new handoff path a
classified, committable durable artifact rather than unclassified residue noise at every
conclusion stage.

**Tasks**:
- [x] Add a `review` property to `definitions.roadmapGoalEntry` in
      `agent-system/extensions/core/context/schemas/state-schema.json`, mirroring
      `roadmapMilestoneEntry.review`: `required: ["state"]`, the same six-value `state` enum
      (`none|prepared|in_review|changes_requested|approved|merged`), optional `request` and
      `updated`, `additionalProperties: false`. **Omit `ref`** — the handoff suite's Case 11
      static check forbids any `review.ref` occurrence in the script and no goal-level ref
      exists. *(completed: required [state], six-value enum, no ref, additionalProperties false)*
- [x] Confirm `roadmapGoalEntry` still declares `additionalProperties: false` after the edit
      (without it the new property is meaningless) and that the file parses. *(completed: additionalProperties false confirmed, jq -e parses)*
- [x] In `agent-system/extensions/core/scripts/check-working-tree-residue.sh`: widen the Class B
      path regex (currently `^specs/milestones/[^/]+-review-handoff\.md$`, line 146) to
      `^specs/(milestones|goals)/[^/]+-review-handoff\.md$`; add the whole-untracked-directory
      case for `specs/goals/` beside the `specs/milestones/` case (line 152); add `"goals"` to
      `DURABLE_TRACKED_SHAPES` (around line 269) with the same trailing-comment shape its
      neighbours use; update the `class-b` description comment (line 31) to name both paths. *(completed: all four touchpoints widened)*
- [x] Add a Class Table row to
      `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` for
      `specs/goals/{gid}-review-handoff.md`, mirroring the existing
      `specs/milestones/{mid}-review-handoff.md` row (line 77): same writer, same
      operator-consumes-directly reading, same never-cleaned lifetime, same durable-provenance
      commit site. *(completed)*
- [x] Add the goal-path clause to
      `agent-system/extensions/core/context/standards/working-tree-residue-disposition.md`'s
      Class B row (line 26), stating that the same disposition and the same second commit site
      cover `specs/goals/<gid>-review-handoff.md`. *(completed)*
- [x] Reconcile `index-entries.json`'s `line_count` for the two edited `context/standards/**`
      files by running `bash .claude/scripts/generate-context-line-counts.sh --write` (it writes
      to the source store and needs only the already-deployed `scripts/` tree, which this task
      has not edited — so it is a true read even before the redeploy). *(completed: 2 changed, both this phase's standards files)*
- [x] Grep this phase's new `+` lines for the `no longer`/`previously`/`formerly`/`used to`/
      `supersedes`/`withdrawn` phrasing family and for task-number references before committing.
      Both rules are advisory prose under `agent-system/**` with no write-time hook. *(completed: no hits in either family)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Scope Hypothesis**: the residue classifier has exactly four touchpoints (the `class-b`
description comment at line 31, the path regex at line 146, the whole-untracked-directory case at
line 152, and `DURABLE_TRACKED_SHAPES` around line 269), and the two standards files one row
each. Confirm before editing by running
`grep -n 'milestones\|DURABLE_TRACKED_SHAPES' agent-system/extensions/core/scripts/check-working-tree-residue.sh`
and `grep -n 'review-handoff' <both standards files>` and reconciling the hit list against
four and two respectively; if the hit count differs, widen the edit rather than keeping the
assumption.

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-assess-repo-health.sh,test-audit-task-proposals.sh,test-check-working-tree-residue.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-handoff-dispatch-identity.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lint-postflight-boundary.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh,test-runtime-file-tracking.sh,test-session-runtime-files.sh,test-status-vocabulary.sh,test-validate-state.sh` — the selector's exact single-call output for this phase's whole declared path set — covers the schema's enumerated consumers (`test-validate-state.sh`, `test-index-entries-schema.sh`) and the residue classifier's own suite, which is the full one-hop dependent set of this phase's edits.

**Files to modify**:
- `agent-system/extensions/core/context/schemas/state-schema.json` - add `review` to `roadmapGoalEntry`
- `agent-system/extensions/core/scripts/check-working-tree-residue.sh` - four Class B / durable-shape touchpoints widened to `specs/goals/`
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - new Class Table row for the goal handoff path
- `agent-system/extensions/core/context/standards/working-tree-residue-disposition.md` - Class B row names the goal path
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the two edited `context/standards/**` files' `line_count` values move with this phase's prose edits, and are reconciled in this same phase

**True-read declaration**: this phase edits source-store copies whose deployed mirrors are stale
until Phase 6, so every suite below runs from the source store, with
`CORE_TEST_SUBJECT_MODE=source-store` where the suite resolves its subject deploy-tree-first —
mechanism (ii), invoking the source store's own edited copy directly.

**Verification**:
- `jq -e . agent-system/extensions/core/context/schemas/state-schema.json` exits 0, and
  `jq -e '.definitions.roadmapGoalEntry.properties.review.required == ["state"] and .definitions.roadmapGoalEntry.additionalProperties == false and (.definitions.roadmapGoalEntry.properties.review.properties | has("ref") | not)'`
  exits 0.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-check-working-tree-residue.sh`
  reports 0 failed (invoked explicitly, because `run-all.sh` SKIPS this suite for the
  pre-existing exec-bit gap recorded above). Absolute criterion: baseline 16 passed, 0 failed.
- The 18-suite narrowed pass named in **Tier Justification** reports 0 failed. Absolute
  criterion: baseline 17 passed, 0 failed, 1 skipped, 18 total.
- A hand-made `specs/goals/G0-review-handoff.md` is reported as Class B (not as unclassified
  residue) by `bash agent-system/extensions/core/scripts/check-working-tree-residue.sh`; remove
  the probe file afterwards.
- **Deferred by name**: the deployed-vs-source drift gates — gates 3, 5 and 13, identified from
  `scripts/gate-registry.data` as the gates whose `input_corpus` names both `@extensions` and
  `.claude` — are deferred to **Phase 6**, the redeploy phase. This phase asserts nothing
  absolute on them; committing a correct-but-undeployed source-store edit turns them red by
  design, and Phase 6 is where they are legitimately asserted.

---

### Phase 2: Goal Review-Readiness Loop, Handoff Draft, and `PREPARED:` Line [COMPLETED]

**Goal**: the goal-grain prepare-and-invite behaviour itself — a second loop in the existing
script, keyed to goal review-readiness, drafting `specs/goals/<gid>-review-handoff.md`, writing
the monotonic `review` marker, and extending the parsed stdout contract additively.

**Tasks**:
- [x] Add a goal derivation beside the existing `DERIVE_JQ` (one `jq` pass): per `primary_goals` *(completed)*
      item, `select(type == "object")` and emit
      `{id, review_state, milestone_ids, members: [per resolved member {id, status, b, b_done, t_ids, review_state}]}`.
      Reuse `MILESTONE_MATURITY_JQ_DEFS`'s own done-ness definition so the goal loop and the
      milestone loop cannot diverge on what "done" means.
- [x] Add a second loop AFTER the existing milestone loop, with this guard ladder — each arm a *(completed)*
      `continue`, mirroring the milestone loop's own ladder: (a) `milestone_ids` absent or empty
      -> skip (the vacuity guard; the live `G4` shape exercises it); (b) any id resolving to no
      `roadmap_milestones` entry -> skip with a named WARNING (consistent with 759's rule that a
      dangling id never counts); (c) any member not review-ready -> skip, where review-ready is
      `status == "closed" OR (b >= 1 AND b_done == b)`; (d) `review.state != "none"` -> skip
      (the monotonic once-only guard).
- [x] The `closed` disjunct in (c) is load-bearing, not a convenience: without it a goal with *(completed)*
      any already-closed member (live: `G1`, `G2`) could never be review-ready, because closing
      emptied that member's batches and `b >= 1` fails forever.
- [x] Resolve the integration branch with the EXISTING `resolve_integration_branch` over the *(completed)*
      union of the live (non-empty) members' `t_ids`, keeping the existing
      unresolvable-branch WARNING-and-skip arm identical in shape.
- [x] Add `mkdir -p specs/goals` beside the existing `mkdir -p specs/milestones`. *(completed)*
- [x] Draft `specs/goals/<goal_id>-review-handoff.md` with: `## Tasks` (built with the existing *(completed)*
      `task_review_line` over the union of live members' `t_ids`); `## Member Milestones` (a
      table of member id, review-ready reason — `closed` or `b_done/b` — and its own
      `review.state`); `## Already Prepared` (each member's
      `specs/milestones/<id>-review-handoff.md` cited by path when the file exists, plus an
      explicit named line for any member that is `closed` with `review.state: "none"` and no
      handoff file, so the unlistable-and-uncitable gap is disclosed rather than silently
      omitted); `## Review Unit` (reusing the milestone draft's wording about interleaved phase
      commits and landing proofs); and `## Next Step` (the prepare-only statement, the `/slice`
      line, and one sentence stating that `/slice` resolves at milestone grain and has no
      goal-grain entry point).
- [x] Write the marker via `state-write.sh` with *(completed)*
      `(.primary_goals[] | select(type == "object" and .id == $gid)).review = {"state": "prepared", "updated": $today}`.
      The `type == "object"` guard is required, not defensive: `primary_goals` legitimately holds
      bare strings and `select(.id == ...)` against a string aborts the jq program.
- [x] Emit `PREPARED: specs/goals/<gid>-review-handoff.md` on stdout in the existing *(completed)*
      `PREPARED: ` form, ONLY after that write succeeds and ONLY on the non-`--dry-run` path,
      and extend the header's STDOUT CONTRACT block to document the goal line beside the
      milestone one. `orchestrate-conclusion-roadmap.sh`'s existing `grep '^PREPARED: '` then
      commits goal paths with **no change to that script**.
- [x] Add a `WHAT IT DOES, PER GOAL` section to the script header naming the trigger predicate *(completed)*
      (goal review-readiness), stating that it is NOT the rendered maturity predicate, and giving
      the grounds: the roadmap closing convention empties a closed milestone's `batches` (live:
      all 8 closed milestones declare zero batches), so a handoff keyed to closed-based maturity
      could list no task at all. Keep every new comment that mentions a push-shaped command at
      **column 0** — the suite's Case 10 filter drops only column-0 comments, so an indented one
      inside a loop body would trip it.
- [x] Extend `make_fixture_repo` in `test-milestone-review-handoff.sh` to accept a *(completed)*
      `primary_goals` block, then add fixtures: (i) a goal whose every member is review-ready
      prepares exactly one `specs/goals/<gid>-review-handoff.md`, writes
      `review.state="prepared"` with no `ref` key, and emits one `PREPARED:` line for it;
      (ii) the `G4` shape (no `milestone_ids`) prepares nothing; (iii) a goal with a dangling
      member id prepares nothing and warns; (iv) a goal already at `review.state="prepared"`
      prepares nothing on a second run; (v) a goal with one closed member (batches emptied) and
      one all-batches-done member prepares, pinning the `closed` disjunct.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Scope Hypothesis**: this phase asserts that the goal loop needs no new helper — that
`resolve_integration_branch`, `proof_for_task` and `task_review_line` are reusable unchanged
over a union of member task ids. Confirm by reading each helper's parameter contract before
writing the loop (`resolve_integration_branch <task_ids...>`,
`task_review_line <task_number> <branch>`); if any of the three turns out to assume a single
milestone's id set rather than an arbitrary task-id list, extend the helper explicitly and say
so in the commit, rather than duplicating it.

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-milestone-review-handoff.sh,test-orchestrate-conclusion-roadmap.sh,test-slice-greenness.sh,test-slice-series.sh` — the selector's exact single-call output for this phase's declared path set — covers the edited script plus every enumerated direct consumer of its parsed stdout contract, which is the full one-hop dependent set.

**Files to modify**:
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` - goal derivation, guard ladder, handoff draft, state write, additive `PREPARED:` line, header narrative
- `agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` - `primary_goals` fixture support and five new goal cases

**True-read declaration**: `test-milestone-review-handoff.sh` resolves its subject as
`$SCRIPT_DIR/../milestone-review-handoff.sh`, so invoking the SOURCE-STORE copy of the suite
already reads this phase's edited script with no override needed.
`test-orchestrate-conclusion-roadmap.sh` resolves `milestone-review-handoff.sh`
*deploy-tree-first*, so it is run with `CORE_TEST_SUBJECT_MODE=source-store` — mechanism (ii).
The remaining two selector suites (`test-slice-greenness.sh`, `test-slice-series.sh`) run in
DEFAULT mode: their subjects are not edited by this task, and `test-slice-greenness.sh`
measurably fails under a source-store override for an unrelated missing `deploy-root-guard.sh`.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` reports
  0 failed, with the five new goal cases present and passing. Absolute criterion: baseline
  21 passed, 0 failed — the new cases raise the pass count, never the fail count.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh`
  reports 0 failed. Absolute criterion: baseline 65 passed, 0 failed.
- `bash .claude/scripts/tests/run-all.sh --only test-slice-greenness.sh,test-slice-series.sh`
  reports 0 failed (default mode). Absolute criterion: part of the measured 3-suite baseline,
  3 passed, 0 failed.
- Case 10 (no push-shaped call) and Case 11 (no `review-stack-prepare`/`review.ref`/
  `/please push`/`/merge --stack` occurrence) both still PASS — the R8 prepare-only posture.
- `orchestrate-conclusion-roadmap.sh` is byte-unchanged (`git diff --stat` names it nowhere).
- **Deferred by name**: drift gates 3, 5 and 13 are deferred to **Phase 6**.

---

### Phase 3: Gate-Verdict Rendering, Structurally Downstream of Every Skip [COMPLETED]

**Goal**: render the maturity-gate check's verdict for the goal and each member milestone into
the handoff, so the operator sees "every batch done, gate reports unmet, here is the evidence"
before running `/slice` — and make the non-gating property structural rather than
prose-borne.

**Tasks**:
- [x] Add `gate-evidence-lib.sh` to the script's required-library presence loop (currently *(completed)*
      `task-lookup-lib.sh runtime-file-patterns.sh batch-admission-lib.sh
      milestone-maturity-lib.sh`) and source it beside the existing four. The library is
      sourced-never-executed, defines functions only, and never calls `exit`, so it cannot
      terminate the caller.
- [x] Add `scripts/milestone-review-handoff.sh` to that library's own header consumer list *(completed)*
      (which today names only `scripts/check-gate-evidence.sh`), so the record stays accurate.
- [x] Obtain verdicts via `gate_evidence_entries <state_file>` filtered to the goal plus its *(completed)*
      resolved members, then `gate_evidence_evaluate <repo_root> <state_file> <entry_json>` per
      entry, reading `GATE_EVIDENCE_VERDICT`, `GATE_EVIDENCE_REASON`,
      `GATE_EVIDENCE_PROBES_RUN`, `GATE_EVIDENCE_PROBES_FAILED` and
      `GATE_EVIDENCE_FAILING_CLAUSES`. Never shell out to `check-gate-evidence.sh --json`: that
      CLI evaluates every entry in the corpus (25 live) at up to 30 s per probe, where this
      renders at most `1 + |milestone_ids|` (at most 6 live).
- [x] **Placement is the requirement, not an implementation note**: the verdict fetch goes *(completed)*
      AFTER the last `continue` in the goal loop body — after every guard arm AND after the
      integration-branch resolution — so no branch can consume a verdict. This replaces the
      positional non-gating guarantee the conclusion script's third advisory block provides for
      the milestone path, which no longer covers verdicts fetched inside the handoff.
- [x] Render `## Gate Verdicts` into the goal handoff: the goal's own verdict, its named reason *(completed)*
      when `cannot-determine` (`no_gate`, `no_authored_evidence`, `malformed_evidence`), its
      probe counts, its failing clauses, and its `gate` prose. Add the per-member verdict column
      to Phase 2's `## Member Milestones` table.
- [x] Render an explicit non-gating statement in that section: every batch done, the verdict as *(completed)*
      reported, the evidence — and that this handoff was prepared regardless, because the
      gate-evidence check is advisory by its own record and this consumer does not promote it to
      blocking.
- [x] Add a static test asserting no `continue`, `return` or `exit` token appears between the *(completed)*
      verdict-fetch call site and the end of the goal loop body.
- [x] Add three behavioural fixtures, one per verdict: `met` (a `check_command` of `true`), *(deviation: altered -- the fixtures landed as planned, but the claim that "the existing harness already copies the whole lib/ directory into the sandbox" holds only for test-milestone-review-handoff.sh; test-orchestrate-conclusion-roadmap.sh copies libs individually and omitted gate-evidence-lib.sh, so its generic sandbox builder gained that copy in this phase rather than Phase 4)*
      `unmet` (`false`), and `cannot-determine` (`gate_evidence` omitted, pinning
      `no_authored_evidence`). Each asserts the handoff IS prepared, `review.state` becomes
      `prepared`, and the verdict string is rendered in the drafted file. The existing harness
      already copies the whole `lib/` directory into the sandbox, so `gate-evidence-lib.sh`
      arrives with no new install line.
- [x] Disclose the duplicated probe execution in the script header: the conclusion stage's own *(completed)*
      third advisory block already runs every entry's probes, and this adds
      `1 + |milestone_ids|` more under the library's 30 s bound. Disclose it; introduce no
      cache.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Scope Hypothesis**: this phase asserts that the three fixture verdicts are pinnable with
`true`, `false`, and an omitted `gate_evidence` respectively. Confirm by reading
`gate-evidence-lib.sh`'s THE THREE VERDICTS header block against the fixture shapes before
writing them; if an omitted `gate_evidence` on an entry that also declares no `gate` resolves to
`no_gate` rather than `no_authored_evidence`, give the fixture a `gate` so the intended reason is
the one pinned.

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-check-gate-evidence.sh,test-gate-evidence-lib.sh,test-milestone-review-handoff.sh,test-orchestrate-conclusion-roadmap.sh,test-slice-greenness.sh,test-slice-series.sh` — the selector's exact single-call output for this phase's declared path set, which adds the two gate-evidence suites over Phase 2's set because this phase also declares `lib/gate-evidence-lib.sh` — covers the edited script, the newly-sourced library and its own existing consumer, the full one-hop dependent set.

**Files to modify**:
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` - source `gate-evidence-lib.sh`, fetch verdicts after the last `continue`, render `## Gate Verdicts` and the member verdict column, disclose duplicated probes
- `agent-system/extensions/core/scripts/lib/gate-evidence-lib.sh` - header consumer list gains this script (comment-only edit)
- `agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` - static no-branch test plus three per-verdict behavioural fixtures

**True-read declaration**: identical to Phase 2 — the source-store suite copy for
`test-milestone-review-handoff.sh` (subject resolved as `$SCRIPT_DIR/..`),
`CORE_TEST_SUBJECT_MODE=source-store` for `test-orchestrate-conclusion-roadmap.sh`, default mode
for the slice suites.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` reports
  0 failed, with the static no-branch test and all three verdict fixtures passing. Absolute
  criterion against the baseline 21 passed, 0 failed.
- The `unmet` and `cannot-determine` fixtures both assert the handoff IS prepared — a fixture
  asserting a refusal on either verdict would mean the advisory check has been promoted to
  blocking, which is the specific failure this phase exists to prevent.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh`
  reports 0 failed (baseline 65 passed, 0 failed).
- The library's own two suites still report 0 failed — the header-comment edit must not disturb
  them: `bash agent-system/extensions/core/scripts/tests/test-check-gate-evidence.sh` and
  `bash agent-system/extensions/core/scripts/tests/test-gate-evidence-lib.sh`. Absolute
  criteria: baselines 30 passed / 0 failed and 29 passed / 0 failed respectively.
- Case 10 and Case 11 still PASS.
- **Deferred by name**: drift gates 3, 5 and 13 are deferred to **Phase 6**.

---

### Phase 4: One Printed Invitation Per Pass, and the Conclusion-Stage Commit Expectation [COMPLETED]

**Goal**: prevent duplicate invitations for one body of work by a stated rule that governs what
is PRINTED, never what is written, and update the one conclusion-stage test expectation a mixed
pass breaks.

**Tasks**:
- [x] Buffer the milestone loop's stderr banner (the `MILESTONE REVIEW READY` block, the *(completed)*
      shared-paths note, and the `/slice` line) instead of printing it inline, and flush it AFTER
      the goal loop. **This design is decided here, not left open**: a pure pre-pass predicate
      cannot see the integration-branch guard arm, which can still make a goal prepare nothing
      after its state-derived guards pass; and reordering the goal loop first would stop the goal
      handoff's `## Already Prepared` section from describing state as of its own write. Deferred
      flush decides suppression on what actually happened.
- [x] Suppress the `/slice` line — and only that line — of any milestone prepared in this pass *(completed)*
      that is a member of a goal prepared in this pass, replacing it with one line naming the
      goal handoff path that carries the invitation. The milestone's `review.state` write, its
      drafted file, and its `PREPARED:` stdout line are all unaffected: the rule governs printing
      only.
- [x] Print the goal's own banner with the single `/slice` line. *(completed)*
- [x] Read `test-orchestrate-conclusion-roadmap.sh` Case H's exact-set assertion on the second *(completed: the suite declares no `primary_goals` anywhere, so Case H was left byte-intact and the mixed-pass expectation landed as a new Case H2)*
      commit's paths and check first whether Case H's own fixture declares any `primary_goals`.
      If it does not, the existing exact-set expectation
      (`specs/milestones/M1-review-handoff.md` plus `specs/state.json`) is still correct for it,
      and the mixed-pass expectation belongs in a NEW case rather than an edit to Case H. If it
      does, extend the expectation to accept the goal path alongside.
- [x] Add a fixture asserting the common live case is unchanged: a milestone reaching *(completed)*
      `b_done == b` with no goal naming it emits its banner and its own `/slice` line exactly as
      before (12 of 21 live milestones are named by no goal, so this is the common path, not the
      exception).
- [x] Add a mixed-pass fixture: one milestone and one goal both prepare in the same invocation; *(completed)*
      exactly ONE `/slice` line appears on stderr; both files are written; both `PREPARED:` lines
      appear on stdout.

**Timing**: 1.5 hours

**Depends on**: 2, 3

**Verification Tier**: interface

**Scope Hypothesis**: this phase asserts that exactly one assertion in
`test-orchestrate-conclusion-roadmap.sh` (Case H's exact-set path check) is sensitive to a goal
path appearing in a mixed pass. Confirm by grepping that file for every exact-set or
`commit_files =` style comparison over committed paths before editing, and reconcile the hit list
against one; if more than one assertion is sensitive, update each rather than assuming Case H is
the only site.

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-milestone-review-handoff.sh,test-orchestrate-conclusion-roadmap.sh,test-orchestrate-recap.sh,test-slice-greenness.sh,test-slice-series.sh` — the selector's exact single-call output for this phase's declared path set, which adds `test-orchestrate-recap.sh` over Phases 2-3 — covers the edited script, the edited conclusion-stage suite, and every enumerated consumer of the stderr banner shape this phase moves.

**Files to modify**:
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` - deferred milestone-banner flush and per-pass `/slice` suppression
- `agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` - milestone-alone-unchanged fixture and mixed-pass fixture
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` - mixed-pass commit-path expectation (Case H edit or a new case, per the task above)

**True-read declaration**: as Phases 2-3. `test-orchestrate-conclusion-roadmap.sh` is itself
edited in this phase, so the SOURCE-STORE copy of the suite is the one invoked, under
`CORE_TEST_SUBJECT_MODE=source-store` so its deploy-tree-first subject resolution reaches this
plan's edited handoff script rather than the stale deployed mirror.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` reports
  0 failed, with the milestone-alone and mixed-pass fixtures passing (baseline 21 passed,
  0 failed).
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh`
  reports 0 failed, including Case H (baseline 65 passed, 0 failed).
- `bash .claude/scripts/tests/run-all.sh --only test-orchestrate-recap.sh,test-slice-greenness.sh,test-slice-series.sh`
  reports 0 failed in default mode (baseline 3 passed, 0 failed).
- The mixed-pass fixture asserts exactly one `/slice` occurrence on stderr and two `PREPARED:`
  lines on stdout — the printed/written asymmetry is what the rule actually says.
- Case 10 and Case 11 still PASS.
- **Deferred by name**: drift gates 3, 5 and 13 are deferred to **Phase 6**.

---

### Phase 5: Write Down the Predicate, the Printed-Invitation Rule, and the `/slice` Grain Limit [COMPLETED]

**Goal**: make the two-predicate divergence legible as a decision rather than a bug, keep
`/roadmap` from clobbering the new marker, and record the goal-grain `/slice` follow-up.

**Tasks**:
- [x] Add a `## The Goal Review-Readiness Predicate` section to *(completed)*
      `agent-system/extensions/core/context/standards/repo-level-declarations.md`, sited beside
      the existing `## The Maturity Predicate` (line 391) and `## The Gate-Evidence Check`
      (line 434), carrying: the predicate itself; why it is NOT the predicate the roadmap renders
      and must never be called maturity (the closing convention empties a closed milestone's
      `batches` — all 8 closed milestones declare zero batches — so a handoff keyed to
      closed-based maturity can list no task, the same vacuity argument that file's own milestone
      grain ruling already makes); why the `closed` disjunct is load-bearing; the
      coexist-never-supersede rule and the one-printed-invitation-per-pass rule, stated as a rule
      about printing rather than about writing; the acknowledgement that invitations printed in
      earlier invocations cannot be un-printed and that the goal handoff's `## Already Prepared`
      section is the mitigation; the goal `review` object's role as the monotonic once-only
      marker and why the fact cannot be derived from member review states; the landing path and
      why `specs/milestones/<goal_id>-...` was rejected (goal ids and milestone ids carry no
      cross-layer uniqueness constraint, so a collision would silently overwrite a milestone's
      handoff); and the carried verdicts' advisory posture with its structural enforcement.
- [x] State in the same section that `/slice` resolves only at milestone grain: `slice.md` *(completed)*
      STEP 1 resolves its candidate through `milestone_maturity_candidate` and STEP 4 drafts one
      slice per ready milestone, with no `primary_goals` read anywhere in the file — so a goal
      handoff's `/slice` line invites a milestone-grain cut. Name what a goal-grain path would
      need and that it lives in the git extension, not core.
- [x] Add a `review` bullet to `agent-system/extensions/core/agents/roadmap-agent.md`'s *(completed)*
      `primary_goals` field list, which today enumerates `id`, `title`, `aim`, `gate`,
      `gate_evidence` and `milestone_ids` and not `review`. Mirror the milestone-side `review`
      rule already in that file: write it ONLY on an explicit instruction stating the new value,
      never infer it from branch names, commits or task statuses, and preserve an existing
      `review` object when revising a goal entry rather than dropping it. Read that file's
      goal-authoring guidance first and confirm whether it rewrites goal objects wholesale; if it
      does, the preserve instruction is required rather than merely prudent.
- [x] Record the goal-grain `/slice` follow-up as a durable record at *(completed)*
      `specs/761_slice_invitation_on_mature_goal/records/slice-goal-grain-followup.md` — the
      task's own `records/` directory, the sanctioned carrier for a route decision — naming what
      it would need (a `goal_maturity_*` sibling in `milestone-maturity-lib.sh`, goal branches in
      `slice.md` STEP 1 and STEP 4, and a goal-level `file_scope` union), that it belongs to the
      git extension, and the separate pre-existing `test-check-working-tree-residue.sh` exec-bit
      observation measured at plan time.
- [x] Reconcile `index-entries.json` line counts with *(completed)*
      `bash .claude/scripts/generate-context-line-counts.sh --write`.
- [x] Grep this phase's new `+` lines for the `no longer`/`previously`/`formerly`/`used to`/ *(completed)*
      `supersedes`/`withdrawn` family and for task-number references. This section's whole
      subject is a divergence between two predicates — exactly the text that attracts that
      phrasing — and both rules are advisory-only under `agent-system/**`. State each predicate on
      its own merits; cite the script, the schema and the section by name, never a task number.

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts that `roadmap-agent.md`'s `primary_goals` field list is
the single site needing a `review` bullet. Confirm by grepping that file for every goal-field
enumeration and for `gate_evidence` (the sibling optional property added most recently) and
reconciling the hit list against one before editing; if the file enumerates goal fields in more
than one place, update each.

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh` — the real-suite portion of the selector's single-call output for this phase's declared path set, covering the index, reachability and line-count surfaces this guidance-markdown edit actually moves. The output is MIXED (the `records/` path under `specs/**` is genuinely unmapped), so this claim names the real suites only.

**Files to modify**:
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - new `## The Goal Review-Readiness Predicate` section
- `agent-system/extensions/core/agents/roadmap-agent.md` - `review` bullet in the `primary_goals` field list
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: `line_count` for the edited `context/standards/**` file moves with this phase's prose edit, reconciled in this same phase
- `specs/761_slice_invitation_on_mature_goal/records/slice-goal-grain-followup.md` - new durable record carrying the `/slice` goal-grain follow-up and the exec-bit observation

**True-read declaration**: the suites above run from the source store under
`CORE_TEST_SUBJECT_MODE=source-store`, mechanism (ii), because the deployed mirrors of this
phase's edited files are stale until Phase 6.

**Verification**:
- The 9-suite narrowed pass named in **Tier Justification** reports 0 failed. Absolute criterion:
  baseline 9 passed, 0 failed.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` contains a
  `## The Goal Review-Readiness Predicate` heading, and a read-through confirms the section
  states both predicates on their own merits with no `previously`/`no longer`/`formerly`
  phrasing and no task-number reference.
- `specs/761_slice_invitation_on_mature_goal/records/slice-goal-grain-followup.md` exists and is
  non-empty.
- `jq -e . agent-system/extensions/core/index-entries.json` exits 0 and the `line_count` values
  for the edited `context/standards/**` entry match the file's current length.
- **Deferred by name**: drift gates 3, 5 and 13 are deferred to **Phase 6**.

---

### Phase 6: Redeploy and Close the Deferred Gates [COMPLETED]

**Goal**: regenerate the deployed tree from the source store so every earlier phase's edit is
live, discharge the deployed-vs-source drift gates Phases 1-5 deferred here by name, and defer
the complete gate set to the orchestration close.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/**` tree *(completed)*
      from the source store. Confirm the script's own usage header for required arguments before
      invoking it rather than assuming the bare form.
- [x] Re-run the handoff and conclusion suites from the DEPLOYED tree with NO subject-mode *(completed)*
      override — the first point in this plan where the deployed copies are the edited ones:
      `bash .claude/scripts/tests/run-all.sh --only test-milestone-review-handoff.sh,test-orchestrate-conclusion-roadmap.sh,test-orchestrate-recap.sh,test-slice-greenness.sh,test-slice-series.sh`.
- [x] Discharge the deferred deployed-vs-source drift gates: *(completed)*
      `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 /home/benjamin/.config/nvim`.
      Pass the repository root explicitly as `TARGET`: a source-store directory has no `.claude/`
      subdirectory and gate0 would exit 2 before gate selection is consulted.
- [x] Run `bash .claude/scripts/verify-touched.sh` over this task's touched paths. It is a true *(completed)*
      read only here, because the deployed `run-all.sh` it resolves first is now current.
- [x] Run `bash .claude/scripts/validate-state.sh` and confirm a goal carrying a `review` object *(completed)*
      is accepted (0 failures), so the Phase 1 schema change and the Phase 2 write agree.
- [x] Final whole-task grep over every `+` line landing under `agent-system/**` for the *(completed)*
      `no longer`/`previously`/`formerly`/`used to`/`supersedes`/`withdrawn` family and for
      task-number references, before the last commit.
- [x] State explicitly in this dispatch's wrap-up that the complete gate set *(completed)*
      (`bash .claude/scripts/verify-deploy.sh`) is DEFERRED to the orchestration close's
      once-per-invocation batch gate stage, and is not run independently here.

**Timing**: 1 hour

**Depends on**: 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - the deploy regenerates the entire deployed `.claude/**` tree from the source store; this reserved sentinel is the honest declaration of that whole-tree scope claim, which no real declared path can express

**Verification**:
- `bash .claude/scripts/deploy-headless.sh` completes and `git status --short` shows no
  unexpected source-store modification introduced by the deploy itself.
- The five-suite deployed-tree narrowed pass reports 0 failed. Absolute criterion: measured
  baselines 21/0, 65/0, and 3/0 across those five suites at the starting commit.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 /home/benjamin/.config/nvim` exits 0
  with no gate reporting SKIP for all three (a zero-check-under-filter result attests to
  nothing). These are precisely the gates Phases 1-5 deferred here by name.
- `bash .claude/scripts/verify-touched.sh <this task's touched paths>` prints its own pass
  verdict.
- `bash .claude/scripts/validate-state.sh` reports 0 failures. Absolute criterion: baseline
  PASS with 13 passed, 10 warnings, 0 failed.
- **Deferral statement, this phase's own in-dispatch obligation under `/orchestrate`**: the
  scoped touched-path check above plus an explicit deferral of the COMPLETE gate set
  (`bash .claude/scripts/verify-deploy.sh`) to the orchestration close's batch gate stage. This
  phase does not run an independent full battery as its own criterion.

---

## Testing & Validation

- [x] A goal whose every member is review-ready prepares exactly ONE *(completed: verified, suite Case 12)*
      `specs/goals/<gid>-review-handoff.md`, carrying its own and every member's gate verdict.
- [x] `review.state` transitions `none -> prepared` exactly once per goal; a second invocation *(completed: verified, suite Case 15)*
      prepares nothing.
- [x] A goal with no `milestone_ids` (the live `G4` shape) prepares nothing. *(completed: verified, suite Case 13)*
- [x] A goal with a dangling member id prepares nothing and warns. *(completed: verified, suite Case 14)*
- [x] A goal with one closed member and one all-batches-done member prepares — the `closed` *(completed: verified, suite Case 16)*
      disjunct holds.
- [x] All three verdicts (`met`, `unmet`, `cannot-determine`) prepare the handoff; none refuses. *(completed: verified, suite Cases 18-20)*
- [x] No `continue`/`return`/`exit` appears between the verdict fetch and the end of the goal *(completed: verified, suite Case 17 (static))*
      loop body.
- [x] A milestone maturing alone with no goal naming it behaves exactly as before. *(completed: verified, suite Case 21)*
- [x] A mixed pass prints exactly one `/slice` line and writes both files. *(completed: verified, suite Case 22 and conclusion-suite Case H2)*
- [x] The suite's no-push static assertion (Case 10) and its retired-command assertion (Case 11) *(completed: verified, both still pass)*
      both still pass — R8 prepare-only is intact.
- [x] `validate-state.sh` accepts a goal carrying a `review` object. *(completed: verified, 0 failures on a goal carrying review)*
- [x] A `specs/goals/<gid>-review-handoff.md` is classified Class B, not unclassified residue. *(completed: verified by probe, counted class-b not unattributed)*
- [x] Drift gates 3, 5 and 13 pass after the Phase 6 redeploy. *(completed: verified, 4 checks 0 failures no SKIP)*

## Artifacts & Outputs

- `agent-system/extensions/core/context/schemas/state-schema.json` — `roadmapGoalEntry.review`
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` — the goal loop
- `agent-system/extensions/core/scripts/lib/gate-evidence-lib.sh` — consumer list (comment)
- `agent-system/extensions/core/scripts/check-working-tree-residue.sh` — `specs/goals/` Class B
- `agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` — new fixtures
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` —
  mixed-pass commit-path expectation
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — the predicate
  section
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — Class Table
  row
- `agent-system/extensions/core/context/standards/working-tree-residue-disposition.md` — Class B
  row
- `agent-system/extensions/core/agents/roadmap-agent.md` — goal `review` bullet
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count` values
- `specs/761_slice_invitation_on_mature_goal/records/slice-goal-grain-followup.md` — follow-up
  record
- Runtime output, written by the script rather than by this task:
  `specs/goals/<gid>-review-handoff.md`
- The regenerated deployed `.claude/**` tree

## Rollback/Contingency

Every phase commits per green sub-step, so the unit of rollback is a commit, not the task. If a
phase cannot be made green, take a durable checkpoint with
`bash .claude/scripts/git-snapshot.sh 761 --no-revert` and fix forward; discarding uncommitted
work to reach a passing build is prohibited.

Three contingency branches worth stating up front:

- **The schema change is rejected by `validate-state.sh` for a reason Phase 1 did not
  anticipate.** Stop at Phase 1; the whole plan rests on a schema-valid goal `review` object and
  no later phase is worth landing without it.
- **`resolve_integration_branch`, `proof_for_task` or `task_review_line` turns out to assume a
  single milestone's id set** (Phase 2's Scope Hypothesis). Extend the helper explicitly and name
  the extension in the commit; do not duplicate the helper into a goal-specific copy, which would
  let the two grains diverge on landing-proof reading.
- **Phase 4's deferred-banner flush breaks an existing stderr-ordering assertion.** Fall back to
  printing the goal banner first and leaving the milestone banners inline, accepting two printed
  invitations for a mixed pass, and record the acceptance in the standards section rather than
  leaving the stated rule contradicted by behaviour. Do NOT suppress the goal invitation instead:
  the goal handoff is the one that carries the consolidated scope and the gate verdicts.

A full revert of the task is a revert of its commits followed by one
`bash .claude/scripts/deploy-headless.sh` to bring the deployed tree back in line with the
reverted source store.

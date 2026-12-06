# Implementation Summary: Task #761

- **Task**: 761 - Slice invitation on a mature goal
- **Status**: [COMPLETED]
- **Started**: 2026-12-05T12:37:00Z
- **Completed**: 2026-12-05T13:05:00Z
- **Effort**: ~28 minutes
- **Dependencies**: 759 (structured goals with derived maturity, landed), 760 (maturity gate evidence check, landed)
- **Artifacts**: plans/01_slice-invitation-mature-goal.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`scripts/milestone-review-handoff.sh` already prepared a review invitation on a milestone's
batch-done transition; nothing fired at goal grain, which is the coarser and more valuable moment
because a goal spans several milestones and is what the operator ranks by. That same script now
carries a second loop keyed to a separately named predicate -- goal review-readiness -- which
drafts `specs/goals/<gid>-review-handoff.md`, renders the gate-evidence verdict for the goal and
each member milestone without gating on it, and bounds a pass to exactly one printed invitation.
All six phases completed with every named verification green.

## What Changed

- `agent-system/extensions/core/context/schemas/state-schema.json` — `roadmapGoalEntry` gains a
  `review` property (`required: ["state"]`, the six-value state enum, optional `request` and
  `updated`, `additionalProperties: false`). No `ref` property: no goal-level ref exists and the
  suite's static check forbids that string in the handoff script.
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` — the goal derivation, the
  four-arm guard ladder, the handoff draft, the monotonic state write, an additive `PREPARED:`
  stdout line, the carried gate verdicts, the deferred milestone-banner flush with per-pass
  invitation suppression, and three new header sections recording the predicate, the printed-
  invitation rule and the disclosed duplicated probe cost. 332 lines to 651.
- `agent-system/extensions/core/scripts/check-working-tree-residue.sh` — four Class B /
  durable-shape touchpoints widened to cover `specs/goals/`.
- `agent-system/extensions/core/scripts/lib/gate-evidence-lib.sh` — header consumer list names
  this new consumer (comment only).
- `agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` — `primary_goals`
  and extra-milestone fixture support plus eleven new goal cases. 21 assertions to 43.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` — the
  generic sandbox builder now copies `gate-evidence-lib.sh`, and a new mixed-pass Case H2.
  65 assertions to 70.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — new
  `## The Goal Review-Readiness Predicate` section beside the two sibling predicate sections.
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — Class Table row
  for `specs/goals/{gid}-review-handoff.md`.
- `agent-system/extensions/core/context/standards/working-tree-residue-disposition.md` — Class B
  row covers the goal path and the same second commit site.
- `agent-system/extensions/core/agents/roadmap-agent.md` — `review` bullet in the `primary_goals`
  field list, with the preserve-on-revision instruction.
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count` values.
- `specs/761_slice_invitation_on_mature_goal/records/slice-goal-grain-followup.md` — new record
  carrying the goal-grain `/slice` route and the pre-existing exec-bit observation.
- The deployed `.claude/**` tree, regenerated from the source store.

## Decisions

- **The trigger is a second predicate, never called maturity.** The roadmap closing convention
  empties a closed milestone's `batches`, so a handoff keyed to the rendered closed-based
  maturity could list no task at all. The `closed` disjunct in the member test is load-bearing
  for the mirror-image reason: without it a goal with any closed member could never become
  review-ready.
- **The non-gating property is structural, not prose-borne.** The verdict fetch sits after the
  last skip arm in the goal loop, and a static test asserts no `continue`/`return`/`exit` token
  appears between that fetch and the loop end. Two pre-existing `|| continue` idioms inside that
  region were rewritten to `&& { ... }` so the assertion holds without weakening it.
- **The duplicate rule governs printing, never writing.** A milestone prepared in the same pass
  as a goal naming it keeps its drafted file, its review-state write and its `PREPARED:` line,
  and loses only its printed invitation line, replaced by a pointer to the goal handoff. Banners
  are buffered and flushed after the goal loop so the decision rests on what actually happened --
  a goal can still prepare nothing when its integration branch does not resolve.
- **The static region finder uses an explicit `GOAL-LOOP-END-MARKER`** rather than "the last
  `done` in the file", because the deferred-flush loop adds a later `done` that would otherwise
  silently widen the asserted region.
- **`specs/goals/` is the landing path** so a goal id colliding with a milestone id cannot
  overwrite that milestone's own handoff; the two id spaces carry no cross-layer uniqueness
  constraint.
- **The preserve-`review` instruction for `roadmap-agent.md` is required, not merely prudent.**
  The plan left this as an implementation-time check and it resolved against required: the
  entry-writing path is an arbitrary `state-write.sh` jq filter, so a wholesale goal-object
  assignment silently discards the field, and because the field is a monotonic once-only marker,
  dropping it re-arms an invitation the operator already received.

## Plan Deviations

- **Task 3.7 altered**: the plan's claim that "the existing harness already copies the whole
  `lib/` directory into the sandbox" holds for `test-milestone-review-handoff.sh` but not for
  `test-orchestrate-conclusion-roadmap.sh`, whose generic sandbox builder copies libs
  individually and omitted `gate-evidence-lib.sh`. Adding that lib to the handoff script's
  presence loop therefore made the handoff exit early in every generic-sandbox case (Case H red,
  59 passed / 5 failed). The copy was added to that builder in Phase 3 rather than Phase 4.
- **Task 6.1 altered**: `deploy-headless.sh` landed the deploy but exited 3 on a pre-existing,
  non-attributable Gate 20 overage. See Follow-ups.
- The plan's Phase 4 conditional resolved without an edit: the conclusion suite declares no
  `primary_goals` anywhere, so Case H's exact-set expectation is still correct for its own
  fixture and was left byte-intact; the mixed-pass expectation landed as a new Case H2.

## Verification

- Build: N/A (shell and markdown)
- Tests: Passed. `test-milestone-review-handoff.sh` 43 passed / 0 failed (baseline 21/0);
  `test-orchestrate-conclusion-roadmap.sh` 70 passed / 0 failed (baseline 65/0);
  `test-check-gate-evidence.sh` 30/0 and `test-gate-evidence-lib.sh` 29/0 (both at baseline);
  `test-check-working-tree-residue.sh` 16/0 (baseline); Phase 1's 18-suite pass 17 passed /
  0 failed / 1 skipped / 18 total (baseline exactly); Phase 5's 9-suite pass 9/0 (baseline);
  the five deployed-tree suites after redeploy 5/0; `verify-touched.sh` over 11 touched paths
  25 passed / 0 failed / 1 skipped / 26 total, 0 owed, 0 no-suite-by-class.
- Drift gates 3, 5, 13: PASS, 4 real checks, 0 failures, no gate reporting SKIP.
- `validate-state.sh`: live state 13 passed / 10 warnings / 0 failed (the recorded baseline); a
  copy carrying a goal `review` object 0 failures, so the schema change and the state write agree.
- R8 prepare-only posture: the suite's no-push static assertion and its retired-command assertion
  both still pass, and the script greps clean for every forbidden push-shaped and retired string.
- `orchestrate-conclusion-roadmap.sh` is byte-unchanged, as the plan required.
- Live smoke run of the deployed script under `--dry-run`: exit 0, no `PREPARED:` line, no goal
  prepared, no warning.
- Every `+` line landing under `agent-system/**` greps clean for the record-versioning phrasing
  family and for task-number references, checked per phase and once whole-task.
- Batch Gate Deferral honoured: the complete gate set is deferred to the orchestration close's
  once-per-invocation batch stage and was not run independently. Every skipped-suite notice was
  the pre-existing `test-check-working-tree-residue.sh` exec-bit gap, and every narrowed run
  reported "0 expected, 0 NEW", so no registered-failure tag masked a real failure.

## Impacts

- A goal reaching review-readiness now draws exactly one prepared invitation carrying its own and
  its members' gate verdicts. Nothing pushes, opens a PR/MR, or mints a push grant.
- `orchestrate-conclusion-roadmap.sh` commits goal handoff paths with no change to it: its
  `PREPARED:` parse reads the prefix alone and never the grain.
- `/roadmap` is now instructed to preserve a goal's `review` object when revising a goal entry.
- `specs/goals/` is a classified Class B durable artifact rather than unclassified residue noise
  at every conclusion stage.

## Follow-ups

- **Needs a user decision — Gate 20 (orchestrator context budget lock) is red, pre-existing.**
  `deploy-headless.sh`'s inline fast-gate run reports the eager-load total at 75,013 B against a
  recorded 72,700 B baseline, 2,313 B over. This is proven non-attributable to this task: the
  eager set is the parent-chain `CLAUDE.md`, the repo `CLAUDE.md`, the predicted assembled
  `.claude/CLAUDE.md` and 9 eager `rules/*.md` files; this task edits none of them
  (`agents/roadmap-agent.md` is not measured), a byte comparison of all 10 measured files between
  the starting commit and HEAD gives delta = 0, `git diff --name-only` over that range names no
  `merge-sources`, no `rules/`, no `CLAUDE.md` and no `EXTENSION.md`, and the active extension set
  is unchanged at 9. The overage was not silently absorbed and was not unilaterally re-baselined:
  `orchestrator-context-budget.json`'s own `_comment` requires that `baseline_bytes` move only by
  a deliberate, reviewed change, and 2,313 B is an order of magnitude above the 10-349 B drift
  entries its history records. It needs either an attribution hunt or a reviewed baseline move.
- A goal-grain entry point for `/slice` is named as a route, not built — it lives in the git
  extension, not core. Recorded in `records/slice-goal-grain-followup.md`.
- `scripts/tests/test-check-working-tree-residue.sh` carries no exec bit in either tree, so
  `run-all.sh` skips it; it is green when invoked explicitly. Pre-existing and out of scope,
  recorded in the same follow-up record.
- Pre-existing working-tree entries observed and deliberately left untouched, none this task's
  work: modified `.claude-extensions.json` (present before this dispatch began; the deploy
  refreshed its `loaded_at` and digests), untracked `specs/718_.../`, `specs/730_.../`,
  `specs/521_.../records/`, `specs/764_.../issues.jsonl`, `specs/milestones/M5-review-handoff.md`,
  `specs/milestones/M9-review-handoff.md`, and `tmp/`.

## References

- `specs/761_slice_invitation_on_mature_goal/plans/01_slice-invitation-mature-goal.md`
- `specs/761_slice_invitation_on_mature_goal/reports/01_slice-invitation-mature-goal.md`
- `specs/761_slice_invitation_on_mature_goal/records/slice-goal-grain-followup.md`
- `specs/761_slice_invitation_on_mature_goal/issues.jsonl`
- `agent-system/extensions/core/context/standards/repo-level-declarations.md`, section
  "The Goal Review-Readiness Predicate"

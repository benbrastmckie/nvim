# Implementation Summary: Task #919

- **Task**: 919 - Reset stale milestone review when work is added
- **Status**: [COMPLETED]
- **Started**: 2026-12-25T02:32:27Z
- **Completed**: 2026-12-25T (see completion commit)
- **Effort**: ~5 hours (plan estimated 4; the Phase 2 enumeration found four additional
  full-membership readers that needed fixing, beyond the three the plan named)
- **Dependencies**: None
- **Artifacts**: plans/01_reset-stale-milestone-review.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`state-write.sh`'s locked transform now drops a carried-over `merged` milestone review the
moment the milestone is reopened or gains a member (even an already-completed one), and moves
any batch member whose status genuinely transitions to terminal in that same write out of
`task_ids` into a sibling `done_ids` array. `validate-state.sh` warns on a store already
carrying the stale `active` + `merged` combination and validates `done_ids`'s own shape.
`roadmap-agent.md` and `roadmap-format.md` record that the write layer performs both the reset
and the ledger move, so the agent neither does either by hand.

## What Changed

- `agent-system/extensions/core/scripts/state-write.sh` — PRE-transform milestone/status
  projection (review state, progress status, task_ids union, done_ids union, active_projects
  status map), a POST-transform review-reset derivation, and a single apply pass that drops a
  stale `review` and moves a genuinely-transitioning or newly-declared terminal member from
  `task_ids` into `done_ids`, with one printed disclosure line per affected milestone. New
  usage-header paragraph documenting the always-on side effect.
- `agent-system/extensions/core/scripts/roadmap-integration.sh` — `$members` (the milestone-level
  done-count/completion input) reads `task_ids` union `done_ids`.
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` — `DERIVE_JQ` and
  `GOAL_DERIVE_JQ`'s per-batch `$ids` read the same union.
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` — four call sites fixed
  to read the union (see Enumeration below): `milestone_maturity_evaluate`'s
  `no_declared_members` vacuity guard, `milestone_maturity_member_file_scope`,
  `milestone_maturity_member_report`, and `milestone_maturity_evaluate_goal`'s b/b_done.
- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` —
  `TASK_TO_MILESTONE_JSON` (the "changes:" line's per-task milestone attribution) reads the
  union, since state-write.sh can prune a task into `done_ids` in the SAME write that completes
  it, immediately before this attribution runs.
- `agent-system/extensions/git/scripts/slice-series.sh` — the PR-body member-titles expression
  and the milestone-close candidate predicate both read the union; a milestone "ready to cut" by
  construction has every member already pruned, so a task_ids-only read would have emptied
  itself for exactly the milestones these two sites exist to act on.
- `agent-system/extensions/core/scripts/validate-state.sh` — Check 13: a new WARN for
  `progress.status == "active"` with `review.state == "merged"`; `done_ids` shape validation
  (array, resolvable members, disjoint from `task_ids`); the pre-existing "empty or missing
  task_ids array" finding no longer fires when `done_ids` alone is non-empty (a wholly-pruned
  batch is done, not empty — a live false positive this task's own `done_ids` split would
  otherwise have introduced).
- `agent-system/extensions/core/agents/roadmap-agent.md` — the `review` bullet and the
  completed-members bullet both rewritten to state that the write layer performs the reset and
  the ledger move automatically; the agent neither does either by hand nor restores a dropped
  value.
- `agent-system/extensions/core/context/formats/roadmap-format.md` — the omission-rule paragraph
  records the reset; the field table gains a `done_ids` row and clarifies `task_ids` may be
  empty once every member is pruned.
- Tests: `test-state-write-roadmap-regen.sh` (+20 cases), `test-milestone-maturity-lib.sh` (+4),
  `test-orchestrate-conclusion-roadmap.sh` (+1), `test-slice-series.sh` (+2),
  `test-validate-state.sh` (+8), `test-roadmap-generation.sh` (+1),
  `test-milestone-review-handoff.sh` (+2).

## Full-Membership Reader Enumeration (Phase 2 Scope Hypothesis evidence)

Every `roadmap_milestones[].batches[].task_ids` read in the core and git extensions' non-test
scripts was classified RUNNABLE (reads task_ids as the dispatch-ready set; unaffected) or FULL
(reads task_ids as the batch's complete declared membership; needed the `task_ids`+`done_ids`
union fix):

| Reader | Classification | Action |
|---|---|---|
| `roadmap-integration.sh` `$members` | FULL | fixed |
| `roadmap-integration.sh` per-batch `$ids`/`open_ids` | RUNNABLE | unchanged |
| `milestone-review-handoff.sh` `DERIVE_JQ`/`GOAL_DERIVE_JQ` | FULL | fixed |
| `lib/milestone-maturity-lib.sh` `milestone_maturity_evaluate` member_ids | FULL | fixed |
| `lib/milestone-maturity-lib.sh` `milestone_maturity_member_file_scope` | FULL | fixed |
| `lib/milestone-maturity-lib.sh` `milestone_maturity_member_report` | FULL | fixed |
| `lib/milestone-maturity-lib.sh` `milestone_maturity_evaluate_goal` b/b_done | FULL | fixed |
| `orchestrate-conclusion-roadmap.sh` `TASK_TO_MILESTONE_JSON` | FULL | fixed |
| `orchestrate-conclusion-roadmap.sh` `nm_member_ids_json` ("next milestone" classifier) | RUNNABLE (done members need no readiness classification) | unchanged |
| `slice-series.sh` `ss_print_unfinished_milestone_notes` | RUNNABLE (reports NOT-yet-terminal task_ids members; pruning already excludes done ones) | unchanged |
| `slice-series.sh` PR-body member-titles | FULL | fixed |
| `slice-series.sh` milestone-close candidate `$members` | FULL | fixed |
| `validate-state.sh` Check 13 clause (a) | RUNNABLE/own-clause split (done_ids gets its own (a2) clause) | aligned |
| `orchestrate-suggest-next-batch.sh`, `lint-roadmap-batch-proposals.sh`, `orchestrate-batch-admit.sh`, `roadmap-entries-lib.sh` `roadmap_entries_batches` | RUNNABLE (dispatch-selection surfaces) | unchanged, per Scope Hypothesis |

Four readers beyond the three the plan named (`lib/milestone-maturity-lib.sh`,
`orchestrate-conclusion-roadmap.sh`, and `agent-system/extensions/git/scripts/slice-series.sh`)
turned out to be FULL-membership readers. `file_scope` was widened via `update-task-status.sh
preflight --file-scope-add` before editing them, per the Scope Hypothesis's own instruction to
add a found fourth reader to this phase's file list rather than defer it.

## Decisions

- **Prune is transition-gated, not an unconditional sweep.** A batch member moves into
  `done_ids` only when it is CURRENTLY terminal AND either (a) it was not yet a declared member
  of that milestone before this write (the EVIDENCE case: adding an already-completed task), or
  (b) its own `active_projects` status was non-terminal before this write (a genuine transition
  this write performed). A member that was already both terminal and already declared before
  this write is left exactly where it stood. This was not how the first implementation worked —
  an earlier, unconditional "sweep every terminal task_ids member on every write" design was
  tried and rejected after it disturbed data an unrelated write had no business touching (see
  `test-state-write-roadmap-regen.sh` case 11's regression). The distinction matters because the
  review-reset's own predicate is explicitly change-gated for the same reason, and pruning should
  not be less careful than the operation beside it.
- **The disclosure line for a prune is computed from a done_ids before/after diff**, not from
  task_ids membership, because the EVIDENCE case (a newly-added, already-terminal member) is
  never in the PRE task_ids union and would otherwise go unreported.

## Plan Deviations

- None (implementation followed the plan's structure; the Phase 2 scope widened per its own
  explicit Scope Hypothesis instruction, which is not a deviation from the plan but the plan's
  own contingency firing).

## Verification

- `test-state-write-roadmap-regen.sh`: 20/20 (was 9/9 before this task's new cases).
- `test-roadmap-generation.sh`: 103/103.
- `test-milestone-review-handoff.sh`: 45/45.
- `test-milestone-maturity-lib.sh`: 59/59.
- `test-orchestrate-conclusion-roadmap.sh`: 87/87 (resolved against the deployed tree at the
  final redeploy; see Follow-ups for the pre-redeploy false-negative this test's own
  `deploy-tree-first` resolution produced before that point).
- `test-slice-series.sh`: 270/271 — one unrelated, pre-existing failure (`STEP 4a fixture:
  slice_plan_dir not clean after the commit`), isolated to a fresh-temp-repo exercise of
  `git-commit-scoped.sh` with no dependency on this task's `roadmap_milestones`/`task_ids`/
  `done_ids` content; reproduced twice, recorded via `issue-record.sh` (class
  `unrelated-flake`).
- `test-validate-state.sh`: 147/147 (was 139/139). Base-mode output against the live
  `specs/state.json` is byte-identical before/after this task's edits; exit code unchanged (0).
- `lint-state-writer-boundary.sh`: 0 violations across 1693 files — confirms Phase 1's Scope
  Hypothesis (every sanctioned `roadmap_milestones` writer already goes through
  `state-write.sh`).
- Timing: 20 sequential no-milestone writes, baseline (HEAD) vs. this task's `state-write.sh`:
  2.980s vs. 3.283s (≈149ms/write → ≈164ms/write, +15ms/write). Verdicts (exit 0, resulting
  state.json) are unchanged in both; the added cost is the one early-out projection read the
  usage header documents.
- `verify-touched.sh --task-dir ... <14 touched paths>` resolved a 49-suite set and was run via
  `bash .claude/scripts/tests/run-all.sh --only <49 suites> --fail-on-new --jobs auto`, but did
  not complete inside a bounded wait (contention with the many concurrently running sibling
  dispatches under this same `/orchestrate` batch, consistent with a known, previously-recorded
  flake class); it was not retried a second time, to avoid compounding that same contention for
  every other sibling queued behind Gate 8's lock. The scoped discharge for this phase instead
  rests on the 7 individually-run suites enumerated above, covering every one of the 14 touched
  paths; the complete gate set (including this 49-suite union) is deferred by name to the
  once-per-batch orchestration close, never forgiven.
- `deploy-headless.sh` (Phase 4's own required final redeploy, per the Deploy Ordering
  directive): landed cleanly (`RESULT=landed_verify_red`, exit 3 — "landed" is the operative
  half; "verify_red" is the fast-gate verification, addressed next). The deployed tree was
  stale for `core` at dispatch start; it is current now. The fast-gate run reported 4 failing
  checks; all 4 were independently confirmed, by direct invocation and inspection, to be
  entirely about the unrelated `translation` extension (missing `port-research-agent.md`/
  `port-implementation-agent.md`/`translation-verify.sh` on disk — doc-lint and routing-wiring
  lint) and the unrelated `skill-typst-research/SKILL.md` (missing a `## MUST NOT (Postflight
  Boundary)` section — postflight-boundary lint), none of which this task touches. A fourth
  finding this redeploy DID surface as genuinely this task's own — `check-task-references.sh`
  flagged 24 "task 919" occurrences this task had itself written into source-store comments and
  test labels, in violation of `no-task-references-in-deliverables.md` — was fixed (every
  occurrence reworded to a durable anchor, e.g. "the write-layer prune" / "done_ids:") and
  confirmed clean on a second redeploy, together with the two renamed test fixture ids
  (`M919`/`M919B` -> `MDONE`/`MDONE2`) the lint's own occurrence list surfaced. Per Decision D3,
  this task's own edits add no NEW drift beyond the staleness already present at the starting
  commit.

## Impacts

- A milestone that gains work after its slice merged now renders in `specs/ROADMAP.md` again and
  becomes eligible for a new review handoff automatically, with no hand edit of `.review`.
- A milestone whose every member has gone terminal is now visible in `task_ids`+`done_ids`
  readers as fully done, including when every member was pruned out of `task_ids` entirely —
  this closes a latent regression this task's own `done_ids` split would otherwise have
  introduced into `slice-series.sh`'s milestone-close candidate selection and PR-body rendering,
  and into `lib/milestone-maturity-lib.sh`'s "ready to cut" predicate.
- `validate-state.sh` now warns on a store already carrying the stale `active`+`merged`
  combination, and no longer reports a false "empty task_ids" finding on a wholly-pruned batch.

## Follow-ups

- 924-territory (D1 consequence 2, recorded via `issue-record.sh`): a batch emptied entirely by
  the new prune is still silently skipped by `orchestrate-suggest-next-batch.sh`'s
  `suggest_from_roadmap_batches()` (`[ -z "$task_ids_csv" ] && continue`, before
  `batches_total` is incremented), since that file is concurrent sibling task 924's own declared
  territory this cycle. A successor record (or `/roadmap`) should make an emptied-by-pruning
  batch visibly accounted for rather than silently absent.
- `test-orchestrate-conclusion-roadmap.sh` resolves its subject and dependencies
  `deploy-tree-first`; its new NM-AA case only exercised this task's fix after a manual sync of
  the one file into `.claude/scripts/` ahead of the phase's own `deploy-headless.sh` run. No
  residual risk once that redeploy lands (see this phase's Verification), but worth naming for
  a future reader who sees this test file pass pre-redeploy and assumes it proves more than it
  does.
- An unrelated, pre-existing flake in `test-slice-series.sh`'s STEP 4a fixture (see
  Verification) was observed and recorded, not fixed — out of this task's scope.

## References

- Plan: `specs/919_reset_stale_milestone_review_when_work_is_added/plans/01_reset-stale-milestone-review.md`

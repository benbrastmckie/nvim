# Implementation Summary: Task #539

- **Task**: 539 - State the precedence and snapshot-prerequisite rules for a lean plan's pinned Challenge block
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T17:03:00Z
- **Completed**: 2026-12-01T18:10:00Z
- **Effort**: ~1.2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_plan-challenge-block-authoring-contract.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Closed three plan-authoring contract gaps around a lean plan's pinned `## Lean Challenge
Statements` block, as documentation-only prose in the two lean-extension source-store files that
already own the material, plus one index-entry reconciliation. Item 1 (a Verification criterion
contradicting the pinned block's declaration order) landed in `rules/plan-compliance.md`'s
existing `## Statement Fidelity` section. Items 2 and 3 (the snapshot-prerequisite rule and its
correction) landed together as one corrected rule in
`context/project/lean4/domain/challenge-snapshot.md`, since item 3 corrects item 2's own first
remedy branch. No script, exit code, status gate, or observer registration was touched; no file
under `.claude/**` was hand-authored.

## What Changed

- `agent-system/extensions/lean/rules/plan-compliance.md` — added three new, separately
  checkable units to `## Statement Fidelity`: a precedence rule (the pinned Challenge block wins
  over a contradicting Verification criterion, with its mechanical reason), an authoring
  prohibition (a plan author must not write an order-dependent Verification criterion that
  contradicts the pinned block), and the implementer's divergence behavior (resolve in favour of
  the pinned block and record the divergence).
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` — added a new
  subsection, "Snapshot-Prerequisite Rule for `--check` in a Plan's Verification", stating the
  corrected rule in both directions: the snapshot is a plan-phase obligation discharged before a
  task's status leaves `planned` (never a step scheduled inside the implementation plan itself),
  or the plan must not name `--check` at all; names exit `73` and the five pre-implementation
  statuses verbatim; states that a plan scheduling the snapshot as one of its own phase tasks is
  defective; states that `--force` must never be used as the remedy; and sanctions the
  declaration-by-declaration diff against the plan's own pinned block as the self-contained
  substitute carrying the same advisory standing as `--check`.
- `agent-system/extensions/lean/index-entries.json` — reconciled the `challenge-snapshot.md`
  entry's `line_count` to the file as landed, and added `"plan-authoring"` to that entry's
  `keywords[]` so the corrected rule is reachable by a lean4 plan dispatch's own domain-gotcha
  query.

## Decisions

- Both items were sited in the lean extension's source store rather than core's
  `plan-format.md`, per the plan's own research: a sibling task is concurrently dispatched
  against that core file this same cycle, the file carries eleven open `not_started` tasks'
  claims, and the keyword wiring above already delivers the discoverability a core pointer line
  would have added. No core path was edited.
- Confirmed, without editing, that the exit-code table's `71` row already names the
  no-manifest-under-`--check` case and the `73` row already names the status-gate refusal; the
  research note this record carried is therefore already satisfied by prior, unrelated work, not
  newly landed here.
- Confirmed that no planner-side code change is needed for item 3's open research question: the
  `lean-challenge-observe` post-task observer already discharges the plan-phase obligation
  structurally, at the `planned` resting status, with no `--force`, for every lean4 plan produced
  via `/orchestrate`. The sole residual is the already-documented `/orchestrate`-only reach (a
  `/revise`-produced plan gets no automatic snapshot); this is stated in the corrected rule as
  prose rather than absorbed silently.

## Plan Deviations

- **Phase 3, task "Redeploy ... confirm `RESULT=landed_verify_clean`"** altered: `deploy-headless.sh`
  reported `RESULT=landed_verify_red`, not `landed_verify_clean`, because its inline fast-gate
  battery includes gate 4 (task-reference lint), which fails on a single pre-existing finding
  against an untracked repo-root `.return-meta.json` file — debris from an unrelated,
  already-consumed dispatch (its referenced task directories #748-#750 already exist), outside
  this record's `file_scope`. Per the plan's own Contingency guidance, the out-of-scope file was
  left untouched rather than edited or deleted to force the result green. The phase's adjacent
  baseline-relative Verification bullet — gates 3 and 5 PASS, gate 4 showing exactly this one
  pre-existing finding and no finding naming any file this record edited — was satisfied and is
  the phase's actual mechanical bar; recorded as a `#### Reasoned Exclusions` entry in Phase 3 of
  the plan.

## Verification

- Build: N/A (documentation-only change)
- Tests: N/A (no test suite targets prose/index files directly; `generate-context-line-counts.sh --check`
  reports `CHECK PASSED`, 0 mismatches across all 613 entries)
- Files verified: Yes — both edited source-store files confirmed present with the new prose;
  deployed copies confirmed to carry the same prose and the `plan-authoring` keyword; forbidden-token
  hygiene grep returned no hit in newly inserted prose in either file; `git status --short` shows
  no hand-authored file under `.claude/**`.
- Gate-side scoped check (`verify-deploy.sh --only-gate 3,4,5 --findings`, post-deploy): gates 3
  and 5 PASS; gate 4 shows exactly the one pre-existing, out-of-scope finding present at the
  starting commit's own baseline measurement, naming no file this record edited.
- `verify-touched.sh --task-dir ... <touched paths>` (suite-side narrowing per this cycle's Batch
  Gate Deferral directive): both edited files had no mapped suite/class and were recorded via the
  OWED-NOT-PAID classification to `records/full-sweep-owed.jsonl`, to be discharged at the
  once-per-batch close rather than independently in this dispatch. The `--cost-class free`
  fallback battery it ran incidentally reported two failing suites
  (`test-lint-state-writer-boundary.sh`, `test-stall-reprompt-wiring.sh`); both were re-run
  standalone and confirmed unrelated to this record's files (the first passed cleanly standalone,
  consistent with parallel-run interference; the second fails identically standalone on a
  discrimination-anchor check against `skill-orchestrate/SKILL.md`, a file wholly outside this
  record's `file_scope`). Recorded via `issue-record.sh`, not fixed.

## Impacts

- A lean4 plan author pinning a `## Lean Challenge Statements` block now has an explicit,
  mechanically-reasoned precedence rule to resolve a Verification/pinned-block order conflict,
  and an authoring prohibition against creating one.
- A lean4 plan author whose phase Verification names `lean-challenge-snapshot.sh --check` now has
  a corrected, two-branch rule that no longer sends them into the exit-`73` dead end of
  scheduling the snapshot as an implementation-plan step; the obligation is now correctly placed
  on the plan-producing phase, with the `/orchestrate` producing call site's automatic discharge
  and its residual reach limitation both stated explicitly.
- The corrected rule is now reachable by a lean4 plan dispatch's own domain-gotcha query via the
  new `plan-authoring` keyword.

## Follow-ups

- None recorded as new work by this record. The `/orchestrate`-only reach gap (a `/revise`-produced
  plan gets no automatic snapshot) remains documented as a known, not-closed limitation, per the
  plan's own Non-Goals; extending the mechanism was explicitly out of scope.

## References

- `specs/539_lean_plan_challenge_block_authoring_contract/plans/01_plan-challenge-block-authoring-contract.md`
- `specs/539_lean_plan_challenge_block_authoring_contract/reports/01_plan_challenge_block_authoring_contract.md`
- `agent-system/extensions/lean/rules/plan-compliance.md`
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`
- `agent-system/extensions/lean/index-entries.json`

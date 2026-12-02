# Implementation Summary: Task #513

- **Task**: 513 - Mechanically detect a plan phase that closed without its own commit
- **Status**: [COMPLETED]
- **Started**: 2026-12-02T18:38:20Z
- **Completed**: 2026-12-02T19:30:00Z
- **Effort**: ~1 hour
- **Dependencies**: 418, 446, 449, 479 — all four terminal (archived) at implementation time; no
  conflicting work found
- **Artifacts**: plans/01_phase-commit-boundary-detector.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a mechanical, advisory detector for a phase-checkpoint-protocol deviation that previously
had no check at all: a plan phase marked closed with no commit of its own, including the
undeclared case where a commit exists but is not reachable from the expected ref. The detector
is wired into the existing per-phase-count corroborator at the point phase accounting is already
computed, so no existing caller needed editing, and its own contract (stdout shape, return code)
is unchanged.

## What Changed

- `agent-system/extensions/core/scripts/system-defect-record.sh` — added the eighteenth
  `--defect-class` enum member (`PHASE_COMMIT_BOUNDARY_ELIDED`) to the enum `case` block and the
  usage text's class list; updated both cardinality words in the file's comments/error message.
- `agent-system/extensions/core/context/patterns/system-defect-discrimination.md` — added the
  corresponding Signal A table row, Class (a) detection-point registry row (detecting site
  `skill-base-phase-commit-boundary`, Signal B deliberately unresolved), and the named-instance
  paragraph in the document's own house style.
- `agent-system/extensions/core/scripts/skill-base.sh` — added
  `skill_phase_closing_subject_matches` (a strict, colon-anchored positive predicate for the
  sanctioned `task {N} phase {P}: ` closing-commit shape) and `skill_phase_commit_boundary_check`
  (the per-phase resolver: for every closed phase heading, classifies `ok` / `missing` /
  `wrong-branch` against an expected ref, defaulting to `HEAD`). Wired the resolver into
  `skill_corroborate_phase_counts` via a new, optional fifth `expected_ref` parameter and a
  guarded call that cannot change the function's existing return value or stdout line; added the
  non-fatal `system-defect-record.sh` recorder call inside the resolver, once per non-`ok` phase.
- `agent-system/extensions/core/scripts/tests/test-corroborate-phase-counts.sh` — extended with
  direct fixtures for both new primitives, an end-to-end throwaway-git-repository fixture
  exercising all three outcomes and the subject-only regression guard, a wholly-gitignored-
  `specs/` early-return fixture, and red-first end-to-end fixtures for a coalesced-boundary
  commit (authored and observed failing before the wiring landed).
- `agent-system/extensions/core/context/contracts/phase-closure.md` — added the third-direction
  statement to the "Marker/commit synchrony is bidirectional" section: phase coalescing is a
  distinct violation neither existing direction (promotion-on-commit, no-promotion-without-
  evidence) covers, since a coalesced commit satisfies promotion-on-commit literally. Names the
  detecting function, its three finding classes, the pre-squash-ref precondition, the
  wholly-gitignored-`specs/` skip, and the one honestly-named uncovered case (a plan revision
  reusing a phase number).
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` for the two edited
  context files (`system-defect-discrimination.md` 644 -> 668; `phase-closure.md` 234 -> 261).

## Decisions

- The predicate lives beside its one consumer in `skill-base.sh` rather than in
  `commit-attribution-lib.sh`, because that library's fail-open direction is toward counting a
  commit, while this predicate's direction is the opposite (toward noticing an absence) — sharing
  a home would conflate two structurally different questions.
- `repo_root` for the guarded call is the file's own pre-existing `$SKILL_REPO_ROOT` ambient
  export, not a new parameter threaded through the corroborator's signature.
- Detection is advisory end to end — no blocking refusal anywhere. A detector firing at
  postflight-adjacent time cannot un-coalesce an already-landed commit; the value is a named,
  counted deviation visible to the next dispatch and the operator, not prevention.

## Plan Deviations

- None (implementation followed plan). Two measurement corrections to the plan's own stated
  hypotheses were recorded in the issue log and in each phase's progress notes: the cardinality
  word "seventeen" appeared on three lines of `system-defect-record.sh`, not two; and a manual
  smoke-test call with a deliberately-unresolved attributed path exits 3 (Signal B unresolvable),
  not 0, which still satisfies the real criterion (never the invalid-class error).

## Verification

- Build: N/A (shell scripts; `bash -n` and `shellcheck -S warning` clean throughout)
- Tests: `CORE_TEST_SUBJECT_MODE=source-store test-corroborate-phase-counts.sh` — 51 passed, 0
  failed (was 34 at the starting commit; red-first intermediate state measured 49 passed / 2
  failed against the unwired code). Deployed-subject default run, post-redeploy: 51 passed, 0
  failed.
- Files verified: Yes
- Real-history validation: the delivered check correctly reports a genuine coalesced phase
  boundary from this repository's own history (a sampled archived task's phase-1/2 coalesced
  commit) and from the consumer repository named in the task record (that task's own phase-18/19
  coalesced commit), and does not fire on either sanctioned conforming subject form
  (`task {N} phase {P}:` or the per-objective sub-step form) in either repository's sampled
  history.
- `verify-touched.sh` over each phase's own declared paths: clean at every phase (13/13, 22/22,
  22/22, 8/8 respectively, 0 failed, 0 NEW each time).
- `generate-context-line-counts.sh` (check mode): exits 0, all entries exact.
- `bash .claude/scripts/deploy-headless.sh`: landed, full verify-deploy gate — 42 checks, 0
  failures.

## Impacts

- A phase-checkpoint-protocol deviation that previously surfaced only via agent self-report (or
  not at all) now has a durable, mechanical record: every non-`ok` finding records a
  `PHASE_COMMIT_BOUNDARY_ELIDED` defect row, attributed as Signal-B-unresolved since the
  detecting function has no agent identity to attribute to.
- No existing caller of `skill_corroborate_phase_counts` needed editing — the function's stdout
  contract and return code are unchanged, and the fifth parameter is optional with a
  backward-compatible default.

## Follow-ups

- The detector does not distinguish a genuinely missing closing commit from a plan revision that
  reused a phase number already satisfied by an unrelated, earlier same-numbered commit. Closing
  that gap needs a `dispatch_seq`-bearing commit-message primitive this work does not introduce
  (named explicitly in `phase-closure.md`'s own coverage statement, and already recorded as an
  accepted residual risk in this task's own plan).
- A branch-aware caller wishing to pass a resolved work branch instead of relying on ambient
  `HEAD` can now do so via the corroborator's new optional fifth parameter; no current caller
  does this yet.

## References

- Plan: `specs/513_phase_commit_boundary_mechanical_check/plans/01_phase-commit-boundary-detector.md`
- Progress files: `specs/513_phase_commit_boundary_mechanical_check/progress/phase-{1,2,3,4}-progress.json`
- Handoffs: `specs/513_phase_commit_boundary_mechanical_check/handoffs/phase-{1,2,3,4}-handoff-*.md`

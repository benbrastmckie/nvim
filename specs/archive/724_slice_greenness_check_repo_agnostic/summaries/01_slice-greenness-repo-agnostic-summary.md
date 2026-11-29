# Implementation Summary: Task #724

- **Task**: 724 - Make the per-slice greenness check repo-agnostic and agent-system-provided
- **Status**: [COMPLETED]
- **Started**: 2026-11-28T13:50:00Z
- **Completed**: 2026-11-28T23:40:00Z
- **Effort**: ~9.5 hours (matching the plan's own estimate)
- **Dependencies**: Task 711 (completed), Task 723 (completed)
- **Artifacts**: plans/01_slice-greenness-repo-agnostic.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Built `scripts/slice-greenness.sh`, a new repo-agnostic per-slice greenness facility in the core
extension: a sibling to `scripts/slice-series.sh`, driven by that script's own series JSON and by
a repository's declared `verification_scope.closing_gate` command. It answers the question
`/slice`'s own STEP 4 disclaimer concedes it cannot: whether a built slice breaks anything that
was not already broken, relative to the base it was actually built on. All 7 plan phases are
`[COMPLETED]`; the facility is implemented, tested (41/41 in its own suite), integrated into
`/slice`, documented in a durable contract, and redeployed.

## What Changed

- `agent-system/extensions/core/scripts/lib/deploy-baseline-lib.sh` — added
  `deploy_baseline_command_snapshot`, a generic declared-command/named-run-dir findings-snapshot
  primitive (the `[CLOSING-GATE-UNUSABLE]` loud-failure exception included), plus header
  additions and a bidirectional cross-reference to `orchestrate-batch-gate.sh`'s own independent
  copy.
- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` — comment-only
  cross-reference above `_bg_closing_gate_snapshot`; no behavior change.
- `agent-system/extensions/core/scripts/tests/test-deploy-baseline-lib.sh` — six new cases for
  the new primitive (36/36 passing).
- `agent-system/extensions/core/scripts/slice-greenness.sh` — new (610 lines): CLI (`check
  [--only <id>] [--refresh] <document-path|->`), the refusal/exit-code convention, declared-gate
  resolution with an explicit skipped-no-command report on absence, distinct-commit enumeration,
  memoized ephemeral-worktree capture with a durable sha-keyed cache, and three-way
  classification (known-baseline / new-regression / `[UNDECLARED-DEPENDENCY]`).
- `agent-system/extensions/core/scripts/tests/test-slice-greenness.sh` — new (623 lines, 41/41
  passing): CLI/refusal/skip surface, memoization/teardown/cache-key/timeout cases, and the full
  classification/reclassification/exit-code/document-immutability suite.
- `agent-system/extensions/core/manifest.json`,
  `agent-system/extensions/core/scripts/tests/suite-classification.data`,
  `agent-system/extensions/core/scripts/tests/suite-selection-map.data` — declaration rows for
  the two new files.
- `agent-system/extensions/core/commands/slice.md` — STEP 4 disclaimer amended; new STEP 5
  post-build greenness step (printed, never gating); new STEP 6 bullet for a whole-series
  greenness report plus the undeclared-dependency outcome's own named line.
- `agent-system/extensions/core/context/contracts/slice-greenness-check.md` — new (170 lines):
  the durable contract for the facility.
- `agent-system/extensions/core/index-entries.json` — new entry for the contract document, plus
  a line-count correction on the pre-existing `repo-level-declarations.md` entry that this
  task's own edit staled (568 -> 591).
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — named the
  facility as the `closing_gate` field's second consumer, with the two consumers' deliberately
  opposite absence behavior recorded as a decision.
- `specs/724_slice_greenness_check_repo_agnostic/records/superseded-tools-disposition.md` — new:
  the durable retire-both record for the consuming repository's two superseded local tools
  (`build-pr-slices.sh`, `negctrl-pr-slices.sh`), which this task cannot and does not edit.

## Decisions

- Reused `deploy_baseline_new_findings`'s existing `comm -13` primitive for classification
  rather than re-deriving it; reused a NEW glob-match primitive (not the library's
  basename-equality one) for the undeclared-dependency reclassification, since a slice's
  `paths` are globs.
- Memoized the reference capture once per DISTINCT COMMIT (never globally, never per slice) —
  the minimum correct cost for a topology where a dependent slice's base is a sibling's own
  built commit, not the target.
- The skipped-no-command posture deliberately does NOT default to `verify-deploy.sh` on
  absence, unlike the batch gate stage's own `closing_gate` consumer — that default would be a
  false green for a consuming repository's own project code.
- The undeclared-cross-slice-dependency classification is reported only, never a proposed or
  automatic `depends_on` amendment, mirroring every other division-mutation seam in the `/slice`
  command family.
- The two Phase-2/3 test-fixture resolution bugs discovered and fixed during authoring
  (GUARD/LIBDIR independently preferring the deployed tree for a not-yet-deployed subject; an
  in-memory array silently losing its appends across a subshell-forking command substitution)
  are recorded as reusable lessons in the per-phase handoffs.

## Plan Deviations

- **Process deviation** (Phases 2+3): Phase 2's own checkpoint commit was not made before Phase
  3 implementation began in the same two files; both phases landed in one combined commit
  (`31e0528b3`), with Phase 3's own checkpoint commit a documented benign no-op. See
  `progress/phase-3-progress.json`'s `deviations` array.
- No other deviations. Every other phase followed its own plan section as written.

## Verification

- **Build**: N/A (shell scripts; no build step).
- **Tests**: `test-slice-greenness.sh` 41/41 passing (direct invocation, and again post-redeploy
  through the deployed-tree `run-all.sh` backend). `test-deploy-baseline-lib.sh` 36/36 passing.
  Every phase's own narrowed `verify-touched.sh`/`run-all.sh --fail-on-new` pass reported 0 NEW
  relative to the plan's recorded Measured Baseline (starting commit `739009457`).
- **Files verified**: Yes — every new/edited file confirmed present, byte-identical between
  source store and deployed tree (`diff`), and (for the two new scripts) executable.
- **Redeploy** (Phase 7, two attempts):
  - **Attempt 1**: landed (`RESULT=landed_verify_red`, exit 3); verify-deploy.sh's fast-gate
    battery reported 2 of 41 checks failed. These are gate-numbered checks inside
    `verify-deploy.sh` — a **different mechanism** from the shell-suite `known-failures.txt`
    rows the plan's Measured Baseline tracks, and **not** the same two failures the final
    scoped check later reported (see below).
    - **Gate 22 (shellcheck lint)**: a genuine **NEW** finding this task caused — Phase 1's
      added test case omitted a `# shellcheck disable=SC1090` directive three sibling cases in
      the same file already carry. **Fixed** (one line added) and confirmed clean with
      `shellcheck -S warning`.
    - **Gate 24 (dead-command-recommendation lint)**: timed out under its own 30s per-gate
      ceiling, flagged `[CONTENTION]` (host load 11.9-13.15, consistently >= the 2.0 threshold).
      Ground-truthed by running the lint directly with a 300s bound: it completed and reported
      99 genuine, **pre-existing** violations across 30 files, none touched by this task,
      confirmed pre-dating the starting commit via `git log`/`git show`. **Not fixed** — a
      corpus-wide `/research`/`/plan`/`/implement`-reference cleanup backlog wholly out of this
      task's scope. Recorded in `issues.jsonl`.
  - **Attempt 2** (after the gate-22 fix): landed; verify-deploy.sh reported 1 of 41 failed
    (gate 24 only, the same pre-existing out-of-scope condition).
  - **Final scoped check** (`verify-touched.sh --task-dir <task dir> <13 touched paths>`):
    narrowed set `56 passed, 2 failed (2 expected, 0 NEW), 1 skipped, 59 total` — the two
    failures (`test-gate-cache-equivalence.sh`, `test-verify-deploy-context-budget.sh`) are both
    of the four `known-failures.txt` rows the plan's own Measured Baseline recorded at the
    starting commit, confirmed pre-existing and unrelated to the gate-22/gate-24 findings above.
    OWED `--cost-class free` fallback (101 suites, for the two new markdown files with no
    suite-by-class mapping): `101 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 101 total`.
    Zero NEW findings anywhere in this task's own scoped verification history.
  - The complete 41-gate battery and full shell-suite set are explicitly **deferred to the
    orchestration close**, per the dispatch's own Batch Gate Deferral directive — never
    independently re-run here a third time.

## Impacts

- A consuming repository can now get a correct, memoized, three-way-classified per-slice
  greenness verdict from `/slice` itself, closing the exact gap its own STEP 4 disclaimer names
  ("nothing here proves slice `b` builds or passes without slice `c`").
- `deploy_baseline_command_snapshot` is now a reusable primitive any future declared-command
  consumer can call directly, rather than each re-deriving the same snapshot-and-sentinel logic.
- `verification_scope.closing_gate` now has two deliberately-asymmetric consumers, with that
  asymmetry recorded as a decision in `repo-level-declarations.md` rather than left to read as
  an inconsistency to a future maintainer.

## Follow-ups

- Gate 24's 99-violation, 30-file dead-command-recommendation backlog is a real, pre-existing,
  out-of-scope condition this task observed but did not fix — worth a dedicated future task.
- The consuming repository's own adoption of this facility, and the retirement of its two
  superseded local tools, remains that repository's own future work (see
  `records/superseded-tools-disposition.md`).
- A proposed-`depends_on`-amendment mode for the undeclared-dependency finding class remains
  available as a separate, additive feature, deliberately not built in this task.

## References

- Plan: `specs/724_slice_greenness_check_repo_agnostic/plans/01_slice-greenness-repo-agnostic.md`
- Report: `specs/724_slice_greenness_check_repo_agnostic/reports/01_slice-greenness-repo-agnostic.md`
- Contract: `agent-system/extensions/core/context/contracts/slice-greenness-check.md`
- Disposition record: `specs/724_slice_greenness_check_repo_agnostic/records/superseded-tools-disposition.md`
- Issues/wins log: `specs/724_slice_greenness_check_repo_agnostic/issues.jsonl`

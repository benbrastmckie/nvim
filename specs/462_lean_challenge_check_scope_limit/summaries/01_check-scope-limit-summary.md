# Implementation Summary: Task #462

- **Task**: 462 - Give `lean-challenge-snapshot.sh` identifier resolution a scope limit so a research prototype parked under a numbered task directory cannot trigger a false ambiguity failure
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T19:00:14Z
- **Completed**: 2026-12-01T19:30:53Z
- **Effort**: ~45 minutes
- **Dependencies**: None blocking (both named records were already archived complete)
- **Artifacts**: plans/01_check-scope-limit.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Both identifier-resolution sites in `lean-challenge-snapshot.sh` (the `--check` `os.walk` site
and the R2 `git ls-tree` fallback site) enumerated every `.lean` file in the target project,
so a compiled research prototype parked under a numbered task directory could collide with the
landed library declaration and force a false hard-exit 71. This task introduced one shared,
exported, Python-compatible exclusion pattern (`LEAN_TASK_DIR_PATH_RE`), consumed by both sites,
applied to the candidate file list before any ambiguity logic runs — so the ambiguity check
itself, and its genuine-ambiguity hard-failure behaviour, stay byte-for-byte unmodified while
the input set narrows. Six new regression cases plus two anti-vacuity assertions were added, the
script's own exit-code header and the `challenge-snapshot.md` design record were updated, and
the task closed with a redeploy.

## What Changed

- `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` — new exported
  `LEAN_TASK_DIR_PATH_RE="^specs/(?:archive/)?[0-9]{3}_[^/]+/"` pattern beside
  `LEAN_DECL_NAME_KW`; applied at the `--check` site (via a computed project-root-relative path)
  and the R2 fallback site (directly, since its paths are already repo-relative); the `--check`
  missing-identifier diagnostic amended to name the exclusion; exit-code header extended to
  document the ambiguity condition (previously undocumented at either site) and the new scope
  note.
- `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` — Cases S1-S6
  (positive and invariant-preserved cases at both sites, plus the `specs/evidence/` negative
  match and the `specs/archive/state.json` path-shape guard) and two anti-vacuity assertions
  (AV-S1, AV-S3) replaying S1/S3 against the pre-fix script extracted from the starting commit,
  both confirmed to fail there (observed rc=71) before being written. Suite total: 41 baseline
  + 8 new = 49 passed, 0 failed.
- `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` — new
  "Identifier-Resolution Scope" subsection; two new rejected alternatives (`--scope`/`--include`
  flag, and reading `state.json`'s `file_scope`); the `71` exit-code row extended; the
  "Gate Strength: Advisory Only" promotion paragraph restated on its one remaining ground
  (accumulated evidence from real runs), since the other ground it previously cited is exactly
  the defect this task removes.
- `agent-system/extensions/lean/index-entries.json` — `line_count` for `challenge-snapshot.md`
  reconciled by the deploy's regenerator.
- The deployed tree (`.claude/scripts/lean-challenge-snapshot.sh`,
  `.claude/scripts/tests/test-lean-challenge-snapshot.sh`,
  `.claude/context/project/lean4/domain/challenge-snapshot.md`) now mirrors the source store
  byte-for-byte.

## Decisions

- The exclusion is anchored to the numbered-task-directory shape specifically
  (`specs/(?:archive/)?[0-9]{3}_[^/]+/`), never to all of `specs/`, so `specs/evidence/**/*.lean`
  — a real, documented convention for proof-relevant Lean content outside the resolved library
  roots — stays enumerable (Case S5 pins this).
- The exclusion test is applied as a separate step after the `--check` site's existing
  `.git`/`.lake`/`lake-packages` `dirnames[:]` filter, not folded into it — different shapes
  (directory-name membership vs. an anchored path regex), kept separate.
- The promotion-ruling paragraph in `challenge-snapshot.md` drops its first ground entirely
  (rather than softening it), since that ground was exactly the defect this task's Phase 1 fix
  removes; restating it would leave a self-contradictory record.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (shell script, no compile step; `bash -n` clean on both edited scripts)
- Tests: `test-lean-challenge-snapshot.sh` 49 passed / 0 failed (41 baseline + 8 new, run both
  directly against the source-store script and, post-deploy, against the deployed tree).
  `test-lean-challenge-observe.sh` 29/0, `test-lean-plan-compliance-check.sh` 28/0 (both
  unregressed baselines). `generate-context-line-counts.sh --check`: 613/613 exact, 0 mismatch.
  `verify-touched.sh` over all four touched source-store paths: 9 directly-mapped suites all
  PASS; the one OWED (unmapped) path's cost-class-free fallback sweep (102 suites) also PASS on
  the discharging run.
- Files verified: Yes (diff read-through confirmed both `ambiguous` computations and both
  `sys.exit(71)` calls are textually unchanged at every phase; `diff -q` confirmed all three
  deployed files byte-identical to the source store).

## Impacts

- A research prototype under `specs/{NNN}_{slug}/` (live or archived) declaring a pinned
  Challenge-statement name no longer produces a false ambiguity failure at either
  identifier-resolution site, closing the loss this task's filing record described (a mechanical
  check silently replaced by a manual one).
- Two declarations of a pinned name in library source remain a hard, undiminished failure at
  both sites — the invariant this task was explicitly scoped to preserve.

## Follow-ups

- The exit-71 vocabulary's broader revision (observed by this task's own dependency record to be
  in progress elsewhere) should continue to treat the ambiguity condition documented here as
  part of `71`'s existing surface, not a new code.
- A pre-existing, untracked, out-of-scope stray file at the repo root
  (`.return-meta.json`, unrelated to this task) causes `check-task-references.sh` to report one
  unexempted occurrence in `deploy-headless.sh`'s fast-gate sweep; recorded via `issue-record.sh`
  for visibility, not remediated here since it is outside this task's `file_scope`.

## References

- Report: `specs/462_lean_challenge_check_scope_limit/reports/01_check_scope_limit.md`
- Plan: `specs/462_lean_challenge_check_scope_limit/plans/01_check-scope-limit.md`
- Design record: `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`

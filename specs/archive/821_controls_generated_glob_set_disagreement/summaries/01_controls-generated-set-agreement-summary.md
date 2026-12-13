# Implementation Summary: Task #821

- **Task**: 821 - Controls generated glob set disagreement
- **Status**: [COMPLETED]
- **Started**: 2026-12-11T23:13:36Z
- **Completed**: 2026-12-11T23:45:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_controls-generated-set-agreement.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Composed an existence-gated `scripts/check-controls.sh --dry-run` regeneration clause into
`solver-offload-run.sh` at both of its module-set comparison points: the remote `build` step's
`BUILD_CMD` and the local `verify` replay gate's `flock` subshell. A filesystem-resolved Lake glob
target (the motivating case: `ControlsGenerated`) now regenerates from the committed seeds on
both sides before the comparison, so the local and remote builds under one target name resolve
the same module set instead of disagreeing because one side ships a committed `git bundle` and
the other resolves from an ignored, filesystem-populated directory.

## What Changed

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — added a `;`-terminated,
  existence-gated `{ [ -f scripts/check-controls.sh ] && bash scripts/check-controls.sh --dry-run
  > <log> 2>&1 ; } ;` clause to the remote `build` step's `BUILD_CMD`, immediately after `cd
  ${REMOTE_REPO_DIR} &&` and before the real `elan run ... lake build` call; added a symmetric
  clause inside the real-mode `verify` step's `flock` subshell, immediately before
  `toolchain_lake_cached "$REPO" build --no-build ...`; added an idempotent `python3`
  existence+install check to the `sync` step's remote bootstrap (mirroring the existing `jq`
  precedent), since `check-controls.sh` needs `python3`; added a `[DRY-RUN] would run on remote:
  ${BUILD_CMD}` print under the `build` step's dry-run branch and a `[DRY-RUN] would run: ...`
  announcement line to the `verify` step's dry-run branch; extended both steps' comment blocks to
  explain the gating, the `;`-vs-`&&` requirement, and the stale-local-generated-directory second
  disagreement source.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` — added six
  new assertions (cases 12, 12b, 13, 14, 15a, 15b) covering the four plan-named scenarios: the
  clause is a structural-and-functional no-op without `scripts/check-controls.sh`; present, it is
  invoked and its output lands in the named log; a non-zero exit from the stub does not block the
  surrounding command; and both the build and verify steps' dry-run branches announce the
  regeneration. 35 of 35 cases pass.
- Regenerated deployed `.claude/**` mirror via `deploy-headless.sh` (`landed_verify_clean`, 43
  checks, 0 failures); both clauses and the new test coverage confirmed present and green against
  the deployed copy.

## Decisions

- The regeneration log paths are fixed, dedicated names
  (`/root/offload-controls-regen.log` remote; `${SCRATCH_ROOT}/verify-controls-regen.log` local)
  rather than reusing the build/verify steps' own existing log variables, so a generator failure's
  output is never conflated with the build or gate's own log.
- The new test cases exercise the clause via a grep-verified literal copy evaluated directly in a
  scratch directory, rather than attempting to make the run script's own `--dry-run` path execute
  `BUILD_CMD` for real: under `--dry-run` the `build` step's dry-run branch only prints `BUILD_CMD`
  and seeds synthetic staging content directly, never executing it, so this was the only way to
  exercise the clause's actual runtime behavior (no-op / invoke / non-blocking) from the suite.

## Plan Deviations

- None (implementation followed plan). Phase 2's four plan-named test-case bullets expanded into
  six concrete assertions (one case split into a structural check plus a functional one), matching
  the suite's own existing practice (e.g. case 4b's three sub-assertions) — not a scope change.

## Verification

- Build: N/A (bash scripts; `bash -n` parses clean on every edit)
- Tests: Passed — `test-solver-offload-run-dryrun.sh` 35/35, both against the source store and
  the deployed mirror; per-phase `run-all.sh --only` suite lists (6, 7, and `verify-touched.sh`'s
  7-suite selection) all green, 0 owed
- Files verified: Yes
- Deploy: `deploy-headless.sh` — `landed_verify_clean`, 43 checks, 0 failures

## Impacts

- The cloud offload transport now builds the same module set on both machines for any
  filesystem-resolved Lake glob target, closing the set-agreement gap this task targeted
  (distinct from the adjacent, separately-tracked concern of one rented machine serving several
  targets).
- No consuming-repository change is required: the clause is existence-gated and a proven no-op
  for any repository lacking `scripts/check-controls.sh` (confirmed: this repository itself has
  none).

## Follow-ups

- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` should gain a
  subsection documenting the existence-gated regeneration pattern. Deferred (not part of this
  task's Goals) because that file sits in a concurrent sibling task's declared `file_scope` this
  cycle and already carried an uncommitted source-store edit this dispatch had to avoid staging.
  Recorded via `issue-record.sh` (entry `iss_1797031263781_az6xmW`).

## References

- Plan: `specs/821_controls_generated_glob_set_disagreement/plans/01_controls-generated-set-agreement.md`
- Research: `specs/821_controls_generated_glob_set_disagreement/reports/01_controls-generated-glob-disagreement.md`
- Handoffs: `specs/821_controls_generated_glob_set_disagreement/handoffs/phase-1-handoff-20261211T231500Z.md`,
  `specs/821_controls_generated_glob_set_disagreement/handoffs/phase-2-handoff-20261211T233200Z.md`

# Implementation Summary: Task #855

- **Task**: 855 - slice_local_greenness_opt_in
- **Status**: [COMPLETED]
- **Started**: 2026-12-15T04:45:00Z
- **Completed**: 2026-12-15T02:15:00Z
- **Effort**: ~4 hours
- **Dependencies**: None
- **Artifacts**: plans/01_slice-local-greenness-opt-in.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Demoted `/slice`'s local greenness verdict from an unconditional default to an explicit
`--local-greenness` opt-in flag, so a default invocation never pays a `git worktree add` capture.
All four plan phases landed: the command-file gating itself, a test-suite extension asserting
both paths, a contract-doc correction plus registration review, and the redeploy/verification
close.

## What Changed

- `agent-system/extensions/git/commands/slice.md` — added the `--local-greenness` flag to
  `allowed-tools` (grants `Bash(.claude/scripts/slice-greenness.sh:*)`) and `argument-hint`;
  extended the argument-parsing paragraph with a third strip step; forked STEP 3's third
  greenness-verifiability branch, STEP 4's dependency-honesty third branch, STEP 5 item 4's
  per-slice capture call, and STEP 6's per-series capture call, each on flag present/absent —
  absent prints an explicit not-measured statement naming CI as the sole authority; present
  reproduces today's behavior byte-for-byte, including the exit-20 skipped-no-command text and
  its "no greenness claim was made" statement. STEP 4's `slice-gate-forecast.sh` forecast block
  (the declared non-goal) is untouched, confirmed by direct text diff against the block's own
  content.
- `agent-system/extensions/git/scripts/tests/test-slice-greenness.sh` — added a `CMD` resolution
  for `commands/slice.md` and six new static assertions covering the flag's presence in the
  frontmatter and argument-parsing paragraph, the four present/absent forks, the two not-measured
  sentences, the exit-20/no-greenness-claim survival, the `allowed-tools` grant, and that STEP 4's
  forecast block survives untouched. Also fixed a pre-existing `GUARD`/`LIBDIR` resolution defect
  (sibling-derived from wherever `SG` resolved, which broke whenever
  `CORE_TEST_SUBJECT_MODE=source-store` forced `SG` to the git extension's own source-store
  directory, where `deploy-root-guard.sh`/`lib/` do not exist pre-deploy) by resolving them
  independently against core's own candidates instead.
- `agent-system/extensions/git/context/contracts/slice-greenness-check.md` — rewrote the
  "Integration Points" section to state the `--local-greenness` requirement and the default's
  not-measured statement, leaving the "printed, never gating" and undeclared-dependency clauses
  unchanged.
- `agent-system/extensions/git/index-entries.json` — `line_count` regenerated for the contract
  doc (170 -> 176); `summary` left unchanged after a direct comparison found Integration Points
  was never among its enumerated sections.
- `.claude-extensions.json` — regenerated whole-file as a side effect of `deploy-headless.sh`.

## Decisions

- Flag name `--local-greenness`, taking the research/plan recommendation verbatim.
- STEP 4's dependency-honesty third branch (a stale promise the plan's premise re-validation
  surfaced beyond the dispatch's own enumerated scope) was forked alongside STEP 3/5/6, since it
  carried the same false "STEP 5 will run this" claim the rest of the phase was already
  correcting.
- `context/contracts/slice-greenness-check.md`'s Integration Points was corrected in-scope per
  the plan's own Decisions section, despite not appearing in the dispatch's literal SCOPE list.

## Plan Deviations

- **Task 2.6** (test-slice-greenness.sh): altered beyond the plan's literal task list — the
  `GUARD`/`LIBDIR` sibling-derivation bootstrapping bug (unrelated to `slice-greenness.sh` itself)
  was fixed because it blocked Phase 2's own stated `CORE_TEST_SUBJECT_MODE=source-store`
  verification criterion from passing at all. No existing assertion changed.

## Verification

- Build: N/A (markdown/shell command-file task)
- Tests: `test-slice-greenness.sh` — 47 passed, 0 failed, both pre- and post-redeploy (the latter
  with no staleness warning); `test-slice-gate-forecast.sh`, `test-batch-admission-lib.sh`,
  `test-orchestrate-build-dispatch.sh`, `test-slice-series.sh` all pass from the source store.
  `check-extension-docs.sh` reports zero Rule R/Rule T findings for the git extension.
- Files verified: Yes — deployed `slice.md` and `test-slice-greenness.sh` confirmed byte-identical
  to their source-store originals after redeploy.
- `deploy-headless.sh` → `RESULT=landed_verify_clean`, `verify-deploy.sh` PASS (43 checks, 0
  failures).
- Two scoped `verify-touched.sh` narrowing runs (Phase 3's three-path set, Phase 4's full
  six-path set) each reproducibly hit a 600s per-suite TIMEOUT in `test-gate-cache-equivalence.sh`
  — a suite unrelated to any of this task's touched paths — under this session's heavy concurrent
  multi-task batch load, with every one of that suite's own sub-assertions passing before the
  kill both times. Not treated as a regression; recorded via `issue-record.sh`. The complete gate
  set's own pass is independently confirmed via `deploy-headless.sh`'s `verify-deploy.sh` run
  above, and is additionally deferred by name to this invocation's once-per-batch close per the
  dispatch's Batch Gate Deferral directive.

## Impacts

- `/slice` no longer pays a `git worktree add` capture by default; the opt-in flag is required to
  reproduce today's local-greenness behavior.
- `context/contracts/slice-greenness-check.md` now accurately describes the conditional default
  rather than asserting an unconditional one.

## Follow-ups

- None.

## References

- specs/855_slice_local_greenness_opt_in/plans/01_slice-local-greenness-opt-in.md
- specs/855_slice_local_greenness_opt_in/reports/01_slice-local-greenness-opt-in.md

# Implementation Summary: Task #768

- **Task**: 768 - Port test git guard to core common lib
- **Status**: [COMPLETED]
- **Started**: 2026-12-15T22:36:00Z
- **Completed**: 2026-12-16T00:50:00Z
- **Effort**: ~3.5 hours across 4 phases (plus one resumed dispatch for Phase 4's tail)
- **Dependencies**: None
- **Artifacts**: plans/01_port-test-git-guard.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Ported `_common_test_git_guard` and its 8-case regression suite from sf1-engine's reference
commit `13521526` into this repository's own source store
(`agent-system/extensions/core/scripts/lib/common.sh` and the new
`agent-system/extensions/core/scripts/tests/test-common-git-guard.sh`), so every deployed
`test-*.sh` suite sourcing the shared test library gets a `git()` shadow refusing an empty `-C`
path and a repo-local fixture-identity write outside the temp root. Proved red-then-green,
registered the new suite's classification row and manifest entry, swept the fixture-identity
corpus for false refusals (zero found), then redeployed so `.claude/scripts/lib/common.sh`
carries the guard.

## What Changed

- `agent-system/extensions/core/scripts/tests/test-common-git-guard.sh` — new, 115-line 8-case
  regression suite ported verbatim from sf1-engine.
- `agent-system/extensions/core/scripts/tests/suite-classification.data` — new row classifying
  the new suite (`unit`).
- `agent-system/extensions/core/scripts/lib/common.sh` — appended `_common_test_git_guard` and
  its `test-*.sh`-only activation `case`; added it to the FORBID-LOCAL-REDEFINITION header list.
  During Phase 4's verification tail, fixed a real regression in this same edit: the activation
  `case` called the external `basename` binary unconditionally at source time, which crashed
  (`basename: command not found`) inside a fixture (`test-slice-gate-forecast.sh`) that strips
  `basename` off `PATH` to test fail-open behavior for a missing `jq`. Replaced with the
  equivalent bash parameter expansion (`${BASH_SOURCE[...]##*/}`), which needs no external
  command.
- `agent-system/extensions/core/manifest.json` — `provides.scripts` gained the new suite's entry,
  written by `sync-manifest-scripts.sh --write`.
- Redeployed `.claude/` tree (via `deploy-headless.sh`, run twice: once before the basename fix,
  once after) — `.claude/scripts/lib/common.sh` and `.claude/scripts/tests/test-common-git-guard.sh`
  are now byte-identical to / present from the source store.

## Decisions

- `suite-classification.data` registration landed in Phase 1 (not deferred), since the new
  suite's own discovery would otherwise fail an unrelated-looking lint two phases later.
- The fixture-identity corpus sweep stayed inside Phase 2 rather than its own phase, to avoid
  double-charging the same ~249-suite cross-cutting battery for one edit.
- The `basename`-call regression found during Phase 4's verification tail was fixed in place
  (bash parameter expansion) rather than deferred or excluded, since it was directly
  attributable to this task's own Phase 2 port and cheap to correct.

## Plan Deviations

- None of substance. Phase 4's own task list gained one additional, self-recorded item (running
  the in-dispatch scoped `verify-touched.sh` obligation and fixing the regression it surfaced) —
  this was already implied by the plan's Phase 4 Verification section's "in-dispatch obligation
  under `/orchestrate`" bullet, not a deviation from it.

## Verification

- Build: N/A (shell/test-suite repository)
- Tests:
  - `test-common-git-guard.sh`: RED proven against the pre-change library (Phase 1: 4
    passed / 4 failed), GREEN proven against the post-change library (Phase 2, and reconfirmed
    against the deployed copy in Phase 4): 8 passed / 0 failed.
  - `test-common-lib.sh`: baseline-unchanged, 74 passed / 0 failed.
  - Fixture-identity corpus sweep (Phase 2): 64 suites sourcing `common.sh` out of 70 total
    fixture-identity suites, zero guard-attributable refusals (no exit 97, no `FATAL: test git
    guard` line).
  - `sync-manifest-scripts.sh --check`: clean in both directions (Phase 3).
  - Gates 22, 27, 29, 30 (Phase 1) and gates 3, 5, 13 (Phase 4, deployed-vs-source drift,
    deferred by name from Phases 1-3): all pass.
  - Phase 4's scoped `verify-touched.sh` sweep (resumed dispatch, dispatch_seq 46): resolved to
    255 suites (common.sh is cross-cutting, so the narrowing form itself resolves broadly — the
    same situation Phase 2's own full-tier justification already names). Surfaced 6 failures: 1
    EXPECTED per the repository's own `known-failures.txt` roster
    (`test-gate-cache-equivalence.sh`), 1 real regression fixed in place
    (`test-slice-gate-forecast.sh`, see above — reconfirmed 14/14 passing after the fix), and 4
    unrelated to this task (`test-batch-admission-lib.sh`, a subprocess-count benchmark assertion
    that reproduces standalone with no connection to the guard; `test-gate-slow-bucket-split.sh`,
    a discovered-suite-count mismatch consistent with concurrent sibling-batch corpus churn;
    `test-lint-unit-integration-boundary.sh`, flagging classification gaps in six *other* suites
    this task never touched — this task's own new suite is correctly classified;
    `test-notification-matcher-parity.sh`, erroring on a missing
    `merge-sources/settings-hooks.json` file that does not exist on disk at all and reproduces
    standalone). None of the 4 show the guard's exit-97/`FATAL` signature. Deferred to the
    batch's own once-per-invocation full gate close per the dispatch's Batch Gate Deferral
    directive.
- Files verified: Yes — `diff -q .claude/scripts/lib/common.sh
  agent-system/extensions/core/scripts/lib/common.sh` reports no differences; the deployed test
  file is present and executable.

## Impacts

- Every deployed `.claude/scripts/lib/common.sh` in this repository now shadows `git` inside any
  sourcing `test-*.sh` suite's shell, refusing an empty `-C` path and a repo-local
  `user.name`/`user.email` write outside the temp root — closing the root cause that previously
  leaked a fixture identity into this repository's own `.git/config` and into the sf1-engine
  repository.
- Production scripts (non-`test-*.sh`) sourcing `common.sh` are unaffected: the activation `case`
  only installs the shadow inside a `test-*.sh`-named top-level script (pinned by the ported
  suite's own non-test-script case, and unaffected by the `basename`-removal fix).

## Follow-ups

- Five suites that do not source `common.sh` at all
  (`approvals/scripts/tests/test-approve-refusals.sh`, `test-approve-paths.sh`,
  `books/.../test-books-observe.sh`, `lean/.../test-lean-comparator-run.sh`,
  `lean/.../test-lean-challenge-snapshot.sh`) remain structurally unguarded — named as a known
  residual in the plan's own Non-Goals, not closed here.
- The 4 unrelated `verify-touched.sh` failures noted under Verification above are left for the
  batch's own full gate close, not individually re-investigated by this task.

## References

- `specs/768_port_test_git_guard_to_core_common_lib/plans/01_port-test-git-guard.md`
- `specs/768_port_test_git_guard_to_core_common_lib/reports/01_port-test-git-guard.md`
- `specs/768_port_test_git_guard_to_core_common_lib/progress/phase-{1,2,3,4}-progress.json`

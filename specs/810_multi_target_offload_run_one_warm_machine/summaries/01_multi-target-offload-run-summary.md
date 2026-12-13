# Implementation Summary: Task #810

- **Task**: 810 - Multi target offload run one warm machine
- **Status**: [COMPLETED]
- **Started**: 2026-12-12T22:48:14Z
- **Completed**: 2026-12-13T08:30:00Z
- **Effort**: ~5.5 hours
- **Dependencies**: Task 807, 821, 827, 831, 832 (all landed at HEAD before this task started)
- **Artifacts**: plans/01_multi-target-offload-run.md, reports/01_multi-target-offload-run.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`solver-offload-run.sh` now accepts repeated `--target` flags and builds the resulting list on
one rented machine via a single `lake build --package <RootPkg> <targets...>` invocation,
instead of renting one machine per target. The durable run record carries a `.targets` array as
its primary field with `.target` retained as a derived, space-joined display string so no
un-migrated reader observes a behavior change; the ledger and estimator both match by membership
against `.targets`, and the estimator reports a multi-target match's full cost together with its
share count, never a divided figure. The replay gate stays all-or-nothing across the whole
target list. One bounded, paid, two-target live run against the real consuming repository
confirmed the whole path end to end: one billed hour for both targets, one ledger row, a clean
replay for both.

## What Changed

- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` — `runstate_open`'s
  target positional is now variadic; writes `.targets` (array) plus the derived `.target`
  (space-joined string); refuses loudly when no target is given.
- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` —
  `toolchain_replay_refusal_diagnostic`'s fifth positional is now a variadic tail, threaded into
  its internal gate re-run; `toolchain_gate_failure_class` left untouched (already
  target-count-agnostic).
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — `TARGETS` array replaces the
  scalar `TARGET`: repeated `--target` parsing, the required-argument check, a `TARGET_ARGS`
  joined-display assembly, the remote `BUILD_CMD` interpolation, the `runstate_open` call, and
  all three local `verify`-step call sites (replay gate, refusal diagnostic, corroborating
  build). `--batch-list` stays run-scoped, never per-target.
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` — `--target NAME` filter is
  now match-if-member against `.targets`, with exact `.target` equality as the absent-field
  fallback for a pre-migration record.
- `agent-system/extensions/solver/scripts/solver-offload-estimate.sh` — target matching is now
  membership against `.targets`, same fallback; a multi-target match's output names the
  whole-run cost together with its share count.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` — multi-element
  `.targets` schema assertions, plus a no-target refusal assertion.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-ledger.sh` — membership
  filter and joined-column assertions, including an exact-vs-substring membership check.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-estimate.sh` — membership
  match and share-count assertion.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` — a 1-arg vs.
  2-arg direct-call assertion on the now-variadic diagnostic function.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` — six new
  cases (two-target, three-target, single-target-unchanged, `--batch-list` plus two `--target`)
  proving the multi-target path under `--dry-run` with no live API call.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — documents the
  multi-target shape, the decided verify semantics, the run-record schema, the cost consequence,
  the `--batch-list` interaction, and the measured (small-pair) memory profile with its own
  stated limitation.
- `agent-system/extensions/solver/index-entries.json` and `agent-system/extensions/solver/README.md`
  — registration descriptions updated to name the multi-target shape; the coupled line count
  regenerated twice (once per documentation phase).

## Decisions

- CLI surface: repeated `--target A --target B`, backward compatible with every existing caller.
- Run-record schema: `.targets` primary, `.target` retained as a derived joined display string.
- Ledger/estimator: membership matching against `.targets`, with an absent-field fallback to
  exact `.target` equality for pre-migration records.
- Cost attribution: a billed hour is indivisible — a multi-target match reports the whole-run
  cost together with its share count, never a divided per-target figure.
- Verify stays all-or-nothing at the Lake-invocation level; partial replay is a run failure.
- `--batch-list` stays run-scoped, never per-target.
- The paid measurement run was an ordinary agent decision under the authorization ladder's
  under-ceiling case, with the cumulative ceiling enforced mechanically at the run script's own
  preflight step.

## Plan Deviations

- **Task 6.4** altered: the plan named the consuming repository as `/home/benjamin/Projects/Logos`
  with root package `LogosAgentSystems`. Verified before spending anything that this path
  contains no package or directory of that name anywhere (a repo-wide grep returned zero hits;
  its real packages are `Logos` and `sparkle`). The real consuming repository — confirmed three
  independent ways (the actual repository's own `lakefile.toml` declaring that exact package
  name, every historical real-run ledger record's own `target_repo` field, and the presence of
  the small `Controls*` targets the plan itself references by name) — is
  `/home/benjamin/Projects/Sapience/sapience-hackathon`. The live run used the corrected,
  verified path; the root package name `LogosAgentSystems` was already correct.

## Verification

- Build: N/A (bash/jq scripts, no compiled build step)
- Tests: 11/11 source-store suites green (the same set and verdict measured at the starting
  commit), plus every per-phase scoped suite set green throughout
- `verify-deploy.sh --skip-slow --only-gate 3,4`: PASS, 3 checks, 0 failures (matches baseline)
- Files verified: Yes — deployed mirror confirmed byte-identical to the source store for every
  file this plan touched, post-redeploy
- Live run: `t810-multitarget-1`, two targets (`ControlsReachCanComplete`, `ControlsExhausted`),
  replayed cleanly in one invocation (1314 jobs up-to-date), one billed hour ($0.4431), one
  ledger row, server destroyed cleanly

## Impacts

- A batch of several small Lake targets against the same consuming repository can now share one
  rented machine, one provision/teardown, and one hourly minimum, instead of paying N times over
  for N targets.
- The ledger and estimator correctly attribute a multi-target run's cost without ever fabricating
  a divided per-target figure.
- The wide-multi-target memory question remains open for a future measurement (see Follow-ups);
  this task deliberately did not extrapolate a job/module limit from a small, cheap pair.

## Follow-ups

- The wide multi-target memory question is still open: whether a build spanning many targets, or
  targets individually as large as the consuming repository's `ControlsReach`-family runs, needs
  an explicit remote job or module limit. Settling it would need both a heavier target set and a
  true peak-memory-during-build capture mechanism (periodic sampling across the remote build's
  own duration) that this transport does not currently have.
- Whoever next plans a cross-task warm solving queue (the task this one's own research noted as
  depending on it) should re-check that task's premise — that multi-target-per-run alone may be
  sufficient — against what this task actually shipped, not against that task's own
  pre-implementation description.
- One unrelated, pre-existing test failure was observed during this task's own verification
  (`test-lint-state-writer-boundary.sh`'s "--verbose did not name the read-only-open EXEMPT
  reason for the no-mode case" assertion), confirmed unrelated to and predating this task by over
  a month; recorded non-blockingly and left for whoever owns that lint next.

## References

- `specs/810_multi_target_offload_run_one_warm_machine/reports/01_multi-target-offload-run.md`
- `specs/810_multi_target_offload_run_one_warm_machine/plans/01_multi-target-offload-run.md`
- `specs/810_multi_target_offload_run_one_warm_machine/progress/phase-{1..6}-progress.json`
- `specs/810_multi_target_offload_run_one_warm_machine/issues.jsonl`

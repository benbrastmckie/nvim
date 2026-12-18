# Implementation Summary: Task #900

- **Task**: 900 - Move the slowest core suites to an on-demand tier so the default battery fits one foreground call
- **Status**: [COMPLETED]
- **Started**: 2026-12-18T08:16:00Z
- **Completed**: 2026-12-18T10:07:47Z
- **Effort**: 4 hours
- **Dependencies**: None
- **Artifacts**: plans/01_slow-suites-on-demand-tier.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

A default gate 8 run now takes 102.1 s on this host (1-minute load 6.74 before, 5.59 after), against the 662 s the task description cites for gate 8 (`gate-cost-model.csv`, 2026-10-19; not re-measured here), and fits one 180 s foreground call with 78 s to spare. 48 suites moved to an on-demand tier declared in one roster file that `run-all.sh` reads; `--include-slow` runs everything, and any selection (including gate 8's touched-path narrowing) still runs a rostered suite. The full run under the flag is **not green**: 5 of 289 suites fail, none from this change (three were failing at the starting commit, one fails on an ambient orphan file, one fails whenever gate 8 really holds the gate locks). Phase 4 is closed `[COMPLETED WITH EXCLUSIONS]` for that reason.

## What Changed

- `agent-system/extensions/core/scripts/tests/suite-on-demand.data` — Created. The roster: 48 rows of basename, verdict (`keep`, `shrink`, `delete`) and the measurement behind it; the header states the 10 s membership rule and how a row leaves.
- `agent-system/extensions/core/scripts/tests/run-all.sh` — `--include-slow`; an unfiltered run drops roster members at the existing filtering site and prints `[run-all] On-demand tier: N suite(s) not run (tests/suite-on-demand.data); pass --include-slow to run them.`; `--only`, `--class`, `--tag` and `--cost-class` skip the roster whole. The `-h` range now covers the whole header.
- `agent-system/extensions/core/scripts/verify-deploy.sh` — gate 8 no longer chooses suites: the hints-threshold exclusion, the inline copy of the discovery walk and the cost-drift advisory are gone; unnarrowed it calls `run-all.sh` with no `--only`, narrowed it passes the touched selection whole. `--include-slow` added, refused with `--skip-slow` and with `--skip-unchanged` (exit 2). Gate 8 relays the tier line as `[ON-DEMAND] gate8: ...`. Gate 31 (slow bucket) deleted; the roster lint moved from gate 33 to gate 31. 324 lines out, 71 in.
- `agent-system/extensions/core/scripts/gate-registry.data` — 32 rows, contiguous.
- `agent-system/extensions/core/scripts/tests/test-gate-cache-equivalence.sh` — per-gate corpus loop removed, registry-row loop reduced to one gate, header and table brought in line. 765 s to 374 s side by side.
- `agent-system/extensions/core/scripts/tests/test-gate-slow-bucket-split.sh` — Deleted, with its `manifest.json` and `suite-classification.data` rows.
- `agent-system/extensions/core/scripts/tests/test-run-all-selection.sh` — seven roster cases (26 to 32) on their own four-suite fixture.
- `agent-system/extensions/core/scripts/tests/test-gate8-suite-selection.sh` — case G reworded; cases K to O; the stub can print a seeded tier line.
- `agent-system/extensions/core/scripts/tests/test-gate-registry-resolution.sh` — case 32 comment.
- `agent-system/extensions/core/scripts/tests/known-failures.txt` — one removed variable name dropped from a row's text.
- `agent-system/extensions/core/context/standards/shell-script-testing.md`, `agent-system/extensions/core/context/contracts/batch-gate-stage.md`, `agent-system/extensions/core/index-entries.json` — the tier documented; the `--jobs` default, the `--skip-slow` bullet and the gate id corrected; line counts refreshed.
- `agent-system/extensions/core/manifest.json` — one `provides.scripts` row added, one removed.
- `.claude-extensions.json` — rewritten by the redeploy. It was already dirty with a 993-line reordering this task did not make; the phase 4 commit absorbs that.
- `specs/decisions/suite-cost-delete-keep-verdict.md` — dated amendment to "Demotion-Tier Finding: Not Recommended".

## Decisions

- `--skip-slow` keeps its gate-level meaning (six call sites rely on it); `--include-slow` is the one new flag and the roster the one tier mechanism.
- The roster is an explicit file, not a threshold over `suite-cost-hints.txt`, which covers 160 of 289 discovered suites.
- The tier cut is 10 s and `JOBS_CAP` stays at 4. The seed counts were re-derived and matched the plan: 9 from the hints file, 39 from the research timings.
- Per-suite removal verdicts: `test-gate-cache-equivalence.sh` shrunk; `test-gate-slow-bucket-split.sh` deleted with its gate; `test-solver-offload-run-dryrun.sh` recorded as a shrink candidate (a fixed 15 s fake-build sleep), not edited; `test-context-reachability.sh` kept, its cost being one run of the tool over the live tree; the other 44 kept on demand. No suite was deleted for cost alone.
- A narrowed gate 8 whose selection resolves to zero real suites still calls `run-all.sh` with no `--only`, as it did before; it now carries `--override-batch-gate-deferral` like every other such call.
- The stale deployed copy of the deleted suite was removed by hand after the redeploy (the deploy is additive-only), once confirmed byte-identical to the committed source. `.claude/tmp/mail-guard-audit.log` was left alone: it is another extension's audit log.

## Plan Deviations

- **Task 1.scope** altered: the shrunk suite's cost was halved (765 s to 374 s) but it is not under the 200 s the plan expected; nothing further was removed.
- **Task 1.pass** altered: phases 1 and 2 share one selected pass (64 suites), because phase 2's edits were already in the tree while phase 1's six-minute timings ran.
- **Task 2.5** altered: the `-h` line range in `run-all.sh` now covers the whole header.
- **Task 2.pass** and **3.pass** altered: each selected pass had failures outside the plan's baseline set, all classified by re-run. `test-common-lib.sh`, `test-lint-source-store-suite-roster.sh` and `test-deploy-propagation.sh` fail only under the `CORE_TEST_SUBJECT_MODE=source-store` variable the plan told every pre-redeploy pass to export, and pass without it. `test-manifest-scripts-sync.sh` failed while the new roster was untracked. `test-verify-deploy-context-budget.sh` failed on gate 3 drift before the redeploy.
- **Task 3.2** altered: the zero-suite narrowed case, as under Decisions.
- **Task 3.3** altered: the relayed line is `[ON-DEMAND] gate8: ...`, printed with plain `echo` so `--quiet` does not hide it.
- **Task 4.2** altered: the non-suite gate run is 42 of 43, not a pass. Gate 13 is red on `tmp/mail-guard-audit.log`.
- **Task 4.5** altered: Measurement C has two failing suites outside the plan's baseline table; closed by reasoned exclusion in the plan.
- **Task 4.7** altered: the net line count is summed over this task's own commits; the plan's literal range command also counts sibling tasks' commits.

## Verification

- Build: N/A
- Tests: Failed in part, none from this change. Details below.
- Files verified: Yes

| Measurement | Command | Wall-clock | Load (1-min) | Result |
|---|---|---|---|---|
| A, default gate 8 | `verify-deploy.sh --only-gate 8` | 102.1 s | 6.74 before, 5.59 after | 241 suites run, 48 left out; FAIL on `test-lint-unit-integration-boundary.sh` alone (failing at the starting commit) |
| B, literal default battery | `run-all.sh --quiet --timings FILE` | n/a | 4.88 | exit 3, DEFERRED by a live batch-gate-pending marker after printing the 48-suite line; not overridden |
| default roster by name | `run-all.sh --only <241 suites>` | 92.5 s | 4.10 before, 5.01 after | 238 passed, 1 failed, 2 skipped |
| C, everything | `verify-deploy.sh --include-slow --only-gate 8` | 877.9 s | 4.12 before, about 11 peak, 2.44 after | 5 failing suites of 289 |

Measurement C's five failures: `test-batch-admission-lib.sh` (case 21e), `test-lint-unit-integration-boundary.sh` and `test-run-all-selection.sh` (four cases) were failing at the starting commit and are unchanged. `test-verify-deploy-context-budget.sh` fails in its baseline fixture on gate 13's orphan finding for `.claude/tmp/mail-guard-audit.log`. `test-gate-lock.sh` fails whenever it runs under a gate 8 that holds the gate locks: 2 of 2 narrowed gate 8 runs, and the same with `verify-deploy.sh` taken from the starting commit (with today's suites and `run-all.sh`); it passes 27 of 27 alone. `test-gate-cache-equivalence.sh` and `test-git-commit-scoped.sh` passed.

Other checks:

- Non-suite gates after the redeploy: 42 of 43 checks, 67 s. Gates 3 and 5 pass. Gate 13 fails on `tmp/mail-guard-audit.log` only.
- Net line count over `agent-system/`, this task's three source commits: +544 -670, **net -126**. Largest: `verify-deploy.sh` -253, the deleted suite -185, `test-gate-cache-equivalence.sh` -52; against `test-run-all-selection.sh` +123, `test-gate8-suite-selection.sh` +92, the roster +73, `run-all.sh` +51.
- New cases: `test-run-all-selection.sh` 43 passed, 4 failed (the four baseline cases); `test-gate8-suite-selection.sh` 44 passed, 0 failed. `lint-gate-registry.sh` 7 passed on the 32-row registry; `--only-gate 33` is refused as out of range.
- Selected passes from the source store before the redeploy: 64 suites (57 passed) and 111 suites (105 passed); every failure classified as above.
- Scoped touched-path check for phase 4 (`verify-touched.sh`, deployed mode, this phase's two paths): 41 of 44 selected suites passed, plus 102 of 102 in the owed fallback set. The three failures: `test-batch-admission-lib.sh` (baseline), `test-verify-deploy-context-budget.sh` (the orphan), and `test-update-task-status.sh`, whose specs-tree containment check tripped because this dispatch edited the decision record while it ran; it passes alone.
- The complete gate set was not run here. It is deferred to the batch stage of this orchestration.

## Impacts

- Nothing runs all 48 on-demand suites by default. The batch gate's cadence sweep now runs the default battery; a rostered suite runs there only when a touched path maps to it. The full run is `verify-deploy.sh --include-slow`, an operator action taking about 15 minutes.
- Gate ids changed: gate 31 is now the source-store suite roster lint; there is no gate 33.
- `verify-deploy.sh` gate 13 is red in this repository for every caller until the orphan detector excludes `tmp/mail-guard-audit.log`, so the batch stage's full gate run will report it, and `deploy-headless.sh` exits 3 on its inline check.
- A `.claude/` tree deployed before this change keeps a stale `scripts/tests/test-gate-slow-bucket-split.sh` until it is removed by hand or regenerated with `--wipe`; gate 13 names it.

## Follow-ups

- `test-gate-lock.sh` fails under a gate 8 that holds the gate locks. Not fixed here; it predates this change and needs its own record.
- The orphan detector needs an exclusion for `tmp/mail-guard-audit.log`, or the hook a different log path.
- Wire `--include-slow` into the batch gate's cadence-due sweep if the on-demand suites should run on a schedule (one line in `orchestrate-batch-gate.sh`, left out by the plan).
- Ten rostered suites measured at five times their hint or more; re-measure on a quiet host before treating their cost as intrinsic (each row says so).
- `suite-cost-hints.txt` still carries 543,000 ms for `test-gate-cache-equivalence.sh`; task 842 owns that file.
- The three suites failing at the starting commit are unchanged.
- The plan's pre-redeploy rule (export `CORE_TEST_SUBJECT_MODE=source-store` for a whole pass) falsely fails three suites; a later plan should scope the variable to the suites that need it.

## References

- `specs/900_slow_suites_on_demand_tier_default_battery/plans/01_slow-suites-on-demand-tier.md`
- `specs/900_slow_suites_on_demand_tier_default_battery/reports/01_slow-suites-on-demand-tier.md`
- `specs/decisions/suite-cost-delete-keep-verdict.md`
- `agent-system/extensions/core/scripts/tests/suite-on-demand.data`

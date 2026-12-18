# Implementation Plan: Task #900

- **Task**: 900 - Move the slowest core suites to an on-demand tier so the default battery fits one foreground call
- **Status**: [IMPLEMENTING]
- **Effort**: 8.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/900_slow_suites_on_demand_tier_default_battery/reports/01_slow-suites-on-demand-tier.md
- **Artifacts**: plans/01_slow-suites-on-demand-tier.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

The default shell battery cannot finish inside one 180 s foreground call: the 280 suites outside the nine hinted slow ones took 376.8 s at `--jobs 4` (research run, load 2.26 to 8.37). This plan adds one tier declaration, `scripts/tests/suite-on-demand.data`, that `run-all.sh` applies to unfiltered runs only, adds one inclusion flag (`--include-slow`) on `run-all.sh` and `verify-deploy.sh`, deletes gate 31 and gate 8's hints-threshold exclusion (the existing suite-level slow tier, which runs by default), and shrinks `test-gate-cache-equivalence.sh`. All edits land in the source store under `agent-system/extensions/core/`, followed by one redeploy. Done when a default gate-8 run measures under 180 s on this host with the load recorded, the full run under `--include-slow` shows no failure outside the recorded baseline, and the net line count over `agent-system/` is reported and not positive.

### Research Integration

Integrated from `reports/01_slow-suites-on-demand-tier.md`:

- The nine hinted suites are not enough; the tier is seeded at the 10 s cut (the nine plus 39 measured at 10 s or more), the one configuration measured under 180 s at the current jobs cap (125.6 s, load 6.79 to 13.55).
- `--skip-slow` is gate-level on `verify-deploy.sh` and six call sites depend on that meaning; it stays as it is. One inclusion flag is added; no second skip mechanism.
- `--gate8-touched` drops touched-selected slow suites from gate 8 today; the narrowed branch must pass the selection whole.
- The hints file covers 160 of 289 discovered suites, so the tier is an explicit roster, never a hints threshold.

Research claims re-checked at plan time against `HEAD` 6245cc3b8 (`agent-system/` last changed at 92733becf):

| Claim | Result |
|---|---|
| Nine hint rows at 30,000 ms or more, 1,077.7 s of 1,408.5 s over 160 rows | Confirmed (`awk -F, '$2>=30000'` over non-comment rows) |
| 39 non-tier suites measured at 10 s or more, 828.2 s | Confirmed from `reports/01_nonslow-timings.csv` (280 rows) |
| Three suites fail on the current tree | Confirmed by re-run; see Measured Baselines |
| Gate 31's registry row can simply be deleted | **Wrong.** The registry has 33 rows and `lint/lint-gate-registry.sh` Check E requires ids contiguous from 1. See Decision D3 |
| Only three suites reference gate 31 or the slow bucket | Confirmed by `git grep -lE 'gate31\|gate 31\|Gate 31\|slow-bucket\|slow bucket'` and a second pattern (`gate ?3[123]\b\|gate3[123]_run\|only-gate[ =][0-9,]*3[123]`): `test-gate-slow-bucket-split.sh`, `test-gate-registry-resolution.sh`, `test-gate8-suite-selection.sh` |
| The nine tier suites' own cost and verdict | Not measured by research; measured here, see Measured Baselines |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap path was provided in this dispatch.

## Goals & Non-Goals

**Goals**:
- A default `run-all.sh` run and a default gate-8 run skip the on-demand tier, say so in one line (count and flag), and measure under 180 s on this host.
- `--include-slow` runs everything; any `--only`, `--class`, `--tag` or `--cost-class` selection is never narrowed by the tier, including gate 8's `--gate8-touched` branch.
- One tier mechanism where two exist now: gate 31 and both hints-threshold parsers in `verify-deploy.sh` are deleted.
- Each on-demand suite carries a delete, shrink or keep verdict in the tier file; `test-gate-cache-equivalence.sh` is shrunk.
- Net line count over `agent-system/` is reported and not positive.

**Non-Goals**:
- Changing `--skip-slow`, its six call sites, or `JOBS_CAP`.
- Regenerating `suite-cost-hints.txt` or `gate-cost-model.csv` (task 842), a consumer-mode skip channel (task 876), load-aware gate verdicts (task 898).
- Fixing the baseline failures listed below, or the touched-path map's breadth.
- Wiring `--include-slow` into the batch gate or its full-sweep cadence (`orchestrate-batch-gate.sh` is not edited).
- Shrinking any on-demand suite other than `test-gate-cache-equivalence.sh` (and `test-context-reachability.sh` under the Phase 1 contingency).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Default run still at or over 180 s under sibling load (both passing research runs were within 55 s of the cap) | H | M | Phase 4 contingency: extend the roster from the run's own timings, redeploy, re-measure, at most two rounds, then return partial |
| On-demand suites rot unrun: nothing runs all 48 by default, and the batch gate's cadence sweep runs the default battery | M | M | The touched map still selects a tier suite when its subject is edited (requirement 3, pinned by a test); the docs name the full run as an operator action; wiring the cadence sweep is recorded as a follow-up, not built |
| Unnarrowed gate 8 goes back to calling `run-all.sh` with no `--only`, so `run-all.sh`'s own deferral guard and gate-lock bracket become reachable from gate 8 | M | M | Phase 3 passes `--override-batch-gate-deferral` on that call and pins it with a stub-argument case; `test-gate-lock.sh` and `test-batch-gate-pending-marker.sh` are in the phase's selected set |
| A cached default-tier gate-8 pass satisfies a later full run | H | L | `--include-slow` with `--skip-unchanged` is refused (exit 2) |
| Renumbering gate 33 to 31 leaves a stale reference | M | L | Scope Hypothesis in Phase 3 with two independent greps; `lint-gate-registry.sh` and `test-verify-deploy-gate-selection-crash-net.sh` derive ids from the registry |
| Every non-final phase's selected set is large (61 and 112 suites) and includes tier suites; no pass fits one foreground call | M | H | Phase 1 shrinks the 600 s suite first; every pass is launched detached and awaited with `kill -0` waits of 165 s or less per `context/patterns/bounded-build-waiter.md` |
| Pre-redeploy suite runs resolve stale deployed copies | M | H | Every pre-redeploy run is a direct source-store `run-all.sh --only` with `CORE_TEST_SUBJECT_MODE=source-store`; drift gates 3, 5 and 13 are deferred by name to Phase 4 |
| Shared territory with tasks 842, 876, 898 (`run-all.sh`, `verify-deploy.sh`, hints file); 876 edits the same filtering site | M | M | This plan's `file_scope` declares both scripts so the admission overlap gate serializes them; the hints file is not edited here |
| `.claude-extensions.json` is already dirty in the working tree at plan time (a 993-line reordering not made by this task) | L | H | Phase 4 inspects `git diff -- .claude-extensions.json` before redeploying and reports in the summary that the redeploy commit absorbs it |

## Decisions

- **D1. `--skip-slow` cannot carry the tier; `--include-slow` is its inverse.** `--skip-slow` means "no shell suites at all" at `deploy-headless.sh`, three `orchestrate-cycle-plan.sh` snapshots and two `command-gate-out.sh` snapshots; redefining it would make each run the default battery. Rejected: a `--skip-on-demand` flag (the default already skips; an opt-out flag would be dead).
- **D2. Tier cut at 10 s, jobs cap unchanged.** Rejected: the 20 s cut with `JOBS_CAP=8` (25 suites on demand, 148.9 s at load 1.32 to 7.56; thinner margin, and it changes a second variable whose standing rationale in `run-all.sh`'s header is a measured contention failure); the 15 s cut with a cap of 6 (modelled at 132 s, never measured). The roster is a data file, so a later idle-host re-measure can return a suite to the default battery by deleting its row.
- **D3. Gate 31 is deleted and gate 33 moves into slot 31.** Keeping gate 31 as an opt-in gate would keep about 200 lines that duplicate gate 8's mutex bracket. The registry must stay contiguous, so the highest gate (33, source-store suite roster lint) takes id 31; gate 32 keeps its id. Rejected: shifting 32 and 33 both down (touches one more gate for no gain); relaxing Check E.
- **D4. An explicit roster, read by `run-all.sh` only.** `verify-deploy.sh` stops deciding which suites run: unnarrowed gate 8 calls `run-all.sh` with no `--only`, narrowed gate 8 passes the touched selection whole. Rejected: a hints threshold (55 percent coverage, stale); a fourth column in `suite-classification.data` (two more parsers).
- **D5. The batch gate stays on the default tier.** Its narrowed gate 8 runs touched-selected tier suites; its cadence-due unnarrowed sweep runs the default battery. Passing `--include-slow` at the cadence sweep is a one-line follow-up left to a separate record.
- **D6. Removal verdicts.** `test-gate-cache-equivalence.sh`: SHRINK (Phase 1), because its cost is two mechanical per-gate loops whose property is already pinned per corpus class. `test-context-reachability.sh`: SHRINK if Phase 1's bounded look finds a single removable cause, else KEEP. The other seven hinted suites: KEEP on demand; each is the only regression suite of a script under active edit, on-demand status already removes its routine cost, and deletion would save nothing further while losing touched-path coverage. `test-gate-slow-bucket-split.sh`: DELETE, with the gate it tests. The 39 added suites: KEEP on demand, not inspected for content; ten of them measured at five times their hint or more, so their cost is not established as intrinsic. No suite is deleted for cost alone.

## Measured Baselines

Measured at plan time against `HEAD` 6245cc3b8 (`agent-system/` clean, last changed at 92733becf), from the source store.

| Gate or suite set | Command | Result | Load (1-min) |
|---|---|---|---|
| Nine hinted suites | `run-all.sh --quiet --jobs auto --only <nine>` | 7 PASS, 2 FAIL; run-all `TOTAL` 600.4 s | 2.98 start, 14.68 peak, 4.34 end |
| Three research-flagged suites | `run-all.sh --quiet --jobs 3 --only <three>` | 0 PASS, 3 FAIL (all NEW-classified) | 7.33 start |
| Non-suite gates 1-7, 9-30, 32, 33 | `.claude/scripts/verify-deploy.sh --findings --only-gate <list> <repo_root>` | PASS, 43 checks, 0 failures, 0 findings, 73 s | 9.77 during |
| Other 275 non-tier suites | research run, same tree | 275 PASS, 2 SKIP [CARRIED-UNVERIFIED: `reports/01_nonslow-timings.csv`; only its three FAIL rows were re-run here] | 2.26 to 8.37 |

Suites not green at the starting commit (the baseline set every criterion below is relative to):

| Suite | Baseline | Detail |
|---|---|---|
| `test-batch-admission-lib.sh` | FAIL, 140 passed, 1 failed | case (21e), layer 3 git-subprocess count |
| `test-lint-unit-integration-boundary.sh` | FAIL, 14 passed, 1 failed | 16 unclassified suites across 271 discovered in the deployed tests directory |
| `test-run-all-selection.sh` | FAIL, 36 passed, 4 failed | `case1`, `case1b`, `case3`, `case-fixture-b` (full-sweep sentinel for `coupled-surface-lib.sh`) |
| `test-gate-cache-equivalence.sh` | FAIL, killed at its 600 s per-suite bound | EXPECTED class via `known-failures.txt`; Phase 1 changes this suite |
| `test-git-commit-scoped.sh` | FAIL, 103 passed, 1 failed | fixture-containment check: this repository's `specs/events.jsonl` changed during AA8/AA9/AA10 while sibling sessions appended to it; ambient, not a tree defect |

Per-suite wall-clock of the nine under that load: `test-gate-cache-equivalence.sh` 600.3 s (timeout), `test-orchestrate-cycle-plan.sh` 393.3 s, `test-orchestrate-cycle-postflight.sh` 205.8 s, `test-verify-deploy-gate-selection.sh` 164.6 s, `test-git-commit-scoped.sh` 162.1 s, `test-verify-deploy-gate-selection-crash-net.sh` 151.1 s, `test-verify-deploy-context-budget.sh` 58.2 s, `test-context-reachability.sh` 41.9 s, `test-claude-refresh-matcher.sh` 35.4 s.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel.

Rules that hold in Phases 1 to 3 (before the redeploy):
- Run suites from the source store only: `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --timings FILE --only LIST`. Never `verify-touched.sh` and never a `.claude/scripts/` copy of an edited script; both read the stale deployed tree.
- Launch any run expected to pass 120 s detached (`nohup ... & echo $!`) and await it with `kill -0` loops of 165 s or less, one waiter per log.
- Re-run `suite_selection_select` once over the phase's whole `Files to modify` set at `HEAD` before the phase-end pass; the list in each Tier Justification is the plan-time output.
- Gates 3, 5 and 13 compare the deployed tree against the source store and are deferred by name to Phase 4. This is the planned shape, not a deviation.

### Phase 1: Shrink test-gate-cache-equivalence.sh [COMPLETED]

**Goal**: Cut the costliest suite's run time before any later phase has to pay it, and settle the two SHRINK verdicts.

**Tasks**:
- [x] Time the suite once as it stands, alone, from the source store, detached with bounded waits; record wall-clock and `/proc/loadavg`. *(completed: 600.3 s, killed at the 600 s bound after Case G22; 1-min load 2.92 start, 6.83 end)*
- [x] Delete the per-gate corpus-violation loop over `MECH_LOOP_GATES` (cases G1, G2, G4, G6, G10 and G22 already pin one gate per corpus class). Reduce the registry-row sensitivity loop over `MECH_LOOP_GATES` to one representative gate. Keep the cold baseline, the negative, mtime-independence and determinism cases, the invoke-function-body case, the realistic-sequence case and the library-level composite-key case. *(completed: registry-row case runs on gate 1; parts renumbered 0 to 7)*
- [x] Correct the header's stale counts and case list so every property the header names has at least one remaining case. *(completed)*
- [x] Time the suite again the same way; record both figures for the tier file row written in Phase 2. *(completed: 382.3 s through run-all.sh at load 6.72 to 5.97; 368 s and 374 s in two direct runs, the last 16 passed, 0 failed)*
- [x] Read the suite's `known-failures.txt` row against the post-shrink behaviour. Edit the row only if its text names a removed loop or its 600 s timeout mode is unreachable at the new cost; never remove the row (its consumer-repository exit-2 mode is unaffected). *(completed: the row named the removed `MECH_LOOP_GATES` list, now dropped from its text; row kept, the timeout stays reachable at 370 to 380 s under load 5 to 7)*
- [x] Spend at most 20 minutes locating why `test-context-reachability.sh` (358 lines) costs about 40 s. If one removable block explains it and the edit is under 30 lines, make it and time before and after; otherwise leave the file untouched and record KEEP with what was found. *(completed: KEEP, file untouched; the cost is the one `context-reachability.sh --root <repo>` run of the live-tree regression case, 58.7 s alone at load 3 to 9)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: The two `MECH_LOOP_GATES` loops are 34 of the suite's `verify-deploy.sh` invocations (17 gates each, counted from the loop headers at lines 303 and 481) and account for most of its cost; the post-shrink run is expected under 200 s. Confirm by the before and after timings. If the cost is not at least halved, stop and record what the timing shows before removing anything further. `agent-system/extensions/core/scripts/tests/test-context-reachability.sh` and `agent-system/extensions/core/scripts/tests/known-failures.txt` are contingency paths that may stay untouched.

**Tier Justification**: The edits are confined to leaf suite files and one roster row, covered by a direct source-store pass over the selector's whole plan-time output for this phase's paths (9 suites), `bash agent-system/extensions/core/scripts/tests/run-all.sh --only`
`test-context-reachability.sh,test-gate8-expected-new-distinction.sh,test-gate8-suite-selection.sh,test-gate-cache-equivalence.sh,test-generate-context-line-counts.sh,test-orchestrate-batch-gate.sh,test-orchestrate-cycle-plan.sh,test-run-all-failure-reporting.sh,test-run-all-selection.sh`

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-gate-cache-equivalence.sh` - delete one per-gate loop, reduce the other to one gate, refresh header
- `agent-system/extensions/core/scripts/tests/known-failures.txt` - review target; edit only under the stated condition
- `agent-system/extensions/core/scripts/tests/test-context-reachability.sh` - contingency shrink

**Verification**:
- `test-gate-cache-equivalence.sh`, run alone from the source store, exits 0 inside its 600 s bound, with before and after wall-clock and load recorded.
- The selected pass shows no failing suite outside the baseline set; `test-run-all-selection.sh` is baseline-unchanged at its four failing cases.
- Gates 3, 5 and 13 are deferred to Phase 4.

---

### Phase 2: Tier declaration and run-all.sh default [COMPLETED]

**Goal**: One roster file that `run-all.sh` applies to unfiltered runs, with `--include-slow` as the way to run everything.

**Tasks**:
- [x] Create `scripts/tests/suite-on-demand.data`: `#` comment header stating the membership rule (measured 10 s or more at `--jobs 4` under ambient load, 2026-12-18) and how a row leaves; then one TAB-separated row per suite, `basename`, `verdict` (`keep`, `shrink` or `delete`), `reason`. Seed it with the 48 suites in the roster table below. Re-derive both halves before writing: the nine from `awk -F, '$2>=30000'` over the hints file, the 39 from rows at 10,000 ms or more in `reports/01_nonslow-timings.csv`. Drop `test-gate-cache-equivalence.sh` only if Phase 1 measured it under 10 s; write its and `test-context-reachability.sh`'s verdict from Phase 1's result. *(completed: 48 rows, both counts re-derived and matching; test-gate-cache-equivalence.sh stays (374 s), verdict shrink; test-context-reachability.sh keep)*
- [x] For the seven non-hinted suites measured at 30 s or more (first seven rows of the second roster table), read each for at most five minutes for an obvious shrink (sleep-based waits, repeated fixture builds) and record `shrink` or `keep` with the finding in its row. Record only; none of those files is edited here. *(completed: six keep, one shrink candidate (test-solver-offload-run-dryrun.sh))*
- [x] Add the row `tests/suite-on-demand.data` to `manifest.json`'s `provides.scripts`, beside `tests/suite-cost-hints.txt`. *(completed)*
- [x] `run-all.sh`: add `--include-slow` (no argument). Read the roster from the file beside `run-all.sh` itself, which resolves the same way in source-store and deployed mode. At the existing single filtering site, before `TOTAL_DISCOVERED`, drop roster members when and only when there is no `--only`, no `--class`, no `--tag`, no `--cost-class` and no `--include-slow`. A missing or unreadable roster, and a row naming a suite that was not discovered, change nothing. *(completed)*
- [x] When one or more suites were dropped, print exactly one line that `--quiet` does not suppress, naming the count and the flag, of the form `[run-all] On-demand tier: N suite(s) not run (tests/suite-on-demand.data); pass --include-slow to run them.` With no roster file, output stays byte-identical to today. *(completed: the line goes to stdout at the filtering site)*
- [x] Update `run-all.sh`'s header: usage line, a `--include-slow` paragraph, and the jobs-cap paragraph's statement that the pool is bound by a 543 s straggler, which holds for an `--include-slow` run only. `JOBS_CAP` itself is unchanged. *(completed: the -h line range now covers the whole header)*
- [x] `test-run-all-selection.sh`, on the existing synthetic fixture: (1) roster present, unfiltered: the listed suite does not run, the line appears with the right count and flag, the tally total excludes it; (2) `--include-slow`: it runs and no line appears; (3) `--only` naming a roster suite runs it; (4) `--cost-class` or `--class` selection is not narrowed by the roster; (5) no roster file: byte-identical to the pre-existing absent-flag case; (6) a row naming an undiscovered suite is ignored; (7) the real roster file is well-formed (three fields, verdict in the closed set). *(completed: cases 26 to 32, on their own four-suite fixture)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: The seed roster is 48 suites: nine hinted (plan-time re-derivation) plus 39 carried from `reports/01_nonslow-timings.csv` (count re-derived at plan time; per-suite figures in the table are the research report's). Confirm both counts with the two commands in the first task; if either differs, the roster follows the re-derivation and the difference is recorded. `run-all.sh` is expected to grow by about 35 lines and the roster file to be about 60.

**Tier Justification**: The default selection of `run-all.sh` changes for its callers, covered by a direct source-store pass over the real suites the selector returned at plan time for this phase's paths (61 suites; the new roster file itself maps to no suite), `bash agent-system/extensions/core/scripts/tests/run-all.sh --only`
`test-approve-structural.sh,test-backlog-prompt-filter.sh,test-batch-gate-pending-marker.sh,test-common-lib.sh,test-deploy-baseline-lib.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-deploy-verify-overlap.sh,test-deploy-verify-wiring.sh,test-double-loading-check.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate8-expected-new-distinction.sh,test-gate8-suite-selection.sh,test-gate-cache-equivalence.sh,test-gate-lock-host-scope.sh,test-gate-lock.sh,test-gate-registry-resolution.sh,test-gate-slow-bucket-split.sh,test-git-commit-phase.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-challenge-observe.sh,test-lean-challenge-snapshot.sh,test-lean-plan-compliance-check.sh,test-lint-agent-contracts.sh,test-lint-branch-gated-sections.sh,test-lint-shellcheck-parallel.sh,test-lint-source-store-suite-roster.sh,test-lint-task-lookup-adoption.sh,test-lint-test-root-resolution.sh,test-lint-unit-integration-boundary.sh,test-manifest-scripts-sync.sh,test-mcp-merge-target.sh,test-measure-gate-costs.sh,test-option-render.sh,test-orchestrate-batch-gate.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-return-meta-status-vocabulary.sh,test-roadmap-command-registration.sh,test-routing-resolution.sh,test-run-all-failure-reporting.sh,test-run-all-parallel.sh,test-run-all-selection.sh,test-run-all-shared-fixture.sh,test-run-task-observers.sh,test-script-inventory.sh,test-skill-base-lifecycle.sh,test-solver-offload-fingerprint.sh,test-solver-offload-provider-seam.sh,test-source-store-path-lib.sh,test-validate-artifact.sh,test-validate-no-python-state-write.sh,test-validate-return-meta.sh,test-verify-deploy-context-budget.sh,test-verify-deploy-gate-selection-crash-net.sh,test-verify-deploy-gate-selection.sh,test-verify-touched.sh`

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/suite-on-demand.data` - new roster file
- `agent-system/extensions/core/scripts/tests/run-all.sh` - roster read, default exclusion, `--include-slow`, one-line notice, header
- `agent-system/extensions/core/manifest.json` - one `provides.scripts` row added
- `agent-system/extensions/core/scripts/tests/test-run-all-selection.sh` - seven new cases

**Verification**:
- `bash -n` on `run-all.sh`; the seven new cases pass; `test-run-all-selection.sh` otherwise baseline-unchanged at its four failing cases.
- `run-all.sh --only <one roster suite>` from the source store runs that suite (requirement 3 at the tool level).
- The selected pass shows no failing suite outside the baseline set (`test-lint-unit-integration-boundary.sh` baseline-unchanged at 16 violations or fewer).
- Gates 3, 5 and 13 are deferred to Phase 4.

Seed roster, hinted nine (hint s, plan-time measured s, verdict):

| Suite | Hint | Measured | Verdict |
|---|---|---|---|
| `test-gate-cache-equivalence.sh` | 543.0 | 600.3 (timeout) | shrink, done in Phase 1 |
| `test-verify-deploy-gate-selection-crash-net.sh` | 148.6 | 151.1 | keep |
| `test-orchestrate-cycle-plan.sh` | 106.6 | 393.3 | keep |
| `test-orchestrate-cycle-postflight.sh` | 68.1 | 205.8 | keep |
| `test-git-commit-scoped.sh` | 65.6 | 162.1 | keep |
| `test-context-reachability.sh` | 39.9 | 41.9 | shrink or keep per Phase 1 |
| `test-claude-refresh-matcher.sh` | 38.1 | 35.4 | keep |
| `test-verify-deploy-gate-selection.sh` | 36.8 | 164.6 | keep |
| `test-verify-deploy-context-budget.sh` | 31.0 | 58.2 | keep |

Seed roster, 39 added at the 10 s cut (research-measured s; hint s where one exists; all verdict `keep` unless the second task records `shrink`; "x5" marks a measurement at five times the hint or more, where the reason column says to re-measure before treating the cost as intrinsic):

| Suite | Ext | Measured | Hint |
|---|---|---|---|
| `test-orchestrate-dispatch-watchdog.sh` | core | 53.0 | none |
| `test-lint-option-rendering.sh` | core | 51.9 | none |
| `test-solver-offload-run-dryrun.sh` | solver | 43.5 | none |
| `test-deploy-propagation.sh` | core | 39.9 | 2.7 x5 |
| `test-gate8-expected-new-distinction.sh` | core | 34.1 | none |
| `test-sapience-mcp-registration.sh` | sapience | 33.1 | none |
| `test-slice-series.sh` | git | 31.6 | none |
| `test-manifest-scripts-sync.sh` | core | 27.8 | 0.6 x5 |
| `test-validate-artifact.sh` | core | 26.9 | 2.1 x5 |
| `test-lint-hook-registration-paths.sh` | core | 25.5 | 0.6 x5 |
| `test-lint-dead-command-recommendations.sh` | core | 25.0 | none |
| `test-git-commit-phase.sh` | core | 24.9 | 2.1 x5 |
| `test-update-task-status.sh` | core | 22.2 | 8.6 |
| `test-gate-lock.sh` | core | 22.0 | none |
| `test-measure-gate-costs.sh` | core | 21.7 | 3.4 x5 |
| `test-gate8-suite-selection.sh` | core | 20.6 | none |
| `test-literature-convert.sh` | literature | 18.5 | 23.7 |
| `test-run-all-selection.sh` | core | 17.9 | 4.3 |
| `test-orchestrate-suggest-next-batch.sh` | core | 17.9 | 2.5 x5 |
| `test-validate-state.sh` | core | 16.1 | 7.6 |
| `test-state-write-concurrency.sh` | core | 15.7 | 13.0 |
| `test-gate-contention-tagging.sh` | core | 15.4 | none |
| `test-orchestrate-batch-gate.sh` | core | 15.2 | 1.1 x5 |
| `test-orchestrate-conclusion-roadmap.sh` | core | 15.1 | none |
| `test-gate-registry-resolution.sh` | core | 14.9 | 9.9 |
| `test-batch-gate-pending-marker.sh` | core | 14.8 | none |
| `test-orchestrate-build-dispatch.sh` | core | 14.6 | 5.1 |
| `test-run-all-parallel.sh` | core | 14.5 | 8.7 |
| `test-lake-build-guard.sh` | core | 14.1 | 8.0 |
| `test-solver-offload-replay-gate.sh` | solver | 13.7 | none |
| `test-assess-repo-health.sh` | core | 13.2 | 6.1 |
| `test-git-snapshot.sh` | core | 12.9 | 12.8 |
| `test-solver-offload-runstate.sh` | solver | 12.4 | none |
| `test-batch-admission-lib.sh` | core | 12.4 | none |
| `test-deploy-baseline-lib.sh` | core | 12.2 | 0.7 x5 |
| `test-solver-offload-sweep.sh` | solver | 11.5 | none |
| `test-zotero-generate-export.sh` | literature | 11.3 | 12.0 |
| `test-guard-destructive-git.sh` | core | 10.1 | 10.2 |
| `test-guard-git-push.sh` | core | 10.0 | 7.2 |

---

### Phase 3: Gate 8 simplification, gate 31 removal, and docs [COMPLETED]

**Goal**: `verify-deploy.sh` stops choosing suites, gate 31 is gone, and the two context notes describe the result.

**Tasks**:
- [x] `verify-deploy.sh` flags: add `--include-slow` (usage line, header section, parser). Refuse at parse time, exit 2 with a named message: `--include-slow` with `--skip-slow`, and `--include-slow` with `--skip-unchanged` (a cached default-tier gate-8 pass must never stand in for the full run). `--skip-slow` is untouched. *(completed)*
- [x] `gate8_run`: delete the hints-threshold slow-set parse, the inline replica of `run-all.sh`'s discovery walk, the slow-exclusion loop and its `[COST-DRIFT]` advisory. Unnarrowed: call `run-all.sh` with no `--only`, plus `--include-slow` when the flag was given, plus `--override-batch-gate-deferral` (this script's own entry guard has already ruled on deferral for the invocation; today gate 8 always passes `--only`, so `run-all.sh`'s own guard never fires beneath it, and the override keeps that). Narrowed: pass `--only` with the touched selection whole. Keep both existing pass strings byte-identical, keep the narrowed-run forced cache ineligibility, and repoint the rerun-remedy strings at the selection array that remains. *(completed: the zero-suite narrowed case keeps its no---only call and also carries the override)*
- [x] Relay the roster notice: when `run-all.sh`'s output carries the `[run-all] On-demand tier:` line, gate 8 prints one line with the same count and flag. *(completed: relayed as `  [ON-DEMAND] gate8: ...`, not suppressed by --quiet)*
- [x] Delete `gate31_run`, `_gate31_signal_cleanup`, their header block, and every remaining mention of the slow bucket or gate 31 in `verify-deploy.sh`'s comments and `--skip-slow` text. *(completed: 190 lines)*
- [x] `gate-registry.data`: delete row 31; change row 33's id to 31 and place it in ascending order. In `verify-deploy.sh` rename `gate33_run` to `gate31_run` and update its `CURRENT_GATE`, numbered header line and `FINDING` token. *(completed: `--only-gate 33` is refused as out of range (1-32))*
- [x] Delete `scripts/tests/test-gate-slow-bucket-split.sh`, its `manifest.json` row and its `suite-classification.data` row. *(completed)*
- [x] `test-gate-registry-resolution.sh`: correct the case 32 comment (the live maximum is a lint gate, not the slow bucket); assertions stay. *(completed)*
- [x] `test-gate8-suite-selection.sh`, on its stubbed `run-all.sh`: reword case G (no slow-exclusion filter exists); add cases for (K) unnarrowed default: the stub receives no `--only` and no `--include-slow`, receives `--override-batch-gate-deferral`, and gate 8 relays the notice the stub prints; (L) `--include-slow` reaches the stub; (M) a `--gate8-touched` selection containing a roster suite carries that suite in `--only`; (N) `--include-slow --skip-slow` exits 2; (O) `--include-slow --skip-unchanged` exits 2. *(completed: 44 passed, 0 failed)*
- [x] Run `test-gate8-expected-new-distinction.sh` and `test-gate-lock.sh` from the source store right after the `gate8_run` edit; edit either only if it fails because its stub or assertion depended on gate 8 always passing `--only`. *(completed: 22 passed 0 failed and 27 passed 0 failed; neither edited)*
- [x] `context/standards/shell-script-testing.md`, "Suite runtime" section: add the on-demand tier (roster file, the unfiltered-only predicate, the one-line notice, `--include-slow` on both tools, both refusals, selection flags unaffected). Correct the `--jobs` bullet (the default is `auto`, capped at 4), the `--skip-slow` bullet (drop the suite count; it defers gate 8 wholesale) and the full-battery-invocation bullet (`test-verify-deploy-context-budget.sh` is on the on-demand tier). In "Gate 8's own touched-paths narrowing", state that the selection is passed whole, roster suites included. State the current design only: no task numbers, no draft-history phrasing. *(completed)*
- [x] `context/contracts/batch-gate-stage.md`: change the three gate 33 mentions to gate 31; add one paragraph to "Suite-Level Narrowing Convergence (Gate 8)" saying the cadence-due unnarrowed sweep runs the default battery, roster suites reach this stage only through `--gate8-touched`, and the full run is `verify-deploy.sh --include-slow`, an operator action. *(completed)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write --only` over the two notes (that deployed script is not edited by this plan and writes only the source store's `index-entries.json`). Read each note's `index-entries.json` `summary` against its new content and record the conclusion; neither note has a `README.md` row (plan-time grep over `agent-system/extensions/core` `README.md` files). *(completed: 1646 to 1667 and 818 to 825; both summaries still accurate, unchanged)*

**Timing**: 3.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: Gate 33 is referenced in three files outside `specs/`: `verify-deploy.sh` (function name, `CURRENT_GATE`, header line, `FINDING` token), `gate-registry.data` (one row) and `batch-gate-stage.md` (three mentions), per plan-time `git grep -E 'gate ?33\b|gate33_run|Gate 33\b'`. Confirm with that grep and with an independent one (`git grep -nE 'only-gate[ =][0-9,]*33\b|^33\||"33\. '` over the repository outside `specs/`). `verify-deploy.sh` is expected to lose about 275 lines (gate 31 and its cleanup helper about 200, the exclusion block about 75; the research report's estimate from line ranges, not a diff) and gain about 30. `agent-system/extensions/core/scripts/tests/test-gate8-expected-new-distinction.sh` and `agent-system/extensions/core/scripts/tests/test-gate-lock.sh` are contingency paths that may stay untouched.

**Tier Justification**: Gate 8's invocation of `run-all.sh`, one gate id and the flag surface change for callers in several files, covered by a direct source-store pass over the selector's whole plan-time output for this phase's paths (112 suites, one of which this phase deletes), `bash agent-system/extensions/core/scripts/tests/run-all.sh --only`
`test-approve-structural.sh,test-assess-repo-health.sh,test-backlog-prompt-filter.sh,test-batch-admission-lib.sh,test-batch-gate-pending-marker.sh,test-census-count.sh,test-central-log-lib.sh,test-check-record-versioning.sh,test-check-task-references.sh,test-claude-refresh-matcher.sh,test-claude-stop-notify.sh,test-commit-attribution-lib.sh,test-commit-source-store-path.sh,test-common-lib.sh,test-context-reachability.sh,test-deploy-baseline-lib.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-deploy-verify-overlap.sh,test-deploy-verify-wiring.sh,test-detect-noop-bash.sh,test-double-loading-check.sh,test-engine-written-state-paths-lib.sh,test-four-tier-conflict.sh,test-full-sweep-cadence.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate8-expected-new-distinction.sh,test-gate8-suite-selection.sh,test-gate-cache-equivalence.sh,test-gate-cache-lib.sh,test-gate-contention-tagging.sh,test-gate-lock-host-scope.sh,test-gate-lock.sh,test-gate-out-self-attribution.sh,test-gate-registry-resolution.sh,test-gate-slow-bucket-split.sh,test-generate-context-line-counts.sh,test-git-commit-phase.sh,test-git-commit-scoped.sh,test-git-corpus-enum-lib.sh,test-git-snapshot.sh,test-guard-destructive-git.sh,test-guard-git-push.sh,test-index-entries-schema.sh,test-init-specs.sh,test-install-uninstall-extension.sh,test-lake-build-guard.sh,test-lean-challenge-observe.sh,test-lean-challenge-snapshot.sh,test-lean-mcp-preflight-check.sh,test-lean-mcp-registration.sh,test-lean-plan-compliance-check.sh,test-lean-sorry-census.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-branch-gated-sections.sh,test-lint-hook-registration-paths.sh,test-lint-json-channel-discipline.sh,test-lint-shellcheck-parallel.sh,test-lint-task-lookup-adoption.sh,test-lint-test-root-resolution.sh,test-lint-unit-integration-boundary.sh,test-lint-verdict-extraction-anchoring.sh,test-manifest-scripts-sync.sh,test-mcp-merge-target.sh,test-measure-gate-costs.sh,test-notification-matcher-parity.sh,test-option-render.sh,test-orchestrate-batch-gate.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-conclusion-finalize.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-predispatch-review.sh,test-orchestrate-triage-classify.sh,test-orchestrate-unwind-dispatch.sh,test-plan-file-scope-harvest.sh,test-return-meta-status-vocabulary.sh,test-roadmap-command-registration.sh,test-routing-resolution.sh,test-run-all-failure-reporting.sh,test-run-all-parallel.sh,test-run-all-selection.sh,test-run-all-shared-fixture.sh,test-run-task-observers.sh,test-runtime-file-tracking.sh,test-sapience-context-scoping.sh,test-sapience-mcp-registration.sh,test-script-inventory.sh,test-skill-base-lifecycle.sh,test-slice-series.sh,test-solver-offload-fingerprint.sh,test-solver-offload-provider-seam.sh,test-source-store-path-lib.sh,test-specs-artifact-corpus.sh,test-specs-ignore-lib.sh,test-task-landing-verify.sh,test-task-reference-patterns-lib.sh,test-tts-notify.sh,test-validate-artifact.sh,test-validate-bounded-waiter.sh,test-validate-handoff-location.sh,test-validate-load-generator.sh,test-validate-no-python-state-write.sh,test-validate-no-record-versioning.sh,test-validate-no-task-references.sh,test-validate-return-meta.sh,test-verify-deploy-context-budget.sh,test-verify-deploy-gate-selection-crash-net.sh,test-verify-deploy-gate-selection.sh,test-verify-touched.sh`

**Files to modify**:
- `agent-system/extensions/core/scripts/verify-deploy.sh` - `--include-slow`, two refusals, `gate8_run` simplification, gate 31 deletion, gate 33 renamed to 31
- `agent-system/extensions/core/scripts/gate-registry.data` - row 31 deleted, row 33 renumbered to 31
- `agent-system/extensions/core/scripts/tests/test-gate-slow-bucket-split.sh` - deleted
- `agent-system/extensions/core/manifest.json` - one `provides.scripts` row removed
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - one row removed
- `agent-system/extensions/core/scripts/tests/test-gate-registry-resolution.sh` - case 32 comment
- `agent-system/extensions/core/scripts/tests/test-gate8-suite-selection.sh` - case G reworded, cases K to O added
- `agent-system/extensions/core/scripts/tests/test-gate8-expected-new-distinction.sh` - contingency
- `agent-system/extensions/core/scripts/tests/test-gate-lock.sh` - contingency
- `agent-system/extensions/core/context/standards/shell-script-testing.md` - "Suite runtime" and touched-paths sections
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` - gate id mentions, one paragraph
- `agent-system/extensions/core/index-entries.json` - `line_count` for the two notes; `summary` review target

**Verification**:
- `bash -n` on `verify-deploy.sh`; `bash agent-system/extensions/core/scripts/lint/lint-gate-registry.sh agent-system/extensions/core/scripts/gate-registry.data` exits 0 (ids contiguous 1 to 32).
- `git grep -nE 'gate31_run|gate 31|slow.bucket' -- agent-system` returns only the renamed roster-lint gate's own lines.
- Cases K to O pass; `bash agent-system/extensions/core/scripts/verify-deploy.sh --only-gate 4 <repo_root>` (the source-store copy) exits 0 over the edited notes.
- The selected pass, minus the deleted suite, shows no failing suite outside the baseline set, each baseline suite unchanged in its failing cases.
- Gates 3, 5 and 13, and any check of the deployed copies, are deferred to Phase 4.

---

### Phase 4: Redeploy, measure, and record [COMPLETED WITH EXCLUSIONS]

**Goal**: Deploy the change, take the three measurements the task's bar names, and amend the standing decision record.

**Tasks**:
- [x] Inspect `git diff -- .claude-extensions.json` (dirty at plan time, not from this task), then run `bash .claude/scripts/deploy-headless.sh`. *(completed: the pre-existing diff was a 993-line reordering not made by this task; the deploy landed (10 extensions) and exited 3 because gate 13 was red on two orphans)*
- [x] Confirm the deployed tree: `.claude/scripts/tests/suite-on-demand.data` exists, `.claude/scripts/tests/test-gate-slow-bucket-split.sh` does not, and the non-suite gates pass: `bash .claude/scripts/verify-deploy.sh --findings --only-gate 1,2,3,4,5,6,7,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32 <repo_root>` (baseline at the starting commit, over the then-numbered equivalent set: PASS, 43 checks). *(deviation: altered — the roster file is deployed; the deleted suite's deployed copy remained, byte-identical to the committed source, and was removed by hand as gate 13's remedy; the non-suite run is 42 of 43, red only on gate 13's orphan finding for `tmp/mail-guard-audit.log` (see Reasoned Exclusions))*
- [x] Measurement A, the default gate-8 run: record `/proc/loadavg`, launch `bash .claude/scripts/verify-deploy.sh --only-gate 8 <repo_root>` detached, await with bounded waits, record wall-clock from launch to exit, the on-demand notice line, the verdict and `/proc/loadavg` again. *(completed: 102.1 s wall-clock, load 6.74 before and 5.59 after; `[ON-DEMAND] gate8: 48 suite(s) not run`; verdict FAIL on `test-lint-unit-integration-boundary.sh` alone, the baseline failure)*
- [x] Measurement B, the literal default battery: `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --timings FILE`, detached. If it exits 3 (`DEFERRED`, a batch-gate-pending marker is live for this orchestration), record that and do not pass the override; Measurement A is then the recorded default-battery figure. *(completed: exit 3 DEFERRED after printing the 48-suite line, not overridden; the same 241 suites by name: 92.5 s, 238 passed, 1 failed, 2 skipped, load 4.10 to 5.01)*
- [x] Measurement C, the full run under the flag: `bash .claude/scripts/verify-deploy.sh --include-slow --only-gate 8 <repo_root>`, detached, bounded waits (expect over ten minutes); record wall-clock, load before and after, and the failing roster. *(completed: 877.9 s, load 4.12 before, about 11 at peak, 2.44 after; five failing suites, see Reasoned Exclusions)*
- [x] If Measurement A is at or over 180 s: take per-suite timings with `run-all.sh --only <default roster> --timings FILE`, add the costliest suites to the roster until (serial lane + pool sum / 4) x 1.2 is at or under 150 s, redeploy, and re-measure. At most two rounds; if it still does not fit, return partial with every measurement. Do not raise `JOBS_CAP`. *(completed: not triggered, Measurement A is 78 s under the bound; roster unchanged at 48)*
- [x] Net line count: `git diff --numstat 6245cc3b8 -- agent-system/` summed (insertions minus deletions); report the figure and the per-file breakdown. *(completed: this task's three source commits sum to +544 -670, net -126; the literal range command gives +2456 -705 because the range also holds sibling tasks' commits)*
- [x] Amend `specs/decisions/suite-cost-delete-keep-verdict.md`'s "Demotion-Tier Finding: Not Recommended" section with a dated note: the tier exists, where it is declared, the three measurements with their loads, and the per-suite verdicts. If the file is absent, record the same content in the implementation summary instead. *(completed)*
- [x] Record in the summary: the three measurements, the net line count, the roster's final size, and the follow-ups (cadence-sweep wiring; the ten suites to re-measure; task 842's stale 543,000 ms hint row). *(completed)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Verification: "the non-suite gate run above passes" | Gate 13 is red on one orphan finding for a runtime file this task did not create and whose detector is outside this task's `file_scope`. Gates 3, 5 and every other non-suite gate pass, and gate 13 reports nothing for a path this task touched. Nothing this task can change makes the check pass. | Post-redeploy run: `[verify-deploy] FAIL -- 1 of 43 check(s) failed`, `FINDING gate13 orphan file: tmp/mail-guard-audit.log`. `agent-system/extensions/email/hooks/mail-guard.sh:43`: `AUDIT_LOG=".claude/tmp/mail-guard-audit.log"`; the file's mtime is 2026-12-18 00:13 local. |
| Verification: Measurement C "no failing suite outside the baseline set", for `test-verify-deploy-context-budget.sh` | Its one failing case is its baseline fixture, which runs the real gate set and inherits the same gate 13 orphan finding. The gate 3 drift it showed before the redeploy is gone. | Run alone after the redeploy: `14 passed, 1 failed`; the failing case prints `FINDING gate13 orphan file: tmp/mail-guard-audit.log` and `[verify-deploy] FAIL -- 1 of 41 check(s) failed`. |
| Verification: Measurement C "no failing suite outside the baseline set", for `test-gate-lock.sh` | The suite fails whenever gate 8 really holds the gate locks while it runs. That holds at the starting commit too, so it is a failure the plan's baseline table missed (its figure for this suite came from a narrowed run, which takes no lock), not one this change introduced. | `verify-deploy.sh --findings --only-gate 8 --gate8-touched agent-system/extensions/core/scripts/tests/test-gate-lock.sh`: `FINDING gate8 ... test-gate-lock.sh`, 2 of 2 runs at load 2.0 and 1.1. The same command with `verify-deploy.sh` and `gate-registry.data` taken from 6245cc3b8: same finding. Alone, and with the guest lock variables exported but no holder: `27 passed, 0 failed`. |

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: Net line count over `agent-system/` is expected negative, on the order of 200 to 350 lines (about 275 out of `verify-deploy.sh`, 185 for the deleted suite, the removed loops in Phase 1; against about 60 for the roster, 35 in `run-all.sh`, 30 in `verify-deploy.sh` and about 150 of new test cases and prose). Confirm with the `git diff --numstat` command above. `deploy-headless.sh` is expected to remove the deployed copy of the deleted suite; if it remains, gate 13 reports it and its own remedy applies. `agent-system/extensions/core/scripts/tests/suite-on-demand.data` is a contingency path, edited only if Measurement A does not fit.

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration by `deploy-headless.sh`
- `.claude-extensions.json` - rewritten by `deploy-headless.sh`
- `agent-system/extensions/core/index-entries.json` - `line_count` auto-repair by `deploy-headless.sh`, if any remains
- `agent-system/extensions/core/scripts/tests/suite-on-demand.data` - contingency roster extension
- `specs/decisions/suite-cost-delete-keep-verdict.md` - dated amendment (exists at plan time)

**Verification**:
- Measurement A wall-clock is under 180 s, with load before and after recorded. Its verdict is baseline-relative: no failing suite other than `test-lint-unit-integration-boundary.sh` (in the default roster, FAIL at the starting commit).
- Measurement C: no failing suite outside the baseline set; `test-gate-cache-equivalence.sh` passes inside its bound; `test-git-commit-scoped.sh` may fail only in its fixture-containment case while another session writes `specs/events.jsonl`.
- The non-suite gate run above passes, including gates 3, 5 and 13 deferred from Phases 1 to 3.
- Net line count is reported and not positive.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check (`bash .claude/scripts/verify-touched.sh` with this phase's paths, valid now that the deployed tree is current) plus the measurements above; the complete gate set is deferred to the orchestration close and recorded as deferred. Standalone, run `bash .claude/scripts/verify-deploy.sh` directly.

## Testing & Validation

- [x] New cases: seven in `test-run-all-selection.sh`, five in `test-gate8-suite-selection.sh`, all passing from the source store and again after redeploy. *(completed: 43 passed with the four baseline failures, and 44 passed 0 failed; both ran again inside Measurement C)*
- [x] `lint-gate-registry.sh` passes on the 32-row registry. *(completed)*
- [x] Each phase's selected pass: no failing suite outside the Measured Baselines set. *(deviation: altered — non-baseline failures in each pass were classified as harness or ambient artifacts; see each phase's progress notes)*
- [x] Non-suite gates pass after redeploy (43 checks at baseline). *(deviation: altered — 42 of 43; gate 13 red on an ambient orphan, see phase 4's Reasoned Exclusions)*
- [x] Measurements A, B and C taken and recorded with load. *(completed)*
- [x] Net line count reported. *(completed: -126)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/tests/suite-on-demand.data` (new)
- Edited: `run-all.sh`, `verify-deploy.sh`, `gate-registry.data`, `manifest.json`, `suite-classification.data`, four suites, two context notes, `index-entries.json`
- Deleted: `scripts/tests/test-gate-slow-bucket-split.sh`
- Amended: `specs/decisions/suite-cost-delete-keep-verdict.md`
- `specs/900_slow_suites_on_demand_tier_default_battery/summaries/01_slow-suites-on-demand-tier-summary.md`

## Rollback/Contingency

Every phase commits per green sub-step, so a phase is undone with `git revert` of its commits followed by `bash .claude/scripts/deploy-headless.sh`. Removing the roster file alone (and redeploying) restores "run everything" in `run-all.sh` without touching the rest. If uncommitted work must be discarded, follow the rollback rung in `context/contracts/recovery.md` (snapshot first, with its out-of-scope override flag only for the deliberate whole-tree case); do not take a reverting snapshot as a routine checkpoint. If Measurement A cannot be brought under 180 s in two roster rounds, the phase returns partial with the measurements, and the remaining lever (the jobs cap) goes to the user.

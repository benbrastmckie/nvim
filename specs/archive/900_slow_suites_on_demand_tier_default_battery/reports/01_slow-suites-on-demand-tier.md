# Research Report: Task #900

**Task**: 900 - Move the slowest suites out of the default battery into an on-demand tier
**Started**: 2026-12-18T07:34:29Z
**Completed**: 2026-12-18T07:55:00Z
**Effort**: medium (one phased plan; about 5 source files plus tests, docs and a redeploy)
**Dependencies**: None. Related open records in the same territory: 842, 876, 898 (not part of this one)
**Sources/Inputs**: - Source store under `agent-system/extensions/core/` (`scripts/tests/run-all.sh`, `scripts/verify-deploy.sh`, `scripts/gate-registry.data`, `scripts/lib/suite-selection-lib.sh`, `scripts/verify-touched.sh`, `scripts/orchestrate-batch-gate.sh`, `scripts/tests/suite-cost-hints.txt`, `scripts/gate-cost-model.csv`); `specs/decisions/suite-cost-delete-keep-verdict.md`; three timed `run-all.sh --only ... --timings` runs taken in this dispatch
**Artifacts**: - `specs/900_slow_suites_on_demand_tier_default_battery/reports/01_slow-suites-on-demand-tier.md` (this report); `specs/900_slow_suites_on_demand_tier_default_battery/reports/01_nonslow-timings.csv` (per-suite wall-clock for the 280 suites outside the nine, `basename,wall_ms,result`)
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Demoting the nine hinted suites is not enough.** With those nine excluded, the remaining 280 suites took **376.8 s** at the default `--jobs auto` (4), measured in this dispatch with 1-minute load 2.26 at start and 8.37 at peak. That is twice the 180 s cap.
- **The hints file cannot define the tier.** It covers 160 of the 289 suites `run-all.sh` discovers in the source store. Of the 16 non-tier suites measured at 20 s or more, 9 have no hint row, and 5 of the 7 hinted ones are hinted under 3 s.
- **A suite-level slow tier already exists, and it runs by default.** `verify-deploy.sh` splits the battery into gate 8 (everything not hinted at 30 s or more) and gate 31 (the nine). The work is to make that tier opt-in, not to build one.
- **`--skip-slow` cannot carry this by itself.** It exists only on `verify-deploy.sh`, defers gates 8 and 31 wholesale, and six call sites in three orchestration scripts depend on that meaning. One inclusion flag is needed; no second skip mechanism is.
- **Requirement 3 is broken today in one path.** Under `--gate8-touched`, gate 8 drops any touched-selected slow suite and relies on gate 31 running the whole slow bucket. Once gate 31 is opt-in, that suite would run nowhere unless the narrowed branch stops applying the exclusion.
- **Two measured configurations fit under 180 s, both with thin margin under load**: tier at 10 s or more (48 suites) with jobs 4 ran in 125.6 s; tier at 20 s or more (25 suites) with jobs 8 ran in 148.9 s. Recommended: an explicit tier file seeded at the 10 s cut, with gate 31 deleted and its roster folded into `run-all.sh`'s own default.

## Context & Scope

Researched: what the default battery costs now, which mechanisms already split or skip suites, what `--skip-slow` means at each call site, how touched-path selection interacts with a tier, and what a default run would cost under several tier cuts. Not researched: the cost of the nine tier suites themselves (not re-run; their hint values are carried), a whole `verify-deploy.sh` default run with all gates, and behaviour on an idle host (this host was not idle at any point).

Premises in the task description, checked:

| Claim | Status |
|---|---|
| Nine suites over 30 s account for 1,078 of 1,409 serial seconds in the hints file | Confirmed: 9 rows at or above 30,000 ms sum to 1,077.7 s of 1,408.5 s over 160 rows (pattern: `awk -F, '$2>=30000'` over non-comment rows; cross-check: descending sort, the tenth row is 23,724 ms) |
| Hints file dated 2026-11-30 | The file's last commit is 2026-11-30, but its own header says the measurements were generated 2026-10-15 at load 2.62. Later rows were appended by hand (the 543,000 ms row among them) |
| Gate 8 last measured at 662 s | Confirmed as file content of `scripts/gate-cost-model.csv` (2026-10-19, two runs). That figure predates the gate 8 / gate 31 split and has not been re-measured |
| `test-gate-cache-equivalence.sh` at 543 s | Hint value only [CARRIED-UNVERIFIED: scripts/tests/suite-cost-hints.txt; the decision record's own re-timing of 576.6 s is marked contaminated there] |
| Core suites grew to 337 | Not reproduced. Source-store discovery finds 289 suites across ten extensions, 228 of them under core; the deployed tree holds 281 |
| Foreground Bash calls move to the background at 180 s | Not re-probed [CARRIED-UNVERIFIED: task 900 description]. Every wait in this dispatch was sized to 165 s or less and returned normally |
| Implement-phase median rose from 13.5 to 50 minutes | [CARRIED-UNVERIFIED: task 900 description, citing specs/events.jsonl] |
| `run-all.sh` has `--skip-slow` to reuse | False. `run-all.sh` has no such flag; its one mention is a comment. The flag belongs to `verify-deploy.sh` |

## Findings

### Codebase Patterns

**1. The existing split (gate 8 / gate 31).** `gate8_run()` in `scripts/verify-deploy.sh` replicates `run-all.sh`'s discovery walk inline, parses `suite-cost-hints.txt` for rows at or above `SUITE_SELECTION_COST_MODERATE_MS` (30000), and always invokes `run-all.sh --only <everything minus that set>`. `gate31_run()` parses the same file the same way and invokes `run-all.sh --only <that set>`. Both run by default; `--skip-slow` skips both through one `SKIP_SLOW` boolean. The split was scheduling only: its own header says "Nothing is dropped from the default battery". `gate31_run()` and its signal-cleanup helper span about 200 lines, most of them a copy of gate 8's two-level mutex bracket; the exclusion block in `gate8_run()` is about 75 more.

**2. What `--skip-slow` means.** Gate granularity, `verify-deploy.sh` only: "no shell suites at all". Call sites that depend on that: `deploy-headless.sh`'s inline verify, `orchestrate-cycle-plan.sh`'s pre, post and confirm snapshots, and `command-gate-out.sh`'s pre and post snapshots. Redefining it as "skip only the tier" would make each of those run the default battery, which is the cost those call sites were changed to avoid. So `--skip-slow` keeps its meaning, and the tier needs its inverse: one inclusion flag.

**3. `run-all.sh` has one filtering site and one notion of "unfiltered".** `--only`, then `--class`/`--tag`/`--cost-class`, all narrow `SUITES` before `TOTAL_DISCOVERED` is computed, so scheduling, timings, the tally and known-failure classification inherit the narrowing. The batch-gate deferral guard and the `specs/.gate-lock` bracket already key on "no `--only`, no class/tag/cost-class". A default-tier exclusion placed at that site and keyed on that predicate leaves every explicit selection untouched.

**4. Touched-path selection always arrives as an explicit `--only`.** `verify-touched.sh` resolves suites and calls `run-all.sh --only <list>`; its OWED fallback calls `--cost-class free`. Neither would be affected by a default that applies only to unfiltered runs, so requirement 3 holds there with no code. The exception is `verify-deploy.sh --gate8-touched`: the comment above the slow-exclusion filter states that "a touched path that happens to map to a now-relocated slow suite is excluded here exactly as it would be in the unnarrowed case", and `gate31_run()` never reads `GATE8_TOUCHED`. Today that means a narrowed batch gate still runs all nine tier suites; after the tier becomes opt-in it would mean a touched tier suite runs nowhere.

**5. The batch gate pays the whole tier on every invocation.** `orchestrate-batch-gate.sh` runs `verify-deploy.sh` at full depth with `--gate8-touched`. Gate 8 narrows; gate 31 does not. Gate 31's cache corpus is `@extensions`, so any source-store edit invalidates it.

**6. Touched selection is the remaining cost driver for hot files.** `suite_selection_select` on single paths, with the tier suites it picks and their hinted serial cost:

| Touched path | Suites selected | Tier suites among them | Tier cost (hints) |
|---|---|---|---|
| `scripts/verify-deploy.sh` | 39 | 6 | 904 s |
| `scripts/tests/run-all.sh` | 31 | 4 | 759 s |
| `scripts/lib/gate-cache-lib.sh` | 4 | 1 | 543 s |
| `scripts/git-commit-scoped.sh` | 24 | 4 | 278 s |
| `scripts/orchestrate-cycle-plan.sh` | 29 | 3 | 240 s |
| `scripts/claude-refresh.sh` | 1 | 1 | 38 s |

The first two rows are this task's own edit targets: the implementer's touched-path verification will exceed 180 s and must use sequenced bounded waits. `test-gate-cache-equivalence.sh` is selected for both.

**7. Measured cost of the battery without the nine.** `run-all.sh --quiet --jobs auto --timings F --only <280 basenames>` from the source store:

- Wall 376.8 s (run-all's own `TOTAL` row; 383 s including startup). 275 passed, 3 failed, 2 skipped. Load 2.26 at start, 5.71 at 200 s, 8.37 at 359 s. 24 cores, 63.5 GB RAM.
- Serial sum 1,183.5 s. The 151 of these suites that have a hint row are hinted at 330.8 s in total.
- By measured cost: 7 suites at 30 s or more (287 s), 32 between 10 and 30 s (541 s), 56 between 2 and 10 s (232 s), 185 under 2 s (123 s).
- The seven always-serial `LOAD_SENSITIVE_BASENAMES` suites cost 76.2 s before the pool starts.
- Three failures classified NEW in this run and again in the second run: `test-batch-admission-lib.sh`, `test-lint-unit-integration-boundary.sh` (16 unclassified suites across 271), `test-run-all-selection.sh` (4 of 40 cases). Cause not investigated; they are a red baseline the implementer will meet.

The 39 non-tier suites measured at 10 s or more (828.2 s of the 1,183.5 s):

| Suite | Extension | Measured s | Hint s | Result | Note |
|---|---|---|---|---|---|
| `test-orchestrate-dispatch-watchdog.sh` | core | 53.0 | none | PASS |  |
| `test-lint-option-rendering.sh` | core | 51.9 | none | PASS |  |
| `test-solver-offload-run-dryrun.sh` | solver | 43.5 | none | PASS |  |
| `test-deploy-propagation.sh` | core | 39.9 | 2.7 | PASS |  |
| `test-gate8-expected-new-distinction.sh` | core | 34.1 | none | PASS |  |
| `test-sapience-mcp-registration.sh` | sapience | 33.1 | none | PASS |  |
| `test-slice-series.sh` | git | 31.6 | none | PASS |  |
| `test-manifest-scripts-sync.sh` | core | 27.8 | 0.6 | PASS |  |
| `test-validate-artifact.sh` | core | 26.9 | 2.1 | PASS |  |
| `test-lint-hook-registration-paths.sh` | core | 25.5 | 0.6 | PASS |  |
| `test-lint-dead-command-recommendations.sh` | core | 25.0 | none | PASS |  |
| `test-git-commit-phase.sh` | core | 24.9 | 2.1 | PASS |  |
| `test-update-task-status.sh` | core | 22.2 | 8.6 | PASS |  |
| `test-gate-lock.sh` | core | 22.0 | none | PASS | serial lane |
| `test-measure-gate-costs.sh` | core | 21.7 | 3.4 | PASS |  |
| `test-gate8-suite-selection.sh` | core | 20.6 | none | PASS |  |
| `test-literature-convert.sh` | literature | 18.5 | 23.7 | PASS |  |
| `test-run-all-selection.sh` | core | 17.9 | 4.3 | FAIL |  |
| `test-orchestrate-suggest-next-batch.sh` | core | 17.9 | 2.5 | PASS |  |
| `test-validate-state.sh` | core | 16.1 | 7.6 | PASS |  |
| `test-state-write-concurrency.sh` | core | 15.7 | 13.0 | PASS | serial lane |
| `test-gate-contention-tagging.sh` | core | 15.4 | none | PASS |  |
| `test-orchestrate-batch-gate.sh` | core | 15.2 | 1.1 | PASS |  |
| `test-orchestrate-conclusion-roadmap.sh` | core | 15.1 | none | PASS |  |
| `test-gate-registry-resolution.sh` | core | 14.9 | 9.9 | PASS |  |
| `test-batch-gate-pending-marker.sh` | core | 14.8 | none | PASS |  |
| `test-orchestrate-build-dispatch.sh` | core | 14.6 | 5.1 | PASS |  |
| `test-run-all-parallel.sh` | core | 14.5 | 8.7 | PASS | serial lane |
| `test-lake-build-guard.sh` | core | 14.1 | 8.0 | PASS | serial lane |
| `test-solver-offload-replay-gate.sh` | solver | 13.7 | none | PASS |  |
| `test-assess-repo-health.sh` | core | 13.2 | 6.1 | PASS |  |
| `test-git-snapshot.sh` | core | 12.9 | 12.8 | PASS |  |
| `test-solver-offload-runstate.sh` | solver | 12.4 | none | PASS |  |
| `test-batch-admission-lib.sh` | core | 12.4 | none | FAIL |  |
| `test-deploy-baseline-lib.sh` | core | 12.2 | 0.7 | PASS |  |
| `test-solver-offload-sweep.sh` | solver | 11.5 | none | PASS |  |
| `test-zotero-generate-export.sh` | literature | 11.3 | 12.0 | PASS |  |
| `test-guard-destructive-git.sh` | core | 10.1 | 10.2 | PASS |  |
| `test-guard-git-push.sh` | core | 10.0 | 7.2 | PASS |  |

**8. Projected and measured wall-clock under tier cuts.** Model: (serial lane + max(longest pool suite, pool sum / jobs)) x 1.07, fitted on the one 376.8 s run at jobs 4 and therefore not independent of it. Cuts are applied to the measured values above, on top of the nine.

| Extra cut | Suites on demand (incl. the nine) | jobs 4 | jobs 6 | jobs 8 | jobs 12 |
|---|---|---|---|---|---|
| none | 9 | 378 (measured 376.8) | 279 | 230 | 180 |
| 30 s or more | 16 | 301 | 228 | 191 | 155 |
| 20 s or more | 25 | 225 | 170 | 142 (measured 148.9) | 114 |
| 15 s or more | 33 | 178 | 132 | 109 | 87 |
| 10 s or more | 48 | 103 (measured 125.6) | 72 | 57 | 41 |

The two confirming runs: 20 s cut, 264 suites, `--jobs 8`: 148.9 s (157 s with startup), load 1.32 at start and 7.56 at end. 10 s cut, 241 suites, `--jobs auto`: 125.6 s (136 s with startup), load 6.79 at start and 13.55 at end. Startup (discovery plus the shared fixture build) adds 7 to 10 s to each. The model under-predicts by 5 to 22 percent as load rises.

**9. The jobs cap's recorded rationale no longer holds for a default without the nine.** `run-all.sh`'s header holds `JOBS_CAP=4` on two grounds: the pool is bound by a 543 s straggler at any cap, and peak memory was 21,952 MB "against a 30GiB host". With the straggler out of the default pool the pool is sum-bound, and this host reports 63.5 GB.

**10. The standing decision record says the opposite.** `specs/decisions/suite-cost-delete-keep-verdict.md` records "No suite-level demotion tier exists today" and "A suite-level demotion tier is **not recommended**". Both predate gate 31. The same record re-timed `test-verify-deploy-gate-selection-crash-net.sh` at 78.68 s against its 148.6 s hint.

**11. Evidence for the per-suite removal verdicts the plan must state.**

| Tier suite | Hint s | Lines | Commits | Evidence bearing on delete or shrink |
|---|---|---|---|---|
| `test-gate-cache-equivalence.sh` | 543 | 680 | 7 | Cost is about 28 `verify-deploy.sh` invocations (the decision record's count, not re-counted), dominated by two mechanical per-gate loops over every cache-eligible gate. Digest logic is covered at unit level by `test-gate-cache-lib.sh`; six literal per-class cases already exist beside the loops. Rostered in `known-failures.txt` as load-sensitive: it has hit its own 600 s timeout with every assertion passing, and exits 2 in a consumer repository. Header counts ("23 registered gates", "147-suite battery") are stale against 33 registry rows |
| `test-verify-deploy-gate-selection-crash-net.sh` | 148.6 (78.7 re-timed) | 117 | 3 | One `--only-gate N` run per registered gate; cost scales with the registry. Selected by the touched map for `verify-deploy.sh` edits, which is when it can change verdict |
| `test-orchestrate-cycle-plan.sh` | 106.6 | 10,680 | 99 | Regression suite for the most-edited orchestration script; 36 `deploy-headless.sh` and 19 `verify-deploy.sh` references |
| `test-orchestrate-cycle-postflight.sh` | 68.1 | 7,316 | 89 | Same shape, unit class |
| `test-git-commit-scoped.sh` | 65.6 | 2,903 | 33 | Unit class, real git fixtures |
| `test-context-reachability.sh` | 39.9 | 358 | 3 | 40 s for a 358-line fixture suite with three commits; the cost source was not located |
| `test-claude-refresh-matcher.sh` | 38.1 | 2,759 | 16 | Selected only by `claude-refresh.sh` edits and one textual mention of `verify-deploy.sh` |
| `test-verify-deploy-gate-selection.sh` | 36.8 | 607 | 16 | 11 `verify-deploy.sh` invocations, all `--skip-slow` |
| `test-verify-deploy-context-budget.sh` | 31.0 | 358 | 10 | `context/standards/shell-script-testing.md` names its baseline case as the one required full-battery `verify-deploy.sh` invocation in the corpus |

### External Resources

None used. The question is internal to this repository.

### Generated/Derived Companion Surfaces

- `.claude/**` deployed mirror (`.claude/scripts/tests/run-all.sh`, `.claude/scripts/verify-deploy.sh`, any new tier file). Owner: `scripts/deploy-headless.sh`. Fully regenerated; nothing hand-authored survives.
- `manifest.json` `provides.scripts` (hand-maintained; checked by `test-manifest-scripts-sync.sh` and gate 3). A new data file under `scripts/tests/` needs a row beside `tests/suite-cost-hints.txt`; a deleted suite loses its row (`tests/test-gate-slow-bucket-split.sh` is listed).
- `scripts/tests/suite-classification.data` (hand-maintained; enforced by `lint-unit-integration-boundary.sh`). One row per suite; a deleted suite loses its row.
- `scripts/gate-registry.data` (hand-maintained). If gate 31 is deleted its row goes, and the suites that reference the id follow: `test-gate-slow-bucket-split.sh` (18 references), `test-gate-registry-resolution.sh` (2), `test-gate8-suite-selection.sh` (1). `test-verify-deploy-gate-selection-crash-net.sh` derives its id set from the registry and needs no edit. [COVERAGE-UNVERIFIED: `grep -rIlE 'gate31|gate 31|Gate 31|slow-bucket|slow bucket'` over agent-system/extensions / a second pattern for suites pinning the registry's row count or highest id was not run]
- Context line-count index: `generate-context-line-counts.sh` is named in `test-gate-cache-equivalence.sh`'s header as owed whenever a context doc grows. Applies if `context/standards/shell-script-testing.md` or `context/contracts/batch-gate-stage.md` is edited.
- `.claude-extensions.json` declares no `coupled_generated_surfaces` (the key is null).
- `scripts/tests/suite-cost-hints.txt` and `scripts/gate-cost-model.csv`: owned by `measure-gate-costs.sh`, which refuses a contaminated overwrite. Not regenerated here; regeneration is task 842's.

## Decisions

- Treated the nine as the hints file gives them and did not re-run them; their costs in this report are hint values.
- Measured the other 280 suites directly instead of trusting hints, because 129 of them have none.
- Took the measurements under whatever load the host carried (sibling dispatches were running), and recorded the load with each. No run here is an idle-host figure.
- Did not set `user_decision`: the tier cut and the jobs cap are both settled by the DONE WHEN criterion plus the table in finding 8.
- Left the three reproducibly failing suites uninvestigated; they are outside this task.

## Recommendations

1. **Tier declaration: one explicit file, not a threshold.** Add `scripts/tests/suite-on-demand.data` (basename, removal verdict, reason), read by `run-all.sh`. Delete the two hints-threshold parsers in `verify-deploy.sh`. A missing file means no exclusion, so fixture trees and old deploys keep running everything. Rejected: keying on `suite-cost-hints.txt` (55 percent coverage, stale, declared advisory, and its only sanctioned regeneration needs an idle host this machine does not offer); a fourth column in `suite-classification.data` (touches two more parsers).
2. **Seed the tier at the 10 s cut: the nine plus the 39 in finding 7's table.** Measured 125.6 s at jobs 4 under load 6.8 to 13.6. The 20 s cut needs jobs 8 to fit and left 31 s of margin at lower load. If 48 suites is judged too many, the alternative is the 20 s cut (25 suites) plus `JOBS_CAP=8`, measured at 148.9 s. [CORPUS-UNVERIFIED: the nine tier suites and a whole `verify-deploy.sh` default run / neither was run; only `run-all.sh` over the non-tier remainder was measured, at two cuts]
3. **`run-all.sh`: exclude tier members only on an unfiltered run**, at the existing filtering site, and print one unconditional line (count skipped, and the flag). Add `--include-slow`. Any `--only`, `--class`, `--tag` or `--cost-class` run is untouched, which satisfies requirement 3 for `verify-touched.sh` with no change there.
4. **`verify-deploy.sh`: delete gate 31 and gate 8's exclusion block.** Unnarrowed gate 8 becomes `run-all.sh [--include-slow]` and relays the one line; narrowed gate 8 passes the touched selection through whole. Add `--include-slow`; keep `--skip-slow` exactly as it is; refuse the two together. Refuse or bypass `--skip-unchanged` for gate 8 under `--include-slow`, because a default-tier pass would otherwise satisfy the cache for a full run. Fallback if deleting the gate proves too wide: keep gate 31, gate it on `--include-slow`, and still remove the exclusion from the narrowed branch.
5. **Batch gate stays on the default tier.** `orchestrate-batch-gate.sh` needs no flag; its narrowed gate 8 then runs touched-selected tier suites and nothing else from the tier.
6. **Removal verdicts to carry into the tier file** (the plan confirms each): SHRINK `test-gate-cache-equivalence.sh` by dropping the two mechanical per-gate loops and keeping the six per-class cases; investigate `test-context-reachability.sh` for a shrink; KEEP the other seven on demand. No suite is recommended for outright deletion on this evidence; `test-gate-slow-bucket-split.sh` is deleted with the gate it tests.
7. **Net line count.** Expected negative if gate 31 goes: about 275 lines leave `verify-deploy.sh` and one suite is deleted, against a tier file of about 60 lines and about 30 lines in `run-all.sh`. These are estimates from line ranges read, not a diff.
8. **Amend `specs/decisions/suite-cost-delete-keep-verdict.md`'s demotion finding** and correct `shell-script-testing.md`'s "Suite runtime" section, which still says the `--jobs` default is 1 and that `--skip-slow` defers "the 105-suite shell battery".
9. **DONE WHEN measurement.** Name the command (`run-all.sh` with no flags, and `verify-deploy.sh --only-gate 8`), record `/proc/loadavg` before and after, and take it with sequenced waits of 165 s or less.

## Risks & Mitigations

- **Tier suites rot unrun.** Nothing runs "everything" by default afterwards. The touched map still selects a tier suite whenever its subject is edited; beyond that the full run is an operator action. Name it in the docs; do not build a scheduler for it.
- **Margin under load.** Both passing runs were within 55 s of the cap, and a sibling's battery can add that. Combining the 10 s cut with a cap of 8 models at 57 s; not measured.
- **The implementer's own verification exceeds 180 s** (finding 6). Plan for sequenced bounded waits from the start.
- **Cache poisoning across tier modes** if gate 31 is deleted (recommendation 4 covers it).
- **Shared territory.** Tasks 842, 876 and 898 declare `run-all.sh`, `suite-cost-hints.txt` or `verify-deploy.sh`. Task 876 adds a skip channel at the same site in `run-all.sh`; order the two or batch them.
- **Red baseline.** Three suites fail on the current tree; one of them (`test-run-all-selection.sh`) tests the file this task edits.

## Context Extension Recommendations

None (meta task).

## Appendix

- Discovery count: `for e in */; do ls $e/scripts/tests/test-*.sh $e/scripts/test-*.sh; done` under `agent-system/extensions/` gives 289 paths, 289 unique basenames.
- Hints coverage: `comm` of discovered basenames against the hints file's first column: 129 unhinted, 0 hinted-but-absent.
- Flag census: `grep -rIl -- '--skip-slow\|SKIP_SLOW\|skip_slow'` over `agent-system/extensions/` returns 26 files, all under core.
- Measurement commands: `run-all.sh --quiet --jobs {auto|8} --timings FILE --only <list>`, launched with `nohup`, awaited by `kill -0` loops under `timeout 150` or `timeout 165`.
- Issue log: three entries recorded for this dispatch (two issues, one win).

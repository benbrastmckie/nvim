# Implementation Summary: Orchestration Simplification Pass

- **Task**: Simplify the orchestration layer after the route policy lands
- **Status**: [COMPLETED]
- **Started**: 2026-12-07T19:24:36Z
- **Completed**: 2026-12-07T21:45:00Z
- **Effort**: ~2 hours
- **Dependencies**: route-verdict policy series (research_agents_emit_route_verdict,
  planner_tiers_and_plan_verdict, orchestrator_route_policy, divide_probe_hold_moves,
  task_creation_entry_estimate, rolling_dispatch_and_shared_record_scope,
  roadmap_change_and_next_milestone, orchestrate_loop_robustness_quota_watchdog — all completed)
- **Artifacts**: plans/01_orchestration-simplification-pass.md, records/premise-correction.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The task description framed this as four removals and two script-size reductions. Research and
this plan's own re-derivation at HEAD both confirmed that premise was wrong: none of the four
named mechanisms is superseded, and neither target script has any unreferenced code to remove.
What this implementation actually delivered: the corrected premise on durable record, zero
record-versioning findings in the two target docs, a tested census script that makes the
retained mechanisms' removal condition mechanically checkable, a doc pointer to that check site,
and a clean redeploy with every DONE WHEN figure recorded below as measured rather than asserted.

## What Changed

- `specs/786_orchestration_simplification_pass/records/premise-correction.md` — new; durable
  correction record replacing the task's four-item supersession premise, with the re-derived
  figures table and the retired line-count criterion's evidence.
- `agent-system/extensions/core/commands/orchestrate.md` — rewrote three record-versioning
  findings (the `--failed-tasks` threading clause, the dispatch block's single-engine statement,
  the session-mint note) to state the current design directly; stayed at 22904 B, under the
  23500 B gate-20 ceiling.
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` — rewrote the
  authored-roadmap-batch short-circuit clause to state its width-floor condition directly.
- `agent-system/extensions/core/index-entries.json` — regenerated `conclusion-stage.md`'s
  `line_count` (678 -> 679) to match the edited file.
- `agent-system/extensions/core/scripts/orchestrate-route-verdict-census.sh` — new; tallies
  `route_verdict_history[].verdict` from `specs/state.json` and `specs/archive/state.json` by
  value and by round, and reports the needs_research-fork/`--fast`-row removal condition MET or
  NOT MET with the observed count.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-route-verdict-census.sh` — new;
  14-assertion regression suite (zero-entry, phased_plan-only, MET, absent/malformed state file,
  active+archive union fixtures).
- `agent-system/extensions/core/manifest.json` — declared both new files in
  `provides.scripts` via `sync-manifest-scripts.sh --write`.
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — added a pointer
  naming the census script as the removal condition's check site, and recorded the MEASUREMENT
  deferral condition, in "The `--fast` Decision" section.
- Deployed tree (`__WHOLE_TREE__`) — regenerated via `deploy-headless.sh`, clean verify
  (42 checks, 0 failures, slow bucket skipped by `--skip-slow`).

## Decisions

- Carried the plan's own decisions forward unchanged: the correction lives in a `records/` file
  rather than the task description; instrumentation was added instead of speculative removal; the
  two script line counts are measured and recorded, not reduced.

## Plan Deviations

- None (implementation followed the plan). Two issues were recorded non-fatally during the run
  (both via `issue-record.sh`, both expected/environmental, neither a regression from this task's
  edits): a Phase-2 `verify-touched.sh` run surfaced the expected pre-redeploy gate-5
  deployed-vs-source drift (resolved by this phase's own redeploy); a Phase-3 `verify-touched.sh`
  run (146 suites) surfaced one pre-existing `run-all.sh`-EXPECTED flaky timeout
  (`test-gate-cache-equivalence.sh`, 600s per-suite bound under concurrent host load) with 0 NEW
  failures.

## Verification

- Build: N/A (bash scripts/docs, no build step)
- Tests: `test-orchestrate-route-verdict-census.sh` 14/14 PASS; `verify-touched.sh` per-phase
  narrowed runs all green except the two expected/environmental items above
- `verify-deploy.sh --only-gate 3` PASS (2 checks, 0 failures)
- `verify-deploy.sh --only-gate 4,20` PASS (5 checks, 0 failures): gate 4 at 0 occurrences; gate
  20 with eager load 75545/75600 B, `commands/orchestrate.md` 22904/23500 B,
  `skills/skill-orchestrate/SKILL.md` 31104/31500 B
- `check-record-versioning.sh` on `commands/orchestrate.md`, `context/contracts/conclusion-stage.md`,
  and `docs/architecture/orchestrate-state-machine.md`: 0 BLOCKING, 0 ADVISORY on all three
- `sync-manifest-scripts.sh --check`: clean, no undeclared script
- Files verified: Yes
- Under `/orchestrate`: this phase's own touched paths were narrowed via `verify-touched.sh`
  (above); the complete gate set is deferred to the once-per-invocation orchestration close
  rather than independently re-run here, per the dispatch's Batch Gate Deferral directive.

### Census output, run against the deployed tree (verdict-accuracy figures)

```
Route-verdict census (sources: specs/state.json, specs/archive/state.json)
By verdict:
  implement: 4
  phased_plan: 5
By round:
  plan: 4
  research: 5
Removal condition (>=1 research-round implement_direct emission): NOT MET (observed count: 0)
```

Verdict-accuracy figures DONE WHEN asked for: 0 `implement_direct` emissions observed (so there is
no implement_direct-task-that-later-needed-a-plan population to measure accuracy against), and 0
`light_plan` rounds recorded (so there is no light-plan-needed-revision population either). Both
populations are currently empty — a measurement of 0/0, not a non-measurement.

### Line-count re-measurement (DONE WHEN's line-count criterion)

| Script | HEAD line count | Plan baseline (`d06527365`) |
|--------|------------------|------------------------------|
| `scripts/orchestrate-cycle-plan.sh` | 4438 | 4438 (unchanged) |
| `scripts/orchestrate-cycle-postflight.sh` | 3178 | 3178 (unchanged) |

This criterion is retired with evidence, not met: both scripts carry zero unreferenced functions
(22 and 4 respectively, every one with >=1 live call site elsewhere in `agent-system/extensions/`)
at both the plan's starting commit and at this task's completion. There is no dead code left over
from a superseded mechanism to remove; the growth across the route-policy series is the
route-verdict machinery itself. See `records/premise-correction.md` section (d) for the full
evidence.

### Wall-clock-share and plan-size measurement (deferred, not taken)

Deferred, per the plan's own Non-Goal: the population available right now is five
route-policy-series meta tasks (this series itself), not a representative batch. The condition
under which this becomes takeable: once a population of non-route-policy-series tasks has
accumulated enough research/plan rounds to be non-degenerate — `orchestrate-route-verdict-census.sh`'s
own tally (`By round`, above) is where that population's size is read going forward. The 150-task
sf1-engine baseline cited in the task description (30% median research+plan wall-clock share, 44KB
median plan) could not be re-derived from this repository and is carried unverified, per
`records/premise-correction.md`.

### The four removals the task description named (not performed)

1. **`needs_research` fork** — not superseded; retained per
   `docs/architecture/orchestrate-state-machine.md`'s "The `--fast` Decision" section with a
   removal condition this task's own census confirms is unmet. See
   `records/premise-correction.md` section (a).
2. **`--fast`'s plan-first default-triage row** — same section and same removal condition; NOT
   MET per this task's own census run above.
3. **`--force-phases`** — not a route-policy default special case; it is a user-explicit override
   that structurally bypasses the triage classifier, so there is no default case for the policy to
   supersede.
4. **`orchestrate-recover-outcome.sh`** — not a redundant recovery path; it is already the single
   shared `.return-meta.json` outcome-recovery helper, not a duplicate layered on separate paths.

Full evidence for each: `specs/786_orchestration_simplification_pass/records/premise-correction.md`.

## Impacts

- A future task deciding whether to remove the `needs_research` fork or the `--fast` plan-first
  row now has one command to run (`orchestrate-route-verdict-census.sh`) instead of re-deriving
  the removal condition by hand from `specs/state.json`/`specs/archive/state.json`.
- `commands/orchestrate.md` and `context/contracts/conclusion-stage.md` now state their current
  design only, with no phrasing relative to an unstated past.
- The task's own premise is corrected on durable record, preventing a future re-attempt at the
  same four removals without first reading the evidence against them.

## Follow-ups

- None. The removal condition and the wall-clock/plan-size measurement are both deferred by
  design, with their resumption conditions named above and in
  `docs/architecture/orchestrate-state-machine.md`; neither is a loose end this task left
  incomplete.

## References

- `specs/786_orchestration_simplification_pass/plans/01_orchestration-simplification-pass.md`
- `specs/786_orchestration_simplification_pass/records/premise-correction.md`
- `specs/786_orchestration_simplification_pass/reports/01_orchestration-simplification-audit.md`

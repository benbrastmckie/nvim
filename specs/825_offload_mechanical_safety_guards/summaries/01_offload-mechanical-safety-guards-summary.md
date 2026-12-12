# Implementation Summary: Task #825

- **Task**: 825 - Offload mechanical safety guards
- **Status**: [COMPLETED]
- **Started**: 2026-12-12T10:37:26Z
- **Completed**: 2026-12-12T11:40:00Z
- **Effort**: 1 hour 3 minutes (plan estimate: 5 hours)
- **Dependencies**: None
- **Artifacts**: plans/01_offload-mechanical-safety-guards.md, reports/01_offload-safety-guards-research.md
- **Standards**: status-markers.md, artifact-management.md, tasks.md, summary-format.md

## Overview

Three guards now sit in the solver cloud-offload transport: a reap with no `run_id` acts only on
run records the caller owns, every close path leaves an explicit cost state on its record, and a
cumulative ceiling is checked before each rental. All four plan phases are closed (three
`[COMPLETED]`, Phase 4 `[COMPLETED WITH EXCLUSIONS]` for one suite that cannot return a verdict on
this host), and this repository's deployed tree carries all three guards.

**Solving site: none.** No phase built a Lake target or solved anything, so nothing was
offloaded, nothing was solved locally, and nothing was rented. Spend for this task: 0 USD. Every
check ran shell suites against stub provider adapters.

**Two other repositories are still exposed to Guard 1's hazard.** See Impacts.

## What Changed

**Guard 1: owner stamp and reap predicate** (commit `e54c5cbac`)
- `runstate_open` stamps each run record with `owner`: `SOLVER_OFFLOAD_OWNER`, else
  `CLAUDE_CODE_SESSION_ID`, else JSON `null` (`runstate_owner_identity`).
- `solver-offload-reap.sh` with no argument reaps only open records whose `owner` is non-empty
  and equals the caller's own non-empty identity. Every other open record is listed in its own
  section (run id, owner or `unstamped`, `opened_at`, both reclaim routes) and never touched; the
  section never changes the exit code, under `--dry-run` or otherwise.
- **Orphan routes, as the task asked to be stated**: `solver-offload-reap.sh <run_id>` and
  `solver-offload-reap.sh --all`. Both are unguarded. `--all` is now a real flag and prints each
  foreign record's owner before acting. No staleness threshold: a healthy build leaves `run.json`
  unwritten for most of an hour.
- Untouched: `lib/solver-offload-dispose-lib.sh`, `provider_list_owned`'s role, the "still
  running, not mine" report, the snapshot report.

**Guard 2: explicit cost state on every close** (commit `773e0c685`)
- `runstate_close` writes `cost_basis: "unknown"`, `cost_usd: null`, `cost_unknown_reason` in the
  closing write when the record carries no cost. It never overwrites.
- `record-cost <run_id> [--resource-destroyed]` resolves to `billed-hours`, `no-resource`
  (explicit 0), or `unknown` (`price-table-miss`, written before the non-zero return).
- All four close sites call it best-effort: `do_destroy`, `cleanup_on_exit`, and the reaper's two
  close paths. A missing or failing ledger leaves the explicit unknown and never changes the
  closer's exit status.
- A machine that vanished before the reap closes as `unknown` / `server-gone-before-reap`.
- `view` shows `unknown` in the cost column with `COST-UNKNOWN(<reason>)` and flags `NO-RESOURCE`;
  the estimator samples only billed figures.

**Guard 3: cumulative ceiling** (commit `e56e4d413`)
- `offload-policy.json` carries `campaign_ceiling_usd: 10.00` beside `ceiling_usd: 5.00`.
- `solver_offload_campaign_ceiling_usd` reads it, independent of the other readers both ways.
- `solver-offload-ledger.sh check-campaign <run_id> <ceiling_usd>` sums the caller's own records,
  adds one billed hour of the run's shape, and refuses over the ceiling, on an unknown cost, or on
  a price miss. An open sibling is charged, not refused on.
- Called from `solver-offload-run.sh`'s `preflight` step and `solver-offload-snapshot.sh --create`,
  before any provider create call.

**Docs and deploy** (Phase 4)
- `cloud-offload.md` (578 to 675 lines): the reaper's ownership rule and three modes; "Cost State
  on Close"; "The Cumulative Ceiling".
- `offload-authorization.md` (153 to 197 lines): `campaign_ceiling_usd` in The Policy File; "The
  Cumulative Ceiling" under The Authorization Ladder, including where a refusal lands.
- `deploy-headless.sh` exit 0, `RESULT=landed_verify_clean`; all edited scripts, suites, the
  policy file, and both notes are byte-identical between source store and `.claude/` (`cmp`).

**Test counts** (starting to final, all passing): runstate 27 to 47, ledger 12 to 24, run-dryrun
35 to 47, policy 13 to 19, estimate 8 to 9. 51 new cases; no pre-existing assertion changed.

## Decisions

- **Guard 3 lives in `offload-policy.json`, not a per-invocation argument.** The task asked for
  this to be decided and recorded. A per-invocation argument alone is opt-in and bounds nothing
  when omitted; a policy field beside `ceiling_usd` is one number in one place. No
  `--campaign-ceiling` flag was added. No sticky state: the campaign is the set of run records
  carrying the caller's owner stamp.
- **The campaign scope is the agent session, which is wider than one `/orchestrate` invocation.**
  No narrower identity reaches the run script without threading a new flag through core.
- **`no-resource` needs disposal evidence, not the record alone.** A create call that returns no
  id leaves an intent-only record on a machine that was real; the closing site passes
  `--resource-destroyed` when it saw disposal destroy something.
- **`runstate_close`'s default applies only to the call that does the closing.** An
  already-closed record gains no cost state from a second close, and the reaper skips cost
  recording for a record it did not close. This keeps a re-reap from stamping legacy records.
- **Admission is `total <= ceiling`.** A closed same-owner record with neither a `cost_basis` nor
  a numeric cost is a refusal naming it.
- **A non-numeric `campaign_ceiling_usd` is noted on stderr and then treated as absent**, so the
  check is skipped, as the plan specified. This fails open on a typo; the stderr note is the only
  signal.

## Plan Deviations

- **Altered** (Phase 2): `runstate_close` default narrowed to the closing call, as above.
- **Altered** (Phase 2): one suite outside the plan's file list, `test-solver-offload-candidate-check.sh`,
  needed a one-line fixture change. Its history record had no `resources[]` entry and expected a
  billed hour; under the plan's own Decision 2 that record is correctly `no-resource`. The record
  now names its machine. The two closed fixture runs in the ledger suite got the same line.
  `file_scope` was widened for the extra file.
- **Altered** (Phase 4): closed `[COMPLETED WITH EXCLUSIONS]`, not `[COMPLETED]`. See the
  verification section.
- **Scope Hypothesis overruns** (all phases): script lines ran 3-5x the estimates (78 vs about
  30; 191 vs about 50; 211 vs about 45) and the two notes gained 141 lines vs about 40. About half
  of the script overage is comment and usage text. The structural predictions all held: no new
  script, library, record store, lock, or tracked fixture.

## Verification

- Phase 1: seven-suite `run-all.sh --only` list, 7 passed, 0 failed. `lint-shellcheck.sh` 0
  findings across 30 files.
- Phase 2: ten-suite list, 10 passed, 0 failed (after the candidate-check fixture fix; the first
  run was 9 passed, 1 failed).
- Phase 3: nine-suite list, 9 passed, 0 failed.
  `jq -e '.campaign_ceiling_usd >= .ceiling_usd'` exit 0. A simulation against the real price
  table in a scratch state directory admitted a default-shape run (0.4431 next, 10.00 ceiling).
- Phase 4: `verify-deploy.sh --skip-slow --only-gate 3,4,5,13,26` PASS (6 checks, 0 failures);
  `generate-context-line-counts.sh --check` passed.
- **Phase 4 scoped tier, not green on one suite**: `verify-touched.sh` over the 18 touched paths
  selected 37 suites: 36 passed, 1 failed (1 expected, 0 NEW). The failure is
  `test-gate-cache-equivalence.sh`, killed at the 600 s per-suite bound with every case it reached
  passing. Run alone it was killed the same way (13 cases passed). It is registered
  `load-sensitive` in `known-failures.txt` and reads no file this task touches. The OWED fallback
  set ran 102 passed, 0 failed.
- **Deferred, not run**: the complete gate set (`verify-deploy.sh`) is owed by the batch stage
  under this dispatch's batch-gate-deferral directive. `cloud-offload.md` has no suite-map row and
  is recorded OWED in `records/full-sweep-owed.jsonl`.
- **Not covered end to end**: `solver-offload-snapshot.sh` has no suite. Its close path is covered
  by the `runstate_close` default cases and its `check-campaign` call site is wiring over the
  tested subcommand. `bash -n` and shellcheck pass on it.
- No test makes a network call or rents a machine.

## Impacts

- **`sapience-hackathon` and `sf1-engine` remain exposed.** Both hold a deployed
  `solver-offload-reap.sh` without the ownership predicate (confirmed by `cmp` and a zero count of
  `runstate_owner_identity` in each). A bare reap issued from either still sweeps every open
  record on this machine, including this repository's. This task did not deploy into them: the
  source repository never writes into a consumer. Each is closed by reloading from inside itself:
  `bash .claude/scripts/deploy-headless.sh` (or the extension picker). `sf1-engine`'s deploy was
  already stale before this task, so its reload brings in more than these three guards.
- Runs opened from those two repositories are unstamped, so a bare reap from this repository
  reports them and leaves them alone.
- **`--all` changed meaning.** It was accepted and ignored; it now means "regardless of owner".
- **A real run now prints one more line at exit** (`[RECORDED] run ...: cost_basis=...`) and, with
  the policy deployed, one `[ADMITTED] campaign check: ...` line in `preflight`.
- **One `unknown` cost among a caller's records blocks that caller's next rental** until
  `record-cost <run_id>` resolves it. Failed provisions resolve to `no-resource`, so the common
  failure does not trigger this.
- **Legacy records are not backfilled.** The 21 closed records with no cost stay as they are; they
  carry no `owner`, so no campaign counts them.
- The initial ceiling is 10.00 USD per agent session. A long session running several
  `/orchestrate` invocations can exhaust it; the refusal routes to the over-ceiling arm.
- Two preflights passing at the same instant can overshoot the ceiling by one rental. Accepted;
  closing it needs a lock.
- A resumed agent session may get a new session id; its earlier records then read as not owned.
  This fails safe and either reclaim route recovers them. Whether resume preserves the id was not
  tested.

## Follow-ups

- Operator: reload `sapience-hackathon` and `sf1-engine` from inside each to close Guard 1 there.
- Operator: `test-gate-cache-equivalence.sh` now exceeds its 600 s bound even when run alone on
  this host (its cost hint says 543 s). Its `known-failures.txt` row is marked needs-owner.
- Not done, by the plan's non-goals: the three adjacent defects in the research report's
  Finding 10 (build-poll timeout read as success, a failed listing read as "nothing owned",
  candidate records listed as open).

## Registration Description Review

- `README.md` row for `cloud-offload.md`: enumeration was incomplete; added disposal with the
  reaper's ownership rule, the cost state on close, and the cumulative ceiling check.
- `index-entries.json` `summary` for `cloud-offload.md`: same three additions; `line_count` 675.
- `README.md` row for `offload-authorization.md`: enumeration was incomplete; the policy-file
  clause now names both ceilings and a clause names the cumulative ceiling subsection.
- `index-entries.json` `summary` for `offload-authorization.md`: same additions; `line_count` 197.
- Also brought in step: the `README.md` script-table rows for the reaper and the ledger.

## References

- Plan: `specs/825_offload_mechanical_safety_guards/plans/01_offload-mechanical-safety-guards.md`
- Research: `specs/825_offload_mechanical_safety_guards/reports/01_offload-safety-guards-research.md`
- Phase handoffs: `specs/825_offload_mechanical_safety_guards/handoffs/`
- Issue log: `specs/825_offload_mechanical_safety_guards/issues.jsonl` (4 entries this dispatch)
- Source: `agent-system/extensions/solver/scripts/` (`solver-offload-reap.sh`,
  `solver-offload-ledger.sh`, `solver-offload-run.sh`, `solver-offload-snapshot.sh`,
  `solver-offload-estimate.sh`, `lib/solver-offload-runstate-lib.sh`,
  `lib/solver-offload-policy-lib.sh`)
- Docs: `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`,
  `offload-authorization.md`, `offload-policy.json`

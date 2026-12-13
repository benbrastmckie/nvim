# Research Report: Three Mechanical Safety Guards for the Solver Cloud-Offload Transport

## Metadata (required)

- **Task**: 825 - offload_mechanical_safety_guards
- **Started**: 2026-12-12T10:05:23Z
- **Completed**: 2026-12-12T10:19:01Z
- **Effort**: implementation estimated at 2-3 hours; roughly 90 lines of script change across
  seven source files plus about fifteen new test cases in five existing suites
- **Dependencies**: None declared. Shares files with two open, not-started tasks (see Finding 9)
- **Sources/Inputs**:
  - Source store (edit target): `agent-system/extensions/solver/scripts/` --
    `solver-offload-reap.sh`, `solver-offload-run.sh`, `solver-offload-snapshot.sh`,
    `solver-offload-ledger.sh`, `solver-offload-estimate.sh`, `solver-offload-candidate-check.sh`,
    and `lib/solver-offload-{runstate,dispose,cost,policy,provider,provider-hetzner}*.sh`
  - Policy and docs: `agent-system/extensions/solver/context/project/solver/domain/`
    `offload-policy.json`, `offload-pricing.json`, `offload-authorization.md`, `cloud-offload.md`
  - Live run records: `~/.local/state/solver-offload/runs/*/run.json` (29 records, read-only)
  - Incident records: `specs/808_offload_remote_solve_slowdown_unaccounted/` (`issues.jsonl`,
    `records/variance-campaign.jsonl`, plan 01); the sibling repository's
    `specs/039_control_artifact_replay_key_agreement/` (`issues.jsonl`, plan 01, notes 04)
  - Test suites: `agent-system/extensions/solver/scripts/tests/test-solver-offload-*.sh`
  - Session environment (`CLAUDE_CODE_SESSION_ID`, `CLAUDE_PID`) and its existing consumers in
    `agent-system/extensions/core/scripts/skill-base.sh` and `core/hooks/subagent-postflight.sh`
- **Artifacts**: `specs/825_offload_mechanical_safety_guards/reports/01_offload-safety-guards-research.md`
- **Standards**: status-markers.md, artifact-management.md, tasks.md, report-format.md
- **Landing Target**: library modules -- the solver extension's offload scripts under
  `agent-system/extensions/solver/scripts/` (`solver-offload-reap.sh`, `solver-offload-run.sh`,
  `solver-offload-ledger.sh`, `lib/solver-offload-runstate-lib.sh`,
  `lib/solver-offload-policy-lib.sh`), with the operator-facing statement of each guard in
  `cloud-offload.md` and `offload-authorization.md`

## Executive Summary

- All three gaps are confirmed against the code and the run records, and each is closable with a
  small additive change and no new abstraction. Guards 1 and 3 share one new run-record field (an
  owner stamp); Guard 2 supplies the cost figures Guard 3 sums. That gives a real order: 1, 2, 3.
- **Guard 1**: a no-`run_id` reap iterates every open record under one machine-wide directory
  (`runstate_list_open`, `solver-offload-reap.sh:124-130`). Reproduced with the stub provider.
  The fix is an `owner` field stamped in `runstate_open` from `CLAUDE_CODE_SESSION_ID` and a
  skip-and-report in the reaper's loop. `--all` is the orphan route; a staleness threshold is
  rejected on measurement (a healthy run leaves `run.json` untouched for 52-62 minutes).
- **Guard 2**: nothing on any close path records a cost; `record-cost` is a manual subcommand.
  The under-report is ledger-wide: 23 of 29 records rented a machine, 8 carry a cost, 4.4310 USD
  recorded against a 10.6344 USD billed-hour total. The description's own figures for the task 808
  campaign do not match the records (Finding 4), and the correction changes the design: the 6 s
  run rented nothing, so the fix needs three outcomes (billed, nothing rented, unknown), not two.
- **Guard 3**: decided as a policy field, `campaign_ceiling_usd`, checked mechanically in
  `solver-offload-run.sh`'s preflight step against the sum of this session's own run costs. A
  per-invocation argument alone is opt-in and so cannot refuse an unbounded chain.
- **The guards protect only where they are deployed.** Guard 1 lives in the reaper, and three
  repositories hold deployed copies. Until each is redeployed, a bare reap from an un-updated
  repository still sweeps every session's records.
- Three adjacent defects surfaced and are deliberately left out of scope (Finding 10). One of
  them -- the build poll treating a 7200 s timeout as success -- is why a run whose server is
  destroyed externally does not notice for up to two hours.

## Context & Scope

The task asks for three independent guards against existing scripts, each justified by a measured
incident, with no scheduler, lock, formal model, or change to label-scoped disposal, the replay
gate, the fingerprint, or the "still running, not mine" report. This round checked every factual
claim in the description against live code and the run records, decided the two questions the
description leaves open (the orphan route for Guard 1; policy field versus per-invocation argument
for Guard 3), and sized each change. Nothing was rented and no provider call was made; every
figure below comes from files on disk or from the stub-provider harness.

Edits belong in the source store (`agent-system/extensions/solver/`, resolved from
`.claude-extensions.json`'s `extensions.solver.source_dir`), never in `.claude/**`.

## Findings

### 1. Guard 1: the hazard is confirmed and reproduced

- `_runstate_root` is `${XDG_STATE_HOME:-$HOME/.local/state}/solver-offload/runs` -- one
  directory per machine user, shared by every session in every repository
  (`lib/solver-offload-runstate-lib.sh:25-27`).
- `runstate_list_open` returns every record whose `closed_at` is null (lines 251-268). The reaper,
  given no `run_id`, calls `reap_one_run` on each (`solver-offload-reap.sh:124-130`). `--all` is
  parsed and discarded (line 47); it is documented as the same thing as no argument.
- A run record carries no field naming who opened it. `target_repo` is the build target, not the
  session's repository: the task 808 runs record a scratch checkout
  (`/tmp/.../scratchpad/sf1-pinned`) while their session ran in this repository, so `target_repo`
  cannot serve as the ownership key.
- Reproduced this round in a scratch state directory with a stub adapter: two open records opened
  as if by two sessions, then a bare `--dry-run`. Output: `would destroy: server 111 (run
  sessA-run)` and `would destroy: server 222 (run sessB-run)`, exit 1.
- The destruction of server 180210979 is consistent with a sibling's bare reap, though no record
  names the actor. `task808-run3b` has `closed_at` 05:33:28Z, `phase_reached: sync`, and no
  `destroy` entry in `steps[]`. The sibling repository's plan ticks a routine step "Confirm
  disposal: `solver-offload-reap.sh` finds nothing running" (bare, not dry-run), and its issue log
  has entries at 05:33:03Z and 05:34:09Z, bracketing the close.
- One correction to the description's wording. It says the closed-without-`destroy` combination
  is one "transport's own code cannot produce". More precisely: `solver-offload-run.sh`'s own exit
  path cannot produce it (`do_destroy` marks `destroy` before closing, lines 153-180), but the
  reaper produces exactly it -- `reap_one_run` calls `runstate_close` with no `runstate_mark`. The
  signature therefore identifies "closed by a reaper", from any session.

### 2. Guard 1: an identity is already available, with precedent

- `CLAUDE_CODE_SESSION_ID` is present in the Bash environment of the root session and of every
  subagent it spawns. Verified here: this dispatch runs as a subagent, sees the root session's id,
  and its own transcript sits under that id's `subagents/` directory. Two sessions in different
  repositories are different processes with different ids, which is the incident's shape.
- The codebase already uses this variable for the same purpose. `skill-base.sh:550` stamps
  `cc_session_id` into postflight markers, and `subagent-postflight.sh` acts only on a marker
  whose stamp matches, with the stated fail-safe "on no match, act on NO marker", applied equally
  to unstamped and empty-stamped markers. Guard 1 is the same predicate on a different file.
- The existing reaper tests in `test-solver-offload-runstate.sh` open records in the test shell
  and reap in a child process, three times with no `run_id` (lines 372, 385, 405). An identity
  read from an inherited environment variable keeps them passing; a PID-derived identity would
  not.

### 3. Guard 1: a staleness threshold is unsafe at any useful value

- `run.json` is not a heartbeat. Nothing writes to it between the `sync` mark and the `build`
  mark. Measured gaps on completed runs: 3141 s, 3442 s, 3724 s (task808-run1, -run2, -run3c).
  The build poll's own deadline is 7200 s (`solver-offload-run.sh:412`).
- A threshold under two hours would classify a healthy mid-build run as orphaned and reproduce
  the incident. A threshold over two hours only helps with day-old orphans, which an explicit
  flag already covers, and it adds a tunable.

### 4. Guard 2: the description's figures do not match the records

The description says six machines were rented, three recorded a cost totalling 2.2155 USD, two (a
6 s and a 2651 s run) recorded nothing, and the honest floor is about 3.5 USD. The six
`task808-*` records say:

| Record | Wall | Server id recorded | `cost_usd` | Billed-hour cost |
|---|---|---|---|---|
| task808-run1 | 3381 s | yes | 0.4431 | 0.4431 |
| task808-run2 | 3712 s | yes | 0.8862 | 0.8862 |
| task808-run3 | 6 s | no (intent only) | absent | 0 -- nothing rented |
| task808-run3b | 716 s | yes | 0.4431 | 0.4431 |
| task808-run3c | 3930 s | yes | 0.8862 | 0.8862 |
| task808-run4 | 2651 s | yes | absent | 0.4431 |

- Five machines were rented, not six. Four records carry a cost, totalling 2.6586 USD. One rented
  run is unrecorded. The billed-hour total is 3.1017 USD over seven billed hours.
- 2.2155 is the sum of the three completed runs. "About 3.5" is reachable as 3.5448 by adding the
  same session's snapshot build (`snapshot-20261212T020405Z-590468`, 2313 s, unrecorded), which
  makes six machines for that session.
- task808-run3 created no resource: its `resources[]` holds only an `id_known: false` intent
  entry, and task 808's issue log records "dedicated core limit exceeded" with a scoped dry-run
  reap reporting clear. Its correct cost is an explicit zero.
- The existing `record-cost` would get that record wrong. `cost_billed_hours` floors at one hour
  and `record-cost` never checks whether a machine existed. Run this round against a scratch copy
  of the task808-run3 record: it wrote `cost_usd=0.443100` for a machine that never existed.

### 5. Guard 2: the under-report is ledger-wide

- No script calls `record-cost`. The four `runstate_close` call sites
  (`solver-offload-run.sh:174`, `solver-offload-reap.sh:90` and `:113`,
  `solver-offload-snapshot.sh:114`) record nothing about cost.
- Across all 29 records: 23 carry a provider-assigned server id, 8 carry `cost_usd`. Recorded
  total 4.4310 USD. Billed-hour total for the 22 rentals on the priced shape is 10.6344 USD (24
  billed hours at 0.4431). One further rental (`disposal-proof-3`, cpx12) has no price-table
  entry at all. Every one of the nine rented snapshot builds is unrecorded.
- On a price-table miss `record-cost` exits 1 and writes nothing, so the field stays absent.
  `ledger view` prints `-` for an absent cost and for a candidate's null cost alike.

### 6. Guard 2: three couplings the fix must respect

- **The estimator consumes every closed record's cost.** `solver-offload-estimate.sh:180` reads
  `.cost_usd // empty` from each closed record and takes min..max as the target's cost range. In
  jq, `0 // empty` yields `0` (checked this round), so an explicit zero for a nothing-rented run
  would drag the estimate's low end to 0. One filter on the new basis field prevents it.
- **External destruction closes through the reaper, not the run.** When another session's reap
  closes a record, the victim's own `do_destroy` later sees `closed_at` set and returns early
  (lines 161-164). So the reaper's close sites are where an externally destroyed run gets its
  cost; they cannot be skipped.
- **The test harnesses copy named files.** `test-solver-offload-runstate.sh` and
  `test-solver-offload-run-dryrun.sh` build a stub scripts directory by copying specific libraries.
  Any new file a script sources or calls (cost library, ledger, policy library) must be added to
  those copy lists, and the scripts must tolerate its absence.

### 7. Guard 3: no code bounds spend at all today

- `ceiling_usd` is read only by the dispatch-text builder (`orchestrate-build-dispatch.sh`).
  `solver-offload-run.sh` reads no policy; `offload-authorization.md` says of its own ladder that
  "No code enforces any of this". The per-run ceiling is an instruction the agent applies to an
  estimate; nothing counts runs.
- The task 808 plan budgeted "Five runs is ~2.22 USD" (plan 01, line 50) against 0.4431 per run.
  Two completed runs each crossed into a second billed hour.
- Replaying the proposed check over the task 808 records in order, charging each next rental one
  billed hour: with a ceiling of 5.00 or more, nothing is refused (the largest pre-rental sum is
  3.1017, or 3.5448 counting the same session's snapshot build). With the plan's own 2.22, task808-run3c is admitted at exactly 2.2155 and task808-run4
  is refused at 3.1017. A standing number stops an unbounded chain; only the plan's own number
  would have stopped this particular overrun.

### 8. Baseline

The eight stub-provider suites in this task's footprint all pass before any edit: runstate 27,
ledger 12, dispose 15, run-dryrun 35, policy 13, cost 10, estimate 8, candidate-check 8 -- 128
passed, 0 failed, no network call.

### 9. Territory shared with open tasks

- `multi_target_offload_run_one_warm_machine` (810, not started) declares
  `solver-offload-run.sh`, `solver-offload-ledger.sh`, `solver-offload-estimate.sh`,
  `lib/solver-offload-runstate-lib.sh`, `test-solver-offload-run-dryrun.sh` and `cloud-offload.md`.
- `cross_task_warm_solving_queue` (812, not started) declares `solver-offload-run.sh`,
  `cloud-offload.md` and `offload-authorization.md`.
- Neither has a dependency edge with this task. This task's changes are additive and small, so
  it is the natural one to land first.

### 10. Adjacent defects found, not in scope

- **Build-poll timeout reads as success.** The sentinel loop at `solver-offload-run.sh:412-422`
  leaves `BUILD_REMOTE_FAILED` at 0 when the deadline expires, so line 461 marks `build`.
  task808-run4 shows it: closed at 08:19:09Z by something other than its own exit path, then a
  `build` step appended at 09:41:21Z -- 2 h 05 m after its `sync` mark and 82 minutes after the
  close. The run held a local waiter against a dead host for two hours and recorded a phase it
  never reached.
- **A failed listing reads as "nothing owned".** `provider_list_owned` discards errors
  (`lib/solver-offload-provider-hetzner.sh:221-228`), and the reaper closes a record as "already
  clear" on empty output. A network or credential failure at reap time would close a record whose
  server is still running. This sits inside label-scoped disposal, which the task forbids
  touching.
- **Candidate records make a bare reap exit 1 permanently.** `record-candidate` writes
  `closed_at: null`, so `runstate_list_open` lists it, and the reaper counts it as undestroyed
  for want of a label. Reproduced this round. Guard 1's predicate happens to skip these (they
  carry no owner), which removes the exit-1 but leaves them listed as not-mine.

## Decisions

1. **Ownership key is the Claude Code session id.** `runstate_open` stamps
   `owner = ${SOLVER_OFFLOAD_OWNER:-${CLAUDE_CODE_SESSION_ID:-}}` (null when empty). No signature
   change, so no call site changes. The override variable serves tests and other harnesses.
   Rejected: `target_repo` (names the build target, Finding 1); the script's own deploy path
   (differs between source-store and deployed invocations in this repository); a PID (breaks the
   existing reaper tests, Finding 2).
2. **A no-`run_id` reap acts only on records whose `owner` equals the caller's, and both are
   non-empty.** Every other open record is reported in its own section and left alone; it does
   not affect the exit code, since it was never targeted. An unstamped record and an
   identity-less caller both own nothing, matching the marker precedent's fail-safe.
3. **Orphan route is explicit `--all`, plus the existing explicit `run_id`.** `--all` changes
   meaning from "same as no argument" to "every open record regardless of owner". An explicit
   `run_id` stays unguarded: it is a by-name act, and `solver-offload-run.sh` already prints that
   exact command on a failed disposal. Rejected: a staleness threshold (Finding 3).
4. **Every close leaves an explicit cost state, with three outcomes.** A new additive field
   `cost_basis` beside `cost_usd`: `billed-hours` (a server id was recorded; existing
   arithmetic), `no-resource` (`cost_usd: 0`; no provider-assigned id was ever recorded), or
   `unknown` (`cost_usd: null` plus `cost_unknown_reason`). `runstate_close` itself writes
   `unknown` in the same atomic write that sets `closed_at` whenever no basis is present, so a
   closer that forgets, or is killed before costing, leaves an explicit unknown rather than an
   absent field. Each of the four close sites then calls `record-cost` to upgrade it.
5. **`record-cost` stops fabricating and stops failing silently.** It records `no-resource`
   when the record holds no `id_known: true` server, and records `unknown` with the reason on a
   price-table miss instead of exiting without writing. It still refuses an open run.
6. **The estimator ignores non-billed samples.** One filter at `solver-offload-estimate.sh:180`
   so that only `billed-hours` records (or legacy records with a numeric cost and no basis) enter
   the spread.
7. **Guard 3 is a policy field, not a per-invocation argument.** `campaign_ceiling_usd` in
   `offload-policy.json`, one absent-safe reader in the policy library, one check in
   `solver-offload-run.sh`'s `preflight` step. The campaign is "this session's runs", identified
   by the Guard 1 stamp and summed from run records, so nothing new is persisted. Rejected: a
   per-invocation argument as the sole mechanism -- omitted, it bounds nothing, and making it
   reach every rental means either a mandatory flag at every call site or threading a new
   `/orchestrate` flag through the same six core sites `--offload-ceiling` uses.
8. **The check refuses rather than guesses.** It refuses when this session's recorded spend plus
   one billed hour of the requested shape exceeds the ceiling, and also when any of this
   session's other records is open or has `unknown` cost, naming the record. No readable number
   means no check, the same posture `default_solve_site` takes.
9. **Initial value 10.00 USD, operator-tunable.** It must be at least the per-run ceiling or a
   single authorized run could be refused. Twice the per-run ceiling is 22 billed hours of the
   default shape; the task 808 session's billed-hour total was 3.5448. Any finite value only
   tightens today's unbounded state, so this authorizes nothing new. 5.00 is the defensible
   stricter alternative: it equals the per-run ceiling, so a session that has spent one
   near-ceiling run could not retry. Sessions cannot be attributed for records that predate the
   owner stamp, so no larger per-session figure could be measured.

## Recommendations

1. **Plan four phases in this order**, since each later guard reads what the earlier one writes:
   - Guard 1: `owner` in `runstate_open`; the reaper's loop predicate, `--all`, usage text, and a
     not-mine report section. About 25 lines. Tests in `test-solver-offload-runstate.sh`: a bare
     reap leaves a foreign-owner record open and its server undestroyed; `--all` reaps it; an
     explicit `run_id` reaps it; an unstamped record is skipped; the four existing bare-reap
     cases pass with `SOLVER_OFFLOAD_OWNER` exported once.
   - Guard 2: the `runstate_close` default, `record-cost`'s three outcomes, the four upgrade
     calls, a `ledger view` flag for `unknown`, the estimator filter. About 35 lines over four
     files -- the largest of the three, and more than "a handful", though still mechanical.
     Tests: one per close path asserting `cost_basis` is present (completed run, failed
     provision, reap that destroyed, reap that found nothing, snapshot cleanup if cheaply
     reachable, price miss), plus an estimator case showing a zero-cost record does not move the
     range.
   - Guard 3: the policy field and reader, the preflight check. About 30 lines. Test in
     `test-solver-offload-run-dryrun.sh` with `SOLVER_OFFLOAD_POLICY_FILE` and the existing
     `pricing-fixture.json`: seeded same-owner records over the ceiling cause a refusal with an
     empty create log; a different owner's spend does not count; an absent field skips the check.
   - Docs and redeploy last: `cloud-offload.md` (reaper ownership, cost-on-close),
     `offload-authorization.md` (the cumulative ceiling), `index-entries.json` line counts if
     the lint requires, then redeploy.
2. **Treat redeploy to all three consuming repositories as part of done.** Deployed copies of
   `solver-offload-reap.sh` exist in this repository, `sapience-hackathon`, and `sf1-engine`. The
   first two are byte-identical to the source today; `sf1-engine`'s copy already differs from the
   source, so that deploy is stale before this change. The plan should name the redeploy of each,
   or state which are left exposed.
3. **Add a dependency edge so the overlapping tasks run after this one.** Use
   `update-task-status.sh preflight 810 edge_only <session> --depends-on-add='[825]'`; task 812
   already depends on 810. This follows the batching rule for unordered overlap.
4. **Leave one judgment to the planner.** When a reap finds nothing for a record that was open
   and holds a known server id, the server vanished at an unknown earlier time. Recording
   `unknown` there is the honest outcome but needs a was-open check so a re-reap never downgrades
   an already-costed record. Recording billed hours over opened-to-closed is simpler and errs
   high. Prefer `unknown` if it stays within about five lines.
5. **Optionally add `--campaign-ceiling N` to `solver-offload-run.sh`** as a tightening-only
   override (effective ceiling is the lower of the two). It is the one mechanism that would have
   refused task808-run4 against the plan's 2.22 (Finding 7). It is not needed for the done
   criteria.
6. **Do not fold Finding 10 into this task.** The build-poll timeout is a two-line fix and the
   most valuable of the three, but each belongs in its own task; the failed-listing defect in
   particular sits in territory this task is told not to touch.

## Risks & Mitigations

- **Mixed-version window.** An un-redeployed repository's reaper ignores the owner stamp
  entirely. Mitigation: Recommendation 2. No victim-side defence fits this task's size
  (namespacing the run directory per owner would hide records from an old reaper but breaks
  `ledger view` and the estimator, which iterate one level).
- **`--all` typed from habit.** Its old meaning was harmless-looking. Mitigation: the reaper
  prints each foreign record's owner before acting under `--all`, and the usage text and
  `cloud-offload.md` state the new meaning.
- **Session id changes on a resumed session.** If so, a session's own earlier records read as
  not-mine. This fails safe (stranded, not destroyed) and both routes in Decision 3 recover it.
  Whether resume preserves the id was not tested this round.
- **A long-lived session exhausts the cumulative ceiling.** The sum covers the whole Claude Code
  session, not one `/orchestrate` invocation. The refusal lands on the existing over-ceiling arm
  of the authorization ladder (park with a blocking decision, or an announced local fallback).
- **Guard 3's fail-closed rule can stall a campaign on one `unknown`.** Rare by construction
  (price-table miss, or the vanished-server case). The refusal names the record so it can be
  resolved with `record-cost` or by the operator.
- **Legacy records.** The 21 closed records without a cost gain nothing automatically.
  Backfilling them with the corrected `record-cost` rents nothing and is optional.

## Appendix

- Reproduction commands were run in a scratch `XDG_STATE_HOME` with a stub adapter and removed
  afterwards; no file under the source store, `.claude/`, or the live run-state directory was
  modified.
- Carried, not re-derived this round: "hcloud server list confirms the account now holds zero
  servers" [CARRIED-UNVERIFIED: specs/808_offload_remote_solve_slowdown_unaccounted/issues.jsonl,
  entry at 2026-12-12T06:27:01Z]; the provider's refusal text "dedicated core limit exceeded" for
  task808-run3 [CARRIED-UNVERIFIED: same file, entry at 2026-12-12T04:44:12Z] -- the record's own
  intent-only `resources[]` was re-read and is consistent with it.
- No live provider listing was made, so whether any server is running on the account right now
  is not established by this report. The reaper closes a record only after its label query
  returns empty, subject to the failed-listing caveat in Finding 10.

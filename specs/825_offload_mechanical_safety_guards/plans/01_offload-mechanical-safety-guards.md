# Implementation Plan: Task #825

- **Task**: 825 - Offload mechanical safety guards
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: specs/825_offload_mechanical_safety_guards/reports/01_offload-safety-guards-research.md
- **Artifacts**: plans/01_offload-mechanical-safety-guards.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: solver
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Three small guards close three measured harms in the solver cloud-offload transport: a bare reap
that sweeps every session's run records, a ledger that records no cost on any close path, and a
chain of rentals nothing bounds. Each guard is an additive change to existing scripts under
`agent-system/extensions/solver/scripts/`, tested against the stub provider adapters, with no new
script, library, record store, lock, or scheduler. The guards land in the order 1, 2, 3 because
Guard 3 sums the costs Guard 2 writes, scoped by the owner stamp Guard 1 adds; a fourth phase
documents them and redeploys this repository. Done when a no-`run_id` reap cannot destroy another
session's resources while an orphan stays reclaimable by `--all` or an explicit `run_id`, every
close path leaves an explicit cost state, a cumulative check refuses a rental past the ceiling,
and each guard has a stub-provider test.

**Solving site for every phase**: none. No phase builds a Lake target or solves anything, so
nothing is offloaded and nothing is rented; every check below runs shell suites against stub
adapters. No live provider call is part of this plan's verification.

### Research Integration

The plan follows the report's Decisions 1-7 and 9 and its four-phase order. It departs from the
report in three places, each recorded under `## Decisions` below: the `no-resource` cost rule
(Decision 5 there) is unsound for one existing disposal path; the open-sibling refusal
(Decision 8 there) would serialize concurrent offloads inside one session; and the three-repo
redeploy (Recommendation 2 there) conflicts with the pull-only consumer rule.

**Premise re-validation** (description and report claims checked at plan time against live state,
starting commit `ba626c9be`):

| Claim | Result |
|---|---|
| A no-`run_id` reap iterates every open record in one machine-wide directory | Confirmed: `solver-offload-reap.sh`'s no-argument branch loops over `runstate_list_open`; `_runstate_root` is one per-user directory; `--all` is parsed and discarded |
| The closed-without-`destroy` signature is one the transport "cannot produce" | Corrected, as the report says: `reap_one_run` calls `runstate_close` with no `runstate_mark`, so the signature means "closed by a reaper" |
| Six machines rented, three costed at 2.2155 USD, honest floor about 3.5 | Corrected, re-derived from the six `task808-*` records: five carry a server id, four carry a cost (2.6586 USD), `task808-run3` (6 s) has no server id, `task808-run4` (2651 s) has an id and no cost; billed-hour total 3.1017 USD |
| Ledger-wide under-report | Re-derived: 29 records, 23 with a server id, 8 with a numeric `cost_usd`, 4.4310 USD recorded |
| `ceiling_usd` is 5.00 per run and no code bounds a chain | Confirmed: `offload-policy.json` carries 5.00; `solver-offload-run.sh` sources no policy library |
| Three deployed copies of the reaper | Confirmed: this repository's and `sapience-hackathon`'s are byte-identical to the source; `sf1-engine`'s differs |
| The covering suites are green before any edit | Re-measured, see `## Testing & Validation` |

No run record is open on this machine at plan time, so no unstamped record is stranded by Guard 1
on landing.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

Milestone M25 ("Nothing rented is lost, and nothing billed goes unreported"), Batch 1. This task
is the batch's only member and discharges the first three clauses of the milestone gate: reap
scoping with a reclaimable orphan, a cost or explicit unknown on every close path, and a
cumulative refusal. The remaining clauses belong to Batch 2.

## Goals & Non-Goals

**Goals**:
- A no-`run_id` reap acts only on records stamped with the caller's own identity, and reports
  every other open record without touching it.
- `--all` and an explicit `run_id` remain as the two routes that reclaim an orphaned record.
- Every path that closes a run record leaves `cost_basis` set to `billed-hours`, `no-resource`,
  or `unknown`; an absent cost on a closed record stops being possible for new closes.
- A rental is refused before any provider create call when the caller's recorded spend plus one
  billed hour of the requested shape exceeds `campaign_ceiling_usd`.
- Each guard has stub-provider tests; this repository's deployed tree carries all three.

**Non-Goals**:
- No lock, mutex, queue, scheduler, or formal model.
- No change to `dispose_owned_by_label`, `provider_list_owned`, the "still running, not mine"
  report, the replay gate, the warm-snapshot fingerprint, or snapshot retention.
- No `--campaign-ceiling` per-invocation argument (report Recommendation 5); it is not needed for
  the done criteria and adds a second source for one number.
- No backfill of the 21 closed legacy records that carry no cost.
- None of the three adjacent defects in the report's Finding 10 (build-poll timeout read as
  success, a failed listing read as "nothing owned", candidate records listed as open).
- No deploy into any other repository, and no edit to the dispatch-text builder in core.
- No rented machine and no live provider call.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Two sibling repositories keep an un-updated reaper, so a bare reap issued there still sweeps this session's records | H | H | Stated as an open exposure, not closed by this task (Decision 6). Phase 4 names both repositories and the reload command in the implementation summary |
| `--all` typed from habit now means "regardless of owner" | M | M | Under `--all` the reaper prints each foreign record's owner before acting; usage text and `cloud-offload.md` state the meaning |
| A resumed Claude Code session gets a new session id, so its own earlier records read as not-owned | L | M | Fails safe (reported, never destroyed); both reclaim routes recover it. Whether resume preserves the id is untested |
| A long session exhausts the cumulative ceiling across several `/orchestrate` invocations | M | M | The refusal message routes the agent to the existing over-ceiling arm (record the candidate, then park or announce a local fallback). The ceiling is one operator-set number |
| One `unknown` cost in the caller's records blocks every later rental | M | L | Refusal names the record; `record-cost <run_id>` or an operator edit resolves it. Failed provisions resolve to `no-resource`, not `unknown`, so the common failure does not trigger this |
| Two concurrent preflights both pass and together overshoot the ceiling by one rental | L | L | Accepted. Closing it needs a lock, which the task forbids |
| A new test depends on the ambient `CLAUDE_CODE_SESSION_ID` and passes only under an agent | M | M | Every new case sets `SOLVER_OFFLOAD_OWNER` explicitly; one case unsets both variables |
| New code, test, or doc text names the real provider and trips the provider-name leak lint | L | M | `test-solver-offload-provider-seam.sh` is in every phase's suite list; new text uses the neutral stub names |
| Shared files with two not-started tasks (`multi_target_offload_run_one_warm_machine`, `cross_task_warm_solving_queue`) | M | L | The roadmap already sequences this task first; if that ordering is ever dropped, the operator adds the edge with `update-task-status.sh preflight 810 edge_only <session> --depends-on-add='[825]'` |

## Decisions

1. **Ownership key, reap predicate, orphan route** follow the research report
   (`reports/01_offload-safety-guards-research.md`, Decisions 1-3): `owner` is
   `${SOLVER_OFFLOAD_OWNER:-${CLAUDE_CODE_SESSION_ID:-}}`; a bare reap acts only where both
   sides are non-empty and equal; `--all` and an explicit `run_id` are unguarded. A staleness
   threshold is rejected because `run.json` is silent for 52-62 minutes during a healthy build.
2. **`no-resource` needs disposal evidence, not the record alone.** The report keys the explicit
   zero on "no `id_known: true` server in the record". `dispose_owned_by_label` deliberately
   never resolves a recovered intent entry to its real id, so a run whose create call succeeded
   but returned no parseable id is destroyed through the label query while its record stays
   intent-only. The existing dry-run case for exactly this (`provision-id-parse-failure`,
   `recovered-id-999`) would be recorded as a zero-cost run. The rule here: `billed-hours` when
   the record holds a known server id OR the closing site saw disposal destroy a resource;
   `no-resource` only when neither holds. The closing site passes that evidence; the disposal
   library is not edited.
3. **A server that vanished before the reap records `unknown`.** When a reap finds nothing for a
   record that holds a known server id, the destruction time is unknowable, so the record closes
   with `cost_unknown_reason: server-gone-before-reap`. Billing opened-to-closed instead would
   charge a day-old orphan for a day. `runstate_close` writes its default only when the record
   has neither a `cost_basis` nor a numeric `cost_usd`, so a re-reap never downgrades a costed
   record.
4. **Guard 3 is a policy field checked by a ledger subcommand.** `campaign_ceiling_usd` sits in
   `offload-policy.json` beside `ceiling_usd` (report Decision 7: a per-invocation argument alone
   is opt-in and so bounds nothing when omitted). The arithmetic lives in
   `solver-offload-ledger.sh` as one subcommand, because the ledger already sources the cost
   library and the price table; the two rental entry points each add one call. The campaign is
   "records stamped with this caller's owner", so nothing new is persisted. This scope is the
   Claude Code session, which is wider than one `/orchestrate` invocation; no narrower identity
   reaches the run script without threading a new flag through six core sites.
5. **An open sibling is charged, not refused.** The report refuses whenever another record of the
   same owner is open. Subagents of one root session share the session id, so that rule would
   serialize two concurrent offloads in one batch, which the task forbids. An open same-owner
   record is instead charged its elapsed billed hours at its own shape's rate. An `unknown` cost
   or a price-table miss on any counted record is still a refusal naming that record.
6. **Only this repository is redeployed.** `regeneration-is-manual-only.md`'s fleet-report tier
   states the source repository never writes to, deploys into, or mutates a consumer repository.
   `sapience-hackathon` and `sf1-engine` therefore stay exposed to Guard 1's hazard until each is
   reloaded from inside itself (`bash .claude/scripts/deploy-headless.sh`, or the picker). The
   `sf1-engine` deploy is already stale, so its reload brings in more than this task's change.
7. **Initial ceiling 10.00 USD** (report Decision 9): twice the per-run ceiling, so one
   near-ceiling run can still be retried; any finite value only tightens today's unbounded state.
8. **Both rental entry points are checked.** `solver-offload-snapshot.sh --create` rents a machine
   too (the incident session's sixth), so it calls the same check before its create call.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Guard 1 -- Owner Stamp and Reap Predicate [COMPLETED]

**Goal**: A no-`run_id` reap destroys and closes only records stamped with the caller's own
identity, reports every other open record, and leaves `--all` and an explicit `run_id` as the
orphan routes.

**Tasks**:
- [x] In `lib/solver-offload-runstate-lib.sh`, add one identity helper echoing
      `${SOLVER_OFFLOAD_OWNER:-${CLAUDE_CODE_SESSION_ID:-}}`, and have `runstate_open` write an
      `owner` field (JSON `null` when the identity is empty). No signature change, so neither
      caller of `runstate_open` changes.
- [x] In `solver-offload-reap.sh`, turn `--all` into a real flag. With no `run_id` and no
      `--all`, reap only open records whose `owner` is non-empty and equals the caller's
      non-empty identity. An unstamped record and an identity-less caller both own nothing.
- [x] Print every skipped open record in its own section (run id, owner or `unstamped`,
      `opened_at`, and the two reclaim routes). The section never changes `UNDESTROYED`,
      `PROVIDER_ERROR`, or the exit code, under `--dry-run` or otherwise.
- [x] Under `--all`, print each foreign record's owner before acting on it. An explicit
      `run_id` stays unguarded and unchanged.
- [x] Update the script's header comment and `usage()` to state the three modes.
- [x] Leave `reap_one_run`'s disposal body, `lib/solver-offload-dispose-lib.sh`, the "still
      running, not mine" section, and the snapshot section byte-unchanged.
- [x] In `tests/test-solver-offload-runstate.sh`, export `SOLVER_OFFLOAD_OWNER` once so the
      existing bare-reap cases open and reap under one identity, then add cases: a foreign-owner
      record survives a bare reap (destroy log empty, record still open, listed as not owned,
      exit 0); the same under `--dry-run` prints no "would destroy" for it; `--all` reaps it; an
      explicit `run_id` reaps it; an unstamped record is skipped; a caller with both variables
      unset reaps nothing.

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-estimate.sh,test-solver-offload-ledger.sh,test-solver-offload-provider-seam.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh` covers this phase's three-file edit set and every suite that sources the run-state library, run directly against the source store because the edit is not yet redeployed.

**Scope Hypothesis**: about 30 changed lines across the two scripts and about six new cases in
the one existing suite (27 cases at the starting commit), with no new file. Confirm with
`git diff --stat` and the suite's own result line. If the predicate needs a new script, library,
or record store, stop and report instead of growing it.
*(measured at close: 78 inserted / 8 removed lines across the two scripts -- about 45 of them the reaper header, usage text, and the not-owned report section -- and 9 new cases, 27 -> 36; no new file, library, or record store)*

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - identity helper; `owner` stamped in `runstate_open`
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh` - owner predicate, real `--all`, not-owned report section, usage text
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - one owner export for existing cases; new ownership cases

**Verification**:
- The Tier Justification command exits 0 with 7 suites passed, 0 failed.
- `test-solver-offload-runstate.sh`'s 27 starting cases all still pass and the new cases pass.
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh --quiet agent-system/extensions/solver/scripts`
  exits 0 (0 findings at the starting commit).
- `git diff` shows no hunk in `lib/solver-offload-dispose-lib.sh` and none inside the reaper's
  "still running, not mine" or snapshot sections.
- Deployed-vs-source drift gates (3, 5, 13) are deferred by name to Phase 4, which redeploys.

---

### Phase 2: Guard 2 -- An Explicit Cost State on Every Close [COMPLETED]

**Goal**: Every path that closes a run record leaves `cost_basis` set, with `billed-hours` for a
machine that existed, an explicit zero only when none did, and `unknown` with a reason otherwise.

**Tasks**:
- [x] `runstate_close` takes an optional reason and, in the same atomic write that sets
      `closed_at`, writes `cost_basis: "unknown"`, `cost_usd: null`, and `cost_unknown_reason`
      when the record has neither a `cost_basis` nor a numeric `cost_usd`. It never overwrites
      an existing basis or cost. This is the structural guarantee: all four close sites go
      through it. *(deviation: altered -- the default is written only by the call that actually closes the record; a record that was already closed gains no cost state from a second close, so a re-reap never stamps a legacy record)*
- [x] Extend `runstate_record_cost` (additively) to carry the basis and, for `unknown`, the
      reason.
- [x] `record-cost` in `solver-offload-ledger.sh` gets three outcomes per Decision 2:
      `billed-hours` (known server id, or the caller's disposal evidence), `no-resource` with
      `cost_usd: 0` (neither), and `unknown` with the reason on a price-table miss, written
      before it returns. It still refuses an open run.
- [x] Each close site calls `record-cost` best-effort after closing, passing disposal evidence
      where it destroyed something; a failed or missing ledger call leaves the explicit
      `unknown` default and never changes the closer's exit status:
      `solver-offload-run.sh`'s `do_destroy`, `solver-offload-snapshot.sh`'s `cleanup_on_exit`,
      and the reaper's two close sites.
- [x] Reaper, nothing-found branch: a record with a known server id closes with reason
      `server-gone-before-reap` and is not upgraded (Decision 3); a record without one resolves
      to `no-resource`.
- [x] `ledger view` flags an `unknown` row so it no longer reads as an absent cost.
- [x] `solver-offload-estimate.sh` takes cost samples only from `billed-hours` records, or from
      legacy records with a numeric cost and no basis.
- [x] Tests: `runstate_close` default written, and not written over an existing cost
      (`test-solver-offload-runstate.sh`); reap-that-destroyed is `billed-hours`,
      reap-found-nothing is `no-resource` or `unknown` by the rule above (same suite, with the
      ledger and cost library added to its stub copy list); `record-cost`'s three outcomes and
      the `view` flag (`test-solver-offload-ledger.sh`); a completed dry run and a failed
      provision each carry a `cost_basis`, and the existing `provision-id-parse-failure` case
      ends `billed-hours`, never `no-resource` (`test-solver-offload-run-dryrun.sh`); a
      zero-cost record does not move the estimate range (`test-solver-offload-estimate.sh`). *(deviation: altered -- one further suite, `test-solver-offload-candidate-check.sh`, needed a one-line fixture change: its history record now names its machine, as do the two closed fixture runs in the ledger suite; no pre-existing assertion changed. `file_scope` widened for it.)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-estimate.sh,test-solver-offload-ledger.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh` covers this phase's ten-file edit set and each script's enumerated dependents, run directly against the source store because the edit is not yet redeployed.

**Scope Hypothesis**: about 50 changed script lines over six scripts and about eleven new cases
across four existing suites (starting counts: runstate 27 plus Phase 1's additions, ledger 12,
run-dryrun 35, estimate 8), with no new file and no tracked fixture; test fixtures are built in
each suite's own work directory. `solver-offload-snapshot.sh` has no suite of its own, so its
close path is covered by the `runstate_close` default case, not end to end. Confirm with
`git diff --stat` and each suite's result line. An existing case that asserts the old
write-nothing behavior on a price miss is updated to the new outcome, never deleted.
*(measured at close: 191 inserted / 32 removed lines across the six scripts, roughly half of them header and inline comment, and 23 new cases -- runstate 36 -> 47, ledger 12 -> 17, run-dryrun 35 -> 41, estimate 8 -> 9; no new file and no tracked fixture; no existing price-miss case existed to update)*

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - `runstate_close` default; `runstate_record_cost` carries basis and reason
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` - `record-cost` three outcomes and evidence input; `view` flag
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - best-effort cost call in `do_destroy`
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh` - cost call at both close sites; `server-gone-before-reap`
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` - best-effort cost call in `cleanup_on_exit`
- `agent-system/extensions/solver/scripts/solver-offload-estimate.sh` - sample filter on `cost_basis`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - close-default and reap-path cost cases; stub copy list
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-ledger.sh` - three-outcome and `view` cases
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - completed, failed-provision, and id-parse-failure cost cases; stub copy list
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-estimate.sh` - zero-cost record does not move the range

**Verification**:
- The Tier Justification command exits 0 with 10 suites passed, 0 failed.
- Every pre-existing case in the four extended suites still passes, apart from any price-miss
  case updated as the Scope Hypothesis allows, and the new cases pass.
- The `provision-id-parse-failure` dry run's record shows `cost_basis: billed-hours`.
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh --quiet agent-system/extensions/solver/scripts`
  exits 0.
- `git diff` shows no hunk in `lib/solver-offload-dispose-lib.sh`.
- Deployed-vs-source drift gates (3, 5, 13) are deferred by name to Phase 4.

---

### Phase 3: Guard 3 -- Cumulative Ceiling Checked Before Each Rental [COMPLETED]

**Goal**: A rental is refused before any provider create call when the caller's recorded spend
plus one billed hour of the requested shape exceeds `campaign_ceiling_usd`.

**Tasks**:
- [x] Add `"campaign_ceiling_usd": 10.00` to `offload-policy.json` and say what it bounds in the
      file's own `_header` and `source` text.
- [x] Add an absent-safe reader to `lib/solver-offload-policy-lib.sh` that validates only its
      own field: absent returns 1 silently; non-numeric returns 1 with a stderr note; neither
      affects the three existing readers.
- [x] Add one `solver-offload-ledger.sh` subcommand taking a run id and a ceiling. It sums, over
      records whose `owner` equals that run's own non-empty owner and excluding the run itself:
      closed `billed-hours` and legacy numeric costs; zero for `no-resource`; elapsed billed
      hours at its own shape's rate for an open record (Decision 5); then adds one billed hour
      of the run's own shape. It refuses, naming the record, on an `unknown` cost or a
      price-table miss, and refuses when the total exceeds the ceiling. A run with no owner has
      no campaign: it prints that and admits. Candidate records are never counted.
- [x] Call it from `solver-offload-run.sh`'s `preflight` step and from
      `solver-offload-snapshot.sh --create` after `runstate_open` and before the create call
      (Decision 8). With no readable `campaign_ceiling_usd` the check is skipped with one
      `[INFO]` line; with one readable, any failure to evaluate is a refusal. The refusal
      message states spent, next, and ceiling, and tells the caller to take the over-ceiling arm
      of the authorization ladder.
- [x] Tests: the reader's present, absent, and non-numeric cases
      (`test-solver-offload-policy.sh`); the sum's rules -- same owner counted, other owner not,
      open sibling charged, `unknown` refuses naming the record, ownerless run admitted
      (`test-solver-offload-ledger.sh`); end to end with `SOLVER_OFFLOAD_POLICY_FILE` and the
      pricing fixture -- seeded same-owner spend over the ceiling fails the run at `preflight`
      with an empty create log and a `no-resource` record, another owner's spend does not count,
      an absent field skips the check (`test-solver-offload-run-dryrun.sh`).

**Timing**: 1.25 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-ledger.sh,test-solver-offload-policy.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh` covers this phase's eight-file edit set, including the policy file's own readers, run directly against the source store because the edit is not yet redeployed.

**Scope Hypothesis**: about 45 changed script lines over four scripts, one JSON field, and about
eleven new cases across three existing suites (starting counts: policy 13, ledger 12 plus
Phase 2's additions, run-dryrun 35 plus Phase 2's additions), with no new file and no tracked
fixture. The 35 starting dry-run cases need no edit, because their stub scripts directory holds
no policy file and so skips the check. `solver-offload-snapshot.sh`'s call site is wiring over
the tested subcommand, not covered end to end; say so in the summary. Confirm with
`git diff --stat` and each suite's result line. If the check needs a new script, library, or
record store, stop and report.
*(measured at close: 211 inserted / 3 removed lines across the four scripts -- the `check-campaign` subcommand is about 95 of them and the two call-site helpers 16 each -- one JSON field, and 19 new cases: policy 13 -> 19, ledger 17 -> 24, run-dryrun 41 -> 47; no new file and no tracked fixture. The run-dryrun stub copy list gained the policy library, the one edit the pre-existing cases needed.)*

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json` - `campaign_ceiling_usd` field and its description
- `agent-system/extensions/solver/scripts/lib/solver-offload-policy-lib.sh` - absent-safe reader for the new field
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` - cumulative-check subcommand and usage text
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - check in the `preflight` step
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` - check before the create call
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-policy.sh` - reader cases
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-ledger.sh` - sum-rule cases
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - refusal, other-owner, and absent-field cases

**Verification**:
- The Tier Justification command exits 0 with 9 suites passed, 0 failed.
- Every pre-existing case in the three extended suites still passes and the new cases pass.
- The refusal case's stub create log is empty and its run exits non-zero.
- `jq -e '.campaign_ceiling_usd >= .ceiling_usd' agent-system/extensions/solver/context/project/solver/domain/offload-policy.json`
  exits 0.
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh --quiet agent-system/extensions/solver/scripts`
  exits 0.
- Deployed-vs-source drift gates (3, 5, 13) are deferred by name to Phase 4.

---

### Phase 4: Document the Guards, Redeploy This Repository, and Close [COMPLETED WITH EXCLUSIONS]

**Goal**: The two context notes state each guard as the current design, their registration
descriptions match, this repository's deployed tree carries all three guards, and the summary
names what stays exposed.

**Tasks**:
- [x] `cloud-offload.md`: state the reaper's ownership rule and its three modes beside the
      existing Disposal paragraph; state the three cost outcomes, the `runstate_close` default,
      and the `owner`, `cost_basis`, and `cost_unknown_reason` record fields under Cost Model.
- [x] `offload-authorization.md`: add `campaign_ceiling_usd` to The Policy File, state the
      cumulative check and where a refusal lands in The Authorization Ladder, and keep the
      sentence about what code enforces true.
- [x] Write both as the current design only: no task numbers, no "previously" or "no longer"
      phrasing, and no real provider name.
- [x] Read each note's `README.md` row and `index-entries.json` `summary` against the new
      content and update whichever enumeration the new sections make incomplete; record the
      conclusion for each of the four descriptions in the summary.
- [x] Correct both notes' `line_count` with
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md,agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md`.
      The deployed copy is the true read here: this plan edits no part of that tool, and its
      source-store copy refuses to run in place.
- [x] Re-read tree state and confirm nothing outside this task's `file_scope` is staged, then
      run `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool timeout raised
      to 600000.
- [x] Confirm each edited script, library, and the policy file is byte-identical between the
      source store and this repository's deployed tree with `cmp`.
- [x] In the implementation summary, name `sapience-hackathon` and `sf1-engine` as still exposed
      to a foreign bare reap until each is reloaded from inside itself, give the command, and
      note that `sf1-engine`'s deploy was already stale (Decision 6). Also state the snapshot
      call site's coverage, the ceiling's initial value, and that legacy records are not
      backfilled.

**Timing**: 1.25 hours

**Depends on**: 3

**Verification Tier**: full

**Scope Hypothesis**: two notes gain roughly 40 lines between them, and both `summary` fields
and both `README.md` rows need an added clause; confirm by reading each description against the
finished note. The redeploy touches no source-store file; if it surfaces drift the source store
must absorb, the file is one already listed below or in an earlier phase.
*(measured at close: the two notes gained 141 lines between them -- `cloud-offload.md` 578 -> 675, `offload-authorization.md` 153 -> 197 -- against "roughly 40"; both `summary` fields and both `README.md` rows gained a clause, and two `README.md` script rows (reaper, ledger) were brought in step. The redeploy touched no source-store file; it rewrote the tracked `.claude-extensions.json`.)*

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - reaper ownership rule; cost outcomes and new record fields
- `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md` - `campaign_ceiling_usd` and the cumulative check
- `agent-system/extensions/solver/index-entries.json` - `line_count` for both notes; `summary` review target for both
- `agent-system/extensions/solver/README.md` - registration-description review target for both notes' rows
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- `deploy-headless.sh` exits 0 (deploy landed and its inline fast gates passed).
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 (exit 0 at the starting
  commit).
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4,5,13,26 /home/benjamin/.config/nvim`
  exits 0 after the redeploy; all five gates were measured green at the starting commit. This
  discharges the drift gates (3, 5, 13) deferred from Phases 1-3.
- `bash .claude/scripts/verify-touched.sh` with every path this plan lists under
  `Files to modify` (all four phases, the sentinel excluded) as explicit arguments is green
  against the now-current deployed mirror. This is the phase's own in-dispatch obligation.
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`) is explicitly DEFERRED to the
  orchestration close under `/orchestrate`, not invoked independently here. On a standalone,
  non-orchestrated run with no orchestration close to defer to, the complete set runs directly
  in this phase instead.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `test-gate-cache-equivalence.sh` observed green inside the scoped `verify-touched.sh` run | The suite cannot return a verdict on this host: it is killed at `run-all.sh`'s 600 s per-suite bound, in the pool and alone. It is registered `load-sensitive` in `known-failures.txt` (cost hint 543 s), it exercises `verify-deploy.sh` gate caching in a `git worktree add --detach HEAD` fixture, and it reads no file this plan touches; it was selected only because the docs and index paths map to it. Every case it reached passed. | Scoped run: `[run-all] 36 passed, 1 failed (1 expected, 0 NEW), 0 skipped, 37 total`, the one failure being `TIMEOUT: ... exceeded the 600s per-suite bound and was killed` after 11 `[PASS]` cases. Isolated run (`run-all.sh --only test-gate-cache-equivalence.sh`): `0 passed, 1 failed (1 expected, 0 NEW)`, same `TIMEOUT` line after 13 `[PASS]` cases. `known-failures.txt` row 33. |

**Verification notes (this dispatch)**:
- `deploy-headless.sh` exit 0, `RESULT=landed_verify_clean`, inline `[verify-deploy] PASS -- 43 check(s), 0 failure(s)`. It was the last source-store-affecting step; no source-store edit followed it.
- `cmp`: all 13 edited scripts and suites, the policy file, and both notes are byte-identical between the source store and `.claude/`.
- `generate-context-line-counts.sh --check`: `CHECK PASSED: all line_count values are exact`.
- `verify-deploy.sh --skip-slow --only-gate 3,4,5,13,26`: `PASS -- 6 check(s), 0 failure(s)`. This discharges the drift gates deferred from Phases 1-3.
- `verify-touched.sh --task-dir ... <18 paths>` (the scoped tier this dispatch's batch-gate-deferral directive names): selected set 36 passed, 1 expected, 0 NEW of 37; OWED fallback set (`--cost-class free`) 102 passed, 0 failed of 102. `cloud-offload.md` has no map row and was recorded OWED in `records/full-sweep-owed.jsonl`; it is deferred to the once-per-batch close, not forgiven.
- The complete gate set was DEFERRED to the batch stage and not run independently here.


## Testing & Validation

Baseline measured at plan time, commit `ba626c9be`, source-store run: the 12 suites the selector
maps this plan's script paths to (the union of the three lists above plus
`test-solver-offload-cost.sh`) all pass in 31 s; case counts are runstate 27, ledger 12,
run-dryrun 35, policy 13, estimate 8; `lint-shellcheck.sh` over the solver scripts directory
reports 0 findings across 30 files; `generate-context-line-counts.sh --check` and gates 3, 4, 5,
13, and 26 are green.

- [x] Guard 1: a foreign-owner record survives a bare reap, with and without `--dry-run`; the
      destroy log stays empty; `--all` and an explicit `run_id` each reclaim it.
- [x] Guard 1: an unstamped record and an identity-less caller each result in nothing reaped.
- [x] Guard 2: every close path's record carries `cost_basis`; the id-parse-failure run is
      `billed-hours`; a failed provision is `no-resource`; a price miss is `unknown` with a
      reason; a vanished server is `unknown` with `server-gone-before-reap`.
- [x] Guard 2: a zero-cost record does not move the estimator's range.
- [x] Guard 3: seeded same-owner spend over the ceiling refuses at `preflight` with an empty
      create log; another owner's spend is not counted; an open sibling is charged; an absent
      field skips the check.
- [x] All pre-existing cases in the five extended suites still pass.
- [x] No test makes a network call or rents a machine.
- [x] After the redeploy, the deployed and source copies of every edited script match.

## Artifacts & Outputs

- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` (modified)
- `agent-system/extensions/solver/scripts/lib/solver-offload-policy-lib.sh` (modified)
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh` (modified)
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` (modified)
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` (modified)
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` (modified)
- `agent-system/extensions/solver/scripts/solver-offload-estimate.sh` (modified)
- Five extended suites under `agent-system/extensions/solver/scripts/tests/` (runstate, ledger,
  run-dryrun, estimate, policy)
- `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json` (modified)
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` and
  `offload-authorization.md` (modified), with `index-entries.json` and `README.md` kept in step
- Regenerated deployed `.claude/**` mirror in this repository
- `specs/825_offload_mechanical_safety_guards/summaries/01_offload-mechanical-safety-guards-summary.md`

## Rollback/Contingency

Each phase is committed per green sub-step and is revertible on its own with `git revert`, in
reverse order (3, then 2, then 1), followed by a redeploy. Every record field this plan adds
(`owner`, `cost_basis`, `cost_unknown_reason`) is additive, so reverted code ignores it and no
migration is needed. One interaction to know before reverting Phase 2 alone: records closed
while it was live may carry an explicit `cost_usd: 0`, which the reverted estimator would read as
a cost sample; revert the estimator filter last or accept a low range end until those records
age out. Reverting Phase 3 restores the unbounded state; removing `campaign_ceiling_usd` from the
policy file does the same without a code change. If an intentional rollback of uncommitted work
becomes necessary, follow `context/contracts/recovery.md`'s rollback rung for the exact
snapshot-then-rollback invocation shape (including its out-of-scope override flag) before running
any destructive git command, never a bare precautionary snapshot.

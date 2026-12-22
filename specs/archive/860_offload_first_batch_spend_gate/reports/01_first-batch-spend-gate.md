# Research Report: Task #860

**Task**: 860 - Make the confirm-before-paying gate on a rented solve mechanical
**Started**: 2026-12-16T00:00:00Z
**Completed**: 2026-12-16T00:00:00Z
**Effort**: ~2 hours
**Dependencies**: None
**Sources/Inputs**: Codebase (agent-system/extensions/solver/**), specs/834 (completed sibling
work), Hetzner price table (offload-pricing.json)
**Artifacts**: specs/860_offload_first_batch_spend_gate/reports/01_first-batch-spend-gate.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The transport (`solver-offload-run.sh`) has no pause point today between batches: under
  `--batch-list`, every batch's `lake build` invocation is assembled into ONE bash string and
  dispatched as a single `setsid nohup` remote command. There is currently no moment at which
  the local side could evaluate a predicate "after batch 1, before further billed hours" without
  restructuring the build step to dispatch batch 1 separately from the remainder.
- A caller-declared predicate is the right shape per the task's own Scope item 1, and the
  cleanest realization is a **run-invocation CLI argument** (`--first-batch-predicate CMD`),
  not a policy-file field and not a per-target field — reasons below. It must require
  `--batch-list` (a "first batch" only exists when batches exist).
- On refusal: **destroy the machine immediately**, through the existing `destroy` step/EXIT
  trap (no new no-destroy escape — one is explicitly barred by `cloud-offload.md`'s "Lifetime
  and Disposal-Owner Specification" without a named disposal owner, which this gate does not
  supply). Hetzner bills in whole hours; the first hour is already sunk the moment the machine
  exists, so destroying now costs nothing beyond what batch 1 already cost, while holding idle
  risks rolling into a second billed hour for zero benefit.
- On refusal: **stage nothing**. Unlike the already-landed non-fatal-module work (task
  `offload_failed_module_non_fatal_stage_what_built`), where a failed module means *absent*
  output, a failed predicate here signals the batch's output may be *present but wrong* (the
  measured defect was a tactic sequence that built "successfully" while silently discarding a
  satisfiable model). Importing that into the local cache is a correctness hazard the
  non-fatal-module case does not share. Go straight from the predicate check to `destroy`,
  bypassing `stage`/`return`/`unstage`/`verify`.
- Record the refusal as a distinct, additive ledger outcome (`predicate_refused` /
  `predicate_refusal{cmd, batch, at}` on the run record, a `PREDICATE-REFUSED` flag in
  `solver-offload-ledger.sh view`), with `cost_basis` still `billed-hours` — a real machine was
  rented and billed; what's distinct is the *outcome*, not the *cost accounting*.
- `cloud-offload.md` must state the limit honestly: this gate catches a target uniformly broken
  in a way batch 1 reveals. It does not catch a late-only failure, and it does not catch a target
  whose first batch is unrepresentative of the rest.

## Context & Scope

Researched what it would take to make the "read batch 1's output and confirm before paying for
the rest" step — currently only prose in a plan's phase text, and known to have worked exactly
once because that one plan happened to carry it — into a mechanical gate inside
`solver-offload-run.sh`, per task 860's four scope items and its "read the non-fatal-module work
first" instruction. This is a research pass only; no code was changed. Per
`rules/source-store-deploy-boundary.md`, any eventual implementation edits
`agent-system/extensions/solver/**` (the source store), never a deployed `.claude/**` mirror.

## Findings

### Codebase Patterns

**No existing pause point between batches.** In `scripts/solver-offload-run.sh`'s `build` step
(`agent-system/extensions/solver/scripts/solver-offload-run.sh:561-830`), the `--batch-list`
branch assembles a `BATCH_BUILD_SEGMENT` that `;`-joins every batch's own
`lake build -o outputs-<N>.jsonl ...` invocation into ONE `BUILD_CMD` string
(lines 640-673), which is then dispatched as a single `setsid nohup bash -c '...'` remote
command (line 735) and polled from the local side for ONE sentinel file. There is no local
re-entry between batch 1 and batch 2 today — the whole batch chain runs unattended on the
remote side for as long as it takes. Any first-batch gate therefore requires splitting this: send
batch 1 alone as its own remote command, poll its own sentinel (reusing the existing
`REMOTE_SENTINEL`/bounded-poll idiom at lines 741-763), evaluate the predicate, and only on pass
dispatch the remaining batches as a second remote command.

**The mechanical-refusal exemplar already in this script.** `campaign_ceiling_check()`
(lines 308-324), called at the end of the `preflight` step (line 409), is the closest existing
analog to what this gate should look like: declared input (`campaign_ceiling_usd`, read via
`solver_offload_campaign_ceiling_usd`), a hard refusal rather than a warning on failure to
evaluate, and "no readable value" degrading to a stated no-op rather than a silent default. The
batch-predicate gate should follow the same posture: absent declaration -> byte-identical to
today (per Scope item 1); present and unmet -> `RUN_FAILED=1; break` before any further remote
dispatch, with a `[FAIL]` line naming what was declared and what it returned.

**The run record (`run.json`) is additive-only, and this is where a new outcome belongs.**
`lib/solver-offload-runstate-lib.sh` documents every one of its writers (`runstate_record_cost`,
`runstate_record_load`) as "ADDITIVE ONLY: no existing field is renamed or removed" — the same
contract a new `runstate_record_predicate_refusal` helper should follow. `phase_reached` is
last-write-wins ("where did this run get to") and `steps[]` is append-only ("how long did each
step take") — neither is itself an "outcome" field distinct from a plain `build` failure, which
is why a new boolean/object field is the right primitive rather than overloading
`phase_reached`.

**The ledger's existing `view` flag idiom is a direct template.** `cmd_view()` in
`scripts/solver-offload-ledger.sh` (lines 216-283) already derives `CANDIDATE`, `STALE`,
`COST-UNKNOWN(<reason>)`, `NO-RESOURCE`, and `OPEN` flags from additive run-record fields, with
flags accumulating via `flags="${flags:+$flags,}..."`. A `PREDICATE-REFUSED` flag, derived from
a new `.predicate_refused == true` field, is a one-branch addition to that same function — no
new subcommand, no new file.

**Cost accounting is unaffected.** `cost_basis` (`billed-hours` / `no-resource` / `unknown`,
documented in `cloud-offload.md`'s "Cost State on Close") answers "did a machine exist", not
"did the run succeed". A predicate-refused run had a real machine; `record-cost` with
`--resource-destroyed` (the existing flag `do_destroy` already passes when disposal actually
destroyed something, line 294) bills it `billed-hours` exactly as any other destroyed machine.
The "distinct outcome ... from both a completed run and a transport failure" the task's DONE WHEN
criterion asks for is an *outcome* field, not a *cost-basis* value — conflating the two would
either misreport a real rental as `no-resource` or require a fourth `cost_basis` value that
breaks every existing reader's three-way switch (`view`, `check-campaign`, the estimator's
cost-sample filter) for no reason, since the cost figure itself is not in question.

**Standing-policy-plus-override precedent (`ceiling_usd`) does not transfer.** The task's own
Scope item 3 names this precedent explicitly and asks that it be read before inventing a second
shape. `offload-authorization.md`'s "The Policy File" section documents `ceiling_usd` as a single
dollar figure with a sensible, repo-wide standing default and a per-invocation override
(`--offload-ceiling`). A success predicate has no analogous sensible default: Scope item 1 itself
states "the transport cannot know what a given target's success looks like, and a transport that
guesses is worse than one that does not check" — which rules out a standing default value by the
task's own stated premise. A per-target field (an `offload-policy.json` entry or a sidecar file
keyed by target name) would require the transport to maintain a target->predicate mapping, adding
config machinery where a precedent already exists for exactly this shape:
`--batch-list FILE` is already a caller-computed, run-scoped, per-invocation argument for a
different per-build concern (module partitioning). The predicate should follow that precedent,
not the ceiling's, because it is run-specific in the same way the batch list is, not
account-wide in the way the ceiling is.

### External Resources

Hetzner Cloud pricing (`agent-system/extensions/solver/context/project/solver/domain/
offload-pricing.json`), account-authenticated `GET /v1/pricing`, read 2026-12-09: `ccx43` at
`hel1` is **$0.4431/hour**, matching the measurement's own "$0.4431 for a warm image" figure
exactly. `cloud-offload.md`'s "Cost State on Close" section documents billing as whole billed
hours, opened-to-closed — i.e. Hetzner (like most hourly cloud billing) charges in whole-hour
increments with no partial-hour refund. This is the billing fact scope item 2 asks to be named:
the first hour is purchased the instant the machine is created, so an immediate destroy after a
predicate refusal costs nothing beyond what batch 1 already cost; holding the machine idle while
deciding risks crossing into a second full hour's charge for a target already known broken.

### Generated/Derived Companion Surfaces

Editing `cloud-offload.md` (required by Scope item 4) forces two companions stale, per the
precedent already set by the completed `offload_failed_module_non_fatal_stage_what_built` task,
which touched the identical surfaces for an identical-shaped change:

- `agent-system/extensions/solver/index-entries.json` — the entry for
  `project/solver/domain/cloud-offload.md` carries a hand-authored `summary` array (bullet list
  of the file's subjects; this gate would be a new bullet, e.g. a `batch mode` subsection
  addition) and a `line_count` field. `line_count` is machine-generated by
  `generate-context-line-counts.sh` (run via its deployed `.claude/scripts/` copy, per task
  834's own Plan Deviation note — the source-store copy refuses to run directly) and verified
  with `--check`; the `summary` text itself is hand-authored and NOT regenerated by that script —
  it must be edited by hand to mention the new gate, exactly as task 834 added batch-mode
  keep-going language to it by hand.
- `agent-system/extensions/solver/README.md` — the table row for `cloud-offload.md` (line 75 at
  research time) carries a long hand-authored summary cell describing the file's contents
  end-to-end. This is entirely hand-maintained prose, not generated from the `.md` file or from
  `index-entries.json`; task 834 amended it by hand in the same commit that amended
  `cloud-offload.md` and `index-entries.json`. A plan for 860 must budget an edit here too, or
  the row goes stale the moment `cloud-offload.md` gains a batch-predicate section.

No other generated surface (test fixtures, manifest.json routing, etc.) is forced stale by a
`cloud-offload.md` + `solver-offload-run.sh` + `solver-offload-ledger.sh` edit confined to this
scope.

## Recommendations

1. **Declaration surface**: a new `solver-offload-run.sh` CLI flag, e.g.
   `--first-batch-predicate CMD` (string, a shell command evaluated on the remote via the
   existing `_remote_exec` seam — the same seam every other remote check in this script already
   uses, so dry-run's local stand-in exercises it for free) plus an optional
   `--predicate-after-batch N` (default 1) if "first N" generality is wanted; absent, behavior
   is byte-identical to today (Scope item 1's own requirement). **Require `--batch-list`** when
   this flag is given — refuse at argument-parsing time (exit 2, before any resource is created,
   mirroring the existing `--lean-num-threads`/`--batch-list` refusal idiom at lines 155-202) if
   it is given without `--batch-list`, since a "first batch" has no meaning for the
   single-invocation whole-target build path.

2. **Evaluation point**: restructure the `build` step's batch branch to dispatch batch N (the
   declared predicate-check batch, default 1) as its own remote command, poll its own sentinel
   (reusing the existing bounded-poll idiom), then run the declared predicate command via
   `_remote_exec` and check its exit code BEFORE assembling and dispatching the remaining
   batches' `BUILD_CMD`. A non-zero predicate exit stops here.

3. **On refusal — machine disposition**: destroy immediately via the existing `destroy` step /
   EXIT trap (`do_destroy`, already idempotent and already the sole disposal path per
   `cloud-offload.md`'s Lifetime and Disposal-Owner Specification). Do not add a hold/pause
   option — one does not exist today and the same section bars adding a no-destroy escape
   without a named disposal owner, which is out of scope here and unjustified by this gate's own
   purpose (a target just judged broken has no further use for the machine).

4. **On refusal — staging disposition**: stage nothing. `break` out of the step loop immediately
   after recording the refusal, before the `stage` step, so `stage`/`return`/`unstage`/`verify`
   never run. This differs from the non-fatal-module path's "always bring home what built"
   philosophy deliberately: there, a missing module is a known-absent gap; here, a failed
   predicate specifically signals that what DID build may be silently wrong (the measured defect:
   a satisfiable trace swallowed by `try`, so the module "succeeded" while reporting nothing
   true). Caching that as if verified is the greater hazard.

5. **Ledger outcome**: add `runstate_record_predicate_refusal <run_id> <predicate_cmd> <batch_n>`
   to `solver-offload-runstate-lib.sh` (additive, same contract as `runstate_record_cost`/
   `runstate_record_load`), writing `.predicate_refused = true` and
   `.predicate_refusal = {cmd, batch, at}`. Add one branch to `solver-offload-ledger.sh`'s
   `cmd_view()` emitting a `PREDICATE-REFUSED` flag when that field is true. Cost accounting is
   unchanged: `record-cost --resource-destroyed` still bills `billed-hours`.

6. **Documentation**: add a subsection to `cloud-offload.md`'s "Batch mode" paragraph (or a new
   sibling subsection immediately after it) stating plainly: this gate catches a target that is
   *uniformly broken in a way the first batch reveals* — it does not catch a target that fails
   only in a later batch, and it does not catch a target whose first batch is unrepresentative of
   the rest (e.g. the easiest variant happens to be batched first). It bounds the cost of exactly
   one failure mode, not every failure mode, and must not be written to imply otherwise.

## Decisions

- Predicate declared as a run-invocation CLI argument, not a policy-file field or a per-target
  field — see "Codebase Patterns" above for the full reasoning (no sensible standing default
  exists by the task's own premise; a per-target field duplicates machinery `--batch-list`
  already supplies for an analogous per-run concern).
- Predicate requires `--batch-list`; given without it, hard refusal at parse time.
- Refusal destroys the machine immediately (no hold option); billing model: Hetzner bills whole
  hours, first hour already sunk, holding idle risks a second hour for no benefit.
- Refusal stages nothing (bypasses stage/return/unstage/verify) — distinct from the non-fatal-
  module precedent because a failed predicate implies possible silent wrongness, not mere
  absence.
- New outcome is an additive run-record field plus a `view` flag, not a new `cost_basis` value —
  outcome and cost accounting are orthogonal questions and the existing three-way `cost_basis`
  switch should not grow a fourth value for a concern it was never meant to carry.

## Risks & Mitigations

- **Risk**: restructuring the batch branch's remote dispatch into two commands (batch N alone,
  then the remainder) could diverge from the existing `MERGE_OUTPUTS_SEGMENT`'s batch-numbering
  assumptions if not threaded carefully. **Mitigation**: the merge loop already iterates
  `seq 1 ${BATCH_COUNT}` independent of how many remote invocations produced those files: as long
  as the predicate-check batch's `outputs-<N>.jsonl` is written to the same path before the
  second dispatch, the merge is unaffected. Pin this with a dry-run test case, as task 834 did
  for its own keep-going change (cases 19f-19l in `tests/test-solver-offload-run-dryrun.sh`).
- **Risk**: a predicate command that is itself malformed or hangs. **Mitigation**: route through
  the existing bounded-poll/deadline idiom rather than a bare synchronous `_remote_exec` call, and
  treat a non-zero or timed-out predicate identically (refusal), never a pass.
- **Risk**: documenting the gate's catch as broader than Scope item 4 allows (i.e. implying it
  bounds every failure mode). **Mitigation**: the recommended `cloud-offload.md` wording above
  states the limit explicitly; this should be checked against the same discipline
  `report-format.md`'s Carried-Figure section asks for before any plan or summary repeats the
  claim.

## Context Extension Recommendations

None — `cloud-offload.md`, `offload-authorization.md`, and the ledger/runstate libraries already
carry comprehensive, current coverage of every mechanism this gate touches; the gap is a missing
feature, not missing documentation of an existing one.

## Appendix

- Searches: `grep -rn "predicate|first batch|first-batch|spend gate|confirm-before-pay"` across
  `agent-system/extensions/solver/` (no prior work found); `grep` for
  `offload_failed_module_non_fatal_stage_what_built` in `specs/state.json` (located completed
  sibling task 834).
- Files read in full or substantially: `agent-system/extensions/solver/scripts/
  solver-offload-run.sh`, `scripts/solver-offload-ledger.sh` (header + `cmd_view`),
  `scripts/lib/solver-offload-runstate-lib.sh` (full), `context/project/solver/domain/
  cloud-offload.md` (Run Script, Lifetime and Disposal-Owner Specification, Cost Model
  sections), `context/project/solver/domain/offload-authorization.md` (full),
  `context/project/solver/domain/offload-policy.json`,
  `context/project/solver/domain/offload-pricing.json` (ccx43 entry),
  `specs/834_offload_failed_module_non_fatal_stage_what_built/summaries/
  01_keep-going-batch-chain-summary.md` (full).
- `check-pins.sh`, named in the task description as a third mechanical-gate exemplar, is a
  consuming-repository script (`scripts/check-pins.sh` inside the target repo being built, e.g.
  `~/Projects/Sapience/sapience-hackathon`), referenced but not present in this repository; its
  role (pin comparison, hard refusal) is accepted on the task description's own characterization
  and was not independently re-read, since it lives outside this repo's tree.

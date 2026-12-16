# Implementation Plan: Task #860

- **Task**: 860 - Make the confirm-before-paying gate on a rented solve mechanical
- **Status**: [IMPLEMENTING]
- **Effort**: 5.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/860_offload_first_batch_spend_gate/reports/01_first-batch-spend-gate.md
- **Artifacts**: plans/01_first-batch-spend-gate.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: ed9a8dd53

## Overview

Give `solver-offload-run.sh` a caller-declared first-batch success predicate that refuses to
provision further billed hours when it is unmet, so the confirm-before-paying step stops
depending on a plan author having written it into phase prose. The work lands in four waves: the
durable outcome record first (a new additive run-record field plus a ledger `view` flag, both
testable without touching the transport), then the gate itself inside the build step's batch
branch (a second remote dispatch boundary where none exists today), then the documentation and
registration surfaces that the behaviour change forces stale, then one whole-tree redeploy. The
refusal destroys the machine immediately through the disposal path that already exists and
stages nothing, both for reasons recorded below.

### Research Integration

The research report settled all four of the task's scope items and this plan implements its
recommendations without re-deciding them:

- **Declaration surface** (scope item 3): a run-invocation CLI argument
  (`--first-batch-predicate CMD`, with an optional `--predicate-after-batch N`), not an
  `offload-policy.json` field and not a per-target field. The `ceiling_usd` standing-policy-plus-
  override precedent named in the task description was read and deliberately not followed: a
  ceiling has a sensible repo-wide standing default, while a success predicate has none by the
  task's own stated premise ("the transport cannot know what a given target's success looks
  like"). `--batch-list FILE` is the closer precedent — caller-computed, run-scoped,
  per-invocation — and the predicate follows it.
- **Evaluation point**: the research established that no pause point exists between batches
  today. Every batch's `lake build` is `;`-joined into one `BUILD_CMD` string dispatched as a
  single `setsid nohup` remote command and polled for one sentinel. The gate therefore requires
  splitting that dispatch in two.
- **Machine disposition on refusal** (scope item 2): destroy immediately through the existing
  `EXIT`-trap-routed `do_destroy`. The billing model is whole billed hours with no partial-hour
  refund; the first hour is purchased the instant the machine is created, so an immediate destroy
  costs nothing beyond what batch 1 already cost, while holding the machine idle risks crossing
  into a second full hour for a target already judged broken.
- **Staging disposition on refusal**: stage nothing. This is the deliberate meeting point with
  the already-landed non-fatal-module behaviour (whose scope was this same
  `solver-offload-run.sh`, `cloud-offload.md`, `README.md`, `index-entries.json` and the dry-run
  test): there, a failed module means output is *absent*, and bringing home what built is a
  strict gain. Here, an unmet predicate signals the batch's output may be *present but wrong* —
  the measured defect was a tactic sequence whose modules built while silently discarding the
  satisfiable model they were supposed to report. Importing that into the local Lake cache as if
  verified is a correctness hazard the absent-module case does not carry.
- **Outcome recording**: an additive run-record field plus one `view` flag, with `cost_basis`
  left at `billed-hours`. Outcome and cost accounting are orthogonal; a fourth `cost_basis` value
  would break the existing three-way switch in `view`, `check-campaign` and the estimator's
  cost-sample filter for a cost figure that is not in question.

### Premise Re-Validation

The dispatch extracted four trigger-class lines from the task description. Each was checked
against live state; results stated explicitly, including where the check only confirms the
description unchanged.

1. **"SOURCE STORE IS THE EDIT TARGET ... resolve via `.extensions.solver.source_dir`"** —
   CONFIRMED unchanged. `jq -r '.extensions.solver.source_dir' .claude-extensions.json` returns
   `/home/benjamin/.config/nvim/agent-system/extensions/solver`. Every edit target in this plan
   is named under `agent-system/extensions/solver/`, by its own on-disk path, never through a
   shell variable standing in for `source_dir`.
2. **The measurement's dollar and count figures ($1.3293 across 3 billed hours, $0.4431 for a
   warm image, twelve of twelve variants, batch 12 of 31, nothing staged)** — PARTLY verifiable
   here, and the verifiable part CONFIRMS the description. The `$0.4431` figure matches this
   repository's own price table exactly: `offload-pricing.json`'s `ccx43`@`hel1` entry carries
   `hourly_usd: 0.4431`. The remaining figures describe two runs in an external repository
   (`~/Projects/Sapience/sapience-hackathon`) and are not re-derivable from this tree; they are
   carried on the description's own authority and nothing in this plan depends on their exact
   values — only on the qualitative fact that a uniformly-broken target can burn billed hours
   before anyone reads the first batch's log.
3. **"Compare the gates in this system that always fire: `git-commit-scoped.sh`'s file_scope
   check, `solver-offload-preflight.sh`'s own campaign-ceiling admission, `check-pins.sh`'s pin
   comparison"** — CONFIRMED in substance, with one attribution correction. The campaign-ceiling
   admission is real and mechanical, but it lives in `solver-offload-run.sh` (the
   `campaign_ceiling_check()` helper, invoked from the `preflight` step), not in
   `solver-offload-preflight.sh`; that script only reads `ceiling_usd` for its own
   policy-presence refusal message. `check-pins.sh` is a consuming-repository script, referenced
   by `BUILD_CMD` but absent from this tree, so its role is accepted on the description's own
   characterization. The correction does not weaken the description's point: the exemplar gate
   exists, is mechanical, and refuses rather than advises.
4. **"A run that declares no predicate must behave exactly as it does today -- no new refusal, no
   silent new default"** — CONFIRMED implementable as stated, and adopted as a hard acceptance
   criterion in Phase 2. With the flag absent, `BUILD_CMD` assembly, the single
   `setsid nohup`-plus-one-sentinel dispatch, and the merge segment all stay on today's code path
   byte-for-byte; the split dispatch is reached only when the flag is present.

### Prior Plan Reference

No prior plan. This is the task's first planning round.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's context and `roadmap_flag` is not set, so no
roadmap phases are added and no roadmap alignment is claimed.

## Goals & Non-Goals

**Goals**:
- A run declaring a predicate stops before provisioning further billed hours when that predicate
  is unmet on the first batch (or first N, declared).
- The stop is recorded in the ledger as an outcome distinct from both a completed run and a
  transport failure.
- A run declaring no predicate is byte-identical in behaviour to today.
- The already-running machine's disposition on refusal is implemented as recorded: destroyed
  immediately, nothing staged.
- `cloud-offload.md` states both what the gate catches and what it does not.

**Non-Goals**:
- Batch partitioning, machine-shape selection, and concurrent batch execution — explicitly out of
  scope per the task description; these are the consuming repository's own calibration concern and
  are filed there.
- Any no-destroy, keep-warm, or hold-idle escape. The Lifetime and Disposal-Owner Specification
  bars one without a named disposal owner, and this gate supplies none.
- Any change to `cost_basis`'s three-value vocabulary or to how cost is computed.
- Any predicate inference, default predicate, or transport-side guess at what success looks like.
- The `offload-authorization.md` ladder document. The `ceiling_usd` precedent was read (scope item
  3) and deliberately not followed; the reasoning is recorded in `cloud-offload.md` alongside the
  gate itself, which is where a reader of the transport will look for it.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Splitting the batch dispatch in two diverges from `MERGE_OUTPUTS_SEGMENT`'s batch-numbering assumptions | H | M | The merge loop already iterates `seq 1 ${BATCH_COUNT}` independently of how many remote invocations produced those files, so as long as the predicate batch's `outputs-<N>.jsonl` lands at the same remote path before the second dispatch, the merge is unaffected. Pin it with a dry-run case asserting exactly one `lake cache stage` call and `BATCH_COUNT` per-batch markers across both dispatches, the same invariant the existing 3-batch case already asserts for one dispatch |
| The failed-modules file is truncated twice, wiping batch 1's markers | H | M | `: > ${REMOTE_FAILED_MODULES_FILE}` must appear in the FIRST dispatch only. A dry-run case asserts the truncation construct appears exactly once across both emitted commands |
| A predicate command that is malformed, hangs, or never returns | M | M | Route through the same bounded-poll/deadline idiom the build sentinel already uses rather than a bare synchronous call; treat a non-zero exit and a timeout identically as a refusal, never as a pass |
| The absent-flag path drifts off today's behaviour | H | L | Phase 2's acceptance includes a byte-comparison assertion: with the flag absent, the dry-run's emitted `would run on remote:` line is unchanged from the pre-change output for both the batch and the single-invocation paths |
| A concurrent sibling's in-flight source edits ride along in Phase 4's whole-tree redeploy | M | M | Phase 4 declares the reserved `__WHOLE_TREE__` sentinel so batch admission's `whole_tree_claim` dimension serializes it against any sibling making the same claim. The deployed `.claude/**` tree is gitignored in this repository, so the redeploy produces nothing to stage or commit; only source-store edits and this task's own artifacts are ever committed |
| Documenting the gate's reach as broader than it is | M | M | Phase 3's acceptance requires the limit paragraph to name both excluded failure modes explicitly (a late-only failure, an unrepresentative first batch) and to say the gate bounds one failure mode rather than every one |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan's waves are each a single phase:
every boundary below rests on a real ordering constraint, stated per phase, not on thematic
grouping.

### Phase 1: The durable refusal outcome [COMPLETED]

**Goal**: A predicate refusal can be recorded on a run record and read back out of the ledger as
an outcome distinct from both a completed run and a transport failure — before anything in the
transport is able to produce one.

**Tasks**:
- [x] Add `runstate_record_predicate_refusal <run_id> <predicate_cmd> <batch_n>` to
      `scripts/lib/solver-offload-runstate-lib.sh`, writing `.predicate_refused = true` and
      `.predicate_refusal = {cmd, batch, at}` and updating `.last_updated`. Follow
      `runstate_record_cost`'s shape exactly: the missing-`run.json` guard, the `jq` transform,
      `_runstate_write_atomic`, and the ADDITIVE ONLY header contract (no existing field renamed
      or removed). *(completed)*
- [x] Carry the same ADDITIVE ONLY comment the two existing recorders carry, naming what the new
      field is for ("where did this run get to" vs. "why did it stop"), so a future reader does
      not reach for `phase_reached` to answer the outcome question. *(completed)*
- [x] Add one branch to `cmd_view()` in `scripts/solver-offload-ledger.sh` emitting a
      `PREDICATE-REFUSED` flag when `.predicate_refused` is `true`, accumulating through the
      existing `flags="${flags:+$flags,}..."` idiom alongside `STALE` / `COST-UNKNOWN(...)` /
      `NO-RESOURCE` / `OPEN`. Place it in the non-`CANDIDATE` arm: a candidate never opened a run
      and can never have been refused. *(completed)*
- [x] Leave `cost_basis` untouched on this path. A predicate-refused run rented a real machine
      and `record-cost --resource-destroyed` must still bill it `billed-hours`. *(completed)*
- [x] Add a case to `scripts/tests/test-solver-offload-runstate.sh` asserting the new helper
      writes both fields, leaves every pre-existing field intact, and fails loudly on a
      non-existent run id. *(completed)*
- [x] Add a case to `scripts/tests/test-solver-offload-ledger.sh` asserting a run record carrying
      `.predicate_refused: true` renders the `PREDICATE-REFUSED` flag, that it composes with
      another flag rather than replacing it, and that a record without the field renders exactly
      as it does today. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: Every edit in this phase is an additive new function or a new
`flags` branch with no existing signature changed, and the selector resolves this phase's
declared path set to a 7-suite narrowed battery (`test-orchestrate-build-dispatch.sh`,
`test-solver-offload-candidate-check.sh`, `test-solver-offload-dispose.sh`,
`test-solver-offload-estimate.sh`, `test-solver-offload-ledger.sh`,
`test-solver-offload-run-dryrun.sh`, `test-solver-offload-runstate.sh`) that already covers every
reader of the run record — no cheaper check reaches the ledger and estimator consumers, and no
broader one is needed for an additive field.

**Scope Hypothesis**: One new library function and exactly one new `cmd_view()` branch are
expected to suffice, with no existing field or flag touched. The implementer confirms by reading
`cmd_view()`'s flag-accumulation block immediately before editing and checking that no existing
branch needs reordering to keep `CANDIDATE`'s exclusivity intact; if a second branch or an
existing-branch edit turns out to be required, record the deviation rather than widening silently.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - new additive
  refusal recorder function
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` - one new `PREDICATE-REFUSED`
  branch in `cmd_view()`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - recorder case
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-ledger.sh` - flag-rendering
  case

**Verification**:
- `bash .claude/scripts/verify-touched.sh <this phase's four declared paths>` passes. The
  measured baseline for the 7-suite set the selector resolves these paths to is 11 of 11 passing
  at starting commit `ed9a8dd53` (measured as part of a combined Phase 1 + Phase 2 run covering
  both phases' suite sets), so the criterion here is absolute, not baseline-relative: zero
  failures.
- A run record carrying the new field renders `PREDICATE-REFUSED` in `solver-offload-ledger.sh
  view`; a record without it renders byte-identically to today.

---

### Phase 2: The gate in the transport [COMPLETED]

**Goal**: A run declaring `--first-batch-predicate` evaluates it after the declared batch and
refuses to dispatch the remaining batches when it is unmet, destroying the machine and staging
nothing; a run declaring none behaves byte-identically to today.

**Depends on**: 1 — the refusal path calls `runstate_record_predicate_refusal`, which Phase 1
creates. This is a genuine ordering edge, not a grouping: the call site cannot be written or
verified against a function that does not yet exist.

**Tasks**:
- [x] Add `--first-batch-predicate CMD` and `--predicate-after-batch N` (default 1) to the
      argument parser and to `usage()`'s flag list and prose block. *(completed)*
- [x] Add the refusal contract at parse time, before any resource is created, mirroring the
      `--lean-num-threads` / `--batch-list` `case` idiom already in place: `--first-batch-predicate`
      without `--batch-list` is `exit 2` (a "first batch" has no meaning for the single-invocation
      whole-target path); `--predicate-after-batch` that is not a positive integer is `exit 2`;
      `--predicate-after-batch` given without `--first-batch-predicate` is `exit 2` rather than a
      silently ignored argument. *(completed)*
- [x] Restructure the `build` step's batch branch to assemble TWO remote commands instead of one
      when a predicate is declared: a first command carrying the environment exports, the `cd`,
      the single `: > ${REMOTE_FAILED_MODULES_FILE}` truncation, the controls-regeneration clause
      and batches 1..N's build segments, polled on its own sentinel; and a second carrying the
      exports, the `cd`, batches N+1..`BATCH_COUNT`'s segments, the merge segment, the pin gate
      and the single `lake cache stage`, polled on its own sentinel. Keep the truncation,
      the controls-regeneration clause and the merge/pin/stage tail each in exactly one of the
      two, never both. *(completed)*
- [x] Evaluate the declared predicate between the two dispatches via `_remote_exec` — the same
      seam every other remote check uses, so dry-run's local stand-in exercises it for free —
      under the existing bounded-poll/deadline idiom rather than a bare synchronous call. Treat a
      non-zero exit and a deadline expiry identically as a refusal. *(completed)*
- [x] On refusal: emit a `[FAIL]` line naming the declared predicate, the batch it was evaluated
      after, and what it returned; call `runstate_record_predicate_refusal`; then
      `RUN_FAILED=1; break`. The `break` is the whole disposition mechanism — it leaves the step
      loop before `stage`, so `stage`/`return`/`unstage`/`verify` never run (nothing is staged),
      and the `EXIT` trap's `do_destroy` fires (the machine is destroyed immediately through the
      existing sole disposal authority, with `record-cost --resource-destroyed` still billing
      `billed-hours`). No new disposal path, no new escape flag. *(completed)*
- [x] Keep the absent-flag path on today's code: with no predicate declared, assemble and
      dispatch one command and poll one sentinel exactly as now, with no new branch reachable.
      *(completed)*
- [x] Add dry-run cases to `scripts/tests/test-solver-offload-run-dryrun.sh`: (a) the flag without
      `--batch-list` exits 2 with no resource created; (b) a non-positive-integer
      `--predicate-after-batch` exits 2; (c) with a predicate declared and a passing predicate
      command, two `would run on remote:` build commands are emitted, the truncation construct
      appears exactly once across both, and exactly one `lake cache stage` call and
      `BATCH_COUNT` per-batch failure-marker constructs appear across both; (d) with a failing
      predicate command, the second build command is never emitted, no staging is attempted, and
      the run exits non-zero with the `[FAIL]` line naming the predicate; (e) with no predicate
      declared, the emitted build command is unchanged from today's for both the batch and the
      single-invocation paths. *(completed: added cases (33)-(37), 99 of 99 passing)*

**Timing**: 2.5 hours

**Verification Tier**: interface

**Tier Justification**: The build step's remote-command assembly is read by enumerated
dependents beyond its own file — the provider seam, the replay gate, the process census and the
preflight shape suites each assert against it — and the selector resolves this phase's declared
path set to exactly that 8-suite narrowed battery
(`test-orchestrate-build-dispatch.sh`, `test-solver-offload-candidate-check.sh`,
`test-solver-offload-census.sh`, `test-solver-offload-dispose.sh`,
`test-solver-offload-preflight-shape.sh`, `test-solver-offload-provider-seam.sh`,
`test-solver-offload-replay-gate.sh`, `test-solver-offload-run-dryrun.sh`), which covers every
one-hop consumer of the changed dispatch structure; a `full` sweep would add nothing that touches
this seam.

**Scope Hypothesis**: The split is expected to require exactly two remote dispatches and no
change to `MERGE_OUTPUTS_SEGMENT`, because the merge loop already iterates
`seq 1 ${BATCH_COUNT}` independently of how many remote invocations produced those files. The
implementer confirms this by running the dry-run case asserting one `lake cache stage` call and
`BATCH_COUNT` markers across BOTH emitted commands for a 3-batch list — not by reading the merge
segment and reasoning about it. If the merge does need changing, record the deviation.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - two new flags with their
  parse-time refusal contract, the split batch dispatch, the predicate evaluation, and the
  refusal path
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - the five
  cases above

**Verification**:
- `bash .claude/scripts/verify-touched.sh <this phase's two declared paths>` passes. Baseline
  measured at starting commit `ed9a8dd53`: the combined 11-suite union covering this phase's
  8-suite set and Phase 1's 7-suite set ran 11 passed, 0 failed, so the criterion here is
  absolute: zero failures.
- A dry run with a predicate declared and failing emits no second build command, attempts no
  staging, and exits non-zero.
- A dry run with no predicate declared emits a build command identical to the pre-change output,
  for both the batch and single-invocation paths.

---

### Phase 3: Documentation, registration descriptions, and the honest limit [COMPLETED]

**Goal**: `cloud-offload.md` documents the gate, states plainly what it does not catch, and
records why the declaration surface is a run-invocation argument rather than a policy field —
and both of that file's registration descriptions are reviewed against its new content and
reached a stated conclusion.

**Depends on**: 2 — the documentation names the implemented flag names, the refusal semantics and
the recorded outcome field, which Phase 2 fixes. Writing it earlier would document an intention
rather than a behaviour. This is an ordering edge, not a thematic split.

**Tasks**:
- [x] Add a subsection to `context/project/solver/domain/cloud-offload.md` immediately after the
      existing `**Batch mode**` paragraph, documenting: the two flags and their parse-time
      refusal contract; that the predicate is declared by the caller and never inferred; the
      two-dispatch evaluation point; and that an undeclared predicate leaves behaviour unchanged.
      *(completed)*
- [x] In that same subsection, state the limit explicitly and without hedging: this gate catches a
      target that is uniformly broken in a way the first batch reveals; it does NOT catch a target
      that fails only in a later batch, and it does NOT catch a target whose first batch is
      unrepresentative of the rest. Say in terms that it bounds the cost of exactly one failure
      mode, not every failure mode. *(completed: "What this gate does and does not catch" paragraph)*
- [x] Record the machine disposition with the billing model named: destroyed immediately through
      the `EXIT`-trap-routed `dispose_owned_by_label`, because billing is in whole hours with no
      partial-hour refund — the first hour is bought when the machine is created, so destroying
      now costs nothing beyond what the predicate batch already cost, while holding idle risks a
      second full hour for a target already judged broken. *(completed)*
- [x] Record the staging disposition and the explicit meeting point with the keep-going batch
      behaviour documented in the same `Batch mode` paragraph: a predicate refusal stages
      NOTHING, deliberately unlike a batch failure, because an unmet predicate signals that what
      built may be present but wrong rather than merely absent. *(completed)*
- [x] Record the declaration-surface choice and its reason: a run-invocation argument following
      `--batch-list`'s run-scoped precedent, not the `ceiling_usd` standing-policy-plus-override
      precedent, because a success predicate has no sensible standing default. *(completed)*
- [x] Review the `Lifetime and Disposal-Owner Specification` section against the new behaviour and
      reach a stated conclusion. Its claim that "no run-script option grants a no-destroy or
      keep-warm escape of any kind" is expected to hold unchanged — the gate shortens the sequence
      to `destroy`, it does not pause before it — but confirm rather than assume, and amend if it
      does not hold. *(completed: confirmed to hold unchanged; a one-sentence review note was added to the section itself)*
- [x] Review BOTH of `cloud-offload.md`'s registration descriptions against its new content and
      reach a stated conclusion about each, recording "no change required" only after actually
      reading both against the new text: (a) the `summary` field of the
      `project/solver/domain/cloud-offload.md` entry in
      `agent-system/extensions/solver/index-entries.json`, whose hand-authored subject
      enumeration currently names batch mode's keep-going behaviour but nothing about a spend
      gate; (b) the `context/project/solver/domain/cloud-offload.md` row in
      `agent-system/extensions/solver/README.md`'s `Context Tree` table, both its
      `Registration description` cell and its `Review conclusion` cell. *(completed: both amended to
      add the spend-gate clause, with a stated review conclusion recorded in the README cell)*
- [x] Review the `scripts/solver-offload-run.sh` and `scripts/solver-offload-ledger.sh` rows in
      `README.md`'s `Cloud Offload Scripts` table against Phase 1 and Phase 2's changes and reach
      a stated conclusion about each. Both are short generic purpose lines and are expected to
      hold unchanged; confirm rather than assume. *(completed: both reviewed and found to need no
      change -- neither purpose line names a specific flag or step count that Phase 1/2 altered;
      see the implementation summary for the full stated conclusion)*
- [x] Correct `index-entries.json`'s `line_count` for `project/solver/domain/cloud-offload.md`
      after the prose edit lands, with
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
      — the narrowed write form, so a concurrent sibling's unrelated drift elsewhere in the corpus
      is not swept into this task's commit. Note this script reads and writes the SOURCE store
      (resolving each entry as `agent-system/extensions/<ext>/context/<entry.path>`), so running
      the deployed `.claude/scripts/` copy before Phase 4's redeploy reads the edited source file,
      not a stale deployed mirror; the deployed copy is used only because the source-store copy
      refuses to run directly under its deploy-root guard. *(completed: 1089 -> 1145; corpus-wide
      check reports 621/621 exact)*
- [x] Write every one of these files with no task-number reference and no record-versioning
      language, per the two repository rules that exempt `specs/**` but not `agent-system/**`.
      *(completed: confirmed via test-check-task-references.sh and test-check-record-versioning.sh,
      both passing in this phase's verification run)*

**Timing**: 1.5 hours

**Verification Tier**: local

**Tier Justification**: The selector resolves this phase's declared path set to a 29-suite
narrowed battery out of 270 total, which covers every registration and lint surface these three
files touch and nothing cheaper does for a registered-note content rewrite plus its two
registration descriptions. The full resolved set is
`test-check-record-versioning.sh`, `test-check-task-references.sh`,
`test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-gate3-parallel-equivalence.sh`,
`test-gate3-strict-equivalence.sh`, `test-gate-cache-equivalence.sh`,
`test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
`test-install-uninstall-extension.sh`, `test-lean-src-roots.sh`,
`test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`,
`test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`,
`test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`,
`test-plan-file-scope-harvest.sh`, `test-record-version-patterns.sh`,
`test-roadmap-command-registration.sh`, `test-script-inventory.sh`,
`test-slice-gate-forecast.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`,
`test-solver-offload-dispose.sh`, `test-solver-offload-ledger.sh`,
`test-solver-offload-provider-seam.sh`, `test-validate-state.sh`.

**Scope Hypothesis**: The `cloud-offload.md` edit is expected to add roughly 25-40 lines (one
subsection), moving its `line_count` from the current 1089, and to touch exactly three files
with no fourth registration surface forced stale. The implementer confirms the first by running
`generate-context-line-counts.sh --check` after the write (it must report 0 mismatches corpus-
wide) rather than asserting a line delta, and the second by checking the selector's output over
the declared set rather than assuming this plan enumerated every surface. Do not treat the
current 1089 as the post-edit value.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - the new
  spend-gate subsection with its honest limit statement, the disposition records, and the
  disposal-specification review
- `agent-system/extensions/solver/index-entries.json` - the `cloud-offload.md` entry's
  hand-authored `summary` (reviewed, amended if the conclusion is that it is stale) and its
  machine-generated `line_count` (regenerated; this is the coupled generated surface the prose
  edit moves, and the check that detects its drift is commit-blocking, so it is regenerated in
  this same phase rather than deferred)
- `agent-system/extensions/solver/README.md` - the `cloud-offload.md` `Context Tree` row's two
  cells, plus the stated review conclusions for the two `Cloud Offload Scripts` rows Phases 1 and
  2 touched

**Verification**:
- `bash .claude/scripts/verify-touched.sh <this phase's three declared paths>` reports **0 NEW
  failures relative to the recorded baseline**. This criterion is baseline-relative, not
  absolute, because the 29-suite set the selector resolves for these paths is not green at the
  starting commit: measured at `ed9a8dd53`, it ran **28 passed, 1 failed (1 expected, 0 NEW)**,
  the single failure being `test-gate-cache-equivalence.sh`, already carried on the
  expected-failure roster. That one pre-existing expected failure is held at baseline and is not
  this task's to fix; any failure beyond it, or any suite moving from pass to fail, is a real
  regression. Do not inherit this baseline from dispatch or hand-off prose — it is recorded here
  because it was measured here, against this plan's own starting commit.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports 0 numeric mismatches and
  0 null `line_count` values corpus-wide. Measured baseline at starting commit `ed9a8dd53`: 620
  entries checked, 620 exact, 0 mismatch, 0 null, 0 missing source — green, so this criterion is
  absolute rather than baseline-relative.
- The new subsection names both excluded failure modes (a late-only failure, an unrepresentative
  first batch) in terms, and says the gate bounds one failure mode rather than every one.
- Each of the four reviewed registration/purpose descriptions carries a stated conclusion —
  amended, or explicitly reviewed and found to need no change.

---

### Phase 4: Redeploy and close [COMPLETED]

**Goal**: The deployed `.claude/**` mirror carries every source-store edit from Phases 1 through
3, and this task's own verification obligation is discharged over the paths it actually touched.

**Depends on**: 3 — a whole-tree regeneration can only run after every source-store edit has
landed, and declaring the whole-tree claim on an earlier phase would needlessly serialize that
earlier phase against every sibling making the same claim. Both the ordering edge and the
territory argument are real.

**Tasks**:
- [x] Re-read `git log` and `git status --short` before regenerating. Concurrent siblings are
      scheduled on this same working tree this cycle; a foreign commit, a foreign uncommitted
      modification, or a running build this task did not start is reported and the phase stops,
      not dismissed as noise. *(completed: no foreign commit or modification observed; the only
      dirty paths outside this task's own scope are a sibling task's own issues.jsonl rows and
      the repository's shared central-errors.jsonl/events.jsonl, none of which this task stages)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from the
      source store. *(completed: RESULT=landed_verify_clean)*
- [x] Run `bash .claude/scripts/verify-touched.sh` over every path this task touched across
      Phases 1-3, now that source and deployed tree agree, and confirm the deployed-vs-source
      drift gate is clean — this is the first point in the plan at which that gate can be clean,
      which is why no earlier phase names it as its own criterion. *(completed: 40 passed, 1
      failed (1 expected, 0 NEW) across the 41-suite union of all nine touched paths -- same
      pre-existing test-gate-cache-equivalence.sh baseline failure Phase 3 already carried)*
- [x] Stage and commit only this task's own hunks under `agent-system/extensions/solver/` and
      `specs/860_offload_first_batch_spend_gate/`, by explicit file list, never a directory or
      glob pathspec. The deployed `.claude/` tree is gitignored in this repository, so the
      regeneration itself produces nothing to stage. *(completed)*

**Timing**: 0.5 hours

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel is declared so batch admission's `whole_tree_claim` dimension serializes it
  against any concurrently-dispatched sibling making the same claim. It is deliberately
  slashless and inert against every real path under both the Overlap and Containment predicates

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over the full set of paths Phases 1-3 touched reports
  **0 NEW failures relative to the recorded baseline**, and the deployed-vs-source drift gate is
  clean. Baseline-relative for the same measured reason Phase 3 records: this phase's touched-path
  set is a superset of Phase 3's, so it inherits that set's single expected failure
  (`test-gate-cache-equivalence.sh`, 28 passed / 1 expected / 0 NEW at `ed9a8dd53`). Phases 1 and
  2's own 11-suite union was measured fully green at the same commit, so it contributes no
  baseline allowance of its own.
- The complete gate battery is NOT invoked independently here. Under `/orchestrate` it is owed
  once per orchestration invocation and is discharged at the orchestration close (Move 4); this
  phase's own in-dispatch obligation is the scoped touched-path check above plus that explicit
  deferral. A standalone, non-orchestrated run of this phase would instead run the complete set
  directly.

## Testing & Validation

- [ ] `--first-batch-predicate` without `--batch-list` exits 2 before any resource is created.
- [ ] `--predicate-after-batch` that is not a positive integer, or given without
      `--first-batch-predicate`, exits 2 before any resource is created.
- [ ] A predicate that passes lets the remaining batches dispatch; exactly one `lake cache stage`
      call and `BATCH_COUNT` per-batch failure markers appear across both emitted commands.
- [ ] A predicate that fails emits no second build command, attempts no staging, exits non-zero,
      and leaves a `[FAIL]` line naming the predicate and the batch.
- [ ] The remote failed-modules truncation construct appears exactly once across both commands.
- [ ] With no predicate declared, the emitted build command is unchanged from today's, on both the
      batch and the single-invocation paths.
- [ ] A predicate-refused run record renders `PREDICATE-REFUSED` in the ledger view, composes with
      other flags, and still carries `cost_basis: billed-hours`.
- [ ] `generate-context-line-counts.sh --check` reports 0 mismatches and 0 nulls corpus-wide.
- [ ] `cloud-offload.md` names both failure modes the gate does not catch.
- [ ] No task-number reference and no record-versioning language in any file landing under
      `agent-system/**`.

## Artifacts & Outputs

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — two new flags, the split batch
  dispatch, the predicate gate and its refusal path
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` — the new additive
  refusal recorder
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` — the `PREDICATE-REFUSED` view
  flag
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh`,
  `test-solver-offload-runstate.sh`, `test-solver-offload-ledger.sh` — new cases
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — the gate's
  documentation and its honest limit
- `agent-system/extensions/solver/index-entries.json`,
  `agent-system/extensions/solver/README.md` — reviewed registration descriptions and the
  regenerated `line_count`
- `specs/860_offload_first_batch_spend_gate/summaries/01_*-summary.md` — completion summary

## Rollback/Contingency

Every phase is a separate commit, so reverting is `git revert` of the phases that landed, in
reverse order. Phase 4's redeploy needs no revert of its own: the deployed `.claude/` tree is a
gitignored, regenerable artifact, so re-running `deploy-headless.sh` after a source revert
restores it. Before any destructive git operation on an uncommitted working tree, take a
non-reverting checkpoint with `bash .claude/scripts/git-snapshot.sh 860 --no-revert` — never the
bare reverting form, which belongs only to a genuine rollback.

If Phase 2's two-dispatch split turns out to require changes to `MERGE_OUTPUTS_SEGMENT` or to the
staging call's unconditional placement, stop and record the deviation rather than widening the
change: that would put the already-landed keep-going batch behaviour at risk, and its interaction
with this gate is the one thing this task was told to decide rather than discover.

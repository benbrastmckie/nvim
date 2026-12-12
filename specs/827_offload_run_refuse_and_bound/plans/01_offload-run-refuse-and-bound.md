# Implementation Plan: Task #827

- **Task**: 827 - Offload run refuse and bound
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: Task 825 (completed)
- **Research Inputs**: specs/827_offload_run_refuse_and_bound/reports/01_offload-run-refuse-and-bound.md
- **Artifacts**: plans/01_offload-run-refuse-and-bound.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Five defects in `agent-system/extensions/solver/scripts/solver-offload-run.sh` make the offload
transport report where it should refuse and leave its own remote build unbounded. This plan lands
them as five serial edits to that one file plus a redeploy: a configurable build deadline that
records expiry as failure, a hard refusal when no fingerprint-matching snapshot exists, an
additive `&&`-joined pin gate after each side's dependency closure materializes, and an optional
caller-supplied batch-list mode issuing one bounded `lake build` per batch. Done when all five
land in the source store, the dry-run suite passes against the source-store copy, and the
deployed mirror is regenerated.

### Research Integration

Research confirmed all five defects by line number and corrected one citation drift (the snapshot
bootstrap precedent is at `solver-offload-snapshot.sh:183-185`, not 142-147). It added two facts:
fix (1)'s bounded module list has a named producer in the consuming repository
(`check-controls.sh --emit-batches FILE`, JSON-Lines, non-zero exit meaning "do not use this
file"), and fixes (1) and (3) are coupled — bounding memory lengthens the run past the hardcoded
ceiling.

### Premise Re-Validation Result

Each trigger-shaped Description claim re-checked against live source this round and **confirmed
unchanged**: the single unbounded `lake build` in `BUILD_CMD` (421), the jq/python3-only cold
install with no `elan` (384/390), `deadline=$(( $(date +%s) + 7200 ))` (455) whose loop exits
without setting `BUILD_REMOTE_FAILED`, the `runstate_mark "$RUN_ID" "build"` that therefore records
a timed-out build as passed (501-504), and the two `;`-joined `check-controls.sh --dry-run` clauses
(421 remote, 645 local). The snapshot-line correction above stands. The consuming repository's
figures (16 cores / 61 GiB, 22 killed Lean processes, 6 of 118 modules, 77 OOM-kill events, Lake's
absent job-ceiling flag) are not re-measurable here and are carried as its reported figures.

## Goals & Non-Goals

**Goals**: a timed-out build fails the run; a missing snapshot refuses rather than entering an
unsurvivable cold path; the pin assertion fires and blocks on the remote hop; a caller can bound
the build without this transport holding repository-specific memory knowledge.

**Non-Goals**: any edit to the consuming repository or to task 828's/829's declared scope this
cycle; the shared cold-boot bootstrap (Decision 2 chooses refusal); multi-target per run; and
documenting the new consumer contract in `context/project/solver/domain/cloud-offload.md` — a
worthwhile follow-up research recommended, excluded to keep this task to the one file its
description scopes it to.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Reordering the existing regeneration clause starves the real build of regenerated modules | H | M | Leave it where it is; add the pin check as a separate, later, `&&`-joined step |
| Batch mode breaks existing single-invocation dry-run cases | M | M | Strictly additive and flag-gated; unflagged path behaviourally unchanged |
| Cold-boot refusal changes behavior for a caller that today gets an `[INFO]` line | L | H | Intended; call out in the summary so it is not read as flakiness |

## Decisions

1. **Fix (1): implement the `--emit-batches` consumer path; do not add `LEAN_NUM_THREADS`.** The
   description names the bounded-module-list shape; the partition is memory-calibrated by the
   repository that owns that knowledge, while `LEAN_NUM_THREADS` caps concurrency without bounding
   per-job memory and adds a second lever for a problem the partition already solves.
2. **Fix (2): refuse on a missing snapshot; do not build the shared bootstrap.** The description
   names refusal as acceptable, it is smaller and safer, and this script has no other reason to pay
   a cold Lean bootstrap. Extraction stays a fast-follow.
3. **Fix (5): do not invert the `;`-join on the existing regeneration clauses.** That join is a
   deliberate, tested decision recorded in the "controls generated glob set disagreement" record's
   Decisions section. The grounded remedy is additive — a second, narrower, `&&`-joined
   `check-pins.sh` after the closure exists — which the consuming repository's own
   `scripts/check-pins.sh` header already names for the remote hop.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |

Every phase edits the same file, so the chain is serial by construction, not by preference.

### Phase 1: Configurable Build Deadline, Expiry Recorded as Failure [COMPLETED]

**Goal**: A remote build outliving its poll deadline fails the run, and the deadline is settable
per invocation.

**Tasks**:
- [x] Add `--build-deadline-seconds N` (existing `"$2"; shift 2` style) with env fallback
      `SOLVER_OFFLOAD_BUILD_DEADLINE_SECONDS`, defaulting to the current 7200; reject a non-numeric
      or non-positive value loudly at parse time rather than defaulting. *(completed)*
- [x] Replace the hardcoded `deadline=$(( $(date +%s) + 7200 ))` with the resolved value. *(completed)*
- [x] Track whether either `break` fired; when neither did, print `[FAIL] build: poll deadline of
      Ns expired -- the remote build was still running` and set `BUILD_REMOTE_FAILED=1`. *(completed)*
- [x] Confirm evidence capture still precedes the `BUILD_REMOTE_FAILED` check, so an expired run
      still brings its log home. *(completed: unchanged -- evidence capture block was already after the poll loop and before the BUILD_REMOTE_FAILED check, untouched by this phase's edit)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: One file, no externally visible signature change, covered by `bash
.claude/scripts/verify-touched.sh agent-system/extensions/solver/scripts/solver-offload-run.sh`,
whose selector resolves this phase's declared set to test-orchestrate-build-dispatch.sh,
test-solver-offload-candidate-check.sh, test-solver-offload-dispose.sh,
test-solver-offload-provider-seam.sh, test-solver-offload-replay-gate.sh and
test-solver-offload-run-dryrun.sh — discharged pre-redeploy by the direct source-store run below,
since `verify-touched.sh` reads the deployed mirror first and would prove nothing about an
un-redeployed source-store edit.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - deadline resolution, parse validation, expiry-as-failure

**Verification**:
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` exits 0
  (it resolves `RUN_SCRIPT` relative to its own directory, so it exercises the source-store copy).
- `bash -n agent-system/extensions/solver/scripts/solver-offload-run.sh` clean; no bare `7200`
  literal left in the poll-loop region.

---

### Phase 2: Refuse Instead of an Unsurvivable Cold Image [COMPLETED]

**Goal**: Provisioning refuses when no fingerprint-matching snapshot exists, instead of `[INFO]`
plus a path whose first `elan` call cannot resolve.

**Tasks**:
- [x] Replace the `else` branch's `[INFO] ... using a cold image` line and its `provider_create`
      fallback with a `[FAIL]` refusal naming the unmatched or undeterminable fingerprint token and
      pointing at `solver-offload-snapshot.sh --create`; set `RUN_FAILED=1; break`. *(completed)*
- [x] Keep `--force-cold` as the one explicit opt-in to the cold path, warning that a cold machine
      has no elan and the build step will fail. *(completed)*
- [x] Comment why the snapshot script's bootstrap is deliberately not duplicated (Decision 2). *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: Same one file and unchanged external signature as Phase 1, covered by `bash
.claude/scripts/verify-touched.sh agent-system/extensions/solver/scripts/solver-offload-run.sh`,
whose selector resolves this phase's declared set to test-orchestrate-build-dispatch.sh,
test-solver-offload-candidate-check.sh, test-solver-offload-dispose.sh,
test-solver-offload-provider-seam.sh, test-solver-offload-replay-gate.sh and
test-solver-offload-run-dryrun.sh — discharged pre-redeploy by the direct source-store run below.

**Scope Hypothesis**: The refusal is confined to the one `else` branch at the snapshot-lookup site
and touches no provider-seam function. Confirm at HEAD by grepping every `provider_create` call
site in this file; if a second cold-path call site exists, widen the phase rather than patching
only the first.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - provision-step refusal and force-cold warning

**Verification**:
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` exits 0,
  with a case asserting the refusal path.
- `bash -n agent-system/extensions/solver/scripts/solver-offload-run.sh` clean.

---

### Phase 3: Pin Gate After the Closure Exists, `&&`-Joined [COMPLETED]

**Goal**: The pin assertion fires on the remote hop and blocks on failure, without disturbing the
existing regeneration clause.

**Tasks**:
- [x] Leave both `check-controls.sh --dry-run` clauses exactly where they are, `;`-joined
      (Decision 3); comment each as regeneration-only. *(completed: byte-unchanged, confirmed by
      the dry-run suite's own literal-clause grep cases)*
- [x] In `BUILD_CMD`, after the real `lake build` call (where `.lake/packages` is materialized), add
      an `&&`-joined, existence-gated pin-check clause so a non-zero pin exit fails the sentinel.
      *(completed: altered to `{ ! [ -f scripts/check-pins.sh ] || bash scripts/check-pins.sh >
      /root/offload-pins.log 2>&1 ; }` rather than the plan's literal `[ -f ... ] && ...` shape --
      the literal shape's own brace group exits non-zero whenever check-pins.sh is simply absent,
      which under `&&`-joining on both sides would abort the whole BUILD_CMD for any repo-agnostic
      consumer lacking the check, contradicting the existence-gated no-op this transport's other
      gates all provide. The `! [ -f ... ] ||` shape is a no-op pass on absence and still blocks on
      a present-and-failing check, which is what "fires and blocks on the remote hop" requires.)*
- [x] Mirror the same existence-gated, `&&`-joined invocation on the local hop, after the `verify`
      step's replay gate, where the developer's own closure is already real. *(completed: native
      `if [ -f ... ]; then ... RUN_FAILED=1; break; fi` control flow rather than a single `&&`-chain
      string, since the local hop is already native bash control flow, not a quoted remote command
      string -- functionally identical existence-gated-and-blocking semantics)*
- [x] Add a `[DRY-RUN] would run:` echo for each, matching the existing idiom, and capture
      `/root/offload-pins.log` beside the controls-regen log in evidence capture. *(completed: the
      remote evidence-capture block now also copies /root/offload-controls-regen.log and
      /root/offload-pins.log into the probe's own evidence directory before it is fetched home,
      since lib/solver-offload-remote-probe.sh itself -- out of this task's own file_scope -- did
      not already capture either)*

**Timing**: 1.25 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: Still one file with no changed external signature, covered by `bash
.claude/scripts/verify-touched.sh agent-system/extensions/solver/scripts/solver-offload-run.sh`,
whose selector resolves this phase's declared set to test-orchestrate-build-dispatch.sh,
test-solver-offload-candidate-check.sh, test-solver-offload-dispose.sh,
test-solver-offload-provider-seam.sh, test-solver-offload-replay-gate.sh and
test-solver-offload-run-dryrun.sh — the replay-gate suite being the one that exercises the local
hop this phase edits — discharged pre-redeploy by the direct source-store runs below.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - two additive pin-gate invocations, dry-run echoes, evidence capture

**Verification**:
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` exits 0.
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` exits 0.
- Diff read-through confirms the pre-existing `;`-joined regen clauses are byte-unchanged.

---

### Phase 4: Optional Batch-List Input and Its Refusal Contract [COMPLETED]

**Goal**: The transport accepts a caller-supplied JSON-Lines batch partition and refuses an
unusable one, holding no repository-specific memory knowledge itself.

**Tasks**:
- [x] Add `--batch-list FILE`; absent means today's single-invocation behavior, unchanged. *(completed)*
- [x] When given, validate: exists, non-empty, every line an object with an integer `batch` and a
      non-empty string array `modules` (via the `jq` both paths already require). Any failure is a
      `[FAIL]` refusal — never a warning, never a silent fallback to the whole-target build.
      *(completed: implemented as a hard `exit 2` usage/environment refusal during CLI parsing,
      before any resource is ever created -- the existing convention this script's own
      `--repo`/`--package`/`--target` presence check and the Phase 1 deadline-value check both
      already use)*
- [x] Header-comment the producer contract (a non-zero `--emit-batches` exit means the file must
      not be used) and that this transport never computes or interprets weight or capacity.
      *(completed, in `usage()`)*
- [x] Ship the validated batch list to the remote alongside the repository bundle. *(completed, in
      the "sync" step via the same `_remote_copy_to` seam the bundle itself uses)*

**Timing**: 1.25 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: One file and one new optional flag with no change to any existing flag's
shape, covered by `bash .claude/scripts/verify-touched.sh
agent-system/extensions/solver/scripts/solver-offload-run.sh`, whose selector resolves this
phase's declared set to test-orchestrate-build-dispatch.sh,
test-solver-offload-candidate-check.sh, test-solver-offload-dispose.sh,
test-solver-offload-provider-seam.sh, test-solver-offload-replay-gate.sh and
test-solver-offload-run-dryrun.sh — discharged pre-redeploy by the direct source-store run below.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - batch-list parsing, validation, refusal, remote transfer

**Verification**:
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` exits 0
  with new cases for: no flag, a well-formed file, a malformed line, and a missing file.
- `bash -n agent-system/extensions/solver/scripts/solver-offload-run.sh` clean.

---

### Phase 5: Per-Batch Build Loop and Deadline Coupling [COMPLETED]

**Goal**: With a batch list present, the remote build issues one bounded `lake build` per batch in
order, and the deadline semantics account for the slower memory-safe run.

**Tasks**:
- [x] When `--batch-list` is present, replace the single `lake build ... ${TARGET}` in `BUILD_CMD`
      with an in-order loop issuing one `lake build -o outputs.jsonl --package ${ROOT_PKG}
      <module...>` per batch, never two batches per invocation, aborting on the first non-zero batch.
      *(completed: altered to `-o outputs-<N>.jsonl` per batch rather than one shared
      `outputs.jsonl` -- each batch's own invocation needs its own output file so a later batch
      cannot overwrite an earlier one's manifest; the per-batch files are merged into one
      outputs.jsonl immediately before the single staging call, see the next task)*
- [x] Keep the regeneration clause before the loop, the Phase 3 pin gate after it, and the staging
      call after the last batch rather than per batch. *(completed)*
- [x] At the deadline-resolution site, document the Phase 1 coupling and warn when batch mode runs
      at the bare 7200 default, which was sized for the faster unbounded run. *(completed, at the
      point BUILD_CMD is finalized, right before the poll-loop block)*
- [x] Extend the dry-run suite with batch-mode cases. *(completed: N-batches-to-N-invocations,
      one-staging-call, outputs-merge, the deadline-coupling warning (both firing and not
      firing), and a module-name injection-safety refusal)*

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: local

**Tier Justification**: The edit stays inside the one script plus its own dry-run suite with no
changed external signature, covered by `bash .claude/scripts/verify-touched.sh
agent-system/extensions/solver/scripts/solver-offload-run.sh
agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh`, whose selector
resolves this phase's declared set to test-orchestrate-build-dispatch.sh,
test-solver-offload-candidate-check.sh, test-solver-offload-dispose.sh,
test-solver-offload-preflight-shape.sh, test-solver-offload-provider-seam.sh,
test-solver-offload-replay-gate.sh and test-solver-offload-run-dryrun.sh — discharged pre-redeploy
by the direct source-store run below.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - per-batch build loop and deadline-coupling warning
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - batch-mode cases

**Verification**:
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` exits 0,
  with a case asserting N batches produce N `lake build` invocations in order and one staging call.
- `bash -n agent-system/extensions/solver/scripts/solver-offload-run.sh` clean.

---

### Phase 6: Redeploy and Close [NOT STARTED]

**Goal**: The deployed mirror matches the source store and this invocation's gate obligation is
satisfied.

**Tasks**:
- [x] Re-read the two source-store files for sibling edits, then run `timeout 540 bash
      .claude/scripts/deploy-headless.sh` (Bash tool `timeout` raised to 600000), which also clears
      the `core` staleness this dispatch's deploy-freshness context reported. *(completed: `git
      log` confirmed no sibling edits since this task's own phase 1 commit; deploy-headless.sh
      ran its own full verify-deploy.sh sweep internally and reported `RESULT=landed_verify_clean`,
      43 checks, 0 failures)*
- [x] Confirm the deployed `.claude/scripts/solver-offload-run.sh` carries all five fixes and was
      never hand-patched; then run the scoped touched-path check below. *(completed: `diff -q`
      against the source-store file reports byte-identical for both the script and the test file;
      `verify-touched.sh --task-dir ... solver-offload-run.sh test-solver-offload-run-dryrun.sh`
      selected 7 suites, 7 passed, 0 failed)*

**Timing**: 0.5 hours

**Depends on**: 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via deploy-headless.sh
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - re-read before redeploy, no edit expected

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/solver/scripts/solver-offload-run.sh agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh`
  passes — this phase's own in-dispatch obligation under `/orchestrate`.
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`, including the deployed-vs-source
  drift gates, which can only be clean once this phase's redeploy has run) is deferred by name to
  the orchestration close's once-per-invocation batch gate stage, not invoked independently here.

## Testing & Validation

- [x] `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` exits 0
      after every phase, with new cases for deadline expiry recorded as failure, cold-boot refusal,
      the `&&`-joined pin gate's blocking behavior, batch-list validation refusals, and the
      N-batches-to-N-invocations loop. *(completed: 65 cases, 0 failed -- deadline expiry via an
      extracted-logic reproduction of the real poll-loop block, since the real block only runs in
      real mode)*
- [x] `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` exits 0.
      *(completed: 26 cases, 0 failed)*
- [x] `bash -n` clean on the edited script after every phase. *(completed)*
- [x] Neither pre-existing `;`-joined `check-controls.sh --dry-run` clause was changed. *(completed,
      confirmed byte-unchanged by the suite's own literal-clause grep cases)*
- [x] Deployed mirror regenerated, never hand-patched. *(completed)*

## Artifacts & Outputs

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` (all five fixes)
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` (new cases)
- Regenerated `.claude/` deploy tree
- `specs/827_offload_run_refuse_and_bound/summaries/01_*-summary.md`

## Rollback/Contingency

Each phase is one file's worth of additive, flag-gated or branch-local change committed on its own
green sub-step, so reverting is a per-phase `git revert` followed by a redeploy. If an intermediate
state must be abandoned before its commit, snapshot first per `context/contracts/recovery.md`'s
rollback rung (including its out-of-scope override flag for the deliberate whole-tree case) and
only then run the destructive command — never a bare precautionary `git-snapshot.sh`.

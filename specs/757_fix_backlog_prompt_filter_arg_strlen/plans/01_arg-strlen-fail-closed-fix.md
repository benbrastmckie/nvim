# Implementation Plan: Task #757

- **Task**: 757 - Fix backlog-prompt-filter.sh passing its proposals document as a command-line argument, which exceeds MAX_ARG_STRLEN and fails the filter closed on any mature backlog
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/757_fix_backlog_prompt_filter_arg_strlen/reports/01_arg-strlen-fail-closed-fix.md
- **Artifacts**: plans/01_arg-strlen-fail-closed-fix.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light
- **Starting commit**: a8a7bf46a

## Overview

Remove the argv ceiling at its two direct-`jq` call sites by passing the proposals document the
way the two `--slurpfile` siblings in the same invocation already do, prove the recurrence
visible with one oversized-document regression case, then redeploy so the fix reaches the tree
task creation actually runs. `backlog-prompt-filter.sh:295` is the live defect;
`audit-task-proposals.sh:502` is the textually identical pattern on a payload that does not
currently scale, fixed in the same pass. The fail-closed
posture is kept exactly as written -- it is what kept this defect noisy rather than silently
admitting duplicates.

### Premise Re-Validation (Carried-Figure Discipline)

- **MAX_ARG_STRLEN / ARG_MAX line**: CONFIRMED UNCHANGED. `getconf PAGE_SIZE` -> `4096`
  (32 * 4096 = 131072); `getconf ARG_MAX` -> `2097152`, sixteen times larger and not binding. The
  `ulimit`-cannot-fix-this conclusion stands.
- **Defect sites**: CONFIRMED UNCHANGED at the cited lines. `backlog-prompt-filter.sh:295` still
  reads `--argjson proposals "$PROPOSALS_DOC"` with its sole reference at line 290; lines 296-297
  still use the `--slurpfile ... <(printf ...)` form the fix copies. `audit-task-proposals.sh:502`
  still reads `--argjson proposals "$PROPOSALS_JSON"` with its sole reference at line 497.
- **Fail-closed / caller-contract line**: a judgment prompt, not a measurement -- answered under
  `## Decisions`, not re-measured.
- **New this round**: `backfill-file-scope.sh:237`'s `--argjson updates` is forwarded to
  `state-write.sh`, not to `jq`, and `state-write.sh` spills any `--argjson` over
  `SPILL_THRESHOLD=100000` bytes to a `--slurpfile` transparently -- already covered at the
  mechanism, which upgrades the report's cost-based deprioritization to a grounded exclusion.

## Decisions

- **Keep the fail-closed caller contract as-is.** Distinguishing "could not run" from "ran and
  found everything prompt-worthy" would change every caller's reading of a non-zero exit, which
  the script header defines as "treat every non-`genuinely-new`, non-`scope-blind` verdict as
  prompt-worthy". Removing the ceiling eliminates the only observed instance of the ambiguity and
  the regression case makes recurrence loud; the residual value is for a future, genuinely
  different internal jq error -- its own task, not a rider on a two-line fix.
- **Exclude `backfill-file-scope.sh`**, on the spill-threshold ground measured above.
- **`--slurpfile` with process substitution, not a temp file**: the file's own convention two
  lines away, no cleanup trap, and the form the research verified live.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Remove the argv ceiling at both direct-jq call sites, with a regression case [COMPLETED]

**Goal**: Both scripts pass their proposals document by file descriptor rather than by value, and
the filter suite asserts exit 0 on a document comfortably above 131072 bytes.

**Tasks**:
- [x] `backlog-prompt-filter.sh`: replace line 295's `--argjson proposals "$PROPOSALS_DOC" \` with
      `--slurpfile proposals_arr <(printf '%s' "$PROPOSALS_DOC") \`, matching lines 296-297.
      *(completed)*
- [x] Same file: replace line 290's `$proposals[] as $entry |` with
      `$proposals_arr[0][] as $entry |`, then `grep -n '\$proposals\b'` and confirm no bare
      reference remains. *(completed: grep confirms only `$proposals_arr[0][]` and
      `--slurpfile proposals_arr` remain, no bare `$proposals` reference)*
- [x] `audit-task-proposals.sh`: the identical swap at line 502
      (`--slurpfile proposals_arr <(printf '%s' "$PROPOSALS_JSON") \`) and line 497
      (`$proposals_arr[0][] as $p |`), same grep confirmation. *(completed)*
- [x] `tests/test-backlog-prompt-filter.sh`: add one case generating an NDJSON proposals document
      exceeding 131072 bytes once `jq -cs`-slurped (a bash loop emitting N padded verdict objects
      into one proposal's `verdicts` array -- size is the only variable that matters, realism is
      not), feed it through the existing `run_filter()` helper against the existing fixture
      corpus, assert exit 0 plus well-formed `counts`. Reuse the suite's `common_test_*`
      conventions; add no new test infrastructure. *(completed: Fixture 13, 400 padded verdicts,
      300934-byte document, confirmed non-vacuous -- exit 2 against a pre-fix copy, exit 0 with
      corroborated=400/prompt=true against the fix)*
- [x] Run the measured suite set from the source store (see **Verification**) and confirm green.
      *(completed: 3 passed, 0 failed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, run once over this phase's whole declared path
set, returns exactly `test-audit-task-proposals.sh`, `test-backlog-prompt-filter.sh`,
`test-slice-series.sh` -- three suites covering both edited scripts and the edited suite file,
with no cross-cutting surface beyond them, so `local` is the cheapest covering tier.

**Scope Hypothesis**: three files, two single-line-pair edits, one new in-suite case; each
`$proposals` reference is believed to be its file's only one (grep-confirmed at plan time). The
implementer re-greps both files at HEAD after editing and reports any additional reference rather
than assuming the count held.

**Files to modify**:
- `agent-system/extensions/core/scripts/backlog-prompt-filter.sh` - lines 290 and 295: `--argjson proposals` -> `--slurpfile proposals_arr` with process substitution; `$proposals[]` -> `$proposals_arr[0][]`
- `agent-system/extensions/core/scripts/audit-task-proposals.sh` - lines 497 and 502: the identical swap
- `agent-system/extensions/core/scripts/tests/test-backlog-prompt-filter.sh` - new oversized-document regression case

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-audit-task-proposals.sh,test-backlog-prompt-filter.sh,test-slice-series.sh` is green. The direct source-store form is deliberate, not a substitute for `verify-touched.sh`: that wrapper runs its resolved suites against the deployed `.claude/scripts/tests/run-all.sh` mirror first, which here still holds the unfixed copies, so it would attest to nothing about this phase's edits.
- The new case is non-vacuous: red (exit 2, `Argument list too long`) against a pre-fix copy of the filter, green (exit 0) against the fixed one.
- No deployed-vs-source parity claim is made in this phase; parity is deferred by name to Phase 2.

---

### Phase 2: Redeploy and close [COMPLETED]

**Goal**: The deployed `.claude/scripts/` tree carries both fixed scripts and the new case, so the
next task creation runs the fixed filter.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree.
      *(completed: RESULT=landed_verify_clean)*
- [x] Confirm the deployed `.claude/scripts/backlog-prompt-filter.sh` now contains the
      `--slurpfile proposals_arr` form (a post-redeploy read, so it is a true read of the intended
      content). *(completed: confirmed in both deployed scripts)*
- [x] Re-run the Phase 1 suite set via
      `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/backlog-prompt-filter.sh agent-system/extensions/core/scripts/audit-task-proposals.sh agent-system/extensions/core/scripts/tests/test-backlog-prompt-filter.sh`,
      now that the deployed mirror it reads is current. *(completed: 3 passed, 0 failed against
      the deployed tree)*
- [x] Record in this phase's verification notes that the complete gate set is deferred to the
      orchestration close rather than independently run here. *(completed: see progress file
      phase-2-progress.json's verification_notes; the complete gate set is deferred to the
      once-per-invocation orchestration close per the dispatch's Batch Gate Deferral directive)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: this phase asserts no file count of its own -- `deploy-headless.sh`
regenerates the whole deployed tree, which is why `__WHOLE_TREE__` is declared below instead of an
enumerated deployed-path list. The implementer does not attempt to enumerate what the deploy
touched.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- `deploy-headless.sh` completes without error and the deployed filter copy carries the
  `--slurpfile proposals_arr` form.
- The scoped touched-path check above (`verify-touched.sh` over this task's three source-store
  paths) is green.
- Under `/orchestrate`, the complete gate set (`verify-deploy.sh`) is explicitly DEFERRED to the
  once-per-invocation orchestration close, not run independently here. Any gate whose scope
  exceeds this task's own edits is judged baseline-relative: the implementer measures that gate's
  state at the starting commit in this plan's header before attributing a finding to this work.
  This plan measures no gate baseline at plan time (light tier).

## Testing & Validation

- [ ] `test-backlog-prompt-filter.sh` passes, including the new oversized-document case.
- [ ] `test-audit-task-proposals.sh` passes after the sibling swap.
- [ ] `test-slice-series.sh` passes (third suite the selector mapped onto this path set).
- [ ] The new case is confirmed non-vacuous: red against a pre-fix copy, green against the fix.
- [ ] Small-document behaviour unchanged -- the suite's pre-existing narrow-match, diluted-match,
      directory-prefix, and catch-all cases still pass.
- [ ] `deploy-headless.sh` completes and the deployed copy matches the source store.

## Artifacts & Outputs

The three files named in Phase 1's **Files to modify**, the regenerated deployed `.claude/` tree,
and `specs/757_fix_backlog_prompt_filter_arg_strlen/summaries/01_arg-strlen-fail-closed-fix-summary.md`.

## Rollback/Contingency

Each phase's edits are small and independently revertable by `git revert` of their own commits.
If a rollback of uncommitted work is genuinely needed, follow `context/contracts/recovery.md`'s
rollback rung for the snapshot-then-rollback invocation shape (including its out-of-scope
override flag) -- never a bare reverting snapshot as a precaution.

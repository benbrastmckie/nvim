# Implementation Plan: Task #834

- **Task**: 834 - Make a failed module non-fatal to an offload run, so the run stages what built and names what did not
- **Status**: [COMPLETED]
- **Effort**: 2.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/834_offload_failed_module_non_fatal_stage_what_built/reports/01_keep-going-batch-chain.md
- **Artifacts**: plans/01_keep-going-batch-chain.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Replace the remote build command's all-or-nothing `&&`-chain with a keep-going chain, so one
module's failure no longer short-circuits `lake cache stage` and no longer makes the local step
loop `break` before the staged artifacts are fetched home. The run still ends failed when any
module failed -- what changes is what it RETURNS, not whether it passes.

### Research integration and premise re-validation

The research confirmed the dispatch's mechanism claim and added one necessary scope item: the
outer `STEPS`-loop break at `solver-offload-run.sh:791-792` exits the step loop before
`stage`/`return`/`unstage`/`verify` run, so repairing only the remote `&&`-chain ships no
observable improvement. Both sites change together in Phase 1.

All three flagged description lines were re-read live at plan time and are **unchanged and
accurate**: `:649` appends each batch segment ending in `&& `; `:660` ends the batch branch
`${MERGE_OUTPUTS_SEGMENT}{ ! [ -f scripts/check-pins.sh ] || ... ; } && elan run ... lake cache
stage ...` with `LAKE_ARTIFACT_CACHE`/`LAKE_RESTORE_ARTIFACTS` `export`-ed at its head (both
must-preserve constraints confirmed verbatim); `:791-792` is `if [ "$BUILD_REMOTE_FAILED" -eq 1
]; then RUN_FAILED=1; break; fi`, with `STEPS` at `:380`. The measured-run figures (run
`t39-controlsgen-1797132358`, 28 modules, batch 9 of 35, $0.8862) are historical observations of
a completed rental, not re-derivable from the tree; they are carried as stated and nothing here
depends on their values.

Adopted without re-derivation: `guard_check_staging_dir` imposes no completeness requirement, so
a partial `outputs.jsonl` passes the same guard; `verify`'s existing per-module diagnostics
already satisfy the acceptance test's "names the other built modules Replayed" language once
execution reaches it; dry-run never executes `BUILD_CMD`, so new tests are string-shape
assertions.

**The research's open question is settled by design, not experiment.** Whether `lake build -o
outputs-N.jsonl` writes that file on a partway failure is made moot: the merge loop
existence-and-nonempty-tests each per-batch file, skips a missing or empty one, and takes the
single kept manifest header from the first batch that produced a non-empty file (never hardcoded
to batch 1, which may itself be the failing batch). Both possible Lake behaviours are then
handled identically. The catastrophic case keeps its current behaviour: if every batch fails the
merged `outputs.jsonl` is empty, `lake cache stage` fails, the sentinel is non-zero and the
existing break fires unchanged. Ordinary planning judgment, recorded for checkability -- not a
research question and not a user decision.

## Goals & Non-Goals

**Goals**: a module failure no longer prevents `lake cache stage`; the run continues through
`stage`/`return`/`unstage`/`verify` so whatever built comes home; the run still exits failed,
naming failed modules by batch, preserved as run-record evidence; the pin gate keeps gating,
distinctly from a module build failure.

**Non-Goals**: the three sibling defects the dispatch excludes (cold-path elan bootstrap,
`solver-offload-snapshot.sh --create` reaping its product, the remote `--dry-run` `;`-join); task
812, with no edge added either way; any change to `verify`'s reporting logic; a `__WHOLE_TREE__`
redeploy -- both phases verify by running source-store test files directly (each resolves its
script-under-test relative to its own location), the deployed `.claude/**` mirror is gitignored
here, and making the repair live in the renting repository is that repository's own loader pass.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Keep-going batch chain, defensive merge, and local partial-failure control flow [COMPLETED]

**Goal**: Both fix sites, landed together, with dry-run string-shape coverage.

**Why one phase, not two**: the remote fix alone would make `BUILD_CMD` exit `0` on a module
failure, leaving `BUILD_REMOTE_FAILED=0`, so the run would continue and report SUCCESS while
modules had failed -- worse than the present defect. The two sites are not independently
committable.

**Tasks**:
- [x] Re-read the cited regions at HEAD by `grep -n` before editing (see Scope Hypothesis). *(completed: lines shifted slightly from the hypothesis -- 631/659/660/791 actual vs. 649/659/660/791-792 hypothesized -- confirmed by content, not line number alone)*
- [x] Change `BATCH_BUILD_SEGMENT` from its `&& `-terminated append to a keep-going form: each
      batch runs its `elan run ... lake build -o outputs-${BATCH_COUNT}.jsonl --package
      ${ROOT_PKG} ${_batch_modules_joined}`, and on non-zero appends a marker line naming the
      batch number and its module list to a failed-modules file on the remote, then proceeds to
      the next batch unconditionally (`;`-joined, never `&&`). *(completed)*
- [x] Embed module names into the marker directly from `_batch_modules_joined` (already available
      at segment-construction time); never re-derive them from the combined remote build log. *(completed)*
- [x] Truncate the failed-modules file (`: > ...`) at the head of the batch branch's `BUILD_CMD`,
      inside the same exported-environment prologue. *(completed)*
- [x] Rewrite `MERGE_OUTPUTS_SEGMENT` defensively per the design decision above. *(completed)*
- [x] Leave `lake cache stage outputs.jsonl ${REMOTE_STAGING_DIR}` reached after the merge, still
      inside the exported `LAKE_ARTIFACT_CACHE`/`LAKE_RESTORE_ARTIFACTS` environment and still
      `&&`-joined behind the existence-gated pin check with its existing semantics. *(completed)*
- [x] Leave the non-batch (`else`) `BUILD_CMD` branch and its `&&`-chain entirely unchanged. *(completed: verified byte-identical to the starting commit)*
- [x] Locally, after the sentinel poll and the existing unconditional evidence capture: read the
      remote failed-modules file (best effort, skipped under `DRY_RUN`) and, when non-empty, set a
      NEW variable (e.g. `BUILD_PARTIAL_FAILED=1`) distinct from `BUILD_REMOTE_FAILED`. *(completed)*
- [x] Copy that file into the evidence directory beside `controls-regen.log` and `pins.log` so
      `runstate_preserve_evidence` carries it home on the existing fetch. *(completed)*
- [x] At `:791-792`: leave the `BUILD_REMOTE_FAILED` break branch unchanged. Add a separate
      `BUILD_PARTIAL_FAILED` branch that sets `RUN_FAILED=1`, prints a `[FAIL] build:` line naming
      the failed modules by batch, and does NOT `break` -- falling through to `runstate_mark` and
      on into `stage`/`return`/`unstage`/`verify`. *(completed: verified the BUILD_REMOTE_FAILED branch byte-identical to the starting commit)*
- [x] Add dry-run cases to `test-solver-offload-run-dryrun.sh` in the cases 18-19 string-shape
      convention: no bare `&&` joining two batch build segments; exactly one `lake cache stage`
      substring regardless of batch count; a per-batch failure-marker construct once per batch
      segment; the merge segment's per-file existence guard present; the pin gate still
      `&&`-joined ahead of staging; the non-batch branch's `BUILD_CMD` shape unchanged. *(completed: cases 19f-19l added)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: edit regions are hypothesised at `solver-offload-run.sh:649` (batch segment
append), `:659` (`MERGE_OUTPUTS_SEGMENT`), `:660` (batch-branch `BUILD_CMD`), `:791-792` (the
build-step break), with `STEPS` at `:380`, and the comparable dry-run cases at
`test-solver-offload-run-dryrun.sh:930-1021`. Read live at plan time, but concurrent work may
move them: confirm each by `grep -n` at HEAD; never edit by line number alone.

**Tier Justification**: `suite_selection_select`, run once over this phase's whole declared path
set, returns eight real suite basenames and no sentinel -- `test-solver-offload-run-dryrun.sh`,
`test-solver-offload-replay-gate.sh`, `test-solver-offload-preflight-shape.sh`,
`test-solver-offload-provider-seam.sh`, `test-solver-offload-census.sh`,
`test-solver-offload-dispose.sh`, `test-solver-offload-candidate-check.sh` and
`test-orchestrate-build-dispatch.sh` -- and the edit is confined to one script with no
externally visible signature change, so the covering check is a direct source-store run of those
eight test files (seven under `agent-system/extensions/solver/scripts/tests/`, the eighth under
`agent-system/extensions/core/scripts/tests/`), invoked from the source store because each
resolves its script-under-test relative to its own location and a deployed-mirror pass would
prove nothing about this not-yet-redeployed edit.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - keep-going batch segment,
  defensive merge segment, failed-modules marker capture, new non-breaking partial-failure branch
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - new
  string-shape cases in the cases 18-19 convention

**Verification**:
- All eight test files named in the Tier Justification pass, run directly from their own source
  stores, with the new dry-run cases included.
- `bash -n agent-system/extensions/solver/scripts/solver-offload-run.sh` clean, and `shellcheck`
  on it reports **no new finding relative to its state at this phase's starting commit** -- a
  count-shape criterion, because this file is not asserted green at HEAD.
- A read-through confirms the non-batch `BUILD_CMD` branch and the `BUILD_REMOTE_FAILED` break
  branch are byte-identical to their starting state.

---

### Phase 2: Update the batch-mode documentation and its registration descriptions [COMPLETED]

**Goal**: `cloud-offload.md` describes the post-repair batch behaviour, its registration
descriptions are reviewed against the new content, and the derived `line_count` is regenerated.

**Tasks**:
- [x] Update `cloud-offload.md`'s batch-mode description to state the keep-going chain, the
      unconditional staging call, the failed-modules evidence file, and that the run still exits
      failed while returning what built. *(completed)*
- [x] Read the `README.md` table row for `context/project/solver/domain/cloud-offload.md` AND the
      `index-entries.json` `summary` for the same path against the new content. Reach and record an
      explicit conclusion for EACH: either the text already names the batch-mode subject
      accurately post-repair, or it does not and is amended. Do not record "no registration change
      required" without having read both. *(completed: both read and amended -- the batch-mode
      parenthetical named only the module partition and its run-scoped attribution, with no
      mention of keep-going/partial-failure behavior; both the README.md table row and the
      index-entries.json summary were amended identically to add it; the Review conclusion
      column in README.md records the conclusion)*
- [x] Regenerate the coupled derived `line_count`, narrowed so no sibling's drift is swept in:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only
      agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
      *(completed via the deployed `.claude/scripts/` copy instead of the source-store path
      named above -- the script itself refuses to run directly from the source store, naming
      the deploy-then-run-deployed-copy procedure in its own error message; `--check` confirms
      no drift: 1055/1055)*
- [x] Record this dispatch's issue-log entries, or attest explicitly that there are none.
      *(completed: one issue recorded -- the Phase 2 touched-path check surfaced an unrelated,
      pre-existing core-extension manifest/disk gap caused by another task's uncommitted work,
      already named in this dispatch's own Dirty Tree Warning; the solver extension itself is
      clean, 0 missing/0 absent)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: `cloud-offload.md` is hypothesised at 1042 lines with its
`index-entries.json` `line_count` currently matching at 1042, batch-mode text near lines 158-180,
and exactly one `README.md` table row for this path. Confirm by `wc -l`, `grep -n`, and the
`--check` form of the line-count script at HEAD. `README.md` is a contingency target -- declared
below because the review may conclude it needs amending, and may equally conclude it does not.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - batch-mode
  behaviour description
- `agent-system/extensions/solver/index-entries.json` - the coupled derived `line_count` for the
  edited note, regenerated in this same phase; and its `summary` registration description, if the
  review concludes it needs amending
- `agent-system/extensions/solver/README.md` - the note's table-row registration description, if
  the review concludes it needs amending

**Verification**:
- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh` (the `--check`
  default) reports no drift for the edited note.
- Both registration-description conclusions stated in this phase's commit message or summary,
  naming which of the two (if either) was amended.
- Scoped touched-path check for this phase's own edits: `bash
  agent-system/extensions/core/scripts/verify-touched.sh
  agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md
  agent-system/extensions/solver/index-entries.json agent-system/extensions/solver/README.md`
- The complete gate set is **deferred to the orchestration close** (`/orchestrate`'s
  once-per-invocation batch gate stage), not invoked independently by this phase. Under a
  standalone, non-orchestrated run with no such close, run `bash .claude/scripts/verify-deploy.sh`
  directly instead.

## Testing & Validation

- [x] The eight test files named in Phase 1's Tier Justification pass from their source stores,
      with the new dry-run cases. *(completed: 571 total cases, 0 failed)*
- [x] `bash -n` clean; no new `shellcheck` finding against Phase 1's starting commit. *(completed: both files checked against baseline commit abeb429c1b2fff32501d06e9bd0b64c9c0bf237b -- 0 findings before and after)*
- [x] `generate-context-line-counts.sh --check` reports no drift. *(completed: CHECK PASSED, 617/617 exact)*
- [x] Both registration descriptions reviewed, with a stated conclusion each. *(completed: both amended)*
- [ ] Acceptance test, **deferred and not dischargeable here**: a whole-suite rented run returns
      the artifacts of every control that builds and names every control that does not. The
      owner's Obligation makes this checkable only by a real rental in the renting repository,
      which this task does not perform and must not report as satisfied. This task owes the code
      path; the rental confirms it.

## Rollback/Contingency

Both phases touch four source-store files with no schema or interface change and no redeploy, so
`git revert` of the phase commits restores prior behaviour exactly. Take a defensive checkpoint
before Phase 1's edits with `bash .claude/scripts/git-snapshot.sh 834 --no-revert`. If Phase 1's
local control-flow change proves unsafe in review, the remote-side change must be reverted with
it rather than left in place -- see that phase's "Why one phase, not two".

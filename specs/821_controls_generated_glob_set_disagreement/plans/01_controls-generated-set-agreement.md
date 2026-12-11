# Implementation Plan: Task #821

- **Task**: 821 - Controls generated glob set disagreement
- **Status**: [IMPLEMENTING]
- **Effort**: 3.25 hours
- **Dependencies**: None
- **Research Inputs**: specs/821_controls_generated_glob_set_disagreement/reports/01_controls-generated-glob-disagreement.md
- **Artifacts**: plans/01_controls-generated-set-agreement.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`ControlsGenerated` is a Lake `lean_lib` whose `globs` resolve from the filesystem under a
directory the consuming repository's `.gitignore` ignores outright, while `solver-offload-run.sh`
ships the committed tip as a `git bundle` — so the remote clone resolves a near-empty module set
under the same target name the local side resolves a full one under. This plan composes an
existence-gated regeneration step into the transport at both of its comparison points (the remote
build command and the local replay gate), so both sides build from the committed seeds rather
than from whatever is on disk. Done when the transport regenerates symmetrically, the clause is a
proven no-op for a repo lacking the generator, dry-run tests assert both shapes, and the
converged source store is redeployed.

### Research Integration

- The description's named command (`scripts/gen-controls.sh`) is mechanically wrong and is **not**
  adopted: bare `gen-controls.sh` writes tracked `Controls/<Name>.lean` fragments, not the
  `Controls/Generated/` set. The correct command is `scripts/check-controls.sh --dry-run`, whose
  per-row `write()` loop generates from tracked `controls.tsv`, `Model.lean`, and
  `Controls/seeds/*`; `--dry-run` runs that identical loop, then only issues `lake build
  --no-build` per module, never duplicating the remote solve.
- The transport is repo-agnostic (`--repo`/`--package`/`--target` caller-supplied), so the clause
  is existence-gated on `scripts/check-controls.sh`, reusing the `sync` step's `command -v jq`
  idiom. No new CLI flag, no consuming-repo change.
- Research measured a second disagreement source the description does not name: the local
  `verify` replay gate compares against whatever is already on disk. Phase 2 closes it.

## Goals & Non-Goals

**Goals**: gated remote regeneration from committed seeds before build, no-op elsewhere; the same
step locally before the replay gate; a generator failure never blocks the build and lands in a
named log; dry-run coverage of both shapes.

**Non-Goals**: any consuming-repo change (read-only here); documenting the pattern in
`.../solver/domain/cloud-offload.md` — that file sits in a concurrent sibling's declared
`file_scope` this cycle and already carries an uncommitted source-store edit this dispatch must
never stage, and research frames the doc addition as post-landing (follow-up recorded in Phase 3,
not dropped); scoping the generator to only the rows `${TARGET}` needs (unscoped form lands
first); one machine serving several targets (tracked separately).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `--dry-run` issues one `lake build --no-build` per control row, adding remote wall-clock | M | M | Metadata-only, no job execution; the transport already pays this pattern for its own replay gate. Narrowing is a named follow-up. |
| `python3` absent on the remote image | H | L | Phase 1 adds an idempotent existence+install check mirroring the `jq` precedent. |
| The `;`-terminated composition swallows a real generator failure | M | M | Output redirects to a named log, so a later run can surface it without gating the build. |
| A sibling edits the shared tree mid-phase | M | M | Re-read before editing; stage only this task's hunks by explicit file list; never `git-snapshot.sh` in reverting mode. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: Existence-Gated Regeneration at Both Comparison Points [COMPLETED]

**Goal**: Both the remote `build` step and the local `verify` replay gate regenerate the
filesystem-resolved module set from committed seeds before they compare, so both sides resolve
the same set under `${TARGET}`.

**Tasks**:
- [x] Re-read the `build` and `verify` steps immediately before editing (siblings share this tree). *(completed)*
- [x] Compose into `BUILD_CMD`, after `cd ${REMOTE_REPO_DIR}` and before the `elan run ... lake
      build` call: `{ [ -f scripts/check-controls.sh ] && bash scripts/check-controls.sh
      --dry-run > /root/offload-controls-regen.log 2>&1 ; } ;` — `;`-terminated, never `&&`, so a
      non-zero generator exit never blocks the build. *(completed)*
- [x] Add an idempotent python3 existence+install check to the remote bootstrap, mirroring the
      `sync` step's `command -v jq ... || (... apt-get install ...)` precedent. *(completed)*
- [x] Insert the same gated step locally against `$REPO`, immediately before the
      `toolchain_lake_cached "$REPO" build --no-build ...` call and INSIDE the existing `flock`
      subshell, with its log under `${SCRATCH_ROOT}`. *(completed)*
- [x] Print the composed remote command under the `build` step's `DRY_RUN` branch and add a
      `[DRY-RUN] would run: ...` line to the `verify` branch — Phase 2's assertable surfaces,
      neither of which exists today. *(completed)*
- [x] Extend both comment blocks: why the clause is gated and `;`-terminated, and that a stale
      local generated directory is a second, transport-independent disagreement source. *(completed)*

**Timing**: 1.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh` covers this phase's single-file edit, run directly against the source store because the edit is not yet redeployed.

**Scope Hypothesis**: three edit sites in one file — the `build` step's `BUILD_CMD` composition,
the `sync` step's bootstrap, and the `verify` step's `flock` subshell — with no fourth site.
Confirm at HEAD by grepping `BUILD_CMD=`, `command -v jq`, and `flock -w 300 9`; reconcile first
if any returns more than one hit.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - gated regeneration clause in
  the remote build command, a python3 bootstrap check, the symmetric local clause inside the
  replay gate's lock, dry-run echo and announcement, comments.

**Verification**:
- `bash -n agent-system/extensions/solver/scripts/solver-offload-run.sh` parses clean.
- The `run-all.sh --only` suite list above is green against the source store (the deployed mirror
  is stale until Phase 3).
- Diff read confirms the local step sits inside the lock subshell.
- Deployed-vs-source drift is NOT asserted clean here; deferred by name to Phase 3.

---

### Phase 2: Dry-Run Test Coverage for Both Clauses [COMPLETED]

**Goal**: Both clauses are asserted mechanically — a proven no-op when the generator is absent, a
non-build-blocking invocation when present.

**Tasks**:
- [x] Re-read `test-solver-offload-run-dryrun.sh` immediately before editing. *(completed)*
- [x] Case: synthetic remote tree WITHOUT `scripts/check-controls.sh` — the composed `BUILD_CMD`
      still runs its `lake build` and the clause contributes nothing. *(completed: case 12b, via
      a literal clause extraction + marker command standing in for the real lake build)*
- [x] Case: stub `scripts/check-controls.sh` present — the clause appears in the composed
      command, is `;`-terminated not `&&`-chained, and redirects to the named log. *(completed:
      case 12 structural + case 13 functional)*
- [x] Case: the stub exiting non-zero does not fail the surrounding dry-run step. *(completed:
      case 14)*
- [x] Case: the `verify` dry-run branch announces the local regeneration step. *(completed: case
      15b; case 15a additionally covers the build step's own composed-command announcement)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh` covers this phase's two-file edit set, run directly against the source store because the edits are not yet redeployed.

**Scope Hypothesis**: four new cases land in the one existing dry-run suite, with no new test file
and no fixture addition. Confirm at HEAD by reading that suite's case-registration idiom; if it
requires `agent-system/extensions/solver/scripts/tests/fixtures/check-controls-stub.sh`, create
and declare it in this phase rather than deferring.

**Files to modify**:
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - four cases.
- `agent-system/extensions/solver/scripts/tests/fixtures/check-controls-stub.sh` - contingency
  only, if the suite's idiom requires a file-backed stub rather than an inline heredoc.
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - only if a case exposes a shape
  defect in either clause.

**Verification**:
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` passes
  directly, with the four new cases visible in its output.
- The `run-all.sh --only` suite list above is green against the source store.
- Deployed-vs-source drift stays deferred by name to Phase 3.


---

### Phase 3: Redeploy the Converged Tree and Close [COMPLETED]

**Goal**: The deployed `.claude/**` mirror matches the converged source store, every
deployed-vs-source drift check this task's edits moved is clean, and the task closes.

**Tasks**:
- [x] Re-read tree state; confirm no foreign uncommitted modification outside this task's own
      `file_scope` (the dispatch records one pre-existing dirty source-store path never to stage). *(completed: dirty-tree-warning path was already clean/committed by the time this phase ran; remaining dirty paths are unrelated sibling activity, never staged)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. *(completed: landed_verify_clean, 43 checks, 0 failures)*
- [x] Re-run the dry-run suite against the now-current deployed mirror to confirm both clauses
      carried across. *(completed: 35 passed, 0 failed, directly against .claude/scripts/tests/test-solver-offload-run-dryrun.sh)*
- [x] Record the Non-Goals follow-up (a `cloud-offload.md` subsection documenting the
      existence-gated regeneration pattern) so it is not lost. *(completed: issue-record.sh entry iss_1797031263781_az6xmW)*

**Timing**: 30 minutes

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`.
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - only if the redeploy surfaces a
  drift the source store must absorb.

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/solver/scripts/solver-offload-run.sh agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh`
  is green against the now-current deployed mirror — this phase's own in-dispatch obligation.
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`) is explicitly DEFERRED to the
  orchestration close under `/orchestrate`, not invoked independently here. On a standalone,
  non-orchestrated run with no orchestration close to defer to, the complete set runs directly in
  this phase instead.
- The deployed-vs-source drift gate deferred by name from Phases 1-2 is discharged here, after
  `deploy-headless.sh` has run.

## Testing & Validation

- [ ] `bash -n` parses `solver-offload-run.sh` clean after every edit.
- [ ] The per-phase `run-all.sh --only` suite list is green — source store pre-redeploy, deployed
      mirror post-redeploy — with the four new dry-run cases visible.
- [ ] The clause is a confirmed no-op for a synthetic tree lacking `scripts/check-controls.sh`,
      and a non-zero generator exit does not fail the surrounding build step.

## Artifacts & Outputs

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` (modified)
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` (modified)
- Regenerated deployed `.claude/**` mirror
- `specs/821_controls_generated_glob_set_disagreement/summaries/01_controls-generated-set-agreement-summary.md`

## Rollback/Contingency

Each phase is a self-contained, independently revertible edit to one or two files, committed per
green sub-step, so the cheapest rollback is `git revert` of the offending phase commit. The fix
is additive and existence-gated throughout: reverting Phase 1 restores the prior behavior
exactly, with no migration and no state to unwind. If an intentional rollback of uncommitted work
becomes necessary, follow `context/contracts/recovery.md`'s rollback rung for the exact
snapshot-then-rollback invocation shape (including its out-of-scope override flag) before running
any destructive git command — never a bare precautionary snapshot.

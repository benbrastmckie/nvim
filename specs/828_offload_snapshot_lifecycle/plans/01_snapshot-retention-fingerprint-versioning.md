# Implementation Plan: Task #828

- **Task**: 828 - Offload snapshot lifecycle
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: 825 (serialization)
- **Research Inputs**: specs/828_offload_snapshot_lifecycle/reports/01_snapshot-lifecycle-fingerprint-versioning.md
- **Artifacts**: plans/01_snapshot-retention-fingerprint-versioning.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Two separable fixes sharing one script and one shared library. (1) Exclude `type == "snapshot"`
targets from `dispose_owned_by_label`'s destroy set so `solver-offload-snapshot.sh --create`
stops deleting its own product and `solver-offload-reap.sh`'s never-destroys-snapshots promise
becomes mechanically true rather than incidentally true. (2) Stamp the fingerprint recipe
version into the token, and attach the mismatch diagnostic where the reuse decision actually
lives (`--find`/`--create`), not only in the dormant `fingerprint_matches`.

Two targets research rejected, and this plan follows it: `id_known=1` bookkeeping alone only
reclassifies the image from leak to anticipated while `provider_destroy` still runs, so it lands
in the same phase as the real mechanism; and `fingerprint_matches` has no live caller outside
its own test, so a stamp confined to it never reaches user-visible output.
`lib/solver-offload-provider-hetzner.sh` (task 829) and `solver-offload-run.sh` (task 827) stay
untouched as concurrent sibling territory; the type token the adapter already emits suffices.

**Premise re-validation** (confirmed unchanged on every checkable claim): `provider_destroy
"$id" "$rtype"` is reached from every classification branch at
`lib/solver-offload-dispose-lib.sh:182` with no classification-keyed skip, and the header's
"destroyed regardless of classification" wording sits at lines 40-60; `fingerprint_stamp` emits
a bare `fp:${fp}` at `lib/solver-offload-fingerprint-lib.sh:216-222` with no `RECIPE_VERSION`
constant in the file; all four `file_scope` targets and both suites exist at the source-store
paths below. Snapshot id `467944360` and the hand-applied `hcloud` remedy were NOT re-verified
against a live account (no rental performed) and are not load-bearing — the fix derives from the
code path, not that incident's ids. No `roadmap_path` was provided for this dispatch.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Snapshot Dispose-Exclusion and Run-Resource Bookkeeping [COMPLETED]

**Goal**: Snapshots are never destroyed by the label-query-driven disposal path, and the
snapshot's own id is recorded on the run record.

**Tasks**:
- [x] In `dispose_owned_by_label`, short-circuit any target of resolved type `snapshot` BEFORE
      `provider_destroy`, reporting `[RETAINED] snapshot <id> (run <run_id>)`; keep the existing
      classification so an operator still sees whether the image was anticipated. *(completed)*
- [x] Mirror the exclusion in the dry-run branch — a retained snapshot must not print as
      "would destroy". *(completed)*
- [x] Extend the lib header to state the exclusion and name `provider_snapshot_delete` as the
      deliberate single-id deletion path it does not touch. *(completed)*
- [x] In `solver-offload-snapshot.sh --create`, add the snapshot's intent/`id_known` pair
      mirroring the existing server bookkeeping (intent before `provider_snapshot_create`,
      `id_known=1` after). *(completed)*
- [x] In `solver-offload-reap.sh`, true up the "reap NEVER destroys these" comments to name the
      lib-side exclusion as the mechanism rather than asserting a bare promise. *(completed)*
- [x] Add dispose-suite cases: a labeled snapshot never appears in the stub `provider_destroy`
      log under any classification, and `[RETAINED]` appears on stdout. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set returns `test-solver-offload-dispose.sh`, `test-solver-offload-provider-seam.sh`,
`test-solver-offload-run-dryrun.sh`, `test-solver-offload-runstate.sh` — covering the disposal
authority, its provider seam, the dry-run reporting path, and the run-record writes.

**Scope Hypothesis**: the four edit targets and the research-carried line references
(`dispose-lib.sh:182` destroy call, `:143-195` classification loop, `snapshot.sh:156,163` server
bookkeeping, `reap.sh:129` dispose call and `:240-276` promise comments) are hypotheses, not
plan-time measurements. Confirm each by reading the file at HEAD immediately before editing;
siblings are concurrent in this tree.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-dispose-lib.sh` - type-scoped
  destroy exclusion, `[RETAINED]` reporting, dry-run parity, header documentation
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` - snapshot
  intent/`id_known` bookkeeping in `--create`
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh` - comment truing naming the
  lib-side exclusion
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` - retained-type
  cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-dispose.sh,test-solver-offload-provider-seam.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh`
  passes. This source-store invocation is the true read of the edit: each suite resolves its lib
  via its own `SCRIPT_DIR/../lib`, landing in the source store, whereas `verify-touched.sh`
  would run the stale deployed `.claude/scripts/` mirror.
- `bash -n` clean on all three edited shell files.
- The deployed-vs-source drift gate is NOT asserted clean here; it is deferred by name to
  Phase 3, which declares `__WHOLE_TREE__` and redeploys.

---

### Phase 2: Fingerprint Recipe Versioning and Reuse Diagnostic [COMPLETED]

**Goal**: The fingerprint token carries its own recipe version, legacy bare tokens parse as
`unversioned` rather than erroring, and a lookup miss distinguishes "recipe version changed"
from "repository moved" at the place the reuse decision is actually made.

**Tasks**:
- [x] Add a `FINGERPRINT_RECIPE_VERSION` constant near the top of the lib, with a header note
      that it is bumped whenever `fingerprint_compute`'s input set changes shape. *(completed)*
- [x] Change `fingerprint_stamp` to emit `fp:v<VERSION>:<hex>`. *(completed)*
- [x] Add a parse helper splitting a stamped token into (version, hex), returning
      `unversioned` for a legacy bare `fp:<hex>` shape — never a parse error. *(completed)*
- [x] Update `fingerprint_matches` to compare via that helper, so a version mismatch and a hash
      mismatch are distinguishable to the caller, both still returning non-zero. *(completed)*
- [x] In `solver-offload-snapshot.sh --find`/`--create`: when the exact-token lookup finds
      nothing, do a second lookup for the newest `fp:`-stamped snapshot regardless of version or
      hash, and print exactly one diagnostic line — recipe-version change (`vX -> vY`, rebuild
      expected) or same-recipe hash change (repository moved). Print nothing when no
      `fp:`-stamped snapshot exists at all, so a genuine first run stays quiet. *(completed)*
- [x] Keep that diagnostic strictly non-deciding: it never changes which snapshot is reused, nor
      the exit status. *(completed)*
- [x] Add fingerprint-suite cases: current-version match, same-version hash mismatch, version
      mismatch, legacy bare token. *(completed)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set returns `test-solver-offload-dispose.sh`, `test-solver-offload-fingerprint.sh`,
`test-solver-offload-provider-seam.sh`, `test-solver-offload-run-dryrun.sh` — covering the
fingerprint lib, the snapshot script's disposal and provider-lookup surfaces, and the dry-run
path that embeds a stamped token.

**Scope Hypothesis**: that `fingerprint_stamp` (`:216-222`) and `fingerprint_matches`
(`:198-214`) are the only two functions touching the token's text, and that the `--find` reuse
decision lives at `solver-offload-snapshot.sh:94-104` routing through
`provider_snapshot_find`'s substring match, are research-pass hypotheses. Confirm both at HEAD
(`grep -n 'fp:'` over the lib); Phase 1 also edits `solver-offload-snapshot.sh`, so re-read it
after Phase 1 lands.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-fingerprint-lib.sh` - version
  constant, versioned stamp, legacy-tolerant parse helper, comparison update
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` - second-lookup
  diagnostic in `--find`/`--create`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-fingerprint.sh` -
  versioned/legacy/mismatch fixtures

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-dispose.sh,test-solver-offload-fingerprint.sh,test-solver-offload-provider-seam.sh,test-solver-offload-run-dryrun.sh`
  passes (source-store invocation, same true-read reasoning as Phase 1).
- A legacy bare `fp:<hex>` input yields version `unversioned` and exit status 1, with no stderr
  diagnostic about a malformed token.
- A `--find` exercise against stubbed `provider_snapshot_find`/`provider_snapshot_list_all` shows
  all three outcomes: version-change line, hash-change line, silence on an empty set.
- `bash -n` clean. Drift gate deferred by name to Phase 3.

---

### Phase 3: Domain-Doc Truing, Redeploy, and Final Verification [COMPLETED]

**Goal**: The domain doc's snapshot-teardown claims match the new mechanism, the deployed tree
is regenerated, and the task's full gate obligation is discharged or explicitly deferred.

**Tasks**:
- [x] Update `cloud-offload.md`'s "Snapshot reporting, not snapshot reaping" passage — it
      currently asserts a promise the code did not keep — to state the lib-side type exclusion
      as the mechanism, and extend the "Disposal" passage to name the exclusion alongside the
      union/unconditional-query invariants it already documents. *(completed)*
- [x] Record the token's new `fp:v<N>:<hex>` shape and the `unversioned` legacy reading in the
      doc's fingerprint passage. *(completed)*
- [x] Review both of this note's registration descriptions against the rewritten content and
      reach a stated conclusion on each (update, or record "no change required" with its
      reason): the `README.md` reference row, and the `index-entries.json` `summary` for
      `project/solver/domain/cloud-offload.md`. *(completed)*
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout`
      raised to 600000) — the deployed tree is already reported stale for `core`. *(completed)*
- [x] Re-run the union of Phases 1-2's suites against the now-current deployed tree to confirm
      the redeploy carried the edits. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Scope Hypothesis**: that `cloud-offload.md:173-180` (reaping) and `:181-195` (disposal) are
the only two passages asserting snapshot-teardown behavior is a plan-time read, not an
exhaustive audit. Re-grep `snapshot` over the doc at HEAD and true up every claim the fix makes
newly true or newly false.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - reaping,
  disposal, and fingerprint passages
- `agent-system/extensions/solver/README.md` - registration-description review target
  (reference row for `cloud-offload.md`)
- `agent-system/extensions/solver/index-entries.json` - registration-description review target
  (`summary` for `project/solver/domain/cloud-offload.md`)
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this task's touched path set passes after the
  redeploy, including the deployed-vs-source drift gate Phases 1-2 deferred here by name.
- Under `/orchestrate` the complete gate battery is NOT this phase's own criterion; it is
  explicitly deferred to the orchestration close (Move 4). Run standalone, this phase runs the
  complete set directly.
- Both registration descriptions carry a recorded conclusion — an unreviewed description is a
  phase failure, not an omission.

## Testing & Validation

- [x] Dispose suite: a labeled snapshot never reaches `provider_destroy` under any of the three
      classifications, and `[RETAINED]` prints; the dry-run branch prints no "would destroy". *(completed)*
- [x] Fingerprint suite: current-version match, same-version hash mismatch, version mismatch,
      legacy bare token. *(completed)*
- [x] `--find` emits the correct one-line diagnostic for each lookup outcome and stays silent on
      an empty snapshot set. *(completed)*
- [x] `solver-offload-reap.sh`'s documented promise is traceable to an enforcing mechanism. *(completed)*
- [x] Post-redeploy: `verify-touched.sh` clean over the touched set, drift gate included. *(completed: verified: drift gate clean via deploy-headless.sh's own 43/43 internal verify-deploy.sh pass; verify-touched.sh narrowing 30/31 (1 pre-existing EXPECTED known-flaky timeout, test-gate-cache-equivalence.sh, unrelated to this task -- see known-failures.txt), OWED fallback 102/102)*

## Rollback/Contingency

Each phase is revertible by path; the two fixes share no code. If the type-exclusion proves too
broad, the fallback is to gate it on an explicit caller-passed retain flag, keeping default
destroy behavior for servers — this costs a new parameter at three call sites, one of them
(`solver-offload-run.sh`) sibling-owned this cycle, hence the fallback rather than the first
choice. Take a non-reverting checkpoint (`bash .claude/scripts/git-snapshot.sh 828 --no-revert`)
before Phase 3's redeploy, the only whole-tree-scope step.

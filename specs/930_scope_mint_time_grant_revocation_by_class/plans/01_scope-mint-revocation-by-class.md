# Implementation Plan: Task #930

- **Task**: 930 - Scope mint-time grant revocation by class
- **Status**: [IMPLEMENTING]
- **Effort**: 3.5 hours
- **Dependencies**: None
- **Research Inputs**: None (route verdict `light_plan`; edit sites measured in the task description)
- **Artifacts**: plans/01_scope-mint-revocation-by-class.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`please-grant.sh`'s `pg_grant_revoke || true` deletes every `grant-*.kv` regardless of class, so
a `/please push` mint silently destroys a live `push_slice_series` set minted seconds earlier by
a different command. The fix partitions the grant store into two buckets — series grants and
everything else — so a mint displaces only its own bucket; reports every deletion on stdout and
in the audit trail; teaches the sanctioned wrapper the `push_slice_series` fallback the guard
already has; and points the guard's slice-ref refusal at `/slice --pr`. No fail-closed check,
expiry, HMAC, pin, or consume-once behaviour is touched — only *which* live grants a mint removes
and whether it says so.

### Inputs

No research round ran (route verdict `light_plan`: cause and edit sites are measured to the
line). No prior plan. No roadmap context was supplied with this dispatch.

## Goals & Non-Goals

**Goals**: the four DONE WHEN behaviours — per-bucket mint-time revocation, reported deletions,
a wrapper that can spend a series grant for a non-force slice ref, and a slice-aware refusal.

**Non-Goals**: any change to expiry windows, HMAC coverage, the pin derivation, consume-once
bookkeeping, or categorical exclusions; a counted-uses grant field or any other relaxation of
one-grant-one-action; widening the series ref pattern past `slice/<series_id>/*`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A newly chatty `pg_grant_revoke` pollutes the nine existing test-harness reset call sites | M | M | Keep `pg_grant_revoke`'s signature and silence exactly as they are; put naming and audit in a new scoped function only |
| Relaxing at-most-one-live for the wrong bucket leaves two conflicting non-series grants live | M | L | Bucket rule is explicit: a non-series mint deletes every non-series grant; only the series bucket is multi-grant, as it already is |
| The wrapper's new fallback admits a force form | H | L | Gate on `force = 0` in the wrapper *and* rely on `pg_categorical_excluded`'s existing series force refusal; assert both |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |

Phases within the same wave can execute in parallel (disjoint file territory).

### Phase 1: Class-Scoped Revoke, Named and Audited [COMPLETED]

**Goal**: a mint removes only its own bucket, and every removal is reported.

**Tasks**:
- [x] Record a `verify-deploy.sh` baseline at the task's starting commit into
      `records/verify-deploy-baseline.md` before the first edit — Phase 4 compares against it.
      *(deviation: altered — used verify-touched.sh scoped baseline per Batch Gate Deferral
      directive, see records/verify-deploy-baseline.md)*
- [x] Add `pg_grant_revoke_scoped <minting_class>` to `push-grant-lib.sh`: partition live grants
      into the series bucket (`push_slice_series`) and the singleton bucket (every other class);
      delete only the bucket the minting class belongs to. An all-classes sentinel argument
      reproduces today's delete-everything behaviour for the wrapper's `--revoke`. *(completed)*
- [x] Have the scoped function echo one line per deleted grant (class, remote, ref, mint source)
      and buffer one `push_grant_revoked` audit event per deletion via `pg_audit_buffer`.
      *(completed)*
- [x] Leave `pg_grant_revoke` byte-compatible — same signature, same silence, same
      delete-everything semantics — so every existing harness reset call site is unaffected.
      *(completed)*
- [x] Update the `pg_grant_revoke` header comment to state the distinction the new path relies
      on: buffering a NEW record is permitted; flushing the buffer or removing an already-buffered
      `push_grant_issued` record is still forbidden. *(completed)*
- [x] Replace `please-grant.sh:646`'s `pg_grant_revoke || true` with the scoped call keyed on
      `$ACTION_CLASS`, and revise the "At most one grant is ever live" comment to state the
      per-bucket rule. *(completed: also switched git-push-granted.sh's --revoke path to
      pg_grant_revoke_scoped(PG_REVOKE_ALL) per this phase's own stated sentinel design)*
- [x] Review `events-format.md`'s `event_type` table and add a `push_grant_revoked` row naming
      its producer and `detail` fields. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-baseline-lib.sh,test-deploy-propagation.sh,test-guard-destructive-git.sh,test-guard-gh-write.sh,test-guard-git-push.sh,test-lint-hook-registration-paths.sh,test-orchestrate-build-dispatch.sh,test-please-grant.sh,test-postflight-landing-gate.sh,test-record-stash-provenance.sh,test-solver-offload-provider-seam.sh,test-update-task-status.sh` is the selector's whole output for this phase's declared paths and covers every consumer that sources this library.

**Scope Hypothesis**: nine `pg_grant_revoke` call sites exist across five suites and two scripts,
and none sits inside a command substitution — confirm with a fresh grep at HEAD before relying on
the keep-it-silent design above; if any call site does capture its stdout, the naming stays in the
scoped function only and that call site is left on the silent primitive.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` - new scoped revoke, audit buffering, header revision
- `agent-system/extensions/git/hooks/please-grant.sh` - scoped call at the mint site
- `agent-system/extensions/core/context/formats/events-format.md` - `push_grant_revoked` row
- `specs/930_scope_mint_time_grant_revocation_by_class/records/verify-deploy-baseline.md` - starting-commit baseline

**Verification**:
- A series mint followed by a `push_branch` mint leaves the series grants on disk; the reverse
  order leaves the `push_branch` grant on disk.
- A second series mint deletes only the earlier series grants.
- The suites named in the Tier Justification pass against the source store; the deployed-vs-source
  drift gate is deferred by name to Phase 4, and the complete gate set to the orchestration close.

---

### Phase 2: Wrapper Fallback and Slice-Aware Refusal [COMPLETED]

**Goal**: the sanctioned wrapper can spend a series grant, and a refused slice push names the
command that mints one.

**Tasks**:
- [x] In `git-push-granted.sh`, after the `push_branch` consume fails, try
      `pg_grant_consume push_slice_series` — gated on `ACTION_CLASS = push_branch`, `force = 0`,
      and `pg_series_id_from_ref "$ref"` succeeding, mirroring `guard-git-push.sh`'s own arm.
      *(completed)*
- [x] Make the wrapper's no-grant error name `/slice --pr` for a slice-shaped ref and keep
      `/please push` for every other ref. *(completed)*
- [x] Make `guard-git-push.sh`'s final BLOCKED message name `/slice --pr` for a slice-shaped ref
      (and keep the `/please git push ...` open-class sentence), leaving the non-slice text as is.
      *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-propagation.sh,test-guard-gh-write.sh,test-guard-git-push.sh,test-lint-hook-registration-paths.sh,test-milestone-review-handoff.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-conclusion-roadmap.sh,test-please-grant.sh,test-validate-artifact.sh` is the selector's whole output for this phase's declared paths and covers both edited consumers plus the refusal-text assertions reading their stderr.

**Files to modify**:
- `agent-system/extensions/core/scripts/git-push-granted.sh` - series fallback and slice-aware error text
- `agent-system/extensions/core/hooks/guard-git-push.sh` - slice-aware refusal text

**Verification**:
- A live series grant admits `--remote origin --ref slice/<sid>/a` through the wrapper and is
  consumed exactly once.
- A force form (`--force-with-lease`) over the same ref is refused with the series grant still
  live.
- A non-slice ref with only a series grant live is still refused.
- The refusal text for a slice ref names `/slice --pr`; for a non-slice ref it does not.

---

### Phase 3: Suite Coverage for the Measured Interleaving [COMPLETED]

**Goal**: the interleaving that produced the defect, and the wrapper path, are both asserted.

**Tasks**:
- [x] Add to `test-please-grant.sh` the measured interleaving: `/slice --pr` mints the series set,
      a `/please push origin <branch>` mint follows, the series grants are still live and a slice
      push through the guard is admitted; assert the symmetric case (series mint after a
      `push_branch` mint leaves the branch grant live). *(completed)*
- [x] Assert a second `/slice --pr` mint replaces only earlier series grants. *(completed)*
- [x] Assert the deletion report: the mint's stdout names each deleted grant, and a flushed
      `push_grant_revoked` event appears in the fixture's `specs/events.jsonl`. *(completed)*
- [x] Add a wrapper-path case to `test-please-grant.sh`: give the series fixture a deployed-shaped
      `.claude/scripts/` tree (the `deployify` pattern already in `test-guard-git-push.sh`), mint
      the series, push a slice ref through the wrapper against the fixture's bare remote, and
      assert the remote ref moved and exactly one grant was consumed. *(completed: deployify
      helper copies from EXPLICIT source-store paths rather than this suite's own
      deploy-tree-first PHOOK/GHOOK/LIB, since this repository's deployed tree pre-dates this
      task's edits -- see progress/phase-3-progress.json's approaches_tried)*
- [x] Assert in `test-guard-git-push.sh` that a slice-ref refusal's stderr names `/slice --pr`.
      *(completed)*

**Timing**: 1.25 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-gh-write.sh,test-guard-git-push.sh,test-please-grant.sh,test-record-stash-provenance.sh,test-solver-offload-provider-seam.sh,test-validate-artifact.sh` is the selector's whole output for this phase's declared paths, and the two suites this phase edits are among them.

**Scope Hypothesis**: roughly six new cases across the two suites, reusing `make_series_fixture`,
`run_mint_series_in`, `run_guard_series_in`, `grant_count_in`, and `field_in` plus a
`deployify`-equivalent copied into `test-please-grant.sh` — confirm each helper exists at HEAD
before extending, and add only the deployify helper if it is genuinely absent there.

**Files to modify**:
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - interleaving, replacement, report, and wrapper cases
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` - slice-ref refusal text assertion

**Verification**:
- Both suites pass against the source store. The fixtures copy the SOURCE-STORE scripts into the
  fixture tree (the `deployify` pattern's explicit source-store paths), which is this phase's
  declared true-read mechanism for a pre-redeploy run; the deployed-vs-source drift gate is
  deferred by name to Phase 4.

---

### Phase 4: Redeploy and Close [COMPLETED]

**Goal**: the deployed tree carries the change and the gate battery is no worse than the recorded
baseline.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree.
      *(deviation: altered — deploy landed; its own fast-gate pass showed 2 of 43 checks failing,
      both pre-existing and confined to the unrelated 'translation' extension (not touched by
      this task); see progress/phase-4-progress.json)*
- [x] Demonstrate the interleaving live through the DEPLOYED hook and wrapper in a scratch
      fixture: a series mint survives a following `/please push` mint, and a slice push is
      admitted through `bash .claude/scripts/git-push-granted.sh`. *(completed)*
- [x] Run the scoped touched-path check over this task's touched paths and compare against the
      Phase 1 baseline record. *(completed: 103 suites, 0 failed, 1 owed [a markdown record with
      no suite mapping] — no gate newly failing relative to the Phase 1 baseline)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via the deploy script

**Verification**:
- The deployed-vs-source drift gate is clean — this is the phase that discharges it.
- `bash .claude/scripts/verify-touched.sh <this task's touched paths>` passes, and no gate is
  newly failing relative to the Phase 1 baseline record (baseline-relative, not an absolute clean
  pass).
- Under `/orchestrate`, the complete gate set is deferred to the orchestration close.

## Testing & Validation

- [ ] A `push_branch` mint leaves live `push_slice_series` grants intact, and the reverse.
- [ ] A second series mint replaces only earlier series grants; at most one non-series grant stays live.
- [ ] `git-push-granted.sh --revoke` still deletes every grant of every class.
- [ ] Every grant a mint deletes is named on stdout and appears as a flushed `push_grant_revoked` event.
- [ ] The wrapper consumes a series grant for a `slice/<series>/<id>` ref and refuses every force form.
- [ ] A slice-ref refusal from the guard names `/slice --pr`.
- [ ] No fail-closed refusal, expiry bound, HMAC check, pin binding, or consume-once assertion in
      the existing suites regresses.
- [ ] No gate newly failing relative to the Phase 1 baseline record.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh`
- `agent-system/extensions/git/hooks/please-grant.sh`
- `agent-system/extensions/core/scripts/git-push-granted.sh`
- `agent-system/extensions/core/hooks/guard-git-push.sh`
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh`
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh`
- `specs/930_scope_mint_time_grant_revocation_by_class/records/verify-deploy-baseline.md`

## Rollback/Contingency

No schema or on-disk grant-format change, so each phase reverts as its own commit and a grant
minted under either behaviour verifies and consumes identically. If the bucket rule proves too
permissive, the narrower fallback is exact-class matching rather than two buckets.

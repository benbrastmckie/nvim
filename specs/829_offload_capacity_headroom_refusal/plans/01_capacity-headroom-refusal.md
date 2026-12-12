# Implementation Plan: Offload Capacity Headroom Refusal

- **Task**: 829 - offload_capacity_headroom_refusal
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/829_offload_capacity_headroom_refusal/reports/01_capacity-headroom-refusal-research.md
- **Artifacts**: plans/01_capacity-headroom-refusal.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Give the Hetzner adapter's `provider_quota_report` a real headroom comparison -- a recorded
conservative dedicated-core limit against the live account-wide sum plus the requested shape's
own cores -- and fold its exit code into `solver-offload-preflight.sh`'s `FAILURES` accounting so
check (f) can FAIL instead of only printing `[INFO]`. The mechanism is absorbed from an
already-exercised reference gate in a separate repository rather than redesigned. Done when an
over-limit dedicated request refuses with the measured interval named and an
availability-correct alternative list, a within-limit request passes, a `shared` request passes
while stating the allowance was not consulted, and the existing preflight-shape suite covers all
of it.

### Research Integration

Two scope findings shape this plan. The description's "second independent fix" is **already
correctly implemented**: `provider_server_types` reads `locations[].available`, never `prices[]`
presence (re-verified live against the `cpx51`/`hel1` trap case), so the work is to *preserve*
that correctness by reusing that function, not to fix a defect. And wiring the comparison into
`solver-offload-run.sh`'s own preflight step is outside this task's `file_scope` -- a recorded
follow-up -- so this task closes the standalone script's false confidence, not the measured
two-invocation race itself.

### Prior Plan Reference

No prior plan. No roadmap context supplied to this dispatch.

## Goals & Non-Goals

**Goals**: check (f) can FAIL with its exit code counted in `FAILURES` like checks (a)-(e); the
refusal names the recorded interval as conservative-not-certain and names a next step; a
`shared` request is stated as *not consulting* the allowance rather than passing it; regression
coverage exists where today there is none.

**Non-Goals**: no lockfile or lease file (the live `hcloud server list` is already the
authoritative registry); no change to `solver-offload-run.sh`; no new `offload-pricing.json`
rows for the alternative shapes; no redeploy of the `sf1-engine` or `sapience-hackathon`
mirrors; no live provocation of a provider refusal to narrow the recorded interval.

## Risks & Mitigations

- **Recorded limit goes stale** if the account allowance changes (M/M): port the conservative
  `16`, not the single-sourced `19`; the refusal text states the interval is measured and
  conservative, so a false refusal costs only a re-read.
- **Writing the alternative-shape listing fresh** reintroduces the prices-as-availability trap
  (H/M): reuse `provider_server_types`'s existing filter; never add a second availability read.
- **Empty `SERVER_TYPE`/`LOCATION` on a policy miss** makes the check a nonsense probe that
  passes (H/M): refuse on an empty value for *either* field, never fall back to a literal.
- **Signature change breaks a caller or stub** (L/L): one real adapter, and all three test stubs
  are arity-agnostic no-ops.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: Headroom Refusal in the Adapter and Its Preflight Call Site [COMPLETED]

**Goal**: `provider_quota_report` performs a real comparison and returns non-zero on exceeding
the recorded limit; check (f) counts that exit code.

**Tasks**:
- [x] Read `/home/benjamin/Projects/Sapience/sapience-hackathon/scripts/check-offload-headroom.sh`
      for the mechanism to absorb (recorded interval, dedicated-vs-shared bypass, alternative
      listing, test seam). Absorb the mechanism, not the file -- it carries its own CLI and JSON
      plumbing this store does not need. *(completed)*
- [x] Add `SOLVER_OFFLOAD_HETZNER_DEDICATED_CORE_LIMIT_CONSERVATIVE=16` to the adapter with the
      `[16, 31]` measured interval and its derivation in a comment -- a measured provider fact
      recorded as code because it cannot be read live, so no `read_at`/`source` pair the way the
      price table has. *(completed)*
- [x] Change `provider_quota_report` to accept `<server_type> <location>`, refusing loudly and
      non-zero when EITHER is empty: an empty location queries availability against an empty
      string, a probe whose pass establishes nothing. Resolve the requested shape's
      `cores`/`cpu_type` from a live read, reusing the JSON `provider_server_types` already
      fetches rather than a second parse where avoidable. *(completed: added a shared
      `_hetzner_server_types_json` helper so both functions parse one fetch)*
- [x] `shared` request: print a PASS-shaped line stating the allowance was **not consulted** and
      return 0 without reading the account sum. `dedicated` request: sum account-wide dedicated
      cores as today, add the requested shape's cores, compare against the constant -- over it,
      `[FAIL]`-shaped output naming the whole `[16, 31]` interval as conservative and return 1;
      otherwise `[PASS]` and 0. *(completed; smoke-verified with fixture JSON: over-limit FAILs,
      within-limit and exact-boundary PASS, shared bypasses without reading usage)*
- [x] On FAIL, list `shared` shapes available in the requested location via
      `provider_server_types`'s existing `locations[].available` filter -- never a second
      availability read, never `prices[]` presence -- with cores/memory and, where prescribable,
      the rate from `cost_lookup_shape` (absent-is-silent on a price-table miss, per that
      function's own contract). *(completed: pricing reached via a new, adapter-local
      `_hetzner_cost_lookup_shape` helper that self-sources solver-offload-cost-lib.sh relative
      to the adapter's own file location, silent on any miss -- see Phase 1 progress file
      deviation 1.extra for why this reaches cost_lookup_shape without a new preflight.sh source
      line)*
- [x] Update check (f)'s call site (`solver-offload-preflight.sh` line ~195) to
      `provider_quota_report "$SERVER_TYPE" "$LOCATION"`, capture the exit code, and fold it into
      `FAILURES` the way checks (a)-(e) do. *(completed)*
- [x] Correct the now-false "NOT a headroom check" comments, all four confirmed present at
      authoring time: `solver-offload-preflight.sh` lines ~17-18 and ~194, and the adapter's
      lines ~20 and ~334. *(completed; the adapter's provider_quota_report header comment was
      also found displaced two functions above its actual definition -- corrected in the same
      edit, see progress file deviation 1.extra2)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh`
and `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-provider-seam.sh` --
the two suites `suite_selection_select` returned for this phase's whole declared path set, run
as direct source-store invocations because the edits are not yet redeployed.

**Scope Hypothesis**: ~50-70 lines across the two files, and `provider_quota_report`'s only real
implementation is the hetzner adapter's with all other references being arity-agnostic no-op
stubs. Confirm at HEAD with
`grep -rn 'provider_quota_report' agent-system/extensions/solver/` before changing the signature.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-provider-hetzner.sh` - new constant, quota-report signature and body, alternative-shape listing, header comment
- `agent-system/extensions/solver/scripts/solver-offload-preflight.sh` - check (f) call site, `FAILURES` accounting, header and call-site comments

**Verification**:
- Both source-store suites named in the Tier Justification exit 0 when invoked directly.
- `bash -n` clean on both edited files.
- Deployed-vs-source content drift is EXPECTED after this phase's commit and is deferred by name
  to Phase 3, the redeploy phase -- not asserted clean here.

---

### Phase 2: Regression Coverage for Check (f)'s PASS/FAIL Behavior [COMPLETED]

**Goal**: The new FAIL and PASS paths are covered where today they have none.

**Tasks**:
- [x] Add cases to `tests/test-solver-offload-preflight-shape.sh` using its existing
      stub-adapter pattern to seed usage (or a seam mirroring the reference gate's
      `CHECK_OFFLOAD_HEADROOM_FAKE_USED_CORES`, which announces itself loudly whenever active so
      a faked verdict cannot be mistaken for a live one): dedicated-over-limit (FAIL, interval
      named), dedicated-within-limit (PASS), the exact-boundary case, `shared` (PASS with
      "allowance not consulted" wording and the seeded usage never read), and empty
      `server_type`/`location` (refuse, not pass). *(completed: cases (e1)-(e5); the
      empty-argument case tests the real adapter directly rather than through the stub path --
      see Phase 2 progress file deviation 2.extra for why)*
- [x] Confirm no live provider call is made by any new case. *(completed: the stub adapter makes
      no live call by construction; case (e5) overrides `_hetzner_hcloud` on the real adapter and
      asserts it is never invoked)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh`
-- the single suite `suite_selection_select` returned for this phase's declared path set, run as
a direct source-store invocation per the pre-redeploy true-read rule.

**Files to modify**:
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh` - new check-(f) cases

**Verification**:
- The suite exits 0 invoked directly from the source store, with the new cases visible as passes
  in its output (not silently skipped).
- Inverting the constant or the seeded usage makes the FAIL case fail, confirming it is live.
- Drift gate still deferred by name to Phase 3.

---

### Phase 3: Redeploy and Close [COMPLETED]

**Goal**: The deployed mirror matches the source store and the task's gates are discharged.

**Tasks**:
- [x] `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout` raised to
      600000, per external-process-wait.md Rule 1) -- this also clears the pre-existing `core`
      staleness this dispatch was warned about. *(completed: RESULT=landed_verify_clean, 43
      check(s) 0 failure(s))*
- [x] Record as a note (not an action) that `sf1-engine` and `sapience-hackathon` each carry
      their own deployed mirrors of these two files and must redeploy independently; this task
      has no mechanism to redeploy another repository and must not attempt it. *(recorded as a
      note below; no redeploy attempted against either repository)*
- [x] Record the two follow-ups the research round named: wiring the same comparison into
      `solver-offload-run.sh`'s own preflight step, and adding the alternative shapes to
      `offload-pricing.json` so a fallback can be priced. *(recorded as notes below)*

**Notes (not actions taken by this task)**:
- `/home/benjamin/Projects/Sapience/sf1-engine/.claude/scripts/` and
  `/home/benjamin/Projects/Sapience/sapience-hackathon/.claude/scripts/` each carry their own
  deployed mirror of `solver-offload-provider-hetzner.sh` and `solver-offload-preflight.sh` and
  must redeploy independently once this fix lands upstream; neither repository was touched by
  this task.
- Follow-up: wire the same headroom comparison into `solver-offload-run.sh`'s own preflight
  step (beside its existing `campaign_ceiling_check` call) so the actual two-invocation race the
  originating incident measured is closed, not only the standalone advisory script.
- Follow-up: add the shared alternative shapes this refusal can now name to the tracked
  `offload-pricing.json`, so a same-cycle fallback can be priced through
  `solver-offload-estimate.sh` rather than left unpriced.

**Timing**: 0.25 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration by `deploy-headless.sh`

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/solver/scripts/lib/solver-offload-provider-hetzner.sh agent-system/extensions/solver/scripts/solver-offload-preflight.sh agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh`
  exits 0 -- meaningful now, post-redeploy, in a way it was not in Phases 1-2.
- The deployed-vs-source drift gate deferred from Phases 1 and 2 is clean at this point.
- The complete gate set is deferred to the orchestration close (Move 4 / batch gate stage) under
  `/orchestrate`; this phase does not invoke an independent full battery.

## Testing & Validation

- [ ] Over-limit dedicated request refuses, naming `[16, 31]` as measured and conservative, with
      an available-in-location alternative list.
- [ ] Within-limit dedicated request passes; the exact-boundary case behaves as the code's own
      comment says.
- [ ] `shared` request passes while stating the allowance was not consulted, with the seeded
      account usage never read.
- [ ] Empty `server_type` or `location` refuses rather than probing an empty string.
- [ ] Check (f)'s exit code reaches `FAILURES`; the final `=== preflight FAIL: N check(s) ===`
      line counts it.
- [ ] No availability read anywhere infers availability from `prices[]`; no test case makes a
      live provider call.

## Artifacts & Outputs

- Modified: `agent-system/extensions/solver/scripts/lib/solver-offload-provider-hetzner.sh`
- Modified: `agent-system/extensions/solver/scripts/solver-offload-preflight.sh`
- Modified: `agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh`
- Regenerated: this repository's deployed `.claude/` tree

## Rollback/Contingency

Each phase commits independently and the change is additive: reverting Phase 1's two-file commit
restores the `[INFO]`-only behavior, since no existing stub or caller depends on
`provider_quota_report`'s arity. For a pre-commit working-tree rollback, follow
`context/contracts/recovery.md`'s rollback rung -- a sibling task is live on this same tree this
cycle, so never the reverting default form.

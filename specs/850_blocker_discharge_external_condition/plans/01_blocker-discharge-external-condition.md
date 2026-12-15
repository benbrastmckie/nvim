# Implementation Plan: Blocker discharge for an external-world condition

- **Task**: 850 - Blocker discharge for an external-world condition
- **Status**: [IMPLEMENTING]
- **Effort**: 5.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/850_blocker_discharge_external_condition/reports/01_blocker_discharge_external_condition.md
- **Artifacts**: plans/01_blocker-discharge-external-condition.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Two separable defects. (1) `clears_when` cannot state an external-world condition, so a blocker
discharged by a human action (a pushed dependency fix) keeps routing `needs_human` forever.
(2) `--force-phases`, the only route around (1), also terminates the task's participation in the
rest of the run. Fix (1) with the zero-execution `path_exists` kind plus a human-invoked
sentinel writer; fix (2) by narrowing `forced_round_complete` to fire only when the natural
route leaves the forced set. Done when both land in the source store, their suites are green,
and the deployed tree is regenerated.

**SOURCE STORE IS THE EDIT TARGET.** Every path below is under
`agent-system/extensions/core/` (resolved via `.claude-extensions.json`'s
`.extensions.core.source_dir`), never the deployed `.claude/**` mirror.

### Research Integration

The report's design is adopted verbatim: `path_exists` (never a command-executing kind — that
stays out of `clears_when`, consistent with why `hold_until` got its own schema) plus a writer
keyed on the existing `partial_blocker_identity` digest. Every cited site was re-confirmed on
disk at plan time: `validate-handoff.sh:536-554`, `orchestrator-handoff-schema.json:122,131`,
`transient-blocker-lib.sh:55,147,166`, `orchestrate-cycle-plan.sh:3071` (bucketing arm 3358).
`test-transient-blocker-lib.sh` and `test-force-phases.sh` exist and are registered in
`run-all.sh`; no `discharge-blocker.sh` exists.

## Goals & Non-Goals

**Goals**: a third, zero-execution `clears_when` kind (`path_exists`) wired through lib,
validator, schema and doc; a human-invoked writer that validates blocker identity before
creating a sentinel; `forced_round_complete` firing only when the natural route leaves the
forced set.

**Non-Goals**: any command-executing `clears_when` kind or further `hold_until` kinds; any
change to `MAX_CYCLES` or `hold_until`'s evaluator; any retroactive discharge path for a handoff
already written without `clears_when`.

## Risks & Mitigations

- Membership checked against the already-empty `force_phases_remaining[$t]` would reintroduce
  silent advancement: Phase 3 names `canonical_force_phases_json` explicitly and the existing
  `--research`-only test is the regression guard.
- The writer could mis-target a task/blocker: re-derive the digest from the live handoff and
  refuse loudly on no match.
- Pre-redeploy `verify-touched.sh` proves nothing (it reads the deployed mirror first): Phases
  1-3 use a direct source-store `run-all.sh --only` run as their real evidence.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 3 | -- |
| 2 | 2 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Add `path_exists` to the `clears_when` Vocabulary [COMPLETED]

**Goal**: A third `clears_when` predicate kind, recognized identically by the evaluator, the
handoff validator, the JSON schema, and the doc.

**Tasks**:
- [x] Add `_tbl_path_exists_satisfied()` to `scripts/lib/transient-blocker-lib.sh` as the positive
      mirror of `_tbl_path_absent_satisfied()` (same traversal/absolute/containment guards,
      `[ -e "$resolved" ]`), plus a `path_exists)` arm in `_tbl_predicate_satisfied()` and a
      header-comment entry beside the `path_absent` one. *(completed)*
- [x] Add a `path_exists)` arm to `scripts/validate-handoff.sh`'s `case "$cw_kind"`; update both
      "expected task_status_is or path_absent" message strings to name all three kinds. *(completed)*
- [x] Add a third `oneOf` branch `{"kind": {"const": "path_exists"}, "path": ...}` to
      `context/schemas/orchestrator-handoff-schema.json`, modelled on `path_absent`. *(completed)*
- [x] Update `docs/architecture/handoff-schema.md`'s `### clears_when` subsection: three kinds,
      document `path_exists`, one sentence distinguishing it from `hold_until`'s same-named kind
      (same predicate, separate schema and evaluator). *(completed)*
- [x] Extend `test-transient-blocker-lib.sh` (satisfied / unsatisfied / traversal-refused) and
      `test-validate-handoff.sh` (well-formed accepted; missing-`path` rejected). *(completed:
      added path_exists Accept/Reject cases)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh <this
phase's six declared paths>` is the covering check — the selector, run once over that whole
declared set, resolves 13 real covering suites and leaves no declared path unmapped.

**Scope Hypothesis**: this phase asserts five edit sites and two test files, carried from the
research report (`reports/01_blocker_discharge_external_condition.md`) and re-confirmed on disk
at plan time; confirm at HEAD with `grep -n "path_absent" <each declared path>` before editing,
since a sibling may have moved a line number.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/transient-blocker-lib.sh` - new predicate fn + dispatch arm
- `agent-system/extensions/core/scripts/validate-handoff.sh` - third `case` arm + message strings
- `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` - third `oneOf` branch
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` - `clears_when` subsection
- `agent-system/extensions/core/scripts/tests/test-transient-blocker-lib.sh` - new cases
- `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` - new cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-transient-blocker-lib.sh,test-validate-handoff.sh`
  passes — this direct source-store run, not `verify-touched.sh`, is the real evidence, because
  these edits are not yet deployed.
- `jq empty agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` exits 0.
- Deployed-vs-source content drift (the gate whose `input_corpus` names both `@extensions` and
  `.claude`) is expected red for these committed-but-undeployed edits and is deferred BY NAME to
  Phase 4; this phase asserts no clean pass on it.

---

### Phase 2: Sanctioned Human-Invoked Blocker-Discharge Writer [COMPLETED]

**Goal**: `scripts/discharge-blocker.sh <task_number> <blocker_identity>` creates the sentinel
`path_exists` reads, but only after re-deriving the identity from the live handoff.

**Tasks**:
- [x] Write `scripts/discharge-blocker.sh`: recompute the `partial_blocker_identity` digest
      (reuse `orchestrate-cycle-postflight.sh`'s existing 16-hex `sha256sum` prefix over sorted
      `phase|target-or-description` strings — do not reinvent it), refuse loudly on no match,
      else create `specs/{NNN}_{SLUG}/.blocker-discharged-<identity>` and log a `kind: win` via
      `issue-record.sh`. Header states human-invoked-only, mirroring `/please`'s posture.
      *(completed)*
- [x] Add `scripts/tests/test-discharge-blocker.sh` (identity match, mismatch refusal,
      missing-handoff refusal, sentinel at the expected path); register it in `run-all.sh`.
      *(deviation: altered — run-all.sh needed no edit; its suite discovery is dynamic
      glob-based test-*.sh, confirmed via a passing `run-all.sh --only test-discharge-blocker.sh`
      with no run-all.sh change)*
- [x] Run `bash .claude/scripts/sync-manifest-scripts.sh --write` so both new files land in
      `manifest.json`'s `provides.scripts` (Rule Q / Rule E: the doc edit below references the
      script by name, which makes declaration mandatory, not optional). *(completed)*
- [x] Add the writer to `docs/architecture/handoff-schema.md`'s `clears_when` subsection as the
      sanctioned way to satisfy a `path_exists` sentinel for a human-verified external fact.
      *(completed)*
- [x] Add a `docs/reference/utility-scripts-inventory.md` entry and update `README.md`'s
      component-count row `| Scripts | 200 |` to the post-change count. *(completed: 200 -> 202)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: full

**Tier Justification**: `manifest.json` is the extension's global registration config — every
deploy, doc-lint, and script-inventory consumer reads it, a cross-cutting surface no module- or
dependent-scoped tier covers (the selector over this phase's declared set returns a mixed
output spanning 64 real suites).

**Scope Hypothesis**: `README.md`'s Scripts count is asserted as 200 pre-change (read at plan
time) and two files are added, so 202 is the expected post-change value; confirm by re-reading
that row rather than assuming, and recount if a sibling has already changed it.

**Files to modify**:
- `agent-system/extensions/core/scripts/discharge-blocker.sh` - new human-invoked writer
- `agent-system/extensions/core/scripts/tests/test-discharge-blocker.sh` - new suite
- `agent-system/extensions/core/scripts/tests/run-all.sh` - register the new suite
- `agent-system/extensions/core/manifest.json` - `provides.scripts` declarations
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` - writer reference
- `agent-system/extensions/core/docs/reference/utility-scripts-inventory.md` - new entry
- `agent-system/extensions/core/README.md` - component-count row

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-discharge-blocker.sh,test-manifest-scripts-sync.sh`
  passes (direct source-store run — these edits are not yet deployed).
- `bash .claude/scripts/sync-manifest-scripts.sh --check` exits 0.
- `bash .claude/scripts/check-extension-docs.sh` shows no new Rule Q/Rule E failure
  (baseline-relative: record its finding count before this phase's edits; require no increase).
- Deployed-vs-source content drift is expected red here too and is deferred BY NAME to Phase 4.

---

### Phase 3: Decouple Forced Admission from Run Termination [COMPLETED]

**Goal**: `forced_round_complete` fires only when the task's natural route lands outside the
phase set this run's `--force-phases` named.

**Tasks**:
- [x] In `scripts/orchestrate-cycle-plan.sh` section (f), guard the
      `elif [ "$seeded_this_run" = "true" ]` branch (~3071): if `triage_group[$t]` is a member of
      `canonical_force_phases_json` — that set explicitly, never the already-empty
      `force_phases_remaining[$t]` — fall through to ordinary routing
      (`effective_group[$t]="${triage_group[$t]:-skip}"`, `forced_this_cycle[$t]="false"`);
      otherwise keep today's assignment. Empty/unrecognized `triage_group[$t]` keeps today's behavior.
      *(completed)*
- [x] Update the `forced_round_complete)` bucketing-arm comment (line ~3358) to state the
      narrowed condition. *(completed)*
- [x] Add a contrasting worked example to `docs/architecture/orchestrate-state-machine.md`
      (forced `implement`, `partial` outcome, natural route stays `implement`, task continues in
      the same run) beside the existing `--research`-only one. *(completed)*
- [x] Add a `test-force-phases.sh` case for that scenario; confirm the existing `--research`-only
      case still blocks at the `plan` transition. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh <this
phase's three declared paths>` is the covering check — the selector, run once over that whole
declared set, resolves 35 real covering suites spanning the engine and its direct downstream
consumers of `blocked[]` rows, leaving no declared path unmapped.

**Scope Hypothesis**: this phase asserts one behavioral edit site plus one comment site in a
single script, carried from the research report and re-confirmed at plan time (lines 3071 and
3358); confirm at HEAD with `grep -n "forced_round_complete" <the script>` before editing.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - section (f) guard + bucketing comment
- `agent-system/extensions/core/scripts/tests/test-force-phases.sh` - new + regression cases
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - second worked example

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-force-phases.sh,test-orchestrate-cycle-plan.sh`
  passes (direct source-store run — not yet deployed).
- `bash -n agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` exits 0.
- The existing `--research`-only forced-round case still blocks at the `plan` transition.
- Deployed-vs-source content drift is deferred BY NAME to Phase 4.

---

### Phase 4: Redeploy and Close [COMPLETED]

**Goal**: The deployed `.claude/**` tree carries both deliverables and the full gate set is
satisfied for the invocation.

**Tasks**:
- [x] Re-read `git log` first: a sibling task also declares `__WHOLE_TREE__` this cycle.
      *(completed: task 853's own redeploy had already run earlier this cycle, before this
      task's own phase 1-3 commits landed, so a fresh redeploy here was required)*
- [x] Run `bash agent-system/extensions/core/scripts/deploy-headless.sh`. *(completed:
      RESULT=landed_verify_clean, 43 checks/0 failures)*
- [x] Confirm the deployed `discharge-blocker.sh`, `lib/transient-blocker-lib.sh`, and
      `orchestrate-cycle-plan.sh` match their source-store copies. *(completed: byte-identical)*
- [x] Run the scoped touched-path check over every path this task touched; record the result.
      *(completed: 97 suites selected, 96 passed, 1 EXPECTED/0 NEW failure
      (test-gate-cache-equivalence.sh, a pre-registered flaky suite unrelated to this task), 0
      owed)*

**Timing**: 0.5 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration claim (deploy-headless.sh)
- `agent-system/extensions/core/scripts/deploy-headless.sh` - invoked, not edited (declared for territory honesty)

**Verification**:
- `bash .claude/scripts/verify-touched.sh <every path Phases 1-3 touched>` passes. This phase
  runs at or after the redeploy, so the deployed-tree reads it performs are true reads.
- The deployed-vs-source content drift gate deferred by name from Phases 1-3 is discharged here
  and reports clean.
- Under `/orchestrate`, the complete gate set is DEFERRED to the orchestration close
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage), not run
  independently by this phase. In a standalone, non-orchestrated run with no such close, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.

## Testing & Validation

Beyond each phase's own criteria above:

- [ ] A handoff carrying `clears_when: [{"kind":"path_exists","path":"..."}]` validates, and
      `transient_blocker_discharged_count` flips from 0 to 1 once the sentinel exists.
- [ ] `discharge-blocker.sh` refuses loudly on a non-matching identity and creates no file.
- [ ] The pre-existing `--research`-only forced-round case still blocks at the `plan` transition.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/discharge-blocker.sh` and its new test suite
- Edits to the six Phase 1 / six Phase 2 / three Phase 3 paths above
- A regenerated `.claude/**` deploy tree

## Rollback/Contingency

The deliverable phases touch disjoint code, so either deliverable reverts alone by reverting its
own phase commits and re-running `deploy-headless.sh`. `path_exists` is purely additive —
reverting it cannot invalidate an existing two-kind handoff; the Phase 3 guard is one
conditional whose revert restores today's unconditional assignment byte-for-byte. If a rollback
must discard uncommitted work, follow `context/contracts/recovery.md`'s rollback rung for the
snapshot invocation shape (including its out-of-scope override flag), never a bare precaution.

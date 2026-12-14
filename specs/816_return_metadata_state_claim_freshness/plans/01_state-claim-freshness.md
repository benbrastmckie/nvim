# Implementation Plan: Task #816

- **Task**: 816 - Return metadata should carry state-claim freshness
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/816_return_metadata_state_claim_freshness/reports/01_state-claim-freshness.md
- **Artifacts**: plans/01_state-claim-freshness.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Add one optional, producer-owned top-level return-metadata field (`state_claim_reads`) recording
the read an agent's assertion about a shared mutable file rests on; wire a non-blocking postflight
comparator for `specs/state.json` into `skill_read_metadata`; and write the lead-side "unverified
until re-read" rule into the unconditionally-loaded CLAUDE.md surface, with its rationale in a new
`context/contracts/state-claim-freshness.md`. Every edit targets the source store at
`agent-system/extensions/core`, then redeploys. Order is the research report's single natural one:
contract surface, consumer, redeploy.

### Premise Re-Validation

The description's one extracted trigger-class line asserts the source store is the edit target at
`agent-system/extensions/core/**`. Confirmed live, not inherited: `.claude-extensions.json`'s
`.extensions.core.source_dir` resolves to `/home/benjamin/.config/nvim/agent-system/extensions/core`,
and all four named existing edit sites exist there; `context/contracts/state-claim-freshness.md` is
absent, as expected for a file this plan creates. The stored research-round route verdict is
`light_plan`, hence `**Plan Tier**: light`.

### Research Integration

The report's five recommendations map one-to-one onto the phases below. Both of its scoping
decisions are carried unchanged: the field's shape stays generic (`path`, not hardcoded) while the
comparator is scoped to `specs/state.json` only. Its reusable primitives are adopted rather than
reinvented — the portable mtime idiom in `orchestrate-recover-outcome.sh`, and the
`ARTIFACTS_SHAPE_MISMATCH` warn-plus-record-non-blockingly shape already in `skill_read_metadata`.
No `roadmap_path` was provided; no roadmap consultation performed.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: Contract Surface and Lead-Side Rule [COMPLETED]

**Goal**: The field spec, its full rationale, the new defect class, and the lead-side rule all
exist in the source store, so the comparator in Phase 2 implements a written contract rather than
inventing one.

**Tasks**:
- [x] Add a `### state_claim_reads (optional)` section to
      `context/formats/return-metadata-file.md`, modeled on the `claim_invalidations` section's
      subsection structure. Shape: array of `{path, read_mtime, read_at, claim}`; `read_mtime`
      captured via `stat -c %Y "$path" 2>/dev/null || stat -f %m "$path" 2>/dev/null || echo 0`.
      Include-if: the return text asserts something about a shared mutable file's content; absent
      otherwise, zero entries unremarkable. Optional, additive, producer-owned, surviving a later
      writer's read-modify-write untouched, per that file's "Multiple Sequential Writers" section.
      *(completed)*
- [x] Create `context/contracts/state-claim-freshness.md` using
      `dispatch-freshness-precheck.md`'s header convention (Audience/Purpose/Related): the field's
      rationale, the comparator's contract, the `STATE_CLAIM_STALE` pointer, and the lead-side
      rule's full prose. State explicitly that this is a different mechanism from
      dispatch-identity freshness, so a reader searching "freshness" is not misrouted.
      *(completed)*
- [x] Register `STATE_CLAIM_STALE` in `context/patterns/system-defect-discrimination.md`'s
      Signal A table and in its detection-point registry as Class (a), "loud but unactioned",
      citing `scripts/skill-base.sh` (`skill_read_metadata`) as the detecting site. *(completed)*
- [x] Add the lead-side rule's operative sentence to `merge-sources/claudemd.md` near its State
      Synchronization section: a returning agent's assertion about `specs/state.json` content is
      unverified until re-read and must never be relayed to a user or operator as settled fact; a
      `state_claim_reads` entry is evidence of what the agent believed at read time, not a
      guarantee about current state; this holds whether or not the field is populated. Point it at
      `context/contracts/state-claim-freshness.md` by name rather than inlining the rationale.
      *(completed)*
- [x] Add an `index-entries.json` entry for the new contract file (contracts are indexed: 21
      existing `contracts/` entries), then regenerate the derived `line_count` values for all
      three edited/created context files with
      `bash .claude/scripts/generate-context-line-counts.sh --write`. *(completed:
      generate-context-line-counts.sh --check now reports 619/619 exact)*
- [x] Read `index-entries.json`'s `summary` for both `formats/return-metadata-file.md` and
      `patterns/system-defect-discrimination.md` against their new content and record a stated
      conclusion for each — update, or explicitly "no change required". `README.md` carries no
      per-context-file row, so `index-entries.json` is the only registration description in scope.
      *(completed: no change required to either summary — both are already generic enough to
      cover the new content; see progress file objective 6)*
- [x] Record issues/wins as they arise via `issue-record.sh`. *(completed: no issue/deviation
      arose during this phase — recorded a `win` below)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's declared path
set resolves to `test-index-entries-schema.sh`, `test-generate-context-line-counts.sh`,
`test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-validate-return-meta.sh`,
`test-system-defect-record-signal-b.sh`, `test-lint-agent-contracts.sh`,
`test-manifest-scripts-sync.sh`, `test-install-uninstall-extension.sh`,
`test-plan-file-scope-harvest.sh`, `test-engine-written-state-paths-lib.sh` and
`test-roadmap-command-registration.sh`, which cover the index-schema, line-count and
reachability surfaces this phase's prose-plus-registration edits can actually break.

**Scope Hypothesis**: Five declared paths and one new file. The claim that `return-metadata-file.md`
is at 1166 lines, `system-defect-discrimination.md` at 668, and that no `README.md` row exists
for any `contracts/` file, is a plan-time read — re-confirm each at HEAD before editing, and let
`generate-context-line-counts.sh --write` set the counts rather than hand-editing them.

**Files to modify**:
- `agent-system/extensions/core/context/formats/return-metadata-file.md` - new optional field section
- `agent-system/extensions/core/context/contracts/state-claim-freshness.md` - NEW, full contract
- `agent-system/extensions/core/context/patterns/system-defect-discrimination.md` - Signal A row + registry entry
- `agent-system/extensions/core/merge-sources/claudemd.md` - lead-side rule sentence
- `agent-system/extensions/core/index-entries.json` - new contract entry plus regenerated `line_count` values

**Verification**:
- The `verify-touched.sh` suite set named in Tier Justification passes.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports no stale `line_count`.
- Diff read-through confirms the `merge-sources/claudemd.md` addition contains no task-number
  reference and no record-versioning language.
- Gates 3, 5 and 13 (the deployed-vs-source drift gates, identified from `gate-registry.data` by
  an `input_corpus` naming both `@extensions` and `.claude`) are expected to read red for this
  phase's committed-but-undeployed source edits and are DEFERRED BY NAME to Phase 3; this phase
  asserts no clean pass on them.

---

### Phase 2: Postflight Comparator in `skill_read_metadata` [COMPLETED]

**Goal**: Postflight emits a loud, non-blocking `STATE_CLAIM_STALE` warning and defect record when
a returned `state_claim_reads` entry for `specs/state.json` predates the live file's mtime.

**Tasks**:
- [x] In `scripts/skill-base.sh`'s `skill_read_metadata`, add a comparator block immediately after
      the existing `ARTIFACTS_SHAPE_MISMATCH` block. For each `state_claim_reads[]` entry whose
      `path` resolves to `specs/state.json`, stat the live file with the same portable idiom and
      compare against `read_mtime`. *(completed)*
- [x] On `current_mtime > read_mtime`, emit a `[skill-base] WARNING: STATE_CLAIM_STALE in
      <meta_file>: ...` stderr line quoting the entry's own `claim`, then call
      `system-defect-record.sh --defect-class STATE_CLAIM_STALE --detecting-site
      "scripts/skill-base.sh:skill_read_metadata" --task ... --message ... --dispatched-agent ...`
      non-blockingly, mirroring the adjacent block's idiom exactly. *(completed; also required
      adding STATE_CLAIM_STALE to scripts/system-defect-record.sh's own hardcoded --defect-class
      enum, out of this phase's originally declared file list -- see progress file deviation
      2.extra)*
- [x] Never touch `SUBAGENT_STATUS` and never fail postflight on this check. A missing or empty
      `state_claim_reads` is silent — no warning, no record. *(completed)*
- [x] Extend `scripts/tests/test-skill-base-lifecycle.sh` with cases for: absent field (silent),
      fresh entry (silent), stale entry (warning plus record, postflight still succeeds), and a
      non-`state.json` `path` (recorded but not compared). *(completed: new Group 7, 4 cases,
      83/83 passing against the source-store copy)*
- [x] Record issues/wins as they arise via `issue-record.sh`. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's two declared
paths resolves to exactly these 23 suites, which cover every postflight consumer of
`skill_read_metadata` this single-function, no-signature-change edit can reach:
`test-corroborate-phase-counts.sh`, `test-force-phases.sh`, `test-gate-out-derived-staleness.sh`,
`test-gate-out-repair-reporting.sh`, `test-gate-out-self-attribution.sh`,
`test-handoff-dispatch-identity.sh`, `test-lint-task-lookup-adoption.sh`,
`test-manage-topics-create-order.sh`, `test-mint-dispatch-seq.sh`,
`test-orchestrate-batch-gate.sh`, `test-orchestrate-build-aux-dispatch.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-close-status-bind.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-orchestrate-recover-message-findings.sh`,
`test-orchestrate-unwind-dispatch.sh`, `test-postflight-marker-schema.sh`,
`test-skill-base-lifecycle.sh`, `test-task-type-detect.sh`, `test-update-task-status.sh`,
`test-validate-return-meta.sh`.

**Scope Hypothesis**: The edit is confined to one function in one file plus one test suite, with
the `ARTIFACTS_SHAPE_MISMATCH` block sited around lines 698-749. Re-locate that block by grep at
HEAD rather than trusting the line range, and confirm no other `skill_read_metadata` caller
depends on its return shape before editing.

**Files to modify**:
- `agent-system/extensions/core/scripts/skill-base.sh` - comparator block in `skill_read_metadata`
- `agent-system/extensions/core/scripts/tests/test-skill-base-lifecycle.sh` - four new cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-skill-base-lifecycle.sh`
  passes against the source-store copy — the real evidence for a not-yet-redeployed source edit.
- The `verify-touched.sh` suite set named in Tier Justification passes.
- A hand-constructed `.return-meta.json` fixture with a deliberately stale entry produces the
  warning and a `STATE_CLAIM_STALE` record while postflight still exits 0.
- Gates 3, 5 and 13 remain DEFERRED BY NAME to Phase 3, as in Phase 1; this phase asserts no
  clean pass on them.

---

### Phase 3: Redeploy and Close [COMPLETED]

**Goal**: The source-store edits reach the deployed `.claude/**` tree and the drift gates
deferred by Phases 1 and 2 are discharged.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree, including
      `.claude/CLAUDE.md` from the edited `merge-sources/claudemd.md`. *(completed:
      RESULT=landed_verify_clean, 43 checks / 0 failures)*
- [x] Confirm the lead-side sentence is present in the regenerated `.claude/CLAUDE.md` and that
      `.claude/context/contracts/state-claim-freshness.md` now exists in the deployed mirror.
      *(completed, confirmed by direct grep/ls against the deployed tree)*
- [x] Run the scoped touched-path check over every path this task touched. *(completed:
      verify-touched.sh 34/35 passing, the one failure a pre-existing, unrelated issue; gates 3,
      5, 13 all PASS via verify-deploy.sh --skip-slow --only-gate 3,5,13)*
- [x] Record issues/wins as they arise via `issue-record.sh`. *(completed)*

**Timing**: 0.25 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this task's full touched-path set passes, and
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,5,13 /home/benjamin/.config/nvim`
  shows the three deferred drift gates clean now that the redeploy has landed.
- The complete gate set is DEFERRED to the orchestration close
  (`context/contracts/batch-gate-stage.md`), not run independently in this dispatch.

## Testing & Validation

- [x] A return with no `state_claim_reads` produces no warning and no record. *(verified:
      test-skill-base-lifecycle.sh Group 7, Case 1)*
- [x] A fresh entry produces no warning. *(verified: Group 7, Case 2)*
- [x] A stale `specs/state.json` entry produces the stderr warning and a `STATE_CLAIM_STALE`
      record, and postflight still exits 0 with `SUBAGENT_STATUS` untouched. *(verified: Group 7,
      Case 3, including a real round trip through system-defect-record.sh)*
- [x] An entry naming a path other than `specs/state.json` is carried through without comparison.
      *(verified: Group 7, Case 4)*
- [x] The regenerated `.claude/CLAUDE.md` carries the lead-side rule. *(verified by direct grep
      against the deployed tree after Phase 3's redeploy)*
- [x] No task-number reference and no record-versioning language in any file landing under
      `agent-system/**`. *(verified: check-task-references.sh and check-record-versioning.sh run
      against every file this task touched under agent-system/**, 0 unexempted occurrences in
      both)*

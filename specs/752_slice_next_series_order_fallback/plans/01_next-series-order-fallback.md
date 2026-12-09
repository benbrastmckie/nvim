# Implementation Plan: Task #752

- **Task**: 752 - Slice next series-order fallback
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: territory-serialization edge onto the sibling record sharing
  `scripts/slice-series.sh`, `commands/slice.md` and `scripts/tests/test-slice-series.sh`
  (serialized batch candidate, not a logical prerequisite)
- **Research Inputs**: specs/752_slice_next_series_order_fallback/reports/01_next-series-order-fallback.md
- **Artifacts**: plans/01_next-series-order-fallback.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`ss_cmd_next` selects by walking `specs/state.json`'s open `roadmap_milestones` in array order
and testing each milestone id for literal equality against `.slices[].id`. A series document
whose slice ids are content names therefore passes `check` and then cannot be driven at all:
every milestone reports `declared=no`, and `/slice` STEP 5's `declared=no` branch stops the
operator without building. This plan adds the operator-ruled fallback: one document-level guard
boolean (does ANY slice id equal ANY open milestone id?), and — only when it is false — a second
pass returning the first non-`merged` slice in `.slices[]` array order. A milestone-keyed or
mixed document keeps today's behaviour byte-identical. STEP 5's `declared=no` prose is corrected
narrowly, and the suite covers both paths.

### Premise Re-Validation

- The description's "deployed copy reads at lines 1103-1135" is **stale**: `ss_cmd_next` reads at
  `1179-1212` in both the source store and the deployed mirror, confirmed live. Nothing else in
  the gap claim changes; the research report already carries the corrected citation.
- "SOURCE STORE IS THE EDIT TARGET" **confirmed live**: `.extensions.git.source_dir` resolves to
  `/home/benjamin/.config/nvim/agent-system/extensions/git`, and `diff` is empty for all three
  touched files against their `.claude/**` mirrors, so every edit below lands in the source store
  and is redeployed in Phase 4.

The report's recommended shape is adopted unchanged: one guard boolean before either loop, the
milestone loop left textually untouched on the match path, one conditional second pass over
`.slices[]`. No prior plan; no roadmap context supplied to this dispatch.

**Out of scope**: the size bar, the over-bar advisory demotion, and the STEP 4 prompt arms (owned
by the `slice_coherence_governs_amendment` and `slice_preparation_task_offer` records); the other
five `ss_cmd_*` subcommands; the `declared=yes` and "prints nothing" STEP 5 branches; and the
rejected per-milestone fallback reading.

### Risks & Mitigations

| Risk | Impact | Mitigation |
|------|--------|------------|
| A comment or identifier trips the suite's static `score\|weight\|rank\|fan.?out\|topolog` grep | H | Use only "array order" / "document order" / "series order" / "declaration order" |
| The guard is computed per-milestone, resurrecting the rejected reading | H | Compute it once before either loop; Phase 3's mixed case fails if it is not |
| A pre-redeploy suite run resolves the stale deployed copy and proves nothing | H | Every pre-redeploy run carries `CORE_TEST_SUBJECT_MODE=source-store` |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |

### Phase 1: Document-level fallback in `ss_cmd_next` [COMPLETED]

**Goal**: `next` drives a wholly content-keyed document, and nothing else changes.

**Tasks**:
- [x] After `milestone_ids` is populated, compute one document-level boolean with a single `jq`
      call comparing the declared slice-id set against the `milestone_ids` set — never per
      milestone, never inside either loop. *(completed: also guards the pre-existing empty-`roadmap_milestones` D5 case onto the milestone-walk branch, not the fallback — see Deviations)*
- [x] True: run the existing `for mid in "${milestone_ids[@]}"` loop textually unchanged (this is
      what keeps milestone-keyed and mixed documents byte-identical). *(completed)*
- [x] False: iterate `.slices[]` in document array order (mirroring the existing `mapfile -d ''`
      + `jq -j` idiom), `echo "NEXT ${id} declared=yes state=${state:--}"` for the first entry
      whose `state` is not `merged`, `return 0`. Every slice `merged` falls through to the
      existing bare `return 0` with no output. *(completed)*
- [x] Extend the function's docstring in place with the array-order fallback rule, in the
      permitted order vocabulary. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The edit is confined to one function in one file with its output format
unchanged, and the selector over this phase's declared path set returns
`test-slice-greenness.sh`, `test-slice-series.sh`, `test-suite-selection-dual-copy.sh`, run as
`CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-greenness.sh,test-slice-series.sh,test-suite-selection-dual-copy.sh`.

**Scope Hypothesis**: `ss_cmd_next` is expected at `agent-system/extensions/git/scripts/slice-series.sh:1179-1212`
with its docstring at `1172-1178` (measured at authoring); confirm by `grep -n 'ss_cmd_next'` at
HEAD before editing rather than trusting these numbers.

**Files to modify**:
- `agent-system/extensions/git/scripts/slice-series.sh` - one guard boolean, one conditional
  array-order pass, docstring extension

**Verification**:
- The three selected suites above pass under `CORE_TEST_SUBJECT_MODE=source-store` (the true read;
  a default run resolves the stale deployed copy).
- `grep -nEi 'score|weight|rank|fan.?out|topolog' <the edited script> | grep -v '^[0-9]*:#'` is
  empty.
- A hand-built content-keyed document yields `NEXT <first-unmerged-id> declared=yes`; a
  milestone-keyed one yields exactly what it did before the edit.
- Deployed-vs-source drift is expected red from this phase's commit onward and is deferred by name
  to Phase 4, not asserted here.

---

### Phase 2: Correct STEP 5's `declared=no` prose [COMPLETED]

**Goal**: the branch text states what `declared=no` means once the fallback exists.

**Tasks**:
- [x] Rewrite the `declared=no` bullet's prose only: it now means this one milestone has no
      matching slice AND the document holds at least one slice id matching some other open
      milestone (which is why the fallback did not engage) — not that the series has run out of
      slices. A fresh STEP 4 draft addressing that one milestone, not necessarily the whole
      series, is what continuing needs. *(completed)*
- [x] Leave the `declared=yes` and "prints nothing" bullets untouched; update item 2's preamble
      description of what `next` selects by only if it would otherwise read as
      milestone-order-only. *(completed)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: The edit is confined to prose in one markdown command file with no
executable surface, and the selector over this phase's declared path set returns
`test-batch-admission-lib.sh`, `test-orchestrate-build-dispatch.sh`, `test-slice-series.sh`, run
as `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-series.sh`.

**Scope Hypothesis**: the three `next` branches are expected at
`agent-system/extensions/git/commands/slice.md:791-805`, with the `declared=no` bullet at
`800-802` (measured at authoring); confirm by `grep -n 'declared=no'` at HEAD before editing.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - STEP 5 item 2's `declared=no` bullet

**Verification**:
- Diff read-through confirms every changed hunk lies inside the `declared=no` bullet's prose; the
  `declared=yes` and "prints nothing" bullets are byte-identical.
- The three selected suites above pass under `CORE_TEST_SUBJECT_MODE=source-store`, including
  `test-slice-series.sh`'s existing static assertions over `commands/slice.md`.

---

### Phase 3: Suite coverage for both paths [COMPLETED]

**Goal**: the fallback and the unchanged milestone-keyed path are both pinned by tests.

**Tasks**:
- [x] Add cases in place at the end of the existing `next` block, before the static
      ranking-vocabulary assertion, reusing `make_repo` / `base_doc` / `write_state_json`:
      (a) content-keyed document, one `merged` + one unmerged slice -> `NEXT` names the unmerged
      one, `declared=yes`; (b) the same document with `roadmap_milestones` reordered -> answer
      unchanged (selection comes from document order); (c) content-keyed, every slice `merged` ->
      no output, exit 0; (d) **mixed** document (one slice id equal to an open milestone id, one
      content-keyed) -> the milestone loop still runs end-to-end and still reproduces a
      `declared=no` outcome, pinning the rejected per-milestone reading out. *(completed: spot-checked both discriminations by hand -- (a)-(c) fail when Phase 1's fallback is fully reverted; (d) fails specifically under a hand-built rejected-reading mutant that falls back per-milestone inside the loop, confirming it discriminates the adopted design from the rejected one, not merely feature-presence)*
- [x] Re-run every existing milestone-keyed `next` case unchanged; none may be edited. *(completed: all pre-existing cases pass unchanged, including the empty-roadmap_milestones D5 case)*

**Timing**: 1 hour

**Depends on**: 1, 2

**Verification Tier**: local

**Tier Justification**: The edit is confined to one test file, and the selector over this phase's
declared path set returns `test-slice-greenness.sh`, `test-slice-series.sh`,
`test-suite-selection-dual-copy.sh`, run as
`CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-greenness.sh,test-slice-series.sh,test-suite-selection-dual-copy.sh`.

**Scope Hypothesis**: the `next` block is expected at
`agent-system/extensions/git/scripts/tests/test-slice-series.sh:1356-1533` with the static
ranking-vocabulary assertion at `1535-1543` (measured at authoring); confirm by
`grep -n 'ranker_hits'` at HEAD before inserting.

**Files to modify**:
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - four new cases in the
  existing `next` block

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`
  exits 0 with `0 failed` and a strictly higher `Results: N passed` count than at this phase's
  start (the env override is the true read; the suite resolves its subjects `deploy-tree-first`,
  so a default run would test the stale deployed copies).
- Each new case fails when the Phase 1 guard is reverted by hand — spot-check at least (a) and
  (d), the two that discriminate the adopted reading from the rejected one.
- Deployed-vs-source drift stays deferred by name to Phase 4.

---

### Phase 4: Redeploy and close [COMPLETED]

**Goal**: the deployed tree matches the source store and the verification obligation is
discharged at the right scope.

**Tasks**:
- [x] Redeploy under the bounded-wait idiom: `timeout 540 bash .claude/scripts/deploy-headless.sh`
      with the Bash tool `timeout` parameter raised to 600000. *(deviation: altered — deploy landed (`RESULT=landed_verify_red`) and this task's three source-store files are confirmed byte-identical to their deployed mirrors, but `verify-deploy.sh`'s own context-budget-lock gate (#20) stays red on `skills/skill-orchestrate/SKILL.md`'s pre-existing, already-committed ceiling overage — unrelated to this task, deferred to the once-per-batch close per the Batch Gate Deferral directive, recorded via issue-record.sh)*
- [x] Re-run `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` with no env
      override — post-redeploy, `deploy-tree-first` now resolves the fresh copies, so this is the
      deployed-tree confirmation. *(completed: 133 passed, 0 failed)*
- [x] Run the scoped touched-path check over the three declared source-store paths
      (`bash .claude/scripts/verify-touched.sh <the three paths>`), record its verdict, and state
      explicitly that the complete gate set is deferred to the orchestration close. *(completed: 5 suites selected, 0 failed, 0 owed, 0 no-suite-by-class; the full gate set remains deferred to the once-per-batch orchestration close, never forgiven)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration claim for `deploy-headless.sh`

**Verification**:
- `deploy-headless.sh` completes within the bounded wait and the deploy-freshness warning clears.
- The suite passes against the deployed tree with no env override, and the deployed-vs-source
  drift gate deferred from Phases 1-3 is clean here.
- The scoped touched-path check over the three source-store paths is green, with the complete
  gate set deferred by name to the orchestration close.

## Testing & Validation

- [ ] `test-slice-series.sh` exits 0 with `0 failed` from both the source store (pre-redeploy,
      `CORE_TEST_SUBJECT_MODE=source-store`) and the deployed tree (post-redeploy, unset).
- [ ] A wholly content-keyed document is driven; a milestone-keyed document's `next` output is
      byte-identical to pre-change; a mixed document still reaches `declared=no`.
- [ ] No banned ranking vocabulary appears in the changed script outside comment-only lines.
- [ ] `grep` confirms `next` gained no git resolution and no durable write.

## Rollback/Contingency

Each phase is a single-file, independently revertible commit. The guard is additive, so reverting
Phase 1 and redeploying restores today's exact milestone-walk behaviour with no document
migration to undo.

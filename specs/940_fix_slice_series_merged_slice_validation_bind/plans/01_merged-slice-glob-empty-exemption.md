# Implementation Plan: Task #940

- **Task**: 940 - Fix the slice-series merged-slice validation bind
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/940_fix_slice_series_merged_slice_validation_bind/reports/01_merged-slice-validation-bind.md
- **Artifacts**: plans/01_merged-slice-glob-empty-exemption.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: general
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Close the 25/26/29 validation bind by exempting a slice whose **durable** state is `merged` from
`ss_check_assignment_and_globs`'s zero-hit `25 glob_empty` refusal, disclosed by an
always-printed note in the `not_landing_degraded=` mould. Remedy A only — research reproduced
that remedy B passes `check` but leaves `build` in a silent exit-0 `waiting` stall, and would
need three coordinated edit sites to avoid it. Two prose corrections ship alongside, because
`commands/slice.md` STEP 6 currently tells the operator to do the thing that refuses 26.

### Research Integration

The report establishes the edit site (`slice-series.sh:1428-1443`), the in-repo precedent (the
`notland` branch in that same loop plus `ss_print_degraded_notes`), that `build` already handles a
declared merged slice correctly at `:3154` and `:3209-3213` so no second edit site is needed, and
that the exemption must key on the **durable document** rather than the candidate —
`ss_check_locked_slice_paths` never compares a candidate's `state` against the durable document,
so candidate-keying would let a re-drafted candidate lose the exemption and reopen the bind by a
different door. Absent durable document fails closed (no exemption), matching that function's
existing guard style.

No prior plan. No `roadmap_path` supplied in this dispatch; no roadmap consultation performed.

**Non-goals**: `narrow`'s own output (it strips a merged id from the remaining slice's
`depends_on`, producing configuration 3, which still refuses 29 — follow-up, see Risks); a
`context/patterns/` note for the "accurate declaration with nothing left to match" pattern; and
any remedy-B change to `ss_check_depends_on`, `build`'s `dstate` filter, or `status`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Durable document absent/unreadable leaves exemption undefined | H | M | Fail closed, matching `ss_check_locked_slice_paths`'s own `return 0` guards: no durable document means no exemption and the existing 25 refusal stands. An untracked series has no legitimately merged slice. |
| New `kind` value breaks the 23/24 partition | H | M | Treat `slice_merged` as an ordinary slice owner everywhere `kind` is consulted for assignment; only the zero-hit 25 branch discriminates. |
| `narrow` still emits the unvalidatable configuration | M | H | Out of scope; file a follow-up to have `narrow` retain a durable-merged slice rather than omit it (composes with this fix, needs no remedy-B change). |
| Doc-sync pin in `test-slice-series.sh` keyed on `slice.md` STEP 6 text | M | M | Phase 2 reruns its own measured suite set after the prose edit. |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |

Phases 1 and 2 own disjoint files and carry no ordering edge between them; they may run in
parallel.

### Phase 1: Durable-keyed merged-slice exemption and its coverage [COMPLETED]

**Goal**: `check` stops refusing 25 for a durable-merged slice whose globs match zero paths, with
the exemption disclosed and covered by two tests.

**Tasks**:
- [x] Factor `ss_check_locked_slice_paths`'s durable-path derivation (`:1600-1606`) into a small
      shared helper in the same file; re-point that function at it (no behavior change). *(completed: `_ss_durable_doc`)*
- [x] Extend the glob-table `jq` pass in `ss_check_assignment_and_globs` to emit a third `kind`
      value for a slice the **durable document** records as `merged`, resolved through that
      helper. Candidate `state` is never the source. *(completed: `slice_merged`, via `_ss_durable_merged_ids_json` passed as `--argjson merged`)*
- [x] Treat the new `kind` as an ordinary slice owner in the assignment/partition logic feeding
      refusals 23 and 24; discriminate only in the zero-hit loop at `:1428-1443`. *(completed)*
- [x] Skip the `25 glob_empty` refusal for that `kind`, accumulating a disclosure entry instead,
      in the shape `SS_NOTLAND_DEGRADED` uses. *(completed: `SS_MERGED_GLOB_EXEMPT`)*
- [x] Print one line per exempted zero-hit glob from an always-called printer alongside
      `ss_print_degraded_notes`, reached from both `ss_cmd_check` and `ss_cmd_build`. *(completed: `ss_print_merged_exempt_notes`, `merged_slice_glob_exempt=` line)*
- [x] Update the `25 glob_empty` entry in the exit-code table (`:569-574`) to name the
      merged-slice exemption beside the existing `old_path_claims` exemption, and extend
      `ss_check_assignment_and_globs`'s doc comment. *(completed)*
- [x] Add the narrow-contrast test beside the existing `glob_empty` case
      (`test-slice-series.sh:369-375`): same fixture, `.slices[0].state = "merged"` plus a durable
      document at `specs/.orchestration/slices/<series_id>.json` recording it merged; assert exit
      0 where the case above it asserts 25. *(completed: plus a fail-closed case -- a candidate claiming merged with no durable document still refuses 25)*
- [x] Add the end-to-end bind regression: a fixture repo with slice A's content already in the
      base/target commit and slice B's only in the work commit, durable document declaring A
      merged and B open with `depends_on: ["A"]`. Assert `check` exits 0 **and** `build` reports
      the open slice built rather than `waiting`. The build half is what fails remedy B; it is not
      optional. Adapt `records/three-way-bind-probe.sh` — the suite's own `make_repo`/`base_doc`
      helpers cannot produce this shape, since both put every slice's content in the work commit.
 *(completed: `make_bind_repo`/`bind_doc` helpers; both halves asserted)*
**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-delivery-cause-report.sh,test-please-grant.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-state-write-roadmap-regen.sh,test-suite-selection-dual-copy.sh` — the selector's measured output over this phase's whole declared path set, invoked against the source store because `verify-touched.sh` resolves the deployed mirror first and would prove nothing about an undeployed source-store edit.

**Scope Hypothesis**: one edit site in `ss_check_assignment_and_globs` plus one extracted helper, no second site in `build`/`status`, and a 340-pass/0-fail suite baseline. Confirm by measuring the suite at HEAD before editing and by grepping for every other reader of the glob table's `kind` field.

**Files to modify**:
- `agent-system/extensions/git/scripts/slice-series.sh` - durable-path helper, third `kind`
  value, zero-hit exemption, disclosure printer, exit-code table entry, doc comment
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - narrow-contrast case and
  end-to-end bind regression

**Verification**:
- The eight-suite source-store run named in Tier Justification passes, with both new cases
  present and passing.
- Deployed-vs-source comparison gates 3, 5 and 13 are **deferred by name to Phase 3** — this
  phase's committed source-store edit turns them red by construction, and no clean pass on them
  is claimable before the redeploy lands.

---

### Phase 2: Correct the two prose surfaces that document the old behavior [COMPLETED]

**Goal**: STEP 6 stops directing the operator into refusal 26, and the repair-direction standard
carries the merged-slice carve-out.

**Tasks**:
- [x] Correct `commands/slice.md` STEP 6's claim that `check` "never refuses any of these three"
      (line 822): dropping a merged id whose dependent still declares it refuses 26. Invert the
      guidance to **keep** a merged slice declared, since the exemption now makes that the
      passing configuration. *(completed: also corrected the same claim where the D9 "re-derive, never rebase" subsection repeats it in the same declared file)*
- [x] Add a one-sentence carve-out at `repo-level-declarations.md:778-787`, where the repair
      direction for `25 glob_empty` is stated as "always fixed at the candidate level, by
      narrowing `paths`" — still true for a `proposed` slice, now incomplete for a merged one. *(completed)*
- [x] Review `repo-level-declarations.md`'s registration descriptions against the amended text
      and record a stated conclusion for each. Its `index-entries.json` `summary` itself asserts
      "a glob_empty or path_in_two_slices refusal is fixed at the candidate" — read that sentence
      against the new carve-out and decide. A grep of `agent-system/extensions/core/README.md`
      found no row for this file: re-confirm and record "no row exists". If a row is found
      contrary to that grep, it is outside this phase's declared scope — record a follow-up
      rather than editing an undeclared path. *(completed: `summary` left unedited -- its "fixed at the candidate" clause stays accurate as the general rule the carve-out qualifies; core README re-confirmed to carry no row)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to reconcile the source
      `index-entries.json` `line_count` (1327 at authoring time) that this phase's doc edit moves.
      The regenerator is already deployed and writes to the source store, so it runs here rather
      than waiting for Phase 3.
 *(completed: 1327 -> 1332, the only change in the file)*
**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-roadmap-command-registration.sh,test-slice-greenness.sh,test-slice-series.sh` — the selector's measured output over this phase's whole declared path set; a doc-sync pin on `slice.md`'s text and the `index-entries.json` schema/line-count checks are the only ways a prose edit here breaks anything.

**Scope Hypothesis**: two prose edits plus one regenerated metadata file, with no doc-sync pin asserting the exact STEP 6 sentence and no core README row for `repo-level-declarations.md`. Confirm by grepping the suite corpus for the sentence before editing and by rerunning the twelve suites after.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - STEP 6 correction
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - carve-out sentence
- `agent-system/extensions/core/index-entries.json` - regenerated `line_count`; `summary` review

**Verification**:
- The twelve-suite source-store run named in Tier Justification passes.
- `git diff` on `index-entries.json` shows only the `line_count` change (plus any `summary` edit
  this phase deliberately made).
- Deployed-vs-source comparison gates 3, 5 and 13 are **deferred by name to Phase 3**, same
  reason as Phase 1.

---

### Phase 3: Redeploy and close [COMPLETED]

**Goal**: The deployed `.claude/` mirror carries the edits, and the drift gates Phases 1 and 2
deferred are discharged.

**Tasks**:
- [x] Regenerate the deployed tree (`bash .claude/scripts/deploy-headless.sh`, or the extension
      picker's reload/regenerate entry). *(completed: RESULT=landed_verify_clean)*
- [x] Confirm `diff -q` equality between each edited source file and its deployed mirror
      (`.claude/scripts/slice-series.sh`, `.claude/scripts/tests/test-slice-series.sh`,
      `.claude/commands/slice.md`). *(completed: all four EQUAL, including repo-level-declarations.md)*
- [x] Run the scoped touched-path check over the two prior phases' declared paths and record the
      verdict.
 *(completed: 18 suites, 18 passed / 0 failed, 0 owed, exit 0)*
**Timing**: 0.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration claim; this phase declares no real source file

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-series.sh agent-system/extensions/git/scripts/tests/test-slice-series.sh agent-system/extensions/git/commands/slice.md agent-system/extensions/core/context/standards/repo-level-declarations.md` passes — the scoped touched-path check that discharges this phase's own in-dispatch obligation under `/orchestrate`.
- Deployed-vs-source comparison gates 3, 5 and 13 are now discharged here, no longer deferred.
- The complete gate set remains owed once per orchestration invocation and is explicitly deferred
  to the orchestration close, not invoked independently as this phase's own criterion.

## Testing & Validation

- [x] Narrow-contrast case: the existing `glob_empty` fixture with the slice durable-recorded
      `merged` exits 0 where the case above it exits 25. *(verified)*
- [x] End-to-end bind regression: `check` exits 0 **and** `build` reports the open slice built,
      not `waiting`. *(verified)*
- [x] The full existing suite still passes at its measured HEAD baseline (reported as 340/0 by
      research; confirm at HEAD rather than assuming). *(verified: 340/0 confirmed at HEAD before editing; 343/0 after, exactly the three new cases)*
- [x] The disclosure line appears in both `check` and `build` output for an exempted glob. *(verified)*
- [x] A candidate declaring `state: "merged"` with no durable document still refuses 25.
 *(verified: covered by its own suite case)*
## Artifacts & Outputs

The edited files each phase declares above, plus the regenerated deployed `.claude/` mirror.

## Rollback/Contingency

Each phase commits separately and the change is additive within one function plus one helper, so
reverting Phase 1's commit restores the prior refusal exactly. If the durable-keyed variant does
not pass the suite (research verified only the candidate-keyed prototype), fall back to
candidate-keying rather than abandoning the fix — a candidate falsely claiming merged is already
skipped by `build` today, so that hazard is not new.

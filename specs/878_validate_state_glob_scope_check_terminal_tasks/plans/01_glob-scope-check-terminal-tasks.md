# Implementation Plan: Task #878

- **Task**: 878 - Extend validate-state.sh's glob-shaped file_scope check so terminal tasks are not structurally invisible to it
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None (sibling task 884 declares the same validator in its own file_scope -- shared territory, see Risks)
- **Research Inputs**: specs/878_validate_state_glob_scope_check_terminal_tasks/reports/01_glob-scope-check-terminal-tasks.md
- **Artifacts**: plans/01_glob-scope-check-terminal-tasks.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Check 11 of `validate-state.sh` scans only non-terminal `active_projects`, so a terminal task's
malformed `file_scope` entries are structurally invisible to it and its PASS line asserts a
universal negative it never tested. The fix widens the scan to the full `active_projects`
population, adds a distinct WARN text for terminal findings (whose downstream consequence differs
from the non-terminal one), and names the scanned population at both exits so a PASS can never be
read as covering more than it did. Two regression fixtures and a redeploy close it out; scope is
two source-store files plus the deploy.

### Research Integration

The report settles the question the description deferred: the narrowing is an inherited filter,
not a cost decision -- Check 11's comment gives population-consistency with Checks 8/9/10 as its
sole rationale, and each of those narrowings rests on a subject-specific reason that does not
transfer to a well-formedness check. Its Recommendations 1-6 become this plan's phases. Two of
its decisions shape Phase 1 most: the scope statement must ride `log_pass` (there is no info
channel, and every `log_warn` increments `WARNINGS`, which would make `--strict` exit 1 forever
against every store), and terminal findings need their own WARN text (the existing message's
stated consequence -- invisibility to dispatch-time collision detection -- is false for a
finished task).

### Premise Re-Validation

- **Line anchors `:173`, `:1101`, `:1155`**: re-read live in the source-store validator; all
  three resolve exactly as the description states. **Unchanged and accurate.**
- **Source store is the edit target**: confirmed. Both target files exist under
  `agent-system/extensions/core/scripts/` and are byte-identical to their deployed mirrors today
  (`diff -q` clean), so extension `core`'s reported staleness lies in some other core file.
  **Unchanged and accurate.**
- **The 306-entry figure and the Check 11 PASS over it**: not re-derived at plan time -- it lives
  in an external repository and the light tier does not re-verify a report's findings. The report
  re-derived it from git history and reproduced the PASS verbatim. **Confirmed by the report**,
  not by this dispatch.
- **"Presumably a deliberate cost or noise decision"**: **superseded by the report's finding** --
  no cost or noise argument for the narrowing exists anywhere in the file.

## Goals & Non-Goals

**Goals**: Check 11 scans all of `active_projects`; both exits name the population scanned and
the archive population no check covers; terminal findings carry a WARN text whose consequence
actually applies; two fixtures assert the new behaviour, gated against a pre-change validator;
the `--strict` documentation at `:1101` and its stale caller enumeration are corrected; source
store and deployed tree are byte-identical afterwards.

**Non-Goals**: closing the archive-mode gap (a Check A7 over
`archived_projects`/`completed_projects`); the stale "3 of 249" figure in
`context/patterns/file-footprint-overlap.md`; any change to `orchestrate-predispatch-review.sh`
Class G; any change to Check 11's WARN-only base-mode posture or PROMOTION CRITERION paragraph.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Sibling 884 declares the same validator in its `file_scope` and is dispatched this cycle on this tree | H | M | Re-read the file immediately before each edit; stage only this task's own hunks with an explicit file list, never a directory or glob `git add`; never run `git-snapshot.sh` in its reverting default mode. A foreign modification there is 884's in-flight work -- stop and report. |
| Changing the existing non-terminal WARN text breaks its fixture and Class G parity | M | M | That text is kept verbatim; only a new, separate terminal message is added. |
| New fixtures silently resolve against a stale deployed validator and fail spuriously | M | M | Gate them on a new `resolve_content_gated` token unique to the changed validator, per the file's own `Check A6` precedent. |
| Plan-time reliance on the `--strict` caller enumeration, found stale once already | L | M | Re-run the grep at implementation time rather than trusting the comment or the report's list. |

## Decisions

1. **Option (a) widened, with option (b)'s scope statement discharged as a property of the
   widened output.** The description framed these as alternatives; the measured cost evidence (5
   new findings across 27 stores, +2 ms on 9.7 MB) says the superset is correct and nearly free,
   and (a) alone would replace one ambiguity with a subtler one -- a PASS would then mean "none
   among `active_projects`", silently excluding a 7,027-entry archive a live consumer reads. Pure
   (b) is rejected: against the reconstructed state it would have reported, accurately, "none
   among 83 non-terminal tasks" over all 306 entries -- honest, and still blind.
2. **Phase boundaries rest on ordering edges only.** Phase 2's fixtures cannot precede Phase 1
   (their content gate keys on a token only the changed validator carries); Phase 3's
   byte-identity confirmation cannot precede both edits. No boundary here is thematic.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

### Phase 1: Widen Check 11 and name its population [COMPLETED]

**Goal**: Check 11 scans all of `active_projects`, distinguishes terminal from non-terminal
findings in its WARN text, and states its own population at both exits.

**Tasks**:
- [x] Re-read the validator and check `git status --short` / `git log -1 --oneline` on that path
      before touching it (sibling 884 shares this file this cycle). *(completed: tree clean on both target paths, last commit there was an unrelated earlier change)*
- [x] Drop the non-terminal filter from Check 11's jq program (remove the `def is_terminal` line
      and the `$nonterm` binding, iterate the full population), carrying each finding's status or
      a derived `terminal` boolean into the finding object beside `project_number` and `entry`. *(completed)*
- [x] Keep the existing non-terminal WARN text **verbatim** -- its fixture greps it literally and
      it is deliberately parallel to Class G's message. *(completed)*
- [x] Add a second WARN text for terminal findings naming the consequence that applies: the entry
      is read by `lib/milestone-maturity-lib.sh`'s `milestone_maturity_member_file_scope` and
      passes through `_mml_resolve_renames`'s exact-match substitution unrewritten. Retain the
      literal substring `file_scope` so it stays inside `commands/task.md`'s advisory grep. *(completed)*
- [x] Replace the PASS text with a form stating the non-terminal and terminal entry counts
      scanned and, explicitly, that `specs/archive/state.json`'s
      `archived_projects`/`completed_projects` are covered by no check. Model the wording on
      Check 10's existing PASS. Emit via `log_pass`, never `log_warn`. *(completed)*
- [x] Extend the `... and N more` line the same way, so the population travels with a
      findings-present verdict too. *(deviation: altered -- also added a leading summary WARN line so the scope statement travels with findings-present verdicts below the display cap, not only truncated ones)*
- [x] Correct `:1155`'s comment: replace the `Same non-terminal population as Check 8/9/10.`
      clause with the subject-specific-reasons finding, the measured widening cost, and the named
      downstream consumer. Leave the PROMOTION CRITERION paragraph verbatim. *(completed)*
- [x] Correct `:173`'s summary bullet so header and check agree on population. *(completed)*
- [x] Correct `:1101`: its parenthetical labels the `--strict` *flag* as though it were Check 11
      -- point it at the `--strict` section instead. Re-run the caller grep now and refresh the
      stale four-caller enumeration to the live call sites, stating its conclusion (no live caller
      passes `--strict`) as re-verified with the corrected list. Note the one behavioural
      consequence: a store carrying historical terminal globs now exits 1 under `--strict` where
      it previously exited 0. *(completed: caller enumeration refreshed to 4 production + 3 test call sites)*
- [x] Confirm without editing that the D5 enumeration and the exit-code note remain accurate. *(completed: both confirmed accurate, no edit needed)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The edit is confined to one script with no externally visible signature
change, and `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-baseline-lib.sh,test-init-specs.sh,test-lint-roadmap-batch-proposals.sh,test-migrate-roadmap-next-to-state.sh,test-migrate-roadmap-to-milestones.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-suggest-next-batch.sh,test-roadmap-command-registration.sh,test-specs-artifact-corpus.sh,test-update-task-status.sh,test-validate-state.sh`
-- the selector's own output over this phase's declared path set -- covers every suite reading
this validator's behaviour, run against the source store because the edit is not yet redeployed.

**Scope Hypothesis**: Asserts five comment/line anchors in one file (summary bullet, `--strict`
cross-reference, check declaration, D5 enumeration, exit-code note), that exactly one fixture
greps the existing non-terminal WARN text literally, and that `log_pass`/`log_warn`/`log_fail`
are the script's only output channels. Confirm each by reading the file at HEAD before editing --
the anchors may have shifted if 884 has already committed here.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-state.sh` - widened Check 11 population, second
  WARN text, population-naming PASS and `... and N more` lines, three comment corrections.

**Verification**:
- The selected source-store suite run above passes, `test-validate-state.sh` green.
- `bash agent-system/extensions/core/scripts/validate-state.sh specs/state.json` exits 0 and its
  Check 11 PASS names both populations and the archive exclusion.
- A deployed-vs-source drift gate is **not** asserted here: this phase's committed source-store
  edit deliberately turns it red until redeploy. Deferred by name to Phase 3.

---

### Phase 2: Regression fixtures [COMPLETED]

**Goal**: Two fixtures make the new behaviour falsifiable, gated so they cannot resolve against a
pre-change validator.

**Tasks**:
- [x] Add the fixture the task requires: a store with a **terminal** (`status: "completed"`) task
      carrying a trailing-asterisk `file_scope` entry (e.g. `tests/test_foo.py*`) plus a
      non-terminal control. Assert the terminal WARN fires, the control draws the non-terminal
      message verbatim, and base-mode exit stays 0. *(completed)*
- [x] Add a `--strict` assertion over that fixture: exit 1 under `--strict`, 0 without. *(completed)*
- [x] Add the companion fixture: zero glob entries across a mixed terminal/non-terminal
      population, asserting the PASS text names both counts and the archive exclusion and exits 0
      under `--strict`. This makes the scope-statement half falsifiable rather than cosmetic. *(completed)*
- [x] Gate both on a **new** `resolve_content_gated` token unique to the changed validator -- a
      distinctive substring of the new scope-statement text -- per the `Check A6` precedent. Do
      not reuse the existing `"Check 10" "Check 11"` gate. *(completed: new C11WIDE_VALIDATOR gate on two tokens unique to the widened validator; verified it resolves to the source-store copy and SKIPS against a pre-change one)*
- [x] Confirm the existing Check 10 terminal-exclusion fixture needs no change (it scopes to
      Check 10 only). *(completed: confirmed, no change needed)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: The edit is confined to one test file, and `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-cycle-plan.sh,test-roadmap-command-registration.sh,test-specs-artifact-corpus.sh,test-validate-state.sh`
-- the selector's own output over this phase's declared path set -- covers it, run against the
source store because the edit is not yet redeployed.

**Scope Hypothesis**: Asserts two new fixtures plus one `--strict` assertion, and that
`resolve_content_gated`'s source-store-first candidate order resolves to the Phase 1 validator
once the new gate token exists. Confirm by reading `resolve_content_gated` at HEAD and, after
writing the gate, by checking which candidate the fixture actually selected rather than assuming
source-store won.

**True-read mechanism (pre-redeploy)**: these fixtures name a subject whose content would
otherwise resolve from the deployed `.claude/**` tree, and Phase 1's source-store edit has already
landed. The declared mechanism is **source-store resolution**: the new gate token exists only in
the Phase 1 validator, so `resolve_content_gated` selects the source-store copy and the deployed
copy cannot satisfy the gate. Verify that this is what happened rather than assuming it.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` - terminal-glob fixture plus
  its strict-mode assertion, glob-free scope-statement fixture, new content gate.

**Verification**:
- The selected source-store suite run above passes, both new fixtures green.
- Locally reverting Phase 1's validator change makes the new fixtures skip on the gate rather
  than pass, confirming the gate discriminates.
- The deployed-vs-source drift gate stays deferred by name to Phase 3, as in Phase 1.

---

### Phase 3: Redeploy and confirm byte-identity [COMPLETED]

**Goal**: The deployed tree carries the change and is byte-identical to the source store.

**Tasks**:
- [x] Run `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool's `timeout`
      parameter raised to 600000, per the bounded-wait idiom. *(completed: RESULT=landed_verify_clean)*
- [x] `diff` the source-store and deployed copies of both `scripts/validate-state.sh` and
      `scripts/tests/test-validate-state.sh`; confirm zero output on each. *(completed: both diffs produced zero output)*
- [x] Re-run `bash .claude/scripts/tests/run-all.sh --only test-validate-state.sh` against the
      now-current deployed mirror and confirm the fixtures pass there too. *(completed: run-all.sh mode=deployed, 1 passed 0 failed)*
- [x] Confirm the deployed-vs-source drift gate deferred from Phases 1 and 2 is now green. *(completed: green inside deploy-headless.sh's own verification pass; scoped discharge via verify-touched.sh, 11 suites, 0 owed)*

**Timing**: 0.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration claim: `deploy-headless.sh` regenerates the entire
  deployed `.claude/**` tree.
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration.

**Verification**:
- `deploy-headless.sh` exits 0 and both `diff` invocations produce no output.
- This phase's own in-dispatch obligation is the scoped touched-path check
  (`bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/validate-state.sh agent-system/extensions/core/scripts/tests/test-validate-state.sh`),
  meaningful now that the redeploy has landed. The complete gate set is **deferred to the
  orchestration close** (the once-per-invocation batch gate stage), not run independently here.

---

## Testing & Validation

- [x] The terminal-glob fixture fires the terminal WARN, draws the non-terminal message verbatim
      on its control, exits 0 in base mode and 1 under `--strict`. *(verified)*
- [x] The glob-free fixture's PASS names the non-terminal count, the terminal count, and the
      archive exclusion, and exits 0 under `--strict`. *(verified: PASS reads "scanned 1 non-terminal and 2 terminal ... covered by no check", exit 0 under --strict)*
- [x] Both new fixtures skip (not pass) when gated against a pre-change validator. *(verified: a scratch harness carrying the pre-change validator SKIPS both blocks on the gate)*
- [x] `bash .claude/scripts/validate-state.sh specs/state.json` exits 0 against this repo's live
      store (re-measure the glob count at HEAD rather than carrying the report's figure). *(verified: exit 0; re-measured at HEAD -- 0 glob entries across 353 non-terminal and 486 terminal file_scope entries)*
- [x] Source-store and deployed copies of both files are byte-identical after redeploy. *(verified: both diffs produced zero output after the redeploy)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/validate-state.sh` (modified)
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` (modified)
- Regenerated deployed `.claude/**` tree and rewritten `.claude-extensions.json`
- `specs/878_validate_state_glob_scope_check_terminal_tasks/summaries/01_glob-scope-check-terminal-tasks-summary.md`

## Rollback/Contingency

Each phase commits its own file, so reverting is a per-file `git revert` of the phase commit plus
a redeploy. No step here discards uncommitted work; if a rollback becomes necessary, take the
snapshot first per `context/contracts/recovery.md`'s rollback rung. The change is WARN-only in
base mode, so a partial landing degrades to the status quo -- with one exception: a store
carrying historical terminal globs exits 1 under `--strict` after Phase 1, so if an unexpected
`--strict` caller surfaces, revert Phase 1 rather than suppressing the new findings.

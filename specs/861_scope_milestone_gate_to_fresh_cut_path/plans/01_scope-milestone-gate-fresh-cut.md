# Implementation Plan: Task #861

- **Task**: 861 - Scope milestone gate to fresh-cut path
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None
- **Research Inputs**: specs/861_scope_milestone_gate_to_fresh_cut_path/reports/01_scope-milestone-gate-fresh-cut.md
- **Artifacts**: plans/01_scope-milestone-gate-fresh-cut.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`/slice`'s STEP 1 maturity gate (both grains) STOPs unconditionally on `refuse`, before STEP 2's
in-flight-series detection is ever reached, so an already-cut series cannot be pushed, opened,
marked merged, or retargeted whenever the first non-closed milestone is immature. The fix adopts
SCOPE item 1's **second** option — scope the gate to STEP 2's `**Otherwise**` branch — chosen
over moving the detection earlier because it needs no duplicate in-flight-series scan and leaves
STEP 1's existing check order intact (SCOPE item 2). STEP 1 still computes and prints the
identical verdict, message, per-member report, and route line, recording the verdict instead of
stopping and falling through into the shared work-ref/remote resolution block. The STOP moves
downstream of STEP 2's item-1 detection, firing on every fresh-target path and on no continue
path. Research Recommendations 1, 3, and 4 are followed; its rejected alternative (relocating the
detection) was considered and not taken.

**Edit territory** (source store, resolved from `.claude-extensions.json`'s
`.extensions.git.source_dir`): `agent-system/extensions/git/commands/slice.md` and
`agent-system/extensions/git/scripts/tests/test-slice-series.sh`. Out of scope and unedited:
`milestone-maturity-lib.sh`, `goal_maturity_evaluate`/`milestone_maturity_evaluate`, and
`slice-series.sh` — none implements the admission gate.

### Premise Re-Validation (carried figures, re-derived this dispatch)

All three extracted lines confirmed against live source, not inferred:
- `.extensions.git.source_dir` resolves to `/home/benjamin/.config/nvim/agent-system/extensions/git` — **confirmed** (`jq` read of `.claude-extensions.json`).
- The unconditional STOP text "Still **STOP** — no partial proposal, no continuation to STEP 2."
  occurs at `commands/slice.md:160` (goal grain) and `:189` (milestone grain); STEP 2's heading is
  at `:230` and its `**If "continue ..." was chosen**` arm at `:290` — both strictly downstream.
  **Confirmed unchanged.**
- `milestone_maturity_candidate()`'s body is the quoted `jq ... | head -1` verbatim.
  **Confirmed unchanged.**

### Decision on the UX residual the research flagged

STEP 2's question is NOT made unconditionally reachable. The new STOP fires at two points inside
STEP 2, both AFTER item 1's detection has already run (so nothing is duplicated): (a) right after
item 1 when the verdict is `refuse` and no in-flight series candidate was found, before
`AskUserQuestion`; (b) in the `**Otherwise**` branch when a continue candidate existed but a
fresh target was chosen anyway. One shared `admission_verdict` variable serves both grains,
structurally preventing the goal/milestone asymmetry (SCOPE item 3).

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: Re-scope the admission gate in commands/slice.md [COMPLETED]

**Goal**: STEP 1 records the maturity verdict and prints everything it prints today without
stopping; the STOP moves into STEP 2, binding only paths that lead to a fresh cut.

**Tasks**:
- [x] Replace the goal-grain `refuse` STOP with: print `$GOAL_MATURITY_MESSAGE` and the
      clause-selected route line exactly as today, then set `admission_verdict="refuse"` and
      record the rendered text; fall through into the shared work-ref/remote block. *(completed)*
- [x] Apply the identical transformation to the milestone-grain `refuse` branch, preserving the
      headline, the verbatim `milestone_maturity_member_report` lines, and the clause route table
      unchanged; set the SAME `admission_verdict` variable (one mechanism, not two). *(completed)*
- [x] Leave untouched and in order: the `ready` branches, the integration-branch admission half,
      the "No candidate at all" STOP, the remote resolution (including its "no remote at all"
      STOP), the fetch attempt, and the printed resolution block. *(completed: verified unchanged by grep/diff)*
- [x] In STEP 2, after item 1's in-flight-series detection, add the STOP for
      `admission_verdict == "refuse"` with no continue candidate; in the `**Otherwise**` branch,
      add the STOP for `admission_verdict == "refuse"`. Leave the
      `**If "continue ..." was chosen**` arm untouched — the gate never binds it. *(completed)*
- [x] Confirm no new bypass: STEP 6's stale-target bullet, the shared "no remote" STOP, and
      `slice-series.sh`'s locked-paths/`abandon_open_request` refusals all unmodified (item 4). *(completed: confirmed via grep -- only commands/slice.md changed, slice-series.sh untouched)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-greenness.sh,test-slice-series.sh` — the selector's exact, measured output over this phase's declared path set, run direct against the source store because `verify-touched.sh` would read the not-yet-redeployed deployed mirror.

**Scope Hypothesis**: the two STOP sites are at `commands/slice.md:160` and `:189`, and STEP 2's
arms at `:290`/`:291` (measured live at authoring time). Line numbers shift as the edit lands —
re-locate by the literal STOP text and the `**If "continue ..." was chosen**` / `**Otherwise**`
strings at HEAD, never by these numbers.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - STEP 1 both `refuse` branches record instead of STOP; STEP 2 gains two conditional STOPs

**Verification**:
- The four suites named in the Tier Justification pass under the direct source-store `run-all.sh --only` invocation above.
- `grep -c "milestone_maturity_member_report"` and the clause route tables are still present in STEP 1 (content relocated, never deleted).
- Deployed-vs-source drift (`verify-deploy.sh`'s gate whose `input_corpus` names both `@extensions` and `.claude`) is expected red from this phase's committed-but-undeployed edit and is **deferred by name to Phase 3**; do not assert a clean pass on it here.

---

### Phase 2: Static ordering assertions in the series suite [COMPLETED]

**Goal**: the suite asserts both halves of the new boundary — an immature first milestone does
not prevent reaching the continue step, and still does prevent a fresh cut.

**Tasks**:
- [x] Add a static-assertion block modelled on the existing STEP 2.5 insertion-point block
      (`grep -n` line numbers + `sed -n` bounded-body extraction,
      `common_test_pass`/`common_test_fail`). Reuse `CMD`; declare no new subject. *(completed)*
- [x] Assert, for BOTH grains: the "no continuation to STEP 2" STOP text no longer appears in
      STEP 1's `refuse` branches; the `**If "continue ..." was chosen**` arm's line number is
      strictly BELOW the new gate-STOP line(s); and the new STOP text appears inside the bounded
      region from STEP 2's `**Otherwise**:` line to the STEP 2.5 heading. *(completed: assertions 11, 12, 13, 14)*
- [x] Assert `milestone_maturity_member_report` and the clause route lines are still present in
      STEP 1 — a cheap guard against deleting the report rather than relocating its STOP. *(completed: assertion 15)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-suite-selection-dual-copy.sh` — the selector's exact, measured output over this phase's declared path set.

**Scope Hypothesis**: one new assertion block of roughly 60-90 lines inserted near the existing
STEP 2.5 block (`test-slice-series.sh:2218-2351`, measured at authoring time). Confirm the
insertion point and the actual line count at HEAD; do not trust these figures.

**True-read mechanism (required — declared, not assumed)**: `CMD` resolves `commands/slice.md`
**deploy-tree-first** (`test-slice-series.sh:49-51`), so it reads the STALE deployed copy, not
Phase 1's source-store edit, and the new assertions would otherwise test the wrong file before
Phase 3 redeploys. Use the sanctioned temporary overwrite-then-restore: back up
`.claude/commands/slice.md` to the session scratchpad, copy the source-store copy over it, run
the suites above, then restore the backup. Phase 3's redeploy makes the restore moot but it is
still performed, so the tree between phases matches what a redeploy would produce.

**Files to modify**:
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - new static ordering-assertion block

**Verification**:
- The four suites named in the Tier Justification pass under the direct source-store invocation, with the true-read mechanism above in force.
- Each new assertion is observed to FAIL when run against a pre-Phase-1 copy of `commands/slice.md` — proving it tests the property rather than passing vacuously.
- The deployed-vs-source drift gate stays **deferred by name to Phase 3**.

---

### Phase 3: Redeploy and full verification [COMPLETED]

**Goal**: the source-store edits reach the deployed tree and the complete gate set is green.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. *(completed: RESULT=landed_verify_clean, 43 checks 0 failures)*
- [x] Re-run the suites from Phases 1 and 2 against the now-fresh deployed tree — this, not
      Phase 2's temporary overwrite, is the authoritative read of the new assertions. *(completed: test-slice-series.sh and 4 others pass clean)*
- [x] Run `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md agent-system/extensions/git/scripts/tests/test-slice-series.sh` as this phase's own in-dispatch scoped discharge. *(completed: ran; 5 of 6 mapped suites pass, including test-slice-series.sh; the 6th is a pre-existing, already-tracked, unrelated flake in test-batch-admission-lib.sh -- see issue log)*
- [x] Check `git diff -- .claude-extensions.json` before staging — it was already modified before
      this dispatch began, so confirm the diff is the redeploy's own rewrite. Never stage
      `specs/TODO.md`, `specs/state.json`, `specs/central-errors.jsonl`, `specs/events.jsonl`,
      another task's `issues.jsonl`, or the two pre-dirty
      `agent-system/extensions/core/**` paths the dispatch named. *(completed: confirmed the diff is deploy-headless.sh's own full regeneration, git extension entry intact; those core paths came up clean on re-check, not staged)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration claim (`deploy-headless.sh`)
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect

**Verification**:
- Under `/orchestrate`: the scoped touched-path check above passes, and the complete gate set is
  explicitly **deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`),
  not independently invoked as this phase's own criterion. Standalone: run
  `bash .claude/scripts/verify-deploy.sh` directly.
- The deployed-vs-source drift gate deferred by Phases 1 and 2 is discharged here and passes.

## Testing & Validation

- [x] An immature first non-closed milestone no longer prevents reaching STEP 6 for an already-cut series. *(verified: code inspection -- the deferred STOP only fires when no in-flight series was found)*
- [x] The same immature milestone still refuses a fresh cut, with its message, per-member report, and route line unchanged. *(verified: static assertion 15 and code inspection)*
- [x] A goal-grain refusal is scoped identically to a milestone-grain refusal (one shared verdict mechanism). *(verified: static assertion 12 -- admission_verdict="refuse" set exactly twice, one shared variable)*
- [x] Integration-branch admission, remote resolution, fetch attempt, and the printed resolution block behave identically on both paths. *(verified: those sections unmodified, confirmed via grep/diff)*
- [x] Non-ancestor target, absent remote, and the pushed/open/merged locked-paths rule still refuse on the continue path. *(verified: all live in untouched code paths that run unconditionally of admission_verdict)*
- [x] The suite asserts both halves of the boundary statically, and each assertion was observed to fail against the pre-change file. *(verified: assertions 11-14 observed to FAIL against the pre-Phase-1 copy of commands/slice.md)*
- [x] `verify-deploy.sh` green after the redeploy (or deferred to the orchestration close under `/orchestrate`). *(verified: deploy-headless.sh's own internal verify-deploy.sh run passed, 43 checks 0 failures)*

## Rollback/Contingency

Each phase commits separately; reverting Phase 1's single-file commit restores the current
unconditional STOP. If the gate cannot be narrowed without weakening a SCOPE item 4 protection,
stop and record the conflict rather than shipping a bypass.

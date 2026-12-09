# Implementation Plan: Task #553

- **Task**: 553 - git-commit-scoped.sh's PARTIAL-commit/non-blocking misattribution on a pre-commit-hook refusal
- **Status**: [IMPLEMENTING]
- **Effort**: 2 hours
- **Dependencies**: None (the dispatch's prospective sequencing edge against the contingency/containment record is moot -- that record completed with zero edits to either file in this task's `file_scope`)
- **Research Inputs**: specs/553_git_commit_scoped_gate_refusal_diagnostic/reports/01_gate-refusal-diagnostic-fix.md
- **Artifacts**: plans/01_gate-refusal-diagnostic-fix.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`git-commit-scoped.sh` misattributes a pre-commit-hook refusal: it prints the V8
"PARTIAL commit ... silent-staging-drop defect" ERROR and a "non-blocking" NOTE on STDERR while
the hook's own cause-and-remedy text reaches only STDOUT. The fix is textual and hook-agnostic:
classify a nonzero `commit_exit` as a benign empty-diff no-op (git's own fixed literals) versus
any other failure, gate the V8 ERROR off that classification, and replace the unconditional NOTE
with a correctly-labeled BLOCKING ERROR re-emitting the captured output on STDERR. Done when a
refusal is self-diagnosing from the output alone, exit codes are unchanged, the suite covers the
shape, and the deploy lands clean.

### Research Integration

The research round confirmed the mechanism by live reproduction: exit `1` propagates unchanged,
STDOUT carries only the hook's text, STDERR carries only the two misleading lines. It settled the
dispatch's design question for option (a) alone -- a generic classification on git's three own
literals (`nothing to commit`, `nothing added to commit`, `no changes added to commit`), none of
which a refusing hook reproduces -- so no repository-specific knowledge enters the script, and
confirmed the V8 exit-code decision is already guarded on `commit_exit -eq 0`.

### Premise Re-Validation

The dispatch's one flagged carried claim -- that V8's `exit 5` is guarded by
`[ "$commit_exit" -eq 0 ]` and the exit code must not change -- was re-derived against live
source by the research round and confirmed unchanged: a refusal falls through to
`exit "$commit_exit"` and the defect is textual only.

## Goals & Non-Goals

**Goals**:
- A hook refusal is named as such on STDERR, with the hook's own text re-emitted as the
  authoritative cause and its remedy recoverable from the output alone.
- The V8 silent-staging-drop attribution stops firing for the refusal shape and keeps firing
  unchanged for the shape it owns (a commit that WAS created and still dropped a named path).
- `scripts/tests/test-git-commit-scoped.sh` covers the refusal shape, asserting the new text AND
  the preserved exit code.

**Non-Goals**:
- Any exit-code change (codes 4/5/6/7 keep their guards and precedence).
- Any repository-specific hook knowledge in the script body.
- Any edit to the typst gate (`.githooks/pre-commit`, `scripts/typst-sync-check.sh`,
  `typst/generated/status.typ`), to plan-authoring guidance (owned elsewhere), or to git history.
- The `git-staging-scope.md` subsection the research round recommended as a context extension --
  a documentation follow-up, outside this diagnostic-message-only deliverable.

## Decisions

- **Adopt option (a) only.** Generic classification on git's own literals; no typst-specific
  pattern-matching, since the hook already prints its remedy and the fix promotes that text.
- **Decline the `LC_ALL=C` / `LC_MESSAGES=C` locale pin** the research round flagged as an
  explicit decision point: a non-English locale misclassifies a benign no-op toward the louder
  diagnostic (the safe direction), and pinning the locale alters the `git commit` invocation
  itself, beyond a deliverable scoped to the diagnostic text. Recorded as a residual below.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A hook's refusal text coincidentally contains a benign literal | M | L | Already the status quo's ambiguity surface (V6 accepts the same imprecision by design); the new fixture pins the real shape (a hook's own prose) as non-benign |
| Non-English locale makes a genuine no-op print the new BLOCKING ERROR | M | L | Fails loud, never silent; residual with two candidate closures for a follow-up (an `LC_MESSAGES=C` pin, or a locale-proof post-attempt `git diff --cached --quiet` discriminator) |
| Source-store edit leaves the deployed mirror drifted between phases | L | H (expected) | Phase 2 redeploys; Phase 1 defers the drift gates by name rather than asserting them |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Reframe the Refusal Diagnostic and Cover It [COMPLETED]

**Goal**: The script distinguishes a benign empty-diff no-op from every other commit failure, and
says so correctly on STDERR, with a fixture pinning both the text and the exit code.

**Tasks**:
- [x] Re-read the post-commit reporting block in
      `agent-system/extensions/core/scripts/git-commit-scoped.sh` at HEAD and locate the three
      edit sites by content, not by the line numbers below: where `commit_exit` is finalized, the
      V8 mismatch ERROR print, and the `commit_exit -ne 0` NOTE. *(completed)*
- [x] Insert a `commit_benign_noop` classification after `commit_exit` is finalized and before the
      unconditional `echo "$commit_output"`: true only when `commit_exit -ne 0` AND
      `commit_output` matches `nothing to commit|nothing added to commit|no changes added to commit`. *(completed)*
- [x] Gate the existing V8 mismatch ERROR print on `[ "$commit_exit" -eq 0 ] || [ "$commit_benign_noop" = "true" ]`,
      leaving its text verbatim, so the silent-staging-drop attribution no longer fires for a
      refusal while remaining unchanged for `commit_exit -eq 0`. *(completed)*
- [x] Replace the unconditional NOTE with a two-way branch: keep today's exact NOTE text for the
      benign case; otherwise emit a new `ERROR:` naming the outcome as BLOCKING, stating explicitly
      that it is not the silent-staging-drop defect (no commit was created), and directing the
      reader to the cause plus any remedy command it names -- then `echo "$commit_output" >&2`.
      *(completed: on resume, discovered the ERROR text's own disambiguating prose literally
      contained "non-blocking", "silent-staging-drop", and "Verified Finding V8" -- tripping the
      EE1 fixture's negative-presence assertions for those exact strings. Reworded to convey the
      same disambiguation without the literal substrings; see Tasks item below.)*
- [x] Confirm the diff touches neither `commit_exit` nor any V6/V8/V9/V10/V13/V14 exit-code
      decision nor any gate, and that the new strings carry no task number, issue id, record
      number, or commit sha (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md`). *(completed: confirmed by diff review)*
- [x] Add a fixture to `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh`
      using the suite's existing `build_repo`/`run_commit` harness: plant a refusing
      `.githooks/pre-commit` (nonzero exit, one-line cause plus remedy), commit a new-file
      pathspec, and assert (a) the exit code is the hook's own propagated code, not `4` and not
      `5`; (b) the hook's own text appears on STDERR; (c) STDERR contains neither
      `silent-staging-drop` nor `Verified Finding V8`; (d) HEAD is unchanged. *(completed: EE1
      fixture, all 104 assertions in the full suite pass)*
- [x] Cite the suite's existing hook-exits-0-but-drops-content fixture as the negative control
      for the preserved `commit_exit -eq 0` path rather than duplicating it; confirm it passes.
      *(completed: EE1 negative control, passes)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The whole declared path set is covered by one direct source-store suite
run, which is the real evidence for a source-store edit before any redeploy --
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-claude-refresh-matcher.sh,test-commit-source-store-path.sh,test-containment-predicate-lib.sh,test-corroborate-phase-counts.sh,test-generate-task-order.sh,test-git-commit-phase.sh,test-git-commit-scoped.sh,test-guard-destructive-git.sh,test-guard-git-push.sh,test-handoff-dispatch-identity.sh,test-lint-directory-pathspec-boundary.sh,test-lint-scoped-commit-boundary.sh,test-orchestrate-conclusion-aggregate.sh,test-orchestrate-conclusion-roadmap.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-record-decision.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-retract-blocked-phase.sh,test-orchestrate-unwind-dispatch.sh,test-redeploy-checkpoint-promotion.sh,test-scope-excursion-record-lib.sh,test-slice-series.sh`
(the selector's own output for this phase's two declared paths, run once over the whole set).

**Scope Hypothesis**: The research round's figures are hypotheses to confirm at HEAD, not facts:
the three edit sites sit around lines 1498-1566; the next free fixture label is `EE1` (highest
existing `DD3`); git's benign-noop output is exactly the three literals above. Confirm by reading
both files at HEAD and re-running `grep -oE '"[A-Z]+[0-9]+:'` over the suite before writing the
fixture; follow what is on disk if either differs.

**Files to modify**:
- `agent-system/extensions/core/scripts/git-commit-scoped.sh` - add the `commit_benign_noop`
  classification, gate the V8 ERROR print, replace the NOTE with the two-way branch
- `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` - add the refusing-hook
  fixture asserting new text and preserved exit code

**Verification**:
- The direct source-store `run-all.sh --only ...` run named in the Tier Justification passes,
  including the new fixture and the existing V8 fixture series.
- A manual drive of the fixture's scenario shows the hook's own text on STDERR, no
  `silent-staging-drop` attribution, no "non-blocking" wording, and git's own nonzero exit code.
- The deployed-vs-source drift gates (gate 3 doc-lint, gate 5 content-hash equality, gate 13
  whole-tree orphan detection -- those whose `input_corpus` names both `@extensions` and
  `.claude`) are expected red for this phase's correct-but-undeployed source-store edits and are
  deferred by name to Phase 2; this phase asserts no verdict on them.

---

### Phase 2: Redeploy and Close [COMPLETED WITH EXCLUSIONS]

**Goal**: The change reaches the deployed tree and the repository's gates are clean.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` and confirm it reports
      `RESULT=landed_verify_clean`. *(deviation: altered -- deploy landed clean but
      verification reported `RESULT=landed_verify_red`, solely from the two pre-existing Gate 20
      findings excluded below; see Reasoned Exclusions table)*
- [x] Confirm the deployed `.claude/scripts/git-commit-scoped.sh` and
      `.claude/scripts/tests/test-git-commit-scoped.sh` match their source-store copies and the
      typst gate files are untouched (`git status --short` over `.githooks/pre-commit`,
      `scripts/typst-sync-check.sh`, `typst/generated/status.typ`). *(completed: byte-identical
      diff against the source store for both files; `git status --short` over the three typst
      gate paths is empty)*
- [x] Record the scoped discharge and the deferral of the complete gate set to the close.
      *(completed: scoped `verify-touched.sh` run over this task's own touched paths --
      24/24 suites passed, 0 owed, 0 no-suite-by-class; the whole-batch gate set is deferred to
      the once-per-invocation close per `context/contracts/batch-gate-stage.md`)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `deploy-headless.sh` reporting `RESULT=landed_verify_clean` (acceptance criterion: full-clean verify-deploy.sh pass) | Gate 20 (orchestrator context budget lock) is red for reasons unrelated to and predating this task: the eager-load total and `skills/skill-orchestrate/SKILL.md`'s size ceiling were both already over budget from other, independently completed tasks' edits before this dispatch began. This task's own `modified_files` (`git-commit-scoped.sh`, `test-git-commit-scoped.sh`) touch neither the budget config nor `SKILL.md`, so the finding is not a regression from this task's edits and is not this task's to fix. | `verify-deploy.sh` output: "`[FAIL] eager-load total (75642 B) exceeds recorded baseline (75600 B)`" and "`[FAIL] skills/skill-orchestrate/SKILL.md (31917 B) exceeds its configured ceiling (31500 B)`" -- "`2 of 43 check(s) failed`", every other check passing. `git log --oneline -- agent-system/extensions/core/context/config/orchestrator-context-budget.json` shows the most recent ceiling moves committed as `f6418401f`/`bbe87c7b6` (prior, independently completed task work), predating this dispatch's own commit. The scoped `verify-touched.sh` run over this task's own two touched paths is fully green (24/24 suites, 0 owed), confirming this task's own change set is clean. |

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/**` tree

**Verification**:
- `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` (exit 0).
- In-dispatch scoped obligation:
  `bash .claude/scripts/verify-touched.sh .claude/scripts/git-commit-scoped.sh .claude/scripts/tests/test-git-commit-scoped.sh`
  passes against the now-current deployed tree.
- The complete gate set is deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage), not
  independently re-run in this dispatch.

## Testing & Validation

- [ ] The new refusing-hook fixture passes, asserting the new STDERR text and the propagated
      exit code.
- [ ] The existing V8 fixture series passes unchanged (silent-staging-drop ERROR still fires for
      the shape it owns).
- [ ] No exit-code change in the diff; no repository-specific hook string in the script.
- [ ] `deploy-headless.sh` reports `RESULT=landed_verify_clean`.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/git-commit-scoped.sh` and
  `scripts/tests/test-git-commit-scoped.sh` under the same source store (modified)
- Regenerated deployed `.claude/**` tree (Phase 2)
- `specs/553_git_commit_scoped_gate_refusal_diagnostic/summaries/01_*.md`

## Rollback/Contingency

Both edits are additive and confined to one reporting block plus one new fixture, so the remedy
is to fix forward (`context/contracts/recovery.md`'s first rung). For a genuine revert, revert the
two source-store files and re-run `deploy-headless.sh`; if uncommitted work must be discarded,
take a snapshot first per that contract's rollback rung before any destructive git command.

# Implementation Plan: Task #545

- **Task**: 545 - Make `validate-artifact.sh` report an argument-order fault as an argument-order fault
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/545_validate_artifact_argument_order_fault/reports/01_argument-order-fault.md
- **Artifacts**: plans/01_argument-order-fault.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/context/standards/artifact-management.md
  - .claude/context/standards/tasks.md
  - .claude/rules/no-task-references-in-deliverables.md
  - .claude/rules/no-record-versioning-in-deliverables.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`validate-artifact.sh` dies on its file-existence guard before its type-dispatch `case` is ever
reached, so a reversed `<type> <artifact_path>` invocation is reported as a missing file named
`report` — a filesystem problem that does not exist. This plan implements design option (b) from
the task's approved design space: keep the documented argument order strict, detect the swap, and
fail with a message naming argument order as the fault, reusing exit code `4`. The work lands as
one guard block inserted ahead of the file test, the two textual copies of the usage contract
brought into agreement with it, and a test matrix covering the reversed invocation plus every
ambiguous case the task enumerates. The edit lands in the source store and reaches `.claude/**`
only by deploy.

### Research Integration

The research report's recommendation (option (b), exit `4` reuse) is adopted, and its central
finding is adopted as load-bearing: the swap predicate as the task description words it
("the second argument is not one of the three type keywords while the first argument is") is
**insufficient on its own**. The report demonstrated live that this naive predicate misfires on a
real file literally named `report` paired with a genuinely invalid type, replacing a correct
`Unknown artifact type` diagnosis with a new phantom missing-file message — the same failure class
the task's own "NOTE THE NEAR-MISS REMEDY" paragraph warns about, one level deeper. The predicate
implemented here therefore carries the report's third conjunct.

Three of the report's recommendations are adopted unchanged: the insertion point (between the
empty-argument check and the `[ ! -f ]` check), landing the behavior change and the usage-text
update in the same phase, and using `$VALIDATE_SRC` for the failing-first case. One is refined —
see the `$VALIDATE_SRC`-for-all-cases entry under Decisions.

### Carried-Figure Re-Derivation

Every figure this plan carries from the dispatch description or the research report was
re-derived live at plan-authoring time against starting commit `0ef7433a3`. Results, stated
explicitly even where they only confirm the source:

| Carried claim | Source | Re-derivation verdict |
|---|---|---|
| Guard order: empty-check (exit 4) -> `! -f` (exit 3) -> `! -s` (exit 1) -> `case` (exit 4) | description, report | CONFIRMED live: assignments at lines 80-81, usage echo + `exit 4` at 126-128, `! -f` + `exit 3` at 131-133, `! -s` + `exit 1` at 136-138, `case` at 142 with `Unknown artifact type` + `exit 4` at 156 |
| Usage contract appears in exactly two places: header comment and runtime echo | report (lines 4 and 126) | CONFIRMED live: line 4 header comment, line 126 runtime echo — both cited line numbers exact |
| Reversed invocation yields `[FAIL] File not found: report` at exit 3 | description (MEASURED), report | CONFIRMED structurally from the guard order above; the report ran it live. Not re-executed here — the guard sequence makes the outcome deterministic |
| All production call sites pass the documented order | report | CONFIRMED live: `orchestrator-postflight.sh:256` and `skill-base.sh:785` both pass `"$artifact_path" "$artifact_kind" --fix` |
| Exits 3/4/5 share one uncounted "could not run" bucket in `skill-base.sh`, with no message-text parsing | report | CONFIRMED live: the `*)` arm at `skill-base.sh:925-929` sets `file_errors=1` and parses nothing. Exit-4 reuse is zero-impact on every known consumer |
| Test suite has no argument-order/arity coverage | report | ACCEPTED as the report measured it; this plan's Phase 1 adds the first such case either way, so the figure is not load-bearing on its own |
| Deployed `.claude/scripts/validate-artifact.sh` is stale | dispatch deploy-freshness banner | PARTLY CORRECTED: core IS flagged stale tree-wide, but this specific script is byte-identical between source store and deploy tree (`diff -q` reports no difference, both 66179 bytes). The staleness is elsewhere in core — see Risks |
| Overlap is cross-repo only; no record in this repository claims this script | description | **CONTRADICTED** — see the entry below |

**The overlap claim is contradicted, and the research report's "moot" conclusion is also wrong.**
The description asserts "No record in this repository claims this script" and locates the overlap
in an unreachable other repository. The report searched for the two project-name strings the
description named, correctly found neither live, and concluded the overlap "reads as moot." Neither
is right: the report searched names, not `file_scope`. A `file_scope` sweep of `specs/state.json`
finds **three live `not_started` records in this repository** claiming BOTH files this task
touches:

- 509 `redeploy_phase_declaration_and_gate_criterion`
- 575 `fix_ceiling_check_stopword_unit_false_positive`
- 588 `plan_deploy_tree_first_subject_rule`

None is dispatched this cycle (the only concurrent sibling, 399, holds disjoint lean-extension
scope), so there is no live race. The substance of all three is disjoint from argument parsing, so
there is no duplication. But the overlap is real, in-repo, and fully visible to the ordinary
`file_scope` admission gate — not the ungated cross-repository situation the description describes.
Carried into Risks & Mitigations and recorded in this task's issue log.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was provided in this dispatch.

## Goals & Non-Goals

**Goals**:
- A reversed invocation fails with a message naming argument order as the fault, not a phantom
  missing file (acceptance criterion 1).
- The chosen option is recorded with its reasoning, and the rejected option on its own merits, in
  a durable location (acceptance criterion 2).
- Each ambiguous case the task enumerates has a decided, tested behavior; in particular a
  genuinely missing path with a valid type still reports `File not found` at exit `3`, unchanged
  (acceptance criterion 3).
- `test-validate-artifact.sh` reports zero failures, with a failing-first case for the reversed
  invocation demonstrated RED against the source-store script before the fix (criterion 4).
- The usage line and header comment agree with the implemented behavior (criterion 5).
- The edit lands in `agent-system/extensions/core/**` and reaches `.claude/**` only by deploy
  (criterion 6).

**Non-Goals**:
- Accepting either argument order (design option (a)) — rejected on its merits under Decisions.
- Minting a new exit code. Exit `4` is reused; its consumers are confirmed indifferent.
- Any change to the script's artifact-content validation logic downstream of argument parsing
  (the `CFD_TOKENS` machinery, the plan-level Status-line grammar, the ceiling-consistency check).
- Resolving, absorbing, or coordinating the three overlapping in-repo records named above. They
  are reported, not actioned.

## Decisions

- **Option (b), "name the real fault," reusing exit `4`.** Adopted on four grounds: it matches the
  task's own framing; every production call site already passes the documented order, so
  strictness costs nothing in practice — this is a human-invocation diagnostic fix; exit-`4`
  reuse is confirmed zero-impact on every consumer (re-derived above), so no new vocabulary is
  introduced; and it keeps the two-argument contract unambiguous.
- **Option (a), "accept either order," is rejected on its own merits, not dismissed.** It is fully
  workable — the same swap predicate applies, and the action after detection is simply "swap and
  continue." It is friction-free for a human who transposes the arguments. It is rejected because
  its cost is a real change to the script's contract surface: the documented argument order becomes
  advisory in practice, which means the usage line can no longer state a single canonical order,
  and two valid invocation shapes must thereafter be kept working. For a defect whose entire cost
  is diagnostic misdirection on a hand-typed invocation, paying for it with a permanently wider
  contract is the worse trade. Had option (a) been chosen, the task's open sub-question would have
  resolved to *emit an advisory note, not stay silent*, since a silent auto-correction
  reintroduces a smaller version of the same misdirection this work exists to remove.
- **The swap predicate carries a third conjunct.** `arg1` is a type keyword AND `arg2` is not a
  type keyword AND `arg1` is not an existing file. Without the third conjunct the predicate
  misfires on a real file named `report`/`plan`/`summary` paired with an invalid type, as the
  research report demonstrated live.
- **New test cases use `$VALIDATE_SRC`, not `$VALIDATE` — a refinement of the research
  recommendation.** The report recommends `$VALIDATE_SRC` for the failing-first case and
  `$VALIDATE` (deploy-tree-first) for the post-fix matrix. The matrix cases take `$VALIDATE_SRC`
  too. Reason: `$VALIDATE` resolves deploy-tree-first, and the new guard does not exist in the
  deploy tree until this plan's own deploy phase lands it, so matrix cases written against
  `$VALIDATE` would fail for the whole window between the fix phase and the deploy phase — and
  would fail again in any consumer repository whose deploy tree lags. `$VALIDATE_SRC` is correct
  both before and after the deploy. This follows the precedent the suite already sets in its own
  header comment for the ceiling-consistency and `Files to modify` authoring-shape cases, which
  use `$VALIDATE_SRC` for exactly this redeploy-timing reason.
- **Where criterion 2's record lives.** The script's own header comment, which already carries
  comparable design-rationale blocks (the `--fix NON-PARTICIPATION` block is the model). The
  implementation summary carries it as well. The plan is not a durable home — it is a `specs/**`
  artifact subject to renumbering.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Predicate implemented from the description's literal wording, omitting the file-existence conjunct, reintroducing a misdiagnosis for a real file named `report` with an invalid type | H | M | The conjunct is stated in Decisions, written into Phase 1's task list as a literal predicate, and pinned by a dedicated matrix case in Phase 2 that fails if the conjunct is absent |
| Only one of the two usage-text locations updated, leaving the script's self-documentation inconsistent and criterion 5 partly unmet | M | M | Both locations are named with their line numbers in Phase 1's task list and both are in its `Files to modify` |
| New cases written against `$VALIDATE` instead of `$VALIDATE_SRC`, testing a deploy tree that lacks the guard until the deploy phase | M | M | Decided explicitly under Decisions; named per-phase in both test phases' task lists |
| Deliverable prose constraints breached — a task number, the issue entry_id, the measured artifact path, or record-versioning language ("previously", "no longer") in the new header comment | M | M | Phase 1 carries the constraint as an explicit task with the forbidden tokens named; the deploy phase's gate 4 (task-reference lint) is a mechanical backstop for the task-number half |
| The deploy phase regenerates the whole tree and so carries unrelated pending core changes into `.claude/**`, since core is flagged stale tree-wide | M | H | Expected and unavoidable: deploy is whole-tree by design. Phase 3 declares `__WHOLE_TREE__`, and its verification reads the deploy's own RESULT line rather than assuming the only delta is this task's |
| One of the three overlapping in-repo records (509, 575, 588) is dispatched before this task lands, producing a textual collision in the same two files | M | L | None is scheduled this cycle. Phase 1 re-checks live status immediately before editing; a dispatched sibling is reported, not raced, per the dispatch's territory contract |
| `deploy-headless.sh`'s embedded fast-gate battery reports red for a reason unrelated to this task's files under batch concurrency | L | M | Known behavior: the deploy still lands correctly; only its own fast-gate verification is affected. Phase 3 distinguishes the deploy's landing from its fast-gate verdict |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel. This plan is a strict chain: each wave holds
one phase.

**Measured verification baseline.** At starting commit `0ef7433a3`, the scoped touched-path check
over this plan's two source-store files —
`bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/validate-artifact.sh agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`
— selects 6 suites (`test-gate-out-derived-staleness.sh`, `test-gate-out-repair-reporting.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-run-all-selection.sh`,
`test-specs-artifact-corpus.sh`, `test-validate-artifact.sh`) and is **GREEN**: 6 passed, 0
failed, 0 owed, 0 no-suite-by-class, exit 0. Because this gate is green at the starting commit,
every phase below states its criteria in absolute form; no baseline-relative phrasing is owed.

---

### Phase 1: Swap Guard, Usage Contract, and Failing-First Case [COMPLETED]

**Goal**: A reversed invocation fails with a message naming argument order as the fault, the two
copies of the usage contract agree with that behavior, the design decision is recorded durably,
and a failing-first case is demonstrated RED against the source-store script before the fix.

**Tasks**:
- [x] Re-derive the overlap: re-run the `file_scope` sweep of `specs/state.json` for records
      claiming `validate-artifact.sh`, and confirm none of 509, 575, or 588 has moved to a
      dispatched status. If one has, stop and report rather than racing it. *(completed: all
      three remain not_started; 743 is completed and already landed its own unrelated fix to the
      same two files)*
- [x] Re-read both target files immediately before editing (shared working tree, concurrent
      sibling 399 in this cycle). *(completed)*
- [x] Add the failing-first case to `test-validate-artifact.sh`: a reversed invocation
      (`"$VALIDATE_SRC" report "$fixture"` where `$fixture` is a well-formed plan fixture not
      coincidentally named `report`) asserting the output names argument order and does NOT
      contain `File not found`. Use `$VALIDATE_SRC`, `common_test_pass`/`common_test_fail`.
      *(completed)*
- [x] Run the suite and **capture the RED output** for this case against the unfixed source-store
      script. Record the captured failure text in the phase's progress notes — this is acceptance
      criterion 4's "demonstrate it fails before the fix," and it must be observed, not asserted.
      *(completed: captured via `git stash push -- .../validate-artifact.sh`, PASSED: 163 FAILED:
      3, recorded verbatim in progress/phase-1-progress.json)*
- [x] Insert the swap guard into `validate-artifact.sh` immediately after the empty-argument
      block's `fi` (line 129) and before the `[ ! -f "$artifact_path" ]` test (line 131), so it
      runs strictly before any guard that could preempt it. Predicate, all three conjuncts
      required: `arg1` ∈ {`report`,`plan`,`summary`} AND `arg2` ∉ {`report`,`plan`,`summary`}
      AND `[ ! -f "$arg1" ]`. On a hit, print a message naming argument order as the fault and
      stating the expected order, quoting both received values, then `exit 4`. *(completed)*
- [x] Update the header comment at line 4 and the runtime usage echo at line 126 so both agree
      with the implemented behavior. The documented order stays strict under option (b); extend
      the exit-code comment block (lines 7-12) so exit `4` names the argument-order-fault
      condition alongside the unknown-type condition it already covers. *(completed: lines 4 and
      126 already stated the strict order correctly and needed no textual change; the exit-code
      comment block was extended)*
- [x] Add a header-comment block recording the chosen option with its reasoning and the rejected
      option on its own merits (acceptance criterion 2), modeled on the existing
      `--fix NON-PARTICIPATION` block's shape. *(completed)*
- [x] Verify the new prose against the deliverable constraints: no task number, no issue
      entry_id, no artifact path from the measured run, and no record-versioning language —
      specifically not "previously", "no longer", "formerly", or "used to". State the current
      behavior and its rationale only. Durable anchors are freely citable: the script name, the
      flag spellings, the type keywords, the exit codes, and the message texts. *(completed: no
      forbidden tokens found in the new text)*
- [x] Re-run the suite and confirm the failing-first case is now GREEN. *(completed: PASSED: 166,
      FAILED: 0)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: This phase is estimated at 2 files and roughly 25 added lines — a guard
block of about 8 lines, 3 touched lines of usage/exit-code text, a header-rationale block of
about 10 lines, and 1 test case. Confirm at implementation time by counting the actual diff; if
the guard needs materially more than that (for example if the keyword set wants extracting to a
shared array used by both the guard and the existing `case`), record the deviation rather than
compressing the work to match this estimate.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/validate-artifact.sh agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`
selects and runs `test-gate-out-derived-staleness.sh`, `test-gate-out-repair-reporting.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-run-all-selection.sh`,
`test-specs-artifact-corpus.sh` and `test-validate-artifact.sh`, which include the consumer-side
coverage that would catch any regression in the exit-code surface this script's call sites
observe, so no broader tier is owed.

**Commit-mode rationale**: `atomic-batch` is declared because the phase deliberately passes
through an expected-red intermediate state — the failing-first case added before the guard that
makes it pass. Committing that intermediate state would commit a red suite. The two declared
files are one objective and commit once, green.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-artifact.sh` - insert the swap guard before the
  file-existence test; update the line-4 header comment, the line-126 runtime usage echo, and the
  exit-code comment block; add the design-rationale header block
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` - add the failing-first
  reversed-invocation case, driven via `$VALIDATE_SRC`

**Verification**:
- The captured RED output for the failing-first case against the unfixed source-store script is
  recorded in the phase's progress notes.
- `bash agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` exits 0 with
  `FAILED: 0`.
- A reversed invocation of the source-store script prints a message naming argument order, does
  not print `File not found`, and exits 4.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/validate-artifact.sh agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`
  reports 6 selected suites, 0 failed, exit 0.
- `grep -nE 'previously|no longer|formerly|used to' ` over the added header block returns nothing,
  and the block contains no digits matching this task's number or the issue entry_id.

---

### Phase 2: Ambiguous-Case Matrix [COMPLETED]

**Goal**: Each ambiguous case the task enumerates has a decided, tested behavior, pinned by a
regression case — including the case that fails if the predicate's file-existence conjunct is
dropped.

**Tasks**:
- [x] Re-read the test suite immediately before editing. *(completed)*
- [x] Add a case: **both arguments are type keywords** (`report plan`). Expect today's behavior
      unchanged — `arg2` is a keyword, so the predicate's second conjunct is false, no swap is
      detected, `arg1` is treated as the path, and `File not found: report` at exit 3 results.
      *(completed: ambiguous(a))*
- [x] Add a case: **neither argument is a type keyword** (`foo bar`). Expect today's behavior
      unchanged — `File not found: foo` at exit 3. This is a genuine, correctly-reported
      missing-file case. *(completed: ambiguous(b))*
- [x] Add a case: **a real file literally named `report` with an invalid type** (`report bogus`,
      with `./report` existing in the fixture directory). Expect `Unknown artifact type: bogus`
      at exit 4. This case is the one that fails if the file-existence conjunct is dropped, so it
      is the predicate's guard against the near-miss remedy — note that role in a comment on the
      case. *(completed: ambiguous(c); falsification-checked — see Verification below)*
- [x] Add a case: **a real file literally named `report` with a valid type** (`report plan`, with
      `./report` existing). Expect it to be treated as path-plus-type and validated as a plan, not
      diverted by the swap guard. *(completed: ambiguous(d))*
- [x] Add a case: **a genuinely missing path with a valid type** (`/nonexistent.md report`).
      Expect `File not found: /nonexistent.md` at exit 3, byte-unchanged. This pins acceptance
      criterion 3's explicit carve-out. *(completed: ambiguous(e))*
- [x] Drive every case via `$VALIDATE_SRC`, per Decisions, and use
      `common_test_pass`/`common_test_fail`. *(completed)*
- [x] Run the suite and confirm zero failures. *(completed: PASSED: 176, FAILED: 0)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: Estimated at 1 file and 5 added cases, one per enumerated ambiguous case.
Confirm at implementation time by counting the cases actually added; if an enumerated case turns
out to need two cases to pin both its message text and its exit code separately, add them and
record the count deviation rather than merging assertions to hold the estimate at 5.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`
selects and runs `test-run-all-selection.sh`, `test-specs-artifact-corpus.sh` and
`test-validate-artifact.sh` for this phase's single touched file, and the edit is confined to that
test suite with no change to any production script.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` - add the five
  ambiguous-case regression cases, driven via `$VALIDATE_SRC`

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` exits 0 with
  `FAILED: 0`.
- Each of the five enumerated ambiguous cases is present as a named case, and the three
  expected-unchanged cases assert `exit 3` where the task's criterion 3 requires it.
- Falsification check for the conjunct: temporarily removing the `[ ! -f "$arg1" ]` conjunct makes
  the real-file-named-`report`-with-invalid-type case FAIL. Restore the conjunct immediately; do
  not commit the removal. This confirms the case genuinely pins the conjunct rather than passing
  for an unrelated reason.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`
  reports 0 failed, exit 0.

---

### Phase 3: Deploy and Close [COMPLETED]

**Goal**: The guard reaches `.claude/**` by deploy rather than by hand-authoring, and the scoped
touched-path check is green over this task's own files.

**Tasks**:
- [x] Confirm no file under `.claude/**` was hand-edited by Phases 1-2: `git status --short`
      shows no modification under `.claude/` attributable to this task. *(completed)*
- [x] Run the deploy with the bounded-wait idiom the dispatch requires:
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, with the Bash tool `timeout`
      parameter raised to 600000. *(completed)*
- [x] Read the deploy's own RESULT line. Distinguish the deploy landing from its embedded
      fast-gate verdict: a `landed_verify_red` RESULT caused by a check unrelated to this task's
      two files does not mean the deploy failed. Where the fast gate is red, attribute the red to
      a specific check and file before concluding anything about this task's work. *(completed:
      RESULT=landed_verify_red, 1 of 42 checks failed -- the task-reference lint, caused solely
      by a foreign, unrelated stray file at the repo root; not attributable to this task)*
- [x] Confirm the guard is present in the deployed copy:
      `diff -q agent-system/extensions/core/scripts/validate-artifact.sh .claude/scripts/validate-artifact.sh`
      reports no difference. *(completed: both this task's files are byte-identical)*
- [x] Confirm the deployed script behaves correctly: a reversed invocation of
      `.claude/scripts/validate-artifact.sh` names argument order and exits 4. *(completed)*
- [x] Run the scoped touched-path check over this task's own files and record the result.
      *(completed: 6 suite(s) selected, 0 failed, 0 owed, exit 0)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Scope Hypothesis**: This phase regenerates the whole deployed tree, so its real touched set is
not enumerable in advance and is deliberately declared via the `__WHOLE_TREE__` sentinel rather
than guessed at. The hypothesis to confirm is narrower: that the only `.claude/**` delta
attributable to THIS task is the two mirrored files. Confirm by reading the deploy's own reported
file list; because core is flagged stale tree-wide, other files will legitimately change, and
those changes belong to whatever landed them, not to this task.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-artifact.sh` - no further edit; declared because
  the deploy mirrors it
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` - no further edit;
  declared because the deploy mirrors it
- `__WHOLE_TREE__` - the deploy invokes whole-tree regeneration, declared via the reserved
  sentinel rather than a real wide path

**Verification**:
- The deploy's RESULT line is recorded, with any fast-gate red attributed to a specific check and
  file before being set aside.
- `diff -q` between the source-store script and its deployed copy reports no difference.
- A reversed invocation of `.claude/scripts/validate-artifact.sh` names argument order as the
  fault and exits 4; a genuinely missing path with a valid type still reports `File not found` at
  exit 3.
- Scoped in-dispatch obligation for this `full` phase under `/orchestrate`:
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/validate-artifact.sh agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`
  reports 6 selected suites, 0 failed, 0 owed, exit 0. **The complete gate set is deferred to the
  orchestration close** (the once-per-invocation batch gate stage), not independently run in this
  dispatch, and this phase records that deferral in its own verification notes. Under a
  standalone, non-orchestrated run with no orchestration close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.

---

## Testing & Validation

- [x] `bash agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` exits 0 with
      `FAILED: 0` (acceptance criterion 4). *(completed: PASSED: 176, FAILED: 0)*
- [x] The failing-first case's RED output against the unfixed source-store script is captured and
      recorded (acceptance criterion 4's demonstration half). *(completed, in
      progress/phase-1-progress.json)*
- [x] A reversed invocation names argument order as the fault and does not report a missing file,
      in both the source-store and deployed copies (acceptance criterion 1). *(completed)*
- [x] All five enumerated ambiguous cases have a named regression case; a genuinely missing path
      with a valid type still reports `File not found` at exit 3 (acceptance criterion 3).
      *(completed)*
- [x] The line-4 header comment, the line-126 runtime usage echo, and the exit-code comment block
      all agree with the implemented behavior (acceptance criterion 5). *(completed)*
- [x] The chosen option and the rejected option are recorded in the script's header comment
      (acceptance criterion 2). *(completed: "ARGUMENT ORDER" header block)*
- [x] No file under `.claude/**` was hand-authored; the guard reached the deploy tree by deploy
      (acceptance criterion 6). *(completed)*
- [x] The scoped touched-path check is green, and the complete gate set is deferred to the
      orchestration close. *(completed)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/validate-artifact.sh` - swap guard, updated usage contract
  and exit-code documentation, design-rationale header block
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` - failing-first reversed
  invocation case plus the five-case ambiguous matrix
- `.claude/scripts/validate-artifact.sh` and `.claude/scripts/tests/test-validate-artifact.sh` -
  deploy-generated mirrors, never hand-authored
- `specs/545_validate_artifact_argument_order_fault/summaries/01_argument-order-fault-summary.md` -
  implementation summary, carrying the chosen-option record and the overlap correction

## Rollback/Contingency

The change is additive and confined to one guard block plus comment text in a single script, with
all test changes in a single suite. To revert, drop the guard block and restore the two usage-text
locations; no consumer changes are needed because no consumer was changed and no exit-code
vocabulary was added.

- **If the swap guard proves to have a false-positive case not enumerated here**: the predicate's
  third conjunct is the narrowing lever. Tighten rather than widen — the fallback behavior
  (predicate false, no swap detected) is today's behavior, which is correct for every case the
  task classifies as genuinely ambiguous.
- **If the deploy's fast gate is red for a reason traceable to this task's files**: fix forward in
  the source store and redeploy. Do not hand-patch `.claude/**` — that masks the divergence rather
  than fixing it, and the next regeneration wipes it.
- **If one of the three overlapping records (509, 575, 588) is dispatched mid-implementation**:
  stop and report per the dispatch's territory contract. Do not rebase onto or over a sibling's
  in-flight edits to the same two files.
- **If a defensive checkpoint is wanted before the Phase 1 edit**:
  `bash .claude/scripts/git-snapshot.sh 545 --no-revert`. Never the bare reverting form — a
  concurrent sibling is live on this working tree this cycle.

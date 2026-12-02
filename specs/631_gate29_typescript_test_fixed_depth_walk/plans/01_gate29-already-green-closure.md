# Implementation Plan: Task #631

- **Task**: 631 - Replace test-typescript-verify.sh's fixed-depth REPO_ROOT walk with a boundary-safe resolver
- **Status**: [IMPLEMENTING]
- **Effort**: 0.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/631_gate29_typescript_test_fixed_depth_walk/reports/01_fixed-depth-walk-already-fixed.md
- **Artifacts**: plans/01_gate29-already-green-closure.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The defect this task was created to fix no longer exists, and the plan phase re-measured that
independently rather than inheriting the research report's conclusion. Every acceptance criterion
in the task description is already green on live code: the fixed-depth `REPO_ROOT` walk in
`agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh` was replaced with a
git-first resolver by commit `a4e32ff9e` (2026-11-15), one day after this task record's
`recorded_at`. This is therefore a verification-and-closure plan, not a code-edit plan: its single
phase re-confirms the four green signals on live code at implementation time (never trusted on
sight, per `context/contracts/phase-closure.md`) and writes the durable no-change verdict to the
task's summary artifact. No source-store file is edited and no redeploy is performed.

### Research Integration

The research report's central finding — the defect was independently fixed before this dispatch —
is adopted, but its individual measurements were re-run rather than carried. Two of the report's
figures were confirmed verbatim and two of the task description's were refuted; see "Premise
Re-Validation Record" below for the per-claim result. The report's recommendation ("close this
task with no code change") is the basis of this plan's shape.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no `roadmap_flag` was
set, so no roadmap phases are included and no roadmap consultation was performed. The task's own
`roadmap_annotation` in `specs/state.json` already reads "gate 29 reports 0 violations and the
fixed-depth walk is already replaced -- confirm before dispatch"; this plan's single phase is that
confirmation, discharged and recorded durably.

## Premise Re-Validation Record

The dispatch's `## Premise Re-Validation` section extracted two description lines matching the
Carried-Figure Discipline's trigger shapes. Both were checked against live state at plan time
(starting commit `0ab4bbdeb`), and the results are stated explicitly below even where they only
confirm the description — per `report-format.md`'s "The premise a dispatch acts on" subsection.

| Description claim | Live measurement at `0ab4bbdeb` | Verdict |
|-------------------|----------------------------------|---------|
| "SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/typescript/**`" | The directory exists on this filesystem; the task is correctly sited here per `rules/source-store-deploy-boundary.md`'s Task Siting subsection | **CONFIRMED** (structural; moot in practice, since this plan edits no source-store file) |
| "gate 29 reports exactly ONE violation across 200 files, and it is `test-typescript-verify.sh`" | `lint-test-root-resolution.sh`: `[PASS] 0 violation(s) across 251 file(s)` | **REFUTED** — zero violations, and the file count has grown from 200 to 251 |
| "an unconditional fixed-depth walk assigns/uses `REPO_ROOT` at effective depth 5" | Lines 34-41 of the file resolve `REPO_ROOT` via `git rev-parse --show-toplevel`, with `TOOL_SRC="${REPO_ROOT:+...}"` guarding against a broken path — the lint's own sanctioned shape (a) | **REFUTED** — no fixed-depth walk remains |
| "KNOWN CASCADE: sole cause of `test-gate-registry-resolution.sh`'s case32 failure (that case invokes `--only-gate 29`)" | `test-gate-registry-resolution.sh`: `44 passed, 0 failed`. Its current `case32` concerns `--only-gate 32` against the live registry max, and no case in the suite invokes `--only-gate 29` | **REFUTED** — suite fully green, and the described cascade mechanism does not match the current suite |
| "ACCEPTANCE: lint reports 0 violations; `test-typescript-verify.sh` still passes standalone" | Lint: 0 violations. Standalone: `Passed: 15, Failed: 0`. `verify-deploy.sh --only-gate 29`: `PASS -- 1 check(s), 0 failure(s)` | **ALREADY SATISFIED** — both criteria green with no change |

Every criterion the task was created to reach is therefore met at the starting commit. There is no
remaining defect to fix, and an implementer who edits the named file would be changing
already-correct code.

## Goals & Non-Goals

**Goals**:
- Re-confirm, on live code at implementation time, the four green signals recorded above — the
  gate-29 lint, `verify-deploy.sh --only-gate 29`, `test-typescript-verify.sh` standalone, and
  `test-gate-registry-resolution.sh`.
- Write the durable no-change verdict to this task's summary artifact, naming commit `a4e32ff9e`
  as the change that satisfied the acceptance criteria and recording that it landed independently
  of this task.
- Close the task with zero source-store edits.

**Non-Goals**:
- Editing `agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh` or any
  other source-store file. The file is already correct; an edit here would be a regression risk
  with no corresponding defect.
- Running `deploy-headless.sh`. The task description's redeploy instruction is conditional on a
  source-store edit having been made; with no edit, there is nothing to deploy and no
  deployed-vs-source drift to reconcile. This plan declares no `__WHOLE_TREE__` phase for the
  same reason.
- Registering the `typescript` extension in `.claude-extensions.json`. The research report
  observed that the extension is present only as a source-store directory and appears in no
  deployed `.claude/**` path. That observation is correct but is a separate concern with its own
  trade-offs; it is outside this task's acceptance criteria and must not be folded in here.
- Amending the task description itself. The description's figures are stale, but a dispatch-era
  description is not this plan's correction target; the summary artifact is the durable carrier of
  the corrected verdict (see Phase 1's task list).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| An implementer reads the task description rather than this plan and "fixes" the already-correct git-first resolver, reintroducing a fixed-depth walk or breaking the `${REPO_ROOT:+...}` guard | H | M | Phase 1's first task is a read-only re-measurement that must be observed green *before* anything else; its task list explicitly forbids editing the file, and the Scope Hypothesis names zero source-store edits as the expected outcome |
| A sibling task's in-flight edit on this shared working tree makes one of the four signals go red for reasons unrelated to this task | M | L | Seven sibling tasks are dispatched this same cycle (588, 501, 513, 508, 521, 525, 474), none of whose declared `file_scope` includes any path this plan touches. Per the dispatch's concurrency note, a red signal in a file outside this task's own scope is reported, not "fixed" — Phase 1 names this explicitly |
| The summary artifact is written but the four signals were only assumed, not re-run | M | L | Phase 1's verification criteria require the command output, not an assertion about it; `phase-closure.md` already forbids trusting a declared verification on sight |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |

Single-phase plan; Phase 1 is therefore the final phase.

### Phase 1: Re-confirm green signals and record the no-change verdict [COMPLETED]

**Goal**: Independently re-measure all four acceptance signals on live code, then write the
durable record that this task's criteria were satisfied by a prior, independent commit and that no
further work is warranted.

**Tasks**:
- [x] Re-run the gate-29 lint and capture its exact verdict line:
      `bash agent-system/extensions/core/scripts/lint/lint-test-root-resolution.sh`
      *(completed: [PASS] 0 violation(s) across 251 file(s))*
- [x] Re-run the gate through its aggregator and capture the verdict:
      `bash .claude/scripts/verify-deploy.sh --only-gate 29`
      *(completed: PASS -- 1 check(s), 0 failure(s))*
- [x] Re-run the standalone acceptance test and capture its pass/fail counts:
      `bash agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh`
      *(completed: Passed: 15, Failed: 0)*
- [x] Re-run the suite the description named as a cascade and capture its counts:
      `bash agent-system/extensions/core/scripts/tests/test-gate-registry-resolution.sh`
      *(completed: 44 passed, 0 failed)*
- [x] Read lines 34-41 of
      `agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh` and confirm the
      git-first resolver and the `${REPO_ROOT:+...}` guard are both present. **Do not edit this
      file.** If a measurement above comes back red, STOP and report it rather than editing: with
      seven siblings active on this tree, a red signal outside this task's own `file_scope` is
      reported per the dispatch's concurrency note, not repaired here.
      *(completed: confirmed present at lines 33-42, not edited)*
- [x] Write `specs/631_gate29_typescript_test_fixed_depth_walk/summaries/01_gate29-already-green-closure-summary.md`
      per `context/formats/summary-format.md`, recording: the four captured verdicts with their
      real numbers; that commit `a4e32ff9e` ("core: clear batch-gate findings (gate8 suites,
      gate10 timeout, gate29 lint)", 2026-11-15) replaced the fixed-depth walk with the git-first
      resolver independently of this task; that both stated acceptance criteria were already
      satisfied at the starting commit; and that zero source-store files were modified. Cite
      `a4e32ff9e`, the file path, and the lint/gate/suite names as the durable anchors — never a
      task number, per `rules/no-task-references-in-deliverables.md`.
      *(completed)*
- [x] Confirm no source-store file was modified: `git status --short` shows no entry under
      `agent-system/extensions/typescript/`.
      *(completed: empty output)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: full

**Scope Hypothesis**: This phase expects to modify exactly ONE file — the summary artifact under
`specs/631_gate29_typescript_test_fixed_depth_walk/summaries/` — and ZERO files under
`agent-system/extensions/typescript/`. The implementer confirms this with the final task above
(`git status --short` showing no source-store entry). If any of the four re-measurements comes back
red, this hypothesis is wrong and the phase stops and reports rather than widening scope to a
code edit: a red signal would mean either the premise re-validation above is stale or a sibling's
concurrent edit is in play, and both outcomes are reports, not repairs.

**Files to modify**:
- `specs/631_gate29_typescript_test_fixed_depth_walk/summaries/01_gate29-already-green-closure-summary.md` -
  new file; the durable no-change verdict, with the four captured verdicts and the `a4e32ff9e`
  attribution

**Verification**:
- `bash agent-system/extensions/core/scripts/lint/lint-test-root-resolution.sh` reports
  `0 violation(s)`. Measured at starting commit `0ab4bbdeb`:
  `[PASS] lint-test-root-resolution: 0 violation(s) across 251 file(s)`. The file count is
  expected to drift as the repository grows; the violation count is the criterion, and it is
  absolute (zero), because the gate was measured green at the starting commit — no
  baseline-relative phrasing is needed.
- `bash .claude/scripts/verify-deploy.sh --only-gate 29` exits 0. Measured green at
  `0ab4bbdeb`: `[verify-deploy] PASS -- 1 check(s), 0 failure(s)`.
- `bash agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh` passes with
  zero failures. Measured green at `0ab4bbdeb`: `Passed: 15, Failed: 0`. The pass count may grow
  if cases are added; zero failures is the criterion.
- `bash agent-system/extensions/core/scripts/tests/test-gate-registry-resolution.sh` passes with
  zero failures. Measured green at `0ab4bbdeb`: `44 passed, 0 failed`.
- `git status --short` lists no modified or untracked path under
  `agent-system/extensions/typescript/`.
- The summary artifact exists, is non-empty, and passes
  `bash .claude/scripts/validate-artifact.sh specs/631_gate29_typescript_test_fixed_depth_walk/summaries/01_gate29-already-green-closure-summary.md summary`.
- **Scoped touched-path check (this phase's own in-dispatch obligation for its `full` tier)**:
  `bash .claude/scripts/verify-touched.sh specs/631_gate29_typescript_test_fixed_depth_walk/summaries/01_gate29-already-green-closure-summary.md`.
  Measured at plan time against this exact path: the selector returns no SELECT entry and one
  NO-SUITE-BY-CLASS fallback to `test-specs-artifact-corpus.sh`, which runs and passes
  (`1 passed, 0 failed`). The complete gate set is **deferred to the orchestration close**
  (`context/contracts/batch-gate-stage.md`) and is not invoked independently by this phase.

---

## Testing & Validation

- [x] All four acceptance signals re-measured green on live code at implementation time, with
      their real output captured (not asserted). *(completed)*
- [x] The git-first resolver and its `${REPO_ROOT:+...}` guard confirmed present by reading the
      file. *(completed)*
- [x] Zero files modified under `agent-system/extensions/typescript/`. *(completed)*
- [x] Summary artifact written, validating against `validate-artifact.sh`, citing `a4e32ff9e` and
      the file path as durable anchors with no task-number reference. *(completed)*
- [x] Scoped touched-path check green for the one modified path. *(completed: 1 passed, 0 failed via test-specs-artifact-corpus.sh)*

## Artifacts & Outputs

- `specs/631_gate29_typescript_test_fixed_depth_walk/summaries/01_gate29-already-green-closure-summary.md` -
  the durable no-change verdict.
- No source-store change, no commit touching `agent-system/extensions/typescript/`, no redeploy.

## Rollback/Contingency

No rollback procedure is needed for the planned work: the only write is a new summary artifact
under `specs/**`, and deleting it fully reverts the phase.

The contingency that matters is the opposite direction — an implementer who has already edited
`agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh` despite this plan's
explicit prohibition. In that case, restore the file to its committed state
(`git checkout HEAD -- agent-system/extensions/typescript/scripts/tests/test-typescript-verify.sh`
after confirming the tree is otherwise clean for that path, or taking
`bash .claude/scripts/git-snapshot.sh 631 --no-revert` first if other uncommitted work is
present), re-run the four signals to confirm they are green again, and record the excursion via
`issue-record.sh` with class `scope excursion`.

If any of the four signals is genuinely red at implementation time, do not treat this plan as
authorizing a code fix. Report the red signal with its output, check `git log` and
`git status --short` for a sibling's concurrent edit first, and let the orchestrator decide
whether a new research round is warranted — the premise re-validation above would then itself be
stale, which is a finding, not a license to widen this phase.

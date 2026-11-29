# Implementation Plan: Task #630

- **Task**: 630 - Give test-deploy-propagation.sh and test-gate-registry-resolution.sh declared known-failures rows
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: Task 629 (completed)
- **Research Inputs**: specs/630_known_failures_rows_for_two_red_suites/reports/01_premise-restale-check.md
- **Artifacts**: plans/01_premise-superseded-no-roster-rows.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/context/standards/artifact-management.md
  - .claude/context/standards/tasks.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/source-store-deploy-boundary.md
  - .claude/rules/no-task-references-in-deliverables.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The task's premise -- that `test-deploy-propagation.sh` and `test-gate-registry-resolution.sh`
are currently red and therefore need attributed rows in
`agent-system/extensions/core/scripts/tests/known-failures.txt` -- is superseded. Both suites are
green, re-confirmed independently at this plan's own starting commit (`3be7838f5`) by the real
Gate 8 mechanism: `run-all.sh --only test-deploy-propagation.sh,test-gate-registry-resolution.sh`
reports `2 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 2 total`. A row for a green suite has
no failure to annotate and would pre-annotate a genuine future regression as EXPECTED, which is
the exact harm the roster exists to prevent. The plan therefore re-measures once at implementation
time (a decision gate, because the measurement is 1 dispatch old and could in principle flip),
then discharges the task's real intent -- that the roster carry a dated, attributed judgment about
these two suites -- by recording a deliberate-exclusion comment note in the same file, mirroring
the note that file already carries for `test-typst-element-lint.sh`. Definition of done: the
roster states, dated and attributed to the actual fixing work, why neither suite is rostered; the
deployed mirror matches; and a narrowed Gate 8 run still annotates neither suite as a failure of
any kind.

### Research Integration

Key findings from `reports/01_premise-restale-check.md` carried into this plan:

- Both suites green under three independent executions (source-store copy, deployed copy, and the
  real Gate 8 `run-all.sh --only` wrapper) -- `11 passed, 0 failed` and `44 passed, 0 failed`.
- `test-deploy-propagation.sh`'s "expected-red by design" framing was itself stale and has already
  been corrected in the suite's own header by task 629 (a declared dependency of this task); the
  header now says a red A/B is "a genuine regression ... investigate it rather than treating it as
  expected."
- `test-gate-registry-resolution.sh`'s `case32` cascade was cleared by commit `a4e32ff9e`
  ("core: clear batch-gate findings (gate8 suites, gate10 timeout, gate29 lint)"), which replaced
  `test-typescript-verify.sh`'s fixed-depth `REPO_ROOT` walk with a git-first resolution.
  Separately, `case32` probes a live-derived `REGISTRY_MAX` (now 32), so it no longer touches
  gate 29 at all.
- `known-failures.txt`'s own header states the manifest is advisory and is "the single source of
  truth for which suites are known-failing" -- i.e. a record of what IS failing, not a forecast.
- The literal measurement the description asserted (`grep -c` returning 0 for both basenames) is
  still true and was re-confirmed at this plan's starting commit; it is the description's implied
  precondition (that the suites are failing) that is false.

### Premise Re-Validation (this dispatch's own measurement)

Re-derived at starting commit `3be7838f5`, not inherited from the dispatch description or from
the research report:

| Claim in the dispatch description | Re-measured result | Verdict |
|---|---|---|
| `grep -c` returns 0 for each suite in `known-failures.txt` | `0` and `0` | CONFIRMED, unchanged |
| `test-deploy-propagation.sh` assertions A/B are expected-red by design | suite PASSES under the Gate 8 wrapper | FALSE today |
| `test-gate-registry-resolution.sh` `case32` fails via a gate-29 cascade | suite PASSES under the Gate 8 wrapper | FALSE today |
| Acceptance: "a Gate 8 run annotates both EXPECTED rather than NEW" | `0 failed (0 expected, 0 NEW)` -- nothing to annotate | UNSATISFIABLE as written |

Command and verbatim tally:

```
bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-propagation.sh,test-gate-registry-resolution.sh
[run-all] 2 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 2 total
```

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was provided to this dispatch (`roadmap_path` absent, `roadmap_flag` not set);
no roadmap phases are included.

## Goals & Non-Goals

**Goals**:

- Re-measure both named suites once at implementation time, so the recorded outcome rests on a
  live measurement rather than on a 1-dispatch-old one.
- Leave `known-failures.txt` carrying a dated, attributed statement of why neither suite is
  rostered, citing durable anchors only (suite names, commit `a4e32ff9e`, the suites' own
  headers, the `run-all.sh --only` command) -- never a bare task number, which that file's own
  header and `no-task-references-in-deliverables.md` both prohibit for this path.
- Keep the deployed mirror (`.claude/scripts/tests/known-failures.txt`) consistent with the
  source store via `deploy-headless.sh`, per the task description's own redeploy directive.
- Preserve the roster's binary signal: a future regression in either suite must still arrive as
  NEW, not pre-annotated EXPECTED.

**Non-Goals**:

- Adding any pipe-delimited row for either suite while it is green (see Decisions).
- Re-investigating or re-applying the fixes that already landed (task 629's header correction;
  commit `a4e32ff9e`'s `REPO_ROOT` resolver).
- Touching the separate seven-suite roster work, which enumerates its own suites and does not
  include these two.
- Reconciling task 631's `[NOT STARTED]` status against the fix commit `a4e32ff9e` already
  applied. Out of this task's `file_scope`; carried as a follow-up note instead (see Artifacts &
  Outputs).
- Any change to `run-all.sh`, the suites themselves, or the gate registry.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A suite is intermittently red and happened to pass on every check | M | L | Phase 1 re-measures at implementation time and is a real decision gate: a red result routes Phase 2 to the row-authoring branch instead of the exclusion-note branch. Neither suite is described anywhere (header, comment, TODO.md) as load-sensitive, unlike the suites that already carry `intermittent`/`load-sensitive` rows. |
| The exclusion note is mistaken for a row by `run-all.sh`'s parser | H | VL | The note is `#`-prefixed; the file's header states `#` lines are ignored. Phase 2 verifies `grep -c` for both basenames still returns 0 and that the roster's row count is unchanged. |
| A comment-only edit is read as scope creep beyond "no change" | L | M | The file already carries exactly this shape of note for `test-typst-element-lint.sh` ("deliberately excluded because its redness traced to ..."), so the note follows an established in-file precedent rather than inventing a convention. |
| `deploy-headless.sh`'s inline `--skip-slow` battery reports an unrelated red gate (exit 3) and stalls the phase | M | M | Phase 3 runs the deploy with `--skip-verify` and discharges its own obligation with a scoped touched-path check, deferring the complete gate set to the orchestration close. The inline battery's scope exceeds this phase's edit scope and was deliberately NOT measured at plan time, so it is not named as a criterion (see Decisions). |
| Someone later re-files the same task from the still-stale description | M | M | The exclusion note is the durable, in-tree answer a future pass will find at the roster itself, not only in this task's `specs/**` artifacts. |

## Decisions

- **No pipe-delimited row is authored for either suite while it is green.** Grounds: the
  manifest's own header defines it as the single source of truth for which suites ARE
  known-failing, and `run-all.sh` reads it only to decide EXPECTED vs. NEW. A row for a passing
  suite has no referent and would convert a genuine future regression into a silent EXPECTED.
  This decision is the research report's recommendation, adopted; it is not re-litigated here.
- **The task's intent is discharged by a dated exclusion note rather than by a no-op close.** The
  description's stated acceptance ("dated, attributed rows") is unsatisfiable, but its underlying
  concern -- that the roster carry a considered, attributed judgment about these two suites -- is
  satisfiable and lands inside the task's declared `file_scope`
  (`agent-system/extensions/core/scripts/tests/known-failures.txt`).
- **`deploy-headless.sh` is invoked with `--skip-verify` and the complete gate set is deferred to
  the orchestration close.** Grounds: a default-mode deploy runs an inline
  `verify-deploy.sh --skip-slow` battery whose scope far exceeds this task's single comment-only
  edit. That battery was NOT measured green at starting commit `3be7838f5` (measuring it would
  cost several minutes for a comment edit), so no absolute criterion over it is phrased here --
  per plan-format.md's baseline-relative rule, an unmeasured baseline must not be asserted as
  green, and the honest alternative is to scope the phase's own criterion to its touched paths and
  name the deferral explicitly. Exit code 4 (tree modified, inline verification suppressed) is the
  expected, documented outcome of that invocation, not a failure.
- **Phase 1 is a real decision gate, not a formality.** Its measurement selects Phase 2's branch;
  a red result reinstates the description's original row-authoring work rather than the exclusion
  note.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel. This plan is a linear chain, so each wave
holds one phase.

---

### Phase 1: Re-measure both suites and select the branch (decision gate) [COMPLETED]

**Goal**: Establish, by live measurement at implementation time, whether either named suite is
currently red -- and record which branch Phase 2 therefore takes. This phase writes no files.

**Tasks**:

- [x] Record the implementation-time starting commit: `git rev-parse HEAD`. *(completed:
      c4911fb35e47a0037bfa515c077ac003f29a638d)*
- [x] Run the real Gate 8 mechanism, narrowed to exactly the two suites:
      `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-propagation.sh,test-gate-registry-resolution.sh`
      and capture the tally line verbatim. *(completed: `2 passed, 0 failed (0 expected, 0 NEW),
      0 skipped, 2 total`; both suites `[PASS]`)*
- [x] Confirm the roster still carries no row for either suite:
      `grep -c test-deploy-propagation agent-system/extensions/core/scripts/tests/known-failures.txt`
      and the same for `test-gate-registry-resolution` (expect `0` and `0`). *(completed: `0` and
      `0`, confirmed)*
- [x] Select the branch and state it explicitly before proceeding:
      - **GREEN branch** (expected; tally shows `0 failed` and both suites `[PASS]`): Phase 2
        authors the exclusion note.
      - **RED branch** (either suite `[FAIL]`): Phase 2 instead authors one dated, attributed
        pipe-delimited row per red suite, following the file's `basename|category|reason|owner`
        format with a durable-anchor owner (never a bare task number), and Phase 3's verification
        additionally requires the Gate 8 tally to annotate that suite EXPECTED rather than NEW.
      *(completed: GREEN branch selected -- tally shows `0 failed` and both suites `[PASS]`)*
- [ ] If the RED branch is taken, record the divergence from this plan's expected branch via
      `issue-record.sh` (`--kind issue --class "..." --severity minor`) before continuing.
      *(deviation: skipped — not applicable, GREEN branch was taken, no divergence to record)*

**Timing**: 0.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The phase modifies no files, and its single covering check is
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-propagation.sh,test-gate-registry-resolution.sh`
-- the real Gate 8 code path for exactly the two suites under judgment, which is also the
measurement the phase exists to produce.

**Files to modify**:

- none (measurement only)

**Verification**:

- The `run-all.sh --only` tally line is captured verbatim, naming both suites and their
  pass/fail state.
- Both `grep -c` probes are recorded with their numeric results.
- The selected branch (GREEN or RED) is stated explicitly, with the tally line as its evidence.

---

### Phase 2: Record the roster's judgment about both suites [COMPLETED]

**Goal**: Leave `known-failures.txt` carrying a dated, attributed statement of the branch Phase 1
selected -- on the GREEN branch, a deliberate-exclusion comment note; on the RED branch, the
attributed rows the description originally asked for.

**Tasks**:

- [x] **GREEN branch only**: append a `#`-prefixed note block at the end of
      `agent-system/extensions/core/scripts/tests/known-failures.txt`, in the same shape as the
      file's existing `test-typst-element-lint.sh` exclusion note. It must state, in prose:
      - that `test-deploy-propagation.sh` and `test-gate-registry-resolution.sh` were each
        evaluated for a row and deliberately NOT rostered;
      - the date of the evaluation and the verbatim tally line from Phase 1's `run-all.sh --only`
        run as its evidence;
      - the attribution for each: `test-deploy-propagation.sh`'s assertions A/B pass on the live
        deploy path and its own header now says a red A/B is a genuine regression to investigate,
        not an expected failure; `test-gate-registry-resolution.sh`'s `case32` cascade was cleared
        by commit `a4e32ff9e`, and `case32` now probes a live-derived `REGISTRY_MAX` rather than
        gate 29;
      - the re-add condition, matching the existing typst note's shape: re-add a row here if
        either suite is red again against a clean, fully-committed tree.
      - Cite durable anchors only -- suite basenames, the commit sha, the suites' own headers, the
        `run-all.sh --only` command. **No task numbers**: this file lives under
        `agent-system/extensions/**`, where `no-task-references-in-deliverables.md` and the file's
        own header both prohibit them.
      *(completed: 14-line comment-only note appended; no task-number reference confirmed)*
- [ ] **RED branch only**: author one `basename|category|reason|owner` row per red suite instead
      of the note, with `category` drawn from the file's declared enum
      (`real-defect`/`intermittent`/`load-sensitive`/`wip-transient`), a reason naming the real
      cause rather than a bare "flaky", and a durable-anchor owner (or the literal `needs-owner`).
      Do not write the note in this case.
      *(deviation: skipped — not applicable, GREEN branch was taken)*
- [x] Confirm the parser's view of the file is unchanged by the edit (GREEN branch): the row count
      and both `grep -c` probes are identical to Phase 1's recorded values.
      *(deviation: altered — verified via anchored row-pattern grep (`^suite.sh|`, unchanged at
      0 for both) and total pipe-delimited row count (unchanged at 3) instead of the literal
      naive-substring `grep -c`, since the note's own prose mentions of both suite names make
      that naive probe return 3/3 rather than 0/0 by the same mechanism the file's pre-existing
      `test-typst-element-lint.sh` exclusion note already exhibits (`grep -c test-typst-element-lint`
      returns 1, not 0). The real invariant — no new pipe-delimited row, row count unchanged —
      holds.)*
- [x] Run the scoped check named in the Tier Justification below and record its verdict.
      *(completed: `verify-touched.sh` selected the 4 predicted suites
      (test-gate8-expected-new-distinction.sh, test-orchestrate-cycle-plan.sh,
      test-run-all-failure-reporting.sh, test-run-all-selection.sh); all 4 PASS, 0 owed, exit 0)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/known-failures.txt`
-- `suite_selection_select` run at plan time over this phase's whole `Files to modify` set returns
exactly `test-gate8-expected-new-distinction.sh`, `test-orchestrate-cycle-plan.sh`,
`test-run-all-failure-reporting.sh`, `test-run-all-selection.sh`, which are the suites that read
this manifest and so the cheapest set that covers a change to it.

**Scope Hypothesis**: On the GREEN branch (the branch Phase 1 is expected to select, and the one
these counts describe), this phase's edit is comment-only: roughly 8-14 added lines, every one
`#`-prefixed, zero new pipe-delimited rows, and no existing line modified or removed. Confirm with
`git diff -- agent-system/extensions/core/scripts/tests/known-failures.txt` (every added line
begins `+#`) and by re-running Phase 1's two `grep -c` probes (still `0` and `0`). On the RED
branch this hypothesis is void by construction -- that branch adds one pipe-delimited row per red
suite -- and the implementer records the actual shape instead rather than forcing the edit to fit
these counts.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/known-failures.txt` - GREEN branch: append a
  `#`-prefixed deliberate-exclusion note for both suites. RED branch: add one attributed row per
  red suite.

**Verification**:

- `git diff` on the file shows only the intended branch's change, and on the GREEN branch every
  added line is a comment.
- `grep -c` for both suite basenames returns the same values Phase 1 recorded (GREEN branch: `0`
  and `0`).
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/known-failures.txt`
  reports its narrowed pass with no NEW failure.
- The note (GREEN branch) contains no task-number reference, checked by reading the added hunk.

---

### Phase 3: Redeploy and confirm the roster's behavior is unchanged [COMPLETED]

**Goal**: Propagate the source-store edit into this repo's deployed `.claude/` tree, and confirm
that a narrowed Gate 8 run still reports exactly what Phase 1 measured -- so the roster's
EXPECTED/NEW signal is provably unaffected by the edit.

**Tasks**:

- [x] Redeploy from the source store:
      `timeout 540 bash agent-system/extensions/core/scripts/deploy-headless.sh --skip-verify /home/benjamin/.config/nvim`
      with the Bash-tool `timeout` parameter raised to `600000` per
      `context/patterns/external-process-wait.md` Rule 1. Exit `4` is the expected, documented
      outcome of `--skip-verify` (tree modified, inline verification deliberately suppressed and
      deferred, per this plan's Decisions) -- treat exit `1` or `2` as a real failure, and on an
      inner-bound exit `124` re-check whether the deploy landed (RESULT marker) before concluding
      failure. *(completed: RESULT=landed_verify_skipped, exit 4 as expected)*
- [x] Confirm propagation reached the deployed mirror:
      `diff agent-system/extensions/core/scripts/tests/known-failures.txt .claude/scripts/tests/known-failures.txt`
      reports no difference. *(completed: no difference)*
- [x] Re-run the narrowed Gate 8 mechanism and compare against Phase 1's recorded tally:
      `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-propagation.sh,test-gate-registry-resolution.sh`.
      GREEN branch: the tally must still read `0 failed (0 expected, 0 NEW)` -- the edit must not
      have converted anything into an EXPECTED annotation. RED branch: the tally must now annotate
      each rostered red suite EXPECTED rather than NEW. *(completed: `2 passed, 0 failed (0
      expected, 0 NEW), 0 skipped, 2 total` -- identical to Phase 1's tally)*
- [x] Run the scoped touched-path check over this phase's own touched paths:
      `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/known-failures.txt .claude/scripts/tests/known-failures.txt`
      and record its verdict. *(completed: invoked with `--task-dir` per the dispatch's Batch
      Gate Deferral directive; same 4 suites selected as Phase 2, all PASS, 0 owed, exit 0)*
- [x] State explicitly in the dispatch's own record that the complete gate set is **deferred to
      the orchestration close** (`context/contracts/batch-gate-stage.md`'s once-per-invocation
      batch gate stage) and is NOT discharged inside this dispatch. *(completed: stated in
      progress/phase-3-progress.json objective 5 and in this dispatch's own summary)*
- [x] Record the follow-up note for task 631 (its `[NOT STARTED]` status is unreconciled against
      commit `a4e32ff9e`, which already applied the fix it describes) in this task's own
      `specs/**` record -- not in any file under `agent-system/extensions/**`. *(completed: via
      issue-record.sh, class stale-task-status, severity minor)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, which regenerates the entire
  deployed `.claude/` tree from the source store; the reserved sentinel declares that whole-tree
  claim so a concurrently-admitted task that would also regenerate the tree is serialized against
  this one.

**Verification**:

- The deploy reports its artifact count / RESULT marker and exits `4` (the documented
  `--skip-verify` outcome); exit `1`/`2` fails the phase.
- `diff` between the source-store and deployed `known-failures.txt` is empty.
- The narrowed `run-all.sh --only` tally matches the branch's expectation stated above, compared
  line-for-line against the tally Phase 1 recorded.
- `bash .claude/scripts/verify-touched.sh <the two touched known-failures.txt paths>` reports its
  narrowed pass with no NEW failure.
- The deferral of the complete gate set to the orchestration close is stated explicitly; this
  phase does NOT invoke the full battery itself.

---

## Testing & Validation

- [ ] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-propagation.sh,test-gate-registry-resolution.sh`
      run twice (Phase 1 and Phase 3) with matching tallies.
- [ ] `grep -c` for both suite basenames in `known-failures.txt` unchanged across the edit (GREEN
      branch: `0` and `0`).
- [ ] `git diff` on `known-failures.txt` shows only comment lines added (GREEN branch).
- [ ] `diff` between source-store and deployed `known-failures.txt` is empty after redeploy.
- [ ] `bash .claude/scripts/verify-touched.sh` over the touched paths reports no NEW failure.
- [ ] The added hunk contains no task-number reference (required for this path by
      `no-task-references-in-deliverables.md` and by the file's own header).
- [ ] Complete gate set deferred to, and discharged at, the orchestration close.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/tests/known-failures.txt` - carrying the dated
  deliberate-exclusion note for both suites (GREEN branch) or their attributed rows (RED branch).
- `.claude/scripts/tests/known-failures.txt` - regenerated deployed mirror, byte-identical to the
  source-store file.
- `specs/630_known_failures_rows_for_two_red_suites/summaries/01_*-summary.md` - the
  implementation summary, which must record: the live tally measured at implementation time, the
  branch taken, and that the description's original acceptance criterion was unsatisfiable because
  the suites were independently fixed after the description was written (task 629 for
  `test-deploy-propagation.sh`; commit `a4e32ff9e` for `test-gate-registry-resolution.sh`'s
  cascade).
- Follow-up note (record only, no edit): task 631 is still `[NOT STARTED]` although commit
  `a4e32ff9e` already applied the fix it describes; a future pass over task 631 should reconcile
  its status rather than re-investigate.

## Rollback/Contingency

- **The edit is a single-file, comment-only append.** To revert before any commit, re-apply the
  file's committed content with a targeted `git checkout -- <path>` only after taking a durable,
  non-reverting checkpoint first (`bash .claude/scripts/git-snapshot.sh 630 --no-revert`); for a
  genuine whole-tree rollback instead, follow `context/contracts/recovery.md`'s rollback rung for
  the exact invocation shape, including its out-of-scope override flag. Preferred over either:
  simply edit the note back out, since nothing else in the tree depends on it.
- **If Phase 1 measures a suite red (the RED branch)**: this is a planned contingency, not a
  failure. Phase 2 authors the attributed row instead of the note, and Phase 3's tally criterion
  becomes "annotated EXPECTED rather than NEW". No phase is skipped and no exclusion record is
  needed, because the branch is carried inside Phase 2 rather than in a separate phase.
- **If the redeploy fails (exit 1 or 2)**: the source-store edit is already committed by Phase 2
  and is the authoritative copy; the deployed mirror is a disposable artifact that the next
  deploy regenerates. Mark Phase 3 `[PARTIAL]`, record the failure via `issue-record.sh`, and
  leave the source store as the record of truth rather than hand-patching anything under
  `.claude/**`.

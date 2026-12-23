# Implementation Plan: Task #913

- **Task**: 913 - Correct /slice command text against its own scripts and cut per-invocation cost
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None
- **Research Inputs**: None (light tier; the task description carries the measured evidence)
- **Artifacts**: plans/01_correct-slice-command-text.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Seven measured defects in `agent-system/extensions/git/commands/slice.md` fall into two classes:
three places where the command text contradicts the scripts it drives, and four surfaces that
re-pay a cost on every invocation. All seven sites are in one file with no ordering edge between
them, so they land in one editing phase; a second phase redeploys, because the deployed
`.claude/commands/slice.md` is what an operator's next `/slice` actually reads and because gate 5
(manifest-driven content-hash equality, `@extensions`+`.claude`) goes red on a committed-but-
undeployed source-store edit. Done when every invocation example matches the script's real
subcommand dispatch, STEP 5 item 1 carries the all-merged continuation arm, both maturity call
sites state their globals, and items 6/7/10/12 are each changed or carry a stated reason to stay.

### Research Integration

No research round ran (route verdict `light_plan`). The edit sites below were confirmed by
direct reads of the three files named in the task description; line numbers are from the source
store at the starting commit and are a Scope Hypothesis, not a fact — the implementer re-locates
each by its anchor text at HEAD.

## Goals & Non-Goals

**Goals**: every `slice-series.sh` invocation example matches the script's real argument contract;
STEP 5 item 1 admits the all-merged continuation case its own diagnosis paragraph and
`ss_check_locked_slice_paths` already permit; both maturity call sites state their globals; items
6, 7, 10 and 12 each changed or carrying a stated reason to stay.

**Non-Goals**: editing `agent-system/extensions/git/scripts/slice-series.sh` (read-only here, task
914 owns it) — including `ss_usage`'s own omission of `landing-mode`, recorded below but not
fixed; adding `Agent`/`Skill` to `allowed-tools` to make STEP 2.5 delegable; any change to
`slice.md`'s frontmatter or the git extension's README row for `/slice` — these corrections are
corrective, not a repurposing, so both registration descriptions were reviewed against the new
content and stay accurate.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A "cut the redundant surface" edit removes text a later step reads | H | M | Every deletion is replaced by a one-line back-reference; grep each cut term for remaining consumers first |
| Gate 5 already red at the starting commit (`core` is reported stale) | M | H | Phase 2 measures gate 5 before and after the redeploy and compares, never asserting an absolute clean pass |
| Item 10's short-circuit changes which target a plan-resume invocation cuts | H | L | Fire only on exactly one work-ref match with no conflicting named target |

## Decisions

- **One editing phase, not seven.** All seven sites are in one file: they conflict on territory
  with each other and carry no ordering edge, so a per-finding phase split would be thematic only.
- **Item 6 is fixed by a scoping rule plus a loud-degrading threshold, not by delegation.**
  `allowed-tools` carries neither `Agent` nor `Skill`, and STEP 2.5's own text asserts that twice;
  adding either is a materially larger change than this task's scope and is listed as a non-goal.
- **Item 12 is fixed by saying it once and naming the fix**, not by deleting the block: the
  `verification_scope.closing_gate` / `project_gates` declaration is what lifts UNVERIFIABLE, and
  naming it is more useful than three restatements.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Correct slice.md against its scripts and cut the re-paid surfaces [COMPLETED]

**Goal**: All seven findings resolved in the one source-store file.

**Tasks**:
- [x] (5) Audit **every** `slice-series.sh` invocation example against the script's real argument
      contract. Fix the two known-wrong ones — `check <target> ${work_ref} <candidate-path>` at
      roughly `slice.md:1247` (STEP 4c item 1) and `:1330` (STEP 4d item 2) — to the real form
      `check <document-path|->`, stating that `check` reads target and work_ref from the document.
      Audit against **both** `ss_usage` (`slice-series.sh:453-461`) and the real subcommand
      dispatch (`slice-series.sh:3026-3089`), which accepts nine subcommands; `ss_usage` itself
      omits `landing-mode`, so `slice.md`'s `landing-mode get`/`set` examples are correct and must
      not be "corrected" away. Record that `ss_usage` omission as a finding for task 914 via
      `issue-record.sh`; do not edit the script. *(completed: both wrong check examples fixed to
      the one-argument form; every other invocation example in the file audited against
      ss_main's real dispatch and ss_usage and already matched; landing-mode omission recorded
      via issue-record.sh for task 914)*
- [x] (4) Add STEP 5 item 1's missing fourth arm, between the repair and refusal branches:
      **continuation branch** — reached when no slice in the durable document is `pushed` or
      `open`, the draft drops only `merged` ids, and every id the draft retains carries a
      byte-identical `paths` and `old_path_claims` array. Write and build. Cite
      `ss_check_locked_slice_paths` (`slice-series.sh:1108-1130`) as the authority: dropping a
      `merged` id is permitted, while a retained id's arrays stay immutable in all three states.
      Narrow the refusal branch's "every other case ... drops a locked id" so it no longer
      swallows this shape. *(completed: continuation branch added between repair and refusal;
      refusal branch's drop condition narrowed to "drops a pushed/open id")*
- [x] (11) At both maturity call sites — `slice.md:251-253` (`goal_maturity_evaluate`) and
      `:288-292` (`milestone_maturity_evaluate`) — state at the call site that the function
      prints nothing and sets `GOAL_MATURITY_VERDICT`/`MILESTONE_MATURITY_VERDICT` (plus `_CLAUSE`,
      `_MESSAGE`) as globals, and that the `ready`/`refuse` branch is selected by reading that
      variable. Make the per-candidate verdict line in the milestone loop explicitly a line the
      command composes from the globals, never an echo of the function's output. *(completed:
      both call sites now state the globals explicitly; the milestone loop's two verdict lines
      are now explicitly keyed off $MILESTONE_MATURITY_VERDICT)*
- [x] (6) Give STEP 2.5 a scoping rule and a loud-degrading threshold: a stated measured
      threshold over the `git diff --shortstat <target> ${work_ref}` figures STEP 2 already
      computes, above which the pass declares itself degraded **by name**, states the narrower
      subject it actually reviewed, and is forbidden from printing the bare
      `reviewed <target>..<work_ref>; nothing found.` line. Keep the zero-findings line only for a
      pass that actually covered its whole subject. *(completed: 50-file/2,000-line threshold
      added, reusing STEP 2's own shortstat figures; degraded pass names itself, narrows to
      declared file_scope or the 50 most-recently-touched files, and prints a distinct
      zero-findings line scoped to that narrower subject)*
- [x] (7) In STEP 2, add the single-candidate print-and-continue rule beside the existing
      free-text rule: when the selectable candidate set holds exactly one member (free entry is
      never counted, and no in-flight series was found), print the resolved target line and skip
      the `AskUserQuestion` entirely. *(completed: rule added immediately after the free-text
      match, with the non-ancestor/empty-difference exclusion and empty-set fallback stated)*
- [x] (10) Add a plan-resume short-circuit so the `--plan` -> `/slice` round trip does not re-run
      STEP 1's maturity loop and STEP 2.5's review pass. Fire it only when exactly one
      `<plan_dir>/*.json` matches the current work ref by live `git rev-parse` **and** either no
      target was named on this invocation or the named target equals the plan's own recorded
      `target`; then print one line naming the plan being resumed, adopt its recorded target, and
      skip both surfaces. State plainly that a mismatched or ambiguous lookup falls through to
      the full path unchanged. *(completed: short-circuit added in STEP 1 after the
      integration-branch check and before the goal/milestone maturity work; adopts the matched
      plan's target/slice_grain and jumps to STEP 4, skipping STEP 2.5; fall-through stated for
      zero/multiple matches or a disagreeing named target)*
- [x] (12) Collapse the thrice-printed "neither declared" greenness text: STEP 3's block
      (`:580-587`) states it once and names the declaration that lifts it
      (`verification_scope.closing_gate` / `project_gates`); STEP 4's bar-report sentence
      (`:967-968`) and STEP 5 item 4's not-measured line (`:1509-1522`) become one-line
      back-references to it rather than restatements. Before deleting any sentence, grep the terms
      it carries for other consumers. *(completed: STEP 3 kept as the sole canonical statement;
      STEP 4's four-branch restatement collapsed to one back-reference line; STEP 5 item 4's
      skipped-no-command and not-measured lines reworded to back-reference STEP 3 instead of
      repeating "CI is the sole authority"; STEP 6's own cross-reference wording kept in sync;
      grepped each removed phrase for other consumers before editing — none found beyond the
      STEP 6 cross-reference, which was updated to match)*
- [x] Verify the net line change against the plan's hypothesis and record the measured figure.
      *(completed: measured +76 net lines (120+/44-) against a -40 hypothesis; divergence
      recorded in the Scope Hypothesis block above and via issue-record.sh, not forced)*

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-greenness.sh,test-slice-series.sh` is the covering check — the four suites `suite_selection_select` returned for this phase's whole declared path set, named in its source-store form because `verify-touched.sh` would run them against the not-yet-redeployed deployed mirror and prove nothing about this edit.

**Scope Hypothesis**: Seven edit sites in one file, net about -40 lines with the STEP 5 arm adding roughly 10 back; the line numbers above are from the starting commit. The implementer re-locates each site by its anchor text at HEAD, measures the real net with `git diff --shortstat`, and records any divergence rather than forcing the estimate.

**Measured (divergence recorded)**: `git diff --shortstat 346108dfc -- agent-system/extensions/git/commands/slice.md` reports `122 insertions(+), 39 deletions(-)`, a net of **+83 lines**, the opposite sign from the -40 hypothesis (the figure grew slightly from an initial +76 measurement once the two static-test regressions caught during Phase 1's own verification run were fixed by restoring the STEP 4 present/absent fork pair and the "claim was made" phrasing rather than by reverting the collapse). The three per-invocation-cost items that add new control flow (6's threshold, 7's single-candidate rule, 10's plan-resume short-circuit) are each net-new explanatory prose, not pure deletions, and item 12's collapse (now 26 insertions/28 deletions after those fixes) is close to a wash because its replacement back-reference text — and the literal phrases two existing static tests require verbatim — is itself non-trivial. Recorded via `issue-record.sh` (class: scope hypothesis divergence) rather than forced to match the original estimate.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - all seven corrections above

**Verification**:
- Every `slice-series.sh` example in the file matches the real subcommand dispatch; no example
  passes `<target> ${work_ref}` to `check`.
- STEP 5 item 1 names four branches, and the continuation branch's condition names
  `pushed`/`open` absence, merged-only drops, and byte-identical retained arrays.
- Both maturity call sites name their globals.
- Items 6, 7, 10, 12 each changed in the file, or carry an in-file stated reason to stay.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh
  --only test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-greenness.sh,test-slice-series.sh`
  passes (the mode export is required so the pre-redeploy source-store edit, not the deployed
  mirror, is the subject). **Measured**: test-orchestrate-build-dispatch.sh,
  test-slice-greenness.sh, and test-slice-series.sh all pass fully (47 + 264 assertions, 0
  failed). test-batch-admission-lib.sh passes 144/145, with its one failure ((21e), a
  git-subprocess-count assertion in core's batch-admission-lib.sh, unrelated to this phase's
  sole edit target and already carrying 33 prior occurrences in `central-errors.jsonl`)
  confirmed pre-existing and recorded via `issue-record.sh` rather than treated as a regression.
  Two static-test regressions were caught and fixed during this measurement: STEP 4's
  `--local-greenness` present/absent fork pair (collapsed away, then restored in short form) and
  the literal "claim was made" phrasing (briefly reworded to "is made", then reverted) — both
  existing invariants test-slice-greenness.sh/test-slice-series.sh already encode.
- Gate 5 (deployed-vs-source content-hash equality) is **deferred by name to Phase 2** — it
  cannot be clean here, because this phase commits a correct-but-undeployed source-store edit.

---

### Phase 2: Redeploy and close [IN PROGRESS]

**Goal**: The corrected command text reaches the deployed tree an operator's `/slice` actually
reads, and the drift Phase 1 deliberately created is closed.

**Tasks**:
- [x] Measure gate 5 at HEAD **before** redeploying and record the result verbatim — the repo's
      deploy-freshness context reports `core` already stale, so a non-green starting state is
      expected, not a new failure. *(completed: `bash .claude/scripts/verify-deploy.sh
      --only-gate 5` reports FAIL, 6 findings -- 5 pre-existing `core` paths
      (scripts/lib/batch-admission-lib.sh, scripts/orchestrate-build-dispatch.sh,
      scripts/orchestrate-cycle-plan.sh, scripts/tests/test-batch-admission-lib.sh,
      scripts/tests/test-git-commit-phase.sh) plus the expected `git: commands/slice.md` finding
      this phase's own Phase 1 edit produced)*
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout`
      parameter raised to 600000, per `context/patterns/external-process-wait.md` Rule 1).
      *(completed: exited 0, RESULT=landed_verify_clean, 43 checks/0 failures)*
- [x] Re-measure gate 5 and confirm the post-redeploy result names no path belonging to the git
      extension and is no worse than the pre-redeploy baseline just recorded. *(completed:
      `verify-deploy.sh --only-gate 5` now PASSes with 0 findings -- strictly better than the
      pre-redeploy baseline's 6 findings, and names no git-extension path)*
- [x] Confirm the deployed `.claude/commands/slice.md` carries Phase 1's corrections. *(completed:
      `.claude/commands/slice.md` is byte-identical to the source-store copy; spot-checked the
      `check <candidate-path>` fix and the Continuation branch text both present)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: Gate 5 is expected non-green at the starting commit because `core` is
reported stale; the implementer measures it rather than assuming either state, and phrases the
post-redeploy verdict relative to that measured baseline.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `agent-system/extensions/git/commands/slice.md` - read-back confirmation only, no new edit

**Verification**:
- `deploy-headless.sh` exits 0 within its bounded wait. **Measured**: exited 0,
  `RESULT=landed_verify_clean`, 43 checks/0 failures.
- Gate 5 post-redeploy result compared against the recorded pre-redeploy baseline, naming no
  git-extension path. **Measured**: `verify-deploy.sh --only-gate 5` now PASSes with 0 findings
  (baseline had 6: 5 `core` paths plus `git: commands/slice.md`) — strictly better, and no
  git-extension path is named.
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md` passes
  (now meaningful, the deployed mirror having been refreshed), and the complete gate set is
  deferred to the `/orchestrate` orchestration close per `context/contracts/batch-gate-stage.md`
  — this phase runs no independent full battery. **Measured**: the invocation's own
  `run-all.sh` exits non-zero via `test-batch-admission-lib.sh`'s pre-existing (21e)
  git-subprocess-count flake, recorded via `issue-record.sh` and already present under the
  identical measurement during Phase 1 (same count instability, unrelated to this task's edit
  target). The two suites actually covering the touched area —
  `test-slice-greenness.sh` and `test-slice-series.sh` — both pass fully against the freshly
  redeployed tree, as does `test-orchestrate-build-dispatch.sh`; `test-batch-admission-lib.sh`'s
  other 144 assertions pass. The deployed `.claude/commands/slice.md` was independently
  confirmed byte-identical to the corrected source-store file.

## Testing & Validation

- [ ] The four selected suites pass with `CORE_TEST_SUBJECT_MODE=source-store` after Phase 1.
- [ ] No `slice-series.sh` invocation example in `slice.md` contradicts the script's dispatch.
- [ ] Gate 5 post-redeploy is no worse than its recorded pre-redeploy baseline.
- [ ] Each of items 4, 5, 6, 7, 10, 11, 12 is traceable to a hunk in the Phase 1 diff, or to an
      in-file stated reason to stay.

## Artifacts & Outputs

- `agent-system/extensions/git/commands/slice.md` (corrected)
- Regenerated `.claude/**` deploy tree (Phase 2)
- `specs/913_correct_slice_command_text_against_its_scripts/summaries/01_*-summary.md`
- An `issues.jsonl` entry recording `ss_usage`'s `landing-mode` omission for task 914

## Rollback/Contingency

Both phases are additive to one tracked markdown file plus a regenerable deploy tree. To revert,
`git revert` the Phase 1 commit and redeploy; the deploy tree is a disposable artifact and needs
no separate rollback. If Phase 1's STEP 5 arm proves wrong against `ss_check_locked_slice_paths`
on a closer read, drop that one task and land the other six, recording the exclusion.

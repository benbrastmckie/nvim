# Implementation Plan: Task #869

- **Task**: 869 - slice_plan_sourced_admission_carve_out
- **Status**: [IMPLEMENTING]
- **Effort**: 3.5 hours
- **Dependencies**: None open (the declared dependency `scope_milestone_gate_to_fresh_cut_path`
  and the serialization precondition are both `completed`)
- **Research Inputs**: specs/869_slice_plan_sourced_admission_carve_out/reports/01_plan-sourced-admission-carve-out.md
- **Artifacts**: plans/01_plan-sourced-admission-carve-out.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: b6df74f41

## Overview

The admission verdict that refuses a fresh `/slice` cut is a statement about milestone territory;
a hand-authored, `check`-validated slice plan does not read milestone territory at all, yet is
structurally unreachable behind that verdict. This plan narrows exactly one gate's reach over
exactly one drafting source: the bind in `commands/slice.md` STEP 2's `**Otherwise**:` branch
becomes conditional on a plan lookup, step order stays unchanged, and the lookup is attempted
only when a refusal is already pending on the milestone grain. Three phases: the command-file
change, the test-suite boundary assertions, then the redeploy and close.

### Research Integration

The research round resolved both questions the description deferred, and this plan adopts both
with their stated reasons:

- **Shape (SCOPE item 1): the second shape** — step order unchanged, bind conditional. Shape 1
  (moving STEP 4's lookup ahead of STEP 2) would require renumbering steps that are cited by
  literal string outside the command file, including one live runtime output string in
  `batch-admission-lib.sh` and a test fixture asserting that exact string. Shape 2 touches none
  of them.
- **Goal grain (SCOPE item 4): refuse the carve-out.** The plan-document schema (`series_id`,
  `target`, `work_ref`, `bar`, `not_landing`, `slices`) carries no grain field, so a plan cannot
  declare which grain it was authored for; a free-text goal token is an explicit, grain-specific
  operator request that a grain-blind document must not silently stand in for.

The research also identified the test-suite precedent this plan's assertions follow
(`test-slice-series.sh` assertions 11-15: `grep -n` heading anchors, `sed -n`-bounded step
bodies, phrase presence, and relative line-number ordering) and confirmed there is no generated
or derived companion surface for `commands/slice.md`.

### Premise Re-Validation (carried-figure check)

Every extracted figure was re-checked live against the source store at the starting commit
before this plan was written. All five confirm the description unchanged:

| Carried claim | Live check | Result |
|---|---|---|
| Source store is `agent-system/extensions/git/`, resolved via `.extensions.git.source_dir` | `jq -r '.extensions.git.source_dir' .claude-extensions.json` | Confirmed: `/home/benjamin/.config/nvim/agent-system/extensions/git` |
| A validated plan cannot be cut while the resolved milestone has a non-terminal member | Read of `commands/slice.md` lines 179-197 (STEP 1 refuse) and 305-311 (the `**Otherwise**:` bind) | Confirmed: the bind is unconditional on the fresh-target path |
| STEP 4's FIRST instruction is the plan lookup, two steps downstream of the STOP | `commands/slice.md:445-461`, under heading `### STEP 4` at line 443 | Confirmed verbatim, including "reads each slice's `paths` ... does NOT re-derive" |
| The candidacy record is adjacent, not overlapping | Not re-derived — accepted as the description's own recorded ruling; no file in this plan's scope touches the candidacy script | Confirmed out of scope |
| The carve-out is conditional on both facts (one match by live `git rev-parse`, and `check` passing) | `commands/slice.md:446-449` (match rule), `:459-461` (multi-match refusal), `:599-612` (staleness refusal and `--plan` remedy) | Confirmed: all three texts exist today and are reused, not reinvented |

Two further live figures, measured for this plan rather than carried: `commands/slice.md` is
1378 lines and contains exactly 6 occurrences of `admission_verdict`, matching the description's
post-redeploy measurement of the source store.

### Measured Baselines (starting commit b6df74f41)

- **Fast tier is GREEN**: `verify-deploy.sh --skip-slow --override-batch-gate-deferral` reports
  `PASS -- 43 check(s), 0 failure(s)`. The `--override-batch-gate-deferral` flag was needed
  because four stale and one live batch-gate-pending marker exist; the plain invocation DEFERS
  rather than running.
- **`--skip-slow` SKIPs gate 8 entirely** (`verify-deploy.sh:1433`), so that PASS says nothing
  about the shell suites.
- **Gate 8 is RED at the starting commit, outside this task's scope.**
  `agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` fails assertion
  `(21e) layer 3 issues exactly one git subprocess, regardless of dirty-path count (1 vs 10)`
  with `count_1=1735 count_10=1873` (140 passed, 1 failed), reproduced on a dedicated single-suite
  re-run. The suite is absent from `suite-cost-hints.txt`, so it classifies `unknown` and lands
  in gate 8 rather than gate 31's slow bucket. It is also one of the suites the selector returns
  for this task's touched paths. **Every criterion below that names a suite run is therefore
  phrased baseline-relative against this one known failure.** It is not this task's to fix:
  nothing in `file_scope` touches `batch-admission-lib.sh` or its suite.
- The other six selector-returned suites are GREEN at the starting commit
  (`test-orchestrate-build-dispatch.sh`, `test-suite-selection-dual-copy.sh`,
  `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`,
  `test-slice-series.sh`).
- **Gate 5** (manifest-driven category parity + content-hash equality, `verify.lua`) is GREEN at
  the starting commit, i.e. the deployed tree currently matches the source store byte-for-byte.
  Phases 1 and 2 will necessarily make it report drift; that gate is deferred by name to Phase 3.

### The deployed-tree read hazard (binding on Phases 1 and 2)

`test-slice-series.sh:48-51` resolves its `CMD` subject (`commands/slice.md`) **deploy-tree-first**
via `common_test_resolve_subject`, preferring `$REPO_ROOT/.claude/commands/slice.md` over the
source-store copy. A pre-redeploy run of that suite therefore asserts against the STALE deployed
command file, not the edit just made. The sanctioned true-read mechanism is
`CORE_TEST_SUBJECT_MODE=source-store` (`common.sh:417-421`), which this plan's Phase 1 and Phase 2
verification steps declare explicitly. Without it, Phase 2's new static assertions would read the
old text and fail for a reason that has nothing to do with the assertions themselves.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`roadmap_flag` is not set on this dispatch and no roadmap phases are added. `specs/ROADMAP.md`
was not consulted or modified.

### Registration-Description Review

`commands/slice.md` is a command file, not a registered context note. Both registration surfaces
were read at plan time and neither carries a description that this plan's content change can
drift: `agent-system/extensions/git/index-entries.json` holds exactly two entries
(`contracts/slice-greenness-check.md`, `contracts/slice-ci-tracker.md`) and none for
`commands/slice.md`; `agent-system/extensions/git/README.md:11` lists it as a bare filename in a
provides list with no description cell. **Conclusion: no registration-description change is
required**, reached by reading both, not assumed.

### Coupled Generated Surfaces

None. `commands/slice.md` carries no `line_count` pin (the only two pinned files in this
extension are the two `index-entries.json` contracts above), is absent from
`orchestrator-context-budget.json`'s per-file `ceiling_bytes` set (which holds only
`commands/orchestrate.md` and `skills/skill-orchestrate/SKILL.md`), and is not part of the
eager-load set that gate's `baseline_bytes` measures. The only derived surface is the ordinary
deployed mirror `.claude/commands/slice.md`, which Phase 3's redeploy regenerates.

## Goals & Non-Goals

**Goals**:

- Make the admission verdict non-binding on the plan-sourced fresh-cut path, and only there.
- Condition the carve-out on both required facts — exactly one plan document matching the current
  work ref and resolved target, AND `check` passing on it — never on a plan's mere existence.
- Leave the milestone-derived path's refusal (headline, per-member report, route line) textually
  unchanged, and demonstrate that with a pinned assertion rather than asserting it.
- Decide and implement the goal-grain disposition as a refusal, with its reason stated in the
  command file.
- Print both facts when the carve-out fires: the refusal that no longer stops the operator, and
  the plan being cut instead.
- State, in `commands/slice.md` itself, the residual that a plan-sourced cut can now land while
  its milestone's members are still open.

**Non-Goals**:

- The size-bar coherence criterion (owned by a separate open record).
- Any change to `milestone_maturity_evaluate`, `goal_maturity_evaluate`, or
  `milestone-maturity-lib.sh` — their verdicts are correct and are merely being consulted by the
  wrong caller.
- Any change to the candidacy script, its defect vocabulary, or its milestone-id contract.
- Any change to `slice-series.sh`'s matcher, its refusal codes, or its exit codes. No new refusal,
  grant, dispatch, push, or forge call anywhere.
- Fixing the pre-existing `test-batch-admission-lib.sh (21e)` failure, which predates and is
  independent of this work.
- Renumbering or reordering any `### STEP N:` heading, and consequently any change to
  `batch-admission-lib.sh:463`'s printed `/slice --plan (STEP 4a)` remedy string or the fixture
  that asserts it. This is a do-not-touch boundary, not an oversight.

## Decisions

Three decisions this plan makes, recorded here because the DONE WHEN requires each to be
recorded with its reason:

- **D-A — Shape: conditional bind, step order unchanged** (SCOPE item 1's second option; only
  this one is implemented). Reason: the first option's renumbering has a confirmed blast radius
  outside the command file — a live runtime output string in `batch-admission-lib.sh:463`, a
  fixture asserting that literal in `test-orchestrate-build-dispatch.sh:2609`, a contract comment
  in `slice-gate-forecast.sh`, and five prose citations in `repo-level-declarations.md`. The
  second option touches none of them and follows this file's own cross-reference idiom (point at
  an earlier description rather than duplicate it).
- **D-B — Goal grain refuses** (SCOPE item 4). When `slice_grain == "goal"`, no plan lookup is
  attempted at all and the existing unconditional STOP fires exactly as today. Reason: the plan
  document schema has no grain field, so no plan can confirm it was authored *for* that goal
  rather than merely matching its (work ref, target) pair by coincidence; a typed goal token is an
  explicit, grain-specific request, and silently cutting a grain-blind plan instead would
  substitute the operator's intent rather than honor it.
- **D-C — A `--plan` invocation does not loosen the carve-out** (the question the research round
  left open, decided here). When a refusal is pending and the single matching plan fails `check`,
  the admission refusal still binds whether or not `--plan` is on the invocation: print
  `$admission_message`, then `check`'s own refusal verbatim, then the existing
  `Stale plan: re-run /slice --plan to update it before continuing.` remedy line, then one
  clarifying line stating that re-running `--plan` refreshes only the plan's own validity and that
  the carve-out additionally requires `check` to pass before the admission refusal stops binding —
  then **STOP**. Reason: letting `--plan` through to STEP 4's revise loop would make the carve-out
  turn on a plan's mere existence, which SCOPE item 2 forbids by name, and would let a revised
  plan be approved into a cut with no validated document at carve-out time. This is not a dead
  end: an operator can repair the plan by hand and validate it with
  `bash .claude/scripts/slice-series.sh check <path>` directly, which writes nothing, needs no
  invocation of `/slice`, and is already the documented route in the "Hand-authored and declared
  plans" section. That route is named in the clarifying line.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The new logic drifts out of sync with STEP 4's own copy of the match rule | M | M | Word STEP 4's paragraph as a pointer back to STEP 2's description rather than a second independent prose copy, following the file's existing idiom; Phase 2 pins the pointer's presence |
| The carve-out is implemented as a broad "plan_dir is non-empty" shortcut, creating a real bypass | H | L | Phase 1 enumerates the guard as an explicit conjunction and the four outcomes separately; Phase 2 pins both the `slice_grain == "milestone"` guard text and the `check`-passing condition |
| Phase 2's static assertions read the stale deployed `commands/slice.md` and fail for the wrong reason | M | H | Both Phase 1 and Phase 2 verification steps export `CORE_TEST_SUBJECT_MODE=source-store`; Phase 3 re-runs the same suite post-redeploy with the default resolution |
| The pre-existing `test-batch-admission-lib.sh (21e)` red is mistaken for a regression introduced here | M | M | Measured and recorded above with its exact assertion name and counts; every suite criterion below is phrased baseline-relative |
| A future reader renumbers the steps and does not move `batch-admission-lib.sh:463`'s printed string with them | M | L | Out of scope to fix generally; recorded as a do-not-touch boundary in Non-Goals, and this plan's chosen shape avoids triggering it |
| Running `check` at the STEP 2 gate adds cost to every invocation | L | L | The lookup is guarded on `admission_verdict == "refuse"` AND `slice_grain == "milestone"` *first*, so on the ordinary `ready` path no plan directory read and no `check` run happens at all |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel; each wave here holds one phase.

---

### Phase 1: The Conditional Bind and Its Four Outcomes in `commands/slice.md` [COMPLETED]

**Goal**: STEP 2's `**Otherwise**:` bind becomes conditional on a guarded plan lookup with four
enumerated outcomes; STEP 4's lookup paragraph points back at it; the goal-grain refusal and the
residual are both stated in the file's own text.

**Tasks**:

- [x] Re-read `agent-system/extensions/git/commands/slice.md` immediately before editing (a
      sibling task is dispatched on this same working tree this cycle). *(completed)*
- [x] In the `**Otherwise**:` branch, replace the unconditional bind with a guarded one. The guard
      is the conjunction `admission_verdict == "refuse"` **AND** `slice_grain == "milestone"`,
      evaluated *before* any plan-directory read, so the ordinary `ready` path reads nothing new.
      When `admission_verdict == "refuse"` and `slice_grain == "goal"`, the existing
      unconditional STOP fires unchanged, with one added sentence stating D-B's reason.
      *(deviation: altered — also edited the early "Immediately after this detection" STOP at
      STEP 2 item 1 (candidate-set construction), beyond this task's named 3 regions. That early
      STOP is unconditional and fires before any target is resolved, so for the primary
      defect scenario (no existing in-flight series — the description's own evidence chain cites
      exactly this paragraph) it would short-circuit before the Otherwise branch's carve-out
      logic could ever run, since the plan-match rule needs a resolved target not yet known
      there. Deferred that early STOP fully to the Otherwise branch instead of stopping
      immediately; see progress/phase-1-progress.json's deviations array and
      issues.jsonl for the full reasoning.)*
- [x] Inside the guard, perform the plan lookup using the *same* matching rule STEP 4 already
      states — `work_ref.name` resolving to the current work ref by a live `git rev-parse`
      comparison, and `target.remote`/`target.branch` equal to the target just resolved in this
      step — and enumerate exactly four outcomes: *(completed)*
      - **Zero matches**: print `$admission_message` and **STOP**, exactly as today.
      - **Exactly one match, `check` passes**: the carve-out. Print `$admission_message` (the
        refusal that no longer stops the operator), **then** one line naming the plan path being
        cut instead, then **IMMEDIATELY CONTINUE** to STEP 2.5 exactly as the `ready` path does.
        Never suppress the refusal text merely because it is no longer binding.
      - **Exactly one match, `check` fails**: D-C. Print `$admission_message`, then `check`'s own
        refusal verbatim, then the existing `Stale plan: re-run /slice --plan to update it before
        continuing.` line, then the clarifying line D-C specifies (naming the by-hand
        `slice-series.sh check` repair route), then **STOP** — with or without `--plan` on the
        invocation.
      - **More than one match**: refuse by name, printing every matching path, then **STOP** —
        the same rule STEP 4 already states, never a fallback to picking one.
- [x] Reword STEP 4's own plan-lookup paragraph to point back at this earlier description ("the
      same lookup already performed above when `admission_verdict` was `refuse`; otherwise perform
      it now") instead of maintaining a second independent copy of the matching rule. STEP 4's
      three outcome bullets, its `not_landing` declaration paragraph, and its staleness bullets
      stay textually as they are. *(completed)*
- [x] State the residual (SCOPE item 7) immediately after the carve-out's own text: a plan-sourced
      cut can now proceed while the resolved milestone's members are still non-terminal, so the
      milestone layer and what has actually landed on the branch can disagree until the members
      catch up — the intended consequence of the operator's ruling, not a defect. Add a one-line
      pointer to it from the "Hand-authored and declared plans" section, which is where a reader
      meets the plan-admissibility rule; state the residual once, in one place, and point at it
      from the other. *(completed)*
- [x] Confirm by re-reading that no `### STEP N:` heading was renumbered, reordered, added, or
      removed, and that the integration-branch half, the remote resolution, the fetch attempt, and
      the printed resolution block are untouched and still in their original order. *(completed:
      same 10 headings, same order, same text; diff confined to the 4 intended regions)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash
agent-system/extensions/core/scripts/tests/run-all.sh --only
test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-greenness.sh,test-slice-series.sh`
covers this edit — those four are the selector's measured output for this phase's whole declared
path set, run in the source-store form because `verify-touched.sh` resolves the deployed mirror
first and this edit is not yet redeployed.

**Scope Hypothesis**: the edit is confined to one file and is expected to touch three regions of
it — the `**Otherwise**:` branch (currently lines 305-311), STEP 4's plan-lookup paragraph
(currently lines 445-461), and the "Hand-authored and declared plans" section (currently starting
at line 1343) — with no change to any `### STEP N:` heading. Confirm at implementation time by
re-reading those line ranges at HEAD before editing (line numbers will have shifted if a sibling
landed) and by diffing `grep -n '^### STEP' commands/slice.md` before and after.

**Files to modify**:

- `agent-system/extensions/git/commands/slice.md` - the guarded bind and its four outcomes in
  STEP 2's `**Otherwise**:` branch, the goal-grain refusal reason, STEP 4's pointer rewording, and
  the residual statement plus its one-line pointer.

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh
  --only test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-greenness.sh,test-slice-series.sh`
  reports exactly the measured baseline failure set and no additional failure: one failing suite,
  `test-batch-admission-lib.sh`, failing solely on `(21e)` (140 passed, 1 failed), and the other
  three passing. Any other failure is this phase's own and must be fixed before closing it.
- `bash <repo_root>/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>`
  (with `<repo_root>` = `/home/benjamin/.config/nvim`, the directory holding
  `.claude-extensions.json`) passes — doc-lint and the task-reference lint over the markdown edit.
- `grep -c '^### STEP' commands/slice.md` is unchanged from its pre-edit value, and
  `grep -n '^### STEP' commands/slice.md` shows the same heading text in the same order.
- Gate 5 (manifest-driven category parity and content-hash equality) is expected to report drift
  from this point on and is **deferred by name to Phase 3**, which redeploys; it is not a criterion
  of this phase.

---

### Phase 2: The Boundary's Static and Schema-Level Assertions [COMPLETED]

**Goal**: `test-slice-series.sh` asserts both halves of the new boundary — a matching,
`check`-passing plan reaches the proposal despite a refusing verdict, and a work ref with no
matching plan still refuses with today's text — plus the goal-grain guard, statically where the
suite's style allows.

**Tasks**:

- [x] Re-read `agent-system/extensions/git/scripts/tests/test-slice-series.sh` immediately before
      editing. *(completed)*
- [x] Extend the existing suite (do **not** add a sibling file). Every new `test-*.sh` suite needs
      its own row in `agent-system/extensions/core/scripts/tests/suite-classification.data` or
      `lint-unit-integration-boundary.sh` fails the whole corpus check, and a sibling would also
      need a `lint-source-store-suite-roster.sh` entry; extending the suite that already declares
      `commands/slice.md` as a subject incurs neither and keeps the new assertions beside
      assertions 11-15, which they continue. *(completed: added as a new, clearly-labeled
      "Static assertions over commands/slice.md: the plan-sourced admission carve-out" section,
      numbered 16-22, placed immediately after assertion 15 and before the Decision D9 section)*
- [x] Add, following the assertions 11-15 idiom exactly (`grep -n '^### STEP N: '` heading
      anchors, `sed -n`-bounded step bodies, `grep -q`/`grep -c` phrase assertions, and `-lt`
      line-number ordering): *(completed)*
      - [x] An **ordering** assertion: the guarded plan-lookup text sits inside the
            `**Otherwise**:`-to-`### STEP 2.5` region and strictly above the point at which that
            branch's STOP text is reached, so the STOP is no longer unconditionally reachable.
            *(completed: assertion 16)*
      - [x] A **carve-out presence** assertion, bounded to that same region: the text names both
            halves of SCOPE item 6's non-silence obligation — the printed `$admission_message`
            and a line naming the plan path being cut instead. *(completed: assertion 17)*
      - [x] A **goal-grain guard** assertion: the new gate's guard text names
            `slice_grain == "milestone"` explicitly (the regression guard for D-B).
            *(completed: assertion 18)*
      - [x] A **conditionality** assertion: the matched-plan conjunction requires `check` to pass,
            so the carve-out cannot be read as turning on a plan's mere existence.
            *(completed: assertion 19)*
      - [x] A **STEP 4 pointer** assertion: STEP 4's plan-lookup paragraph refers back to the
            earlier description rather than restating the match rule a second time.
            *(completed: assertion 20)*
      - [x] A **regression** assertion demonstrating SCOPE item 3: STEP 1's milestone-grain
            headline, `milestone_maturity_member_report` call, and all four clause route lines are
            still present and textually unchanged, and the `**Otherwise**:` branch still carries a
            `**STOP**` on the no-matching-plan path. Reuse the fixture style assertion 15 already
            uses. *(completed: assertion 21)*
      - [x] A **schema-level behavioral** assertion over `slice-series.sh check` itself, using the
            existing `base_doc`/`install_durable_doc` fixture helpers: one representative plan
            document that `check` accepts (the carve-out's second required fact) and one that it
            refuses (the staleness case), proving both facts the carve-out depends on are
            independently testable with no new `slice-series.sh` code. No new refusal code, exit
            code, or matcher behavior is introduced or asserted. *(completed: assertion 22, using
            `base_doc` unmodified for the accepting case and `base_doc | jq 'del(.slices[1])'` —
            the suite's own existing path_unassigned fixture — for the refusing case)*
- [x] Confirm the new assertions are counted into the suite's own `PASSED`/`FAILED` tallies the
      same way the surrounding ones are. *(completed: the suite reports 164 passed, 0 failed
      under `CORE_TEST_SUBJECT_MODE=source-store`, the 7 new assertions 16-22 counted in the same
      `PASSED`/`FAILED` tally as every surrounding assertion)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `CORE_TEST_SUBJECT_MODE=source-store bash
agent-system/extensions/core/scripts/tests/run-all.sh --only
test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-suite-selection-dual-copy.sh`
covers this edit — those five are the selector's measured output for this phase's whole declared
path set, run in the source-store form so the new static assertions read Phase 1's edited command
file rather than the stale deployed mirror.

**Scope Hypothesis**: the edit is confined to one file (currently 2859 lines) and adds roughly
seven new assertions appended after the existing assertion 15 block, with no change to the
suite's subject resolution, its bootstrap, or any existing assertion. Confirm at implementation
time by re-reading the file at HEAD and by checking that the pre-existing assertion count in the
suite's own summary line rises by exactly the number of assertions added and that no previously
passing assertion changes verdict.

**Files to modify**:

- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - the new boundary assertions
  (ordering, carve-out presence, goal-grain guard, conditionality, STEP 4 pointer, the SCOPE
  item 3 regression guard, and the two `check` fixture cases).

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh
  --only test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-suite-selection-dual-copy.sh`
  reports all five suites passing — this phase's selector set contains no baseline-red suite, so
  the criterion here is absolute, not baseline-relative.
- The same command run **without** `CORE_TEST_SUBJECT_MODE=source-store` is expected to fail the
  new static assertions (they would read the stale deployed `commands/slice.md`) and that failure
  is **not** evidence of a defect before Phase 3 redeploys; it is re-run as a real criterion in
  Phase 3.
- `bash <repo_root>/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 33 <repo_root>`
  passes — the source-store suite roster lint, confirming the extended suite still has its roster
  entry and no new subject-resolution call is undeclared.
- Gate 5 drift remains **deferred by name to Phase 3**.

---

### Phase 3: Redeploy and Close [COMPLETED]

**Goal**: the deployed tree matches the source store again, the new assertions pass under the
suite's own default deploy-tree-first resolution, and the task's verification obligation is
discharged or explicitly deferred.

**Tasks**:

- [x] Redeploy with `bash .claude/scripts/deploy-headless.sh`. *(completed: RESULT=landed_verify_clean,
      verify-deploy reported PASS -- 43 check(s), 0 failure(s), matching the starting-commit
      baseline; deployed `.claude/commands/slice.md` now matches the source store byte-for-byte)*
- [x] Re-run `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
      test-slice-series.sh` **without** `CORE_TEST_SUBJECT_MODE`, so the suite resolves
      `commands/slice.md` deploy-tree-first as it does in ordinary use, and confirm the new static
      assertions pass against the redeployed copy. *(completed: 1 passed, 0 failed)*
- [x] Run the scoped touched-path check over this task's whole touched path set and record its
      verdict. *(completed: `verify-touched.sh agent-system/extensions/git/commands/slice.md
      agent-system/extensions/git/scripts/tests/test-slice-series.sh` selected 7 suites; 6 passed,
      1 failed -- exactly the measured baseline (`test-batch-admission-lib.sh` (21e), 140 passed /
      1 failed), no additional failure)*
- [x] Confirm the three SCOPE item 5 invariants still refuse, by reading them in the redeployed
      `commands/slice.md` rather than asserting them: the non-ancestor target rule, the absent-remote
      STOP, and the locked-paths rule (which lives in `slice-series.sh`'s own `check`/`build`
      predicate and is untouched by this task). *(completed: all three confirmed present verbatim
      in the redeployed tree -- `target_not_ancestor` (slice.md:608, slice-series.sh:188/367),
      "No remote is configured" (slice.md:217), and `locked_slice_paths` (slice.md:1343/1360,
      slice-series.sh:126/206/214/594))*
- [x] Record, in the task summary, that the complete gate set is deferred to the orchestration
      close rather than run independently here. *(completed, recorded in the summary)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel is declared so two otherwise-disjoint-scope tasks that would each regenerate
  the entire deployed tree are serialized.

**Verification**:

- `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md
  agent-system/extensions/git/scripts/tests/test-slice-series.sh` reports exactly the measured
  baseline failure set and no additional failure: one failing suite,
  `test-batch-admission-lib.sh`, failing solely on `(21e)` (140 passed, 1 failed), with the other
  six selector-returned suites passing.
- Gate 5 (manifest-driven category parity and content-hash equality, deferred here from Phases 1
  and 2) reports no drift between the source store and the deployed tree.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --override-batch-gate-deferral
  /home/benjamin/.config/nvim` reports `PASS` with the same `43 check(s), 0 failure(s)` as the
  starting-commit baseline, or better.
- The complete gate set — including gate 8's full battery, where the known
  `test-batch-admission-lib.sh (21e)` baseline failure lives — is **deferred to the orchestration
  close** (`context/contracts/batch-gate-stage.md`), not invoked independently as this phase's own
  criterion. The DONE WHEN's "verify-deploy.sh passes in the source store after the redeploy" is
  read against that baseline: no failure beyond the one measured at the starting commit.

---

## Testing & Validation

- [ ] A work ref carrying exactly one matching, `check`-passing plan reaches the proposal and can
      be approved into a series while the resolved milestone's members are still non-terminal.
- [ ] A work ref with no matching plan refuses with the unchanged headline, per-member report, and
      route line — shown by the Phase 2 regression assertion reading the live text, not asserted.
- [ ] A matching plan that fails `check` still produces the staleness refusal and its named
      remedy, with no carve-out, with or without `--plan`.
- [ ] A goal token with a matching validated plan refuses, with D-B's reason stated in the file.
- [ ] Only one of SCOPE item 1's two shapes is implemented, and D-A records which and why.
- [ ] Both facts from SCOPE item 6 are printed when the carve-out fires.
- [ ] The residual from SCOPE item 7 is stated in `commands/slice.md` itself.
- [ ] A non-ancestor target, an absent remote, and the locked-paths rule all still refuse.
- [ ] No `### STEP N:` heading is renumbered or reordered, and `batch-admission-lib.sh:463`'s
      printed remedy string is untouched.
- [ ] `verify-deploy.sh` shows no failure beyond the measured starting-commit baseline after the
      redeploy.

## Artifacts & Outputs

- `agent-system/extensions/git/commands/slice.md` — the conditional bind, the four outcomes, the
  goal-grain refusal and its reason, STEP 4's pointer, and the residual statement.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — the new boundary assertions.
- The regenerated `.claude/**` deployed tree.
- `specs/869_slice_plan_sourced_admission_carve_out/summaries/01_plan-sourced-admission-carve-out-summary.md`

## Rollback/Contingency

Both edited files are tracked and every phase commits separately, so reverting is
`git revert` of the phase commit(s) followed by a redeploy — no snapshot-and-reset is needed and
none should be taken as a routine checkpoint. Should a defensive checkpoint be wanted before the
Phase 1 edit, use `bash .claude/scripts/git-snapshot.sh 869 --no-revert`, never the default
reverting form.

Contingency, if Phase 1's guarded bind turns out not to have both facts concrete at the
`**Otherwise**:` branch (the research round confirmed it does, and the live read above confirms
`work_ref` is set in STEP 1 and the target is chosen immediately above the branch): do **not**
fall back to SCOPE item 1's first shape without recording the reason, since D-A rejected it on
measured blast-radius grounds; stop and report instead, because that reversal is a design change
the operator should see rather than a plan detail.

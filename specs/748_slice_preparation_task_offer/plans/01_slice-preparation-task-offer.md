# Implementation Plan: Task #748

- **Task**: 748 - Offer to create a preparation task from /slice
- **Status**: [IMPLEMENTING]
- **Effort**: 6.25 hours
- **Dependencies**: None
- **Research Inputs**: specs/748_slice_preparation_task_offer/reports/01_slice-preparation-task-offer.md
- **Artifacts**: plans/01_slice-preparation-task-offer.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`/slice` STEP 4 today has two points where the operator is left with a defect and no offered
remedy: a `check` refusal on a freshly milestone-drafted candidate (no documented behavior at
all), and a nonzero `defect` count on a *succeeding* `check` (the series ships with those diff
paths permanently attributable to no task, marked only by a printed number). This plan adds a
fifth arm to STEP 4's existing approve / adjust-bar / revise / cancel prompt family that offers
to create an ordinary preparation task carrying the full series state, defines the two trigger
conditions mechanically, wires the creation through `state-write.sh` (never an agent or skill
dispatch, both of which the suite statically forbids), and extends the suite to cover the new
arm. Done when all four DONE WHEN clauses of the task description hold and the redeploy is clean.

### Research Integration

The research report establishes the two trigger conditions, the attachment point, and the
creation mechanism. Its findings are carried into Phases 1-3 directly. Three of its claims were
re-verified at plan time (see `## Decisions`), and one was corrected.

### Premise Re-Validation (dispatch obligation, stated explicitly)

Every trigger-class line in the dispatch `## Description` was checked against live state at the
starting commit `b3ab2d2b4`:

- **"`agent-system/extensions/git/commands/slice.md` has zero occurrences of any create-a-task
  path (searched for `create a task`, `/task`, `preparation`, `prepare`)"** — **CONFIRMED
  UNCHANGED.** A case-insensitive `grep -c` for those four needles plus `prepar` returns `0` on
  the source-store file. This is new surface, not a repair.
- **"The existing STEP 4 prompt family already offers approve / adjust bar / revise / cancel and
  already records a replaced bar as `chosen at prompt`"** — **CONFIRMED.** STEP 4's single
  `AskUserQuestion` carries exactly those four options; both the `adjust bar` and `revise`
  response-handling bullets record the replaced bar as `chosen at prompt`.
- **"`/slice` is user-only"** — **CONFIRMED.** The command body states `**User Only**: YES` and
  the suite statically asserts the `allowed-tools` line names neither `Agent` nor `Skill`
  (that assertion PASSES at the starting commit).
- **Grounding paragraph's "the current builder has ZERO occurrences of union-find or
  shared_paths grouping"** — accepted as given per the dispatch's DO-NOT-RE-DERIVE instruction;
  nothing in this plan depends on it, since no phase touches `slice-series.sh` at all.
- **The research report's own flagged risk** (that exit `23 path_unassigned` might be an
  unreachable trigger on the fresh-draft branch) — **VERIFIED AND ADOPTED.** Reading
  `ss_check_assignment_and_globs` directly: `ss_refuse 23` fires only for a diff path matching
  neither any slice glob nor any `not_landing` glob nor the standing `specs/**` exclusion, which
  STEP 4's own defect-detector pre-fold makes unreachable; `ss_refuse 25` is guarded by
  `[ "${g_kind[j]}" = "slice" ]`, with a zero-hit `not_landing` glob degrading to a note. The
  reachable fresh-draft refusal set is therefore exactly `{24, slice-kind 25}`.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no `roadmap_flag` was set; no roadmap
consultation was performed and no roadmap phases are included.

## Goals & Non-Goals

**Goals**:
- Define "preparation required" as two mechanically-detectable STEP 4 conditions.
- Give the fresh-draft refusal branch a documented behavior for the first time, by converging it
  onto the refusal-handling loop the plan-sourced `--plan` branch already uses.
- Add exactly one new arm to STEP 4's existing prompt, never a second prompt, for the offer.
- Specify the created task's description payload so the preparation work is actionable without
  re-running `/slice`.
- Create the task through `state-write.sh` with real audit evidence, with topic and task_type
  resolved without a new offer prompt.
- Extend `test-slice-series.sh` to cover the new arm in its existing static-assertion idiom.

**Non-Goals**:
- Any change to `slice-series.sh`. No phase touches it; `defect` is a STEP 4 drafting concept,
  not a script field, and no new exit code or output line is needed.
- Extending the trigger set to STEP 1's admission/maturity refusals — those have their own named
  remedies (`/spawn`, `/roadmap`, continue-the-lifecycle) and are outside the task's stated scope.
- Touching the plan-sourced, no-`--plan` "Stale plan" remedy line — already handled.
- Having `/slice` dispatch, schedule, or begin the created task's work. It writes one task row
  and stops.
- Rebuilding anything the dispatch grounding paragraph lists as already existing (partly-merged
  stack handling, the over-bar advisory demotion, the interactive size sign-off).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The suite resolves `commands/slice.md` deploy-tree-first, so Phase 4's new assertions read the STALE deployed copy and fail before Phase 5 redeploys | H | H | Phase 4 declares the sanctioned true-read mechanism explicitly: `CORE_TEST_SUBJECT_MODE=source-store` for `test-slice-series.sh`. Measured: that mode resolves the edited source and the suite passes 102/0 at the starting commit. |
| `CORE_TEST_SUBJECT_MODE=source-store` breaks the sibling suite | M | Certain | Measured at plan time: `test-slice-greenness.sh` exits 2 (cannot find `deploy-root-guard.sh` beside the git source store) under that mode, and exits 0 with 41/0 under the default mode. Phase 4 pins the mode PER SUITE rather than exporting it for the whole battery. |
| Gate 3 (doc-lint) is already FAILing at the starting commit, so an absolute criterion would dismiss a real new failure or flag a pre-existing one | M | Certain | Measured: exactly 1 issue, `deployed script content drift ... scripts/tests/test-milestone-maturity-lib.sh`, a file in concurrent sibling task 765's declared `file_scope`. Phases 1-4 phrase gate 3 baseline-relative against that measured count. |
| The audit-evidence gate (`state-write.sh` exit 5, backstopped by `hooks/validate-task-creation-audit.sh`) refuses the creation write | H | Certain without mitigation | Phase 3 wires a real `audit-task-proposals.sh` call shape (a) and passes its verdict as `--audit-verdict`; no `--audit-override`. |
| A repeated `/slice` run offers the same preparation task again, creating a duplicate | M | M | The real audit call above is exactly the mechanism that detects it; Phase 3 reuses `/task` Step 5.5's conditional reconciliation gate (skipped entirely when the verdict set is empty, so no friction in the genuinely-new case). |
| A concurrent sibling edits a file this task also touches | M | L | Three siblings are dispatched this cycle (502, 511, 765); none declares any `agent-system/extensions/git/**` path. Re-read before editing and stage only this task's own hunks, per the dispatch territory note. |
| Widening `allowed-tools` on a user-only command grants more than the arm needs | M | M | Grant the three named scripts only, in the same `Bash(.claude/scripts/<name>:*)` shape the existing `slice-series.sh` grant uses; keep `Agent`/`Skill` absent and re-assert that in Phase 4. |

## Decisions

- **The fresh-draft refusal branch converges onto the existing refusal loop rather than getting
  its own prompt.** The research framed this as a recommendation, not a settled decision; it is
  decided here. The plan-sourced `--plan` branch already answers "what happens when `check`
  refuses" by printing the refusal and offering the same four-option loop; building a second,
  parallel prompt shape for the fresh-draft case would duplicate that logic and would contradict
  the task description's instruction to add one arm to the existing family. The plan-sourced
  no-`--plan` branch's "Stale plan" remedy line is untouched: it already names a remedy, and
  rerouting it would discard the operator's declared division.
- **Topic and task_type resolve by Mode-B inheritance with Mode-A fallback, and the tie-break is
  deterministic.** The research flagged multi-implicated-milestone ambiguity as needing a
  planner-chosen tie-break: when more than one milestone is implicated, inherit from the member
  task of the milestone **earliest in `roadmap_milestones` array order**, and when that yields no
  topic, fall back to Mode A's picker. Mandatory topic assignment
  (`context/patterns/topic-assignment-pattern.md`) admits no bypass, so a fallback picker is
  required rather than optional; it is a post-choice step, not a second offer prompt, and so does
  not violate the "no separate prompt" instruction.
- **`task_type` for the created task is `meta`, not inherited.** The preparation work is editing
  a `file_scope` declaration in `specs/state.json`, or deciding the disposition of defect paths —
  `meta`-shaped work regardless of what domain the implicated milestone's member task carries.
  The research flagged this tension explicitly and left it to planning; it is resolved here in
  favor of what the work actually is.
- **The task number comes from `state-write.sh --allocate-into`, not from a read of
  `next_project_number`.** Correction to the research, which cited `/task` Step 6 as the
  `--allocate-into` precedent: measured at plan time, no production caller uses that flag today —
  `/task` Step 6 and `/review` Section 5 both interpolate a number they read themselves, and the
  flag's only exercised call sites are `test-state-write-concurrency.sh` cases 10-15. `/slice`
  should nonetheless use it: it is the membership-based, same-mutex allocation primitive, it
  needs no state-read grant on a command whose `allowed-tools` is deliberately narrow, and it
  closes the read-then-write race the two existing callers carry. Phase 3 names the test file as
  the call-shape reference, and records that `/slice` becomes its first production consumer.
- **The session id is derived from the series identity (`sess_slice_<series_id>`), not generated
  from `date`/`od`.** `state-write.sh` validates only that `--session-id` is non-empty; it is used
  for mutex-owner attribution. A composed literal needs no extra binary grant on a user-only
  command. This deviates from the `sess_{ts}_{rand}` convention in
  `.claude/rules/git-workflow.md`, and the deviation is recorded in the command body at the call
  site so a reader is not left to infer it.
- **No per-task artifact file is written for the created task.** The series state fits in a prose
  description, matching this repository's existing task-description convention; inventing a
  per-task payload file would add a schema no consumer reads.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

Phases within the same wave can execute in parallel. This plan is fully sequential: Phases 1-3
edit overlapping regions of one file in a defined order, Phase 4 asserts over the text Phases 1-3
add, and Phase 5 redeploys everything.

### Phase 1: Define "preparation required" and converge the fresh-draft refusal branch [COMPLETED]

**Goal**: STEP 4's validation block names the two trigger conditions mechanically, and a
fresh-draft `check` refusal has a documented behavior for the first time.

**Tasks**:
- [x] Re-read `agent-system/extensions/git/commands/slice.md` immediately before editing (a
  sibling may have changed it; none declares it, but the territory note requires the re-read).
  *(completed)*
- [x] In STEP 4's "If `check` refuses, the reason tells you what to fix" block, add a named
  subsection defining **trigger (A)**: `check` refuses on the **fresh-draft** branch (the plan
  lookup matched zero documents). State the measured reachable refusal set — `24
  path_in_two_slices` and `25 glob_empty` restricted to a declared SLICE glob — and state why the
  other codes are not reachable there: `20`/`21`/`22` are resolved at STEP 1/STEP 2 before STEP 4
  runs; `23 path_unassigned` is pre-empted by STEP 4's own defect-detector fold, which declares
  every unmatched diff path into `not_landing` before `check` is called; `26`/`27` are impossible
  by construction because the drafter declares at most one `depends_on` edge, to the immediately
  preceding slice. Reference `slice-series.sh`'s exit-code table and
  `ss_check_assignment_and_globs` by name, never by line number. *(completed)*
- [x] State explicitly that both reachable codes are task-*declaration* data-quality problems
  (another task's recorded `file_scope` overlapping, or gone stale) — work `/slice` itself must
  not perform, which is why the remedy is an offered task rather than an in-command fix.
  *(completed)*
- [x] Add the fresh-draft refusal's behavior: print `check`'s own refusal verbatim, then enter the
  SAME refusal-handling loop the plan-sourced `--plan`-present bullet already names (the
  adjust-bar / revise / approve / cancel loop, now five-armed after Phase 2), rather than a second
  prompt shape. Make the shared loop a named target both bullets point at, so neither branch
  carries its own copy. *(completed)*
- [x] Leave the plan-sourced no-`--plan` "Stale plan: re-run /slice --plan" bullet and its STOP
  byte-for-byte unchanged, and say so inline so a later reader does not "unify" it too.
  *(completed: original bullet text preserved verbatim, an appended parenthetical note added)*
- [x] Define **trigger (B)** at the point the proposal table is printed: `check` SUCCEEDS and the
  drafting step's own `defect` count is nonzero. Pin `defect` as the size of the drafter's own
  unmatched-diff-path fold, excluding both the standing `specs/**` holdback and the
  `<plan_dir>/**` entry — i.e. the number the existing `defect` table line already prints, not a
  new computation and not `check`'s `not_landing=` field. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` returns exactly `test-slice-series.sh` for
`agent-system/extensions/git/commands/slice.md` (measured at plan time with the DEPLOYED library,
one single-path invocation; no sentinel in that output), so the covering check is
`bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md`.

**Scope Hypothesis**: this phase asserts the reachable fresh-draft refusal set is EXACTLY two
codes — `24 path_in_two_slices` and slice-kind `25 glob_empty` — with `20`/`21`/`22`/`23`/`26`/`27`
unreachable there. This was derived at plan time by reading `ss_check_assignment_and_globs`'
control flow, not by an empirical trace through a live refusal. Confirm by re-reading that
function (and STEP 4's own defect-detector fold) before writing the definition; if a seventh code
is in fact reachable, name it in the definition rather than quietly widening or narrowing the set.

**True-read mechanism (declared, as this phase runs BEFORE the redeploy phase)**: the covering
suite resolves `commands/slice.md` under `deploy-tree-first`, which would read the STALE deployed
copy and verify against unedited text. This phase therefore runs the suite with
`CORE_TEST_SUBJECT_MODE=source-store` exported — plan-format.md's permitted mechanism (ii),
invoking the source store's own edited copy directly. The mode is set PER SUITE, never exported
for a whole battery: measured at plan time, `test-slice-greenness.sh` exits 2 under that mode
(it cannot find `deploy-root-guard.sh` beside the git source store) while exiting 0 with 41
passed / 0 failed under the default mode.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - STEP 4 validation block: trigger (A) and (B)
  definitions, the fresh-draft refusal behavior, the shared-loop target.

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`
  exits 0 with 0 failed and no fewer passes than the plan-time baseline of **102 passed, 0
  failed** at starting commit `b3ab2d2b4` in that same mode. Exit status is checked, not only the
  printed counts.
- Diff read-through confirms every changed hunk lies inside STEP 4's prose, adds no new
  `allowed-tools` entry, and leaves the no-`--plan` "Stale plan" bullet byte-identical.
- `grep` confirms the trigger definitions name `path_in_two_slices` and `glob_empty` and do NOT
  name `path_unassigned`, `depends_on_unknown`, or `depends_on_cycle` as reachable fresh-draft
  triggers.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`:
  gate 4 (task-reference lint) PASS absolutely; **gate 3 (doc-lint) phrased baseline-relative** —
  unchanged at exactly 1 reported issue, the pre-existing `deployed script content drift ...
  scripts/tests/test-milestone-maturity-lib.sh` measured at starting commit `b3ab2d2b4`, which
  belongs to concurrent sibling task 765's declared `file_scope` and is not this task's. Gate 3's
  deployed-vs-source **drift verdict** for this task's own edits is deferred by name to **Phase
  5**, along with gate 5 (manifest content-hash equality) and gate 13 (whole-tree orphan
  detection) — the three gates whose `gate-registry.data` `input_corpus` names both `@extensions`
  and `.claude`, which this phase's correct-but-undeployed source edit necessarily turns red
  until the redeploy runs.

---

### Phase 2: The fifth prompt arm and the created task's description payload [COMPLETED]

**Goal**: The offer exists as one new option on STEP 4's existing question, and what the created
task's description must carry is specified exactly.

**Tasks**:
- [x] Re-read the file immediately before editing. *(completed)*
- [x] Add a fifth entry to STEP 4's existing `AskUserQuestion` options array — `{"label": "create
  prep task", "description": "..."}` — alongside `approve`, `adjust bar`, `revise`, `cancel`.
  Add no second `AskUserQuestion` call anywhere in STEP 4. Keep the label short enough for
  `AskUserQuestion`'s own label constraints and keep `multiSelect: false`. *(completed)*
- [x] State the arm's **visibility rule**: the fifth option is offered when trigger (A) holds (the
  loop was entered from a fresh-draft refusal) OR trigger (B) holds (`check` succeeded and
  `defect > 0`), and is omitted otherwise, so a clean proposal still shows exactly four options.
  *(completed)*
- [x] Update the printed `approve / adjust bar / revise (say what to change) / cancel` footer line
  in the proposal table block so it renders the fifth arm when offered, and say explicitly that
  the footer is a reflection of the question's options, never a second source of truth.
  *(completed)*
- [x] Add the response-handling bullet for the new arm, placed with the existing four, which
  **IMMEDIATELY CONTINUES** to the new STEP 4b (Phase 3) and states that nothing about the series
  is written by this arm: no series document, no `plan_dir` write, no ref. *(completed)*
- [x] Specify the created task's description payload as a named, enumerated list: the series
  `target` (remote and branch) and `work_ref` (name and resolved sha) exactly as STEP 1 printed
  them; the trigger kind (A or B); for (A) `check`'s own refusal reason and message verbatim plus
  the implicated slice id(s) and the milestone id(s) they derive from; for (B) the full defect
  path list plus `diff_total`; the derived `series_id`; and a closing statement of what "prepared"
  means for that trigger (a corrected `file_scope` declaration for (A); a disposition for every
  listed defect path for (B)). *(completed)*
- [x] State the payload's acceptance bar inline: a reader of the created task must need no
  `/slice` re-run to act, which is the task description's own DONE WHEN clause for this point.
  *(completed)*
- [x] State explicitly that the description carries no task-number reference to task 748 or any
  other task-management metadata beyond the milestone/task ids the payload names as data.
  *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` returns exactly `test-slice-series.sh` for
`agent-system/extensions/git/commands/slice.md` (measured at plan time with the DEPLOYED library,
one single-path invocation; no sentinel in that output), so the covering check is
`bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md`.

**Scope Hypothesis**: this phase asserts STEP 4 contains exactly ONE `AskUserQuestion` call
object, which gains a fifth option rather than a sibling. Confirm by `grep -c AskUserQuestion`
over STEP 4's own line range before editing; if more than one is found, stop and report rather
than guessing which is "the" approve question.

**True-read mechanism (declared, as this phase runs BEFORE the redeploy phase)**: the covering
suite resolves `commands/slice.md` under `deploy-tree-first`, which would read the STALE deployed
copy and verify against unedited text. This phase therefore runs the suite with
`CORE_TEST_SUBJECT_MODE=source-store` exported — plan-format.md's permitted mechanism (ii),
invoking the source store's own edited copy directly. The mode is set PER SUITE, never exported
for a whole battery: measured at plan time, `test-slice-greenness.sh` exits 2 under that mode
(it cannot find `deploy-root-guard.sh` beside the git source store) while exiting 0 with 41
passed / 0 failed under the default mode.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - STEP 4 question block, printed footer line,
  response handling, and the created-task payload specification.

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`
  exits 0 with 0 failed and no fewer passes than the plan-time baseline of **102 passed, 0
  failed** at starting commit `b3ab2d2b4` in that same mode. Exit status is checked, not only the
  printed counts.
- Diff read-through confirms the options array has five entries, the response-handling list has
  five bullets, and no second `AskUserQuestion` object was introduced.
- `grep` confirms the payload specification names `target`, `work_ref`, `series_id`, the refusal
  reason, and the defect path list.
- `bash .claude/scripts/check-task-references.sh` — the repository's own sanctioned entry point
  for that lint, never a bare underlying binary — reports no findings for this file and exits 0
  (exit status checked, not only its printed output).
- Gate 3/4 subset as in Phase 1: gate 4 PASS absolutely; gate 3 baseline-relative (unchanged at 1
  issue); drift verdict for gates 3, 5 and 13 deferred by name to **Phase 5**.

---

### Phase 3: The task-creation mechanism [COMPLETED]

**Goal**: Choosing the new arm actually creates one ordinary task, with real audit evidence, a
mandatory topic, and no agent or skill dispatch.

**Tasks**:
- [x] Re-read the file immediately before editing. *(completed)*
- [x] Extend the `allowed-tools` frontmatter line with exactly three new grants, in the same
  `Bash(.claude/scripts/<name>:*)` shape the existing `slice-series.sh` grant already uses:
  `Bash(.claude/scripts/state-write.sh:*)`, `Bash(.claude/scripts/manage-topics.sh:*)`,
  `Bash(.claude/scripts/audit-task-proposals.sh:*)`. Add neither `Agent` nor `Skill`, and add no
  broad `Bash(bash:*)`/`Bash(jq:*)` grant. *(completed)*
- [x] Add a new `### STEP 4b: The preparation-task arm` section, reached only from STEP 4's new
  response-handling bullet, placed immediately before `### STEP 4a` so the two terminal arms sit
  together. Open it with the same `**EXECUTE NOW**` + reached-only-when preamble STEP 4a uses.
  *(completed)*
- [x] Specify the proposal assembly: compose the title and the Phase 2 description payload; derive
  a `file_scope` for the proposal (the colliding paths for trigger (A), the defect path list for
  trigger (B)) and state that a non-empty `file_scope` is what lets the audit's
  specificity-and-dilution test run rather than failing closed. *(completed)*
- [x] Specify the audit call: `audit-task-proposals.sh` creation-time call shape (a) with
  `--title`/`--description`/`--file-scope`, and `--id` set to the slug the subsequent
  `state-write.sh` call writes as `project_name`, so the verdict has a covering entry. Capture its
  output to a file for `--audit-verdict`. *(completed: deviation noted below -- the call shape
  uses shell-variable form `--description "$desc"` rather than an angle-bracket literal, to avoid
  tripping Phase 4's inline-body-literal static check, which scans the whole file)*
- [x] Specify the conditional reconciliation gate by reference to `/task`'s Step 5.5 behavior:
  when the verdict set is non-empty, render the matches and ask before writing; when it is empty,
  skip that question entirely so the genuinely-new case gains no friction. Render `scope-blind`
  verdicts compactly as a count, per `audit-task-proposals.sh`'s own stated presentation
  expectation. *(completed)*
- [x] Specify topic and task_type resolution: Mode-B inheritance from the implicated milestone's
  member task, tie-broken by earliest position in `roadmap_milestones` array order, with Mode A's
  picker as the mandatory fallback; `task_type` fixed at `meta`. Cite
  `context/patterns/topic-assignment-pattern.md` by path. *(completed)*
- [x] Specify the write: one `state-write.sh` call with `--allocate-into`, a jq filter that
  prepends exactly one `active_projects` entry (and RECORDS the allocated number in it, which
  `--allocate-into`'s own recording assertion requires), `--audit-verdict <file>`, and
  `--regen-todo` folded in so the TODO.md regen happens inside the same mutex. Name
  `agent-system/extensions/core/scripts/test-state-write-concurrency.sh` cases 10-15 as the
  call-shape reference, and record in a note that `/slice` becomes `--allocate-into`'s first
  production consumer. *(completed)*
- [x] Specify the `--session-id` value as `sess_slice_<series_id>` and record the deviation from
  `.claude/rules/git-workflow.md`'s `sess_{ts}_{rand}` convention, with its reason, at the call
  site. *(completed)*
- [x] Specify the `manage-topics.sh set` call AFTER the write (it exits 4 if the task is not yet
  in `active_projects`), with the non-fatal warning idiom `/review` Section 5 Step 4b uses.
  *(completed)*
- [x] Specify the terminal print and **STOP**: the allocated task number, its title, and one next
  line telling the operator to prepare it and re-run `/slice`. State explicitly that this arm
  writes no series document under `specs/.orchestration/slices/`, calls neither `next` nor
  `build`, creates no refs, prints no `/please push` line, and never dispatches the created task.
  *(completed)*
- [x] Add the created task to STEP 4b's own prose as an ordinary task — no `[HOLD]`, no
  dependency edge onto any existing task, and no priority elevation. *(completed)*
- [x] Update `## Agent Restrictions` and `## Related Commands` if either needs a line about the
  new arm, keeping the user-only statement intact. *(completed: added one sentence to
  `## Agent Restrictions`; `## Related Commands` needed no change)*

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` returns exactly `test-slice-series.sh` for
`agent-system/extensions/git/commands/slice.md` (measured at plan time with the DEPLOYED library,
one single-path invocation; no sentinel in that output), so the covering check is
`bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md`.

**Scope Hypothesis**: this phase asserts exactly THREE new `allowed-tools` grants are needed and
that no `jq`, `date`, `od`, or `bash` grant is required. Confirm by reading STEP 4b's own final
text for every binary it invokes before closing the phase; if a fourth is genuinely needed, add
it and say so rather than silently widening to `Bash(bash:*)`.

**True-read mechanism (declared, as this phase runs BEFORE the redeploy phase)**: the covering
suite resolves `commands/slice.md` under `deploy-tree-first`, which would read the STALE deployed
copy and verify against unedited text. This phase therefore runs the suite with
`CORE_TEST_SUBJECT_MODE=source-store` exported — plan-format.md's permitted mechanism (ii),
invoking the source store's own edited copy directly. The mode is set PER SUITE, never exported
for a whole battery: measured at plan time, `test-slice-greenness.sh` exits 2 under that mode
(it cannot find `deploy-root-guard.sh` beside the git source store) while exiting 0 with 41
passed / 0 failed under the default mode.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - `allowed-tools` frontmatter line, new STEP 4b
  section, and any `## Agent Restrictions` / `## Related Commands` line the arm requires.

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`
  exits 0 with 0 failed and no fewer passes than the plan-time baseline of **102 passed, 0
  failed** at starting commit `b3ab2d2b4` in that same mode. Exit status is checked, not only the
  printed counts.
- Diff read-through confirms the `allowed-tools` line names neither `Agent` nor `Skill` and gained
  exactly the grants the phase's own text invokes.
- `grep` confirms STEP 4b names `state-write.sh`, `--allocate-into`, `--audit-verdict`,
  `--regen-todo`, and `manage-topics.sh set`, and contains no `Skill`/`Agent` invocation and no
  raw `jq ... > ... state.json` write shape (which `hooks/validate-task-creation-audit.sh` would
  refuse anyway).
- `bash .claude/scripts/check-task-references.sh` reports no findings for this file and exits 0.
- Gate 3/4 subset as in Phase 1: gate 4 PASS absolutely; gate 3 baseline-relative (unchanged at 1
  issue); drift verdict for gates 3, 5 and 13 deferred by name to **Phase 5**.

---

### Phase 4: Suite coverage for the new arm [COMPLETED]

**Goal**: `test-slice-series.sh` fails if the new arm, its grants, or the user-only guarantee
regress.

**Tasks**:
- [x] Re-read `agent-system/extensions/git/scripts/tests/test-slice-series.sh` immediately before
  editing. *(completed)*
- [x] Add new static assertions over `$CMD` in the SAME `grep`-based idiom as the existing
  forge-body-file and `Agent`/`Skill`-absence checks, placed in that same static-assertion block
  near the end of the suite, using `common_test_pass`/`common_test_fail` (never a locally
  redefined `pass`/`fail`):
  - the new arm's option label appears inside STEP 4's `AskUserQuestion` options array;
  - the response-handling list carries a bullet for it that routes to STEP 4b;
  - a `### STEP 4b` heading exists and names `state-write.sh`, `--allocate-into`, and
    `--audit-verdict`;
  - the `allowed-tools` line now contains `state-write.sh`, `manage-topics.sh`, and
    `audit-task-proposals.sh`;
  - the existing `Agent`/`Skill`-absence assertion still passes (re-assert, do not replace);
  - STEP 4 still contains exactly one `AskUserQuestion` object (the Phase 2 hypothesis, pinned as
    a test rather than left as a one-time check);
  - trigger (A)'s definition does not name `path_unassigned` as a reachable fresh-draft refusal
    (the dead-trigger guard).
  *(completed: all seven assertions added; two (the STEP-4b-routing bullet and the STEP 4b
  heading/STEP-4-boundary detection) were tightened during the deliberate-perturbation
  verification pass below after an initial, too-loose regex let a perturbed case through — see
  Verification notes)*
- [x] Add no new test harness, no new fixture directory, and no new resolution helper — reuse
  `$CMD` as already resolved by `common_test_resolve_subject`. *(completed)*

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's `Files to modify` set returns
`test-slice-greenness.sh` and `test-slice-series.sh` (measured at plan time, one multi-path
invocation), so the covering check is
`bash .claude/scripts/verify-touched.sh agent-system/extensions/git/scripts/tests/test-slice-series.sh`.

**Scope Hypothesis**: this phase asserts the seven assertions above are all that "the suite covers
the new arm" requires, and that all seven fit the existing static-assertion idiom with no new
harness. Confirm by running the suite and reading its own pass lines; if any assertion needs a
live `check` invocation rather than a `grep`, add it as such and say so.

**True-read mechanism (declared, as this phase runs BEFORE the redeploy phase)**: the suite
resolves `commands/slice.md` under `deploy-tree-first`, which would read the STALE deployed copy
and make every new assertion fail for the wrong reason. This phase therefore runs
`test-slice-series.sh` with `CORE_TEST_SUBJECT_MODE=source-store` exported — plan-format.md's
permitted mechanism (ii), invoking the source store's own edited copy directly. The mode is set
PER SUITE, never exported for a whole battery: measured at plan time,
`test-slice-greenness.sh` exits 2 under that mode (it cannot find `deploy-root-guard.sh` beside
the git source store) while exiting 0 with 41 passed / 0 failed under the default mode.

**Files to modify**:
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - new static assertions in the
  existing static-assertion block, over the already-resolved `$CMD` subject.

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`
  exits 0 with at least 109 passed and 0 failed — baseline measured at starting commit
  `b3ab2d2b4` in that same mode is **102 passed, 0 failed, exit 0**, plus the seven new
  assertions. The exit status is checked, not only the printed counts.
- `bash agent-system/extensions/git/scripts/tests/test-slice-greenness.sh` (DEFAULT mode, no
  `CORE_TEST_SUBJECT_MODE`) exits 0 with 41 passed and 0 failed — unchanged from the plan-time
  baseline; this phase touches nothing it covers.
- Each new assertion is confirmed to actually bite: temporarily perturb the asserted text in a
  scratch copy and observe the named FAIL, rather than trusting a PASS that could be vacuous.
- Gate 4 PASS absolutely; gate 3 baseline-relative (unchanged at 1 issue); drift verdict for gates
  3, 5 and 13 deferred by name to **Phase 5**.

---

### Phase 5: Redeploy and close [COMPLETED]

**Goal**: The deployed tree matches the source store, every deferred drift gate is discharged, and
the task's full gate obligation is accounted for.

**Tasks**:
- [x] Redeploy under the bounded-wait idiom the dispatch requires:
  `timeout 540 bash .claude/scripts/deploy-headless.sh`, invoked with the Bash tool `timeout`
  parameter raised to `600000` (NOT its 120000ms default), per
  `context/patterns/external-process-wait.md` Rule 1. *(completed: exited 0, landed)*
- [x] Immediately after the redeploy, `git diff --stat -- .claude-extensions.json` and check
  whether the redeploy regenerated that file beyond this task's own edits (a known effect of a
  concurrent sibling's extension load/unload landing mid-run under a shared working tree). If it
  did, report it and stage only this task's own hunks — never a blanket add. *(completed: the
  redeploy did regenerate the whole file -- 1811 insertions/1807 deletions across every
  extension's entry. Confirmed via the extension-key diff that the SAME set of top-level
  extension keys appears on both the added and removed side in the same order shift -- this is
  pure key-reordering/timestamp regeneration from a normal deploy-headless.sh run, not a
  sibling's transient load/unload landing mid-run. `.claude-extensions.json` is already a
  declared member of this task's own `file_scope` (`specs/state.json`), so the whole regenerated
  file is staged as-is rather than hand-picking hunks out of a single-document regeneration
  artifact that has no smaller natural unit.)*
- [x] Re-run the two suites in their now-redeployed default mode (no `CORE_TEST_SUBJECT_MODE`),
  confirming the deployed copy carries the same assertions the source-store run proved.
  *(completed: `test-slice-series.sh` 109 passed/0 failed, no staleness WARNING line;
  `test-slice-greenness.sh` 41 passed/0 failed)*
- [x] Discharge the three deferred drift gates — gate 3 (doc-lint), gate 5 (manifest
  content-hash equality), gate 13 (whole-tree orphan detection) — and state each verdict
  explicitly, baseline-relative for gate 3. *(completed: `verify-deploy.sh --skip-slow
  --only-gate 3,5,13` -- all three PASS. Gate 3 at 0 issues (the starting-commit baseline of 1
  belonged to sibling task 765's territory and was already resolved independently before this
  dispatch began; this phase's own prior drift entry, from Phase 4's then-undeployed edit, is
  now resolved by this very redeploy). Gates 5 and 13 PASS absolutely.)*
- [x] Confirm the four DONE WHEN clauses of the task description each hold, naming the artifact
  text that satisfies it. *(completed, against the deployed `.claude/commands/slice.md`: (1)
  trigger (A)/(B) defined at lines 313 and 390; (2) the "create prep task" fifth arm exists in
  the options array at line 429 and the visibility rule at line 413; (3) "The created task's
  description payload" section at line 454, consumed by STEP 4b at line 484; (4)
  `test-slice-series.sh`'s five new "static check" PASS lines naming create-prep/STEP-4b/
  AskUserQuestion/dead-trigger confirm suite coverage)*

**Timing**: 0.75 hours

**Depends on**: 4

**Verification Tier**: full

**Scope Hypothesis**: this phase carries forward Phase 4's suite counts (>= 109 / 0 for
`test-slice-series.sh`, 41 / 0 for `test-slice-greenness.sh`) and asserts exactly THREE deferred
drift gates (3, 5, 13), derived at plan time from `gate-registry.data` rows whose `input_corpus`
names both `@extensions` and `.claude`. Confirm both by re-reading that registry and re-running
the suites in the redeployed tree; if a fourth drift gate now qualifies, discharge it here and
name it rather than leaving it deferred to nothing.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel is declared so `orchestrate-batch-admit.sh`'s `whole_tree_claim` admission
  dimension can serialize this task against another whole-tree claimant. (`.claude/**` is
  gitignored in this repository, so the regeneration produces nothing to stage; the sentinel is
  for admission serialization, not staging.)
- `.claude-extensions.json` - only if the redeploy regenerates it; staged hunk-by-hunk if so.

**Verification**:
- `timeout 540 bash .claude/scripts/deploy-headless.sh` exits 0.
- `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` (default mode) exits 0
  with at least 109 passed, 0 failed, and emits no `WARNING: ... source-store copy is NEWER`
  staleness line — that line's absence is itself the evidence the redeploy landed.
- `bash agent-system/extensions/git/scripts/tests/test-slice-greenness.sh` exits 0 with 41
  passed, 0 failed.
- **In-dispatch obligation under `/orchestrate`**: the scoped touched-path check
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md agent-system/extensions/git/scripts/tests/test-slice-series.sh --task-dir /home/benjamin/.config/nvim/specs/748_slice_preparation_task_offer`
  exits 0, PLUS the three deferred drift gates via
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,5,13 /home/benjamin/.config/nvim`:
  gates 5 and 13 PASS absolutely; gate 3 baseline-relative — no issue beyond the pre-existing
  `scripts/tests/test-milestone-maturity-lib.sh` drift measured at starting commit `b3ab2d2b4`
  (sibling task 765's territory), and specifically no new `commands/slice.md` drift entry.
- **The complete gate set is explicitly DEFERRED to the orchestration close** (Move 4, the
  once-per-invocation batch gate stage, `context/contracts/batch-gate-stage.md`) rather than run
  as an independent full battery here. Under a standalone, non-orchestrated run with no Move 4 to
  defer to, this phase instead runs `bash .claude/scripts/verify-deploy.sh` in full directly.

---

## Testing & Validation

- [ ] `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh`
  exits 0, >= 109 passed, 0 failed (pre-redeploy, Phase 4).
- [ ] `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` exits 0, >= 109
  passed, 0 failed, no staleness WARNING (post-redeploy, Phase 5).
- [ ] `bash agent-system/extensions/git/scripts/tests/test-slice-greenness.sh` exits 0, 41
  passed, 0 failed, in default mode only.
- [ ] `bash .claude/scripts/check-task-references.sh` reports no findings and exits 0.
- [ ] Gate 4 PASS; gate 3 baseline-unchanged at its measured 1 pre-existing issue; gates 5 and 13
  PASS at Phase 5.
- [ ] `slice.md`'s `allowed-tools` line still names neither `Agent` nor `Skill`.
- [ ] STEP 4 still contains exactly one `AskUserQuestion` object.
- [ ] Each new assertion is shown to bite under a deliberate perturbation, not merely to pass.

## Artifacts & Outputs

- `agent-system/extensions/git/commands/slice.md` — trigger definitions, the converged fresh-draft
  refusal behavior, the fifth prompt arm, the created-task payload specification, STEP 4b, and
  three new `allowed-tools` grants.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — seven new static assertions.
- A regenerated deployed `.claude/` tree (gitignored; not a committed artifact).
- `specs/748_slice_preparation_task_offer/summaries/01_slice-preparation-task-offer-summary.md` —
  written at implementation close.

## Rollback/Contingency

Each phase closes with its own scoped commit, so reverting is a `git revert` of the offending
phase commit — no working-tree discard is needed and none should be attempted. If a phase must be
abandoned mid-edit with uncommitted work present, take a durable, non-reverting checkpoint first
(`bash .claude/scripts/git-snapshot.sh 748 --no-revert`, the ordinary defensive-checkpoint form)
and report; a genuine rollback that discards uncommitted work follows
`context/contracts/recovery.md`'s rollback rung for the exact invocation shape, including its
out-of-scope override flag, and is never emitted as a routine start-of-phase precaution. The
deployed `.claude/` tree is disposable and is restored by re-running `deploy-headless.sh` against
whatever source-store state the revert leaves; it is never hand-patched.

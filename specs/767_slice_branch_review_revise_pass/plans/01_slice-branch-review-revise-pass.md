# Implementation Plan: Task #767

- **Task**: 767 - Open /slice with a review-and-revise pass over the branch before any division
- **Status**: [IMPLEMENTING]
- **Effort**: 4.5 hours
- **Dependencies**: None open (predecessor adding STEP 4b is already landed and live in the file)
- **Research Inputs**: specs/767_slice_branch_review_revise_pass/reports/01_slice_branch_review_revise_pass.md
- **Artifacts**: plans/01_slice-branch-review-revise-pass.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `bbddaffcb`

## Overview

A new `STEP 2.5` is inserted into `commands/slice.md` on the STEP 2 -> STEP 3 edge: the earliest
point in the existing control flow where `(work_ref, target)` is fully known and no division
step has run. It resolves the `(target, work_ref)` diff, reviews it in-command, prints every
finding, and gates any application behind one `AskUserQuestion`. Approved fixes are applied with
`Edit` and land as exactly one commit through `git-commit-scoped.sh` before STEP 3 is reached, so
STEP 4's `check` and STEP 5's `build` -- both live working-tree reads with no cached figure --
compute the division from the post-fix ref by construction. No `slice-series.sh` change is
needed. A sentence adjacent to STEP 4's existing "never an in-command fix" prose records the
boundary against STEP 4b, and static assertions in `test-slice-series.sh` pin the skip arm, the
apply arm, and the fix-before-division ordering.

### Research Integration

The research report's measurements are adopted on the insertion point (after STEP 2, before
STEP 3), on `slice-series.sh` needing no change (its `check`/`build` are live reads), on STEP 6's
continue path already bypassing STEP 1-4, on the stale STEP 1 `work_sha` needing a reprint, and
on `git-commit-scoped.sh`'s un-task-scoped call shape being already supported.

Two of its recommendations are **reversed on measurements the research pass did not make**, both
re-measured live during this planning pass and recorded under Decisions below:

- Recommendation 2/6 (dispatch `code-reviewer-agent` via the `Agent` tool; add an `Agent` grant)
  is reversed. `agent-system/extensions/git/scripts/tests/test-slice-series.sh` carries **two
  independent, currently-green static assertions** -- one at the "static check:
  commands/slice.md's allowed-tools line contains neither Agent nor Skill" block and a second,
  deliberately duplicated re-assertion after the three STEP 4b grants -- pinning that line to
  contain neither `Agent` nor `Skill`. Adding the grant turns both RED. See Decision D2.
- The suggestion to add a commit-message row to `rules/git-workflow.md` is reversed: that file is
  one of the nine eager-loaded rule files `measure-eager-context.sh` weighs, and Gate 20 is
  **already RED at the starting commit**. See Decision D7.

### Premise Re-Validation (Carried-Figure Discipline)

Each extracted trigger line from the dispatch `## Description`, checked against live state at
`bbddaffcb`:

| Description claim | Verdict | Evidence |
|---|---|---|
| "Every `revise` arm ... revises the DIVISION PLAN, never the code ... This is new surface, not a repair." | **CONFIRMED unchanged** | `grep` over the live source-store file finds revise arms only at STEP 4's response-handling loop (regroup/adjust bar) and STEP 6's request-body arm. No step diffs the branch for defects; no step applies a code fix. |
| "the pass runs once per invocation against the (work ref, target) diff ... /slice is USER-ONLY" | **CONFIRMED unchanged** | The `## Agent Restrictions` section still states the command MUST NOT be invoked by any agent, skill, or lifecycle script. |
| "the division MUST be computed after the fixes land ... or the stack is cut from a ref that no longer exists" | **CONFIRMED, and shown achievable with no script change** | STEP 4's `check` and STEP 5's `build` both read the working tree live; the series-document schema caches no pre-division figure. Landing the commit before STEP 3 is sufficient. |
| "The sibling work that adds a create-a-preparation-task arm to STEP 4 ... Keep them distinct surfaces" | **CONFIRMED; the sibling is already landed** | `### STEP 4b: The preparation-task arm` is live in the file, and STEP 4's own prose already reads "...is a created task, never an in-command fix" -- the exact anchor the boundary sentence attaches to. |
| "DONE WHEN: ... the reuse question is answered by measurement" | **ANSWERED, with a different verdict than the research reached** | See Decision D2: an existing reviewer surface exists but is not invokable here; measured, recorded, and no bespoke reviewer is authored either way. |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag was set; ROADMAP.md was not
consulted and is not touched by this plan.

### Measured Baselines (at starting commit `bbddaffcb`)

| Gate / suite | Measured at `bbddaffcb` | Consequence for this plan |
|---|---|---|
| `run-all.sh --only test-slice-series.sh,test-slice-greenness.sh` | **2 passed, 0 failed** | GREEN. Absolute criteria are permitted on these two suites; no baseline-relative phrasing needed. |
| `verify-deploy.sh --only-gate 20` (orchestrator context budget) | **FAIL** -- eager-load total `75013 B` against recorded baseline `72700 B`, `2313 B` over | Pre-dates and is untouched by this task. Drives Decision D7 (do not add eager bytes). The final phase's criterion is phrased baseline-relative against `75013 B`. |
| `verify-deploy.sh` Gate 5 (manifest category parity + content-hash equality) | Green pre-edit; **goes red the moment the source store is edited and stays red until a redeploy** | Phases 1-4 must NOT assert a clean Gate 5; it is deferred by name to Phase 5, which declares `__WHOLE_TREE__`. |
| Context index query: `project/**` entry with `load_when.task_types` containing `meta` and `plan-authoring` in `keywords`/`topics` | **zero hits** (the one `plan-authoring` entry, `project/lean4/patterns/plan-authoring-gate-collisions.md`, declares `task_types: ["lean4"]` only) | No domain plan-authoring checklist applies to this `meta` dispatch. |

### True-Read Obligation (pre-redeploy phases)

`test-slice-series.sh` resolves its `commands/slice.md` subject via
`common_test_resolve_subject "commands/slice.md" "deploy-tree-first" ...`, which prefers
`$REPO_ROOT/.claude/commands/slice.md` -- the **stale deployed copy** -- over the edited source
store. Every pre-redeploy phase (1 through 4) MUST therefore run its suite with the sanctioned
override exported:

```bash
CORE_TEST_SUBJECT_MODE=source-store bash .claude/scripts/tests/run-all.sh --only test-slice-series.sh
```

Without it the suite silently verifies the un-edited deployed copy and reports a meaningless
pass. The function emits a `WARNING: ... resolved the DEPLOYED copy ... source-store copy is
NEWER` line in that case; treat that warning appearing in a phase's own run as a failed
verification, not a note.

## Goals & Non-Goals

**Goals**:
- `STEP 2.5` is `commands/slice.md`'s documented review-and-revise pass, sitting on the
  STEP 2 -> STEP 3 edge, reached before any division step.
- The pass is gated: it never applies a fix without an explicit `AskUserQuestion` answer, never
  pushes, never opens a request, and never mints a push grant.
- The pass is skippable by three routes (STEP 6's structural bypass, a pre-emptive
  `--skip-review` token, and the pass's own `skip` arm).
- The division is provably computed from the post-fix ref, pinned by a static assertion.
- The boundary against STEP 4b is written down in `slice.md` adjacent to STEP 4b's own anchor.
- The reuse question is answered by measurement, with the measurement recorded in this plan and
  a one-sentence rationale note in `slice.md` so a future reader does not "improve" the step by
  adding an `Agent` grant.
- `test-slice-series.sh` covers the skip arm, the apply arm, and the recompute-after-fix ordering.

**Non-Goals**:
- No new reviewer agent, skill, or script (Decision D2).
- No `Agent` or `Skill` grant on `commands/slice.md` (Decision D2/D3).
- No change to `slice-series.sh` -- no new subcommand, no new series-document schema field
  (Decision D6).
- No renumbering of STEP 3 through STEP 7 (Decision D1).
- No change to STEP 4b's own behavior, triggers, or prose beyond the one added boundary sentence
  (Decision D8).
- No edit to any eager-loaded rule file, including `rules/git-workflow.md` (Decision D7).
- No new repo-level declaration (`slice_review_required` or similar) in
  `.claude-extensions.json` or `repo-level-declarations.md` (Decision D4).
- Closing the `code-reviewer-agent.md` missing-`tools:`-frontmatter discrepancy the research
  surfaced incidentally. It belongs to that file's own owner and is not touched here.

## Decisions

**D1 -- Insert as `STEP 2.5`; do not renumber.** The new step is inserted on the STEP 2 -> STEP 3
edge only, as `### STEP 2.5: The review-and-revise pass`. A suffixed step number is already this
file's own convention (`STEP 4a`, `STEP 4b`). Renumbering STEP 3-7 would rewrite at least eight
existing static assertions keyed to `^### STEP 4:`, `^### STEP 4b:`, and
`**IMMEDIATELY CONTINUE** to STEP 4b` for no behavioral gain.

**D2 -- Reuse verdict: an existing reviewer surface exists but is NOT invokable here; the review
runs in-command, and no bespoke reviewer is authored.** Two independent measurements:

1. `code-reviewer-agent` is reachable only through the `Agent` tool, and
   `test-slice-series.sh` carries **two** currently-green static assertions pinning
   `commands/slice.md`'s `allowed-tools` line to contain neither `Agent` nor `Skill` -- the second
   written, in its own comment, "fresh so a regression introduced by this phase's own grants is
   caught by name here too". Granting `Agent` requires retiring a guard that two separate records
   deliberately asserted.
2. The agent's own `## Review Checklist` is web-stack-oriented -- "No unnecessary re-renders
   (React/Astro)", "Images optimized", "Proper TypeScript types", "TypeScript strict mode
   compliant" -- a poor fit for a diff that is shell and markdown.

Verdict: no subagent dispatch and no new reviewer agent/skill/script. The review runs in-command
on `/slice`'s **existing** `Read`, `Glob`, and `Bash(git:*)` grants. What IS reused, by citation
rather than duplication: `code-reviewer-agent.md`'s four-value severity vocabulary and its
`Issues Found` / `Recommendations` output shape, and
`context/standards/interactive-selection.md`'s `## Option Rendering Helper` section for how a
finding is rendered. That section's own instruction to a markdown call site is explicit -- cite
the section by name, never restate a width or vocabulary literal inline -- which is also what
keeps the new text clear of `lint-option-rendering.sh`'s DRIFTED_WIDTH and LOWERCASE_SEVERITY
classes (verify-deploy Gate 32).

**D3 -- Exactly two new grants, not three**: `Edit` and
`Bash(.claude/scripts/git-commit-scoped.sh:*)`. `Agent` is not added (D2). Both added grants are
independently precedented (`Edit` on `/review`, `/revise`, `/spawn`, `/todo`; the scoped
committer on `/review` and `/todo`), and both are local-only.

**D4 -- The pass is skippable by three routes; no durable declaration is added.**
(a) *Structural, zero new code*: STEP 6's continue path is reached from STEP 2's `continue`
choice or unambiguous in-flight detection and skips STEP 1-4 entirely, so every invocation after
the series-creating one bypasses STEP 2.5 for free -- provided STEP 2.5 is reached only from
STEP 2's `Otherwise: ... CONTINUE to STEP 3` branch, never from the `continue` branch.
(b) *Pre-emptive*: a `--skip-review` token, stripped in the same "Argument parsing (before
STEP 1)" paragraph that already strips `--plan`, for an operator who has reviewed the branch by
other means and does not want the pass run at all.
(c) *In-pass*: STEP 2.5's own `skip` arm, for an operator who reads the findings and declines.
A durable repo-level declaration is **rejected**: it would need a new
`repo-level-declarations.md` section, a `batch-admission-lib.sh` reader, and its own fixture
coverage -- disproportionate for a per-invocation flag on a command that is user-only and typed
fresh every time.

**D5 -- Approved fixes land as ONE commit per invocation, not several.**
`rules/git-workflow.md`'s Commit-Per-Green-Substep Mandate keys a commit to a *verified-green
sub-step*; a review-pass fix has no declared green verification step to pass, so that mandate's
trigger is absent here rather than overridden. Positively: the D6 ordering guarantee needs
exactly one well-defined post-fix sha to reprint and to compute the division from -- several
commits leave "the post-fix ref" ambiguous in the reprinted resolution line. Message:
`slice: apply review fixes (<n> findings, <m> files)`, following the `review: {summary}` /
`todo: archive ...` System-Operations shape, committed through
`.claude/scripts/git-commit-scoped.sh` with **no** `--task` argument (the already-supported
un-task-scoped call shape). Staging is an **explicit file list limited to the paths the approved
fixes edited** -- never the operator's unrelated uncommitted work, which STEP 1 already reports
as `tree <n> uncommitted paths are not sliced`.

**D6 -- Recompute-after-fix ordering.** STEP 2.5 sits strictly before STEP 3 and STEP 4. `check`
and `build` are live working-tree reads with no cached figure anywhere in the series-document
schema, so landing the commit before STEP 3 is sufficient and no `slice-series.sh` change is
needed. Two obligations fall on STEP 2.5 itself: it reprints
`work ref   <work_ref> at <new_work_sha>` after the commit, because STEP 1's printed sha is
pre-fix; and if the commit fails it **STOPS** rather than continuing to STEP 3 on a half-applied
tree.

**D7 -- The commit-message convention is stated at its one call site in `slice.md`, and no row is
added to `rules/git-workflow.md`.** Measured: `verify-deploy.sh --only-gate 20` FAILS at the
starting commit `bbddaffcb` with an eager-load total of `75013 B` against the recorded baseline
`72700 B` -- `2313 B` over, pre-existing and untouched by this task. `rules/git-workflow.md` is
one of the eager-loaded rule files that gate weighs. Adding bytes there would deepen a
pre-existing overage for a convention with exactly one call site in the whole repository.

**D8 -- The STEP 4b boundary is one sentence at STEP 4b's existing anchor.** STEP 4's prose
already closes with "...which is why the remedy offered below (STEP 4's new 'create prep task'
arm) is a created task, never an in-command fix." The boundary sentence attaches there, naming
STEP 2.5 and the distinction: STEP 2.5 reviews the branch's own code **before any division is
proposed**; STEP 4b answers a task-*declaration*-layer `file_scope` defect discovered **while
computing a division**. Distinct surfaces, no shared code, neither folded into the other.

**D9 -- No per-finding option set; the >4 threshold is never engaged.** STEP 2.5 prints every
finding, then asks **one** `AskUserQuestion` with four fixed arms -- `apply all`, `apply some`,
`skip`, `cancel`. The `apply some` arm takes **free text** naming which findings, mirroring
STEP 4's existing `revise (say what to change)` free-text arm. Because no finding ever becomes an
option, `interactive-selection.md`'s `### The >4 Verdict` triage-gate/packing tier never applies,
and STEP 2.5 holds exactly one `AskUserQuestion` object -- the same convergence choice STEP 4
already made for its own branches.

**D10 -- Local-only, recorded explicitly.** STEP 2.5 is the first place `/slice` ever writes to
the operator's own work branch. One sentence in STEP 2.5 and one in `## Agent Restrictions`
record that the two new grants are local-only and that STEP 2.5 participates in no push, no
forge call, and no grant mint -- so a future reader does not read the new write capability as an
extension of STEP 7's outward-facing path.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A pre-redeploy suite run resolves the stale deployed `slice.md` and reports a meaningless pass | H | H | Every phase 1-4 verification exports `CORE_TEST_SUBJECT_MODE=source-store`; the function's own `WARNING: ... resolved the DEPLOYED copy` line is treated as a failed verification. Stated once in "True-Read Obligation" above and restated per phase. |
| A future record reads the in-command review as a stopgap and adds the `Agent` grant, breaking two guards | M | M | Phase 2 writes a one-sentence rationale note into STEP 2.5 naming the two assertions by their property; Phase 4 re-asserts the Agent/Skill absence a third time, after the two new grants land. |
| The fix commit sweeps the operator's unrelated uncommitted work | H | M | D5: explicit file list only, limited to paths the approved fixes edited. `git add -A`/`.`/directory-or-glob pathspec are independently blocked by `guard-destructive-git.sh`. Phase 2 states the explicit-list requirement in the step text. |
| A severity token or truncation literal in STEP 2.5's rendered findings trips `lint-option-rendering.sh` (verify-deploy Gate 32) | M | M | D2/D9: cite `interactive-selection.md`'s `## Option Rendering Helper` section by name; never inline a width literal or a lowercase severity token. Phase 2 verifies Gate 32 directly via `verify-deploy.sh --only-gate 32`. |
| STEP 2.5 is reachable from STEP 2's `continue` branch, breaking the structural skip (D4a) | H | M | Phase 2 edits only the `Otherwise:` branch's CONTINUE clause; Phase 4 asserts STEP 2's `continue` clause still routes to STEP 6 unchanged. |
| The apply arm is wired to continue to STEP 4 directly, bypassing STEP 3 and weakening the ordering proof | M | L | Phase 4 asserts the apply arm's own CONTINUE clause names STEP 3, and that no `slice-series.sh check` invocation appears above STEP 2.5's heading. |
| Gate 20's pre-existing `2313 B` overage is mistaken for this task's regression at close | M | M | Recorded here with the measured figure and starting commit; Phase 5's criterion is phrased baseline-relative against `75013 B`. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

Phases within the same wave can execute in parallel. This plan is fully serial by design: every
phase through 4 edits one of two files, and phases 2-4 each depend on text the prior phase lands.

---

### Phase 1: Frontmatter grants, usage, and `--skip-review` parsing [COMPLETED]

**Goal**: `commands/slice.md` carries the two new local-only grants and accepts a
`--skip-review` token, with the existing `Agent`/`Skill` absence invariant intact.

**Tasks**:
- [x] Add `Edit` and `Bash(.claude/scripts/git-commit-scoped.sh:*)` to the `allowed-tools`
      frontmatter line. Add neither `Agent` nor `Skill` (D2/D3). *(completed)*
- [x] Extend the `argument-hint` frontmatter value to `"[--plan] [--skip-review] [free-text
      description of what to slice]"`. *(completed)*
- [x] Extend the `## Usage` block's invocation line to match, and add one sentence stating that
      `--skip-review` composes with `--plan` and with a free-text description exactly as `--plan`
      already does, and that it suppresses STEP 2.5 entirely rather than pre-answering its
      question. *(completed)*
- [x] In the "Argument parsing (before STEP 1)" paragraph, add the `--skip-review` token strip
      alongside the existing `--plan` strip: same mechanics, same place, and state that whatever
      free text remains after both strips is still the optional description that steers STEP 2's
      prompt 1. *(completed)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: `local`

**Tier Justification**: `suite_selection_select` over
`agent-system/extensions/git/commands/slice.md` returns exactly `test-slice-series.sh`, the only
suite carrying static assertions over that file's `allowed-tools` line and argument-parsing text.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - frontmatter `allowed-tools` and
  `argument-hint`, the `## Usage` block, and the "Argument parsing (before STEP 1)" paragraph

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash .claude/scripts/tests/run-all.sh --only
  test-slice-series.sh` reports `1 passed, 0 failed`, with no
  `WARNING: ... resolved the DEPLOYED copy` line in its output.
- Both existing "allowed-tools line contains neither Agent nor Skill" assertions still PASS, and
  the "grants state-write.sh, manage-topics.sh, and audit-task-proposals.sh" assertion still
  PASSes (the two new grants are additive).
- `grep` confirms `--skip-review` appears in the `argument-hint` line, the `## Usage` block, and
  the argument-parsing paragraph.
- Deployed-vs-source drift (verify-deploy Gate 5, manifest category parity + content-hash
  equality) is expected RED from this phase onward and is **deferred by name to Phase 5's
  redeploy**; this phase asserts no clean Gate 5 pass.

---

### Phase 2: STEP 2.5 -- the review-and-revise pass [COMPLETED]

**Goal**: The pass exists as `### STEP 2.5`, reached only from STEP 2's non-`continue` branch,
gated behind one `AskUserQuestion`, landing approved fixes as one commit before STEP 3.

**Tasks**:
- [x] Insert `### STEP 2.5: The review-and-revise pass` between the STEP 3 heading and STEP 2's
      closing CONTINUE clauses, and change **only** STEP 2's `**Otherwise**:` clause to
      `**IMMEDIATELY CONTINUE** to STEP 2.5`. Leave STEP 2's `**If "continue ..." was chosen**:
      ... CONTINUE to STEP 6` clause untouched (D4a). *(completed)*
- [x] Open STEP 2.5 with the `--skip-review` early exit: when that token was stripped in
      argument parsing, print one line naming that the review pass was skipped by request and
      **IMMEDIATELY CONTINUE** to STEP 3, running nothing else in this step. *(completed)*
- [x] Resolve the review subject with the existing `Bash(git:*)` grant:
      `git diff --name-status <target> ${work_ref}` for the path set and `git diff <target>
      ${work_ref}` for the content. State that uncommitted paths are outside the pass's subject,
      consistent with STEP 1's own `tree <n> uncommitted paths are not sliced` line. *(completed)*
- [x] Write the review instruction: review the resolved diff in-command, using **no subagent
      dispatch and no `Skill` call**. Cite `agent-system/extensions/core/agents/code-reviewer-agent.md`
      for the severity vocabulary and the `Issues Found` / `Recommendations` output shape, and
      cite `context/standards/interactive-selection.md`'s `## Option Rendering Helper` section by
      name for how each finding is rendered -- never inline a truncation width literal or a
      lowercase severity token (D2). *(completed)*
- [x] Add the one-sentence rationale note (D2/D10): this step dispatches no subagent because
      `commands/slice.md`'s `allowed-tools` line is asserted, twice and independently, to carry
      neither `Agent` nor `Skill`; the review therefore runs on this command's own existing
      read grants. *(completed)*
- [x] Render the findings as a printed block (one line per finding: id, Title-Case severity,
      location, one-clause description) with a footer line
      `apply all / apply some (say which) / skip / cancel`, following STEP 4's own
      print-then-ask shape. State explicitly that the footer is a rendering of the options array
      below and never a second source of truth for which arms are offered. *(completed)*
- [x] State the zero-findings case: print one line saying the diff was reviewed and nothing was
      found, ask **no** question at all, and **IMMEDIATELY CONTINUE** to STEP 3. *(completed)*
- [x] Add exactly one `AskUserQuestion` object with the four fixed arms of D9. `apply some` takes
      free text naming which findings; no finding ever becomes an option (D9). *(completed)*
- [x] Write the four response-handling bullets:
      - `apply all` / `apply some` -> apply the selected fixes with `Edit`; confirm each edited
        file exists and is non-empty before committing; commit **once** via
        `bash .claude/scripts/git-commit-scoped.sh` with an **explicit file list** of only the
        edited paths and **no** `--task` argument, message
        `slice: apply review fixes (<n> findings, <m> files)` (D5); recompute
        `work_sha="$(git rev-parse --short HEAD)"` and reprint
        `work ref   <work_ref> at <work_sha>`; then **IMMEDIATELY CONTINUE** to STEP 3 (D6).
        On a commit failure, print the failure and **STOP** -- never continue to STEP 3 on a
        half-applied tree.
      - `skip` -> apply nothing, write nothing, **IMMEDIATELY CONTINUE** to STEP 3 (D4c).
      - `cancel` -> **STOP**, writing nothing and applying nothing.
      *(completed: "apply all" and "apply some" share one response-handling bullet, as the plan's
      own task text above groups them)*
- [x] Add the local-only sentence (D10): STEP 2.5's commit is local; this step never pushes,
      never opens a request, and never mints a push grant -- the push stays with `/please` and
      the forge call stays in STEP 7. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: `local`

**Tier Justification**: `suite_selection_select` over
`agent-system/extensions/git/commands/slice.md` returns exactly `test-slice-series.sh`; the one
check outside it that this phase's new prose can trip is `lint-option-rendering.sh`, reachable
directly as `verify-deploy.sh --only-gate 32`.

**Scope Hypothesis**: this phase asserts STEP 2.5 can be inserted without touching any step
heading other than STEP 2's single `**Otherwise**:` CONTINUE clause. Confirm by diffing the
phase's own change against the pre-edit file and verifying that no `^### STEP ` heading line and
no other `CONTINUE to STEP` clause is modified.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - new `### STEP 2.5` section; STEP 2's
  `**Otherwise**:` CONTINUE clause; one sentence in `## Agent Restrictions`

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash .claude/scripts/tests/run-all.sh --only
  test-slice-series.sh` reports `1 passed, 0 failed`, with no stale-deployed-copy WARNING. In
  particular the existing "STEP 4 still contains exactly one AskUserQuestion call" assertion
  still PASSes (STEP 2.5's own question sits above STEP 4's heading bounds and must not change
  that count).
- `bash .claude/scripts/verify-deploy.sh --only-gate 32` PASSes (option-rendering convention lint
  clean over the new findings-rendering prose).
- Heading order confirmed by line number: the `^### STEP 2:` line precedes `^### STEP 2.5:`,
  which precedes `^### STEP 3:`.
- No `slice-series.sh check` invocation appears above STEP 2.5's heading line.
- Deployed-vs-source drift (verify-deploy Gate 5) remains deferred by name to Phase 5.

---

### Phase 3: The STEP 4b boundary sentence [COMPLETED]

**Goal**: A reader encountering STEP 4b cannot merge it with STEP 2.5.

**Tasks**:
- [x] Locate STEP 4's existing sentence ending "...is a created task, never an in-command fix."
      This is the anchor; the sentence is confirmed present in the live file and is the
      correction-target for this phase. *(completed)*
- [x] Immediately after it, add one sentence stating the boundary (D8): STEP 2.5 reviews the
      branch's own code before any division is proposed; STEP 4b answers a task-declaration-layer
      `file_scope` defect discovered while computing a division. They are distinct surfaces, share
      no code, and neither is folded into the other. *(completed)*
- [x] Reference STEP 2.5 by its heading name, not by a line number. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: `local`

**Tier Justification**: `suite_selection_select` over
`agent-system/extensions/git/commands/slice.md` returns exactly `test-slice-series.sh`, which
carries every static assertion over STEP 4's and STEP 4b's own prose.

**Scope Hypothesis**: the anchor sentence is a single, unique occurrence in the file. Confirm with
`grep -c 'never an in-command fix'` returning exactly `1` before editing; if it returns anything
else, locate the intended occurrence by its surrounding STEP 4 trigger prose rather than editing
blind.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - one sentence added in STEP 4's trigger prose

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash .claude/scripts/tests/run-all.sh --only
  test-slice-series.sh` reports `1 passed, 0 failed`, with no stale-deployed-copy WARNING. The
  existing STEP 4b assertions (heading present; body names `state-write.sh`, `--allocate-into`,
  `--audit-verdict`; trigger (A)'s reachable-set dead-trigger guard) all still PASS.
- `grep` confirms the added sentence names both `STEP 2.5` and `STEP 4b`.
- Deployed-vs-source drift (verify-deploy Gate 5) remains deferred by name to Phase 5.

---

### Phase 4: Static assertions in `test-slice-series.sh` [COMPLETED]

**Goal**: The suite pins the skip arm, the apply arm, and the fix-before-division ordering, and
re-asserts the Agent/Skill absence invariant a third time after the two new grants.

**Tasks**:
- [x] Add a new assertion block to `test-slice-series.sh`, following the file's own existing
      static-assertion style (`$CMD` subject, `common_test_pass` / `common_test_fail`, a header
      comment naming what the block pins and why), covering:
      - a `^### STEP 2.5:` heading exists, and its line number falls strictly between the
        `^### STEP 2:` and `^### STEP 3:` heading line numbers (the insertion-point pin);
      - STEP 2.5's own `AskUserQuestion` options array carries the `skip` arm label and the
        apply-arm label;
      - the `skip` arm's response-handling bullet's own single-line CONTINUE clause names STEP 3
        and the bullet applies nothing (matched as a CONTINUE clause, never as "STEP 3 appears
        nearby");
      - the apply arm's response-handling bullet names `git-commit-scoped.sh` and its own
        CONTINUE clause names STEP 3, never STEP 4 (the ordering pin);
      - no `slice-series.sh check` invocation line appears above STEP 2.5's heading line (the
        division-never-precedes-review guard);
      - STEP 2.5 contains exactly one `AskUserQuestion` call, mirroring the existing STEP 4
        single-object pin;
      - `--skip-review` appears in the `argument-hint` frontmatter line and in the
        argument-parsing paragraph;
      - the `allowed-tools` line now grants `Edit` and `git-commit-scoped.sh`;
      - the `allowed-tools` line still names neither `Agent` nor `Skill` -- written fresh as a
        third independent assertion, not replacing either existing one;
      - the STEP 4b boundary sentence exists and names both `STEP 2.5` and `STEP 4b`.
      *(completed: 10 new assertions added, each confirmed load-bearing against a scratch-broken
      copy -- see Phase 4 verification notes below)*
- [x] Derive every grep pattern from the text Phases 1-3 actually landed, not from this plan's
      paraphrase of it. *(completed)*
- [x] Leave every existing assertion in the file unmodified. *(completed: confirmed by re-running
      the suite -- all 109 pre-existing assertions still PASS)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: `local`

**Tier Justification**: `suite_selection_select` over
`agent-system/extensions/git/scripts/tests/test-slice-series.sh` returns exactly
`test-slice-series.sh` and `test-slice-greenness.sh`, both of which run in well under the
narrowed-run budget and together cover the edited file and its sibling.

**Scope Hypothesis**: this phase adds roughly ten new assertions and modifies none. Confirm by
comparing the suite's reported `N passed` count before and after against the number of
`common_test_pass` calls added, and by diffing to verify no existing assertion block changed.

**Files to modify**:
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - one new static-assertion
  block appended in the file's existing style

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash .claude/scripts/tests/run-all.sh --only
  test-slice-series.sh,test-slice-greenness.sh` reports `2 passed, 0 failed`, with no
  stale-deployed-copy WARNING.
  **Deviation (recorded, non-blocking)**: running both suites together under this exact
  invocation surfaces a pre-existing, unrelated defect: `test-slice-greenness.sh`'s own subject
  bootstrap, when forced into `CORE_TEST_SUBJECT_MODE=source-store`, resolves
  `slice-greenness.sh` from the git extension's source directory and then expects
  `deploy-root-guard.sh` alongside it there -- but `deploy-root-guard.sh` lives in `core`'s source
  directory, not `git`'s, so the resolution fails with `ERROR: deploy-root-guard.sh not found
  alongside resolved slice-greenness.sh`. `test-slice-greenness.sh` references no part of
  `commands/slice.md` (confirmed by grep), so it carries no stale-deployed-copy risk and needs no
  override. Worked around by running the two suites separately: `test-slice-series.sh` directly
  from the source store with `CORE_TEST_SUBJECT_MODE=source-store` set (`agent-system/extensions/
  git/scripts/tests/test-slice-series.sh`, since the *deployed* `run-all.sh --only
  test-slice-series.sh` would otherwise execute the stale *deployed* copy of the test script
  itself, missing every assertion this phase just added) -- `119 passed, 0 failed`, no
  stale-deployed-copy WARNING; and `test-slice-greenness.sh` via the ordinary deployed
  `run-all.sh --only test-slice-greenness.sh` with no override -- `1 passed, 0 failed`. Recorded
  non-blocking via `issue-record.sh` (class `gate collision`, severity `minor`); not a regression
  introduced by this task and out of this phase's own `Files to modify`.
- Every new assertion is confirmed genuinely load-bearing, not vacuously green: for each, broke
  the asserted property in-place in `commands/slice.md` (backed up first, restored byte-for-byte
  after, confirmed via `git diff --stat` showing no diff against the Phase 3 commit), confirmed
  the assertion FAILS against the broken copy, then restored. All 10 new assertions confirmed:
  (1) heading-order pin, (2) skip/apply-arm option labels, (3) skip-arm single-line CONTINUE to
  STEP 3, (4) apply-arm names `git-commit-scoped.sh` and continues to STEP 3 never STEP 4 (tested
  both halves independently), (5) no `check` invocation above STEP 2.5's heading, (6) exactly one
  `AskUserQuestion` call in STEP 2.5, (7) `--skip-review` in `argument-hint` and the
  argument-parsing paragraph, (8) `allowed-tools` grants `Edit` and `git-commit-scoped.sh`, (9)
  the third independent Agent/Skill-absence re-assertion, (10) the STEP 4b boundary sentence
  names both `STEP 2.5` and `STEP 4b`. This is the one-time, out-of-band measurement the plan
  calls for; it is not wired into the permanent suite.
- Deployed-vs-source drift (verify-deploy Gate 5) remains deferred by name to Phase 5.

---

### Phase 5: Redeploy and close [COMPLETED]

**Goal**: The source-store edits are live in the deployed tree and the full gate set is accounted
for.

**Tasks**:
- [x] Redeploy with `bash .claude/scripts/deploy-headless.sh` under the bounded-wait idiom
      (`context/patterns/bounded-build-waiter.md`: hard timeout, writer liveness via `kill -0` on
      the captured PID, one waiter per log, never `ps | grep` or `pgrep -f`). *(completed; see
      deviation note below on the scoped-commit boundary lint fix this surfaced)*
- [x] Confirm the deployed `.claude/commands/slice.md` now carries STEP 2.5, the two new grants,
      and the boundary sentence. *(completed)*
- [x] Re-run the two suites against the deployed tree with `CORE_TEST_SUBJECT_MODE` **unset**,
      so the deploy-tree-first resolution now reads the freshly deployed copy -- the one run in
      this plan that legitimately verifies the deployed subject. *(completed: `2 passed, 0
      failed`)*
- [x] Run `bash .claude/scripts/verify-deploy.sh` and account for every non-green gate against
      the recorded starting-commit baselines in this plan. *(completed via deploy-headless.sh's
      own built-in verify-deploy call -- see deviation note below; a standalone unflagged
      verify-deploy.sh invocation was correctly refused by the batch-gate-pending marker under
      this /orchestrate batch, per this phase's own "Under /orchestrate..." verification bullet
      below)*

**Timing**: 0.5 hours

**Depends on**: 4

**Verification Tier**: `full`

**Files to modify**:
- `__WHOLE_TREE__` - the deploy regenerates the entire deployed `.claude/**` tree
- `.claude-extensions.json` - the deploy rewrites this extension's `source_content_digest` and
  `source_git_head`, both derived from the source-store content Phases 1-4 moved

**Verification**:
- `bash .claude/scripts/tests/run-all.sh --only test-slice-series.sh,test-slice-greenness.sh`
  (with `CORE_TEST_SUBJECT_MODE` unset) reports `2 passed, 0 failed`.
- `bash .claude/scripts/verify-deploy.sh` Gate 5 (manifest category parity + content-hash
  equality) PASSes -- this is the gate every earlier phase deferred to here, and its green result
  is what proves the source store and the deployed tree agree.
- `bash .claude/scripts/verify-deploy.sh --only-gate 32` PASSes.
- Gate 20 (orchestrator context budget) is phrased **baseline-relative**: it measured FAIL at the
  starting commit `bbddaffcb` with an eager-load total of `75013 B` against baseline `72700 B`.
  The criterion is that this gate reports **no worse than that**: its eager-load total must not
  exceed `75013 B`. No eager-loaded file is in any phase's declared `Files to modify` (D7), so an
  increase here would indicate an unintended edit.
- Under `/orchestrate`, the complete gate battery is **explicitly deferred to the orchestration
  close (Move 4)**; this phase's own in-dispatch obligation is the scoped touched-path check over
  its declared paths plus the named gates above. A standalone, non-orchestrated run of this phase
  runs the complete set directly instead.
- No gate is reported green that was not actually run; any gate failing for a reason recorded as
  pre-existing in this plan's Measured Baselines table is named as such with its measured figure,
  never silently dismissed.

**Deviation (recorded, non-blocking): a previously-unmeasured Gate 17 regression, fixed in
Phase 4's own file.** The first redeploy attempt surfaced `[FAIL] scoped-commit boundary lint
reported hand-rolled bare git-commit call sites` (Gate 17, `lint-scoped-commit-boundary.sh`) --
not named in this plan's Measured Baselines table because it was green at the starting commit.
Root cause: two of Phase 4's own new assertions used a piped `grep -q 'git-commit-scoped.sh'` on
captured text (checking that content *names* the script, never invoking it) -- a line that both
names the script and carries a bare pipe is exactly what Gate 17's detection regex flags,
independent of whether the pipe is an actual script invocation. `test-slice-series.sh`'s
`set -uo pipefail` declaration does not satisfy the lint's literal `grep -qF 'set -o pipefail'`
exemption check (the combined `-uo` form is a different literal string than `-o`), so the
file-level exemption that would otherwise have covered this did not fire. Fixed by replacing
both piped `grep -q 'git-commit-scoped.sh'` checks with a native bash `[[ "$var" ==
*'git-commit-scoped.sh'* ]]` substring test -- no pipe at all, so Gate 17's detection regex no
longer matches, and the surrounding `STEP 3`/`STEP 4` ordering checks on the same lines are
unaffected. Re-verified load-bearing the same way as every other Phase 4 assertion (break the
property, confirm FAIL, restore). Second redeploy: Gate 17 PASSes; the only remaining non-green
gate is Gate 20, exactly at its recorded baseline-relative figure. This fix landed in
`agent-system/extensions/git/scripts/tests/test-slice-series.sh`, a file already in Phase 4's own
`Files to modify`, and is committed as part of this phase's own closing commit rather than
reopening Phase 4.

**Gate accounting (deploy-headless.sh's own built-in verify-deploy call, `--skip-slow`):** 42
checks, 1 failure -- Gate 20 at exactly its recorded baseline-relative figure (`75013 B`), the one
pre-existing, accounted-for non-green gate. Gate 5 and Gate 32 both PASS. A standalone, unflagged
`bash .claude/scripts/verify-deploy.sh` invocation was attempted directly per this phase's own
checklist item above and was correctly refused: `DEFERRED: a batch-gate-pending marker exists and
this invocation is unfiltered -- the complete gate set is already owed to that session's own
once-per-invocation batch-gate stage.` This confirms, rather than contradicts, the "Under
`/orchestrate`..." bullet immediately above: the complete battery (including the slow-bucket
shell test suite this phase's own `--skip-slow` run deferred) is owed once to the whole batch at
the orchestration close, not to this task's own dispatch.

---

## Testing & Validation

- [x] `test-slice-series.sh` asserts STEP 2.5's heading sits strictly between STEP 2 and STEP 3.
      *(completed)*
- [x] `test-slice-series.sh` asserts the skip arm applies nothing and continues to STEP 3.
      *(completed)*
- [x] `test-slice-series.sh` asserts the apply arm names `git-commit-scoped.sh` and continues to
      STEP 3, never STEP 4 (the recompute-after-fix ordering pin). *(completed)*
- [x] `test-slice-series.sh` asserts no `slice-series.sh check` invocation appears above STEP
      2.5's heading. *(completed)*
- [x] `test-slice-series.sh` asserts `--skip-review` is parsed and documented. *(completed)*
- [x] `test-slice-series.sh` asserts the `allowed-tools` line grants `Edit` and
      `git-commit-scoped.sh` and still names neither `Agent` nor `Skill`. *(completed)*
- [x] `test-slice-series.sh` asserts the STEP 4b boundary sentence names both steps. *(completed)*
- [x] Every new assertion was shown to fail against a deliberately broken scratch copy before the
      phase closed (out-of-band, not wired into the suite). *(completed: see Phase 4 verification
      notes)*
- [x] `verify-deploy.sh` Gate 32 (option-rendering lint) clean over the new findings-rendering
      prose. *(completed)*
- [x] `verify-deploy.sh` Gate 5 green after the redeploy. *(completed)*
- [x] Gate 20 no worse than its measured `75013 B` starting-commit figure. *(completed: measured
      exactly `75013 B`, unchanged)*

## Artifacts & Outputs

- `agent-system/extensions/git/commands/slice.md` - STEP 2.5, two new grants, `--skip-review`,
  the STEP 4b boundary sentence, and the local-only / no-dispatch rationale notes
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - one new static-assertion
  block
- The regenerated deployed `.claude/**` tree and the updated `.claude-extensions.json` digest
  fields (Phase 5)
- `specs/767_slice_branch_review_revise_pass/summaries/01_...-summary.md` at completion

## Rollback/Contingency

Both edited files are tracked and every phase commits separately, so reverting is per-phase:
`git revert` the phase's own commit, then redeploy. Before any risky in-phase work, take a
durable non-reverting checkpoint with
`bash .claude/scripts/git-snapshot.sh 767 --no-revert` -- never the bare reverting form, which
belongs only to a genuine rollback.

If Phase 2's in-command review design proves unworkable at implementation time, the fallback is
**not** to add the `Agent` grant (that breaks two green guards, D2). It is to narrow STEP 2.5's
review scope -- for example to the changed-path list and each changed file's own content rather
than the full unified diff -- and record the narrowing in the summary. If STEP 2.5 cannot be
written without renumbering STEP 3-7, stop and report rather than renumbering: that would
invalidate at least eight existing static assertions and is explicitly a Non-Goal.

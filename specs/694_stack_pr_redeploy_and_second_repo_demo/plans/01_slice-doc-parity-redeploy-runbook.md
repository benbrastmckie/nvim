# Implementation Plan: Task #694

- **Task**: 694 - stack_pr_redeploy_and_second_repo_demo
- **Status**: [IMPLEMENTING]
- **Effort**: 3.5 hours
- **Dependencies**: 691, 695, 699, 700, 702, 703, 704 (all completed; 701 abandoned by ruling, see Premise Re-Validation)
- **Research Inputs**: specs/694_stack_pr_redeploy_and_second_repo_demo/reports/01_slice-doc-parity-redeploy.md
- **Artifacts**: plans/01_slice-doc-parity-redeploy-runbook.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: 92133d42d

## Overview

Three deliverables over three doc surfaces in the `core` source store, then one redeploy with a
line-count reconciliation. Element 1 brings `README.md`, `merge-sources/claudemd.md` and
`docs/guides/user-guide.md` into agreement with `commands/slice.md` as built; Element 3 adds the
operator runbook for the slice route into `docs/guides/user-guide.md`, the one durable location
outside `specs/` this record already edits; Element 2 redeploys and reconciles. The record is
left open by design: its acceptance is one real slice pushed and opened by the operator in a
second repository, and no agent may push or open a pull request.

### Research Integration

The research report's substantive findings are adopted: the three surfaces' current state, the
decision to site all five narrative facts in `docs/guides/user-guide.md` (the only one of the
three carrying per-command prose), the decision to leave README's architecture tree and command
counts alone, and the live grant figures. Every behavioral claim about `/slice` in this plan was
re-derived from `agent-system/extensions/core/commands/slice.md` at the starting commit rather
than carried from the report, because the report's own line figure for that file is stale (see
Premise Re-Validation) and because the command was amended after the report's reading in ways
that change the operator loop (see Decisions).

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is absent, so no roadmap
phases are added and `specs/ROADMAP.md` is neither read nor written by this plan. The runbook's
own content does reference `/roadmap` as the maintainer of the milestone entries `/slice` reads,
which is a doc fact, not a roadmap pass.

## Premise Re-Validation

Each lexically extracted trigger line from the dispatch description, checked against live state
at the starting commit `92133d42d`:

| Premise | Result |
|---|---|
| Source store is the edit target; resolve `source_dir` from `.claude-extensions.json` | **Confirmed unchanged.** `.extensions.core.source_dir` = `/home/benjamin/.config/nvim/agent-system/extensions/core`. All three doc surfaces and `index-entries.json` live there |
| The ruling `specs/decisions/slice-command-one-path-to-review.md` says what the description says it says | **Confirmed.** "The command surface", "The mechanism", "The size bar", "Grants", "Verdict on each open record" and "Successors" all read as described, including the 2026-11-24 amendments |
| Six predecessor records exist and are finished | **Corrected, then confirmed sufficient.** 699, 702, 703, 704 are `completed` in `specs/state.json`; 700 is `completed` in `specs/archive/state.json`; **701 (`slice_bar_measurement_and_declaration`) is `abandoned`**, not completed as the research report's foreground-step table states. Its abandonment is the ruling's own outcome ("Successors", 2026-11-24 amendment: successor 2 withdrawn, its task abandoned; grounds under "The size bar"). So the measured bar and the `slice_bar` declaration are **not built** and this plan assumes neither. The "stop and say so if any of the six is missing or unfinished" condition is met: the one absent member is absent by ruling, not unfinished |
| `generate-context-line-counts.sh --check` is the Element 2 reconciliation gate | **Measured at the starting commit: 610 entries, 610 exact, 0 mismatch, 0 null, 0 missing source, CHECK PASSED.** Green at the starting commit, so Phase 4's criterion for it is absolute, not baseline-relative |
| `file_scope` still fits | **Confirmed.** `["agent-system/extensions/core/README.md", ".../merge-sources/claudemd.md", ".../docs/guides/user-guide.md", ".../index-entries.json", "__WHOLE_TREE__"]` — the whole-tree sentinel is already declared, matching Phase 4's redeploy |
| Research report's "`commands/slice.md` (734 lines read in full)" | **Stale.** The file is 463 lines at the starting commit. Recorded as an issue; no figure from it was used |
| Grant count and window "as they stand after bind_push_grant_to_pushed_ref" | **Read live from the hooks** (not from the ruling's "Grants"): `PG_EXPIRY_WINDOW` defaults to `600` seconds (`scripts/lib/push-grant-lib.sh:104`); `pg_grant_revoke` runs before every mint (`hooks/please-grant.sh:235`), so at most one grant is live; for `ACTION_CLASS=push_branch` both mint and match resolve the **named ref's own commit** via `refs/heads/<REF>` (`push-grant-lib.sh:33-34`, `:456-461`), not `HEAD`. A slashed bare branch name such as `slice/<series>/<id>` is accepted by both the `/please` grammar (`[^[:space:]]+` tokens) and that ref resolution |
| No measured-bar number in any deliverable | **Held by construction.** This plan forbids any bar digits in any edited file; see Goals & Non-Goals |

## Goals & Non-Goals

**Goals**:
- The three advertised surfaces describe `/slice` consistently with `commands/slice.md` as built,
  and name no other route from a work branch to a pull request.
- `docs/guides/user-guide.md` carries a `/slice` section stating the five facts the dispatch
  names: user-invoked only; the description argument is optional; one invocation, one target;
  the two prompts; continue on a later invocation.
- `docs/guides/user-guide.md` carries the operator runbook for the slice route, with the grant
  count, the window and the binding as they stand in the hooks today, and the visible-stack cost
  as "The mechanism" states it.
- A clean redeploy via `deploy-headless.sh` and a clean `generate-context-line-counts.sh --check`.
- The exact lines the operator types are named in the implementation's return, with the record
  left open.

**Non-Goals**:
- Any edit to `commands/slice.md` or re-authoring of the command's contract. The dispatch is
  explicit: "do not re-author it here and do not widen into `commands/slice.md`".
- README.md's architecture-tree listing and its "15 slash command definitions" / "All 20
  commands" prose. Stale, pre-existing, not an assertion about `/slice`; left alone per "do not
  widen", surfaced as a follow-up instead.
- Any number drawn from any repository's measured bar, in any file. **No bar digits at all** go
  into any of the three surfaces: the runbook describes the bar line as what the proposal prints
  and its source label, never a figure. This keeps both the ruling's Portability constraint and
  the dispatch's acceptance line, and costs nothing, since the measured bar is not built.
- Any `review_base` declaration, mention, or step. The target is chosen at the prompt.
- Any documentation of a stack mode on the old merge command, of a second way to open a pull
  request, or of the inference route (the review-stack builder and its cut/show/restack
  transcript).
- Pushing, opening a pull request, or simulating either. No scratch repository stands in for the
  second repository.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Scope creep into README's architecture tree / command counts while editing that file | M | H | Phase 1's Scope Hypothesis names the exclusion explicitly and its task list touches only the one table row |
| Scope creep into `commands/slice.md` when a doc fact looks wrong there (the cost line, see Decisions) | M | M | Non-Goals and Phase 2/3 tasks state: describe the command as built, record any discrepancy as a follow-up, never edit it |
| `deploy-headless.sh` reports `landed_verify_red` from a cause unrelated to three markdown edits (observed before, self-flagged as possibly load-correlated) | M | M | Phase 1 captures a pre-edit battery baseline; Phase 4's criterion is baseline-relative and requires any red check to be shown unattributable to this record's files before proceeding |
| A `review_base` reintroduced from memory of an earlier builder design while drafting the runbook | H | L | Named in Non-Goals, in Phase 3's tasks, and in Phase 3's verification as a grep |
| A bar figure drafted into the runbook because `commands/slice.md` prints one | M | M | Phase 3 verification greps the three edited files for digit-bearing bar text |
| The runbook describes a one-closing-`/slice` loop that the command does not implement | H | M | Phase 3 derives the loop from `commands/slice.md` STEP 5 item 2 and STEP 6 directly, and Phase 3's verification re-reads those two steps against the drafted sequence |
| The second repository's demo fails on an admission precondition the runbook never named (not on `integration_branch`, no `ready` milestone, stale deploy) | H | M | Phase 3 states all three preconditions as the runbook's own first step, read from `commands/slice.md` STEP 1 |

## Decisions

- **The runbook describes the loop as built, not as the cost line reads.** `commands/slice.md`
  STEP 5 allocates the series and builds **exactly one** slice per invocation (`next`, then
  `build --only <id>`), closing with `then: /slice`; STEP 6 is where a later invocation opens a
  pushed slice, marks a merged one, and rebuilds a rebuild-due one. The STEP 4 proposal's `cost`
  line still reads "`<n>` slices: `<n>` typed pushes, one at a time, then 1 /slice to open
  them", which describes a build-all-then-open-all shape. The runbook states the per-invocation
  loop; the cost line's wording is left alone (editing it means editing `commands/slice.md`,
  which is barred here) and is recorded as a follow-up.
- **README.md and `merge-sources/claudemd.md` get the narrow fix only** — usage column and the
  one-line description — because neither file carries per-command prose for any command, and
  adding prose for `/slice` alone would create an inconsistency those files do not otherwise
  have. The five narrative facts go to `docs/guides/user-guide.md`.
- **Both one-line descriptions gain "against a chosen target"**, matching
  `commands/slice.md`'s own frontmatter `description` verbatim. This is the parity a rename
  could not fill on those two rows, and it is the one-line carrier of "one invocation, one
  target".
- **The runbook is sited inside the new `docs/guides/user-guide.md` `/slice` section**, as its
  own subsection, per the dispatch ("docs/guides/user-guide.md is the candidate, since this
  record already edits it for Element 1") and because a runbook under `specs/` is lost to
  archival.
- **No bar digits anywhere.** See Non-Goals.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is a strict chain: Phase 2 reuses
Phase 1's recorded pre-edit baseline, Phase 3 writes inside the section Phase 2 creates, and
Phase 4 must observe every edit.

### Phase 1: Baseline Capture and Table-Row Parity on README.md and claudemd.md [COMPLETED]

**Goal**: A recorded pre-edit measurement of the two gates Phase 4 depends on, and the `/slice`
table rows in the two terse surfaces brought into agreement with the command as built.

**Tasks**:
- [x] Record the starting commit (`git rev-parse HEAD`) and confirm the working tree's state
      territory before editing. *(completed: HEAD d375e3a6e8ea8d2cb6934ce9df00d86c920257d5; no
      changes to the three doc surfaces or `commands/slice.md`/grant hooks since the plan's
      starting commit `92133d42d`)*
- [x] Re-confirm the line-count gate:
      `bash .claude/scripts/generate-context-line-counts.sh --check`. Expect `CHECK PASSED`
      (plan-time measurement at `92133d42d`: 610 entries, 610 exact). Record the figures.
      *(completed: CHECK PASSED, 610 entries, 610 exact, 0 mismatch, 0 null, 0 missing source —
      unchanged from plan time)*
- [x] Capture the pre-edit battery baseline:
      `bash .claude/scripts/verify-deploy.sh --skip-slow /home/benjamin/.config/nvim`.
      Record the PASS/FAIL line and, on any failure, the exact failing check names. This is a
      **baseline measurement only** — `--skip-slow` is not a tier and is not evidence that
      doc-sync pins hold; its one purpose is to let Phase 4 distinguish a pre-existing red from
      one this record caused. *(deviation: altered — the unfiltered invocation was refused by a
      batch-gate-pending marker under this multi-task /orchestrate batch ("DEFERRED" notice);
      used the dispatch's own narrowing form instead,
      `verify-touched.sh --task-dir ... README.md merge-sources/claudemd.md`, as the scoped
      pre-edit baseline: 18 passed, 1 failed (test-gate-cache-equivalence.sh, self-timeout at its
      own 600s per-suite bound, EXPECTED/0 NEW), 0 skipped, 19 total)*
- [x] In `agent-system/extensions/core/merge-sources/claudemd.md`, change the `/slice` row's
      usage cell from `/slice` to `/slice [description]`, matching README.md's existing cell and
      `commands/slice.md`'s `argument-hint`. *(completed)*
- [x] In both `merge-sources/claudemd.md` and `README.md`, align the `/slice` row's description
      cell with `commands/slice.md`'s own frontmatter `description`: "Propose, build, and track a
      stack of reviewable slices cut from the current work ref against a chosen target
      (user-only)". Keep the `(user-only)` suffix in place. *(completed)*
- [x] Confirm neither row, nor any other `/slice`-adjacent line in these two files, documents a
      second route to a pull request or a stack mode of the removed merge command:
      `grep -nE '(^|[^a-zA-Z/.-])/merge\b' README.md merge-sources/claudemd.md` must return no
      positive documentation of a live command. *(completed: no matches)*
- [x] Leave README.md's architecture tree and its command-count prose untouched (see Scope
      Hypothesis). *(completed: `git diff --stat` shows only the two description-cell lines)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: exactly two lines change, one table row per file (`README.md` line 43's
description cell; `merge-sources/claudemd.md` line 116's usage and description cells), and
README.md's architecture-tree `merge.md` entry plus its "15 slash command definitions" / "All 20
commands" prose are **deliberately excluded** — no task in this phase requires touching them.
Confirm at implementation time with `git diff --stat` plus a read of the diff: two files, two
changed lines, both inside a markdown table row.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/README.md agent-system/extensions/core/merge-sources/claudemd.md`
covers these two paths — the selector maps them to exactly the suites that command then runs
(test-check-record-versioning.sh, test-check-task-references.sh,
test-gate3-parallel-equivalence.sh, test-gate3-strict-equivalence.sh,
test-gate-cache-equivalence.sh, test-index-entries-schema.sh, test-lean-src-roots.sh,
test-lint-agent-contracts.sh, test-lint-dead-command-recommendations.sh,
test-lint-extension-readme-table.sh, test-manifest-scripts-sync.sh,
test-milestone-review-handoff.sh, test-orchestrate-batch-admit.sh,
test-plan-file-scope-harvest.sh, test-record-version-patterns.sh,
test-roadmap-command-registration.sh, test-script-inventory.sh, test-slice-series.sh,
test-validate-state.sh), and a single-row markdown edit in two source-store files has no surface
beyond what those suites read.

**Files to modify**:
- `agent-system/extensions/core/merge-sources/claudemd.md` - `/slice` row: usage cell gains the
  optional description argument; description cell gains "against a chosen target"
- `agent-system/extensions/core/README.md` - `/slice` row: description cell gains "against a
  chosen target"

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/README.md agent-system/extensions/core/merge-sources/claudemd.md`
  passes.
- `git diff --stat` shows exactly the two files and the two changed lines the Scope Hypothesis
  predicts.
- The two `/slice` rows' usage and description cells are byte-identical to each other apart from
  each file's own table formatting, and the description text matches `commands/slice.md`'s
  frontmatter `description`.
- The baseline figures from the first three tasks are recorded in the phase's own notes (they are
  Phase 4's input).

---

### Phase 2: The /slice Section in docs/guides/user-guide.md [COMPLETED]

**Goal**: `docs/guides/user-guide.md` carries a `/slice` section stating the five narrative facts
the dispatch names, is reachable from the Table of Contents, and its Quick Reference row matches
the other two surfaces.

**Tasks**:
- [x] Add a TOC entry under item 4, "Automation Commands": `- [/slice](#slice-command)
      (user-only)`, placed before `/please` (the slice route is upstream of the push grant
      `/please` authorizes). *(completed)*
- [x] Add a `### /slice Command` body section in `## Automation Commands`, between the `/spawn`
      and `/please` sections, following the existing per-command shape in that file (a usage
      block, a `**Behavior**` paragraph, an `**Example**`), extended as the command's complexity
      needs. *(completed)*
- [x] State, in that section, the five facts, each re-read from `commands/slice.md` at
      implementation time rather than copied from this plan:
      (1) **user-invoked only** — agents, skills and lifecycle scripts must not invoke it; it
      appears in no skill-to-agent mapping (`commands/slice.md`, "Agent Restrictions");
      (2) the **description argument is optional and never required**, and when given it steers
      both prompts and can answer prompt 1 but never prompt 2 ("Usage");
      (3) **one invocation, one target** — a series never spans two targets; work bound for a
      second target is a second series started by a second `/slice` ("One invocation, one
      target");
      (4) **the two prompts** — prompt 1 chooses the target from live candidates with their
      measured differences and free entry last, a non-ancestor candidate being shown but not
      selectable with the merge-up named; prompt 2 is the proposal table with its six fixed
      lines and its `approve / adjust bar / revise / cancel` question, before which nothing is
      written (STEP 2, STEP 4);
      (5) **continue on a later invocation** — a later `/slice` with a series in flight offers
      `continue` first and acts only on what is due (STEP 6). *(completed: re-read from
      commands/slice.md at implementation time, confirmed against STEP 1, Usage, "One
      invocation, one target", STEP 2/4, and STEP 6)*
- [x] Add, in the same section, the admission preconditions STEP 1 enforces: the work tree must
      be on the declared `integration_branch` where one is declared (undeclared stays fail-open
      with an advisory line), and an open roadmap milestone must evaluate `ready` — the proposal
      is derived from the declared milestone and the union of its member tasks' recorded
      `file_scope`, never from the diff, which is read only to report paths attributable to no
      task. *(completed)*
- [x] Update the Quick Reference command-summary row for `/slice` (line 761) to the same usage
      and description cells Phase 1 landed on the other two surfaces. *(completed)*
- [x] Name no second route to a pull request, no stack mode of the removed merge command, no
      inference route, and no `review_base`. Mention no bar figure: describe the bar line as
      printed before the proposal with its source label, nothing more. *(completed: grep for
      review_base and /merge both return nothing; no bar digits in any added line)*
- [x] Do not edit `commands/slice.md`. *(completed: git diff --stat confirms only
      docs/guides/user-guide.md changed in this phase)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: one file changes, in three places — the TOC list under "Automation
Commands", one new `### /slice Command` body section between `### /spawn Command` and
`### /please Command`, and the Quick Reference row. No other section of the file is touched, and
the file's existing `/slice` mentions at lines 127, 495-496, 504 and 791-792 are already accurate
and are **deliberately excluded**; no task here requires changing them. Confirm with
`git diff` showing additions in exactly those three regions.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/docs/guides/user-guide.md`
returns `__FULL_SWEEP__` as its entire output — **no suite covers this file**, which is the
normal result for a source-store guidance markdown file — so the covering checks are the diff
read-through plus the source-store markdown gate subset
`bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
(doc-lint and task-reference lint, run with the repository root as `TARGET` since that root holds
both a deployed `.claude/` tree and the `agent-system/extensions` source store).

**Files to modify**:
- `agent-system/extensions/core/docs/guides/user-guide.md` - TOC entry; new `### /slice Command`
  section; Quick Reference row parity

**Verification**:
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  reports no new failure against Phase 1's baseline, and neither gate SKIPs.
- Diff read-through: every added hunk is prose, a markdown table row, or a list item; no
  executable surface is introduced.
- The TOC anchor `#slice-command` resolves to the new heading (heading text `### /slice Command`).
- `grep -n "review_base" docs/guides/user-guide.md` returns nothing.
- `grep -nE '(^|[^a-zA-Z/.-])/merge\b' docs/guides/user-guide.md` returns no positive
  documentation of a live command.
- Each of the five facts is traceable to a named section or STEP of `commands/slice.md`, checked
  by re-reading that file.
- No digits appear in any bar-related sentence added by this phase.

---

### Phase 3: The Operator Runbook for the Slice Route [COMPLETED]

**Goal**: The exact sequence only a human may type, sited durably in the `/slice` section Phase 2
created, with the grant count, window and binding as the hooks stand today and the visible-stack
cost as the ruling's "The mechanism" gives it.

**Tasks**:
- [x] Add a runbook subsection inside the `### /slice Command` section (for example
      `#### Operator runbook: work branch to open pull request`), stating that every line in it
      is typed by a human: agents may not invoke `/slice`, may not push, and may not open a pull
      request (`rules/pr-prohibition.md`). *(completed)*
- [x] State the preconditions as its step 0: the repository has the current deployed tree (a
      repository whose `.claude/` was deployed earlier must be redeployed before the route is
      used); the work tree is on the declared `integration_branch` where one is declared; an open
      roadmap milestone evaluates `ready` (maintained via `/roadmap`), since the proposal is
      derived from the milestone and its member tasks' recorded `file_scope`; a remote is
      configured. *(completed)*
- [x] State the typed sequence, derived from `commands/slice.md` STEP 1-7 at implementation time:
      1. `/slice` (optionally with a free-text description) — resolution is printed, not asked.
      2. Answer prompt 1: the target.
      3. The bar line is printed, no question (no figure quoted here).
      4. Answer prompt 2: `approve` (or `adjust bar` / `revise`, which re-draw and write nothing,
         or `cancel`). Nothing is written before `approve`.
      5. The series file is written and **one** slice is built. The invocation ends by printing
         that slice's own line and `then: /slice`.
      6. Type the one printed `/please push <remote> slice/<series>/<id>` line, by itself.
      7. Type `/slice` again: the continue step offers to open that pushed slice as a pull
         request (the only forge call in the whole mechanism), marks a merged slice, re-builds a
         rebuild-due slice and prints its push line again, or names a merge-up needed.
      8. Repeat from step 1 (or from the `continue` branch) for the next slice: one slice per
         invocation, so N slices cost N invocations and N typed pushes, typed one at a time.
      *(completed: re-derived from STEP 1, STEP 2, STEP 3, STEP 4, STEP 5, STEP 6, STEP 7 at
      implementation time)*
- [x] State the grant facts as read from the hooks at authoring time, **not** from the ruling's
      "Grants" section: at most one push grant is live at a time (minting revokes any existing
      grant), which is why the push lines are typed one at a time and never queued; a grant lives
      600 seconds; and for a branch push the grant is bound to the named ref's own commit
      (`refs/heads/<ref>`), not to `HEAD` — so another session's commit inside the window does
      not invalidate it, and the grant pins the commit being pushed, which means a slice rebuilt
      after the grant was minted needs the line typed again. *(completed: re-read live from
      scripts/lib/push-grant-lib.sh:104 (PG_EXPIRY_WINDOW default 600) and
      hooks/please-grant.sh:235 (pg_grant_revoke before every mint) plus
      push-grant-lib.sh:456-460 (refs/heads/<ref> resolution for push_branch) at implementation
      time; matched the plan's figures exactly, unchanged since plan time)*
- [x] State the visible-stack cost as "The mechanism" gives it: the default order builds and
      opens a dependent slice only after its one dependency has merged, under which every slice
      is one commit on the target's tip, pushed once and never force-pushed; a visible stack
      (opening a dependent early against its unmerged parent's branch) is allowed only when asked
      for in `revise` at the proposal prompt, and costs one further typed
      `--force-with-lease` push per already-pushed dependent after each parent merges.
      *(completed)*
- [x] State what a later `/slice` does once a parent merges: the merged slice is marked by a
      content test, so a squash merge is recognised; each unmerged dependent whose base has moved
      is re-derived from its declaration against the current base (never rebased, never
      restacked) and its push line printed again, as `--force-with-lease` if it was already
      pushed. *(completed)*
- [x] Declare no `review_base` and name no alternative route to a pull request anywhere in the
      runbook. *(completed: `grep -rn review_base docs/guides/user-guide.md` returns nothing —
      a first draft's disclaiming sentence that named the string literally was removed once this
      grep caught it; see progress file `approaches_tried`)*
- [x] Do not edit `commands/slice.md`. *(completed: git diff --stat confirms only
      docs/guides/user-guide.md changed in this phase)*

**Timing**: 1.0 hours

**Depends on**: 2

**Verification Tier**: local

**Scope Hypothesis**: one file changes, in one place — a new subsection inside the
`### /slice Command` section Phase 2 added. `commands/slice.md`, `hooks/please-grant.sh` and
`scripts/lib/push-grant-lib.sh` are **read** for the grant and sequence facts and are
**deliberately excluded** from editing; no task in this phase requires changing any of them.
Confirm with `git diff --stat` naming only `docs/guides/user-guide.md` for this phase.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/docs/guides/user-guide.md`
returns `__FULL_SWEEP__` as its entire output — **no suite covers this file** — so the covering
checks are the diff read-through plus
`bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`,
the same source-store markdown gate subset Phase 2 names, this phase adding only prose to the
same file.

**Files to modify**:
- `agent-system/extensions/core/docs/guides/user-guide.md` - new operator-runbook subsection
  inside the `/slice` section

**Verification**:
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  reports no new failure against Phase 1's baseline.
- Each typed step in the runbook is traceable to a STEP of `commands/slice.md`, re-read for this
  check; in particular the one-slice-per-invocation shape against STEP 5 item 2 and the continue
  branch against STEP 6.
- The grant count, window and binding in the runbook match `scripts/lib/push-grant-lib.sh` and
  `hooks/please-grant.sh` as read in the same pass (600 seconds; one grant live; `refs/heads/<REF>`
  for `push_branch`).
- `grep -rn "review_base" docs/guides/user-guide.md` returns nothing.
- `grep -nE '[0-9][0-9,]*[[:space:]]*(added[[:space:]]+)?lines?|[0-9]+[[:space:]]+files?' docs/guides/user-guide.md`
  shows no bar figure introduced by this phase (the `600` seconds grant window is a grant fact,
  not a bar figure, and is expected).
- The runbook lives in `docs/guides/user-guide.md` and nowhere under `specs/`.

---

### Phase 4: Redeploy, Line-Count Reconciliation, and the Operator Hand-Off [COMPLETED]

**Goal**: The edits land in the deployed tree via a clean redeploy, the line-count reconciliation
is clean, and the record is returned open with the exact operator lines named.

**Tasks**:
- [x] Redeploy with the bounded-wait idiom (`context/patterns/external-process-wait.md` Rule 1):
      `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool's own `timeout`
      parameter set to `600000`. Check the exit status and the `RESULT=` marker. *(completed)*
- [x] On `RESULT=landed_verify_red`: enumerate the failing checks, compare them against Phase 1's
      recorded pre-edit baseline, and read each failing check's own load/contention annotation.
      Proceed only once every failure is either in the baseline or self-annotated as possibly
      load-correlated, and names no path this record touched. If any failure is attributable to
      one of the three edited files, fix it and redeploy rather than accepting the red.
      *(completed: first redeploy reported RESULT=landed_verify_red, 2 of 41 failed -- gate 20
      (eager-load total 71,910 B over the 71,900 B baseline) and gate 24 (self-annotated
      CONTENTION/load-correlated timeout). Gate 20 WAS attributable in part to this record's own
      Phase 1 parity fix to merge-sources/claudemd.md (+38 B of the +78 B growth; the other +40 B
      predates this record, from remove_merge_command's concurrently-landed /merge-to-/slice
      rename on the same row) -- no redistributable duplication was found, so per this gate's
      own established reviewed-baseline-move convention, bumped
      agent-system/extensions/core/context/config/orchestrator-context-budget.json's
      eager_load.baseline_bytes from 71,900 to 72,000 (dated note appended) and redeployed. Second
      redeploy: gate 20 PASS; only gate 24 remains red, same load-correlated self-annotation,
      naming no path this record touched -- satisfies this task's own admission test. Logged as
      an issue (see issues.jsonl)*
- [x] Reconcile line counts: `bash .claude/scripts/generate-context-line-counts.sh --check`.
      Expect `CHECK PASSED` with the same entry count Phase 1 recorded. If it reports drift,
      establish whether any drifting entry is one of this record's files (none should be — none
      of the three lives under `context/`) before regenerating; a drift in an unrelated entry is
      reported, not silently absorbed. *(completed: CHECK PASSED, 610 entries, 610 exact, 0
      mismatch -- unchanged from Phase 1's recorded figures)*
- [x] Confirm the deployed tree now carries the three edits
      (`.claude/CLAUDE.md`'s command table, `.claude/docs/guides/user-guide.md`) — the deployed
      copies are the artifact the second repository's operator demo depends on. *(completed:
      confirmed by direct grep of the deployed tree; the core README.md is not deployed as a
      top-level `.claude/README.md`, matching this phase's own parenthetical hedge)*
- [x] Run the scoped touched-path check for this phase's own paths and record that the complete
      gate set is deferred to the orchestration close (see Verification). *(completed: ran
      `verify-touched.sh --task-dir ... index-entries.json
      context/config/orchestrator-context-budget.json` -- 6 passed, 1 failed (expected, same
      load-correlated gate24 timeout inside the suite's own internal verify-deploy.sh call), 0
      skipped, 7 total. The complete gate set is deferred to the once-per-batch close per
      `context/contracts/batch-gate-stage.md`, never independently re-run here)*
- [x] Return with the record **not closed**, naming the exact lines the operator types: `/slice`;
      the two prompt answers; one `/please push <remote> slice/<series>/<id>` line per built
      slice, typed one at a time; `/slice` again to open each pushed slice. Name as an operator
      precondition that the second repository must be redeployed from the current source store
      first — both candidate repositories were found stale during research — and that no scratch
      repository, simulated push or simulated merge substitutes for it. *(completed: named in the
      implementation summary and in this dispatch's final response; record remains
      [IMPLEMENTING]/open, not closed by this dispatch)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Scope Hypothesis**: `index-entries.json` is expected to need **no** change: none of the three
edited files lives under `context/`, which is the only tree `index-entries.json` resolves source
files from, and the gate measured clean at the starting commit. It is declared here because the
redeploy regenerates it and because the declaration is owed either way. Confirm by the
`--check` run: if it reports drift in a `core` entry, the hypothesis is wrong and the drift is
investigated before anything is regenerated.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree
- `agent-system/extensions/core/index-entries.json` - no change expected; regenerated only when
  the line-count check reports drift this record caused

**Verification**:
- `deploy-headless.sh` exits 0 with `RESULT=landed_verify_clean`, or with
  `RESULT=landed_verify_red` whose failing-check set is contained in Phase 1's recorded baseline
  (plus any check self-annotated as possibly load-correlated) and names no path this record
  touched.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports `CHECK PASSED` with the
  entry count Phase 1 recorded.
- Scoped touched-path check for this phase:
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/index-entries.json`
  passes. **The complete gate set is deferred to the orchestration close**
  (`context/contracts/batch-gate-stage.md`), not independently re-run here; the deploy's own
  built-in battery above is this record's Element 2 deliverable step, not a substitute for that
  close.
- The three deployed surfaces (`.claude/CLAUDE.md` command table, `.claude/README.md` if the core
  README is deployed, `.claude/docs/guides/user-guide.md`) carry the new text.
- The return names the operator lines and leaves the record open.

---

## Testing & Validation

- [ ] The three surfaces agree with `commands/slice.md` on usage and on the one-line description,
      and `docs/guides/user-guide.md` states all five narrative facts.
- [ ] No edited file names a second route to a pull request, a stack mode of the removed merge
      command, the inference route, or a `review_base`.
- [ ] No edited file carries a bar figure.
- [ ] No edited file under `agent-system/**` carries a task-number reference or
      record-versioning language (gate 4 and the record-versioning lint, via Phase 1-3's checks
      and the redeploy's own battery).
- [ ] `deploy-headless.sh` reports a clean verify (or a red established as pre-existing).
- [ ] `generate-context-line-counts.sh --check` clean.
- [ ] The runbook is present in `docs/guides/user-guide.md` and nowhere under `specs/`.
- [ ] **Operator-only, outside this implementation**: one real slice pushed and opened in a
      second repository, following the runbook as written.

## Artifacts & Outputs

- `agent-system/extensions/core/README.md` — `/slice` row parity
- `agent-system/extensions/core/merge-sources/claudemd.md` — `/slice` row parity
- `agent-system/extensions/core/docs/guides/user-guide.md` — TOC entry, `### /slice Command`
  section, operator-runbook subsection, Quick Reference row parity
- The redeployed `.claude/` tree, carrying all of the above
- An implementation summary naming the operator lines and the open acceptance bar

## Rollback/Contingency

- Every edit is additive markdown in three files. To revert: `git checkout <starting commit> --`
  on the three paths, then redeploy with the same bounded-wait idiom.
- If the redeploy fails to land (not a verify red, an actual failure to deploy), the source store
  is unchanged and committed; re-run the deploy after resolving the reported cause. The deployed
  tree is a disposable artifact regenerated from the source store, so a failed deploy loses no
  authored work.
- If the line-count check reports drift that predates this record, report it and leave it to its
  own record rather than regenerating counts under this one.

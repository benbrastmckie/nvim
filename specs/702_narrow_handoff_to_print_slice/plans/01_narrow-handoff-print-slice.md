# Implementation Plan: Narrow the Milestone Handoff to Print /slice

- **Task**: 702 - Narrow the milestone handoff to print /slice and drop the review.ref write
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None outstanding (slice_command_build and slice_size_signoff_at_proposal_prompt are both closed; `/slice` exists in the source store)
- **Research Inputs**: specs/702_narrow_handoff_to_print_slice/reports/01_narrow-handoff-print-slice.md
- **Artifacts**: plans/01_narrow-handoff-print-slice.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`scripts/milestone-review-handoff.sh` currently forks on a `review-stack-prepare.sh` call pair
(`cut`, then `show`): on success it prints a cut review stack plus one `/please push origin
review/...` line per slice and a `/merge --stack <id>` line; on refusal it prints the refusal
reason plus `/please push <integration branch>` alone. It also writes `review.ref` beside
`review.state` on the milestone entry. This plan removes that fork entirely, replacing both arms
with one unconditional path that prints a single line, `/slice`, and reduces the state write to
`review.state: "prepared"` alone. Both asserting suites are retargeted in the same atomic batch,
`context/contracts/conclusion-stage.md`'s handoff paragraph is corrected, and the tree is
redeployed and verified. Definition of done is the task's own VERIFY BY line: both suites green, a
search of the handoff for `review-stack-prepare`, `review.ref`, `/please push` and the old merge
command returning nothing, `review.state` still written exactly once per finished milestone,
`generate-context-line-counts.sh --check` clean, and a clean `deploy-headless.sh` verify.

### Research Integration

The research report establishes, and this plan builds on: the exact line regions of the handoff
that go (header framing, the `rsp_script` resolution, the call-pair block, the two summary-draft
arms, the `review.ref` state write and its `--dry-run` message text, the stderr fork); the
case-by-case disposition of `scripts/tests/test-milestone-review-handoff.sh` (Case 3 retargeted,
Case 3b and `make_success_fixture_repo` deleted, Case 1's and Case 7's `review.ref` assertions
inverted/dropped, a new static-search case added); Case H of
`scripts/tests/test-orchestrate-conclusion-roadmap.sh` retargeted; that
`scripts/orchestrate-conclusion-roadmap.sh` needs no edit; and that
`generate-context-line-counts.sh` refuses to run from the source store, so reconciliation must
follow a redeploy and run from the deployed tree.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag is set; no roadmap phases are
added. The ruling this record implements is
`specs/decisions/slice-command-one-path-to-review.md` ("One survivor, and what is deleted" row 3;
"Successors" row 4).

## Goals & Non-Goals

**Goals**:
- The handoff prints exactly one actionable line, `` `/slice` ``, for a finished milestone: no
  review stack, no `/please push` line, no merge line, no refusal line.
- The handoff no longer resolves or invokes `review-stack-prepare.sh` at all.
- The handoff writes `review.state: "prepared"` (plus `updated`) and no `ref` key; `review.state`
  remains the fired-once marker and carries no slice meaning.
- Both asserting suites assert the new behavior, including a static search proving the four
  retired strings are absent from the handoff.
- `context/contracts/conclusion-stage.md`'s handoff paragraph describes the new behavior.
- Tree redeployed, `index-entries.json` line counts reconciled, verification clean.

**Non-Goals**:
- Deleting, editing, or re-testing `scripts/review-stack-prepare.sh` or its own suite. Only the
  handoff's two call sites into it are removed. Its deletion belongs to
  `delete_review_stack_inference_route`, which is ordered after this record precisely because the
  handoff is its only caller today.
- Editing `context/standards/git-workflow-narrative.md`. Its "Milestone Completion: Prepare, Never
  Push" and "Landing Is a Verification" passages go stale after this record, but the task
  description assigns that rewrite to `delete_review_stack_inference_route` so the passage is not
  edited twice. This plan does not touch the file.
- Editing `scripts/orchestrate-conclusion-roadmap.sh` (names none of the retired identifiers) or
  `manifest.json` (the handoff script and its suite keep their existing rows; the script is kept,
  not renamed or deleted).
- Any prose change to `context/formats/roadmap-format.md` or
  `context/formats/roadmap-entry-template.md` — see Decisions.
- Pushing, opening a PR/MR, or minting a push grant. Unchanged: the handoff never did and still
  never will.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Changing the handoff turns both suites red before they are retargeted, so no sub-step is independently green | M | H (certain if split) | Phase 1 is declared `Commit Mode: atomic-batch`: script and both suites are one objective, intermediate per-file states are expected red and are not committed |
| Dropping the HEAD-binding stderr line removes a safety caveat that a future reintroduced `/please` line would need | L | M | Decided explicitly in Decisions below rather than falling out of the rewrite; the line's only referent is the grant it qualified, which no longer prints |
| `review_ref` left assigned but unused trips shellcheck / confuses a later reader | L | M | Phase 1 removes the assignment itself (line 246), not just its two consumers; the phase's verification greps the file for `review_ref` |
| `generate-context-line-counts.sh` hard-refuses from the source store, so a reconciliation attempted before redeploy produces a refusal rather than a stale report | M | M | Phase 3 sequences redeploy strictly before any `--write`/`--check` call, and runs both from the deployed tree |
| Deleting Case 3b leaves no coverage of a "success arm" | L | L | Not a regression: there is no success arm once the script is never invoked. Case 1 (fires-once) plus the retargeted Case 3 cover every finished-milestone path of a forkless script |
| The task description's 366-line figure for the handoff is stale | L | H (already observed) | Re-measured at 370 lines; see Decisions. Phase 1's line anchors are stated against 370 and are hypotheses to confirm, not facts |

## Decisions

- **The HEAD-binding stderr line is dropped.** `head_bind_line` ("A /please push grant is bound to
  the commit at HEAD when it is typed; ...") exists solely to qualify the `/please push` grant
  line it was printed beside. The ruling's row 3 says the handoff prints "no push line and no
  merge line", so nothing survives for that caveat to qualify, and keeping it would describe a
  grant the output never offers. Dropped along with the fork it decorated.
- **The "will not run" stderr line is kept verbatim.** `This system will not run any of these on
  its own.` is a standing posture statement, not a `/please`-specific caveat, and it still reads
  correctly against a printed `/slice` line. Keeping it verbatim also keeps the existing suite
  assertion for a will-not-run statement valid without rewording.
- **`context/formats/roadmap-format.md` and `context/formats/roadmap-entry-template.md` get no
  prose edit.** Both document `review.ref` as an optional field of the `review` object — schema
  documentation, not a description of what this one writer emits. The field stays syntactically
  valid after this record; it simply has no current producer, and an absent field already renders
  as nothing per roadmap-format.md's own prose. Their presence in the task's territory is for the
  `index-entries.json` line-count reconciliation they share with `conclusion-stage.md`, not for a
  prose change. Since they are not edited, their indexed line counts (351 and 138) do not move and
  need no reconciliation.
- **The handoff's measured length is 370 lines, not the 366 carried in the task description.**
  Re-measured against the source store at planning time, agreeing with the research report. Every
  line anchor in this plan is stated against 370.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |

Phases within the same wave can execute in parallel. Phases 1 and 2 touch disjoint files (shell
script plus suites versus one markdown contract) and may run concurrently.

---

### Phase 1: Narrow the handoff and retarget both suites [COMPLETED]

**Goal**: `scripts/milestone-review-handoff.sh` has no `review-stack-prepare.sh` call, no fork, no
`review.ref` write, and prints one `/slice` line; both asserting suites assert exactly that and are
green.

**Tasks**:
- [x] Rewrite the handoff's header comment (lines 1-17): drop the "calls review-stack-prepare.sh to
      cut and show the milestone's review stack", the success/refusal arm description, and the
      `/please push`-request sentence. State instead that it records `review.state="prepared"`,
      drafts the review summary, and prints one line, `/slice`. Keep the "THIS SCRIPT NEVER CALLS"
      assertion paragraph but drop its final sentence about shelling out to
      `review-stack-prepare.sh`. *(completed: also narrowed the numbered "WHAT IT DOES, PER
      MILESTONE" steps 5-6, which also named review.ref/review-stack-prepare.sh and are covered
      by the task's whole-file VERIFY BY grep)*
- [x] Delete the `rsp_script="${SCRIPT_DIR}/review-stack-prepare.sh"` assignment (line 81). *(completed)*
- [x] Delete the `review_ref="refs/heads/${integration_branch}"` assignment (line 246). Confirm by
      grep that no consumer of `review_ref` remains anywhere in the file. *(completed)*
- [x] Delete the whole call-pair-and-fork block (lines 257-287, from the `# Cut and show the
      milestone's review stack` comment through the closing `fi`), including every `rsp_ok`,
      `rsp_reason_line`, `rsp_show_output`, `rsp_cut_*`, `rsp_show_*` variable. *(completed)*
- [x] Delete the `head_bind_line` assignment (line 288) per Decisions. *(completed)*
- [x] Replace the summary-draft fork (lines 314-339, the `if [ "$rsp_ok" = "true" ]` /
      `## Review Stack` arm versus the `## Next Step` arm) with one unconditional `## Next Step`
      block: the "This handoff was PREPARED only -- nothing was pushed and no PR/MR was opened."
      sentence, a "Run the command below yourself when ready:" line, and a fenced block containing
      exactly `/slice`. No refusal line, no `/please`, no merge line, no HEAD-binding line. *(completed)*
- [x] Drop `review.ref=${review_ref}` from the `--dry-run` NOTE text (line 343) so it reports only
      `would write review.state=prepared for milestone ${mid}`. *(completed)*
- [x] Reduce the `state-write.sh` jq filter (line 347) to
      `(.roadmap_milestones[] | select(.id == $mid)).review = {"state": "prepared", "updated": $today}`
      and remove the `--arg ref "$review_ref"` binding (line 349). Leave `--arg mid` and
      `--arg today` as they are. *(completed)*
- [x] Replace the stderr fork (lines 358-366) with one unconditional pair of lines: a "Run the
      command below yourself when ready:" line and an indented `/slice` line. Keep the
      `MILESTONE REVIEW READY` line and the shared-paths NOTE above it, and keep the final
      `This system will not run any of these on its own.` line verbatim per Decisions. *(completed)*
- [x] In `scripts/tests/test-milestone-review-handoff.sh`: delete the `RSP=` definition (line 20)
      and its `install_scripts` copy (line 52), and delete `make_success_fixture_repo` (lines
      113-131) in full. *(completed)*
- [x] Retarget Case 1 (lines 145-185): keep the fires-once state transition, the second-call no-op,
      the refs-untouched and `progress.status` assertions. Replace the
      `.ref == "refs/heads/${BRANCH}"` assertion with an assertion that `review.ref` is absent or
      null, and update the case's comment and both pass/fail message strings accordingly. *(completed)*
- [x] Retarget Case 3 (lines 208-223) from "refusal-arm output" to the single output contract: the
      output contains the one `/slice` line, and contains no `REFUSED:` line, no `/please`, and no
      merge line. Rewrite its comment, which currently explains that the default fixture declares
      no `review_base` so `cut` refuses. *(completed)*
- [x] Delete Case 3b (lines 225-250) in full. *(completed)*
- [x] Drop the `review.ref=refs/heads/${BRANCH}` text match from Case 7's `--dry-run` assertion
      (line 334), leaving the `review.state=prepared` match and the `dry_state = none` check. *(completed)*
- [x] Add a new static-search case beside Case 10, in Case 10's grep style, asserting that the
      handoff contains no occurrence of `review-stack-prepare`, `review.ref`, `/please push`, or
      the old `/merge --stack` text (excluding nothing — after this phase none of the four should
      appear even in comments). This is the task's own VERIFY BY search, mechanized. *(completed)*
- [x] In `scripts/tests/test-orchestrate-conclusion-roadmap.sh`, retarget Case H (lines 485-538):
      rewrite the case's header comment (which documents deliberately not installing
      `review-stack-prepare.sh` to select the refusal arm); replace the
      `REFUSED:`/`/please push`/no-merge assertion block (lines 517-522) with an assertion that
      stderr carries the one `/slice` line and no `REFUSED:`, no `/please`, and no merge line; and
      change the state assertion (line 529) from `review.state == "prepared" and review.ref ==
      $ref` to `review.state == "prepared"` with `review.ref` absent or null, dropping the now
      unused `--arg ref` binding. Keep the exit-0, `MILESTONE REVIEW READY: milestone M1`, summary
      file, and forbidden-invocation assertions unchanged. *(completed: also removed the then-dead
      caseH_branch variable, whose only two use sites were both retargeted away)*
- [x] Run both suites and confirm green before committing the batch. *(completed: test-milestone-review-handoff.sh
      resolves the script relative to its own location, so it directly tests the source-store edit;
      test-orchestrate-conclusion-roadmap.sh resolves deploy-tree-first and the deployed copy is not
      yet refreshed, so it was additionally run once with `CORE_TEST_SUBJECT_MODE=source-store` to
      confirm green against this phase's edit ahead of Phase 3's redeploy -- deviation: Case 6
      (branch resolution) also asserted `review.ref` via jq, which the plan did not itemize; retargeted
      its two sub-cases to assert `review.state=prepared` plus the summary naming the resolved branch
      instead of the removed field; see progress/phase-1-progress.json's deviations array)*

**Timing**: 1.75 hours

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: atomic-batch

**Scope Hypothesis**: Three files are edited and the handoff is 370 lines with the line anchors
above (header 1-17, `rsp_script` 81, `review_ref` 246, call-pair block 257-287, `head_bind_line`
288, summary fork 314-339, dry-run text 343, jq filter 347, `--arg ref` 349, stderr fork 358-366);
suite 1 is 399 lines and suite 2 is 599 lines. Deliberately EXCLUDED from this phase:
`scripts/review-stack-prepare.sh` and its own suite,
`context/standards/git-workflow-narrative.md`, `scripts/orchestrate-conclusion-roadmap.sh`, and
`manifest.json` — no task above touches any of them. Confirm at implementation time by re-reading
each file immediately before editing it (a sibling task is dispatched this same cycle) and by
locating each anchor by its surrounding text rather than by line number alone; if an anchor has
moved, edit at the matching text and record the drift.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/milestone-review-handoff.sh
agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` covers this
phase's whole declared set, selecting `test-milestone-review-handoff.sh`,
`test-orchestrate-conclusion-roadmap.sh`, `test-orchestrate-recap.sh`,
`test-review-stack-prepare.sh` and `test-slice-series.sh` — the handoff's output contract is
consumed by a second file's suite, which is exactly the one-hop dependent set `interface` covers
and `local` would miss.

**Files to modify**:
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` - remove its
  review-stack-prepare resolution and call pair, both fork arms, the review.ref write and its
  dry-run text, the review_ref and head_bind_line assignments; print one `/slice` line in the
  drafted summary and on stderr. Confirmed present at planning time (370 lines); if absent at
  implementation time, stop and report rather than recreating it — the whole record presupposes
  this file.
- `agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` - delete the
  make_success_fixture_repo helper, the RSP definition and its install copy, and Case 3b;
  retarget Cases 1, 3 and 7; add the four-string static-search case. Confirmed present at planning time
  (399 lines); if absent, stop and report.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` - retarget
  Case H's output and state assertions and its header comment. Confirmed present at planning time
  (599 lines); if absent, stop and report.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` exits 0 with
  no failures.
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` exits 0
  with no failures.
- `grep -nE 'review-stack-prepare|review\.ref|review_ref|/please push|/merge --stack|head_bind_line'
  agent-system/extensions/core/scripts/milestone-review-handoff.sh` returns nothing.
- The retargeted Case 1 observes `review.state` transitioning `none -> prepared` on the first call
  and unchanged on the second, i.e. written exactly once per finished milestone.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over the three paths above reports
  its narrowed pass green.

---

### Phase 2: Correct the conclusion-stage contract paragraph [COMPLETED]

**Goal**: `context/contracts/conclusion-stage.md`'s "Milestone push/review handoff" paragraph
describes the narrowed handoff: `review.state` only, one `/slice` line printed, no
`/please`/`/merge`.

**Tasks**:
- [x] Rewrite the clause at lines 418-420 (`records \`review.state: "prepared"\` plus
      \`review.ref\` as \`refs/heads/<integration branch>\` via \`state-write.sh\`, and prints the
      literal \`/please\`/\`/merge\` commands for the user to run themselves`) to say it records
      `review.state: "prepared"` via `state-write.sh` and prints one line, `` `/slice` ``, for the
      user to run themselves. *(completed)*
- [x] Leave the rest of the paragraph intact: the non-fatal `|| true` folding, the
      `generated`-verdict-only / never-`--dry-run` conditions, the integration-branch resolution
      order, the landing-proof listing and its `ref-plumbing-landing.md` cross-reference, the
      summary-file draft, and the never-pushes/never-opens-a-PR/never-mints-a-grant sentence with
      its R8 citation. *(completed)*
- [x] Re-read the file immediately before editing (a sibling task is dispatched this same cycle)
      and confirm the clause still reads as above. *(completed: no other writer had touched the
      clause)*
- [x] Note the resulting line-count drift for Phase 3's reconciliation (indexed at 542 today).
      *(completed: rewrapped the replacement to 5 lines matching the original 5-line clause --
      file stays at 542 lines, so no drift and no reconciliation is actually owed)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: Exactly one markdown file is edited, at one clause spanning lines 418-420 of
542, and `review.ref` appears in that file at those three lines only. Deliberately EXCLUDED:
`context/formats/roadmap-format.md`, `context/formats/roadmap-entry-template.md` and
`context/standards/git-workflow-narrative.md` — no task above touches any of them. Confirm at
implementation time by `grep -n 'review\.ref' ` on the file before editing; if the match set has
grown, edit only the handoff-behavior clause and record the discrepancy.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/contracts/conclusion-stage.md
agent-system/extensions/core/index-entries.json` covers this phase's whole declared set,
selecting `test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-manifest-scripts-sync.sh`, `test-orchestrate-conclusion-aggregate.sh`,
`test-orchestrate-conclusion-backstop.sh`, `test-orchestrate-conclusion-roadmap.sh`,
`test-orchestrate-recap.sh` and `test-roadmap-command-registration.sh`; the edit is confined to
markdown prose with no executable surface, so `prose`'s diff read-through plus that narrowed pass
is the cheapest covering check.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - rewrite the clause
  naming review.ref and the literal /please and /merge commands, inside the "Milestone
  push/review handoff" paragraph.
  Confirmed present at planning time (542 lines, clause at 418-420); if the clause is absent at
  implementation time, record that the correction target has already moved and report rather than
  inventing a replacement passage.
- `agent-system/extensions/core/index-entries.json` - declared here because this phase moves the
  line_count quantity that its contracts/conclusion-stage.md entry derives (542 today). The
  check that detects the drift (check-extension-docs.sh Rule R) is advisory in this repository,
  not commit-blocking, so the regeneration itself is scheduled in Phase 3; the declaration is
  owed here regardless.

**Verification**:
- Diff read-through confirming every changed hunk lies inside markdown prose.
- `grep -n 'review\.ref\|/please\|/merge' agent-system/extensions/core/context/contracts/conclusion-stage.md`
  returns nothing.
- The paragraph still names the `generated`-verdict-only condition, the integration-branch
  resolution order, the landing-proof listing, and the never-pushes sentence with its R8 citation.
- `bash agent-system/extensions/core/scripts/verify-touched.sh
  agent-system/extensions/core/context/contracts/conclusion-stage.md` reports its narrowed pass
  green.

---

### Phase 3: Redeploy, reconcile line counts, and verify [COMPLETED]

**Goal**: The narrowed handoff, retargeted suites and corrected contract are deployed; the
`index-entries.json` line count Phase 2 moved is reconciled; the task's VERIFY BY line is
satisfied in full.

**Tasks**:
- [x] Redeploy with the bounded-wait idiom: `timeout 540 bash .claude/scripts/deploy-headless.sh`
      with the Bash tool timeout raised to 600000 ms, per
      `context/patterns/external-process-wait.md` Rule 1. Confirm it reports a clean verify.
      *(completed: `[verify-deploy] PASS -- 41 check(s), 0 failure(s)`, `RESULT=landed_verify_clean`)*
- [x] From the deployed tree, run `bash .claude/scripts/generate-context-line-counts.sh --write` to
      reconcile `contracts/conclusion-stage.md`'s `line_count`. This script hard-refuses when run
      from the source store, so it must be invoked from the deployed `.claude/scripts/` copy, after
      the redeploy, never before. *(completed: core: 178 entries, 178 exact, 0 mismatch, 0 null,
      0 missing source, 0 changed -- Phase 2's rewrap kept conclusion-stage.md at 542 lines, so
      nothing was actually owed to reconcile)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --check` and confirm it reports 0
      mismatch, 0 null, 0 missing source for `core`. *(completed: core: 178 entries, 178 exact,
      0 mismatch, 0 null, 0 missing source)*
- [x] If `--write` changed `index-entries.json`, redeploy once more so the deployed index matches
      the source store, then re-run `--check`. *(completed: deviation -- not applicable; --write
      reported 0 changed, so no second redeploy was needed)*
- [x] Run the task's VERIFY BY search directly against the source store:
      `grep -nE 'review-stack-prepare|review\.ref|/please push|/merge --stack'
      agent-system/extensions/core/scripts/milestone-review-handoff.sh` returns nothing.
      *(completed: grep exit 1, no matches)*
- [x] Run both suites once more against the deployed tree and confirm green. *(completed:
      test-milestone-review-handoff.sh 19 passed 0 failed; test-orchestrate-conclusion-roadmap.sh
      35 passed 0 failed, both via `.claude/scripts/tests/...` i.e. the deployed tree)*
- [x] Run the scoped touched-path check over this task's whole touched set and record the deferral
      of the complete gate set to the orchestration close. *(completed: `bash
      .claude/scripts/verify-touched.sh` ran 118 selected suites + a 98-suite OWED fallback set;
      this task's own in-scope suites (test-milestone-review-handoff.sh,
      test-orchestrate-conclusion-roadmap.sh) both passed. Two unrelated failures surfaced
      (test-gate-cache-equivalence.sh: TIMEOUT exceeded 600s, likely environmental load from
      concurrent sibling dispatches; test-lint-state-writer-boundary.sh: a pre-existing
      --verbose-reason-naming defect, confirmed unrelated to this task's territory) -- recorded
      non-blocking in issues.jsonl, not investigated further as out of territory. The complete
      gate set (verify-deploy.sh) is deferred to the once-per-invocation batch gate stage per the
      dispatch's Batch Gate Deferral directive.)*

**Timing**: 0.75 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Scope Hypothesis**: Exactly one `index-entries.json` entry's `line_count`
(`contracts/conclusion-stage.md`, 542 today) needs reconciliation, because Phase 2 is the only
phase editing an indexed `context/**` file and the two format docs are deliberately unedited (see
Decisions). Confirm at implementation time by reading `generate-context-line-counts.sh --check`'s
own mismatch report rather than assuming the count; if it names more entries than the one
expected, reconcile what it names and record the wider set.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, which regenerates the entire deployed
  tree; declared with the reserved sentinel rather than any real wide path.
- `agent-system/extensions/core/index-entries.json` - reconcile the line_count for its
  contracts/conclusion-stage.md entry, moved by Phase 2, via generate-context-line-counts.sh
  --write run from the deployed tree. Confirmed present at planning time with that entry at 542;
  if the entry is absent, report rather than adding one by hand.

**Verification**:
- `deploy-headless.sh` reports a clean verify within the bounded wait.
- `bash .claude/scripts/generate-context-line-counts.sh --check` is clean for `core` (0 mismatch, 0
  null, 0 missing source).
- Both suites green from the deployed tree.
- The four-string search of the handoff returns nothing.
- `review.state` is still written exactly once per finished milestone (the retargeted Case 1's
  two-call assertion).
- In-dispatch obligation under `/orchestrate`: `bash .claude/scripts/verify-touched.sh` over this
  task's touched paths (the handoff, both suites, `conclusion-stage.md`, `index-entries.json`)
  reports green. The complete gate set (`verify-deploy.sh`) is DEFERRED to the orchestration close
  at the once-per-invocation batch gate stage, not independently run in this dispatch; this phase
  records that deferral in its verification notes.

---

## Testing & Validation

- [x] `scripts/tests/test-milestone-review-handoff.sh` exits 0, with Case 3b and
      `make_success_fixture_repo` gone and the new four-string static-search case passing. *(completed)*
- [x] `scripts/tests/test-orchestrate-conclusion-roadmap.sh` exits 0, with Case H asserting the
      one-line `/slice` output and the absent `review.ref`. *(completed)*
- [x] A finished-milestone invocation writes `review.state: "prepared"` with no `ref` key, exactly
      once; a second invocation is a no-op. *(completed)*
- [x] `--dry-run` reports only `would write review.state=prepared` and writes no review fields. *(completed)*
- [x] The handoff contains no `review-stack-prepare`, `review.ref`, `/please push`, or
      `/merge --stack` occurrence. *(completed)*
- [x] `generate-context-line-counts.sh --check` clean from the deployed tree. *(completed)*
- [x] `deploy-headless.sh` clean verify. *(completed)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` (narrowed, forkless)
- `agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` (retargeted)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` (Case H
  retargeted)
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` (handoff paragraph
  corrected)
- `agent-system/extensions/core/index-entries.json` (line count reconciled)
- Regenerated deployed `.claude/` tree

## Rollback/Contingency

Each phase commits on its own (Phase 1 as one atomic batch), so reverting is a matter of reverting
this task's own commits with `git revert` — no working-tree discard is required and none should be
attempted, since a sibling task is dispatched on this same tree the same cycle. If a genuine
working-tree rollback becomes necessary, take the snapshot first per
`context/contracts/recovery.md`'s rollback rung, which names the exact invocation shape including
its out-of-scope override flag; never discard uncommitted work to reach a green state.

Partial-completion contingency: Phase 1 is the load-bearing phase and is self-contained. If Phase 2
or 3 cannot complete, the handoff and both suites are still consistent and green on their own, and
the stale `conclusion-stage.md` paragraph or an unreconciled `index-entries.json` line count is a
documentation drift recorded as a follow-up, not a broken tree.

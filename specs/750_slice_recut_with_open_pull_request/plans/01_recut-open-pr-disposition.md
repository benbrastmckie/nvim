# Implementation Plan: Task #750

- **Task**: 750 - Slice recut with open pull request
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: territory-serialization edge onto the sibling record sharing
  `commands/slice.md` and `scripts/tests/test-slice-series.sh` (serialized batch candidate, not a
  logical prerequisite)
- **Research Inputs**: specs/750_slice_recut_with_open_pull_request/reports/01_slice-recut-open-pr-disposition.md
- **Artifacts**: plans/01_recut-open-pr-disposition.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`/slice` today cannot re-cut a series at all once any slice is `pushed`/`open`: STEP 5's Decision
D8 refusal directs the operator to `abandon`, and `abandon` unconditionally refuses (exit 33) on
any recorded `request_url` or resolvable remote ref — two refusals neither of which knows about
the other, so the operator reaches a dead end with no escape named. This plan adopts the research
report's disposition: a `pushed`/`open`/`merged` slice's declared `paths` become immutable, the
dead end is named in the refusal itself, and `abandon` gains read-only forge reconciliation so it
catches up once the operator has closed the request by hand. Every forge action stays the
operator's — nothing here closes, reopens, or pushes to a request.

### Research Integration

The report established that the "already-merged prefix stays excluded" half of DONE WHEN is
**already satisfied** by two shipped mechanisms (a merged slice's content is at `target`'s tip, so
no later `target..work_ref` diff re-surfaces it; the milestone drafter skips every
`progress.status == "closed"` entry) — it needs a regression test, not new code.

### Premise Re-Validation (dispatch obligation)

Every `## Description` claim was re-checked against live source and **all hold unchanged**: the
`state` enum (`slice-series.sh:115`), the squash-aware merged test (`:930-934`),
`ss_resolve_unmerged_base` (`:727`), the `continue <series_id>: <n> of <m> merged` label
(`slice.md:234`), the exact `Stale plan: ...` string (`slice.md:517`), and
`.extensions.git.source_dir` = `agent-system/extensions/git`. The report's one
`CARRIED-UNVERIFIED` figure, the in-use decision-letter set, re-ran as exactly
`{D2, D3, D4, D5, D7, D8}`.

## Decisions

- **D9 (new)**: a slice's declared `paths` become immutable the moment it first reaches
  `pushed`; its content at those paths and its base may still change (own-path-drift and
  base-moved rebuilds already handle both), and a re-cut may freely redivide anything still
  `proposed`. Grounds: extends the accepted "re-derive, never rebase" precedent one notch instead
  of inventing a new risk class. `D9` is the next free letter above the measured max (`D8`);
  `D1`/`D6` are pre-existing gaps, deliberately not reused.
- **Reconciliation: option (a), read-only forge query, fail-closed**, consulted only in the
  branch where `abandon` would otherwise refuse. Grounds: `slice.md` already grants
  `Bash(gh:*)`/`Bash(glab:*)` and STEP 2 already makes an equivalent read-only query.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Locking `paths` makes a wrong claim fixable only by closing the PR by hand | M | M | Deliberate named cost of D9; the alternative force-pushes content no reviewer saw |
| A forge query in `abandon` adds a network/outage path | M | M | Queried only in the would-refuse branch; fail closed to today's refusal otherwise |
| Sibling record collides on `slice.md` / the test file | M | M | Serialize within one `/orchestrate` batch per the dispatch's territory note |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |
| 4 | 5 | 4 |

Phases within the same wave can execute in parallel.

### Phase 1: Name the dead end in STEP 5's refusal [COMPLETED]

**Goal**: an operator hitting D8's refusal learns in that one message which slices block the
re-cut and that `abandon` will also refuse while they stay open.

**Tasks**:
- [x] Rewrite STEP 5 item 1's refusal directive to name each blocking slice's `id`, `state`, and
      `request_url`, and to state up front that `abandon` refuses while any request is open.
      *(completed)*
- [x] State the escape in the same message: close the request on the forge by hand, then re-run
      `abandon` (which Phase 3 makes able to notice). *(completed)*
- [x] Keep the step a pure read-then-stop — it still writes nothing and deletes nothing.
      *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md`
covers this prose-only edit; selector suites: `test-batch-admission-lib.sh`,
`test-orchestrate-build-dispatch.sh`, `test-slice-series.sh`.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - STEP 5 item 1 refusal text

**Verification**:
- The rewritten paragraph names `id`, `state`, `request_url`, and the `abandon` consequence; the
  step still contains no write or delete directive.

---

### Phase 2: Lock a pushed/open/merged slice's declared paths [COMPLETED]

**Goal**: a candidate that redeclares or drops a `pushed`/`open`/`merged` slice is refused by
name before anything is written or built.

**Tasks**:
- [x] Add `ss_check_locked_slice_paths` **beside** `ss_check_assignment_and_globs`, not inside
      it. It derives `specs/.orchestration/slices/<series_id>.json` from the candidate's own
      `series_id`; an absent durable document is a clean no-op pass. *(completed)*
- [x] For each durable slice whose `state` is `pushed`/`open`/`merged`, refuse via the existing
      `ss_refuse` convention when the candidate declares no slice with that `id` (the "ceases to
      exist" case) or a `paths` array unequal to the durable one (the "path set changes" case).
      One new exit code, one reason name. *(completed: exit 29, reason locked_slice_paths;
      refined during Phase 4 testing — see that phase's own record — to exempt dropping a
      `merged` slice's id from the "ceases to exist" refusal: the original as-written behavior
      would have required every merged slice to stay declared forever, contradicting the
      research's own merged-prefix-exclusion grounding and breaking ordinary continuation. The
      "path set changes" refusal is unaffected and still applies to all three states.)*
- [x] Call it from `ss_cmd_check` and `ss_cmd_build` immediately after
      `ss_check_assignment_and_globs`. No special case is needed when the candidate *is* the
      durable document — it compares equal to itself by construction. *(completed)*
- [x] Extend the header `EXIT CODES` block with the new code and record D9 in the header notes.
      *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: `29` is expected to be the only free code in the structural band (`20`-`28`
and `30`-`35` in use) and `D9` the next free letter above `D8`. Confirm at HEAD with
`grep -n "ss_refuse [0-9]\+" scripts/slice-series.sh` and
`grep -on "D[0-9][0-9]*" commands/slice.md scripts/slice-series.sh | cut -d: -f3 | sort -u -V`.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-series.sh`
covers this additive single-module edit; selector suites: `test-slice-greenness.sh`,
`test-slice-series.sh`, `test-suite-selection-dual-copy.sh`.

**Files to modify**:
- `agent-system/extensions/git/scripts/slice-series.sh` - new structural check, its two call
  sites, exit-code registry, D9 header note

**Verification**:
- `check` and `build` both refuse a candidate altering an `open` slice's `paths`, and both refuse
  one dropping that slice's `id`, with the new reason name and code.
- `check` on a candidate whose `series_id` has no durable document still passes unchanged.

---

### Phase 3: abandon's read-only forge reconciliation, and the doc subsection [COMPLETED]

**Goal**: `abandon` stops refusing a request the operator already closed, without ever
performing a forge write, and the disposition is documented beside the base-move precedent.

**Tasks**:
- [x] Inside pass 1's `request_url` refusal branch only, query live state read-only
      (`gh pr view <url> --json state`, or `glab mr view <url>` for a GitLab URL) and clear that
      slice's refusal on an unambiguous `CLOSED`/`MERGED` result alone. *(completed:
      ss_forge_request_reconciled)*
- [x] Fail closed on everything else — tool absent, auth failure, non-zero exit, empty or
      unparseable output, any other state — keeping today's exit-33 refusal verbatim. Add no
      forge write; leave pass 2's delete loop untouched. *(completed)*
- [x] Leave the remote-ref-only refusal (no `request_url`, nothing to query) refusing, with the
      message naming `git fetch --prune <remote>` as the operator's own read-only remedy.
      *(completed)*
- [x] Add a subsection to `slice.md`'s "re-derive, never rebase" section stating the D9
      `paths`-immutability rule beside the existing base-move precedent, plus the reconciliation
      behavior; point Phase 1's refusal at this now-real escape. *(completed)*
- [x] *(deviation: altered — necessary scope addition, not in the original task list)* Updated
      the two pre-existing static NEVER-CALLS assertions in `test-slice-series.sh`, and the
      script's own header claim, to permit the two new read-only `gh pr view`/`glab mr view`
      calls while still catching every forge-write verb — the existing assertions would otherwise
      regress the moment this phase's `gh`/`glab` calls landed.

**Timing**: 1.5 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-series.sh agent-system/extensions/git/commands/slice.md`
covers both edited paths (change confined to `abandon`'s refusal branch plus command prose);
selector suites: `test-batch-admission-lib.sh`, `test-orchestrate-build-dispatch.sh`,
`test-slice-greenness.sh`, `test-slice-series.sh`, `test-suite-selection-dual-copy.sh`.

**Files to modify**:
- `agent-system/extensions/git/scripts/slice-series.sh` - `ss_cmd_abandon` pass-1 refusal branch
- `agent-system/extensions/git/commands/slice.md` - "re-derive, never rebase" subsection; STEP 5
  cross-reference

**Verification**:
- `abandon` with a `request_url` and no forge tool on `PATH` still refuses with exit 33, and
  `grep` confirms no `gh pr close`/`gh pr edit`/`glab mr close`/`git push` invocation anywhere in
  the script.
- The new subsection names the `paths`-immutability rule for `pushed`/`open`/`merged` slices and
  sits inside the existing "re-derive, never rebase" section.

---

### Phase 4: Suite coverage [COMPLETED]

**Goal**: every behavior above, plus the already-shipped merged-prefix exclusion, is pinned by a
test that fails visibly if it regresses.

**Tasks**:
- [x] Using the file's existing `assert_refusal`/`status_field`/`run_ss_stdin` conventions: a
      candidate redeclaring an `open` slice's `paths` is refused by Phase 2's check; one dropping
      that slice's `id` is refused the same way. *(completed; also added an identical-candidate
      pass case and a no-durable-document no-op pass case)*
- [x] Pin `build`'s existing (intentionally unchanged) rebuild of an `open` slice when `status`
      reports `rebuild_due=yes`, so the shipped base-move precedent cannot narrow silently.
      *(completed — required adding a target-into-work merge step the original base-move status
      fixture didn't need, since this test also calls build, which checks ancestry)*
- [x] Add the recut-shaped merged-prefix regression: a second `check` pass against a freshly
      drafted document for the same `(target, work_ref)` pair after a slice is marked `merged`,
      asserting that slice's paths are absent from `diff_total`. *(completed — this test is what
      surfaced the Phase 2 correctness fix recorded below)*
- [x] Add Phase 3's fail-closed case (`request_url` present, no forge tool reachable, exit 33),
      plus static `grep`-against-`$CMD` assertions that Phase 1's refusal names the blocking
      slice and the `abandon` consequence and that Phase 3's subsection exists. *(completed)*
- [x] *(deviation: altered — mid-phase correctness fix, not a new task item)* The merged-prefix
      regression test above revealed that Phase 2's `ss_check_locked_slice_paths`, as originally
      written, refused dropping a `merged` slice's id — which would have required every merged
      slice to stay declared forever and broken ordinary series continuation, contradicting the
      research report's own GROUNDING claim. Fixed in place (see Phase 2's own checklist item 2
      annotation above) and re-verified against all of Phase 2's original scenarios plus the new
      one; recorded via `issue-record.sh` under class "research finding invalidated".

**Timing**: 1.25 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/git/scripts/tests/test-slice-series.sh`
covers this suite-only edit; selector suites: `test-slice-greenness.sh`,
`test-slice-series.sh`, `test-suite-selection-dual-copy.sh`.

**Files to modify**:
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - the new cases above

**Verification**:
- `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` exits 0 with `0 failed`
  and a strictly higher `Results: N passed` count than at this phase's start.
- Each new case fails when its subject behavior is reverted by hand (spot-check at least the
  `paths`-lock and merged-prefix cases).

---

### Phase 5: Redeploy and close [COMPLETED]

**Goal**: the deployed tree matches the source store and the verification obligation is
discharged at the right scope.

**Tasks**:
- [x] Redeploy under the bounded-wait idiom: `timeout 540 bash .claude/scripts/deploy-headless.sh`
      with the Bash tool `timeout` parameter raised to 600000 (the dispatch already reports `core`
      stale, so this is owed regardless of this task's edits). *(completed: deploy landed,
      RESULT=landed_verify_red — see next item)*
- [x] Run the scoped touched-path check over the declared path set and record its verdict, then
      defer the complete gate set explicitly to the orchestration close. *(completed: `verify-touched.sh`
      over the three source-store paths selected 5 suites, all green, post-redeploy. The
      redeploy's own internal fast-gate run found 1 of 43 checks failed — a context-budget
      ceiling on `skills/skill-orchestrate/SKILL.md`, a file this task never touched — recorded
      via `issue-record.sh` and deferred by name to the once-per-batch orchestration close, per
      this dispatch's Batch Gate Deferral directive.)*

**Timing**: 0.5 hours

**Depends on**: 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration claim for `deploy-headless.sh`

**Verification**:
- `deploy-headless.sh` completes within the bounded wait and the deploy-freshness warning clears.
- The scoped touched-path check over the three source-store paths is green, with the complete
  gate set deferred by name to the orchestration close.

## Testing & Validation

- [ ] `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` exits 0 with
      `0 failed`, from both the source store and the deployed tree.
- [ ] A candidate altering an `open` slice's `paths` is refused; one dropping that slice's `id`
      is refused; a candidate with no durable counterpart still passes.
- [ ] `abandon` fails closed (exit 33) whenever forge state cannot be read unambiguously.
- [ ] `grep` confirms neither changed file gained a forge-write or `git push` invocation.

## Artifacts & Outputs

- Updated `commands/slice.md`, `scripts/slice-series.sh`, and `scripts/tests/test-slice-series.sh`
  in the git extension's source store; a regenerated `.claude/` deploy tree; one close summary.

## Rollback/Contingency

All three files are tracked: any phase reverts with a targeted `git checkout <ref> -- <path>`
against this task's starting commit plus a redeploy, and the phases are additive and
independently revertible. If Phase 3's forge read proves unacceptable, revert it alone and fall
back to the report's option (b), an operator-asserted local override.

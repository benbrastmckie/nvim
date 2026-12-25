# Implementation Plan: Task #919

- **Task**: 919 - Reset stale milestone review when work is added
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None
- **Research Inputs**: None (light tier; `route_verdict.verdict = light_plan`)
- **Artifacts**: plans/01_reset-stale-milestone-review.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Two carried-over values in `roadmap_milestones` go stale and nothing clears them. A milestone
that gains work after its slice merged keeps `review.state = "merged"`, so
`roadmap-integration.sh` omits it and `milestone-review-handoff.sh` refuses it. Separately, a
batch keeps members that have reached a terminal status. Both repairs land in the ONE locked
transform in `scripts/state-write.sh`, as a before/after milestone comparison applied to the
staged result before the atomic replace -- the same technique and the same posture the
`--allocate-into` recording assertion and the audit-evidence gate already use there. The two
supporting surfaces (the validator's stale-combination warning, and the two authoring documents)
follow.

### Research Integration

No research round ran. The description is a specification, not a research question: it names the
defect, the cause, the edit sites and the acceptance bar. Every claim it makes about code was
re-derived directly against the source store during planning; two re-derivations disagreed with
it and are recorded under Decisions below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no alignment is asserted. The work is itself roadmap-store machinery; any
roadmap entry for it belongs to `/roadmap`, which owns those entries.

## Goals & Non-Goals

**Goals**:
- A milestone whose `review.state` was `merged` and which is then reopened (`progress.status`
  leaving `closed`) or which gains a member loses the carried-over `review`, at the write layer,
  for every sanctioned writer, with one printed line naming the milestone.
- The same before/after comparison removes terminal members from `batches[].task_ids` without
  destroying the done-count, completion derivation, or review-handoff task list that read
  `task_ids` today as full membership.
- `validate-state.sh` warns on a store already carrying the stale combination
  (`progress.status == "active"` with `review.state == "merged"`).
- `roadmap-agent.md` and `roadmap-format.md` record that the write layer performs the reset, so
  the agent neither does it by hand nor restores the old value.

**Non-Goals**:
- Omitting a merged, UNCHANGED milestone from the roadmap. That is correct and stays.
- Making `slice-series.sh`'s own close trigger a reset. A close removes nothing and adds no
  member, so the comparison below cannot fire on it; no special-casing is needed or added.
- Goal-level `review` (`primary_goals[].review`). It is a once-only marker and is out of scope.
- Review states other than `merged`.
- Deleting a batch's authored identity, its `description`, its `rationale`, or its `flags`, and
  reordering surviving members.
- Changing `orchestrate-suggest-next-batch.sh`'s rendering of a batch left empty by pruning. See
  the deliberate exclusion under Decisions.
- Redeploying the `.claude/**` tree. See Decisions.

## Decisions

**D1 -- the description's `lint-roadmap-batch-proposals.sh` bullet names the wrong file, and the
right one is a concurrent sibling's territory.** `scripts/lint/lint-roadmap-batch-proposals.sh`
carries no terminal-member finding; its own header disclaims one ("NOT A FINDING HERE: a terminal
or unresolvable batch member. validate-state.sh Check 13 owns member integrity"), and its emitted
findings are (a), (c), (f), (g), (h), (i) only. The finding the description quotes --
"roadmap authoring should drop them" -- is `scripts/orchestrate-suggest-next-batch.sh:685`. That
file is in concurrent sibling task 924's declared `file_scope` for this same `/orchestrate`
cycle, on this same working tree. This plan therefore makes no edit to either file and claims
neither. Two consequences are stated plainly rather than quietly absorbed:

1. The DONE WHEN clause "the lint reports zero terminal-member findings on a freshly written
   store" is vacuously satisfied today -- the lint has no such finding to report. No lint change
   is owed and none is planned.
2. The DONE WHEN clause "a batch emptied entirely by pruning is visibly accounted for rather
   than silently skipped" CANNOT be discharged here. `suggest_from_roadmap_batches()` skips an
   empty `task_ids` row with `[ -z "$task_ids_csv" ] && continue` before `batches_total` is even
   incremented, so visible accounting requires an edit inside 924's territory. Phase 4 records
   this as a follow-up for `/roadmap` or a successor record instead of taking the file.

**D2 -- the prune as literally described destroys three live derivations, so pruned members are
moved to a sibling ledger rather than discarded.** Three consumers read
`batches[].task_ids` today as a batch's FULL membership, not as its runnable set:

- `scripts/roadmap-integration.sh` derives `t` (`$members | length`) and `t_done`, and from them
  `derived_complete` (`t > 0 and t_done == t`). Discarding completed members shrinks `t`, and a
  milestone whose every member completed would end with `members == []`, making
  `derived_complete` false and `$closed_empty` the only remaining route to `complete` -- so a
  milestone that just finished would stop rendering as "completed, ready to slice".
- `scripts/milestone-review-handoff.sh` builds `t_ids` from the same union and uses it both to
  resolve the integration branch and to write the handoff's task list. Emptied `task_ids` leaves
  it with no tasks, no resolvable branch, and a warning instead of a prepared handoff.
- `scripts/validate-state.sh` Check 13 clause (a) deliberately does NOT warn on a completed
  member of an open milestone, stating the reason inline: "it stays in its batch so the
  milestone's derived progress counts it."

The live store agrees: `roadmap_milestones` entry M12's fourth batch carries the rationale
"All members terminal; retained so the milestone's done-count means something." Retention is an
authored convention, not an oversight.

**Resolution (the stated assumption this plan is built under)**: the prune moves each terminal
member out of `task_ids` and into a sibling per-batch array, `done_ids`, on the same batch
object. `task_ids` becomes the batch's RUNNABLE membership (what dispatch and readiness read);
`task_ids + done_ids` remains its full authored membership (what the done-count, the completion
derivation, and the review handoff read). Nothing is deleted, nothing is reordered, and the
batch's `description`/`rationale`/`flags` are untouched -- so every "DOES NOT CHANGE" clause
holds literally. This is a schema addition; Phase 4 records it in `roadmap-format.md`'s field
table and in `roadmap-agent.md`.

**D3 -- no redeploy phase, and the deployed-vs-source drift gate is deferred by name.** Every
edit here is a source-store edit under `agent-system/extensions/core`. This dispatch's own
context reports the deployed tree ALREADY stale for `core` before any of this work began, and a
concurrent sibling is editing the same source store this cycle -- a redeploy would sweep that
sibling's in-flight edits into the deployed tree. No phase runs `deploy-headless.sh`, no phase
declares `__WHOLE_TREE__`, and the drift gate is deferred by name to the orchestration close
(Phase 4's verification).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The `done_ids` addition misses a fourth reader of `task_ids`-as-full-membership | H | M | Phase 2's Scope Hypothesis makes enumerating every reader a confirmation step before editing, not an assumption |
| The before/after comparison fires on a `slice-series.sh` close (forbidden) | H | L | The comparison's own predicate requires a reopen or a member ADD; a close satisfies neither. Phase 1 asserts this directly as a test |
| The comparison adds measurable cost to every locked transform, including writes touching no milestone | M | M | Early-out when neither side carries `roadmap_milestones`; Phase 4 records before/after timings of a write touching no milestone, per DONE WHEN |
| Sibling 924 edits a shared file mid-phase | M | M | Re-read every file immediately before editing; stage only this task's own hunks; never a directory or glob add |
| A reopened-and-emptied milestone renders in a way no test covers | M | M | Phase 2 covers partly-terminal, wholly-terminal, and no-terminal-member batches as separate cases, per DONE WHEN |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. Every boundary here is a real ordering
edge: Phases 1 and 2 build the SAME new comparison block in `state-write.sh` (2 extends what 1
introduces), Phase 3's Check 13 clause (a) adjustment is only correct once Phase 2's `done_ids`
schema exists, and Phase 4 documents a schema both must already carry.

### Phase 1: Reset a carried-over merged review at the write layer [COMPLETED]

**Goal**: Inside `state-write.sh`'s existing locked transform, compare each milestone before and
after the caller's filter; where its review was `merged` before and it has been reopened or has
gained a member, drop the carried-over `review` and print one line naming the milestone.

**Tasks**:
- [x] Capture a PRE-transform milestone snapshot inside the mutex, beside the existing
      `AUDIT_PRE_NUMBERS` capture: per milestone id, `review.state`, `progress.status`, and the
      sorted union of `batches[].task_ids`. Gate it exactly as `AUDIT_PRE_NUMBERS` is gated
      (`IS_DEFAULT_TARGET == true` and `INIT_MODE == false`), and early-out to a cheap empty
      value when the pre-transform store carries no `roadmap_milestones`. *(completed: also
      captures a PRE-transform `active_projects` status map and each milestone's `done_ids`
      union, additive fields Phase 2's prune predicate and disclosure line need from the same
      single read)*
- [x] After the `jq empty` validation and before the atomic replace, compute the same projection
      over `$STAGE_FILE` and derive the reset set: a milestone whose pre-state `review.state` was
      exactly `merged` AND which either (i) had `progress.status == "closed"` before and does not
      now, or (ii) has at least one member id in its post union that is absent from its pre
      union.
- [x] Apply the reset by deleting the whole `review` key from each such milestone in the staged
      result, via a private `mktemp`-then-`mv`, matching `alloc_regenerate_cache`'s
      never-half-written discipline. Leave every other milestone and the rest of the store
      byte-identical.
- [x] Print one line per reset milestone to stderr, naming the milestone id and which trigger
      fired (reopened / gained member).
- [x] Add the new behaviour to `scripts/state-write.sh`'s usage header, in the same register as
      the `--allocate-into` and audit-evidence-gate entries already there.
- [x] Tests in `scripts/tests/test-state-write-roadmap-regen.sh`: a reopen of a merged milestone
      resets; a member add to a merged milestone resets; a member add whose added task is ALREADY
      completed still resets (the EVIDENCE case); an unchanged merged milestone is untouched; a
      `slice-series.sh`-shaped close (status to `closed`, `review` set to `merged`, no member
      change) leaves `review` intact; a milestone whose review state is `prepared`/`in_review`/
      `approved` is untouched; a write touching no milestone at all leaves the store
      byte-identical outside the caller's own change. *(completed: 20/20 passing, including a
      case 10b covering the pre-existing-settled-data boundary Phase 2's prune predicate
      introduced)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash scripts/tests/run-all.sh --only <set>` over the 37 suites
`suite_selection_select` resolves for `agent-system/extensions/core/scripts/state-write.sh`
covers every consumer of the locked transform; the edit touches no deployed tree, no consumer
repository, and no cross-extension interface.

**Scope Hypothesis**: the sanctioned writers the description enumerates (member adds in
`commands/task.md`, `meta-builder-agent.md`, `skill-fix-it`, `skill-spawn`; reopens by
`roadmap-agent` or a direct call) all pass through `state-write.sh`, so one shared point at the
transform covers them. The implementer confirms this at HEAD by grepping for any writer that
mutates `roadmap_milestones` without going through `state-write.sh` -- `scripts/lint/
lint-state-writer-boundary.sh` already exists to answer exactly that question -- and reports the
result rather than assuming it.

**Files to modify**:
- `agent-system/extensions/core/scripts/state-write.sh` - pre-transform milestone snapshot,
  post-transform comparison, the reset application, its printed line, and the usage-header entry
- `agent-system/extensions/core/scripts/tests/test-state-write-roadmap-regen.sh` - the seven
  cases above

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-state-write-roadmap-regen.sh` passes,
  including every new case.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <set>` green over the
  resolved 37-suite set, measured at HEAD rather than assumed from this plan.
- A hand check against a scratch fixture: reopening a merged milestone leaves no `review` key,
  and `roadmap-integration.sh --regenerate` then renders that milestone.

---

### Phase 2: Prune terminal batch members into a per-batch done ledger [NOT STARTED]

**Goal**: Extend the SAME before/after comparison so a transform that takes a member to a
terminal status moves that member from `batches[].task_ids` into a sibling `done_ids` array on
the same batch, and teach the three derivations that read `task_ids` as full membership to read
`task_ids + done_ids` instead.

**Tasks**:
- [x] Enumerate, at HEAD, every reader of `roadmap_milestones[].batches[].task_ids` and classify
      each as reading it for RUNNABLE membership or for FULL membership. Record the enumeration
      in the implementation summary; it is the evidence for this phase's Scope Hypothesis.
      *(completed: enumeration found FOUR MORE full-membership readers beyond the three the plan
      named -- `lib/milestone-maturity-lib.sh` (4 call sites: `milestone_maturity_evaluate`'s
      vacuity guard, `milestone_maturity_member_file_scope`, `milestone_maturity_member_report`,
      and `milestone_maturity_evaluate_goal`'s b/b_done), `orchestrate-conclusion-roadmap.sh`'s
      `TASK_TO_MILESTONE_JSON`, and `agent-system/extensions/git/scripts/slice-series.sh`'s
      PR-body member-titles and milestone-close candidate predicate. All seven are fixed, per the
      Scope Hypothesis's own instruction to add a found fourth reader to this phase's file list
      rather than defer it; file_scope was widened via `update-task-status.sh preflight
      --file-scope-add` before editing outside the originally declared scope.)*
- [x] Extend the post-transform comparison to compute, per batch, the members whose post-state
      status is `completed`, `abandoned` or `expanded`, and move each from `task_ids` into
      `done_ids` on that same batch object. Preserve the order of surviving `task_ids` members
      exactly; never touch `description`, `rationale`, or `flags`; never remove the batch.
      *(completed: additionally gated on a genuine transition -- a member already both terminal
      AND already a declared member before this write is left untouched, so an unrelated write
      never disturbs data an earlier write already settled; see test-state-write-roadmap-regen.sh
      case 10b/11.)*
- [x] Print one line per affected milestone naming the milestone and the moved members, using the
      same reporting convention Phase 1's reset line establishes.
- [x] `roadmap-integration.sh`: make `$members` the union of each batch's `task_ids` and
      `done_ids`, so `t`, `t_done`, `derived_complete` and the rendered "done of total" line keep
      their present meanings. The batch's own runnable/ready derivation keeps reading `task_ids`
      only.
- [x] `milestone-review-handoff.sh`: make `DERIVE_JQ`'s per-batch `ids` the same union, so
      `t_ids`, the `open` split, `b_done` and the integration-branch resolution keep their
      present meanings. *(completed: GOAL_DERIVE_JQ's own identical per-batch shape updated too)*
- [x] Tests: a partly-terminal batch (surviving members keep their order, terminal ones land in
      `done_ids`); a wholly-terminal batch (`task_ids` empty, `done_ids` complete, batch object
      and label intact); a batch with no terminal members (byte-identical); a milestone whose
      every member went terminal still renders "completed, ready to slice" with the correct done
      count; `milestone-review-handoff.sh` still resolves a branch and lists every task for such
      a milestone. *(completed: plus new coverage in test-milestone-maturity-lib.sh (+4 cases),
      test-orchestrate-conclusion-roadmap.sh (+1 case), and test-slice-series.sh (+2 cases) for
      the four additional full-membership readers found in enumeration)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash scripts/tests/run-all.sh --only <set>` over the union
`suite_selection_select` resolves for the four edited scripts (37 + 7 + 4 suites before
de-duplication, against 224 total) covers the write layer and both derivation consumers; nothing
outside the roadmap store's own readers is touched.

**Scope Hypothesis**: `roadmap-integration.sh`, `milestone-review-handoff.sh` and
`validate-state.sh` Check 13 are the only three readers that treat `task_ids` as FULL
membership; every other reader (`orchestrate-suggest-next-batch.sh`,
`lint-roadmap-batch-proposals.sh`, `orchestrate-batch-admit.sh`) reads it for runnable
membership and needs no change. The first task above confirms this by enumeration at HEAD before
any edit; a fourth full-membership reader found there is added to this phase's file list rather
than deferred.

**Files to modify**:
- `agent-system/extensions/core/scripts/state-write.sh` - the prune arm of the comparison and its
  printed line
- `agent-system/extensions/core/scripts/roadmap-integration.sh` - `$members` reads the
  `task_ids + done_ids` union
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` - `DERIVE_JQ`'s per-batch
  `ids` reads the same union
- `agent-system/extensions/core/scripts/tests/test-state-write-roadmap-regen.sh` - the three
  batch-shape cases
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` - done-count and
  completion derivation survive the prune
- `agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh` - handoff still
  resolves a branch and lists every task for a fully-pruned milestone

**Verification**:
- The three named test scripts pass, including every new case.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <set>` green over the
  resolved union, measured at HEAD.
- `jq` check on a scratch fixture: after a transform taking a member terminal, no batch's
  `task_ids` contains a terminal member, and the union with `done_ids` equals the pre-transform
  `task_ids`.

---

### Phase 3: Warn on the stale combination already in a store [NOT STARTED]

**Goal**: `validate-state.sh` reports a store that already carries `progress.status == "active"`
together with `review.state == "merged"`, and Check 13 clause (a) is aligned with the `done_ids`
schema Phase 2 introduced.

**Tasks**:
- [x] Add a WARN to Check 13 for a milestone whose `progress.status` is `active` while its
      `review.state` is `merged`, naming the milestone id and the remedy (the write layer now
      resets it; a store predating that needs one write to clear it). Inherit Check 13's existing
      WARN-only posture and its PROMOTION CRITERION; do not promote it.
- [x] Align clause (a): a member in `done_ids` is a recorded completion, not a batch member
      awaiting dispatch -- state the distinction in the clause's inline documentation so a future
      reader does not re-derive Phase 2's reasoning, and confirm the clause's abandoned/expanded
      and closed-milestone arms behave correctly against a batch carrying `done_ids`. *(completed:
      also fixed a live false-positive the done_ids split exposed -- clause (a)'s own
      "empty or missing task_ids array" finding now requires done_ids ALSO empty, since a wholly-
      pruned batch is done, not empty)*
- [x] Add the `done_ids` field itself to Check 13's shape validation: present-and-an-array when
      present, every member a resolvable project number, and no id appearing in both `task_ids`
      and `done_ids` on the same batch.
- [x] Tests in `scripts/tests/test-validate-state.sh`: the stale combination WARNs; an `active`
      milestone with no `review` does not; a `closed` milestone with `review.state == "merged"`
      does not; a batch carrying a well-formed `done_ids` produces no finding; an id present in
      both `task_ids` and `done_ids` WARNs. *(completed: 8 new cases, 147/147 passing; base-mode
      exit code against the live specs/state.json confirmed byte-identical output before/after)*

**Timing**: 45 minutes

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash scripts/tests/run-all.sh --only <set>` over the 12 suites
`suite_selection_select` resolves for `agent-system/extensions/core/scripts/validate-state.sh`
covers every caller of the validator, and the edit adds warnings only -- no exit-code-affecting
behaviour changes in base mode.

**Scope Hypothesis**: `test-validate-state.sh` is this check's only suite, and the new WARN
changes no base-mode exit code. The implementer confirms the second half by running the validator
against the live `specs/state.json` at HEAD and checking that its exit code is unchanged, before
and after.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-state.sh` - the new stale-combination WARN,
  clause (a)'s alignment, and `done_ids` shape validation
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` - the five cases above

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-validate-state.sh` passes.
- `bash agent-system/extensions/core/scripts/validate-state.sh` against the live
  `specs/state.json` reports the same exit code as at the task's starting commit, with the new
  WARN text appearing where the store carries the stale combination.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <set>` green over the
  resolved 12-suite set.

---

### Phase 4: Record the reset and the ledger in the authoring surfaces [NOT STARTED]

**Goal**: `roadmap-agent.md` states that the write layer performs this one reset, so the agent
neither does it by hand nor restores the old value; `roadmap-format.md` records the reset beside
the rule that omits merged milestones, and records `done_ids` in its field table. The task's
timing obligation and the 924-territory follow-up are discharged here.

**Tasks**:
- [x] `roadmap-agent.md`: extend the `**review**` bullet (the "write only on an explicit
      instruction" instruction) to state that `state-write.sh` drops a carried-over `merged`
      review when a milestone is reopened or gains a member, and that the agent must neither
      perform that reset by hand nor re-author the removed value. Add a matching note that
      `done_ids` is written by the write layer, never authored. *(completed: also rewrote the
      adjacent "Completed members stay while a milestone is open" bullet, which described the
      pre-task-919 manual convention this task replaces)*
- [x] `roadmap-format.md`: record the reset beside the omission rule (the "leaves the file
      entirely once its `review.state` is `merged`" paragraph and the companion row in the
      not-rendered table), and add `roadmap_milestones[].batches[].done_ids` to the field table
      as write-layer-maintained and not rendered.
- [x] Review `roadmap-format.md`'s own registration description: its `index-entries.json` entry's
      `summary` (path `formats/roadmap-format.md`). Read that summary against the amended content
      and reach a stated conclusion -- amend it or record explicitly why no change is required.
      `README.md` carries no row for this file; confirm that and state it rather than assuming.
      *(completed: no change required -- the existing summary already describes "derived
      milestone completion and the merged exit" and "what is deliberately not rendered" at the
      file-scope level this amendment stays within; confirmed README.md and
      agent-system/extensions/core/README.md both carry no row for this file)*
- [x] Record before-and-after timings of a `state-write.sh` write touching no milestone, with
      verdicts, per the DONE WHEN clause. Use `scripts/tests/test-state-write-regen-timing.sh`'s
      existing harness if it fits; otherwise time the same invocation at the task's starting
      commit and at HEAD and record both figures with the measurement command beside them.
      *(completed: harness did not fit (no milestone concept); measured directly -- see
      Verification below)*
- [x] Record the 924-territory follow-up (D1 consequence 2): a batch left with empty `task_ids`
      by pruning is still skipped silently by `orchestrate-suggest-next-batch.sh`'s
      `[ -z "$task_ids_csv" ] && continue`. State it as a follow-up for `/roadmap` or a successor
      record, naming the durable anchor (`suggest_from_roadmap_batches()` in
      `scripts/orchestrate-suggest-next-batch.sh`), never as work this task performed.
      *(completed: recorded via issue-record.sh, class follow-up-recorded)*

**Timing**: 45 minutes

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `agent-system/extensions/core/agents/roadmap-agent.md` - the `review` bullet and the `done_ids`
  note
- `agent-system/extensions/core/context/formats/roadmap-format.md` - the reset beside the
  omission rule, and the `done_ids` field-table row
- `agent-system/extensions/core/index-entries.json` - review target for
  `formats/roadmap-format.md`'s `summary`; amended only if the read concludes it is stale

**Verification**:
- The scoped touched-path check over this task's whole touched-path set
  (`bash agent-system/extensions/core/scripts/verify-touched.sh <paths>`), green.
- The complete gate set, including the deployed-vs-source drift gate, is DEFERRED BY NAME to the
  orchestration close (Move 4), not run as this phase's own criterion. The deployed `.claude/**`
  tree was already reported stale for `core` before this task began and no phase here redeploys
  it (Decision D3), so that gate's verdict is read baseline-relative at the close: this task's
  own edits must add no NEW drift beyond the staleness already present at the starting commit.
- The timing figures and their verdicts are recorded in the implementation summary.
- The 924-territory follow-up is recorded.

---

## Testing & Validation

- [ ] Reopening a merged milestone makes it render in `specs/ROADMAP.md` and eligible for a new
      review handoff, with no hand edit.
- [ ] Adding a member to a merged milestone does the same, INCLUDING when the added member is
      already completed (the EVIDENCE case).
- [ ] An unchanged merged milestone stays omitted.
- [ ] `slice-series.sh` closing a milestone still leaves it `merged`.
- [ ] `validate-state.sh` warns on `active` + `merged`.
- [ ] A transform taking a task terminal leaves no terminal member in any `task_ids`.
- [ ] A partly-terminal batch, a wholly-terminal batch, and a batch with no terminal members each
      have a covering test.
- [ ] A milestone whose every member completed still renders "completed, ready to slice" with the
      correct done count, and still produces a review handoff listing every task.
- [ ] Before-and-after timings of a write touching no milestone are recorded, with verdicts
      unchanged.

## Artifacts & Outputs

- Edits to the six source-store files named across Phases 1-4, plus their four test scripts.
- Recorded timing figures for a no-milestone write, in the implementation summary.
- A recorded follow-up for the empty-batch rendering left in sibling task 924's territory.

## Rollback/Contingency

Every phase is a self-contained, committed source-store edit. Reverting the Phase 1 or Phase 2
commit restores the previous locked-transform behaviour exactly; no state migration is performed
and no stored data is deleted, so a store written under the new behaviour stays readable by the
old code (a `done_ids` array it does not read is inert, and an absent `review` key is already the
pre-merge shape). If Phase 2's enumeration turns up a fourth full-membership reader too large to
absorb, Phase 1 stands alone as a complete, independently valuable fix and Phases 2-4 narrow to
the review reset only.

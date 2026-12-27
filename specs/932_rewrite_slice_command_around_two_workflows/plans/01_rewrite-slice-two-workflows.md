# Implementation Plan: Rewrite /slice around the two landing workflows, cut by commit range

- **Task**: 932 - Rewrite /slice around the two landing workflows, cut by commit range
- **Status**: [IMPLEMENTING]
- **Effort**: 11 hours
- **Dependencies**: 931 (complete) — its `series-find` and keyed `landing-mode` accessors are the
  infrastructure this task consumes; see Research Integration below
- **Research Inputs**: specs/932_rewrite_slice_command_around_two_workflows/reports/01_rewrite-slice-two-workflows.md
- **Artifacts**: plans/01_rewrite-slice-two-workflows.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `ee62c0bb44bff1f6ed8ea22719fdc3ace7864d02`

## Overview

`commands/slice.md` is a 2,356-line command whose operator uses exactly two of its arms. This
plan re-authors it as a short command over those two — `--pr` (a series of requests against a
release line) and `--stack` (squash commits fast-forwarded onto a local line) — with division by
commit range as the default, one proposal and one approval, every local-and-reversible guard
demoted to a printed note, and the arms neither workflow reaches removed. The rewrite is a
ground-up re-author, not a deletion pass: block deletion alone leaves roughly 1,325 lines, so the
surviving prose is rewritten rather than trimmed. Done when the command text documents both
workflows end to end in operator order, every surviving refusal names the irreversible or outward
action it protects, and the test suite's static assertions and the landing-mode contract match
the new text.

### Research Integration

Four findings from `reports/01_rewrite-slice-two-workflows.md` shape this plan directly:

1. **`series-find` and the keyed `landing-mode get/set --work-ref --target` forms are
   pre-built, caller-less infrastructure task 931 left for this task to wire in — not dead code
   to remove.** Item 4's "script subcommands left with no caller go with them" clause does not
   reach them. Wiring them into the two work-ref-only lookup sites is a prerequisite for the DONE
   WHEN scenario, scheduled first inside Phase 1's task order.
2. **Removing the goal-grain, prep-task, append, and repair arms orphans no `slice-series.sh`
   subcommand** (caller survey confirmed). The one genuinely orphaned subcommand is `next`,
   reached only by a fifth arm the description does not enumerate — see `## Decisions`.
3. **`cut_commit` is already a mature, grain-agnostic script primitive** (ordering/ancestry
   refusals 37/38, mixed-mode refusal 39, immutability under re-cut, its own tree-build
   primitive). Making commit-range the default is a command-text drafting-logic change, not a
   script change.
4. **The bar and the milestone-maturity predicate are already non-gating or out-of-scope at the
   script level.** `ss_check_bar`'s exit 28 is "RETAINED, EMITTED BY NOTHING";
   `milestone_maturity_evaluate` is core-owned with callers in
   `orchestrate-suggest-next-batch.sh` and `orchestrate-conclusion-roadmap.sh`. Only `/slice`'s
   own consumption of each changes.

### Premise Re-Validation

Stated explicitly, per this dispatch's Carried-Figure obligation, including where it only
confirms the description unchanged:

| Claim | Source | Result at plan time |
|---|---|---|
| `commands/slice.md` is 2,356 lines | description | **RE-MEASURED at `ee62c0bb4`: 2,356. Confirmed unchanged.** |
| Removes ~1,700 command lines; net -1,500 or lower | description | **Consistent.** This plan's own per-file budget sums to roughly -1,876 net (see `## Decisions`). |
| Command text under 600 lines | DONE WHEN | **Labelled "target, not measured" in the description itself.** This plan's per-section budget sums to ~705 and therefore does NOT assert conformance — see Risks & Mitigations. |
| 95 grep-against-`$CMD` static assertions in the test suite | research report | **RE-MEASURED: 122 total `"$CMD"` references, 92 by `grep -c 'grep[^\|]*"$CMD"'`.** Pattern-sensitive; treat as ~92-95, not an exact figure. |
| sapience-app, 2026-12-26: three tasks in no milestone, 41+7+9 commits ahead of `dev` | description | **CARRIED-UNVERIFIED** — a different repository's live state, unverifiable from here. Re-affirms research's ruling: illustrative motivation for item 1's design, never a fact this plan reproduces or checks. |
| `test-slice-series.sh` green at the starting commit | plan-time measurement | **MEASURED GREEN** via `run-all.sh --only test-slice-series.sh` at `ee62c0bb4` (1 passed, 0 failed). |
| `verify-deploy.sh` gates 3 and 4 green at the starting commit | plan-time measurement | **MEASURED GREEN** (`--skip-slow --only-gate 3,4`, exit 0, 3 checks / 0 failures) despite the pre-existing dirty core source-store paths. Absolute criteria are therefore correct and preferred for these gates; no baseline-relative phrasing is owed. |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's context, so no roadmap consultation was
performed and no roadmap item is claimed as advanced. Work discovered here that belongs on the
roadmap is recorded as a follow-up for `/roadmap`; this plan writes no roadmap entry.

## Goals & Non-Goals

**Goals**:

- Division by commit range is the default: unsliced work on the work ref is read as consecutive
  ranges, one per completed milestone and one per completed task in no milestone, each range
  becoming one `cut_commit` slice. Path-grain division through `narrow` stays available on
  request.
- One proposal, one approval. The only questions that remain are the approval of the division and
  the one question before requests are opened.
- The milestone-maturity refusal, the plan carve-out logic it needs, the bar-as-gate machinery,
  and the review pass's default-on posture each become a printed note or a flag.
- The goal grain, the prep-task arm, the append arm, the repair arm, and the one-slice-at-a-time
  `next` arm are removed, along with the one script subcommand that leaves with no caller.
- `series-find` and the keyed `landing-mode` accessors are consumed at both work-ref-only lookup
  sites, so a `pr` series against one target and a `--stack` series against another coexist.
- The command text documents both workflows end to end, in the order the operator performs them.
- Every refusal that remains names the irreversible or outward action it protects.

**Non-Goals**:

- Changing `ss_check_bar`, the `over_bar_reason` schema field, or any exit code in
  `slice-series.sh` beyond removing the `next` subcommand. The bar stops being consumed by the
  command; it is not removed from the script.
- Removing `goal_maturity_*` or `milestone_maturity_*` from core's
  `milestone-maturity-lib.sh`. Both are outside this task's EDIT TARGETS and
  `milestone_maturity_evaluate` has live callers elsewhere.
- Removing `reconcile`'s plan layer, the `slice_plan_dir` declaration, or
  `batch_admission_slice_plan_dir`. The command stops writing and reading plan documents; the
  script's retirement pass degrades to a zero-match no-op and is left intact.
- Declaring `landing_lines` in this repository, or any other repository-level declaration.
- Running `/slice` itself. It is user-only (`rules/pr-prohibition.md` §5); no phase of this plan
  invokes it.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The 600-line target is not reachable without losing content the two workflows need | M | H | The target is labelled "target, not measured" in the task's own DONE WHEN. Phase 1 works to a per-section budget (see `## Decisions`), records the measured final figure, and never asserts conformance its own arithmetic contradicts. |
| Static-text test coupling: ~92 `grep`-against-`$CMD` assertions break on any STEP renumbering or rewording | H | H | Phase 3 is a dedicated re-synchronization phase sequenced after the command text lands, and treats the diff as mechanical. The command text's new STEP structure is settled once, in Phase 1, before any assertion is touched. |
| `test-slice-series.sh` resolves `$CMD` `deploy-tree-first`, so running it between Phase 1's source-store edit and Phase 5's redeploy reads STALE deployed command text | H | H | Phase 3 AUTHORS the assertions against the source-store copy it reads directly; the RUN is deferred by name to Phase 5, which redeploys first. Phases 1-4 never claim a green `test-slice-series.sh`. |
| The DONE WHEN scenario needs two landing lines; this repository declares no `landing_lines` and `/slice` is user-only | M | H | The script layer of that scenario is already covered behaviorally (`test-slice-series.sh:4283-4356` builds a `pr` series against target A and a `squash` series against target B from one work ref, neither refusing the other). Phase 3 adds static assertions pinning the command text's consumption of it. The live end-to-end run is named as an **operator acceptance step** in Testing & Validation, never claimed as discharged by any phase. |
| The new commit-range drafting algorithm mis-orders or mis-attributes a boundary commit on an interleaved history | H | M | Phase 1 writes the algorithm out in full, including the interleaving-detection branch that reports the overlap and routes to `narrow` path-grain at the revise arm rather than emitting an invalid chain. `check`'s own exits 37/38 are the backstop. |
| Removing the `next` subcommand breaks an unseen consumer | M | L | Caller survey found exactly one caller (`commands/slice.md:1731`) plus one static count assertion. Phase 2 re-runs the survey before deleting. Rollback keeps `ss_cmd_next` in place, unreferenced — see Rollback/Contingency. |
| `index-entries.json`'s `summary` for `slice-landing-modes.md` enumerates that file's sections, so Phase 4's new section silently overturns it while every mechanical check still passes | M | H | Phase 4 declares both registration descriptions (the extension `README.md` row and the `index-entries.json` `summary`) as review targets and reaches a stated conclusion on each against the new content. |

## Decisions

Four design questions the research report flagged as unresolved, each settled here with its
grounds, so the implementer does not re-litigate them.

### D1. `--plan` and STEP 4a are removed, with the whole plan-document machinery

**Decision**: remove the `--plan` flag, STEP 4a, STEP 1's plan-resume short-circuit, STEP 2's
plan-sourced carve-out, STEP 4's plan lookup and retired-match reporting branch, STEP 5 item 1's
plan re-identification check, and the "Hand-authored and declared plans" closing section.

**Grounds**: (a) item 3 names "the plan carve-out logic it needs" for removal, and the carve-out
is the only consumer of a plan document the description does not also remove; (b) item 4's "arms
the two workflows do not use are removed" reaches `--plan` directly — neither `--pr` nor
`--stack` uses it; (c) the plan machinery totals roughly 250 lines across five sites, and the
line-count target is unreachable with it intact; (d) nothing is orphaned — `slice_plan_dir`,
`batch_admission_slice_plan_dir`, and `reconcile`'s own plan-retirement layer are core- or
script-owned, stay in place, and the retirement pass degrades to a zero-match no-op once no plan
documents are written.

**Rejected alternative**: keep `--plan` as a general "write a division for later review" feature
with its narrative trimmed to match the carve-out-free admission model. Rejected because the
single approval on the one proposal already serves that purpose, and the remaining
re-identification/suffix-allocation apparatus exists only to interoperate with a retirement cycle
the command no longer drives.

### D2. STEP 6 collapses to one multi-select; the reviewer apparatus is removed

**Decision**: the one question before requests are opened is a single `multiSelect: true`
"which of these eligible slices should open now", chunked only to respect `AskUserQuestion`'s own
2-4 option ceiling. The per-slice body gate becomes a **print, not a question** — the body is
printed in full before any forge call, preserving the real safety property (the operator sees the
exact bytes) without a second question. The reviewer candidate pool (three forge sources, a
corroboration ranking, a GitLab email-matching fallback) and the per-slice reviewer question are
removed; the command prints one line stating that a reviewer is attached on the forge.

**Grounds**: item 2 says "the one question before requests are opened" — singular. The reviewer
pool is the largest single removable block in STEP 6 (~95 lines) and serves an action the
operator performs on the forge anyway. The body gate's two `revise` arms (edit on disk / replace
here) are the second largest (~60 lines) and both reduce to "edit the body file, then re-run
`/slice`", which the printed path already states.

**Rejected alternative**: keep the body print-and-question while collapsing only the selection
and reviewer pick into one combined question. Rejected because the body question is a second
question surface on the same irreversible action the selection already authorized.

### D3. The `next` subcommand is removed from `slice-series.sh`

**Decision**: remove STEP 5's `next`-driven one-slice-at-a-time branch from the command, and
remove `ss_cmd_next`, its dispatch arm, and its usage line from `slice-series.sh`, together with
the static assertion that pins its invocation count.

**Grounds**: item 4's final sentence — "Script subcommands left with no caller go with them" —
and `next` is the one real instance in this task. The caller survey found exactly one caller
(`commands/slice.md:1731`) and one static count assertion
(`test-slice-series.sh:3270-3274`); no other script, skill, or command references it. Neither
workflow needs one-at-a-time selection: `--pr` and `--stack` both build the whole series in one
invocation already.

**Noted explicitly**: this is the one removal beyond the four arms the description enumerates. It
is authorized by item 4's final clause rather than named in it, and Rollback/Contingency carries
the fallback.

### D4. The commit-range drafting algorithm

Written out here so Phase 1 implements a settled algorithm rather than deriving one mid-prose.
It generalizes the existing milestone-only commit-cut branch (`slice.md:853-890`) rather than
starting from a blank page.

1. **Resolve the unit set.** A *unit* is a body of completed work that owns a path set.
   - **Milestone units**: every `roadmap_milestones` entry that is not `closed` and for which
     `milestone_maturity_evaluate "$state_file" "$archive_file" "<id>"` returns `ready`, in
     `roadmap_milestones` array order. Each unit's path set is
     `milestone_maturity_member_file_scope "$state_file" "$archive_file" "<id>" <target> <work_ref>`.
     A non-ready entry prints `milestone <id> not ready: <clause>` and is carried no further —
     **it refuses nothing** (item 3).
   - **Lone-task units**: every task whose status is `completed` in `specs/state.json`'s
     `active_projects[]`, or that appears in `specs/archive/state.json`'s `completed_projects`
     or `archived_projects` arrays, AND whose id appears in NO milestone's
     `batches[].task_ids` union and in no milestone's `done_ids`. Each unit's path set is that
     task's own recorded `file_scope` — no union needed. This predicate is new derivation logic;
     the already-live *open*-task analogue is `## Open tasks in no batch` in
     `roadmap-integration.sh`.
2. **Walk the history once.** `git log --first-parent --reverse --format=%H <target>..<work_ref>`,
   oldest first. For each commit, `git diff-tree --no-commit-id --name-only -r <commit>` gives
   its changed paths.
3. **Resolve each unit's first and last touching commit** in that walk: the first and last
   commits whose changed paths intersect the unit's path set. A unit intersecting no commit in
   the range is dropped from this cut and reported (`unit <id> reaches no commit in
   <target>..<work_ref>; its content is already on <target>`).
4. **Order units by last-touching-commit position**, ascending.
5. **Detect interleaving.** For consecutive units A then B in that order, the ranges are
   consecutive and separable only when A's last touching commit precedes B's FIRST touching
   commit. When it does not, A and B interleave: a `cut_commit` division cannot separate them.
   Print the overlap naming both units and the straddling commits, and offer path-grain through
   `narrow` at the proposal's revise arm — never emit the chain anyway.
6. **Emit one `cut_commit` slice per unit**, in resolved order, with `cut_commit` set to that
   unit's last touching commit and no `paths` declared at all. Two units resolving to the SAME
   last touching commit collapse into one slice naming both.
7. **Report the tail.** Every commit after the final unit's boundary is unclaimed: print it as
   work this cut does not land, never a synthetic slice.
8. **Declare no `depends_on` between commit-cut slices.** `check`'s own ancestry/ordering
   refusals (37/38) and `build`'s document-order chaining are the ordering mechanism, exactly as
   the existing commit-cut branch already states.

### D5. The per-landing-line resolution order

The two work-ref-only lookup sites task 931 named are replaced as follows, and this is the order
Phase 4 records in `slice-landing-modes.md`:

- **Landing mode resolution MOVES to after the target is resolved.** STEP 1 prints only a
  flag-named mode; the resolved `landing` line prints in STEP 2, once the landing line — the
  `(work ref, target)` pair — is actually known. This is what the description means by "each
  resolving its target and mode from the landing line".
- **The in-flight-series candidate set** is built by probing, never by a single work-ref glob:
  enumerate `batch_admission_landing_lines .`; for each declared `(remote, branch)` pair run
  `slice-series.sh series-find --work-ref <work_ref> --target <remote>/<branch>`; every
  non-`series=none` result is offered as its own `continue <series_id>` candidate. A repository
  declaring no `landing_lines` (this one) degrades by construction to the current single-match
  behavior — the declaration's own documented fail-open guarantee — so no undeclaring repository
  regresses.
- **Mode, once the target is known**: flag → `series-find`'s own `mode=` field for the matched
  survivor → `slice-series.sh landing-mode get --work-ref <ref> --target <remote>/<branch>`
  (whose four-step order supplies `last-used`/`declared`/`last-used-legacy`/`default`).
- **The series-lock refusal keys on the (work ref, target) survivor**, never on the work ref
  alone. This is the DONE WHEN enabler: a `pr` series on one line cannot refuse a `--stack` cut
  against another.
- **`landing-mode set` uses the keyed form** (`set --work-ref <ref> --target <remote>/<branch>
  <mode>`), written only when the mode was resolved from a flag.

### D6. Line-count budget and the net-removal arithmetic

Per-section budget for the re-authored `commands/slice.md`: front matter/purpose/vocabulary 40,
usage and flags 45, STEP 1 resolution 70, STEP 2 target and landing line 75, STEP 3 review pass
35, STEP 4 the division 170, STEP 5 build and push 70, STEP 6 continue 95, STEP 7 open/retarget
50, closing sections 55 — **summing to roughly 705 lines against a 600-line target**. This plan
therefore does not assert the target is met; see Risks & Mitigations for the contingency.

Net arithmetic across all five edit targets: `commands/slice.md` 2,356 → ~705 (-1,651);
`slice-series.sh` roughly -110 (`ss_cmd_next`, its dispatch arm, its usage line);
`test-slice-series.sh` roughly -150 net (removed `STEP 4b`/`4c`/`4d`/`over_bar`/`slice_grain`
assertions against added coverage); `slice-landing-modes.md` +35; `README.md` roughly 0.
**Net ≈ -1,876**, consistent with the description's "Net: -1,500 or lower".

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3, 4 | 1 (Phase 3 also 2) |
| 3 | 5 | 1, 2, 3, 4 |

Phases within the same wave can execute in parallel. Phase 1 and Phase 2 touch disjoint files
(`commands/slice.md` vs `scripts/slice-series.sh`). Phase 3 and Phase 4 likewise touch disjoint
files and both only need Phase 1's settled STEP structure.

### Phase 1: Re-author `commands/slice.md` around the two workflows [COMPLETED]

**Goal**: replace the 2,356-line command with a short document covering `--pr` and `--stack` end
to end in operator order, with commit-range division as the default and the per-landing-line
resolution wired in.

**Tasks**:

- [x] Re-measure `wc -l agent-system/extensions/git/commands/slice.md` at HEAD and record the
      figure; confirm it still matches the 2,356 this plan recorded at `ee62c0bb4`. *(completed:
      confirmed 2,356 at HEAD before editing)*
- [x] **First, before any prose is drafted**: write out the per-landing-line resolution order
      (D5) and the commit-range drafting algorithm (D4) as the document's own STEP 2 and STEP 4
      skeletons. Research names this wiring a prerequisite for the DONE WHEN scenario, not a
      trailing cleanup. *(completed)*
- [x] Draft the new front matter: drop `--plan` and `--skip-review` from `argument-hint`, add
      `--review`; drop `Bash(.claude/scripts/audit-task-proposals.sh:*)`,
      `Bash(.claude/scripts/manage-topics.sh:*)`, and `Bash(.claude/scripts/state-write.sh:*)`
      from `allowed-tools` if and only if the prep-task arm was their only consumer (confirm by
      grep against the new text before removing any grant). *(completed: confirmed by grep — no
      remaining consumer in the new text; also dropped the now-unused `Write` grant, since the
      per-slice body-edit flow that was its only consumer is removed under D2)*
- [x] Rewrite Vocabulary: remove the **Plan** entry (D1); keep Work ref, Target, Series, Slice;
      add **Landing line** as the `(work ref, target)` pair. *(completed)*
- [x] Rewrite Usage: `--pr | --stack | --review | --local-greenness`, their composition, and the
      flag-versus-stored-value note. State the mutual-exclusion refusal naming what it protects.
      *(completed)*
- [x] Rewrite STEP 1 (resolution): keep the unconditional `reconcile` pass and its
      dirtiness-gated commit; keep the integration-branch half of admission, which protects a
      commit landing on the wrong branch; remove the plan-resume short-circuit, the goal-grain
      branch, the maturity route lines, and the `milestone_maturity_member_report` call. A
      non-ready milestone prints its clause and refuses nothing. Remove the "No open milestone to
      resolve as the cut candidate" STOP outright — zero ready milestones is item 1's measured
      case, not a stop condition. *(completed: milestone/task maturity resolution moved entirely
      into STEP 4's own unit-set walk, per D4)*
- [x] Rewrite STEP 2 (the target, the landing line, the mode): build the candidate set from the
      `series-find` probe over declared `landing_lines`, the remote's default branch, the bases of
      the user's own open requests, and free entry. Move landing-mode resolution here. Key the
      series-lock refusal on the `(work ref, target)` survivor. Remove the plan-sourced carve-out
      and all four of its outcomes. *(completed)*
- [x] Rewrite STEP 3 (the review pass): flag-gated on `--review`, default OFF. Keep the
      50-file/2,000-line loud-degrading threshold — it protects against an unscoped "nothing
      found" on no stated basis. *(completed)*
- [x] Rewrite the bar line as exactly one printed figure. Remove the `over_bar_reason` UX, the
      OVER marker, and the adjust-bar arm of the response loop. *(completed: folded into STEP 4's
      own printed block, immediately above the division)*
- [x] Rewrite STEP 4 (the division): the D4 algorithm as the default; `narrow` path-grain on
      request at the revise arm; `check` as the single validator; the proposal table; one
      approval. Collapse the response loop to approve / revise / cancel. Remove trigger (B), the
      prep-task arm, and the goal-grain drafting branch. *(completed)*
- [x] Rewrite STEP 5 (on approval): both modes build the whole series. Remove the
      append/repair/continuation/refusal four-way classification, replacing it with "`check`
      passes → write and build; `check` refuses → print it and point at `abandon`". Remove the
      `next`-driven one-slice-at-a-time branch (D3). Keep both modes' push lines and the
      undecorated-invocation warning. *(completed)*
- [x] Rewrite STEP 6 (continue) per D2: `status`, merged marking, declared-but-unbuilt build,
      rebuild-due, the once-per-series merge-up, the stack-mode landing push, the ONE
      multi-select open question with the body printed beneath it, greenness, the CI tracker, and
      the base retarget. Remove the append-ready-milestone offer, the reviewer pool, and the
      reviewer question. *(completed)*
- [x] Keep STEP 7 (open and retarget) substantially as-is — it is the one forge-write step and
      the outward action the one question protects. Drop only the reviewer parameter.
      *(completed)*
- [x] Rewrite the closing sections: keep "The visible stack and re-derive, never rebase", "One
      invocation, one target", and "Agent Restrictions"; remove "Hand-authored and declared
      plans" (D1). *(completed)*
- [x] Audit every surviving refusal against the DONE WHEN bar: each must name the irreversible or
      outward action it protects (a push, a forge open, a commit on the wrong branch, a ref
      overwrite). A refusal that protects only local, reversible work becomes a printed note.
      *(completed: 3 `Refused:`-labeled refusals remain — mode mutual-exclusion, integration
      branch, and series-lock — plus the unlabeled no-remote STOP and the `check`-refusal STOP in
      STEP 5; each names the outward/irreversible action it protects)*
- [x] Record the final `wc -l` figure and state it against the 600-line target without asserting
      conformance the figure contradicts. *(completed: 829 lines, above both the 600-line target
      and this plan's own ~705-line D6 budget; recorded as a measurement per Risks & Mitigations,
      not a rollback trigger — see the phase's own issue-record entry)*

**Timing**: 5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: the starting size is 2,356 lines (re-measured at `ee62c0bb4`, confirming
the task description's own figure) and the description's carried "~1,700 lines removed" estimate
— which research tallied at 1,000-1,300 for the named blocks alone — is expected to be met only
because this is a re-author rather than a deletion pass; the target is roughly 705 lines against
a 600-line target per D6. Confirm by re-measuring `wc -l` at HEAD before starting and again after
the rewrite, and record both figures rather than carrying either forward unverified.

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-greenness.sh,test-slice-series.sh`
is the measured covering set for this phase's one declared path (`suite_selection_select` run once
over it at plan time returned exactly these four), and the direct source-store run is the real
evidence here rather than `verify-touched.sh`, whose deployed-tree-first resolution would read the
pre-rewrite command text.

**Files to modify**:

- `agent-system/extensions/git/commands/slice.md` - re-authored end to end; this file exists and
  was read at plan time, so the correction target is confirmed present. If it is absent when this
  phase runs, STOP and report rather than authoring a new command from scratch.

**Verification**:

- `wc -l agent-system/extensions/git/commands/slice.md` recorded, stated against the 600-line
  target per D6, with no conformance claim the figure contradicts.
- `grep -c` confirms zero remaining occurrences of `--plan`, `STEP 4a`, `STEP 4b`, `STEP 4c`,
  `STEP 4d`, `goal_maturity`, `over_bar_reason`, `--skip-review`, and `slice-series.sh next` in
  the new text.
- `grep -n` confirms `series-find --work-ref` and `landing-mode get --work-ref` both appear, and
  that the series-lock refusal text names a target.
- Each surviving refusal, enumerated by `grep -n 'Refused:'`, is read once and confirmed to name
  an irreversible or outward action.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-batch-admission-lib.sh,test-orchestrate-build-dispatch.sh,test-slice-greenness.sh` PASS.
  `test-slice-series.sh` is **expected RED** on its ~92 static `$CMD` assertions from this phase
  until Phase 3 re-authors them and Phase 5 redeploys — it was measured GREEN at `ee62c0bb4`, so
  that transition is this phase's own known consequence, not a discovered failure. The
  deployed-vs-source drift gate (`verify-deploy.sh --only-gate 3` / `check-extension-docs.sh`,
  measured green at `ee62c0bb4`) is **deferred by name to Phase 5**, the redeploy phase.

---

### Phase 2: Remove the orphaned `next` subcommand from `slice-series.sh` [COMPLETED]

**Goal**: delete `ss_cmd_next`, its dispatch arm, and its usage line, per D3.

**Tasks**:

- [x] Re-run the caller survey before deleting anything: `grep -rn "slice-series.sh next\|ss_cmd_next"`
      across `agent-system/` and the deployed `.claude/` tree. Proceed only if the sole live
      callers are `commands/slice.md` (which Phase 1 removes, and which may already be gone if
      Phase 1 landed first) and `test-slice-series.sh:3270-3274`. *(completed: Phase 1 had
      already removed the source-store command's own call; the survey found only the deployed
      `.claude/commands/slice.md` mirror — stale until Phase 5 — and
      `test-slice-series.sh:3270-3274`, confirming no other caller)*
- [x] Remove `ss_cmd_next` and its header comment block. *(completed)*
- [x] Remove the `next)` dispatch arm from `ss_main`. *(completed)*
- [x] Remove `next` from the usage line and from both `ss_refuse 2 usage_error` subcommand
      lists. *(completed)*
- [x] Update the `ss_cmd_next` cross-reference comment at `slice-series.sh:2280` so it does not
      name a function that no longer exists. *(completed: also corrected four further stale
      `next` mentions in nearby schema comments — the `work_ref` pin/tip resolution note, two
      `reviewer`/`open_deferred` field "never read or written by" lists, and the
      `supersession` field's own list — that named the now-removed subcommand alongside
      `status`/`check`/`build`/`abandon`/`defer`)*
- [x] `bash -n agent-system/extensions/git/scripts/slice-series.sh` to confirm the file still
      parses. *(completed: SYNTAX OK; the script was never directly executable from the
      source-store path even before this change — it sources lib/common.sh and
      deploy-root-guard.sh relative to its own dir, and the git extension's source-store
      scripts/ carries no lib/ of its own — so the functional no-subcommand-usage check is
      exercised via run-all.sh's deploy-tree-first test execution instead, deferred to Phase 5
      exactly like test-slice-series.sh's own $CMD/$SS resolution)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: `ss_cmd_next` plus its header, dispatch arm, usage line, and the two
subcommand-list strings are estimated at roughly 110 lines, and the survey is expected to find
exactly one command caller and one test assertion. Confirm both by re-running the `grep -rn`
survey and by measuring the diff's own deleted-line count rather than trusting these figures.

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-delivery-cause-report.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-state-write-roadmap-regen.sh,test-suite-selection-dual-copy.sh`
is the measured covering set for this phase's one declared path (`suite_selection_select` run once
over it at plan time returned exactly these seven), run directly against the source store because
`verify-touched.sh` would resolve the pre-edit deployed script.

**Files to modify**:

- `agent-system/extensions/git/scripts/slice-series.sh` - remove `ss_cmd_next`, its dispatch arm,
  its usage line, both subcommand-list strings, and correct the stale cross-reference comment.
  This file exists and was read at plan time. If `ss_cmd_next` is already absent when this phase
  runs, record that and skip the deletion rather than searching for a substitute target.

**Verification**:

- `bash -n agent-system/extensions/git/scripts/slice-series.sh` exits 0.
- `bash agent-system/extensions/git/scripts/slice-series.sh` with no subcommand prints a usage
  error whose subcommand list omits `next`.
- `grep -c ss_cmd_next agent-system/extensions/git/scripts/slice-series.sh` returns 0.
- The six suites other than `test-slice-series.sh` from the Tier Justification set PASS via the
  source-store `run-all.sh --only` run. `test-slice-series.sh` is **expected RED** on its
  `next`-invocation-count assertion until Phase 3 removes it; the drift gate is **deferred by
  name to Phase 5**.

---

### Phase 3: Re-synchronize `test-slice-series.sh` with the new command text [COMPLETED]

**Goal**: bring the suite's ~92 static `$CMD` assertions and its `next` coverage into agreement
with Phases 1 and 2, and add coverage pinning the command text's consumption of `series-find`.

**Tasks**:

- [x] Enumerate every `grep`-against-`$CMD` assertion (`grep -n 'grep[^|]*"\$CMD"'`) and record
      the measured count at HEAD before editing. *(completed: 92 grep-against assertions, 122
      total `"$CMD"` references, matching the plan's own figures)*
- [x] Remove the assertions keyed on removed surfaces: `STEP 4b`, `STEP 4c`, `STEP 4d`,
      `prep task`, `over_bar`, `slice_grain`, `--skip-review`, `--plan`, and the
      `slice-series.sh next` invocation-count assertion at `3270-3274`. *(completed: removed the
      STEP 4a-fixture/STEP 4c-append block wholesale (286 lines) and replaced every remaining
      removed-surface-keyed assertion; `grep -c` for each named marker against the new file's
      live assertions returns 0 — the few remaining occurrences are this phase's own comments/
      assertions explicitly checking for absence, not stale targets)*
- [x] Rewrite the surviving assertions against the new STEP labels and bullet wording, reading
      the SOURCE-STORE `agent-system/extensions/git/commands/slice.md` directly for the exact
      strings — never the deployed mirror, which is stale until Phase 5. *(completed: every
      rewritten assertion's literal string was independently confirmed present in the
      source-store file by direct `grep` before being left in place; running the suite itself
      pre-redeploy — 240 passed, 20 failed — correctly shows RED on exactly these rewritten
      assertions, since `$CMD` resolves deploy-tree-first and reads the stale deployed mirror,
      never on any previously-passing assertion)*
- [x] Add static assertions pinning the new text's consumption of the per-landing-line wiring:
      that `series-find --work-ref` appears, that `landing-mode get --work-ref` appears, and that
      the series-lock refusal text names a target. *(completed)*
- [x] Add static assertions pinning the one-question shape: exactly one `multiSelect: true`
      `AskUserQuestion` block in STEP 6, and no reviewer-pool or per-slice-body question.
      *(completed)*
- [x] Confirm the behavioral `series-find` coverage at `4283-4356` still passes unchanged — it is
      the script-layer proof of the DONE WHEN cross-target coexistence scenario and this phase
      must not disturb it. *(completed: unaffected by this phase's edits — PASS, unchanged)*
- [x] Record the post-edit assertion count alongside the pre-edit figure. *(completed: 59
      grep-against assertions, 74 total `"$CMD"` references, down from 92/122; file line count
      5,676 -> 5,039)*
- [x] *(deviation, outside this phase's own task list)* While writing the 880/D4 commit-cut
      static assertions, discovered Phase 1's STEP 4 narrow-on-request paragraph never stated
      that requesting a path-grain narrow converts the WHOLE draft to path-grain (`check` refuses
      `39 mixed_series_cut_commit` for a document mixing `cut_commit` and `paths`-bearing
      slices). Corrected `commands/slice.md`'s STEP 4 narrow paragraph in place rather than
      reopening Phase 1; recorded via `issue-record.sh`.

**Timing**: 3 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Scope Hypothesis**: roughly 92-95 `grep`-against-`$CMD` assertions exist (122 total `"$CMD"`
references; 92 measured at plan time by `grep -c 'grep[^|]*"$CMD"'`, against the research
report's 95 — the two differ by pattern, not by fact), with keyword density of 24 `STEP 4b`,
8 `STEP 4c`, 4 `STEP 4d`, 36 `over_bar`, 31 `STEP 2.5`, 9 `slice_grain`, and 7 `prep task`
occurrences. Confirm by re-running each `grep -c` at HEAD before editing; do not carry these
figures forward unverified.

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-suite-selection-dual-copy.sh`
is the measured covering set for this phase's one declared path (`suite_selection_select` run once
over it at plan time returned exactly these five); the RUN of `test-slice-series.sh` itself is
deferred to Phase 5 because its `$CMD` subject resolves `deploy-tree-first`.

**Files to modify**:

- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - re-synchronize the static
  `$CMD` assertions, drop the removed-surface and `next` coverage, add the per-landing-line and
  one-question assertions. This file exists and was read at plan time. If a named assertion
  (e.g. the `3270-3274` `next` count) is already absent when this phase runs, record that and
  move on rather than reconstructing it to delete.

**Verification**:

- `bash -n agent-system/extensions/git/scripts/tests/test-slice-series.sh` exits 0.
- `grep -c` returns 0 for `STEP 4b`, `STEP 4c`, `STEP 4d`, `over_bar`, `slice_grain`,
  `--skip-review`, and `slice-series.sh next` in the suite.
- Every new assertion's expected string is confirmed present in the SOURCE-STORE
  `commands/slice.md` by a direct `grep -n` against that file — this phase's declared true-read
  mechanism, since the suite's own `$CMD` resolves from the deployed tree.
- The four suites other than `test-slice-series.sh` from the Tier Justification set PASS via the
  source-store `run-all.sh --only` run. **`test-slice-series.sh`'s own run is deferred by name to
  Phase 5**, which redeploys the command text its `$CMD` subject resolves from; so is the
  deployed-vs-source drift gate.

---

### Phase 4: Record the resolution order in the contract and update the README [COMPLETED]

**Goal**: close the gap research found between `slice-landing-modes.md` and the mechanism task
931 built, and bring the extension README's Landing Modes section into agreement.

**Tasks**:

- [x] Add a section to `context/contracts/slice-landing-modes.md` stating D5's resolution order
      verbatim: how a multi-landing-line-aware `/slice` finds "the" in-flight series before a
      target is chosen (the `batch_admission_landing_lines` enumeration, the per-pair
      `series-find` probe, the undeclaring-repository fail-open degrade), and that the
      series-lock refusal keys on `(work ref, target)`. *(completed: new "Finding 'The'
      In-Flight Series Before a Target Is Chosen" section, 186 -> 216 lines)*
- [x] Update the README's `## Landing Modes` section so its "remembered per landing line" sentence
      names the keyed `landing-mode` accessor and the `series-find` probe rather than leaving the
      mechanism implicit. *(completed)*
- [x] **Registration-description review, reaching a stated conclusion on each rather than
      assuming either is stable**: read the `index-entries.json` `summary` for
      `contracts/slice-landing-modes.md` against the new content. That summary ENUMERATES the
      file's sections and ends at `landing-mode get`'s four-step order, so adding a resolution-order
      section makes it incomplete — extend the summary to name the new section. Then read the
      extension `README.md` row for the same note and record whether it needs a matching change.
      *(completed: extended the `summary` field with a sentence naming the new section; the
      README.md row has no separate index-entries.json catalog entry of its own — README.md is
      not indexed in this extension's `index-entries.json`, only the three contract files are —
      so no further JSON change applies; the README content itself was already updated above)*
- [x] Confirm `check-extension-docs.sh` Rule T (summary presence) and Rule R (`line_count` match)
      still hold for the edited entry, or note that Rule R is reconciled in Phase 5. *(completed:
      Rule T holds — `jq -e` confirms the summary field is non-empty; Rule R is a known,
      expected mismatch right now (`line_count` still reads 186 against the file's new 216)
      and is reconciled in Phase 5 per this plan's own note, not a defect of this phase)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: the new contract section is estimated at roughly 35 lines, taking
`slice-landing-modes.md` from its measured 186 lines to roughly 221 and moving the
`index-entries.json` `line_count` field that currently reads 186. Confirm by measuring `wc -l`
after the edit and comparing against the regenerated `line_count`.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/git/context/contracts/slice-landing-modes.md
agent-system/extensions/git/README.md agent-system/extensions/git/index-entries.json` is the
covering check — `suite_selection_select` was run once over this exact path set at plan time and
returned a mixed output (23 real suites alongside the sentinel for the contract file), too many to
name in one line, so the one command that resolves and runs that set is named instead of a
suite-list claim.

**Files to modify**:

- `agent-system/extensions/git/context/contracts/slice-landing-modes.md` - add the
  per-landing-line resolution-order section. This file exists (186 lines, read at plan time).
- `agent-system/extensions/git/README.md` - update the `## Landing Modes` section; also one of the
  two registration descriptions reviewed above. This file exists (78 lines, read at plan time).
- `agent-system/extensions/git/index-entries.json` - the coupled generated surface for the
  contract file's `line_count`, and the second registration description (its `summary` field,
  which enumerates the contract's sections). The `summary` is hand-edited here; the `line_count`
  is regenerator-written and reconciled in Phase 5 per the note below.

**Verification**:

- `wc -l agent-system/extensions/git/context/contracts/slice-landing-modes.md` recorded.
- `jq -e '.entries[] | select(.path=="contracts/slice-landing-modes.md") | .summary'` returns a
  summary that names the new section.
- `jq empty agent-system/extensions/git/index-entries.json` exits 0.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three declared
  paths runs and its verdict is recorded. The `line_count` field is regenerator-written: the
  check that detects its drift (`check-extension-docs.sh` Rule R) is **advisory, not
  commit-blocking in this repository** (no `pre-commit` hook is installed), so its regeneration is
  legitimately reconciled in Phase 5 rather than here; the declaration above is owed in this phase
  regardless. The deployed-vs-source drift gate is **deferred by name to Phase 5**.

---

### Phase 5: Redeploy, reconcile the derived surfaces, and close the gate [COMPLETED]

**Goal**: regenerate the deployed tree so the command text the suite's `$CMD` subject resolves
from is current, reconcile the derived `line_count`, run the full suite, and close.

**Tasks**:

- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/` tree
      from the source store. *(completed, after fixing forward through three rounds of
      red -- see Rollback/Contingency note and this phase's own deviations)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to reconcile
      `agent-system/extensions/git/index-entries.json`'s `line_count` for the edited contract
      file against its new size. *(completed: 216 for contracts/slice-landing-modes.md; also
      reconciled core's own standards/repo-level-declarations.md entry to 1207 after this
      phase's own fix to that file)*
- [x] Re-run the deploy if the line-count write changed a source file the deployed tree mirrors,
      so `.claude/` and the source store agree. *(completed: re-ran three times total, as each
      round's fix-forward edit landed)*
- [x] Run `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh`
      and confirm it is GREEN — this is the deferred run from Phases 1, 2, and 3, and the point at
      which the re-synchronized `$CMD` assertions read the current deployed command text. It was
      measured GREEN at `ee62c0bb4`, so GREEN is the required outcome, not a baseline-relative
      verdict. *(completed: GREEN, 245 passed, 0 failed — after fixing forward an orphaned
      `next`-subcommand behavioral test block Phase 2 left behind, and several newline-wrap
      mismatches in Phase 3's own static assertions; see this phase's own deviations array for
      the full account. Also ran `test-slice-greenness.sh` — a sibling suite with 6 of its own
      static `$CMD` assertions outside this plan's declared Phase 3 scope — GREEN, 47 passed, 0
      failed, after the same class of fix-forward.)*
- [x] Confirm the deployed-vs-source drift gate is clean:
      `bash .claude/scripts/verify-deploy.sh --only-gate 3,4 /home/benjamin/.config/nvim`.
      Measured GREEN at `ee62c0bb4`, so the absolute criterion is correct and preferred here.
      *(completed: PASS, 3 checks, 0 failures)*
- [x] Discharge this phase's own in-dispatch obligation with
      `bash .claude/scripts/verify-touched.sh` over this phase's touched paths, and state
      explicitly that the complete gate set is deferred to the orchestration close
      (`context/contracts/batch-gate-stage.md`) rather than independently run here. *(completed:
      56 suite(s) selected, 0 project gate(s), 0 covered-by-gate, 0 owed, 0 no-suite-by-class,
      across this phase's 7 touched paths; the complete gate set is deferred to the
      orchestration close as directed, never independently run here)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3, 4

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree; declared via the
  reserved sentinel per plan-format.md's whole-tree-claim declaration rule.
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration
  (`source_content_digest`, `source_git_head`, `installed_files`); declared as a real entry because
  the sentinel is inert against `git-commit-scoped.sh`'s V10 containment guard. This file exists
  and was read at plan time.
- `agent-system/extensions/git/index-entries.json` - `line_count` for
  `contracts/slice-landing-modes.md` regenerated by `generate-context-line-counts.sh --write`.
  This file exists and was read at plan time; if the line count already matches when this phase
  runs, record the no-op rather than forcing a write.

**Verification**:

- `deploy-headless.sh` exits 0 and reports the regenerated tree.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh` is
  GREEN (the deferred run from Phases 1-3).
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,4 /home/benjamin/.config/nvim` exits 0
  with no failures, matching its measured state at `ee62c0bb4`.
- `diff <(wc -l < agent-system/extensions/git/context/contracts/slice-landing-modes.md) <(jq -r
  '.entries[]|select(.path=="contracts/slice-landing-modes.md").line_count'
  agent-system/extensions/git/index-entries.json)` shows agreement.
- `bash .claude/scripts/verify-touched.sh <this phase's touched paths>` runs and its verdict is
  recorded. Under `/orchestrate`, **the complete gate set is deferred to the orchestration close**
  (`context/contracts/batch-gate-stage.md`), not independently invoked here. Under a standalone,
  non-orchestrated run with no such close, `bash .claude/scripts/verify-deploy.sh` runs in full
  instead.

---

## Testing & Validation

- [ ] `test-slice-series.sh` GREEN after the redeploy (Phase 5) — the single most load-bearing
      check, since the suite is the only mechanical reader of the command text.
- [ ] `bash -n` clean on both edited shell files.
- [ ] `verify-deploy.sh --only-gate 3,4` exits 0 after the redeploy, matching its measured state
      at `ee62c0bb4`.
- [ ] `commands/slice.md`'s measured line count recorded and stated against the 600-line target.
- [ ] Every surviving `Refused:` line in the new command text names an irreversible or outward
      action.
- [ ] **Operator acceptance step, not agent-dischargeable.** The DONE WHEN scenario — from a work
      ref with a `pr` series in flight, `/slice --stack` against a second line proposing one slice
      per completed range, building them, and fast-forwarding the local line with no refusal and
      one approval — requires a repository declaring two `landing_lines` (this one declares none)
      and requires invoking `/slice`, which is user-only under `rules/pr-prohibition.md` §5. No
      phase of this plan runs it. Its script layer is already proven behaviorally at
      `test-slice-series.sh:4283-4356`; its command layer is pinned by Phase 3's new static
      assertions. The live run is the operator's own acceptance test, and this plan does not claim
      it as discharged.

## Artifacts & Outputs

- `agent-system/extensions/git/commands/slice.md` — re-authored, roughly 705 lines (target 600).
- `agent-system/extensions/git/scripts/slice-series.sh` — `ss_cmd_next` and its wiring removed.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — static assertions
  re-synchronized; per-landing-line and one-question coverage added.
- `agent-system/extensions/git/context/contracts/slice-landing-modes.md` — resolution-order
  section added.
- `agent-system/extensions/git/README.md` — `## Landing Modes` updated.
- `agent-system/extensions/git/index-entries.json` — `summary` extended, `line_count`
  regenerated.
- `.claude-extensions.json` and the regenerated `.claude/` tree.
- Follow-up for `/roadmap`: none identified at plan time.

## Rollback/Contingency

- **Per-phase revert**: each phase commits its own file set, so any single phase reverts with
  `git revert <sha>` followed by a redeploy. No phase leaves the repository unbuildable — the
  command file has no compile surface and both shell files are `bash -n` checked in their own
  phase.
- **If Phase 1's rewrite lands materially over 750 lines**: that is a recorded measurement, not a
  rollback trigger. The task's own DONE WHEN labels the 600-line figure "target, not measured".
  Compress STEP 4's algorithm narrative and STEP 6's bullet prose first; record the measured
  figure and the reason rather than asserting conformance the figure contradicts.
- **If Phase 2's caller survey finds a consumer of `next` this plan did not anticipate**: skip the
  script deletion, leave `ss_cmd_next` in place unreferenced, remove only the command-text branch,
  and record the deviation. D3 is the one removal beyond the four arms the description enumerates,
  and this is its named fallback.
- **If Phase 5's `test-slice-series.sh` run is RED after the redeploy**: fix forward — the failure
  is a static-assertion mismatch between Phase 3's authored strings and Phase 1's actual prose,
  repaired by correcting whichever side is wrong. Never discard uncommitted changes to reach a
  passing suite (`rules/error-handling.md`'s write-gating constraint).
- **If a rollback requiring a dirty-tree discard becomes necessary**: take the snapshot first per
  `context/contracts/recovery.md`'s rollback rung, never a bare precautionary
  `git-snapshot.sh 932`. For an ordinary defensive checkpoint before the Phase 1 rewrite, use
  `bash .claude/scripts/git-snapshot.sh 932 --no-revert`, which is durable without reverting the
  working tree.
- **Note on the pre-existing dirty tree**: five tracked source-store paths under
  `agent-system/extensions/core` were already modified before this task began. No phase of this
  plan stages them; each phase stages only its own declared files by explicit path.

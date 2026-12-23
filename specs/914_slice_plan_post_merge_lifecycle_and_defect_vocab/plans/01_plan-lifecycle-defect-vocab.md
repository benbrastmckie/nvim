# Implementation Plan: Task #914

- **Task**: 914 - slice_plan_post_merge_lifecycle_and_defect_vocab
- **Status**: [IMPLEMENTING]
- **Effort**: 3.5 hours
- **Dependencies**: 913 (discharged -- `[COMPLETED]` at commit 881f19327)
- **Research Inputs**: None (no research round ran; the task description carries the measured
  defect set, the evidence, and the acceptance bar)
- **Artifacts**: plans/01_plan-lifecycle-defect-vocab.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: 881f19327

## Overview

Five measured `/slice` defects share one missing concept: a plan document under `plan_dir` has no
state after the series it describes has landed. Give it one -- a *spent* verdict computed once in
`slice-series.sh`, written durably by `reconcile`, and read by STEP 4's plan lookup -- and defects
(1), (2), (3) and (8) all resolve against that single mechanism rather than four independent
patches. Defect (9) is unrelated to the lifecycle and is a separate partition of the drafter's own
unmatched-path fold: a diff path claimed by a declared-but-not-yet-ready milestone is reported
apart from a path claimed by nothing, and only the latter arms trigger (B)'s prep-task offer.

### Research Integration

No research report exists for this round. The description supplies the twelve-defect measurement,
the three-run reproduction on `integration/work` cutting milestone M21, and the DONE WHEN bar;
every design decision below was instead grounded by reading the two edit targets directly
(`commands/slice.md` STEP 1 / STEP 4 / STEP 4a / STEP 5, and `scripts/slice-series.sh`'s
`ss_cmd_reconcile`, `ss_check_landing_mode`, and exit-code table).

Four facts established by that reading, each of which shapes a phase below:

1. `ss_cmd_reconcile` globs `specs/.orchestration/slices/*.json` only. It has never read
   `plan_dir` at all -- which is exactly why it printed `RECONCILE nothing stale` over a live,
   fully-merged plan file (defect 3). The plan layer is not stale-but-unnoticed; it is outside
   the pass entirely.
2. STEP 4's lookup selects on two conjuncts (`work_ref.name` resolving live, and
   `target.remote`/`target.branch` equality). Nothing in either conjunct can observe that the
   matched document's content has landed (defect 1).
3. `ss_check_landing_mode` (slice-series.sh:534) already accepts `"stack"` on read and
   canonicalizes it to `"squash"`, and `context/contracts/slice-landing-modes.md` lines 21-23
   already state that `"squash"` is the stored value and `"stack"` is accepted-on-read only. The
   durable document holding `"stack"` is therefore a writer-side defect in `slice.md`'s two attach
   sites, not a contract or validator defect -- no contract edit is owed.
4. STEP 1 already collects `refused_ids` ("every candidate whose verdict is `refuse`, with its
   clause") and then explicitly discards it: "they are carried no further -- they gate nothing."
   Defect (9)'s fix needs no new computation, only that this already-collected array reach
   STEP 4.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`specs/ROADMAP.md` was consulted (read-only). No open milestone names this task: it appears under
the file's `## Open tasks in no batch` section alongside 818 and 915. The milestone whose cut
produced the measurement, M21, is itself `progress.status: "closed"`. The five closed `/slice`
milestones (M5, M9, M10, M22, M23) are the lineage this work extends; none is reopened by it. This
plan advances no roadmap item and writes nothing to `ROADMAP.md`.

## Goals & Non-Goals

**Goals**:
- A plan document whose series has landed can no longer become STEP 4's mandated candidate.
- The exclusion reports the real fact (content already landed) and the route out, in the same
  invocation -- no `--plan` re-run.
- `reconcile` reports the plan layer's state instead of claiming nothing is stale.
- A second cut of the same (work ref, target) pair gets its own plan identity without overwriting
  a spent one.
- `landing_mode` is written as the stored value (`pr` | `squash`), never the flag token `stack`.
- The proposal table counts not-yet-ready milestone content apart from genuinely unclaimed
  content, and trigger (B) is armed only by the latter.

**Non-Goals**:
- Correcting the stale `.slice-plans/` and `specs/.orchestration/slices/` artifacts from the
  measured incident. Those live on another repository's `integration/work` checkout; this
  repository has no `.slice-plans/` directory at all (verified at plan time: the path does not
  exist, and `specs/.orchestration/slices/` holds only `master-origin.json`). This plan changes
  the command and script text; it never repairs a specific operator's artifacts.
- The other seven of the twelve measured defects (text corrections, filed separately).
- Any change to `check`'s refusal set. No new exit code is allocated and no existing code's
  semantics change -- defect (9) is resolved entirely above `check`, in the drafter's own fold.
- Any change to `milestone-maturity-lib.sh`, which is core-extension territory;
  `milestone_maturity_member_file_scope` already accepts any milestone id regardless of its
  maturity verdict, so the not-yet-ready attribution needs no library change.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The spent predicate fires on a plan that is merely *partly* landed, silently discarding a live division | H | M | Require ALL slices to satisfy the test, never any; and make the exclusion report the fact on its own line rather than acting silently -- an operator reading `matched but retired` on a plan they believe is live has the information to stop |
| `reconcile`'s new plan pass writes to a TRACKED directory, unlike its gitignored series documents | M | H | Report the touched path per line so STEP 1's existing dirtiness-gated commit can name it as an explicit single-file pathspec; never a directory pathspec (`rules/git-workflow.md`) |
| `reconcile` acquires a new refusal surface and stops being "never the reason `/slice` stops" | H | L | Carry the existing degrade-and-skip posture verbatim into the plan pass: an unreadable, malformed, or unresolvable plan document is skipped silently, exactly as a series document is |
| The suffix discriminator (D4) is read as new identity content, reopening the series_id question | M | L | Confine the suffix to collision resolution at write time; the derivation inputs stay (work ref, target), and a non-retired document at the derived path keeps today's behavior unchanged |
| Defect (9)'s partition misattributes a path to a not-yet-ready milestone whose `file_scope` is simply stale | M | M | The partition is a *reporting* split only -- both sides still land in `not_landing`, so a misattribution costs a wrong count and a withheld prep-task offer, never a wrong cut |
| A pre-redeploy step reads the deployed `.claude/**` copy of an edited file and sees the old text | M | M | Phases 1 and 2 verify through the source-store `run-all.sh` form and the `--only-gate N <source_dir>` form only; the deployed tree is not read until Phase 3 has redeployed |

## Design Decisions

- **D1 -- The spent verdict is computed once, in `slice-series.sh`.** `reconcile` (defect 3) and
  STEP 4's lookup (defect 1) need the identical verdict. A prose copy in `slice.md` and a shell
  copy in the script would drift; the script owns the computation, and `slice.md` reads its
  durable result.
- **D2 -- Retirement is a recorded field, not a deletion or a rename.**
  `"retired": {"at": "<YYYY-MM-DD>", "reason": "all_slices_merged" | "content_landed"}`. A
  deletion destroys a tracked, hand-authorable document; a rename moves the path the operator
  knows. A field is non-destructive, auditable, and reduces the lookup's new conjunct to a
  one-key read.
- **D3 -- The spent test has two sufficient limbs.** Either every slice carries
  `state == "merged"`, or every declared slice's `paths` match zero paths of the live
  `<target>..<work_ref>` difference. The second limb is the one that actually fired in the
  measurement (a plan document's own slice states are not maintained by anything once its series
  is promoted), and it is content-derived rather than bookkeeping-derived, so it holds whatever
  the recorded states say.
- **D4 -- Re-identification by suffix; `series_id` still carries only (work ref, target).** When
  the derived path exists AND carries `retired`, allocate `<series_id>-<n>` for the lowest free
  integer `n >= 2`. The derivation inputs are unchanged -- the suffix is a collision
  discriminator, not new identity content -- which satisfies the description's second limb
  ("series_id carry no more than (work ref, target)") while also satisfying its first
  ("re-identification when every slice of the matched plan is merged").
- **D5 -- Defect (9) is resolved above `check`, never inside it.** `check` cannot distinguish the
  two kinds: both are `not_landing` entries to it, and both must stay so for `check` to pass. Only
  the drafter knows which milestones refused, so only the drafter can partition. No exit code is
  added.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel. This plan has one phase per wave: Phase 2
reads the `retired` field Phase 1 defines and writes, and Phase 3's redeploy can only follow both
source-store edits.

---

### Phase 1: The spent-plan verdict and `reconcile`'s plan layer [COMPLETED]

**Goal**: `slice-series.sh` can decide whether a plan document is spent, and `reconcile` records
and reports that verdict over `plan_dir` -- so the plan layer stops being invisible to the one
pass that runs on every invocation.

**Tasks**:
- [x] Add `_ss_plan_is_spent <plan-json> <target_commit> <work_commit>` next to
      `_ss_reconcile_series_is_current`. Echo `all_slices_merged`, `content_landed`, or empty
      (not spent), implementing D3's two limbs in that order. Reuse
      `ss_slice_content_matches_target`'s existing pathspec machinery for the second limb rather
      than re-deriving a diff comparison. *(completed)*
- [x] Resolve `plan_dir` inside `ss_cmd_reconcile` by lazily sourcing
      `${SCRIPT_DIR}/lib/batch-admission-lib.sh` and calling `batch_admission_slice_plan_dir .`,
      following the file's own existing precedent for `milestone-maturity-lib.sh` (sourced inside
      `ss_cmd_reconcile`, not at the top). The library's documented default is `.slice-plans`, and
      it always returns 0, so no absence case needs handling here. *(completed)*
- [x] Add the plan-layer pass to `ss_cmd_reconcile`, after the series-document loop and before the
      milestone-closing block. For each `<plan_dir>/*.json`: skip it when it already carries
      `retired`; otherwise load it under the same degrade-and-skip posture the series loop uses
      (unreadable, non-object, missing required keys, unresolvable target or work commit -> bare
      `continue`, no report line); call `_ss_plan_is_spent`; on a non-empty verdict write the D2
      `retired` object through the file's own `printf '%s\n' ... >"$f"` convention. *(completed)*
- [x] Emit one report line per retirement, carrying the path so STEP 1 can commit it by name:
      `PLAN <series_id> retired reason=<verdict> path=<plan_dir>/<series_id>.json`. *(completed)*
- [x] Extend the subcommand's own doc comment (the `reconcile` entry in the header block around
      line 15, and `ss_cmd_reconcile`'s function comment) to state that the pass now covers two
      layers, that the plan layer is TRACKED (unlike the gitignored series documents) and
      therefore reports its path for the caller to commit, and that `RECONCILE nothing stale` now
      means both layers are current. *(completed)*
- [x] Add coverage to `scripts/tests/test-slice-series.sh` for: an all-merged plan retired with
      `reason=all_slices_merged`; a plan whose slice states are `proposed` but whose declared
      paths match zero difference paths retired with `reason=content_landed`; a plan with one
      unlanded slice left untouched and unreported; an already-`retired` plan skipped without a
      second report line; and a malformed plan document skipped silently without refusing.
      *(completed: 5 new cases added)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-delivery-cause-report.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-suite-selection-dual-copy.sh`
is the selector's verbatim output over this phase's whole declared `Files to modify` set, and
`test-slice-series.sh` is the suite that directly exercises `reconcile`.

**Scope Hypothesis**: `reconcile`'s plan pass is hypothesized to need no change to
`ss_slice_content_matches_target` itself, only a second caller. Confirm at implementation time by
reading that function's parameterization before adding the caller; if it is hard-bound to a series
document's own shape, extract the pathspec comparison rather than duplicating it, and say so in the
phase's commit message.

**Files to modify**:
- `agent-system/extensions/git/scripts/slice-series.sh` - the spent-plan helper, plan-directory
  resolution, the plan-layer pass in `ss_cmd_reconcile`, the retirement report line, and the two
  doc-comment updates
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - the five new cases above

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh` passes.
  Measured GREEN at the starting commit 881f19327 (`1 passed, 0 failed (0 expected, 0 NEW), 0
  skipped, 1 total`), so this is phrased absolutely rather than baseline-relative.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4
  /home/benjamin/.config/nvim/agent-system/extensions` passes -- the source-store-argument form,
  because this phase's edits are not yet deployed and a deployed-tree read would see the old text.
  Both gates measured PASS at the starting commit.
- Gate 5 (manifest-driven parity and content-hash equality) is DEFERRED BY NAME to Phase 3, which
  declares `__WHOLE_TREE__`. It was measured PASS at the starting commit and necessarily goes RED
  the moment a source-store file is edited; a clean pass on it is not a criterion of this phase.
- `bash -n agent-system/extensions/git/scripts/slice-series.sh` parses.
- A hand probe: in a scratch checkout with a fabricated all-merged plan document under
  `.slice-plans/`, `slice-series.sh reconcile` prints the `PLAN ... retired` line and the document
  gains its `retired` object; run it a second time and confirm no second line.

---

### Phase 2: The lookup, the named route out, re-identification, and the defect vocabulary [COMPLETED]

**Goal**: `slice.md` stops treating a spent plan as its mandated candidate, names the real fact and
the route out at the point of exclusion, allocates a fresh plan identity rather than overwriting a
spent one, writes `landing_mode`'s stored value, and reports not-yet-ready milestone content apart
from genuinely unclaimed content.

**Tasks**:
- [x] STEP 1, `reconcile` block: state that the pass now covers two layers, that a `PLAN
      <series_id> retired reason=<...> path=<...>` line names a TRACKED file, and extend the
      existing dirtiness-gated commit to name each such reported path as an additional explicit
      single-file pathspec alongside `specs/state.json` and `specs/ROADMAP.md`. An explicit file
      list only -- never a directory pathspec or a glob over `plan_dir` (`rules/git-workflow.md`'s
      over-staging prohibitions). Keep the existing guard shape: commit only when
      `git status --porcelain --` over that exact list is non-empty. *(completed)*
- [x] STEP 1, plan-resume short-circuit: add `retired` absence as a filter conjunct alongside the
      existing work-ref resolution, so a spent plan cannot fire the short-circuit and skip the
      maturity loop on the strength of a dead division. *(completed)*
- [x] STEP 4, the plan lookup: add a third selection conjunct -- the document carries no `retired`
      key. State in the same paragraph that this is what stops an all-landed plan from becoming the
      mandated candidate, and name `reconcile` (STEP 1) as what sets the field. *(completed;
      additionally extended STEP 2's own Otherwise-branch carve-out lookup with the identical
      third conjunct -- not separately itemized above, but required for correctness: STEP 4's own
      comment says it reuses STEP 2's match unchanged when a carve-out already ran, so a retired
      plan excluded only at STEP 4 would otherwise still reach STEP 4 as the reused candidate via
      that side door)*
- [x] STEP 4, new reporting branch for a matched-but-retired document: print, on its own labeled
      lines, the real fact and the route out, then proceed to fresh drafting in the SAME
      invocation:
      ```
       plan       <plan_dir>/<series_id>.json matched this work ref and target, but is retired
                  (<reason>: its content is already on <target>)
       route      proceeding with a fresh cut; the retired plan is left on disk and claims nothing
      ```
      State explicitly that this is not a refusal, costs no second invocation, and in particular
      is not `22 target_not_ancestor` -- that code was the wrong fact, computed against the plan's
      pinned `work_ref.commit` (a dead draft tip) rather than the live tip, and it is now
      unreachable on this branch because a retired document never becomes the candidate whose
      pinned commit `check` would resolve. Add the same note to STEP 4's own
      "`22 target_not_ancestor` ... already resolved at STEP 1 and STEP 2" bullet so the two
      statements cannot drift. *(completed)*
- [x] STEP 4a item 1 and STEP 5 item 1, `series_id` allocation (D4): when the derived path exists
      AND carries `retired`, allocate `<series_id>-<n>` for the lowest free integer `n >= 2`. State
      that the derivation inputs are unchanged -- (work ref, target), never content, never a task
      number -- and that the suffix is a collision discriminator only. An existing NON-retired
      document at the derived path keeps today's behavior verbatim: STEP 4a overwrites it with the
      `slice: update plan <series_id>` message, STEP 5 takes its append/repair/refusal branches.
      *(completed -- labeled in prose without a "(Decision D4)" tag: this file already uses
      "Decision D4" for a different, pre-existing decision, the plan lookup itself)*
- [x] STEP 4a item 2 and STEP 5 item 1, the `landing_mode` attach: write the STORED value, named
      explicitly as one of `"pr"` or `"squash"`, never the flag token `stack`. Cross-reference
      `context/contracts/slice-landing-modes.md`'s own stored-value row, which already rules this
      way and needs no edit. *(completed)*
- [x] STEP 1's milestone loop: carry `refused_ids` (already collected, with each clause) forward
      to STEP 4 instead of discarding it. Replace the "they are carried no further -- they gate
      nothing" sentence with a statement that they gate no cut but DO supply STEP 4's attribution
      partition, so the two uses are not confused. *(completed)*
- [x] STEP 4, the defect-detector fold: partition the fold-eligible set in two before it is
      reported. For each non-closed milestone named in `refused_ids`, compute
      `milestone_maturity_member_file_scope "$state_file" "$archive_file" "<id>" <target>
      ${work_ref}` and treat a fold path matched by that union as *claimed by a declared but
      not-yet-ready milestone*; a fold path matched by no such union is *genuinely unclaimed*.
      State that both halves still go into `not_landing` -- the partition is a reporting split, so
      `check` behavior is unchanged -- and that the attribution is per-path, naming the milestone
      id. *(completed)*
- [x] STEP 4, the proposal table: add one fixed line between `specs excluded` and `defect`,
      printed always with zeros shown as zeros like its five siblings:
      ```
       pending     <n> paths claimed by a declared milestone not yet ready: <id>, ...   (listed on request)
      ```
      Redefine the existing `defect` line's count as the genuinely-unclaimed half only, and amend
      its trailing prose to `paths attributable to no task at all`. *(completed)*
- [x] STEP 4, trigger (B): redefine its arming condition as a nonzero count of the
      genuinely-unclaimed half, explicitly not the whole fold. Record why, in one sentence: 15
      paths on a mature integration branch belonged to the 14 other open milestones whose members
      are not terminal yet -- the ordinary state of such a branch, for which a prep task is the
      wrong remedy, since the preparation those paths need is the ordinary completion of their own
      milestones. *(completed)*
- [x] STEP 4's `create prep task` description payload, item 4: narrow "the full `not_landing`-folded
      defect path list" to the genuinely-unclaimed half, and add the pending-milestone count and
      the milestone ids as context so a reader can see what was deliberately excluded from the
      offer. *(completed)*
- [x] Reach and record a conclusion on the two registration descriptions for the touched surfaces:
      the git extension's `README.md` row for `/slice`, and this extension's
      `index-entries.json`. Read both against the new text. `index-entries.json` registers three
      context contracts only (`slice-greenness-check.md`, `slice-ci-tracker.md`,
      `slice-landing-modes.md`), none of which this phase rewrites, and the `README.md` row
      describes the command's purpose rather than its lookup semantics -- the expected conclusion
      is that neither needs a change, but record it as a read conclusion, not an assumption.
      *(completed: read both files directly -- README.md's `/slice` row (lines 3-21) lists
      surfaces and purpose only, no lookup/defect-vocabulary semantics, and index-entries.json's
      three entries cover the three listed context contracts only, none touched by this phase.
      Conclusion confirmed as hypothesized: neither file needs a change. The contingency path is
      NOT taken.)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-audit-task-proposals.sh,test-batch-admission-lib.sh,test-check-record-versioning.sh,test-check-task-references.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate-cache-equivalence.sh,test-index-entries-schema.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-manifest-scripts-sync.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-orchestrate-build-dispatch.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-script-inventory.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-provider-seam.sh,test-validate-state.sh`
is the selector's verbatim output over this phase's whole declared `Files to modify` set -- the
contingency `README.md` entry is what widens it past the command file's own four suites, and
`test-lint-extension-readme-table.sh` is the check that covers that contingency if it is taken.

**Scope Hypothesis**: this phase is hypothesized to be prose-only -- no change to any script, and
no change to `README.md`, `index-entries.json`, or `context/contracts/slice-landing-modes.md`. The
final task above is the confirmation step; if the `README.md` or `index-entries.json` read
concludes otherwise, the contingency path below is taken and the phase's commit names it.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - STEP 1's reconcile block, commit pathspec,
  plan-resume filter and refused-candidate carry; STEP 4's lookup conjunct, retired-match
  reporting branch, fold partition, table line, trigger (B) arming and prep-task payload; STEP
  4a's and STEP 5's identity allocation and landing-mode attach
- `agent-system/extensions/git/README.md` - contingency only, per the Scope Hypothesis above: its
  own command-table row for the slice command, if and only if the read concludes that row's
  description no longer matches

**Verification**:
- The suite set named in this phase's `Tier Justification` passes under
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <that list>`. If the
  contingency `README.md` edit is NOT taken, re-run the selector over the actually-touched path
  set and run that narrower output instead -- the declared list covers the widest case this phase
  can reach, and narrowing it to the paths actually edited is the honest run, not a weakening.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4
  /home/benjamin/.config/nvim/agent-system/extensions` passes -- source-store-argument form again,
  for the same pre-redeploy reason. Both gates measured PASS at the starting commit 881f19327.
- Gate 5 stays DEFERRED BY NAME to Phase 3, exactly as in Phase 1.
- Read-back against the DONE WHEN clause, clause by clause: an all-merged plan cannot hijack a
  fresh cut (the lookup conjunct); the route out is named at the refusal (the retired-match
  branch's own `route` line); `series_id` is re-identifiable (D4's suffix); the proposal table
  separates the two kinds and trigger (B) is armed only by the unclaimed half (the `pending` line
  and the redefined arming condition). Each clause must point at a specific edited passage, not at
  the phase as a whole.
- `grep -n 'landing_mode' agent-system/extensions/git/commands/slice.md` shows no attach site
  writing the token `stack`.

---

### Phase 3: Redeploy and close [COMPLETED]

**Goal**: the deployed `.claude/**` tree carries both source-store edits, and the full gate set is
discharged.

**Tasks**:
- [x] Redeploy: `bash .claude/scripts/deploy-headless.sh`. *(completed: RESULT=landed_verify_clean,
      deploy's own built-in 43-check post-deploy verification passed 43/43)*
- [x] Confirm gate 5 (manifest-driven category parity and content-hash equality) is clean, closing
      the drift Phases 1 and 2 deferred to here. *(completed: `verify-deploy.sh --skip-slow
      --only-gate 5 --skip-unchanged` PASS -- 1 check, 0 failures)*
- [x] Confirm the deployed `.claude/commands/slice.md` and `.claude/scripts/slice-series.sh` match
      their source-store originals -- this is the first point in the plan at which reading the
      deployed copies is meaningful. *(completed: `diff -q` confirmed byte-identical for
      slice.md, slice-series.sh, AND test-slice-series.sh)*
- [x] Record the redeploy digest in `.claude-extensions.json` if the deploy path does not do so
      itself. *(completed: deploy-headless.sh writes it itself -- source_content_digest and
      source_git_head both updated to match the Phase 2 commit 99d19ec63; no separate write
      needed)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration: the deploy script rewrites the entire deployed
  tree, so this phase serializes against any other task that would do the same
- `.claude-extensions.json` - the redeploy digest, if not written by the deploy itself

**Verification**:
- The scoped touched-path check over this phase's own edits:
  `bash .claude/scripts/verify-touched.sh` against the paths this phase touched. *(Discharged per
  this dispatch's own Batch Gate Deferral directive, under a multi-task `/orchestrate` batch: the
  bare no-arg form was replaced with the explicit-paths narrowing form --
  `verify-touched.sh --task-dir <task_dir> agent-system/extensions/git/scripts/slice-series.sh
  agent-system/extensions/git/scripts/tests/test-slice-series.sh
  agent-system/extensions/git/commands/slice.md .claude-extensions.json` -- against the
  now-redeployed tree. Result: 47 passed, 1 failed; the one failure is the same pre-existing,
  unrelated `test-batch-admission-lib.sh` case 21e already recorded in Phase 2's issue log,
  reproducing identically here, over a file this task never touches.)*
- Gate 5 clean: `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 5`. *(Confirmed:
  PASS -- 1 check, 0 failures, via the `--skip-unchanged` cheap-probe form.)*
- The complete gate set is DEFERRED to the orchestration close (Move 4), which owns the
  once-per-invocation full battery. This phase does not invoke an independent full battery as its
  own criterion. *(Honored: no unscoped `verify-deploy.sh` sweep was run independently by this
  phase; deploy-headless.sh's own built-in post-deploy verification, which is part of landing the
  deploy itself rather than a second independent sweep, passed 43/43.)*

---

## Testing & Validation

- [x] `test-slice-series.sh` covers all five new `reconcile` plan-layer cases and passes.
- [x] A fabricated all-merged plan document is retired by `reconcile`, reported with its path, and
      not re-reported on a second pass.
- [x] A plan with one unlanded slice is left untouched -- the predicate requires every slice, not
      any.
- [x] A malformed plan document is skipped silently; `reconcile` still never refuses.
- [x] STEP 4's lookup excludes a retired document and reports the fact plus the route in the same
      invocation.
- [x] No attach site in `slice.md` writes `landing_mode: "stack"`.
- [x] Gate 5 is clean after Phase 3's redeploy.

## Artifacts & Outputs

- `agent-system/extensions/git/scripts/slice-series.sh` - the spent-plan predicate and
  `reconcile`'s plan layer
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - five new cases
- `agent-system/extensions/git/commands/slice.md` - the lookup conjunct, the named route out,
  re-identification, the `landing_mode` stored-value correction, and the defect-vocabulary
  partition
- A regenerated `.claude/**` deploy tree

## Rollback/Contingency

Each phase commits independently, so a failing phase is reverted by `git revert` of that phase's
own commit without disturbing its predecessors. Phase 1 is the only phase that writes to a
document on disk at runtime (`reconcile`'s `retired` field); that write is additive -- removing the
key restores the prior document exactly, and the Phase 2 lookup conjunct degrades to today's
two-conjunct behavior when the key is absent. Phase 3 is idempotent: a second
`deploy-headless.sh` run reproduces the same tree. If Phase 2's read concludes that the fold
partition cannot be expressed without a `check`-side change, stop and report rather than
allocating an exit code -- D5 is a stated design boundary, and crossing it is the user's call.

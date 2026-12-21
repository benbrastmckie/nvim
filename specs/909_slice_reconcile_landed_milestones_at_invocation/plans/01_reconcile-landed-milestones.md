# Implementation Plan: Task #909

- **Task**: 909 - Reconcile landed slices and milestones when `/slice` starts
- **Status**: [IMPLEMENTING]
- **Effort**: 5.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/909_slice_reconcile_landed_milestones_at_invocation/reports/01_reconcile-landed-milestones.md
- **Artifacts**: plans/01_reconcile-landed-milestones.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light
- **Starting commit**: ca445584769ff6fd1a87d38976cb92dd71b68d5a

## Overview

A new `reconcile` subcommand in `slice-series.sh`, called unconditionally as the first executable
step of `commands/slice.md` STEP 1 ahead of the admission check, brings the slice and milestone
layers up to date before anything reads them. It generalizes the content-based `merged=yes` test
`ss_cmd_status` already computes (so a squash landing counts) from the STEP 6 continue path to
every invocation, and adds the one write nothing performs today: closing a milestone whose slice
has landed and whose current members are all terminal, setting both `progress.status = "closed"`
(what `milestone_maturity_candidate` reads) and `review.state = "merged"` (what
`roadmap-integration.sh`'s file-exit test reads) through `state-write.sh --regen-todo`, whose
existing caller contract chains the roadmap regeneration. The pass writes nothing when nothing is
stale, so the now-unconditional call is free on the common path. Both work phases edit the source
store; a third redeploys and closes.

### Goals & Non-Goals

**Goals**: mark squash-landed slices `merged` on every invocation; close fully-terminal landed
milestones in both fields their two readers consult; regenerate the roadmap through the existing
chain; one report line per change or one nothing-stale line; zero writes and zero mutex cost on
the clean path; a milestone with an open member left open.

**Non-Goals**: goal-grain (`primary_goals[]`) closing — no closing convention exists for goals
anywhere in the codebase and the task names only milestones. The reopen-after-closing asymmetry
(a milestone closed here that later gains a brand-new open member stays excluded from
`milestone_maturity_candidate`, which reads the authored field literally) is recorded as a
follow-up for `/roadmap`, not solved here. No push, no forge write.

Counts and file lists below are hypotheses per the light tier, measured by the implementer at
HEAD rather than at plan time.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: `ss_cmd_reconcile` and its fixture cases [COMPLETED]

**Goal**: The subcommand exists, is dispatched by `ss_main`, and is proven by fixture cases
covering all three DONE WHEN scenarios.

**Tasks**:

- [x] Add `ss_cmd_reconcile`, taking no document-path argument: glob
      `specs/.orchestration/slices/*.json`; degrade-and-skip (never `ss_refuse`) any document that
      fails `ss_load_document` or whose `work_ref`/`target` fail to resolve, per `ss_cmd_status`'s
      never-refuse-on-report philosophy; keep only documents whose resolved work-ref commit equals
      the current one. *(completed)*
- [x] For each kept document, for each slice not already `state == "merged"`: resolve its local
      ref's commit, test `ss_slice_content_matches_target`, and on a match rewrite `state` to
      `merged` using `ss_cmd_defer`'s jq-transform-then-`printf`-write pattern. *(completed)*
- [x] Source `milestone-maturity-lib.sh` and, for every `merged` slice `id` matching a
      `roadmap_milestones[]` entry not already `progress.status == "closed"`, test
      all-members-terminal with `milestone_maturity_done_open` — never a re-expressed
      `["completed","abandoned","expanded"]` literal. *(completed)*
- [x] If the close set is non-empty, issue exactly ONE `state-write.sh --regen-todo` call batching
      every milestone's `.progress.status = "closed"` and
      `.review = {"state": "merged", "updated": $today}` into a single jq filter (one mutex
      acquisition, not N), following `milestone-review-handoff.sh:428-431`'s call shape. *(completed)*
- [x] Print one `SLICE <series_id> <id> marked merged` / `MILESTONE <id> closed` line per change;
      on the all-clean path print exactly one nothing-stale line and perform zero document
      rewrites and zero `state-write.sh` calls. *(completed)*
- [x] Register `reconcile` in `ss_main`'s dispatch and in the usage/help text. *(completed)*
- [x] Extend the test sandbox with a sibling of `install_sct_script` installing `state-write.sh`,
      `roadmap-integration.sh`, `generate-todo.sh`, and `task-lock.sh` from the core extension's
      scripts root; confirm against `install_scripts` what is actually missing rather than
      assuming this list. *(completed: confirmed empirically in a standalone sandbox -- these
      four suffice; generate-todo.sh's own generate-task-order.sh dependency is a non-fatal
      warning path left uninstalled, since state-write.sh only warns and proceeds on that
      failure and the fixtures assert against state.json/ROADMAP.md, never TODO.md)*
- [x] Add cases, seeding `roadmap_milestones`/`active_projects`/`specs/archive/state.json` from
      the `install_milestone_fixture` template extended with a `review` field: (a) a landed slice
      is marked `merged` and its fully-terminal milestone closed, with `specs/ROADMAP.md`
      regenerated and the milestone no longer rendered; (b) a second invocation prints the
      nothing-stale line and leaves both files byte-identical; (c) a milestone with one open
      member stays open though its slice content-matches. *(deviation: altered — wrote a
      dedicated `install_reconcile_milestone_state` helper rather than extending the existing
      `install_milestone_fixture`: that fixture's hardcoded milestone id ("bodytest") and
      member shape (one active, one archived) do not fit the milestone-grain match this
      subcommand needs (slice id == milestone id) or the open-member variant case (c) needs a
      second declared member; reusing it as a base and bolting a `review` field on would also
      have risked the existing body-generation tests that already depend on its exact shape.
      All three DONE WHEN scenarios plus a fourth, malformed/unresolvable-document degrade-and-
      skip case are covered.)*

**Timing**: 4 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-series.sh agent-system/extensions/git/scripts/tests/test-slice-series.sh` covers this phase's declared set — the selector run once over that whole set at plan time returned `test-delivery-cause-report.sh`, `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-suite-selection-dual-copy.sh`, with no unmapped path — and because this is a source-store edit awaiting Phase 3's redeploy, the real pre-redeploy evidence is the direct source-store suite run named in Verification below.

**Scope Hypothesis**: roughly +180 lines in `slice-series.sh` and +120 in the suite, and exactly
the four named core scripts missing from the sandbox. Confirm at HEAD: measure the suite's
pre-change pass total before the first edit, and read `install_scripts` to confirm the missing
set rather than trusting this list.

**Files to modify**:

- `agent-system/extensions/git/scripts/slice-series.sh` - `ss_cmd_reconcile` plus its `ss_main` dispatch entry and usage line
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - the sandbox script-install sibling and the three DONE WHEN cases

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` reports **0 failed** with a pass total at or above the figure measured at the starting commit. The override is required, not optional: the suite resolves `slice-series.sh` `deploy-tree-first`, so an unqualified run here would test the stale deployed copy, not this edit.
- The deployed-versus-source drift gate is **deferred by name to Phase 3**, which redeploys; it cannot pass cleanly while this source-store edit is unlanded in the deployed tree.

---

### Phase 2: STEP 1 wiring and its scoped commit [COMPLETED]

**Goal**: Every `/slice` invocation reconciles before the admission check reads `state.json`, and
commits the two local files only if they actually changed.

**Tasks**:

- [x] Insert, as the first executable step of `commands/slice.md` STEP 1 ahead of the
      admission-check `source`/`batch_admission_integration_branch` block,
      `bash .claude/scripts/slice-series.sh reconcile`, with its output printed verbatim.
      *(completed)*
- [x] Immediately after, gate a single commit on dirtiness, mirroring `commands/todo.md`'s Step
      6.6.4 only-commit-if-dirty guard: if `git status --porcelain -- specs/state.json
      specs/ROADMAP.md` is non-empty, run `git-commit-scoped.sh --message "slice: reconcile
      landed milestones" --session "$session_id" -- specs/state.json specs/ROADMAP.md`. The
      commit lives here, not in `slice-series.sh`, which never calls `git-commit-scoped.sh`.
      *(deviation: altered — `/slice` carries no `$session_id` variable at STEP 1 (it is a
      user-only command with no dispatch session threading); used the literal
      `"sess_slice_reconcile"` instead, matching STEP 4a's/STEP 5's own
      `sess_slice_<series_id>` precedent and its stated rationale (git-commit-scoped.sh needs
      only a non-empty session string for attribution) — this call has no series id yet to
      compose one from, since reconcile runs before any series is resolved)*
- [x] State in the step's prose that the pass is local-only (no push, no forge write) and that
      series documents need no commit because `specs/.orchestration/` is gitignored. *(completed)*
- [x] Confirm the read-only consumers behave as expected against the reconciled state:
      `milestone-maturity-lib.sh`'s `milestone_maturity_candidate` can no longer return a
      closed milestone, and `roadmap-integration.sh`'s render drops it from the file.
      *(completed: confirmed by Phase 1's own fixture (a), which asserts
      `progress.status == "closed"` -- the exact field `milestone_maturity_candidate` filters
      on -- and that the rendered `specs/ROADMAP.md` no longer carries the milestone's title)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md` covers this phase's declared set — the selector run once over that whole set at plan time returned `test-batch-admission-lib.sh`, `test-orchestrate-build-dispatch.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, with no unmapped path — and the real pre-redeploy evidence for this source-store markdown edit is the direct source-store suite run named in Verification below.

**Scope Hypothesis**: the insertion point is ahead of STEP 1's admission-check block (reported
around lines 76-260) and the existing merged-marking in STEP 6 (reported around line 1501) stays
as it is, now redundant-but-harmless rather than removed. Confirm both line regions by reading
the file at HEAD before editing; do not trust these numbers.

**Files to modify**:

- `agent-system/extensions/git/commands/slice.md` - the STEP 1 reconcile call, its printed output, and the dirtiness-gated scoped commit

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` reports **0 failed** (the suite resolves `commands/slice.md` `deploy-tree-first` too, so the override is again the true-read mechanism for this pre-redeploy edit).
- The STEP 1 block names no push, no `gh`, and no remote-writing command.
- The deployed-versus-source drift gate is **deferred by name to Phase 3**.

---

### Phase 3: Redeploy and close [COMPLETED WITH EXCLUSIONS]

**Goal**: The deployed `.claude/**` mirror carries both edits, and the suite is green under its
ordinary non-overridden resolution.

**Tasks**:

- [x] Run `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout` raised to
      600000 per `context/patterns/external-process-wait.md` Rule 1) to regenerate the deployed
      tree. Note the dispatch flagged `core` as already stale at the starting commit, so this run
      also clears a pre-existing divergence that is not this task's own. *(completed)*
- [x] Re-run the suite **without** the `CORE_TEST_SUBJECT_MODE` override — the first run that
      proves the deployed mirror, not only the source store, carries the subcommand and the
      STEP 1 wiring. *(completed: 209 passed, 0 failed)*
- [x] Inspect `git status --short` after the deploy and reconcile whatever derived artifact
      actually moved, rather than only what this plan predicts. *(completed: only
      `.claude-extensions.json` moved, a byte-count-stable key reordering with every extension
      and `integration_branch` still present -- confirmed via `jq`; `index-entries.json` was
      untouched, confirming the Scope Hypothesis)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Scope Hypothesis**: this phase assumes `deploy-headless.sh` regenerates the whole tree and
rewrites `.claude-extensions.json` as a side effect, and that no `index-entries.json`
`line_count` needs reconciling (that file registers `context/**` entries only, and this task
edits no context note). Confirm by inspecting `git status --short` after the run.

**Files to modify**:

- `__WHOLE_TREE__` - whole-tree regeneration claim: this phase invokes `deploy-headless.sh`, an implicit scope claim over the entire deployed tree that no real declared path expresses
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration

**Verification**:

- `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` (unqualified, deployed-copy resolution) reports **0 failed** with a pass total at or above the starting-commit figure. **PASSED**: 209 passed, 0 failed (starting-commit figure: 204).
- `deploy-headless.sh` reports a clean verify result, discharging the deployed-versus-source drift gate deferred by name from Phases 1 and 2. **NOT clean** — see Reasoned Exclusions below (one pre-existing, unrelated finding).
- In-dispatch obligation under `/orchestrate`: `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-series.sh agent-system/extensions/git/scripts/tests/test-slice-series.sh agent-system/extensions/git/commands/slice.md` — the scoped touched-path check over this task's whole touched set — passes. **The complete gate set is deferred to the orchestration close** (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage), not independently run as this phase's own criterion. Under a standalone, non-orchestrated run with no such close to defer to, `bash .claude/scripts/verify-deploy.sh` runs here directly instead. **NOT clean under this dispatch's actual invocation** (`--task-dir`-qualified, per the dispatch's own Batch Gate Deferral directive) — see Reasoned Exclusions below (one pre-existing, unrelated finding).

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `deploy-headless.sh`'s fast-gate shellcheck finding (SC2034, "i appears unused") at `agent-system/extensions/core/scripts/tests/test-recap-session-stop.sh:287` | Pre-existing, unrelated to this task's edit scope (`slice-series.sh`, `test-slice-series.sh`, `commands/slice.md`) — a different extension's test file this task never touches. | `git blame -L 287,287 agent-system/extensions/core/scripts/tests/test-recap-session-stop.sh` attributes the line to commit `db4041285` ("recap: file a session recap outside orchestration"), dated 2026-12-18 -- three days before this task's `909...` starting commit. |
| `verify-touched.sh --task-dir ... <3 touched paths>`'s selected `test-batch-admission-lib.sh` case "(21e) layer 3 issues exactly one git subprocess, regardless of dirty-path count" | Pre-existing, environmental flake unrelated to this task — `batch-admission-lib.sh` is not among this task's edit targets, and the case's own fake-git-wrapper mechanism reproduced correctly (count=1) in a manual, isolated reproduction outside the harness. | Re-ran the identical case against a `git worktree` checked out at the plan's own starting commit (`ca445584769ff6fd1a87d38976cb92dd71b68d5a`), before any of this task's edits existed: the SAME failure reproduced across 3 repeated runs, with similarly large (thousands, not 1) subprocess counts each time, conclusively proving the flake predates and is independent of this task. |

Neither finding names a path this task's own `modified_files` overlaps, and both are recorded
non-fatally via `issue-record.sh` for the once-per-batch close's own attribution. Nothing is
left for a future dispatch of THIS task to pick up.

---

## Testing & Validation

- [ ] A fixture series whose slice content is on the target is marked `merged` and its
      fully-terminal milestone closed by ONE invocation, with `specs/ROADMAP.md` regenerated and
      the milestone no longer rendered.
- [ ] A second invocation prints the nothing-stale line and leaves `specs/state.json` and
      `specs/ROADMAP.md` byte-identical (no write, not merely no net change).
- [ ] A milestone with one open member stays open — `progress.status` unchanged, render
      unchanged — though its slice content-matches the target.
- [ ] A malformed or unresolvable series document is skipped without aborting the rest of the pass.
- [ ] The close sets BOTH `progress.status` and `review.state`; setting one leaves the other
      reader's stale behavior, and the task names both symptoms.
- [ ] `CORE_TEST_SUBJECT_MODE=source-store` suite run is 0 failed at the close of Phases 1 and 2;
      the unqualified run is 0 failed after Phase 3.
- [ ] No deliverable this task writes references a task number outside `specs/**`.

## Rollback/Contingency

Each phase commits separately; reverting the subcommand's commit removes the behavior entirely,
since nothing else calls `reconcile`. If the unconditional STEP 1 call proves too costly in
practice, the narrower fallback is calling it only on the cut path — but that reintroduces the
candidate-resolution symptom, so it is a last resort, not a planned alternative.

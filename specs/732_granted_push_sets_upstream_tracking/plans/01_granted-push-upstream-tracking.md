# Implementation Plan: Task #732

- **Task**: 732 - Granted push sets upstream tracking
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None blocking. Shares `agent-system/extensions/core/scripts/git-push-granted.sh` with task 727 (`not_started`, which MOVES that file into a new git extension) — this record lands first per the dispatch's ordering note. Shares `agent-system/extensions/core/commands/please.md` with task 707, which is `completed`, so no live collision remains.
- **Research Inputs**: specs/732_granted_push_sets_upstream_tracking/reports/01_granted_push_upstream_tracking.md
- **Artifacts**: plans/01_granted-push-upstream-tracking.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The wrapper's tracking call already exists. A post-push `git branch --set-upstream-to` block
landed at `git-push-granted.sh:113-118` in commit `55d30c971` and is already deployed, so the
headline symptom — a granted branch push leaving no upstream — is closed for the ordinary case.
What remains is the part that commit did not address: it silently repoints a branch that tracked
something else, silently swallows its own failure, and carries no test coverage or pre-push
disclosure at all. This plan settles the repoint policy as **repoint and report**, stops the
silent swallow, pins all four of the dispatch's `VERIFY BY` cases in the existing test fixture
family, states the tracking effect in `/please`'s pre-push summary, and redeploys.

### Premise Re-Validation (Carried-Figure Discipline)

Each flagged line from the dispatch's `## Description`, checked against live state rather than
carried forward:

1. **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**"** — CONFIRMED UNCHANGED.
   `.claude-extensions.json` resolves `.extensions.core.source_dir` to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`, and the target file exists there.
2. **"There is no -u / --set-upstream in that file"** — **NO LONGER TRUE.** This is the premise
   that has drifted, and it is the reason this plan's scope is narrower than the dispatch
   anticipates. `agent-system/extensions/core/scripts/git-push-granted.sh:116-118` now reads:

   ```bash
   if [ "${is_tag:-0}" != 1 ] && git show-ref --verify --quiet "refs/heads/${ref}"; then
     git branch --set-upstream-to="${remote}/${ref}" "$ref" >/dev/null 2>&1 || true
   fi
   ```

   `git blame` attributes lines 113-118 to commit `55d30c971`, "core: set the upstream of a
   branch pushed through git-push-granted.sh", authored 2026-11-25 23:48 under session
   `sess_1795679327_76a8e3` — a non-task-scoped, operator-attributed commit that is neither this
   task's own work nor a concurrent sibling's uncommitted edit. It touched that one file, adding
   7 lines. The source store and the deployed `.claude/scripts/git-push-granted.sh` are
   byte-identical, so the change is already live. The research report quotes the pre-commit
   content and is stale on this specific point; every other finding in it still holds.
3. **"The branch/tag discrimination is already available and must be used rather than
   re-derived"** — CONFIRMED UNCHANGED, and the landed block already honors it: `is_tag` gates
   the tracking call, so a tag push sets no tracking. This plan preserves that guard untouched.
4. **"Whether tracking is set by adding -u ... or by a distinct `git branch --set-upstream-to`
   call"** — SETTLED IN THE TREE, not by this plan. The landed block chose the separate-call,
   non-fatal form, which is also what the research report recommended. Decision-point 1 is
   therefore closed by observation; this plan does not reopen it and does not convert the call
   back to an argv `-u`.

### Research Integration

The report's four load-bearing findings all survive the premise drift and are relied on here:

- **Decision-point 4 is settled**: `pg_grant_find_match()` refuses to mint or match a
  `push_branch` grant unless `refs/heads/${ref}` resolves, and `pg_categorical_excluded` blocks
  deletion refspecs, multi-refspec pushes, and `--mirror`/`--all`/`--tags`/`--prune`. No ref form
  reachable through `/please`'s grammar needs a guard beyond `is_tag`. No phase below adds one.
- **`hooks/guard-git-push.sh` needs no change**, because it pattern-matches the literal Bash
  tool-call string and never observes the wrapper's internal `git` subprocess. Confirmed again
  during planning: the hook refused a scratch-fixture `git push` issued directly, exactly as
  designed, while the wrapper's internal call is unaffected.
- **The Item 5 fixture family in `test-guard-git-push.sh` is the right place for the new
  assertions.** `make_push_fixture` already leaves `feature-x` untracked at build time, so the
  "first push creates tracking" case needs no new fixture variant.
- **`please.md` STEP 2's `Display:` block is structurally separate from 707's probe block**, so a
  fifth display line is additive rather than a collision.

One report claim needed correction during planning: the report says the `Tracking:` line can be
"computed from the same `upstream`/`remote_sha`/`local_sha` variables 707's block already
establishes". It cannot, as written — `upstream` is assigned only inside the `remote_exists=0`
branch, and only when no recorded slice base was found, so it is unset on the common
already-exists-on-remote path. Phase 3 therefore adds a small unconditional probe rather than
reusing a conditionally-scoped variable.

### Measured Behaviour the Phases Rest On

Measured during planning in a scratch fixture, with the bare remote populated by fetching *from*
the work repo so that no `git push` was issued and `guard-git-push.sh` stayed satisfied:

| Condition | Measured result |
|-----------|-----------------|
| `refs/remotes/origin/<ref>` present | `--set-upstream-to` exits 0, sets `branch.<ref>.remote=origin` and `branch.<ref>.merge=refs/heads/<ref>`; `git status -sb` prints `## feature-x...origin/feature-x`; `git branch -vv` prints `[origin/feature-x]` |
| `refs/remotes/origin/<ref>` absent (remote has no fetch refspec) | `--set-upstream-to` exits non-zero with `fatal: the requested upstream branch 'origin/feature-x' does not exist` — **fully swallowed** by the landed `>/dev/null 2>&1 \|\| true` |
| Branch already tracks a different ref (`origin/master`) | Repoints to `origin/feature-x` and git itself prints `branch 'feature-x' set up to track 'origin/feature-x'.` on stdout — **also suppressed** by the landed redirection |

The third row is the concrete shape of decision-point 2: git already reports the repoint, and the
landed code is what hides it. The second row is the concrete shape of the report's own stated
risk that a silent swallow "would reintroduce a smaller version of the same problem".

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, and no roadmap phases are
included. `specs/ROADMAP.md` was not read or modified.

## Goals & Non-Goals

**Goals**:

- Settle decision-point 2 as **repoint and report**: the branch pushed is always left tracking
  the ref it was pushed to, and when it previously tracked a *different* ref the change is named
  on stdout rather than hidden.
- Stop the silent swallow: a tracking failure after an already-landed push emits a non-fatal
  warning naming what did not happen, and still exits 0.
- Settle decision-point 3 as **yes**: `/please`'s STEP 2 pre-push summary states the tracking
  effect, since that screen is where the operator confirms the action's exact effect.
- Pin every `VERIFY BY` case in `test-guard-git-push.sh`: first push of a new branch sets
  tracking; a tag push sets none; a `--force-with-lease` push of an already-tracking branch is
  unchanged; a branch already tracking a different ref behaves as decision-point 2 decides.
- Redeploy so the source store and the deployed mirror stay identical.

**Non-Goals**:

- Reopening decision-point 1. The separate-call form is in the tree and stays.
- Any change to grant minting or consumption: `hooks/please-grant.sh`,
  `push-grant-lib.sh`'s mint/verify/consume primitives, `hooks/guard-git-push.sh`, and the
  categorical-exclusion check are all out of scope.
- Any new outward-facing capability. Tracking config is local repository metadata; the refs
  pushed, the remote written to, and the grant consumed are all unchanged.
- Any additional ref-form guard beyond `is_tag` (decision-point 4, settled).
- Touching 707's remote-SHA probe block in `please.md` STEP 2.
- Moving `git-push-granted.sh` into a git extension (task 727's scope).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A further foreign edit lands on `git-push-granted.sh` mid-phase | M | L | Re-read the file immediately before each edit; stage only this task's own hunks with an explicit file list, never a directory or glob add |
| Task 727 moves the file before this lands | M | L | 727 is `not_started`; land this first. If 727 has landed by implement time, re-resolve the file through `.claude-extensions.json` rather than assuming the core path |
| Reporting the repoint on stdout is mistaken for a push-failure signal | M | L | Keep the message on stdout (not stderr) for the success-and-repoint case, prefixed with the script's own `git-push-granted.sh:` label like line 120, and keep stderr reserved for the genuine failure case; exit status stays 0 either way |
| A new non-fatal branch accidentally becomes fatal, violating the consumed-grant invariant | H | L | The tracking block stays strictly after the push-failure check; every new path ends in `exit 0`. Phase 2 asserts wrapper exit 0 in the induced-failure case explicitly |
| `verify-touched.sh` resolves `run-all.sh` from the deployed mirror in preference to the source store, silently testing stale code | H | M | Per the dispatch's own `VERIFY BY` note: redeploy before the gate run, or run suite files directly against the source store. Phase 4 redeploys first, then verifies |
| Sibling task 734 also claims `__WHOLE_TREE__` and regenerates the deployed tree | M | M | Both tasks declare the sentinel, so admission serializes them. Do not run a redeploy concurrently with 734's; treat an unexpected failure outside this task's `file_scope` as possibly 734's in-flight edit |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel. Phases 2 and 3 both depend on Phase 1
because each must describe the policy Phase 1 implements — the tests assert it, and the summary
line announces it.

---

### Phase 1: Settle the repoint and observability policy in the wrapper [COMPLETED]

**Goal**: The landed tracking block becomes explicit about what it did. A repoint away from a
different upstream is named; a tracking failure after a successful push is reported rather than
swallowed; the push path, the `is_tag` guard, and the consumed-grant invariant are untouched.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/git-push-granted.sh` in full immediately
      before editing, per the dispatch's concurrency note, and confirm lines 104-121 still match
      what this plan quotes. *(completed)*
- [x] Before the `--set-upstream-to` call, capture the branch's existing upstream:
      `prior_upstream="$(git rev-parse --abbrev-ref --symbolic-full-name "${ref}@{u}" 2>/dev/null || true)"`.
      This is the same primitive `please.md` STEP 2 already uses, so the codebase keeps one way of
      asking what a branch tracks. *(completed)*
- [x] Replace the `>/dev/null 2>&1 || true` suppression with three explicit outcomes, all of them
      non-fatal:
      - success and `prior_upstream` was empty or already `${remote}/${ref}`: no extra output
        beyond the existing final `pushed ...` line (the ordinary case stays quiet);
      - success and `prior_upstream` was a *different* non-empty value: one stdout line naming
        both the prior and the new upstream, so the repoint is visible;
      - non-zero exit: one stderr line naming the ref, the intended upstream, and the fact that
        the push itself succeeded and the grant is consumed, so the operator can run
        `git branch --set-upstream-to` manually without re-requesting a grant. *(completed)*
- [x] Keep the `is_tag` guard and the `git show-ref --verify --quiet "refs/heads/${ref}"` guard
      exactly as they are. Add no new ref-form guard (decision-point 4 is settled). *(completed)*
- [x] Keep the whole block strictly after the `if ! git "${PUSH_ARGS[@]}"` failure check, and
      leave `PUSH_ARGS` (lines 104-105) and the `exit 2` failure branch byte-identical. Confirm
      the script's final statement is still `exit 0`. *(completed)*
- [x] Extend the script's own header comment block to document the tracking behaviour and the
      repoint-and-report policy, following this file's existing inline-design-rationale
      convention (the report's Context Extension Recommendations section rules out a new
      `context/` file for this). *(completed)*
- [x] Record any deviation, blocker, or unusually smooth result via `issue-record.sh` as it
      arises. *(completed: no deviations)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/git-push-granted.sh`
covers this single-file edit through `test-guard-git-push.sh`, `test-milestone-review-handoff.sh`
and `test-orchestrate-conclusion-roadmap.sh`, the three suites the selector maps this path to.

**Scope Hypothesis**: the edit is hypothesised to be confined to the tracking block at lines
113-118 plus the header comment block, touching no other region. The implementer confirms by
diffing the file against `HEAD` after editing and checking that the `PUSH_ARGS` construction and
the push-failure `exit 2` branch appear in no hunk; if either does, stop and re-scope rather than
committing.

**Commit Mode**: per-substep

**Files to modify**:

- `agent-system/extensions/core/scripts/git-push-granted.sh` - capture the prior upstream, replace
  the output suppression with the three explicit non-fatal outcomes, extend the header comment to
  document the policy

**Verification**:

- Diff read-through confirming the `is_tag` guard, the `show-ref` guard, `PUSH_ARGS`, and the
  push-failure branch are unchanged, and that every new path still reaches `exit 0`.
- `bash -n agent-system/extensions/core/scripts/git-push-granted.sh` parses clean.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/git-push-granted.sh`
  reports green.

---

### Phase 2: Pin the tracking behaviour with tests [COMPLETED]

**Goal**: Every `VERIFY BY` case is asserted mechanically in the existing Item 5 fixture family,
including the repoint case the dispatch requires be "demonstrated either way rather than left
untested" and the induced-failure case proving the push still succeeds.

**Tasks**:

- [x] Add a new-branch case extending the Item 5 success block: after the wrapper call, assert
      `git -C "$repo" config --get branch.feature-x.remote` is `origin` and
      `branch.feature-x.merge` is `refs/heads/feature-x`, and that
      `git -C "$repo" branch -vv` names `[origin/feature-x]`. *(completed)*
- [x] Add a tag-push negative case: invoke the wrapper through its `--tag` path with a matching
      tag grant and assert that neither `branch.<name>.remote` nor `branch.<name>.merge` is set
      for any branch, and that no tag acquires tracking config. *(completed)*
- [x] Add a `--force-with-lease` case over an already-tracking branch, asserting the remote ref
      moves and the tracking config is unchanged from its pre-push value. *(completed)*
- [x] Add the repoint case: create a second branch on the fixture remote, point `feature-x` at it
      with `git branch --set-upstream-to=origin/<other> feature-x`, then run the wrapper and
      assert both that the upstream is now `origin/feature-x` and that the wrapper's output names
      the prior upstream — the positive-observable form, so the report line cannot pass by being
      absent. *(completed)*
- [x] Add the induced-failure case: make the tracking call fail by removing the remote's fetch
      refspec (`git config --unset-all remote.<name>.fetch`) so `refs/remotes/<name>/feature-x`
      is never created, then assert the wrapper still exits 0, the remote ref still moved, and a
      warning naming the ref reached stderr. This is the measured reproduction recorded in the
      Measured Behaviour table above. *(completed)*
- [x] Run the two suites and confirm every new assertion passes and no existing one regresses.
      *(completed: 55 passed, 0 failed via direct source-store run; verify-touched.sh's own
      deployed-mirror run is a pre-redeploy stale-code artifact -- see phase verification notes)*
- [x] Record issues and wins via `issue-record.sh` as they arise. *(completed: no deviations)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-guard-git-push.sh`
covers this single-file edit through `test-guard-git-push.sh` and `test-please-grant.sh`, the two
suites the selector maps this path to.

**Scope Hypothesis**: five new cases are hypothesised to fit inside the existing Item 5 fixture
family using `make_push_fixture` and `mint_grant_in` unchanged, with one new local helper for the
second remote branch and no new fixture function. The implementer confirms by checking that
`make_push_fixture`'s body is unmodified in the final diff; if a new fixture function proves
necessary, note it in the phase's verification notes rather than silently widening the edit.

**Commit Mode**: per-substep

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` - five new assertions in the
  Item 5 fixture family covering first-push tracking, the tag negative case, force-with-lease
  invariance, the repoint report, and the induced tracking failure

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-git-push.sh,test-please-grant.sh`
  passes, with the five new assertions visibly among the passes rather than skipped.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-guard-git-push.sh`
  reports green.
- Each new case fails when the Phase 1 edit is reverted in a scratch copy — confirming the
  assertions actually bind to the new behaviour rather than passing vacuously.

---

### Phase 3: State the tracking effect in /please's pre-push summary [COMPLETED]

**Goal**: The operator confirming a push sees, before confirming, that the branch will be left
tracking the pushed ref — and sees the prior upstream named when it differs.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/commands/please.md` immediately before editing and
      locate STEP 2's probe block and its `Display:` block. *(completed)*
- [x] Add an unconditional upstream probe to STEP 2's bash block, placed so it runs on both the
      `remote_exists=1` and `remote_exists=0` paths. The existing `upstream` assignment cannot be
      reused: it lives inside the `remote_exists=0` branch and only when no recorded slice base
      was found, so it is unset on the common path. Use a distinctly named variable so 707's
      `upstream` is not shadowed or reassigned. *(completed: tracking_is_tag, tracking_prior_upstream, tracking_line)*
- [x] Add one `Tracking:` line to the `Display:` block, below `Commits:`, stating that the branch
      will be set to track `{remote}/{ref}`, naming the prior upstream when one exists and
      differs, and stating that a tag push sets no tracking. *(completed)*
- [x] Leave 707's `git fetch`/`local_sha`/`remote_sha`/`ahead_line` probe logic and the slice-base
      lookup untouched. Confirm in the diff that no line of that block appears in a hunk except
      where the new probe is inserted. *(completed)*
- [x] Introduce no task-number reference and no record-versioning language anywhere in the file
      (`rules/no-task-references-in-deliverables.md`,
      `rules/no-record-versioning-in-deliverables.md`). *(completed: check-task-references.sh clean)*
- [x] Record issues and wins via `issue-record.sh` as they arise. *(completed: recorded the
      gate-3/4 pre-redeploy drift collision as a minor, non-fatal issue)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the selector returns `__FULL_SWEEP__` as its entire output for
`agent-system/extensions/core/commands/please.md`, so no suite covers this file; as a source-store
non-`specs/**` markdown edit the covering check is
`bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
(doc-lint and task-reference lint, with the repository root that holds both a deployed `.claude/`
tree and the source store as `TARGET`), alongside the diff read-through this tier already
prescribes.

**Commit Mode**: per-substep

**Files to modify**:

- `agent-system/extensions/core/commands/please.md` - an unconditional upstream probe in STEP 2's
  bash block and one `Tracking:` line in its `Display:` block

**Verification**:

- Diff read-through confirming the only changed regions are the inserted probe and the new
  `Display:` line, with 707's probe logic and the slice-base lookup intact.
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  reports both gates running (not skipping) and green.
- The probe snippet, run by hand in a scratch repository on both an existing-on-remote branch and
  a brand-new branch, produces a sensible `Tracking:` value in each case rather than an empty
  field.

---

### Phase 4: Redeploy and close [COMPLETED]

**Goal**: The deployed tree matches the source store, and the full gate set observes all of this
task's work.

**Tasks**:

- [x] Confirm no sibling redeploy is in flight. Task 734 also claims `__WHOLE_TREE__`; if its
      work is running, wait rather than regenerating concurrently. *(completed: the sibling
      redeploy had already completed before this phase's work began)*
- [x] Redeploy with the bounded-wait idiom: `timeout 540 bash .claude/scripts/deploy-headless.sh`
      run with a Bash tool timeout of 600000 ms, per
      `context/patterns/external-process-wait.md` Rule 1. *(completed)*
- [x] Confirm `agent-system/extensions/core/scripts/git-push-granted.sh` and
      `agent-system/extensions/core/commands/please.md` are byte-identical to their deployed
      counterparts under `.claude/`, as they were before this task began. *(completed: both
      diff clean against the deployed mirror)*
- [x] Run the scoped touched-path check over this task's own touched paths, now that the mirror is
      fresh — the dispatch's `VERIFY BY` note is explicit that a pre-redeploy gate run silently
      tests stale code. *(completed: verify-touched.sh reports 98 passed, 0 failed across the 4
      selected suites plus the 1 owed free-cost-class fallback)*
- [x] Confirm `scripts/tests/test-please-grant.sh` and `scripts/tests/test-guard-git-push.sh` are
      both clean and that `deploy-headless.sh` reported a clean verify. *(deviation: altered —
      both named suites clean (32 and 55 passed); deploy-headless.sh's verify reported
      RESULT=landed_verify_red on a single, pre-existing, foreign gate-20 context-budget
      collision outside this task's file_scope, deferred to the batch close per the dispatch's
      Batch Gate Deferral directive)*
- [x] Record issues and wins via `issue-record.sh` as they arise. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:

- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree, so this phase
  carries the reserved whole-tree-claim sentinel

**Verification**:

- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  — `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/git-push-granted.sh agent-system/extensions/core/scripts/tests/test-guard-git-push.sh agent-system/extensions/core/commands/please.md`
  — plus an explicit deferral of the complete gate set to the orchestration close
  (`context/contracts/batch-gate-stage.md`), which is where that set is discharged once per
  invocation. This phase does not invoke the full battery independently.
- Under a standalone, non-orchestrated run with no orchestration close to defer to, this phase
  instead runs `bash .claude/scripts/verify-deploy.sh` directly and requires it green.
- `deploy-headless.sh` reports a clean verify, and a source-vs-deployed diff of both edited files
  is empty.

---

## Testing & Validation

- [ ] A first push of a brand-new branch through the wrapper leaves `branch.<name>.remote` and
      `branch.<name>.merge` set, with `git status` reporting the tracking relationship and
      `git branch -vv` showing the upstream.
- [ ] A tag push through the wrapper behaves exactly as before and sets no tracking config.
- [ ] A `--force-with-lease` push of an already-tracking branch behaves exactly as before.
- [ ] A push whose branch already tracks a *different* ref repoints to the pushed ref and names
      the prior upstream in the wrapper's output — demonstrated, not assumed.
- [ ] A tracking call that fails after a successful push leaves the wrapper's exit status 0, the
      remote ref moved, and a warning on stderr.
- [ ] `scripts/tests/test-please-grant.sh` and `scripts/tests/test-guard-git-push.sh` both clean.
- [ ] `deploy-headless.sh` reports a clean verify, run after the source edits rather than before.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/git-push-granted.sh` - repoint-and-report tracking policy,
  non-fatal failure reporting, header documentation
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` - five new assertions
- `agent-system/extensions/core/commands/please.md` - STEP 2 upstream probe and `Tracking:` line
- The regenerated deployed `.claude/` tree
- `specs/732_granted_push_sets_upstream_tracking/summaries/01_granted-push-upstream-tracking-summary.md`
  at completion

## Rollback/Contingency

Every edit is a small, isolated hunk in one of three files, each individually revertable with
`git revert` or a targeted re-edit; no schema, state, or deployed-contract change is involved.
Before any intentional rollback that would otherwise be blocked, take a durable checkpoint with
`bash .claude/scripts/git-snapshot.sh 732 --no-revert` — the `--no-revert` form, since the
reverting default belongs only to a genuine rollback scenario and this working tree is shared with
a concurrent sibling.

If Phase 1's reporting change proves to interact badly with the consumed-grant invariant in a way
the tests expose, the fallback is to keep the prior-upstream capture and the stderr failure
warning while dropping only the stdout repoint line — the failure-reporting half is independently
valuable and does not depend on the repoint-reporting half.

If task 727 lands first and moves `git-push-granted.sh` into a git extension, re-resolve the file
through `.claude-extensions.json` and apply the same hunks at the moved path; nothing in this plan
depends on the file's current location beyond the paths named in each phase's
`Files to modify` block.

# Implementation Plan: Task #937

- **Task**: 937 - Give git-push-granted.sh the push_slice_stack fallback
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/937_give_gitpushgrantedsh_the_push_slice_stack_fallbac/reports/01_push-slice-stack-wrapper-fallback.md
- **Artifacts**: plans/01_push-slice-stack-wrapper-fallback.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Close the wrapper/guard disagreement over the `push_slice_stack` grant class by giving
`scripts/git-push-granted.sh` the third fallback arm `hooks/guard-git-push.sh` already carries,
and by naming `/slice --stack` in the wrapper's non-slice-shaped-ref refusal. The arm is a
structural mirror of the wrapper's existing `push_slice_series` arm, inserted strictly after it,
gated on `ACTION_CLASS = push_branch` and `force = 0`, with the same `target_repo` call-site
split. No library change is needed. New wrapper-path tests land in the existing combined
guard+wrapper test file, and a redeploy makes the fix live in the deployed tree a typed
`/slice --stack` actually reads the wrapper from.

### Research Integration

Both dispatch questions resolved to "no wrapper-side change needed": `pg_categorical_excluded`
has no `push_slice_stack` branch and is called once, before any lookup, under
`ACTION_CLASS = push_branch`; and `push_slice_stack` sits in the same singleton revoke bucket as
`push_branch`, resolved identically by `pg_grant_consume`/`pg_grant_find_match` for both call
sites. Two authoring choices adopted from the report: the new arm carries **no**
`pg_series_id_from_ref` pre-filter (mirroring the guard, whose exact-`REF` match already makes
one redundant), and the refusal gains a line rather than importing the guard-only
`pg_stack_target_matches` dispatcher.

### Premise Re-Validation

All four carried figures were re-read in the source store at `agent-system/extensions/core/` and
are confirmed unchanged: `scripts/git-push-granted.sh` contains zero occurrences of
`push_slice_stack`; `hooks/guard-git-push.sh` carries the rationale comment at 257-263 and the
`pg_grant_consume push_slice_stack` call at 264-268, gated only on `ACTION_CLASS = push_branch`;
the wrapper's only fallback arm is at 173-180 behind a `pg_series_id_from_ref` gate (line 174),
with `pg_categorical_excluded` ahead of every lookup at line 148 and the refusal block at
182-194; the refusal's `else` branch (188-192) names only `/please push`.

One further fact was established because it sets phase ordering: the test file resolves the
wrapper under test as `WRAPPER="$SCRIPT_DIR/../../scripts/git-push-granted.sh"` (line 31) and
copies it into each fixture via `deployify()` (line 226), so run from the source-store tests
directory the suite exercises the **source-store** wrapper directly — no redeploy is needed
before the new tests are meaningful.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context provided in this dispatch.

## Goals & Non-Goals

**Goals**: a live `push_slice_stack` grant becomes spendable through `git-push-granted.sh`,
matching what the guard already admits for a bare `git push`; a non-slice-shaped-ref refusal
names `/slice --stack` alongside `/please push`; the class gains wrapper-path test coverage,
which it has none of today.

**Non-Goals**: no documentation change (`commands/slice.md` STEP 6 item 6 stays accurate once
the arm lands); no wrapper/guard parity audit of `git_command` or `task_status_write`; no change
to `push-grant-lib.sh`, `guard-git-push.sh`, or `please-grant.sh`; no use of
`pg_stack_target_matches` in the wrapper.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| New arm inserted before the `push_slice_series` arm, changing an existing lookup | H | L | Insert strictly after that arm's closing `fi` and before the refusal block |
| `pg_categorical_excluded` call moved or re-gated | H | L | Do not touch that call or its argument vector; it stays unconditional and ahead of every lookup |
| Redeploy sweeps in unrelated uncommitted source-store edits | M | M | Four unrelated source-store paths are already modified; never stage them in this task's commits. Deploy regenerates from the source store as designed; commit scope stays this task's own files |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: Add the push_slice_stack fallback arm and extend the refusal message [COMPLETED]

**Goal**: the wrapper tries `push_slice_stack` after both existing lookups fail, and its
non-slice-shaped-ref refusal names `/slice --stack`.

**Tasks**:
- [x] Insert the new arm immediately after the `push_slice_series` block's closing `fi` and
      before the `if [ "$CONSUME_OK" -ne 1 ]; then` refusal block, gated on
      `[ "$CONSUME_OK" -ne 1 ] && [ "$ACTION_CLASS" = "push_branch" ] && [ "$force" = "0" ]`,
      with no `pg_series_id_from_ref` pre-filter, and with the `target_repo` / bare
      `pg_grant_consume push_slice_stack ...` branch split the file's two existing consume call
      sites already use. *(completed)*
- [x] Add a header comment above the new arm carrying the same rationale as the guard's: an
      ordinary non-slice-shaped landing-line ref, tried only after both prior lookups fail so
      neither's matching behaviour changes, and a bound `FORCE` always `"0"` at mint time so no
      force form can match. *(completed)*
- [x] Extend the refusal's `else` arm to name `/slice --stack` as the mint path for a
      stack-landing push alongside the existing `/please push ${remote} ${ref}` line, retaining
      that line's `--force-with-lease` and `--repo-dir` conditional fragments unchanged. The new
      line needs no `target_repo` branching. *(completed)*
- [x] Leave the `pg_categorical_excluded` call and its argument vector untouched. *(completed: verified unchanged at call site)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-git-push.sh,test-milestone-review-handoff.sh,test-orchestrate-conclusion-roadmap.sh,test-please-grant.sh,test-slice-series.sh` covers every suite the selector maps this phase's declared path to, run against the source store because the deployed mirror does not yet carry this edit.

**Scope Hypothesis**: one file, two edits, roughly 10-12 inserted lines for the arm plus its
comment and one added line in the refusal `else` branch; confirm at HEAD by re-reading the
`push_slice_series` block and the refusal block before editing, since the line numbers in Premise
Re-Validation are plan-time reads.

**Files to modify**:
- `agent-system/extensions/core/scripts/git-push-granted.sh` - add the third fallback arm and extend the refusal `else` branch

**Verification**:
- `bash -n agent-system/extensions/core/scripts/git-push-granted.sh` parses clean.
- The selector-named suites above pass against the source store (no regression in either
  existing lookup).
- `grep -n 'push_slice_stack'` on that file shows the new arm after the `push_slice_series`
  block and before the refusal block.

---

### Phase 2: Add wrapper-path test coverage for push_slice_stack [COMPLETED]

**Goal**: the test file exercises the class through the wrapper, which it never does today.

**Tasks**:
- [x] Add a block after the existing guard-path `push_slice_stack` block, mirroring its cases but
      driving `bash .claude/scripts/git-push-granted.sh` inside a `deployify()`-built fixture
      instead of `run_hook_in`: one non-force push of the bound branch admitted and the grant
      consumed, with a second wrapper invocation refused (exit 2). *(completed)*
- [x] Add the force-form case: `--force-with-lease` refused through the wrapper, grant still live. *(completed)*
- [x] Add the wrong-branch case: a push of any other branch refused through the wrapper, grant
      still live. *(completed)*
- [x] Add the refusal-message assertion: with no live grant and a non-slice-shaped ref, wrapper
      stderr names both `/slice --stack` and `/please push`. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-gh-write.sh,test-guard-git-push.sh,test-please-grant.sh,test-push-grant-consume-once.sh,test-validate-artifact.sh` covers every suite the selector maps this phase's declared path to, and the edit is confined to that one test file.

**Scope Hypothesis**: four new assertions in one new block in one file; confirm at HEAD by
re-reading the existing guard-path `push_slice_stack` block and the `mint_grant_in` /
`deployify` helper signatures before writing, rather than assuming plan-time line numbers.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` - add a wrapper-path push_slice_stack block

**Verification**:
- The selector-named suites above pass against the source store, with the new assertions
  reported as passes rather than skips.
- The new block's second-invocation case genuinely fails absent Phase 1's arm (confirm by
  reasoning against the Phase 1 diff, not by reverting it).

---

### Phase 3: Redeploy and close verification [COMPLETED]

**Goal**: the deployed `.claude/` tree carries the fix, so a typed `/slice --stack` reads a
wrapper that can spend its own grant.

**Tasks**:
- [x] Run `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout` parameter
      raised to 600000), per the dispatch's deploy-freshness remedy and
      `context/patterns/external-process-wait.md` Rule 1. *(completed: RESULT=landed_verify_clean, 43 checks, 0 failures)*
- [x] Confirm the deployed wrapper mirror now contains `push_slice_stack`, i.e. it matches the
      source store. *(completed: diff -q against both source-store files reported no differences)*
- [x] Record the deploy's own RESULT= marker rather than launching a second standalone
      full-battery run to re-diagnose any finding it reports. *(completed: RESULT=landed_verify_clean recorded; no standalone full battery launched)*

**Timing**: 0.25 hours

**Depends on**: 2

**Verification Tier**: full

**Scope Hypothesis**: the deploy regenerates the whole tree, so the only deployed mirrors this
task itself authored changes in are those of the two source files above; confirm by diffing the
deployed copies against the source-store files after the run. The dispatch reports core, git and
lean all stale before this task began, so other extensions' pending content lands too — expected,
not this task's own change.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree

**Verification**:
- The deploy reports its own RESULT= marker, and the deployed-vs-source drift gate for `core` is
  clean for the two files this task touched.
- Under `/orchestrate`, this phase's in-dispatch obligation is the scoped touched-path check over
  this task's declared paths plus explicit deferral of the complete gate set to the orchestration
  close; it does not invoke an independent full battery as its own criterion.

## Testing & Validation

- [ ] A live `push_slice_stack` grant for `origin integration/dev` is spent by
      `git-push-granted.sh --remote origin --ref integration/dev`, turning the dispatch's
      observed failure into a pass.
- [ ] A second invocation after that consume is refused (exit 2) — the grant is single-use.
- [ ] Force forms are still refused for this class, grant still live.
- [ ] A push of any branch other than the bound one is refused, grant still live.
- [ ] A slice-shaped ref with no live grant still names `/slice --pr` only (the `if` arm is
      unchanged); a non-slice-shaped ref names both `/slice --stack` and `/please push`.
- [ ] The selector-named suites for each phase pass against the source store.

## Artifacts & Outputs

- Modified `agent-system/extensions/core/scripts/git-push-granted.sh`
- Modified `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh`
- Regenerated deployed `.claude/` tree

## Rollback/Contingency

Both source edits are additive and confined to two files; `git checkout` of those two
source-store paths (after a `git-snapshot.sh 937 --no-revert` checkpoint if the tree is dirty)
restores the prior behaviour, and a subsequent `deploy-headless.sh` run propagates the revert to
the deployed mirror. No library, grant-minting, or guard behaviour is altered, so a revert cannot
strand a live grant in a worse state than the status quo this task fixes.

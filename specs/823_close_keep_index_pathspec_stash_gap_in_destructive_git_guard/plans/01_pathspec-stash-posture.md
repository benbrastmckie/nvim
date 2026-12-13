# Implementation Plan: Task #823

- **Task**: 823 - Close keep-index pathspec stash gap in destructive-git guard
- **Status**: [IMPLEMENTING]
- **Effort**: 2.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/823_close_keep_index_pathspec_stash_gap_in_destructive_git_guard/reports/01_keep-index-pathspec-stash-gap.md
- **Artifacts**: plans/01_pathspec-stash-posture.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Adopt **Option (a)**: `guard-destructive-git.sh`'s `stash_revert` detector blocks `git stash push`
with a pathspec on a dirty tree — with or without `--keep-index` — keeping
`DESTRUCTIVE_ACTION_CLASS="stash_revert"` so the snapshot and grant exemptions release it with no
new wiring. The rule text moves the form out of "Not blocked" and says what it discards; the full
posture argument lands in the non-eager narrative file.

**Reason.** The hazard is the pathspec stash push itself, not the flag. The research's direct git
experiment showed that for a path with only *unstaged* edits — the measured incident's shape — the
flagless and `--keep-index` forms both revert the file to HEAD; `--keep-index` changes the outcome
only for an already-staged path, where it *preserves* content. A fix keyed to the flag therefore
closes one spelling and leaves the mechanically identical one open. Blocking the pathspec form is
also not a widening in kind: every sibling predicate in this hook is tree-level, not path-level
(`git checkout -- <clean-path>` on a tree dirty elsewhere already blocks), so this joins them
without introducing a second granularity. No sanctioned consumer dies — the repository-wide grep
found no script, hook, or rule invoking the form; the only recorded uses are three self-corrected
near-misses and one archived memory candidate recommending the technique forward. The guard's
stderr already names the non-destructive alternatives (`git show HEAD:<path>`,
`git diff HEAD -- <path>`) that serve the comparison use case behind every recorded incident, and
`git-snapshot.sh --no-revert` covers a genuinely wanted stash.

**Rejected alternatives, on their own merits.**
- *Block only `--keep-index`.* Smallest diff; leaves the tested pathspec exemption untouched.
  Rejected because its premise — that `--keep-index` is what makes the revert surprising — is
  false for the unstaged-edit case: the flag is inert there. It would block
  `git stash push --keep-index -- f.py` and permit `git stash push -- f.py`, which discards the
  same content, leaving a distinction a future reader cannot re-derive.
- *A path-content-aware predicate* (block only when the named path carries content the push would
  discard). The most precise option, and it would preserve the one case where `--keep-index` is
  protective. Rejected on cost and shape: it needs pathspec resolution (globs, magic pathspecs)
  plus a `git diff` call inside a hook that runs on every Bash call, and it introduces path-level
  granularity into a tree-level hook. The case it preserves is rare and already reachable through
  the snapshot exemption.
- *Fix only the rule text.* Zero mechanical risk, zero workflow cost. Rejected because prose has
  already been measured failing as a control here: three independent incident-log entries record
  agents reaching for this command while the rule said what it says today.

**Carried research facts** (light tier — not re-verified here): no sanctioned `--keep-index`
pathspec consumer; the plain pathspec form has a reviewed rationale and dedicated tests;
`--keep-index` does not alter the revert for an unstaged edit. One research-flagged risk is
retired by code read instead: the provenance suite's `drive_bash_call` fires the hook without
inspecting its verdict and runs the command via `eval` regardless, so its pathspec-push fixtures
survive. Phase 1 confirms that by run.

**Non-goals**: any change to `pop`/`apply`/`list`/`show`/`branch`/`create`/`store` handling or to
the already-blocking whole-tree arm; redeploying the `.claude/` mirror; retiring the archived
memory candidate that recommends the pattern (a research-flagged loose end, out of scope).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Gate 20 eager-load budget fires — `rules/git-workflow.md` is eager-loaded with thin recorded slack | M | M | Make the rule edit a bullet MOVE between existing lists, net delta near zero; argument goes in the non-eager narrative. Trim before any baseline move; a move appends a dated derivation paragraph |
| Another suite shells a pathspec stash push and now hits exit 2 | M | L | Phase 1 runs all 12 selector-named suites, not just the guard's own |
| Over-blocking a pathspec push on a clean tree | M | L | Phase 1 adds a clean-tree allow-case and a grant-release case |
| Sibling task 819 is live on this tree this cycle | M | L | Re-read each file immediately before editing; stage only this task's hunks; never `git-snapshot.sh` in reverting mode |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Block the Pathspec Form and Prove It by Run [COMPLETED]

**Goal**: The predicate blocks a pathspec-bearing `git stash push` on a dirty tree under the
existing `stash_revert` class, shown by runs for both the newly-blocked and still-permitted forms.

**Tasks**:
- [x] Re-read the `stash_revert` detector region immediately before editing (819 is live). *(completed)*
- [x] In the `push)` arm, replace the `stash_has_path_after_sep` fall-through so a pathspec-bearing
      push sets `MATCHED=1` with a pathspec-specific `REASON` naming the working-tree discard for
      the named paths and the non-destructive alternatives. Keep
      `DESTRUCTIVE_ACTION_CLASS="stash_revert"` — that label is what makes the snapshot and grant
      exemptions apply with no new wiring. *(completed)*
- [x] Leave the empty-separator case, the bare/whole-tree arm, and the
      `list|show|pop|apply|branch|drop|clear|create|store` fall-through untouched. *(completed)*
- [x] Rewrite the detector's inline rationale comment to state the current posture and its reason
      on its own merits — no "previously permitted"/"no longer" framing
      (`rules/no-record-versioning-in-deliverables.md`). *(completed)*
- [x] In the suite, flip the two pathspec `assert_allowed_dirty` cases to `assert_blocked_dirty`. *(completed)*
- [x] Add `assert_blocked_dirty` for the incident's literal command
      (`git stash push --keep-index -- import_history.py`) and a flag-mixed multi-file form
      (`git stash push --keep-index -u -- a.txt b.txt`). *(completed)*
- [x] Add the no-over-block cases: the same command exits 0 on a CLEAN tree, and a `stash_revert`
      grant releases the pathspec block once and is consumed — mirroring the existing
      `stash_revert` grant test's shape rather than a new harness. *(completed)*
- [x] Confirm by run that the provenance fixtures need no change, recording the reason. *(completed: test-record-stash-provenance.sh's own $HOOK is record-stash-provenance.sh, the PostToolUse writer, never guard-destructive-git.sh -- confirmed by reading the suite header; it never drives the PreToolUse blocker this phase changed, so it is unaffected by construction)*
- [x] Run the selected suites and read the verdict. *(completed: 11/11 named suites pass; test-guard-destructive-git.sh 112/112 cases pass including all new blocked/allowed/grant-release cases)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-guard-destructive-git.sh,test-record-stash-provenance.sh,test-git-snapshot.sh,test-please-grant.sh,test-detect-noop-bash.sh,test-guard-git-push.sh,test-lint-hook-registration-paths.sh,test-deploy-propagation.sh,test-deploy-orphans.sh,test-subagent-postflight-marker.sh,test-validate-bounded-waiter.sh`
is the `suite_selection_select` output over this phase's whole declared path set and covers every
suite exercising this hook or shelling a stash command through it (the source-store corpus
additionally returns one newly-added suite absent from the deployed corpus; re-measure the
selector at HEAD and run whatever it returns there).

**Scope Hypothesis**: exactly two existing `assert_allowed_dirty` pathspec assertions flip, and no
file outside this phase's two declared paths needs an edit. Confirm at HEAD by grepping the suite
for `stash_revert allow` and by the suite run — not by trusting these figures.

**Files to modify**:
- `agent-system/extensions/core/hooks/guard-destructive-git.sh` - pathspec `push` arm blocks, with
  a pathspec-specific REASON; inline rationale comment rewritten
- `agent-system/extensions/core/scripts/tests/test-guard-destructive-git.sh` - two assertions
  flipped; `--keep-index` blocked cases; clean-tree and grant-release allow cases

**Verification**:
- The 12-suite source-store run above exits 0. The source-store `run-all.sh` is named
  deliberately, not `verify-touched.sh`: the latter runs the DEPLOYED `.claude/` mirror's suites
  first, which still carry the pre-change hook until the owner's next deploy, so it would prove
  nothing about this edit.
- `git stash push --keep-index -- <path>` exits 2 on a dirty tree; exits 0 on a clean tree; and
  exits 0 once under a `stash_revert` grant.

---

### Phase 2: Record the Posture in the Rule and the Narrative [COMPLETED]

**Goal**: The rule text stops describing a content-discarding command as unblocked, the posture
and rejected alternatives are recorded durably in the non-eager narrative, and that file's
registration stays accurate.

**Tasks**:
- [x] Re-read both markdown files immediately before editing. *(completed)*
- [x] In `rules/git-workflow.md`, move `git stash push -- <pathspec>` out of **Not blocked** into
      **Forbidden on a dirty tree**, phrased so it states that it discards working-tree content for
      the named paths and that `--keep-index` does not change that for an unstaged edit. Leave the
      other Not-blocked members (`git restore --staged <path>`, non-forced `checkout`/`switch`,
      session-owned `pop`/`apply`) intact. *(completed)*
- [x] Keep that file's net byte delta near zero — it is eager-loaded and Gate 20's slack is thin.
      A bullet move plus one short clause, not a new paragraph. *(completed: +81 B net; Gate 20
      measured 78,849 B against the 79,900 B baseline, 1,051 B of margin remaining -- no trim or
      baseline move needed)*
- [x] In `context/standards/git-workflow-narrative.md`, rewrite the pathspec-stash verdict region
      to state the adopted posture with its reason and all three rejected alternatives argued on
      their own merits, with no draft-history framing. *(completed)*
- [x] Review that file's two registration descriptions against the rewritten content and record a
      stated conclusion on each: the `index-entries.json` entry's `summary` (whether a posture
      change inside an already-named topic needs a summary edit), and core's `README.md` (confirm
      it carries no row for this file — the research grep found none — and record that, rather
      than assuming it). *(completed: summary needs no edit -- the posture change is a content
      revision within the file's already-named "git-workflow" topic and existing "Bare git stash
      Incident and Full Detail" section, not a new topic; confirmed by grep that
      agent-system/extensions/core/README.md carries no row for this file, matching the research's
      own finding)*
- [x] Refresh that entry's `line_count` via `generate-context-line-counts.sh`; the recorded value
      moves whenever the file's length does. *(deviation: altered — generate-context-line-counts.sh
      itself must run from a deployed scripts/ tree and so cannot run pre-deploy; set directly to
      425, the file's measured `wc -l`, then confirmed by deploy-headless.sh's own internal
      generate-context-line-counts.sh --write pass and by test-generate-context-line-counts.sh
      and test-index-entries-schema.sh both passing in the Phase 2 scoped verification run)*
- [x] If Gate 20 fires, trim the rule text first. Only if no trim remains, move
      `eager_load.baseline_bytes` in `orchestrator-context-budget.json`, appending a dated
      derivation paragraph without rewriting an existing one, and never touching the per-file
      `ceiling_bytes` entries, which are independently moved. *(completed: Gate 20 did not fire --
      confirmed green at 78,849 B / 79,900 B baseline by deploy-headless.sh's own internal
      verify-deploy.sh run; no contingency action needed)*
- [x] Run the final verification below. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: full

**Scope Hypothesis**: `index-entries.json`'s `line_count` for
`standards/git-workflow-narrative.md` moves (recorded as 397 at plan time), and
`orchestrator-context-budget.json` needs no edit. Both are hypotheses: measure the line count at
HEAD with the generator or `wc -l`, and the budget by the gate's own run.

**Files to modify**:
- `agent-system/extensions/core/rules/git-workflow.md` - the pathspec-stash bullet moves lists and
  says what it discards
- `agent-system/extensions/core/context/standards/git-workflow-narrative.md` - the pathspec-stash
  verdict region states the adopted posture and the rejected alternatives
- `agent-system/extensions/core/index-entries.json` - `line_count` refreshed; `summary` reviewed
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - contingency
  only, if Gate 20 fires and no trim remains

**Verification**:
- Under `/orchestrate`, this phase's in-dispatch obligation is the scoped touched-path check over
  its four declared paths plus explicit deferral of the complete gate set
  (`bash agent-system/extensions/core/scripts/verify-deploy.sh`) to the orchestration close. Run
  standalone, run that complete set directly here instead.
- `rules/git-workflow.md`'s Not-blocked list no longer names a command that discards uncommitted
  working-tree content.
- Both registration descriptions have a recorded conclusion, not an assumption.
- No clean pass is claimed on any deployed-vs-source drift check: no phase here regenerates the
  deployed tree.

## Testing & Validation

- [x] The 12-suite source-store run from Phase 1 exits 0. *(completed: the dispatch's own named
      list resolved to 11 suites, de-duplicated; `run-all.sh --only ...` exits 0, 11/11 pass)*
- [x] `git stash push --keep-index -- <path>` exits 2 on a dirty tree, by run. *(completed)*
- [x] The same command exits 0 on a clean tree, and once under a `stash_revert` grant. *(completed)*
- [x] `test-record-stash-provenance.sh` passes unmodified. *(completed: confirmed unmodified and
      passing; also confirmed by code read that its own `$HOOK` resolves to
      `record-stash-provenance.sh`, never `guard-destructive-git.sh`, so it was never exposed to
      this phase's predicate change in the first place)*
- [x] Phase 2's scoped touched-path check is green and the complete gate set deferred by name.
      *(completed, baseline-relative: `verify-touched.sh --task-dir ... <3 touched paths>`
      resolved 13 suites, 12/13 passing; the sole failure, `test-manifest-scripts-sync.sh`, is
      attributable to a concurrent sibling's pre-existing uncommitted manifest.json/
      test-validate-load-generator.sh work on this shared tree -- confirmed by running it
      standalone with an identical failure, and by `git log`/`git status` showing this task never
      touched any of the implicated files; recorded via issue-record.sh. The complete gate set
      (`verify-deploy.sh`) was additionally run in full as part of this phase's own
      `deploy-headless.sh` call (required by the Deploy Ordering directive) and passed 43/43 --
      not a deferral in this case, since the source-store edits needed a redeploy of their own
      regardless of the batch-level close)*

## Artifacts & Outputs

- The amended guard hook and its extended suite.
- The amended rule text and narrative verdict region.
- A refreshed `index-entries.json` line count with a stated conclusion on the entry's summary.
- A completion summary recording the adopted posture and the three rejected alternatives.

## Rollback/Contingency

Both phases are small text edits with per-phase commits; reverting either restores prior behavior
with no migration. The running session keeps using the deployed `.claude/` mirror's hook until the
owner's next deploy or `[Reload All]`, so a source-store regression cannot break the live session
before then — and symmetrically the new block does not take effect until then. If Gate 20 proves
unresolvable by trimming and a baseline move is judged out of scope, Phase 2's narrative and
`index-entries.json` edits still stand; only the rule-text bullet move would need deferring, and
that should be reported as an exclusion rather than widening scope.

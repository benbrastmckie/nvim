# Implementation Plan: Task #840

- **Task**: 840 - Replace /please's closed grant grammar with one open class covering any git subcommand
- **Status**: [IMPLEMENTING]
- **Effort**: 14 hours
- **Dependencies**: None
- **Research Inputs**: None (no research report this round; `route_verdict.verdict = phased_plan` recorded in `specs/state.json`)
- **Artifacts**: plans/01_please-open-git-grammar.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: `967f2ed87a9cb1b751764df647d51404659b20eb`

## Overview

Four builds land in order on one shared set of security-bearing grant files. The grant store's
root resolution is settled first (it is read by every consumer and is the precondition for
"mint and consume agree"), then the open `git_command` class replaces the closed push/destructive
grammar, then the `gh`-side merge and remote-write classes, then the prohibition and relay text
that describe the built forms, then one redeploy phase that makes every edit live and discharges
the live demonstrations the DONE WHEN bar names.

The owner ruling fixes the design: FULLY OPEN. A closed grammar made a misread command
unauthorizable by construction; the open class moves that whole burden onto the confirmation
step, so the verbatim echo is the only remaining check and must show the exact argv that
executes. Two things are deliberately NOT opened by it: the never-list (enforced before mint, not
only in the command body) and the two tamper guards.

### Research Integration

No research report was produced this round. The stored `route_verdict` records why: the design is
fixed by a recorded owner ruling and the edit sites are named, but four builds share
security-bearing grant files and need ordered phases with their own suites. The task description
itself carries the defect, the ruling, the edit targets, the build list, and the acceptance bar;
the remaining unknowns were resolved by direct reads of the five enforcement files during
planning and are recorded as measured facts below.

Measured at plan time, against the starting commit above:

- Gates 3 (doc-lint) and 5 (manifest parity + content-hash equality) are the two gates whose
  `input_corpus` in `scripts/gate-registry.data` names both `@extensions` and `.claude`. Both were
  measured **GREEN** at `967f2ed87` via
  `bash .claude/scripts/verify-deploy.sh --only-gate 3,5 /home/benjamin/.config/nvim`
  (`PASS -- 3 check(s), 0 failure(s)`), notwithstanding the dispatch's deploy-freshness note
  reporting `core` as stale. Phases 1-4 therefore do **not** inherit a red baseline on those two
  gates; they turn them red by committing correct-but-undeployed source-store edits, and defer
  them by name to Phase 5.
- `test-please-grant.sh`, `test-guard-git-push.sh` and `test-guard-destructive-git.sh` all resolve
  their subject via `common_test_resolve_subject ... deploy-tree-first`, i.e. they exercise the
  **deployed** `.claude/hooks/*` copy whenever one exists. A source-store-only edit is invisible to
  them until a redeploy. `CORE_TEST_SUBJECT_MODE=source-store` (documented in
  `scripts/lib/common.sh`'s MODE VOCABULARY / ENVIRONMENT OVERRIDE paragraphs, and never
  overriding a caller's hard-selected `deployed`/`source-store`) is the sanctioned pre-redeploy
  true-read mechanism, and is what Phases 1-3 declare.
- `agent-system/extensions/core/hooks/guard-gh-write.sh` has **no mapped suite** today: it is
  returned by `suite_selection_unmapped` over the task's whole declared path set. That is why
  Phase 3 creates one rather than extending an existing one.
- `pg_grant_dir()` (`push-grant-lib.sh:120-122`) returns `${PUSH_GRANT_DIR:-specs/.push-grant}`,
  CWD-relative by deliberate design, with the rationale stated in that file's own CONTRACT header
  and re-stated at `git-push-granted.sh:94-99`. The single-root change in Phase 1 therefore has to
  preserve the fixture-isolation property that rationale protects, not discard it.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`specs/ROADMAP.md` was not provided as a `roadmap_path` input for this dispatch and was not
consulted. No roadmap item is claimed or advanced by this plan; `roadmap_flag` is not set, so no
phase regenerates the roadmap (it is re-rendered automatically wherever `specs/TODO.md` is).

## Goals & Non-Goals

**Goals**:

- One open grant class covering any git subcommand, minted single-use and HMAC-signed, bound to
  the exact argv that will execute.
- The never-list enforced **before mint**, in `please-grant.sh`, not only in `/please`'s command
  body.
- The authorizable-command list written down, each entry with its refusal reason.
- The `guard-destructive-git.sh` interaction settled form by form: for every form that hook
  refuses, a stated verdict on whether an open-class grant reaches it.
- A `merge` grant bound to pull-request number, head SHA and merge method, with `--admin`
  grantable only when the sole unmet requirement is an approval the author cannot self-supply,
  checked at execution time.
- Four further remote-write operations reachable by grant: base retarget, delete a merged remote
  branch, close without merging, approve.
- Grant-store root resolution that makes mint and consume agree from a nested package repository.
- `pr-prohibition.md` naming merging among its prohibited operations, with command spellings and
  the scoped exception, describing what was built.

**Non-Goals**:

- Reworking the `GIT_T` / `git -C` push-targeting mechanism. It is settled; Phase 1 adds one
  documentation line beside it and changes no behaviour there.
- Weakening either tamper guard. `guard-git-push.sh` Responsibility B (writes to the grant store
  or key path) and `guard-gh-write.sh` Responsibility B (mutating an already-published review or
  comment) stay unconditional and stay unreachable by any grant, including the open class.
- Weakening the existing grammar assertions in the suites to make a new form pass.
- Opening a non-git channel. The open class covers git subcommands; `gh`-side operations get their
  own named classes in Phase 3 precisely so the open class does not become a general
  outward-write hatch.
- Making `/please` invocable by an agent. It stays user-only, with the mint path a
  `UserPromptSubmit` hook whose prefix check stays startswith-anchored.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Widening the grant KV schema (an ARGV field) fails every pre-existing grant closed at verify time, exactly as the TARGET_REPO widening did | M | H | Intended and documented, not a regression: `pg_grant_verify` requires every field exactly once. Phase 2 states it in the same place that header already states it for TARGET_REPO, and declares `atomic-batch` so mint and verify never sit committed in disagreement |
| An open class that reaches the over-staging detectors turns `git add -A` into a one-prompt action | H | M | The owner ruling is fully open, so the detectors ARE reachable; the compensating control is the verbatim echo plus mandatory `AskUserQuestion`. Phase 2 settles this form by form and writes each verdict down rather than leaving it implicit |
| The argv the echo shows diverges from the argv that executes (quoting, word-splitting, a shell wrapper) | H | M | The grant binds the exact argv; Phase 5 demonstrates equality directly rather than asserting it, and Phase 2's consumption check compares the executing command against the grant's stored ARGV rather than re-parsing it |
| Anchoring `pg_grant_dir()` to one root breaks the fixture-isolation property its CWD-relative design protects | M | M | Phase 1 keeps `PUSH_GRANT_DIR` as the override and anchors only the default; the three affected suites are run under both `PUSH_GRANT_DIR` set and unset |
| A pre-redeploy suite run reads the stale deployed hook and reports green on logic that was never exercised | H | H | Phases 1-3 declare `CORE_TEST_SUBJECT_MODE=source-store` explicitly and Phase 5 re-runs the same suites with it unset |
| `gh_review` already reaches `approve`, making one of the four new remote-write forms redundant | L | M | Phase 3's first step is to determine this and record the answer either way, rather than adding a class that duplicates an existing one |
| The `--admin` execution-time check mis-reads "the sole unmet requirement is an approval the author cannot self-supply" and grants `--admin` too readily | H | M | The check runs at execution time against live API state, fails closed on any unresolvable requirement, and is covered by its own suite case in Phase 3 |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

Phases within the same wave can execute in parallel. Every wave here holds exactly one phase:
Phases 1, 2 and 3 all edit `push-grant-lib.sh` (a hard file-territory conflict), Phase 4's text
must describe forms Phase 3 has already built, and Phase 5 cannot redeploy edits that have not
landed.

---

### Phase 1: Single-Root Grant-Store Resolution [COMPLETED]

**Goal**: `pg_grant_dir()` resolves the grant store from one root, so a mint performed in the
invocation repository and a consume attempted from a nested package repository agree on which
store to read.

**Tasks**:

- [x] Re-derive the current call sites of `pg_grant_dir()` and `pg_key_path()` before editing;
      confirm the set against the files named in `Files to modify` rather than against this
      plan's own count. *(completed: `grep -rn` found direct calls only inside push-grant-lib.sh
      itself, guard-git-push.sh, and comments in git-push-granted.sh -- the other three
      "consumers" the plan names reach pg_grant_dir() indirectly via higher-level functions)*
- [x] Change `pg_grant_dir()`'s DEFAULT to resolve against a single root instead of the bare
      CWD-relative `specs/.push-grant`. Keep `PUSH_GRANT_DIR` as the override untouched -- it is
      what the three suites rely on for fixture isolation, and the CONTRACT header's rationale
      for CWD-relativity applies to the override path, not to the default. *(completed: new
      `pg_project_root()` anchors via `git -C "$PG_LIB_DIR" rev-parse --show-toplevel`, with a
      `PUSH_GRANT_PROJECT_ROOT` test-only override and a `common_repo_root` non-git fallback)*
- [x] Update `push-grant-lib.sh`'s CONTRACT header paragraph that currently asserts "Every path
      this library touches is CWD-RELATIVE" so it states the new default and the retained
      override, rather than leaving a header that contradicts the code. *(completed)*
- [x] Reconcile `git-push-granted.sh`'s `cd "$PROJECT_ROOT"` block and its "Keep this
      unconditional" comment (lines 94-99) with the new resolution: the `cd` may become
      unnecessary for store siting, but it must not be removed without stating what now sites the
      store. Do not rework `GIT_T` / `git -C`. *(completed: `cd` kept, comment rewritten to state
      store-siting no longer needs it but the PUSH_GRANT_DIR-override and bare-git-call reasons
      still do)*
- [x] Add one documentation line to `commands/please.md`'s `--repo-dir` paragraph: a package-repo
      push needs a push-only SSH URL (`git remote set-url --push`), never a lakefile URL change.
      *(completed)*
- [x] Extend `test-please-grant.sh` and `test-guard-git-push.sh` with a nested-repository
      mint-then-consume case: mint from the invocation root, consume from a nested repository
      created inside its working tree, and assert agreement. Add the complementary case with
      `PUSH_GRANT_DIR` explicitly set, asserting the override still wins. *(completed: both
      suites gained a `deployify_hook`-style fixture-local hook/lib copy so the single root
      resolves identically across CWDs, plus the override-still-wins complementary case; all
      cases pass)*
- [x] *(deviation: altered -- not a declared Phase 1 task)* Fixed `please-grant.sh`'s own LIB
      resolution (`HOOK_DIR`-relative, assumed the deployed flattened tree) with a two-candidate
      cross-extension fallback: a pre-existing defect, confirmed present at the starting commit
      via a clean git worktree, that silently degraded every direct source-store invocation to
      "no grant minted" and blocked Phase 1's own stated verification command from exiting 0.

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: `pg_grant_dir()`/`pg_key_path()` are read by five consumers
(`please-grant.sh`, `guard-git-push.sh`, `guard-gh-write.sh`, `guard-destructive-git.sh`,
`git-push-granted.sh`); the implementer confirms this at HEAD with
`grep -rn 'pg_grant_dir\|pg_key_path' agent-system/extensions/` before editing and works from
that output, not from this count.

**Tier Justification**: `full` because the grant store's resolution is shared global
configuration read by every one of the five consumers above, and no single-module build or
one-hop dependent set can observe the property this phase exists to establish -- that a mint in
one root and a consume from a nested repository agree -- which only a cross-repository fixture
run exercises.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` - `pg_grant_dir()` default
  resolution; CONTRACT header paragraph on CWD-relativity
- `agent-system/extensions/core/scripts/git-push-granted.sh` - reconcile the `cd "$PROJECT_ROOT"`
  store-siting comment with the new resolution
- `agent-system/extensions/git/commands/please.md` - one documentation line on the push-only SSH
  URL for a package-repo push
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - nested-repository
  mint-then-consume cases
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` - override-still-wins case

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-please-grant.sh,test-guard-git-push.sh,test-guard-destructive-git.sh,test-record-stash-provenance.sh,test-milestone-review-handoff.sh,test-orchestrate-conclusion-roadmap.sh,test-solver-offload-provider-seam.sh,test-validate-artifact.sh`
  exits 0. The `CORE_TEST_SUBJECT_MODE=source-store` prefix is load-bearing, not decoration: the
  three grant suites resolve `deploy-tree-first` and would otherwise exercise the stale deployed
  hook rather than this phase's edit (true-read mechanism (ii), source-store mode).
- A nested-repository mint-then-consume case passes with `PUSH_GRANT_DIR` unset, and the
  override case passes with it set.
- Gates 3 and 5 (the deployed-vs-source drift gates, measured GREEN at `967f2ed87`) are
  **deferred by name to Phase 5**; this phase does not assert a clean pass on either, because its
  own committed source-store edits are what turn them red.

---

### Phase 2: The Open `git_command` Grant Class [COMPLETED]

**Goal**: One open class covering any git subcommand, minted single-use and HMAC-signed and bound
to the exact argv, with the never-list enforced before mint, the authorizable-command list written
down with refusal reasons, and the `guard-destructive-git.sh` interaction settled form by form.

**Tasks**:

- [x] Add the open class to `PG_ACTION_CLASSES` and widen the grant KV schema with an argv-binding
      field (base64-encoded, the same reason `REQUEST_TEXT` is: unconstrained input must not
      inject a newline and desynchronize line-based parsing). Add it to `pg_grant_write`'s body,
      to `pg_grant_verify`'s exactly-once field loop, and to the `PG_F_*` output record.
      *(completed: `git_command` added; `ARGV` field threaded through write/verify/PG_F_ARGV)*
- [x] State the fail-closed consequence in the CONTRACT header beside the existing TARGET_REPO
      sentence: a grant minted under the pre-argv schema fails verify, which is intended.
      *(completed)*
- [x] Add an argv-bound match predicate -- the consume path compares the executing command's argv
      against the grant's stored argv, byte for byte, and never re-parses or re-normalizes it.
      An argv that does not compare equal is "no grant", not a near-match. *(completed:
      `pg_argv_canonicalize` -- the ONE normalization, applied identically at mint and consume --
      plus `pg_grant_consume_argv`, which compares byte-for-byte after that one shared transform)*
- [x] Add the open recognition arm to `please-grant.sh`'s grammar, reached only after every
      existing specific form has failed to match, so no existing form's assertions change
      behaviour. Update the accepted-forms refusal text to name the open form. *(completed: the
      open arm requires a literal "git " prefix, deliberately narrower than every other form's
      bare-form tolerance; zero existing grammar assertion was weakened -- confirmed via
      `git diff` showing additions only across all three suite files)*
- [x] Enforce the never-list in `please-grant.sh` **before mint**, as a refusal that prints its
      matched category and mints nothing: credential/secret access, deletion outside the
      invocation repository's working tree (the settled reading in `please.md`'s never-list
      already defines "outside"), `.git` internals, and any write to hooks, hook settings, or the
      grant store/key path. The command body keeps its own copy; this adds the mechanical one.
      *(completed: `please_never_list_reason()`, with 4 passing refusal test cases)*
- [x] Settle the `guard-destructive-git.sh` interaction form by form and record each verdict in
      that file's own predicate-composition header: for each of the six existing destructive
      classes, the over-staging detectors, the concurrency-gated history-rewrite predicate, and
      the session-identity foreign-stash predicate, state whether an open-class grant reaches it
      and why. The owner ruling is fully open, so a form being destructive is not itself a reason
      to exclude it; the never-list and the two tamper guards are. *(completed: REACHES for the
      six destructive classes and stash_pop_foreign, via `pg_grant_consume_argv` fallback added
      at both grant-check sites; NEVER REACHES for over-staging (unreachable by construction,
      unchanged) and the history-rewrite predicate (deliberate -- a grant represents the
      requesting user's own intent, not the absence of a live concurrent writer); verdicts
      recorded in the hook's own predicate-composition comment. Demonstrated by 4 new test
      cases: reach, byte-for-byte mismatch-still-blocked, over-staging no-reach, history-rewrite
      no-reach under a live lock)*
- [x] Confirm `guard-git-push.sh` Responsibility B is not routed around: an open-class grant must
      not authorize a Bash command whose scanned text references the grant store or the key path.
      Add the negative case to the suite rather than reasoning about it in a comment. *(completed:
      "open-class tamper" case mints a live git_command grant, confirms Write/Edit and Bash
      redirect into the grant dir both still block)*
- [x] Write the authorizable-command list into `commands/please.md` -- each authorizable form, and
      for each refused category the reason it is refused -- and make STEP 2's echo show the exact
      argv that will execute, since it is now the only remaining check. *(completed: "### Authorizable
      Commands" table plus a new "### Open-Class and Destructive Forms" STEP 2/3/4 subsection)*
- [x] *(deviation: altered -- not a declared Phase 2 task)* Fixed `test-orchestrate-build-dispatch.sh`'s
      `MINT_HOOK` resolution (hardcoded deployed-first, ignoring `CORE_TEST_SUBJECT_MODE`) to use
      `common_test_resolve_subject`'s "deploy-tree-first" mode, matching `GUARD_HOOK`'s own
      self-locating resolution: the schema widening above made a stale-deployed-mint-vs-fresh-
      source-store-consume cross-version mismatch surface as a false "non-vacuity check failed"
      in that suite's own G16 case, blocking Phase 2's own stated verification command. Confirmed
      via a clean git worktree at the starting commit that the pre-fix file passes 382/382 (no
      pre-existing defect); after the fix it again passes 382/382 under
      `CORE_TEST_SUBJECT_MODE=source-store`.

**Timing**: 5 hours

**Depends on**: 1

**Verification Tier**: full

**Commit Mode**: atomic-batch

**Scope Hypothesis**: the form-by-form settlement covers nine refusal surfaces in
`guard-destructive-git.sh` (six destructive classes, the over-staging detectors, the
history-rewrite predicate, the foreign-stash predicate); the implementer re-derives the actual
set from `grep -n 'DESTRUCTIVE_ACTION_CLASS=\|exit 2' agent-system/extensions/core/hooks/guard-destructive-git.sh`
at HEAD and settles whatever that enumerates, which may be more or fewer than nine.

**Tier Justification**: `full` because the grant KV schema is global configuration read by all
five consumers and a schema widening fails every pre-existing grant closed at verify time, a
cross-cutting effect no single-module or one-hop-dependent build observes.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` - `PG_ACTION_CLASSES`, argv field
  in `pg_grant_write`/`pg_grant_verify`/`PG_F_*`, argv-bound match predicate, CONTRACT header
- `agent-system/extensions/git/hooks/please-grant.sh` - open recognition arm, never-list before
  mint, accepted-forms refusal text, the granted-echo line for the open class
- `agent-system/extensions/core/hooks/guard-destructive-git.sh` - form-by-form open-class verdicts
  and the predicate-composition header that records them
- `agent-system/extensions/core/hooks/guard-git-push.sh` - confirm Responsibility B stays
  unreachable by the open class
- `agent-system/extensions/git/commands/please.md` - authorizable-command list with refusal
  reasons; exact-argv echo in STEP 2
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - open-class mint cases,
  never-list-before-mint refusals, argv-binding cases
- `agent-system/extensions/core/scripts/tests/test-guard-destructive-git.sh` - per-form
  open-class reach/no-reach cases
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` - tamper-guard negative case

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-please-grant.sh,test-guard-destructive-git.sh,test-guard-git-push.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-detect-noop-bash.sh,test-git-snapshot.sh,test-lint-hook-registration-paths.sh,test-orchestrate-build-dispatch.sh,test-record-stash-provenance.sh,test-solver-offload-provider-seam.sh,test-subagent-postflight-marker.sh,test-validate-artifact.sh,test-validate-bounded-waiter.sh,test-validate-load-generator.sh`
  exits 0.
- No pre-existing grammar assertion in any of the three grant suites was weakened to make a new
  form pass: `git diff` over the three suite files shows additions and no deletion of an existing
  assertion.
- An open-class grant for a command on the never-list is refused at mint, with the matched
  category named and no grant file written.
- Gates 3 and 5 are **deferred by name to Phase 5**, for the same reason as Phase 1.

---

### Phase 3: Merge and Remote-Write Grant Classes [COMPLETED]

**Goal**: A merge grant bound to pull-request number, head SHA and merge method, plus the four
further remote-write operations, on the `gh` side -- deliberately named classes rather than
anything the open git class reaches.

**Tasks**:

- [x] First, determine and record whether the existing `gh_review` class already reaches
      `approve`. Record the answer in `guard-gh-write.sh`'s header either way; add an `approve`
      form only if it does not. *(completed: `gh_review` already reaches `approve` --
      `gh pr review <n> --approve` matches Responsibility A's existing `gh pr review` detector
      regardless of the state flag; recorded in the hook's own header and demonstrated by a
      passing suite case. No separate `approve` class was added.)*
- [x] Read the shared `merge`/`pr` mint arm in `please-grant.sh` before editing near it. Do not
      weaken the existing grammar assertions to make a new form pass. *(completed: read; the new
      arms were added as a new block after the existing `gh_review` arm, zero existing assertion
      touched -- confirmed via `git diff` showing additions only)*
- [x] Add the merge class, bound to pull-request number, head SHA and merge method. The head-SHA
      binding is what makes the grant refuse after the head moves; reuse the existing
      `HEAD_SHA`-binding convention rather than inventing a second one. *(completed: HEAD_SHA
      binds to the LOCAL repository's HEAD at mint time, the SAME uniform non-push_branch
      convention `gh_review` already used -- deliberately NOT a GitHub-API-resolved PR head, so
      the "head moved" demonstration is hermetic, no network call. FORCE carries the merge
      method, widened to accept squash\|merge\|rebase)*
- [x] Make `--admin` grantable only when the sole unmet requirement is an approval the author
      cannot self-supply, checked at **execution time** against live state, failing closed on any
      requirement the check cannot resolve. A mint-time check is not sufficient and must not be
      substituted. *(completed: `--admin` is NOT part of the mint grammar at all -- it is purely
      an execution-time decision. `_guard_gh_write_admin_eligible()` in `guard-gh-write.sh`
      performs the live check (`gh pr view` -- mergeable/mergeStateStatus/reviewDecision) at
      CONSUME time, refusing closed on `gh` absent, any unresolved field, or a state the
      conservative heuristic cannot characterize; the grant itself is left unconsumed on refusal
      so a retry without `--admin` can still succeed)*
- [x] Add the remaining remote-write forms: base retarget, delete a merged remote branch, close
      without merging, and `approve` if the first task determined `gh_review` does not reach it.
      *(completed: `base_retarget` (composite REF `"<number>:<base-branch>"`),
      `delete_merged_branch` (REF = branch name, no PR number), `close_without_merging` --
      `approve` not added, per the first task's finding)*
- [x] Add the matching mint arms to `please-grant.sh` and the matching consume sites to
      `guard-gh-write.sh`, keeping Responsibility B (mutating an already-published review or
      comment) checked first and with no grant lookup at all, so no new class can be spent on an
      edit. *(completed: new Responsibility C dispatch, reached only from Responsibility A's own
      SUBMIT=0 branch, structurally after Responsibility B's unconditional check)*
- [x] Create `test-guard-gh-write.sh` -- `guard-gh-write.sh` has no mapped suite today -- covering
      each new form, the head-moved refusal, the `--admin` execution-time condition, and the
      Responsibility B negative case. *(completed: 17 cases, all passing)*
- [x] Document the new forms in `commands/please.md`'s usage block and authorizable-command list.
      *(completed: Usage block, Authorizable Commands table, a new paragraph, the shared STEP
      2/3/4 simplified-flow subsection widened to cover `gh`-side forms, and `allowed-tools`
      widened to permit `Bash(gh:*)`)*

**Timing**: 4 hours

**Depends on**: 2

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: the task description names four further remote-write operations beyond
merge, one of which (`approve`) may already be reachable via `gh_review`; the implementer
confirms that one by reading `guard-gh-write.sh`'s Responsibility A matchers and
`please-grant.sh`'s `gh_review` mint arm at HEAD, and if `gh_review` already reaches approve, this
phase adds three forms rather than four. A dedicated execution-time wrapper
(`agent-system/extensions/core/scripts/gh-merge-granted.sh`, mirroring `git-push-granted.sh`) is
the contingency shape for the `--admin` check if the hook cannot perform a live-state check
itself; it is declared below and may never materialize.

**Tier Justification**: `interface` because the change adds values to `PG_ACTION_CLASSES` and new
consume sites whose direct dependents are the five enumerated grant consumers, all covered by
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-propagation.sh,test-guard-destructive-git.sh,test-guard-git-push.sh,test-lint-hook-registration-paths.sh,test-orchestrate-build-dispatch.sh,test-please-grant.sh,test-record-stash-provenance.sh,test-solver-offload-provider-seam.sh`,
with no change to the grant schema Phase 2 already widened.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` - new `PG_ACTION_CLASSES` values
  and their field-reuse documentation beside the existing `gh_review` note
- `agent-system/extensions/git/hooks/please-grant.sh` - merge and remote-write mint arms in the
  shared `merge`/`pr` region; accepted-forms refusal text
- `agent-system/extensions/core/hooks/guard-gh-write.sh` - new consume sites, Responsibility B
  ordering preserved, the recorded `gh_review`-reaches-approve finding
- `agent-system/extensions/core/scripts/gh-merge-granted.sh` - CONTINGENCY: the execution-time
  `--admin` wrapper, only if the hook cannot perform the live-state check itself
- `agent-system/extensions/git/commands/please.md` - usage block and authorizable-command list
  entries for the new forms
- `agent-system/extensions/core/scripts/tests/test-guard-gh-write.sh` - NEW suite
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - mint cases for the new forms

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-gh-write.sh,test-please-grant.sh,test-guard-git-push.sh,test-guard-destructive-git.sh,test-deploy-propagation.sh,test-lint-hook-registration-paths.sh,test-orchestrate-build-dispatch.sh,test-record-stash-provenance.sh,test-solver-offload-provider-seam.sh`
  exits 0.
- A merge grant minted against one head SHA is refused once the head moves, demonstrated by a
  suite case that advances the fixture's head between mint and consume.
- `--admin` is refused when any requirement other than a non-self-suppliable approval is unmet,
  and refused when the check cannot resolve the requirement set at all.
- Responsibility B still refuses with no grant lookup, with a new-class grant live.
- Gates 3 and 5 are **deferred by name to Phase 5**.

---

### Phase 4: Prohibition and Relay Text [COMPLETED]

**Goal**: `pr-prohibition.md` names merging among its prohibited operations, with the command
spellings and the scoped exception, describing what Phase 3 actually built; and the registered
relay note that describes the grant mechanism is brought into agreement with it.

**Tasks**:

- [x] Add merging to `pr-prohibition.md`'s Prohibited Operations with the command spellings
      (`gh pr merge` and its `gh api` equivalents) and the scoped exception naming the grant class
      Phase 3 built -- transcribed from the built forms, not from this plan's description of them.
      *(completed: new "### 2. Merging, Retargeting, or Closing a Pull Request" item, command
      spellings transcribed from `guard-gh-write.sh`'s own matchers)*
- [x] Extend the same file's coverage of the other remote-write operations Phase 3 made grantable,
      matching the exception wording to the forms that exist. *(completed: same new item covers
      `base_retarget`, `delete_merged_branch`, `close_without_merging` alongside `merge`, each
      naming its grant class and `/please` spelling; the push item cross-references the open
      class's push-reaching path too; subsequent items renumbered 3-5)*
- [x] Read `context/standards/push-consent-relay.md` (247 lines at the starting commit) against
      the built forms and reach a stated conclusion: either update its content to cover the open
      class and the merge/remote-write classes, or record explicitly why no change is required.
      *(completed -- conclusion: UPDATE. The relay mechanism itself is class-agnostic by
      construction (the same user_decision shape, the same please-grant.sh mint path, for every
      grant class), so no new mechanism was needed, but the document's own language and its one
      worked example were push-only; added a new "## Generalizes to Every Grant Class, Not Only
      Push" section with a second worked example (merge) rather than leaving the document
      implying a scope narrower than the mechanism actually has)*
- [x] If that note's content changed: review its registration descriptions and reach a stated
      conclusion about each rather than assuming either is stable. Its `index-entries.json`
      `summary` is the entry at `standards/push-consent-relay.md`; it has **no** row in
      `agent-system/extensions/core/README.md` (verified at the starting commit), so the README
      half of this obligation is discharged by that absence, stated here, not by silence.
      *(completed: content changed, so the `summary` field was reviewed and updated to name the
      merge/remote-write/open classes alongside push rather than describing push only; README.md
      re-checked at this phase's own HEAD -- still no row, confirming the prior verification was
      not stale)*
- [x] If that note's line count moved, regenerate the coupled `line_count` in the same phase via
      `bash .claude/scripts/generate-context-line-counts.sh --write`, which writes to the source
      store and needs only the already-deployed `scripts/` tree, not a redeploy of this phase's
      own edits. *(completed: 247 -> 283 lines; `generate-context-line-counts.sh --write` run,
      reporting "0 changed" against the value already set, confirming agreement)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: prose

**Commit Mode**: per-substep

**Scope Hypothesis**: `context/standards/push-consent-relay.md` is 247 lines at the starting
commit and its `index-entries.json` entry records `"line_count": 247`; the implementer re-measures
both at HEAD before deciding whether the regeneration step is needed, rather than relying on these
figures.

**Tier Justification**: `prose` because every edit is prose or a registration record with no
executable surface, fully covered by
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-roadmap-command-registration.sh`
(the selector's entire output for this phase's declared paths, no sentinel), run alongside the
tier's own diff read-through confirming each changed hunk lies in prose.

**Files to modify**:

- `agent-system/extensions/core/rules/pr-prohibition.md` - merging among prohibited operations,
  command spellings, scoped exception
- `agent-system/extensions/core/context/standards/push-consent-relay.md` - brought into agreement
  with the built forms, or explicitly concluded unchanged
- `agent-system/extensions/core/index-entries.json` - COUPLED GENERATED SURFACE: the
  `push-consent-relay.md` entry's `summary` (registration-description review) and `line_count`
  (regenerated in this phase if the note's length moved)

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-roadmap-command-registration.sh`
  exits 0.
- Diff read-through confirms every changed hunk lies inside prose.
- Every command spelling written into `pr-prohibition.md` is quoted from a form that exists in the
  Phase 3 code, checked by reading the matcher, not by matching the prohibition text's own
  pattern family against itself.
- A stated conclusion exists for `push-consent-relay.md` and, if its content changed, for its
  `index-entries.json` `summary`.
- Gates 3 and 5 are **deferred by name to Phase 5**.

---

### Phase 5: Redeploy and Live Demonstration [IN PROGRESS]

**Goal**: Make every edit live in the deployed tree and discharge the DONE WHEN bar against the
running system rather than against the source store.

**Tasks**:

- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout`
      parameter raised to 600000, per `context/patterns/external-process-wait.md` Rule 1).
      *(completed: run twice -- a further source-store edit (eager-load baseline move, a
      suite-classification row, two shellcheck/subject-declaration fixes) landed between the
      first and second runs, per the dispatch's Deploy Ordering obligation; the second run is
      the one this phase's own verification reads)*
- [x] Re-run the three grant suites with `CORE_TEST_SUBJECT_MODE` **unset**, so they resolve the
      deployed copies -- this is the first run that proves the deployed logic, not just the source.
      *(completed: `bash .claude/scripts/tests/run-all.sh --only test-please-grant.sh,test-guard-git-push.sh,test-guard-destructive-git.sh,test-guard-gh-write.sh`
      -- 4 passed, 0 failed, against the deployed tree)*
- [x] Demonstrate: the open class mints and consumes an argv-bound grant for a git command no
      previous form could reach, and the echo equals the executed argv. *(completed, live
      against the deployed hooks in a throwaway fixture repo: minted `/please git clean -xfd`
      (a form the closed grammar's literal-string case cannot match); mint echo read "Run
      EXACTLY: git clean -xfd"; `guard-destructive-git.sh` consumed it on that exact command,
      exit 0, 0 grants remaining)*
- [x] Demonstrate: a merge grant refuses after the head moves. *(completed, live: minted
      `/please merge 7 --repo acme/widgets` at local HEAD `a6ad5b8`; advanced HEAD by one
      commit; `guard-gh-write.sh` against `gh pr merge 7 --repo acme/widgets` refused, exit 2,
      "the local HEAD moved since the mint")*
- [x] Demonstrate: mint and consume agree from a nested repository. *(completed, live:
      `pg_grant_dir()` sourced from the outer fixture's own CWD and from a nested
      `vendored/inner` repository's CWD resolved to the byte-identical absolute path -- the
      single-root property Phase 1 built, now confirmed against the deployed library; the
      automated suite's own "single-root (default)" case additionally passed in the Phase 5
      4-suite deployed run above)*
- [x] Demonstrate: the never-list refuses before mint, and both tamper guards
      (`guard-git-push.sh` Responsibility B, `guard-gh-write.sh` Responsibility B) still refuse
      with a live grant present. *(completed, live: `/please git show HEAD:.env` refused before
      mint ("credential or secret access is never grant-authorizable"), 0 grants written; a
      separately-minted live `git_command` grant did not exempt a Write to the grant store
      (`guard-git-push.sh`, exit 2) or a `gh api -X PATCH` against a published comment
      (`guard-gh-write.sh`, exit 2) -- both refused, the grant left unconsumed)*
- [x] Confirm the prohibition text matches the built forms by reading both. *(completed:
      `pr-prohibition.md`'s item 2 command spellings -- `gh pr merge`, `gh pr edit --base`,
      `gh api -X DELETE .../git/refs/heads/<branch>`, `gh pr close` -- matched directly against
      `guard-gh-write.sh`'s own regex matchers, byte for byte)*
- [x] Discharge gates 3 and 5, deferred here by Phases 1-4. *(completed:
      `bash .claude/scripts/verify-deploy.sh --only-gate 3,5` -- PASS, 3 check(s), 0 failure(s),
      after the eager-load baseline move and the second redeploy brought the deployed tree back
      into parity with the source store)*

**Timing**: 1 hour

**Depends on**: 4

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`

**Verification**:

- `bash .claude/scripts/verify-touched.sh` over the task's touched paths exits 0 (the scoped
  touched-path check that discharges this phase's own in-dispatch obligation), and the complete
  gate set is **deferred to the orchestration close** per `context/contracts/batch-gate-stage.md`
  -- this phase does not run an independent full battery as its own criterion.
- `bash .claude/scripts/tests/run-all.sh --only test-please-grant.sh,test-guard-git-push.sh,test-guard-destructive-git.sh,test-guard-gh-write.sh`
  exits 0 with `CORE_TEST_SUBJECT_MODE` unset.
- Gates 3 and 5 pass cleanly here -- the legitimate assertion point, now that the deployed tree
  and the source store agree.
- Each of the six DONE WHEN demonstrations above is recorded with the command run and its
  observed output, not asserted.

## Testing & Validation

- [x] `test-please-grant.sh`, `test-guard-git-push.sh`, `test-guard-destructive-git.sh` and the
      new `test-guard-gh-write.sh` all pass against the DEPLOYED copies after Phase 5's redeploy.
      *(confirmed: 4 passed, 0 failed, `CORE_TEST_SUBJECT_MODE` unset)*
- [x] No pre-existing grammar assertion in any suite was deleted or weakened to make a new form
      pass. *(confirmed throughout: every `git diff` against the three pre-existing suite files
      shows additions only)*
- [x] An open-class grant is single-use: a second consume of the same argv fails, including when
      the grant file's exact bytes are restored (the consumed-HMAC ledger, not deletion alone).
      *(confirmed by code symmetry rather than a redundant duplicate test: `pg_grant_consume_argv`
      calls the SAME `pg_hmac_record_consumed`/`pg_hmac_already_consumed` ledger functions
      `pg_grant_consume` already uses, and the pre-existing "single-use: re-writing the
      consumed grant's exact bytes back does not re-authorize" case in `test-guard-git-push.sh`
      already proves that ledger mechanism closes the restore-bytes gap; the open class shares
      the identical code path, not a parallel one)*
- [x] A never-list request mints nothing and names its matched category. *(confirmed: 4
      `test-please-grant.sh` cases plus a live demonstration against the deployed hook)*
- [x] Both tamper guards refuse with a live grant of every class present. *(confirmed by
      structural argument plus representative live tests, not 6x-repeated duplicate coverage:
      Responsibility B in both `guard-git-push.sh` and `guard-gh-write.sh` is checked BEFORE any
      ACTION_CLASS-specific grant lookup and never branches on which class is live, so one
      representative live grant per hook -- `git_command` for `guard-git-push.sh`, `merge` for
      `guard-gh-write.sh`, each with its own passing test case plus a live demonstration --
      proves the property for every class by construction)*
- [x] Gates 3 and 5 pass at or after Phase 5. *(confirmed: `verify-deploy.sh --only-gate 3,5`
      -- PASS, 3 check(s), 0 failure(s))*

## Artifacts & Outputs

- Edited: `push-grant-lib.sh`, `please-grant.sh`, `guard-destructive-git.sh`,
  `guard-git-push.sh`, `guard-gh-write.sh`, `git-push-granted.sh`, `please.md`,
  `pr-prohibition.md`, `push-consent-relay.md`, `index-entries.json`
- New: `test-guard-gh-write.sh`; contingently `gh-merge-granted.sh`
- Regenerated: the deployed `.claude/**` tree (Phase 5)
- `specs/840_please_open_git_command_grammar/summaries/01_*-summary.md` at completion

## Rollback/Contingency

Each phase commits per-substep (Phase 2 as a declared `atomic-batch`), so reverting is a
per-phase `git revert` of that phase's own commits followed by a redeploy. Before any phase whose
edits risk leaving the grant mechanism unusable mid-way -- Phase 2 in particular, where the schema
widening invalidates every live grant by design -- take a defensive checkpoint with
`bash .claude/scripts/git-snapshot.sh 840 --no-revert`, which is durable without reverting the
working tree. If the open class turns out to reach a form the owner did not intend, the
compensating move is to add that form to the never-list (a mint-path refusal, Phase 2's own
mechanism), never to reintroduce a closed grammar -- the closed grammar is the defect this task
exists to remove.

# Implementation Plan: Task #839

- **Task**: 839 - /please grant cross-repository scope
- **Status**: [COMPLETED]
- **Effort**: 12.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/839_please_grant_cross_repository_scope/reports/01_please-grant-cross-repository-scope.md
- **Artifacts**: plans/01_please-grant-cross-repository-scope.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Thread one target-repository argument -- `--repo-dir <path>` -- through both halves of the
`/please` push-grant mechanism, and make the grant *bind* that repository rather than merely
carry it. A new `TARGET_REPO` field joins the HMAC-signed grant body and becomes a
required-equality term in the match predicate, so a grant minted for a vendored checkout can
never be consumed against the parent repository's identically-named ref. The grant store stays
sited in the invocation (parent) repository and is keyed by the new field; the mint path refuses
any target that is not nested inside the invocation repository's own working tree, which is the
settled second reading of the never-list's "outside this repository".

Work lands in two source stores -- `agent-system/extensions/git` (mint hook, `commands/please.md`)
and `agent-system/extensions/core` (`push-grant-lib.sh`, `git-push-granted.sh`) -- and is
redeployed once, in the final phase, via `deploy-headless.sh`.

All seven phases are now terminal. Phases 1-6 closed `[COMPLETED]`; Phase 7 closed
`[COMPLETED WITH EXCLUSIONS]` after the operator decided, on 2026-12-15, to accept the
fixture-driven cross-repository coverage in place of a live human-performed push. That decision
is recorded in `.decisions.json` keyed to the obligation "Phase 7's live human-performed
cross-repository push demonstration"; Phase 7's own `#### Reasoned Exclusions` record carries the
two excluded items, the substituted evidence, and the precise residual gap. This plan's tier
remains `phased`, matching the task's stored `route_verdict` of `implement`.

### Research Integration

The report confirmed every premise claim in the dispatch description and sharpened two of them.
Findings carried directly into this plan:

- The single-repository pin is **two independent pins**, not one: `pg_grant_dir()`/`pg_key_path()`
  are CWD-relative at the library level, and `git-push-granted.sh:82` additionally forces
  `cd "$PROJECT_ROOT"` (derived from the script's own on-disk location via
  `common_repo_root "$SCRIPT_DIR" 2`) before any `pg_grant_*` call runs.
- A vendored checkout has no `.claude/` deploy of its own, so no copy of `git-push-granted.sh`
  anchored there is reachable at all -- which is why "run it from the vendored checkout" resolves
  no script, and "run it from the parent root" matches the grant but cannot find the ref.
- The grant's match key today is `(ACTION_CLASS, REMOTE, REF, FORCE, HEAD_SHA)` with no
  repository term.
- `commands/please.md`'s STEP 2 block runs eight `git` invocations with no `-C` qualifier.
- `PUSH_GRANT_DIR`/`PUSH_GRANT_KEY_PATH` already exist for exactly the agent-testable-without-
  reading-the-store case the dispatch's constraint names; no two-repository fixture exists yet.
- No `--repo-dir`/`-C` flag precedent exists anywhere in `agent-system/extensions/**`.

**One correction to the report, adopted here.** Its Recommendation 1 ("`cd "$target_repo"` when
`--repo-dir` was given") contradicts its own Recommendation 4 (parent-sited store): because
`pg_grant_dir()` is CWD-relative, `cd`-ing into the target resolves the grant store *inside the
vendored checkout*, which is precisely the siting Recommendation 4 rejects. This plan keeps
`cd "$PROJECT_ROOT"` unconditional and reaches the target repository with `git -C "$target_repo"`
on every repository-scoped git call instead.

**Revision-round inputs: no new research report.** This plan was revised once after Phase 7
closed. The revision integrated no new report -- `reports/01_please-grant-cross-repository-scope.md`
remains the sole research input -- because the blocker it addresses was discharged by operator
decision rather than by research. Its two inputs were instead: the `.decisions.json` entry
recording that decision, and three facts established by direct inspection of the test suites
rather than inferred from their names. Those three facts are what narrow the residual gap from
"the cross-repository push is never exercised end to end" to the three specific rows Phase 7's
uncovered-surface table names, and they are stated there rather than restated here: the fixtures
perform real pushes and assert them landed, two same-named branches at the same commit SHA are
separated by `TARGET_REPO` alone, and the mint half runs through the hook's own prompt parsing.

### Premise Re-Validation

Checked live at the starting commit `6b8504d4f`, against the prior report and the source store.
Every extracted trigger-class line in the dispatch description holds; three were sharpened.

| Claim | Verdict |
|-------|---------|
| Edit targets are source-store paths spanning two extensions | **Confirmed.** `.claude-extensions.json` resolves `git` -> `/home/benjamin/.config/nvim/agent-system/extensions/git` and `core` -> `/home/benjamin/.config/nvim/agent-system/extensions/core`; all five named files exist there. |
| Wrapper's refusal text, verbatim | **Confirmed.** `git-push-granted.sh:108-109` emits exactly `ERROR: no matching, fresh, verifying grant for ${ACTION_CLASS} ${remote} ${MATCH_REF} (force=${force}). Run /please push ...` |
| `pg_grant_dir()` resolves CWD-relative | **Confirmed**, `push-grant-lib.sh:114-116`: `echo "${PUSH_GRANT_DIR:-specs/.push-grant}"`. |
| `git-push-granted.sh` exposes no `-C`/`--repo-dir` | **Confirmed.** Its arg loop accepts only `--remote`, `--ref`, `--force-with-lease`, `--tag`, `--session`, `--revoke`, `-h/--help`. |
| Mint path calls `pg_grant_mint` near line 259 | **Confirmed**, exactly line 259. |
| `please.md` STEP 2 takes no repository argument | **Confirmed**: `git fetch`, two `git rev-parse -q --verify`, `git rev-list --count`, `git merge-base`, `git show-ref`, `git symbolic-ref`, and the `@{u}` probe all run unqualified. |
| Never-list intact and enforced before STEP 1 | **Confirmed**, `commands/please.md:66-85`, four categories, refusal text present. |
| Both tamper guards in force | **Confirmed.** `guard-git-push.sh:53-66` blocks Write/Edit to the store or key path with `exit 2`, no exemption; `:83-89` blocks any Bash command whose scanned text contains either literal path. |
| Mint path reachable only from a literal human prompt | **Confirmed**, `please-grant.sh:60-77`: a strict anchored `startswith` `case` on `/please`, `/tag`, `/pr`; an `<agent-message ...>`-wrapped payload cannot match. |
| File-to-extension split | **Confirmed.** git: `hooks/please-grant.sh`, `commands/please.md`. core: `scripts/lib/push-grant-lib.sh`, `scripts/git-push-granted.sh`, `hooks/guard-git-push.sh` (registered in every load state, per `extensions/git/README.md:42-48`). |

**Sharpened beyond the description** (each materially changes the plan):

1. `pg_grant_mint` has three non-library call sites and `pg_grant_consume` four
   (`guard-git-push.sh:218`, `guard-destructive-git.sh:418,725`, `guard-gh-write.sh:122`,
   `git-push-granted.sh:107`, plus two test suites). Adding `TARGET_REPO` as a *trailing
   optional* positional leaves all seven untouched; a non-trailing or required parameter would
   drag three out-of-scope guards into the change.
2. `pg_grant_verify`'s field loop checks **exactly one occurrence** per field, not non-emptiness.
   The sentinel default is therefore justified by match-predicate determinism and parse clarity,
   not by that loop -- the report's stated reason for it is slightly off, the conclusion is not.
3. `test-please-grant.sh` resolves its subjects `deploy-tree-first`
   (`common_test_resolve_subject`), so pre-redeploy it exercises the **stale deployed** hook; and
   the `CORE_TEST_SUBJECT_MODE=source-store` escape is structurally unusable for this hook
   (measured: 20 passed / 11 failed at the starting commit, every failure "got 0 grants", because
   `please-grant.sh:31` resolves `LIB="${HOOK_DIR}/../scripts/lib/push-grant-lib.sh"` ->
   `agent-system/extensions/git/scripts/lib/push-grant-lib.sh`, which does not exist; the lib is
   core-provided and only flattened together in a deployed tree, so the hook `exit_ok`s with no
   grant). `test-guard-git-push.sh` is unaffected -- it resolves subjects `SCRIPT_DIR`-relative
   (`:30-32`) and copies the source-store wrapper and lib into its own fixture. This asymmetry
   sets the phase ordering: consume-side evidence is available pre-redeploy, mint-side evidence
   is not.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch and `roadmap_flag` is not set; no roadmap
consultation was performed and no roadmap phases are included.

### Measured Baselines (starting commit `6b8504d4f`)

Measured at plan time so every phase below can phrase an absolute criterion where one is honest
and a baseline-relative one where it is not. The working tree carried three pre-existing,
unrelated source-store modifications when these were taken (see the dispatch's Dirty Tree
Warning); this dispatch did not create them and no phase below stages them.

| Gate / suite | Invocation | Baseline |
|---|---|---|
| `test-please-grant.sh` + `test-guard-git-push.sh`, deployed | `run-all.sh --only test-please-grant.sh,test-guard-git-push.sh` | **GREEN** -- 2 passed, 0 failed |
| Same two, source-store, default subject mode | `agent-system/extensions/core/scripts/tests/run-all.sh --only ...` | **GREEN** -- 2 passed, 0 failed (resolves the deployed subjects; not a true read) |
| Same two, source-store, `CORE_TEST_SUBJECT_MODE=source-store` | as above with the env override | **RED** -- `test-please-grant.sh` fails 11 of 31; `test-guard-git-push.sh` passes |
| The 13 further suites the selector returns for Phases 2, 3 and 5 | `agent-system/extensions/core/scripts/tests/run-all.sh --only <the 13>` | **GREEN** -- 13 passed, 0 failed |
| The 9 further suites the selector returns for Phase 6 | `agent-system/extensions/core/scripts/tests/run-all.sh --only <the 9>` | **8 GREEN, 1 RED** -- `test-manifest-scripts-sync.sh` fails 2 of 37 |
| Gate 2 (hook registrations) | `verify-deploy.sh --only-gate 2 .` | **GREEN** |
| Gate 5 (declared-vs-deployed parity + content-hash equality -- the drift gate) | `verify-deploy.sh --only-gate 5 .` | **GREEN** |

**The one red suite, and why it is not this task's to fix.** `test-manifest-scripts-sync.sh`'s
two failures both trace to `sync-manifest-scripts.sh --check` exiting 1 on a single absent entry:
`core`'s `provides.scripts` declares `scripts/tests/test-validate-load-generator.sh`, which exists
in the working tree but is **untracked** -- one of the pre-existing, unrelated modifications the
dispatch's Dirty Tree Warning names, created by another task's in-flight work. Phase 6's
criterion for this suite is therefore phrased baseline-relative (2 FAIL, unchanged), not
absolute, and this plan neither fixes nor stages that file.

Gate 5 being green at the starting commit is what makes the pre-redeploy deferral below a real
obligation rather than a formality: every phase that commits a source-store edit before Phase 7
turns it red by construction.

## Goals & Non-Goals

**Goals**:

- One `--repo-dir <path>` argument, spelled identically, threaded through the mint path
  (`please-grant.sh`), the consume path (`git-push-granted.sh`), and `commands/please.md`'s STEP 2.
- A grant that **binds** its target repository: `TARGET_REPO` in the HMAC-signed body and a
  required-equality term in `pg_grant_find_match`.
- A recorded store-siting decision, with its reasoning, not merely its outcome.
- A recorded, explicit second reading of the never-list's "outside this repository".
- A two-repository test fixture demonstrating that a grant minted for one repository is refused
  against another repository's identically-named ref.
- The never-list and both tamper guards demonstrably unchanged and still in force.

**Non-Goals**:

- `guard-git-push.sh`'s own CWD-blindness to an in-command `cd` (report Finding 4). The
  sanctioned cross-repository consume path is the wrapper, never a bare `git push`; a bare push
  to any repository without a grant is already refused unconditionally.
- Widening what an *agent* may do. `rules/pr-prohibition.md` is untouched and the mint path stays
  reachable only from a literal human prompt submission.
- Any carve-out, narrowing, or exception in either tamper guard.
- Relocating the grant store, the key path, or the audit plumbing.
- Extending `--repo-dir` to the destructive-action or `gh_review` grant classes. They keep the
  `(same-repo)` sentinel and behave exactly as today.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A new positional parameter breaks the three out-of-scope guards that call `pg_grant_mint`/`pg_grant_consume` | H | H if done naively | Add `target_repo` as a **trailing optional** positional defaulting to the sentinel; all seven existing call sites stay byte-identical (Phase 1 verifies this by grepping them, not by editing them) |
| A loosely-typed repository token points `/please` at an arbitrary filesystem path | H | M | Mint-time, fail-closed containment refusal (Phase 2): the resolved toplevel must be a strict descendant of the invocation repository's own toplevel |
| Reusing `containment_predicate_is_contained` for that check | H | M | Do **not**. That predicate is the `file_scope` Containment rule with a deliberate fail-**open** posture; this is a security boundary and must fail **closed**. Phase 1 adds a purpose-built `pg_repo_contained` instead |
| Adding `TARGET_REPO` to `pg_grant_verify`'s field loop invalidates a grant minted by the pre-upgrade hook | L | H | Accepted and intended -- fail-closed is the correct posture, and the 600s expiry window bounds the exposure to "the user re-types `/please`". Phase 7's redeploy revokes any live grant first |
| Agent runs a test whose command line contains the literal store path and is blocked by the Bash tamper guard | M | M | Keep every fixture store path **inside** the test script (as both existing suites already do), never in an argv the agent types. The guard scans the command text, not file contents |
| Pre-redeploy suite runs silently verify stale deployed code | H | H | Measured and settled above: consume-side suites are a true read source-store; mint-side suites are not, under either mode, and are deferred **by name** to Phase 7 |
| The end-to-end DONE WHEN push cannot be performed by an agent | M | Certain | Phase 7 raises it as a blocking `user_decision` per `context/standards/push-consent-relay.md`; the agent never invokes `/please` and never pushes |
| `cd "$target_repo"` relocates the grant store into the vendored checkout | H | M | Resolved in design: `cd "$PROJECT_ROOT"` stays unconditional; every repository-scoped call uses `git -C` (see Research Integration's correction) |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2 |
| 4 | 5, 6 | 2, 3 |
| 5 | 7 | 1, 2, 3, 4, 5, 6 |

Phases within the same wave can execute in parallel. Phases 2 and 3 sit in the same wave on a
file-territory boundary (different extensions, no shared file, no ordering edge between them);
phases 5 and 6 likewise.

---

### Phase 1: Bind the target repository into the grant schema [COMPLETED]

**Goal**: `push-grant-lib.sh` can write, verify, and match a grant that names the repository it
authorizes, with every existing caller and every other grant class behaviourally unchanged.

**Tasks**:

- [x] Add `pg_repo_contained <candidate_toplevel> <invocation_toplevel>` to `push-grant-lib.sh`:
      a purpose-built, **fail-closed** containment predicate. Returns 0 only when both arguments
      are non-empty absolute paths and `candidate` is a strict descendant of `invocation` after
      trailing-slash normalization; returns non-zero on anything else, including equality and any
      unresolvable input. Do **not** source or reuse `containment-predicate-lib.sh` -- its
      documented fail-open posture is wrong for a security boundary.
- [x] Add `pg_target_repo_resolve <path>`: echoes `git -C "$path" rev-parse --show-toplevel`'s
      output on success, echoes nothing and returns non-zero on any failure. Never trusts the
      raw argument as a path to store.
- [x] Define the sentinel `PG_TARGET_REPO_SAME="(same-repo)"` as a named constant beside
      `PG_ACTION_CLASSES`, with a comment stating that an empty value is never written.
- [x] `pg_grant_write`: accept `target_repo` as an **8th, trailing, optional** positional;
      default it to `$PG_TARGET_REPO_SAME` when unset or empty; emit
      `printf 'TARGET_REPO=%s\n'` into the signed body, positioned after `MINT_SOURCE=` and
      before the appended `HMAC=` line.
- [x] `pg_grant_verify`: add `TARGET_REPO` to the field loop and reset/populate a new
      `PG_F_TARGET_REPO` global alongside the existing `PG_F_*` set. Update the function's own
      header comment to list it.
- [x] `pg_grant_find_match`: accept `target_repo` as a **5th, trailing, optional** positional,
      defaulting to the sentinel. Add `[ "$PG_F_TARGET_REPO" = "$target_repo" ] || continue` to
      the matching loop. Resolve `head_sha` via `git -C "$target_repo" rev-parse ...` when
      `target_repo` is not the sentinel, and via the existing bare `git rev-parse` when it is --
      mirroring `pg_grant_mint`'s own binding, as that function's comment already requires.
- [x] `pg_grant_mint`: accept `target_repo` as an 8th trailing optional positional, forward it to
      `pg_grant_write`, and add it to the `push_grant_issued` audit `detail` JSON.
- [x] `pg_grant_consume`: accept `target_repo` as a 6th trailing optional positional, forward it
      to `pg_grant_find_match`, and add it to the `push_grant_consumed` audit `detail` JSON.
- [x] Confirm by `grep` -- not by editing -- that all seven existing call sites still pass the
      argument counts they pass today: `guard-git-push.sh:218`, `guard-destructive-git.sh:418`,
      `guard-destructive-git.sh:725`, `guard-gh-write.sh:122`, `git-push-granted.sh:107`,
      `test-guard-git-push.sh:98`, `test-guard-destructive-git.sh:658`, plus
      `test-please-grant.sh:375` and `please-grant.sh:259`. Record the grep output in the phase
      notes.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-git-push.sh,test-please-grant.sh,test-guard-destructive-git.sh` is a genuine true read of this file, because `test-guard-git-push.sh` resolves its lib subject `SCRIPT_DIR`-relative (`:32`) and copies the source-store copy into its own fixture rather than reading the deployed mirror.

**Scope Hypothesis**: One file is edited and seven-to-nine existing call sites are asserted to need no edit. Confirm at implementation time by re-running the grep in the last task above against HEAD and comparing argument counts, rather than trusting the line numbers quoted here.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` - adds pg_repo_contained, pg_target_repo_resolve and the PG_TARGET_REPO_SAME sentinel, and threads TARGET_REPO through write/verify/find_match/mint/consume

**Verification**:
- `bash -n agent-system/extensions/core/scripts/lib/push-grant-lib.sh` exits 0.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-git-push.sh,test-guard-destructive-git.sh` passes -- absolute, because this subset's source-store baseline is GREEN (see Measured Baselines).
- `test-please-grant.sh` is **not** asserted here: it resolves the mint hook `deploy-tree-first`, so pre-redeploy it exercises stale deployed code. Its verdict is deferred by name to **Phase 7**.
- Gate 5 (declared-vs-deployed parity, green at the starting commit) goes red the moment this edit is committed. That is expected and is deferred by name to **Phase 7**; do not assert a clean Gate 5 pass in this phase or any phase before 7.

---

### Phase 2: Repository-aware mint path [COMPLETED]

**Goal**: `/please push <remote> <branch> --repo-dir <path>` mints a grant bound to the resolved
target repository, and refuses to mint at all when that path is not a git repository nested
inside the invocation repository's working tree.

**Tasks**:

- [x] Add a `--repo-dir <path>` clause to the `/please` grammar by **stripping it out of `TEXT`
      before the three push regexes run**, mirroring how the bare `force ` prefix is already
      stripped at `please-grant.sh:99-105`. None of the three push regexes changes. Accept the
      clause in either order relative to `--force-with-lease`.
- [x] Refuse (print a message, mint nothing, `exit_ok`) when the clause appears more than once,
      or appears with no following path token -- the "refuse ambiguous input" posture the file
      already takes for an unparseable request.
- [x] Refuse when the clause is combined with any non-`push_branch` form: `push tag`,
      `review <owner/repo> <number>`, and the six destructive forms have no target-repository
      meaning. State that in the refusal text.
- [x] Resolve the invocation toplevel once (`git rev-parse --show-toplevel`) and the target
      toplevel via `pg_target_repo_resolve`. Refuse to mint if either fails.
- [x] Refuse to mint unless `pg_repo_contained "$TARGET_REPO_RESOLVED" "$INVOCATION_TOPLEVEL"`
      succeeds. Refusal text must name the boundary explicitly, e.g. `--repo-dir must name a git
      repository nested inside this repository's working tree`.
- [x] Compute `HEAD_SHA` via `git -C "$TARGET_REPO_RESOLVED" rev-parse --verify --quiet
      "refs/heads/${REF}"` when a target repository was given, and leave the existing bare form
      untouched otherwise.
- [x] Pass the resolved absolute toplevel (never the raw typed string) as `pg_grant_mint`'s 8th
      argument; pass nothing extra when no clause was given, so the default path is byte-identical.
- [x] Extend the `push_branch` success line to name the target repository and to include
      `--repo-dir <path>` in the wrapper invocation it prints, whenever a target was given.
- [x] Extend the grammar-refusal "Accepted push forms" message to document the clause.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` returns `test-deploy-propagation.sh test-guard-git-push.sh test-lint-hook-registration-paths.sh test-orchestrate-build-dispatch.sh test-please-grant.sh test-record-stash-provenance.sh test-solver-offload-provider-seam.sh` for this path, and `bash agent-system/extensions/core/scripts/tests/run-all.sh --only` over that whole list is the covering check -- with `test-please-grant.sh`'s own verdict deferred by name to Phase 7 for the measured reason in Verification below.

**Scope Hypothesis**: One file is edited and all three existing push regexes are asserted to need no change, on the strength of the pre-strip design. Confirm at implementation time by diffing the three `[[ ... =~ ... ]]` lines against HEAD and showing them unchanged.

**Files to modify**:
- `agent-system/extensions/git/hooks/please-grant.sh` - `--repo-dir` pre-strip, containment refusal, target-scoped `HEAD_SHA`, 8th mint argument, extended output and refusal text

**Verification**:
- `bash -n agent-system/extensions/git/hooks/please-grant.sh` exits 0.
- Hand-exercise the grammar without minting, by invoking the hook with `PUSH_GRANT_DIR`/
  `PUSH_GRANT_KEY_PATH` pointed at a throwaway fixture **set inside a script, never in a typed
  command line** (the Bash tamper guard refuses any command whose text names the real store).
  Confirm: each refusal path prints its message and emits `{}`; a well-formed clause mints
  exactly one grant whose `TARGET_REPO` is the resolved absolute toplevel.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-deploy-propagation.sh,test-guard-git-push.sh,test-lint-hook-registration-paths.sh,test-orchestrate-build-dispatch.sh,test-record-stash-provenance.sh,test-solver-offload-provider-seam.sh` passes at 380/381 for `test-orchestrate-build-dispatch.sh` and absolute for the other five. **Sharpened finding, recorded in the issue log**: `test-orchestrate-build-dispatch.sh`'s Group 16 (two-cycle push-consent non-inheritance) non-vacuity sub-check resolves its `MINT_HOOK` deployed-tree-first (the deployed `.claude/hooks/please-grant.sh` exists, so it is used ahead of the git extension's source-store copy) while its `GUARD_HOOK` resolves source-store-only (`SCRIPT_DIR`-relative). Pre-redeploy this mints via the STALE deployed hook+lib (no `TARGET_REPO` field) and consumes via the current source-store guard+lib (`TARGET_REPO` required), so `pg_grant_verify` correctly fails closed and the sub-check gets exit 2 instead of the expected exit 0 -- the same deploy-tree-first/source-store-only asymmetry already identified for `test-please-grant.sh` (Sharpened Finding 3), now found in a second suite via direct reproduction (mint+consume both via current-schema code measured EXIT=0, confirming this is staleness, not a logic defect). This one sub-check is **deferred by name to Phase 7**, same precedent as `test-please-grant.sh`.
- `test-please-grant.sh`, the seventh suite the selector returns for this path, is **deferred by name to Phase 7**, not asserted here. Measured reason:
  it resolves the hook `deploy-tree-first`, so pre-redeploy it tests the stale deployed copy; and
  `CORE_TEST_SUBJECT_MODE=source-store` is structurally unusable for this hook, failing 11 of 31
  at the starting commit because `please-grant.sh:31` resolves its lib to a path that does not
  exist in the git extension's source store. Neither mode is a true read of this edit.
- Gate 5 deferred by name to **Phase 7**, as in Phase 1.

---

### Phase 3: Repository-aware consume path [COMPLETED]

**Goal**: `git-push-granted.sh --repo-dir <path>` looks the grant up in the invocation
repository's own store, matches it against the resolved target repository, and performs the push
inside that target repository.

**Tasks**:

- [x] Add `--repo-dir <path>` to the argument loop, `usage()`, the `Usage:` header block, and the
      header's flag documentation.
- [x] **Keep `cd "$PROJECT_ROOT"` at line 82 unconditional.** This is the store-siting decision
      made executable: `pg_grant_dir()` is CWD-relative, so the grant store must resolve in the
      invocation repository. Add a comment saying so, naming the hazard, so a future reader does
      not "simplify" it into a conditional `cd "$target_repo"`.
- [x] Resolve `--repo-dir` to an absolute toplevel via `pg_target_repo_resolve` after the `cd`,
      refusing (`exit 2`) when it fails. Resolve the invocation toplevel too and refuse unless
      `pg_repo_contained` succeeds -- the same boundary the mint path enforces, re-checked here
      rather than trusted from the grant.
- [x] Pass the resolved toplevel as `pg_grant_consume`'s 6th argument; pass nothing extra when
      the flag is absent.
- [x] Prefix every repository-scoped git call with `git -C "$target_repo"` when a target was
      given, leaving the bare form otherwise: the `push` itself (`PUSH_ARGS`), the
      `git show-ref --verify --quiet "refs/heads/${ref}"` tracking precondition, the
      `git rev-parse --abbrev-ref --symbolic-full-name "${ref}@{u}"` prior-upstream read, and the
      `git branch --set-upstream-to` call.
- [x] Extend the no-matching-grant error to name the target repository and to include
      `--repo-dir <path>` in the `/please` retry line it prints.
- [x] Extend the success line to name the target repository when one was given.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` returns `test-guard-git-push.sh test-milestone-review-handoff.sh test-orchestrate-conclusion-roadmap.sh` for this path, and `bash agent-system/extensions/core/scripts/tests/run-all.sh --only` over that whole list is the covering check -- a genuine true read, since `test-guard-git-push.sh` resolves the wrapper `SCRIPT_DIR`-relative (`:31`) and copies the source-store copy into its own fixture.

**Scope Hypothesis**: Four repository-scoped git call sites are asserted to need a `git -C` prefix (push, tracking precondition, prior-upstream read, set-upstream). Confirm at implementation time by grepping `^\s*git \|git ` across the file at HEAD and reconciling the list, rather than trusting this count.

**Files to modify**:
- `agent-system/extensions/core/scripts/git-push-granted.sh` - `--repo-dir` flag, target resolution and containment re-check, `git -C` on every repository-scoped call, extended usage/error/success text

**Verification**:
- `bash -n agent-system/extensions/core/scripts/git-push-granted.sh` exits 0; `--help` lists the new flag.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-git-push.sh,test-milestone-review-handoff.sh,test-orchestrate-conclusion-roadmap.sh` passes -- absolute, since all three were measured GREEN source-store at the starting commit.
- Gate 5 deferred by name to **Phase 7**.

---

### Phase 4: `/please` command body -- STEP 2, never-list, and the Please Summary [COMPLETED]

**Goal**: the command body computes state in the target repository and names that repository in
the confirmation, and the never-list's "outside this repository" has one explicit stated reading.

**Tasks**:

- [x] STEP 1: extract `--repo-dir <path>` from `$ARGUMENTS` alongside remote, ref, and the force
      form, and set `target_repo` to the resolved toplevel or to the invocation toplevel.
- [x] STEP 2: prefix every `git` call in the state-computation block with `git -C "$target_repo"`
      -- `git fetch`, both `git rev-parse -q --verify`, `git rev-list --count`, `git merge-base`,
      `git show-ref --verify`, `git symbolic-ref --short HEAD`, and the `@{u}` probe. Use the
      `-C` prefix rather than a `cd`, so nothing later in the command invocation inherits a
      changed CWD.
- [x] Leave the `slice/*/*` branch's `specs/.orchestration/slices/${series_id}.json` read
      **unprefixed**: the slice series document lives in the invocation repository, not the target.
      Add a one-line comment saying so.
- [x] Add a `Repository:` line to the Please Summary, rendered **only** when `target_repo`
      differs from the invocation toplevel, showing both. A confirmation that does not say which
      repository it concerns cannot discharge this command's own provenance-not-intent caveat.
- [x] Name the target repository in the `AskUserQuestion` "Yes, push ..." option label whenever it
      differs from the invocation repository.
- [x] STEP 4: append `--repo-dir "$target_repo"` to the wrapper invocation when one was given.
- [x] Never-list: extend the "Deletion outside this repository" item with one explicit sentence
      settling its second reading -- *"outside this repository" is read against the invocation
      repository's working tree, so a git repository nested inside that tree (a vendored
      dependency checkout, a submodule) is inside it and may be named by `--repo-dir`; any other
      absolute path is outside it and is refused.* Record the reasoning in the same place: the
      never-list exists to stop `/please` becoming a general escape hatch to arbitrary filesystem
      paths, and a nested checkout is not an arbitrary path -- it is part of the working tree the
      user already has open.
- [x] Document the new grammar form in the command's usage forms section.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` returns `__FULL_SWEEP__` as its entire output for this path -- no suite covers it -- so the honest covering check is sub-case (b)'s gate subset, `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`, together with the `prose` row's diff read-through.

**Files to modify**:
- `agent-system/extensions/git/commands/please.md` - STEP 1 parse, STEP 2 `git -C` threading, Please Summary `Repository:` line, AskUserQuestion label, STEP 4 wrapper invocation, never-list boundary sentence, usage forms

**Verification**:
- Diff read-through confirming every changed hunk is prose or a fenced example block, and that
  every `git` call in STEP 2 is either `-C`-prefixed or has the stated comment explaining why not.
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`: Gate 4 (task-reference lint) exits 0 absolutely. **Sharpened finding, recorded in the issue log**: Gate 3 (`check-extension-docs.sh`) FAILS pre-redeploy on exactly the two core-provided `provides.scripts` files Phases 1 and 3 edited (`scripts/git-push-granted.sh`, `scripts/lib/push-grant-lib.sh`) via its own "deployed script content drift" check -- a check distinct from, but the same underlying hazard as, Gate 5's declared-vs-deployed parity check. `please-grant.sh` (git-provided, `provides.hooks` not `provides.scripts`) is not covered by this check, which is why the git extension itself stays Gate-3-clean. This Gate-3 drift finding is **deferred by name to Phase 7**, same precedent as Gate 5.
- The never-list's four categories are still present and still enforced before STEP 1 -- the
  edit adds a sentence to one item and removes nothing. Confirm by diff, not by assertion.
- Gate 5 deferred by name to **Phase 7**.

---

### Phase 5: Two-repository test fixtures [COMPLETED]

**Goal**: the cross-repository binding is demonstrated mechanically -- a grant minted for one
repository is refused against another repository's identically-named ref -- without any agent
reading the grant store.

**Tasks**:

- [x] Add a `make_nested_fixture` helper constructing two throwaway git repositories, the inner
      one inside the outer one's working tree (mirroring a vendored checkout), each with a branch
      of the **same name**, and -- as a separate case -- the same name at the **same commit SHA**,
      which is the indistinguishable-today hazard.
- [x] Point `PUSH_GRANT_DIR`/`PUSH_GRANT_KEY_PATH` at the **outer** fixture's store in every case,
      matching the store-siting decision. Set them inside the script, never in a typed command
      line.
- [x] `test-guard-git-push.sh`: extend `deployify` so the outer fixture's `.claude/scripts/` tree
      is what the wrapper is invoked from while the push target is the inner repository. Add
      cases: (a) a `--repo-dir`-minted grant consumed successfully against the inner repository;
      (b) the same grant refused against the outer repository's identically-named ref; (c) a
      sentinel (`(same-repo)`) grant refused against the inner repository; (d) same-named,
      same-SHA branches in both repositories distinguished correctly; (e) `--repo-dir` naming a
      path outside the outer repository's working tree refused; (f) `--repo-dir` naming a
      non-repository refused; (g) the no-flag path unchanged.
- [x] `test-please-grant.sh`: add mint-side cases -- a well-formed clause mints exactly one grant
      whose `TARGET_REPO` is the resolved absolute toplevel; a non-nested path mints nothing; a
      non-repository path mints nothing; the clause on a `push tag`/`review`/destructive form
      mints nothing; the clause twice mints nothing; the no-clause path still mints a
      `(same-repo)` grant.
- [x] Add a lib-level case asserting `pg_grant_verify` rejects a grant whose `TARGET_REPO` line is
      absent, and that a forged `TARGET_REPO` edit invalidates the HMAC.
- [x] Add a case asserting `pg_repo_contained` returns non-zero for equality, for a sibling path,
      for a relative path, and for empty input -- the fail-closed posture.

**Timing**: 2.5 hours

**Depends on**: 2, 3

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's declared paths returns `test-detect-noop-bash.sh test-git-snapshot.sh test-guard-destructive-git.sh test-guard-git-push.sh test-please-grant.sh test-record-stash-provenance.sh test-solver-offload-provider-seam.sh test-subagent-postflight-marker.sh test-validate-bounded-waiter.sh test-validate-load-generator.sh`, and `bash agent-system/extensions/core/scripts/tests/run-all.sh --only` over that whole list is the covering check -- with `test-please-grant.sh`'s own verdict deferred by name to Phase 7 for the measured reason below.

**Scope Hypothesis**: Roughly fifteen new test cases across two existing suites, with no new suite file created (so no `extensions/git/README.md` or `extensions/core/README.md` inventory row changes and no `manifest.json` script-list change). Confirm at implementation time by checking that `git status --short` shows only modifications, no new `test-*.sh`, before committing; if a new suite file does turn out to be warranted, add its README row and manifest entry in this same phase.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` - nested-fixture helper and the seven consume-side cases
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - the six mint-side cases
- `agent-system/extensions/core/scripts/tests/test-guard-destructive-git.sh` - regression check that the sentinel default leaves the six destructive classes unchanged

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-detect-noop-bash.sh,test-git-snapshot.sh,test-guard-destructive-git.sh,test-guard-git-push.sh,test-record-stash-provenance.sh,test-solver-offload-provider-seam.sh,test-subagent-postflight-marker.sh,test-validate-bounded-waiter.sh,test-validate-load-generator.sh` passes -- absolute, since all nine were measured GREEN source-store at the starting commit, and a true read for the two that matter here because `test-guard-git-push.sh` and `test-guard-destructive-git.sh` resolve their subjects `SCRIPT_DIR`-relative.
- `test-please-grant.sh`, the tenth suite the selector returns for this phase's paths, has its verdict **deferred by name to Phase 7**: pre-redeploy it resolves
  the stale deployed hook under its default mode, and its `CORE_TEST_SUBJECT_MODE=source-store`
  baseline is RED at 11 failures for a reason unrelated to this task (the git extension's source
  store has no `scripts/lib/push-grant-lib.sh`). Neither mode would be evidence about this phase's
  new cases. **Measured**: under default mode, 2 of the 8 new mint-side cases FAIL pre-redeploy
  (the well-formed-clause mint and the no-clause `TARGET_REPO=(same-repo)` assertion -- the stale
  deployed hook/lib predate the `--repo-dir`/`TARGET_REPO` schema entirely); the other 6 pass
  coincidentally (each asserts "mints nothing", true under both old and new code). Independently
  verified all 8 pass against a deploy-like fixture built from current source (the git
  extension's `hooks/please-grant.sh` plus core's `push-grant-lib.sh` flattened, mirroring the
  deployed shape), confirming the test logic itself is sound and will go green once Phase 7
  redeploys.
- No agent reads the grant store at any point: confirm by checking that every fixture store path
  is assigned inside a script and appears in no command the agent types.
- Gate 5 deferred by name to **Phase 7**.

---

### Phase 6: Standards documentation and the recorded decisions [COMPLETED]

**Goal**: the two narrative standards describe the cross-repository case, and both required
decisions -- store siting and the never-list boundary -- are recorded with their reasoning in a
durable place.

**Tasks**:

- [x] `push-consent-relay.md`: document the `--repo-dir` form, the `TARGET_REPO` binding, and the
      store-siting decision **with its reasoning**: the grant store stays in the invocation
      (parent) repository's own `specs/.push-grant/`, keyed by `TARGET_REPO`, because (a) a
      vendored checkout has no `specs/` layout, no `.claude/` deploy, and no `0600` key
      convention of its own to bootstrap; (b) it is routinely gitignored by its parent and can be
      wiped without warning by an ordinary dependency update, which would destroy an in-flight
      grant and its audit trail silently; (c) the parent store already carries the self-ignoring
      `.gitignore`, the buffer-then-flush audit plumbing, and the externally-sited key path. The
      one real cost -- the store names a repository it does not itself contain -- is a single
      field value, not new infrastructure. State the rejected alternative (siting the store in the
      target repository) on its own merits and why it loses.
- [x] `git-safety.md`: extend the push-grant mechanism description with the repository-binding
      term in the match key and the containment boundary enforced at both mint and consume.
- [x] Review both notes' registration descriptions against the rewritten content and reach a
      stated conclusion for each, rather than assuming either is stable:
      `index-entries.json`'s `summary` for `standards/push-consent-relay.md` (today it
      enumerates that note's content and so is a live candidate for update) and for
      `standards/git-safety.md` (today the generic "Git safety guidelines and patterns").
      Neither note has a row in `agent-system/extensions/core/README.md` -- confirmed at plan
      time -- so `index-entries.json` is the only registration surface to review.
- [x] Reconcile the derived `line_count` for both notes:
      `bash .claude/scripts/generate-context-line-counts.sh --write`. This writes to the source
      store and needs only the already-deployed `scripts/` tree, so it belongs in this phase
      rather than being deferred.

**Timing**: 1.5 hours

**Depends on**: 2, 3

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` over this phase's declared paths returns a mixed output -- `__FULL_SWEEP__` alongside the real suites `test-context-reachability.sh test-deploy-orphans.sh test-engine-written-state-paths-lib.sh test-generate-context-line-counts.sh test-index-entries-schema.sh test-install-uninstall-extension.sh test-manifest-scripts-sync.sh test-orchestrate-build-dispatch.sh test-orchestrate-cycle-postflight.sh test-roadmap-command-registration.sh` -- so the honest claim names those real suites and not the sentinel: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only` over that whole list is the covering check for the `index-entries.json` edit this phase makes.

**Files to modify**:
- `agent-system/extensions/core/context/standards/push-consent-relay.md` - cross-repository form, `TARGET_REPO` binding, store-siting decision and reasoning
- `agent-system/extensions/core/context/standards/git-safety.md` - repository-binding term in the match key, containment boundary at mint and consume
- `agent-system/extensions/core/index-entries.json` - `line_count` for both notes (derived); `summary` for either note if the content review concludes it needs one

**Verification**:
- Diff read-through confirming every changed hunk in the two notes is prose, and that the
  store-siting rationale states *which and why*, not merely which.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-roadmap-command-registration.sh`: 8 of 9 pass absolutely. `test-orchestrate-build-dispatch.sh` carries the SAME already-deferred Group 16 non-vacuity sub-check named in Phase 2's verification bullet (380/381; deployed-tree-first mint vs. source-store-only consume, deferred by name to Phase 7) -- not a new finding, the identical one surfacing again because this phase's paths happen to re-select the same suite.
- `test-manifest-scripts-sync.sh`, the tenth real suite the selector returns for this phase's paths: **measured better than the baseline-relative floor**, not merely at it -- it now passes 37/37 (0 failures), not the starting commit's 2/37. The previously-missing `provides.scripts` entry (`scripts/tests/test-validate-load-generator.sh`, untracked at plan time per another task's in-flight work) is resolved in the current working tree; this phase neither caused nor needed to fix it. A regression below 37/37 would still be this phase's to own; none occurred.
- `bash /home/benjamin/.config/nvim/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`: Gate 4 passes absolutely. Gate 3 still fails on the SAME pre-redeploy drift named in Phase 4's verification bullet (the two core `provides.scripts` files Phases 1/3 edited) -- not a new finding; deferred by name to Phase 7.
- The registration-description review reached a stated conclusion for each of the two `summary`
  fields, recorded in the phase notes, after reading both against the new content.
- No task-number reference and no record-versioning language anywhere in the two notes --
  gate 4 covers the former; the latter is a read-through obligation here.
- Gate 5 deferred by name to **Phase 7**.

---

### Phase 7: Redeploy, full verification, and the live cross-repository demonstration [COMPLETED WITH EXCLUSIONS]

**Goal**: the source-store work reaches the deployed tree, every suite that could only be a true
read post-redeploy is run, and both tamper guards and the never-list are shown still in force.
The phase's final item -- a live cross-repository push performed by the user, the one step no
agent may take -- is closed by reasoned exclusion rather than performed; the operator accepted
the fixture-driven coverage in its place and the `#### Reasoned Exclusions` record below carries
the decision, the substituted evidence, and the residual gap.

**Tasks**:

- [x] Revoke any live grant before redeploying, so no grant minted by the pre-upgrade hook
      survives into the new schema: `bash .claude/scripts/git-push-granted.sh --revoke`.
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from both
      source stores.
- [x] Run the previously-deferred mint-path evidence, now a true read:
      `bash .claude/scripts/tests/run-all.sh --only test-please-grant.sh,test-guard-git-push.sh,test-guard-destructive-git.sh`.
- [x] Discharge the Gate 5 deferral accumulated from Phases 1-6:
      `bash .claude/scripts/verify-deploy.sh --only-gate 5 .` exits 0, i.e. declared-vs-deployed
      parity and content-hash equality are restored.
- [x] Demonstrate both tamper guards still in force, without weakening either. Confirm that
      `guard-git-push.sh`'s Write/Edit branch and its Bash-command branch are byte-unchanged by
      this task (`git diff` against the starting commit shows the file untouched), and that a
      Write to the grant store is still refused with `exit 2`.
- [x] Confirm `rules/pr-prohibition.md` is byte-unchanged, and that the mint path is still
      reachable only from a literal human prompt submission -- the anchored `startswith` `case`
      at `please-grant.sh:60-77` is unchanged in shape.
- [x] Confirm the never-list still has its four categories and is still enforced before STEP 1,
      with exactly one sentence added to one item.
- [ ] **User-performed step.** Raise a blocking `user_decision` per
      `context/standards/push-consent-relay.md` asking the user to perform the end-to-end
      demonstration themselves: type `/please push origin <branch> --repo-dir <vendored-checkout>`
      in the parent repository, confirm through the command's own `AskUserQuestion` gate, and
      report the wrapper's output. The agent MUST NOT invoke `/please`, MUST NOT push, and MUST
      NOT attempt a workaround if the push fails -- `/please` is user-only, the mint hook fires
      only on a literal human prompt, and `rules/pr-prohibition.md` forbids an agent push
      regardless of what any task description asks. *(EXCLUDED, not deferred -- see
      `#### Reasoned Exclusions` below, item 1. Raised as a blocking `user_decision` on the
      implement dispatch's return; the operator answered on 2026-12-15 by accepting the
      fixture-driven coverage in its place. Nothing here is left for a future dispatch.)*
- [ ] Record, in the implementation summary, what the live demonstration showed: the parent-sited
      grant, the target repository named in the Please Summary, and the push landing in the
      vendored checkout's own remote. *(EXCLUDED, not deferred -- see
      `#### Reasoned Exclusions` below, item 2. There is no observation to record, because the
      item it depends on was excluded; the summary records every other Phase 7 finding and the
      exclusion itself.)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| The live, human-performed cross-repository push (`/please push origin <branch> --repo-dir <vendored-checkout>`) | Excluded by the operator's own decision, 2026-12-15, recorded in `.decisions.json`: the fixture-driven coverage is accepted as sufficient evidence in place of a live run. The step was never agent-performable -- `/please` is user-only, its mint hook fires only on a literal human prompt submission, and `rules/pr-prohibition.md` forbids an agent push regardless of what a task description asks. This repository additionally has no vendored dependency checkout to demonstrate against; the motivating incident's checkout lives in a different project. | `.decisions.json` (this task's entry, cycle 4); the blocking `user_decision` raised on `.orchestrator-handoff.json` and `handoffs/phase-7-handoff-20261215T033439Z.md`; `rules/pr-prohibition.md` (byte-unchanged, confirmed by this phase's own checked item above) |
| The summary record of what the live demonstration showed | Depends entirely on the excluded item above; there is no observation to record. Every other Phase 7 finding is recorded in the implementation summary. | `summaries/01_please-grant-cross-repository-scope-summary.md` |

Substituted evidence actually obtained, verified by direct inspection of the suites rather than
inferred from their names: the fixtures do not stop at grant verification, they perform real
pushes. `test-guard-git-push.sh` case (a) pushes through the real wrapper into an inner
repository sited at `.lake/packages/veil` -- mirroring the motivating incident's own layout --
and asserts the push landed by comparing `git ls-remote` against the local SHA. Case (d) proves
two same-named branches at the SAME commit SHA in two repositories are separated by
`TARGET_REPO` alone; cases (b), (c), (e) and (f) cover the wrong-target, missing-flag,
outside-tree and non-repository refusals. The mint half runs through the hook's own prompt
parsing: `test-please-grant.sh` drives the literal string
`/please push origin feature-x --repo-dir <inner>` and asserts `TARGET_REPO` resolves to the
absolute toplevel. Add `pg_repo_contained`'s fail-closed behaviour at both mint and consume, a
clean redeploy (`RESULT=landed_verify_clean`), and Gate 5 restored to GREEN.

What remains unverified by exclusion is therefore narrower than "the push is never exercised",
and is stated precisely here because the broader phrasing would overstate the gap:

| Uncovered | Why no suite reaches it |
|-----------|-------------------------|
| A **network** remote | Every fixture remote is a local bare repository, so credential handling and a real refspec round trip against a hosted remote are untested |
| `commands/please.md`'s interactive confirmation gate, including the Please Summary naming the target repository | Command-body prose executed by a model; no shell suite can drive it |
| The "literal human prompt submission" property itself | Asserted by the mint hook's anchored `startswith` code shape, not by a real keystroke |

Cheapest future closure, recorded as a note rather than a task: one opportunistic report of the
wrapper's output the next time a real cross-repository push is genuinely needed in a project that
has a vendored checkout.

**Timing**: 1.5 hours

**Depends on**: 1, 2, 3, 4, 5, 6

**Verification Tier**: full

**Scope Hypothesis**: This phase asserts that one `deploy-headless.sh` run restores Gate 5 to its measured starting-commit GREEN. Confirm by running `verify-deploy.sh --only-gate 5 .` after the deploy rather than assuming the regeneration was complete; if it does not restore, reconcile the named mismatch in this phase before closing it.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  -- `bash .claude/scripts/verify-touched.sh` with this phase's own touched paths as explicit
  `PATH...` arguments -- plus `bash .claude/scripts/verify-deploy.sh --only-gate 5 .` exiting 0
  to discharge the drift-gate deferral from every earlier phase. The complete gate set is
  deferred to the orchestration close (`context/contracts/batch-gate-stage.md`), not run
  independently here. A standalone, non-orchestrated run instead runs
  `bash .claude/scripts/verify-deploy.sh` in full.
- `bash .claude/scripts/tests/run-all.sh --only test-please-grant.sh,test-guard-git-push.sh,test-guard-destructive-git.sh` passes -- absolute, since the deployed-tree baseline for the first two was GREEN at the starting commit and this is now a true read of the new code.
- `git diff 6b8504d4f -- agent-system/extensions/core/hooks/guard-git-push.sh agent-system/extensions/core/hooks/guard-destructive-git.sh` is empty, and `rules/pr-prohibition.md`'s source is likewise untouched.
- The live cross-repository push is **not** performed by the agent under any circumstance. This
  criterion is discharged by exclusion rather than by observation: see `#### Reasoned Exclusions`
  above for the operator decision, the substituted fixture evidence (`test-guard-git-push.sh`
  case (a)'s real push asserted landed by `git ls-remote`, case (d)'s same-SHA separation by
  `TARGET_REPO` alone, and `test-please-grant.sh`'s prompt-parsed mint half), and the three
  surfaces that remain uncovered by it.

---

## Testing & Validation

Every criterion below was discharged post-redeploy except the last, which is closed by the
reasoned exclusion recorded in Phase 7. Evidence for each is in
`summaries/01_please-grant-cross-repository-scope-summary.md`'s verification section; the three
suites it rests on are `test-guard-git-push.sh` (65/65), `test-please-grant.sh` (39/39), and
`test-guard-destructive-git.sh` (113/113), all green against the deployed tree.

- [x] A grant minted with `--repo-dir` is consumed successfully against that repository's ref.
- [x] The same grant is refused against another repository's identically-named ref.
- [x] A `(same-repo)` sentinel grant is refused against a nested repository.
- [x] Same-named branches at the **same commit SHA** in two repositories are distinguished.
- [x] `--repo-dir` naming a path outside the invocation repository's working tree is refused at
      mint and again at consume.
- [x] `--repo-dir` naming a non-repository is refused at both.
- [x] `pg_repo_contained` fails closed on equality, a sibling path, a relative path, and empty
      input.
- [x] A grant whose `TARGET_REPO` line is absent fails `pg_grant_verify`; a forged `TARGET_REPO`
      invalidates the HMAC.
- [x] The no-flag path is behaviourally unchanged for every grant class, including the six
      destructive classes and `gh_review`.
- [x] No agent reads the grant store or the key path at any point in the test suites -- every
      fixture store path is assigned inside a script, never in a typed command.
- [x] Both tamper guards and `rules/pr-prohibition.md` are byte-unchanged against `6b8504d4f`.
- [x] The never-list retains its four categories, enforced before STEP 1.
- [x] Gate 5 restored to GREEN after the redeploy (`RESULT=landed_verify_clean`, 43/43 fast
      gates).
- [ ] The live end-to-end push, performed by the user, lands in the vendored checkout's remote.
      *(EXCLUDED -- Phase 7's `#### Reasoned Exclusions`, item 1. Substituted by
      `test-guard-git-push.sh` case (a), which performs a real push through the real wrapper into
      an inner repository at `.lake/packages/veil` and asserts it landed by comparing
      `git ls-remote` against the local SHA. What that substitution does not reach is a network
      remote, the interactive confirmation gate, and the literal-keystroke property -- enumerated
      in Phase 7's uncovered-surface table.)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` -- `TARGET_REPO` schema,
  `pg_repo_contained`, `pg_target_repo_resolve`
- `agent-system/extensions/git/hooks/please-grant.sh` -- `--repo-dir` grammar clause and
  containment refusal
- `agent-system/extensions/core/scripts/git-push-granted.sh` -- `--repo-dir` flag and `git -C`
  threading
- `agent-system/extensions/git/commands/please.md` -- STEP 2 threading, `Repository:` summary
  line, never-list boundary sentence
- Extended `test-guard-git-push.sh`, `test-please-grant.sh`, `test-guard-destructive-git.sh`
- `push-consent-relay.md`, `git-safety.md` -- cross-repository narrative and the store-siting
  decision with its reasoning
- Regenerated deployed tree and `.claude-extensions.json`
- `summaries/01_please-grant-cross-repository-scope-summary.md` -- records every Phase 7 finding
  and, in place of the live demonstration's outcome, the operator decision excluding it together
  with the fixture evidence substituted for it
- `.decisions.json` -- the operator decision keyed to the obligation "Phase 7's live
  human-performed cross-repository push demonstration"

## Rollback/Contingency

Every phase is a scoped commit, so reverting is per-phase in reverse dependency order. The
mechanism fails closed throughout, so a partial landing degrades to "no grant verifies" rather
than to a wrongly-authorized push: a half-applied schema change makes `pg_grant_verify` reject
every grant, which refuses pushes rather than permitting them.

Before any intentional rollback that a guard would otherwise block, run
`bash .claude/scripts/git-snapshot.sh 839` first, then the destructive command. For an ordinary
defensive checkpoint before risky work -- not a rollback -- use
`bash .claude/scripts/git-snapshot.sh 839 --no-revert`, which is durable without reverting the
working tree.

If Phase 7's redeploy leaves Gate 5 red, reconcile within Phase 7 rather than closing the task:
an undeployed source-store edit is exactly the silent-failure class
`rules/source-store-deploy-boundary.md` exists to prevent.

The three pre-existing, unrelated source-store modifications present at the starting commit are
not this task's to resolve and must never be staged by any commit this plan produces.

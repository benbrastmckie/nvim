# Implementation Summary: Task #839

- **Task**: 839 - /please grant cross-repository scope
- **Status**: [COMPLETED]
- **Started**: 2026-12-15T00:00:00Z
- **Completed**: 2026-12-15T03:46:56Z
- **Effort**: ~6 hours
- **Dependencies**: None
- **Artifacts**: plans/01_please-grant-cross-repository-scope.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Threaded one `--repo-dir <path>` target-repository argument through both halves of the `/please`
push-grant mechanism (the mint hook and the consume wrapper), and made the grant *bind* that
repository — via a new `TARGET_REPO` field in the HMAC-signed grant body and a required-equality
term in the match predicate — rather than merely carry it. All seven phases are now closed:
phases 1-6 `[COMPLETED]`, and Phase 7 `[COMPLETED WITH EXCLUSIONS]` — every agent-performable
redeploy and verification step is complete and green, and the one remaining item, a real
cross-repository push performed and reported by the user, was excluded by the operator's own
decision (recorded in `.decisions.json`, cycle 4): the 15+ fixture-driven cross-repository test
cases — several of which perform real pushes through the actual wrapper against a local inner
repository — are accepted as sufficient evidence in place of a live human-performed
demonstration. The full Reasoned Exclusions record, including what remains genuinely unverified
by this exclusion (a network remote, the command-body confirmation prose, and the "literal human
prompt" property itself), lives in the plan's Phase 7 section.

## What Changed

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` — added `pg_repo_contained`
  (purpose-built, fail-closed containment predicate — deliberately not the file-scope
  Containment rule's fail-open posture) and `pg_target_repo_resolve`; defined the
  `PG_TARGET_REPO_SAME="(same-repo)"` sentinel; threaded `TARGET_REPO` through
  `pg_grant_write`/`pg_grant_verify`/`pg_grant_find_match`/`pg_grant_mint`/`pg_grant_consume` as
  trailing optional positionals, so every existing call site (confirmed by grep, not edited)
  stays byte-identical.
- `agent-system/extensions/git/hooks/please-grant.sh` — `--repo-dir <path>` grammar clause
  (stripped from `TEXT` before the three push regexes run, which are themselves unchanged),
  ambiguity refusal (duplicate clause, no following path token), non-`push_branch`-form refusal,
  mint-time containment refusal, target-scoped `HEAD_SHA` resolution, the 8th `pg_grant_mint`
  argument, and extended success/refusal text naming the target repository.
- `agent-system/extensions/core/scripts/git-push-granted.sh` — `--repo-dir` flag; `cd
  "$PROJECT_ROOT"` kept unconditional (the store-siting decision made executable) with every
  repository-scoped git call (push, tracking precondition, prior-upstream read, set-upstream)
  prefixed with `git -C "$target_repo"` instead; consume-time containment re-check; extended
  usage/error/success text.
- `agent-system/extensions/git/commands/please.md` — STEP 1 parses `--repo-dir`; STEP 2's entire
  state-computation block is `git -C`-prefixed (the slice-series-document read stays unprefixed,
  with a comment explaining why); a `Repository:` line in the Please Summary and a target-naming
  `AskUserQuestion` label render only when the target differs from the invocation repository;
  STEP 4 appends `--repo-dir` to the wrapper invocation; the never-list's "outside this
  repository" item gained one explicit settled-reading sentence; the usage section documents the
  new grammar forms.
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` — a `make_nested_fixture`
  helper (outer + inner repository, same-named branches, with a `same_sha=1` mode that fetches
  the exact same commit object into both so the two are genuinely indistinguishable by SHA
  alone) and seven consume-side cross-repository cases, plus two lib-level cases (TARGET_REPO
  absent/forged) and one `pg_repo_contained` fail-closed probe.
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` — six mint-side
  cross-repository cases (well-formed clause, non-nested path, non-repository path, combined
  with push-tag/review/destructive forms, duplicate clause, no-clause sentinel regression).
- `agent-system/extensions/core/scripts/tests/test-guard-destructive-git.sh` — one regression
  case confirming the sentinel default leaves the six destructive classes' existing 7-argument
  `pg_grant_mint` / 5-argument `pg_grant_consume` call sites unaffected.
- `agent-system/extensions/core/context/standards/push-consent-relay.md` — a new
  "Cross-Repository Scope" section: the `--repo-dir` form, the `TARGET_REPO` binding, the
  store-siting decision with its full reasoning (three reasons for parent-sited-and-keyed, and
  the rejected target-sited alternative stated on its own merits), and the never-list's settled
  second reading.
- `agent-system/extensions/core/context/standards/git-safety.md` — extended the push-grant
  mechanism description with the repository-binding match-key term and a pointer to the full
  mechanism.
- `agent-system/extensions/core/index-entries.json` — `line_count` reconciled for both notes;
  `push-consent-relay.md`'s `summary` extended to name the cross-repository form (its summary
  already enumerated content); `git-safety.md`'s generic summary left unchanged on a stated
  conclusion (it is deliberately non-enumerating and the new term is one more subtopic under an
  already-generic description).
- Regenerated deployed tree and `.claude-extensions.json` via `deploy-headless.sh`
  (`RESULT=landed_verify_clean`, 43/43 fast gates green).

## Decisions

- **Store siting: the grant store stays in the invocation (parent) repository**, keyed by the
  new `TARGET_REPO` field, never relocated to the target repository. Reasoning (full form in
  `push-consent-relay.md`'s new section): a vendored checkout typically has no `specs/` layout,
  no `.claude/` deploy, and no key convention of its own to bootstrap; it is routinely gitignored
  by its parent and can be silently wiped by an ordinary dependency update, which would destroy
  an in-flight grant and its audit trail; and the parent store already carries the self-ignoring
  `.gitignore`, the buffer-then-flush audit plumbing, and the externally-sited key path. The
  rejected alternative (siting the store in the target repository) was evaluated on its own
  merits and loses for the mirror-image versions of the same three reasons.
- **`cd "$PROJECT_ROOT"` stays unconditional in `git-push-granted.sh`**; every repository-scoped
  git call uses `git -C "$target_repo"` instead. A conditional `cd "$target_repo"` would relocate
  the CWD-relative grant store into the target repository, defeating the store-siting decision
  above — this corrects a direct contradiction between the research report's own Recommendations
  1 and 4, caught and resolved during planning, not during implementation.
- **The never-list's "outside this repository" is read against the invocation repository's own
  working tree.** A git repository nested inside that tree (a vendored checkout, a submodule) is
  INSIDE it and may be named by `--repo-dir`; any other absolute path is outside it and refused.
  A nested checkout the user already has open in their own working tree is not an arbitrary
  filesystem path — it is part of that tree, not an escape from it.
- **`pg_repo_contained` is purpose-built and fail-closed**, deliberately not a reuse of the
  file-scope Containment rule's fail-open predicate — this is a security boundary (which
  repositories `--repo-dir` may ever name), and the two postures must never be conflated.
- **`index-entries.json`'s `git-safety.md` summary was reviewed and deliberately left
  unchanged**, not merely assumed stable: it is a generic, non-enumerating description already
  covering every subtopic in the file, including the pre-existing push-grant section this task
  extended.

## Plan Deviations

- **Phase 2 verification**: `test-orchestrate-build-dispatch.sh`'s Group 16 non-vacuity sub-check
  failed pre-redeploy (380/381) because its own `MINT_HOOK` resolves deployed-tree-first while
  its `GUARD_HOOK` resolves source-store-only — the same deploy-tree-first hazard already
  identified for `test-please-grant.sh`, newly found in a second suite. Confirmed via direct
  reproduction this was staleness only (matched-schema mint+consume measured exit 0); resolved
  automatically once Phase 7 redeployed (confirmed 381/381 post-redeploy).
- **Phase 4 verification**: `verify-deploy.sh --only-gate 3,4` failed Gate 3 pre-redeploy on the
  two core `provides.scripts` files Phases 1/3 edited (deployed script content drift, the same
  root cause as the Gate 5 deferral, caught by a different gate). Resolved automatically once
  Phase 7 redeployed (confirmed Gate 3 green post-redeploy).
- **Phase 5 verification**: 2 of the 8 new `test-please-grant.sh` mint-side cases failed
  pre-redeploy for the identical deploy-tree-first reason; independently verified all 8 against a
  deploy-like fixture built from current source before committing, then confirmed all 8 (and the
  rest of the suite) green post-redeploy.
- **Phase 5 lint**: `deploy-headless.sh`'s own fast-gate verification caught 4 shellcheck
  findings in the new test code on the first redeploy attempt (3 unused-variable warnings from a
  discarded `read -r` field, 1 `cd` missing `|| exit`). Fixed, re-verified clean, then redeployed
  successfully.
- **Phase 7, final task**: the live end-to-end demonstration was raised as a blocking
  `user_decision` (this repository has no vendored dependency checkout of its own; the
  motivating incident's own checkout, `.lake/packages/veil`, lives in a different, Lean-based
  repository). The operator answered in cycle 4 (2026-12-15T03:40:10Z, recorded in
  `.decisions.json`): mark the task done without the live demo, accepting the fixture-driven
  coverage as sufficient evidence. Phase 7 is accordingly closed `[COMPLETED WITH EXCLUSIONS]`
  with a full `#### Reasoned Exclusions` record rather than performed — see Follow-ups for the
  cheapest future closure, recorded as a note rather than a pending task.

## Verification

- Build: N/A (no compiled artifact)
- Tests: `test-guard-git-push.sh` (65/65), `test-please-grant.sh` (39/39), and
  `test-guard-destructive-git.sh` (113/113) all green, deployed, post-redeploy — including every
  new cross-repository and lib-level case this task added. `test-orchestrate-build-dispatch.sh`
  (381/381) and the full Phase 6 covering-suite set also green post-redeploy.
- Gates: `verify-deploy.sh --only-gate 5 .` (declared-vs-deployed parity + content-hash
  equality) and `--only-gate 3,4` (doc-lint, task-reference lint) both green post-redeploy.
  `deploy-headless.sh` itself: `RESULT=landed_verify_clean`, 43/43 fast gates.
- Files verified: Yes — every edited file syntax-checked (`bash -n`) and, where directly
  hand-exercisable, dry-run against a deploy-like fixture before relying on the suite's own
  (pre-redeploy, deploy-tree-first) verdict.
- Tamper guards and never-list: `guard-git-push.sh` and `guard-destructive-git.sh` are
  byte-unchanged against the starting commit (`6b8504d4f`) by `git diff`; the anchored
  `case "$STRIPPED" in ... esac` prefix-match block in `please-grant.sh` (lines 62-80) is
  byte-identical to the starting commit; `rules/pr-prohibition.md` (both the deployed copy and
  the git extension's own source-store copy) is byte-unchanged; the never-list retains its four
  categories, enforced before STEP 1, with exactly one sentence added to the "Deletion outside
  this repository" item.
- Cross-repository binding, demonstrated mechanically (no agent ever read the grant store or key
  path — every fixture store path was assigned inside a script, never in a typed command):
  a grant minted with `--repo-dir` is consumed successfully against that repository's ref and
  refused against another repository's identically-named ref, including when both branches
  resolve to the EXACT same commit SHA (`test-guard-git-push.sh`'s cross-repo case (d)); a
  `(same-repo)` sentinel grant is refused against a nested repository and vice versa;
  `--repo-dir` naming a path outside the invocation repository's working tree, or a
  non-repository, is refused at both mint and consume; `pg_repo_contained` fails closed on
  equality, a sibling path, a relative path, and empty input; a grant whose `TARGET_REPO` line is
  absent fails `pg_grant_verify`, and a forged `TARGET_REPO` invalidates the HMAC.

## Impacts

- `/please push <remote> <branch> --repo-dir <path>` (and the `to <remote>` form) now authorizes
  a push into a git repository nested inside the current one, closing the motivating failure:
  a grant minted in a parent repository can finally be consumed against a vendored dependency
  checkout's own identically-named ref, through the exact sanctioned wrapper
  (`git-push-granted.sh --repo-dir <path>`) the mint hook's own success line now prints.
- Every other grant class (`push_tag`, the six destructive classes, `gh_review`) is behaviourally
  unchanged: each still mints and matches the `(same-repo)` sentinel exactly as before this field
  existed, confirmed by the Phase 5 regression case and the full suite run.

## Follow-ups

- **Live demonstration excluded by operator decision, not performed.** The task's own `DONE
  WHEN` wording named a real, human-performed cross-repository push as part of the acceptance
  criterion; the operator decided (cycle 4, `.decisions.json`) to accept the fixture-driven
  coverage in its place and close the task now. Cheapest future closure, if ever wanted: the
  next time a real cross-repository push is genuinely needed in a project with a vendored
  checkout, type `/please push origin <branch> --repo-dir <path-to-vendored-checkout>`, confirm
  through the command's own `AskUserQuestion` gate, and note the wrapper's output wherever that
  work is tracked — an opportunistic report, not a pending obligation of this task.

## References

- `specs/839_please_grant_cross_repository_scope/plans/01_please-grant-cross-repository-scope.md`
- `specs/839_please_grant_cross_repository_scope/reports/01_please-grant-cross-repository-scope.md`
- `agent-system/extensions/core/context/standards/push-consent-relay.md`
- `agent-system/extensions/core/context/standards/git-safety.md`

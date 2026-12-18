# Implementation Summary: Task #840

- **Task**: 840 - Open /please to any git command behind a verbatim echo, add merge and remote-write grants, resolve the grant store from one root, and name merging in the prohibition
- **Status**: [COMPLETED]
- **Started**: 2026-12-14T16:35:32Z
- **Completed**: 2026-12-18T21:10:00Z
- **Effort**: 14 hours (planned)
- **Dependencies**: None
- **Artifacts**: plans/01_please-open-git-grammar.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Replaced `/please`'s closed git-command grant grammar with one open class covering any git
subcommand, minted single-use and HMAC-signed and bound to the exact executing argv. Landed in
five ordered phases on one shared set of security-bearing grant files: single-root grant-store
resolution, the open `git_command` class itself, `gh`-side merge/remote-write grant classes,
the prohibition and relay text describing the built forms, and a final redeploy phase that made
every edit live and discharged all six DONE WHEN demonstrations against the running system.

## What Changed

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` — single-root grant-store
  resolution (`pg_project_root()`), the new `git_command` `PG_ACTION_CLASSES` value and its
  base64 `ARGV`-binding schema field threaded through write/verify/`PG_F_ARGV`, `pg_argv_canonicalize`
  plus `pg_grant_consume_argv` for byte-for-byte argv matching, new `gh`-side
  `merge`/`base_retarget`/`delete_merged_branch`/`close_without_merging` classes.
- `agent-system/extensions/git/hooks/please-grant.sh` — the open `git_command` recognition arm
  (reached only after every existing specific form fails to match), the never-list enforced
  before mint, and the new merge/remote-write mint arms.
- `agent-system/extensions/core/hooks/guard-destructive-git.sh` — form-by-form open-class
  verdicts recorded in the predicate-composition header (REACHES for the six destructive
  classes and the foreign-stash predicate; NEVER REACHES for over-staging and the
  history-rewrite predicate).
- `agent-system/extensions/core/hooks/guard-gh-write.sh` — new Responsibility C dispatch for the
  merge/remote-write classes (checked only after Responsibility B's unconditional tamper check),
  the execution-time `--admin` eligibility check, and the recorded `gh_review`-already-reaches-
  `approve` finding.
- `agent-system/extensions/core/hooks/guard-git-push.sh` — confirmed Responsibility B stays
  unreachable by the open class (new negative test case, no behavior change).
- `agent-system/extensions/core/scripts/git-push-granted.sh` — reconciled the `cd
  "$PROJECT_ROOT"` comment with the new single-root resolution.
- `agent-system/extensions/git/commands/please.md` — the authorizable-command list with refusal
  reasons, the exact-argv echo in STEP 2, and usage-block/documentation entries for every new
  form including the package-repo push-only-SSH-URL note.
- `agent-system/extensions/core/rules/pr-prohibition.md` — merging, base retarget, remote-branch
  deletion, and close-without-merging named among prohibited operations with their command
  spellings and scoped exception.
- `agent-system/extensions/core/context/standards/push-consent-relay.md` — a new section
  generalizing the relay mechanism's documented scope to every grant class, not only push.
- `agent-system/extensions/core/index-entries.json` — `push-consent-relay.md`'s `summary` and
  `line_count` brought into agreement with the changed document.
- `agent-system/extensions/core/scripts/tests/test-guard-gh-write.sh` — new suite (17 cases);
  `test-please-grant.sh`, `test-guard-git-push.sh`, `test-guard-destructive-git.sh` extended with
  nested-repository, override-still-wins, open-class, never-list, and tamper-guard cases.
- Fixed two pre-existing defects uncovered along the way: `please-grant.sh`'s LIB resolution
  (assumed the deployed flattened tree, silently degraded source-store invocation) and
  `test-orchestrate-build-dispatch.sh`'s `MINT_HOOK` resolution (hardcoded deployed-first,
  ignoring `CORE_TEST_SUBJECT_MODE`).
- Redeployed the whole tree (`deploy-headless.sh`, run twice because a further source-store fix
  landed between runs) and re-ran every suite against the deployed copies.

## Decisions

- Owner ruling FULLY OPEN: the open class covers any git subcommand; the never-list and both
  tamper guards (`guard-git-push.sh` Responsibility B, `guard-gh-write.sh` Responsibility B) are
  the only things deliberately not opened by it.
- `gh_review` already reaches `approve` (`gh pr review <n> --approve` matches Responsibility A's
  existing detector regardless of state flag), so no separate `approve` grant class was added.
- The merge grant's head-SHA binding reuses the existing local-HEAD-at-mint-time convention
  `gh_review` already used, deliberately not a GitHub-API-resolved PR head, keeping the
  head-moved demonstration hermetic (no network call).
- `--admin` is not part of the mint grammar at all; it is an execution-time-only decision
  (`_guard_gh_write_admin_eligible()`), failing closed on any unresolvable requirement and
  leaving the grant unconsumed on refusal so a retry without `--admin` can still succeed.

## Plan Deviations

- **Phase 1** altered (not a declared task): fixed `please-grant.sh`'s own pre-existing LIB
  resolution defect, confirmed present at the starting commit via a clean worktree, that blocked
  Phase 1's own stated verification command.
- **Phase 2** altered (not a declared task): fixed `test-orchestrate-build-dispatch.sh`'s
  `MINT_HOOK` resolution, a pre-existing gap the schema widening surfaced as a false suite
  failure.

## Verification

- Build: N/A (shell/markdown/JSON only)
- Tests: Passed — `test-please-grant.sh`, `test-guard-git-push.sh`, `test-guard-destructive-git.sh`,
  `test-guard-gh-write.sh` all pass against the **deployed** tree with `CORE_TEST_SUBJECT_MODE`
  unset (4 passed, 0 failed), re-confirmed in this dispatch.
- Gates 3 and 5 (deployed-vs-source drift) re-confirmed PASS (`verify-deploy.sh --only-gate
  3,5`: 3 check(s), 0 failure(s)) in this dispatch, after the eager-load baseline follow-up
  commit brought the deployed tree back into parity with the source store.
- `verify-touched.sh` over this task's 18 touched paths, re-run in this dispatch (foreground,
  bounded timeout): 44 passed, 2 failed. Both failures are pre-existing and unrelated to this
  task's edits — `test-verify-deploy-context-budget.sh`'s gate13 orphan finding
  (`tmp/mail-guard-audit.log`, from the unrelated email extension) and
  `test-lint-unit-integration-boundary.sh`'s report of ~16 slice/solver/offload/discharge-blocker
  suites with no `suite-classification.data` row — matching the finding already recorded during
  this task's own implementation (dispatch_seq 2) and correctly deferred to the once-per-batch
  orchestration-close sweep rather than fixed here.
- All six DONE WHEN live demonstrations (open-class mint/consume with echo-equals-executed-argv;
  merge grant refusing after the head moves; mint/consume agreement from a nested repository;
  never-list refusal before mint; both tamper guards still refusing with a live grant; prohibition
  text matching the built forms) were run live against the deployed hooks in a throwaway fixture
  repository and recorded with their commands and observed output.
- Files verified: Yes.

## Impacts

- `/please` can now authorize any git subcommand (outside the never-list) via a single-use,
  argv-bound grant, removing the prior closed-grammar failure mode where a correctly-worded but
  unrecognized command was unauthorizable by construction.
- `/please merge`/base-retarget/delete-merged-branch/close-without-merging are now grantable
  `gh`-side operations, closing the gap where a verified-ready pull request could not be merged
  by an agent because no grant form covered it.
- The grant store now resolves from one root, so a mint performed at the invocation root and a
  consume attempted from a nested package repository agree on which store to read.

## Follow-ups

- The pre-existing `tmp/mail-guard-audit.log` orphan (gate13) and the ~16 slice/solver/offload/
  discharge-blocker suites missing a `suite-classification.data` row remain open, unrelated to
  this task, and deferred to the once-per-batch orchestration-close gate sweep per the dispatch's
  Batch Gate Deferral directive.
- The contingency `gh-merge-granted.sh` execution-time wrapper named in the plan's Scope
  Hypothesis never materialized: `guard-gh-write.sh` performs the live `--admin` eligibility
  check itself, so the dedicated wrapper was unnecessary.

## References

- `specs/840_please_open_git_command_grammar/plans/01_please-open-git-grammar.md`
- `specs/840_please_open_git_command_grammar/issues.jsonl`
- `specs/840_please_open_git_command_grammar/progress/phase-1-progress.json` through `phase-5-progress.json`

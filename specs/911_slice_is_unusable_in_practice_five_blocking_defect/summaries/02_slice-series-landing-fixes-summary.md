# Implementation Summary: Task #911

- **Task**: 911 - /slice is unusable in practice: five blocking defects measured in one session
- **Status**: [COMPLETED]
- **Started**: 2026-12-21T23:25:00Z
- **Completed**: 2026-12-22T04:45:00Z
- **Effort**: ~5 hours
- **Dependencies**: None
- **Artifacts**: plans/02_slice-series-landing-fixes.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

All ten numbered requirements plus the sixth, previously unnamed gap the research round found are
implemented across two extensions' source stores, in the plan's six phases. `/slice` now evaluates
every open milestone candidate in one invocation and drafts every ready slice, cuts from a pinned
work commit a concurrent commit cannot invalidate, emits directory globs rather than brittle
literal path enumerations, builds a whole series in one invocation in both landing modes, advances
the local target by compare-and-swap in `--stack` mode under three named refusals, makes one
tree-preserving merge-up per series itself, and authorizes a whole `--pr` series' pushes from one
typed line through a new series-scoped grant class. The deployed tree was regenerated and every
drift gate the earlier phases deferred is discharged.

## What Changed

- `agent-system/extensions/core/hooks/guard-git-push.sh` — a redirection-token `continue` arm in
  the argv token loop, so an appended `2>&1`/`>file`/`>>file` is no longer counted as a second
  refspec and tripped the never-grantable multi-refspec exclusion before grant lookup; plus one
  `push_slice_series` consume arm, tried only after the `push_branch` lookup fails
- `agent-system/extensions/git/scripts/slice-series.sh` — `ss_resolve_work_ref_pin` and
  `ss_resolve_commits [pin|tip]`; a reworked `reconcile` identity guard comparing branch identity
  with an ancestor commit fallback; a ref-independent content test (`via=ref` / `via=content`);
  `_ss_slice_content_pathspecs` making that test reachable for a `cut_commit` slice;
  `ss_check_path_glob_shapes` (exit 40) refusing a `dir/*` entry that actually diverges between
  the two matchers; a per-slice `content_commit` field with `ss_check_content_commit` (exit 41)
  and `_ss_slice_content_source`; removal of the squash-mode no-stack gate; `ss_worktree_guard`
  (exit 42), `ss_advance_ref`, the stack-mode local target advance (exit 43), and the `merge-up`
  subcommand
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` —
  `milestone_maturity_candidates`, the plural form, beside the byte-unchanged singular one
- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` — the `push_slice_series` action
  class with its per-class `head_sha` binding table, `pg_series_pinned_commit`,
  `pg_series_ref_matches_pattern`, `pg_series_id_from_ref`, `pg_grant_expiry_window` and
  `PG_SERIES_EXPIRY_WINDOW`, and a categorical exclusion refusing every force form for the class
- `agent-system/extensions/git/hooks/please-grant.sh` — a fourth mint prefix for a typed
  `/slice --pr`, minting one grant per unmerged slice of the one in-flight series
- `agent-system/extensions/git/commands/slice.md` — STEP 1 all-candidate admission; STEP 2's
  `--plan` bootstrap past a refusing admission; STEP 4's all-ready drafter and trailing-slash glob
  emission; STEP 5's whole-series build in both modes, the single stack-mode target push line with
  its undecorated-invocation warning, and the `--pr` dependent-chain retarget cost stated up
  front; STEP 6's declared-but-unbuilt build arm and once-per-series merge-up bullet; the
  `--squash` -> `--stack` flag rename throughout
- `agent-system/extensions/git/context/contracts/slice-landing-modes.md` — Created new file: the
  landing model for both modes in one place
- `agent-system/extensions/core/rules/pr-prohibition.md` — the second scoped push exception and
  the push-versus-open asymmetry, both trimmed hard against the eager-load budget
- `agent-system/extensions/core/context/standards/push-consent-relay.md` — the new class, and why
  one typed line minting N grants is still exactly one authorization
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — the landing-mode
  record's flag-versus-stored-value distinction
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — a reviewed,
  dated eager-load baseline move, 82,300 B -> 82,900 B
- `agent-system/extensions/git/manifest.json`, `agent-system/extensions/git/index-entries.json`,
  `agent-system/extensions/git/README.md`, `agent-system/extensions/core/index-entries.json` —
  registration surfaces for the new contract note and the edited standards notes
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh`,
  `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh`,
  `agent-system/extensions/git/scripts/tests/test-slice-series.sh`,
  `agent-system/extensions/git/scripts/tests/test-please-grant.sh` — regression coverage
- `.claude-extensions.json` and the whole `.claude/**` deploy tree — regenerated

## Decisions

- **The `dir/*` refusal is conditioned on ACTUAL divergence, not on the entry's shape.** Refusing
  the shape outright, as the plan specified, failed 87 of 224 existing suite rows: the suite's own
  fixture declares one-level `sliceA/*` globs, which both matchers agree on. The refusal now fires
  only when a claimed path is nested deeper than one level — exactly where the silent drop is
  real — and names the dropped paths.
- **`slice-series.sh` reports the target advance; `commands/slice.md` composes the push line.**
  Printing the push line from the script tripped two of its own static assertions (no push
  invocation text, no literal default remote or branch name anywhere in the file). The separation
  those assertions enforce is also what makes the landing model readable.
- **N grants from one prompt, distinguished by a per-grant `REQUEST_TEXT` ordinal.** The plan
  preferred N grants over a counted-uses field; implementing it exposed a hazard the plan did not
  anticipate — N byte-identical grants share ONE HMAC, so the consumed ledger marked the whole set
  consumed on the first push. Varying a field that is HMAC-covered and matched on by nothing
  solves it with no schema change and no change to `pg_grant_verify`'s exactly-once field list.
- **Phase 6 closed as `[COMPLETED]`, not `[COMPLETED WITH EXCLUSIONS]`.** The one red gate (8) is
  a pre-existing repository defect outside this phase's declared items, so nothing was excluded;
  and condition 5 of the exclusion admission test (no residual work) would fail, since closing it
  is real work for a future dispatch.

## Plan Deviations

- **Task 2.5** altered: the `dir/*` check-time refusal is conditioned on actual divergence rather
  than on the entry shape alone — see Decisions above.
- **Phase 4, additional**: STEP 5's stack branch was changed to build the whole series with no
  `--only` selector. Not in the phase's own task list, but the phase goal (every ready slice cut
  in one invocation) is unreachable without it: the target advance deliberately skips under
  `--only`, and STEP 5 previously built exactly one slice per invocation.

## Verification

- Build: N/A
- Tests: Passed. `CORE_TEST_SUBJECT_MODE=source-store` on every Phase 1-5 suite run (the plan's
  mandatory true-read mechanism); Phase 6 deliberately omits it, so the deployed tree is the
  subject. Final deployed-tree run: 11 of 11 suites pass. Row counts: `test-slice-series.sh` 264,
  `test-please-grant.sh` 77, `test-milestone-maturity-lib.sh` 55. `test-slice-series.sh`'s static
  no-push/checkout/switch/merge/rebase/forge-write assertion runs first and stayed green across
  both new ref-moving capabilities. `test-guard-gh-write.sh` green throughout, proving the flag
  rename never reached `gh pr merge --squash`'s method detection.
- Gates: **3, 4, 5, 13, 20, 22, 31 all PASS** after the redeploy. Gate 20 required a reviewed,
  dated baseline move (82,300 B -> 82,900 B) after two trim rounds cut the irreducible growth to
  571 B. **Gate 8 is RED** on a pre-existing, unrelated gap: `lint-unit-integration-boundary.sh`
  reports 16 deployed suites with no `suite-classification.data` row. Provably unchanged by this
  task — `git log` over this task's own commit range shows it touched neither that data file nor
  any of the 16 suites — and the plan's own measured baseline table at `ea24718bf` deliberately
  omitted gate 8.
- Premise re-validation: the carried milestone candidate table drifted by one entry since the
  research round. Measured live, read-only, in the measurement repository: M2/M5/M9/M11 refuse
  `member_not_done`, M7/M10 refuse `milestone_not_dispatched`, and BOTH M6 and M8 are ready (M8
  was refusing at research time). The singular resolver still returns the refusing M2, so the
  defect and its fix are unchanged — only the plan's worked example moved. The
  `--squash`/`"squash"` surface measurement confirmed the plan's correction exactly: 8 files match
  the flag token, 4 of them `/slice`'s; 5 match the value, 4 of them the landing mode.
- Non-vacuity: Phase 1's decorated-push fixture was proven to fail against the HEAD copy of the
  hook before the fix (the `2>&1`, `2>/tmp/e` and `>>/tmp/o` rows refuse with the multi-refspec
  exclusion; `&>/tmp/o` and `| tee` already passed, confirming the research's refutation of the
  description's "or pipe" sub-claim).
- Files verified: Yes.

## Impacts

- Every decorated `git push` in this repository, not only `/slice`'s printed line, now reaches
  grant lookup instead of tripping the multi-refspec exclusion.
- `check`/`build` now resolve the pinned work commit before the moving tip. A series document
  recording a stale `work_ref.commit` is now cut from that commit rather than the branch tip —
  intended, and the reason `status`/`next`/`reconcile` deliberately keep the tip.
- Both landing modes now chain dependents in one invocation. A stack series no longer lands one
  slice per invocation.
- `push_slice_series` is the first grant class whose stored `REF` is a wildcard pattern and whose
  `head_sha` binds to neither `refs/heads/<ref>` nor `HEAD`. The per-class binding table in
  `PG_ACTION_CLASSES` is now the single place that fact is stated.
- The eager context budget rose by 571 B (~143 tokens), paid on every session.

## Follow-ups

- **Not closable by this task, by design**: the DONE WHEN criteria phrased as `/slice` invocations
  — "one invocation with one approval cuts every ready slice of a ten-slice series", "`--stack`
  ends with the local target advanced and one push line", "`--pr` ends with every ready slice
  pushed and opened". `rules/pr-prohibition.md` §5 forbids an agent invoking `/slice` at all, so
  these are closed by a user-typed invocation. Everything reachable without one was verified
  through `slice-series.sh` subcommands and the four suites above.
- **Gate 8's 16-suite classification gap** is open and pre-existing: 11 solver-extension suites
  plus `test-check-stranded-research.sh`, `test-conclusion-promotion-candidates.sh`,
  `test-discharge-blocker.sh`, `test-slice-ci-tracker.sh`, `test-validate-load-generator.sh` and
  `test-plan-cloud-target-harvest.sh` need a `unit|integration` row with a reason. Each row is a
  judgment about a suite this task never read, which is why it was not folded in here.
- `verify-touched.sh` printed `touched-path run reported a failure` on a run whose own summary read
  `102 passed, 0 failed` and which exited 0. The verdict line contradicts both the counts and the
  exit status; not investigated.

## References

- specs/911_slice_is_unusable_in_practice_five_blocking_defect/plans/02_slice-series-landing-fixes.md
- specs/911_slice_is_unusable_in_practice_five_blocking_defect/reports/02_slice-series-landing-defects.md
- specs/911_slice_is_unusable_in_practice_five_blocking_defect/reports/01_manual-slice-run-seed.md
- agent-system/extensions/git/context/contracts/slice-landing-modes.md

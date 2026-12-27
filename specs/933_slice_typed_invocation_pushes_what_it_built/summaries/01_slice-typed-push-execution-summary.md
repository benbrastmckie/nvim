# Implementation Summary: Task #933

- **Task**: 933 - Let a typed /slice push what it just built
- **Status**: [COMPLETED]
- **Started**: 2026-12-27T08:48:47Z
- **Completed**: 2026-12-27T11:30:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: 916 (serialization only), 926, 932 (complete)
- **Artifacts**: plans/01_slice-typed-push-execution.md, summaries/01_slice-typed-push-execution-summary.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added a fourth push-grant class (`push_slice_stack`) so a typed `/slice --stack` authorizes the
one non-force push of the landing line it just fast-forwarded, made `/slice` execute and report
the pushes of both landing modes (`--pr` per-slice, `--stack` the target) inside the same
invocation, and brought the rule, consent, landing-modes, and README text into line before a
redeploy. A typed `/slice --stack` or `/slice --pr` now ends with the push(es) performed and no
further typed line; an agent-issued or untyped invocation mints nothing and its push is refused;
a force push and a push of any other branch are refused under the new grant.

## What Changed

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` — registered `push_slice_stack` in
  `PG_ACTION_CLASSES`; added the `pg_stack_target_matches` remedy-text helper; added the class's
  `HEAD_SHA` binding (live `refs/heads/<ref>` tip, same resolution as `push_branch`) to
  `pg_grant_find_match`; documented the per-class binding table and singleton-bucket membership.
- `agent-system/extensions/git/hooks/please-grant.sh` — added the `--stack` mint arm (own-word
  match, resolving the one in-flight stack-mode series and reading `REMOTE`/`REF` from its
  `.target`), its `HEAD_SHA` branch, and a `landing_mode` filter on the existing `--pr` arm
  (restricted to `pr`) so one branch running both modes is unambiguous to each.
- `agent-system/extensions/core/hooks/guard-git-push.sh` — added the `push_slice_stack` consume
  fallback (tried after `push_branch` and `push_slice_series`) and the remedy-text branch
  (`pg_stack_target_matches` names `/slice --stack` for a stack-landing target).
- `agent-system/extensions/git/commands/slice.md` — STEP 5 no longer prints a push-grammar line
  for either mode (the mint hook fires before the build, so the first invocation cannot push);
  STEP 6 performs the pushes itself: item 6 runs `git-push-granted.sh` for the stack landing
  (success / guard refusal / non-fast-forward with the `merge-up` remedy), item 7 gained a push
  preamble that pushes every never-pushed eligible `--pr` slice one at a time under the grant.
  Also corrected the header, Usage section, and two further prose sections that asserted the old
  "pushes nothing itself" behavior.
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh`,
  `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` — new coverage for mint
  field correctness, no/ambiguous series, the dual-landing-mode fixture, an agent-relayed prompt,
  singleton-bucket participation (mint side), and one-push-then-blocked, force/force-with-lease
  refusal, other-branch refusal, and remedy text (consume side).
- `agent-system/extensions/core/rules/pr-prohibition.md`,
  `agent-system/extensions/core/context/standards/push-consent-relay.md`,
  `agent-system/extensions/git/commands/please.md`,
  `agent-system/extensions/git/context/contracts/slice-landing-modes.md`,
  `agent-system/extensions/git/README.md`,
  `agent-system/extensions/git/context/contracts/slice-greenness-check.md` — the new exception
  stated, the stale "operator pushes it / command pushes nothing" claims corrected in both
  modes' sections (not only `--stack`'s), and the one `/please push` reference that asserted the
  old stack-landing path reworded.
- `agent-system/extensions/git/index-entries.json` — `slice-landing-modes.md`'s registration
  summary now names `push_slice_stack`, for parity with `push_slice_series`.
  `push-consent-relay.md`'s summary in core's `index-entries.json` was read and left unchanged
  (stated conclusion: already written at the generic, class-agnostic level its own thesis
  requires).
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — a reviewed,
  dated `eager_load.baseline_bytes` move (82900 -> 83400) after the rule-file growth tripped
  Gate 20; see Plan Deviations.
- `.claude-extensions.json`, deployed `.claude/**` tree — regenerated via `deploy-headless.sh`.

## Decisions

- **`git-push-granted.sh`, never a bare `git push`**, for every automatic push this command now
  performs — mirrors `/please`'s own sanctioned-wrapper precedent.
- **The two-invocation shape is structural, not a design choice.** `please-grant.sh` is a
  `UserPromptSubmit` hook: it finishes before the agent's turn, so a build invocation can never
  mint-and-push for the commit it is only now producing. STEP 5 names the exact next typed line;
  STEP 6 of that next invocation mints and pushes in the same turn.
- **Item 3/4's informational "push line" text was preserved**, with the actual push execution
  unified into item 7's own preamble (`--pr`) and item 6 (`--stack`) — avoids duplicating push
  logic across three list items.
- **The force-with-lease path for a rebuilt, already-pushed `--pr` slice stays a manual, typed
  `/please push ... --force-with-lease` line**, unchanged (Non-Goal / WHAT item 3): a force form
  is never grant-authorizable.

## Plan Deviations

- **test-slice-series.sh** (not in the plan's declared Files to modify for Phase 2): two
  pre-existing static checks grepped for the OLD STEP 5 `--stack` push-line text and the
  undecorated-invocation warning Phase 2 deliberately removed. Updated both to assert the new
  design's equivalent protective properties; `file_scope` widened via
  `update-task-status.sh preflight ... --file-scope-add`.
- **`agent-system/extensions/core/context/config/orchestrator-context-budget.json`** (not
  declared): the new `push_slice_stack` rule content (a genuinely new, non-duplicative grant
  class, documented in parallel to the already-counted `push_slice_series` exception) tripped
  Gate 20's eager-load regression check after two compaction passes reduced the addition from
  929 B to 409 B. Performed a reviewed, dated baseline move (83303 B rounded up to 83400 B)
  following this file's own established convention; `file_scope` widened the same way.
- Beyond the plan's own scope: corrected the `--pr` mode's table rows and the "What Neither Mode
  Does" section in `slice-landing-modes.md`, and three further prose sections in
  `commands/slice.md` (the Usage paragraph, "The visible stack" section, and "Agent
  Restrictions"/"Related Commands") that asserted the same now-false "pushes nothing itself"
  claim for `--pr` as well as `--stack` — the plan's Files-to-modify scoped only the `--stack`
  table and STEP 5/6, but leaving the parallel `--pr` claims stale and contradictory would be a
  correctness defect in the deliverable.

## Verification

- Build: N/A (prose/shell, no compiled artifact)
- Tests: `CORE_TEST_SUBJECT_MODE=source-store` direct invocation — `test-please-grant.sh` 91/91,
  `test-guard-git-push.sh` 83/83, `test-slice-series.sh` 245/245, `test-batch-admission-lib.sh`
  152/152, `test-orchestrate-build-dispatch.sh` 382/382, `test-slice-greenness.sh` 47/47, all 0
  failed. `verify-touched.sh`'s own narrowed `run-all.sh` pass over Phase 1/2's selector suites
  showed `test-deploy-propagation.sh` red with the same 6-failure signature recorded at the
  starting commit (held baseline-relative, pre-existing, out of scope) and, for the test FILES
  this phase itself edited, a deploy-staleness false-negative (the deployed copy of the edited
  test file, not my source-store edit, was what `run-all.sh`'s discovery ran) — resolved by the
  direct source-store invocations above and by Phase 3's redeploy.
- Final redeploy: `deploy-headless.sh` -> `RESULT=landed_verify_clean`, `verify-deploy.sh` 43/43
  checks passed (including Gate 20, after the baseline move).
- `grep -rn 'please push <remote> <target-branch>' agent-system/extensions/` returns no hit.
- Files verified: Yes.

## Impacts

- A typed `/slice --stack`/`/slice --pr` now lands its own push(es); the operator no longer
  copies a printed `git push`/`/please push` line by hand for either mode's ordinary path.
- The force-with-lease path for a rebuilt, already-pushed `--pr` slice is unchanged and still
  requires the operator's own typed `/please push ... --force-with-lease` line.
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json`'s
  `eager_load.baseline_bytes` moved from 82900 to 83400 — a durable, reviewed record for the
  next eager-load-growing change to read.

## Follow-ups

- None.

## References

- specs/933_slice_typed_invocation_pushes_what_it_built/reports/01_slice-stack-push-grant.md
- specs/933_slice_typed_invocation_pushes_what_it_built/plans/01_slice-typed-push-execution.md
- specs/933_slice_typed_invocation_pushes_what_it_built/progress/phase-{1,2,3}-progress.json

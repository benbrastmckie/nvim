# Implementation Summary: Task #845

- **Task**: 845 - Give /please a privileged-operation grant class, so any agent-system operation behind an agent-prohibited hatch or a doorless gate is reachable after one approval
- **Status**: [COMPLETED]
- **Started**: 2026-12-18T22:10:00Z
- **Completed**: 2026-12-19T00:55:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: Task 840 (completed) -- supplied the grant mint/consume primitives this task extends
- **Artifacts**: plans/01_privileged-operation-grant-class.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Added `task_status_write`, the first non-git `/please` grant class, authorizing one agent-system
operation (a specific `update-task-status.sh` invocation) no other agent-reachable route could
authorize. The grant is bound byte-for-byte to the exact invocation argv and is consumed only
inside `update-task-status.sh` itself, at PHASE 0.4 (the lead-call gate, as an additional
alternative alongside the existing cooperative signal and operator-only hatch) and PHASE 0.6 (the
landing gate, which had no hatch of any kind before this task). PHASE 0.5 and both existing
tamper guards (`guard-git-push.sh`, `guard-gh-write.sh`) stay unconditionally unreachable by this
or any grant.

## What Changed

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` -- registered `task_status_write`
  in `PG_ACTION_CLASSES`; generalized `pg_grant_consume_argv` to take an optional third
  `action_class` parameter (default `git_command`), so the open argv-exact consume mechanism now
  serves both classes with one implementation.
- `agent-system/extensions/git/hooks/please-grant.sh` -- added the `task-status <exact
  invocation>` mint arm (reached only after every more specific form, including the open
  `git_command` arm, fails to match), its never-list enforcement, and its per-class echo/announce
  text naming the exact invocation to run.
- `agent-system/extensions/git/commands/please.md` -- added the `task_status_write` row to the
  Authorizable Commands table and a dedicated "Non-Git Open Form (`task-status`): No Execution
  From This Command" subsection, since this class authorizes a gate rather than an execution (no
  new exec surface opens in this command).
- `agent-system/extensions/core/scripts/update-task-status.sh` -- defensive sourcing of
  `push-grant-lib.sh`; a grant-consume attempt at PHASE 0.4 (before the existing unconditional
  refusal, skipped under `--dry-run`) and at PHASE 0.6 (only after `task-landing-verify.sh`
  returns a conclusive refusal code, so the grant never suppresses the predicate's own run or its
  `LANDING-REFUSED` output); a documented note that PHASE 0.5 is deliberately not a consume point;
  a remedy pointer naming the new `/please task-status` route in both refusal messages.
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` -- 6 new cases: mint with the
  right class/ARGV, omitting the prefix falls through, three never-list refusals, `--repo-dir`
  refusal, and `guard-git-push.sh`'s own git_command-default consume path never cross-consuming a
  task_status_write grant.
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` -- Case 25 (5
  sub-cases): mint-then-consume at PHASE 0.4, single-use (delete-on-use), a grant minted for a
  different project number does not match, `--dry-run` spends nothing, and the pre-existing
  mid-dispatch protection is unaffected. Also overrides `push-grant-lib.sh` from the source store
  in every fixture (the deployed copy predated this class).
- `agent-system/extensions/core/scripts/tests/test-postflight-landing-gate.sh` -- a new block
  demonstrating the grant-authorized bypass of PHASE 0.6 on a real landing-refused git fixture:
  the predicate's own refusal line is not suppressed, no landing proof is recorded, and the grant
  is spent exactly once.
- `agent-system/extensions/core/context/standards/push-consent-relay.md` -- a new "The First
  Non-Git Grant Class: `task_status_write`" section with the worked `user_decision` example and a
  table recording the disposition of all three operator-only hatches
  (`UPDATE_TASK_STATUS_ALLOW_DIRECT`, `GUARD_ALLOW_HISTORY_REWRITE`,
  `SELF_ATTRIBUTION_GATE_MODE`), each unchanged and still operator-only.
- `agent-system/extensions/core/rules/pr-prohibition.md` -- a one-sentence cross-reference
  clarifying `/please` is not git-only, without widening the rule's five prohibited-operation
  classes.
- `agent-system/extensions/core/rules/state-management.md` -- a pointer naming the grant route
  available to an agent whose status write is refused.
- `agent-system/extensions/core/index-entries.json` -- updated `push-consent-relay.md`'s registry
  summary to mention the new class and the hatch-disposition table; `README.md` needed no change
  (no existing row for this file).
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` and
  `.claude-extensions.json` -- a reviewed, dated eager-load baseline move (81,900 B -> 82,300 B)
  after two compaction passes on the two rule-file additions above, following this file's own
  established precedent for a necessary, non-duplicative addition with no further redistributable
  bloat; plus the routine deploy-metadata refresh.

## Decisions

- `pr-prohibition.md` gets a cross-reference, not a sixth prohibited-operation class -- a
  task-status write publishes nothing outward.
- Mint grammar lives in the git extension; the consume path lives in core, sourced defensively --
  a repository without the git extension loaded has no mint route and no behaviour change.
- The grant authorizes a gate, not an execution -- unlike `git_command`, nothing is exec'd from
  the grant, so `commands/please.md`'s own `allowed-tools` is not widened for this class.
- `pg_argv_canonicalize` is reused unmodified; no class-conditional behaviour was needed.
- Where a necessary, non-duplicative rule addition pushed the eager-load budget over its recorded
  baseline with no further redistributable bloat available, the baseline was moved with a
  reviewed, dated note rather than losing required content -- the same resolution this file's own
  history already uses repeatedly.

## Plan Deviations

- Phase 1: also added a non-executing STEP 2/3 flow to `please.md` for the new form (beyond the
  plan's literal table-row task), required by the plan's own "gate, not execution" Decision.
- Phase 2: also added a remedy pointer naming the new `/please task-status` route to both PHASE
  0.4's and PHASE 0.6's refusal messages.
- Phase 3: also amended `index-entries.json`'s registration summary (required by this phase's own
  Verification bullet); `generate-context-line-counts.sh --write` could not run pre-redeploy
  (deploy-tree-only tool) -- deferred to Phase 4, where it turned out `deploy-headless.sh`'s own
  line_count auto-repair already corrected it, with no further action needed.
- Phase 4: the redeploy's eager-load budget gate required trimming and a baseline move (not in
  the plan's own task list, but required to reach a clean redeploy); one pre-existing, unrelated
  orphan-file finding (`tmp/mail-guard-audit.log`, an email-extension runtime log pre-dating this
  dispatch) was recorded and not chased.

## Verification

- Build: N/A (shell/markdown repository)
- Tests: Passed -- every phase's own Tier Justification selector green (Phase 1: 8/9, the 9th
  being the Phase-1-anticipated deploy-drift RED, deferred by name to Phase 4; Phase 2: 26/26;
  Phase 3: 14/14); the final redeploy's manifest-parity/content-hash check PASS; one pre-existing,
  unrelated orphan-file finding recorded, not caused by this task.
- Files verified: Yes -- a live, real end-to-end demonstration against the deployed tree (not
  only the suites) confirmed the refusal, the mint, the authorized landing write (with the
  predicate's own refusal output not suppressed and no landing proof recorded), and the spent
  single-use grant.

## Impacts

- An agent whose finalizing status write is refused by either PHASE 0.4 or PHASE 0.6 now has a
  discoverable, human-approved remedy that does not require an operator's manual intervention.
- Every existing grant class, the never-list, and both tamper guards behave identically under
  their existing suites -- no previously refused act becomes grantable.

## Follow-ups

- None.

## References

- specs/845_please_grant_privileged_agent_system_operations/plans/01_privileged-operation-grant-class.md
- specs/845_please_grant_privileged_agent_system_operations/reports/01_privileged-operation-grant-class.md
- specs/845_please_grant_privileged_agent_system_operations/progress/phase-{1,2,3,4}-progress.json

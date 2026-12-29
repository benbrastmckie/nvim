# Implementation Summary: Task #916

- **Task**: 916 - Make the completion consent path clearable in-session
- **Status**: [COMPLETED]
- **Started**: 2026-12-25T23:52:24Z
- **Completed**: 2026-12-26T00:51:57Z
- **Effort**: ~1 hour (plan estimate: 7 hours)
- **Dependencies**: 798, 896, 930
- **Artifacts**: plans/01_clearable-completion-consent-path.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Fixed two compounding defects that made a `task_status_write` grant unusable without a terminal
and formed a loop with no exit, plus documented a related hold-lift asymmetry. One grant now
clears both `update-task-status.sh` gates (PHASE 0.4 and PHASE 0.6) in a single invocation via a
new consume-once/check-many primitive, and `/please task-status` now runs the authorized
invocation itself after one confirmation, like every other `/please` class. The approval itself
was never weakened: PHASE 0.4 still refuses exactly what it refused before, and
`UPDATE_TASK_STATUS_ALLOW_DIRECT` stays operator-only throughout.

## What Changed

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` — added
  `pg_grant_consume_argv_once`, a process-scoped memoizing wrapper over `pg_grant_consume_argv`,
  plus the `PG_ARGV_CONSUME_MEMO` store and `PG_CONSUME_ONCE_REUSED` discriminator.
  `pg_grant_consume_argv` itself and its three existing call sites are untouched (pure
  additions, verified via `git diff`).
- `agent-system/extensions/core/scripts/tests/test-push-grant-consume-once.sh` — new suite, 12
  assertions across 6 cases (fresh consume, memo hit, different-argv rejection, different-class
  rejection, uncached miss, environment-laundering immunity).
- `agent-system/extensions/core/scripts/update-task-status.sh` — PHASE 0.4 and PHASE 0.6 both
  switched to `pg_grant_consume_argv_once`; both gates' `[grant-consumed]` NOTE text now reports
  accurately whether this invocation's consumption was fresh or a memoized hit, naming the gate
  that actually spent the grant; PHASE 0.4's refusal message rewritten to lead with the two
  remedies that actually work (lead-side issuers, then `reconcile-task-status.sh` with its
  summary precondition stated) ahead of `/please task-status` (now a working route) and the
  operator-only hatch (kept last).
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` — Case 25 extended
  with the one-grant-two-gates integration case (25f) and refusal-message content assertions
  (25g); 212 total assertions pass.
- `agent-system/extensions/core/scripts/tests/test-postflight-landing-gate.sh` — new case
  demonstrating a grant spent fresh at PHASE 0.4, unsignalled, still authorizing PHASE 0.6 via a
  memoized pass, with `task-landing-verify.sh`'s own refusal code and output preserved
  unsuppressed, and exactly one `push_grant_consumed` audit record for the whole invocation.
- `agent-system/extensions/git/commands/please.md` — `allowed-tools` widened by one named script
  path (`Bash(.claude/scripts/update-task-status.sh:*)`); the `task-status` section rewritten
  from "No Execution From This Command" into an execution flow (retitled "Executes After One
  Confirmation") with its own STEP 2-4, correctness condition, and failure handling; the grant
  table's `task-status` row updated.
- `agent-system/extensions/git/hooks/please-grant.sh` — `task_status_write`'s mint-echo arm
  rewritten to describe `/please` running the invocation after one confirmation, with one grant
  covering the whole gate sequence.
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` — mint-echo content
  assertion added (run against the source-store copy directly, since `$PHOOK` resolves
  deploy-tree-first and would otherwise prove nothing pre-redeploy); 83 total assertions pass.
- `agent-system/extensions/core/context/standards/push-consent-relay.md` — the
  `task_status_write` section rewritten for the one-grant-two-gates reality and the in-session
  `/please` execution; the worked `user_decision` example's option text updated; the
  "Disposition of Every Operator-Only Hatch" table given a stated reviewed-unchanged conclusion.
- `agent-system/extensions/core/docs/architecture/task-status-model.md` — new "Lifting a Held
  Task: the Finalizing-Write Counterpart" subsection stating the hold-lift asymmetry (ADMITTING
  a held task costs one interactive acceptance; LIFTING one whose work has landed used to hit
  the same dead-end gate the two defects above already fixed) and its resolution, without
  weakening the gate or adding a hold-specific exemption.
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` for
  `push-consent-relay.md`.
- `agent-system/extensions/core/manifest.json` — registered
  `scripts/tests/test-push-grant-consume-once.sh` in `provides.scripts` (a gap caught by
  `test-manifest-scripts-sync.sh` during Phase 4 verification; fixed via the sanctioned
  `sync-manifest-scripts.sh --write --only <path>`).
- `specs/916_make_the_completion_consent_path_clearable_in_session/records/gate-timings.md` —
  new before-and-after timing record for PHASE 0.4, PHASE 0.6, and `please-grant.sh`'s mint, plus
  the verdict-unchanged table for all refusal cases.
- Redeployed via `deploy-headless.sh` (two runs: the first surfaced 2 real shellcheck findings in
  Phase 1's own additions, fixed and committed before the final, clean redeploy).

## Decisions

- **Consume-once, check-many** was chosen over the two alternatives the task description named
  (deferring PHASE 0.4's consumption to PHASE 0.6; refusal-message wording alone) because
  deferral would leave the grant live and reusable on the ordinary success path (weakening
  single-use), and wording alone cannot make one grant clear two gates. Full rationale already
  recorded in the plan's own `## Decisions` section.
- `status-markers.md`'s and `merge-sources/claudemd.md`'s own "One-Acceptance Admission" /
  `[HOLD]` passages were reviewed against the new `task-status-model.md` content and left
  unedited: both already point to `task-status-model.md` for "the full mechanism" and neither
  overclaims about LIFTING specifically.
- `push-consent-relay.md`'s `index-entries.json` `summary` field and
  `agent-system/extensions/core/README.md` were reviewed and found to need no edit (the summary
  field makes no execution/non-execution claim; no README row exists for this path).

## Plan Deviations

- **Task 5.3** (Phase 5's `verify-touched.sh` scoped check): did not exit clean — 3 failing
  suites, all traced to a pre-existing, foreign gap in already-completed task 888 (the
  translation extension declares `routing_agents` entries for two agent files that were never
  created). Recorded as a Reasoned Exclusion rather than fixed (out of scope, belongs to a
  different task) or silently ignored. See the plan's Phase 5 `#### Reasoned Exclusions` record
  for full evidence.

## Verification

- Build: N/A (meta task)
- Tests: Phase 1's 8-suite selector, Phase 2's 27-suite selector, Phase 3's 8-suite selector, and
  Phase 4's 15-suite selector each passed clean (run from the source store). Post-redeploy,
  Phase 5's `verify-touched.sh` scoped check over this task's whole touched-path set passed for
  every suite this task's own edits touch; the 3 failures outside that set are the Reasoned
  Exclusion above.
- Files verified: Yes — every deployed file confirmed to carry this task's edits via direct
  `grep` against the deployed `.claude/` tree.
- Shellcheck: 0 findings (2 real findings in Phase 1's own additions were found and fixed during
  Phase 5's redeploy verification).

## Impacts

- A dispatched agent (or a human operator) refused by PHASE 0.4 or PHASE 0.6 now has a real
  in-session remedy: `/please task-status <invocation>` completes the status write after one
  confirmation, with no terminal command of the user's own.
- An operator lifting a held, fully-landed implement-phase task now has the same order of cost
  (one confirmation) that ADMITTING a held task already had, rather than hitting the dead-end
  gate described by Defect 3.
- Every existing refusal path still refuses identically (verified via before/after timing and
  verdict comparison in `records/gate-timings.md`); no gate's strictness changed.

## Follow-ups

- None for this task. Task 888 (translation extension)'s own missing
  `port-research-agent.md`/`port-implementation-agent.md` agent files are a pre-existing gap in
  a different, already-completed task — out of scope here, reported via `issue-record.sh`.

## References

- `specs/916_make_the_completion_consent_path_clearable_in_session/plans/01_clearable-completion-consent-path.md`
- `specs/916_make_the_completion_consent_path_clearable_in_session/records/gate-timings.md`

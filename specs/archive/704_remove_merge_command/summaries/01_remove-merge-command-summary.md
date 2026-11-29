# Implementation Summary: Task #704

- **Task**: 704 - remove_merge_command
- **Status**: [COMPLETED]
- **Started**: 2026-11-26T20:14:00Z
- **Completed**: 2026-11-26T23:20:00Z
- **Effort**: ~3 hours (plan estimate 5.75 hours)
- **Dependencies**: slice_command_build, bind_push_grant_to_pushed_ref, narrow_handoff_to_print_slice, delete_review_stack_inference_route (all confirmed done)
- **Artifacts**: plans/01_remove-merge-command.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`/merge` is removed from the source store and the deployed tree: its command file and manifest
row are deleted, its push-grant mint branch is taken out of `hooks/please-grant.sh` (narrowing
the recognized prompt-prefix set from four to three), and every surviving reference that named
it as a command is rewritten to name `/slice` -- except two deliberate non-renames (a removal in
the push-grant prefix lists, and a defect fix in CSLib's `skill-pr-implementation/SKILL.md`
pointing at `/pr {task_number}` instead). This implements one row of
`specs/decisions/slice-command-one-path-to-review.md`.

## What Changed

- `agent-system/extensions/core/commands/merge.md` -- deleted (485 lines).
- `agent-system/extensions/core/commands/slice.md` -- inlined the forge-detection method at its
  two `/merge`-cross-reference sites; deleted the Related-Commands `/merge` bullet.
- `agent-system/extensions/core/manifest.json` -- removed the `"merge.md"` entry from `provides.commands`.
- `agent-system/extensions/core/README.md` -- deleted the `/merge` command-table row.
- `agent-system/extensions/core/hooks/please-grant.sh` -- deleted the `/merge` case branch and
  its mint-source assignment; dropped the `merge` disjunct from the shared `/pr`/`/merge` mint
  arm (leaving it `/pr`-only); fixed the header and section-comment prefix counts from four to
  three.
- `agent-system/extensions/core/scripts/tests/test-please-grant.sh` -- replaced the positive
  `/merge` mint assertions with a negative case (`typed /merge mints no grant`).
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` -- genericized the
  HEAD-resolution regression guard's framing (no longer `/merge`-named); repointed its fixture's
  mint source from `merge` to `pr`.
- `agent-system/extensions/core/scripts/git-push-granted.sh` -- removed `/merge` from the
  `--revoke` usage comment.
- `agent-system/extensions/core/scripts/validate-context-budgets.sh` -- swapped `/merge` for
  `/slice` in `dlc_direct_commands`.
- `agent-system/extensions/core/context/standards/git-safety.md` -- removed `/merge` from both
  mint-prefix enumerations (line-count-neutral).
- `agent-system/extensions/core/rules/pr-prohibition.md` -- renamed `/merge` to `/slice` at all
  five sites; substance unchanged.
- `agent-system/extensions/core/rules/state-management.md` -- renamed the one transition-diagram
  mention.
- `agent-system/extensions/core/context/standards/status-markers.md` -- renamed three `[PR READY]`-tied mentions.
- `agent-system/extensions/core/context/reference/state-management-schema.md` -- renamed two
  strings in the illustrative JSON example.
- `agent-system/extensions/core/merge-sources/claudemd.md` -- renamed the command-table row and
  replaced its description cell with the live `/slice` wording (documented deviation: keeps the
  generated CLAUDE.md from shipping a false one-liner).
- `agent-system/extensions/core/docs/architecture/system-overview.md` -- same table-row treatment.
- `agent-system/extensions/core/docs/guides/user-guide.md` -- deleted the dedicated
  `### /merge Command` section and its TOC anchor; renamed the command-reference table row and
  five `[PR READY]` prose mentions.
- `agent-system/extensions/approvals/README.md` -- renamed the illustrative mint-prefix list.
- `agent-system/extensions/cslib/context/project/cslib/pr-command-workflow.md` -- renamed
  "general `/merge` flow" to "general `/slice` flow".
- `agent-system/extensions/cslib/skills/skill-pr-implementation/SKILL.md` -- defect fix: replaced
  `/merge` with `/pr {task_number}` (the correct submission entry point for `task_type: "pr"`).
- `.claude/commands/merge.md` -- removed as a stale deployed orphan during Phase 6's redeploy
  verification (disposable deploy artifact, not tracked by git).

## Decisions

- Kept the push-grant prefix files (`please-grant.sh`, `git-safety.md`, `git-push-granted.sh`) as
  a removal class, not a rename class: `/slice` is not a mint prefix and was never substituted in.
- `validate-context-budgets.sh`'s `dlc_direct_commands` is the one list where substitution to
  `/slice` is correct, since it enumerates commands no agent/skill/lifecycle script invokes.
- `merge-sources/claudemd.md` and `system-overview.md`'s description-cell swap (keeping the
  `/slice` wording already live elsewhere rather than `/merge`'s stale description) is a
  documented, deliberate deviation from "change nothing else" -- the alternative would ship a
  false one-liner under the renamed command's name.
- `user-guide.md`'s dedicated `/merge Command` section was deleted outright rather than rewritten
  into a `/slice` section; building a real `/slice Command` section is explicitly deferred to
  `stack_pr_redeploy_and_second_repo_demo`.

## Plan Deviations

- None in substance across any of the six phases. All documented deviations (the two
  description-cell swaps, the CSLib defect fix) were anticipated and specified by the plan itself,
  not improvised during implementation.

## Verification

- Build: N/A (no compiled artifact).
- Tests: `run-all.sh --only test-please-grant.sh,test-guard-git-push.sh` -- 2 passed, 0 failed,
  including the new negative case. `verify-touched.sh` over all 17 touched (still-existing)
  files -- SELECT 69/70 passed (1 pre-existing EXPECTED known-failures.txt row, 0 NEW), OWED
  fallback 98/98 passed.
- Files verified: Yes -- both the anchored and unanchored `/merge` searches over the whole
  source store return no file naming `/merge` as a command; `generate-context-line-counts.sh
  --check` reports 608/608 exact; `deploy-headless.sh` reports a clean verify (41 checks, 0
  failures) with `.claude/commands/merge.md` absent; `rules/pr-prohibition.md`'s full-task diff
  is name-substitution only.

## Impacts

- `/merge` no longer exists as a command, in either the source store or the deployed tree.
- `/please`, `/tag`, and `/pr` continue to mint push grants exactly as before; a typed `/merge`
  now mints nothing.
- `/slice` is the single documented path to opening a pull/merge request outside the CSLib
  `/pr {task_number}` submission flow, per `specs/decisions/slice-command-one-path-to-review.md`.
- The complete gate battery (beyond this task's own scoped `verify-touched.sh` runs) is deferred
  to the once-per-invocation orchestration batch-gate close, per this dispatch's own Batch Gate
  Deferral directive; it is not independently re-run by this task.

## Follow-ups

- `/slice` documentation parity (a real `### /slice Command` section in `user-guide.md`) and the
  operator runbook in `README.md`, `merge-sources/claudemd.md`, and
  `docs/guides/user-guide.md` are explicitly deferred to `stack_pr_redeploy_and_second_repo_demo`,
  which re-reads all three.

## References

- `specs/704_remove_merge_command/plans/01_remove-merge-command.md`
- `specs/704_remove_merge_command/reports/01_remove-merge-command.md`
- `specs/decisions/slice-command-one-path-to-review.md`

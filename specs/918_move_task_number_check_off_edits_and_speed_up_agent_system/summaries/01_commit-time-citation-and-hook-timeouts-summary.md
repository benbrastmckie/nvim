# Implementation Summary: Task #918

- **Task**: 918 - Move task-number check off edits and speed up agent system
- **Status**: [COMPLETED]
- **Started**: 2026-12-24T00:00:00Z
- **Completed**: 2026-12-25T17:14:14Z (re-dispatched at seq 7 for the landing-verify
  reconciliation fix recorded under `## Follow-ups`)
- **Effort**: ~6 hours + ~1 hour (reconciliation)
- **Dependencies**: 877
- **Artifacts**: plans/01_commit-time-citation-and-hook-timeouts.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Moved task-number-citation and record-versioning enforcement from a per-edit, O(file-size)
write-time hook to a commit-time, added-lines-only scan whose cost is proportional to the diff,
not the file. Both `validate-no-task-references.sh` and `validate-no-record-versioning.sh` were
unregistered entirely (the measurement gate found the Write path, not just the Edit path, is
also not negligible at multi-megabyte scale) and replaced by `scripts/check-staged-citations.sh`,
invoked from `git-commit-scoped.sh`'s new V15 gate and from a new bypass-coverage
`hooks/guard-commit-citations.sh` for commits that do not go through that script. Every
registration in both settings surfaces now carries an explicit `timeout` plus an inner wrapper
that reports a fired timeout instead of silently failing open.

## What Changed

- `agent-system/extensions/core/scripts/check-staged-citations.sh` — new: added-lines-only
  staged-diff (or, with `--worktree`, working-tree-vs-HEAD) scanner over both shared pattern
  libraries, with no exemption/pattern logic of its own.
- `agent-system/extensions/core/scripts/git-commit-scoped.sh` — new V15 gate (exit code 11),
  scoped to `filtered_pathspecs`, calling the scanner immediately before the commit.
- `agent-system/extensions/core/hooks/guard-commit-citations.sh` — new: `PreToolUse:Bash`
  bypass-coverage guard for a `git add` + bare `git commit -m` that never routes through
  `git-commit-scoped.sh`.
- `agent-system/extensions/core/hooks/validate-no-task-references.sh` — Edit-path reconstruction
  deleted (310 → 175 lines); unregistered from both settings surfaces.
- `agent-system/extensions/core/hooks/validate-no-record-versioning.sh` — unregistered; body
  unchanged (it was already payload-only).
- `agent-system/extensions/core/merge-sources/settings-hooks.json`,
  `agent-system/extensions/core/root-files/settings.json` — both citation-hook `Write|Edit`
  registrations removed; every remaining registration (27 command entries) wrapped with an inner
  `timeout`+report guard and an explicit native `timeout` field.
- `agent-system/extensions/core/manifest.json` — 4 new scripts/hooks declared in
  `provides.scripts`/`provides.hooks`.
- New test suites: `test-check-staged-citations.sh` (10 cases), `test-guard-commit-citations.sh`
  (7 cases).
- Updated test suites: `test-validate-no-task-references.sh`, `test-validate-no-record-versioning.sh`
  (no-reconstruction assertions replacing retired reconstruction-dependent cases),
  `test-lint-hook-registration-paths.sh` (3 fixture-exemplar updates + 1 new identity case),
  `test-deploy-propagation.sh` (new Assertion J: every registration has a timeout),
  `test-git-commit-scoped.sh`, `test-git-commit-phase.sh`, `test-orchestrate-cycle-plan.sh`,
  `test-orchestrate-conclusion-roadmap.sh`, `test-orchestrate-conclusion-aggregate.sh`,
  `test-orchestrate-cycle-postflight.sh` (all 6: added the new `check-staged-citations.sh` +
  2-library dependency to their scratch-repo scaffolding, a gap the new V15 gate exposed in
  every suite that builds a scratch repo around a real `git-commit-scoped.sh` copy).
- `agent-system/extensions/core/scripts/lint/lint-scoped-commit-boundary.sh` — 3 new
  `EXCLUDED_FILES` allowlist entries for the new hook/scanner's own prose and test fixtures.
- `specs/918_.../reports/01_task-ref-check-and-hook-timeouts.md` — added the ranked scout list
  the report's own DONE WHEN criterion required.
- `agent-system/extensions/core/scripts/check-staged-citations.sh`,
  `agent-system/extensions/core/scripts/tests/test-check-staged-citations.sh` — re-dispatched
  (seq 7) to reconcile a later, unattributed "orchestrate conclusion" commit that reworked this
  phase's own citation exempt-span mask to resolve against the WHOLE staged file instead of just
  the diff's added lines (closing the added-lines-only blind spot for that half). While
  confirming the rework was safe to accept, found and fixed a genuine bug it introduced: its new
  fast-path marker check, `printf ... | grep -q task-ref-ok`, SIGPIPE-kills `printf` under this
  script's own `set -o pipefail` when `grep` exits early on a match found partway through a
  multi-megabyte file, and pipefail then reports `printf`'s 141 instead of `grep`'s 0 — the check
  wrongly concluded no marker was present and skipped the whole-file mask build, silently
  false-flagging a legitimately exempted citation inside a real `task-ref-ok` span on any
  sufficiently large file. Fixed with a herestring (hands `grep` the content directly, with no
  second writer process to SIGPIPE). See `## Follow-ups` for why this was needed to land at all.

## Decisions

- **Both hooks were unregistered entirely, not narrowed to Write-only.** The plan's own
  measurement gate re-tested the Write path (not just Edit) on a 5.5 MB full-content payload and
  found it is ALSO not negligible for either hook (~1.1-1.3 s, several separate `jq` re-parses of
  the same large JSON payload) — the plan's Decision pre-authorized this exact branch
  ("drop the Write matcher too"), so no plan revision was needed.
- **Two pattern libraries, one process, no name collision.** `task-reference-patterns.sh` and
  `record-version-patterns.sh` each define a same-named `is_exempt_path`/`strip_exempt_regions`
  with different semantics. `check-staged-citations.sh` sources the task-reference library at
  top level and reaches every record-version call through a subshell wrapper, so neither
  library's functions ever clobber the other's.
- **The commit-time scanner is a standalone script**, invoked as a subprocess by both consumers
  (`git-commit-scoped.sh` and the bypass hook), per the plan's own Decision — never a sourced
  library, since the bypass hook must also fail open on its absence.

## Plan Deviations

- **Phase 4, task "narrow the matcher to Write"**: altered to "remove both entries" — the plan's
  own Decision explicitly authorized either branch, and the measurement gate selected the second
  one. See the plan's own Deviation note under Phase 4 for the full record.
- **Phase 3, task "extend test-guard-destructive-git.sh with a new evasion shape"**: skipped —
  the quote/comment-stripping technique was reused verbatim from `guard-destructive-git.sh` with
  no new evasion shape invented; that suite's own 104 cases still pass unchanged.

## Verification

- Build: N/A (bash/JSON source store)
- Tests: All suites touched by this task pass. Direct source-store runs per phase (10, 32, 7,
  9, 6 suites across phases 1/3/4/5) and a post-redeploy regression sweep of every suite that
  scaffolds a scratch repo around `git-commit-scoped.sh` (`test-git-commit-scoped.sh`,
  `test-git-commit-phase.sh`, `test-orchestrate-cycle-plan.sh`,
  `test-orchestrate-conclusion-roadmap.sh`, `test-orchestrate-conclusion-aggregate.sh`,
  `test-orchestrate-cycle-postflight.sh`) all pass, 0 failed.
- The seq-7 reconciliation's new Case 13 (`test-check-staged-citations.sh`) reproduced the
  SIGPIPE/pipefail bug failing-first against the pre-fix content (12 passed, 1 failed), then
  13/13 passed after the fix, with no regression in the other 12 cases or in
  `test-guard-commit-citations.sh`'s 7/7.
- Files verified: Yes — `grep -c 'splice_edit\|degrade_edit\|exempt_line_mask'` on the rewritten
  hook reports 0; `jq` confirms no `PreToolUse:Edit` registration matches either citation hook in
  the deployed tree; every registration declared by core's own two settings surfaces carries a
  `timeout` in the deployed tree.
- Final `verify-deploy.sh` (gates 2, 3, 5, 13, 21): 2/5/13/21 PASS. Gate 3 (doc-lint) fails only
  on the pre-existing, unrelated "translation" extension's own missing agent files — confirmed by
  isolating `check-extension-docs.sh`'s own `[core]` section, which reports `OK` (only a harmless
  README-staleness WARN) after this task's fixes.

### Timing Table (DONE WHEN's before/after requirement)

| Measurement | Before (report, `0f9dd7425`) | After (this task, deployed tree) |
|---|---|---|
| `validate-no-task-references.sh` Edit path, 5.5 MB | 0.99 s | does not run (unregistered) |
| `validate-no-task-references.sh` Edit path, 21 MB | 3.14 s | does not run (unregistered) |
| `validate-no-task-references.sh`/`validate-no-record-versioning.sh` Write path, 5.5 MB (this phase's own re-measurement, full-content payload) | not separately measured by the report at this payload shape | ~1.1-1.3 s each — the figure that justified dropping both registrations entirely |
| Commit-time scan (`check-staged-citations.sh`), one-line change on a ~5.7 MB file | N/A (did not exist) | 13 ms (deployed scripts, fresh fixture) |
| `PostToolUse:Write\|Edit` file-metadata-only hooks (`validate-handoff-location.sh`, `validate-meta-write.sh`, `validate-plan-write.sh`, `events-log-artifact.sh`), 5.5 MB | report cited 15-18 ms (not separately verified at this payload size) | re-measured here: 270-362 ms each — `jq` parses the whole JSON regardless of which field is extracted; still far inside the 8 s/10 s timeout now assigned |

## Impacts

- A citation or BLOCKING record-versioning violation in a file of any size is now refused before
  it lands in git history, at a cost proportional to the diff rather than the file — the
  motivating production incident (70 timed-out edits / 11.7 hours of waiting over 7 days) cannot
  recur through either the direct-commit or the bypass path.
- Every hook registration in core's two settings surfaces now reports its own timeout instead of
  silently failing open after 600 s.
- Six scratch-repo test suites across the source store now correctly exercise the real
  `git-commit-scoped.sh` V15 gate rather than erroring on a missing dependency — a gap that would
  otherwise have silently broken every one of them the next time any of their own fixtures
  attempted a real commit.

## Follow-ups

- The landing-verify check (`task-landing-verify.sh`) refused this task's completion at an
  earlier dispatch (seq 5) with a V4 blob-equality mismatch: an unattributed "orchestrate
  conclusion" commit had reworked `check-staged-citations.sh`'s own exempt-span mask without
  crediting this task, and a task-919 commit had added an unrelated test case to
  `test-orchestrate-conclusion-roadmap.sh`, both landing after this task's prior end commit. The
  reconciliation (new task-918-attributed commit `c4bca09dc`, landing a real SIGPIPE/pipefail
  fix the unattributed rework had introduced) advanced the end commit and resolved the refusal
  (re-verified: LANDING-VERIFIED). Worth noting for future dispatches: any out-of-band edit to a
  file in a task's own declared `file_scope`, however well-intentioned, can silently block that
  task's own completion landing check until reconciled under the task's own commit subject.
- Task 923 (already seeded, dependent on this task): the per-Bash-call hook chain, `/orchestrate`
  cycle-level cost, dispatch-file/context size, redeploy/verification cost, concurrency
  opportunities, the dispatch-watchdog alert-file latency gap, and `guard-destructive-git.sh`'s
  own ~195 ms cost — all ranked in the report's new scout list.
- New finding for 923's own scope: the `PostToolUse:Write|Edit` file-metadata-only hooks cost
  270-362 ms at 5.5 MB, not the report's originally-cited 15-18 ms, because `jq` must parse the
  whole JSON payload regardless of which field is ultimately extracted. Still well inside the
  timeout assigned here; worth a cheaper parsing strategy if 923 revisits this chain.
- 4 registrations elsewhere in the deployed tree still lack an explicit timeout
  (`please-grant.sh`, `solve-local-grant.sh`, `guard-local-solve.sh` — the git/solver extensions'
  own hooks — and one orphaned, install-once `PreToolUse` permission-decision snippet with no
  corresponding entry in any current settings surface). None are in this task's EDIT TARGETS;
  flagged for whichever task owns them next.
- The "translation" extension's own missing agent files (`port-research-agent.md`,
  `port-implementation-agent.md`) and the "typst" extension's own pre-existing
  `skill-typst-research/SKILL.md` gap (missing `## MUST NOT (Postflight Boundary)` section) are
  both pre-existing, unrelated `verify-deploy.sh` findings, confirmed not caused by this task and
  left for their own owning tasks.

## References

- `specs/918_move_task_number_check_off_edits_and_speed_up_agent_system/reports/01_task-ref-check-and-hook-timeouts.md`
- `specs/918_move_task_number_check_off_edits_and_speed_up_agent_system/plans/01_commit-time-citation-and-hook-timeouts.md`
- `specs/918_move_task_number_check_off_edits_and_speed_up_agent_system/progress/phase-{1..6}-progress.json`

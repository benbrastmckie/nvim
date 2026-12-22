# Implementation Summary: Task #552

- **Task**: 552 - Rewrite the two wait patterns around measured harness behavior, and make the copied contract bullet a pointer
- **Status**: [COMPLETED]
- **Started**: 2026-12-21T21:05:00Z
- **Completed**: 2026-12-21T21:51:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_bounded-waiter-rewrite-pointer.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The task's stated WHY (a ~180s foreground auto-background cap) was re-derived at plan time and
measured false twice; the plan re-aimed accordingly. This implementation shrinks both wait-pattern
files around the confirmed 600s-ceiling measurement, converts the literal bounded-wait MUST/MUST
NOT bullet pair in 25 agent contracts (24 real carriers plus the already-excluded authoritative
prose home) into a short pointer naming `bounded-build-waiter.md` by path, reconciles the lint and
its test against the pointer form, and states `batch-gate-stage.md`'s output-capture form as an
explicit direct file redirect. All three phases completed, the deployed tree was redeployed, and
the task's own DONE WHEN bar is green.

## What Changed

- `agent-system/extensions/core/context/patterns/external-process-wait.md` — added the 2026-12-21
  confirming measurement bracket (240s and the canonical `timeout 540` form, both synchronous,
  inner `exit 124`) to the "600s Ceiling Is Measured" subsection; strengthened the sub-600s
  diagnostic to name the second recurrence issue id; stated the foreground-vs-background choice
  criterion and the notification-not-consumed failure shape; compressed the no-op-filler
  contract-home rationale. 206→203 lines, 13,464→13,039 bytes.
- `agent-system/extensions/core/context/patterns/bounded-build-waiter.md` — stated the
  concurrent-load sizing rule and the direct-file-redirect-never-`tail -N` ruling near the
  canonical idiom; compressed the Item 1/3/4 Rulings, the Rule 5 Non-Propagation Ruling, and
  tightened the Forbidden-Shape Lint Anchor's self-tripping note; retargeted the "Copy this exact
  text" block into "Copy this exact pointer text" (two short pointer lines naming this file by
  path, replacing the full MUST/MUST NOT bullet text); reconciled a general-implementation-agent.md
  cross-reference. 541→523 lines, 39,157→37,753 bytes.
- `agent-system/extensions/core/agents/general-implementation-agent.md` — added a clarifying
  parenthetical to its own MUST/MUST NOT elaboration, naming it this contract's own prose (not one
  of the propagated pointer copies), per the plan's "reconcile with the pointer rather than
  deleting the prose" instruction. No other content changed.
- 24 real carrying agent contracts (`books`, `cslib` x3, `email`, `latex`, `lean`, `nix` x2,
  `nvim` x2, `python` x2, `rust` x2, `solver` x2, `typescript` x2, `typst`, `web` x2, and
  `core/agents/general-research-agent.md`) — the literal MUST/MUST NOT bullet pair replaced with
  the two-line pointer, list numbering preserved in every file.
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` — Checks H and M's
  `expected_must`/`expected_mustnot` extraction switched to the two pointer-line anchor
  substrings. Check K needed no code change: the pointer lines contain neither backgrounding
  phrase, so its absence-check predicate finds nothing in any converted file by construction.
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` —
  `BOUNDED_WAIT_MUST_LINE`/`BOUNDED_WAIT_MUSTNOT_LINE` updated to the pointer text; every fixture
  interpolates these variables rather than hardcoding a second copy, so no further fixture edits
  were needed.
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` — added an explicit
  direct-file-redirect statement to the detached-launch step 2 prose and a new Detachment
  Mechanics bullet; no pre-existing `tail -N` pipe defect was found (confirmed at HEAD).
- `agent-system/extensions/core/index-entries.json` — `line_count` regenerated for the three
  edited pattern/contract files; `external-process-wait.md`'s summary updated to state the
  any-caller binding explicitly.
- Deployed `.claude/` tree redeployed via `deploy-headless.sh`, discharging the pre-existing core
  drift the dispatch flagged before this task started, plus this task's own.

## Decisions

- Kept the measured 600s budget and the "Sizing a Wait Near the Per-Call Ceiling" section intact
  per the plan's re-aim; neither file was rewritten around a 180s cap.
- Chose a two-line pointer form (one in MUST, one in MUST NOT) over a single combined line, to
  avoid renumbering surrounding list items across 24 independently-structured agent files.
- `general-implementation-agent.md` keeps its own fuller elaboration rather than being converted
  to a bare pointer — it was never one of the 24 literal-copy carriers; a clarifying cross-reference
  was added instead of deleting its prose.

## Plan Deviations

- **Phase 1, task 4** (state 561's ruling): the plan's own task text instructed citing
  `[CARRIED-UNVERIFIED: task 561]` verbatim inside `bounded-build-waiter.md`. The write-time
  `no-task-references-in-deliverables.md` hook blocked this literal task-number citation (that
  rule binds the file, which lives outside `specs/**`, and overrides the plan's literal
  instruction). The same measured fact (a 540s run piped through `tail` producing no output when
  killed and finishing at 900s instead) is stated without a task-number citation.

## Verification

- Build: N/A (documentation/lint/agent-contract task)
- Tests: `lint-agent-contracts.sh` 0 FAIL (Checks H/K/M clean); `test-validate-bounded-waiter.sh`
  33 passed/0 failed; `test-lint-agent-contracts.sh` 80 passed/0 failed; Phase 1's and Phase 2's
  narrowed `run-all.sh --only` tiers passed (Phase 2 surfaced 2 pre-existing, out-of-scope
  failures independently confirmed against the Phase 1 commit in an isolated `git worktree`:
  `test-run-all-selection.sh`'s zero-reference-script fixture cases, and
  `test-verify-deploy-context-budget.sh`'s drift-gate cascade, deferred to this phase's redeploy
  exactly as the plan's own Verification text anticipated); Phase 3's scoped `verify-touched.sh`
  run: 17 suites selected, 17 passed, 0 owed, 0 no-suite-by-class.
- Files verified: Yes — both pattern files confirmed smaller by `wc -c`/`wc -l`; `grep`-confirmed
  zero literal bullet copies remain outside the one named, explicitly-excluded authoritative home.

## Impacts

- Any future new dispatchable implementation or research agent that backgrounds a local
  verification/gate/build/test process now carries a two-line pointer instead of the full
  MUST/MUST-NOT bullet text, reducing per-agent maintenance surface to the one canonical source.
- `batch-gate-stage.md` readers can now see the output-capture requirement stated inline instead
  of eliding it behind "...".
- The deployed `.claude/` tree is current for the `core` extension as of this task, closing
  pre-existing drift that predated this task.

## Follow-ups

- A genuine, pre-existing `check-task-references.sh` finding on
  `agent-system/extensions/core/scripts/tests/test-git-commit-phase.sh`'s literal `--task 999`
  CLI-flag fixture value remains red in `deploy-headless.sh`'s fast-gate battery. Confirmed
  unrelated to and untouched by this task; out of scope here.
- A pre-existing `test-run-all-selection.sh` failure (a dynamically-derived zero-reference-script
  fixture, `coupled-surface-lib.sh`, no longer actually zero-referenced) is unrelated to bounded-wait
  content and was not investigated further, per scope.

## References

- `specs/552_bounded_waiter_lint_beyond_rule_two/plans/01_bounded-waiter-rewrite-pointer.md`
- `agent-system/extensions/core/context/patterns/bounded-build-waiter.md`
- `agent-system/extensions/core/context/patterns/external-process-wait.md`
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md`
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`

# Implementation Summary: Task #923

- **Task**: 923 - Hook and dispatch latency programme
- **Status**: [COMPLETED]
- **Started**: 2026-12-25T18:04:00Z
- **Completed**: 2026-12-25T19:10:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: 918 (`move_task_number_check_off_edits_and_speed_up_agent_system`), landed
- **Artifacts**: plans/01_hook-dispatch-latency-programme.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Measured the per-Bash hook chain and per-cycle orchestrate wall clock with a rerunnable probe,
ranked every candidate narrowing by measured cost against measured risk, landed the two
provably-safe, highest-saving narrowings with two-direction fixture proof, and wrote up every
deferred candidate with its own measurement for the user to decide on. No guard's coverage is
narrower than before this task, demonstrated per touched guard by a full, unchanged-verdict
fixture-suite re-run.

## What Changed

- `agent-system/extensions/core/hooks/guard-destructive-git.sh` — added a single git-token
  precondition on `$COMMAND_SCAN`, short-circuiting with `exit 0` before the unconditional
  `git status --porcelain` call for any command carrying no `git` argv token. Saved ~201ms
  (236.5ms -> 35.3ms) per no-git Bash call; no change for git-token commands.
- `agent-system/extensions/core/scripts/lib/stash-provenance-lib.sh` — replaced
  `sp_record_new_owned`'s per-stash-entry `grep -qxF` subprocess-fork loop with an in-process
  bash associative-array membership test, eliminating an O(N) cost in the live `git stash list`
  count. Saved ~50-85ms at this repo's measured 21-entry stash list, ~84% (96ms -> 15ms) at a
  25-entry synthetic corpus.
- `agent-system/extensions/core/scripts/tests/test-guard-destructive-git.sh` — 3 new cases: the
  excluded no-git-token shape still passes in both dirty and clean repos; a representative
  previously-tripping fixture (`git reset --hard`) still blocks; a structural check that the new
  precondition is positioned before the `git status --porcelain` call it bypasses. 120/120 total.
- `agent-system/extensions/core/scripts/tests/test-record-stash-provenance.sh` — 2 new cases:
  the rewritten function's output is byte-identical to an independent `comm`-based oracle at
  25-entry scale, cross-validated against the old forking-grep shape agreeing with the same
  oracle (a fair before/after comparison); an inline before/after timing comparison. 11/11 total.
- `specs/923_hook_and_dispatch_latency_programme/records/` — new rerunnable
  `hook-latency-probe.sh`, `latency-baseline.jsonl`/`.md` (counting rule, cost decompositions,
  before/after tables, residual timeout-gap list), `ranked-latency-list.md` (every candidate's
  cost/saving/risk/verdict, cycle-side disposition, per-guard coverage demonstration),
  `deferred-latency-items.md` (every `defer-to-user` item with its measurement).
- `.claude/` (deployed tree) — regenerated via `deploy-headless.sh` so the two edited files are
  live; confirmed byte-identical to the source store.

## Decisions

- **The git-token precondition is a pure reordering, not a semantic change**: confirmed by an
  exhaustive read-through of every `$COMMAND_SCAN`-matching call site in `guard-destructive-
  git.sh` — all 11 require a literal `git` token, so a no-token command could never have matched
  any of them anyway. `sp_snapshot_pre` (session/task-lock state, not text-driven) stays
  unconditional and ahead of the new check.
- **The fork-elimination in `sp_record_new_owned` preserves exact per-entry decision logic**:
  only the membership test's implementation changed (forked `grep` -> in-process array lookup),
  verified against an independent `comm`-based oracle rather than merely re-running the same
  algorithm.
- **Cycle-side wall clock (candidates 3/4) and the dispatch-watchdog mid-dispatch reader
  (candidate 5) were deliberately NOT independently re-measured this round**: the three
  orchestrate-cycle scripts mutate live state and this task ran inside a concurrently-dispatched
  multi-task batch; probing them (even in `--dry-run`) was judged a needless concurrency risk,
  and `verify-deploy.sh`'s full battery is separately barred by the Batch Gate Deferral directive.
  Real historical `specs/events.jsonl` timing was used instead. This task's own dispatch window
  gave a first-hand illustration of candidate 5's exact residual gap (a stall was only noticed at
  the next postflight cycle, not during the stall).
- **The counting rule for the carried `PreToolUse:Bash` 9,732 vs `PostToolUse:Bash` 146,994
  transcript figures**: the discrepancy is substantially a recording artifact — PostToolUse
  records one attachment per registered hook per call in every sampled transcript; a passing
  PreToolUse hook leaves no record at all in a top-level interactive session, and only one
  identity-opaque record per call in a subagent-run log. No per-week total is derived from the
  raw PreToolUse figure for this reason.

## Plan Deviations

- **Phase 1, per-cycle wall-clock measurement**: substituted real historical
  `specs/events.jsonl` aggregates for a live re-run of `orchestrate-cycle-plan.sh`/
  `orchestrate-build-dispatch.sh`/`orchestrate-cycle-postflight.sh`/`verify-deploy.sh`, to avoid
  concurrency risk against a live multi-task batch (see `latency-baseline.md` Section 5).
- **Phase 3, two-direction fixture design**: a PATH-based fake-git subprocess-interception
  approach was attempted first and abandoned (it hung, because `test-*.sh`'s own `git()` bash
  function override in `common.sh` shadows PATH resolution); replaced with the proven-safe
  `run_hook_in` helper plus a static structural (grep-based) position check.
- **Phase 3, transient self-caused suite failure**: this task's own new test labels briefly used
  literal "task 923"/"Task 923" phrasing in deliverable files outside `specs/**`, which the
  deploy-fixture suites' own task-reference lint gate correctly caught. Fixed by rewording every
  label to a durable, non-task-numbered description before the 19-suite set was re-run green.
- **Phase 4**: no `admit-phase-4` entries existed, and no serial-to-concurrent candidate could be
  named (no per-script cycle-stage breakdown was collected), so both of that phase's
  landing-shaped tasks were skipped by design, exactly matching the phase's own Scope Hypothesis.
- **Wrap-up**: an earlier verification run inside this dispatch ended the turn awaiting a
  harness background-task notification that never resolved in time, stranding the dispatch (the
  orchestrator's stall re-prompt caught this and the dispatch resumed in the foreground per its
  instruction). Every verification cited in this summary and in `latency-baseline.md` Section 9
  was re-derived from a fresh, bounded, foreground run after that point.

## Verification

- Build: N/A (shell scripts, no build step)
- Tests: `test-guard-destructive-git.sh` 120/120; `test-record-stash-provenance.sh` 11/11; the
  full 19-suite (Phase 3) and 23-suite (Phase 4) D4 sets both pass 19/19 and 23/23 against the
  source store; `verify-touched.sh`'s scoped touched-path check (Phase 5) resolves 13 suites
  directly (13/13 passing) plus a 103-suite free-cost OWED fallback set (103/103 passing).
- Files verified: Yes — both touched files confirmed byte-identical between source store and
  deployed tree after redeploy.
- `verify-deploy.sh` gates 2 (hook registrations) and 5 (manifest-driven parity + content-hash
  equality) — the two this task's own Phase 3/4 deferred to this phase by name — both PASS. Three
  unrelated gates (doc-lint, routing-wiring, postflight-boundary) reported RED during the same
  redeploy invocation, traced to the `translation` extension and `skill-typst-research/SKILL.md`
  — neither touched by this task; not this task's to fix. The complete gate set remains deferred
  to the once-per-invocation batch close per the Batch Gate Deferral directive.

## Impacts

- Every non-git Bash tool call in this repository now runs materially faster (per-call savings
  measured at ~201ms for `guard-destructive-git.sh` alone); the saving scales with Bash-call
  volume, which the corpus-scale counting-rule analysis estimated at roughly 73,500 calls across
  the measured 7-day, ~20-repository window.
- `record-stash-provenance.sh`'s cost no longer grows unboundedly with the live `git stash list`
  entry count — previously an O(N) subprocess-fork loop, now an O(N) in-process array walk with
  no forking.
- No guard's coverage narrowed: both touched guards' full fixture suites pass identically before
  and after, demonstrated by the full suite re-runs cited above.

## Follow-ups

- Run this task's own `hook-latency-probe.sh` in `--cycle-stage` mode against a private,
  throwaway `specs/state.json` copy during a quiet, non-batch window, to get the per-script
  orchestrate-cycle breakdown this round deliberately did not collect (recommended as the single
  most concrete next step — see `deferred-latency-items.md` item 3).
- Consider the remaining 7 deferred items in `deferred-latency-items.md` (the 8 remaining
  per-Bash hooks as a group; shared-process merging; the mid-dispatch watchdog reader; promoting
  the probe to a durable `scripts/` entry; `guard-local-solve.sh`'s own narrowing in the `solver`
  extension's territory) if their cost/saving balance shifts.
- The residual timeout gap (4 hook registrations, 1 Bash-relevant: `guard-local-solve.sh`) is
  `move_task_number_check_off_edits_and_speed_up_agent_system`'s to close, per this task's own
  Non-Goal.

## References

- `specs/923_hook_and_dispatch_latency_programme/plans/01_hook-dispatch-latency-programme.md`
- `specs/923_hook_and_dispatch_latency_programme/records/latency-baseline.md`
- `specs/923_hook_and_dispatch_latency_programme/records/ranked-latency-list.md`
- `specs/923_hook_and_dispatch_latency_programme/records/deferred-latency-items.md`

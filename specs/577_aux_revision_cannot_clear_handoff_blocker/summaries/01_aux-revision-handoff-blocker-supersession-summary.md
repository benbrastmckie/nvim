# Implementation Summary: Task #577

- **Task**: 577 - Make a blocker-triggered aux plan-revision consumable by triage, and stop the
  same-cycle `failed_tasks` charge from killing dependents
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T00:00:00Z
- **Completed**: 2026-11-30T03:40:00Z
- **Effort**: ~4 hours
- **Dependencies**: 543, 547, 551 (all closed/archived; prior-art only, non-blocking)
- **Artifacts**: plans/01_aux-revision-handoff-blocker-supersession.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

A blocker-triggered aux plan-revision previously succeeded and changed nothing: the reviser
withdraws the blocker in the plan and writes `.plan-revised.json`, but
`orchestrate-triage-classify.sh` keyed its `partial` verdict purely on the raw
`.orchestrator-handoff.json` `blockers | length`, which the aux path is contractually forbidden
to rewrite — so the predecessor was charged to `failed_tasks` the same cycle its own remedy
landed, and a dependent was then told it "can never proceed." This implementation closes both
halves: triage now reads the sentinel's freshness to compute an effective blocker count one
lower than raw when a fresh `reason: "blocker"` revision supersedes it, and
`orchestrate-cycle-plan.sh`'s `needs_human` bucket arm withholds the `failed_tasks` charge for
one cycle whenever that same task's own `aux_dispatch[]` row is in flight.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-triage-classify.sh` — per-candidate loop reads
  `.plan-revised.json` under a fail-closed freshness gate (`reason == "blocker"` AND `revised_at`
  strictly newer than the handoff's own mtime); the `partial` branch binds an effective blocker
  count (`max(blockers|length - 1, 0)` when superseded) and branches on it; new output fields
  `blocker_supersession` (bool) and `handoff_state: "superseded"`; `blocker_count` stays the raw
  array length on every row.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-triage-classify.sh` — six new
  fixtures (tasks 150-155): the RED mutation-check case, three negative guards (`drift` reason,
  stale sentinel, absent sentinel), a continuation-precedence case, and the documented
  multi-blocker non-goal. Suite: 60 baseline + 12 new = 72 passed, 0 failed.
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — the `needs_human` bucket arm
  withholds the `failed_tasks` charge whenever `aux_emit_kind[$t]` is non-empty this cycle (any
  aux kind, not only `plan-revision` — the blocker-research round is precisely the round the
  post-triage override forces back to `needs_human`), emitting a `blocked[]` row naming the
  in-flight remedy instead.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` — Group 44 Cases A
  (RED mutation-check), B (mutation guard), and C (the two-cycle dependent-cascade integration
  proof); Group 40 Case I corrected to the new verified-correct behavior (see Plan Deviations).
  Suite: 525 baseline + 16 new = 541 passed, 0 failed.
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — a new
  `needs_human` charge-site exemption bullet parallel to the `ask_user` exemption, and a Context
  Flatness Guarantee paragraph naming the sentinel read as a bounded-JSON second read, not a
  fourth grep exception.
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` — the `blockers` section
  gained the full supersession rule; the Postflight Boundary section gained a one-sentence
  confirmation that the rule is read-only on the triage side.
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — the aux-loop `MUST NOT`
  sharpened to name `.plan-revised.json` as the sanctioned supersession channel.
- A regenerated `.claude/` deploy tree (gitignored, not a committed artifact) — confirmed clean
  at 42/42 `verify-deploy.sh` checks.

## Decisions

- `blocker_count` stays the raw array length in every emitted verdict; the effective
  (post-supersession) count drives branching only, carried as the new `blocker_supersession`
  boolean so the verdict stays auditable without silently redefining a documented field.
- `handoff_state` gained exactly one new value, `"superseded"` — a live grep confirmed
  `handoff_state` has no consumer outside the classifier and its own test suite, so this needed
  no downstream migration.
- The withhold is keyed on any non-empty `aux_emit_kind[$t]`, not only `plan-revision`: the
  blocker-research round (the first round, before a carrier confirms the root cause) is exactly
  the round the post-triage override forces back to `needs_human`, so narrowing the guard to
  `plan-revision` alone would have left that first round still charging.
- No coupled generated surface (e.g. an indexed line count) was owed by any phase of this task;
  checked at plan time and reconfirmed at redeploy (no unexpected dirty generated file).

## Plan Deviations

- **Phase 2**: Group 40 Case I (a pre-existing fixture, not named in Phase 2's task list) asserted
  the pre-fix `failed_tasks`-charging behavior for exactly the "second needs_human source"
  scenario (an outstanding `aux_pending[t].kind == "blocker-research"` obligation with no carrier
  yet) this phase's withhold now covers. Updated its comment and three assertions to the new
  correct expectations rather than leave a stale, now-false assertion in a suite this plan claims
  a green baseline for.
- **Phase 3**: the plan's Cycle 1 assertion for Group 44 Case C assumed the dependent would appear
  in `deferred[]`. Empirical verification (a standalone scratch harness mirroring the production
  scripts' own sandbox setup) showed the dependent is instead silently absent from `dispatch[]`,
  `deferred[]`, AND `blocked[]` alike — `compute_dependency_verdict`'s in-batch-pending branch
  emits no row at all ("ordinary wave ordering ... Stay silent", per that function's own comment).
  Corrected the fixture's assertions to the verified-correct behavior; the underlying acceptance
  goal (dependent never written off) is unaffected.
- **Phase 4**: a first, fuller phrasing of the `SKILL.md` edit pushed that file 260 bytes over its
  configured `verify-deploy.sh` size ceiling; condensed to a shorter form naming the same channel.

## Verification

- Build: N/A (shell scripts and markdown; no build step)
- Tests: Passed — `test-orchestrate-triage-classify.sh` 72/0, `test-orchestrate-cycle-plan.sh`
  541/0, both from the source store and the redeployed `.claude/` tree. Mutation-check (RED)
  evidence gathered for every new fixture via scratch sandboxes built from `git show
  HEAD:path`/`commit 1d0b67800:path` copies (never `git stash`, which a pre-existing foreign
  stash entry on this shared tree made unsafe for the matching pop).
- Files verified: Yes — all six source-store files plus the regenerated deploy tree.
- Scoped `verify-touched.sh` over this task's full 7-path touched set: 47 suites selected, 102
  passed, 0 failed, 1 OWED-NOT-PAID entry recorded (a markdown doc with no suite mapping,
  deferred to the once-per-batch `verify-deploy.sh` close).
- `verify-deploy.sh --skip-slow --only-gate 3,4`: exit 0, both gates real PASS.
- `check-task-references.sh`: 0 occurrences in both target doc/skill directories.

## Impacts

- A blocker-triggered aux plan-revision is now consumable: a successful revision changes next
  cycle's actual routing instead of being silently discarded by a stale handoff read.
- A dependent of a task whose own aux remedy is in flight is no longer written off with "this
  task can never proceed" in the same cycle the remedy is still being attempted.
- The classifier's emitted schema grew by one field (`blocker_supersession`) and one enum value
  (`handoff_state: "superseded"`); no existing consumer needed migration (verified by grep).

## Follow-ups

- The `blockers[0]`-only / single-blocker-at-a-time precision gap (a handoff carrying 2+ blockers
  stays `needs_human` after one is withdrawn) is a pre-existing, explicitly documented non-goal —
  nothing in this task introduces or worsens it.
- The `--dry-run` / live divergence in `aux_pending` consumption (noted in the plan's Non-Goals)
  remains open, orthogonal to this task.
- The one OWED-NOT-PAID entry (`docs/architecture/handoff-schema.md`) is carried forward to the
  once-per-batch `verify-deploy.sh` close under this `/orchestrate` invocation.

## References

- `specs/577_aux_revision_cannot_clear_handoff_blocker/plans/01_aux-revision-handoff-blocker-supersession.md`
- `specs/577_aux_revision_cannot_clear_handoff_blocker/reports/01_aux-revision-handoff-blocker-supersession.md`
- `specs/577_aux_revision_cannot_clear_handoff_blocker/handoffs/` (phase-1 through phase-5 handoffs)
- `context/patterns/plan-revision-notification.md`

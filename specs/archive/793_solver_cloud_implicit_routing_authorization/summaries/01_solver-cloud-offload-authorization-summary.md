# Implementation Summary: Task #793

- **Task**: 793 - Solver cloud implicit routing authorization
- **Status**: [COMPLETED]
- **Started**: 2026-12-10T00:53:00Z
- **Completed**: 2026-12-10T04:05:00Z
- **Effort**: ~3.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_solver-cloud-offload-authorization.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Made cloud offload something an agent already doing solver/Lean work reaches for implicitly,
with no new command, and with money spent only against a durable standing ceiling or a
turn-boundary answer. Six phases landed: a durable, absent-safe policy file and reader; a
record-only verification hook; an additive ninth Stage 3.5 injection
(`solver_cloud_context`) plus a `--offload-ceiling` per-invocation override threaded through the
full `/orchestrate` chain; the authorization ladder's decision records, pinned by a two-cycle
non-replay test; the manifest declarations and context-index registration; and a clean redeploy.

## What Changed

- `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json` — new:
  standing ceiling, default machine shape, provider, with the same provenance/staleness field
  shape `offload-pricing.json` already uses.
- `agent-system/extensions/solver/scripts/lib/solver-offload-policy-lib.sh` — new: absent-safe
  reader (`solver_offload_ceiling_usd`, `solver_offload_default_shape`); absence, malformed
  JSON, and a missing numeric ceiling all degrade identically to "nothing offloaded".
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` — added `record-candidate`
  (writes a candidate record for a run that did NOT happen; no provider/network call) and taught
  `view` to flag a candidate `CANDIDATE`, never `OPEN`.
- `agent-system/extensions/solver/scripts/solver-offload-candidate-check.sh` — new
  verification-stage lifecycle hook: compares a completed build's actual cost (derived from
  `.return-meta.json`'s `metadata.duration_seconds`/`started_at`) against the estimator's own
  ledger-derived range for the policy's default shape; records a candidate when actual exceeds
  the range's high end, records nothing on any unavailable figure, and contains no provisioning
  call anywhere (pinned by a static assertion).
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — ninth Stage 3.5 output,
  `solver_cloud_context`, immediately after `lean_readiness_context`, gated by
  `routing_lookup_flat "solver_cloud" "$task_type"`; degrades to empty on every failure mode
  exactly like its eight neighbours. `--offload-ceiling` parse arm and conditional read added.
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — `--offload-ceiling` parse
  arm plus `build_args` forward (a necessary fifth touch point beyond the plan's stated four;
  see Deviations).
- `agent-system/extensions/core/commands/orchestrate.md` — `--offload-ceiling N` flag-table row.
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — `offload_ceiling_flag`
  passthrough to the composer, mirroring `--lit`.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` — Group 31
  (declared/undeclared task_type, absent policy, `--offload-ceiling` override) and Group 32
  (the two-cycle solver-offload-authorization non-replay test).
- `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md` — new:
  the policy schema, the ladder, and D1's obligation-scoped `.decisions.json` amendment.
- `agent-system/extensions/solver/context/project/solver/domain/no-offload-command-decision.md`
  — new: the decision record for why offload is reached implicitly, not by command.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — one-line
  pointer to the authorization doc; `line_count` updated (181 -> 187).
- `agent-system/extensions/solver/manifest.json` — `solver_cloud: {solver: [...]}`, top-level
  `hooks: {verification: ...}`, and the four new/edited scripts added to `provides.scripts`.
- `agent-system/extensions/lean/manifest.json` — `solver_cloud: {lean4: [...]}`.
- `agent-system/extensions/solver/index-entries.json` — two new entries, `cloud-offload.md`'s
  `line_count` updated.
- `agent-system/extensions/solver/README.md` — two new table rows; `cloud-offload.md`'s own row
  reviewed (concluded no change needed — the pointer cross-references a separate concern).
- Three new test suites: `test-solver-offload-policy.sh` (7 cases),
  `test-solver-offload-candidate-check.sh` (8 cases); `test-solver-offload-ledger.sh` extended
  (+6 cases for `record-candidate`/`view`'s `CANDIDATE` flag).

## Decisions

- **D1 amended** (carried from the plan): the over-ceiling authorization leg records the
  turn-boundary answer with `--obligation` naming the exact target and estimate, rather than
  letting a bare `.decisions.json` entry read as a standing authorization for a later, larger
  spend. Pinned by Group 32's two-cycle test.
- **D2**: no new unforgeable spend gate was built (the existing `user_decision` +
  `pending_ask_user[]` relay already implements "park, surface at next turn boundary"); the
  residual (instruction-anchored, not unforgeable) is stated plainly in
  `offload-authorization.md`.
- **No dependency edge taken to any other in-flight task** touching the same core file region
  (per the plan's own D4) — this task's edits are a disjoint, additive region of
  `orchestrate-build-dispatch.sh`.

## Plan Deviations

- **Phase 3**: D5 named a four-point `--offload-ceiling` threading pattern
  (command-doc row, `SKILL.md` passthrough, parse-loop arm, one conditional read). Measured live
  that `SKILL.md`'s Move 1 call targets `orchestrate-cycle-plan.sh`, which re-parses and
  re-forwards `--lit`/`--model` itself before ever reaching `orchestrate-build-dispatch.sh` — a
  fifth touch point (`orchestrate-cycle-plan.sh`'s own parse arm + `build_args` forward) was
  structurally required or the flag would never reach the composer. Added it; the omission was
  not in the plan's stated four points.
- **Phase 3**: Group 32 (Phase 4's own two-cycle non-replay test) was authored in the same pass
  as Group 31 and landed in Phase 3's commit rather than Phase 4's, for efficiency.
- **Phase 3**: the new `--offload-ceiling` doc prose pushed `commands/orchestrate.md` and
  `skills/skill-orchestrate/SKILL.md` over their configured `gate20` context-budget ceilings
  under the real default `ORCHESTRATOR_BUDGET_GATE_MODE=hard`. Fixed by trimming redundant
  prose (not moving the ceiling); both files now sit comfortably under ceiling.
- **Phase 3**: `no-offload-command-decision.md`'s two backtick-wrapped `` `/offload` `` prose
  references tripped `gate24`'s dead-command-recommendation lint (it correctly flags ANY
  backtick-wrapped slash-command reference lacking a definition file, including one naming a
  deliberately-rejected command). Fixed by dropping the backtick-wrapped slash-command shape
  from the prose.
- **Phase 6**: `deploy-headless.sh`'s own post-deploy verify caught a genuine `gate22` shellcheck
  finding (SC2034, `session_id` unused) in `solver-offload-candidate-check.sh`. Fixed by a
  meaningful use (added to the diagnostic echo line), then re-ran `deploy-headless.sh` a second
  time per the Deploy Ordering rule — no source-store edit landed after the FINAL deploy run.

## Verification

- Build: N/A (bash/JSON/markdown, no compiled build step).
- Tests: `test-orchestrate-build-dispatch.sh` 344/344 (up from 327/327 pre-change);
  `test-solver-offload-policy.sh` 7/7; `test-solver-offload-candidate-check.sh` 8/8;
  `test-solver-offload-ledger.sh` 12/12 (extended). Phase-level full-tier `verify-touched.sh`
  batteries: Phase 3 (49/50, 1 deferred-expected), Phase 5 (58/59, matching the plan's own
  59-suite Tier Justification exactly, 1 pre-existing EXPECTED), Phase 6 (199/200 across two
  runs, 1 pre-existing EXPECTED, 0 NEW across every phase). `deploy-headless.sh`'s second run:
  `RESULT=landed_verify_clean`, `verify-deploy.sh --skip-slow` 43/43.
- Files verified: Yes — every new/edited file read back and exercised directly.

## Impacts

- Any `/orchestrate` dispatch for a `lean4` or `solver` task_type now carries
  `<solver-cloud-context>` naming the standing offload ceiling/shape; every other task_type's
  dispatch is byte-identical to before this task.
- An over-ceiling offload decision now surfaces as a blocking `user_decision` at the next turn
  boundary rather than being silently skipped or silently authorized.
- The solver extension's manifest-script-sync suite, RED since Phase 1 by design, is now green;
  deployed-vs-source drift, deferred since Phase 1-5, is confirmed clean post-redeploy.

## Follow-ups

- None required for this task's own DONE WHEN criteria. Noted in `no-offload-command-decision.md`:
  re-open that decision (add a command) only if the implicit route is found infeasible in
  practice or to cost more in agent judgment errors than it saves in user friction.

## References

- Plan: `specs/793_solver_cloud_implicit_routing_authorization/plans/01_solver-cloud-offload-authorization.md`
- Report: `specs/793_solver_cloud_implicit_routing_authorization/reports/01_solver_cloud_implicit_routing_authorization.md`
- Issue log: `specs/793_solver_cloud_implicit_routing_authorization/issues.jsonl`
- Phase handoffs: `specs/793_solver_cloud_implicit_routing_authorization/handoffs/phase-{1..6}-handoff-*.md`

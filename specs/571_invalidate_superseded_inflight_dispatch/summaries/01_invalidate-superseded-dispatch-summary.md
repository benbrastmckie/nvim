# Implementation Summary: Task #571

- **Task**: 571 - Invalidate a superseded in-flight dispatch at consumption time
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T07:36:00Z
- **Completed**: 2026-12-01T11:10:00Z
- **Effort**: ~3.5 hours
- **Dependencies**: #450, #487 (archived/completed), #518 (completed) — none blocking
- **Artifacts**: plans/01_invalidate-superseded-dispatch.md, reports/01_invalidate-superseded-dispatch.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Implemented a consumption-time `dispatch_seq` freshness check so a dispatch whose task has
already superseded it (a newer dispatch minted, or the task already terminal) recognizes this
before doing any work and aborts as a clean no-op, rather than relying on an accidental
output-path collision. All 8 plan phases completed: a new read-only verdict script, a canonical
contract fragment, a generated dispatch-file section, a 65-file agent fan-out with a new lint
check, a per-dispatch sidecar no-op with a separately-classified postflight arm, documentation,
and a final redeploy.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-check-dispatch-fresh.sh` — new read-only
  two-axis (counter + status) freshness verdict script.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-check-dispatch-fresh.sh` — new
  14-case suite.
- `agent-system/extensions/core/context/contracts/dispatch-freshness-precheck.md` — new canonical
  fragment: the copyable precheck paragraph, the three verdicts, the sidecar contract, the
  issue-record.sh call, and the D1/D2 design-decision record.
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — new unconditional
  `## Dispatch Freshness Precheck` section emitted after `## Identity`.
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — `cycle_plan_dispatch_hash()`
  strip pattern extended for the new section's per-cycle-varying command line.
- 64 agent files' `## Dispatch File` section + `reviser-agent.md` (hand-placed) — the precheck
  paragraph, added uniformly across all 65 `dispatch_seq` receivers.
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` — new Check P, scanning
  every dispatchable agent for the paragraph with 10 recorded exclusions.
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` — Check P fixtures
  plus repair of 4 pre-existing shared fixtures.
- `agent-system/extensions/core/scripts/orchestrate-recover-outcome.sh` — new supersession-sidecar
  check, ahead of every other meta_file-based check, yielding `reason=META_SUPERSEDED_NOOP`.
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — new, separate
  `META_SUPERSEDED_NOOP` case arm (no defect, no infra charge) plus a verdict-resolution fix
  (`verdict="defer"`, not `"failed"`).
- `test-orchestrate-recover-outcome.sh` / `test-orchestrate-cycle-postflight.sh` — new cases/
  fixtures covering the sidecar path end to end.
- `agent-system/extensions/core/context/patterns/dispatch-report-not-termination.md` — third
  named instance plus corrected self-description.
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` — sidecar file
  documented in the Class Table (reuses the existing `.dispatch/` directory-class glob, no new
  pattern member).
- `agent-system/extensions/core/context/formats/return-metadata-file.md` — explicit
  no-write-on-supersession note under `dispatch_seq`.
- `agent-system/extensions/core/index-entries.json` — new entry for the fragment, plus
  line_count/summary auto-repair and a manual stale-summary fix.
- `agent-system/extensions/core/manifest.json` — the two new scripts registered.

## Decisions

- **D1**: the precheck obligation is carried by BOTH the generated dispatch-file section (the
  non-skippable carrier reaching every current/future receiver from one site) and the agent-file
  paragraph (resolves the Stage-0 ordering ambiguity and keeps the obligation visible in the
  agent's own contract). Neither alone suffices; Check P keeps them from drifting apart.
- **D2**: no new canonical `.return-meta.json` status value — the sidecar plus
  `META_SUPERSEDED_NOOP` buys the same correctness at a fraction of the cost of widening the
  closed 8-value vocabulary across ~8 literal `case` ladders.
- **D3**: the no-op writes a per-dispatch sidecar (`.dispatch/<seq>.superseded.json`), never
  `.return-meta.json`/`.orchestrator-handoff.json` — both shared per-task paths that may already
  hold a different, newer dispatch's authoritative record.

## Plan Deviations

- Phase 3's task bullet claimed the generated section should appear "for an aux dispatch" too;
  `orchestrate-build-dispatch.sh` hard-rejects any phase other than `research|plan|implement`,
  and aux dispatches are composed by an entirely separate script
  (`orchestrate-build-aux-dispatch.sh`) not named in Phase 3's own Files-to-modify list.
  Implemented exactly the declared file list; the aux-dispatch gap (a narrower, pre-existing
  exposure window — only affects a `plan-revision`/`divergence-audit` aux dispatch's own
  precheck, not the hard constraints) is recorded rather than closed via unplanned scope
  expansion.
- Phase 6 additionally closed a gap not spelled out in its own task list: the overall
  verdict-resolution ladder in `orchestrate-cycle-postflight.sh` (structurally separate from the
  decline-reason case arm) would otherwise have resolved `verdict="failed"` for
  `META_SUPERSEDED_NOOP`, directly contradicting the dispatch's own "a correct no-op is not then
  recorded as a work failure" requirement. Closed with a new branch resolving `verdict="defer"`.

## Verification

- Build: N/A (bash scripts + markdown)
- Tests: All new/extended suites green — `test-orchestrate-check-dispatch-fresh.sh` (14/14),
  `test-lint-agent-contracts.sh` (71/71), `test-orchestrate-recover-outcome.sh` (10/10),
  `test-orchestrate-cycle-postflight.sh` (414/414), `test-orchestrate-build-dispatch.sh`
  (289/289). `lint-agent-contracts.sh`: 0 failed, 12 warnings (matches the measured baseline),
  518 passed (up from 452). Full touched-path `verify-touched.sh` run: 90 of 91 selected suites
  passed; the one failure (`test-gate-cache-equivalence.sh`, a 600s timeout) is run-all.sh's own
  `(EXPECTED)` pre-existing-baseline classification, `0 NEW`.
- Files verified: Yes — end-to-end scratch verification confirmed all three scenarios (stale seq
  aborts with sidecar and no `.return-meta.json`; equal seq proceeds as FRESH, the relay case;
  terminal-status task aborts) against the final deployed tree.

## Impacts

- Every future `/orchestrate` dispatch now self-checks freshness before doing any work, closing
  the gap where a superseded dispatch (task already completed, or a newer dispatch already
  minted) was previously delivered and executed anyway, relying only on an accidental
  output-path collision to stop itself.
- The return-side staleness and identity gates (`orchestrate-cycle-postflight.sh`,
  `orchestrate-recover-outcome.sh`) are unchanged for every input that presents no sidecar — this
  design adds a reader, never a widening of an existing predicate.
- The stall/strand re-prompt relay's same-dispatch_seq retry path is unaffected (`own_seq ==
  counter` is explicitly FRESH, verified by a dedicated test case).

## Follow-ups

- The aux-dispatch gap noted under Plan Deviations above (a `plan-revision`/`divergence-audit`
  aux dispatch's receiving agent has no generated `## Dispatch Freshness Precheck` section to
  point at, from `orchestrate-build-aux-dispatch.sh`) is a candidate for a future, narrowly-scoped
  follow-up task.

## References

- `specs/571_invalidate_superseded_inflight_dispatch/plans/01_invalidate-superseded-dispatch.md`
- `specs/571_invalidate_superseded_inflight_dispatch/reports/01_invalidate-superseded-dispatch.md`
- `specs/571_invalidate_superseded_inflight_dispatch/handoffs/phase-{1..8}-handoff-*.md`

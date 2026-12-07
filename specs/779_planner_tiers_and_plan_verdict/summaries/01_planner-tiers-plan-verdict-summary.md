# Implementation Summary: Task #779

- **Task**: 779 - Tiered plans sized to the research verdict, ending in a plan verdict
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T22:53:40Z
- **Completed**: 2026-12-07T01:50:00Z
- **Effort**: ~3 hours
- **Dependencies**: 777 (route-verdict contract; completed)
- **Artifacts**: plans/01_planner-tiers-plan-verdict.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Wired the plan side of the orchestration route-verdict series: a `**Plan Tier**:` field
(`light`|`phased`, absent means `phased`) driving a tier-keyed required-sections branch plus a
light-tier size gate in `scripts/validate-artifact.sh`; `planner-agent` reading the task's
stored research verdict (`specs/state.json`'s `route_verdict`) and sizing its plan to it;
`reviser-agent` preserving the tier on revision; and `next` route-verdict emission required on
every plan-round return from both agents, including the `validate-return-meta.sh` Check 7 fix
that normalizes a `reviser-agent` round's `delegation_path[1] == "revise"` to the plan-round
phase. All six phases landed; the source store was redeployed once, at phase close.

## What Changed

- `agent-system/extensions/core/context/formats/plan-format.md` — new `## Plan Tiers` section
  (required-sections-by-tier table, size target, light-tier measurement rule, naming-collision
  note against per-phase `**Verification Tier**`); `**Plan Tier**` added to both example
  metadata blocks
- `agent-system/extensions/core/rules/plan-format-enforcement.md` — matching checklist items,
  tier-conditional required-sections split, size target, enforcement-level paragraph
- `agent-system/extensions/core/scripts/validate-return-meta.sh` — Check 7 normalizes a raw
  `delegation_path[1] == "revise"` to the plan-round phase before the wrong-set test; rejection
  and pass messages updated; block comment records the two existing precedents this aligns with
- `agent-system/extensions/core/scripts/tests/test-validate-return-meta.sh` — 7 new revise-phase
  fixture cases (41a-41g) plus 1 output assertion; suite rose from 69 to 77 passing
- `agent-system/extensions/core/scripts/validate-artifact.sh` — `PLAN_SECTIONS_LIGHT` array,
  tier detection (both punctuation forms, unrecognized-value fallback to `phased`) in the
  `plan)` arm, light-tier `wc -c` 10240-byte WARN gate
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` — sibling fixture
  builder `make_tiered_plan_fixture` and 16 new assertions across 8 cases; suite rose to 202
  passing
- `agent-system/extensions/core/agents/planner-agent.md` — new Stage 1.6 (reads stored
  `route_verdict`, selects tier); `**Plan Tier**` in the Stage 5 skeleton; Stage 4 item 15
  (light-tier authoring instruction); `next` in Stage 6b/6c and the handoff section, with two
  worked examples; two `## Critical Requirements` entries
- `agent-system/extensions/core/agents/reviser-agent.md` — `next` in both Stage 6 shapes (one
  worked example); `next` in the handoff section; a Check-7/`"revise"`-literal MUST NOT; Stage
  5a step 8 (tier preservation)
- `agent-system/extensions/core/context/contracts/route-verdict.md` — opening paragraph's
  no-producer claim corrected: plan-round emission is wired
- `agent-system/extensions/core/context/formats/return-metadata-file.md` — `### next (optional)`
  Producer paragraph corrected (names `planner-agent`/`reviser-agent` as live producers);
  Include-if clause widened to cover a `revise` round
- `agent-system/extensions/core/index-entries.json` — `line_count` regenerated for the five
  edited context/rule files (narrowly, via `--only`, never a whole-tree write)
- Deployed `.claude/**` tree — regenerated via `deploy-headless.sh` at phase close

## Decisions

- D1-D7 from the plan's own `## Decisions` section were followed as written; none required
  revisiting during implementation.
- Closed Phase 6 as `[COMPLETED WITH EXCLUSIONS]` rather than claiming an absolute
  `deploy-headless.sh exits 0`: it exited 3 on both redeploy attempts, due to one pre-existing,
  out-of-scope Gate 20 (`measure-eager-context.sh`) eager-load-total overage already documented
  by task 780's own summary before this task's dispatch began, touching none of this task's
  `file_scope`. See the plan's Phase 6 `#### Reasoned Exclusions` table for the full record.
- Treated the Phase 6 mid-dispatch `file_scope`-widening task as a confirmed no-op: re-measuring
  `specs/state.json` showed both target files already present in `file_scope`, added by
  `plan-file-scope-harvest.sh` at this plan's own creation-time postflight (commit `508c6459a`)
  — the plan's own D2 premise ("neither is in this task's file_scope") was accurate when
  drafted but stale by the time the plan was written to disk and postflight ran.

## Plan Deviations

- **Phase 6, task "Widen `file_scope`"** skipped: already satisfied by the plan-creation-time
  harvester (see Decisions above).
- **Phase 6, verification "`deploy-headless.sh` exits 0"** excluded: see the plan's Phase 6
  `#### Reasoned Exclusions` table (pre-existing Gate 20 eager-load overage, unrelated to this
  task's edits).

## Verification

- Build: N/A (meta task; no application build)
- Tests: All phase-scoped suite selections passed (14, 6, 7, 1+1, 3+1 across Phases 1-5; the
  28-suite union post-redeploy: 28 passed, 0 failed). `test-validate-return-meta.sh`: 69 -> 77
  passing. `test-validate-artifact.sh`: rose to 202 passing. All green, 0 failed throughout.
- Files verified: Yes — deployed tree confirmed to carry every source-store change
  (`**Plan Tier**` x5, `next` x16, `0 entry/entries corrected`)

## Impacts

- `planner-agent` and `reviser-agent` now size a plan to the task's stored research verdict and
  both end every plan round in a validated route verdict, closing the plan-side half of the
  orchestration route-verdict series. No orchestrator script yet branches on a stored plan
  verdict — that is `orchestrator_route_policy`'s scope, per this task's own Non-Goals.
- `validate-return-meta.sh` Check 7 now accepts a `reviser-agent` round's `next`, unblocking
  `reviser-agent`'s own half of the task's DONE WHEN bar without touching the independently
  load-bearing `"revise"` literal.
- A light-tier plan is now a real, validator-recognized option: a plan under the light tier's
  required-sections set and ~10KB size target validates clean, demonstrated directly with a
  484-byte purpose-built fixture.

## Follow-ups

- The pre-existing Gate 20 (`measure-eager-context.sh`) eager-load-total overage remains open,
  tracked separately per task 780's own summary — not this task's scope, and not newly
  introduced by it.
- `lint-agent-contracts.sh`'s Check C in-scope list names `core/agents/planner-agent.md` and
  `core/agents/reviser-agent.md` explicitly, but `suite_selection_select` does not return that
  suite for either path — a pre-existing selector gap, recorded in this task's `issues.jsonl`,
  not fixed here (out of scope per the plan's own Risks table).

## References

- Plan: `specs/779_planner_tiers_and_plan_verdict/plans/01_planner-tiers-plan-verdict.md`
- Research report: `specs/779_planner_tiers_and_plan_verdict/reports/01_planner-tiers-plan-verdict.md`
- Progress files: `specs/779_planner_tiers_and_plan_verdict/progress/phase-{1..6}-progress.json`
- Handoffs: `specs/779_planner_tiers_and_plan_verdict/handoffs/phase-{1..6}-handoff-*.md`

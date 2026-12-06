# Implementation Summary: Task #778

- **Task**: 778 - Every research round ends with a calibrated route verdict
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T00:00:00Z
- **Completed**: 2026-12-06T01:30:00Z
- **Effort**: ~2 hours
- **Dependencies**: Task 777 (route-verdict vocabulary/storage/validation contract) — COMPLETED
- **Artifacts**: plans/01_research-agents-route-verdict.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Authored a shared calibration rubric (`context/contracts/research-route-rubric.md`), fanned a
verbatim canonical paragraph plus a `next`-emission requirement across all 19 in-scope research
agents in the source store, added a strict presence check (Check 8) to
`validate-return-meta.sh`, added a matching static lint (Check Q) to `lint-agent-contracts.sh`,
covered both with fixtures, and redeployed. Every research agent now ends a completed round
(`status: "researched"`) by writing a calibrated route verdict — `needs_more_research`,
`implement_direct`, `light_plan`, `phased_plan`, or `divide` — into the `next` key of
`.return-meta.json`, which `validate-return-meta.sh` and `lint-agent-contracts.sh` both now
enforce.

## What Changed

- `agent-system/extensions/core/context/contracts/research-route-rubric.md` — new: the shared
  rubric (purpose, five signals, worked calibration examples per verdict value, scope/recorded
  exclusions, canonical agent-facing paragraph)
- `agent-system/extensions/core/index-entries.json` — new entry registering the rubric
  (`on_demand: true`, adds nothing to the eager-load gate)
- `agent-system/extensions/core/scripts/validate-return-meta.sh` — new Check 8: strict `next`
  presence requirement when `metadata.delegation_path[1] == "research"` and
  `status == "researched"`
- `agent-system/extensions/core/scripts/tests/test-validate-return-meta.sh` — five new appended
  fixture cases for Check 8 (presence FAIL, `partial`/`failed` non-gated passes, plan-round
  non-gated pass, deck-shaped structural-exclusion pass)
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` — new Check Q: static
  presence lint over the `*research*agent.md` population, deriving its population from the same
  glob Check N already enumerates, with `CHECK_Q_EXCLUDED_RELATIVE_PATHS` naming the two
  structural exclusions and a stale-exclusion guard
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` — seven new
  assertions for Check Q (positive FAIL, near-miss paraphrase FAIL, explicit PASS, exclusion
  skip/no-FAIL pair, fragment-missing)
- 19 research-agent definitions across `books`, `core`, `cslib` (two files), `epidemiology`,
  `formal` (four files), `latex`, `lean`, `nix`, `nvim`, `python`, `rust`, `typescript`, `typst`,
  `web`, and `z3` — each gained the verbatim canonical paragraph plus a `next`-emission
  requirement in its own metadata-writing stage and MUST-DO list
- A redeployed `.claude/**` tree reflecting all of the above

## Decisions

- The in-scope population is 19 of 21 `*research*agent.md` glob matches.
  `founder/agents/deck-research-agent.md` and `present/agents/slides-research-agent.md` are
  named, documented exclusions: their own `delegation_path[1]` is `deck`/`slides`, so neither
  validator check nor the lint ever gates on them, and a `next` either emitted would be rejected
  by the existing wrong-phase rule regardless.
- No grace mechanism was built. All 19 in-scope agents were updated in this same task, so a
  manifest-registered grace flag would ship with zero members and no reader.
- Check 8 is a new, separate check from the existing Check 7 (presence-guarded shape
  validation), keeping the new FAIL line independently greppable without disturbing Check 7's
  wrong-phase rule or Check 6's `partial_progress` probe.
- Check Q's population is derived from the same glob Check N's Net 3 already enumerates, never a
  second hand-curated array — a derived population cannot drift out of sync with itself.

## Plan Deviations

- None (implementation followed plan). Two minor documentation inaccuracies were worked around
  without altering scope: `lint-shellcheck.sh` actually lives at
  `.claude/scripts/lint/lint-shellcheck.sh`, not the bare path the plan's verification text
  names; `deploy-headless.sh` exits 3 (its own documented "landed, but a gate is red" path), not
  0, because of the one pre-existing gate-20 condition every phase's verification already
  treated baseline-relative.

## Verification

- Build: N/A (markdown/shell edits only)
- Tests: `test-validate-return-meta.sh` 69/0 (baseline 63/0); `test-lint-agent-contracts.sh`
  80/0 (baseline 73/0); `lint-agent-contracts.sh` 541/0/12-warnings (baseline 522/0/12-warnings);
  `generate-context-line-counts.sh --check` 606/606 exact; `verify-deploy.sh --only-gate 3,5,6`
  all PASS; `verify-deploy.sh --only-gate 20` baseline-relative PASS (75398 B, unchanged from the
  measured starting figure); `lint-shellcheck.sh` over all four edited shell scripts: no new
  findings. Population arithmetic confirmed: 21 glob matches, 19 carrying the anchor, exactly the
  2 recorded exclusions without it.
- Files verified: Yes

## Impacts

- Every research agent in this repository now emits a calibrated, validated route verdict on
  every completed round, closing the first half of the orchestration route-policy series this
  task is part of (research-round emission + enforcement). The orchestrator does not yet act on
  a verdict, and the plan-round half of the contract is untouched — both are later tasks in the
  same series, by design (non-goals).
- `orchestrate-cycle-postflight.sh`'s existing WORK (l) probe is unaffected: it filters to
  `partial_progress`-specific `[FAIL]` lines and never branches on `validate-return-meta.sh`'s
  aggregate exit code, so the new strict Check 8 carries no runtime blast radius for any
  in-flight dispatch today.

## Follow-ups

- A pre-existing, out-of-scope condition was discovered and recorded (not fixed): gate 20's
  eager-load total (75398 B) already exceeds its recorded baseline (72700 B) at this task's
  starting commit, and `test-verify-deploy-context-budget.sh` is not registered in
  `scripts/tests/known-failures.txt`, so it surfaces as a "NEW" failure under `run-all.sh`
  whenever this precondition holds. Recorded via `issue-record.sh`; re-deriving the gate-20
  baseline or registering this suite as a known, condition-gated failure is future work outside
  this task's scope.

## References

- Plan: `specs/778_research_agents_emit_route_verdict/plans/01_research-agents-route-verdict.md`
- Report: `specs/778_research_agents_emit_route_verdict/reports/01_research-agents-route-verdict.md`
- Issue log: `specs/778_research_agents_emit_route_verdict/issues.jsonl`

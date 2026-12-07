# Implementation Summary: Task #782

- **Task**: 782 - Task creation records an entry route estimate
- **Status**: [COMPLETED]
- **Started**: 2026-12-07T07:51:00Z
- **Completed**: 2026-12-07T12:10:00Z
- **Effort**: ~4.5 hours
- **Dependencies**: Task 780 (route policy consumption)
- **Artifacts**: plans/01_creation-entry-route-estimate.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`/task`, `/meta`, and `/spawn` now derive and record an initial creation-time route estimate on
each task they create, using a narrowed three-member creation vocabulary
(`implement_direct`/`light_plan`/`phased_plan`) layered on the existing `route_verdict` contract.
The landed orchestrator route policy (`apply_route_verdict_policy`) already consumed a
creation-time verdict with no phase gate; this task closed the one place it actively refused
one — a creation-time `implement_direct` — by giving it a real, non-report spec source (the
task's own description) with an explicit unvalidated-premise obligation.

## What Changed

- `agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh` — `ROUTE_VERDICT_CREATION_VALUES` (3-member narrowing), `is_route_verdict_creation_value`, a `creation` arm in `is_route_verdict_value_for_phase`.
- `agent-system/extensions/core/scripts/state-write.sh` — new `--route-verdict-creation=<json>` flag: lazy library source (never a fourth top-level `source`), payload validation, two named refusals (`needs_more_research`, `divide`), `$route_verdict`/`$route_verdict_history_entry` bindings via `--argjson`, a post-write recording assertion, and `--dry-run` support.
- `agent-system/extensions/core/commands/task.md` — Step 5.7 derivation + Step 6 write extension using the `$ARGS.named.*` safe-reference pattern.
- `agent-system/extensions/core/context/workflows/meta-interview.md` — Interview Stage 4.8, Stage 5's `Entry Route` column, and Prompt Mode's Step 4.6 mirror.
- `agent-system/extensions/core/agents/meta-builder-agent.md` — per-task write loop extended to read `entry_route_cells[task_idx]` and forward `--route-verdict-creation`.
- `agent-system/extensions/core/skills/skill-spawn/SKILL.md` — Stage 10.5 derivation + Stage 11 write extension (spawned children already start `researched`, so the estimate asks only about skipping straight to a plan tier or `implement_direct`).
- `agent-system/extensions/core/context/contracts/research-route-rubric.md` — `## Creation-Time Estimate` section and the `## Canonical Creation-Facing Paragraph`.
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — `dispatch_seq: 0` sentinel comment; `implement_direct` admission gate branches on `rphase == "creation"` with a distinct `implement_direct_no_spec_source` refusal; `route_spec_from_description` array, mutually exclusive with `route_spec_from_report` by construction; forwarding into `build_args`.
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — `--spec-from-description` flag, mutual-exclusion refusal with `--spec-from-report`, and the `## Spec (No Plan — Description)` composed section carrying the unvalidated-premise obligation.
- `agent-system/extensions/core/context/contracts/route-verdict.md`, `context/reference/state-management-schema.md`, `context/schemas/state-schema.json`, `docs/architecture/orchestrate-state-machine.md` — second-producer documentation (creation-time writer alongside the postflight one), the `dispatch_seq: 0` sentinel contract, and the two creation-specific admission outcomes.
- New test suite `agent-system/extensions/core/scripts/tests/test-state-write-route-verdict-creation.sh` (18 cases) plus new/extended cases in `test-route-verdict-vocabulary.sh` (+25), `test-orchestrate-cycle-plan.sh` (+19, Groups 51-52), `test-orchestrate-build-dispatch.sh` (+14, Group 30).
- `manifest.json`, `scripts/tests/suite-classification.data` — new suite registration.
- Incidental fixture fix: `scripts/tests/test-orchestrate-predispatch-review.sh` gained a `lib/route-verdict-vocabulary.sh` dependency declaration (newly mandatory given `state-write.sh`'s lazy-source change), landed via the `proposed_file_scope` widening + scoped follow-up commit mechanism since it was outside the task's originally declared `file_scope`.

## Decisions

- `$ARGS.named.route_verdict` / `$ARGS.named.route_verdict_history_entry` (never a bare `$route_verdict`) in every caller filter — the mechanism that lets `--route-verdict-creation` be passed-or-omitted per task without two filter-string variants; a bare reference would be a jq compile error when the flag is omitted.
- The `implement_direct` case arm in `apply_route_verdict_policy` sets `spec_from_report="true"` only when `rphase != "creation"` — this is what guarantees `route_spec_from_report` and `route_spec_from_description` are never both set for the same task, closing the mutual-exclusion requirement at the point of assignment rather than only at the forwarding site.
- 80 characters chosen as the creation-time admission gate's minimum substantive-description length (no existing codebase precedent; a plan-time choice, documented inline).
- The dry-run path for `--route-verdict-creation` runs its recording assertion against the staged preview (matching `--allocate-into`'s own established dry-run precedent), rather than skipping all assertions under `--dry-run` as a literal reading of the plan's checklist text might suggest.

## Plan Deviations

- Phase 3: reworded two "No AskUserQuestion" sentences in `meta-interview.md` to avoid the literal substring, because the plan's own verification is a literal `grep -c 'AskUserQuestion'` count-unchanged check and the substring appears even inside a negation.
- Phase 5: extended Phase 4's own Group 51 fixtures in place (adding once-only-consumption assertions) rather than hand-rolling a duplicate self-contained-spec fixture pair; added a new Group 52 for the code-claim fixture.
- Phase 6: closed `[COMPLETED WITH EXCLUSIONS]` rather than a literal 0-failures pass — `verify-deploy.sh`'s full (non-`--skip-slow`) gate set surfaces 2 pre-existing gate-8 failures (`test-lint-unit-integration-boundary.sh`'s 3 missing classification rows from unrelated prior tasks 770/776; `test-validate-handoff-location.sh`'s 4 failing cases), both confirmed via direct diff to be byte-identical to the plan's own starting commit `40e26e4cf` and therefore unrelated to this task. See the plan's Phase 6 `#### Reasoned Exclusions` table for the full evidence.

## Verification

- Build: N/A (no compiled artifact)
- Tests: `test-route-verdict-vocabulary.sh` 104/0 (baseline 79); `test-state-write-route-verdict-creation.sh` 18/0 (new); `test-orchestrate-cycle-plan.sh` 682/0 (baseline 663); `test-orchestrate-build-dispatch.sh` 327/0 (baseline 313); `test-orchestrate-triage-classify.sh` unchanged 92/0.
- Files verified: Yes — every phase's Selector-Driven Narrowed Pass reported 0 failed (modulo the Phase 6 exclusions above and two environment/baseline artifacts recorded via `issue-record.sh` in Phases 2-3: a `CORE_TEST_SUBJECT_MODE` env-var leakage artifact in `test-common-lib.sh`, and expected deploy-drift gate3/gate5 findings prior to Phase 6's redeploy).
- Redeploy: `deploy-headless.sh` exit 0, `RESULT=landed_verify_clean`. Gate 20 figures exact match to the recorded baselines (75545/75600 B eager total, 23020 B `orchestrate.md`, 29359/29500 B `skill-orchestrate/SKILL.md`) — Decision 7 (keeping `skill-orchestrate/SKILL.md` and the triage table out of scope) held throughout.

## Impacts

- A route verdict can now originate from three producers instead of one (postflight research/plan rounds, and task creation), all converging on the same `route_verdict_history` append-and-trim mechanism and the same orchestrator policy consumer.
- A creation-time `implement_direct` dispatch carries an explicit premise-re-validation obligation in its composed dispatch, so a wrong entry-estimate degrades to "the implementer checks the premises itself" rather than silently skipping research that was actually needed.
- The three creation sites share one centralizing, validated write primitive and one canonical creation-facing paragraph, reducing the risk of the three sites' guidance drifting apart over time.

## Follow-ups

- The `report` vs `research` `artifacts[].type` split at `skills/skill-spawn/SKILL.md:509` was identified at plan time as a pre-existing, system-wide inconsistency and deliberately left unfixed (recorded Non-Goal) — a `/spawn` child's accepted `implement_direct` already falls correctly to the description-as-spec path regardless, so the gap is benign for this task's purposes.
- Two pre-existing gate-8 failures (`test-lint-unit-integration-boundary.sh`'s missing classification rows; `test-validate-handoff-location.sh`'s 4 failing cases), both confirmed unrelated to this task via direct diff against the plan's starting commit, remain open for a future task to address — see the plan's Phase 6 Reasoned Exclusions table and the corresponding `issue-record.sh` entries in this task's `issues.jsonl`.

## References

- Plan: `specs/782_task_creation_entry_estimate/plans/01_creation-entry-route-estimate.md`
- Research report: `specs/782_task_creation_entry_estimate/reports/01_entry-route-estimate.md`
- Phase handoffs: `specs/782_task_creation_entry_estimate/handoffs/phase-{1..6}-handoff-*.md`
- Issue log: `specs/782_task_creation_entry_estimate/issues.jsonl`

# Implementation Summary: Task #771

- **Task**: 771 - Rule on code-reviewer-agent's tool contract, prose versus frontmatter
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T05:30:00Z
- **Completed**: 2026-12-06T06:20:00Z
- **Effort**: ~50 minutes
- **Dependencies**: None
- **Artifacts**: plans/01_tools-contract-ruling.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Implemented the plan's adopted ruling for `code-reviewer-agent.md`'s tool contract: narrowed the
frontmatter to match the documented body, rather than widening the body to match the inherited
default grant. Phase 1 added `tools: Read, Glob, Grep` to the agent's frontmatter, recorded the
ruling's rationale in the file itself, and reconciled two checklist items that implicitly
required a build/type-check execution surface the narrowed grant does not provide. Phase 2
redeployed the tree and confirmed the deployed mirror, the three deployed-vs-source drift gates,
and the agent-contracts lint all hold.

## What Changed

- `agent-system/extensions/core/agents/code-reviewer-agent.md` — added `tools: Read, Glob, Grep`
  to frontmatter; added a rationale note under `## Allowed Tools` citing the convergent
  read-only/console-only evidence (`scout-agent.md`, `git/commands/slice.md`,
  `lint-agent-contracts.sh`'s Check F); restated the two execution-requiring
  `### Standards Compliance` checklist items ("Build passes", "TypeScript strict mode compliant")
  as static reads with explicit hand-back language, instead of widening the grant to `Bash`.
- Deployed `.claude/` tree — regenerated via `deploy-headless.sh`; `.claude/agents/code-reviewer-agent.md`
  now byte-identical to the source-store copy.

## Decisions

- Adopted the narrowing ruling (frontmatter matches the documented three-tool contract) rather
  than widening the body to match the inherited broad default, per the plan.
- Reconciled the two build/type-check checklist items via static-read + explicit-hand-back
  phrasing rather than adding `Bash` to the grant — the widening path the ruling explicitly
  rejected, and unsupported by any of the four convergent read-only sources.
- The full-file sweep for residual execution-requiring instructions found none; the `## Context
  References` `@`-references and `## Return Format` console-only shape were confirmed consistent
  with the narrowed grant.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (markdown/meta task)
- Tests: Passed — `lint-agent-contracts.sh` held at the measured baseline (`Passed: 522,
  Warnings: 12, Failed: 0`); `verify-touched.sh` scoped check reported 2 passed, 0 failed,
  0 owed; `verify-deploy.sh --only-gate 3,5,13 --skip-unchanged` passed all three deployed-vs-source
  drift gates.
- Files verified: Yes — deployed mirror confirmed byte-identical to source store;
  `check-deploy-freshness.sh` reports no stale extension.

## Impacts

- `code-reviewer-agent.md`'s frontmatter and its own `## Allowed Tools` section now state the
  identical contract, closing the latent gap where the agent's declared grant silently exceeded
  its documented tool set.
- No caller of this agent is affected functionally: nothing currently dispatches it
  (`commands/review.md` dispatches `scout-agent`, not this agent; `extensions/git/commands/slice.md`
  cites it by name only, with no `Agent` grant), so the narrowing closes a latent gap rather than
  changing live behavior.

## Follow-ups

- Two observations recorded via `issue-record.sh` for this task, non-blocking:
  1. `test-lint-agent-contracts.sh` showed non-deterministic pass/fail counts across repeated
     runs during this dispatch, in fixtures unrelated to `code-reviewer-agent.md` — consistent
     with a pre-recorded memory finding of load-induced flakiness from concurrent `/orchestrate`
     sibling batches sharing this machine. An isolated run passed cleanly (73/0).
  2. `deploy-headless.sh`'s own internal fast-gate verify reported a `RESULT=landed_verify_red`
     finding on gate 20 ("orchestrator context budget lock": eager-load total 75013 B exceeds
     baseline 72700 B) — unrelated to this task's edit (`code-reviewer-agent.md` is not part of
     that eager-load set); attributed to concurrent sibling task edits in this shared batch
     cycle, not to this task's work.
- `meta-builder-agent.md`'s analogous frontmatter/body mismatch and `merge-sources/claudemd.md`'s
  stale `/review` routing row were deliberately left out of scope per the plan's Non-Goals.

## References

- Plan: `specs/771_code_reviewer_agent_tools_contract_ruling/plans/01_tools-contract-ruling.md`
- Report: `specs/771_code_reviewer_agent_tools_contract_ruling/reports/01_tools-contract-ruling.md`
- Agent file: `agent-system/extensions/core/agents/code-reviewer-agent.md`

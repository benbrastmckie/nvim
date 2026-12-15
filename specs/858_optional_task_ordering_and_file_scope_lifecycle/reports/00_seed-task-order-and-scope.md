# Seed: Let tasks be ordered by dependency or priority, and make file_scope start empty, fill in from research and planning, and change on revision

- **Task**: 858 - Let tasks be ordered by dependency or priority, and make file_scope start empty, fill in from research and planning, and change on revision
- **Started**: 2026-12-15T06:50:00Z
- **Completed**: 2026-12-15T07:40:00Z
- **Effort**: seed reading, not a full research round
- **Dependencies**: see the task's own entry
- **Sources/Inputs**:
  - `commands/task.md`, `commands/review.md`, `commands/revise.md`, `skills/skill-reviser/SKILL.md`, `skills/skill-fix-it/SKILL.md`, `skills/skill-spawn/SKILL.md`, `agents/spawn-agent.md`
  - `scripts/generate-task-order.sh`, `scripts/update-task-status.sh`, `scripts/plan-file-scope-harvest.sh`, `context/schemas/state-schema.json`
  - `context/patterns/batch-orchestration-guardrails.md`, "Absent file_scope Hazard"; `docs/reference/standards/multi-task-creation-standard.md` Component 4a
- **Artifacts**: this report
- **Standards**: report-format.md, task-creation-standard.md
- **Landing Target**: `commands/task.md`, `scripts/generate-task-order.sh`, `scripts/update-task-status.sh`, `skills/skill-reviser/SKILL.md`

This is a starting point for research, not a finding to rely on. Line numbers were read on 2026-12-14 and will have moved. Re-measure before planning.

## Executive Summary

- Most of the file-scope path exists. Research proposes, the plan harvest adds, and `/revise` re-harvests a revised plan.
- Three things are missing: creation surfaces that start empty, a way to narrow a scope, and any effect of a description-only revision.
- Priority is a valid field with no writer outside `/review` and almost no reader.
- An empty scope is nearly harmless today. The one effect is deliberate: two such tasks are not implemented together in one tree.

## Context & Scope

Where the operator's rule already holds and where it does not. All paths are under agent-system/extensions/core/ unless shown otherwise.

## Findings

### Priority

- The schema has critical, high, medium and low, and says absent means unranked, not low.
- `commands/review.md` (near line 292) calls `/task ... --priority={severity}`. A search finds no other `--priority` in the commands, skills or scripts, and `/task` step 2 strips only effort and task type, so the flag would fall into the description.
- `generate-todo.sh` and `generate-task-order.sh` contain no reference to priority.
- `roadmap-agent.md` states it never reads the field for batch order.
- `next_batch_command_and_priority_ranking` (open) will rank by it in the batch suggester, and asks how unset sorts against medium. Answer that once, here or there, and share it.

### File scope: who writes it

| Moment | Today |
|---|---|
| `/task` | Omits it; derives paths for the audit only |
| `/meta`, `/review`, `/fix-it`, `/spawn` | Derive paths; fix-it and spawn also use them for overlap edges. Confirm which ones store them |
| Research | `proposed_file_scope`, merged by union |
| Plan | `plan-file-scope-harvest.sh`, merged by union |
| `/revise` with a plan | Re-harvests, union only: "additive merge is safe even when a revision drops a phase's file mention" |
| `/revise` of a description | Nothing |

`update-task-status.sh` has `--file-scope-add`. No set, replace or remove form was found.

### What an empty scope does

`orchestrate-batch-admit.sh` defers an in-batch candidate with no scope at implementation (`absent_file_scope`), exempts research and plan, and only advises across batches. The guardrails file records two incidents behind this, one with eight implementers in one tree. Since research and planning fill the scope first, a task reaches implementation empty only when both were skipped or found nothing.

`validate-state.sh` Check 10 separates a missing key, a null and an empty array; null fails and the other two warn. If tasks are to start empty without noise, an empty array on a task that has no plan yet should not warn.

## Decisions

- Keep the in-batch guard. It delays, it does not fail, and it prevents real damage.
- Store an explicit empty array rather than leaving the key out.

## Recommendations

1. Reuse the pattern in `/task` step 5.5: derive paths for the audit and the overlap check, store none.
2. Keep the overlap-derived edges, and say in the edge's record that it came from an estimate.
3. Add a replace form for revision only, refused while the task is `implementing`, and log what was removed.
4. Add an order option to `generate-task-order.sh`; within a wave, list by priority, unranked after low or beside medium by the shared answer.
5. Rewrite Component 4a and the state rule so they teach the same thing.

## Risks & Mitigations

- A narrowed scope can drop a path already committed by an earlier phase. Compare with the task's commits before removing.
- `fix_file_scope_deletion_rename_derivation` reads member scopes to cut slices; emptier scopes at creation make its derivation matter more.

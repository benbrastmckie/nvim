# Seed: Add /promote: raise tasks, and the goals and milestones that hold them, to the level they merit, with reasons for what stays ahead

- **Task**: 859 - Add /promote: raise tasks, and the goals and milestones that hold them, to the level they merit, with reasons for what stays ahead
- **Started**: 2026-12-15T06:50:00Z
- **Completed**: 2026-12-15T07:40:00Z
- **Effort**: seed reading, not a full research round
- **Dependencies**: see the task's own entry
- **Sources/Inputs**:
  - `commands/roadmap.md`, `agents/roadmap-agent.md`, `skills/skill-roadmap/SKILL.md`, `scripts/generate-task-order.sh`, `scripts/lint/lint-roadmap-batch-proposals.sh` (by reference)
  - the open task `next_batch_command_and_priority_ranking`
- **Artifacts**: this report
- **Standards**: report-format.md, task-creation-standard.md
- **Landing Target**: `commands/promote.md`, `agents/roadmap-agent.md`, `skills/skill-roadmap/SKILL.md`, `merge-sources/claudemd.md`

This is a starting point for research, not a finding to rely on. Line numbers were read on 2026-12-14 and will have moved. Re-measure before planning.

## Executive Summary

- Order already exists at three levels: the position of a goal, of a milestone, and of a batch in its milestone.
- `roadmap-agent` already judges and writes that order, but writes straight away and explains afterwards.
- What is new is the target by number or description, the case for what stays ahead, and one approval before writing.
- Nothing in the command list is called promote today.

## Context & Scope

How `/promote` fits the roadmap machinery. All paths are under agent-system/extensions/core/.

## Findings

### What can be reused

- Writes go only through `state-write.sh`, edges only through `update-task-status.sh ... edge_only`, and the roadmap file only through `roadmap-integration.sh --regenerate`. The agent's MUST NOT list says so.
- A check already flags a milestone placed ahead of one it waits on (finding (i) of the batch lint).
- `generate-task-order.sh --dispatch-queue` prints dependency waves for machines.

### Membership

A task belongs to a milestone through `batches[].task_ids`. A goal names its milestones only when it is an object with `milestone_ids`; a goal may also be a bare string with no link. In that case `/promote` cannot derive which goal a milestone serves. It should say so and let the operator pick, not guess.

### A worked example

`/promote 60 "voice input"` where 60 waits on 55, milestone M2 is in progress and M1 has a higher-priority security task:

```
Target: task 60, in M4 (third of five), goal 3
Now:      M1, M2, M3, M4, M5
Proposed: M1, M2, M4, M3, M5     task 60: priority high

Still ahead, and why
  M1  security review        declared critical; everything releases through it
  M2  data store             under way: 2 of 4 tasks done; stopping now wastes that
  55  shared composer part   task 60 depends on it; promoted with it

Moves down: M3 (none of its tasks has started, none is ranked above 60)
Overrule any line, approve, or cancel.
```

### Against its neighbours

| Command | Question it answers |
|---|---|
| `/roadmap` | Is the whole plan still right? |
| `/promote` | This matters more now. Where should it go? |
| the planned next-batch command | What should I run next? |

## Decisions

- Not necessarily first: the agent must argue for what stays ahead, and the operator can overrule it.
- Order changes only. Status, holds and scope of work are untouched.

## Recommendations

1. Make it a mode of `roadmap-agent` in two steps: propose without writing, then apply the approved proposal.
2. Re-read state before applying and refuse if it changed since the proposal.
3. Accept the number forms `/orchestrate` accepts, with the same parser.
4. Record the reasons in the batch's `rationale`, so the next `/roadmap` pass does not undo the promotion.
5. When a task sits in no batch, offer to place it, as part of the same proposal.

## Risks & Mitigations

- A later full `/roadmap` pass may reorder again. The recorded reason is the mitigation; test it.
- Promoting everything means nothing is promoted. If most open work is already high, say so.

---
description: Fix a run's still-open items directly where possible, filing a task for anything that needs research first; see /fix-it to scan source FIX:/NOTE:/TODO:/QUESTION: comment tags instead
allowed-tools: Skill
argument-hint: "[free-text filter]"
---

# /fix Command

Gathers a run's still-open items from durable state (not just the current conversation, so it
also works from a fresh session), fixes and commits what can be fixed locally, files a task only
for an actionable cause that no open task covers, attaches the rest to the task that covers
them, and reports what happened and why. What counts as actionable, and what a fix or a task must
state, is `.claude/context/standards/cause-first-response.md`; the procedure is
`skills/skill-fix/SKILL.md` (GATHER, SORT, FIX-VERIFY-COMMIT, CREATE, REPORT).

**Not the same job as `/fix-it`**: `/fix-it` scans source-file comment tags
(`FIX:`/`NOTE:`/`TODO:`/`QUESTION:`) and creates tasks from them. `/fix` instead disposes of a
run's own open issues — the items an `/orchestrate` conclusion stage classified but did not act
on, plus anything else the current or a prior session reported as still open. The two names are
one token apart; each command's own description names the other so neither is picked by mistake.

## Arguments

- No args: gather and dispose of everything currently open.
- `[free-text filter]` — narrows the gathered set by substring match over each item's class and
  description before sorting (e.g. `/fix lint`, `/fix "status-script"`). Never a separate
  discovery path — the same GATHER step runs either way.

Typing `/fix` is itself the human approval for the direct fixes it makes; anything destructive or
outward-facing is still confirmed before it runs. A repeat run proposes nothing a prior run
already fixed or attached.

## Examples

```
# Dispose of everything currently open
/fix

# Narrow to items mentioning "lint"
/fix lint
```

## Execution

Invoke the skill with the provided arguments:

```
skill: skill-fix
args: $ARGUMENTS
```

---
description: Fix a run's still-open items directly where possible, filing a task for anything that needs research first; see /fix-it to scan source FIX:/NOTE:/TODO:/QUESTION: comment tags instead
allowed-tools: Skill
argument-hint: "[free-text filter]"
---

# /fix Command

Gathers a run's still-open items from durable state (not just the current conversation, so it
also works from a fresh session), sorts each one into fix-now / task / already-covered /
no-action, fixes and commits what can be fixed directly, files the rest as tasks through
`/task`'s own creation path, and reports what happened and why.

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

## What It Does

1. **GATHER** — re-derives the open-item set from durable state: the current conversation's own
   report (when this session also ran the triggering `/orchestrate` invocation), each touched
   task's `issues.jsonl` via the conclusion-stage aggregator, the invocation's
   `.return-meta-multi-*.json` when still present, and `conclusion_proposal_recorded` events.
   Anything a prior `/fix` run already closed (see the `tags.disposed_entry_ids` convention
   below) is filtered out here, so a repeat run never re-proposes the same disposed item.
2. **SORT** — classifies each gathered item as `fix_now`, `task`, `already_covered` (an open task
   already covers it — no duplicate filed), or `no_action`, each with one stated reason.
3. **FIX, VERIFY, COMMIT** — applies each `fix_now` item directly when its cause is established
   and the remedy is local and verifiable in one or two files, verifies it, commits it by
   explicit path, and records the disposing issue-log entry; dispatches
   `general-implementation-agent` instead when the fix's own scope is larger. A fix never
   weakens a check merely to make it pass.
4. **CREATE** — files a task for each `task` item through `/task`'s own creation path (backlog
   audit and landing-target gate included), in the repository that holds that item's own edit
   target.
5. **REPORT** — what was fixed (with its verification evidence and commit), what was filed (task
   numbers), and what was left and why.

Typing `/fix` is itself the human approval for the direct fixes it makes; anything destructive or
outward-facing is still confirmed before it runs. Files modified by another, still-live session
are left alone. Nothing is pushed and no pull request is opened.

## Idempotence

Each committed fix is closed out with a new `issue-record.sh` entry
(`--resolution fixed_inline --tags-json '{"disposed_entry_ids": ["<original entry_id(s)>"]}'`)
citing the item(s) it disposed of. A second `/fix` run over the same evidence filters these out
in GATHER and proposes nothing already closed.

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

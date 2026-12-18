---
name: skill-meta
description: Interactive system builder. Invoke for /meta command to create tasks for .claude/ system changes.
allowed-tools: Agent, AskUserQuestion, Bash, Edit, Read, Write
agent: meta-builder-agent
---

# Meta Skill

Runs the `/meta` interview in its own execution, dispatches `meta-builder-agent` to write the
confirmed tasks, and commits. It handles all three modes: interactive, prompt and analyze.

## Anti-Bypass Constraint

This skill and `meta-builder-agent` MUST NOT write to `.claude/` paths. `/meta` creates and
amends TASKS only, so the only valid write targets are under `specs/` (TODO.md, state.json,
task directories). The PostToolUse hook `validate-meta-write.sh` gives corrective context if a
bypass is attempted.

## Execution

### 1. Input Validation

Classify the mode and resolve the target root. `/meta` takes a free-form prompt and never a
task number, so `parse-command-args.sh` is not sourced here:

```bash
args="$ARGUMENTS"

# Global by default; --local is the only opt-out, with no interactive prompt.
GLOBAL_ROOT="${CLAUDE_AGENT_GLOBAL_ROOT:-$HOME/.config/nvim}"
local_mode="false"
if [[ "$args" =~ --local ]]; then
  local_mode="true"
fi
args=$(echo "$args" | sed 's/--local//g' | xargs)

# Classified after --local is stripped, so `/meta --local` is interactive, not a prompt.
if [ -z "$args" ]; then
  mode="interactive"
elif [ "$args" = "--analyze" ]; then
  mode="analyze"
else
  mode="prompt"
  prompt="$args"
fi

if [ "$local_mode" = "true" ]; then
  target_root="$(git rev-parse --show-toplevel)"
  mode_target="local"
else
  target_root="$GLOBAL_ROOT"
  mode_target="global"
fi
```

### 2. Run the Interview (Pre-Delegation — `AskUserQuestion` Runs Here)

`AskUserQuestion` is withheld from every dispatched subagent (see
`agent-frontmatter-standard.md`'s "Tool Withholding from Dispatched Subagents" section), so
every user choice is collected here, before Section 4 dispatches the agent.

Read `agent-system/extensions/core/context/workflows/meta-interview.md` and execute it inline
for the resolved `mode`:

- **`mode=interactive`**: the "Interactive Mode: Interview Stages 0-5" section in full, using
  `AskUserQuestion` for every question it specifies. The topic picker has no Skip option, the
  Stage 5 `ReviewAndConfirm` gate is mandatory, and a dependency-validation failure re-prompts.
- **`mode=prompt`**: the "Prompt Mode: Clarification and Confirmation" section (Steps 1-5),
  using `AskUserQuestion` for Step 4's clarification and Step 5's confirmation.
- **`mode=analyze`**: nothing is collected.

Stop here and dispatch nothing when the user cancels at the confirmation, or when every row of
the confirmed table amends an open task. Return the shape under Section 5.

### 3. Context Preparation

Build the delegation context from the answers Section 2 collected. This is the one input shape
`meta-builder-agent` accepts; `analyze` mode omits `collected_answers`:

```json
{
  "session_id": "sess_{timestamp}_{random}",
  "delegation_depth": 1,
  "delegation_path": ["orchestrator", "meta", "skill-meta"],
  "timeout": 7200,
  "mode": "interactive|prompt|analyze",
  "prompt": "{user prompt if mode=prompt, null otherwise}",
  "mode_target": "global|local",
  "target_root": "{resolved absolute path}",
  "collected_answers": {
    "confirmed": "true, set only after the user confirmed at Stage 5 / Step 5",
    "domain": "what the batch is for, from the interview",
    "batch_topic": "Stage 4.5's topic",
    "task_list": "[] the create rows of the confirmed table, each with title and description",
    "dependency_map": "{} task index -> [dependency indices]",
    "external_dependencies": "{} task index -> [existing task numbers]",
    "dependency_rationale": "{} task index -> {dep_idx or existing_task_num: {kind, consumes}}",
    "file_scope_per_task": "{} Component 4a footprint capture",
    "backlog_audit_result": "NDJSON from Stage 4.6 / Step 4.5, forwarded verbatim",
    "entry_route_cells": "{} task index -> creation-time route verdict object, absent for start at research",
    "milestone_cells": "{} task index -> milestone id plus evidence line, or the `none` disposition; absent on a store with no milestone layer"
  }
}
```

### 4. Invoke Subagent

Use the **Agent** tool (not Skill: agents live in `.claude/agents/`):

```
Tool: Agent
Parameters:
  - subagent_type: "meta-builder-agent"
  - prompt: [mode, prompt if provided, the delegation context, and the path instruction below]
  - description: "Execute meta building in {mode} mode"
```

The prompt MUST state that every task-directory path is written as `{target_root}/specs/...`
or as an absolute path, never as a bare `specs/...` path: Write/Edit path resolution ignores
shell cwd. The agent also refuses to run when `target_root` is absent.

### 5. Return

Return the agent's JSON to the caller unchanged. When Section 2 stopped before dispatch, return
this shape, with `"status": "amended"` and a summary naming the amended tasks when every row
amended:

```json
{
  "status": "cancelled",
  "summary": "User cancelled task creation at confirmation stage. No tasks created.",
  "artifacts": [],
  "metadata": {
    "session_id": "sess_1736700000_def456",
    "agent_type": "meta-builder-agent",
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "meta", "meta-builder-agent"],
    "mode": "interactive",
    "cancelled": true
  },
  "next_steps": "Run /meta again when ready to create tasks"
}
```

## Error Handling

- **Malformed arguments**: return `failed` immediately.
- **Subagent error**: pass the subagent's error return through verbatim.
- **Timeout** (7200s): return `partial`.

## MUST NOT (Postflight Boundary)

After the agent returns, this skill MUST NOT:

1. **Edit .claude/ files**
2. **Create task directories**
3. **Run analysis commands**
4. **Write documentation**
5. **Use AskUserQuestion**. The boundary covers only what follows the agent's return; Section 2
   calls it before the dispatch.

The postflight phase is LIMITED TO reading the agent return and the git commit below.

### Postflight Git Commit

If the agent return indicates tasks were created, commit at `target_root` through
`git-commit-scoped.sh`, invoked at `target_root`'s own path so that it derives its project root
from there. In local mode `target_root` takes the place of `$GLOBAL_ROOT`:

```bash
GLOBAL_ROOT="${CLAUDE_AGENT_GLOBAL_ROOT:-$HOME/.config/nvim}"
commit_paths=(specs/TODO.md specs/state.json)
# The first created task's own .return-meta.json, as one explicit file and only when it exists:
# without it the file strands as an untracked directory holding one file.
[ -f "${GLOBAL_ROOT}/specs/{NNN}_{slug}/.return-meta.json" ] && \
  commit_paths+=("specs/{NNN}_{slug}/.return-meta.json")
bash "${GLOBAL_ROOT}/.claude/scripts/git-commit-scoped.sh" \
  --message "task {N}: create {title}" \
  --session "${session_id}" \
  --honest-index-rows {N} \
  --task {N} \
  -- "${commit_paths[@]}"
```

Reference: @.claude/context/standards/postflight-tool-restrictions.md

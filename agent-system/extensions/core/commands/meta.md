---
description: Interactive system builder that creates TASKS for agent architecture changes (never implements directly)
allowed-tools: Skill
argument-hint: "[PROMPT] | --analyze | --local"
model: opus
---

# /meta Command

Delegates to `skill-meta`, which creates or amends TASKS for agent-system changes. This command
never implements a change itself. It is the reference implementation of
`.claude/docs/reference/standards/multi-task-creation-standard.md`.

## Arguments

- No args: interactive interview
- `PROMPT`: direct analysis of a change request (abbreviated flow), e.g.
  `/meta "add a new command for exporting logs"`
- `--analyze`: read-only inventory of the existing system with recommendations; no task created
- `--local`: create tasks in the current repo's `specs/` instead of the global target (see
  "Target Resolution"). Composable with `PROMPT` or with no other args.

## Constraints

**FORBIDDEN** - This command MUST NOT:
- Directly create commands, skills, rules, or context files
- Directly modify CLAUDE.md or README.md
- Create or amend any task without explicit user confirmation
- Write any files outside specs/

## Anti-Bypass Constraint

`/meta` and the skill and agent it delegates to MUST NOT create or modify any file under
`.claude/` (or any `CLAUDE.md`) with Write or Edit. Changes to those files happen through the
task lifecycle that `/meta` only starts. The PostToolUse hook `validate-meta-write.sh` gives
corrective context when a bypass is attempted.

## Execution

### 1. Delegate to Skill

Invoke `skill-meta` through the Skill tool with the arguments as given. The skill detects the
mode, runs the interview and its confirmation, dispatches `meta-builder-agent`, and commits.

### 2. Present Results

Display what the skill returned: the created and amended tasks with next steps, the analysis
inventory and recommendations, or an acknowledgement that the user cancelled.

## Target Resolution

`/meta` is global by default: tasks are written to
`GLOBAL_ROOT="${CLAUDE_AGENT_GLOBAL_ROOT:-$HOME/.config/nvim}"`, not necessarily the repository
the session is in, and `--local` is the only opt-out. `skill-meta` Section 1 resolves it and
passes it on as `target_root`.

- **Shell and Lua defaults are not coupled.** `CLAUDE_AGENT_GLOBAL_ROOT` (shell, read here) and
  `global_source_dir` (Lua, read by the `<leader>al` loader) share the `~/.config/nvim` default
  by convention only. If one is customized, the other must be changed by hand.
- **Settings dependency.** Global-mode writes need `Write`/`Edit` to be unscoped in the
  invoking session's effective `settings.json`. A project that scopes `Write` more tightly adds
  the global root to its allowed paths or uses `--local`.

## Source Store

A task that targets an agent-system change edits the source store, never `.claude/`; the rule
is `.claude/rules/source-store-deploy-boundary.md`. That rule loads in every session, so a task
description does not paste it.

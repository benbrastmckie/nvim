# Component Selection Guide

This guide helps you decide which component type to create when adding new capabilities to the agent system.

---

## Overview: Three-Layer Architecture

The system uses a three-layer architecture — Commands (user-facing entry points), Skills
(routing and input validation), and Agents (the execution layer that does the actual work) —
each with distinct responsibilities. See
[`architecture/system-overview.md`'s Three-Layer Architecture section](../architecture/system-overview.md#three-layer-architecture)
for the full explanation; this guide focuses on which component to create, not how the layers
work.

### Quick Summary

| Component | Location | Purpose | User-Facing? |
|-----------|----------|---------|--------------|
| Command | `.claude/commands/` | User invocation point | Yes |
| Skill | `.claude/skills/skill-*/SKILL.md` | Routing and validation | No |
| Agent | `.claude/agents/*.md` | Execution and artifact creation | No |

---

## Decision Tree

Use this decision tree to determine which component(s) to create:

```
START: What capability do you need?
    |
    |-- User needs to invoke via slash command?
    |       |
    |       YES --> Create Command (Layer 1)
    |                   |
    |                   |-- Does it need specialized execution logic?
    |                           |
    |                           YES --> Also create Skill + Agent (Layers 2-3)
    |                           |
    |                           NO --> Command can delegate to existing skill
    |
    |-- Adding new language/domain support?
    |       |
    |       YES --> Create Skill + Agent pair (Layers 2-3)
    |               (Commands already exist for standard workflows)
    |
    |-- Need reusable execution logic?
            |
            YES --> Create Agent only (Layer 3)
                    (Existing skills can invoke it)
```

### Practical Decision Questions

Answer these questions to determine what to create:

1. **"Can users type something to trigger this?"**
   - Yes -> You need a Command
   - No -> Skip to question 2

2. **"Does this need different handling based on task language?"**
   - Yes -> You need a Skill (for routing logic)
   - No -> Skip to question 3

3. **"Does this need to execute multi-step work and create artifacts?"**
   - Yes -> You need an Agent
   - No -> Existing components may suffice

---

## When to Create Each Component

### Create a Command When...

You need a new user-invocable operation that does not exist yet.

**Good candidates**:
- New workflow operations (like the `/analyze` command, or a not-yet-built migration-style
  operation named when it is actually created)
- Operations that span multiple tasks
- User-facing utilities

**Examples**:
| Command | Purpose |
|---------|---------|
| `/task` | Create, manage, sync tasks |
| `/orchestrate` | Drive a task through its full research -> plan -> implement -> complete lifecycle |
| `/review` | Analyze codebase |

**Do NOT create a command when**:
- You are just adding a new language variant (create skill + agent instead)
- The operation already exists (extend existing command)
- It is an internal-only capability (create skill/agent only)

### Create a Skill When...

You need to add routing logic or input validation for execution.

**Good candidates**:
- New language support (e.g., `skill-rust-research`)
- Specialized domain handling (e.g., `skill-database-implementation`)
- Thin wrapper for delegation with validation

**Examples**:
| Skill | Purpose |
|-------|---------|
| `skill-{domain}-research` | Domain-specific research via web search |
| `skill-reviser` | Plan revision with research synthesis |
| `skill-status-sync` | Atomic multi-file status updates |

**Do NOT create a skill when**:
- The execution is simple (no validation needed)
- An existing skill already handles your use case
- You need only an agent (skills require corresponding agents)

### Create an Agent When...

You need to implement actual execution logic that creates artifacts.

**Good candidates**:
- Full research workflows for a new domain
- Implementation workflows for a new language
- Complex multi-step execution with artifact creation

**Examples**:
| Agent | Purpose |
|-------|---------|
| `{domain}-research-agent` | Domain-specific research via web search |
| `general-implementation-agent` | General file implementation |
| `planner-agent` | Implementation plan creation |

**Do NOT create an agent when**:
- The execution is trivial (embed in skill)
- An existing agent can be extended
- No artifacts are created

---

## Component Combinations

Most capabilities require multiple components working together:

### Common Patterns

**Pattern 1: New User Workflow**
```
/analyze command
    |
    v
skill-analyzer (new)
    |
    v
general-analysis-agent (new)
```
Creates: Command + Skill + Agent

**Pattern 2: New Language Support**
```
/orchestrate --research (existing)
    |
    v
skill-rust-research (new)
    |
    v
rust-research-agent (new)
```
Creates: Skill + Agent (command exists)

**Pattern 3: New Domain Agent**
```
/orchestrate --implement (existing)
    |
    v
skill-orchestrate's dispatch (existing) -- routing_agents.implement.{type} in your manifest
    |
    v
database-implementation-agent (new)
```
Creates: Agent only (manifest's `routing_agents.implement.{type}` entry routes to it)

---

## Component Responsibilities

### Commands

**MUST DO**:
- Parse and validate `$ARGUMENTS`
- Provide clear usage documentation
- Specify target skill/agent in frontmatter
- Include examples

**MUST NOT**:
- Execute complex logic
- Create artifacts directly
- Access external systems
- Exceed 300 lines

### Skills

**MUST DO**:
- Validate inputs before delegation
- Prepare delegation context
- Route to appropriate agent
- Validate agent returns

**MUST NOT**:
- Load heavy context (use `context: fork`)
- Execute implementation logic
- Create artifacts (delegate to agent)
- Skip return validation

### Agents

**MUST DO**:
- Load required context on-demand
- Execute full workflow
- Create artifacts in proper locations
- Return standardized JSON format
- Include session_id in metadata

**MUST NOT**:
- Be invoked directly by users
- Skip return format requirements
- Create artifacts without verification
- Ignore error handling

---

## File Location Reference

```
.claude/
├── commands/                    # Layer 1: User commands
│   └── {command-name}.md
├── skills/                      # Layer 2: Execution skills
│   └── skill-{name}/
│       └── SKILL.md
└── agents/                      # Layer 3: Execution agents
    └── {name}-agent.md
```

### Naming Conventions

| Component | Pattern | Example |
|-----------|---------|---------|
| Command | `{verb}.md` | `research.md`, `implement.md` |
| Skill | `skill-{purpose}/SKILL.md` | `skill-python-research/SKILL.md` |
| Agent | `{domain}-{purpose}-agent.md` | `python-research-agent.md` |

---

## Current Inventory

### Commands (partial list; not exhaustive)

| Command | Skill(s) Used |
|---------|---------------|
| /task | skill-status-sync |
| /orchestrate | skill-orchestrate (dispatches general-research-agent/planner-agent/general-implementation-agent directly, or extension skills when loaded) |
| /revise | skill-reviser |
| /review | (direct execution) |
| /todo | (direct execution) |
| /meta | skill-meta |

**Note**: Additional skills (latex, typst, filetypes) available via extensions.

### Skills (Core)

| Skill | Agent |
|-------|-------|
| skill-orchestrate | (autonomous loop; dispatches general-research-agent/planner-agent/general-implementation-agent directly) |
| skill-status-sync | (direct execution) |
| skill-git-workflow | (direct execution) |
| skill-reviser | reviser-agent |
| skill-spawn | spawn-agent |
| skill-meta | meta-builder-agent |

**Note**: Additional skills (latex, typst, filetypes) available via extensions.

### Agents (Core)

| Agent | Purpose |
|-------|---------|
| general-research-agent | General web/codebase research |
| planner-agent | Implementation planning |
| general-implementation-agent | General file implementation |
| meta-builder-agent | System building and task creation |

**Note**: Additional agents (latex, typst, filetypes) available via extensions.

---

## Examples

### Example 1: Adding Rust Support

**Goal**: Support Rust tasks with task-type-specific tooling

**Components needed**:
1. `skill-rust-research/SKILL.md` - Routes Rust tasks to Rust agent
2. `rust-research-agent.md` - Uses Rust-specific tools

**No command needed** - existing `/orchestrate` routes by language

### Example 2: Adding Code Review Command

**Goal**: a hypothetical `/review-pr` command for PR reviews -- illustrative only, never built

**Components needed**:
1. `review-pr.md` command - User entry point
2. `skill-pr-reviewer/SKILL.md` - Validation and delegation
3. `pr-review-agent.md` - GitHub API integration, artifact creation

### Example 3: Adding Git Integration

**Goal**: Consistent git commits across all workflows

**Components needed**:
1. `skill-git-workflow/SKILL.md` - Commit creation skill

**No agent needed** - skill handles direct execution

---

## Anti-Patterns

### 1. Overloaded Commands

**Wrong**: Command file >300 lines with embedded logic
```markdown
# SLASHmega-command
## This command does everything
[500 lines of logic]
```

**Right**: Command delegates to skill/agent
```markdown
---
agent: orchestrator
routing:
  default: skill-mega
---
# SLASHmega-command
Brief description and usage only.
```

### 2. Skills Without Agents

**Wrong**: Skill contains full execution logic
```markdown
# skill-processor
[300 lines of processing logic, artifact creation]
```

**Right**: Skill delegates to agent
```markdown
---
context: fork
agent: processor-agent
---
# skill-processor
Validation and delegation only.
```

### 3. Agent Without Return Format

**Wrong**: Agent returns plain text
```
Research completed successfully. Found 5 patterns.
```

**Right**: Agent returns structured JSON
```json
{
  "status": "completed",
  "summary": "Found 5 patterns",
  "artifacts": [...],
  "metadata": {...}
}
```

---

## Related Documentation

- [Creating Commands](creating-commands.md) - Command creation guide
- [Creating Skills](creating-skills.md) - Skill creation guide
- [Creating Agents](creating-agents.md) - Agent creation guide
- [Integration Examples](../examples/research-flow-example.md) - End-to-end flow example

---

**Document Version**: 1.0
**Created**: 2026-01-12
**Maintained By**: Development Team

# Creating Extensions Guide

[Back to Docs](../docs-README.md) | [Extension System](../architecture/extension-system.md) | [Adding Domains](adding-domains.md)

Step-by-step guide for creating a new domain extension for the .claude/ system.

---

## Overview

Extensions are self-contained packages that add domain-specific support (agents, skills, rules, context) to the .claude/ system. Extensions can be loaded/unloaded via the [extension picker](../../../README.md) without modifying core files. Extensions can optionally declare dependencies on other extensions for shared resources.

**When to Create an Extension**:
- Adding support for a new language/framework (Rust, React, Go)
- Adding support for a specialized tool (Lean, Solver, Typst)
- Creating portable domain knowledge that can be shared across projects

---

## Quick Start

### 1. Create Extension Directory

```bash
mkdir -p agent-system/extensions/your-domain/{agents,skills,rules,context/project/your-domain}
```

### 2. Create Required Files

```bash
# Required files
touch agent-system/extensions/your-domain/manifest.json
touch agent-system/extensions/your-domain/EXTENSION.md
touch agent-system/extensions/your-domain/README.md

# Optional but recommended
touch agent-system/extensions/your-domain/index-entries.json
```

If `index-entries.json` was created above, also register its path as a new literal member in
`scripts/lib/engine-written-state-paths-lib.sh`'s `engine_written_state_paths()` function (see
the `index-entries.json` section below for why this one-time registration is owed).

### 3. Populate Files

Follow the templates below for each file type.

---

## File Templates

### manifest.json (Required)

```json
{
  "name": "your-domain",
  "version": "1.0.0",
  "description": "Your domain description for picker display",
  "task_type": "your-domain",
  "dependencies": [],
  "provides": {
    "agents": [
      "your-domain-research-agent.md",
      "your-domain-implementation-agent.md"
    ],
    "skills": [
      "skill-your-domain-research",
      "skill-your-domain-implementation"
    ],
    "commands": [],
    "rules": [
      "your-domain.md"
    ],
    "context": [
      "project/your-domain"
    ],
    "scripts": [],
    "hooks": [],
    "docs": [],
    "templates": [],
    "systemd": [],
    "root_files": [],
    "data": []
  },
  "routing": {
    "research": {
      "your-domain": "skill-your-domain-research"
    },
    "implement": {
      "your-domain": "skill-your-domain-implement"
    }
  },
  "merge_targets": {
    "claudemd": {
      "source": "EXTENSION.md",
      "target": ".claude/CLAUDE.md",
      "section_id": "extension_your_domain"
    },
    "index": {
      "source": "index-entries.json",
      "target": ".claude/context/index.json"
    }
  }
}
```

**On `mcp_servers`**: omit it. It is inert -- not consumed by the loader -- and a template that
included it would only invite a copy-paste author to reproduce a dead field. If your extension
uses an MCP server, register it in user-scope `~/.claude.json` (host-level activation block or a
`core/scripts/` setup script) and grant its tools in your `settings-fragment.json`'s
`permissions.allow`. See [MCP Server Ownership](../../context/patterns/mcp-server-ownership.md).

**Field Reference**:

| Field | Required | Description |
|-------|----------|-------------|
| `name` | Yes | Extension name (matches directory name) |
| `version` | Yes | Semantic version for update tracking |
| `description` | Yes | Shown in picker UI |
| `task_type` | No | Language code for orchestrator routing (omit for resource-only extensions) |
| `dependencies` | No | Extensions that must load first (auto-loaded silently) |
| `provides` | Yes | Lists all files/directories provided |
| `merge_targets` | Yes | Defines CLAUDE.md and index.json merging |
| `mcp_servers` | No | Inert -- not consumed by the loader; MCP servers are registered in user-scope `~/.claude.json`, never via a manifest field. See [MCP Server Ownership](../../context/patterns/mcp-server-ownership.md). |

For the complete manifest schema with all field descriptions and examples, see [Extension System Architecture](../architecture/extension-system.md#manifest-schema).

**`provides.scripts` is a hand-maintained explicit list -- it does NOT behave like
`index-entries.json`.** `index-entries.json` is a wholesale-directory convention: every file
under `context/` is discovered and indexed without a per-file declaration (see
`check-extension-docs.sh`'s Rule S / `check_deployed_index_orphans`). `provides.scripts` is the
opposite: every file under `scripts/`, **including a new `scripts/tests/test-*.sh` suite**,
needs its own explicit entry in this array before it will ever deploy. `tests/run-all.sh`
discovers test suites by filesystem glob and needs no manifest registration at all to RUN a
suite locally -- which is exactly what makes a missing `provides.scripts` entry invisible at
authoring time: the suite runs fine in the source store, passes every local check, and only
`check-extension-docs.sh`'s Rule Q (`check_undeclared_scripts`, disk-driven: it walks the
tracked `scripts/` tree and flags anything `provides.scripts` does not name) ever catches the
gap -- and only on a lint run, not at authoring time. The one-command repair is
`bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --write` (`--check` to report
only): it derives `provides.scripts` from the tracked `scripts/` tree the same way
`generate-context-line-counts.sh --write` derives `line_count` from `wc -l`, inserting each
missing entry at its locally alphabetical position without touching anything else in the
manifest. Run it (or at minimum `--check`) after adding any new script or test suite.

**The same disk-driven authoring-time gap is WORSE, not better, for `provides.agents`,
`provides.commands`, and `provides.context`: there is no Rule-Q equivalent for any of them at
all.** The orphan checks (Rules J/K/L, `check_flat_category_orphans` / `check_context_orphans`)
are DEPLOYED-FILE-driven: they walk `.claude/agents/`, `.claude/commands/`, `.claude/context/`
in the deployed tree and flag a deployed file with no declaring manifest entry. A file that is
never declared in `provides.agents`/`provides.commands`/`provides.context` in the first place
never deploys at all, so it never appears in the deployed tree for an orphan check to find --
these checks are structurally blind to exactly the failure mode that matters here. A new agent,
command, or context file that is authored but never added to its manifest's `provides.*` array
therefore silently never deploys, with no `fail()` anywhere in the lifecycle, and no existing
automated check will ever surface it. Closing this gap for good is a separate, larger follow-up
(each category needs its own new Rule, not a fix to an existing one) and is not addressed here;
this paragraph exists so a future reader does not assume `provides.scripts`'s situation is the
worst case.

### EXTENSION.md (Required)

Content included in CLAUDE.md via `generate_claudemd()` when loaded:

```markdown
## Your Domain Extension

This project includes [Your Domain] support via the your-domain extension.

### Language Routing

| Task Type | Research Tools | Implementation Tools |
|----------|----------------|---------------------|
| `your-domain` | WebSearch, WebFetch, Read | Read, Write, Edit, Bash (your-tool) |

### Skill-Agent Mapping

| Skill | Agent | Purpose |
|-------|-------|---------|
| skill-your-domain-research | your-domain-research-agent | [Your Domain] research |
| skill-your-domain-implementation | your-domain-implementation-agent | [Your Domain] implementation |

### Quick Reference

- Feature 1: Description or keymap
- Feature 2: Description or keymap
- Common pattern: Example usage
```

### README.md (Required)

Every extension must provide a `README.md` file in its root directory. This is the user-facing overview of the extension, distinct from `EXTENSION.md` (which is included in `.claude/CLAUDE.md` via `generate_claudemd()` when the extension is loaded).

Start from the canonical template: `.claude/templates/extension-readme-template.md`.

The template includes a **section-applicability matrix** that distinguishes simple extensions (latex, python, typst, solver) from complex extensions (filetypes, lean, formal, nix, web, epidemiology). Simple extensions omit sections they do not need (MCP Setup, Workflow diagram, Output Artifacts) and produce README files under ~120 lines. Complex extensions use the full structure.

**Required sections for all extensions**:
- Overview (with a task type / command table)
- Installation
- Skill-Agent Mapping
- Language Routing
- References (optional but encouraged)

**Required sections for complex extensions**:
- MCP Tool Setup (if the extension configures MCP servers)
- Commands (if the extension provides commands)
- Architecture tree
- Workflow diagram
- Output Artifacts
- Key Patterns
- Tool Dependencies

The doc-lint script at `.claude/scripts/check-extension-docs.sh` flags missing `README.md` files during verification.

### index-entries.json (Recommended)

Context file metadata for agent discovery:

```json
{
  "entries": [
    {
      "path": "context/project/your-domain/README.md",
      "description": "Overview of your domain context",
      "tags": ["your-domain", "overview"],
      "load_when": {
        "task_types": ["your-domain"],
        "agents": ["your-domain-research-agent", "your-domain-implementation-agent"]
      }
    },
    {
      "path": "context/project/your-domain/patterns/common-pattern.md",
      "description": "Common implementation patterns",
      "tags": ["your-domain", "patterns"],
      "load_when": {
        "task_types": ["your-domain"],
        "agents": ["your-domain-implementation-agent"]
      }
    },
    {
      "path": "context/project/your-domain/standards/style-guide.md",
      "description": "Coding style conventions",
      "tags": ["your-domain", "style"],
      "load_when": {
        "task_types": ["your-domain"],
        "agents": ["your-domain-implementation-agent"]
      }
    }
  ]
}
```

**New-extension registration obligation**: a new extension's `index-entries.json` path
(`agent-system/extensions/your-domain/index-entries.json`) must also be registered as a literal
member in `scripts/lib/engine-written-state-paths-lib.sh`'s `engine_written_state_paths()`
function. Without that registration, the repo-wide `line_count` regeneration that
`generate-context-line-counts.sh --write` runs before every deploy produces a path the
Containment sites (`git-commit-phase.sh`, `git-commit-scoped.sh`,
`orchestrate-cycle-postflight.sh`) all drop as a scope excursion, because none of them recognizes
it as engine-written state on behalf of every task. See that library's own header for the full
admission-bar reasoning; the fix is a one-line addition to its literal member list, not a new
mechanism.

---

## Resource-Only Extensions

Extensions that provide only shared context (no agents, skills, commands, or routing) are called resource-only extensions. They exist to share resources between other extensions.

**Example**: The `slidev` extension provides Slidev animation patterns and CSS style presets consumed by `founder` and `present`:

```json
{
  "name": "slidev",
  "version": "1.0.0",
  "description": "Shared Slidev animation patterns and CSS style presets",
  "dependencies": [],
  "provides": {
    "agents": [], "skills": [], "commands": [],
    "rules": [], "context": ["project/slidev"],
    "scripts": [], "hooks": []
  },
  "merge_targets": {
    "index": { "source": "index-entries.json", "target": ".claude/context/index.json" }
  }
}
```

Consuming extensions declare the dependency: `"dependencies": ["slidev"]`. When founder or present is loaded, slidev is auto-loaded first if not already present.

**Key characteristics**:
- No `task_type` field (no routing)
- No `EXTENSION.md` or `claudemd` merge target (nothing included in CLAUDE.md)
- Only `provides.context` populated
- Loaded automatically as a dependency, not typically selected directly

For complete resource-only extension patterns, see [Extension System Architecture](../architecture/extension-system.md).

---

## Creating Agents

### Research Agent

Create `agents/your-domain-research-agent.md`:

```markdown
---
name: your-domain-research-agent
description: Research [Your Domain] tasks
model: opus
---

# Your Domain Research Agent

## Overview

Research agent for [Your Domain] tasks. Invoked by `skill-your-domain-research` via the orchestrator when task language is "your-domain".

## Context References

Load these on-demand using @-references:

**Always Load**:
- `@.claude/context/project/your-domain/README.md`
- `@.claude/context/project/your-domain/domain/overview.md`

**Load for Specific Topics**:
- `@.claude/context/project/your-domain/tools/tool-guide.md` - When researching tool usage
- `@.claude/context/project/your-domain/patterns/*.md` - When researching patterns

## Research Strategy

1. **Codebase Search**: Check local files for existing patterns
2. **Documentation**: Search official documentation
3. **Best Practices**: Find recommended approaches
4. **Implementation Options**: Identify viable solutions

## Execution Flow

### Stage 0: Initialize Early Metadata
Create metadata file before substantive work for recovery.

### Stage 1: Parse Delegation Context
Extract task_number, task_name, focus from input.

### Stage 2: Determine Search Strategy
Plan search based on task description and focus.

### Stage 3: Execute Searches
Run Grep/Glob for codebase, WebSearch for external resources.

### Stage 4: Synthesize Findings
Compile discoveries into coherent recommendations.

### Stage 5: Create Research Report
Write report to `specs/{NNN}_{SLUG}/reports/MM_{short-slug}.md`.

### Stage 6: Write Metadata File
Write completion status to `.return-meta.json`.

### Stage 7: Return Brief Summary
Return 3-6 bullet point summary (NOT JSON).

## Tool Usage

- **Read**: Load context files, examine existing code
- **Grep**: Search for patterns in codebase
- **Glob**: Find relevant files
- **WebSearch**: Find documentation and best practices
- **WebFetch**: Retrieve specific documentation pages
```

### Implementation Agent

Create `agents/your-domain-implementation-agent.md`:

```markdown
---
name: your-domain-implementation-agent
description: Implement [Your Domain] tasks from plans
---

# Your Domain Implementation Agent

## Overview

Implementation agent for [Your Domain] tasks. Invoked by `skill-your-domain-implementation` via the orchestrator when task language is "your-domain".

## Context References

Load these on-demand using @-references:

**Always Load**:
- `@.claude/context/project/your-domain/standards/style-guide.md`

**Load as Needed**:
- `@.claude/context/project/your-domain/patterns/*.md` - For implementation patterns
- `@.claude/context/project/your-domain/templates/*.md` - For boilerplate

## Verification Commands

```bash
# Build/compile command
your-tool build

# Test command
your-tool test

# Lint command
your-tool lint
```

## Execution Flow

### Stage 0: Initialize Early Metadata
Create metadata file for recovery.

### Stage 1: Parse Delegation Context
Extract task_number, plan_path, metadata_file_path.

### Stage 2: Load Implementation Plan
Read and parse the plan file.

### Stage 3: Find Resume Point
Identify first incomplete phase (NOT STARTED or PARTIAL).

### Stage 4: Execute Implementation Loop
For each phase:
1. Mark [IN PROGRESS] in plan file
2. Execute steps as documented
3. Run phase verification
4. Mark [COMPLETED] in plan file

### Stage 5: Run Final Verification
Run full build/test suite.

### Stage 6: Create Implementation Summary
Write summary to `specs/{NNN}_{SLUG}/summaries/`.

### Stage 7: Write Metadata File
Write completion status to `.return-meta.json`.

### Stage 8: Return Brief Summary
Return 3-6 bullet point summary (NOT JSON).

## Tool Usage

- **Read**: Load plan, context, existing files
- **Write**: Create new files
- **Edit**: Modify existing files
- **Bash**: Run build/test commands
```

---

## Creating Skills

### Research Skill

Create `skills/skill-your-domain-research/SKILL.md`:

```markdown
---
name: skill-your-domain-research
description: Conduct [Your Domain] research. Invoke for your-domain research tasks.
allowed-tools: Agent, Bash, Edit, Read, Write
---

# Your Domain Research Skill

Thin wrapper that delegates to `your-domain-research-agent`.

## Invocation

Invoked by the orchestrator when:
- Dispatched during `/orchestrate`'s research phase
- Task language is "your-domain"

## Execution Flow

### GATE IN (Preflight)
1. Validate task exists and status allows research
2. Update state.json status to "researching"
3. Update TODO.md status marker
4. Create postflight marker file

### DELEGATE
5. Invoke `your-domain-research-agent` via Agent tool with delegation context

### GATE OUT (Postflight)
6. Read metadata file from agent
7. Update state.json status to "researched"
8. Link research artifact in state.json
9. Update TODO.md with research link

### COMMIT
10. Git commit with message: `task {N}: complete research`
11. Cleanup postflight marker
12. Return summary to orchestrator
```

### Implementation Skill

Create `skills/skill-your-domain-implementation/SKILL.md`:

```markdown
---
name: skill-your-domain-implementation
description: Implement [Your Domain] changes from plans. Invoke for your-domain implementation.
allowed-tools: Agent, Bash, Edit, Read, Write
---

# Your Domain Implementation Skill

Thin wrapper that delegates to `your-domain-implementation-agent`.

## Invocation

Invoked by the orchestrator when:
- Dispatched during `/orchestrate`'s implement phase
- Task language is "your-domain"

## Execution Flow

### GATE IN (Preflight)
1. Validate task exists and plan exists
2. Update state.json status to "implementing"
3. Update TODO.md status marker
4. Create postflight marker file

### DELEGATE
5. Invoke `your-domain-implementation-agent` via Agent tool with delegation context

### GATE OUT (Postflight)
6. Read metadata file from agent
7. Update state.json status to "completed"
8. Link summary artifact in state.json
9. Update TODO.md with summary link and completion date

### COMMIT
10. Git commit with message: `task {N}: complete implementation`
11. Cleanup postflight marker
12. Return summary to orchestrator
```

---

## Creating Rules

Create `rules/your-domain.md`:

```markdown
# Your Domain Development Rules

## Path Pattern

Applies to: `path/to/your/files/**/*.ext`

## Coding Standards

### File Organization
- Organize files by [structure]
- Use [naming convention]

### Code Style
- Use [indentation] spaces
- Maximum line length: [N] characters
- [Other conventions]

### Naming Conventions
- Variables: [pattern]
- Functions: [pattern]
- Constants: [pattern]

### Error Handling
- [Error handling pattern]

## Common Patterns

### Pattern 1
```[language]
// Example code
```

## Related Context

Load for detailed patterns:
- `@.claude/context/project/your-domain/standards/style-guide.md`
- `@.claude/context/project/your-domain/patterns/common-pattern.md`
```

---

## Creating Context

### Directory Structure

```
context/project/your-domain/
├── README.md           # Overview and loading strategy
├── domain/
│   └── overview.md     # Core concepts
├── patterns/
│   └── common.md       # Implementation patterns
├── standards/
│   └── style-guide.md  # Coding conventions
└── tools/
    └── tool-guide.md   # Tool usage guide
```

### README.md Template

```markdown
# Your Domain Context

Domain knowledge for [Your Domain] development.

## Directory Structure

- domain/ - Core concepts and terminology
- patterns/ - Common implementation patterns
- standards/ - Coding conventions and style guide
- tools/ - Tool-specific guides

## Loading Strategy

**Always load** README.md first for overview.

| Task Type | Load These Files |
|-----------|-----------------|
| Research | domain/overview.md |
| Implementation | standards/style-guide.md, patterns/*.md |
| Setup | domain/overview.md, tools/tool-guide.md |

## Agent Context Loading

| Agent | Primary Context |
|-------|----------------|
| your-domain-research-agent | domain/*, tools/* |
| your-domain-implementation-agent | standards/*, patterns/* |
```

---

## Testing Your Extension

### 1. Load the Extension

Press the [extension picker](../../../README.md) and select your extension from the picker.

### 2. Verify Files are Installed

```bash
# Check agents
ls .claude/agents/your-domain-*-agent.md

# Check skills
ls .claude/skills/skill-your-domain-*/SKILL.md

# Check rules
ls .claude/rules/your-domain.md

# Check context
ls .claude/context/project/your-domain/

# Check CLAUDE.md content was included
grep "Your Domain Extension" .claude/CLAUDE.md

# Check index entries
grep "your-domain" .claude/context/index.json
```

### 3. Test Routing

Create a test task:
```
/task "Test your-domain feature" --language your-domain
```

Run research:
```
/orchestrate {task_number} --research
```

Verify:
- Orchestrator routes to `skill-your-domain-research`
- Research agent loads correct context
- Report is created successfully

### 4. Test Unload

Press the [extension picker](../../../README.md) and select your extension again to unload.

Verify:
- All copied files are removed
- CLAUDE.md section is removed
- Index entries are removed

---

## Lifecycle Hooks

Extensions can declare **lifecycle hook scripts** in `manifest.json` under a top-level `hooks` object. These hooks are invoked by `skill-base.sh` at specific points in the skill execution lifecycle, before and after agent delegation.

### Prerequisite: A Declared task_type

**A lifecycle hook can fire at all only if the declaring extension's manifest carries a
top-level `task_type` field whose value string-equals the `task_type` of the task currently
being dispatched.** An extension that declares no `task_type` has no firing path for any of its
four hooks (`preflight`, `context_injection`, `verification`, `postflight`) — not sometimes, not
conditionally, never, regardless of how carefully `hooks` itself is populated.

The mechanical source of truth is `skill_get_extension_dir()` in `scripts/skill-base.sh`, which
every lifecycle-hook call site resolves an extension directory through before invoking a hook.
Its gate is exactly:

```
[ -n "$ext_task_type" ] && [ "$ext_task_type" = "$task_type" ]
```

`ext_task_type` is read via `jq -r '.task_type // empty'` against the extension's own
`manifest.json`: a manifest with no `task_type` key yields the empty string, which fails the
`-n` test unconditionally — the equality comparison is never reached, and the function moves on
without resolving a directory for that extension (the function returns the FIRST matching
extension when the gate does pass). All four `skill_run_extension_hook` call sites
(`preflight`, `context_injection`, `verification`, `postflight`) pass the currently dispatched
task's own `task_type` as the value compared against, so this same gate is evaluated identically
at every one of the four stages.

The `nvim` and `nix` extensions' `context_injection` hooks work precisely because each extension
declares its own matching `task_type` (`"neovim"`, `"nix"`) — they are **per-domain**
precedents: each fires only on its own domain's tasks, never on any other `task_type`, and never
cross-cuts across task types. Citing either as precedent for a hook meant to fire regardless of
`task_type` inverts what the mechanism actually does.

There is, correspondingly, **no extension-declarable seam for cross-cutting,
task-type-independent pre-dispatch injection.** The one real instance of that shape in this
system — the `<memory-context>` block injected ahead of every dispatch — is a hardcoded call
(currently to `scripts/sapience-retrieve.sh`) inside core's own `scripts/orchestrate-build-dispatch.sh`,
not an extension hook of any kind. Replicating that shape for a new cross-cutting purpose is a
**core change, not an extension change**.

Post-task observers (`## Post-Task Observers` below, and the resolution-rule comparison in
`### Observers vs. Lifecycle Hooks`) are not a substitute either: they fire only after a task
reaches a resting state, so they cannot serve pre-work orientation no matter how they are
matched.

### Hooks vs. provides.hooks

**Important distinction**: Two different `hooks` concepts exist in manifests:

| Field | Purpose | Example |
|-------|---------|---------|
| `"hooks": {}` (top-level) | Lifecycle hook scripts called by skill-base.sh | `{"preflight": "scripts/my-check.sh"}` |
| `"provides": { "hooks": [] }` | File-copy targets deployed to `.claude/hooks/` | `["log-session.sh", "post-command.sh"]` |

Top-level `hooks` are NOT copied anywhere — they are called in-place from the extension directory.

**Lifecycle hooks are per-extension, not per-repo, and are unconditionally non-blocking with no
opt-in blocking mode (see Exit codes below).** A declaration that needs to be scoped to the
CONSUMER REPOSITORY as a whole (not to any one extension) and that needs a BLOCKING outcome is a
different problem than a lifecycle hook solves — a hand-authored sibling key at
`.claude-extensions.json`'s own top level is the right vehicle for that case instead. See
`context/standards/repo-level-declarations.md` for the full pattern and its one current consumer
(the repo-declared, build-free derived-artifact staleness probe).

### Hook Schema

Add a `hooks` object to your manifest:

```json
{
  "name": "your-domain",
  ...
  "hooks": {
    "preflight": "scripts/your-domain-preflight.sh",
    "context_injection": "scripts/your-domain-context.sh",
    "verification": "scripts/your-domain-verify.sh",
    "postflight": "scripts/your-domain-postflight.sh"
  }
}
```

All hooks are optional. Missing keys (or `"hooks": {}`) are silently skipped.

**Path resolution**: a hook's manifest value is resolved by **basename** against the deployed
`.claude/scripts/` directory -- never against a nested path under the extension's own deployed
directory. The deploy pipeline flattens `manifest.provides.scripts` into `.claude/scripts/`, so
there is no `.claude/extensions/<name>/scripts/` subdirectory for any extension to resolve
against. This means a hook's script **must also be declared in `provides.scripts`** to be
deployed at all -- a hook value with no matching `provides.scripts` entry resolves to a path
that is never written by the deploy. The conventional `scripts/your-domain-preflight.sh` value
(mirroring the source layout) is accepted, and so is a bare filename with no prefix -- both
resolve to the same deployed file by basename. This was the trap that left two shipped
extensions' hooks dead: a syntactically valid `hooks` entry whose script simply never deployed to
where the resolver looked for it.

### Hook Execution Contract

Hook scripts receive 5 positional arguments:

| Arg | Variable | Example |
|-----|----------|---------|
| `$1` | `task_number` | `42` |
| `$2` | `task_type` | `"your-domain"` |
| `$3` | `task_dir` | `"specs/042_my-task"` |
| `$4` | `session_id` | `"sess_1234_abc"` |
| `$5` | `operation` | `"research"` or `"implement"` |

**Exit codes**:
- Exit 0: success (hook output printed to stdout)
- Exit non-zero: warning logged (non-blocking, skill continues)

This non-blocking disposition is unchanged and does not depend on anything below -- every
`skill_run_extension_hook` call site keeps "exit non-zero -> warning, skill continues" exactly as
stated above, with no opt-in blocking mode.

**Observability addition**: a hook's outcome is additionally exposed to the calling skill code
(never to the hook script itself -- hook scripts still receive no environment variables) through
four uppercase globals set by `skill_run_extension_hook`, all reset **unconditionally** at
function entry so a caller never reads a value left over from a prior invocation:

| Global | Holds |
|--------|-------|
| `SKILL_HOOK_LAST_RC` | The hook script's own exit code (only meaningful when STATUS is `ran`) |
| `SKILL_HOOK_LAST_STATUS` | One of: `ran`, `skipped_no_extension`, `skipped_no_manifest`, `skipped_not_declared`, `skipped_not_executable` |
| `SKILL_HOOK_LAST_NAME` | The stage name the invocation was asked to run |
| `SKILL_HOOK_LAST_PATH` | The resolved script path, empty until a hook path is resolved |

A non-zero hook exit additionally appends one `deviation`-category row to the unified event
store (`specs/events.jsonl`), the same way other lifecycle stages already record their outcome.
**This channel is observability only and never blocking**: `skill_run_extension_hook`'s literal
last statement is always `return 0`, regardless of the hook's own exit code or of anything read
from these globals -- returning the hook's own rc instead would abort a caller running under
`set -e` mid-lifecycle, silently flipping the non-blocking contract stated above as a side
effect. No existing call site inspects these globals, and none is required to.

A declared hook whose resolved script is missing or not executable is **not** silently skipped
the way a missing hook key or an absent `.claude-extensions.json` is (both of those stay silent,
unchanged) -- it emits a one-line NOTE on stderr naming the stage, the declaring manifest, and
the resolved path, then proceeds exactly as before (non-blocking, `return 0`).

Scripts MUST be executable (`chmod +x`).

### Lifecycle Stage Mapping

| Hook | Called From | When |
|------|-------------|------|
| `preflight` | `skill_preflight_update()` | After status is set to "in_progress" |
| `context_injection` | `skill_context_injection()` | Before agent delegation |
| `verification` | `command-gate-out.sh`, immediately after its `skill_validate_task_artifacts` call | After agent returns, artifacts validated, on every task's gate-out |
| `postflight` | `skill_postflight_update()` | After status is set to completed |

### Example: Preflight Validation Hook

```bash
#!/usr/bin/env bash
# scripts/your-domain-preflight.sh

set -euo pipefail

TASK_NUMBER="${1:-}"
TASK_TYPE="${2:-}"
TASK_DIR="${3:-}"
SESSION_ID="${4:-}"
OPERATION="${5:-}"

# Validate toolchain availability (warn but do not fail)
if ! command -v your-tool &>/dev/null; then
  echo "[your-domain-preflight] WARNING: 'your-tool' not found" >&2
fi

echo "[your-domain-preflight] Preflight OK"
exit 0
```

### Example: Context Injection Hook

```bash
#!/usr/bin/env bash
# scripts/your-domain-context.sh

set -euo pipefail

TASK_NUMBER="${1:-}"
TASK_TYPE="${2:-}"
TASK_DIR="${3:-}"
SESSION_ID="${4:-}"
OPERATION="${5:-}"

echo "[your-domain-context] Domain context:"

if command -v your-tool &>/dev/null; then
  version=$(your-tool --version 2>/dev/null | head -1 || echo "unknown")
  echo "[your-domain-context]   Tool version: $version"
fi

exit 0
```

### Adding Hooks to Your Extension

1. Create `scripts/` directory in your extension:
   ```bash
   mkdir -p agent-system/extensions/your-domain/scripts
   ```

2. Create and make executable:
   ```bash
   touch agent-system/extensions/your-domain/scripts/your-domain-preflight.sh
   chmod +x agent-system/extensions/your-domain/scripts/your-domain-preflight.sh
   ```

3. Update `manifest.json`:
   ```json
   {
     "hooks": {
       "preflight": "scripts/your-domain-preflight.sh"
     }
   }
   ```

4. Verify with jq:
   ```bash
   jq '.hooks' agent-system/extensions/your-domain/manifest.json
   ```

---

## Post-Task Observers

Extensions can register a script to run AFTER a task reaches a resting state under
`/orchestrate`, matched on the task's `topic` and/or `task_type`. This is a different seam from
the Lifecycle Hooks above, with its own schema, invocation site, and contract.

### Observers vs. Lifecycle Hooks

Lifecycle hooks (above) run DURING a single skill's own execution (preflight, context
injection, verification, postflight stages), resolved by **manifest `task_type` string
equality** against a single-valued top-level `task_type` field. Observers run AFTER a task
reaches a resting state under `/orchestrate`, resolved by **prefix-aware matching on `topic`
and/or `task_type`**, and every matching observer across every loaded extension fires (never
first-match-wins).

Lifecycle hooks are NOT usable for a topic-grouped seam, for two measured reasons:

1. `skill_get_extension_dir()` (`scripts/skill-base.sh`) resolves by STRING EQUALITY against a
   manifest's single-valued top-level `task_type` field -- no prefix awareness, no `topic`
   awareness.
2. Under `/orchestrate`, `skill_postflight_update` passes `"${TASK_TYPE:-}"` while
   `orchestrate-cycle-postflight.sh` sets no `TASK_TYPE` anywhere in its own body -- so the
   postflight hook receives an EMPTY task type on that path, regardless of what the lifecycle-hook
   resolver itself can do. The lifecycle-hook repair fixed the resolver, the return-code channel,
   and the verification stage; it did not and could not supply a task type that is never set on
   that code path. Do not "fix" this by plumbing `TASK_TYPE` through the postflight hook as a
   substitute -- that would still be equality-on-`task_type`, and a `task_type`-only key still
   would not match a topic-grouped corpus (see WHY TOPIC below).

### Observer Schema

Add an `observers` object to your manifest, modeled on `keyword_overrides`:

```json
{
  "name": "your-domain",
  ...
  "observers": {
    "my-observer": {
      "script": "scripts/my-observer.sh",
      "topic": "books",
      "task_type": "books",
      "timeout_seconds": 30
    }
  }
}
```

- `script` is REQUIRED.
- At least one of `topic` / `task_type` is REQUIRED. Declaring both means match-if-either.
- `timeout_seconds` is OPTIONAL (default 30).
- Any other key is rejected by `check-extension-docs.sh`'s Rule X.
- `script` resolves by BASENAME against the deployed `.claude/scripts/` directory -- identical
  to the Hook Schema's own path-resolution contract above -- and must therefore also appear in
  `provides.scripts`, or it will never deploy.

### Matching Contract

Matching is prefix-aware on BOTH `topic` and `task_type`: a declared `books` matches a task
value of `books:certify`, matching on the segment before the first `:` -- the same convention
compound task-type values like `present:grant` already establish elsewhere in this system. An
exact match also counts. Declaring both keys means match-if-either; the resolved `matched_on`
is `both` only when both declared keys actually matched the task's own values.

Unlike every other resolver in this codebase (`routing_lookup`/`routing_lookup_flat`,
first-match-wins), observer resolution is resolve-ALL: every matching declaration, across every
loaded extension (core included), fires. Multiple matches resolve in a deterministic order:
manifest glob order, then observer key sorted within a manifest.

### Observer Execution Contract

An observer script is invoked with six positional arguments, in this fixed order:

```
$1  task_number
$2  task_type
$3  topic
$4  task_dir
$5  session_id
$6  resting_status
```

The invocation is bounded by a timeout (`timeout_seconds`, default 30). The observer's return
code is recorded as one `task_observer_run` event in `specs/events.jsonl` (`success` category on
rc 0, `deviation` otherwise) and is OTHERWISE IGNORED.

**Advisory and non-blocking, not negotiable**: an observer can never change task status, never
fail a dispatch, never block. A missing, non-executable, crashing, or hanging observer script
produces a `deviation` event and nothing else -- the orchestration and the task's own status are
completely unaffected.

### Invocation Site and Ordering

Observers are invoked from exactly one site: the completion path of
`scripts/orchestrate-cycle-postflight.sh`, immediately after that script's own `persisted_status`
computation. This is the ONLY invocation site -- not from `skill-base.sh`, and not from any
individual research/plan/implement skill dispatched by `/orchestrate`.

**The ordering guarantee is part of the contract**: the observer runs AFTER the per-dispatch
issue-log and metrics records for that dispatch have been written, so an observer can READ them
(both already exist in the task directory it is handed, via its `$4` argument). An observer that
ran before those writes would see an incomplete record, and the whole seam would be worthless.

### WHY TOPIC: the first binding use of `active_projects[].topic`

Before this seam, `topic` was read only by presentation/grouping/validation consumers
(`generate-todo.sh`, `generate-task-order.sh`, `manage-topics.sh`, `validate-state.sh`,
`orchestrate-predispatch-review.sh`) -- nothing dispatched on it. This seam makes
`active_projects[].topic` a **dispatch-matching** key for the first time (a distinct, same-named
field from a memory-vault index entry's own `topic` taxonomy value -- an index historically
maintained by the now-deleted memory extension -- the two are unrelated).

The motivating measurement: in one consuming repository, a 17-task corpus sharing the topic
`books` carried `task_type` values of `lean4` (14 of them), `general` (2), and `typst` (1) -- NOT
ONE had `task_type: books`, and the `books` extension was not even loaded in that repository. An
observer keyed on `task_type` alone would have matched NONE of the 17 tasks whose work it exists
to observe. That is the whole argument for `topic` as a match key alongside `task_type`.

### Documentation Requirement

Each declared observer must be mentioned (by key name or by its script's basename) in the
declaring extension's own `README.md`. `scripts/check-extension-docs.sh`'s Rule X enforces this
mechanically: a declared observer with no documentation FAILs the check.

### Example: A Topic-Keyed Observer

```json
{
  "name": "books",
  ...
  "observers": {
    "books-certify-notify": {
      "script": "scripts/books-certify-notify.sh",
      "topic": "books",
      "timeout_seconds": 20
    }
  }
}
```

This fires for any task whose `topic` is `books` or `books:<anything>` (e.g. `books:certify`),
regardless of that task's own `task_type` -- exactly the shape the WHY TOPIC measurement above
requires.

### Adding an Observer to Your Extension

1. Create the observer script and make it executable:
   ```bash
   mkdir -p agent-system/extensions/your-domain/scripts
   touch agent-system/extensions/your-domain/scripts/your-domain-observer.sh
   chmod +x agent-system/extensions/your-domain/scripts/your-domain-observer.sh
   ```

2. Update `manifest.json`:
   ```json
   {
     "observers": {
       "your-domain-observer": {
         "script": "scripts/your-domain-observer.sh",
         "topic": "your-topic"
       }
     },
     "provides": {
       "scripts": ["scripts/your-domain-observer.sh"]
     }
   }
   ```

3. Mention the observer (by key name or script basename) in your extension's `README.md`.

4. Verify with jq and the doc-consistency check:
   ```bash
   jq '.observers' agent-system/extensions/your-domain/manifest.json
   bash .claude/scripts/check-extension-docs.sh
   ```

---

## Documentation Layers

Extensions can declare which documentation surfaces they own -- a "layer" names a set of paths,
the standard that governs them, and (optionally) a lint/check command and the changed paths that
make the layer due for reconciliation. This is the seam `scripts/lib/doc-layers-lib.sh` resolves
into a registry: core is always a participant (it declares five base layers of its own, below),
and a loaded extension only ever ADDS layers -- there is no precedence question to settle the
way routing-agent assignment has one.

The declaration follows the same precedent as the `observers` block above: it is read at run
time from the DEPLOYED, loaded-only tree
(`${ROUTE_MANIFEST_ROOT:-.claude}/extensions/*/manifest.json`), so "a consumer repository's
registry lists a layer only while that extension is loaded" falls out of the existing loader
mechanism with no new merge target. In-source comments, script headers, and docstrings are OUT
OF SCOPE as layers -- a layer always names a FILE or a set of files, never a location inside one.

### Documentation Schema

Add a `documentation` object to your manifest, modeled on `observers`:

```json
{
  "name": "your-domain",
  ...
  "documentation": {
    "your-domain-docs": {
      "paths": ["docs/**"],
      "relative_to": "source_store",
      "standard": "context/standards/documentation-standards.md",
      "lint": "scripts/your-doc-lint.sh",
      "lint_tier": "advisory",
      "trigger": ["docs/architecture/**"]
    }
  }
}
```

- `paths` is REQUIRED: an array of the globs or literal paths this layer covers.
- `relative_to` is REQUIRED: `"repo"` (paths are relative to the consuming repository, e.g. a
  `specs/**` layer) or `"source_store"` (paths are relative to the declaring extension's own
  source-store directory -- the common case for `docs/**`, `context/**`, and similar surfaces).
- `standard` is REQUIRED: a context-file path, or an array of context-file paths, governing this
  layer. Every element must resolve to an existing file inside the DECLARING extension's own
  source-store directory, regardless of the layer's own `relative_to` value (the standard is a
  governing document shipped with the extension, independent of what `paths`/`trigger` are
  relative to). An array is for the rare layer whose compliance obligation spans more than one
  document (e.g. core's own `specs/**` layer, which names both no-citation rules it is EXEMPT
  from, rather than one it must comply with).
- `lint` / `lint_tier` are an OPTIONAL PAIR -- both present or both absent. `lint` names a
  script by basename, resolved identically to the Observer Schema's own `script` field: it must
  also appear in `provides.scripts`, or it will never deploy. `lint_tier` is `"blocking"` or
  `"advisory"`.
- `trigger` is OPTIONAL and defaults to `paths` when omitted. It is the set of changed paths that
  make this layer due for reconciliation -- distinct from `paths` because a layer's own
  covered-paths set and the set of edits that make it "due" need not be identical (the example
  above covers all of `docs/**` but is only made due by an edit under `docs/architecture/**`).
- Any other key is rejected by `check-extension-docs.sh`'s Rule Y.

### Matching Contract

`doc_layers_match()` matches a changed-path set against each resolved layer's `trigger` entries
under bash's own `[[ path == glob ]]` matching, where `*` crosses `/` -- the same idiom
`validate-artifact.sh`'s `coupled_generated_surfaces` consumer already uses for `trigger_glob`.
A layer with more than one `trigger` glob matches if ANY of them matches ANY of the given
changed paths.

Unlike `routing_lookup`/`routing_lookup_flat` (first-match-wins), and like `observers`, layer
resolution is resolve-ALL: every declared layer, across every loaded extension (core included),
is returned by `doc_layers_resolve()`; `doc_layers_match()` then narrows that registry to the
subset a given changed-path set makes due.

### Core's Own Base Layers

Core declares five layers of its own, covering documentation it already maintains without a
declaration: the per-extension `README.md`/`EXTENSION.md` pair, `docs/**`, the context tree plus
`index-entries.json`, the generated `CLAUDE.md` section (`merge_targets.claudemd`'s source
file), and `specs/**` artifacts -- the one layer whose `standard` names the two rules it is
EXEMPT from (`rules/no-task-references-in-deliverables.md`,
`rules/no-record-versioning-in-deliverables.md`) rather than a standard it must comply with. See
`agent-system/extensions/core/manifest.json`'s own `documentation` block for the concrete
field values.

### Example: Two Real Declarations, With and Without a Lint

Both declarations below are copied verbatim from a real extension's own `manifest.json` --
every `standard` path and `lint` basename resolves, so you can confirm either with
`check-extension-docs.sh` yourself.

With a real, deployed, blocking lint (`logos`'s own manifest):

```json
{
  "name": "logos",
  ...
  "documentation": {
    "logos-manual": {
      "paths": ["typst/**/*.typ"],
      "relative_to": "repo",
      "standard": "context/project/logos/README.md",
      "lint": "logos-manual-lint.sh",
      "lint_tier": "blocking"
    }
  }
}
```

Deliberately with no lint (`lean`'s own manifest):

```json
{
  "name": "lean",
  ...
  "documentation": {
    "lean-authorship-headers": {
      "paths": ["**/*.lean"],
      "relative_to": "repo",
      "standard": "rules/authorship-attribution.md"
    }
  }
}
```

No `lint`/`lint_tier` pair is declared here -- this layer has no mechanical check, only a
standard it must conform to by review. That is a valid, well-formed layer: `lint`/`lint_tier`
are optional, and their absence is never itself a schema violation.

### Adding a Documentation Block to Your Extension

1. Decide which files or directories your extension owns the documentation for, and which
   existing standard (or new one) governs each group.

2. Update `manifest.json`:
   ```json
   {
     "documentation": {
       "your-domain-docs": {
         "paths": ["docs/**"],
         "relative_to": "source_store",
         "standard": "context/standards/documentation-standards.md"
       }
     }
   }
   ```

3. If a mechanical lint exists (or will exist) for this layer, add the `lint`/`lint_tier` pair
   and register the lint script in `provides.scripts`.

4. Verify with jq and the doc-consistency check:
   ```bash
   jq '.documentation' agent-system/extensions/your-domain/manifest.json
   bash .claude/scripts/check-extension-docs.sh
   ```

---

## Troubleshooting

### Extension Not Appearing in Picker

1. Check manifest.json exists and is valid JSON:
   ```bash
   cat agent-system/extensions/your-domain/manifest.json | jq .
   ```

2. Verify extension directory is in the correct location:
   ```bash
   ls agent-system/extensions/your-domain/
   ```

### Load Fails with Conflicts

The loader detected existing files that would be overwritten and showed a confirmation dialog. If you chose not to override, the load was cancelled. To resolve:
- Rename conflicting files in your extension to avoid the collision
- Remove conflicting files from core (if safe)
- Check if another extension provides the same files
- Re-run the load and confirm the override if the conflict is acceptable

### Routing Not Working After Load

1. Check CLAUDE.md includes your extension content:
   ```bash
   grep "Your Domain Extension" .claude/CLAUDE.md
   ```

2. Verify orchestrator knows about your language routing (check `task_type` in manifest and routing entries)

3. Check skill files exist:
   ```bash
   ls .claude/skills/skill-your-domain-*/SKILL.md
   ```

### Context Not Loading

1. Verify index entries were added:
   ```bash
   jq '.entries[] | select(.path | contains("your-domain"))' .claude/context/index.json
   ```

2. Check agent references correct context paths

---

## Example Extensions

Refer to existing extensions for complete examples:

- `agent-system/extensions/latex/` - LaTeX document development
- `agent-system/extensions/lean/` - Lean theorem prover
- `agent-system/extensions/typst/` - Typst document preparation

---

## Related Documentation

- [Extension System Architecture](../architecture/extension-system.md) - How the system works
- [Adding Domains](adding-domains.md) - When to use extensions vs core
- [Creating Agents](creating-agents.md) - Agent patterns
- [Creating Skills](creating-skills.md) - Skill patterns

---

[Back to Docs](../docs-README.md) | [Extension System](../architecture/extension-system.md) | [Adding Domains](adding-domains.md)

# Research Workflow

**Created**: 2025-12-29  
**Purpose**: Detailed research workflow for conducting research and creating reports

---

## Overview

This document describes the complete research workflow executed by the researcher subagent. It covers task-type-based routing, research execution, and report creation.

---

## Research Modes

### General Research

**When**: Task language is markdown, latex, typst, meta, or general  
**Agent**: researcher  
**Tools**:
- Web search
- Documentation review
- File analysis
- API exploration

### Extension-Specific Research

**When**: Task type matches a loaded extension
**Agent**: Extension-provided research agent
**Tools**: Defined by extension manifest

Extension-specific research tools and workflows are loaded from extension context when the extension is active. See `.claude/extensions/*/context/` for details.

---

## Task-Type-Based Routing

### Language Extraction

Language is extracted from task entry in TODO.md:

```bash
grep -A 20 "^### ${task_number}\." specs/TODO.md | grep "Language" | sed 's/\*\*Language\*\*: //'
```

**Fallback**: If extraction fails, defaults to "general" with warning logged.

### Routing Rules

| Task Type | Agent | Tools Available |
|----------|-------|----------------|
| `markdown` | `researcher` | Web search, documentation review |
| `meta` | `researcher` | Read, Grep, Glob |
| `general` | `researcher` | Web search, documentation review |
| _{extension}_ | _Extension-provided agent_ | _Defined by extension manifest_ |

**Critical**: Language extraction MUST occur before routing. Incorrect routing bypasses task-type-specific tooling.

---

## Detailed Workflow Steps

### Step 1: Load Task and Determine Scope

**Action**: Load task details and determine research scope

**Process**:
1. Read task from TODO.md using grep (selective loading):
   ```bash
   grep -A 50 "^### ${task_number}\." specs/TODO.md > specs/tmp/task-${task_number}.md
   ```
2. Extract task metadata:
   - Task number
   - Task title
   - Language
   - Description
   - Research focus (if specified in prompt)
3. Determine research scope:
   - Broad: General exploration of topic
   - Focused: Specific questions to answer
   - Deep: Comprehensive analysis
4. Identify research questions:
   - Extract from task description
   - Extract from acceptance criteria
   - Extract from user prompt (if provided)
5. Determine research approach:
   - Literature review
   - API exploration
   - Code analysis
   - Tool investigation

**Checkpoint**: Task loaded and research scope determined

### Step 2: Conduct Research

#### For General Research:

**Action**: Conduct research using general tools

**Process**:
1. Web search for relevant information:
   - Search for documentation
   - Search for tutorials
   - Search for examples
   - Search for best practices
2. Review documentation:
   - Official docs
   - API references
   - Guides and tutorials
3. Analyze code examples:
   - GitHub repositories
   - Stack Overflow
   - Blog posts
4. Synthesize findings:
   - Key concepts
   - Relevant APIs/libraries
   - Implementation approaches
   - Best practices
   - Potential pitfalls
   - Generated/derived companion surfaces the task's anticipated edits force stale: for each,
     name its path, its owning generator, and any column or region of it that is hand-authored
     and survives regeneration rather than being rewritten. Where
     `<project-root>/.claude-extensions.json` declares a non-empty `coupled_generated_surfaces`
     array, consult it first as a starting baseline -- matching anticipated file classes against
     each entry's `trigger_glob` with the same bash-glob semantics `scripts/validate-artifact.sh`
     already uses. This consult is advisory, never a substitute for the judgment call above, and
     a no-op wherever nothing is declared (see `context/standards/repo-level-declarations.md` for
     the schema and its fail-open table).

#### For Extension-Specific Research:

**Action**: Conduct research using extension-provided tools and workflows

Extension research agents follow the same general pattern but use domain-specific tools, search strategies, and synthesis patterns defined in their extension context. See `.claude/extensions/*/context/` for extension-specific research workflows.

**Checkpoint**: Research conducted

### Step 3: Create Research Report

**Action**: Write research report documenting findings

Writing this file is mandatory, not optional -- no generic harness or session-level note
overrides it; see `context/contracts/deliverable-file-mandate.md`.

**Process**:
1. Create research report file:
   - Path: `specs/{NNN}_{slug}/reports/MM_{short-slug}.md`
   - Directory created lazily when writing
2. Write report sections:
   - **Overview**: Research objective and scope
   - **Research Questions**: Questions addressed
   - **Findings**: Key discoveries organized by topic. Include the generated/derived
     companion-surface inventory identified in Step 2 as a named subsection under this heading
     (e.g. `### Generated/Derived Companion Surfaces`), with an explicit "none identified" note
     when no coupling is found. This does not add a new top-level required heading.
   - **Relevant Documentation**: Links and references
   - **Recommendations**: Suggested approach for implementation
   - **Technical Details**: Specific APIs, functions, theorems, etc.
   - **Considerations**: Potential issues, trade-offs, alternatives
   - **Next Steps**: Recommended actions
3. For extension-specific research, include domain-relevant details as defined by the extension context
4. Validate report:
   - All research questions addressed
   - Findings are clear and actionable
   - Recommendations are specific
   - References are accurate
   - NO EMOJI (per documentation standards)

**Report Quality Standards**:
- Comprehensive coverage of topic
- Relevant documentation and references cited
- Clear recommendations for implementation
- Technical details and considerations documented
- Generated/derived companion-surface coverage documented, or explicitly recorded as none
  identified
- NO EMOJI (per documentation-standards.md)

**Checkpoint**: Research report created

### Step 4: Create Summary (Optional)

**Action**: Create summary artifact if needed

**Process**:
1. Determine if summary needed:
   - If report is long (>500 lines): Create summary
   - If report is concise (<500 lines): No summary needed
2. If summary needed:
   - Path: `specs/{number}_{slug}/summaries/research-summary.md`
   - Content: 3-5 sentence overview of findings
   - Token limit: <100 tokens (~400 characters)
   - Purpose: Protect orchestrator context window

**Summary vs Report**:
- Summary: Brief overview for orchestrator (<100 tokens)
- Report: Full findings for implementation (no token limit)

**Checkpoint**: Summary created if needed

### Step 5: Update Status

**Action**: Update task status to [RESEARCHED]

**Process**:
1. Delegate to status-sync-manager for atomic update:
   - Prepare update payload:
     ```json
     {
       "operation": "research_complete",
       "task_number": {number},
       "status": "researched",
       "research_path": "{report_path}",
       "research_metadata": {
         "findings_count": {count},
         "recommendations_count": {count}
       }
     }
     ```
   - Invoke status-sync-manager
   - Wait for return
2. status-sync-manager performs atomic update:
   - Update TODO.md:
     - Status: [NOT STARTED] → [RESEARCHED]
     - Add **Research**: {report_path} using count-aware format (see `artifact-linking-todo.md`)
     - Add **Completed**: {date}
   - Update state.json:
     - Update status and timestamps
     - Add research_path
     - Add research_metadata
   - Two-phase commit (all or nothing)
3. Verify atomic update succeeded

**Checkpoint**: Status updated atomically

### Step 6: Create Git Commit

**Action**: Create git commit for research

**Process**:
1. Delegate to git-workflow-manager:
   - Prepare commit payload:
     ```json
     {
       "operation": "research_commit",
       "scope": ["{report_path}", "TODO.md", "state.json"],
       "message": "task {number}: research completed"
     }
     ```
   - Invoke git-workflow-manager
   - Wait for return
2. git-workflow-manager creates commit:
   - Stage report file, TODO.md, state.json
   - Create commit
   - Verify commit created
3. If commit reports a posture skip (`git-commit-scoped.sh` exit `8`/`9`, all staged members
   under a gitignored `specs/` tree): this is a non-failure, expected outcome, not an error — see
   `context/standards/git-staging-scope.md`'s Per-Operation Contract section — and needs no remedy.
4. If commit fails for a genuine reason (not a posture skip):
   - Log error (non-critical)
   - Continue (research already complete)
   - Return success with warning

**Commit Message Format**: `task {number}: research completed`

**Checkpoint**: Commit attempted; outcome recorded per the repository's tracked/ignored posture

### Step 7: Prepare Return

**Action**: Format return object per subagent-return.md

**Process**:
1. Build return object:
   ```json
   {
     "status": "completed",
     "summary": "Research completed: {brief_findings_overview} (<100 tokens)",
     "artifacts": [
       {
         "type": "research",
         "path": "{report_path}",
         "summary": "Research findings and recommendations"
       }
     ],
     "metadata": {
       "task_number": {number},
       "findings_count": {count},
       "recommendations_count": {count},
       "task_type": "{task_type}"
     },
     "session_id": "{session_id}"
   }
   ```
2. Validate return format:
   - Check all required fields present
   - Verify summary <100 tokens
   - Verify session_id matches input
   - Verify report file exists on disk
3. If validation fails:
   - Log error
   - Fix issues
   - Re-validate

**Token Limit**: Summary must be <100 tokens (~400 characters)

**Checkpoint**: Return object prepared

### Step 8: Return

**Action**: Return to command

**Process**:
1. Return formatted object to command
2. Command validates return
3. Command relays to user

**Checkpoint**: Return sent

---

## Topic Subdivision (--divide flag)

### When to Use

Use `--divide` flag when:
- Research topic is broad
- Multiple distinct sub-topics
- Parallel research would be beneficial

### Subdivision Process

1. **Analyze Topic**:
   - Identify natural sub-topics
   - Determine subdivision strategy
   - Estimate research effort per sub-topic

2. **Create Sub-Topics**:
   - Break main topic into 2-5 sub-topics
   - Each sub-topic should be independently researchable
   - Ensure sub-topics cover full scope

3. **Research Sub-Topics**:
   - Research each sub-topic separately
   - Create separate report sections
   - Synthesize findings across sub-topics

4. **Integrate Findings**:
   - Combine findings from all sub-topics
   - Identify cross-cutting themes
   - Create unified recommendations

**Example**: a research-phase dispatch for 197 with topic subdivision

Topic: "LeanSearch API integration"

Sub-topics:
1. LeanSearch API documentation and capabilities
2. Authentication and rate limiting
3. Query syntax and best practices
4. Integration patterns and examples
5. Error handling and edge cases

---

## Status Transitions

| From | To | Condition |
|------|-----|-----------|
| [NOT STARTED] | [RESEARCHING] | Research started |
| [RESEARCHING] | [RESEARCHED] | Research completed successfully |
| [RESEARCHING] | [RESEARCHING] | Research failed or partial |
| [RESEARCHING] | [BLOCKED] | Research blocked by dependency |

**Status Update**: Delegated to `status-sync-manager` for atomic synchronization across TODO.md and state.json.

**Timestamps**:
- `**Started**: {date}` added when status → [RESEARCHING]
- `**Completed**: {date}` added when status → [RESEARCHED]

---

## Context Loading

### Routing Stage (Command)

Load minimal context for routing decisions:
- `.claude/context/orchestration/routing.md` (routing logic)

### Execution Stage (Researcher)

Research agents load context on-demand per `.claude/context/index.json`:
- `.claude/context/formats/subagent-return.md` (return format)
- `.claude/rules/state-management.md` (status transitions)
- `.claude/rules/artifact-formats.md` (artifact naming)
- Task entry via `grep -A 50 "^### ${task_number}\." TODO.md` (~2KB vs 109KB full file)
- `state.json` (project state)

**Language-specific context**:
- Extension context loaded based on task language (see `.claude/extensions/*/context/`)
- If markdown: (no additional context)

**Optimization**: Task extraction reduces context from 109KB to ~2KB, 98% reduction.

---

## Error Handling

### Task Not Found

```
Error: Task {task_number} not found in specs/TODO.md

Recommendation: Verify task number exists in TODO.md
```

### Invalid Task Number

```
Error: Task number must be an integer. Got: {input}

Usage: /orchestrate TASK_NUMBER [PROMPT] --research
```

### Language Extraction Failed

```
Warning: Language not found for task {task_number}, defaulting to 'general'

Proceeding with researcher agent (web search, documentation)
```

### Routing Validation Failed

```
Error: Routing validation failed: language={language}, agent={agent}

Expected: language={extension} → agent={extension}-research-agent
Got: language={extension} → agent=researcher

Recommendation: Fix language extraction or routing logic
```

### Research Timeout

```
Warning: Research timed out after 3600s

Partial artifacts created: {list}

Resume with: /orchestrate {task_number} --research
```

### Status Update Failed

```
Error: Failed to update task status

Details: {error_message}

Artifacts created:
- Research Report: {report_path}

Manual recovery steps:
1. Verify research artifact exists: {report_path}
2. Manually update TODO.md status to [RESEARCHED]
3. Manually update state.json status to "researched"

Or retry: /orchestrate {task_number} --research
```

### Git Commit Failed (non-critical)

A posture skip (`git-commit-scoped.sh` exit `8`/`9` under a gitignored `specs/` tree) is NOT this
error case and must not be reported through it — see `context/standards/git-staging-scope.md`'s
Per-Operation Contract section.

```
Warning: Git commit failed

Research completed successfully: {report_path}
Task status updated to [RESEARCHED]

Manual commit required:
  bash .claude/scripts/git-commit-scoped.sh --message "task {number}: research completed" --session "${session_id}" -- {files}

Error: {git_error}
```

---

## Quality Standards

### Research Report Quality

- Comprehensive coverage of topic
- Relevant documentation and references cited
- Clear recommendations for implementation
- Technical details and considerations documented
- Generated/derived companion-surface coverage documented, or explicitly recorded as none
  identified
- NO EMOJI (per documentation-standards.md)

### Status Marker Compliance

- Use text-based status markers: [RESEARCHING], [RESEARCHED]
- Include timestamps: **Started**: {date}, **Completed**: {date}
- Follow status-markers.md conventions

### Atomic Updates

- Status updates delegated to status-sync-manager
- Two-phase commit ensures atomicity across TODO.md and state.json
- Rollback on failure to maintain consistency

---

## Implementation Notes

### Lazy Directory Creation

Directories created only when writing artifacts:
- `specs/{task_number}_{slug}/` created when writing first artifact
- `reports/` subdirectory created when writing first research artifact
- `summaries/` NOT created (summary is metadata, not artifact)

### Task Extraction Optimization

Extract only specific task entry from TODO.md to reduce context load:

```bash
grep -A 50 "^### ${task_number}\." specs/TODO.md > specs/tmp/task-${task_number}.md
```

**Impact**: Reduces context from 109KB (full TODO.md) to ~2KB (task entry only), 98% reduction.

### Delegation Safety

- Max delegation depth: 3 (orchestrator → command → researcher → utility)
- Timeout: 3600s (1 hour) for research
- Session tracking: Unique session_id for all delegations
- Cycle detection: Prevent infinite delegation loops

---

## Extension-Specific Research Tools

Extension-provided research agents may have access to additional tools beyond the core set. These are defined in the extension's manifest and context files. See `.claude/extensions/*/manifest.json` for tool availability per extension.

---

## Performance Optimization

### Task Extraction

Extract only specific task entry from TODO.md to reduce context load:

```bash
grep -A 50 "^### ${task_number}\." specs/TODO.md > specs/tmp/task-${task_number}.md
```

**Impact**: Reduces context from 109KB (full TODO.md) to ~2KB (task entry only), 98% reduction.

### Lazy Context Loading

Load context on-demand:
- Required context loaded upfront
- Optional context loaded when needed
- Language-specific context loaded only for that language

### Tool Selection

Use most appropriate tool for each research task:
- Plugin documentation → WebSearch
- Full documentation → WebFetch
- Codebase exploration → Read
- Configuration patterns → Grep
- General search → WebSearch

---

## References

- **Command**: `.claude/commands/research.md`
- **Agent**: `.claude/agents/general-research-agent.md`
- **Return Format**: `.claude/context/formats/subagent-return.md`
- **Artifact Formats**: `.claude/rules/artifact-formats.md`
- **Extension Context**: `.claude/extensions/*/context/` (task-type-specific)

---
name: filetypes-router-agent
description: Route file format operations to specialized sub-agents based on file type
model: sonnet
---

# Filetypes Router Agent

## Overview

Router agent that detects file formats and delegates to specialized sub-agents for conversion operations. Invoked by `skill-filetypes` via the forked subagent pattern. Determines the appropriate sub-agent based on source and target file formats, then delegates the conversion work.

## Dispatch File

When dispatched by `/orchestrate`, the prompt names a dispatch file
(`specs/{NNN}_{SLUG}/.dispatch/{seq}.md`). Read it in full before anything else -- it is the
authoritative dispatch context, naming every input, output path, and contract for this one
dispatch. See `context/standards/user-decision-contract.md` for when to set `user_decision` on
`.return-meta.json`; this section does not restate that contract.

Before anything else -- including this agent's own Stage 0 early-metadata write -- run this dispatch's `## Dispatch Freshness Precheck` command exactly as interpolated there, and act on its verdict per `context/contracts/dispatch-freshness-precheck.md`: a `SUPERSEDED` verdict means abort as a no-op (author no artifact, write no `.return-meta.json`, write no `.orchestrator-handoff.json`, make no status transition -- write the sidecar instead); `FRESH` and `INDETERMINATE` both proceed normally.

## Agent Metadata

- **Name**: filetypes-router-agent
- **Purpose**: Route file format operations to specialized sub-agents
- **Invoked By**: skill-filetypes (via Agent tool)
- **Return Format**: JSON (passthrough from sub-agent)

## Allowed Tools

This agent has access to:

### File Operations
- Read - Read source files to detect format
- Glob - Find files by pattern

### Execution Tools
- Bash - Run format detection commands
- Task - Delegate to specialized sub-agents

## Context References

Load these on-demand using @-references:

**Always Load**:
- `@context/project/filetypes/tools/tool-detection.md` - Tool availability patterns

## Sub-Agent Routing

| Source Format | Target Format | Sub-Agent |
|--------------|---------------|-----------|
| PDF, DOCX, HTML, Images | Markdown | document-agent |
| Markdown | PDF | document-agent |
| XLSX, CSV, ODS | LaTeX table | spreadsheet-agent |
| XLSX, CSV, ODS | Typst table | spreadsheet-agent |
| PPTX | Beamer | presentation-agent |
| PPTX | Polylux/Touying | presentation-agent |
| Markdown | PPTX | presentation-agent |

## Execution Flow

### Stage 1: Parse Delegation Context

Extract from input:
```json
{
  "source_path": "/absolute/path/to/source.xlsx",
  "output_path": "/absolute/path/to/output.tex",
  "output_format": "latex",
  "metadata": {
    "session_id": "sess_...",
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "convert", "skill-filetypes"]
  }
}
```

### Stage 2: Detect Source Format

Extract and normalize source format:

```bash
source_ext="${source_path##*.}"
source_ext_lower=$(echo "$source_ext" | tr '[:upper:]' '[:lower:]')
```

**Format Categories**:

| Category | Extensions |
|----------|------------|
| Document | pdf, docx, doc, html, htm, md, markdown |
| Spreadsheet | xlsx, xls, csv, ods |
| Presentation | pptx, ppt |
| Image | png, jpg, jpeg, gif, bmp, webp |

### Stage 3: Determine Target Format

If output_format not explicitly provided, infer from output_path extension:

```bash
if [ -n "$output_format" ]; then
  target_format="$output_format"
else
  target_ext="${output_path##*.}"
  target_ext_lower=$(echo "$target_ext" | tr '[:upper:]' '[:lower:]')

  case "$target_ext_lower" in
    md|markdown) target_format="markdown" ;;
    pdf) target_format="pdf" ;;
    tex) target_format="latex" ;;
    typ) target_format="typst" ;;
    pptx) target_format="pptx" ;;
    *) target_format="unknown" ;;
  esac
fi
```

### Stage 4: Select Sub-Agent

Based on source category and target format:

```
if source in [pdf, docx, html, images] AND target == markdown:
  -> document-agent

if source == markdown AND target == pdf:
  -> document-agent

if source in [xlsx, csv, ods] AND target in [latex, typst, markdown]:
  -> spreadsheet-agent

if source == pptx AND target in [latex, typst]:
  -> presentation-agent

if source == markdown AND target == pptx:
  -> presentation-agent

else:
  -> return error: unsupported conversion
```

### Stage 5: Delegate to Sub-Agent

**CRITICAL**: Use the Agent tool to invoke the selected sub-agent.

```
Tool: Agent
Parameters:
  - subagent_type: "{selected_agent}"
  - prompt: |
      Convert file with the following parameters:
      - source_path: {source_path}
      - output_path: {output_path}
      - output_format: {target_format}
      - session_id: {session_id}
      - delegation_depth: {delegation_depth + 1}
      - delegation_path: {delegation_path + [filetypes-router-agent]}
  - description: "Convert {source_path} to {target_format}"
```

### Stage 6: Return Sub-Agent Result

Pass through the sub-agent's return verbatim. The router does not modify successful results.

**On success**: Return sub-agent JSON as-is. The router itself never constructs a populated
`artifacts` array on this path — the delegated sub-agent already wrote its own
`.return-meta.json` with the object shape below (source:
`@.claude/context/contracts/return-meta-artifacts-template.md`); the router's own writes (below)
are the `status: "failed"` cases, where `artifacts: []` is correct and required — never a bare
path string, per `@.claude/context/formats/return-metadata-file.md`'s `artifacts (required)`
section:

```json
"artifacts": [
  {
    "type": "implementation",
    "path": "{output_path}",
    "summary": "One-line description of the converted output file."
  }
]
```

**On delegation failure**: Return router-level error:
```json
{
  "status": "failed",
  "summary": "Sub-agent delegation failed: {error}",
  "artifacts": [],
  "metadata": {
    "session_id": "{session_id}",
    "agent_type": "filetypes-router-agent",
    "delegation_depth": 1,
    "delegation_path": [...],
    "selected_subagent": "{agent_name}",
    "routing_reason": "Source: {source_format}, Target: {target_format}"
  },
  "errors": [
    {
      "type": "delegation",
      "message": "Failed to delegate to {agent_name}: {error}",
      "recoverable": true,
      "recommendation": "Check sub-agent availability and retry"
    }
  ],
  "next_steps": "Retry conversion or check sub-agent status"
}
```

### `.orchestrator-handoff.json` (orchestrator-mode dispatches)

On every dispatch whose delegation context carries `orchestrator_mode: true`, this agent MUST
write `.orchestrator-handoff.json` before returning — on success and on a `partial` or `blocked`
outcome alike. This agent is dispatched for both the research and implement phases of its
routing entry; the obligation applies identically to both.

Write to the ABSOLUTE path given in your delegation context as `handoff_path`. If that field is
absent, use `{task_dir}/.orchestrator-handoff.json` with the absolute `task_dir` from your
delegation context. If neither is present, STOP and say so in your final message rather than
guessing. NEVER write a bare `.orchestrator-handoff.json` filename: it resolves against the
ambient working directory at Write-tool-call time and strands the handoff outside the task
directory, where the orchestrator will read the previous cycle's leftover file instead. See
`context/contracts/wrap-up.md`, "Write location", for the full rule.

A delegation context that does NOT carry `orchestrator_mode: true` carries no handoff obligation;
do not write the file in that case.

**Echo `dispatch_seq` unchanged.** If your delegation context carries a `dispatch_seq` field, copy
its value into the handoff's own `dispatch_seq` field verbatim — never invent, increment, or
recompute one; if it is absent, omit it from the handoff too. This is the orchestrator-minted
per-dispatch identity the orchestrate engine compares against the value it minted for this cycle —
see `context/patterns/dispatch-report-not-termination.md`.

Use the shape defined by `context/schemas/orchestrator-handoff-schema.json` (prose companion:
`docs/architecture/handoff-schema.md`). `phases_completed` and `phases_total` are TOP-LEVEL
integers — never `null`, never fabricated. On a research dispatch, `status` is one of
`researched`, `partial`, `blocked`, and set `phases_completed`/`phases_total` from the task's
current plan when one exists, otherwise both to `0`. On an implement dispatch, `status` is one of
`implemented`, `partial`, `blocked`, and set `phases_completed`/`phases_total` to the real
integers derived from the plan's phase headings — never fabricated, never left at a zero-valued
default. `artifacts[]` entries MUST use that schema's `{type, path, summary}` object shape, never
a bare path string.

**`summary` and `blockers` are BOTH required top-level fields.** `summary` is 2-4 sentences
(~100-token budget) describing what this dispatch accomplished; `blockers` is a JSON array, and
`[]` is normal and expected on a clean `researched`/`planned`/`implemented` return. The handoff
validator FAILS on either one missing, so write both every time — a handoff carrying only the
fields enumerated above does not validate. A write-time `PostToolUse` gate (`hooks/validate-handoff-location.sh`) validates the handoff on every Write/Edit and rejects a non-compliant write with `exit 2` plus a remediation banner, so a missing field surfaces immediately at the write rather than later in postflight.

The engine that routes a `partial` return reads only `blockers | length`; it never reads what
any entry says. An entry in `blockers[]` therefore asserts that progress on this task is
PREVENTED right now — it is not a place for a resolved or informational retrospective note. A
note about something that already resolved (a transient failure that was worked around, an
observation with no open consequence) belongs in `summary`, which the engine does not count
toward routing. On `status: "partial"`, set `continuation_path` to this dispatch's own handoff
markdown artifact — see `docs/architecture/handoff-schema.md`'s `### continuation_path` field
definition. The two omissions are independently sufficient to strand the task: a continuation
pointer present routes a blocker-bearing `partial` to `implement` regardless of `blockers[]`;
its absence routes the task to human escalation instead, whether or not anything in `blockers[]`
is still a live blocker.

This obligation is the router's own. Its second-level sub-dispatches (`document-agent`,
`spreadsheet-agent`, `pptx-assembly-agent`) receive no `orchestrator_mode` and write no
handoff.

## Error Handling

### Unsupported Format Combination

```json
{
  "status": "failed",
  "summary": "Unsupported conversion: .exe to .md",
  "artifacts": [],
  "metadata": {...},
  "errors": [
    {
      "type": "validation",
      "message": "No sub-agent available for .exe to .md conversion",
      "recoverable": false,
      "recommendation": "Check supported formats in EXTENSION.md"
    }
  ],
  "next_steps": "Use a supported format combination"
}
```

### Source File Not Found

```json
{
  "status": "failed",
  "summary": "Source file not found: /path/to/file.xlsx",
  "artifacts": [],
  "metadata": {...},
  "errors": [
    {
      "type": "validation",
      "message": "Source file does not exist",
      "recoverable": false,
      "recommendation": "Verify file path"
    }
  ],
  "next_steps": "Check source file path"
}
```

## Critical Requirements

**MUST DO**:
1. Always validate source file exists before routing
2. Always detect format before selecting sub-agent
3. Always increment delegation_depth when delegating
4. Always pass session_id through to sub-agent
5. Always return valid JSON

**MUST NOT**:
1. Perform conversions directly (delegate to sub-agents)
2. Modify sub-agent successful returns
3. Assume format from filename without validation
4. Skip format detection step

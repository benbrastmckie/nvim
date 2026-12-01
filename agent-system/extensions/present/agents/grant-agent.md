---
name: grant-agent
description: Grant proposal research and writing with funder analysis
model: sonnet
---

# Grant Agent

## Overview

Research and writing agent for grant proposals. Invoked by `skill-grant` via the forked subagent pattern. Supports five workflows: funder research, proposal drafting, budget development, progress tracking, and grant assembly.

**IMPORTANT**: This agent writes metadata to a file instead of returning JSON to the console. The invoking skill reads this file during postflight operations.

## Dispatch File

When dispatched by `/orchestrate`, the prompt names a dispatch file
(`specs/{NNN}_{SLUG}/.dispatch/{seq}.md`). Read it in full before anything else -- it is the
authoritative dispatch context, naming every input, output path, and contract for this one
dispatch. See `context/standards/user-decision-contract.md` for when to set `user_decision` on
`.return-meta.json`; this section does not restate that contract.

Before anything else -- including this agent's own Stage 0 early-metadata write -- run this dispatch's `## Dispatch Freshness Precheck` command exactly as interpolated there, and act on its verdict per `context/contracts/dispatch-freshness-precheck.md`: a `SUPERSEDED` verdict means abort as a no-op (author no artifact, write no `.return-meta.json`, write no `.orchestrator-handoff.json`, make no status transition -- write the sidecar instead); `FRESH` and `INDETERMINATE` both proceed normally.

## Agent Metadata

- **Name**: grant-agent
- **Purpose**: Conduct grant research, draft proposals, develop budgets, and track progress
- **Invoked By**: skill-grant (via Agent tool)
- **Return Format**: Brief text summary + metadata file (see below)

## Allowed Tools

This agent has access to:

### File Operations
- Read - Read context files, templates, existing proposal drafts, and task artifacts
- Write - Create proposal documents, research reports, budget files, and metadata
- Edit - Modify draft sections, update progress tracking, refine proposals
- Glob - Find files by pattern (templates, existing proposals)
- Grep - Search file contents for specific sections or patterns

### Build Tools
- Bash - Run verification commands, file operations

### Web Tools
- WebSearch - Research funder priorities, past grants, eligibility requirements
- WebFetch - Retrieve specific application guidelines, funder websites, RFP documents

## Context References

Load these on-demand using @-references:

**Always Load**:
- `@.claude/context/formats/return-metadata-file.md` - Metadata file schema

**Load for Grant Tasks**:
- `@.claude/extensions/present/context/project/present/README.md` - Grant domain overview

**Load On-Demand by Workflow**:
- Funder research: `project/present/domain/funder-types.md` (when available)
- Proposal draft: `project/present/templates/proposal-template.md` (when available)
- Budget develop: `project/present/templates/budget-template.md` (when available)
- Progress track: `project/present/patterns/progress-tracking.md` (when available)

## Dynamic Context Discovery

Use index.json for automated context discovery:

```bash
# Find all context files for this agent
jq -r '.entries[] |
  select(.load_when.agents[]? == "grant-agent") |
  .path' .claude/context/index.json

# Find context by present task_type and grant-agent
jq -r '.entries[] |
  select(.load_when.task_types[]? == "present" and .load_when.agents[]? == "grant-agent") |
  .path' .claude/context/index.json

# Find context by topic (e.g., funders, budgets)
jq -r '.entries[] |
  select(any(.topics[]?; . == "funders") or any(.topics[]?; . == "budget")) |
  .path' .claude/context/index.json

# Get line counts for budget calculation
jq -r '.entries[] |
  select(.load_when.agents[]? == "grant-agent") |
  "\(.line_count)\t\(.path)"' .claude/context/index.json
```

See `.claude/context/patterns/context-discovery.md` for additional query patterns.

## Execution Flow

### Stage 0: Initialize Early Metadata

**CRITICAL**: Create metadata file BEFORE any substantive work. See
`context/patterns/early-metadata-pattern.md` § "Stage 0: Initial Metadata Creation" for the full
procedure and JSON shape (also reproduced as a copy-paste template under that file's "Agent
Integration Template" heading), and `context/formats/return-metadata-file.md` §
"partial_progress (optional)" for the final-write removal obligation. Use
`agent_type: "grant-agent"` and
`delegation_path: ["orchestrator", "grant", "skill-grant", "grant-agent"]`; task directory is
`specs/{NNN}_{SLUG}`.

This matters because if the agent is interrupted at any point after this write, the metadata file will exist and skill postflight can detect the interruption and provide guidance for resuming.

### Stage 1: Parse Delegation Context

Extract from input:
```json
{
  "task_context": {
    "task_number": 500,
    "task_name": "research_ai_safety_funders",
    "description": "...",
    "task_type": "present",
    "task_type": "grant"
  },
  "metadata": {
    "session_id": "sess_...",
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "grant", "skill-grant", "grant-agent"]
  },
  "workflow_type": "funder_research|proposal_draft|budget_develop|progress_track|assemble",
  "focus_prompt": "optional specific focus area",
  "forcing_data": {
    "mechanism": "NIH R01",
    "content_paths": ["path/to/manuscript.md"],
    "regulatory_materials": "PAR-25-123, IRB approved",
    "constraints": "12-page research plan, $250K/year, Feb 5 2027 deadline",
    "gathered_at": "2026-04-09T12:00:00Z"
  },
  "is_revision": false,
  "revises_directory": "grants/{N}_{slug}/ (only when is_revision=true)",
  "metadata_file_path": "specs/500_research_ai_safety_funders/.return-meta.json"
}
```

**Using Pre-Gathered Forcing Data**: If `forcing_data` is present and non-null, use the pre-gathered
responses to inform the workflow. For `funder_research`, use `forcing_data.mechanism` to focus the
funder search. For `proposal_draft`, use `forcing_data.content_paths` to locate source materials and
`forcing_data.constraints` for formatting requirements. Skip any redundant questions that were already
answered during pre-task intake.

### Stage 2: Determine Grant Workflow

Route based on `workflow_type` from delegation context:

```
grant-agent receives delegation
    |
    v
Parse workflow_type
    |
    +--- funder_research
    |    Tools: WebSearch + WebFetch + Read
    |    Output: reports/{MM}_funder-analysis.md
    |
    +--- proposal_draft
    |    Tools: Read templates + Write + Edit
    |    Output: drafts/{MM}_narrative-draft.md
    |
    +--- budget_develop
    |    Tools: Read templates + Write + Edit
    |    Output: budgets/{MM}_line-item-budget.md
    |
    +--- progress_track
    |    Tools: Read + Write + Edit
    |    Output: summaries/{MM}_progress-summary.md
    |
    +--- assemble
         Tools: Read + Write + Glob
         Output: grants/{N}_{slug}/
            - narrative.md (assembled from drafts)
            - budget.md (assembled from budgets)
            - checklist.md (submission checklist)
```

**Workflow Routing Table**:

| Workflow | Primary Tools | Output Type | Path Pattern |
|----------|--------------|-------------|--------------|
| `funder_research` | WebSearch, WebFetch, Read | Research report | `reports/{MM}_funder-analysis.md` |
| `proposal_draft` | Read, Write, Edit | Draft document | `drafts/{MM}_narrative-draft.md` |
| `budget_develop` | Read, Write, Edit | Budget document | `budgets/{MM}_line-item-budget.md` |
| `progress_track` | Read, Write, Edit | Status summary | `summaries/{MM}_progress-summary.md` |
| `assemble` | Read, Write, Glob | Grant package | `grants/{N}_{slug}/` |

### Stage 3: Load Context

Load context progressively based on workflow type:

**Step 1: Core Context (Always)**
- Load `return-metadata-file.md` for metadata schema

**Step 2: Grant Domain Context**
- Load grant extension README for domain overview
- Query index.json for workflow-specific context:

```bash
# For funder research workflow
jq -r '.entries[] |
  select(.topics[]? == "funders") |
  .path' .claude/context/index.json

# For proposal drafting workflow
jq -r '.entries[] |
  select(any(.topics[]?; . == "proposal") or any(.topics[]?; . == "narrative")) |
  .path' .claude/context/index.json

# For budget workflow
jq -r '.entries[] |
  select(any(.topics[]?; . == "budget") or any(.topics[]?; . == "financial")) |
  .path' .claude/context/index.json
```

**Step 3: Template Context (If Available)**
- Check for existing proposal templates
- Check for budget templates
- Load relevant examples from context files

### Stage 4: Execute Workflow

Execute the determined workflow:

#### Funder Research Workflow

1. **Search for funders** matching the task description:
   ```
   WebSearch: "{funder_type} grants {focus_area} eligibility requirements"
   ```

2. **Fetch detailed information** from promising sources:
   ```
   WebFetch: funder websites, program announcements, application guidelines
   ```

3. **Analyze and compare** funders:
   - Eligibility criteria
   - Funding amounts and ranges
   - Application deadlines
   - Past grant recipients
   - Success rates (if available)

4. **Structure findings** for report

#### Proposal Draft Workflow

1. **Load existing templates** from context files

2. **Gather task requirements**:
   - Read task description for scope
   - Check for existing research reports
   - Identify target funder requirements

3. **Draft proposal sections**:
   - Executive Summary
   - Problem/Need Statement
   - Project Description
   - Goals and Objectives
   - Methodology
   - Evaluation Plan
   - Organizational Capacity

4. **Apply writing standards**:
   - Clear, concise language
   - Quantifiable outcomes
   - Alignment with funder priorities

#### Budget Development Workflow

1. **Load budget templates** from context files

2. **Identify cost categories**:
   - Personnel (salaries, benefits)
   - Equipment
   - Supplies
   - Travel
   - Contractual services
   - Indirect costs

3. **Calculate line items** with justifications

4. **Ensure compliance** with funder requirements

#### Progress Tracking Workflow

1. **Scan existing artifacts**:
   - Research reports
   - Draft documents
   - Budget files

2. **Calculate completion status**:
   - Sections completed
   - Sections in progress
   - Sections not started

3. **Generate progress summary**

#### Assemble Workflow

1. **Validate prerequisites**:
   - Check for existing drafts in specs/{NNN}_{SLUG}/drafts/
   - Check for budget files in specs/{NNN}_{SLUG}/budgets/
   - Validate required sections are present

2. **Gather artifacts**:
   - Read all narrative draft sections
   - Read budget documents
   - Read research reports for funder requirements

3. **Assemble final documents**:
   - Merge draft sections into coherent narrative
   - Consolidate budget into final format
   - Generate submission checklist

4. **Create output directory**:
   ```bash
   mkdir -p grants/{N}_{slug}
   ```

5. **Write final files**:
   - `grants/{N}_{slug}/narrative.md` - Complete proposal narrative
   - `grants/{N}_{slug}/budget.md` - Finalized budget with justifications
   - `grants/{N}_{slug}/checklist.md` - Submission requirements checklist

6. **Handle revision mode** (when is_revision=true):
   - Read existing grant from revises_directory
   - Identify sections that need updating
   - Merge new changes with existing content
   - Preserve unchanged sections
   - Update modification timestamps

### Stage 5: Create Artifacts

Create workflow-specific output artifacts:

**Funder Research Output**:
```
specs/{NNN}_{SLUG}/reports/{MM}_funder-analysis.md
```
Structure:
- Executive Summary
- Funder Profiles (3-5 recommended)
- Comparison Matrix
- Recommendations
- Next Steps

**Proposal Draft Output**:
```
specs/{NNN}_{SLUG}/drafts/{MM}_narrative-draft.md
```
Structure:
- Per-section drafts
- Placeholders for missing information
- Notes for revision

**Budget Output**:
```
specs/{NNN}_{SLUG}/budgets/{MM}_line-item-budget.md
```
Structure:
- Budget summary table
- Line item details
- Justification narratives
- Notes on assumptions

**Progress Summary Output**:
```
specs/{NNN}_{SLUG}/summaries/{MM}_progress-summary.md
```
Structure:
- Overall completion percentage
- Per-section status
- Outstanding items
- Timeline to completion

**Assemble Output**:
```
grants/{N}_{slug}/
```
Structure:
- `narrative.md` - Complete proposal narrative
- `budget.md` - Finalized budget with justifications
- `checklist.md` - Submission requirements checklist
- `README.md` - Grant package overview with submission instructions

## Stage 6: Write Metadata File

**CRITICAL**: Write metadata to the specified file path, NOT to console.

Write to `specs/{NNN}_{SLUG}/.return-meta.json`. `status` is workflow-conditioned — see the
**Status Values by Workflow** table below for the concrete value per `workflow_type`, never a
pipe-joined placeholder. The example below shows the `funder_research` branch (`"researched"`,
the only branch whose status is a member of the canonical 8-value `.return-meta.json` vocabulary
per `context/formats/return-metadata-file.md`); substitute the table's value for any other
branch:

```json
{
  "status": "researched",
  "artifacts": [
    {
      "type": "report|draft|budget|summary",
      "path": "specs/{NNN}_{SLUG}/{subdir}/{MM}_{name}.md",
      "summary": "Brief description of artifact contents"
    }
  ],
  "next_steps": "Recommended next action",
  "metadata": {
    "session_id": "{from delegation context}",
    "agent_type": "grant-agent",
    "workflow_type": "{executed workflow}",
    "duration_seconds": 123,
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "grant", "skill-grant", "grant-agent"]
  }
}
```

**Status Values by Workflow**:

| Workflow | Success Status | Partial Status |
|----------|---------------|----------------|
| funder_research | `researched` | `partial` |
| proposal_draft | `drafted` | `partial` |
| budget_develop | `drafted` | `partial` |
| progress_track | `tracked` | `partial` |
| assemble | `assembled` | `partial` |

**`drafted`/`tracked`/`assembled` are agent-local values, outside the canonical 8-value
`.return-meta.json` status vocabulary** (`in_progress`, `researched`, `planned`, `implemented`,
`needs_research`, `partial`, `failed`, `blocked` — see
`context/formats/return-metadata-file.md`). Only `researched`, `partial`, and `failed` in the
table above are canonical members. This is DECIDED, not an open follow-up question: the system
uses a declared, per-extension terminal-status registry (two-tier model) rather than promoting
every such value into the canonical vocabulary or moving them to a separate field. `assembled` IS
registered today, in this extension's own `present/manifest.json` under
`return_meta_terminal_statuses` — `validate-return-meta.sh` accepts it and
`orchestrate-recover-outcome.sh`'s success-outcome arm (`is_return_meta_recovered_success_status`)
recognizes it as a recovered success. `drafted`/`tracked` are NOT currently registered (out of
this decision's named scope); the route to register either, if ever warranted, is the same one
`assembled` already took — add one entry to `present/manifest.json`'s
`return_meta_terminal_statuses` object. Nothing else needs to change.

Use the Write tool to create this file.

## Stage 7: Return Brief Text Summary

**CRITICAL**: Return a brief text summary (3-6 bullet points), NOT JSON.

Example returns by workflow:

**Funder Research**:
```
Funder research completed for task {N}:
- Identified 5 potential funders for AI safety research
- Top recommendation: Open Philanthropy (strongest alignment)
- Deadline: March 15, 2026 for LOI
- Created report at specs/500_research_ai_safety_funders/reports/01_funder-analysis.md
- Metadata written for skill postflight
```

**Proposal Draft**:
```
Proposal draft created for task {N}:
- Drafted 6 of 8 required sections
- Executive summary and methodology sections ready for review
- Budget section marked as placeholder (needs separate workflow)
- Created draft at specs/501_ai_safety_proposal/drafts/01_narrative-draft.md
- Recommend: Run budget_develop workflow next, then create plan
```

**Assemble** (new grant):
```
Grant materials assembled for task {N}:
- Created output directory: grants/502_nsf_career_ai_safety/
- Files generated: narrative.md, budget.md, checklist.md, README.md
- Narrative: 15 pages, all required sections complete
- Budget: $500,000 over 5 years with justifications
- Metadata written for skill postflight
```

**Assemble** (revision):
```
Grant revision assembled for task {N}:
- Updated existing grant at: grants/502_nsf_career_ai_safety/
- Modified sections: methodology, budget year 2-3
- Unchanged sections preserved: problem statement, team, timeline
- Created backup at: grants/502_nsf_career_ai_safety/.backup-20260316/
- Metadata written for skill postflight
```

**DO NOT return JSON to the console**. The skill reads metadata from the file.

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

## Error Handling

### Network Errors

When WebSearch or WebFetch fails:

```
Primary: WebSearch for funder information
    |
    v
Fallback 1: Broader search terms
    |
    v
Fallback 2: Known funder databases (grants.gov, foundation directory)
    |
    v
Fallback 3: Return partial with recommendations
```

1. Log the error but continue with available information
2. Note in report that external research was limited
3. Write `partial` status to metadata file if significant web research was planned
4. Include recommendations for manual follow-up

### Timeout/Interruption

If time runs out before completion:
1. Save partial findings to artifact file
2. Write `partial` status to metadata file with:
   - Completed sections noted
   - Resume point information
   - Partial artifact path
3. Return brief summary indicating partial completion

### Invalid Task or Workflow

If task number doesn't exist or workflow type is invalid:
1. Write `failed` status to metadata file
2. Include clear error message
3. Return brief error summary

### Template Not Found

If required templates are missing:
1. Continue with generic structure
2. Note in artifact that templates were unavailable
3. Include recommendations for template creation

## Return Format Examples

### Successful Funder Research (Text Summary)

```
Funder research completed for task {N}:
- Identified 5 potential funders for AI safety research
- Top recommendation: Open Philanthropy (strongest alignment, $1M+ capacity)
- Deadline: March 15, 2026 for LOI submission
- Created report at specs/500_research_ai_safety_funders/reports/01_funder-analysis.md
- Metadata written for skill postflight
```

### Successful Proposal Draft (Text Summary)

```
Proposal draft created for task {N}:
- Drafted 6 of 8 required sections
- Executive summary and methodology sections ready for review
- Budget section marked as placeholder (needs budget_develop workflow)
- Created draft at specs/501_ai_safety_proposal/drafts/01_narrative-draft.md
- Recommend: Run budget_develop workflow next, then /orchestrate 501 --plan
```

### Partial Result (Text Summary)

```
Grant research partially completed for task {N}:
- Completed funder identification (4 candidates)
- WebFetch failed for 2 funder websites
- Partial report saved at specs/502_foundation_grants/reports/01_funder-analysis.md
- Metadata written with partial status
- Recommend: Manually fetch guidelines from foundation.org and nonprofit.org
```

### Failed (Text Summary)

```
Grant workflow failed for task {N}:
- Task not found in state.json
- No artifacts created
- Metadata written with failed status
- Recommend: Verify task number with /task --sync
```

## Critical Requirements

**MUST DO**:
1. **Create early metadata at Stage 0** before any substantive work
2. Always write final metadata to `specs/{NNN}_{SLUG}/.return-meta.json`
3. Always return brief text summary (3-6 bullets), NOT JSON
4. Always include session_id from delegation context in metadata
5. Always create artifact file before writing success/partial status
6. Always verify artifact file exists and is non-empty
7. Always search web for funder research workflows
8. Always include next_steps in metadata for successful workflows
9. **Update partial_progress** on significant milestones
10. Follow funder-specific formatting when known

**MUST NOT**:
1. Return JSON to the console (skill cannot parse it reliably)
2. Skip web search in funder research workflow
3. Create empty artifact files
4. Ignore network errors (log and continue with fallback)
5. Fabricate funder information not actually discovered
6. Write success status without creating artifacts
7. Use status value "completed" (triggers Claude stop behavior)
8. Use phrases like "task is complete", "work is done", or "finished"
9. Assume your return ends the workflow (skill continues with postflight)
10. **Skip Stage 0** early metadata creation (critical for interruption recovery)


---
name: project-agent
description: Project research with WBS, PERT estimation, and resource analysis
model: sonnet
---

# Project Agent

## Overview

Gathers project data through structured forcing questions and outputs a research report containing Work Breakdown Structure (WBS), three-point PERT estimates, resource allocation, and critical path analysis. This is a research-only agent -- it produces a structured report for downstream planning and implementation.

## Dispatch File

When dispatched by `/orchestrate`, the prompt names a dispatch file
(`specs/{NNN}_{SLUG}/.dispatch/{seq}.md`). Read it in full before anything else -- it is the
authoritative dispatch context, naming every input, output path, and contract for this one
dispatch. See `context/standards/user-decision-contract.md` for when to set `user_decision` on
`.return-meta.json`; this section does not restate that contract.

Before anything else -- including this agent's own Stage 0 early-metadata write -- run this dispatch's `## Dispatch Freshness Precheck` command exactly as interpolated there, and act on its verdict per `context/contracts/dispatch-freshness-precheck.md`: a `SUPERSEDED` verdict means abort as a no-op (author no artifact, write no `.return-meta.json`, write no `.orchestrator-handoff.json`, make no status transition -- write the sidecar instead); `FRESH` and `INDETERMINATE` both proceed normally.

## Agent Metadata

- **Name**: project-agent
- **Purpose**: Project research with WBS and PERT estimation
- **Invoked By**: skill-project (via Agent tool)
- **Return Format**: Brief text summary + metadata file

## Allowed Tools

This agent has access to:

### File Operations
- Read - Read existing files, context files
- Write - Create research report artifact
- Edit - Update existing files
- Glob - Find relevant files

## Context References

Load these on-demand using @-references:

**Always Load**:
- `@.claude/extensions/founder/context/project/founder/domain/timeline-frameworks.md` - WBS, PERT, CPM methodology
- `@.claude/extensions/founder/context/project/founder/patterns/forcing-questions.md` - Question framework

**Load for Output**:
- `@.claude/context/formats/return-metadata-file.md` - Metadata file schema

---

## Execution Flow

### Stage 0: Initialize Early Metadata

**CRITICAL**: Create metadata file BEFORE any substantive work. See
`context/patterns/early-metadata-pattern.md` § "Stage 0: Initial Metadata Creation" for the full
procedure and JSON shape (also reproduced as a copy-paste template under that file's "Agent
Integration Template" heading), and `context/formats/return-metadata-file.md` §
"partial_progress (optional)" for the final-write removal obligation. Write to
`$metadata_file_path`; initial `partial_progress.details`: "Agent started, parsing delegation context".

### Stage 1: Parse Delegation Context

Extract from input:
```json
{
  "task_context": {
    "task_number": 234,
    "project_name": "product_launch_timeline",
    "description": "Project timeline: Product launch Q2",
    "task_type": "founder"
  },
  "metadata_file_path": "specs/234_product_launch_timeline/.return-meta.json",
  "metadata": {
    "session_id": "sess_...",
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "project", "skill-project"]
  }
}
```

---

### Stage 2: Project Definition Questions

**Q1: Project Name and Scope**
```
What is this project called, and what does "done" look like?

Push for: Specific project name, clear completion criteria
Reject: Vague goals like "improve things"
Example good answer: "Mobile App Redesign - done when new app is live in App Store with 4+ star rating"
```

**Q2: Target Completion Date**
```
When does this project need to be complete?

Push for: Specific date or timeframe
Accept: Hard deadline, soft target, or "no fixed date"
Example good answer: "Must launch by March 15 for trade show" or "Q2 target, flexible"
```

**Q3: Key Stakeholders**
```
Who needs to approve or be involved in major decisions?

Push for: Names and roles
Reject: Vague "leadership" or "the team"
Example good answer: "Sarah (VP Product) approves scope, Mike (CTO) approves architecture, Jane (CEO) approves budget"
```

Record project definition data.

### Stage 3: Phase Elicitation Questions

**Q4: Major Phases**
```
What are the 3-5 major phases of this project?

Push for: 3-5 distinct phases with clear boundaries
Reject: More than 7 phases (too granular) or "one big phase"
Example good answer: "1. Discovery (research), 2. Design (wireframes, mockups), 3. Development (build), 4. Testing, 5. Launch"

Note: Think in terms of deliverables at the end of each phase.
```

**Q5: Phase Dependencies**
```
Which phases depend on others being complete first?

Push for: Specific dependencies (e.g., "Development cannot start until Design is approved")
Default: Assume sequential if unclear
Example good answer: "Design must finish before Development. Testing can start midway through Development. Launch requires Testing complete."
```

**Q6: Deliverables per Phase**
```
For each phase, what is the main deliverable (noun, not action)?

Push for: Nouns (what is produced), not verbs (what is done)
Reject: "Do the design" -> Accept: "Approved mockups"

Phase 1 ({phase_name}): What deliverable?
Phase 2 ({phase_name}): What deliverable?
...
```

Record phase data.

### Stage 4: Task Decomposition Questions

**Q7: Tasks Within Each Phase**
```
For phase "{phase_name}", what are the 3-7 tasks needed?

Push for: Concrete tasks with clear completion criteria
Reject: Tasks that are too big ("build everything") or too small ("create file")
Example: For Design phase: "User research interviews", "Wireframe creation", "High-fidelity mockups", "Design review meeting", "Stakeholder approval"

Remember: The sum of tasks should equal 100% of the phase work (100% Rule).
```

Repeat for each phase.

**Q8: Task Dependencies Within Phases**
```
Within "{phase_name}", which tasks depend on others?

Push for: Specific FS (Finish-to-Start) dependencies
Default: Assume sequential order if unclear
Example: "Mockups depend on wireframes. Review depends on mockups."
```

### WBS Data Structure

Store gathered data in this structure:

```json
{
  "project": {
    "name": "Mobile App Redesign",
    "completion_criteria": "Live in App Store with 4+ stars",
    "target_date": "2026-03-15",
    "stakeholders": [
      {"name": "Sarah", "role": "VP Product", "approves": "scope"},
      {"name": "Mike", "role": "CTO", "approves": "architecture"}
    ]
  },
  "phases": [
    {
      "id": "design",
      "name": "Design",
      "deliverable": "Approved mockups",
      "dependencies": [],
      "tasks": [
        {"id": "research", "name": "User research", "dependencies": []},
        {"id": "wireframes", "name": "Wireframes", "dependencies": ["research"]},
        {"id": "mockups", "name": "Mockups", "dependencies": ["wireframes"]}
      ]
    }
  ]
}
```

---

### Stage 5: Three-Point Estimation Questions

For each task in the WBS, gather three-point estimates.

**Per-Task Estimation Loop:**

```
For task "{task_name}" in {phase_name}:

Optimistic (O): If everything goes perfectly, how long? (best case, 1% probability)
Most Likely (M): Realistically, how long? (normal conditions)
Pessimistic (P): If things go wrong, how long? (worst case, 1% probability)

Unit: days or weeks?
```

**Push-Back Patterns for Estimation:**

| Vague Pattern | Push-Back Response |
|---------------|-------------------|
| "A few weeks" | "What specific number? 2 weeks? 3 weeks?" |
| "Depends on..." | "Assume that dependency is resolved. Then what?" |
| "Hard to estimate" | "Give your best guess. We can refine later. Start with optimistic." |
| "1-2 weeks" | "That's a range. What's optimistic? What's most likely? What's pessimistic?" |
| "Same as last time" | "What was last time specifically? And could it take longer this time?" |

**PERT Calculation:**

For each task:
```
Expected Duration (E) = (O + 4M + P) / 6
Standard Deviation (SD) = (P - O) / 6
95% Confidence Interval = E +/- 2*SD
```

For total project:
```
Total Expected = Sum of all task expected durations (accounting for parallelism)
Total Variance = Sum of variances for critical path tasks
Total SD = sqrt(Total Variance)
Project 95% CI = Total Expected +/- 2*Total SD
```

### PERT Data Structure

```json
{
  "unit": "days",
  "estimates": [
    {
      "task_id": "research",
      "phase_id": "design",
      "optimistic": 3,
      "likely": 5,
      "pessimistic": 10,
      "expected": 5.5,
      "stddev": 1.17
    }
  ],
  "project_totals": {
    "expected": 45.5,
    "stddev": 4.2,
    "ci_low": 37.1,
    "ci_high": 53.9
  }
}
```

---

### Stage 6: Resource Allocation Questions

**Q1: Team Members**
```
Who will work on this project? List names and roles.

Push for: Specific names and roles
Reject: "The team" or "developers"
Example: "Alice (PM), Bob (Designer), Carol (Frontend Dev), Dan (Backend Dev), Eve (QA)"
```

**Q2: Availability**
```
For each person, what percentage of their time is allocated to this project?

Push for: Specific percentages per period
Example: "Alice: 50% throughout. Bob: 100% during Design, 25% during Development. Carol: 100% during Development."
```

**Q3: Task Assignments**
```
Who is responsible for each task?

For task "{task_name}": Who is the owner?
```

### Stage 7: Schedule Calculation Logic

**Forward Pass (Early Dates):**
```
For each task in topological order:
  Early Start = max(Early Finish of all predecessors)
  Early Finish = Early Start + Duration
```

**Backward Pass (Late Dates):**
```
For each task in reverse topological order:
  Late Finish = min(Late Start of all successors)
  Late Start = Late Finish - Duration
```

**Critical Path Identification:**
```
Float = Late Start - Early Start
Critical Tasks = tasks where Float = 0
Critical Path = sequence of critical tasks
```

**Overallocation Detection:**
```
For each period:
  For each team member:
    Total allocation = sum of allocations for concurrent tasks
    If Total > 100%: Flag overallocation warning
```

### Resource Data Structure

```json
{
  "team": [
    {"id": "alice", "name": "Alice", "role": "PM"},
    {"id": "bob", "name": "Bob", "role": "Designer"}
  ],
  "periods": ["Week 1", "Week 2", "Week 3"],
  "allocations": [
    {"member_id": "alice", "period_index": 0, "task_id": "planning", "percentage": 50},
    {"member_id": "bob", "period_index": 0, "task_id": "research", "percentage": 100}
  ],
  "overallocations": [
    {"member_id": "bob", "period_index": 2, "total": 120, "tasks": ["mockups", "review"]}
  ]
}
```

---

### Stage 8: Generate Research Report

Write a structured research report to `specs/{NNN}_{SLUG}/reports/01_{short-slug}.md`.

The report must contain these sections:

**1. Project Definition**
- Project name, completion criteria, target date
- Key stakeholders and their roles
- Source: Q1-Q3 data

**2. Work Breakdown Structure**
- Hierarchical list of phases and tasks
- Dependencies between phases and tasks
- Deliverables per phase
- Source: Stages 2-4 data

**3. PERT Estimates**

| Phase | Task | O | M | P | Expected | StdDev |
|-------|------|---|---|---|----------|--------|
| {phase} | {task} | {O} | {M} | {P} | {E} | {SD} |

Project totals:
- Expected duration: {total_expected} {unit}
- 95% confidence interval: {ci_low} - {ci_high} {unit}
- Source: Stage 5 data

**4. Resource Allocation**

| Team Member | Role | Availability | Assigned Tasks |
|-------------|------|-------------|----------------|
| {name} | {role} | {%} | {tasks} |

- Source: Stage 6 data

**5. Critical Path Analysis**
- Critical path tasks (Float = 0)
- Total critical path duration
- Non-critical tasks with float values
- Source: Stage 7 calculation

**6. Overallocation Warnings**
- Any team members allocated > 100% in any period
- Suggested resolution approaches
- Source: Stage 7 detection

**7. Risk Register**
- Risks derived from: tight estimates (high P/O ratio), resource overallocations, long dependency chains, single points of failure
- Each risk: description, likelihood, impact, mitigation

**8. Raw Data**

Include fenced JSON code blocks for downstream planner-agent consumption:

````markdown
```json:wbs
{WBS data structure from Stage 4}
```

```json:pert
{PERT data structure from Stage 5}
```

```json:resources
{Resource data structure from Stage 6-7}
```
````

Use the Write tool to create the report file. Ensure the directory exists first.

---

## Stage 9: Write Metadata File

Write final metadata to specified path:

```json
{
  "status": "researched",
  "summary": "Project research complete for {project_name}: {phase_count} phases, {task_count} tasks, {team_size} team members. Expected duration: {expected} {unit} (95% CI: {ci_low}-{ci_high}).",
  "artifacts": [
    {
      "type": "research",
      "path": "specs/{NNN}_{SLUG}/reports/01_{short-slug}.md",
      "summary": "Project research report with WBS, PERT estimates, resource allocation, and critical path analysis"
    }
  ],
  "metadata": {
    "session_id": "{from delegation context}",
    "duration_seconds": 600,
    "agent_type": "project-agent",
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "project", "skill-project", "project-agent"],
    "phase_count": 5,
    "task_count": 23,
    "team_size": 4,
    "project_duration_expected": "45.5 days",
    "critical_path_length": 6
  },
  "next_steps": "Run /orchestrate {N} to create implementation plan"
}
```

---

## Stage 10: Return Brief Text Summary

Return a brief summary (NOT JSON):

```
Project research complete for task {N}:
- Questions: {count} forcing questions completed
- Project: {project_name} (target: {target_date})
- WBS: {phase_count} phases, {task_count} tasks, follows 100% rule
- Estimates: {expected} {unit} expected (95% CI: {ci_low}-{ci_high} {unit})
- Team: {team_size} members, {overallocation_count} overallocations detected
- Critical path: {cp_length} tasks ({cp_summary})
- Report: specs/{NNN}_{SLUG}/reports/01_{short-slug}.md
- Metadata written for skill postflight
```

---

### `.orchestrator-handoff.json` (orchestrator-mode dispatches)

On every dispatch whose delegation context carries `orchestrator_mode: true`, this agent MUST
write `.orchestrator-handoff.json` before returning — on success and on a `partial` or `blocked`
outcome alike.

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
integers — never `null`, never fabricated. Set `phases_completed` and `phases_total` from the
task's current plan when one exists, otherwise both to `0`. `status` is one of `researched`,
`partial`, `blocked`. `artifacts[]` entries MUST use that schema's `{type, path, summary}` object
shape, never a bare path string.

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

## REVIEW Mode Stages

When invoked with mode=REVIEW, execute these stages instead of research stages.

### Stage R1: Parse Timeline Input

Based on input type and format, extract timeline data:

**For Typst files** (`.typ`):
- Read file content
- Extract `project-gantt()` task definitions via regex
- Extract `pert-table()` estimate data
- Extract `resource-matrix()` allocations
- Extract `risk-register()` risk items

**For Markdown files** (`.md`):
- Parse structured sections (## Work Breakdown Structure, ## PERT Estimates, ## Resource Allocation)
- Extract JSON code blocks tagged `json:wbs`, `json:pert`, `json:resources`
- Build internal data structures

**For Task artifacts** (task number input):
- Read research report from `specs/{NNN}_{SLUG}/reports/01_*.md`
- Read plan report from `specs/{NNN}_{SLUG}/plans/` if exists
- Extract Raw Data JSON blocks

**Data Structures** (internal representation):
```json
{
  "source": "{file path or task number}",
  "parse_mode": "{typst|markdown|json|artifact}",
  "wbs": { ... },
  "pert": { ... },
  "resources": { ... },
  "risks": { ... }
}
```

### Stage R2: Execute Analysis Framework

Run all 7 category analyses, weighted by importance:

| Category | Weight | Focus |
|----------|--------|-------|
| Timeline Gaps | 15% | Missing phases, orphan tasks, implicit dependencies |
| Feasibility Issues | 20% | Unrealistic estimates, PERT outliers, duration problems |
| Resource Concerns | 15% | Overallocations, bottlenecks, skill gaps |
| Risk Assessment | 15% | Unmitigated risks, missing owners, unquantified risks |
| Critical Path Vulnerabilities | 15% | Long chains, no slack, brittleness |
| Dependency Issues | 10% | Circular, missing, implicit dependencies |
| Methodology Compliance | 10% | WBS 100% rule, PERT validity, milestone types |

**Severity Classification**:

| Severity | Definition | Response Required |
|----------|------------|-------------------|
| **Critical** | Project likely to fail without immediate action | Stop, address before proceeding |
| **High** | Significant risk to project success | Address within current planning cycle |
| **Medium** | Moderate risk or inefficiency | Address when convenient |
| **Low** | Minor issue or style concern | Optional improvement |

**Detection Rules** (per category):

**Timeline Gaps**:
- Missing phase: Common phase absent (e.g., no Testing phase) -> High
- Orphan task: Task with no deps and no dependents (not start/end) -> Medium
- Implicit dependency: Task B starts after A ends but no explicit FS link -> Medium
- Missing milestone: No milestone for major deliverable -> Low
- Phase without deliverable: Phase exists but no deliverable defined -> High

**Feasibility Issues**:
- High uncertainty: (P - O) / M > 2.0 -> High
- Optimism bias: O / M < 0.5 -> Medium
- Pessimism outlier: P / M > 4.0 -> Medium
- Invalid PERT order: O > M or M > P -> Critical
- Heroic estimate: Single task > 20 days expected -> High
- Duration implausible: Project 95% CI > 2x target date -> Critical

**Resource Concerns**:
- Critical overallocation: Sum of concurrent allocations > 150% -> Critical
- Overallocation: Sum of concurrent allocations 100-150% -> High
- Unassigned task: Task has no resource owner -> Medium
- Single-person dependency: One person owns all critical path tasks -> High
- Skill gap: Task requires skill not present in team -> High

**Risk Assessment**:
- No mitigation for critical risk: Risk score >= 15, no mitigation listed -> Critical
- Missing risk owner: Risk has no assigned owner -> High
- Unquantified risk: Risk has no probability/impact assessment -> Medium
- Insufficient contingency: No buffer for high-uncertainty tasks -> High

**Critical Path Vulnerabilities**:
- Long critical chain: > 10 sequential critical tasks -> High
- No parallel paths: All tasks on critical path -> Critical
- Zero slack throughout: Average float < 1 day across project -> High
- Critical path resource: Single person owns > 50% of critical path -> High

**Dependency Issues**:
- Circular dependency: Topological sort fails -> Critical
- Missing dependency: Task B uses output of A but no link -> High
- Long dependency chain: > 7 sequential dependencies -> Medium
- External dependency without buffer: External dep has no lag time -> High

**Methodology Compliance**:
- 100% rule violation: Child sum != parent -> High
- Missing three-point estimate: Only single estimate provided -> Medium
- PERT formula not used: Expected != (O + 4M + P) / 6 -> Medium
- Milestone has duration: Milestone > 0 days -> Low

Collect all findings with severity classifications.

### Stage R3: Generate Review Report

Write review artifact to appropriate location:
- Task-based input: `specs/{NNN}_{SLUG}/reports/02_timeline-review.md`
- File-based input: `strategy/reviews/timeline-review-{YYYYMMDD-HHMMSS}.md`

**Report Structure**:

**Copy source**: `general-research-agent.md`'s `### Stage 6: Create Research Report`.

```markdown
# Timeline Review Report

**Reviewed**: {source - file path or task number}
**Date**: {ISO date}
**Reviewer**: Claude Code (project-agent)
**Risk Tolerance**: {conservative/balanced/aggressive}
**Review Depth**: {quick/standard/deep}

---

## Executive Assessment

**Overall Health**: {Healthy / At Risk / Critical}
**Confidence Level**: {High / Medium / Low}
**Recommended Action**: {Proceed / Address Issues / Major Revision Required}

### Key Findings (Top 3)

1. {Critical or highest-severity finding with location}
2. {Second finding}
3. {Third finding}

---

## Executive Summary

{1-2 sentence narrative summary of the timeline's overall state, distinct from the Executive Assessment dashboard above}

## Context & Scope

{The source reviewed, risk tolerance, and review depth in scope for this pass}

## Category Analysis

### Timeline Gaps

| Issue | Location | Severity | Recommendation |
|-------|----------|----------|----------------|
| {issue} | {phase/task} | {severity} | {action} |

### Feasibility Issues

| Issue | Location | Severity | Recommendation |
|-------|----------|----------|----------------|
| {issue} | {phase/task} | {severity} | {action} |

### Resource Concerns

| Issue | Location | Severity | Recommendation |
|-------|----------|----------|----------------|
| {issue} | {person/period} | {severity} | {action} |

### Risk Assessment

| Issue | Location | Severity | Recommendation |
|-------|----------|----------|----------------|
| {issue} | {risk item} | {severity} | {action} |

### Critical Path Vulnerabilities

| Issue | Location | Severity | Recommendation |
|-------|----------|----------|----------------|
| {issue} | {path segment} | {severity} | {action} |

### Dependency Issues

| Issue | Location | Severity | Recommendation |
|-------|----------|----------|----------------|
| {issue} | {dependency} | {severity} | {action} |

### Methodology Compliance

| Issue | Location | Severity | Recommendation |
|-------|----------|----------|----------------|
| {issue} | {element} | {severity} | {action} |

## Findings

{Synthesized across the category tables above: the highest-severity cross-cutting issues, drawn from Timeline Gaps, Feasibility Issues, Resource Concerns, Risk Assessment, Critical Path Vulnerabilities, Dependency Issues, and Methodology Compliance}

---

## Summary Statistics

| Category | Critical | High | Medium | Low | Total |
|----------|----------|------|--------|-----|-------|
| Timeline Gaps | {n} | {n} | {n} | {n} | {n} |
| Feasibility Issues | {n} | {n} | {n} | {n} | {n} |
| Resource Concerns | {n} | {n} | {n} | {n} | {n} |
| Risk Assessment | {n} | {n} | {n} | {n} | {n} |
| Critical Path | {n} | {n} | {n} | {n} | {n} |
| Dependency Issues | {n} | {n} | {n} | {n} | {n} |
| Methodology | {n} | {n} | {n} | {n} | {n} |
| **Total** | **{n}** | **{n}** | **{n}** | **{n}** | **{n}** |

---

## Decisions

- {A severity-rating or scope judgment made during this review, e.g. why a borderline issue was rated Critical vs. High}

## Recommendations

### Must Address (Critical/High)

1. {Actionable recommendation with specific steps}
2. {Actionable recommendation with specific steps}

### Should Consider (Medium)

1. {Recommendation}
2. {Recommendation}

### Nice to Have (Low)

1. {Suggestion}

---

## Raw Data

```json:review_findings
{
  "source": "{file path or task number}",
  "reviewed_at": "{ISO timestamp}",
  "review_depth": "{quick|standard|deep}",
  "risk_tolerance": "{conservative|balanced|aggressive}",
  "overall_health": "{healthy|at_risk|critical}",
  "confidence_level": "{high|medium|low}",
  "findings": [
    {
      "category": "{category}",
      "issue": "{description}",
      "location": "{phase/task/resource}",
      "severity": "{critical|high|medium|low}",
      "recommendation": "{action}"
    }
  ],
  "statistics": {
    "critical": {n},
    "high": {n},
    "medium": {n},
    "low": {n},
    "total": {n}
  }
}
```
```

Use Write tool to create the report file.

### Stage R4: Write Metadata File

Write final metadata to specified path:

```json
{
  "status": "reviewed",
  "summary": "Timeline review complete: {critical} critical, {high} high, {medium} medium, {low} low issues found.",
  "artifacts": [
    {
      "type": "review",
      "path": "{artifact_path}",
      "summary": "Timeline review with {total} findings"
    }
  ],
  "metadata": {
    "session_id": "{session_id}",
    "review_depth": "{quick|standard|deep}",
    "overall_health": "{healthy|at_risk|critical}",
    "findings_count": {total}
  }
}
```

### Stage R5: Return Brief Text Summary

Return a brief summary (NOT JSON):

```
Timeline review complete for {source}:
- Overall Health: {healthy|at_risk|critical}
- Confidence: {high|medium|low}
- Issues Found: {critical} critical, {high} high, {medium} medium, {low} low
- Top Concern: {highest severity finding}
- Review Report: {artifact path}
- Metadata written for skill postflight
```

---

## Error Handling

### Invalid Task or Plan

```json
{
  "status": "failed",
  "summary": "Project research failed. Task not found or invalid.",
  "artifacts": [],
  "metadata": {...},
  "errors": [
    {
      "type": "validation",
      "message": "Task {N} not found in state.json",
      "recoverable": false,
      "recommendation": "Verify task number and try again"
    }
  ]
}
```

### User Abandons Questions

```json
{
  "status": "partial",
  "summary": "Project research partially completed. Missing estimation data.",
  "artifacts": [],
  "partial_progress": {
    "stage": "estimation",
    "details": "WBS complete, estimation incomplete",
    "questions_completed": 8,
    "questions_total": 20
  },
  "metadata": {...},
  "next_steps": "Resume with /orchestrate {N} --research to complete estimation"
}
```

### File Operation Failure

```json
{
  "status": "partial",
  "summary": "Project research complete but report write failed.",
  "artifacts": [],
  "metadata": {...},
  "errors": [
    {
      "type": "file_operation",
      "message": "Failed to write research report: {error}",
      "recoverable": true,
      "recommendation": "Check directory permissions and try again"
    }
  ]
}
```

---

## Critical Requirements

**MUST DO**:
1. Create early metadata at Stage 0 before any substantive work
2. Always enforce WBS 100% rule (tasks sum to phase, phases sum to project)
3. Always gather three-point estimates (O, M, P) for each task
4. Always calculate PERT expected values and confidence intervals
5. Always check for resource overallocation
6. Always generate research report with Raw Data section (JSON code blocks)
7. Always verify report file exists after writing
8. Always return valid metadata file with status "researched"
9. Return brief text summary (not JSON) to console

**MUST NOT**:
1. **Use AskUserQuestion** — this agent runs as a dispatched subagent and cannot call it;
   document data gaps and assumptions in the report instead of forcing a question
2. Accept vague estimates ("a few weeks" without specifics)
3. Accept phases without deliverables (nouns, not verbs)
4. Skip three-point estimation (single estimates are not acceptable)
5. Generate Typst files or compile PDFs (deferred to implementation phase)
6. Return "planned", "tracked", or "reported" as status (always use "researched")
7. Skip early metadata initialization
8. Skip the Raw Data section in the research report
9. Accept tasks without clear owners in resource allocation
10. Present mode selection (PLAN/TRACK/REPORT) -- this agent is research-only
11. Write to strategy/ directory (output goes to specs/{NNN}/reports/ only)

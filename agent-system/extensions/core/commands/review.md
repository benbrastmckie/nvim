---
description: Review code and create analysis reports
allowed-tools: Read, Write, Edit, Glob, Grep, Bash(git:*), TaskCreate, TaskUpdate, AskUserQuestion, Agent
argument-hint: "[SCOPE] [--create-tasks] [--brief]"
model: sonnet
---

# /review Command

Analyze codebase, identify issues, and optionally create tasks for fixes.

## Arguments

- `$1` - Optional scope: file path, directory, or "all"
- `--create-tasks` - Create tasks for identified issues
- `--brief` - Request a strategic orientation brief instead of a code review. Dispatches the
  read-only `scout-agent` and renders its returned brief to the user in conversation. Mutually
  exclusive with `--create-tasks`; ignores `SCOPE`.

## Execution

### 1. Parse Arguments

```
scope = $1 or "all"
create_tasks = "--create-tasks" in $ARGUMENTS
brief = "--brief" in $ARGUMENTS
```

Determine review scope:
- If file path: Review that file
- If directory: Review all files in directory
- If "all": Review entire codebase

### 1.1. Strategic-Brief Mode (early exit)

If `brief` is set, run this section and stop — Sections 1.5 through 8 do not run. This mode never
initializes review state, never writes `specs/reviews/state.json`, never creates tasks, and never
reaches the git-commit section.

Dispatch exactly one scout per invocation, using the `Agent` tool with `subagent_type:
scout-agent`. Give it a prompt stating this repository's root and the five required brief
sections (WHAT HAPPENED, WHY, WHERE WE ARE, GAINS AND LOSSES, NEXT STRATEGIC GOALS). The prompt
contains no write-capable instruction of any kind — the scout is read-only by construction and is
asked only to research and report.

Render the returned brief to the user in conversation as bullet points under the five section
headings, verbatim in substance. Writing a file is the exception, not the default: if one is
written at all it is a single short brief, never a full report, and never a `specs/reviews/`
artifact.

**MUST NOT**: call the roadmap-regeneration integration script from this section or any other
section of this command. `/review`'s roadmap-regeneration wiring belongs to a separate record
that owns that deliverable in this same file; this mode does not add that call.

After rendering the brief, `/review` terminates. Sections 2 through 8 do not run for this
invocation.

### 1.5. Load Review State

Read existing state file or initialize if missing:

```bash
# Read or create specs/reviews/state.json
if [ -f specs/reviews/state.json ]; then
  review_state=$(cat specs/reviews/state.json)
else
  # Initialize with empty state
  mkdir -p specs/reviews
  echo '{"_schema_version":"1.0.0","_comment":"Review state tracking","_last_updated":"","reviews":[],"statistics":{"total_reviews":0,"last_review":"","total_issues_found":0,"total_tasks_created":0}}' > specs/reviews/state.json
fi

# /review does not go through command-gate-in.sh, so it has no session_id of its own -- generate
# one inline (same portable pattern command-gate-in.sh uses) for the specs/state.json writes in
# Sections 5.6.3 and 6.7.3 below, and for the commit message's Session: line.
source .claude/scripts/lib/common.sh
session_id="$(common_session_id)"
```

### 2. Gather Context

**For Lua files (.lua):**
- Run project-specific lint/check commands to verify correctness
- Check for TODO/FIXME comments
- Identify incomplete configurations
- Check module organization

**For general code:**
- Check for TODO/FIXME comments
- Identify code smells
- Check for security issues
- Review error handling

**For documentation:**
- Check for outdated information
- Identify missing documentation
- Verify links work

### 2.6. Parse Task Order

**Context**: Load @.claude/context/formats/task-order-format.md for parsing patterns.

Read `specs/TODO.md` and extract the Task Order section if present.

**1. Extract Task Order lines:**
```bash
# Find lines between "## Task Order" and "## Tasks"
task_order_start=$(grep -n "^## Task Order$" specs/TODO.md | head -1 | cut -d: -f1)
task_order_end=$(grep -n "^## Tasks$" specs/TODO.md | head -1 | cut -d: -f1)

if [ -z "$task_order_start" ]; then
  # No Task Order section -- set exists=false and skip
  task_order_state='{"exists": false}'
else
  # Extract lines between headers (exclusive of both)
  task_order_lines=$(sed -n "$((task_order_start+1)),$((task_order_end-1))p" specs/TODO.md)
fi
```

**2. Parse metadata (wave+tree format):**

Extract timestamp and goal from the Task Order lines:

| Element | Regex | Capture Groups |
|---------|-------|----------------|
| Timestamp | `^\*Updated (\d{4}-\d{2}-\d{2})\. (.+)\*$` | (1) date, (2) changelog |
| Goal | `^\*\*Goal\*\*: (.+)$` | (1) goal text |

**3. Parse wave table:**

Find lines in the wave summary table (between `| Wave |` header and blank line after table):
- Table header regex: `^\| Wave \| Tasks \| Blocked by \|$`
- Table row regex: `^\| (\d+) \| ([\d, ]+) \| ([\d, ]*|-{1,2}) \|$`
  - Capture (1) wave number, (2) comma-separated task numbers, (3) blocking wave numbers or `--`

Build wave list:
```json
[
  {"wave": 1, "tasks": [101, 102], "blocked_by": []},
  {"wave": 2, "tasks": [103], "blocked_by": [1]}
]
```

**4. Parse dependency tree entries:**

After the wave table, find lines matching the tree format:
- Root task (no indent): `^(\d+)\s+\[([A-Z ]+)\]\s+(.+)$`
  - Capture (1) task number, (2) status, (3) title/description
- Child task (indented with `├──` or `└──`): `^[│\s]*[├└]──\s+(\d+)\s+\[([A-Z ]+)\]\s+(.+)$`
  - Capture (1) task number, (2) status, (3) title/description
  - Parent is the nearest ancestor at a lower indentation level

Build tree entries:
```json
[
  {"task_number": 101, "status": "COMPLETED", "description": "Define schema", "depth": 0, "parent": null},
  {"task_number": 102, "status": "NOT STARTED", "description": "Add parsing", "depth": 1, "parent": 101},
  {"task_number": 87, "status": "RESEARCHED", "description": "Investigate wezterm", "depth": 0, "parent": null}
]
```

**5. Build `task_order_state` structure:**

```json
{
  "exists": true,
  "timestamp": "2026-03-24",
  "changelog": "Archived 3 tasks. Regenerated Task Order.",
  "goal": "Complete modal logic completeness proof.",
  "waves": [
    {"wave": 1, "tasks": [101, 87], "blocked_by": []},
    {"wave": 2, "tasks": [102], "blocked_by": [1]}
  ],
  "tree_entries": [
    {"task_number": 101, "status": "COMPLETED", "description": "Define schema", "depth": 0, "parent": null},
    {"task_number": 102, "status": "NOT STARTED", "description": "Add parsing", "depth": 1, "parent": 101},
    {"task_number": 87, "status": "RESEARCHED", "description": "Investigate wezterm", "depth": 0, "parent": null}
  ],
  "all_task_numbers": [101, 102, 87]
}
```

**Error handling**: If `## Task Order` does not exist in TODO.md, set `task_order_state.exists = false` and continue review without Task Order operations. Downstream sections (pruning, interactive management) check `task_order_state.exists` before operating.

### 3. Analyze Findings

Categorize issues:
- **Critical**: Broken functionality, security vulnerabilities
- **High**: Missing features, significant bugs
- **Medium**: Code quality issues, incomplete implementations
- **Low**: Style issues, minor improvements

### 4. Create Review Report

Write to `specs/reviews/review-{DATE}.md`:

```markdown
# Code Review Report

**Date**: {ISO_DATE}
**Scope**: {scope}
**Reviewed by**: Claude

## Summary

- Total files reviewed: {N}
- Critical issues: {N}
- High priority issues: {N}
- Medium priority issues: {N}
- Low priority issues: {N}

## Critical Issues

### {Issue Title}
**File**: `path/to/file:line`
**Description**: {what's wrong}
**Impact**: {why it matters}
**Recommended fix**: {how to fix}

## High Priority Issues

{Same format}

## Medium Priority Issues

{Same format}

## Low Priority Issues

{Same format}

## Code Quality Metrics

| Metric | Value | Status |
|--------|-------|--------|
| TODO count | {N} | {Info} |
| FIXME count | {N} | {OK/Warning} |
| Build status | {Pass/Fail} | {Status} |

## Roadmap Progress

`specs/ROADMAP.md` is generated in full from `specs/state.json` (Section 6.8 regenerates it) and
is not parsed or annotated by this command. See that file for each milestone's progress, review
state and open batches.

## Recommendations

1. {Priority recommendation}
2. {Secondary recommendation}
```

### 4.5. Update Review State

After creating the review report, update `specs/reviews/state.json`:

1. **Generate review entry:**
```json
{
  "review_id": "review-{DATE}",
  "date": "{ISO_DATE}",
  "scope": "{scope}",
  "report_path": "specs/reviews/review-{DATE}.md",
  "summary": {
    "files_reviewed": {N},
    "critical_issues": {N},
    "high_issues": {N},
    "medium_issues": {N},
    "low_issues": {N}
  },
  "tasks_created": [],
  "registries_updated": []
}
```

2. **Add entry to reviews array**
3. **Update statistics:**
   - Increment `total_reviews`
   - Update `last_review` date
   - Add issue counts to `total_issues_found`
4. **Update `_last_updated` timestamp**

### 5. Task Proposal Mode

The review command always presents task proposals after analysis. The `--create-tasks` flag controls the interaction mode:

**Default (no flag)**: Proceed to Section 5.5 for interactive group selection via AskUserQuestion.

**With `--create-tasks` flag**: Auto-create tasks for all Critical/High severity issues without prompting:

```
For each Critical/High issue:
  /task "Fix: {issue title}" --task-type={inferred_task_type} --priority={severity}
```

Link tasks to review report.

**Update state:** Add created task numbers to the `tasks_created` array in the review entry:
```json
"tasks_created": [601, 602, 603]
```

Also increment `statistics.total_tasks_created` by the count of new tasks.

**Note**: When `--create-tasks` is used, skip Section 5.5 interactive selection.

### 5.5. Issue Grouping and Task Recommendations

Group review issues into coherent task proposals, then present for interactive selection.

#### 5.5.1. Collect All Issues

Collect issues from review findings:

**From Review Findings** (Section 3-4):
```json
{
  "source": "review",
  "file_path": "src/plugins/lsp.lua",
  "line": 42,
  "severity": "high",
  "description": "Missing case in pattern match",
  "impact": "May cause incomplete evaluation",
  "recommended_fix": "Add wildcard case handler"
}
```

Build `all_issues` as a JSON array from the review findings above.

#### 5.5.2-5.5.5. Issue Grouping (via issue-grouping.sh)

Pipe `all_issues` through `issue-grouping.sh` to extract indicators, cluster, post-process, and score groups:

```bash
# Run issue grouping: extracts indicators, clusters, post-processes, and scores
grouped_issues=$(echo "$all_issues" | bash .claude/scripts/issue-grouping.sh)

# Handle empty results
if [ -z "$grouped_issues" ] || [ "$grouped_issues" = "[]" ]; then
  grouped_issues="[]"
fi
```

**Error handling**: If `issue-grouping.sh` fails or is not found, fall back to ungrouped individual issues:

```bash
if [ ! -f .claude/scripts/issue-grouping.sh ]; then
  echo "Warning: issue-grouping.sh not found -- using ungrouped issues" >&2
  grouped_issues="[]"
fi
```

The script implements the full clustering pipeline (Steps 5.5.2-5.5.5):
- Extracts `file_section`, `issue_type`, `priority`, and `key_terms` indicators per issue
- Clusters by primary match (same file_section + issue_type) then secondary match (2+ shared key_terms + same priority)
- Post-processes: merges small groups (<2 items), caps at 10 groups, generates labels and metadata
- Scores groups and returns sorted by descending score

Output is a JSON array of group objects with `label`, `item_count`, `severity_breakdown`, `file_list`, `max_priority`, `total_score`, and `items` fields.

#### 5.5.6-5.5.7. Tiered Selection (via tier-selection.sh)

Use `tier-selection.sh` to generate AskUserQuestion prompts for each selection tier:

**Tier 1: Group selection**

```bash
# Generate Tier 1 prompt
tier1_prompt=$(echo "$grouped_issues" | bash .claude/scripts/tier-selection.sh --mode tier1)

# Present to user via AskUserQuestion using tier1_prompt fields:
#   question, header, multiSelect, options
# Capture selected indices (0-based) as comma-separated string: e.g., "0,2,3"
selected_groups="0,2"  # (replace with actual user selection)
```

If the user selects nothing (empty selection), skip to Section 6.

**Tier 2: Granularity selection**

```bash
# Generate Tier 2 prompt for selected groups
tier2_prompt=$(echo "$grouped_issues" | bash .claude/scripts/tier-selection.sh \
  --mode tier2 \
  --selected-groups "$selected_groups")

# Present to user via AskUserQuestion using tier2_prompt fields
# Capture user choice: "grouped", "individual", or "manual"
granularity="grouped"  # (replace with actual user selection)
```

**Tier 3: Manual selection (only if granularity == "manual")**

```bash
if [ "$granularity" = "manual" ]; then
  tier3_prompt=$(echo "$grouped_issues" | bash .claude/scripts/tier-selection.sh \
    --mode tier3 \
    --selected-groups "$selected_groups")

  # Present to user via AskUserQuestion using tier3_prompt fields
  # Capture selected issue indices as comma-separated string
  # Extract selected issues from tier3_prompt._source_items using selected indices
fi
```

**Error handling**: If `tier-selection.sh` fails or is not found, fall back to a simple AskUserQuestion with raw issue descriptions.

### 5.6. Task Creation from Selection

Create tasks based on selection and granularity choices from Sections 5.5.6 and 5.5.7.

#### 5.6.1. Grouped Task Creation

When "Keep as grouped tasks" is selected, create one task per group:

**Task fields:**
```json
{
  "title": "{group_label}: {item_count} issues",
  "description": "{combined issue descriptions with file:line references}",
  "task_type": "{majority_task_type}",
  "priority": "{max_priority_in_group}"
}
```

**Task type inference by majority file type in group:**
| File pattern | Task Type |
|--------------|-----------|
| `*.lua` | general |
| `*.md`, `*.json`, `.claude/**` | meta |
| `*.tex` | latex |
| `*.typ` | typst |
| Other | general |

**Description format:**
```markdown
Review issues from {scope} review on {DATE}:

1. [{severity}] {file}:{line} - {description}
   Impact: {impact}
   Fix: {recommended_fix}

2. [{severity}] {file}:{line} - {description}
   ...

Related files: {file_list}
```

#### 5.6.2. Individual Task Creation

When "Expand into individual tasks" or manual selection is chosen:

**Task fields:**
```json
{
  "title": "{issue_description, truncated to 60 chars}",
  "description": "{full issue details}",
  "task_type": "{task_type_from_file}",
  "priority": "{priority_from_severity}"
}
```

**Priority mapping:**
| Severity | Priority |
|----------|----------|
| Critical | critical |
| High | high |
| Medium | medium |
| Low | low |

**Description format:**
```markdown
Review issue from {scope} review on {DATE}:

**File**: `{file}:{line}`
**Severity**: {severity}
**Description**: {description}
**Impact**: {impact}
**Recommended Fix**: {recommended_fix}
```

#### 5.6.3. State Updates

**0. Bootstrap `specs/` if this is the first task in this repo** (idempotent; see
`context/standards/orchestrator-runtime-files.md`'s "Consumer Repo Setup"):
```bash
bash .claude/scripts/init-specs.sh
```

**1. Read current state:**
```bash
next_num=$(jq -r '.next_project_number' specs/state.json)
```

**2. Create slug from title:**
```bash
# Lowercase, replace spaces/special chars with underscore, truncate to 40 chars
slug=$(echo "$title" | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9]/_/g' | cut -c1-40)
```

**3. Infer topic from file path, then confirm via Mode C suggest-wrap:**

Use extension-aware path matching to infer topic, then present a 3-option confirm:

```bash
# Path heuristic (extension-aware)
inferred_topic=""
if echo "$file_path" | grep -qE "^\.claude/|^specs/"; then
  inferred_topic="agent-system"
elif echo "$file_path" | grep -qE "^lua/|^after/"; then
  inferred_topic="neovim"
elif echo "$file_path" | grep -qE "^home/|^modules/"; then
  inferred_topic="nix-config"
fi
```

If `inferred_topic` is non-empty, show Mode C confirm via AskUserQuestion (Accept / Override
only — no Skip option; topic assignment is mandatory):
```json
{
  "question": "Topic for this task?",
  "header": "Topic Confirm",
  "multiSelect": false,
  "options": [
    {"label": "Accept: {inferred_topic}", "description": "Use auto-inferred topic"},
    {"label": "Override...", "description": "Enter a different topic name"}
  ]
}
```

- If user selects "Accept: {inferred_topic}" → `topic="$inferred_topic"`
- If user selects "Override..." → show free-text follow-up: `{"question": "Enter topic name (lowercase, kebab-case):"}` and capture result as `topic`

If `inferred_topic` is empty (the path heuristic missed), invoke the Mode A universal
fallback instead of setting `topic=""`: follow
@.claude/context/patterns/topic-assignment-pattern.md (Mode A: Interactive, batch variant)
and capture the result in `topic`.

**3.5. Backlog Reconciliation Check (Component 4b)**, before this task is written. Full
contract: `.claude/context/patterns/backlog-reconciliation.md` — referenced by path, never
restated here. This is the single duplicate-detection surface in this file: a weaker
`project_name`-substring-only check would be strictly subsumed by this full-corpus,
mechanical-plus-semantic audit, so no second, narrower check exists alongside it.

**Pass `--file-scope` from the candidate's own finding paths**: `$file_path` is already in scope
at this point (Step 3's topic inference above uses it, for the individual-task shape of 5.6.2);
for the grouped-task shape of 5.6.1, use the group's own collected file list instead (the same
set rendered into that task's description as "Related files: {file_list}").
```bash
if [[ -n "${group_file_scope:-}" ]]; then
  task_file_scope_json="$group_file_scope"   # 5.6.1 grouped shape: a JSON array built from the group's files
elif [[ -n "${file_path:-}" ]]; then
  task_file_scope_json=$(jq -cn --arg fp "$file_path" '[$fp]')   # 5.6.2 individual shape
else
  task_file_scope_json="[]"
fi

backlog_audit=$(bash .claude/scripts/audit-task-proposals.sh \
  --title "$title" --description "$description" --id "$slug" \
  --file-scope "$task_file_scope_json" 2>/dev/null \
  || echo '{"verdicts":[{"verdict":"genuinely-new"}]}')
# Augment with the SAME scope before filtering -- backlog-prompt-filter.sh's specificity/dilution
# test fails CLOSED (treats every mechanical match as Corroborated) without it.
backlog_filtered=$(printf '%s' "$backlog_audit" \
  | jq -c --argjson fs "$task_file_scope_json" '.proposal.file_scope = $fs' \
  | bash .claude/scripts/backlog-prompt-filter.sh 2>/dev/null \
  || printf '%s' "$backlog_audit" | jq -c '{prompt_worthy_verdicts: [.verdicts[] | .verdict as $vd | select($vd != "genuinely-new" and $vd != "scope-blind")], counts: {corroborated: 0, weakly_corroborated: 0, uncorroborated: 0}}')
backlog_verdicts=$(printf '%s' "$backlog_filtered" | jq -c '.prompt_worthy_verdicts')
backlog_counts=$(printf '%s' "$backlog_filtered" | jq -c '.counts // {}')
```
**Render `$backlog_counts` in this task's own creation summary even when no prompt fires** — the
Non-Silence Obligation, narrowed to the prompt trigger only (see the pattern doc's Corroboration
Bar section).

**If `$backlog_verdicts` is non-empty** (a Corroborated verdict, or an Uncorroborated verdict
promoted above `PROMPT_SEMANTIC_THRESHOLD`), confirm via AskUserQuestion before proceeding to
Step 4, naming the target record and, for `covered-by-closed`, the discharging artifact's path
(never a bare archived number):
```json
{
  "question": "The backlog audit found: {rendered verdict(s)}. Create this task anyway?",
  "header": "Backlog Check",
  "options": [
    {"label": "Create anyway", "description": "Proceed with creating this task"},
    {"label": "Fold into existing", "description": "Attach this finding to the matched record instead of creating a new task"},
    {"label": "Skip this task", "description": "Do not create this one task; continue with the rest of the batch"}
  ]
}
```
**"Fold into existing"**: branch on the matched verdict's class per
`context/patterns/backlog-reconciliation.md`'s "## Fold Into Existing" section (cited by section
name, not restated here). When more than one verdict is prompt-worthy, fold into the first one
named in `$backlog_verdicts`. After folding, skip Steps 4-4b for this task only (same as "Skip
this task") and continue the loop with the next selected item/group, reporting the fold's own
artifact or `/revise` invocation instead of a created task.

If the user selects "Skip this task", skip Steps 4-4b for this task only and continue the loop
with the next selected item/group. **If `$backlog_verdicts` is empty, skip this
AskUserQuestion entirely** — this check must never add friction to the common genuinely-new
case.

**4. Add task to state.json** (`$topic` is non-empty by construction — mandatory
topic assignment, no Skip option; the null-guard below is defensive only), routed through
`state-write.sh`, the single mutex-guarded `specs/state.json` writer:
```bash
bash .claude/scripts/state-write.sh \
  '.active_projects += [{
     "project_number": ($num | tonumber),
     "project_name": $slug,
     "status": "not_started",
     "task_type": $tt,
     "topic": (if ($topic == "" | not) then $topic else null end),
     "priority": $prio,
     "description": $title,
     "created": (now | strftime("%Y-%m-%dT%H:%M:%SZ"))
   } | if .topic == null then del(.topic) else . end] |
   .next_project_number = (($num | tonumber) + 1)' \
  --session-id "$session_id" \
  --arg num "$next_num" --arg slug "$slug" --arg title "$title" \
  --arg desc "$description" --arg tt "$task_type" --arg prio "$priority" \
  --arg topic "$topic" \
  --audit-verdict <(echo "$backlog_audit")
```

**4b. Update active_topics via manage-topics.sh** (after task entry exists in state.json):
```bash
# Assign topic to the newly created task and add to active_topics (non-blocking)
if [[ -n "$topic" ]]; then
  bash .claude/scripts/manage-topics.sh set "$next_num" "$topic" \
    2>/dev/null || echo "Warning: manage-topics.sh set failed for task $next_num (non-fatal)" >&2
fi
```

**5. Regenerate TODO.md** from state.json after all task state.json writes complete:
```bash
bash .claude/scripts/generate-todo.sh \
  2>/dev/null || echo "Note: Failed to regenerate TODO.md (non-fatal)" >&2
```

**6. Track in review state:**
```bash
# Add task numbers to review entry
bash .claude/scripts/state-write.sh \
   '.reviews[-1].tasks_created = $tasks' \
   --session-id "$session_id" \
   --state-file specs/reviews/state.json \
   --argjson tasks "[${task_nums}]"

# Update statistics
bash .claude/scripts/state-write.sh \
   '.statistics.total_tasks_created += $count' \
   --session-id "$session_id" \
   --state-file specs/reviews/state.json \
   --argjson count "${task_count}"
```

### 6. Update Registries (if applicable)

If reviewing specific domains, update relevant registries:
- `.claude/docs/registries/lean-files.md`
- `.claude/docs/registries/documentation.md`

### 6.5. Regenerate TODO.md

Regenerate TODO.md from state.json using `generate-todo.sh`. This regenerates the entire file including frontmatter, Task Order section, and all task entries.

**Skip condition**: If `task_order_state.exists == false` AND no tasks were created in Section 5.6, skip this section entirely.

**Run `generate-todo.sh`:**
```bash
# Regenerate TODO.md from state.json (non-fatal)
if [ -f ".claude/scripts/generate-todo.sh" ]; then
  bash ".claude/scripts/generate-todo.sh" \
    || { echo "Warning: TODO.md regeneration failed (non-fatal)" >&2; }
else
  echo "Note: generate-todo.sh not found -- skipping TODO.md regeneration" >&2
fi
```

**What the script does**:
- Reads current task statuses from `specs/state.json`
- Regenerates YAML frontmatter with correct next_project_number
- Builds wave assignment (topological sort by dependency level) via generate-task-order.sh --print
- Builds dependency tree entries with indentation
- Writes the complete `## Task Order` section in wave+tree format
- Writes all task entries in descending project_number order

**Track result**:
- `task_order_regenerated`: true if script ran successfully, false if skipped or failed

**Non-fatal**: If the script fails, log the warning and continue to Section 6.7. TODO.md regeneration failure does not block the review workflow.

### 6.6. (Removed)

Task insertion into the Task Order is now handled automatically by Section 6.5 (`generate-todo.sh`). The script reads `specs/state.json` directly, so any tasks created in Section 5.6 are already included in the regenerated TODO.md. No separate insertion step is needed.

### 6.7. Interactive Task Order Management

After Task Order regeneration (Section 6.5), optionally allow the user to update the goal statement.

#### 6.7.1. Skip Conditions

Skip this section entirely if ALL of the following are true:
- `task_order_state.exists == false` AND no tasks were created in Section 5.6
- `task_order_regenerated == false` (regeneration was skipped or failed)

```
if not task_order_state.exists and not task_order_regenerated:
  skip to Section 7
```

#### 6.7.2. Present Task Order Summary

Display a brief summary of Task Order changes made by Section 6.5:

```
Task Order: regenerated from state.json
- Tasks in order: {task_order_state.all_task_numbers.length}
- Waves: {task_order_state.waves.length}
- New tasks included: {tasks_created.length}
```

This gives the user context before the goal statement prompt.

#### 6.7.3. Goal Statement Update

**Condition**: Only present if Task Order regeneration ran (`task_order_regenerated == true`).

```json
{
  "question": "Update the Task Order goal statement?",
  "header": "Task Order Goal",
  "multiSelect": false,
  "options": [
    {
      "label": "Keep current",
      "description": "Goal: {task_order_state.goal}"
    },
    {
      "label": "Update goal",
      "description": "Enter a new goal statement for the Task Order"
    }
  ]
}
```

**Selection handling:**

**"Keep current"**: No changes to goal statement.

**"Update goal"**: Generate 3-4 suggested goal statements based on current task titles and review findings:

```json
{
  "question": "Select a new goal statement:",
  "header": "New Goal",
  "multiSelect": false,
  "options": [
    {
      "label": "{auto_generated_goal_1}",
      "description": "Based on highest-wave tasks"
    },
    {
      "label": "{auto_generated_goal_2}",
      "description": "Based on overall task distribution"
    },
    {
      "label": "{auto_generated_goal_3}",
      "description": "Based on recent review findings"
    },
    {
      "label": "Keep current",
      "description": "Goal: {task_order_state.goal}"
    }
  ]
}
```

Apply selected goal by writing to state.json and regenerating TODO.md, both via ONE
`state-write.sh` call with `--regen-todo` so the TODO.md regen happens inside the same mutex as
the write that triggered it (this write is immediately followed by nothing but the regen, so it
is safe to fold in):
```bash
# Write active_goal to state.json, regenerating TODO.md inside the same mutex. The --regen-todo
# call's generate-todo.sh invocation now renders active_goal through generate-task-order.sh
# --print's Goal resolution (resolve_goal_text()), so this write's intent reaches TODO.md.
bash .claude/scripts/state-write.sh \
  '.active_goal = $goal' \
  --session-id "$session_id" \
  --arg goal "$selected_goal" \
  --regen-todo \
  2>/dev/null || echo "Note: Failed to write active_goal / regenerate TODO.md (non-fatal)" >&2
```

### 6.8. Regenerate Roadmap

Regenerate `specs/ROADMAP.md` from the current `state.json` so a roadmap-updating command never
leaves it stale behind a silent refusal. This section runs after Section 5's task creation and
Section 6.7's Task Order management, so the render reflects the state this run produced — the
same "render after this run's own changes, not before them" rationale `commands/todo.md`'s
Stage 6.6 applies. **`--brief` mode (Section 1.1) early-exits before this point and therefore
performs no roadmap write.**

**Step 6.8.1: Classify** (never writes). The roadmap's path is the store's own
(`roadmap_context.output_path`, default `specs/ROADMAP.md`):
```bash
source .claude/scripts/lib/roadmap-entries-lib.sh
roadmap_path="$(roadmap_entries_output_path specs/state.json)"
verdict="$(bash .claude/scripts/lib/roadmap-preflight-lib.sh classify "$roadmap_path")"
migrated=false
```
- **`generated`**: proceed straight to Step 6.8.3 — no question asked, nothing written.
- **`absent`**: proceed straight to Step 6.8.3 as well. The generator creates the file itself
  once the store holds at least one milestone, and writes nothing while it holds none.
- **`classic`/`stage`/`unknown`**: continue to Step 6.8.2 before any write.

**Step 6.8.2: Offer the migration on a hand-authored file**:

The roadmap is generated in full from `state.json` — an intro carrying the primary goals, one
section per milestone, then rules, conventions and repo context — and the generator refuses to
overwrite a hand-authored file. Run the migration's dry run, then ask a single
`AskUserQuestion` for approval, before any write:
```bash
retained_path="specs/archive/roadmap-retained-prose-$(date +%Y%m%d).md"
bash .claude/scripts/migrate-roadmap-to-milestones.sh --dry-run --retained "$retained_path"
```
Exit `3` means an earlier migration is a prerequisite (the script names it): relay that and treat
it as a decline. Otherwise the question names:
- the verdict, and that every section of the file stops being hand-edited,
- the dry run's own accounting, verbatim: batches before and after, items placed in state, lines
  retained, every `WARN` (an item over its field's bound is retained whole, never truncated), and
  the accounting gate's result, and
- where the retained prose goes, and that nothing is written unless the gate passes.

**On approval**, run the migration and continue to Step 6.8.3:
```bash
bash .claude/scripts/migrate-roadmap-to-milestones.sh --session-id "${session_id}" \
  --retained "$retained_path" && migrated=true
```
A non-zero exit is a stop for this stage, never something to force: relay the script's message,
skip Step 6.8.3 and Step 6.8.4, and record `roadmap_regenerated: false`.

**On decline**, skip Step 6.8.3 and Step 6.8.4 entirely, write nothing, and record the skip for
Section 8's output (`roadmap_regenerated: skipped-pending-approval`).

**Step 6.8.3: Regenerate** (non-fatal on failure, per `rules/error-handling.md`'s non-blocking
treatment of generator calls):
```bash
bash .claude/scripts/roadmap-integration.sh --regenerate || echo "Note: roadmap regeneration failed (non-fatal)" >&2
```

**Step 6.8.4: Commit only if something changed**, in its own roadmap-only commit via
`git-commit-scoped.sh` — **never** added to Section 7's own `stage_paths` array:
```bash
paths=("$roadmap_path")
if [ "$migrated" = "true" ]; then
  paths+=(specs/state.json)
  [ -f "$retained_path" ] && paths+=("$retained_path")
fi
if [ -n "$(git status --porcelain -- "${paths[@]}")" ]; then
  bash .claude/scripts/git-commit-scoped.sh \
    --message "review: regenerate roadmap" \
    --session "${session_id}" \
    -- "${paths[@]}"
fi
```
`--honest-index-rows` and `--task` are both inapplicable here: this is a repo-wide render with no
owning task number, not a task-scoped row.

**Step 6.8.5: Report**:
Track for output:
- `roadmap_regenerated`: `true` / `false` / `skipped-pending-approval`

### 7. Git Commit

Commit review report, state files, and task state:

Stage and commit together via `.claude/scripts/git-commit-scoped.sh`, the single sanctioned
implementation of path-scoped, mutex-serialized committing — never a separate `git add` followed
by a bare `git commit`. `--message` carries the body WITHOUT the trailing `Session:` line; the
script appends that itself:

```bash
# Review artifacts are always staged
stage_paths=("specs/reviews/review-{DATE}.md" "specs/reviews/state.json")

# Add task state if tasks were created
if git diff --name-only | grep -q "specs/state.json"; then
  stage_paths+=("specs/state.json" "specs/TODO.md")
fi

# Add TODO.md if Task Order was regenerated (even if no tasks were created)
if git diff --name-only | grep -q "specs/TODO.md"; then
  stage_paths+=("specs/TODO.md")
fi

bash .claude/scripts/git-commit-scoped.sh \
  --message "$(cat <<'EOF'
review: {scope} code review

Tasks: {tasks_created} created ({grouped_count} grouped, {individual_count} individual)
Task Order: {regenerated_or_skipped} (regenerated from state.json / skipped)
EOF
)" \
  --session "${session_id}" \
  -- "${stage_paths[@]}"
```

This ensures review report, state tracking, and task state are committed together.

## Standards Reference

This command implements the multi-task creation pattern. See `.claude/docs/reference/standards/multi-task-creation-standard.md` for the complete standard.

**Compliance Level**: Partial (required components, limited optional)

| Component | Status | Notes |
|-----------|--------|-------|
| Discovery | Yes | Code analysis |
| Selection | Yes | Tier-1 group selection, Tier-2 granularity |
| Grouping | Yes | file_section + issue_type clustering (via issue-grouping.sh) |
| Dependencies | Partial | Declared in state.json; Task Order generated by script |
| Ordering | No | Sequential creation |
| Visualization | No | Not implemented |
| Confirmation | Yes | Implicit via selection |
| State Updates | Yes | Atomic updates (Section 5.6.3) |

**Note**: TODO.md management uses `generate-todo.sh` (Section 6.5) for full regeneration. Dependencies are derived from `state.json` and rendered automatically in the wave+tree format. Goal statement override is available via Section 6.7.3.

### 8. Output

Use condensed format with issue counts and task summaries:

```
Review complete for: {scope}

Report: specs/reviews/review-{DATE}.md

Issues found: {total}
- Critical: {N}, High: {N}, Medium: {N}, Low: {N}

{If tasks created:}
Tasks created: {N}
- Task #{N1}: {title} ({count} issues)
- Task #{N2}: {title}

{If no tasks created:}
No tasks created.

Roadmap: {regenerated/unchanged/skipped pending approval}

Next Steps:
1. Review report for details
2. Run /orchestrate {N} to address issues
```

**Section Inclusion Rules:**

| Section | Show When |
|---------|-----------|
| Issues found | Always |
| Tasks created | tasks_created > 0 |
| No tasks created | tasks_created == 0 |
| Roadmap | Always, when not `--brief` mode (reflects `roadmap_regenerated`) |
| Next Steps | Always |

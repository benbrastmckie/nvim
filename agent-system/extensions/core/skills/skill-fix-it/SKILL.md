---
name: skill-fix-it
description: Scan codebase for FIX:/NOTE:/TODO:/QUESTION: tags and create structured tasks with interactive selection. Invoke for /fix-it command.
allowed-tools: Bash, Grep, Read, Write, Edit, AskUserQuestion
---

# Fix-It Skill (Direct Execution)

Direct execution skill for scanning files, presenting findings interactively, and creating user-selected tasks. Replaces the previous delegation-based approach with synchronous execution and AskUserQuestion prompts.

**Key behavior**: Users always see tag scan results BEFORE any tasks are created. Users select which task types to create via interactive prompts.

## Context References

Reference (do not load eagerly):
- Path: `@specs/TODO.md` - Current task list
- Path: `@specs/state.json` - Machine state

---

## Execution

### Step 1: Parse Arguments

Extract paths from command input:

```bash
# Parse from command input
paths="$ARGUMENTS"

# Default to project root if no paths specified
if [ -z "$paths" ]; then
  paths="."
fi
```

**Note**: The `--dry-run` flag is no longer supported. The interactive flow is inherently "preview first" - users always see findings before any tasks are created.

### Step 2: Generate Session ID

Generate session ID for tracking:

```bash
source .claude/scripts/lib/common.sh
session_id="$(common_session_id)"
```

### Step 3: Execute Tag Extraction

Scan for all four tag types (FIX:, NOTE:, TODO:, QUESTION:) using file-type-specific comment patterns:

| File Type | Comment Prefix | Includes |
|-----------|---------------|----------|
| Lua | `--` | `*.lua` |
| LaTeX | `%` | `*.tex` |
| Markdown | `<!--` | `*.md` |
| Script | `#` | `*.py`, `*.sh`, `*.yaml`, `*.yml` |

For each tag type, grep across all file types with `-rn` and collect matches. Parse each match into: file path, line number, tag type, tag content.

Categorize into arrays: `fix_tags[]`, `note_tags[]`, `todo_tags[]`, `question_tags[]`.

### Step 4: Display Tag Summary

Present findings to user BEFORE any selection:

```
## Tag Scan Results

**Files Scanned**: {paths}
**Tags Found**: {total_count}

### FIX: Tags ({count})
- `{file}:{line}` - {content}
- ...

### NOTE: Tags ({count})
- `{file}:{line}` - {content}
- ...

### TODO: Tags ({count})
- `{file}:{line}` - {content}
- ...

### QUESTION: Tags ({count})
- `{file}:{line}` - {content}
- ...
```

### Step 5: Handle Edge Cases

#### No Tags Found

If no tags found:
```
## No Tags Found

Scanned files in: {paths}
No FIX:, NOTE:, TODO:, or QUESTION: tags detected.

Nothing to create.
```

Exit gracefully without prompts.

#### Only Certain Tag Types

Only show task type options for tag types that exist:
- FIX: tags exist -> offer "fix-it task"
- NOTE: tags exist -> offer "fix-it task" AND "learn-it task"
- TODO: tags exist -> offer "TODO tasks"
- QUESTION: tags exist -> offer "Research tasks"

### Step 6: Task Type Selection

If tags were found, prompt user to select task types:

```json
{
  "question": "Which task types should be created?",
  "header": "Task Types",
  "multiSelect": true,
  "options": [
    {
      "label": "fix-it task",
      "description": "Combine {N} FIX:/NOTE: tags into single task"
    },
    {
      "label": "learn-it task",
      "description": "Update context from {N} NOTE: tags"
    },
    {
      "label": "TODO tasks",
      "description": "Create tasks for {N} TODO: items"
    },
    {
      "label": "Research tasks",
      "description": "Create research tasks for {N} QUESTION: items"
    }
  ]
}
```

**Important**: Only include options where the tag type exists:
- Include "fix-it task" only if FIX: or NOTE: tags exist
- Include "learn-it task" only if NOTE: tags exist
- Include "TODO tasks" only if TODO: tags exist
- Include "Research tasks" only if QUESTION: tags exist

If user selects nothing, exit gracefully:
```
No task types selected. No tasks created.
```

### Step 7: Individual TODO Selection

If "TODO tasks" was selected AND there are TODO: tags:

Render every option through `context/standards/interactive-selection.md`'s
`## Option Rendering Helper` convention: the label is the tag content, word-boundary truncated
at that section's named width (never a bare character slice); the description names the tag
type alongside the item's `{file}:{line}` location, so a TODO item's description stays
distinguishable from a QUESTION item's if the two lists are ever read side by side. (TODO:/
QUESTION: tags carry no severity field, so the severity clause the convention's code call sites
render does not apply here -- tag type is this surface's one distinguishing clause.)

#### Standard Case (<=20 TODOs)

```json
{
  "question": "Select TODO items to create as tasks:",
  "header": "TODO Selection",
  "multiSelect": true,
  "options": [
    {
      "label": "{content, word-boundary truncated per the Option Rendering Helper convention}",
      "description": "TODO | {file}:{line}"
    },
    ...
  ]
}
```

#### Large Number of TODOs (>20)

Add a "Select all" option at the top:

```json
{
  "question": "Select TODO items to create as tasks:",
  "header": "TODO Selection (many items)",
  "multiSelect": true,
  "options": [
    {
      "label": "Select all ({N} items)",
      "description": "Create a task for every TODO tag"
    },
    {
      "label": "{content, word-boundary truncated per the Option Rendering Helper convention}",
      "description": "TODO | {file}:{line}"
    },
    ...
  ]
}
```

If "Select all" is chosen, include all TODOs. Otherwise, only selected items.

### Step 7.5: Topic Grouping (Shared Algorithm)

This grouping algorithm applies to both TODO items (Step 7.5) and QUESTION items (Step 7.7). Skip if only 1 item selected.

**Topic Indicator Extraction** per item:
- **Shared-Target Indicator**: the anticipated narrow `file_scope` path(s) the item would declare,
  and any named acceptance gate or check it resolves. See Component 0 (Task-Count Reasoning) in
  `.claude/docs/reference/standards/multi-task-creation-standard.md` for the full rule and its
  narrowness exclusion (a directory root or broad, widely-edited infrastructure file does not
  count).
- **Key Terms**: Significant words (nouns, verbs), ignoring stop words
- **File Section**: Group by file path prefix
- **Action Type**: Inferred from content (Add/Create -> implementation, Fix -> fix, Document -> docs, Test -> testing, Refactor -> improvement). For QUESTION items, action_type is always "research".

**Clustering Algorithm**: the shared-target/shared-gate branch (step 2) is the **primary** match
criterion — it runs first because it is the sharper, structural signal Component 0 names, ahead
of the fuzzy file_section/action_type and key-term branches, which cannot see it.
1. Start with first item as initial group
2. **Primary match**: add to existing group if it shares a narrow `file_scope` entry or the same
   named acceptance gate with that group (per Component 0's narrowness qualifier); otherwise
   continue to step 3
3. **Secondary match**: add to existing group if shares 2+ key terms OR shares file_section +
   action_type; otherwise start new group
4. Generate topic label from most common shared terms
5. Single-item groups are kept as-is

**Store result**: `topic_groups[]` with `{label, items[], shared_terms[], action_type}`

### Step 7.5.4: Topic Group Confirmation

**Condition**: At least one group has 2+ items (otherwise skip -- no grouping benefit).

Present via AskUserQuestion (multiSelect: false):
- "Accept suggested topic groups" -- Creates {N} grouped tasks
- "Keep as separate tasks" -- Creates {M} individual tasks
- "Create single combined task" -- Creates 1 task with all items

**Store**: `grouping_mode = "grouped" | "separate" | "combined"`

### Step 7.6: Individual QUESTION Selection

**Condition**: User selected "Research tasks" in Step 6 AND QUESTION: tags exist.

Same pattern as Step 7 (TODO selection): AskUserQuestion with multiSelect, "Select all" option when >20 items.

### Step 7.7: Topic Grouping for QUESTION Items

**Condition**: Selected more than 1 QUESTION item.

Apply the **same algorithm as Step 7.5** with these differences:
- action_type is always "research"
- Store result in `question_topic_groups[]`
- Confirmation prompt uses "research tasks" wording

**Store**: `question_grouping_mode = "grouped" | "separate" | "combined"`

### Step 8: Create Selected Tasks

For each selected task type, create the task. **Important**: When NOTE: tags exist and both fix-it and learn-it tasks are selected, create learn-it FIRST so fix-it can depend on it.

#### 8.1: Get Next Task Number

Bootstrap `specs/` first if this is the first task in this repo (idempotent; see
`context/standards/orchestrator-runtime-files.md`'s "Consumer Repo Setup"):
```bash
bash .claude/scripts/init-specs.sh
```

Task numbers are allocated INCREMENTALLY at write time (Step 9.1, via
`state-write.sh --allocate-into`), never precomputed from a `next_project_number` read taken
before any write happens — that precompute was a real race (another writer allocating between
this read and this skill's writes would make the whole precomputed sequence stale). No
`next_num` read is needed or performed here.

#### 8.2: Dependency-Aware Task Creation Order

**Check for NOTE: dependency condition**:
```
has_note_dependency = (NOTE: tags exist) AND (user selected both "fix-it task" AND "learn-it task")
```

**If has_note_dependency is TRUE**:
- Create learn-it task FIRST (Step 8.2a)
- Store learn-it task number as `learn_it_task_num`
- Create fix-it task SECOND with dependency (Step 8.2b)

**If has_note_dependency is FALSE**:
- Create fix-it task first (if selected)
- Create learn-it task second (if selected)
- No dependency relationship

#### 8.2a: Learn-It Task (when created first for dependency)

**Condition**: has_note_dependency is TRUE

```json
{
  "title": "Update context files from NOTE: tags",
  "description": "Update {N} context files based on learnings:\n\n{grouped by target context}",
  "task_type": "meta",
  "effort": "1-2 hours"
}
```

`learn_it_task_num` is a SYMBOLIC placeholder at this drafting stage — it is resolved to the real
allocated number during Step 9.1's actual write of this learn-it task (since the learn-it task is
written first in dependency order, its real number is known before the fix-it task below is
written). Do not precompute a numeric value here.

#### 8.2b: Fix-It Task (with dependency when has_note_dependency)

**Condition**: User selected "fix-it task" AND (FIX: or NOTE: tags exist)

**When has_note_dependency is TRUE**:
```json
{
  "title": "Fix issues from FIX:/NOTE: tags",
  "description": "Address {N} items from embedded tags:\n\n{list of items with file:line references}\n\n**Important**: When making changes, remove the FIX: and NOTE: tags from the source files. Leave TODO: tags untouched (they create separate tasks).",
  "task_type": "{predominant task_type from source files}",
  "effort": "2-4 hours",
  "dependencies": [learn_it_task_num],
  "dependency_rationale": {"{learn_it_task_num}": {"kind": "semantic", "consumes": "the learn-it task's investigation findings"}}
}
```
(this edge is semantic, not a file-footprint coincidence — see
`.claude/context/patterns/dependency-edge-rationale.md`; `dependency_rationale` is resolved to
real task numbers and actually written in Step 9.1 below, not here — this block is a drafting
illustration of the shape, same as `learn_it_task_num`'s own symbolic-placeholder status)

**When has_note_dependency is FALSE**:
```json
{
  "title": "Fix issues from FIX:/NOTE: tags",
  "description": "Address {N} items from embedded tags:\n\n{list of items with file:line references}\n\n**Important**: When making changes, remove the FIX: and NOTE: tags from the source files. Leave TODO: tags untouched (they create separate tasks).",
  "task_type": "{predominant task_type from source files}",
  "effort": "2-4 hours"
}
```

**Language Detection**:
```
if majority of tags from .lean files -> "lean"
elif majority from .tex files -> "latex"
elif majority from .claude/ files -> "meta"
else -> "general"
```

#### 8.2c: File Footprint Overlap Check (Component 4a)

In addition to the hardcoded NOTE-before-fix-it dependency rule above (8.2), run the shared
Multi-Task Creation Standard Component 4a overlap check across `topic_groups[]` (each group
already carries a `file_section` from Step 7.5's clustering):

1. **Derive `file_scope` per group**: union the `file:line` paths of every item in the group
   (dropping the `:line` suffix) into a `file_scope` array for that group's would-be task.
2. **Run the shared overlap algorithm** (`.claude/context/patterns/file-footprint-overlap.md`,
   referenced by path — not restated here) pairwise across all groups that will become separate
   tasks (grouped or separate mode; combined mode produces a single task, so no pairwise check
   applies).
3. **Auto-add a serializing dependency** for every overlapping pair with no existing edge
   (in addition to the fix-it/learn-it edge from 8.2), so two groups whose `file_scope` overlaps
   never land in the same task creation batch without a dependency between them.
4. **Never silent**: annotate any auto-added edge in the Step 9 task summary/confirmation with
   "(auto: file overlap)" per Component 7 of the Multi-Task Creation Standard.

#### 8.2d: Backlog Reconciliation Check (Component 4b)

Before any task from this batch is actually created (Step 9), run the shared backlog matcher
over every would-be task from 8.2/8.2a/8.2b/8.3/8.4/8.5 — this is the Component 4b check 8.2c's
Component 4a check does not cover: 4a only compares the groups in THIS batch against each
other; 4b compares each one against the full OPEN+CLOSED backlog corpus already in the
repository. Full contract: `.claude/context/patterns/backlog-reconciliation.md` and the
Multi-Task Creation Standard's Component 4b — referenced by path, never restated here.

`file_scope` plumbing below is UNCHANGED — this call already builds a populated `file_scope` per
proposal, which is what makes the mechanical pass computable here at all.
```bash
proposals_json=$(jq -nc --argjson tasks "$pending_task_drafts_json" \
  '[$tasks[] | {id: .slug, title: .title, description: .description, file_scope: .file_scope}]')
echo "$proposals_json" | bash .claude/scripts/audit-task-proposals.sh --proposals-file - \
  > "$WORKDIR/backlog-audit-${SESSION_ID}.json"
```
Capture as `backlog_audit_result` — this is the `--audit-verdict FILE` Step 9.1 passes to each
task's own `state-write.sh` call. This raw matcher output is UNCHANGED by the filtering step
below; it is what gets recorded, never the filtered summary.

**The prompt-worthiness decision is the Corroboration Bar**
(`context/patterns/backlog-reconciliation.md`'s "## The Corroboration Bar" section — cited by
section name, never restated here), never a bare non-`genuinely-new` label check. Augment each
proposal's verdict document with its own `file_scope` (the matcher's own output omits it — see
`backlog-prompt-filter.sh`'s own header for why) and route through the shared filter:
```bash
backlog_filtered=$(jq -c --argjson props "$proposals_json" '
  . as $line |
  ($props[] | select(.id == $line.proposal.id) | .file_scope // []) as $fs |
  ($line | .proposal.file_scope = $fs)
' "$WORKDIR/backlog-audit-${SESSION_ID}.json" | bash .claude/scripts/backlog-prompt-filter.sh)
prompt_worthy_count=$(printf '%s' "$backlog_filtered" | jq -s '[.[] | select(.prompt)] | length')
```

**Never silent**: if ANY proposed task's filtered result has `prompt: true` (a Corroborated
verdict, or an Uncorroborated verdict promoted above `PROMPT_SEMANTIC_THRESHOLD`), surface it via
one AskUserQuestion BEFORE Step 9 creates anything in this batch (this skill executes directly,
with no dispatched agent in the creation path, so `AskUserQuestion` is always reachable here —
unlike `/meta`'s Foreground Requirement workaround, no rehoming is needed):
```json
{
  "question": "The backlog audit found {N} finding(s) against the open/closed backlog. Proceed?",
  "header": "Backlog Check",
  "options": [
    {"label": "Proceed", "description": "Create all selected tasks as planned"},
    {"label": "Fold into existing", "description": "Attach a finding to its matched record instead of creating that one task"},
    {"label": "Cancel this batch", "description": "Stop without creating any tasks from this run"}
  ]
}
```
Render each prompt-worthy finding's verdict, target record, and (for `covered-by-closed`) the
discharging artifact's path in the question body — never a bare archived number. Render the
weakly-corroborated and uncorroborated counts (summed across `backlog_filtered`'s per-proposal
`counts` objects) alongside them even when nothing crosses the prompt bar, per the Non-Silence
Obligation narrowed to the prompt trigger only — every verdict still exists in
`backlog_audit_result`, this step only narrows which one triggers the prompt.
**"Fold into existing"**: branch on the matched verdict's class per the pattern doc's "## Fold
Into Existing" section for the specific task(s) whose result carried `prompt: true`; for every
OTHER pending task in the batch, continue to Step 9 as planned. If the user selects "Cancel this
batch", stop here and skip Step 9 entirely for this run. If `prompt_worthy_count` is 0, skip this
AskUserQuestion and proceed directly — this check must never add friction when there is nothing
to report.

**Milestone assignment** rides on this same step, because the audit verdicts it has just
computed are the pattern's own input. For each pending task draft, derive the assignment per
`.claude/context/patterns/milestone-assignment-pattern.md` (Mode A, the non-interactive
derivation half) — that file holds the ranking, the evidence format and the verdict rule; none
of it is restated here. Probe the store first and skip the derivation silently on a store with
no milestone layer.

`/fix-it` holds a populated per-proposal `file_scope` (Component 4a, built from each tag's
`file:line`) and the audit verdicts above, so the pattern's path-overlap and topic signals are
both live here; the dependency signal is internal to this batch only. On an `ambiguous` verdict
this surface takes the pattern's Mode C deterministic default rather than asking — **no new
question is added here**.

Capture `milestone_cells[]`, one per pending task draft, for Step 9.1's write. Render each cell
— the assigned milestone with its evidence line, or `none (no evidence)` — in the body of the
backlog-audit question above whenever that question fires, and in Step 10's results display
always, so an assignment made without a question is never silent. **No question block is added
to this file**: the count of question blocks here is unchanged from before this step existed,
which is the mechanical form of "no surface asks more questions than it does today".

#### 8.3: Learn-It Task (when created without dependency)

**Condition**: User selected "learn-it task" AND NOTE: tags exist AND has_note_dependency is FALSE

```json
{
  "title": "Update context files from NOTE: tags",
  "description": "Update {N} context files based on learnings:\n\n{grouped by target context}",
  "task_type": "meta",
  "effort": "1-2 hours"
}
```

#### 8.4: Todo-Tasks (if selected)

**Condition**: User selected "TODO tasks" AND user selected specific TODO items

**Check grouping_mode** (from Step 7.5.4, defaults to "separate" if Step 7.5.4 was skipped):

##### 8.4.1: Grouped Mode (grouping_mode == "grouped")

For each topic group in `topic_groups`:

```json
{
  "title": "{topic_label}: {item_count} TODO items",
  "description": "Address TODO items related to {topic_label}:\n\n{item_list}\n\n---\n\nShared context: {shared_terms_description}",
  "task_type": "{detected from majority file type in group}",
  "effort": "{scaled_effort}"
}
```

Where:
- `{topic_label}` = generated label (e.g., "Database Migrations")
- `{item_count}` = number of items in group
- `{item_list}` = formatted list of items:
  ```
  - [ ] {content} (`{file}:{line}`)
  - [ ] {content} (`{file}:{line}`)
  ```
- `{shared_terms_description}` = brief description of why items are grouped (e.g., "Related to database schema changes")

**Effort Scaling Formula**:
```
base_effort = 1 hour
scaled_effort = base_effort + (30 min * (item_count - 1))

Examples:
  1 item  → 1 hour
  2 items → 1.5 hours (1h + 30min)
  3 items → 2 hours (1h + 60min)
  4 items → 2.5 hours (1h + 90min)
```

##### 8.4.2: Combined Mode (grouping_mode == "combined")

Create single task containing all selected TODO items:

```json
{
  "title": "Address {item_count} TODO items",
  "description": "Combined TODO items from scan:\n\n{all_items_list}\n\n---\n\nFiles: {unique_files_list}",
  "task_type": "{detected from majority file type}",
  "effort": "{scaled_effort}"
}
```

Where:
- `{item_count}` = total number of selected TODO items
- `{all_items_list}` = formatted list of all items with checkboxes
- `{unique_files_list}` = comma-separated list of unique files involved

**Effort Scaling**: Same formula as grouped mode.

##### 8.4.3: Separate Mode (grouping_mode == "separate" or default)

For each selected TODO item individually:

```json
{
  "title": "{tag content, truncated to 60 chars}",
  "description": "{full tag content}\n\nSource: {file}:{line}",
  "task_type": "{detected from file type}",
  "effort": "1 hour"
}
```

**Language Detection for Todo-Task** (all modes):
```
.lua -> "general"
.tex  -> "latex"
.md   -> "markdown"
.py/.sh -> "general"
.claude/* -> "meta"
```

#### 8.5: Research-Tasks (if selected)

**Condition**: User selected "Research tasks" AND user selected specific QUESTION items.

Uses `question_grouping_mode` from Step 7.7 (defaults to "separate"). Same grouped/combined/separate modes as TODO tasks (Step 8.4), with these differences:

- **Language detection is content-based** (not file-based): Match question text against keyword lists:
  - lean4: theorem, proof, lemma, axiom, proposition, corollary, derivation
  - formal: logic
  - latex: latex, tex, bibtex, biblatex, latex macro, latex package, compile error
  - typst: typst, typst package, typst compile
  - meta: .claude, command, agent, skill, workflow, state.json, TODO.md, specs/
  - Default: "general"

  (`formula` is deliberately omitted from every row: it can be either mathematical content or a
  rendering question, so it is not guessed at and falls through to `general`.)
- **Effort base**: 1.5 hours (vs 1 hour for TODO tasks), same +30min scaling per additional item
- **Title prefix**: "Research: {content}" for separate mode
- **Description format**: Uses blockquote syntax (`> {question text}`) instead of checkboxes

### Step 9: Update State Files

For each task created:

#### 9.1: Update state.json

Allocate the real task number AND write the `active_projects` entry in ONE mutex-guarded
`state-write.sh` call — `--allocate-into` derives the number inside the mutex, never
precomputed, and the filter records it directly into `active_projects` as that same call's
recording assertion requires. There is no separate "read current state into a shell variable"
step and no two-step `jq`/`--slurpfile` pattern:

```bash
# Create slug from title
slug=$(echo "$title" | tr '[:upper:]' '[:lower:]' | tr ' ' '_' | tr -cd 'a-z0-9_' | cut -c1-50)
```

**Topic Auto-Inference and Confirm (Mode C Suggest-Wrap)**: Before writing each task entry, infer topic from file path and description, then ask user to confirm:

```bash
# Infer topic from source file paths for this task
inferred_topic=""
for tag_path in "${task_file_paths[@]}"; do
  if [[ "$tag_path" == .claude/* || "$tag_path" == specs/* ]]; then
    inferred_topic="agent-system"; break
  elif [[ "$tag_path" == lua/* || "$tag_path" == after/* ]]; then
    inferred_topic="neovim"; break
  elif [[ "$tag_path" == home/* || "$tag_path" == modules/* ]]; then
    inferred_topic="nix-config"; break
  fi
done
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

If `inferred_topic` is empty (the path heuristic missed for this `topic_groups[]` entry),
invoke the Mode A universal fallback instead of setting `topic=""`: follow
@.claude/context/patterns/topic-assignment-pattern.md (Mode A: Interactive, batch variant)
and capture the result in `topic`.

**Resolve `deps_json`** before writing, from already-known real numbers only — never a
precomputed placeholder:
- **Learn-it task** (written first when `has_note_dependency` is TRUE, per 8.2): `deps_json='[]'`.
- **Fix-it task when `has_note_dependency` is TRUE**: `deps_json="[$learn_it_task_num]"`, using
  the REAL number captured immediately after the learn-it task's own write below (see next
  paragraph) — not the Stage 8 symbolic placeholder.
- **All other tasks**: `deps_json='[]'`.

**Resolve `deps_rationale_json` alongside it** — this edge is SEMANTIC, never a file-footprint
coincidence (see `.claude/context/patterns/dependency-edge-rationale.md`, not restated here):
the fix-it task genuinely consumes the learn-it task's investigation findings before it can
safely remove the NOTE: tags that triggered the investigation.
- **Fix-it task when `has_note_dependency` is TRUE**:
  `deps_rationale_json="{\"$learn_it_task_num\": {\"kind\": \"semantic\", \"consumes\": \"the learn-it task's investigation findings for the NOTE: tags this fix-it task resolves\"}}"`.
- **All other tasks** (including the learn-it task itself, which has no dependencies of its
  own): `deps_rationale_json='{}'`.

**Resolve `milestone_args` alongside them**, from this task's own `milestone_cells[]` entry
(Step 8.2d) — never re-derived here. The flags are omitted entirely rather than passed empty,
following the same omit-when-empty convention `dependency_rationale` already uses in this
filter, and every binding is read through `$ARGS.named.*` so the ONE filter compiles whether or
not a milestone was assigned. The membership write is fused into that same filter deliberately:
one jq call under one mutex means `task_ids` never names a not-yet-existing task, which is what
`validate-state.sh` Check 13(a) protects.
```bash
milestone_args=()
if [[ -n "${milestone_cell_id:-}" ]]; then
  milestone_args+=(--argjson milestone_id "\"$milestone_cell_id\"")
  # join an existing batch or form a new one per the pattern's "Join or form a batch"
  # subsection, which owns both join conditions and the <=100-character description bound
  [[ -n "${milestone_cell_batch_index:-}" ]] && \
    milestone_args+=(--argjson milestone_batch_index "$milestone_cell_batch_index")
  [[ -n "${milestone_cell_batch_description:-}" ]] && \
    milestone_args+=(--arg milestone_batch_description "$milestone_cell_batch_description")
  milestone_membership_written="true"
elif [[ -n "${milestone_cell_disposition:-}" ]]; then
  milestone_args+=(--argjson milestone_disposition "$milestone_cell_disposition")
fi
```

**Write the entry**:
```bash
bash .claude/scripts/state-write.sh \
  '.active_projects += [{
     project_number: $new_num, project_name: $ARGS.named.slug, status: "not_started",
     task_type: $ARGS.named.ttype, title: $ARGS.named.title, description: $ARGS.named.desc,
     topic: $ARGS.named.topic, dependencies: $deps, artifacts: [],
     milestone_disposition: ($ARGS.named.milestone_disposition // null)
   } + (if ($rationale | length) > 0 then {dependency_rationale: $rationale} else {} end)
     | if .milestone_disposition == null then del(.milestone_disposition) else . end]
   | if ($ARGS.named.milestone_id // null) != null then
       .roadmap_milestones = [.roadmap_milestones[] | if .id == $ARGS.named.milestone_id then
         .batches = (if ($ARGS.named.milestone_batch_index // null) != null
                     then (.batches | to_entries | map(if .key == $ARGS.named.milestone_batch_index then (.value | .task_ids += [$new_num]) else .value end))
                     else .batches + [{"task_ids": [$new_num], "description": $ARGS.named.milestone_batch_description}] end)
       else . end]
     else . end' \
  --allocate-into new_num \
  --arg slug "$slug" --arg ttype "$task_type" --arg title "$title" --arg desc "$description" \
  --arg topic "$topic" --argjson deps "$deps_json" --argjson rationale "$deps_rationale_json" \
  --audit-verdict "$WORKDIR/backlog-audit-${SESSION_ID}.json" \
  "${milestone_args[@]}" \
  --session-id "$SESSION_ID"

# Read back the number this call actually allocated (never assumed), by the slug just written:
task_num=$(jq -r --arg slug "$slug" \
  '.active_projects[] | select(.project_name == $slug) | .project_number' \
  specs/state.json)
```

If this write was the learn-it task, capture its real number for the fix-it task written next:
```bash
learn_it_task_num="$task_num"
```

Illustrative entry shape (for reference only — the literal entry written by the call above, not
a second, separate write):
```json
{
  "project_number": {N},
  "project_name": "{slug}",
  "status": "not_started",
  "task_type": "{task_type}",
  "title": "{title}",
  "description": "{description}",
  "topic": "{auto-inferred topic}",
  "dependencies": [{learn_it_task_num or empty}],
  "dependency_rationale": {"{learn_it_task_num}": {"kind": "semantic", "consumes": "..."}}
}
```
(`dependency_rationale` present only when `dependencies` is non-empty — i.e. only on the fix-it
task when `has_note_dependency` is TRUE; omitted entirely otherwise, per the field's own
omit-the-key convention.)

Note: The `"topic"` field is always populated (topic assignment is mandatory — the
Mode A universal fallback runs whenever the path heuristic cannot infer a topic).

#### 9.2: (Removed — state.json is authoritative for task entries)

The state.json update in Step 9.1 already writes the task data. TODO.md will be regenerated via generate-todo.sh in Step 9.4 after all state.json writes complete.

### Step 9.3: Assign Topics via manage-topics.sh (Non-Blocking)

After each task has been written to state.json, assign the confirmed topic via `manage-topics.sh set`. The `set` subcommand also calls `add` internally, so no standalone `add` call is needed:

```bash
# For each task created, call set AFTER the task entry exists in state.json
# topic is the value from Mode C confirm in Step 9.1 (may be "" if user skipped)
if [[ -n "$topic" ]]; then
  bash .claude/scripts/manage-topics.sh set "$task_num" "$topic" \
    2>/dev/null || echo "Warning: manage-topics.sh set failed for task $task_num (non-fatal)" >&2
fi
```

The `manage-topics.sh set` call updates both the task entry's `topic` field and the `active_topics` array atomically. Topics that are empty/null are skipped via the `[[ -n "$topic" ]]` guard.

### Step 9.4: Regenerate TODO.md (Non-Blocking)

After all tasks have been written to state.json, regenerate the entire TODO.md from state.json:

```bash
bash .claude/scripts/generate-todo.sh \
  2>/dev/null || echo "Note: Failed to regenerate TODO.md (non-fatal)" >&2
```

When at least one task in this batch joined a milestone (Step 9.1 set
`milestone_membership_written`), regenerate the rendered roadmap too and resolve its own output
path for Step 11's pathspec. Resolve it via `roadmap_entries_output_path`, which honours
`roadmap_context.output_path`, never a hardcoded `specs/ROADMAP.md`. A batch whose every task
took the `none` branch touches `state.json` alone and needs no regeneration:

```bash
roadmap_out=""
if [[ "${milestone_membership_written:-false}" == "true" ]]; then
  bash .claude/scripts/roadmap-integration.sh --regenerate \
    2>/dev/null || echo "Note: Failed to regenerate the roadmap (non-fatal)" >&2
  source .claude/scripts/lib/roadmap-entries-lib.sh
  roadmap_out="$(roadmap_entries_output_path specs/state.json)"
fi
```

### Step 10: Display Results

Show summary of created tasks:

```
## Tasks Created from Tags

**Tags Processed**: {N} across scanned files

### Created Tasks

| # | Type | Title | Language | Topic |
|---|------|-------|----------|-------|
| {N} | fix-it | Fix issues from FIX:/NOTE: tags | {lang} | {topic} |
| {N+1} | learn-it | Update context files from NOTE: tags | meta | agent-system |
| {N+2} | todo | {title} | {lang} | {topic} |
| {N+3} | research | Research: {question title} | {lang} | {topic} |

---

**Next Steps**:
1. Review tasks in TODO.md
2. Run `/orchestrate {first_task}` to begin
3. Progress through the research -> plan -> implement dispatch cycle
```

### Step 11: Git Commit (Postflight)

If tasks were created, commit changes via `.claude/scripts/git-commit-scoped.sh`, the single
sanctioned implementation of path-scoped, mutex-serialized committing:

```bash
task_count={number of tasks created}
commit_paths=(specs/TODO.md specs/state.json)
# Step 9.4's resolved roadmap output path, present only when a membership write occurred. This
# call passes no --task, so git-commit-scoped.sh's V10 containment guard is disabled and the
# added path cannot be dropped from the pathspec.
[[ -n "${roadmap_out:-}" ]] && commit_paths+=("$roadmap_out")
bash .claude/scripts/git-commit-scoped.sh \
  --message "fix-it: create $task_count tasks from tags" \
  --session "$session_id" \
  -- "${commit_paths[@]}"
```

---

## Error Handling

See `rules/error-handling.md` for general patterns. Skill-specific behaviors:

- **Path access errors**: Log warning per invalid path, continue with valid ones; exit if none remain
- **No tags found**: Not an error -- report informatively and exit without prompts
- **state.json/TODO.md failures**: `state-write.sh` already fails loudly (non-zero exit, target
  file untouched) on a transform or mutex error; report partial success with the exact exit code
  and stderr message rather than retrying via a hand-rolled bypass of the shared writer
- **Git commit failure**: Non-blocking (tasks still created)

## Standards Reference

Implements the multi-task creation pattern (full compliance). See `.claude/docs/reference/standards/multi-task-creation-standard.md`.

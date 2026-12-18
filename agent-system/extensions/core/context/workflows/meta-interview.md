# /meta Interview Workflow

The interview `/meta` runs before any task is written: the breakdown, the checks derived from
it, and the confirmation. `skills/skill-meta/SKILL.md` reads this file and executes it inline,
in its own execution and never in a dispatched subagent, because `AskUserQuestion` is withheld
from every dispatched subagent (see `docs/reference/standards/agent-frontmatter-standard.md`'s
"Tool Withholding from Dispatched Subagents" section). The answers go to `meta-builder-agent`,
which writes the confirmed tasks (Interview Stages 6 `CreateTasks` and 7 `DeliverSummary`).

---

## Interactive Mode: Interview Stages 0-5

Execute these stages using `AskUserQuestion` for every user-choice point.

### Interview Stage 0: DetectExistingSystem

**Action**: Analyze existing .claude/ structure

```bash
# Count existing components at the resolved target root
cmd_count=$(ls "${TARGET_ROOT}/.claude/commands"/*.md 2>/dev/null | wc -l)
skill_count=$(find "${TARGET_ROOT}/.claude/skills" -name "SKILL.md" 2>/dev/null | wc -l)
agent_count=$(ls "${TARGET_ROOT}/.claude/agents"/*.md 2>/dev/null | wc -l)
rule_count=$(ls "${TARGET_ROOT}/.claude/rules"/*.md 2>/dev/null | wc -l)
active_tasks=$(jq '.active_projects | length' "${TARGET_ROOT}/specs/state.json")
```

**Output**:
```
## Existing .claude/ System Detected

**Components**:
- Commands: {N}
- Skills: {N}
- Agents: {N}
- Rules: {N}
- Active Tasks: {N}
```

### Interview Stage 1: InitiateInterview

**Output**:
```
## Building Your Task Plan

I'll help you create structured tasks for your .claude/ system changes.

**Process** (5-10 minutes):
1. Understand what you want to accomplish
2. Break down into discrete tasks
3. Review and confirm task list
4. Create tasks in TODO.md

**What You'll Get**:
- Task entries in TODO.md and state.json
- Clear descriptions and priorities
- Dependencies mapped between tasks
- Ready for a research -> plan -> implement dispatch cycle

Let's begin!
```

**Checkpoint**: User understands process

### Interview Stage 2: GatherDomainInfo

**Question 1** (via AskUserQuestion):
```json
{
  "question": "What do you want to accomplish with this change?",
  "header": "Purpose",
  "options": [
    {"label": "Add a new command", "description": "Create a new /command for users"},
    {"label": "Add a new skill or agent", "description": "Create execution components"},
    {"label": "Fix or enhance existing component", "description": "Modify existing commands/skills/agents"},
    {"label": "Create documentation or rules", "description": "Add guides, rules, or context files"},
    {"label": "Something else", "description": "Let me explain..."}
  ]
}
```

**Capture**: purpose, change_type

**Question 2** (via AskUserQuestion):
```json
{
  "question": "What part of the .claude/ system is affected?",
  "header": "Scope"
}
```

**Capture**: affected_components, scope

**Checkpoint**: Domain and purpose clearly identified

**Context Loading Trigger**:
- If user selects "Add a new command" -> Load `creating-commands.md`
- If user selects "Add a new skill or agent" -> Load `creating-skills.md` AND `creating-agents.md`
- If user selects "Fix or enhance existing" -> Load relevant existing component file

### Interview Stage 2.5: DetectDomainType

**Classification Logic**:
- Keywords: "command", "skill", "agent", "meta", ".claude/" -> task_type = "meta"
- Otherwise -> task_type = "general"

**Note**: the literal `.claude/` string stays in this *keyword* list intentionally — a user typing
`.claude/` still signals a meta task. This is independent of `file_scope`/`affected_area`, which
Component 4a and Stage 3.5 always populate with `agent-system/extensions/core/**` source-store
paths, never `.claude/**`. Do not "fix" this keyword into `agent-system/extensions/core/` — the
keyword and the produced file_scope are deliberately different strings serving different purposes.

### Interview Stage 3: IdentifyUseCases

**Question 3** (via AskUserQuestion):
```json
{
  "question": "Can this be broken into smaller, independent tasks?",
  "header": "Task Breakdown",
  "options": [
    {"label": "Yes, there are multiple steps", "description": "3+ distinct tasks needed"},
    {"label": "No, it's a single focused change", "description": "1-2 tasks at most"},
    {"label": "Help me break it down", "description": "I'm not sure how to divide it"}
  ]
}
```

**Question 4** (if breakdown needed):
- Ask user to list discrete tasks
- Capture: task_list[]

**Description Form**: every `task_list[]` description, including one combined at Stage 3.5, is
written to the budget in `context/standards/task-creation-standard.md`'s "Description Budget"
section and closes with one line:

`Removes: {what the change removes or simplifies}. Net: {expected net lines, signed}.`

A task that only adds says on that line why no removal or simplification answers the same
need. The form of the answer is `context/standards/cause-first-response.md`'s "The Ladder" and
"The Cost Statement".

**Question 5** (if multiple tasks, via AskUserQuestion):
```json
{
  "question": "Do any of these tasks depend on others? (A task can't start until its dependencies complete)",
  "header": "Task Dependencies",
  "options": [
    {"label": "No dependencies", "description": "All tasks can start independently"},
    {"label": "Linear chain", "description": "Each task depends on the previous one (1 -> 2 -> 3)"},
    {"label": "Custom", "description": "I'll specify which tasks depend on which"}
  ],
  "context": "Example: 'Task {M} depends on Task {N}' means Task {N} must complete before Task {M} can start."
}
```

**Question 5 follow-up** (if "Custom" selected):
```json
{
  "question": "For each dependent task, list what it depends on and what each dependency is consumed for:",
  "header": "Specify Dependencies",
  "format": "Task {N}: depends on Task {M} (consumes: {what M's output N needs}), Task {P} (consumes: {...})",
  "examples": [
    "Task {M}: depends on Task {N} (consumes: the schema Task {N} lands)",
    "Task {P}: depends on Task {N} (consumes: the migration Task {N} runs), Task {M} (consumes: `lib/foo.sh`'s new helper)"
  ]
}
```

**Capture**: dependency_map{task_idx: [dep_idx, ...]} and, in parallel,
dependency_rationale{task_idx: {dep_idx: {"kind": "semantic", "consumes": "..."}}} — every edge
captured here is semantic (see `.claude/context/patterns/dependency-edge-rationale.md`, not
restated here: topical/lexical proximity is never sufficient, the user's own "consumes" answer
is what is recorded).
- "No dependencies": dependency_map = {}, dependency_rationale = {}
- "Linear chain": dependency_map = {2: [1], 3: [2], 4: [3], ...}; dependency_rationale records
  each as `{"kind": "semantic", "consumes": "the prior task in this linear chain"}` — a weaker
  naming than Custom's user-supplied text, but still a stated reason rather than silence, since
  "linear chain" is itself an explicit ordering choice the user made.
- "Custom": dependency_map from user input (1-based indices matching task_list order);
  dependency_rationale from the same answer's "(consumes: ...)" clauses, one per listed
  dependency.

**Dependency Validation** (immediate, before proceeding): no task depends on itself, every
referenced index exists in `task_list`, and the map has no cycle.

**On Validation Failure**: Present error message via AskUserQuestion and return to dependency input.

**Question 5b** (optional, via AskUserQuestion):
```json
{
  "question": "Should any tasks depend on existing tasks in your TODO?",
  "header": "External Dependencies",
  "options": [
    {"label": "No", "description": "Only dependencies between new tasks"},
    {"label": "Yes", "description": "I'll specify existing task numbers"}
  ]
}
```

**Question 5b follow-up** (if "Yes" selected):
```json
{
  "question": "For each task needing external dependencies, list existing task numbers and what each is consumed for:",
  "header": "Specify External Dependencies",
  "format": "Task {N}: depends on #35 (consumes: {...}), #36 (consumes: {...})",
  "examples": [
    "Task {N}: depends on #{X} (consumes: the decision #{X}'s report records)",
    "Task {P}: depends on #{X} (consumes: ...), #{Y} (consumes: ...)"
  ]
}
```

**Capture**: external_dependencies{task_idx: [existing_task_num, ...]} and, in parallel,
dependency_rationale{task_idx: {existing_task_num: {"kind": "semantic", "consumes": "..."}}} —
every external edge declared here is semantic, same rule as Question 5 above.

**External Dependency Validation**: look each number up in `active_projects` of
`${TARGET_ROOT}/specs/state.json`, and warn for one that is absent (it may be archived).

**Note**: External dependency warnings are non-blocking. Validation occurs at Stage 6 (CreateTasks) with full state.json access.

**Context Loading Trigger**:
- If "Help me break it down" selected -> Load `component-selection.md` decision tree
- If discussing template-based components -> Load relevant template file

**Stage 3 Capture Summary**:
- `task_list[]`: Array of task titles/descriptions
- `dependency_map{}`: Map of task index -> [dependency indices] (internal)
- `external_dependencies{}`: Map of task index -> [existing task numbers] (external)
- `dependency_rationale{}`: Map of task index -> {dep_idx or existing_task_num:
  {kind, consumes}} — built in parallel with the two maps above and with Component 4a's
  auto-add below; carried forward unresolved (index-keyed, not yet real task numbers) through
  Stage 3.5's consolidation to Interview Stage 6 (`CreateTasks`), which resolves it the same way
  it already resolves `dependency_map`/`external_dependencies` themselves.

**File Footprint Capture and Overlap Detection (Component 4a)**: Before finalizing
`dependency_map`, capture and apply footprint overlap:

1. **Populate `file_scope` per task** in `task_list[]`:
   - If the user's Stage 3 breakdown names specific files or directories for a task, use those
     paths directly.
   - Otherwise, infer `file_scope` via a keyword-to-directory heuristic over the task's
     title/description: match domain keywords (e.g. "skill", "agent", "command", "rule",
     "context pattern") against their corresponding source-store subdirectories under
     `agent-system/extensions/core/` (`skills/`, `agents/`, `commands/`, `rules/`,
     `context/patterns/`, etc.) — **never** `.claude/`, which is a disposable deploy tree — and any
     explicit file paths already mentioned in the interview transcript. Bias toward the broader
     directory prefix when uncertain — over-declaring only costs parallelism, never correctness.
     **Known limitation**: `agent-system/extensions/core/` is the documented default; the heuristic
     has no reliable signal to distinguish core scope from an extension's own source directory
     (e.g. `agent-system/extensions/email/...`) without parsing extension manifests, so
     extension-scoped tasks require human correction rather than a guess.
2. **Run the shared overlap algorithm** (`.claude/context/patterns/file-footprint-overlap.md`,
   referenced by path — do not restate the rule) pairwise across `task_list[]`'s `file_scope`
   entries.
3. **Auto-add a serializing dependency** into `dependency_map` for every overlapping pair with no
   existing edge (from the Question 5/5b interview above or a prior 4a pass): the
   later/lower-priority task index depends on the other. This edge carries no semantic content
   (see `.claude/context/patterns/dependency-edge-rationale.md`): record it in
   `dependency_rationale[later_idx][earlier_idx] = {"kind": "serialization"}`, never
   `"semantic"`, and never overwrite an existing `dependency_rationale` entry for the same pair
   (a prior 4a pass or the Question 5/5b interview may have already recorded one).
4. **Never silent**: every edge added by this step must be visibly annotated
   "(auto: file overlap)" in the Stage 5 (ReviewAndConfirm) task summary table so the user can
   override it by selecting "Revise".

This runs automatically (no AskUserQuestion gate) and re-validates the augmented
`dependency_map` against the same self-reference/cycle checks used above.

### Interview Stage 3.5: AnalyzeConsolidation (Task Consolidation)

**Skip Condition**: Execute ONLY when:
- User provided task_list with 2+ items (single task needs no consolidation)
- At least 2 items share topic indicators (otherwise no groupings to suggest)

**Purpose**: Proactively analyze user-provided task breakdown for opportunities to consolidate related items into fewer, more coherent tasks. This follows the "minimize tasks" principle - fewer, well-scoped tasks are better than many fragmented ones.

**3.5.1: Extract Topic Indicators**

For each task in task_list, extract:
- **Shared-Target Indicator**: the anticipated narrow `file_scope` path(s) the task would declare,
  and any named acceptance gate or check it resolves (e.g. a specific validator script, a named
  CI gate). See Component 0 (Task-Count Reasoning) in
  `.claude/docs/reference/standards/multi-task-creation-standard.md` for the full rule and its
  narrowness exclusion (a directory root or broad, widely-edited infrastructure file does not
  count).
- **Key Terms**: Significant words (nouns, verbs) from title/description, ignoring stop words (a, the, in, on, for, to, and, or)
- **Component Type**: Identify component (command, skill, agent, rule, context, documentation)
- **Affected Area**: Parse for directory mentions and map to source-store paths (agent-system/extensions/core/commands/, agent-system/extensions/core/skills/, agent-system/extensions/core/agents/, etc.) — never the `.claude/` deploy tree; see the Known limitation note under Component 4a above (defaults to `core`, extension-scoped tasks need human correction)
- **Action Type**: Categorize by action (create, modify, fix, document, refactor, test)

**Example Extraction**:
```
Task: "Create a new /export command for documentation"
  -> key_terms: ["export", "command", "documentation"]
  -> component_type: "command"
  -> affected_area: "agent-system/extensions/core/commands/"
  -> action_type: "create"

Task: "Add export skill to handle PDF generation"
  -> key_terms: ["export", "skill", "PDF", "generation"]
  -> component_type: "skill"
  -> affected_area: "agent-system/extensions/core/skills/"
  -> action_type: "create"
```

**3.5.2: Cluster Tasks by Shared Indicators**

Apply clustering algorithm (matches /fix-it pattern). The shared-target/shared-gate branch below
is the **primary** match criterion — it runs first because it is the sharper, structural signal
Component 0 names (shared narrow `file_scope` entry or a single named acceptance gate), ahead of
the fuzzy `component_type`/`affected_area` and key-term branches, which cannot see it:

```python
groups = []

for task in task_list:
  matched = False

  # Primary match: shares a narrow file_scope entry or the same named acceptance gate
  # (Component 0, multi-task-creation-standard.md). Excludes directory-root or broad
  # widely-edited infrastructure files -- see the narrowness qualifier there.
  for group in groups:
    if shares_narrow_file_target(task, group) or shares_acceptance_gate(task, group):
      group.items.append(task)
      group.key_terms = union(group.key_terms, task.key_terms)
      matched = True
      break

  # Secondary match: same component_type AND same affected_area
  if not matched:
    for group in groups:
      if task.component_type == group.component_type and task.affected_area == group.affected_area:
        group.items.append(task)
        group.key_terms = union(group.key_terms, task.key_terms)
        matched = True
        break

  # Tertiary match: 2+ shared key_terms
  if not matched:
    for group in groups:
      shared = intersection(task.key_terms, group.key_terms)
      if len(shared) >= 2:
        group.items.append(task)
        group.key_terms = union(group.key_terms, task.key_terms)
        matched = True
        break

  # No match: create new group
  if not matched:
    groups.append(Group(items=[task], key_terms=task.key_terms,
                        component_type=task.component_type,
                        affected_area=task.affected_area))
```

**3.5.3: Generate Topic Labels**

For each group with 2+ items, generate label from:
- Most common key terms (up to 3)
- Component type (e.g., "Command Changes", "Skill Updates")
- Example: "Export Functionality (command + skill)" for two export-related tasks

**3.5.4: Check Skip Condition**

If no groups have 2+ items (all tasks are independent):
- Skip to Stage 4.5 (no consolidation benefit)
- Set: `topic_consolidation_skipped = true`

**3.5.5: Present Topic Consolidation Picker**

**Question** (via AskUserQuestion):
```json
{
  "question": "I found related tasks that could be consolidated. How should they be grouped?",
  "header": "Task Consolidation",
  "multiSelect": false,
  "options": [
    {
      "label": "Accept suggested groups",
      "description": "Creates {N} consolidated tasks: {group_summaries}"
    },
    {
      "label": "Keep as separate tasks",
      "description": "Creates {M} individual tasks (as you provided)"
    },
    {
      "label": "Customize groupings",
      "description": "I'll specify which items to combine"
    }
  ]
}
```

**Where**:
- `{N}` = Number of groups after consolidation
- `{M}` = Original number of individual tasks
- `{group_summaries}` = Brief list like "Export (2 items), Testing (2 items)"

**3.5.6: Handle User Response**

**If "Accept suggested groups"**:
- Replace task_list with consolidated groups
- Each group becomes one task with one combined description, rewritten to Stage 3's
  Description Form

**If "Keep as separate tasks"**:
- Proceed with original task_list unchanged

**If "Customize groupings"**:
- Present Tier 2 multiSelect picker. Each option's `description` is a single-clause summary of
  that item's own task description, word-boundary truncated per
  `context/standards/interactive-selection.md`'s `## Option Rendering Helper` convention (cite
  the section rather than restating its width) -- never a bare position placeholder:
```json
{
  "question": "Select items to combine into a single task:",
  "header": "Custom Grouping",
  "multiSelect": true,
  "options": [
    {"label": "{task_1_title}", "description": "{task_1_description, word-boundary truncated}"},
    {"label": "{task_2_title}", "description": "{task_2_description, word-boundary truncated}"},
    ...
  ]
}
```
- Selected items become one consolidated task
- Remaining items stay as individual tasks
- Repeat until user confirms groupings are complete

**Capture**: Updated task_list (may be consolidated), consolidation_mode

---

### Interview Stage 4.5: AssignTopic (Topic Assignment)

**Purpose**: Assign a topic to all tasks in this batch for Task Order grouping in TODO.md.

Follow @.claude/context/patterns/topic-assignment-pattern.md (Mode A: Interactive, batch variant).
Note: question wording is plural — "Assign a topic to these tasks?". Topic assignment is
mandatory: there is no Skip option, so this stage always produces a non-empty topic.

**Capture**: `batch_topic` (non-empty string by construction — Mode A has no Skip option) —
used in Stage 5 confirmation table and Stage 6 state.json entry.

---

### Interview Stage 4.6: BacklogReconciliation (Component 4b)

**Purpose**: Component 4a (above, in Stage 3) only compares proposed tasks against EACH OTHER,
within this one creation batch. This stage closes that gap: compare the now-finalized
`task_list[]` (post-consolidation — the list is stable by this
point, unlike right after 4a where Stage 3.5 consolidation can still merge entries) against the
full backlog CORPUS — every OTHER open and closed record already in the repository. Full
contract: `.claude/context/patterns/backlog-reconciliation.md` (verdict vocabulary, the two
passes, the False-Negative Posture, the Non-Goals) and
`.claude/docs/reference/standards/multi-task-creation-standard.md`'s Component 4b — referenced by
path, never restated here.

**Run the shared matcher over the whole batch**, foreground (this skill's own execution, where
`AskUserQuestion` is reachable — never inside the dispatched `meta-builder-agent`):
```bash
proposals_json=$(jq -nc --argjson tasks "$task_list_json" \
  '[$tasks[] | {id: .project_name_candidate, title: .title, description: .description, file_scope: .file_scope}]')
# project_name_candidate: the SAME slug-derivation Stage 6 (CreateTasks) will use for this task's
# eventual project_name — computed here, before any number is allocated, so the verdict's
# proposal.id matches the project_name state-write.sh's audit-evidence gate will look for.
echo "$proposals_json" | bash .claude/scripts/audit-task-proposals.sh --proposals-file - \
  > "$WORKDIR/backlog-audit-${SESSION_ID}.json"
```
Capture the resulting NDJSON as `backlog_audit_result` (one line per proposed task) — this is the
`--audit-verdict FILE` Stage 6 passes to each task's own `state-write.sh` call later, and is
UNCHANGED by the filtering step below (it is what gets recorded, never the filtered summary).

**Route through the shared filter** before rendering, so the Backlog Check column reflects the
Corroboration Bar (`context/patterns/backlog-reconciliation.md`'s "## The Corroboration Bar"
section — cited by section name, never restated here) rather than a bare label check:
```bash
backlog_filtered=$(jq -c --argjson props "$proposals_json" '
  . as $line |
  ($props[] | select(.id == $line.proposal.id) | .file_scope // []) as $fs |
  ($line | .proposal.file_scope = $fs)
' "$WORKDIR/backlog-audit-${SESSION_ID}.json" | bash .claude/scripts/backlog-prompt-filter.sh)
```

**Render into the Stage 5 confirmation table**: for each proposed task, take its `backlog_filtered`
line and derive a **Backlog Check** cell per Component 7's worked-example convention
(`genuinely-new`; `overlaps-N (auto: edge added)` for an auto-applied `overlaps-open` edge,
annotated identically to Component 4a's own auto-edge annotation; every OTHER verdict in
`prompt_worthy_verdicts` — `duplicate-of-open`/`subset-of-open`/`superset-of-open`/`narrow-open`/
`covered-by-closed` — rendered with its target and its Stage 5 disposition, never applied
before the confirmation). This
GENERALIZES the existing `scope-blind`-collapses-to-a-count allowance: every verdict the filter
classifies weakly-corroborated or uncorroborated (not only `scope-blind`) collapses to a compact
count per proposal rather than one row each — the underlying verdict data is still fully present
in `backlog_audit_result`, never dropped, only the TABLE ROW is narrowed to the prompt-worthy set.

**Two-part Non-Silence Obligation**: every verdict still exists in `backlog_audit_result` and the
weakly-corroborated/uncorroborated counts are always rendered (even as a bare count when zero
cross the prompt bar); only the FULL-ROW treatment is narrowed to `prompt_worthy_verdicts`. A
`covered-by-closed` verdict that IS corroborated is RENDERED as a full row, never auto-dropped —
the proposal may still be genuinely new relative to what the cited discharging artifact actually
landed, and only the user can make that call, through Stage 5's "Revise".

**This runs automatically (no separate AskUserQuestion gate of its own)** — the rendered table is
what Stage 5's EXISTING confirmation question covers; Backlog Reconciliation does not invent a
second interactive gate (Multi-Task Creation Standard's Foreground Requirement, reused rather
than duplicated).

**Capture**: `backlog_audit_result` (the full NDJSON, one line per task — carried forward to
Stage 6 for the `--audit-verdict` flag), `backlog_filtered` (the per-task classification), and
the derived `backlog_check_cells[]` (one rendered cell per task, for Stage 5's table).

---

### Interview Stage 4.7: LandingTargetDeclaration

**Purpose**: Run `.claude/context/standards/task-creation-standard.md`'s Creation-Time Gate over
the now-finalized `task_list[]` — see that file's "Creation-Time Gate" section for the
definition, the four admissible kinds, and the refusal shape; none of it is restated here.

For each task in `task_list[]`, judge its finalized description against the gate: does it
already name a landing target, or is its only declared deliverable a report, a verdict, an
investigation, or a recommendation with no landing target named?

- **Already named**: capture a rendered **Landing Target** cell of `{kind}: {target}` for
  Stage 5's table. No further action.
- **Not named**: infer a concrete candidate target from the task's own `file_scope` or subject
  matter and capture the cell as `inferred: {candidate target}` — carrying Stage 4.6's
  never-silent posture: an inferred declaration is rendered as inferred, never folded silently
  into the description as if the user had stated it.

**This runs automatically (no separate AskUserQuestion gate of its own)**, exactly as Stage 4.6
does not invent a second interactive gate: the rendered Landing Target cell is what Stage 5's
existing confirmation question covers. The user accepts an inferred target as written, corrects
it, or marks the task for declared abandonment via "Revise" before any task is created.

**Capture**: `landing_target_cells[]` (one rendered cell per task, for Stage 5's table).

---

### Interview Stage 4.8: CreationTimeRouteEstimate

For each task in `task_list[]`, apply `/meta`'s rule from
`context/contracts/research-route-rubric.md`'s Creation-Time Estimate section:

- **Its `file_scope` names its edit sites** (at least one entry is a file path): choose
  `implement_direct`, `light_plan` or `phased_plan` by that section's rule 2 cues, and capture
  the cell as `{verdict}` plus a one-line rationale.
- **It names none** (the `file_scope` is empty or holds directories only): capture the cell as
  `(start at research)` and leave the field off.

`needs_more_research` and `divide` are refused at the write layer
(`state-write.sh --route-verdict-creation`) and are never derived here. No question is asked;
the user objects through Stage 5's "Revise".

**Capture**: `entry_route_cells[]` (one entry per task — a verdict object
`{"verdict":"...","rationale":"...","evidence":[...]}` or absent/empty for "start at research" —
for Stage 5's table AND for Stage 6's write loop, which passes it straight through to
`meta-builder-agent`'s per-task `state-write.sh --route-verdict-creation` call with no
re-derivation).

---

### Interview Stage 4.9: MilestoneAssignment

Place each task in `task_list[]` in a milestone, or record `none` as a deliberate disposition,
per `context/patterns/milestone-assignment-pattern.md` (Mode A, the non-interactive derivation
half). That file holds the ranking, the evidence format, the verdict rule and the write's
bounds; none of it is restated here.

**Probe the store first**: on a store with no milestone layer the whole stage is skipped
silently, no cell is rendered, and Stage 5's Milestone column is omitted from the table.

All three of the pattern's ranking inputs are live on this surface — `/meta` holds
`dependencies` (Stage 3 plus Component 4a), `file_scope` (Stage 3 / Component 4a) and the
backlog audit verdicts (Stage 4.6) — so the derivation runs here with no new scan and no
weaker signal than `/task` has.

**No new interactive question is asked here** — this is a derivation from already-finalized task
text and already-collected audit output, not a prompt, exactly as Stages 4.6, 4.7 and 4.8 run
automatically with no gate of their own. The user objects through Stage 5's "Revise" option.

**Capture**: `milestone_cells[]` (one entry per task — the assigned milestone plus its evidence
line, or the recorded `none` disposition) for Stage 5's table AND for Stage 6's write loop,
which passes it straight through to `meta-builder-agent`'s per-task `state-write.sh` call with
no re-derivation.

---

### Interview Stage 5: ReviewAndConfirm (CRITICAL)

**MANDATORY**: User MUST confirm before any task is created or amended.

**Disposition per row**: a proposal that an open task already covers amends that task and is
left out of the create set (`context/standards/cause-first-response.md`, "Attaching"). Among
the row's full-row Backlog Check verdicts, the first one that names an open task as
`duplicate-of-open`, `subset-of-open` or `superset-of-open` decides, wherever it sits in the
cell:

- `duplicate-of-open #N` or `subset-of-open #N`: **amend #N**. Carrier: the report artifact of
  `context/patterns/backlog-reconciliation.md`'s "Fold Into Existing".
- `superset-of-open #N`: **amend #N (widen)**. Carrier: the `state-write.sh` description
  object-merge of `skills/skill-reviser/SKILL.md`'s "For Description Update". The carrier is
  the report artifact instead when the widened description would pass the ceiling in
  `context/standards/task-creation-standard.md`'s "Description Budget", or when task N is
  mid-dispatch (its status is `researching`, `planning` or `implementing`).
- A row with none of those three (`genuinely-new`, `overlaps-N`, `narrow-open #N`,
  `covered-by-closed`, a count cell, alone or together): **create**.

A dependency that another row declared on an amended row becomes an external dependency on #N.

**Present summary**:
```
## Task Summary

**Domain**: {domain}
**Purpose**: {purpose}
**Scope**: {affected_components}

**Proposals** ({N} total: {C} to create, {A} to amend):

| # | Title | Length | Topic | Removes / Net | Dependencies | Backlog Check | Landing Target | Entry Route | Milestone |
|---|-------|--------|-------|---------------|--------------|---------------|----------------|-------------|-----------|
| {N} | {title} | {chars} | {topic} | {removal}; {net lines} | None | genuinely-new | {kind}: {target} | (start at research) | {milestone id} ({evidence}) |
| {N} | {title} | {chars} | {topic} | {removal}; {net lines} | Task {M}, #{ext_task} | duplicate-of-open #{X} — amend #{X} | inferred: {candidate target} | light_plan | none (no evidence) |

**Length column**: the description's character count, read against the ceiling in
`context/standards/task-creation-standard.md`'s "Description Budget".

**Removes / Net column**: the description's closing line (Stage 3's Description Form).

**Dependencies column**: "Task {M}" is another row of this batch, "#{N}" an existing task, and
"(auto: file overlap)" an edge Component 4a added (Stage 3).

**Backlog Check column**: Stage 4.6's cell, per
`context/patterns/backlog-reconciliation.md` ("Verdict Vocabulary", "The Corroboration Bar").

**Landing Target column**: Stage 4.7's cell, per
`context/standards/task-creation-standard.md` ("Creation-Time Gate").

**Entry Route column**: Stage 4.8's cell, per `context/contracts/research-route-rubric.md`
("Creation-Time Estimate").

**Milestone column**: Stage 4.9's cell, per `context/patterns/milestone-assignment-pattern.md`;
omitted on a store with no milestone layer.

Every derived cell is changed through "Revise".
```

**Use AskUserQuestion**:
```json
{
  "question": "Apply this table?",
  "header": "Confirm",
  "options": [
    {"label": "Apply as shown", "description": "Create {C} tasks and amend {A} open tasks, each row as the table shows"},
    {"label": "Revise", "description": "Go back and adjust the breakdown, a row's disposition or a derived cell"},
    {"label": "Cancel", "description": "Exit without creating or amending anything"}
  ]
}
```

**If user selects "Cancel"**: Return completed status with cancelled flag; nothing is created or
amended.
**If user selects "Revise"**: Go back to Stage 3. This is also where the user overrides a
disposition. To create a covered proposal anyway they give the reason, which becomes the first
sentence of that task's description and turns the row to **create**. To fold a `narrow-open` or
`covered-by-closed` finding they say so, and the row follows that verdict's branch of "Fold
Into Existing".
**If user selects "Apply as shown"**: apply every amend row through its carrier, in this skill's
own execution, then proceed to Stage 6 (CreateTasks) with the create rows only. A batch whose
every row amends dispatches no agent.

Each amended task is committed with the call `skills/skill-reviser/SKILL.md`'s Stage 9 gives
under "For Description Update" (that task's directory, `specs/TODO.md`, `specs/state.json`). A
report-artifact amend uses the same call with the message `task {N}: attach finding`.

---

## Prompt Mode: Clarification and Confirmation

When mode is "prompt", run these steps in place of Interview Stages 0-5. Task creation is
`meta-builder-agent`'s work, as in interactive mode.

### Step 1: Parse Prompt for Keywords

Identify:
- Language indicators: "command", "skill", "latex", etc.
- Change type: "fix", "add", "refactor", "document", "create"
- Scope: component names, file paths, feature areas

### Step 2: Check for Related Tasks

Search state.json for related active tasks:
```bash
jq '.active_projects[] | select(.project_name | contains("{keyword}"))' "${TARGET_ROOT}/specs/state.json"
```

### Step 3: Propose Task Breakdown

Based on analysis, propose:
- Single task if scope is narrow
- Multiple tasks if scope is broad

Each proposed description follows Interview Stage 3's Description Form.

### Step 4: Clarify if Needed

Use AskUserQuestion **with `options` array** when:
- Prompt is ambiguous (multiple interpretations) - present interpretations as selectable options
- Scope is unclear - present scope choices as selectable options
- Dependencies are uncertain - present dependency patterns as selectable options

**NEVER** present choices as plain text (A/B/C or numbered lists). Always use AskUserQuestion with `options` for interactive selection.

Example for ambiguous prompt:
```json
{
  "question": "How should I interpret this request?",
  "header": "Clarify Intent",
  "options": [
    {"label": "Interpretation A", "description": "..."},
    {"label": "Interpretation B", "description": "..."}
  ]
}
```

### Step 4.5: BacklogReconciliation (Component 4b)

Run Interview Stage 4.6 over the breakdown Steps 3 and 4 settled, capturing
`backlog_audit_result` and `backlog_filtered` the same way. Step 2's keyword probe only shapes
the breakdown early; this audit is what reaches the confirmation.

### Step 4.6: CreationTimeRouteEstimate

Derive `entry_route_cells[]` for the settled breakdown by the rule Interview Stage 4.8 gives.
This is a derivation, not a new interactive question.

### Step 4.7: MilestoneAssignment

Derive `milestone_cells[]` for the settled breakdown as Interview Stage 4.9 does.

### Step 5: Confirm

Present the table of Interview Stage 5 and its three-option confirmation (AskUserQuestion with
`options`), with the same per-row dispositions and the same handlers. The Backlog Check column
comes from Step 4.5, the Entry Route column from Step 4.6 and the Milestone column from Step
4.7. Task creation itself ("same as Interview Stage 6") is the dispatched agent's work, carried
out against the confirmed create rows.

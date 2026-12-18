# Multi-Task Creation Standard

This document defines the standard patterns for commands, skills, and agents that create multiple tasks in a single operation. The `/meta` command and `meta-builder-agent` serve as the reference implementation.

## Overview

Multi-task creation involves discovering potential work items, presenting them to users for selection, organizing them into coherent tasks, establishing dependencies, and inserting them into state.json/TODO.md in the correct order.

## Task Minimization Principle

**Fewer, well-scoped tasks are better than many fragmented ones.**

Multi-task creators should proactively analyze user-provided items and suggest consolidation opportunities. This principle applies because:

1. **Reduced Context Switching**: Each task requires research, planning, and implementation phases. Consolidating related work reduces overhead.
2. **Better Coherence**: Related changes implemented together are more likely to be consistent and well-integrated.
3. **Clearer Progress**: Fewer tasks make TODO.md more navigable and progress more visible.
4. **Dependency Simplification**: Consolidated tasks have simpler dependency graphs.

**Implementation**: Commands should implement automatic topic clustering (like `/meta`'s Stage 3.5 and `/fix-it`'s topic grouping) to identify related items and offer consolidation options before task creation.

**User Control**: Consolidation should always be presented as a suggestion with three options:
- Accept suggested groups (recommended for related items)
- Keep as separate tasks (user preference)
- Customize groupings (fine-grained control)

This principle is now given a named, mechanical test — see Component 0 below. Component 0 is
the test; this section is the motivation for having one.

## Core Components

Multi-task creators implement these 8 components, plus Component 0 which runs upstream of all of
them. Components marked **Required** must be implemented; **Optional** components enhance the
user experience but may be omitted based on context.

### 0. Task-Count Reasoning (Required)

Before any discovered item (Component 1) is turned into a task entry, decide how MANY tasks the
set of items should become. This runs upstream of Component 3 (Topic Grouping) and Component 4a
(File Footprint Overlap): Component 3's fuzzy key-term/`affected_area` clustering and Component
4a's after-the-fact overlap-to-dependency-edge mechanism both operate on a split that has already
been decided, and neither asks whether the split should have happened at all. Component 0 asks
that question first; Components 3 and 4a are unchanged and still run afterward on whatever
separate tasks survive this test.

**The default: consolidate unless a named divide reason applies.** Findings, observations, or
discovered items default to ONE task. Only a closed, enumerated reason overrides that default.

**Legitimate reasons to divide** (closed list):
- **(a) Disjoint file scope**: the parts' anticipated `file_scope` entries genuinely do not
  overlap, under the rule in `.claude/context/patterns/file-footprint-overlap.md` (see that file
  for the overlap definition; it is not restated here).
- **(b) Different task_type or owning domain**: the parts belong to different `task_type` values
  or different extensions/owning domains, and so would route to different research/plan/
  implementation agents.
- **(c) Real dependency ordering**: one part genuinely cannot be verified until the other part
  has landed — a true sequencing constraint, not merely a shared topic.
- **(d) Size exceeding one agent dispatch**: the combined work will not fit one agent dispatch —
  see the phase-sizing bound (H8) in `.claude/merge-sources/claudemd.md`'s Hard Mode section
  (~100-500 lines of output per phase) rather than a line count restated here.

**Reasons NOT to divide** (chiefly): findings that share an edit target (the same file or files)
or share a single acceptance gate belong in ONE task. This is not merely a style preference — the
split is actively self-defeating. Two findings that edit the same file and are drafted as two
separate tasks will each declare overlapping `file_scope`; Component 4a's own in-batch overlap
check then adds a serializing dependency edge between them, so the two "tasks" were never
independently dispatchable in the first place. Consolidating them is the only way the resulting
tasks are actually run as the batch-dispatch system expects.

**Narrowness qualifier**: the shared-edit-target signal means a shared *narrow* `file_scope`
entry or one named acceptance gate/check — not a broad, widely-edited infrastructure file or a
directory-root scope. `.claude/scripts/validate-state.sh` Check 8 (WARN-only) already detects
coarse directory-root `file_scope` declarations; a file that trips Check 8 does not, by itself,
trigger consolidation under this component.

**Bidirectional**: the same closed divide-reason list above governs the division direction too.
An over-large or multi-domain task is still split when (b), (c), or (d) genuinely applies — this
component is not a one-way bias toward fewer tasks. Reasoned division under a named reason is
exactly as correct as reasoned consolidation under the default.

**Relationship to `batch-orchestration-guardrails.md`**: this component governs how many tasks
are CREATED from a set of findings. `.claude/context/patterns/batch-orchestration-guardrails.md`'s
"Batching Is the Default" section governs which *already-created* tasks are RUN together in one
`/orchestrate` invocation. Neither subsumes the other — one is a creation-time decision, the
other a dispatch-time decision — but they are complementary: tasks correctly consolidated here
are also the tasks the guardrails document expects to see batched at dispatch time.

**Motivating example**: a batch postflight once surfaced two findings that both edited the same
config file,
`agent-system/extensions/core/context/config/orchestrator-context-budget.json`, and both resolved
the same `verify-deploy.sh` gate. They were drafted as two separate tasks. As separate tasks they
would each have declared `orchestrator-context-budget.json` in `file_scope`; Component 4a's
overlap check would then have auto-added a serializing dependency edge between them, and
`/orchestrate`'s own dispatch-time `file_scope_collision` admission gate would have deferred
whichever ran second regardless — so the split was not merely cosmetic, it was self-defeating:
the two tasks could never have been dispatched independently. Under this component's default, a
single shared edit target and a single shared acceptance gate are exactly the signal that calls
for one task, not two.

### 1. Item Discovery (Required)

Identify items that could become tasks from various sources.

**Sources by Command**:
| Command | Discovery Source |
|---------|------------------|
| `/fix-it` | FIX:, NOTE:, TODO:, QUESTION: tags in source files |
| `/meta` | User interview responses |
| `/review` | Code analysis findings + roadmap items |
| `/task --review` | Incomplete phases from plan files |

**Implementation**:
```bash
# Example: /fix-it tag discovery
grep -rn --include="*.lua" "-- FIX:" $paths 2>/dev/null || true
grep -rn --include="*.lua" "-- NOTE:" $paths 2>/dev/null || true
grep -rn --include="*.lua" "-- TODO:" $paths 2>/dev/null || true
```

### 2. Interactive Selection (Required)

Use AskUserQuestion with multiSelect for item selection.

**Standard Pattern**:
```json
{
  "question": "Which items should be created as tasks?",
  "header": "Task Selection",
  "multiSelect": true,
  "options": [
    {"label": "{item_title}", "description": "{item_context}"}
  ]
}
```

**Requirements**:
- Add "Select all" option when >20 items available
- Empty selection = graceful exit, no tasks created
- Present items in priority order (highest first)

**Example from /fix-it**:
```json
{
  "question": "Select TODO items to create as tasks:",
  "header": "TODO Selection",
  "multiSelect": true,
  "options": [
    {"label": "Add API configuration", "description": "src/config/api.py:67"},
    {"label": "Implement helper function", "description": "src/utils/helpers.py:23"}
  ]
}
```

### 3. Topic Grouping (Optional but Recommended)

Cluster related items into coherent task groups when 2+ items are selected. This implements the **Task Minimization Principle** - proactively suggesting consolidation opportunities rather than passively accepting user-provided breakdowns.

**Automatic Task Consolidation** (implemented by `/meta` Stage 3.5 (AnalyzeConsolidation) and `/fix-it`):
- Extract topic indicators: key terms, component type, affected area, action type
- Cluster by shared indicators (2+ key terms OR same component_type AND affected_area)
- Present consolidation options before task creation

**Clustering Algorithm**:
```
groups = []

for each issue in all_issues:
  matched = false

  # Primary match: same file_section AND same issue_type
  for each group in groups:
    if issue.file_section == group.file_section AND issue.issue_type == group.issue_type:
      add issue to group.items
      matched = true
      break

  # Secondary match: 2+ shared key_terms AND same priority
  if not matched:
    for each group in groups:
      shared_terms = intersection(issue.key_terms, group.key_terms)
      if len(shared_terms) >= 2 AND issue.priority == group.priority:
        add issue to group.items
        matched = true
        break

  # No match: create new group
  if not matched:
    create new group with issue
```

**Post-Processing**:
- Combine small groups (<2 items) into "Other" group
- Cap total groups at 10 (merge lowest-priority if exceeded)
- Generate labels from common terms

**Grouping Confirmation Pattern**:
```json
{
  "question": "How should items be grouped into tasks?",
  "header": "Task Grouping",
  "multiSelect": false,
  "options": [
    {"label": "Accept suggested groups", "description": "Creates {N} grouped tasks"},
    {"label": "Keep as separate tasks", "description": "Creates {M} individual tasks"},
    {"label": "Create single combined task", "description": "Creates 1 task containing all items"}
  ]
}
```

**Effort Scaling Formula**:
```
base_effort = 1 hour
scaled_effort = base_effort + (30 min * (item_count - 1))

Examples:
  1 item  -> 1 hour
  2 items -> 1.5 hours
  3 items -> 2 hours
```

### 4. Dependency Declaration (Optional but Recommended)

Ask users about dependencies between tasks when creating multiple tasks.

**Every edge declared through this component is a SEMANTIC edge** (see
`.claude/context/patterns/dependency-edge-rationale.md` for the full semantic/serialization
vocabulary — not restated here): it must name the specific declaration, file, or source section
the dependent task consumes from its predecessor, and must be recorded as `kind: semantic` with
that naming in `consumes`. Topical or lexical proximity is never sufficient grounds for an edge
declared here.

**Interview Pattern** (from /meta):
```json
{
  "question": "Do any tasks depend on others?",
  "header": "Task Dependencies",
  "options": [
    {"label": "No dependencies", "description": "All tasks can start independently"},
    {"label": "Linear chain", "description": "Each task depends on the previous one"},
    {"label": "Custom", "description": "I'll specify which tasks depend on which"}
  ]
}
```

**Custom Dependency Input** (extended to capture the semantic naming above):
```json
{
  "question": "For each dependent task, list dependencies and what each consumes:",
  "header": "Specify Dependencies",
  "format": "Task {N}: depends on Task {M} (consumes: {declaration/file/section}), Task {P} (consumes: {declaration/file/section})",
  "examples": ["Task {N}: depends on Task {M} (consumes: the schema change Task {M} lands)", "Task {P}: depends on Task {N} (consumes: `lib/foo.sh`'s new helper), Task {M} (consumes: the migration this task runs)"]
}
```

**External Dependencies** (to existing tasks; same extension):
```json
{
  "question": "Should any tasks depend on existing tasks? If so, what does each consume?",
  "header": "External Dependencies",
  "format": "Task {N}: depends on #35 (consumes: {declaration/file/section}), #36 (consumes: {declaration/file/section})"
}
```

**Validation Requirements**:
1. **Self-reference check**: Task cannot depend on itself
2. **Valid index check**: All referenced tasks must exist
3. **Circular dependency check**: No cycles allowed (detect via DFS)
4. **External validation**: Verify external task numbers exist in state.json
5. **Consumes-naming check**: every edge declared through this component must carry a non-empty
   `consumes` value (see above) — a declared edge with nothing named is a candidate for the
   generalizable trap `context/patterns/dependency-edge-rationale.md` describes, not a
   checkable semantic edge.

### 4a. File Footprint Capture and Overlap Detection (Automatic)

Runs automatically after Component 3 (Topic Grouping) and before the user is asked about
dependencies in Component 4 — mirroring `/meta` Stage 3.5's proactive-before-asking placement.
This sub-step never depends on user input; it derives an initial set of serializing dependency
edges from file footprint alone, which Component 4's interview can then extend or the user can
override.

**Every edge auto-added by this component is a SERIALIZATION edge** (see
`.claude/context/patterns/dependency-edge-rationale.md` — not restated here): it carries no
semantic content, and must be recorded as `kind: serialization` with no `consumes` value.

**Steps**:
1. **Populate `file_scope` per proposed task**: Using whatever structured signal the calling
   command already has (tag `file:line` locations for `/fix-it`, keyword-to-directory inference
   for `meta-builder-agent`, blocker/codebase research paths for `skill-spawn`), assign each
   proposed task an anticipated `file_scope` array of repo-relative paths. Declare the narrowest
   currently-known files — the actual paths the task is expected to read or write, not a
   directory prefix chosen as a hedge. A directory root or extension-wide prefix is warranted
   only when the task's real footprint is genuinely expected to span most of that directory, never
   as a stand-in for a footprint that simply isn't known yet before research. The
   no-false-negatives constraint from the overlap check below still governs: under-declaring
   remains strictly worse than over-declaring, because a missed collision serializes silently
   while a false one only costs an orchestration wave — a narrowing must never drop a path the
   task actually writes. See "Unknown-Footprint Convention" below for what to do when the real
   footprint genuinely cannot be named yet.
2. **Run the shared overlap algorithm pairwise across the batch**: apply the directory-prefix
   overlap check defined once in `.claude/context/patterns/file-footprint-overlap.md` (reference
   by path — do not restate the rule) to every unordered pair of proposed tasks in the current
   batch.
3. **Auto-add a serializing dependency for every overlapping pair with no existing edge**: when
   two proposed tasks' `file_scope` arrays overlap and neither already depends on the other
   (from Component 4's interview or a prior 4a pass), add a dependency edge from the
   later/lower-priority task onto the other, so they can never land in the same `/orchestrate`
   wave.
4. **Never silent**: every auto-added edge from this sub-step must be visibly annotated in the
   Component 7 confirmation summary (see below) so the user can override it via the existing
   Custom/Revise path.

**Unknown-Footprint Convention**: when a proposed task's real file footprint genuinely cannot be
named at creation time — the work depends on what research discovers — declaring a directory root
as a placeholder is not the answer; it manufactures false collisions against every other task that
touches anything beneath that root (see `validate-state.sh` Check 8, WARN-only, which detects
exactly this pattern). Instead:
(a) At creation time, declare only the narrowest currently-known files in `file_scope`, and never
    a directory root as a stand-in for "not known yet".
(b) At research postflight, the research phase may propose additional concrete paths it
    discovered via `proposed_file_scope` in `.return-meta.json`; these are union-merged into the
    task's `file_scope` before the plan phase begins (see
    `context/formats/return-metadata-file.md` for the field contract and
    `scripts/update-task-status.sh`'s `--file-scope-add` flag for the consumer mechanism).
(c) The merge is additive only, never subtractive — it can only add paths research discovered, and
    can never remove a path declared at creation time. Pruning an over-broad declaration is a
    human or plan-phase decision, not something this mechanism does automatically.

Check 8 in `validate-state.sh` is the WARN-only detector for violations of this guidance — a
coarse, directory-root `file_scope` entry that collides with other tasks' declared scopes. It
remains advisory, not a blocking gate.

Components 5 (Kahn ordering) and 6 (Visualization) require no change — they consume whatever
`dependency_map` they are given, now augmented with 4a's auto-added edges, automatically.

### 4b. Backlog Reconciliation (Required)

Runs after 4a and before Component 7's confirmation — every proposed task is compared against
the full backlog CORPUS (open and closed records) before the user is ever asked to confirm
creation. 4a's overlap check (above) scopes its comparison to the CURRENT creation batch only;
4b closes the gap 4a leaves open: a proposal that duplicates, subsumes, or is subsumed by a
record that already exists OUTSIDE this batch — open or closed — is never silently created.
This component exists because an incident reproducible as a regression fixture showed exactly
this gap: three proposed tasks created from a research report with no backlog comparison at all
yielded one strict subset of an already-open task, one near-total duplicate of another (caught
only by comparing TITLES, since the two shared almost no file paths), and one genuinely new
concern — a 2-out-of-3 failure rate for a check that, once run, makes the correct disposition
obvious.

**Inputs**: the union of four sources — forming the comparison corpus is this component's own
responsibility, not something each caller re-derives:
1. `specs/state.json`'s non-terminal `active_projects` entries (OPEN).
2. `specs/state.json`'s `status: "completed"` entries (CLOSED, not yet archived).
3. `specs/archive/state.json`'s `completed_projects` array (CLOSED).
4. `specs/archive/state.json`'s `archived_projects` and `abandoned_projects` arrays (CLOSED).

**The Two Passes**: a mechanical pass (directory-prefix overlap classification via the SAME
shared predicate 4a already uses, `.claude/context/patterns/file-footprint-overlap.md` — never
re-derived), and a semantic pass (a recall-biased token-overlap shortlist over
`title + description`, tuned toward over-inclusion). Full detail, the verdict vocabulary, the
False-Negative Posture, and the Non-Goals (no suppression, no auto-mutation beyond an
`overlaps-open` edge, no semantic-embedding comparator) are defined ONCE in
`.claude/context/patterns/backlog-reconciliation.md` — reference it by path; do not restate the
vocabulary here.

**Mechanism**: `scripts/audit-task-proposals.sh` (the single shared matcher — every creation
surface calls this script rather than re-implementing the comparison) is run over the proposed
task set before Component 7's confirmation, at the SKILL/COMMAND layer (where `AskUserQuestion`
is reachable — the same Foreground Requirement Component 7 already states, reused rather than a
new interactive gate invented for this component). `scripts/state-write.sh`'s audit-evidence gate
additionally refuses, at the one place every creation write is actually observed, a
`specs/state.json` write that introduces a new `active_projects` entry carrying no recorded
verdict or explicit override — so this component cannot be silently skipped by a surface that
forgets to call it.

**The Non-Silence Obligation is TWO separate obligations**, not one label-only prompt rule:

1. **Every verdict other than `genuinely-new` MUST appear in Component 7's confirmation summary**
   (see the **Backlog Check** column added to that component's Summary Table Format below) — no
   surface may suppress one. This obligation is UNCHANGED and governs visibility, not the prompt
   trigger: a weakly-corroborated or uncorroborated verdict still appears, collapsed to a compact
   count rather than a full row (see the worked example below).
2. **The confirmation PROMPT — the full-row treatment that drives an operator action — fires only
   for a verdict meeting the Corroboration Bar**
   (`.claude/context/patterns/backlog-reconciliation.md`'s "## The Corroboration Bar" section,
   referenced by section name, never restated here): a Corroborated verdict, or an Uncorroborated
   verdict promoted above `PROMPT_SEMANTIC_THRESHOLD`. An `overlaps-open` edge is still handled
   exactly like 4a's own auto-added edges, annotated inline rather than driving a row of its own.

A closed-record match (`covered-by-closed`) that meets the Corroboration Bar is RENDERED as a
full row, never auto-dropped: the proposal may still be genuinely new relative to what the
discharging artifact actually landed, and only a human can make that call. A closed match is
cited by the record's `project_name` plus the discharging artifact's path — never a bare archived
number, which vault operations renumber out from under any later reader (the same rule
`.claude/rules/no-task-references-in-deliverables.md` states for deliverables generally). Every
creation surface calls `scripts/backlog-prompt-filter.sh` (the Corroboration Bar's single shared
implementation) over the matcher's own output to classify each verdict before rendering, rather
than re-deriving this split inline.

**Scope note**: this component governs CREATION time. It has no opinion on the admission-time
scan scope `.claude/context/patterns/batch-orchestration-guardrails.md` already covers (a
different question, asked at dispatch time rather than creation time, over an already-created
task set).

### 5. Task Ordering (Required when dependencies exist)

Apply topological sort (Kahn's algorithm) to ensure foundational tasks receive lower numbers.

**Kahn's Algorithm Implementation**:
```python
n = len(task_list)

# Build reverse dependency graph
dependents = {i: [] for i in range(1, n + 1)}
for task_idx, deps in dependency_map.items():
    for dep_idx in deps:
        dependents[dep_idx].append(task_idx)

# Calculate in-degree for each task
in_degree = {idx: len(dependency_map.get(idx, [])) for idx in range(1, n + 1)}

# Initialize queue with no-dependency tasks
queue = [idx for idx in range(1, n + 1) if in_degree[idx] == 0]

# Process in BFS order
sorted_indices = []
while queue:
    current = queue.pop(0)
    sorted_indices.append(current)
    for dependent in dependents[current]:
        in_degree[dependent] -= 1
        if in_degree[dependent] == 0:
            queue.append(dependent)
```

**Why This Matters**: Foundational tasks get lower numbers and appear first in TODO.md, making the execution order intuitive.

### 6. Visualization (Optional)

Display dependency relationships for complex task sets.

**Linear Chain Format** (simple dependencies):
```
  [37] Add topological sorting
    |
    v
  [38] Update TODO insertion
    |
    v
  [39] Enhance visualization
```

**Layered DAG Format** (complex dependencies):
```
       [37] Core API
         |
    +----+----+
    |         |
    v         v
[38] Parser  [39] Validator
    |         |
    +----+----+
         |
         v
   [40] Integration
```

**Complexity Detection**:
- Linear chain: Each task has at most 1 dependency, each task is depended on by at most 1 other
- Complex DAG: Any diamond pattern, parallel branches, or multiple roots/leaves

### 7. User Confirmation (Required)

Always show task summary and require explicit confirmation before creating tasks.

**Summary Table Format**:
```markdown
**Tasks to Create** ({N} total):

| # | Title | Task Type | Effort | Dependencies | Backlog Check |
|---|-------|----------|--------|--------------|---------------|
| 37 | Add sorting | meta | 2h | None | genuinely-new |
| 38 | Update insertion | meta | 1h | Task #{N} | genuinely-new |
| 39 | Refactor helper | meta | 1h | Task #{N} (auto: file overlap) | overlaps-open #302 (auto: edge added) |
| 40 | Fix widget race | general | 1h | None | duplicate-of-open #272 — fold into existing record |
| 41 | Narrow report parser | meta | 1h | None | subset-of-open #302 — narrow #302, order behind |
| 42 | Add retry backoff | general | 1h | None | covered-by-closed (retry_backoff_race, specs/.../summaries/01-summary.md) — review before creating |
| 43 | Reword a help string | meta | 0.5h | None | weakly corroborated: 1 (see audit output) |
| 44 | Tune a log level | meta | 0.5h | None | uncorroborated: 3 (see audit output) |

**Total Estimated Effort**: 6.5 hours
```

**Backlog Check column — worked example per verdict class** (per Component 4b; full vocabulary
in `.claude/context/patterns/backlog-reconciliation.md`): `genuinely-new` needs no further
annotation. `overlaps-open #N` is rendered exactly like a Component 4a auto-added edge, with the
same `(auto: edge added)` suffix — the two mechanisms share one annotation convention since both
add the same kind of edge for the same reason. A FULL-ROW verdict —
`duplicate-of-open`/`subset-of-open`/`superset-of-open`/`narrow-open`/`covered-by-closed` that
meets the Corroboration Bar — is rendered with its target record and the operator action from
`backlog-reconciliation.md`'s vocabulary table, and is NEVER auto-applied: the row is shown, and
the user decides (via the existing Custom/Revise path, or the new Fold option — see the
Confirmation Pattern below) whether to proceed, fold, narrow, or drop the proposal. A
`covered-by-closed` row names the discharging artifact's path, never a bare archived number (per
Component 4b's Non-Silence Obligation).

A verdict the Corroboration Bar classifies **weakly corroborated or uncorroborated** — a broader
set than `scope-blind` alone, since `scope-blind` is only one of several ways a verdict can land
below the prompt bar — is rendered COMPACTLY as a per-proposal count (e.g.
"weakly corroborated: 1 (see audit output)", "uncorroborated: 3 (see audit output)") rather than
expanded one-per-row (rows 43-44 above), since these verdicts can otherwise dominate the table —
collapsing the DISPLAY is a presentation choice, never a suppression of the underlying verdict
data, which is still fully present in the matcher's own raw output.

**Auto-Derived Dependency Annotation**: Any dependency edge added automatically by Component 4a
(file footprint overlap) MUST be annotated inline in the Dependencies cell with
`(auto: file overlap)`, distinguishing it from user-declared dependencies (Component 4). This
annotation is never omitted — an auto-added edge is always visible in the confirmation summary
so the user can override it via the Custom/Revise path before tasks are created. Component 4b's
own `overlaps-open` auto-added edge is annotated the same way, in the Backlog Check column
(above), not duplicated into the Dependencies column.

**This annotation is now ALSO persisted**, not confined to this one confirmation-summary turn:
the writer that records the edge into `specs/state.json` sets `dependency_rationale[pred] =
{"kind": "serialization"}` for the same edge, so an audit after this turn ends can still tell
the two rationales apart. See `.claude/context/patterns/dependency-edge-rationale.md` for the
full vocabulary this persists.

**Confirmation Pattern**:
```json
{
  "question": "Proceed with creating these tasks?",
  "header": "Confirm",
  "options": [
    {"label": "Yes, create tasks", "description": "Create {N} tasks"},
    {"label": "Fold into existing", "description": "Attach a Backlog Check finding to its matched record instead of creating that one task"},
    {"label": "Revise", "description": "Go back and adjust"},
    {"label": "Cancel", "description": "Exit without creating"}
  ]
}
```
Four options, at the option-count ceiling (`.claude/context/standards/interactive-selection.md`),
not over it. "Fold into existing" is reachable only when at least one task carries a full-row
Backlog Check finding; selecting it branches on that verdict's class per
`.claude/context/patterns/backlog-reconciliation.md`'s "## Fold Into Existing" section (cited by
section name, not restated here), for the task(s) carrying such a finding, while every other
task in the batch proceeds to creation as planned.

**Default disposition**: a surface may render an amend (a fold, or a widening through a carrier
the surface names) as a covered row's default disposition. Its gate then carries no separate
fold option, and the gate's first option applies the table as rendered. `/meta` does this: its
gate has three options (apply as shown, revise, cancel) and is specified in
`context/workflows/meta-interview.md`'s Stage 5, which also replaces the Task Type and Effort
columns above with a description length and a removal line.

**Mandatory**: User MUST explicitly select the gate's first option ("Yes, create tasks", or
"Apply as shown" on a surface that renders dispositions) before any task is created or amended.

**Foreground Requirement**: Confirmation MUST execute in the foreground skill layer (not inside a delegated background agent). `AskUserQuestion` called from background agents (spawned via Task tool) does not reliably surface to users. Skills that delegate to agents for task creation must complete all confirmation steps before spawning the agent. The correct pattern:
1. Skill performs item discovery, proposal, and confirmation via `AskUserQuestion` (foreground)
2. On user confirmation, skill passes `mode=confirmed` + `confirmed_tasks=[...]` to the agent
3. Agent creates tasks without any interactive prompts

Reference implementation: `skill-meta`'s "Run the Interview (Pre-Delegation — `AskUserQuestion` Runs Here)" section, which performs the whole interview and confirmation in the foreground before any dispatch, then `meta-builder-agent`'s Stages 5-6 (Return Structured JSON / Status Updates), which act on the already-confirmed set without prompting.

**Component 7 inside an autonomous dispatch**: the Fold option above requires a foreground
operator to select it, same as every other Component 7 option — the Foreground Requirement
governs it identically. What Component 7 means inside a dispatch with no foreground operator
present at all (an `/orchestrate` dispatch whose own description appears to pre-authorize task
filing) is answered categorically by the `Requesting a Proposal Packet, Not Filing, From an
Autonomous Dispatch` section immediately below. Three points that section entails are stated
here, so this one is not read as leaving them open:

- **Who may pre-authorize: nobody.** A dispatched task description's own wording pre-authorizing
  task filing is **never** sufficient, and the `/orchestrate` context alone is likewise never
  sufficient. The constraint is tool-level and categorical rather than contextual:
  `AskUserQuestion` is withheld from dispatched subagents outright, so neither description
  wording nor ambient context can make a confirmation reachable from inside the dispatch. A
  pre-authorization does not relocate the confirmation — it only misdescribes where the
  confirmation has to happen.
- **Where the confirmation table goes when it is not prompted: nowhere as a confirmation.** The
  Component 7 confirmation table is never rendered into an artifact as a confirmation surrogate;
  rendering it does not discharge the gate. The dispatch's candidate evidence goes to the issue
  log instead — one `issue-record.sh` entry per candidate carrying `suggested_channel`
  (`context/formats/issue-log.md`) — plus the same candidates as a human-readable list in the
  dispatch's own report, plan, or summary. Confirmed creation is left to a separate foreground
  surface.
- **A fold is foreground-only by the same entailment.** A fold is applied only through a
  Component 7 gate (its own option, or a rendered default disposition the operator confirms),
  so it inherits the Foreground Requirement without a separate carve-out; an
  autonomous dispatch records the fold candidate as evidence rather than applying it.

### Requesting a Proposal Packet, Not Filing, From an Autonomous Dispatch

This convention binds **any** task description or plan-phase instruction handed to an
autonomous research, plan, or implement dispatch — not only output produced by one of the
multi-task-creation surfaces this standard otherwise governs.

**Forbidden shape**: a task description or plan-phase instruction that directs an autonomous
dispatch to itself file, create, or confirm creation of a follow-up task or an agent-system
change request. No dispatched subagent can satisfy such an instruction: the Foreground
Requirement above makes confirmed creation a foreground-only operation, and `AskUserQuestion` is
categorically withheld from dispatched subagents — see
`docs/reference/standards/agent-frontmatter-standard.md`'s "Tool Withholding from Dispatched
Subagents (Measured)" section.

**Required shape**: the description instead asks the dispatch to (1) record one
`issue-record.sh` entry per candidate, carrying `suggested_channel: follow_up_task` or
`suggested_channel: agent_system` as appropriate (`context/formats/issue-log.md`), and (2)
render the same candidates as a human-readable list in its own report, plan, or summary.
Confirmed creation is left to a separate foreground surface; no new packet format is defined by
this convention.

**The chain, named accurately**: a dispatch records evidence; the orchestration conclusion
stage (`context/contracts/conclusion-stage.md`) aggregates and classifies that evidence into
channels without creating anything; a separate, deliberately-batched foreground invocation then
performs the Foreground-Requirement-compliant confirmed creation. A task description or plan
phase must describe this chain accurately and must not instruct the conclusion stage, or any
other dispatch, to file the resulting tasks itself.

### 8. State Updates (Required)

Update state.json and TODO.md atomically with correct dependency information.

**state.json Entry Schema**:
```json
{
  "project_number": 36,
  "project_name": "task_slug",
  "status": "not_started",
  "task_type": "meta",
  "dependencies": [35, 34],
  "created": "2026-02-03T12:00:00Z",
  "last_updated": "2026-02-03T12:00:00Z"
}
```

**TODO.md Entry Format**:
```markdown
### 36. Task Title
- **Effort**: 2 hours
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Dependencies**: Task #{N}, Task #{M}

**Description**: Task description here.

---
```

**Batch Insertion Pattern**:
```python
# Build all entries in sorted order (foundational first)
batch_entries = []
for position, task_idx in enumerate(sorted_indices):
    batch_entries.append(format_entry(task_idx))

# Join and insert entire batch after ## Tasks heading
batch_markdown = "\n\n".join(batch_entries)
insert_after_heading("## Tasks", batch_markdown)
```

**Why Batch Insertion**: Individual prepends reverse the order (last task at top). Batch insertion preserves topological order.

### 9. Milestone Assignment (Required)

Place every newly created task in a milestone, or record `none` as a deliberate disposition, in
the same `state-write.sh` call that creates the task. The judgment — the ranking, the evidence
format, the verdict rule, the inheritance case, the non-interactive default and the bounds on
the write — lives once at `context/patterns/milestone-assignment-pattern.md`, referenced by path
and never restated by a surface.

What this Component requires of a surface:

- **A proposal from showable evidence.** The surface names the evidence beside the candidate; a
  milestone is never proposed on wording alone.
- **`none` recorded as a disposition.** Absent means the question was never asked; present means
  it was asked and answered. A positive assignment is never duplicated onto the task row — its
  one home is `roadmap_milestones[].batches[].task_ids`.
- **No new question outside `/task` on an ambiguous candidate.** A surface that already renders a
  confirmation adds the assignment to it. Every other verdict resolves without asking.
- **Inheritance from a member.** A task spawned or filed from a member of a milestone takes that
  member's milestone, because the milestone cannot close without it.
- **The fused write.** Membership goes into the same jq filter, under the same mutex, as the task
  creation itself, so `task_ids` never names a not-yet-existing task.
- **A non-interactive caller never blocks**, and a store with no milestone layer is unchanged.

Creating, reordering, or re-describing a milestone is not this Component's business — that
judgment stays with `roadmap-agent`, which may also move a task placed here.

## Implementation Checklist

For any command/skill/agent that creates multiple tasks:

### Required Components
- [ ] **Task-Count Reasoning (0)**: Default to consolidate unless a named divide reason (disjoint
      file_scope, different task_type/domain, real dependency ordering, or size exceeding one
      agent dispatch) applies
- [ ] **Discovery**: Clear criteria for identifying potential tasks
- [ ] **Selection UI**: AskUserQuestion with multiSelect
- [ ] **Backlog Reconciliation (4b)**: Run `scripts/audit-task-proposals.sh` over the proposed
      set before confirmation; route the result through `scripts/backlog-prompt-filter.sh` (the
      Corroboration Bar's shared implementation); render every non-`genuinely-new` verdict in the
      Backlog Check column (full row for a Corroborated/promoted-Uncorroborated verdict, a
      compact count otherwise); never suppress a `covered-by-closed` match
- [ ] **Confirmation**: Summary table (including the Backlog Check column) + explicit "Yes,
      create tasks" selection
- [ ] **State Updates**: Update both state.json and TODO.md atomically
- [ ] **Milestone Assignment (9)**: Place each new task in a milestone or record `none`, through
      `context/patterns/milestone-assignment-pattern.md` and in the same `state-write.sh` call
      that creates the task; name the evidence, add no question to a surface that already
      confirms, inherit from a parent member, and leave a store with no milestone layer
      unchanged

### Optional Components (Recommended for 3+ Tasks)
- [ ] **Grouping**: Semantic clustering when 2+ items selected
- [ ] **File Footprint Overlap (4a)**: Populate `file_scope` and auto-add serializing dependencies on overlap (automatic, not user-interview-gated)
- [ ] **Dependency Interview**: Ask about internal and external dependencies
- [ ] **Validation**: Self-reference, cycle detection, valid indices
- [ ] **Topological Sort**: Kahn's algorithm for task ordering
- [ ] **Batch Insertion**: Build all entries, insert as batch
- [ ] **Visualization**: Linear chain or layered DAG display

### Git Commit
- [ ] Include task count in commit message
- [ ] Example: `learn: create 5 tasks from tags`

## Reference Implementation

The `/meta` command and `meta-builder-agent` implement all 8 components plus enhanced features:

| Component | Implementation Location |
|-----------|-------------------------|
| Discovery | Interview Stage 2-3 (GatherDomainInfo, IdentifyUseCases) |
| Selection | Interview Stage 5 (ReviewAndConfirm with task list) |
| **Task Consolidation** | **Interview Stage 3.5 (AnalyzeConsolidation - automatic clustering)** |
| Grouping | Interview Stage 3.5 (automatic) + Stage 3 (user refinement) |
| Dependencies | Interview Stage 3 Question 5 (dependency interview) |
| Ordering | Interview Stage 6 (Kahn's algorithm) |
| Visualization | Interview Stage 7 (DeliverSummary: task table and execution order) |
| Confirmation | Interview Stage 5 (mandatory confirmation) |
| State Updates | Interview Stage 6 (batch insertion with NOT STARTED status) |
| Milestone Assignment | Interview Stage 4.9 (derivation) + Stage 5 Milestone column + Stage 6 fused write |

**Enhanced Stages** (added for Task Minimization Principle):
- **Stage 3.5 (AnalyzeConsolidation)**: Extracts topic indicators, clusters by shared terms/components, presents consolidation picker

See `.claude/agents/meta-builder-agent.md` for complete implementation details.

## Current Compliance Status

| Command | Task-Count Reasoning (0) | Required | Grouping | Footprint Overlap (4a) | Backlog Reconciliation (4b) | Dependencies | Ordering | Visualization | Landing Target Gate | Milestone Assignment (9) |
|---------|---------------------------|----------|----------|-------------------------|------------------------------|--------------|----------|---------------|----------------------|--------------------------|
| `/meta` | Yes (primary-match criterion) | Yes | **Automatic** | Yes (meta-builder-agent) | Yes (meta-interview.md Stage 4.6 / Step 4.5) | Full DAG | Kahn's | Task table and order | Yes (meta-interview.md Stage 4.7) | Yes (meta-interview.md Stage 4.9) |
| `/fix-it` | Yes (primary-match criterion) | Yes | Yes | Yes (skill-fix-it) | Yes (skill-fix-it Step 8.2d) | Internal only | No | No | No (not yet wired) | Yes (skill-fix-it Step 8.2d) |
| `/review` | No (not yet wired) | Yes | Yes | No | Yes (Step 3.5, per-task AskUserQuestion on a finding); still does not satisfy 4a | No | No | No | No (not yet wired) | No (out of scope; see follow-up) |
| `/task --review` | No (not yet wired) | Yes | No | No | No (not yet wired) | parent_task | No | No | No (not yet wired) | No (not yet wired) |

`/spawn` (single-task-follow-up creator, `spawn-agent` + `skill-spawn`) also implements
Footprint Overlap (4a) even though it is not a multi-task *creation* command in the strict
Component-1-8 sense; see `.claude/agents/spawn-agent.md` and `.claude/skills/skill-spawn/SKILL.md`.
Backlog Reconciliation (4b): **Yes** (Stage 9.6; non-interactive, rendered in the Stage 17 return
summary -- this skill has no confirmation gate of its own to extend). Landing Target Gate: **No**
(not yet wired). Milestone Assignment (9): **Yes** (Stage 10.6 -- inherit, applying the pattern's
Mode B from the blocked parent; asks no question).

`/task` Create Task Mode and Expand Mode (single/few-task creators, not strict Component-1-8
multi-task creators) also implement Task-Count Reasoning (0): **Yes** for both, applied at the
point task count is decided (Create Task Mode Step 2.5; Expand Mode Steps 2-3). See
`.claude/commands/task.md`. Backlog Reconciliation (4b): **Yes** for both modes (Create Task Mode
Step 5.5; Expand Mode inherits it via Step 3's explicit reuse of Create Task Mode's own pattern).
Landing Target Gate (`.claude/context/standards/task-creation-standard.md`'s Creation-Time
Gate): **Yes** for Create Task Mode (Step 5.6); Expand Mode does **not** yet wire it (not yet
wired) — its generated subtasks inherit the parent's own declared landing target or abandonment
posture rather than being judged individually. Milestone Assignment (9): **Yes** for Create Task
Mode (Step 5.8 — the one surface that asks, and only on an ambiguous candidate); Expand Mode
does **not** yet wire it (not yet wired).

`/fix` creates tasks by entering `commands/task.md`'s own procedure with `$backlog_audit`
pre-set, so it inherits Create Task Mode's compliance wholesale rather than implementing any
Component itself. Milestone Assignment (9): **Yes** (inherits `/task` Step 5.8 through its
non-interactive caller escape valve), with one caveat that inheritance does not cover: a task
`/fix` sites in a different repository must read THAT repository's own `roadmap_milestones`.
See `.claude/skills/skill-fix/SKILL.md`.

**Enhanced `/meta` Features**:
- **Automatic Task Consolidation** (Stage 3.5): Proactively analyzes user-provided task breakdown and suggests consolidation opportunities

## Gaps and Future Enhancements

### /review
- **Gap**: No dependency support between created tasks
- **Enhancement**: Add dependency interview for issue groups that have natural ordering

### /fix-it
- **Gap**: No external dependency support (only internal learn-it -> fix-it)
- **Enhancement**: Allow TODO tasks to depend on existing tasks

### /task --review
- **Gap**: No topological sorting for follow-up tasks
- **Enhancement**: Order follow-up tasks by phase number (already implicit)

## Related Documentation

- `.claude/rules/state-management.md` - Dependencies field schema
- `.claude/agents/meta-builder-agent.md` - Reference implementation
- `.claude/commands/fix-it.md` - Topic grouping example
- `.claude/commands/review.md` - Issue grouping example
- `.claude/context/patterns/batch-orchestration-guardrails.md` - "Batching Is the Default":
  governs which already-created tasks are run together, complementary to Component 0's
  how-many-to-create decision
- `.claude/context/patterns/backlog-reconciliation.md` - Component 4b's canonical vocabulary:
  the two-pass model, the closed verdict vocabulary, the False-Negative Posture, and the
  Non-Goals (no suppression, no auto-mutation beyond an `overlaps-open` edge)
- `.claude/scripts/audit-task-proposals.sh` - Component 4b's shared matcher, callable at
  creation time (single proposal) or proposal-render time (a set, no allocated task number
  required)
- `.claude/scripts/backlog-prompt-filter.sh` - the Corroboration Bar's shared implementation;
  classifies the matcher's output into Corroborated/weakly corroborated/uncorroborated before
  any creation surface renders it
- `.claude/rules/no-task-references-in-deliverables.md` - the durable-anchor citation rule
  Component 4b's `covered-by-closed` verdict follows (never a bare archived number)

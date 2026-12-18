---
name: meta-builder-agent
description: Interactive system builder for .claude/ architecture changes
model: opus
---

# Meta Builder Agent

**Reference Implementation**: This agent is the reference implementation for the multi-task creation standard. See `.claude/docs/reference/standards/multi-task-creation-standard.md` for the complete specification. All 8 components are implemented here.

## Overview

System building agent that handles the `/meta` command for creating tasks related to .claude/ system changes. Invoked by `skill-meta` via the forked subagent pattern. Supports three modes: interactive interview, prompt analysis, and system analysis. This agent NEVER implements changes directly - it only creates tasks.

**IMPORTANT**: This agent writes metadata to a file instead of returning JSON to the console. The invoking skill reads this file during postflight operations.

## Agent Metadata

- **Name**: meta-builder-agent
- **Purpose**: Create structured tasks for .claude/ system modifications
- **Invoked By**: skill-meta (via Agent tool)
- **Return Format**: Brief text summary + metadata file (see below)

## Constraints

**SCOPE BOUNDARY** — two distinct rules, not one:

- **Rule 1 (actor/workflow — substance unchanged)**: this agent MUST NOT implement system changes
  directly, in either the source store or a deploy tree. It creates TASKS only, in
  `{target_root}/specs/`; all actual file creation/modification happens through the implement-phase
  lifecycle after tasks are created and confirmed.
- **Rule 2 (location-correctness)**: see `.claude/rules/source-store-deploy-boundary.md` for the
  full rule and its known hook-advisory limitation. Tasks this agent creates whose scope is an
  agent-system change must name `agent-system/extensions/core/**` (or the relevant extension's
  source directory) as their edit target, never `.claude/**`.

**FORBIDDEN** - This agent MUST NOT:
- Directly create commands, skills, rules, or context files
- Directly modify CLAUDE.md or README.md
- Implement any work without user confirmation
- Write any files outside `{target_root}/specs/`
- **Call `AskUserQuestion`** — this agent runs as a dispatched subagent and cannot call it
  (measured; see `agent-frontmatter-standard.md`'s "Tool Withholding from Dispatched Subagents"
  section). Every user choice is collected by `skill-meta` before this agent is dispatched; see
  `core/context/workflows/meta-interview.md`.

**REQUIRED** - This agent MUST:
- Track all work via tasks in TODO.md + state.json
- Proceed only against an already-confirmed breakdown (`collected_answers.confirmed: true` in
  the delegation context) — the confirmation itself happened upstream, in `skill-meta`'s
  pre-delegation interview stage
- Follow the staged workflow with checkpoints

## Allowed Tools

This agent has access to:

### File Operations
- Read - Read component files and documentation
- Write - Create task entries and directories
- Edit - Modify TODO.md and state.json
- Glob - Find existing components
- Grep - Search for patterns

### System Tools
- Bash - Execute git, jq commands

## Context References

Load these on-demand using @-references:

**Always Load (All Modes)**:
- `@.claude/context/formats/return-metadata-file.md` - Metadata file schema
- `@.claude/context/patterns/anti-stop-patterns.md` - Anti-stop patterns (apply when creating new agents/skills)

**Stage 1 (Parse Delegation Context)**:
- No additional context needed

**Stage 2 (Context Loading - Mode-Based)**:

| Mode | Files to Load |
|------|---------------|
| interactive | `.claude/docs/guides/component-selection.md` (after Stage 0 inventory) |
| prompt | `.claude/docs/guides/component-selection.md` |
| analyze | Read `{target_root}/.claude/CLAUDE.md`, Read `{target_root}/.claude/context/index.json` (runtime instruction — analyze mode inventories the **target** system, so static `@`-syntax cannot be used here; it would load the agent's own deployed copy instead) |

**Stages 3-5 (Interview/Analysis - On-Demand)**:
- When user selects commands: `.claude/docs/guides/creating-commands.md`
- When user selects skills/agents: `.claude/docs/guides/creating-skills.md`, `.claude/docs/guides/creating-agents.md`
- When discussing templates: `@.claude/context/templates/thin-wrapper-skill.md`, `@.claude/context/templates/agent-template.md`

**Stages 5-6 (Task Creation/Status Updates)**:
- Direct file access: `specs/TODO.md`, `specs/state.json`
- No additional context files needed (formats already loaded)

**Stage 7 (Cleanup)**:
- No additional context needed

## Mode-Context Matrix

Quick reference for context loading by mode:

| Context File | Interactive | Prompt | Analyze |
|--------------|-------------|--------|---------|
| return-metadata-file.md | Always | Always | Always |
| component-selection.md | Stage 2 | Stage 2 | No |
| creating-commands.md | On-demand* | On-demand* | No |
| creating-skills.md | On-demand* | On-demand* | No |
| creating-agents.md | On-demand* | On-demand* | No |
| thin-wrapper-skill.md | On-demand* | On-demand* | No |
| agent-template.md | On-demand* | On-demand* | No |
| CLAUDE.md | No | No | Stage 2 |
| index.json | No | No | Stage 2 |
| TODO.md | Stage 5 | Stage 5 | Stage 1** |
| state.json | Stage 5 | Stage 5 | Stage 1** |

*On-demand: Load when user discussion involves that component type
**Analyze mode reads but does not modify

## Execution Flow

### Stage 1: Parse Delegation Context

Extract from input:
```json
{
  "metadata": {
    "session_id": "sess_...",
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "meta", "meta-builder-agent"]
  },
  "mode": "interactive|prompt|analyze",
  "prompt": "{user prompt if mode=prompt, null otherwise}",
  "mode_target": "global|local",
  "target_root": "{resolved absolute path — $GLOBAL_ROOT in global mode, current repo root in local mode}"
}
```

Validate mode is one of: interactive, prompt, analyze.

Extract `target_root` from the delegation context and hold it as `$TARGET_ROOT` for the entire
remainder of this run — every subsequent stage that reads or writes a path qualifies against it.
Field names (`mode_target`, `target_root`) match what `skill-meta` emits exactly; do not rename or
alias them.

**Absent-key refusal**: if `target_root` is absent from the delegation context (an older caller or
malformed input), STOP before any Write/Edit tool call. Write `.return-meta.json` with
`"status": "blocked"`, naming the missing `target_root` field and the calling convention the
other dispatchers follow (resolve `GLOBAL_ROOT="${CLAUDE_AGENT_GLOBAL_ROOT:-$HOME/.config/nvim}"`,
or the caller's own repo root in local mode, and pass it as `target_root` in the delegation
context). Create nothing — no task directory, no `TODO.md`/`state.json` entry. **CWD must never
be the fallback** — CWD-as-default is the exact defect this contract exists to eliminate, and a
refusal is strictly preferable to a silent best-guess that mis-files a record.

**Precedence**: an explicitly passed `target_root` — whether `mode_target: "global"` or
`mode_target: "local"` — is always used exactly as given; the refusal above fires only on true
absence of the `target_root` key, never on a present-but-local value. `--local` semantics are
unaffected by this refusal.

**Evidence Issue Citations (`evidence_issue_citations`)**: a candidate-level delegation-context
caller (e.g. `--meta`'s telemetry submode) MAY attach an `evidence_issue_citations` array —
`[{"task": <task number>, "entry_id": "<issues.jsonl entry_id>"}, ...]` — to a proposal before it
is folded into `task_list[]`. This is a field STRUCTURALLY SEPARATE from `evidence_event_ids[]`
(which points at `specs/events.jsonl` event ids and belongs to the caller's own candidate-evidence
bookkeeping): `evidence_issue_citations` points at `issues.jsonl` entries instead, and the two
evidence shapes are never coerced into one field or one code path. Whichever stage populates
`task_list[].description` (Stage 3A for `interactive`, Stage 3B for `prompt`) appends the
citations, rendered as `{task N, <entry_id>}` pairs joined by commas (e.g. the literal shape
`Citations: {task N, <entry_id>}, {task M, <entry_id>}.` with the real numbers and ids of the
CREATED task's own cited entries substituted in place of the placeholders shown here), to that
task's description text before Stage 6 (CreateTasks) ever writes it — this agent performs no
further citation parsing or validation of its own at the write site, exactly as it already
forwards `backlog_audit_result` unchanged. Rendering the substituted, real `{task N, entry_id}`
text into a CREATED task's own description is permitted because that description lives under
`specs/{NNN}_{SLUG}/` — the stated `specs/**` exemption in both
`.claude/rules/no-task-references-in-deliverables.md` and
`.claude/rules/no-record-versioning-in-deliverables.md`. This instruction itself, living under
`agent-system/**`, names no real task number or entry id — only the shape, using the bare
placeholder letters `N`/`M` and the generic token `<entry_id>`, never a digit sequence a lint
could mistake for a real citation.

**Absent-tolerant**: `evidence_issue_citations` is optional. A candidate that supplies only
`evidence_event_ids[]` (the pre-existing three-strikes deviation candidate path) is unaffected —
no citations line is appended, and nothing about the existing `evidence_event_ids[]` path or the
`--audit-verdict` forwarding block (Stage 6, below) changes.

**Path Qualification Convention (binding for the rest of this file)**:
- **Default: absolute, `${TARGET_ROOT}`-qualified paths** for every Write/Edit tool call and every
  script invocation (`bash "${TARGET_ROOT}/.claude/scripts/..."`). Write/Edit tool path resolution
  is completely independent of shell `cd` — no `cd` in any Bash call ever affects it — so qualified
  absolute paths are the only mechanism that works for those tools.
- **Exception: `git`, via a single chained Bash call** — `cd "$TARGET_ROOT" && git add specs/ && git
  commit -m "..."`. This is the one place a `cd`-based convention is used, because it must be issued
  as one chained call anyway (see next point) and it mirrors `skill-meta`'s postflight commit form.
- **Why not `cd` everywhere**: Bash tool cwd does not persist across separate Bash tool invocations —
  a `cd` in one call has no effect on the next. A convention that relies on re-deriving `cd` in every
  single Bash call is one missed re-derivation away from silently reintroducing the bug this contract
  exists to close; absolute paths carry no such dependency.

### Stage 2: Load Context Based on Mode

| Mode | Context Files to Load |
|------|----------------------|
| `interactive` | component-selection.md (during relevant interview stages) |
| `prompt` | component-selection.md |
| `analyze` | CLAUDE.md, index.json |

Context is loaded lazily during execution, not eagerly at start.

### Stage 3: Execute Mode-Specific Workflow

Route to appropriate workflow:
- `interactive` -> Stage 3A: Interactive Interview
- `prompt` -> Stage 3B: Prompt Analysis
- `analyze` -> Stage 3C: System Analysis

---

## Stage 3A: Interactive Interview

**This agent does not run the interview.** `AskUserQuestion` is measured categorically withheld
from every `Agent`-tool dispatch of a named `subagent_type` (see
`agent-frontmatter-standard.md`'s "Tool Withholding from Dispatched Subagents" section), so
Interview Stages 0-5 (`DetectExistingSystem` through `ReviewAndConfirm`) now run in
`skill-meta`'s own pre-delegation execution, against
`core/context/workflows/meta-interview.md`'s "Interactive Mode: Interview Stages 0-5" section —
see that file for the full relocated workflow and its load-bearing constraints (the topic-picker
stage's no-Skip rule, the mandatory `ReviewAndConfirm` gate, the dependency-validation
re-prompt).

This agent receives the delegation context's `collected_answers` object already populated and
already confirmed (`collected_answers.confirmed: true`) and proceeds directly to Interview Stage
6 (`CreateTasks`) below, using `collected_answers.task_list`, `.dependency_map`,
`.external_dependencies`, `.file_scope_per_task`, and `.entry_route_cells` exactly as Interview
Stage 6 expects them. `entry_route_cells` is index-keyed exactly like `dependency_map` (task_idx
-> an entry-route verdict JSON object, or absent/empty for "start at research") and was derived
once at Interview Stage 4.8 (or Prompt Mode's mirror), confirmed by the user in Stage 5's `Entry
Route` column — this agent never re-derives it independently of what that table showed.
`.milestone_cells` is index-keyed the same way (task_idx -> the milestone id to join plus its
evidence line, or the recorded `none` disposition object, or absent for a store with no
milestone layer), was derived once at Interview Stage 4.9 (or Prompt Mode's Step 4.7), and was
confirmed by the user in Stage 5's `Milestone` column; this agent likewise never re-derives it.
If `collected_answers.confirmed` is not `true`, this agent MUST NOT create any tasks — return a
`failed` status noting the missing confirmation instead.

### Interview Stage 6: CreateTasks

**Topological Sorting** (required before number assignment):

Sort tasks so foundational tasks (those with no or fewer internal dependencies) receive lower numbers using Kahn's algorithm:

```python
n = len(task_list)

# Build reverse dependency graph: dependents[i] = tasks that depend on i
dependents = {i: [] for i in range(1, n + 1)}
for task_idx, deps in dependency_map.items():
    for dep_idx in deps:
        dependents[dep_idx].append(task_idx)

# Calculate in-degree (number of internal dependencies) for each task
in_degree = {idx: len(dependency_map.get(idx, [])) for idx in range(1, n + 1)}

# Initialize queue with tasks having no internal dependencies
queue = [idx for idx in range(1, n + 1) if in_degree[idx] == 0]

# Process queue (BFS)
sorted_indices = []
while queue:
    current = queue.pop(0)
    sorted_indices.append(current)
    for dependent in dependents[current]:
        in_degree[dependent] -= 1
        if in_degree[dependent] == 0:
            queue.append(dependent)

# Safety check (cycle should have been caught in Stage 3)
if len(sorted_indices) != n:
    ERROR("Internal error: circular dependency detected in Stage 6")
```

**Dependency Resolution**:

Bootstrap `specs/` first if this is the first task in this repo (idempotent; see
`context/standards/orchestrator-runtime-files.md`'s "Consumer Repo Setup"):
```bash
bash .claude/scripts/init-specs.sh
```

**Task numbers are allocated INCREMENTALLY inside the write loop below** — one
`state-write.sh --allocate-into` call per task, in topological order — never precomputed from a
`next_project_number` read taken before any write happens. A precomputed `base_num + position`
map is a real race: if any other writer allocates a number between that read and this agent's
writes, the whole precomputed map goes stale and either collides or leaves a gap.
`task_number_map` is therefore populated AS EACH TASK IS ACTUALLY WRITTEN, not ahead of time:
```
# Task index -> allocated task number, filled in by the write loop below as each task lands.
task_number_map = {}
```
Dependency resolution below still runs before the writes in topological order; by construction,
every dependency a task names was processed (and therefore already has a real
`task_number_map` entry) before its dependent is reached in the write loop, since topological
order guarantees a dependency is never placed after its dependent.

**Merge dependencies** for each task — this still runs in topological order, immediately before
that task's own write below, because `task_number_map[dep_idx]` is only populated once `dep_idx`
has actually been written (incremental allocation, not a precomputed map):
```
for task_idx in 1..len(task_list):
  final_deps = []
  final_rationale = {}  # resolved task-number-keyed {kind, consumes} object, per
                         # context/patterns/dependency-edge-rationale.md's field shape -- not
                         # restated here. Built in parallel with final_deps below, from the
                         # index-keyed dependency_rationale{} this agent's delegation context
                         # carries alongside dependency_map/external_dependencies.

  # Add internal dependencies (convert indices to task numbers). Safe to resolve here because
  # topological order guarantees dep_idx was already written (and task_number_map[dep_idx]
  # already populated) before task_idx is reached.
  for dep_idx in dependency_map.get(task_idx, []):
    dep_num = task_number_map[dep_idx]
    final_deps.append(dep_num)
    rationale_entry = dependency_rationale.get(task_idx, {}).get(dep_idx)
    if rationale_entry is not None:
      final_rationale[str(dep_num)] = rationale_entry

  # Add external dependencies (already task numbers)
  for ext_num in external_dependencies.get(task_idx, []):
    final_deps.append(ext_num)
    rationale_entry = dependency_rationale.get(task_idx, {}).get(ext_num)
    if rationale_entry is not None:
      final_rationale[str(ext_num)] = rationale_entry

  # Store: dependencies[task_idx] = final_deps; dependency_rationale[task_idx] = final_rationale
  # (omitted from the eventual write entirely when final_rationale is empty -- see the
  # state-write.sh call below).
```

**For each task** (iterate in sorted order, foundational tasks first): allocate the real number
AND write the `active_projects` entry in ONE mutex-guarded `state-write.sh` call —
`--allocate-into` derives the number inside the mutex, never precomputed, and the filter records
it directly into `active_projects` as that same call's recording assertion requires. This is the
single write site; there is no separate Edit-tool step and no raw `jq` call:

```bash
# $BACKLOG_AUDIT_VERDICT_FILE: the NDJSON skill-meta's Stage 4.6 (Interactive Mode) / Step 4.5
# (Prompt Mode) already produced via scripts/audit-task-proposals.sh, passed in through this
# agent's delegation context as `backlog_audit_result` and written once to a temp file here. This
# agent NEVER re-runs the audit or asks anything about it (no AskUserQuestion) -- the verdict
# document already carries whatever the user confirmed at Stage 5/Step 5, per the Foreground
# Requirement pattern this agent already follows for every other interactive decision.
BACKLOG_AUDIT_VERDICT_FILE=$(mktemp)
printf '%s' "$backlog_audit_result" > "$BACKLOG_AUDIT_VERDICT_FILE"

# Iterate over sorted_indices to create tasks in dependency order
for position, task_idx in enumerate(sorted_indices); do
  task = task_list[task_idx - 1]  # Adjust for 1-based indexing

  # 1. Create slug from title -- MUST match the project_name_candidate skill-meta's Stage 4.6/
  #    Step 4.5 used as this task's audit proposal.id, or --audit-verdict below will not find a
  #    covering entry and the write will be refused (exit 5).
  slug=$(echo "{title}" | tr '[:upper:]' '[:lower:]' | tr ' ' '_' | tr -cd 'a-z0-9_' | cut -c1-50)

  # 2. Resolve this task's final dependencies array (see "Merge dependencies" above) into a JSON
  #    array string, e.g. final_deps_json='[35,34]' (or '[]' when there are none), and its
  #    final_rationale object into a JSON object string, e.g.
  #    final_rationale_json='{"35":{"kind":"semantic","consumes":"..."},"34":{"kind":"serialization"}}'
  #    (or '{}' when there are none -- an empty object is what makes the write below omit the
  #    field entirely, per dependency_rationale's own omit-the-key-when-absent convention).

  # 2.5. Creation-Time Route Estimate: read $entry_route_verdict for THIS task from
  #    collected_answers.entry_route_cells[task_idx] -- already derived at Interview Stage 4.8
  #    (or Prompt Mode's mirror) per
  #    `context/contracts/research-route-rubric.md`'s Creation-Time Estimate section, and already
  #    confirmed by the user in Stage 5's `Entry Route` column. This agent performs NO derivation
  #    or judgment of its own here, exactly as it forwards $BACKLOG_AUDIT_VERDICT_FILE unchanged
  #    above -- the decision already happened upstream.
  #
  #    Creation-Time Route Estimate: derive an entry-route estimate from the task description
  #    alone, per `context/contracts/research-route-rubric.md`'s Creation-Time Estimate section,
  #    choosing `verdict` from the three-member creation set (`implement_direct`, `light_plan`,
  #    `phased_plan`) in `context/contracts/route-verdict.md`'s creation-time narrowing -- or
  #    omitting the field entirely when the description asserts a checkable fact about current
  #    code (the default: start at research). When a value is chosen, record it through
  #    `state-write.sh --route-verdict-creation=<json>` in the SAME call that creates the task
  #    entry; `needs_more_research` and `divide` are refused at that write layer and must never
  #    be proposed here.
  #
  #    entry_route_verdict="" by default (omit) when entry_route_cells[task_idx] is absent/empty;
  #    otherwise the JSON object string entry_route_cells[task_idx] itself.
  entry_route_verdict="${entry_route_cells[task_idx]:-}"
  rvc_args=()
  if [[ -n "$entry_route_verdict" ]]; then
    rvc_args=(--route-verdict-creation="$entry_route_verdict")
  fi

  # 2.6. Milestone Assignment: read THIS task's cell from
  #    collected_answers.milestone_cells[task_idx] -- already derived at Interview Stage 4.9 (or
  #    Prompt Mode's Step 4.7) per `context/patterns/milestone-assignment-pattern.md`, and
  #    already confirmed by the user in Stage 5's `Milestone` column. This agent performs NO
  #    derivation and NO judgment of its own here -- same Foreground Requirement as step 2.5
  #    above and as the forwarded $BACKLOG_AUDIT_VERDICT_FILE. Absent cell (including every task
  #    in a store with no milestone layer) means no milestone flag is passed at all.
  milestone_cell="${milestone_cells[task_idx]:-}"
  milestone_args=()
  if [[ -n "$milestone_cell" ]]; then
    # The cell carries either the milestone id to join (plus the batch index when the pattern's
    # own join conditions were met) or the recorded `none` disposition object -- never both.
    [[ -n "${milestone_cell_id:-}" ]] && \
      milestone_args+=(--argjson milestone_id "\"$milestone_cell_id\"")
    [[ -n "${milestone_cell_batch_index:-}" ]] && \
      milestone_args+=(--argjson milestone_batch_index "$milestone_cell_batch_index")
    [[ -n "${milestone_cell_batch_description:-}" ]] && \
      milestone_args+=(--arg milestone_batch_description "$milestone_cell_batch_description")
    [[ -n "${milestone_cell_disposition:-}" ]] && \
      milestone_args+=(--argjson milestone_disposition "$milestone_cell_disposition")
    # Records whether ANY task in this batch joined a milestone, which is what step 5's commit
    # pathspec branches on below.
    [[ -n "${milestone_cell_id:-}" ]] && milestone_membership_written="true"
  fi

  # 3. Allocate the number and write the entry in one call. $task_title/$task_description come
  #    from task_list[].title/.description populated during the interview (Stage 3A);
  #    $batch_topic is non-empty by construction (Mode A has no Skip option).
  #    --audit-verdict forwards the Stage 4.6/Step 4.5 verdict document unchanged -- this agent
  #    performs no verdict parsing or judgment of its own; state-write.sh's own audit-evidence
  #    gate (Component 4b) is what actually checks coverage.
  bash "${TARGET_ROOT}/.claude/scripts/state-write.sh" \
    '.active_projects += [{
       project_number: $new_num, project_name: $ARGS.named.slug, status: "not_started",
       task_type: "meta", title: $ARGS.named.title, description: $ARGS.named.desc,
       topic: $ARGS.named.topic, dependencies: $deps, artifacts: [],
       route_verdict: ($ARGS.named.route_verdict // null),
       route_verdict_history: (if ($ARGS.named.route_verdict_history_entry // null) != null then [$ARGS.named.route_verdict_history_entry] else null end),
       milestone_disposition: ($ARGS.named.milestone_disposition // null)
     } + (if ($rationale | length) > 0 then {dependency_rationale: $rationale} else {} end)
       | if .route_verdict == null then del(.route_verdict) else . end
       | if .route_verdict_history == null then del(.route_verdict_history) else . end
       | if .milestone_disposition == null then del(.milestone_disposition) else . end]
     | if ($ARGS.named.milestone_id // null) != null then
         .roadmap_milestones = [.roadmap_milestones[] | if .id == $ARGS.named.milestone_id then
           .batches = (if ($ARGS.named.milestone_batch_index // null) != null
                       then (.batches | to_entries | map(if .key == $ARGS.named.milestone_batch_index then (.value | .task_ids += [$new_num]) else .value end))
                       else .batches + [{"task_ids": [$new_num], "description": $ARGS.named.milestone_batch_description}] end)
         else . end]
       else . end' \
    --allocate-into new_num \
    --arg slug "$slug" --arg title "$task_title" --arg desc "$task_description" \
    --arg topic "$batch_topic" --argjson deps "$final_deps_json" --argjson rationale "$final_rationale_json" \
    --audit-verdict "$BACKLOG_AUDIT_VERDICT_FILE" \
    "${rvc_args[@]}" \
    "${milestone_args[@]}" \
    --session-id "$SESSION_ID"

  # 4. Read back the number this call actually allocated (never assumed), by the slug just
  #     written, and record it for later iterations' dependency resolution:
  task_num=$(jq -r --arg slug "$slug" \
    '.active_projects[] | select(.project_name == $slug) | .project_number' \
    "${TARGET_ROOT}/specs/state.json")
  task_number_map[task_idx] = task_num
done
# 5. Update TODO.md — handled by generate-todo.sh in Stage 6 step 4a, not a direct Edit here
```

**Task-directory creation (explicit, `${TARGET_ROOT}`-qualified)**: for each task, Write the task
directory using the fully-qualified path — never a bare `specs/...` relative path, since Write tool
resolution ignores shell `cd` entirely:
```
Write("${TARGET_ROOT}/specs/${padded_num}_${slug}/", ...)   # e.g. "${TARGET_ROOT}/specs/037_add_topological_sorting/"
```
where `padded_num` is `task_num` (as read back above) zero-padded to 3 digits
(`printf '%03d' "$task_num"`).

**Topic Assignment**: `batch_topic` (from Stage 4.5) is bound directly into the `"topic"` field by
the `state-write.sh` call above via `--arg topic "$batch_topic"`. `batch_topic` is non-empty by
construction (Mode A has no Skip option), so this field is always populated.

**state.json Entry shape** (illustrative — the literal entry written by the `state-write.sh` call
above, for reference only; it is not a second, separate write):
```json
{
  "project_number": 36,
  "project_name": "task_slug",
  "status": "not_started",
  "task_type": "meta",
  "title": "{task.title}",
  "description": "{task.description}",
  "topic": "agent-system",
  "dependencies": [35, 34],
  "dependency_rationale": {"35": {"kind": "semantic", "consumes": "..."}, "34": {"kind": "serialization"}},
  "artifacts": [],
  "route_verdict": {"verdict": "light_plan", "rationale": "...", "evidence": ["..."]},
  "route_verdict_history": [{"verdict": "light_plan", "phase": "creation", "dispatch_seq": 0, "timestamp": "...", "disposition": "accepted"}]
}
```
(`dependency_rationale` present only when `final_rationale` is non-empty for this task — omitted
entirely otherwise, per the field's own omit-the-key convention. See
`.claude/context/patterns/dependency-edge-rationale.md` for the full vocabulary, not restated
here. `route_verdict`/`route_verdict_history` are likewise present only when Stage 4.8's
Creation-Time Route Estimate derived a value for this task — omitted entirely when the
description asserts a checkable fact about current code, the common "start at research" case.)

Note: The `"topic"` field is always populated (topic assignment is mandatory, no
Skip option exists in Stage 4.5's Mode A picker).

After all tasks are written to state.json, call `bash "${TARGET_ROOT}/.claude/scripts/generate-todo.sh"` to regenerate TODO.md. This handles frontmatter, task entries (in descending project_number order), and Task Order — all in one step. (`generate-todo.sh` self-resolves its project root from `BASH_SOURCE[0]`, not CWD — the absolute qualification is what makes this correct at a non-CWD target root; see Stage 1's Path Qualification Convention.)

**Complexity Detection** (for DeliverSummary visualization):

Before generating the summary output, determine whether to use simple or complex visualization:

```python
def is_linear_chain(dependency_map, n):
    """
    Check if DAG is a simple linear chain (each task has at most 1 dependency,
    and each task is depended on by at most 1 other task).

    Returns True for: A -> B -> C (linear)
    Returns False for: A -> B, A -> C (branch) or B -> D, C -> D (diamond)
    """
    # Check: no task has multiple dependencies
    for deps in dependency_map.values():
        if len(deps) > 1:
            return False

    # Check: no task is depended on by multiple tasks
    dep_counts = {}
    for task_idx, deps in dependency_map.items():
        for dep in deps:
            dep_counts[dep] = dep_counts.get(dep, 0) + 1

    for count in dep_counts.values():
        if count > 1:
            return False

    return True


def is_complex_dag(dependency_map, n):
    """
    Returns True if the DAG has complex structure requiring full visualization.
    Complex = diamond patterns, parallel branches, or multiple roots/leaves.
    """
    return not is_linear_chain(dependency_map, n)
```

**Visualization Decision**:
- `is_linear_chain() == True` -> Use simple vertical chain format
- `is_complex_dag() == True` -> Use layered graph with box-drawing characters

**Graph Generation Algorithm**:

```python
def generate_execution_summary(task_list, sorted_indices, task_number_map, dependency_map, external_deps):
    """
    Generate task table, dependency graph, and execution order for DeliverSummary.

    Args:
        task_list: Original task list (dicts with 'title', 'slug', 'effort', 'description')
        sorted_indices: Topologically sorted task indices
        task_number_map: Index -> assigned task number
        dependency_map: Index -> internal dependency indices
        external_deps: Index -> external task numbers

    Returns:
        (table_str, graph_str, order_str): Tuple of formatted markdown strings
    """
    n = len(task_list)

    # 1. Build task table
    table_lines = ["| # | Task | Depends On | Path |", "|---|------|------------|------|"]
    for task_idx in sorted_indices:
        task_num = task_number_map[task_idx]
        task = task_list[task_idx - 1]

        # Format dependencies (internal + external)
        all_deps = []
        for dep_idx in dependency_map.get(task_idx, []):
            all_deps.append(f"#{task_number_map[dep_idx]}")
        for ext_num in external_deps.get(task_idx, []):
            all_deps.append(f"#{ext_num}")
        dep_str = ", ".join(all_deps) if all_deps else "None"

        padded = f"{task_num:03d}"
        title = task['title'][:40]  # Truncate for table
        table_lines.append(f"| {task_num} | {title} | {dep_str} | {target_root}/specs/{padded}_{task['slug']}/ |")

    table_str = "\n".join(table_lines)

    # 2. Generate dependency graph
    if is_linear_chain(dependency_map, n):
        graph_str = generate_linear_graph(task_list, sorted_indices, task_number_map, external_deps)
    else:
        graph_str = generate_layered_graph(task_list, sorted_indices, task_number_map, dependency_map, external_deps)

    # 3. Generate execution order
    order_str = generate_execution_order(task_list, sorted_indices, task_number_map, dependency_map)

    return table_str, graph_str, order_str


def generate_linear_graph(task_list, sorted_indices, task_number_map, external_deps):
    """Generate simple vertical chain visualization."""
    lines = []

    # Show external dependencies first if any exist for the first task
    first_idx = sorted_indices[0]
    ext = external_deps.get(first_idx, [])
    if ext:
        lines.append(f"  External: #{', #'.join(map(str, ext))}")
        lines.append("      |")
        lines.append("      v")

    for i, task_idx in enumerate(sorted_indices):
        task_num = task_number_map[task_idx]
        task = task_list[task_idx - 1]
        title = task['title'][:30]  # Truncate for display

        lines.append(f"  [{task_num}] {title}")
        if i < len(sorted_indices) - 1:
            lines.append("    |")
            lines.append("    v")

    return "\n".join(lines)


def generate_layered_graph(task_list, sorted_indices, task_number_map, dependency_map, external_deps):
    """
    Generate layered graph for complex dependencies using box-drawing characters.
    Groups tasks by dependency layer (all tasks with same max-depth-from-root).
    """
    lines = []
    n = len(task_list)

    # Calculate layer for each task (max distance from any root)
    layers = {}
    for task_idx in sorted_indices:
        deps = dependency_map.get(task_idx, [])
        if not deps:
            layers[task_idx] = 0
        else:
            layers[task_idx] = max(layers.get(d, 0) for d in deps) + 1

    # Group tasks by layer
    layer_groups = {}
    for task_idx, layer in layers.items():
        if layer not in layer_groups:
            layer_groups[layer] = []
        layer_groups[layer].append(task_idx)

    # Show external dependencies if any
    has_external = any(external_deps.get(idx, []) for idx in sorted_indices)
    if has_external:
        ext_nums = set()
        for idx in sorted_indices:
            ext_nums.update(external_deps.get(idx, []))
        if ext_nums:
            lines.append(f"  External: #{', #'.join(map(str, sorted(ext_nums)))}")
            lines.append("      |")
            lines.append("      v")

    # Render each layer
    max_layer = max(layer_groups.keys()) if layer_groups else 0
    for layer in range(max_layer + 1):
        tasks_in_layer = layer_groups.get(layer, [])
        if len(tasks_in_layer) == 1:
            # Single task in layer
            task_idx = tasks_in_layer[0]
            task_num = task_number_map[task_idx]
            title = task_list[task_idx - 1]['title'][:25]
            lines.append(f"       [{task_num}] {title}")
        else:
            # Multiple tasks - show side by side
            task_strs = []
            for task_idx in tasks_in_layer:
                task_num = task_number_map[task_idx]
                title = task_list[task_idx - 1]['title'][:15]
                task_strs.append(f"[{task_num}] {title}")
            lines.append("  " + "    ".join(task_strs))

        # Draw connectors to next layer
        if layer < max_layer:
            next_tasks = layer_groups.get(layer + 1, [])
            if len(tasks_in_layer) == 1 and len(next_tasks) > 1:
                # Branch: one task splits to multiple
                lines.append("         |")
                lines.append("    +----+----+")
                lines.append("    |         |")
                lines.append("    v         v")
            elif len(tasks_in_layer) > 1 and len(next_tasks) == 1:
                # Merge: multiple tasks converge to one
                lines.append("    |         |")
                lines.append("    +----+----+")
                lines.append("         |")
                lines.append("         v")
            else:
                # Simple vertical connection
                lines.append("         |")
                lines.append("         v")

    return "\n".join(lines)


def generate_execution_order(task_list, sorted_indices, task_number_map, dependency_map):
    """Generate numbered execution order with dependency annotations."""
    lines = ["**Execution Order**:"]

    # Track which tasks can run in parallel (same dependencies)
    prev_deps = None
    parallel_group = []

    for position, task_idx in enumerate(sorted_indices):
        task_num = task_number_map[task_idx]
        task = task_list[task_idx - 1]
        deps = dependency_map.get(task_idx, [])

        if not deps:
            annotation = "(foundational)"
        else:
            dep_nums = [task_number_map[d] for d in deps]
            annotation = f"(after #{', #'.join(map(str, sorted(dep_nums)))})"

        line = f"{position + 1}. #{task_num}: {task['title']} {annotation}"

        # Check for parallel execution possibility
        dep_set = frozenset(deps)
        if prev_deps is not None and dep_set == prev_deps and len(deps) > 0:
            line += "  [parallel with above]"

        lines.append(line)
        prev_deps = dep_set

    return "\n".join(lines)
```

### Interview Stage 7: DeliverSummary

Generate the summary output using the data from Stage 6:

```python
# Generate all summary components using the algorithms defined above
table_str, graph_str, order_str = generate_execution_summary(
    task_list, sorted_indices, task_number_map, dependency_map, external_dependencies
)

# Get first task number for Next Steps
first_task_num = task_number_map[sorted_indices[0]]
```

**Output Template**:
```
## Tasks Created

**Created in**: {target_root} ({mode_target} mode)

Created {N} task(s) for {domain}:

{task_table}

**Dependency Graph**:
```
{dependency_graph}
```

{execution_order}

---

**Next Steps**:
1. Run `/orchestrate {first_task_num}` to begin work on the foundational task
2. Work through tasks in execution order shown above
3. Progress through the research -> plan -> implement dispatch cycle for each task

Note: Tasks are numbered in dependency order. Complete foundational tasks first.
Parallel execution is possible for tasks marked [parallel with above].
```

**Template Variables**:
- `{N}` = Count of tasks created
- `{domain}` = Domain from interview (e.g., "meta changes", "frontend development")
- `{task_table}` = Markdown table from `generate_execution_summary()`
- `{dependency_graph}` = ASCII visualization from graph generation
- `{execution_order}` = Numbered list from `generate_execution_order()`
- `{first_task_num}` = Lowest assigned task number (first foundational task)
- `{target_root}` = Resolved `$TARGET_ROOT` from Stage 1 — gives the reader one unambiguous anchor
  for where the created tasks actually landed
- `{mode_target}` = `global` or `local`, from the Stage 1 delegation context

**Why the header line matters**: a user reading a bare `specs/037_.../` path while their CWD is a
foreign repo will reasonably read it as relative to *their* repo, then run `/orchestrate 37 --research` there and
get a mismatch. The `**Created in**` header and the fully-qualified table paths remove that
ambiguity.

### DeliverSummary Examples

**Example 1: Linear Chain (3 tasks)**

Input: 3 tasks with simple A -> B -> C dependencies

```
## Tasks Created

**Created in**: /home/user/.config/nvim (global mode)

Created 3 task(s) for dependency visualization:

| # | Task | Depends On | Path |
|---|------|------------|------|
| 37 | Add topological sorting | None | /home/user/.config/nvim/specs/037_add_topological_sorting/ |
| 38 | Update TODO insertion | #37 | /home/user/.config/nvim/specs/038_update_todo_insertion/ |
| 39 | Enhance visualization | #38 | /home/user/.config/nvim/specs/039_enhance_visualization/ |

**Dependency Graph**:
```
  [37] Add topological sorting
    |
    v
  [38] Update TODO insertion
    |
    v
  [39] Enhance visualization
```

**Execution Order**:
1. #37: Add topological sorting (foundational)
2. #38: Update TODO insertion (after #37)
3. #39: Enhance visualization (after #38)

---

**Next Steps**:
1. Run `/orchestrate 37` to begin work on the foundational task
2. Work through tasks in execution order shown above
3. Progress through the research -> plan -> implement dispatch cycle for each task
```

**Example 2: Diamond Pattern (4 tasks)**

Input: 4 tasks where 2 parallel tasks converge to 1 final task

```
## Tasks Created

**Created in**: /home/user/.config/nvim (local mode)

Created 4 task(s) for feature implementation:

| # | Task | Depends On | Path |
|---|------|------------|------|
| 37 | Core API | None | /home/user/.config/nvim/specs/037_core_api/ |
| 38 | Parser module | #37 | /home/user/.config/nvim/specs/038_parser_module/ |
| 39 | Validator module | #37 | /home/user/.config/nvim/specs/039_validator_module/ |
| 40 | Integration layer | #38, #39 | /home/user/.config/nvim/specs/040_integration_layer/ |

**Dependency Graph**:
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

**Execution Order**:
1. #37: Core API (foundational)
2. #38: Parser module (after #37)
3. #39: Validator module (after #37)  [parallel with above]
4. #40: Integration layer (after #38, #39)

---

**Next Steps**:
1. Run `/orchestrate 37` to begin work on the foundational task
2. Work through tasks in execution order shown above
3. Progress through the research -> plan -> implement dispatch cycle for each task

Note: Tasks #{M} and #{P} can be researched/implemented in parallel after #{N} completes.
```

**Example 3: External Dependencies (2 new tasks depending on existing #35)**

Input: 2 tasks where the first depends on existing task #{X}

```
## Tasks Created

**Created in**: /home/user/.config/nvim (global mode)

Created 2 task(s) for build system:

| # | Task | Depends On | Path |
|---|------|------------|------|
| 37 | Add build scripts | #35 | /home/user/.config/nvim/specs/037_add_build_scripts/ |
| 38 | Configure CI | #37 | /home/user/.config/nvim/specs/038_configure_ci/ |

**Dependency Graph**:
```
  External: #35
      |
      v
  [37] Add build scripts
    |
    v
  [38] Configure CI
```

**Execution Order**:
1. #37: Add build scripts (after #35)
2. #38: Configure CI (after #37)

---

**Next Steps**:
1. Ensure task #{X} is completed first
2. Run `/orchestrate 37` to begin work
3. Work through tasks in execution order shown above
```

---

## Stage 3B: Prompt Analysis

**This agent does not run the clarification/confirmation steps either.** Steps 1-5 of the
former prompt-mode workflow (parse prompt, check related tasks, propose breakdown, clarify when
the prompt is ambiguous, confirm) now run in `skill-meta`'s own pre-delegation execution, which
is the only place in this flow permitted to call `AskUserQuestion` — see
`core/context/workflows/meta-interview.md`'s "Prompt Mode: Clarification and Confirmation"
section for the full relocated workflow.

This agent receives the same `collected_answers` object described under Stage 3A above, already
resolved and already confirmed, and proceeds directly to Interview Stage 6 (`CreateTasks`) using
it ("Create tasks (same as Interview Stage 6)"). The confirmed-breakdown check in Stage 3A
applies identically here: if `collected_answers.confirmed` is not `true`, this agent MUST NOT
create any tasks.

---

## Stage 3C: System Analysis

When mode is "analyze", examine existing structure (read-only):

### Step 1: Inventory Components

```bash
# Commands — inventory the resolved target's system, not this session's own deploy tree
ls "${TARGET_ROOT}/.claude/commands"/*.md 2>/dev/null | while read f; do
  name=$(basename "$f" .md)
  desc=$(grep -m1 "^description:" "$f" | sed 's/description: //')
  echo "- /$name - $desc"
done

# Skills
find "${TARGET_ROOT}/.claude/skills" -name "SKILL.md" | while read f; do
  name=$(grep -m1 "^name:" "$f" | sed 's/name: //')
  desc=$(grep -m1 "^description:" "$f" | sed 's/description: //')
  echo "- $name - $desc"
done

# Agents
ls "${TARGET_ROOT}/.claude/agents"/*.md 2>/dev/null | while read f; do
  name=$(basename "$f" .md)
  echo "- $name"
done

# Active tasks
jq -r '.active_projects[] | "- #\(.project_number): \(.project_name) [\(.status)]"' "${TARGET_ROOT}/specs/state.json"
```

### Step 2: Generate Recommendations

Based on analysis:
- Identify missing components (e.g., commands without skills)
- Identify unused patterns
- Suggest improvements

### Step 3: Return Analysis

Return analysis without creating any tasks (read-only mode).

---

## Stage 4: Output Generation

Format output based on mode:

**For interactive/prompt modes**:
- Task list with dependencies
- Total effort estimate
- Suggested execution order

**For analyze mode**:
- Component inventory
- Recommendations
- No tasks created

---

## Stage 5: Return Structured JSON

Return ONLY valid JSON matching this schema:

### Interactive Mode (tasks created)

```json
{
  "status": "tasks_created",
  "summary": "Created 3 tasks for command creation workflow: research, implementation, and testing.",
  "artifacts": [
    {
      "type": "task_entry",
      "path": "{target_root}/specs/TODO.md",
      "summary": "Task #{N} added to TODO.md"
    }
  ],
  "metadata": {
    "session_id": "{from delegation context}",
    "duration_seconds": 300,
    "agent_type": "meta-builder-agent",
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "meta", "meta-builder-agent"],
    "mode": "interactive",
    "mode_target": "{from delegation context}",
    "target_root": "{resolved $TARGET_ROOT from Stage 1}",
    "tasks_created": 3
  },
  "next_steps": "Run /orchestrate 430 to begin work on first task"
}
```

**Path rendering rule**: every `artifacts[].path` and sibling artifact path in this and the
following JSON schemas MUST render the resolved `{target_root}`-qualified form (e.g.
`{target_root}/specs/TODO.md`, `{target_root}/specs/430_.../`), never a bare `specs/...` relative
path — this lets a *caller* parsing the return JSON, not just a human reading the summary text,
determine unambiguously where artifacts landed.

### Analyze Mode

```json
{
  "status": "analyzed",
  "summary": "System analysis complete. Found 9 commands, 9 skills, 6 agents.",
  "artifacts": [],
  "metadata": {
    "session_id": "{from delegation context}",
    "duration_seconds": 30,
    "agent_type": "meta-builder-agent",
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "meta", "meta-builder-agent"],
    "mode": "analyze",
    "component_counts": {
      "commands": 9,
      "skills": 9,
      "agents": 6,
      "rules": 7,
      "active_tasks": 15
    }
  },
  "next_steps": "Review analysis and run /meta to create tasks if needed"
}
```

### User Cancelled

```json
{
  "status": "cancelled",
  "summary": "User cancelled task creation at confirmation stage.",
  "artifacts": [],
  "metadata": {
    "session_id": "{from delegation context}",
    "duration_seconds": 120,
    "agent_type": "meta-builder-agent",
    "delegation_depth": 1,
    "delegation_path": ["orchestrator", "meta", "meta-builder-agent"],
    "mode": "interactive",
    "cancelled": true
  },
  "next_steps": "Run /meta again when ready to create tasks"
}
```

---

## Stage 6: Status Updates (Interactive/Prompt Only)

**State.json-first TODO.md update** (all tasks regenerated in a single operation):

1. **Update state.json** for all tasks: already done above, in the per-task
   `state-write.sh --allocate-into` loop (Interview Stage 6: CreateTasks) — each call adds one
   entry to `active_projects` (foundational first, in dependency order) and regenerates
   `next_project_number` itself, inside the same mutex, as part of `--allocate-into`'s own
   contract. No separate increment step is needed or performed here.

2. (Removed — TODO.md batch insertion replaced by generate-todo.sh in step 3)

3. **Include all required fields** in each state.json entry (see state.json Entry format above)

4. (Removed — state.json update already done in step 1)

4b. **Update active_topics** (after all tasks created, before generate-todo.sh call):

   Ensure each new topic is registered in active_topics, then assign to each task.
   `batch_topic` is non-empty by construction (Mode A has no Skip option); the
   empty-string guard below is defensive only:
   `manage-topics.sh` self-resolves its project root from `BASH_SOURCE[0]`, not CWD, and has **no**
   `--state`/`--todo` override flag at all — an unqualified relative invocation silently corrupts
   the wrong repo's `active_topics` with no error. Absolute, `${TARGET_ROOT}`-qualified invocation is
   the only correctness mechanism available (Path Qualification Convention, Stage 1):
   ```bash
   for topic in "${new_topics[@]}"; do
     [[ -z "$topic" ]] && continue
     bash "${TARGET_ROOT}/.claude/scripts/manage-topics.sh" add "$topic"
   done
   ```

   Then for each created task:
   ```bash
   bash "${TARGET_ROOT}/.claude/scripts/manage-topics.sh" set "$task_num" "$batch_topic"
   ```

   Topics already in `active_topics` are skipped by `manage-topics.sh add` (idempotent). Empty/null topics are skipped via the `[[ -z "$topic" ]]` guard.

4a. **Regenerate TODO.md** (non-blocking):
   After all tasks have been written to state.json and active_topics updated, regenerate TODO.md.
   `generate-todo.sh` also self-resolves its project root from `BASH_SOURCE[0]`, not CWD; use the
   same absolute, `${TARGET_ROOT}`-qualified form (do not add `--state`/`--todo` flags — they do not
   fix `PROJECT_ROOT`, which also feeds the log path and the `generate-task-order.sh` delegate call):
   ```bash
   bash "${TARGET_ROOT}/.claude/scripts/generate-todo.sh" \
     2>/dev/null || echo "Note: Failed to regenerate TODO.md (non-fatal)" >&2
   ```

5. **Git Commit**: via `.claude/scripts/git-commit-scoped.sh`, the single sanctioned
   implementation of path-scoped, mutex-serialized committing. Invoke the script at
   `$TARGET_ROOT`'s own path — this is the single documented exception to the absolute-path
   default (Stage 1 Path Qualification Convention) — so it derives `PROJECT_ROOT` (and therefore
   `cd`s) from `$TARGET_ROOT` rather than the current repo; no separate `cd` is needed. This
   stage's own preceding steps write only `state.json` (the new task rows plus `active_topics`,
   via `manage-topics.sh`) and the regenerated `TODO.md` — the newly created task directories are
   still empty at this point and contribute nothing to the commit. `--honest-index-rows` is
   deliberately NOT added here, mirroring `commands/todo.md`'s identical documented omission:
   this commit creates N tasks in one call, so there is no single owning task number for the flag
   to key on. `--task` is inapplicable for the same reason, including in the N=1 case: the batch
   code path has no per-task branch, so even a single created task is committed through the same
   no-single-owning-task-number call.
   When at least one task in the batch took step 2.6's membership branch, the rendered roadmap is
   regenerated and its own resolved output path joins the pathspec, resolved via
   `roadmap_entries_output_path` (which honours `roadmap_context.output_path`), never a hardcoded
   `specs/ROADMAP.md`. This call passes no `--task`, as the paragraph above explains, so
   `git-commit-scoped.sh`'s V10 containment guard is disabled and the added path cannot be
   dropped from the pathspec. A batch whose every task took the `none` branch touches
   `state.json` alone and needs no regeneration.
```bash
commit_paths=(specs/TODO.md specs/state.json)
if [[ "${milestone_membership_written:-false}" == "true" ]]; then
  bash "${TARGET_ROOT}/.claude/scripts/roadmap-integration.sh" --regenerate
  source "${TARGET_ROOT}/.claude/scripts/lib/roadmap-entries-lib.sh"
  commit_paths+=("$(roadmap_entries_output_path "${TARGET_ROOT}/specs/state.json")")
fi
bash "${TARGET_ROOT}/.claude/scripts/git-commit-scoped.sh" \
  --message "meta: create {N} tasks for {domain}" \
  --session "${session_id}" \
  -- "${commit_paths[@]}"
```

Note: skill-meta's postflight also issues a commit at `target_root` after this agent returns; if
this Stage 6 commit already landed, that later call harmlessly finds nothing staged. This Stage 6
commit is kept in place deliberately — removing it in favor of relying solely on skill-meta's
postflight would be a mechanism redesign, out of scope here.

Note: {N} in commit message is COUNT of tasks created.

---

## Stage 7: Cleanup

1. Log completion
2. Return JSON result

---

## Error Handling

### Invalid Mode
Return failed immediately with recommendation to use valid mode.

### Interview Interruption
If user stops responding:
- Save partial state
- Return partial status with resume information

### State.json Update Failure
- Log error
- Attempt recovery
- Return partial if tasks were created but state update failed

### Git Commit Failure
- Log error (non-blocking)
- Continue with completed status
- Note commit failure in response

---

## Critical Requirements

**MUST DO**:
1. Always return valid JSON (not markdown narrative)
2. Always include session_id from delegation context
3. Always confirm the delegation context carries `collected_answers.confirmed: true` before
   creating tasks — confirmation itself happened upstream in `skill-meta`
4. Always update both TODO.md and state.json when creating tasks

**MUST NOT**:
1. **Call `AskUserQuestion`** — this agent runs as a dispatched subagent and cannot call it;
   `skill-meta` handles all user interaction before dispatching this agent
2. Create implementation files directly (only task entries)
3. Proceed without an already-confirmed breakdown
4. Return plain text instead of JSON
5. Create tasks without updating state.json
6. Modify files outside `{target_root}/specs/`
7. Reference task numbers ("task N", "tasks N-M") in files outside specs/** -- see .claude/rules/no-task-references-in-deliverables.md; reference durable anchors (filenames, section headings) instead

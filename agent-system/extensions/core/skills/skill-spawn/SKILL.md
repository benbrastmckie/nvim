---
name: skill-spawn
description: Research blockers and spawn new tasks to overcome them, updating parent task dependencies
allowed-tools: Agent, Bash, Edit, Read, Write
---

# Spawn Skill

Thin wrapper that delegates blocker analysis to `spawn-agent` subagent, then handles all state management in postflight: creates new task entries, establishes parent-child relationships, and updates dependencies.

**IMPORTANT**: This skill implements the skill-internal postflight pattern. After the subagent returns, this skill handles all postflight operations (task creation, dependency linking, git commit) before returning. This eliminates the "continue" prompt issue between skill return and orchestrator.

## Context References

Reference (do not load eagerly):
- Path: `.claude/context/formats/return-metadata-file.md` - Metadata file schema
- Path: `.claude/context/patterns/postflight-control.md` - Marker file protocol
- Path: `.claude/context/patterns/jq-escaping-workarounds.md` - jq escaping patterns (Issue #1132)

Note: This skill is a thin wrapper with internal postflight. Context is loaded by the delegated agent.

## Trigger Conditions

This skill activates when:
- Task status is not terminal (completed, abandoned, expanded)
- /spawn command is invoked with a valid task number

---

## Execution Flow

### Stage 1: Parse Delegation Context

Parse inputs from the /spawn command:

```bash
# Extract from delegation context -- named-field extraction from $ARGUMENTS
# (format: "task_number={N} session_id={session_id} blocker_prompt={blocker_prompt}",
# per commands/spawn.md's Skill invocation; blocker_prompt is trailing free text and
# keeps everything after "blocker_prompt=", not just its first word)
task_number=$(sed -n 's/.*task_number=\([^ ]*\).*/\1/p' <<< "$ARGUMENTS")
session_id=$(sed -n 's/.*session_id=\([^ ]*\).*/\1/p' <<< "$ARGUMENTS")
blocker_prompt=$(sed -n 's/.*blocker_prompt=//p' <<< "$ARGUMENTS")  # May be empty

# Lookup task data (skill_validate_input exits 1 with its own not-found/terminal-state message;
# no separate existence check needed)
source .claude/scripts/skill-base.sh
skill_validate_input "$task_number"
task_data="$TASK_DATA"

# Extract fields
project_name="$PROJECT_NAME"
task_type="$TASK_TYPE"
status="$TASK_STATUS"
description="$DESCRIPTION"
parent_topic=$(echo "$task_data" | jq -r '.topic // ""')  # Inherited by spawned tasks
```

**Mode A Universal Fallback**: If `parent_topic` is empty, the parent task has no topic.
Invoke Mode A per @.claude/context/patterns/topic-assignment-pattern.md (Mode A:
Interactive) to let the user assign one now (which will also be inherited by spawned tasks).
There is no Skip option; topic assignment is mandatory.

```bash
if [[ -z "$parent_topic" ]]; then
  # Get existing active topics from state.json
  mapfile -t existing_topics < <(bash .claude/scripts/manage-topics.sh list)
  # Follow @.claude/context/patterns/topic-assignment-pattern.md (Mode A: Interactive) to
  # show the picker and capture the result in $parent_topic.
fi
```

Present the picker per `@.claude/context/patterns/topic-assignment-pattern.md`'s Mode A Step 2
(which defines the correct object-shaped `options: [{label, description}]` AskUserQuestion and
states that it replaces an inline bare-string implementation) — never a bare-string `options`
array of topic names.

- If user selects an existing topic → `parent_topic="$selected"`
- If user selects "New topic..." → show free-text follow-up (Step 3) and capture as `parent_topic`

---

### Stage 2: Preflight Status Update

Determine spawn type and preserve original status before updating.

**Spawn type detection**:
- If `status` is `blocked`, `implementing`, or `partial` -> Blocker-driven spawn
- If `status` is any other non-terminal state -> Holistic decomposition

**Note**: `[BLOCKED]` means "has unmet dependencies", not "encountered an error". The parent task transitions to `blocked` because it now depends on spawned subtasks.

**Update state.json** (preserve `previous_status`):
```bash
padded_num=$(printf "%03d" "$task_number")
previous_status=$(echo "$task_data" | jq -r '.status')

bash .claude/scripts/state-write.sh \
  '(.active_projects[] | select(.project_number == '$task_number')) |= . + {
    status: $status,
    previous_status: $prev,
    last_updated: $ts,
    session_id: $sid
  }' \
  --session-id "$session_id" \
  --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --arg status "blocked" \
  --arg prev "$previous_status" \
  --arg sid "$session_id"
```

---

### Stage 3: (Removed — state.json is authoritative for status)

The state.json update in Stage 2 already sets status to "blocked". TODO.md will be regenerated via generate-todo.sh in Stage 14b after all task writes complete.

---

### Stage 4: Create Postflight Marker

Source `skill-base.sh` once, then follow `@.claude/context/patterns/skill-preflight-flow.md`'s
Stage 3 (marker creation) — Stage 2 above is intentionally left untouched (it writes `status:
"blocked"` directly via `state-write.sh`, a genuinely custom transition outside the
`research`/`plan`/`implement` vocabulary `skill_preflight_update` requires), only the marker
write itself moves onto the shared function. `operation` stays `"spawn"` here, an opaque string
with no vocabulary requirement for the marker (see `skill_create_postflight_marker`'s signature
in `skill-base.sh`):

```bash
source .claude/scripts/skill-base.sh
skill_name="skill-spawn"
operation="spawn"
skill_create_postflight_marker "$padded_num" "$project_name" "$session_id" "$skill_name" "$operation"
```

---

### Stage 5: Prepare Delegation Context

Find the latest plan path (if exists):

```bash
plan_path=""
if [ -d "specs/${padded_num}_${project_name}/plans" ]; then
  plan_path=$(ls -t "specs/${padded_num}_${project_name}/plans/"*.md 2>/dev/null | head -1)
fi
```

Determine analysis mode for the agent:

```bash
analysis_mode="holistic"
if [ "$status" = "blocked" ] || [ "$status" = "implementing" ] || [ "$status" = "partial" ] || [ -n "$blocker_prompt" ]; then
    analysis_mode="blocker"
fi
```

Prepare delegation context for the subagent:

```json
{
  "session_id": "sess_{timestamp}_{random}",
  "delegation_depth": 2,
  "delegation_path": ["orchestrator", "spawn", "skill-spawn"],
  "timeout": 1800,
  "task_number": N,
  "task_data": {
    "project_number": N,
    "project_name": "{slug}",
    "status": "blocked",
    "task_type": "{task_type}",
    "description": "{description}",
    "effort": "{effort}"
  },
  "blocker_prompt": "{optional user description}",
  "plan_path": "{path to latest plan or null}",
  "analysis_mode": "blocker" | "holistic",
  "metadata_file_path": "specs/{NNN}_{SLUG}/.return-meta.json"
}
```

---

### Stage 6: Invoke Subagent

**CRITICAL**: You MUST use the **Agent** tool to spawn the subagent.

**Required Tool Invocation**:
```
Tool: Agent (NOT Skill, NOT Plan)
Parameters:
  - subagent_type: "spawn-agent"
  - prompt: [Include task_number, task_data, blocker_prompt, plan_path, metadata_file_path, session_id]
  - description: "Analyze blocker for task {N} and propose new tasks"
```

**DO NOT** use `Skill(spawn-agent)` - this will FAIL.

The subagent will:
- Load task context and plan
- Analyze the blocker and identify root cause
- Propose minimal new tasks with dependencies
- Write blocker analysis report
- Write `.spawn-return.json` with task definitions
- Return a brief text summary (NOT JSON)

---

### Stage 6b: Self-Execution Fallback

**CRITICAL**: If you performed the work above WITHOUT using the Agent tool (i.e., you read files,
wrote artifacts, or updated metadata directly instead of spawning a subagent), you MUST write a
`.return-meta.json` file now before proceeding to postflight. Use the schema from
`return-metadata-file.md` with the appropriate status value for this operation.

If you DID use the Agent tool, skip this stage -- the subagent already wrote the metadata.

---

## Postflight (ALWAYS EXECUTE)

The following stages MUST execute after work is complete, whether the work was done by a
subagent or inline (Stage 6b). Do NOT skip these stages for any reason.

### Stage 7: Read Return Metadata

Read the spawn return file:

```bash
spawn_file="specs/${padded_num}_${project_name}/.spawn-return.json"

if [ -f "$spawn_file" ] && jq empty "$spawn_file" 2>/dev/null; then
    new_tasks=$(jq -r '.new_tasks' "$spawn_file")
    task_count=$(jq '.new_tasks | length' "$spawn_file")

    if [ "$task_count" -eq 0 ]; then
        echo "Spawn cancelled: no tasks selected."
        # Cleanup and restore parent status if needed
        rm -f "specs/${padded_num}_${project_name}/.postflight-pending"
        rm -f "specs/${padded_num}_${project_name}/.spawn-return.json"
        exit 0
    fi

    dependency_order=$(jq -r '.dependency_order' "$spawn_file")
    analysis_summary=$(jq -r '.analysis_summary' "$spawn_file")
    report_path=$(jq -r '.report_path' "$spawn_file")
else
    echo "Error: Invalid or missing spawn return file"
    exit 1
fi
```

---

### Stage 8: Get Next Task Numbers

Bootstrap `specs/` first (belt-and-braces; `/spawn` requires a pre-existing parent task, so
`specs/` should already exist, but the call is idempotent and cheap — see
`context/standards/orchestrator-runtime-files.md`'s "Consumer Repo Setup"):
```bash
bash .claude/scripts/init-specs.sh
```

Get the next available task numbers from state.json:

```bash
next_num=$(jq -r '.next_project_number' specs/state.json)

# Calculate task numbers for each new task based on dependency_order
# First task gets next_num, second gets next_num+1, etc.
```

---

### Stage 9: Apply Topological Sort (Kahn's Algorithm)

The agent provides `dependency_order` which is already topologically sorted (foundational tasks first). Map internal indices to actual task numbers:

```bash
# Example: dependency_order = [0, 1] means task at index 0 is foundational
# If next_num = 242:
#   - Index 0 -> Task {N} (foundational)
#   - Index 1 -> Task {M} (depends on {N})

# Build index->task_number mapping
declare -A task_num_map
order_idx=0
for idx in $(echo "$dependency_order" | jq -r '.[]'); do
    task_num_map[$idx]=$((next_num + order_idx))
    order_idx=$((order_idx + 1))
done
```

---

### Stage 9.5: File Footprint Overlap Check (Component 4a)

Before finalizing any `dependencies` merges (Stage 11), run the shared overlap check across
`new_tasks[]`'s `file_scope` entries so two spawned tasks that touch the same files are never
left without a serializing edge. Every edge auto-added here is a SERIALIZATION edge (see
`.claude/context/patterns/dependency-edge-rationale.md`, not restated here):

```bash
# Pairwise check across all new_tasks using file-footprint-overlap.md's directory-prefix rule
# (.claude/context/patterns/file-footprint-overlap.md, referenced by path — not restated here).
# For each unordered pair (i, j) of new_tasks indices with no existing dependency edge between
# them (checking .new_tasks[i].dependencies and .new_tasks[j].dependencies), if their
# file_scope arrays overlap, auto-add an edge from the later index to the earlier one:
#   .new_tasks[later_idx].dependencies += [earlier_idx]
#   .new_tasks[later_idx].dependency_rationale[(earlier_idx|tostring)] = {"kind": "serialization"}
# This mutates the in-memory dependency data used by Stage 9's task_num_map and Stage 11's
# internal_deps resolution, so the auto-added edge (and its serialization rationale) flows
# through Kahn's ordering and into state.json like any agent-declared dependency.
```

**Never silent**: any edge added by this check must be included in the Stage 17 return summary
annotated "(auto: file overlap)", distinguishing it from dependencies the `spawn-agent` already
declared with explicit reasoning. An edge added here may later be dropped by Stage 9.7's
declined-proposal pruning contract if it names a declined index — that drop, and any resulting
cascade exclusion, is itself reported in the Stage 17 summary's own Decline line(s), keeping the
"never silent" property for a decline exactly as it already holds for an auto-add.

---

### Stage 9.6: Backlog Reconciliation Check (Component 4b)

Before Stage 11 writes anything, run the shared backlog matcher over `new_tasks[]` — Stage 9.5's
check above only compares the spawned tasks against EACH OTHER; this closes the gap against the
full OPEN+CLOSED backlog corpus already in the repository. Full contract:
`.claude/context/patterns/backlog-reconciliation.md` and the Multi-Task Creation Standard's
Component 4b — referenced by path, never restated here.

`file_scope` plumbing below is UNCHANGED — this call already builds a populated `file_scope` per
proposal.
```bash
proposals_json=$(jq -c '[.new_tasks[] | {
  id: (.title | ascii_downcase | gsub(" "; "_") | gsub("[^a-z0-9_]"; "")),
  title: .title, description: .description, file_scope: (.file_scope // [])
}]' "$spawn_file")
echo "$proposals_json" | bash .claude/scripts/audit-task-proposals.sh --proposals-file - \
  > "$WORKDIR/backlog-audit-${session_id}.json"
```
Capture as `backlog_audit_result` — this is the `--audit-verdict FILE` Stage 11 passes to each
task's own `state-write.sh` call. The `id` derivation above MUST produce the identical slug
Stage 11 computes for `task_slug` below, or `--audit-verdict` will not find a covering entry.
This raw matcher output is what gets recorded; the filtering step below only decides what the
Stage 17 summary itemizes, never what is persisted.

**The itemization rule is the Corroboration Bar**
(`context/patterns/backlog-reconciliation.md`'s "## The Corroboration Bar" section — cited by
section name, never restated here), never a bare non-`genuinely-new`/non-auto-`overlaps-open`
label check:
```bash
backlog_filtered=$(jq -c --argjson props "$proposals_json" '
  . as $line |
  ($props[] | select(.id == $line.proposal.id) | .file_scope // []) as $fs |
  ($line | .proposal.file_scope = $fs)
' "$WORKDIR/backlog-audit-${session_id}.json" | bash .claude/scripts/backlog-prompt-filter.sh)
```

**Never silent**: every verdict `backlog_filtered` marks `prompt: true` for (a Corroborated
verdict, or an Uncorroborated verdict promoted above `PROMPT_SEMANTIC_THRESHOLD`) is routed into
Stage 9.7's new proposal-review selection step below, folded into the corresponding option's
`description` so the operator sees the corroboration verdict at decision time rather than only
after the fact. It is ALSO still included in the Stage 17 return summary (same place the
Stage 9.5 auto-edge annotation already surfaces), naming its target record and, for
`covered-by-closed`, the discharging artifact's path — never auto-dropping a proposal on the
strength of a closed match. Render the weakly-corroborated and uncorroborated counts (summed
across `backlog_filtered`'s per-proposal `counts` objects) alongside the itemized findings, even
when nothing crosses the prompt bar — every verdict still exists in `backlog_audit_result`; this
step narrows only what is ITEMIZED.

---

### Stage 9.7: Proposal Review Selection (Component 4c)

Before Stage 10 creates any directory or Stage 11 writes any state, present `new_tasks[]` for
review — the selection step the other two task-proposal surfaces (`/review`'s `tier-selection.sh`
and `/fix-it`'s Step 7) already have and this one lacked. Declining a proposal here is a real
branch, not a formality: a declined proposal is pruned from the dependency graph below before
anything downstream runs.

**Build options** via the `## Option Rendering Helper` convention
(`context/standards/interactive-selection.md`): for each `new_tasks[]` entry at its (possibly
topologically reordered) index, `label` is the proposal's own `title` (word-boundary truncated at
the convention's named width, never a bare slice); `description` is a single-clause summary of
the proposal's `description`, with the Stage 9.6 corroboration verdict folded in when that
proposal's `backlog_filtered` entry marks `prompt: true` (e.g. `"Corroborated: overlaps-open
{record}"` or `"Weakly corroborated"`, per the Corroboration Bar's own verdict vocabulary) —
never a second rendering of the title itself.

```json
{
  "question": "Which of these proposed follow-up tasks should be created?",
  "header": "Review Proposals",
  "multiSelect": true,
  "options": [
    {"label": "{proposal_title, truncated}", "description": "{proposal_summary}[; {corroboration verdict}]"},
    ...
  ]
}
```

**Capacity routing**: `new_tasks[]` is a handful of follow-ups per blocker analysis, not dozens of
review findings, so this is a single `multiSelect` confirm at `N <= 4`, never the tiered
group/granularity/manual flow `tier-selection.sh` uses for review findings (Decisions #4 in the
authoring record for this stage: spawn already carries a per-proposal corroboration verdict a
group/granularity split has no analogue for, and the topological-ordering machinery below assumes
the full set is known before Stage 10 runs). Above 4 proposals, fall back to
`context/standards/interactive-selection.md`'s `## Threshold Guidelines` machinery (the triage
gate, then narrowing axis or packed calls) — reused by citation, never re-implemented as a
bespoke parallel of `tier-selection.sh`'s issue-specific tiers.

**Declined-proposal pruning contract** (a correctness requirement, not an implementation detail —
MUST run to completion before Stage 10 or Stage 11):

1. For each declined index `d`, remove `d` from `dependency_order` and never enter it into
   `task_num_map` (Stage 9's mapping) — a declined proposal gets no task number and no directory.
2. For each surviving proposal whose `dependencies` array names a declined index `d`: drop that
   edge from `dependencies`, and remove the matching `dependency_rationale[(d|tostring)]` key with
   it. This is the same shape Stage 9.5's auto-add uses, run in reverse.
3. **Cascading exclusion**: if dropping an edge under step 2 removes a dependency whose
   `dependency_rationale` kind is a genuine logical requirement (not Stage 9.5's own
   `"serialization"` auto-add, which only serializes file-overlapping work and implies no logical
   need), and the surviving proposal has no other surviving dependency satisfying that same need,
   exclude that surviving proposal too — treat it as declined and re-apply steps 1-2 for its own
   index. Repeat until no further exclusion is triggered (fixed point). This is the named
   alternative outcome: a surviving proposal whose remaining dependencies cannot be satisfied is
   excluded rather than created with a dangling or silently-dropped requirement.
4. Re-run Stage 9's `task_num_map` assignment over the pruned `dependency_order` so surviving
   indices still get contiguous task numbers starting at `next_num`.

**Never silent**: every declined (including cascade-excluded) proposal MUST be named in the
Stage 17 return summary, alongside the Stage 9.5 auto-edge annotations and the Stage 9.6
corroboration itemization — the "never silent" property that already covers auto-edges and
backlog findings extends to declines.

---

### Stage 10: Create New Task Directories

For each new task, create directory structure:

```bash
for idx in $(echo "$dependency_order" | jq -r '.[]'); do
    new_task_num=${task_num_map[$idx]}
    new_padded=$(printf "%03d" "$new_task_num")

    # Get task data from spawn return
    task_title=$(jq -r --argjson i "$idx" '.new_tasks[$i].title' "$spawn_file")
    task_slug=$(echo "$task_title" | tr '[:upper:]' '[:lower:]' | tr ' ' '_' | sed 's/[^a-z0-9_]//g')

    # Create directory with research artifact stub
    mkdir -p "specs/${new_padded}_${task_slug}/reports"

    # Copy spawn analysis as initial research for first task
    # (or create stub pointing to parent's spawn analysis)
done
```

---

### Stage 10.5: Creation-Time Route Estimate

```
Creation-Time Route Estimate: derive an entry-route estimate from the task description alone,
per `context/contracts/research-route-rubric.md`'s Creation-Time Estimate section, choosing
`verdict` from the three-member creation set (`implement_direct`, `light_plan`, `phased_plan`)
in `context/contracts/route-verdict.md`'s creation-time narrowing — or omitting the field
entirely when the description asserts a checkable fact about current code (the default: start
at research). When a value is chosen, record it through `state-write.sh
--route-verdict-creation=<json>` in the SAME call that creates the task entry; `needs_more_research`
and `divide` are refused at that write layer and must never be proposed here.
```

A spawned child already starts at `status: "researched"` (Stage 11 writes it that way below) —
this task's own report's Recommendation 5 established that a spawn child's first open question
is never "can it skip research," because it already has. The estimate here asks only whether the
child can skip straight to `implement_direct`, or to a specific plan tier (`light_plan` /
`phased_plan`), from its own already-written description — never whether to start at research,
which is not a live choice for a spawned child at all.

For each new task (same `dependency_order` iteration Stage 11 uses), apply the rubric's decision
rule to `task_desc` and capture the result into `entry_route_verdicts[$idx]` — a JSON object
string, or empty/absent for "no creation-time estimate; the child proceeds from `researched` as
usual":

```bash
declare -A entry_route_verdicts
for idx in $(echo "$dependency_order" | jq -r '.[]'); do
    task_desc=$(jq -r --argjson i "$idx" '.new_tasks[$i].description' "$spawn_file")
    # Judge $task_desc per the rubric's decision rule. If it asserts a checkable fact about
    # current code, leave entry_route_verdicts[$idx] unset. Otherwise, choose implement_direct /
    # light_plan / phased_plan by its own file-count/structure cues and set:
    # entry_route_verdicts[$idx]='{"verdict":"light_plan","rationale":"...","evidence":["..."]}'
done
```

---

### Stage 10.6: MilestoneAssignment

A spawned task inherits the blocked parent's milestone, because the milestone cannot close
without it. Apply **Mode B (Inherit)** of
`@.claude/context/patterns/milestone-assignment-pattern.md` — that file holds the inheritance
rule, its canonical read, and the fallback; none of it is restated here. This mirrors Stage 1's
existing Mode B topic inheritance exactly and **asks no question**.

Probe the store first and skip the whole stage silently on a store with no milestone layer. When
the parent is itself unplaced, take the pattern's own Mode C deterministic default rather than
leaving the child unasked.

For each new task (the same `dependency_order` iteration Stage 11 uses), capture the result into
`milestone_cells[$idx]` — the parent's milestone id plus its evidence line
(``inherits M{id} from blocked parent #{parent}``), or the recorded `none` disposition when Mode
C resolves that way.

---

### Stage 11: Update state.json with New Tasks

Insert new tasks in topological order (foundational first):

```bash
for idx in $(echo "$dependency_order" | jq -r '.[]'); do
    new_task_num=${task_num_map[$idx]}

    # Extract task fields
    task_title=$(jq -r --argjson i "$idx" '.new_tasks[$i].title' "$spawn_file")
    task_desc=$(jq -r --argjson i "$idx" '.new_tasks[$i].description' "$spawn_file")
    task_effort=$(jq -r --argjson i "$idx" '.new_tasks[$i].effort' "$spawn_file")
    task_lang=$(jq -r --argjson i "$idx" '.new_tasks[$i].task_type' "$spawn_file")
    internal_deps=$(jq -r --argjson i "$idx" '.new_tasks[$i].dependencies' "$spawn_file")
    internal_rationale=$(jq -c --argjson i "$idx" '.new_tasks[$i].dependency_rationale // {}' "$spawn_file")

    # Convert internal deps (index-keyed) to task numbers, and dependency_rationale's KEYS
    # (also index-keyed, from spawn-agent's per-index rationale table and Stage 9.5's auto-add)
    # to the same resolved task numbers, stringified -- the state.json field is keyed by
    # stringified predecessor task number, never by the internal index.
    resolved_deps="[]"
    resolved_rationale="{}"
    for dep_idx in $(echo "$internal_deps" | jq -r '.[]'); do
        dep_num=${task_num_map[$dep_idx]}
        resolved_deps=$(echo "$resolved_deps" | jq --argjson n "$dep_num" '. + [$n]')
        dep_entry=$(echo "$internal_rationale" | jq -c --arg k "$dep_idx" '.[$k] // empty')
        if [[ -n "$dep_entry" ]]; then
            resolved_rationale=$(echo "$resolved_rationale" | jq -c --arg k "$dep_num" --argjson v "$dep_entry" '. + {($k): $v}')
        fi
    done

    # Create task slug
    task_slug=$(echo "$task_title" | tr '[:upper:]' '[:lower:]' | tr ' ' '_' | sed 's/[^a-z0-9_]//g')

    # Stage 10.5's per-task creation-time estimate, passed only when non-empty -- never a
    # silent fallback, and never for needs_more_research/divide (refused at the write layer).
    rvc_args=()
    if [[ -n "${entry_route_verdicts[$idx]:-}" ]]; then
        rvc_args=(--route-verdict-creation="${entry_route_verdicts[$idx]}")
    fi

    # Stage 10.6's per-task inherited milestone, passed only when non-empty, following the same
    # omit-when-empty convention route_verdict and dependency_rationale already use in this
    # filter. The membership write is fused into the SAME state-write.sh call deliberately: one
    # jq filter under one mutex means task_ids never names a not-yet-existing task, which is
    # what validate-state.sh Check 13(a) protects.
    milestone_args=()
    if [[ -n "${milestone_cell_ids[$idx]:-}" ]]; then
        milestone_args+=(--argjson milestone_id "\"${milestone_cell_ids[$idx]}\"")
        # join the parent's own batch, or form a new one, per the pattern's "Join or form a
        # batch" subsection, which owns both join conditions and the description bound
        [[ -n "${milestone_cell_batch_indexes[$idx]:-}" ]] && \
            milestone_args+=(--argjson milestone_batch_index "${milestone_cell_batch_indexes[$idx]}")
        [[ -n "${milestone_cell_batch_descriptions[$idx]:-}" ]] && \
            milestone_args+=(--arg milestone_batch_description "${milestone_cell_batch_descriptions[$idx]}")
        milestone_membership_written="true"
    elif [[ -n "${milestone_cell_dispositions[$idx]:-}" ]]; then
        milestone_args+=(--argjson milestone_disposition "${milestone_cell_dispositions[$idx]}")
    fi

    # Add to state.json (inherit parent topic if available)
    bash .claude/scripts/state-write.sh \
      '.active_projects += [{
        "project_number": $num,
        "project_name": $name,
        "status": "researched",
        "task_type": $lang,
        "description": $desc,
        "effort": $effort,
        "parent_task": $parent,
        "topic": (if ($topic == "") then null else $topic end),
        "dependencies": $deps,
        "created": $ts,
        "last_updated": $ts,
        "artifacts": [{"type": "research", "path": $report, "summary": "Spawn analysis from parent task"}],
        "route_verdict": ($ARGS.named.route_verdict // null),
        "route_verdict_history": (if ($ARGS.named.route_verdict_history_entry // null) != null then [$ARGS.named.route_verdict_history_entry] else null end),
        "milestone_disposition": ($ARGS.named.milestone_disposition // null)
      } + (if ($rationale | length) > 0 then {"dependency_rationale": $rationale} else {} end)
        | if .topic == null then del(.topic) else . end
        | if .route_verdict == null then del(.route_verdict) else . end
        | if .route_verdict_history == null then del(.route_verdict_history) else . end
        | if .milestone_disposition == null then del(.milestone_disposition) else . end]
      | if ($ARGS.named.milestone_id // null) != null then
          .roadmap_milestones = [.roadmap_milestones[] | if .id == $ARGS.named.milestone_id then
            .batches = (if ($ARGS.named.milestone_batch_index // null) != null
                        then (.batches | to_entries | map(if .key == $ARGS.named.milestone_batch_index then (.value | .task_ids += [$num]) else .value end))
                        else .batches + [{"task_ids": [$num], "description": $ARGS.named.milestone_batch_description}] end)
          else . end]
        else . end' \
      --session-id "$session_id" \
      --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
      --argjson num "$new_task_num" \
      --arg name "$task_slug" \
      --arg desc "$task_desc" \
      --arg effort "$task_effort" \
      --arg lang "$task_lang" \
      --argjson deps "$resolved_deps" \
      --argjson rationale "$resolved_rationale" \
      --argjson parent "$task_number" \
      --arg topic "$parent_topic" \
      --arg report "$report_path" \
      --audit-verdict "$WORKDIR/backlog-audit-${session_id}.json" \
      "${rvc_args[@]}" \
      "${milestone_args[@]}"
done

# Update next_project_number
bash .claude/scripts/state-write.sh \
  '.next_project_number = $next' \
  --session-id "$session_id" \
  --argjson next "$((next_num + task_count))"
```

---

### Stage 12: (Removed — state.json is authoritative for task entries)

The state.json updates in Stage 11 already write all task data. TODO.md will be regenerated via generate-todo.sh in Stage 14b after all task writes complete.

---

### Stage 13: Update Parent Task Dependencies

Add new task numbers to parent task's dependencies in state.json. Every edge added here is
SEMANTIC (see `.claude/context/patterns/dependency-edge-rationale.md`, not restated here): the
parent task genuinely consumes each spawned child's resolution of the blocker that caused the
spawn in the first place — this is not a file-footprint coincidence.

```bash
# Build array of new task numbers, and a matching dependency_rationale object (every entry
# kind: semantic -- the parent consumes each child's resolution of the blocker that caused it
# to be spawned).
new_task_nums="[]"
new_rationale="{}"
for idx in $(echo "$dependency_order" | jq -r '.[]'); do
    child_num="${task_num_map[$idx]}"
    new_task_nums=$(echo "$new_task_nums" | jq --argjson n "$child_num" '. + [$n]')
    new_rationale=$(echo "$new_rationale" | jq --arg k "$child_num" \
      '. + {($k): {"kind": "semantic", "consumes": "resolution of the blocker this task spawned the child task to address"}}')
done

# Update parent task dependencies (use "| not" pattern for Issue #1132). dependency_rationale
# merges via `(. // {}) + $new_rationale` -- object `+` lets the right side win on a key
# collision, but $new_rationale recomputes the SAME {"kind":"semantic","consumes":...} value
# deterministically for a given child every time, so a repeated Stage 13 call (e.g. on retry)
# still converges to a byte-identical result.
bash .claude/scripts/state-write.sh \
  '(.active_projects[] | select(.project_number == $num)) |= (
     .dependencies = ((.dependencies // []) + $new_deps)
     | .dependency_rationale = ((.dependency_rationale // {}) + $new_rationale)
   )' \
  --session-id "$session_id" \
  --argjson new_deps "$new_task_nums" --argjson new_rationale "$new_rationale" --argjson num "$task_number"
```

---

### Stage 14: (Removed — state.json is authoritative for dependencies)

The state.json update in Stage 13 already writes the dependencies array. TODO.md will be regenerated via generate-todo.sh in Stage 14b after all task writes complete.

---

### Stage 14a: Assign Topics via manage-topics.sh (Non-Blocking)

For each new task created in Stage 11, assign the inherited `parent_topic` via `manage-topics.sh set`. The `set` subcommand updates both the task's `topic` field and the `active_topics` array atomically (must be called AFTER the task entry exists in state.json from Stage 11). `parent_topic` is non-empty by construction (either inherited from the parent or assigned via the Mode A universal fallback above); the `-n` guard below is defensive only:

```bash
# Call set for each new task (parent_topic already written to each task entry in Stage 11)
if [[ -n "$parent_topic" ]]; then
  for idx in $(echo "$dependency_order" | jq -r '.[]'); do
    new_task_num=${task_num_map[$idx]}
    bash .claude/scripts/manage-topics.sh set "$new_task_num" "$parent_topic" \
      2>/dev/null || echo "Warning: manage-topics.sh set failed for task $new_task_num (non-fatal)" >&2
  done
fi
```

---

### Stage 14b: Regenerate TODO.md (Non-Blocking)

After all state.json writes are complete (parent status blocked, new tasks, parent dependencies), regenerate the entire TODO.md from state.json. This single call replaces all direct TODO.md writes:

```bash
bash .claude/scripts/generate-todo.sh \
  2>/dev/null || echo "Note: Failed to regenerate TODO.md (non-fatal)" >&2
```

When at least one spawned task inherited a milestone (Stage 11 set
`milestone_membership_written`), regenerate the rendered roadmap too and resolve its own output
path for Stage 15's `stage_paths`. Resolve it via `roadmap_entries_output_path`, which honours
`roadmap_context.output_path`, never a hardcoded `specs/ROADMAP.md`. A spawn whose every child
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

---

### Stage 15: Git Commit

Apply targeted staging per `.claude/context/standards/git-staging-scope.md` — scope to the
parent task dir plus every newly spawned task dir, never a repo-wide add:

```bash
stage_paths=("specs/${padded_num}_${project_name}/" "specs/TODO.md" "specs/state.json")
for idx in $(echo "$dependency_order" | jq -r '.[]'); do
    new_task_num=${task_num_map[$idx]}
    new_padded=$(printf "%03d" "$new_task_num")
    task_title=$(jq -r --argjson i "$idx" '.new_tasks[$i].title' "$spawn_file")
    task_slug=$(echo "$task_title" | tr '[:upper:]' '[:lower:]' | tr ' ' '_' | sed 's/[^a-z0-9_]//g')
    stage_paths+=("specs/${new_padded}_${task_slug}/")
done
# Stage 14b's resolved roadmap output path, present only when a membership write occurred. This
# call passes no --task, so git-commit-scoped.sh's V10 containment guard is disabled and the
# added path cannot be dropped from the pathspec.
[[ -n "${roadmap_out:-}" ]] && stage_paths+=("$roadmap_out")
bash .claude/scripts/git-commit-scoped.sh \
  --message "task {N}: spawn {M} tasks to resolve blocker" \
  --session "${session_id}" \
  --honest-index-rows {N} \
  -- "${stage_paths[@]}"
```

Commit failure is non-blocking (log and continue).

---

### Stage 16: Cleanup

Follow `@.claude/context/patterns/skill-postflight-flow.md`'s Stage 9 (cleanup); this skill also
removes `.spawn-return.json`, which is spawn-specific and not folded into `skill_cleanup`. `/spawn`
has no `command-gate-out.sh`/CHECKPOINT 3 consumer of `.return-meta.json` downstream of this
skill, so `skill-spawn` owns that deletion itself, inline, rather than relying on a calling
command:

```bash
skill_cleanup "$padded_num" "$project_name"
rm -f "specs/${padded_num}_${project_name}/.spawn-return.json"
rm -f "specs/${padded_num}_${project_name}/.return-meta.json"
```

---

### Stage 17: Return Brief Summary

Return a brief text summary (NOT JSON). Example:

```
Spawned {M} tasks to unblock task {N}:
- Task #{X}: {title} (no dependencies)
- Task #{Y}: {title} (depends on #{X})
- Task #{Z}: {title} (depends on #{X} (auto: file overlap))
- Declined: "{declined_proposal_title}" (not created)
- Parent task #{N} now depends on: #{X}, #{Y}, #{Z}
- Status: Parent [BLOCKED], spawned tasks [RESEARCHED]
- Backlog Check: Task #{Y} — covered-by-closed (retry_backoff_race, specs/.../summaries/01-summary.md) — review before proceeding
- Next: /orchestrate {first_spawned_task_num}
```

**Decline line(s)**: every proposal Stage 9.7 declined or cascade-excluded MUST be named here —
"Declined: {title} (not created)" for an operator-declined proposal, and "Declined: {title}
(not created — depended on declined proposal {other_title})" for a cascade exclusion — the same
Non-Silence Obligation Stage 9.5's auto-edges and Stage 9.6's backlog findings already carry,
extended to declines.

Any dependency edge added by Stage 9.5's file-footprint overlap check MUST be annotated
"(auto: file overlap)" in this summary, distinguishing it from `spawn-agent`-declared
dependencies.

**Backlog Check line(s)**: Stage 9.6's `backlog_filtered`, for every spawned task whose result
carries `prompt: true` (a Corroborated verdict, or an Uncorroborated verdict promoted above
`PROMPT_SEMANTIC_THRESHOLD` — per `context/patterns/backlog-reconciliation.md`'s "## The
Corroboration Bar" section), is rendered here — one line per such finding, naming the target
record and (for `covered-by-closed`) the discharging artifact's path, never a bare archived
number. When the summed weakly-corroborated/uncorroborated counts from `backlog_filtered` are non-zero
but no finding crosses the prompt bar, render one additional count-only line instead of the
itemized findings — the Non-Silence Obligation is narrowed to which findings are ITEMIZED, not
to whether a non-zero count is disclosed. Omit this section entirely only when every spawned
task's result has zero findings of every strength (the common genuinely-new case) — never show
an empty "Backlog Check:" header.

---

## Error Handling

### Input Validation Errors
Return immediately with error message if task not found or status invalid.

### Spawn Return File Missing
If subagent didn't write spawn return file:
1. Keep status as "blocked"
2. Do not cleanup postflight marker
3. Report error to user

### Empty Task Selection (Cancelled Spawn)
If user selected no tasks in holistic mode:
1. `task_count` will be 0
2. Exit gracefully with informative message
3. Cleanup temporary files
4. Parent task remains `[BLOCKED]` (it still has the dependency intent)

### Invalid Dependency Graph
If dependency_order contains cycles or invalid indices:
1. Log error
2. Fall back to sequential ordering by index
3. Report warning to user

### Git Commit Failure
Non-blocking: Log failure but continue with success response.

### jq Parse Failure
If jq commands fail (Issue #1132):
1. Log error
2. Retry using "| not" pattern
3. See jq-escaping-workarounds.md

---

## MUST NOT (Postflight Boundary)

After the agent returns, this skill MUST NOT:

1. **Perform research or analysis** - Analysis is done by agent
2. **Make decisions about task breakdown** - Agent decides decomposition
3. **Write implementation files** - Only state files in specs/
4. **Modify files outside specs/** - All changes confined to specs/

The postflight phase is LIMITED TO:
- Reading agent spawn return file
- Creating task directories
- Updating state.json with new tasks
- Updating TODO.md with new task entries
- Updating parent task dependencies
- Git commit
- Cleanup of temp/marker files

Reference: @.claude/context/standards/postflight-tool-restrictions.md

---

## Return Format

This skill returns a **brief text summary** (NOT JSON). The structured data is processed internally.

Example successful return:
```
Spawned 2 tasks to unblock task {N}:
- Task #{M}: Create state validation utilities (no dependencies)
- Task #{P}: Implement recovery workflow (depends on #{M})
- Parent task #{N} now depends on: #{M}, #{P}
- Status: Parent [BLOCKED], spawned tasks [RESEARCHED]
- Next: /orchestrate {M}
```

Example partial return:
```
Spawn partially completed for task {N}:
- Blocker analyzed, 2 tasks proposed
- Task creation failed at Task #{P}
- Partial state may exist, run /task --sync to reconcile
```

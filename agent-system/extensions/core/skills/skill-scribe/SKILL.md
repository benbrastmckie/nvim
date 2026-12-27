---
name: skill-scribe
description: Run or report the per-task postflight documentation pass. Invoke for /scribe command.
allowed-tools: Agent, Bash, Read
---

# Scribe Skill

Direct-execution skill behind `/scribe`. Resolves which declared documentation layers
(`scripts/lib/doc-layers-lib.sh`'s registry) are due, then either dispatches `scribe-agent` to
reconcile them (`/scribe N`) or reports them read-only (`/scribe` with no argument).

**Not the mechanically anchored path.** The automatic, always-on pass is
`scripts/postflight-scribe-pass.sh`, called unguarded from both of a task's own completion
paths. This skill is the on-demand half: re-running that same decision by hand, or inspecting it
without running anything.

## Trigger Conditions

- `/scribe N` or `/scribe` is invoked.

## Execution Flow

### Mode A: `/scribe N` (run the pass for one task)

1. **Resolve the task.** Look up task `N` in `specs/state.json` via the shared lookup library
   (`task_lookup_entry`), never a hand-rolled `.active_projects[] | select(...)` filter:
   ```bash
   source .claude/scripts/lib/task-lookup-lib.sh
   task_data=$(task_lookup_entry "$N" specs/state.json)
   [ -n "$task_data" ] || { echo "Error: Task $N not found in state.json."; exit 0; }
   project_name=$(echo "$task_data" | jq -r '.project_name')
   padded_num=$(printf "%03d" "$N")
   task_dir="specs/${padded_num}_${project_name}"
   ```

2. **Resolve the due layers — carrier first, fresh recompute second.**
   ```bash
   pending_file="${task_dir}/.scribe-pending.json"
   if [ -f "$pending_file" ] && jq empty "$pending_file" 2>/dev/null; then
     due_layers_json=$(jq -c '.due_layers // []' "$pending_file")
     consumed_carrier="true"
   else
     consumed_carrier="false"
     changed_paths_json=$(jq -c '.modified_files // []' "${task_dir}/.return-meta.json" 2>/dev/null) || changed_paths_json="[]"
     source .claude/scripts/lib/doc-layers-lib.sh
     mapfile -t changed_paths < <(echo "$changed_paths_json" | jq -r '.[]')
     if [ "${#changed_paths[@]}" -gt 0 ]; then
       due_lines="$(doc_layers_resolve | doc_layers_match "${changed_paths[@]}")"
       due_layers_json=$(printf '%s\n' "$due_lines" | awk -F'\t' '{print $2"\t"$3}' | \
         jq -R -s -c '[split("\n")[] | select(length > 0) | split("\t") | {ext_name: .[0], layer_id: .[1]}]')
     else
       due_layers_json="[]"
     fi
   fi
   due_count=$(echo "$due_layers_json" | jq 'length')
   ```

3. **Nothing due**: report `"Task ${N}: no declared documentation layer is due."` and stop —
   dispatch nothing.

4. **At least one due layer**: consume the carrier if it supplied the list (`rm -f
   "$pending_file"` when `consumed_carrier=true`, mirroring
   `orchestrate-cycle-plan.sh`'s own `scribe-pass` consumption so the two consumers can never
   double-dispatch the same carrier), then dispatch `scribe-agent` directly:
   ```
   Tool: Agent
   Parameters:
     - subagent_type: "scribe-agent"
     - prompt: [task_number=N, task_dir={task_dir}, due_layers (ext_name:layer_id pairs, comma-
                joined, e.g. "core:readme-extension-md,core:docs-tree"); instruct it to re-resolve
                each pair fresh via doc_layers_resolve rather than trusting this list, per its own
                agent file]
     - description: "Scribe pass for task {N}"
   ```

5. **Report** the agent's own returned text verbatim as this skill's output.

### Mode B: `/scribe` (no argument — read-only report)

1. **Collect the working tree's own changed paths** — staged, unstaged, and untracked, since a
   report "against the working tree" (per the command's own contract) means uncommitted state,
   not a specific task's history:
   ```bash
   mapfile -t changed_paths < <(git status --porcelain | awk '{print $2}' | sort -u)
   ```
2. **Resolve and match**, identically to Mode A step 2's fresh-recompute branch:
   ```bash
   source .claude/scripts/lib/doc-layers-lib.sh
   due_lines="$(doc_layers_resolve | doc_layers_match "${changed_paths[@]}")"
   ```
3. **Report** one row per matched line — `ext_name:layer_id`, its `standard`, and (when present)
   its `lint`/`lint_tier` — or `"No declared documentation layer is stale against the working
   tree."` when `due_lines` is empty. Dispatch nothing; write nothing.

## MUST NOT (Postflight Boundary)

1. Write `aux_pending` or any multi-task runtime state — this skill runs entirely outside any
   `/orchestrate` batch invocation.
2. Touch the target task's own status, plan, or progress files.
3. Dispatch `scribe-agent` in Mode B, or for a Mode A task with zero due layers.
4. Consume (delete) `.scribe-pending.json` without having actually read its `due_layers` into
   the dispatch this same invocation makes.

## Output

- Mode A: the agent's own plain-text summary, or the one-line "nothing due" report.
- Mode B: the stale-layer table, or the one-line "nothing stale" report.

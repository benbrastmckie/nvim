#!/usr/bin/env bash
# dependency-liveness-lib.sh - Single sourced anchor for the dependency-liveness predicate: given
# a predecessor's status (or its absence), is the edge it names discharged, an ordinary live
# wait, or a permanent block? Two readers consume this exact classification so they cannot drift
# apart (docs/architecture/task-status-model.md's derived-BLOCKED section):
#   - orchestrate-cycle-plan.sh's compute_dependency_verdict() delegates its own per-predecessor
#     terminal/completed distinction to dependency_liveness_classify_status() below, keeping its
#     own batch-membership/dangling-edge logic (which has no analogue outside a live cycle) in
#     place untouched.
#   - generate-todo.sh renders the derived `[BLOCKED]` marker (overriding the marker at the print
#     site, never through format_status(), which has no fallback branch and exits 1 on anything
#     outside its closed enum) via dependency_liveness_check_task() below, which walks one task's
#     dependencies[] against specs/state.json alone -- generate-todo.sh has no batch, no
#     failed_tasks[] ephemeral array, and no in-flight cycle context, so it can only ever classify
#     from durable state.json content, never from a live cycle's own session-ephemeral signals.
#
# CLASSIFICATION (mirrors the existing classification exactly -- scripts/lib/task-classification-
# lib.sh's is_terminal_status() enum, completed|abandoned|expanded, is the terminal set both
# functions below are built from):
#   - A predecessor whose status is "completed" DISCHARGES the edge (not blocking).
#   - A predecessor NOT FOUND in .active_projects[] is treated as archived-and-completed (/todo
#     moves every terminal task OUT of active_projects into the sibling archive/state.json) and
#     likewise DISCHARGES the edge. This function never itself reads archive/state.json -- it is
#     deliberately cheap and state.json-only; a predecessor that is archived-but-NOT-terminal is
#     not a shape /todo ever produces, so this is not a gap in practice.
#   - A predecessor at a non-completed terminal status (abandoned|expanded) is the PERMANENT case:
#     this edge can never be discharged by further waiting.
#   - Any other status (not_started, researching, researched, planning, planned, implementing,
#     pr_ready, blocked, partial, hold) is an ORDINARY LIVE WAIT: the predecessor may yet reach
#     completed.
#
# NOT COVERED (deliberately, and not a gap): a live cycle's own session-ephemeral
# `failed_tasks[]` charge (a task charged failed this run for a reason that has not yet reached a
# terminal `status` write) is a DIFFERENT signal this library does not classify -- it exists only
# inside one cycle's own multi-task state file, which neither this library's callers' shared
# surface (specs/state.json) nor generate-todo.sh can see. orchestrate-cycle-plan.sh's own
# compute_dependency_verdict() checks that signal SEPARATELY (via its own failed_tasks_json
# lookup), after consulting this library for the status-only classification.
#
# Library conventions (follows scripts/lib/task-classification-lib.sh's and
# scripts/lib/phase-heading-patterns.sh's shape): sourced, never executed; no shell options set
# (no `set -e`/`set -u` -- a caller's own options apply); no `exit` anywhere in this file;
# internal-only helpers are not exported as a public naming convention (none needed here, both
# functions are self-contained). The current consumer list is found live via
# `grep -rl 'dependency-liveness-lib.sh' agent-system/extensions` (the same self-verifying
# consumer-discovery mechanism phase-heading-patterns.sh's and task-reference-patterns.sh's own
# header comments use).
#
# Usage: `source` this file, then call either function:
#   dependency_liveness_classify_status "<status-or-empty>"
#     Exit code: 0 = discharged (completed), 1 = ordinary live wait, 2 = permanent (non-completed
#     terminal). Pure function of its one argument -- no state.json read, no global write.
#   dependency_liveness_check_task <task_number> <state_file>
#     Walks the named task's dependencies[] against <state_file> and sets three globals:
#       DEPENDENCY_LIVENESS_BLOCKED      -- "true" if ANY dependency is still live or permanent
#                                            (i.e. not yet discharged); "false" if every
#                                            dependency is discharged (or dependencies[] is empty
#                                            or absent).
#       DEPENDENCY_LIVENESS_HOLDING_TASK   -- the first blocking predecessor's task number, or ""
#                                              when DEPENDENCY_LIVENESS_BLOCKED is "false".
#       DEPENDENCY_LIVENESS_HOLDING_STATUS -- that predecessor's own status string, or "" to
#                                              match.
#     "First" is file order within dependencies[] -- when more than one predecessor blocks, this
#     reports only the first; callers that need every blocking predecessor should call
#     dependency_liveness_classify_status() themselves over the full dependencies[] list.

dependency_liveness_classify_status() {
  local _dlc_status
  _dlc_status="$(echo "${1:-}" | tr '[:upper:]' '[:lower:]')"
  case "$_dlc_status" in
    ""|completed) return 0 ;;
    abandoned|expanded) return 2 ;;
    *) return 1 ;;
  esac
}

dependency_liveness_check_task() {
  local _dlt_t="$1" _dlt_state="$2" _dlt_deps _dlt_d _dlt_d_status
  DEPENDENCY_LIVENESS_BLOCKED=false
  DEPENDENCY_LIVENESS_HOLDING_TASK=""
  DEPENDENCY_LIVENESS_HOLDING_STATUS=""

  if [ ! -f "$_dlt_state" ] || ! command -v jq >/dev/null 2>&1; then
    return 0
  fi

  _dlt_deps=$(jq -r --arg n "$_dlt_t" \
    '.active_projects[]? | select((.project_number|tostring) == $n) | (.dependencies // [])[]? | tostring' \
    "$_dlt_state" 2>/dev/null)
  [ -z "$_dlt_deps" ] && return 0

  while IFS= read -r _dlt_d; do
    [ -z "$_dlt_d" ] && continue
    _dlt_d_status=$(jq -r --arg n "$_dlt_d" \
      '.active_projects[]? | select((.project_number|tostring) == $n) | .status // empty' \
      "$_dlt_state" 2>/dev/null)
    if dependency_liveness_classify_status "$_dlt_d_status"; then
      continue
    fi
    # shellcheck disable=SC2034  # exported globals, per this file's own documented contract:
    # consumed by every caller of dependency_liveness_check_task(), not used within this file.
    DEPENDENCY_LIVENESS_BLOCKED=true
    # shellcheck disable=SC2034  # exported global, same contract as above.
    DEPENDENCY_LIVENESS_HOLDING_TASK="$_dlt_d"
    # shellcheck disable=SC2034  # exported global, same contract as above.
    DEPENDENCY_LIVENESS_HOLDING_STATUS="$_dlt_d_status"
    return 0
  done <<< "$_dlt_deps"

  return 0
}

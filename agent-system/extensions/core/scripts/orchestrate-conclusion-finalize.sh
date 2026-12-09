#!/usr/bin/env bash
# orchestrate-conclusion-finalize.sh - The single executable copy of /orchestrate's Move 4
# finalization sequence: items 2, 3, 6, 7, 8, 9 of
# docs/architecture/orchestrate-state-machine.md's "## Consolidated Output and Exit-Status
# Resolution" numbered sequence, plus the `task-lock.sh queue-finish` archive call. This is the
# one fixed implementation of the `exit_status` precedence, the `.return-meta-multi` write, the
# residue check, session-release, queue-finish, and the `completed_tasks`-only `.dispatch/`
# removal -- skill-orchestrate/SKILL.md's Move 4 calls this script rather than composing any of
# that bash itself.
#
# THE FIDELITY HAZARD THIS CLOSES: an inline, hand-composed `exit_status` block is structurally
# prone to landing a partial three-branch precedence and relying on a trailing comment ("...
# plus the deferred_self_modifying/deferred_deploy_checkpoint non-terminal-residue checks -- see
# orchestrate-state-machine.md") to flag the gap. This script implements the COMPLETE precedence
# the state-machine document specifies (item 3's three branches, in the document's own order),
# as its one fixed, tested implementation, leaving nothing for a caller to finish.
#
# SOLE CALL SITE: skills/skill-orchestrate/SKILL.md's Move 4, immediately after the Batch Gate
# Stage launch, the Roadmap-Update Stage call, and the dispatch-watchdog reap, right before the
# lead renders the consolidated output (item 5, which stays lead-side -- see below). Sibling of
# orchestrate-conclusion-roadmap.sh and orchestrate-batch-gate.sh at the same Move 4/5 boundary;
# UNCONDITIONAL like the roadmap stage (exit_status resolution runs on every exit path, never
# gated the way the batch gate's `.implement_agents` trigger is).
#
# WHAT STAYS LEAD-SIDE, AND WHY (items 1, 4, 5 of the numbered sequence): item 5 is the
# consolidated-output template render, whose output must be HELD for Move 5 Step 6's sole
# emission site -- a script cannot hold output across Agent-tool turns, only a return value this
# invocation's own process can carry forward. Items 1 and 4 are the reporting narration that
# render feeds (which deferred-category each outstanding task renders under) -- inseparable from
# item 5 for the same reason. This script independently re-reads everything IT needs directly
# from `--state-file`, never depending on the lead to have passed anything in first (mirrors
# orchestrate-conclusion-roadmap.sh's own convention).
#
# Usage:
#   orchestrate-conclusion-finalize.sh --session SID --state-file PATH [--dry-run]
#
# --state-file PATH is the multi-task state file directly (mt_state_file), never specs/state.json
# -- modeled on orchestrate-conclusion-roadmap.sh's own contract. `completed_tasks` task
# directories are resolved through the sanctioned task-lookup helper
# (scripts/lib/task-lookup-lib.sh), never an ad hoc glob.
#
# --dry-run: computes and prints the same `exit_status` line, but performs no write, no removal,
# and no task-lock.sh call. The residue check still RUNS under --dry-run (it is read-only by its
# own nature -- `git status --porcelain`, never a mutation), but is never acted on either way.
#
# OUTPUT: `exit_status` (one of `implemented`/`partial`) is printed on stdout, exactly one line,
# for the caller to capture into its own `$exit_status` variable. Every other line this script
# writes goes to stderr.
#
# Exit codes:
#   0 - ran to completion (including --dry-run).
#   2 - usage error (missing/invalid arguments, --state-file not found or not valid JSON).
#
# Sets no shell options a caller inherits (this script runs as its own process, invoked by
# skill-orchestrate/SKILL.md's Move 4; it is never sourced).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=deploy-root-guard.sh
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1

# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"
# shellcheck disable=SC1091
source "${SCRIPT_DIR}/lib/task-classification-lib.sh"

usage() {
  cat <<'USAGE'
Usage: orchestrate-conclusion-finalize.sh --session SID --state-file PATH [--dry-run]
USAGE
}

session_id=""
state_file=""
dry_run="false"

while [ "$#" -gt 0 ]; do
  case "$1" in
    --session) session_id="${2:-}"; shift 2 ;;
    --state-file) state_file="${2:-}"; shift 2 ;;
    --dry-run) dry_run="true"; shift ;;
    --help|-h) usage; exit 0 ;;
    *)
      echo "ERROR: orchestrate-conclusion-finalize.sh: unrecognized argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [ -z "$session_id" ] || [ -z "$state_file" ]; then
  echo "ERROR: orchestrate-conclusion-finalize.sh: --session and --state-file are required" >&2
  usage >&2
  exit 2
fi

if [ ! -f "$state_file" ]; then
  echo "ERROR: orchestrate-conclusion-finalize.sh: --state-file not found: $state_file" >&2
  exit 2
fi

if ! jq -e . "$state_file" >/dev/null 2>&1; then
  echo "ERROR: orchestrate-conclusion-finalize.sh: --state-file is not valid JSON: $state_file" >&2
  exit 2
fi

is_live() { [ "$dry_run" != "true" ]; }

PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
if [ -z "$PROJECT_ROOT" ] || [ ! -d "$PROJECT_ROOT" ]; then
  echo "ERROR: orchestrate-conclusion-finalize.sh: could not resolve repo root" >&2
  exit 2
fi
SPECS_DIR="${PROJECT_ROOT}/specs"
STATE_JSON_PATH="${SPECS_DIR}/state.json"
TASK_LOCK_SCRIPT="${SCRIPT_DIR}/task-lock.sh"

# ─── Item 2: forward-progress invariant ────────────────────────────────────────────────────────
# true when task_numbers is non-empty and dispatch_start_ts is an empty object at loop exit --
# cause-agnostic, regardless of which defer_reason produced the zero-dispatch outcome.
forward_progress_violated=$(jq -r \
  'if (.task_numbers // [] | length) > 0 and (.dispatch_start_ts // {} | length) == 0 then true else false end' \
  "$state_file")

# ─── Item 3: exit_status, the COMPLETE three-branch precedence (the fidelity hazard this script
# closes -- see header) ─────────────────────────────────────────────────────────────────────────
failed_count=$(jq -r '.failed_tasks // [] | length' "$state_file")
deferred_self_modifying_json=$(jq -c '.deferred_self_modifying // []' "$state_file")
deferred_deploy_checkpoint_json=$(jq -c '.deferred_deploy_checkpoint // []' "$state_file")
deferred_deploy_checkpoint_count=$(echo "$deferred_deploy_checkpoint_json" | jq 'length')

# Every task named in deferred_self_modifying must have reached a TERMINAL state (per
# is_terminal_status, task-classification-lib.sh) by loop exit -- read FRESH from
# specs/state.json, never from mt_state_file's own current_statuses (which is a per-postflight
# snapshot, not necessarily the final word at loop exit). A task absent from specs/state.json
# entirely (should not happen in practice) is conservatively treated as non-terminal.
all_dsm_terminal="true"
dsm_count=$(echo "$deferred_self_modifying_json" | jq 'length')
if [ "$dsm_count" -gt 0 ]; then
  while IFS= read -r dsm_task; do
    [ -z "$dsm_task" ] && continue
    dsm_status=$(jq -r --argjson n "$dsm_task" \
      '.active_projects[] | select(.project_number == $n) | .status // ""' \
      "$STATE_JSON_PATH" 2>/dev/null) || dsm_status=""
    if ! is_terminal_status "$dsm_status"; then
      all_dsm_terminal="false"
    fi
  done < <(echo "$deferred_self_modifying_json" | jq -r '.[]')
fi

# NEVER consulted by this branch selection (item 3's own explicit constraint):
# verify_deploy_baseline_notices, detected_defects. Both are pure observation logs -- read
# nowhere in this precedence, by construction (not merely by omission).
if [ "$forward_progress_violated" = "true" ]; then
  exit_status="partial"
elif [ "$failed_count" -eq 0 ] && [ "$all_dsm_terminal" = "true" ] && [ "$deferred_deploy_checkpoint_count" -eq 0 ]; then
  exit_status="implemented"
else
  exit_status="partial"
fi

if is_live; then
  :
else
  echo "[orchestrate] [dry-run] would finalize session ${session_id} with exit_status=${exit_status} -- no write, no removal, no task-lock.sh call performed." >&2
fi

# ─── Item 6: specs/.orchestration/.return-meta-multi-${session_id}.json ────────────────────────
mt_return_meta_path="${SPECS_DIR}/.orchestration/.return-meta-multi-${session_id}.json"
if is_live; then
  mkdir -p "${SPECS_DIR}/.orchestration" 2>/dev/null || true
  completed_tasks_json=$(jq -c '.completed_tasks // []' "$state_file")
  failed_tasks_json=$(jq -c '.failed_tasks // []' "$state_file")
  defer_ledger_json=$(jq -c '.defer_ledger // []' "$state_file")
  idle_overlap_ledger_json=$(jq -c '.idle_overlap_ledger // []' "$state_file")
  detected_defects_json=$(jq -c '.detected_defects // []' "$state_file")
  verify_deploy_baseline_notices_json=$(jq -c '.verify_deploy_baseline_notices // []' "$state_file")
  batch_gate_json=$(jq -c '.batch_gate // null' "$state_file")
  cycles_used=$(jq -r '.cycles_used // 0' "$state_file")
  jq -n -c \
    --arg status "$exit_status" --arg sid "$session_id" \
    --argjson tasks_completed "$completed_tasks_json" \
    --argjson tasks_failed "$failed_tasks_json" \
    --argjson tasks_deferred_self_modifying "$deferred_self_modifying_json" \
    --argjson tasks_deferred_deploy_checkpoint "$deferred_deploy_checkpoint_json" \
    --argjson forward_progress_violated "$forward_progress_violated" \
    --argjson defer_ledger "$defer_ledger_json" \
    --argjson idle_overlap_ledger "$idle_overlap_ledger_json" \
    --argjson detected_defects "$detected_defects_json" \
    --argjson verify_deploy_baseline_notices "$verify_deploy_baseline_notices_json" \
    --argjson batch_gate "$batch_gate_json" \
    --argjson cycles_used "$cycles_used" \
    '{status: $status, session_id: $sid, metadata: {
        tasks_completed: $tasks_completed, tasks_failed: $tasks_failed,
        tasks_deferred_self_modifying: $tasks_deferred_self_modifying,
        tasks_deferred_deploy_checkpoint: $tasks_deferred_deploy_checkpoint,
        forward_progress_violated: $forward_progress_violated,
        defer_ledger: $defer_ledger, idle_overlap_ledger: $idle_overlap_ledger,
        detected_defects: $detected_defects,
        verify_deploy_baseline_notices: $verify_deploy_baseline_notices,
        batch_gate: $batch_gate, cycles_used: $cycles_used, multi_task_mode: true}}' \
    > "$mt_return_meta_path"
else
  echo "[orchestrate] [dry-run] would write ${mt_return_meta_path} -- no write performed." >&2
fi

# ─── Item 7: non-blocking residue check -- warns only, NEVER commits. Read-only by construction,
# so it runs identically under --dry-run (nothing to gate). ────────────────────────────────────
residue="$(cd "$PROJECT_ROOT" && git status --porcelain -- specs/ 2>/dev/null)" || residue=""
if [ -n "$residue" ]; then
  echo "[orchestrate] NOTE: specs/ residue detected after finalization (warn only, never committed by this script):" >&2
  echo "$residue" >&2
fi

# ─── Item 8: session-registry release -- unconditional regardless of exit_status, best-effort,
# non-blocking. ──────────────────────────────────────────────────────────────────────────────────
# ─── queue-finish: archives the queue record into specs/.orchestration/archive/, never `rm -f`.
if is_live; then
  bash "$TASK_LOCK_SCRIPT" session-release "$session_id" >/dev/null 2>&1 \
    || echo "[orchestrate] WARNING: session-release failed for session ${session_id} (non-blocking)" >&2
  bash "$TASK_LOCK_SCRIPT" queue-finish "$session_id" >/dev/null 2>&1 \
    || echo "[orchestrate] WARNING: queue-finish failed for session ${session_id} (non-blocking)" >&2
else
  echo "[orchestrate] [dry-run] would release the session registry and archive the queue record for session ${session_id} -- no task-lock.sh call performed." >&2
fi

# ─── Item 9: completed_tasks-only .dispatch/ removal -- NEVER failed_tasks, NEVER a
# still-non-terminal task (mirrors the asymmetry that per-dispatch context persists across a
# partial/timeout exit and is swept only at genuine full completion). Best-effort, non-blocking.
if is_live; then
  while IFS= read -r ctask; do
    [ -z "$ctask" ] && continue
    ctask_entry="$(task_lookup_entry "$ctask" "$STATE_JSON_PATH" 2>/dev/null)"
    ctask_project_name="$(echo "${ctask_entry:-}" | jq -r '.project_name // empty' 2>/dev/null)"
    if [ -z "$ctask_project_name" ]; then
      echo "[orchestrate] NOTE: could not resolve task #${ctask}'s project_name for .dispatch/ removal -- skipped (non-blocking)." >&2
      continue
    fi
    ctask_dir_rel="$(task_lookup_dir "$ctask" "$ctask_project_name" "$PROJECT_ROOT" 2>/dev/null)"
    rm -rf "${PROJECT_ROOT}/${ctask_dir_rel}/.dispatch" 2>/dev/null \
      || echo "[orchestrate] WARNING: could not remove .dispatch/ for completed task #${ctask} (non-blocking)" >&2
  done < <(jq -r '.completed_tasks // [] | .[]' "$state_file" 2>/dev/null)
else
  echo "[orchestrate] [dry-run] would remove .dispatch/ for every completed_tasks member -- no removal performed." >&2
fi

echo "$exit_status"
exit 0

#!/usr/bin/env bash
# orchestrate-admit-held-task.sh - Admit a held task for exactly one forced dispatch, through the
# current /orchestrate invocation's own multi-task state file, after the operator has answered
# the batched AskUserQuestion relay's "Admit for one dispatch" option.
#
# WHY THIS EXISTS: before this script, the only way to resume a held task was a hand-run
# privileged script invocation (`update-task-status.sh preflight <N> unhold`), which the operator
# had to type and run themselves outside the ordinary /orchestrate flow -- a standing interruption
# the operator's own NEW OPERATOR INTENT (recorded against this script's own originating design
# record) requires closing. This script closes it the cheap way: it writes ONLY
# `.force_phases_remaining[<task>]` on the current invocation's multi-task state file, modeled
# structurally on orchestrate-retract-blocked-phase.sh (single-purpose, resolution-and-dispatch
# only, delegates every actual state mutation to an existing, already-reviewed write path). The
# NEXT cycle's unmodified `force_phases_remaining` consumption logic in orchestrate-cycle-plan.sh
# (section (f), "Per-task force_phases consumption") then treats the admitted task exactly as if
# `--force-phases` had named its phase on the CLI for this one dispatch -- and because `status`
# itself is never written here, the task reverts to ordinary hold routing afterward with no new
# bookkeeping. See `docs/architecture/task-status-model.md` for the full design record this
# script implements one half of.
#
# MUST NOT (by design, not merely by omission): touch `forced_round_seeded` (that field's own
# seeding semantics are reserved for the CLI `--force-phases` flag path; this script's write is a
# deliberately DIFFERENT producer of the same `force_phases_remaining` queue, and leaving
# `forced_round_seeded` untouched is what makes a one-dispatch admission revert to ordinary hold
# routing the moment the seeded queue is consumed, rather than being mistaken for a CLI-forced
# run on the next cycle); write `status` (a hold's `status` value never changes on admission --
# that is the whole point: the hold is PRESERVED, not lifted); set `hold_until_condition` (a
# one-shot human admission and a standing machine-evaluated condition are two different
# mechanisms per this record's own Non-Goals -- conflating them here would silently widen that
# carve-out through the back door).
#
# Usage: orchestrate-admit-held-task.sh --task N --session SID [--dry-run]
#   --task N        Required. Bare non-negative integer task/project number.
#   --session SID   Required. sess_{timestamp}_{random} value -- used only to resolve the
#                   current invocation's own multi-task state file via
#                   runtime_mt_state_path(specs_dir, session_id); never written into any field.
#   --dry-run       Report what WOULD be written (the resolved phase and the target state file)
#                   without touching the multi-task state file at all.
#
# RESOLUTION: the task directory and project_name are resolved via
# scripts/lib/task-lookup-lib.sh (task_lookup_entry/task_lookup_dir), the same primitive
# orchestrate-retract-blocked-phase.sh already uses -- never by shelling out to task-lock.sh.
#
# PRECONDITION (self-checked, never trusted from the caller): the task's CURRENT persisted
# status in specs/state.json must be exactly "hold". A non-held task is refused loudly -- this
# script is an admission mechanism for a paused task, not a general force_phases_remaining
# seeder, and admitting a non-held task here would bypass every other routing decision this
# record's own acceptance text requires to stay intact.
#
# PHASE DERIVATION: the admitted phase is derived from the held task's own recorded
# `prior_status` (the status immediately before the hold was set -- see update-task-status.sh's
# preflight:hold write), through the SAME closed not_started/researched/planned-or-implementing/
# researching/planning mapping orchestrate-triage-classify.sh's own blocked-discharge arm already
# uses for an analogous "resume from a recorded prior status" case (not_started routes to
# "research", matching that arm's own research-first default -- this script carries no --effort
# flag of its own to route not_started to "plan" instead). An unrecognized or absent
# `prior_status` is refused loudly rather than defaulted -- this mirrors
# preflight:unhold's own prior_status refusal behaviour (never falling back to a default), which
# this script's write must not undermine by quietly guessing a phase for a malformed record.
#
# Exit codes:
#   0 - admitted (wrote force_phases_remaining[<task>] = ["<phase>"]), or (under --dry-run)
#       would have admitted.
#   1 - validation error: bad/missing arguments, the task is unresolvable, the task is not
#       currently "hold", or prior_status is absent/unrecognized.
#   2 - the multi-task state file could not be read/written (environment error).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=deploy-root-guard.sh
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
# shellcheck source=lib/task-lookup-lib.sh
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"
# shellcheck source=lib/runtime-file-patterns.sh
source "${SCRIPT_DIR}/lib/runtime-file-patterns.sh"

usage() {
  cat <<'EOF'
Usage: orchestrate-admit-held-task.sh --task N --session SID [--dry-run]

Admits a held task for exactly one forced dispatch by writing ONLY
force_phases_remaining[<task>] on the current invocation's own multi-task state file. Never
writes status, never touches forced_round_seeded, never sets hold_until_condition. Refuses a
task that is not currently "hold".
EOF
}

task_number=""
session_id=""
dry_run="false"

while [ $# -gt 0 ]; do
  case "$1" in
    --help|-h)
      usage
      exit 0
      ;;
    --task)
      task_number="${2:-}"
      shift 2
      ;;
    --session)
      session_id="${2:-}"
      shift 2
      ;;
    --dry-run)
      dry_run="true"
      shift
      ;;
    -*)
      echo "error: unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
    *)
      echo "error: unexpected positional argument: $1 (use --task N)" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [ -z "$task_number" ]; then
  echo "error: --task N is required" >&2
  usage >&2
  exit 1
fi
if ! [[ "$task_number" =~ ^[0-9]+$ ]]; then
  echo "error: --task must be a bare non-negative integer, got: $task_number" >&2
  exit 1
fi
if [ -z "$session_id" ]; then
  echo "error: --session SID is required" >&2
  usage >&2
  exit 1
fi

REPO_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
if [ -z "$REPO_ROOT" ] || [ ! -d "$REPO_ROOT" ]; then
  echo "error: could not resolve repo root" >&2
  exit 1
fi

STATE_FILE="${REPO_ROOT}/specs/state.json"
if [ ! -f "$STATE_FILE" ]; then
  echo "error: state file not found at $STATE_FILE" >&2
  exit 1
fi
if ! command -v jq >/dev/null 2>&1; then
  echo "error: jq is not available" >&2
  exit 1
fi

task_entry="$(task_lookup_entry "$task_number" "$STATE_FILE" 2>/dev/null)"
project_name="$(echo "${task_entry:-}" | jq -r '.project_name // empty' 2>/dev/null)"
if [ -z "$project_name" ]; then
  echo "error: task #${task_number} is unresolvable (no project_name found via task_lookup_entry against $STATE_FILE)" >&2
  exit 1
fi

current_status="$(echo "${task_entry:-}" | jq -r '.status // empty' 2>/dev/null)"
if [ "$current_status" != "hold" ]; then
  echo "error: task #${task_number} is not currently held (status='${current_status:-<empty>}') -- refusing to admit a non-held task. This script is an admission mechanism for a paused task only." >&2
  exit 1
fi

prior_status="$(echo "${task_entry:-}" | jq -r '.prior_status // empty' 2>/dev/null)"
if [ -z "$prior_status" ]; then
  echo "error: task #${task_number} has no recorded prior_status -- cannot derive which phase to admit it to; refusing rather than guessing a default. (mirrors preflight:unhold's own prior_status refusal behaviour)" >&2
  exit 1
fi

case "$prior_status" in
  not_started)              admitted_phase="research" ;;
  researched)               admitted_phase="plan" ;;
  planned|implementing)     admitted_phase="implement" ;;
  researching)              admitted_phase="research" ;;
  planning)                 admitted_phase="plan" ;;
  *)
    echo "error: task #${task_number}'s recorded prior_status '${prior_status}' is unrecognized -- cannot derive which phase to admit it to; refusing rather than guessing a default." >&2
    exit 1
    ;;
esac

mt_state_file="$(runtime_mt_state_path "${REPO_ROOT}/specs" "$session_id")"

if [ "$dry_run" = "true" ]; then
  echo "[orchestrate-admit-held-task] DRY-RUN: would admit task #${task_number} (project=${project_name}) to phase '${admitted_phase}' (derived from prior_status='${prior_status}') by writing force_phases_remaining[\"${task_number}\"] = [\"${admitted_phase}\"] on ${mt_state_file}" >&2
  exit 0
fi

mkdir -p "$(dirname "$mt_state_file")" 2>/dev/null || true
if [ ! -f "$mt_state_file" ]; then
  echo "{}" > "$mt_state_file"
fi
if ! jq empty "$mt_state_file" >/dev/null 2>&1; then
  echo "error: multi-task state file is not valid JSON: $mt_state_file" >&2
  exit 2
fi

# Single-field write: force_phases_remaining[<task>] only. Never touches forced_round_seeded,
# status, or hold_until_condition -- see this script's own header for why each is excluded.
if ! jq --arg t "$task_number" --argjson phase "$(jq -n --arg p "$admitted_phase" '[$p]')" \
    '.force_phases_remaining = (.force_phases_remaining // {}) | .force_phases_remaining[$t] = $phase' \
    "$mt_state_file" > "${mt_state_file}.tmp" 2>/dev/null; then
  echo "error: failed to write force_phases_remaining for task #${task_number} to $mt_state_file" >&2
  rm -f "${mt_state_file}.tmp" 2>/dev/null || true
  exit 2
fi
mv "${mt_state_file}.tmp" "$mt_state_file"

echo "[orchestrate-admit-held-task] admitted task #${task_number} (project=${project_name}) to phase '${admitted_phase}' (derived from prior_status='${prior_status}') for exactly one dispatch; the hold itself (status='hold') is unchanged and will resume ordinary hold routing once this one seeded phase is consumed." >&2
exit 0

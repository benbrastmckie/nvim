#!/usr/bin/env bash
# orchestrate-retract-blocked-phase.sh - Retract a [BLOCKED] phase heading to [NOT STARTED] for
# one named task, after its pending user question has been answered.
#
# WHY THIS EXISTS: answering a blocking AskUserQuestion clears the task from failed_tasks (see
# docs/architecture/orchestrate-state-machine.md's "What may be charged to failed_tasks, and by
# whom" section), but nothing on that answer-relay path retracts the [BLOCKED] phase heading an
# escalating dispatch wrote into the plan. phase_is_enterable() in
# scripts/lib/phase-heading-patterns.sh deliberately excludes [BLOCKED] from
# PHASE_STATUS_ENTERABLE_ALT, so a task that is correctly no longer in failed_tasks and is
# correctly re-dispatched still has no phase it can enter -- the exact gap an operator had to
# close by hand (flipping the heading to [NOT STARTED]) in the originating incident. This script
# is the single-purpose, independently testable fix for that half: it is resolution and dispatch
# only and performs NO heading write of its own -- the actual write is delegated to the existing
# sanctioned writer, update-phase-status.sh (which already accepts NOT_STARTED, validates the
# phase-number argument against the shared grammar, and carries the mechanized task-lock/
# session-registry heartbeat). Never add a second phase-heading writer here.
#
# Usage: orchestrate-retract-blocked-phase.sh --task N --session SID [--dry-run]
#   --task N        Required. Bare non-negative integer task/project number.
#   --session SID   Required. Forwarded to update-phase-status.sh's optional 5th positional
#                   argument (an assertion against the task's own holder.json, never required
#                   for the heading write itself -- see that script's own header).
#   --dry-run       Report what WOULD be retracted (which phase number(s)) without calling
#                   update-phase-status.sh and without touching the plan file at all.
#
# RESOLUTION: the task directory is resolved via scripts/lib/task-lookup-lib.sh
# (task_lookup_entry against specs/state.json for the project_name, then task_lookup_dir for the
# active-then-archive directory precedence) -- never by shelling out to task-lock.sh. The current
# plan file is resolved with the same `ls -1 "$TASK_DIR/plans/"*.md | sort -V | tail -1` idiom
# orchestrate-build-dispatch.sh already uses for "the newest plan version".
#
# MATCHING: every `### Phase N: {name} [BLOCKED]` heading in the resolved plan file is matched
# via scripts/lib/phase-heading-patterns.sh's own grammar (PHASE_HEADING_ERE plus the closed
# marker enum) and extract_phase_number -- never a hand-rolled heading regex. ALL matched
# headings are retracted, one update-phase-status.sh call per heading: when more than one phase
# is [BLOCKED] simultaneously, retracting every one of them is the only deterministic answer --
# guessing which single match to prefer (e.g. "the first in file order") is exactly the kind of
# silent, scope-narrowing guess this script must never make.
#
# Exit codes:
#   0 - retracted (or, under --dry-run, would have retracted) every matched [BLOCKED] heading, OR
#       no [BLOCKED] heading exists in the resolved plan file at all -- a no-op, loudly traced on
#       stderr, NEVER treated as an error and never silent.
#   1 - validation error: bad/missing arguments, the task is unresolvable (no project_name found
#       via task_lookup_entry), or no plan file exists under the resolved task directory.
#   2 - the write delegate (update-phase-status.sh) refused for at least one matched heading.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=deploy-root-guard.sh
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 1
# shellcheck source=lib/task-lookup-lib.sh
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"

usage() {
  cat <<'EOF'
Usage: orchestrate-retract-blocked-phase.sh --task N --session SID [--dry-run]

Retracts every [BLOCKED] phase heading in the named task's current plan file to [NOT STARTED],
delegating the actual write to update-phase-status.sh. A plan with no [BLOCKED] heading is a
loudly-traced no-op (exit 0), never an error.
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

task_entry="$(task_lookup_entry "$task_number" "$STATE_FILE" 2>/dev/null)"
project_name="$(echo "${task_entry:-}" | jq -r '.project_name // empty' 2>/dev/null)"
if [ -z "$project_name" ]; then
  echo "error: task #${task_number} is unresolvable (no project_name found via task_lookup_entry against $STATE_FILE)" >&2
  exit 1
fi

task_dir_rel="$(task_lookup_dir "$task_number" "$project_name" "$REPO_ROOT" 2>/dev/null)"
TASK_DIR="${REPO_ROOT}/${task_dir_rel}"
if [ ! -d "$TASK_DIR" ]; then
  echo "error: resolved task directory does not exist: $TASK_DIR" >&2
  exit 1
fi

plan_path=$(ls -1 "${TASK_DIR}/plans/"*.md 2>/dev/null | sort -V | tail -1) || plan_path=""
if [ -z "$plan_path" ] || [ ! -f "$plan_path" ]; then
  echo "error: no plan file found under ${TASK_DIR}/plans/" >&2
  exit 1
fi

# shellcheck source=lib/phase-heading-patterns.sh
source "${SCRIPT_DIR}/lib/phase-heading-patterns.sh"

# Locate every conforming [BLOCKED] heading, in file order. Never hand-roll a heading regex: this
# composes PHASE_HEADING_ERE (the canonical grammar) with the literal BLOCKED marker, both
# sourced from the shared library.
blocked_ere="${PHASE_HEADING_ERE}.*\\[BLOCKED\\][[:space:]]*\$"
mapfile -t blocked_lines < <(grep -nE "$blocked_ere" "$plan_path" 2>/dev/null)

if [ "${#blocked_lines[@]}" -eq 0 ]; then
  echo "[orchestrate-retract-blocked-phase] no-op: no [BLOCKED] phase heading found in ${plan_path} -- nothing to retract for task #${task_number}" >&2
  exit 0
fi

retract_failed=0
for entry in "${blocked_lines[@]}"; do
  linenum="${entry%%:*}"
  heading="${entry#*:}"
  phase_number="$(extract_phase_number "$heading")" || phase_number=""
  if [ -z "$phase_number" ]; then
    echo "[orchestrate-retract-blocked-phase] WARNING: line ${linenum} of ${plan_path} matched the [BLOCKED] scan but extract_phase_number could not parse a phase number from: ${heading}" >&2
    retract_failed=1
    continue
  fi
  if [ "$dry_run" = "true" ]; then
    echo "[orchestrate-retract-blocked-phase] DRY-RUN: would retract task #${task_number} phase ${phase_number} ([BLOCKED] -> [NOT STARTED]) at ${plan_path}:${linenum}" >&2
    continue
  fi
  if bash "${SCRIPT_DIR}/update-phase-status.sh" "$task_number" "$project_name" "$phase_number" NOT_STARTED "$session_id" >/dev/null; then
    echo "[orchestrate-retract-blocked-phase] retracted task #${task_number} phase ${phase_number} ([BLOCKED] -> [NOT STARTED])" >&2
  else
    echo "[orchestrate-retract-blocked-phase] ERROR: update-phase-status.sh refused to retract task #${task_number} phase ${phase_number}" >&2
    retract_failed=1
  fi
done

if [ "$retract_failed" -eq 1 ]; then
  exit 2
fi
exit 0

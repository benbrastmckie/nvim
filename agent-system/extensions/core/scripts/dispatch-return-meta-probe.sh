#!/usr/bin/env bash
# dispatch-return-meta-probe.sh - Read-only resolution probe answering "has this task's dispatch
# resolved at the expected dispatch_seq?" by reading .return-meta.json's own status/dispatch_seq
# fields through the canonical terminal-status vocabulary, never a hardcoded status list.
#
# WHY THIS SCRIPT EXISTS. The Idle-Notice Variant's term 2 (docs/architecture/orchestrate-state-
# machine.md) and orchestrate-dispatch-watchdog.sh's dispatch_resolved() both need the same
# question answered: did THIS dispatch (identified by its task number and the dispatch_seq minted
# for it) finish? Reading .orchestrator-handoff.json's own dispatch_seq cannot answer this
# universally -- a research dispatch never writes that file at all
# (agents/general-research-agent.md forbids it outright), so a handoff-only reader can only ever
# report "absent" for research, indistinguishable from "never happened." Every agent across
# research/plan/implement instead shares the "write .return-meta.json at Stage 0 as in_progress,
# rewrite it at the terminal stage immediately after the artifact" contract -- a richer, earlier,
# and universally-present signal. This script is the one sourced reader of that signal, consumed
# by both the lead's bounded re-check and the watchdog's dispatch_resolved().
#
# THE FIVE RESOLUTION VALUES (never a sixth, never conflated):
#   resolved      - .return-meta.json is present, its dispatch_seq matches the expected value,
#                   and its status is terminal per return-meta-status-vocabulary.sh's registry.
#   not_terminal  - file present, dispatch_seq matches, but status is not yet terminal (the
#                   in_progress case -- the dispatch has started but not finished this seq).
#   seq_stale     - file present, but its dispatch_seq does not match the expected value (a
#                   newer or older dispatch already overwrote it, or it has not caught up yet).
#   absent        - no .return-meta.json exists in the task directory at all.
#   unknown       - any other ambiguity: unresolvable task directory, unreadable/unparseable
#                   file, or a dispatch_seq/status field missing from an otherwise-present file.
#
# FAIL CLOSED THROUGHOUT: every ambiguous path above yields `unknown` or `absent`, never
# `resolved`. `resolved` is reachable from exactly one path: a present file, a matching
# dispatch_seq, and a status the shared vocabulary library recognizes as terminal.
#
# NEVER RE-DERIVED: the terminal-status vocabulary is sourced from
# lib/return-meta-status-vocabulary.sh (is_return_meta_terminal_status) -- this script does not
# inline or hardcode the status list. The task directory is resolved via lib/task-lookup-lib.sh
# (task_lookup_entry / task_lookup_dir), never a hand-rolled
# `jq '.active_projects[] | select(...)'` (lint-task-lookup-adoption.sh refuses that shape).
#
# Usage: dispatch-return-meta-probe.sh <task_number> --dispatch-seq N [--task-dir DIR]
#                                       [--repo-root DIR] [--json]
#   <task_number>     Required. Bare non-negative integer.
#   --dispatch-seq N  Required. The dispatch_seq minted for the dispatch being resolved. Bare
#                      non-negative integer.
#   --task-dir DIR    Use this task directory verbatim (absolute, or relative to the resolved
#                      repo root) instead of resolving it from state.json. A caller already
#                      holding TASK_DIR should always pass this.
#   --repo-root DIR   Override repo-root resolution (otherwise derived from this script's own
#                      location, two levels up, mirroring every other scripts/*.sh caller).
#   --json            Accepted for explicit-intent callers; output is already one compact JSON
#                      line on every path, so this flag changes nothing. Never required.
#
# Output: exactly one compact JSON line on stdout:
#   {task, dispatch_seq_expected, dispatch_seq_observed, status, resolution, evidence}
#   `dispatch_seq_observed` and `status` are omitted (not merely null) whenever
#   .return-meta.json could not be read or parsed. `evidence` is an array of short strings naming
#   which signal produced the resolution.
#
# Exit codes:
#   0 - a resolution was produced (resolutions, including `unknown`/`absent`, are DATA, not an
#       error -- mirrors dispatch-strand-probe.sh's own convention).
#   2 - usage error (missing/invalid <task_number> or --dispatch-seq, unknown flag) or a missing
#       required collaborator library alongside this script.
#
# Never mutates anything: no lock operation, no state.json write, no file touch.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
source "${SCRIPT_DIR}/lib/common.sh"
# shellcheck source=deploy-root-guard.sh
. "${SCRIPT_DIR}/deploy-root-guard.sh" || exit 2

if [ ! -f "${SCRIPT_DIR}/lib/task-lookup-lib.sh" ]; then
  echo "error: required collaborator lib/task-lookup-lib.sh not found alongside $0" >&2
  exit 2
fi
if [ ! -f "${SCRIPT_DIR}/lib/return-meta-status-vocabulary.sh" ]; then
  echo "error: required collaborator lib/return-meta-status-vocabulary.sh not found alongside $0" >&2
  exit 2
fi
# shellcheck source=lib/task-lookup-lib.sh
source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"
# shellcheck source=lib/return-meta-status-vocabulary.sh
source "${SCRIPT_DIR}/lib/return-meta-status-vocabulary.sh"

usage() {
  cat <<'EOF'
Usage: dispatch-return-meta-probe.sh <task_number> --dispatch-seq N [--task-dir DIR]
                                      [--repo-root DIR] [--json]

Read-only probe: answers "has this task's dispatch resolved at dispatch_seq N?" by reading
.return-meta.json's own status/dispatch_seq fields through the canonical terminal-status
vocabulary. Emits one compact JSON line on stdout, exit 0 for every resolution. Never mutates
anything.
EOF
}

task_number=""
dispatch_seq_expected=""
task_dir_arg=""
repo_root_arg=""

while [ $# -gt 0 ]; do
  case "$1" in
    --help|-h)
      usage
      exit 0
      ;;
    --dispatch-seq)
      dispatch_seq_expected="${2:-}"
      shift 2
      ;;
    --task-dir)
      task_dir_arg="${2:-}"
      shift 2
      ;;
    --repo-root)
      repo_root_arg="${2:-}"
      shift 2
      ;;
    --json)
      # No-op: output is already one compact JSON line on every path.
      shift
      ;;
    -*)
      echo "error: unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
    *)
      if [ -n "$task_number" ]; then
        echo "error: unexpected extra argument: $1" >&2
        exit 2
      fi
      task_number="$1"
      shift
      ;;
  esac
done

if [ -z "$task_number" ]; then
  echo "error: <task_number> is required" >&2
  usage >&2
  exit 2
fi
if ! [[ "$task_number" =~ ^[0-9]+$ ]]; then
  echo "error: <task_number> must be a bare non-negative integer, got: $task_number" >&2
  exit 2
fi
if [ -z "$dispatch_seq_expected" ]; then
  echo "error: --dispatch-seq is required" >&2
  usage >&2
  exit 2
fi
if ! [[ "$dispatch_seq_expected" =~ ^[0-9]+$ ]]; then
  echo "error: --dispatch-seq must be a bare non-negative integer, got: $dispatch_seq_expected" >&2
  exit 2
fi

if [ -n "$repo_root_arg" ]; then
  PROJECT_ROOT="$repo_root_arg"
else
  PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"
fi
if [ -z "$PROJECT_ROOT" ] || [ ! -d "$PROJECT_ROOT" ]; then
  echo "error: could not resolve repo root" >&2
  exit 2
fi

# --- Resolve the task directory --------------------------------------------------------------
if [ -n "$task_dir_arg" ]; then
  case "$task_dir_arg" in
    /*) TASK_DIR="$task_dir_arg" ;;
    *) TASK_DIR="$PROJECT_ROOT/$task_dir_arg" ;;
  esac
else
  STATE_FILE="$PROJECT_ROOT/specs/state.json"
  task_entry="$(task_lookup_entry "$task_number" "$STATE_FILE" 2>/dev/null)"
  project_name="$(echo "${task_entry:-}" | jq -r '.project_name // empty' 2>/dev/null)"
  if [ -z "$project_name" ]; then
    jq -nc --argjson task "$task_number" --argjson expected "$dispatch_seq_expected" \
      '{task: $task, dispatch_seq_expected: $expected, resolution: "unknown", evidence: ["task_dir_unresolved"]}'
    exit 0
  fi
  task_dir_rel="$(task_lookup_dir "$task_number" "$project_name" "$PROJECT_ROOT" 2>/dev/null)"
  TASK_DIR="$PROJECT_ROOT/$task_dir_rel"
fi

if [ ! -d "$TASK_DIR" ]; then
  jq -nc --argjson task "$task_number" --argjson expected "$dispatch_seq_expected" \
    '{task: $task, dispatch_seq_expected: $expected, resolution: "unknown", evidence: ["task_dir_missing"]}'
  exit 0
fi

RETURN_META="$TASK_DIR/.return-meta.json"
evidence=()
resolution="unknown"
dispatch_seq_observed=""
status_observed=""

if [ ! -f "$RETURN_META" ]; then
  resolution="absent"
  evidence+=("return_meta_absent")
elif ! jq -e . "$RETURN_META" >/dev/null 2>&1; then
  resolution="unknown"
  evidence+=("return_meta_unparseable")
else
  dispatch_seq_observed="$(jq -r '.dispatch_seq // empty' "$RETURN_META" 2>/dev/null)"
  status_observed="$(jq -r '.status // empty' "$RETURN_META" 2>/dev/null)"

  if [ -z "$dispatch_seq_observed" ]; then
    resolution="unknown"
    evidence+=("dispatch_seq_missing")
  elif ! [[ "$dispatch_seq_observed" =~ ^[0-9]+$ ]]; then
    resolution="unknown"
    evidence+=("dispatch_seq_unparseable")
  elif [ "$dispatch_seq_observed" != "$dispatch_seq_expected" ]; then
    resolution="seq_stale"
    evidence+=("dispatch_seq_mismatch")
  elif [ -z "$status_observed" ]; then
    resolution="unknown"
    evidence+=("status_missing")
  elif [ "$status_observed" = "in_progress" ]; then
    # "in_progress" is itself a member of the canonical vocabulary (it is the Stage-0 resting
    # value every agent writes BEFORE any substantive work), so it must be excluded from the
    # terminal test explicitly rather than relying on is_return_meta_terminal_status alone,
    # which (correctly, for its OWN validate-return-meta.sh Check 2 purpose of "is this a
    # recognized status value at all") treats in_progress as a valid member.
    resolution="not_terminal"
    evidence+=("status_not_terminal")
  elif is_return_meta_terminal_status "$status_observed"; then
    resolution="resolved"
    evidence+=("terminal_status_at_expected_seq")
  else
    # A status value the shared vocabulary does not recognize at all (a typo, or the forbidden
    # "completed" value) -- fail closed rather than guess.
    resolution="unknown"
    evidence+=("status_unrecognized")
  fi
fi

# --- Emit one compact JSON line ---------------------------------------------------------------
evidence_json="$(printf '%s\n' "${evidence[@]}" | jq -R . | jq -sc .)"
jq -nc \
  --argjson task "$task_number" \
  --argjson expected "$dispatch_seq_expected" \
  --arg observed "$dispatch_seq_observed" \
  --arg status "$status_observed" \
  --arg resolution "$resolution" \
  --argjson evidence "$evidence_json" \
  '{task: $task, dispatch_seq_expected: $expected}
   + (if $observed == "" then {} else {dispatch_seq_observed: ($observed | tonumber)} end)
   + (if $status == "" then {} else {status: $status} end)
   + {resolution: $resolution, evidence: $evidence}'

exit 0

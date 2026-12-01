#!/usr/bin/env bash
# orchestrate-check-dispatch-fresh.sh — Read-only consumption-time dispatch_seq freshness verdict.
#
# Purpose: dispatch_seq freshness was previously checked only on the RETURN side
# (orchestrate-cycle-postflight.sh's mtime/identity gates, orchestrate-recover-outcome.sh's
# dispatch_seq comparison). Nothing validated identity at dispatch CONSUMPTION time, so a
# dispatch whose task had already completed its entire lifecycle — loop guard counter already
# advanced, plan already closed, prior return-meta/handoff already recorded a newer dispatch_seq
# — remained perfectly deliverable and was delivered, relying on an output-path collision (not a
# contract) to stop itself. This script is the one place a receiving agent asks "is this
# dispatch still current?" before doing any work, per
# context/contracts/dispatch-freshness-precheck.md.
#
# Usage:
#   orchestrate-check-dispatch-fresh.sh <task_dir_abs> <own_dispatch_seq> <task_number>
#
# Two independent axes are evaluated; either axis alone can declare SUPERSEDED (an OR, not an
# AND):
#
#   Counter axis — compares <own_dispatch_seq> against the live
#   `.orchestrator-loop-guard`'s `dispatch_seq_counter` field, read via the existing read-only
#   `orchestrate-loop-guard-init.sh --seed <task_dir_abs>` primitive (never a re-implemented jq
#   read of the guard file directly):
#     own_dispatch_seq <  counter  -> SUPERSEDED (a newer dispatch has already been minted)
#     own_dispatch_seq == counter  -> fresh by this axis. This is what protects the stall/strand
#                                      re-prompt relay, which deliberately re-dispatches at the
#                                      SAME dispatch_seq without minting a new one — a legitimate
#                                      same-seq retry always reads back an EQUAL counter, never a
#                                      greater one, so strict `<` (not `<=`) never flags it.
#     own_dispatch_seq >  counter  -> INDETERMINATE (a flush/ordering anomaly, unobserved but
#                                      structurally possible). An absent/unreadable counter (a
#                                      missing or unparseable guard file) degrades to this same
#                                      INDETERMINATE treatment: loud WARN on stderr, fall through
#                                      to the status axis alone — never a silent pass and never an
#                                      abort on the counter axis's own say-so.
#
#   Status axis — reads the task's persisted status from specs/state.json
#   (`active_projects[] | select(.project_number == <task_number>) | .status`), evaluated
#   independently of the counter axis:
#     status in {completed, abandoned, expanded, hold} -> SUPERSEDED
#     any other status (including absent/unreadable)   -> fresh by this axis
#
# Combined verdict (exactly one line on stdout):
#   SUPERSEDED: <reason>     — either axis found supersession. Author no artifact, write no
#                              .return-meta.json, write no .orchestrator-handoff.json, make no
#                              status transition; write the sidecar instead. See
#                              context/contracts/dispatch-freshness-precheck.md.
#   INDETERMINATE: <reason>  — counter axis could not be evaluated (anomaly, missing, or
#                              unparseable guard file) and the status axis alone did not find
#                              supersession. Proceed normally; the anomaly is recorded, not acted
#                              on by this script.
#   FRESH                    — neither axis found supersession. Proceed normally.
#
# This script is strictly READ-ONLY: it performs no writes, no `mkdir -p`, and is safe to invoke
# under --dry-run. The exit code is 0 for all three verdicts — the verdict line on stdout is the
# payload, never the exit code. A nonzero exit is reserved for a usage error or an unavailable
# `jq`/`orchestrate-loop-guard-init.sh` dependency.
#
# Repo-root resolution: identical convention to lint-agent-contracts.sh and
# orchestrate-recover-outcome.sh — a `REPO_ROOT` environment override (for test fixtures whose
# scratch task directory is not nested under a real checkout's specs/), else `git rev-parse
# --show-toplevel` from this script's own location, else a script-relative fallback. Never
# derived from <task_dir_abs> itself, which may be an arbitrary scratch directory in a test.
#
# Exit codes:
#   0 - a verdict line was printed (FRESH, SUPERSEDED, or INDETERMINATE)
#   2 - usage error (wrong argument count, non-numeric own_dispatch_seq/task_number), or a
#       required dependency (jq, orchestrate-loop-guard-init.sh) is unavailable

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  echo "Usage: orchestrate-check-dispatch-fresh.sh <task_dir_abs> <own_dispatch_seq> <task_number>" >&2
}

if [ "$#" -ne 3 ]; then
  usage
  exit 2
fi

task_dir_abs="$1"
own_dispatch_seq="$2"
task_number="$3"

case "$own_dispatch_seq" in
  ''|*[!0-9]*)
    echo "ERROR: orchestrate-check-dispatch-fresh.sh: own_dispatch_seq '$own_dispatch_seq' is not a non-negative integer." >&2
    exit 2
    ;;
esac
case "$task_number" in
  ''|*[!0-9]*)
    echo "ERROR: orchestrate-check-dispatch-fresh.sh: task_number '$task_number' is not a non-negative integer." >&2
    exit 2
    ;;
esac

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: orchestrate-check-dispatch-fresh.sh: jq is not available." >&2
  exit 2
fi

# ── Repo-root resolution (REPO_ROOT env override first; see header) ────────────────────────────
REPO_ROOT="${REPO_ROOT:-}"
if [ -z "$REPO_ROOT" ]; then
  REPO_ROOT="$(git -C "$SCRIPT_DIR" rev-parse --show-toplevel 2>/dev/null || true)"
fi
if [ -z "$REPO_ROOT" ]; then
  REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
fi

LOOP_GUARD_INIT_CANDIDATES=(
  "$SCRIPT_DIR/orchestrate-loop-guard-init.sh"
  "$REPO_ROOT/.claude/scripts/orchestrate-loop-guard-init.sh"
  "$REPO_ROOT/agent-system/extensions/core/scripts/orchestrate-loop-guard-init.sh"
)
LOOP_GUARD_INIT=""
for _candidate in "${LOOP_GUARD_INIT_CANDIDATES[@]}"; do
  if [ -f "$_candidate" ]; then
    LOOP_GUARD_INIT="$_candidate"
    break
  fi
done
if [ -z "$LOOP_GUARD_INIT" ]; then
  echo "ERROR: orchestrate-check-dispatch-fresh.sh: orchestrate-loop-guard-init.sh not found at any of:" >&2
  for _candidate in "${LOOP_GUARD_INIT_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 2
fi

STATE_FILE="$REPO_ROOT/specs/state.json"

# ── Counter axis ─────────────────────────────────────────────────────────────────────────────
counter_json="$(bash "$LOOP_GUARD_INIT" --seed "$task_dir_abs" 2>/dev/null)" || counter_json=""
dispatch_seq_counter=""
if [ -n "$counter_json" ] && echo "$counter_json" | jq empty >/dev/null 2>&1; then
  dispatch_seq_counter="$(echo "$counter_json" | jq -r '.dispatch_seq_counter // empty' 2>/dev/null)"
  case "$dispatch_seq_counter" in ''|*[!0-9]*) dispatch_seq_counter="" ;; esac
fi

counter_axis="INDETERMINATE"
counter_reason=""
if [ -z "$dispatch_seq_counter" ]; then
  counter_reason="dispatch_seq_counter absent or unreadable from the loop guard"
  echo "WARN: orchestrate-check-dispatch-fresh.sh: $counter_reason for $task_dir_abs -- degrading to the status axis alone." >&2
elif [ "$own_dispatch_seq" -lt "$dispatch_seq_counter" ]; then
  counter_axis="SUPERSEDED"
  counter_reason="own_dispatch_seq=$own_dispatch_seq < dispatch_seq_counter=$dispatch_seq_counter"
elif [ "$own_dispatch_seq" -eq "$dispatch_seq_counter" ]; then
  counter_axis="FRESH"
else
  counter_reason="own_dispatch_seq=$own_dispatch_seq > dispatch_seq_counter=$dispatch_seq_counter (flush/ordering anomaly)"
  echo "WARN: orchestrate-check-dispatch-fresh.sh: $counter_reason for $task_dir_abs -- degrading to the status axis alone." >&2
fi

# ── Status axis (independent of the counter axis) ──────────────────────────────────────────────
persisted_status=""
if [ -f "$STATE_FILE" ] && jq empty "$STATE_FILE" >/dev/null 2>&1; then
  persisted_status="$(jq -r --argjson n "$task_number" \
    '[.active_projects[]? | select(.project_number == $n) | .status] | first // empty' \
    "$STATE_FILE" 2>/dev/null)"
fi

status_axis="FRESH"
status_reason=""
case "$persisted_status" in
  completed|abandoned|expanded|hold)
    status_axis="SUPERSEDED"
    status_reason="persisted status is '$persisted_status'"
    ;;
esac

# ── Combine: either axis alone suffices for SUPERSEDED ──────────────────────────────────────────
if [ "$status_axis" = "SUPERSEDED" ]; then
  echo "SUPERSEDED: $status_reason"
  exit 0
fi
if [ "$counter_axis" = "SUPERSEDED" ]; then
  echo "SUPERSEDED: $counter_reason"
  exit 0
fi
if [ "$counter_axis" = "INDETERMINATE" ]; then
  echo "INDETERMINATE: $counter_reason"
  exit 0
fi

echo "FRESH"
exit 0

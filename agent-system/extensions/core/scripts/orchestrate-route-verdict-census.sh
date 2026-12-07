#!/usr/bin/env bash
# orchestrate-route-verdict-census.sh - Tally route_verdict_history across specs/state.json
# and, when present, specs/archive/state.json, and report whether the needs_research fork's
# and --fast's plan-first routing row's removal condition is met.
#
# Why this exists: docs/architecture/orchestrate-state-machine.md's "The `--fast` Decision"
# section retains the plan-first default-triage row on a named removal condition — at least one
# research-round `implement_direct` route-verdict emission. Before this script, confirming that
# condition meant hand-running jq against specs/state.json and specs/archive/state.json and
# re-deriving which fields matter every time. This script is the one command that reads it.
#
# Output contract (plain text to stdout, stable field order, no JSON):
#   Route-verdict census (sources: specs/state.json[, specs/archive/state.json])
#   By verdict:
#     <verdict>: <count>
#     ...
#   By round:
#     <phase>: <count>
#     ...
#   Removal condition (>=1 research-round implement_direct emission): MET|NOT MET (observed count: <N>)
#
# "By verdict" and "By round" lines are sorted alphabetically by key for determinism. A `phase`
# value is read directly from each route_verdict_history entry (as written by state-write.sh --
# "research" or "plan"), never re-derived from the verdict's own closed-set membership, since a
# value such as `divide` is a legal member of both closed sets and cannot disambiguate its own
# round.
#
# Usage:
#   orchestrate-route-verdict-census.sh [STATE_FILE] [ARCHIVE_FILE]
#     STATE_FILE   defaults to $REPO_ROOT/specs/state.json
#     ARCHIVE_FILE defaults to $REPO_ROOT/specs/archive/state.json; read only if it exists --
#                  its absence is not an error, per the task's own "when present" phrasing.
#
# Exit codes:
#   0 - census completed and printed, whichever way the removal condition resolves (MET or
#       NOT MET is a successful outcome, not a failure)
#   2 - environment error: jq unavailable, STATE_FILE missing/unreadable/unparseable, or
#       ARCHIVE_FILE present but unreadable/unparseable
#
# Runs correctly from either tree with no environment override required (deploy-root-guard.sh's
# self-correcting path, same pattern as sync-manifest-scripts.sh / check-extension-docs.sh): a
# bare `bash orchestrate-route-verdict-census.sh` invoked from the agent-system source store
# resolves its own true repo root instead of being refused. An explicit REPO_ROOT override still
# short-circuits the guard entirely.

set -euo pipefail

# shellcheck disable=SC2034 # read by deploy-root-guard.sh when sourced on the next line, not by this file itself
DEPLOY_ROOT_GUARD_SELF_CORRECT=1
[[ -n "${REPO_ROOT:-}" ]] || . "$(dirname "${BASH_SOURCE[0]}")/deploy-root-guard.sh" || exit 1
REPO_ROOT="${REPO_ROOT:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- Shared route-verdict vocabulary library (deploy-tree-first / source-store-fallback) ---
# Sourced rather than hardcoding either closed set -- see that file's own header for why
# "route verdict" must never be confused with the other three senses of "verdict" in this
# codebase.
ROUTE_VERDICT_LIB_CANDIDATES=(
  "$SCRIPT_DIR/lib/route-verdict-vocabulary.sh"
  "$SCRIPT_DIR/../../.claude/scripts/lib/route-verdict-vocabulary.sh"
)
ROUTE_VERDICT_LIB=""
for _candidate in "${ROUTE_VERDICT_LIB_CANDIDATES[@]}"; do
  if [[ -f "$_candidate" ]]; then
    ROUTE_VERDICT_LIB="$_candidate"
    break
  fi
done
if [[ -z "$ROUTE_VERDICT_LIB" ]]; then
  echo "ERROR: orchestrate-route-verdict-census.sh: shared library route-verdict-vocabulary.sh not found at any of:" >&2
  for _candidate in "${ROUTE_VERDICT_LIB_CANDIDATES[@]}"; do
    echo "  $_candidate" >&2
  done
  exit 2
fi
unset _candidate ROUTE_VERDICT_LIB_CANDIDATES
# shellcheck disable=SC1090
. "$ROUTE_VERDICT_LIB"

command -v jq >/dev/null 2>&1 || {
  echo "ERROR: orchestrate-route-verdict-census.sh: jq is not available; cannot run the census." >&2
  exit 2
}

# The removal condition hinges on "implement_direct" remaining a research-round value. Guard
# against silent vocabulary drift instead of hardcoding that assumption with no check.
if ! is_route_verdict_research_value "implement_direct"; then
  echo "ERROR: orchestrate-route-verdict-census.sh: 'implement_direct' is no longer a research-round value in route-verdict-vocabulary.sh; the removal condition this script checks needs re-deriving against the current closed sets." >&2
  exit 2
fi

STATE_FILE="${1:-$REPO_ROOT/specs/state.json}"
ARCHIVE_FILE="${2:-$REPO_ROOT/specs/archive/state.json}"

if [[ ! -f "$STATE_FILE" ]]; then
  echo "ERROR: orchestrate-route-verdict-census.sh: state file not found: $STATE_FILE" >&2
  exit 2
fi
if ! jq -e . "$STATE_FILE" >/dev/null 2>&1; then
  echo "ERROR: orchestrate-route-verdict-census.sh: state file is not valid JSON: $STATE_FILE" >&2
  exit 2
fi

# Large state.json files exceed the command-line argument-length limit when passed via
# --argjson/command substitution; --slurpfile reads directly from the file path instead, with
# no such limit.
SOURCES_LABEL="specs/state.json"
ARCHIVE_TMP=""
if [[ -f "$ARCHIVE_FILE" ]]; then
  if ! jq -e . "$ARCHIVE_FILE" >/dev/null 2>&1; then
    echo "ERROR: orchestrate-route-verdict-census.sh: archive state file is not valid JSON: $ARCHIVE_FILE" >&2
    exit 2
  fi
  SOURCES_LABEL="specs/state.json, specs/archive/state.json"
  ARCHIVE_SLURP_PATH="$ARCHIVE_FILE"
else
  ARCHIVE_TMP="$(mktemp)"
  echo '{}' > "$ARCHIVE_TMP"
  ARCHIVE_SLURP_PATH="$ARCHIVE_TMP"
fi
trap '[[ -n "$ARCHIVE_TMP" ]] && rm -f "$ARCHIVE_TMP"' EXIT

CENSUS_JSON="$(jq -n \
  --slurpfile state "$STATE_FILE" \
  --slurpfile archive "$ARCHIVE_SLURP_PATH" \
  '
  ($state[0]) as $state
  | ($archive[0]) as $archive
  | (
    ($state.active_projects // [])
    + ($archive.archived_projects // [])
    + ($archive.completed_projects // [])
  ) as $all_projects
  |
  ($all_projects | map(.route_verdict_history // []) | add // []) as $all_entries
  |
  {
    by_verdict: ($all_entries | group_by(.verdict) | map({key: .[0].verdict, count: length}) | sort_by(.key)),
    by_round: ($all_entries | group_by(.phase) | map({key: .[0].phase, count: length}) | sort_by(.key)),
    research_implement_direct_count: ($all_entries | map(select(.phase == "research" and .verdict == "implement_direct")) | length),
    total_entries: ($all_entries | length)
  }
  ')"

echo "Route-verdict census (sources: ${SOURCES_LABEL})"
echo "By verdict:"
jq -r '.by_verdict[] | "  \(.key): \(.count)"' <<< "$CENSUS_JSON"
echo "By round:"
jq -r '.by_round[] | "  \(.key): \(.count)"' <<< "$CENSUS_JSON"

met_count="$(jq -r '.research_implement_direct_count' <<< "$CENSUS_JSON")"
if [[ "$met_count" -ge 1 ]]; then
  verdict_label="MET"
else
  verdict_label="NOT MET"
fi
echo "Removal condition (>=1 research-round implement_direct emission): ${verdict_label} (observed count: ${met_count})"

exit 0

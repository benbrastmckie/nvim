#!/usr/bin/env bash
# report-battery-census.sh - Reads one or all battery-entry census files written by
# scripts/lib/deploy-baseline-lib.sh's deploy_findings_census_record (see that function's own
# header for the row schema) and reports the invocation census deliverable: entries total,
# entries per site, each entry's depth and wall clock, aggregate battery-seconds, and the
# spawn-delta range. This is the number no existing probe emits (measure-gate-costs.sh,
# suite-cost-hints.txt, run-all.sh --timings all measure wall clock per suite or per gate; none
# emits a spawn count or a battery-entry count).
#
# Usage:
#   report-battery-census.sh [CENSUS_FILE...] [--census-dir DIR] [-h|--help]
#
#   CENSUS_FILE...   One or more explicit census JSONL file paths to read. When given, these are
#                     read instead of the directory scan below.
#   --census-dir DIR  Scan DIR for every *.jsonl file (default:
#                      <repo_root>/specs/.orchestration/census, resolved via
#                      `git rev-parse --show-toplevel` from this script's own location).
#
# Malformed lines are tolerated and counted separately rather than aborting the report -- this
# mirrors deploy_findings_census_record's own fail-open posture: a census reader must never be
# the thing that turns a partially-written row into a hard failure.
#
# Exit codes:
#   0 - always, including when zero census files are found or all are empty. This is a reporting
#       tool, never a gate.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

usage() {
  cat <<'USAGE'
Usage: report-battery-census.sh [CENSUS_FILE...] [--census-dir DIR] [-h|--help]
USAGE
}

declare -a EXPLICIT_FILES=()
CENSUS_DIR=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --census-dir) CENSUS_DIR="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    --) shift; while [ "$#" -gt 0 ]; do EXPLICIT_FILES+=("$1"); shift; done ;;
    -*)
      echo "ERROR: report-battery-census.sh: unrecognized argument: $1" >&2
      usage >&2
      exit 2
      ;;
    *) EXPLICIT_FILES+=("$1"); shift ;;
  esac
done

declare -a CENSUS_FILES=()
if [ "${#EXPLICIT_FILES[@]}" -gt 0 ]; then
  CENSUS_FILES=("${EXPLICIT_FILES[@]}")
else
  if [ -z "$CENSUS_DIR" ]; then
    _rbc_repo_root="$(cd "$SCRIPT_DIR" && git rev-parse --show-toplevel 2>/dev/null)" || _rbc_repo_root=""
    if [ -n "$_rbc_repo_root" ]; then
      CENSUS_DIR="${_rbc_repo_root}/specs/.orchestration/census"
    fi
  fi
  if [ -n "$CENSUS_DIR" ] && [ -d "$CENSUS_DIR" ]; then
    while IFS= read -r _rbc_f; do
      [ -n "$_rbc_f" ] && CENSUS_FILES+=("$_rbc_f")
    done < <(find "$CENSUS_DIR" -maxdepth 1 -type f -name '*.jsonl' 2>/dev/null | sort)
  fi
fi

if [ "${#CENSUS_FILES[@]}" -eq 0 ]; then
  echo "report-battery-census.sh: no census file found (searched: ${CENSUS_DIR:-<none resolved>})."
  echo "report-battery-census.sh: entries total: 0"
  exit 0
fi

TOTAL_ENTRIES=0
MALFORMED_LINES=0
TOTAL_WALL_MS=0
SPAWN_MIN=""
SPAWN_MAX=""
declare -A SITE_COUNT=()
declare -A SITE_WALL_MS=()

for _rbc_file in "${CENSUS_FILES[@]}"; do
  [ -f "$_rbc_file" ] || continue
  while IFS= read -r _rbc_line; do
    [ -z "$_rbc_line" ] && continue
    _rbc_row="$(printf '%s' "$_rbc_line" | jq -c '.' 2>/dev/null)" || _rbc_row=""
    if [ -z "$_rbc_row" ]; then
      MALFORMED_LINES=$((MALFORMED_LINES + 1))
      continue
    fi
    _rbc_site="$(printf '%s' "$_rbc_row" | jq -r '.site // "unknown"' 2>/dev/null)"
    _rbc_depth="$(printf '%s' "$_rbc_row" | jq -r '.depth // "unknown"' 2>/dev/null)"
    _rbc_wall_ms="$(printf '%s' "$_rbc_row" | jq -r '.wall_ms // 0' 2>/dev/null)"
    _rbc_spawn_delta="$(printf '%s' "$_rbc_row" | jq -r '.spawn_delta // 0' 2>/dev/null)"
    case "$_rbc_wall_ms" in ''|*[!0-9]*) _rbc_wall_ms=0 ;; esac
    case "$_rbc_spawn_delta" in ''|*[!0-9-]*) _rbc_spawn_delta=0 ;; esac

    TOTAL_ENTRIES=$((TOTAL_ENTRIES + 1))
    TOTAL_WALL_MS=$((TOTAL_WALL_MS + _rbc_wall_ms))
    SITE_COUNT["$_rbc_site"]=$(( ${SITE_COUNT["$_rbc_site"]:-0} + 1 ))
    SITE_WALL_MS["$_rbc_site"]=$(( ${SITE_WALL_MS["$_rbc_site"]:-0} + _rbc_wall_ms ))

    if [ -z "$SPAWN_MIN" ] || [ "$_rbc_spawn_delta" -lt "$SPAWN_MIN" ]; then SPAWN_MIN="$_rbc_spawn_delta"; fi
    if [ -z "$SPAWN_MAX" ] || [ "$_rbc_spawn_delta" -gt "$SPAWN_MAX" ]; then SPAWN_MAX="$_rbc_spawn_delta"; fi

    printf '  entry: site=%s depth=%s gate_selection=%s wall_ms=%s spawn_delta=%s loadavg=%s ts=%s\n' \
      "$_rbc_site" "$_rbc_depth" \
      "$(printf '%s' "$_rbc_row" | jq -r '.gate_selection // "unknown"' 2>/dev/null)" \
      "$_rbc_wall_ms" "$_rbc_spawn_delta" \
      "$(printf '%s' "$_rbc_row" | jq -r '.loadavg // ""' 2>/dev/null)" \
      "$(printf '%s' "$_rbc_row" | jq -r '.ts // ""' 2>/dev/null)"
  done < "$_rbc_file"
done

echo "report-battery-census.sh: files read: ${#CENSUS_FILES[@]}"
echo "report-battery-census.sh: entries total: ${TOTAL_ENTRIES}"
echo "report-battery-census.sh: malformed lines (tolerated, counted, not aborted on): ${MALFORMED_LINES}"
echo "report-battery-census.sh: entries per site:"
for _rbc_s in "${!SITE_COUNT[@]}"; do
  echo "    ${_rbc_s}: count=${SITE_COUNT[$_rbc_s]} wall_ms=${SITE_WALL_MS[$_rbc_s]}"
done
echo "report-battery-census.sh: aggregate battery-seconds: $(( TOTAL_WALL_MS / 1000 )) (${TOTAL_WALL_MS} ms)"
echo "report-battery-census.sh: spawn_delta range (SYSTEM-WIDE counter, never this invocation's own attributable spawn count): min=${SPAWN_MIN:-n/a} max=${SPAWN_MAX:-n/a}"

exit 0

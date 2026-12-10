#!/usr/bin/env bash
# solver-offload-ledger.sh - A thin read-and-annotate layer over solver-offload-runstate-lib.sh's
# existing, durable, per-machine run.json records. NOT a second logging mechanism: every field
# this ledger reports except cost_usd and local_load_signal is already written by runstate's own
# open/mark/close calls. This script only joins the price table against a run's own
# server_type/location/opened_at/closed_at, and renders a one-row-per-run view.
#
# Usage:
#   solver-offload-ledger.sh record-cost <run_id>
#   solver-offload-ledger.sh record-load <run_id> [<bytes_available>]
#   solver-offload-ledger.sh record-candidate <target> <estimate_low_usd> <estimate_high_usd> <reason>
#   solver-offload-ledger.sh view [--target NAME]
#
# record-cost      reads the run's own server_type/location/opened_at/closed_at, looks up the
#                  price table (via cost_lookup_shape), computes the billed-hour cost, and
#                  writes it back via runstate_record_cost -- along with the price entry's own
#                  read_at and whether it was stale at computation time.
# record-load      writes a one-shot load signal via runstate_record_load. With
#                  <bytes_available> given, records it as a manual value (e.g. backfilling a
#                  run that predates the automatic provision-time capture in
#                  solver-offload-run.sh). Without it, reads /proc/meminfo's MemAvailable RIGHT
#                  NOW and says so explicitly -- this is NOT the same as a value captured live
#                  at the run's own provision time, and the source field states that plainly
#                  rather than implying otherwise.
# record-candidate writes a CANDIDATE record for a run that did NOT happen: no provider, no
#                  network call, no resource of any kind -- just the target name, the estimated
#                  cost range that would have applied, and a reason, with a `candidate: true`
#                  marker so `view` never mistakes it for an open or closed run. Parallel to but
#                  structurally distinct from record-cost/record-load (which both require an
#                  EXISTING run.json from runstate_open); record-candidate creates its own
#                  minimal record directly, because the run it describes never opened one.
# view             renders every run as a ledger row: run_id, target, server_type/location,
#                  wall seconds, cost, load signal, and STALE wherever the price entry behind
#                  the cost is stale, or CANDIDATE for a record-candidate row (never OPEN, even
#                  though its closed_at is null, since it never opened a run to close). --target
#                  NAME restricts to runs whose target matches NAME.
#
# Exit codes: 0 success; 1 a run/record/price lookup failed; 2 usage/environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-runstate-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-cost-lib.sh"

usage() {
  cat <<'EOF'
Usage: solver-offload-ledger.sh record-cost <run_id>
       solver-offload-ledger.sh record-load <run_id> [<bytes_available>]
       solver-offload-ledger.sh record-candidate <target> <estimate_low_usd> <estimate_high_usd> <reason>
       solver-offload-ledger.sh view [--target NAME]
EOF
}

cmd="${1:-}"
[ -n "$cmd" ] || { usage >&2; exit 2; }
shift || true

cmd_record_cost() {
  local run_id="$1"
  local file provider server_type location opened_at closed_at
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: record-cost: no run.json for run '${run_id}'" >&2
    return 1
  fi
  provider="$(jq -r '.provider' "$file")"
  server_type="$(jq -r '.server_type' "$file")"
  location="$(jq -r '.location' "$file")"
  opened_at="$(jq -r '.opened_at' "$file")"
  closed_at="$(jq -r '.closed_at' "$file")"
  if [ -z "$closed_at" ] || [ "$closed_at" = "null" ]; then
    echo "ERROR: record-cost: run '${run_id}' is not closed -- cannot compute a wall-time cost for an open run" >&2
    return 1
  fi

  local entry hourly wall_seconds billed_hours cost_usd read_at stale_flag
  entry="$(cost_lookup_shape "$provider" "$server_type" "$location")"
  if [ -z "$entry" ]; then
    echo "ERROR: record-cost: no price-table entry for (${provider}, ${server_type}, ${location}) -- cannot compute cost" >&2
    return 1
  fi
  hourly="$(echo "$entry" | jq -r '.hourly_usd')"
  read_at="$(echo "$entry" | jq -r '.read_at')"

  local opened_epoch closed_epoch
  opened_epoch="$(date -u -d "$opened_at" +%s)"
  closed_epoch="$(date -u -d "$closed_at" +%s)"
  wall_seconds=$(( closed_epoch - opened_epoch ))
  [ "$wall_seconds" -lt 0 ] && wall_seconds=0
  billed_hours="$(cost_billed_hours "$wall_seconds")"
  cost_usd="$(awk -v h="$hourly" -v bh="$billed_hours" 'BEGIN { printf "%.6f", h * bh }')"

  if cost_entry_is_stale "$entry"; then
    stale_flag=1
  else
    stale_flag=0
  fi

  runstate_record_cost "$run_id" "$cost_usd" "$read_at" "$stale_flag" || return 1
  echo "[RECORDED] run ${run_id}: cost_usd=${cost_usd} (billed_hours=${billed_hours}, rate=${hourly}/h, price read_at=${read_at}, stale=${stale_flag})"
}

cmd_record_load() {
  local run_id="$1" bytes="${2:-}"
  local file
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "ERROR: record-load: no run.json for run '${run_id}'" >&2
    return 1
  fi
  if [ -n "$bytes" ]; then
    runstate_record_load "$run_id" "$bytes" "manual (--bytes given to record-load)" || return 1
  else
    local live_bytes
    live_bytes="$(awk '/^MemAvailable:/ { print $2 * 1024; found=1 } END { if (!found) print "" }' /proc/meminfo 2>/dev/null)"
    if [ -z "$live_bytes" ]; then
      echo "ERROR: record-load: no <bytes_available> given and /proc/meminfo MemAvailable unreadable" >&2
      return 1
    fi
    runstate_record_load "$run_id" "$live_bytes" "/proc/meminfo MemAvailable, read post-hoc at record-load time -- NOT captured live at this run's own provision time" || return 1
    bytes="$live_bytes"
  fi
  echo "[RECORDED] run ${run_id}: local_load_signal bytes_available=${bytes}"
}

cmd_record_candidate() {
  local target="$1" est_low="$2" est_high="$3" reason="$4"
  local root candidate_id dir file now
  root="$(_runstate_root)"
  mkdir -p "$root" || { echo "ERROR: record-candidate: could not create ${root}" >&2; return 1; }
  now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  candidate_id="candidate-$(date -u +%Y%m%dT%H%M%S)-$$-${RANDOM}"
  dir="${root}/${candidate_id}"
  mkdir -p "$dir" || { echo "ERROR: record-candidate: could not create ${dir}" >&2; return 1; }
  file="${dir}/run.json"
  jq -n \
    --arg id "$candidate_id" --arg target "$target" \
    --argjson est_low "$est_low" --argjson est_high "$est_high" \
    --arg reason "$reason" --arg now "$now" \
    '{run_id: $id, target: $target, candidate: true,
      estimate_low_usd: $est_low, estimate_high_usd: $est_high, reason: $reason,
      recorded_at: $now, last_updated: $now,
      provider: null, server_type: null, location: null,
      opened_at: null, closed_at: null, cost_usd: null, resources: []}' \
    > "$file" || { echo "ERROR: record-candidate: jq construction failed" >&2; return 1; }
  echo "[RECORDED CANDIDATE] ${candidate_id}: target=${target} estimate=\$${est_low}-\$${est_high} reason=\"${reason}\" -- no run occurred, nothing was provisioned"
}

cmd_view() {
  local target_filter=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --target) target_filter="$2"; shift 2 ;;
      *) echo "Error: view: unknown option: $1" >&2; usage >&2; return 2 ;;
    esac
  done

  local root dir file
  root="$(_runstate_root)"
  if [ ! -d "$root" ]; then
    echo "No run records found under ${root}"
    return 0
  fi

  printf '%-36s %-20s %-16s %10s %12s %14s %s\n' \
    "run_id" "target" "server_type/loc" "wall_s" "cost_usd" "load_bytes" "flags"
  local printed=0
  for dir in "$root"/*/; do
    [ -d "$dir" ] || continue
    file="${dir}run.json"
    [ -f "$file" ] || continue
    local run_id target shape opened_at closed_at wall_s cost_usd price_stale load_bytes flags candidate
    run_id="$(jq -r '.run_id' "$file" 2>/dev/null)"
    target="$(jq -r '.target // "?"' "$file" 2>/dev/null)"
    if [ -n "$target_filter" ] && [ "$target" != "$target_filter" ]; then
      continue
    fi
    candidate="$(jq -r '.candidate // false' "$file" 2>/dev/null)"
    shape="$(jq -r '"\(.server_type // "-")/\(.location // "-")"' "$file" 2>/dev/null)"
    opened_at="$(jq -r '.opened_at // empty' "$file" 2>/dev/null)"
    closed_at="$(jq -r '.closed_at // empty' "$file" 2>/dev/null)"
    wall_s="?"
    if [ -n "$opened_at" ] && [ -n "$closed_at" ] && [ "$closed_at" != "null" ]; then
      wall_s=$(( $(date -u -d "$closed_at" +%s) - $(date -u -d "$opened_at" +%s) ))
    fi
    cost_usd="$(jq -r '.cost_usd // "-"' "$file" 2>/dev/null)"
    price_stale="$(jq -r '.price_stale // false' "$file" 2>/dev/null)"
    load_bytes="$(jq -r '.local_load_signal.bytes_available // "-"' "$file" 2>/dev/null)"
    flags=""
    if [ "$candidate" = "true" ]; then
      # A candidate never opened a run to close -- never mistake it for OPEN (or STALE, which
      # likewise presupposes a computed cost this row never had).
      flags="CANDIDATE"
    else
      [ "$price_stale" = "true" ] && flags="STALE"
      [ -z "$closed_at" ] || [ "$closed_at" = "null" ] && flags="${flags:+$flags,}OPEN"
    fi
    printf '%-36s %-20s %-16s %10s %12s %14s %s\n' \
      "$run_id" "$target" "$shape" "$wall_s" "$cost_usd" "$load_bytes" "$flags"
    printed=$((printed + 1))
  done
  if [ "$printed" -eq 0 ]; then
    echo "(no runs matched${target_filter:+ --target $target_filter})"
  fi
  return 0
}

case "$cmd" in
  record-cost)
    [ $# -eq 1 ] || { echo "Error: record-cost requires exactly one <run_id>" >&2; usage >&2; exit 2; }
    cmd_record_cost "$1" || exit 1
    ;;
  record-load)
    [ $# -ge 1 ] || { echo "Error: record-load requires at least <run_id>" >&2; usage >&2; exit 2; }
    cmd_record_load "$@" || exit 1
    ;;
  record-candidate)
    [ $# -eq 4 ] || { echo "Error: record-candidate requires exactly <target> <estimate_low_usd> <estimate_high_usd> <reason>" >&2; usage >&2; exit 2; }
    cmd_record_candidate "$1" "$2" "$3" "$4" || exit 1
    ;;
  view)
    cmd_view "$@" || exit 1
    ;;
  --help|-h)
    usage
    exit 0
    ;;
  *)
    echo "Error: unknown subcommand: $cmd" >&2
    usage >&2
    exit 2
    ;;
esac
exit 0

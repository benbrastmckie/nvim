#!/usr/bin/env bash
# solver-offload-ledger.sh - A thin read-and-annotate layer over solver-offload-runstate-lib.sh's
# existing, durable, per-machine run.json records. NOT a second logging mechanism: every field
# this ledger reports except cost_usd and local_load_signal is already written by runstate's own
# open/mark/close calls. This script only joins the price table against a run's own
# server_type/location/opened_at/closed_at, and renders a one-row-per-run view.
#
# Usage:
#   solver-offload-ledger.sh record-cost <run_id> [--resource-destroyed]
#   solver-offload-ledger.sh record-load <run_id> [<bytes_available>]
#   solver-offload-ledger.sh record-candidate <target> <estimate_low_usd> <estimate_high_usd> <reason>
#   solver-offload-ledger.sh view [--target NAME]
#   solver-offload-ledger.sh check-campaign <run_id> <ceiling_usd>
#
# record-cost      writes a CLOSED run's cost state via runstate_record_cost, with exactly one
#                  of three outcomes (cost_basis):
#                    billed-hours  a machine existed. Reads the run's own server_type/location/
#                                  opened_at/closed_at, looks up the price table (via
#                                  cost_lookup_shape), and writes the billed-hour cost along
#                                  with the price entry's own read_at and whether it was stale.
#                    no-resource   no machine ever existed; writes an explicit cost_usd of 0.
#                    unknown       a machine existed but its shape has no price-table entry;
#                                  writes cost_usd null with cost_unknown_reason
#                                  "price-table-miss" BEFORE returning 1, so the miss is on the
#                                  record and not only on stderr.
#                  "A machine existed" means the record holds a server entry with a known id,
#                  OR the caller passes --resource-destroyed. The flag is the closing site's own
#                  disposal evidence, and it is needed because the record alone cannot prove
#                  absence: a create call that succeeded without returning a parseable id leaves
#                  an intent-only resources[] entry on a run whose machine was real, was billed,
#                  and was destroyed through the label query. Refuses an open run.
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
#                  though its closed_at is null, since it never opened a run to close). A run
#                  whose cost_basis is "unknown" shows `unknown` in the cost column and a
#                  COST-UNKNOWN(<reason>) flag, so it never reads as a run that cost nothing;
#                  a run with no machine shows 0 and NO-RESOURCE. A run whose first-batch
#                  predicate (see solver-offload-run.sh's --first-batch-predicate) refused is
#                  flagged PREDICATE-REFUSED, composing with any of the above rather than
#                  replacing them -- the run still rented a real machine and is still billed.
#                  --target NAME restricts to runs whose target matches NAME.
#
# check-campaign   the cumulative ceiling. Answers one question before a rental: would this
#                  caller's recorded spend, plus one billed hour of <run_id>'s own shape, exceed
#                  <ceiling_usd>? The campaign is "every run record whose owner equals
#                  <run_id>'s own owner" -- nothing is persisted for it and nothing waits on it.
#                  Summed over those records, excluding <run_id> itself:
#                    closed, cost_basis billed-hours        its cost_usd
#                    closed, numeric cost_usd, no basis     its cost_usd
#                    closed, cost_basis no-resource         0
#                    open                                   the billed hours elapsed since it
#                                                           opened, at its own shape's rate
#                  An open record is charged, never refused on: two offloads running at once
#                  under one identity is ordinary and must not be serialized. REFUSES (exit 1,
#                  naming the record) when any counted record's cost is unknown or its shape has
#                  no price-table entry -- a sum with a hole in it is not a sum -- and when the
#                  total exceeds <ceiling_usd>. A run with no owner has no campaign: it says so
#                  and admits. Candidate records are never counted. Prints spent, next, and
#                  ceiling on every outcome.
#
# Exit codes: 0 success (check-campaign: admitted); 1 a run/record/price lookup failed
# (check-campaign: refused); 2 usage/environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-runstate-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-cost-lib.sh"

usage() {
  cat <<'EOF'
Usage: solver-offload-ledger.sh record-cost <run_id> [--resource-destroyed]
       solver-offload-ledger.sh record-load <run_id> [<bytes_available>]
       solver-offload-ledger.sh record-candidate <target> <estimate_low_usd> <estimate_high_usd> <reason>
       solver-offload-ledger.sh view [--target NAME]
       solver-offload-ledger.sh check-campaign <run_id> <ceiling_usd>
       solver-offload-ledger.sh batches <run_id>
EOF
}

cmd="${1:-}"
[ -n "$cmd" ] || { usage >&2; exit 2; }
shift || true

cmd_record_cost() {
  local run_id="$1" resource_destroyed="${2:-0}"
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

  # Did a machine exist? Either the record says so (a server entry with a known id), or the
  # closing site saw its own disposal destroy something (--resource-destroyed). Only when
  # NEITHER holds is this a run that rented nothing.
  local known_servers
  known_servers="$(jq -r '[.resources[]? | select(.type == "server" and (.id_known // false) == true)] | length' "$file" 2>/dev/null)"
  if [ "${known_servers:-0}" -eq 0 ] && [ "$resource_destroyed" != "1" ]; then
    runstate_record_cost "$run_id" "0" "" 0 "no-resource" || return 1
    echo "[RECORDED] run ${run_id}: cost_basis=no-resource cost_usd=0 (no machine existed for this run)"
    return 0
  fi

  local entry hourly wall_seconds billed_hours cost_usd read_at stale_flag
  entry="$(cost_lookup_shape "$provider" "$server_type" "$location")"
  if [ -z "$entry" ]; then
    runstate_record_cost "$run_id" "null" "" 0 "unknown" "price-table-miss" || return 1
    echo "ERROR: record-cost: no price-table entry for (${provider}, ${server_type}, ${location}) -- recorded cost_basis=unknown (price-table-miss) for run '${run_id}'" >&2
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

  runstate_record_cost "$run_id" "$cost_usd" "$read_at" "$stale_flag" "billed-hours" || return 1
  echo "[RECORDED] run ${run_id}: cost_basis=billed-hours cost_usd=${cost_usd} (billed_hours=${billed_hours}, rate=${hourly}/h, price read_at=${read_at}, stale=${stale_flag})"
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

# _ledger_target_matches <file> <filter> -- true if <filter> is a member of the record's
# `.targets` array, or (absent-field fallback, for a pre-migration record with no `.targets`)
# exactly equal to its scalar `.target`. Per Decision 3: membership, never a second exact-string
# read of the now-possibly-multi-target `.target` display string.
_ledger_target_matches() {
  local file="$1" filter="$2"
  jq -e --arg t "$filter" '
    if (type == "object") and has("targets") and (.targets | type) == "array" then
      (.targets | index($t)) != null
    else
      (.target // "?") == $t
    end
  ' "$file" >/dev/null 2>&1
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
    local cost_basis cost_reason predicate_refused
    run_id="$(jq -r '.run_id' "$file" 2>/dev/null)"
    target="$(jq -r '.target // "?"' "$file" 2>/dev/null)"
    if [ -n "$target_filter" ] && ! _ledger_target_matches "$file" "$target_filter"; then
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
    cost_basis="$(jq -r '.cost_basis // empty' "$file" 2>/dev/null)"
    cost_reason="$(jq -r '.cost_unknown_reason // "no reason recorded"' "$file" 2>/dev/null)"
    price_stale="$(jq -r '.price_stale // false' "$file" 2>/dev/null)"
    load_bytes="$(jq -r '.local_load_signal.bytes_available // "-"' "$file" 2>/dev/null)"
    flags=""
    if [ "$candidate" = "true" ]; then
      # A candidate never opened a run to close -- never mistake it for OPEN (or STALE, which
      # likewise presupposes a computed cost this row never had).
      flags="CANDIDATE"
    else
      [ "$price_stale" = "true" ] && flags="STALE"
      # An unknown cost is a statement, not an absence: show it in the cost column and flag
      # it, so the row cannot be read as a run that cost nothing.
      if [ "$cost_basis" = "unknown" ]; then
        cost_usd="unknown"
        flags="${flags:+$flags,}COST-UNKNOWN(${cost_reason})"
      elif [ "$cost_basis" = "no-resource" ]; then
        flags="${flags:+$flags,}NO-RESOURCE"
      fi
      # A predicate-refused run rented a real machine and is still billed billed-hours (see
      # runstate_record_predicate_refusal's own header) -- this flag is purely an outcome
      # annotation, orthogonal to cost_basis, so it composes with STALE/COST-UNKNOWN/NO-RESOURCE
      # rather than replacing any of them.
      predicate_refused="$(jq -r '.predicate_refused // false' "$file" 2>/dev/null)"
      [ "$predicate_refused" = "true" ] && flags="${flags:+$flags,}PREDICATE-REFUSED"
      [ -z "$closed_at" ] || [ "$closed_at" = "null" ] && flags="${flags:+$flags,}OPEN"
    fi
    printf '%-36s %-20s %-16s %10s %12s %14s %s\n' \
      "$run_id" "$target" "$shape" "$wall_s" "$cost_usd" "$load_bytes" "$flags"
    printed=$((printed + 1))
  done
  if [ "$printed" -eq 0 ]; then
    echo "(no runs matched${target_filter:+ --target $target_filter})"
  fi

  # Overlap is a whole-ledger, cross-cutting concern (which machines' rental windows actually
  # overlapped), never scoped to one target's own rows -- only rendered on the full, unfiltered
  # view, matching how --target already narrows every other section of this subcommand's output.
  [ -z "$target_filter" ] && _ledger_report_overlaps "$root"
  return 0
}

# _ledger_report_overlaps <root> -- the observability mechanism that gates the deferred
# attach/detach warm lease (see context/project/solver/domain/cloud-offload.md's Lifetime and
# Disposal-Owner Specification): when two or more non-candidate run records' opened_at/closed_at
# windows overlap, print an explicit section naming the run ids, owners, and windows -- never
# touching this subcommand's own exit code. An OPEN record's window end is "now" (it has not
# closed yet, so any later-opened run necessarily overlaps it); a CLOSED record's window end is
# its own closed_at. A candidate record (opened_at == null) never participates -- it describes a
# run that never happened. This is reporting only: an observed overlap is the evidence that
# would justify building the heavier live lease, not an action this function takes itself.
_ledger_report_overlaps() {
  local root="$1"
  [ -d "$root" ] || return 0
  local now_epoch
  now_epoch="$(date -u +%s)"

  local -a run_ids=() owners=() starts=() ends=() opens=() closes=()
  local dir file run_id owner opened_at closed_at candidate start_epoch end_epoch
  for dir in "$root"/*/; do
    [ -d "$dir" ] || continue
    file="${dir}run.json"
    [ -f "$file" ] || continue
    candidate="$(jq -r '.candidate // false' "$file" 2>/dev/null)"
    [ "$candidate" = "true" ] && continue
    opened_at="$(jq -r '.opened_at // empty' "$file" 2>/dev/null)"
    [ -z "$opened_at" ] && continue
    closed_at="$(jq -r '.closed_at // empty' "$file" 2>/dev/null)"
    run_id="$(jq -r '.run_id // "?"' "$file" 2>/dev/null)"
    owner="$(jq -r '.owner // "unstamped"' "$file" 2>/dev/null)"
    start_epoch="$(date -u -d "$opened_at" +%s 2>/dev/null)" || continue
    if [ -n "$closed_at" ] && [ "$closed_at" != "null" ]; then
      end_epoch="$(date -u -d "$closed_at" +%s 2>/dev/null)" || end_epoch="$now_epoch"
    else
      end_epoch="$now_epoch"
      closed_at="(open)"
    fi
    run_ids+=("$run_id"); owners+=("$owner"); opens+=("$opened_at"); closes+=("$closed_at")
    starts+=("$start_epoch"); ends+=("$end_epoch")
  done

  local n="${#run_ids[@]}"
  [ "$n" -lt 2 ] && return 0

  local -a overlap_lines=()
  local i j
  for (( i = 0; i < n; i++ )); do
    for (( j = i + 1; j < n; j++ )); do
      if [ "${starts[$i]}" -lt "${ends[$j]}" ] && [ "${starts[$j]}" -lt "${ends[$i]}" ]; then
        overlap_lines+=("  ${run_ids[$i]} (owner=${owners[$i]}, ${opens[$i]} -> ${closes[$i]}) OVERLAPS ${run_ids[$j]} (owner=${owners[$j]}, ${opens[$j]} -> ${closes[$j]})")
      fi
    done
  done

  [ "${#overlap_lines[@]}" -eq 0 ] && return 0

  echo ""
  echo "[OVERLAP] two or more run records' opened_at/closed_at windows overlap -- this is the"
  echo "          evidence that would justify building the deferred live attach/detach warm"
  echo "          lease (see context/project/solver/domain/warm-queue-collection-decision.md)."
  local line
  for line in "${overlap_lines[@]}"; do
    echo "$line"
  done
  return 0
}

# _campaign_refuse <message...> -- prints a check-campaign refusal to stderr, followed by the one
# instruction every refusal shares: this is the over-ceiling arm of the authorization ladder,
# not an error to retry around.
_campaign_refuse() {
  echo "[REFUSED] campaign ceiling: $*" >&2
  echo "          Do not rent on your own say-so. Take the over-ceiling arm of the authorization ladder (offload-authorization.md): record the candidate with 'solver-offload-ledger.sh record-candidate', then return a blocking user_decision or leave the solve owed. There is no local-fallback arm." >&2
}

# cmd_batches <run_id> -- emits one JSON object per entry in the run record's own `batches[]`
# array, in batch order, as JSON LINES (one object per line) -- deliberately NOT the padded
# columns cmd_view prints, because the consuming repository reads this into its own cost table
# rather than a terminal. A run with no batches[] at all (never batched, or a batch list with
# no limit keys anywhere -- Phase 2/Phase 3's shared per-batch trigger means an unlimited batch
# is never recorded here either) emits nothing and exits 0: absence of output is the correct,
# unremarkable answer, not a refusal. Leaves cmd_view's own one-row-per-run rendering untouched.
cmd_batches() {
  local run_id="$1"
  local file
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    echo "Error: batches: no run record found for run '${run_id}'" >&2
    return 1
  fi
  jq -c '(.batches // [])[] | {batch, modules, wall_s, peak_mem_bytes, peak_swap_bytes, outcome, measurement_source}' "$file" \
    || { echo "Error: batches: jq read failed for run '${run_id}'" >&2; return 1; }
  return 0
}

cmd_check_campaign() {
  local run_id="$1" ceiling="$2"
  local file owner provider server_type location
  file="$(_runstate_file "$run_id")"
  if [ ! -f "$file" ]; then
    _campaign_refuse "no run.json for run '${run_id}' -- cannot evaluate"
    return 1
  fi
  owner="$(jq -r '.owner // empty' "$file" 2>/dev/null)"
  if [ -z "$owner" ]; then
    echo "[ADMITTED] campaign check: run '${run_id}' carries no owner, so it belongs to no campaign -- not checked against campaign_ceiling_usd ${ceiling}"
    return 0
  fi

  provider="$(jq -r '.provider // empty' "$file")"
  server_type="$(jq -r '.server_type // empty' "$file")"
  location="$(jq -r '.location // empty' "$file")"
  local own_entry next_usd
  own_entry="$(cost_lookup_shape "$provider" "$server_type" "$location")"
  if [ -z "$own_entry" ]; then
    _campaign_refuse "no price-table entry for this run's own shape (${provider}, ${server_type}, ${location}) -- cannot price the next rental for run '${run_id}'"
    return 1
  fi
  next_usd="$(echo "$own_entry" | jq -r '.hourly_usd')"

  local root dir f fields rid candidate rowner closed_at opened_at basis cost rprov rst rloc
  local spent="0" counted=0 amount entry elapsed billed now_epoch breakdown=""
  now_epoch="$(date -u +%s)"
  root="$(_runstate_root)"
  for dir in "$root"/*/; do
    [ -d "$dir" ] || continue
    f="${dir}run.json"
    [ -f "$f" ] || continue
    # One read per record; the unit separator keeps empty fields in place (a tab would not).
    fields="$(jq -r '[(.run_id // ""), (.candidate // false), (.owner // ""), (.closed_at // ""),
                      (.opened_at // ""), (.cost_basis // ""),
                      (if (.cost_usd | type) == "number" then .cost_usd else "" end),
                      (.provider // ""), (.server_type // ""), (.location // "")]
                     | map(tostring) | join("\u001f")' "$f" 2>/dev/null)" || {
      echo "WARNING: check-campaign: unreadable run record at ${f} -- skipped" >&2
      continue
    }
    IFS=$'\x1f' read -r rid candidate rowner closed_at opened_at basis cost rprov rst rloc <<<"$fields"
    [ "$rid" = "$run_id" ] && continue
    [ "$candidate" = "true" ] && continue
    [ "$rowner" = "$owner" ] || continue

    if [ -z "$closed_at" ]; then
      # Open sibling: charged for the billed hours it has already run up, at its own rate.
      entry="$(cost_lookup_shape "$rprov" "$rst" "$rloc")"
      if [ -z "$entry" ]; then
        _campaign_refuse "open run '${rid}' has no price-table entry for its shape (${rprov}, ${rst}, ${rloc}) -- this caller's spend cannot be summed"
        return 1
      fi
      elapsed=$(( now_epoch - $(date -u -d "$opened_at" +%s 2>/dev/null || echo "$now_epoch") ))
      billed="$(cost_billed_hours "$elapsed")"
      amount="$(awk -v h="$(echo "$entry" | jq -r '.hourly_usd')" -v bh="$billed" 'BEGIN { printf "%.6f", h * bh }')"
      breakdown+="  - ${rid}: ${amount} (open, ${billed} billed hour(s) so far)"$'\n'
    else
      case "$basis" in
        no-resource)
          amount="0"
          ;;
        billed-hours|"")
          if [ -z "$cost" ]; then
            _campaign_refuse "closed run '${rid}' carries no recorded cost -- this caller's spend cannot be summed. Resolve it with 'solver-offload-ledger.sh record-cost ${rid}', then retry."
            return 1
          fi
          amount="$cost"
          ;;
        *)
          _campaign_refuse "run '${rid}' has an unknown cost ($(jq -r '.cost_unknown_reason // "no reason recorded"' "$f" 2>/dev/null)) -- this caller's spend cannot be summed. Resolve it with 'solver-offload-ledger.sh record-cost ${rid}' (bills opened-to-closed), then retry."
          return 1
          ;;
      esac
      breakdown+="  - ${rid}: ${amount} (${basis:-numeric cost, no basis})"$'\n'
    fi
    spent="$(awk -v a="$spent" -v b="$amount" 'BEGIN { printf "%.6f", a + b }')"
    counted=$((counted + 1))
  done

  local total summary
  total="$(awk -v a="$spent" -v b="$next_usd" 'BEGIN { printf "%.6f", a + b }')"
  summary="spent ${spent} across ${counted} other record(s) owned by '${owner}' + next ${next_usd} (one billed hour of ${server_type}/${location}) = ${total} against campaign_ceiling_usd ${ceiling}"
  if awk -v t="$total" -v c="$ceiling" 'BEGIN { exit !(t > c) }'; then
    _campaign_refuse "${summary} -- over the ceiling"
    [ -n "$breakdown" ] && printf '%s' "$breakdown" >&2
    return 1
  fi
  echo "[ADMITTED] campaign check: ${summary}"
  return 0
}

case "$cmd" in
  check-campaign)
    [ $# -eq 2 ] || { echo "Error: check-campaign requires exactly <run_id> <ceiling_usd>" >&2; usage >&2; exit 2; }
    echo "$2" | grep -Eq '^[0-9]+(\.[0-9]+)?$' || { echo "Error: check-campaign: <ceiling_usd> must be a non-negative number, got '$2'" >&2; exit 2; }
    cmd_check_campaign "$1" "$2" || exit 1
    ;;
  record-cost)
    _rc_run_id=""
    _rc_destroyed=0
    while [ $# -gt 0 ]; do
      case "$1" in
        --resource-destroyed) _rc_destroyed=1; shift ;;
        -*) echo "Error: record-cost: unknown option: $1" >&2; usage >&2; exit 2 ;;
        *)
          [ -z "$_rc_run_id" ] || { echo "Error: record-cost requires exactly one <run_id>" >&2; usage >&2; exit 2; }
          _rc_run_id="$1"; shift ;;
      esac
    done
    [ -n "$_rc_run_id" ] || { echo "Error: record-cost requires exactly one <run_id>" >&2; usage >&2; exit 2; }
    cmd_record_cost "$_rc_run_id" "$_rc_destroyed" || exit 1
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
  batches)
    [ $# -eq 1 ] || { echo "Error: batches requires exactly <run_id>" >&2; usage >&2; exit 2; }
    cmd_batches "$1" || exit 1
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

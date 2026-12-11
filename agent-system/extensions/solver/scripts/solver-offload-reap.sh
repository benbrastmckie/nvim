#!/usr/bin/env bash
# solver-offload-reap.sh - Destroys every resource recorded under an OPEN solver-offload run
# record, resolving by the run's own LABEL via the provider's label-scoped query
# (provider_list_owned) -- never by enumerating the account unfiltered. This is what lets the
# reaper recover from a kill in the window between "intent to create" and "the provider
# returned an id": the durable record names the label even when it never received an id.
#
# Usage:
#   solver-offload-reap.sh [--dry-run] [--all] [<run_id>]
#     (no args)       reap every open run record (same as --all)
#     --dry-run       report only, destroy nothing
#     --all           every open run, not just one (default when no run_id given)
#     <run_id>        reap only this one run
#
# Idempotent: a record whose resources are already gone closes cleanly; a second invocation is
# a no-op; a provider error on one record does not abort the others.
#
# At the end, ALWAYS prints every resource the provider reports that does NOT carry one of this
# extension's own run labels, as an explicit "still running, not mine" visibility report (this
# account is shared) -- this list is NEVER used to decide what to destroy.
#
# Exit codes: 0 everything targeted was destroyed (or already gone) and no provider error
# occurred; 1 at least one record was left with something undestroyed (either a provider error,
# or --dry-run found something to report); 2 usage/environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-provider.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-runstate-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-dispose-lib.sh"

usage() {
  cat <<'EOF'
Usage: solver-offload-reap.sh [--dry-run] [--all] [<run_id>]
EOF
}

DRY_RUN=0
RUN_ID=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --all) shift ;;  # default behavior when no run_id given; accepted for explicitness
    --help|-h) usage; exit 0 ;;
    -*) echo "Error: unknown option: $1" >&2; usage >&2; exit 2 ;;
    *) RUN_ID="$1"; shift ;;
  esac
done

solver_offload_provider_load "${SCRIPT_DIR}/lib" || exit 2

UNDESTROYED=0
PROVIDER_ERROR=0

reap_one_run() {
  local run_id="$1"
  local label
  label="$(runstate_get_label "$run_id")"
  if [ -z "$label" ]; then
    echo "[WARN] run '${run_id}': no label recorded -- cannot resolve owned resources, skipping (record left open for manual inspection)"
    UNDESTROYED=$((UNDESTROYED + 1))
    return
  fi

  echo "=== run '${run_id}' (label: ${label}) ==="

  # The reaper never caches a single identifier for a run -- it has always resolved purely by
  # the label-scoped query, exactly the template dispose_owned_by_label now generalizes (see
  # that library's own header). known_id/known_type are passed empty here for exactly that
  # reason; every resource this run owns is classified against its own run record's
  # resources[] entries, same rule as solver-offload-run.sh's do_destroy and
  # solver-offload-snapshot.sh's cleanup_on_exit.
  # stderr is merged into the captured output here (never done by the OTHER two call sites,
  # which let dispose_owned_by_label's [ERROR]/[LEAK DETECTED] lines pass straight through to
  # the script's own stderr): this capture doubles as the "was anything found at all" signal
  # below, and an all-failed-destroy outcome would otherwise look identical to "nothing found"
  # -- every success message goes to stdout, but every [ERROR] line goes to stderr, so a run
  # where EVERYTHING found failed to destroy would print nothing to stdout alone.
  local dispose_out dispose_rc
  dispose_out="$(dispose_owned_by_label "$run_id" "$label" "" "" "${SCRIPT_DIR}/solver-offload-reap.sh ${run_id}" "$DRY_RUN" 2>&1)"
  dispose_rc=$?

  if [ -z "$dispose_out" ]; then
    echo "  nothing found carrying this run's label -- already clear"
    if [ "$DRY_RUN" -eq 0 ]; then
      runstate_close "$run_id"
      echo "  [CLOSED] run record closed"
    fi
    return
  fi

  echo "$dispose_out" | sed 's/^/  /'

  if [ "$DRY_RUN" -eq 1 ]; then
    local dry_run_lines
    dry_run_lines="$(echo "$dispose_out" | grep -c '^\[DRY-RUN\]' || true)"
    UNDESTROYED=$((UNDESTROYED + dry_run_lines))
    return
  fi

  if [ "$dispose_rc" -ne 0 ]; then
    PROVIDER_ERROR=1
  fi

  # Re-check after destruction attempts -- close only if truly clear now.
  local still_owned
  still_owned="$(provider_list_owned "$label")"
  if [ -z "$still_owned" ]; then
    runstate_close "$run_id"
    echo "  [CLOSED] run record closed"
  else
    echo "  [WARN] run '${run_id}' still has resources after destroy attempt -- record left open"
    UNDESTROYED=$((UNDESTROYED + 1))
  fi
}

if [ -n "$RUN_ID" ]; then
  reap_one_run "$RUN_ID"
else
  OPEN_RUNS="$(runstate_list_open)"
  if [ -z "$OPEN_RUNS" ]; then
    echo "[INFO] no open run records found"
  else
    while IFS= read -r rid; do
      [ -n "$rid" ] || continue
      reap_one_run "$rid"
    done <<< "$OPEN_RUNS"
  fi
fi

echo ""
echo "=== still running, not mine (shared-account visibility; NEVER used to decide what to destroy) ==="
# Every resource this extension's own runs could plausibly have labeled carries the key
# solver-offload-run -- any server lacking that label key entirely is reported here for
# visibility, never touched.
provider_list_all | while IFS= read -r line; do
  echo "  - $line"
done

echo ""
echo "=== snapshots on the account (storage cost; reap NEVER destroys these) ==="
# Reporting only, and deliberately so. A warm dependency snapshot is what makes the next run
# cheap, so removing one is a policy decision with a real cost attached -- it is not cleanup and
# it is not the reaper's to take. What the reaper OWES the operator is the figure: a snapshot
# bills for storage from the moment it exists, and reporting nothing about it is how
# `--dry-run` came to print "nothing to do" with gigabytes sitting on the account. This section
# never touches UNDESTROYED and so never changes this script's exit code.
if declare -F provider_snapshot_list_all >/dev/null 2>&1; then
  _snap_out="$(provider_snapshot_list_all 2>/dev/null || true)"
  if [ -z "$_snap_out" ]; then
    echo "  (none)"
  else
    _snap_count=0
    _snap_gb_total=0
    while IFS='|' read -r _sid _ssize _screated _sdesc; do
      [ -n "$_sid" ] || continue
      _snap_count=$((_snap_count + 1))
      _snap_gb_total="$(awk -v a="$_snap_gb_total" -v b="${_ssize:-0}" 'BEGIN{printf "%.2f", a + b}')"
      echo "  - ${_sid}  ${_ssize} GB  created ${_screated}"
      [ -n "$_sdesc" ] && echo "      ${_sdesc}"
    done <<< "$_snap_out"
    echo "  ${_snap_count} snapshot(s), ${_snap_gb_total} GB total -- delete with 'provider_snapshot_delete <id>' only as a deliberate decision"
  fi
else
  echo "  (this provider adapter does not implement provider_snapshot_list_all -- snapshots unreported, not absent)"
fi

if [ "$DRY_RUN" -eq 1 ]; then
  if [ "$UNDESTROYED" -gt 0 ]; then
    echo ""
    echo "=== DRY-RUN: ${UNDESTROYED} resource(s)/record(s) would need action ==="
    exit 1
  fi
  echo ""
  echo "=== DRY-RUN: nothing to do (servers and run records only; any snapshot listed above is retained by design) ==="
  exit 0
fi

if [ "$UNDESTROYED" -gt 0 ] || [ "$PROVIDER_ERROR" -eq 1 ]; then
  echo ""
  echo "=== reap incomplete: ${UNDESTROYED} resource(s)/record(s) left undestroyed/open ==="
  exit 1
fi

echo ""
echo "=== reap complete: everything targeted is destroyed and closed ==="
exit 0

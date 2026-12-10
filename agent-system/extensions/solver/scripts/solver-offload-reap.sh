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
  local owned
  owned="$(provider_list_owned "$label")"
  if [ -z "$owned" ]; then
    echo "  nothing found carrying this run's label -- already clear"
    if [ "$DRY_RUN" -eq 0 ]; then
      runstate_close "$run_id"
      echo "  [CLOSED] run record closed"
    fi
    return
  fi

  local line id name rtype
  while IFS= read -r line; do
    [ -n "$line" ] || continue
    id="$(echo "$line" | awk '{print $1}')"
    name="$(echo "$line" | awk '{print $2}')"
    rtype="$(echo "$line" | awk '{print $NF}')"
    if [ "$DRY_RUN" -eq 1 ]; then
      echo "  [DRY-RUN] would destroy: id=${id} name=${name} type=${rtype}"
      UNDESTROYED=$((UNDESTROYED + 1))
      continue
    fi
    if provider_destroy "$id" "$rtype"; then
      echo "  [DESTROYED] id=${id} name=${name} type=${rtype}"
    else
      echo "  [ERROR] failed to destroy id=${id} name=${name} type=${rtype}"
      PROVIDER_ERROR=1
      UNDESTROYED=$((UNDESTROYED + 1))
    fi
  done <<< "$owned"

  if [ "$DRY_RUN" -eq 0 ]; then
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

if [ "$DRY_RUN" -eq 1 ]; then
  if [ "$UNDESTROYED" -gt 0 ]; then
    echo ""
    echo "=== DRY-RUN: ${UNDESTROYED} resource(s)/record(s) would need action ==="
    exit 1
  fi
  echo ""
  echo "=== DRY-RUN: nothing to do ==="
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

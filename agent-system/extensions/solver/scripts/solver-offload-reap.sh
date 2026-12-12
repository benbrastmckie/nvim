#!/usr/bin/env bash
# solver-offload-reap.sh - Destroys every resource recorded under an OPEN solver-offload run
# record, resolving by the run's own LABEL via the provider's label-scoped query
# (provider_list_owned) -- never by enumerating the account unfiltered. This is what lets the
# reaper recover from a kill in the window between "intent to create" and "the provider
# returned an id": the durable record names the label even when it never received an id.
#
# Usage:
#   solver-offload-reap.sh [--dry-run] [--all] [<run_id>]
#     (no args)       reap only the open run records THIS CALLER owns
#     --all           reap every open run record, regardless of owner
#     <run_id>        reap only this one run, regardless of owner
#     --dry-run       report only, destroy nothing (combines with any mode above)
#
# WHICH RUNS A CALLER MAY REAP. The run-state directory is shared by every session of this user
# on the machine, so "every open record" includes records another live session is still building
# under. Each record carries the identity of whoever opened it (run.json's `owner`, stamped by
# runstate_open from runstate_owner_identity: SOLVER_OFFLOAD_OWNER, else CLAUDE_CODE_SESSION_ID).
# A reap with no run_id acts only on a record whose owner is non-empty and equals this caller's
# own non-empty identity. An unstamped record and an identity-less caller both own nothing.
# Every other open record is REPORTED in its own section and never touched. This is an ownership
# predicate, not a lock: nothing waits and nothing is serialized.
#
# RECLAIMING AN ORPHAN. A record whose owning session is gone is reclaimed by naming it
# (<run_id>) or by --all; both are unguarded on purpose, and --all prints each foreign record's
# owner before acting on it. There is no staleness threshold: a healthy build leaves run.json
# unwritten for the better part of an hour, so no age can tell a dead run from a live one.
#
# The ownership predicate decides only WHICH RUN RECORDS are reaped. Which resources a given run
# owns is still decided by the label-scoped query alone.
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
  (no args)   reap only the open run records this caller owns (owner == SOLVER_OFFLOAD_OWNER,
              else CLAUDE_CODE_SESSION_ID); every other open record is reported, never touched
  --all       reap every open run record regardless of owner (reclaims an orphaned record)
  <run_id>    reap only this one run, regardless of owner (reclaims an orphaned record)
  --dry-run   report only, destroy nothing
EOF
}

DRY_RUN=0
ALL=0
RUN_ID=""
while [ $# -gt 0 ]; do
  case "$1" in
    --dry-run) DRY_RUN=1; shift ;;
    --all) ALL=1; shift ;;
    --help|-h) usage; exit 0 ;;
    -*) echo "Error: unknown option: $1" >&2; usage >&2; exit 2 ;;
    *) RUN_ID="$1"; shift ;;
  esac
done

solver_offload_provider_load "${SCRIPT_DIR}/lib" || exit 2

UNDESTROYED=0
PROVIDER_ERROR=0

# record_close_cost <run_id> <resource_destroyed:0|1> -- best-effort cost record for a run THIS
# reaper has just closed. Never fatal and never counted: runstate_close has already left an
# explicit cost_basis "unknown" on the record, so a missing or failing ledger call costs the
# figure and nothing else -- it never touches UNDESTROYED, PROVIDER_ERROR, or the exit code.
record_close_cost() {
  local run_id="$1" resource_destroyed="$2"
  [ -f "${SCRIPT_DIR}/solver-offload-ledger.sh" ] || return 0
  if [ "$resource_destroyed" = "1" ]; then
    bash "${SCRIPT_DIR}/solver-offload-ledger.sh" record-cost "$run_id" --resource-destroyed 2>&1 | sed 's/^/  /'
  else
    bash "${SCRIPT_DIR}/solver-offload-ledger.sh" record-cost "$run_id" 2>&1 | sed 's/^/  /'
  fi
  return 0
}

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

  # Whether THIS call is the one closing the record. A record that was already closed keeps
  # whatever cost state it has: its close is not this reaper's, so neither is its cost.
  local was_open=0 known_servers
  if [ -z "$(runstate_get_field "$run_id" closed_at)" ]; then
    was_open=1
  fi

  # The reaper never caches a single identifier for a run -- it has always resolved purely by
  # the label-scoped query, exactly the template dispose_owned_by_label now generalizes (see
  # that library's own header). known_id/known_type are passed empty here for exactly that
  # reason; every resource this run owns is classified against its own run record's
  # resources[] entries, same rule as solver-offload-run.sh's do_destroy and
  # solver-offload-snapshot.sh's cleanup_on_exit. A label-scoped snapshot this run owns can
  # surface here exactly as it can at those other two call sites -- the reason it is never
  # destroyed by THIS call is the same dispose_owned_by_label's own type-scoped exclusion (see
  # that library's header), not any filtering this reaper performs itself.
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
      known_servers="$(runstate_get_resources "$run_id" 2>/dev/null | awk '$1 == "server" && $3 == "1"' | grep -c . || true)"
      if [ "$was_open" -eq 1 ] && [ "${known_servers:-0}" -gt 0 ]; then
        # A machine existed (the record holds its id) and is gone before this reap looked. When
        # it was destroyed is unknowable from here, so its cost is recorded as exactly that:
        # billing opened-to-now instead would charge a day-old orphan for a day it did not run.
        runstate_close "$run_id" "server-gone-before-reap"
        echo "  [CLOSED] run record closed (cost_basis=unknown: server-gone-before-reap)"
      else
        runstate_close "$run_id"
        echo "  [CLOSED] run record closed"
        [ "$was_open" -eq 1 ] && record_close_cost "$run_id" 0
      fi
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
    if [ "$was_open" -eq 1 ]; then
      if grep -q '^\[DESTROYED\]' <<<"$dispose_out"; then
        record_close_cost "$run_id" 1
      else
        record_close_cost "$run_id" 0
      fi
    fi
  else
    echo "  [WARN] run '${run_id}' still has resources after destroy attempt -- record left open"
    UNDESTROYED=$((UNDESTROYED + 1))
  fi
}

# NOT_OWNED collects "<run_id>|<owner or unstamped>|<opened_at>" for every open record a reap
# with no run_id skipped. It feeds the report section below and nothing else.
NOT_OWNED=""
CALLER_OWNER="$(runstate_owner_identity)"

if [ -n "$RUN_ID" ]; then
  reap_one_run "$RUN_ID"
else
  OPEN_RUNS="$(runstate_list_open)"
  if [ -z "$OPEN_RUNS" ]; then
    echo "[INFO] no open run records found"
  else
    OWNED_COUNT=0
    while IFS= read -r rid; do
      [ -n "$rid" ] || continue
      rec_owner="$(runstate_get_field "$rid" owner)"
      if [ -n "$CALLER_OWNER" ] && [ -n "$rec_owner" ] && [ "$rec_owner" = "$CALLER_OWNER" ]; then
        OWNED_COUNT=$((OWNED_COUNT + 1))
        reap_one_run "$rid"
      elif [ "$ALL" -eq 1 ]; then
        echo "[--all] run '${rid}' is not this caller's (owner: ${rec_owner:-unstamped}) -- acting on it regardless of owner"
        reap_one_run "$rid"
      else
        NOT_OWNED+="${rid}|${rec_owner:-unstamped}|$(runstate_get_field "$rid" opened_at)"$'\n'
      fi
    done <<< "$OPEN_RUNS"
    if [ "$ALL" -eq 0 ] && [ "$OWNED_COUNT" -eq 0 ]; then
      echo "[INFO] no open run record is owned by this caller"
    fi
  fi
fi

if [ -n "$NOT_OWNED" ]; then
  echo ""
  echo "=== open run records not owned by this caller (reported only; NEVER reaped without a run_id or --all) ==="
  # Reporting only. This section never touches UNDESTROYED or PROVIDER_ERROR and so never
  # changes this script's exit code, under --dry-run or otherwise: another session's live run is
  # not something this caller has left undone.
  if [ -z "$CALLER_OWNER" ]; then
    echo "  (this caller has no identity -- neither SOLVER_OFFLOAD_OWNER nor CLAUDE_CODE_SESSION_ID is set -- so it owns no run record)"
  fi
  while IFS='|' read -r _no_rid _no_owner _no_opened; do
    [ -n "$_no_rid" ] || continue
    echo "  - ${_no_rid}  owner: ${_no_owner}  opened_at: ${_no_opened:-unknown}"
  done <<< "$NOT_OWNED"
  echo "  reclaim one with '$(basename "${BASH_SOURCE[0]}") <run_id>', or every open record regardless of owner with '$(basename "${BASH_SOURCE[0]}") --all'"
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
# `--dry-run` came to print "nothing to do" with gigabytes sitting on the account.
# This section is a second, independent reason the promise holds for an unlabeled or
# otherwise-untracked snapshot (it is never fed to provider_destroy in the first place -- only
# listed). For a snapshot carrying one of this run's OWN labels, the promise is instead
# mechanically enforced one call above, by dispose_owned_by_label's type-scoped exclusion
# (lib/solver-offload-dispose-lib.sh) -- this script no longer merely declines to act on such a
# snapshot, the shared disposal authority structurally cannot destroy it. This section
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

#!/usr/bin/env bash
# solver-offload-sweep.sh - The standing sweep: reads every open run record this operator's
# machine knows about and takes that run's RULED action, decided from the remote sentinel and
# the record alone -- never from age (no liveness/heartbeat/driver-PID mechanism exists; the
# reaper's own header is right that no age tells a dead run from a live one).
#
# FOUR RULED STATES, each decided from the remote sentinel and the record:
#   Build ended             -- /root/offload-build.done exists on the remote. Fetch then
#                               destroy (bash solver-offload-reap.sh --fetch RUN_ID --package
#                               ROOT_PACKAGE). On a fetch failure: notify "fetch failed", leave
#                               the record open and the machine up -- the build's output is the
#                               whole of what the run paid for, and a later pass reclassifies
#                               the run as over-ceiling once it crosses, which escalates.
#   Over its ceiling         -- sentinel absent and the next whole billed hour would cross the
#                               in-force ceiling. Stop the remote build, then fetch then destroy.
#                               On a fetch failure HERE ONLY: escalate to a plain destroy
#                               (bash solver-offload-reap.sh RUN_ID) so the billing stops
#                               regardless, notifying both "fetch failed" and "destroyed".
#   Still building, under    -- sentinel absent, under the ceiling. Report, notify "left up",
#   its ceiling                 touch nothing.
#   Address unknown or       -- host_ip null, SSH fails, or root_package is absent from the
#   unreachable                 record (no fetch is possible without it). Report by name and
#                               notify "left up"; when ALSO over its ceiling, take the plain
#                               destroy arm -- a machine nobody can reach still bills.
#
# HOST RESOLUTION, DELIBERATELY CHEAP: host_ip is read straight off the record (the reaper's own
# rung 1 -- no live call at all). A null host_ip is NEVER escalated to a provider listing per
# record -- a sweep that pays for a label-scoped listing on every pass, for every open record,
# is a cost of its own.
#
# THE DESTROYING ACTION SHIPS OFF: gated on solver_offload_sweep_destroy_enabled(), the owner's
# own policy-file switch (sweep_destroy_enabled in offload-policy.json) -- never a CLI flag an
# agent can pass. With it false (the shipped default) or --report-only given, every read,
# classification, notification and report step still runs; nothing is fetched or destroyed, and
# the exact command that would have run is printed instead.
#
# ONE DISPOSAL AUTHORITY: every destroy routes through solver-offload-reap.sh (invoked as a
# separate process, which resolves its own provider and its own disposal call) -- this script
# never reaches a provider's own destroy entry point and never holds a second copy of the
# shared disposal library's own dispatch logic, per
# context/project/solver/domain/cloud-offload.md's Lifetime and Disposal-Owner Specification.
#
# NOT A DAEMON: no internal loop. One invocation is one pass over every open run record; run it
# on a schedule via the systemd user timer scripts/install-solver-offload-sweep-timer.sh installs
# -- never by looping this script itself.
#
# Exit codes: 0 every open run was classified and its ruled action (if any) completed without
# error; 1 at least one record's ruled action failed (a fetch or a destroy attempt that did not
# succeed); 2 usage error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-runstate-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-policy-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-cost-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-remote-lib.sh"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/lib/solver-offload-notify-lib.sh"

usage() {
  cat <<'EOF'
Usage: solver-offload-sweep.sh [--once] [--report-only] [--help]

Reads every open run record and takes that run's ruled action, decided from the remote sentinel
and the record alone -- never from age. One invocation is one pass; run it on a schedule via
scripts/install-solver-offload-sweep-timer.sh, never in a loop of its own.

--once          explicit single-pass invocation. One pass is already this script's only mode --
                accepted so a caller or a unit file can say so explicitly without implying a
                continuous-loop alternative exists.
--report-only   force report mode for this one pass regardless of the policy file's
                sweep_destroy_enabled -- every read/classify/notify/report step still runs;
                nothing is fetched or destroyed.
--help          show this message and exit 0.

The destroying action is enabled ONLY by sweep_destroy_enabled: true in the solver extension's
offload-policy.json -- an edit only the owner makes. No flag here, and no environment variable,
can turn it on.
EOF
}

REPORT_ONLY=0
while [ $# -gt 0 ]; do
  case "$1" in
    --once) shift ;;
    --report-only) REPORT_ONLY=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "Error: unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

# DRY_RUN: read directly by lib/solver-offload-remote-lib.sh's _remote_exec -- the SAME seam
# solver-offload-reap.sh's own --fetch mode stubs for hermetic testing, via
# SOLVER_OFFLOAD_REMOTE_DRY_RUN (this script has no --dry-run flag of its own; there is nothing
# for it to provision or destroy directly).
DRY_RUN="${SOLVER_OFFLOAD_REMOTE_DRY_RUN:-0}"
REAP_SCRIPT="${SCRIPT_DIR}/solver-offload-reap.sh"

DESTROY_ENABLED="$(solver_offload_sweep_destroy_enabled)"
if [ "$REPORT_ONLY" -eq 1 ]; then
  DESTROY_ENABLED="false"
fi

EXIT_CODE=0
OPEN_COUNT=0

# sweep_ceiling_exceeded <run_id> -- the same arithmetic as solver-offload-run.sh's own
# inrun_ceiling_exceeded(), computed independently here because the sweep runs in a separate
# process and cannot share that function directly. Echoes its own [FAIL] line on a positive
# verdict (return 0); silent and returns 1 when not exceeded OR when the ceiling cannot be
# checked at all (no in-force value and no readable policy ceiling, or a price-table miss) --
# matching every other ceiling check in this extension's stance that a ceiling which cannot be
# checked has not been met.
sweep_ceiling_exceeded() {
  local run_id="$1"
  local ceiling_in_force provider server_type location reference elapsed_epoch now_epoch
  local elapsed_s billed_hours next_hours shape hourly_usd projected
  ceiling_in_force="$(runstate_get_field "$run_id" "ceiling_usd_in_force" 2>/dev/null || true)"
  if [ -z "$ceiling_in_force" ] || [ "$ceiling_in_force" = "null" ]; then
    ceiling_in_force="$(solver_offload_ceiling_usd 2>/dev/null || true)"
  fi
  [ -n "$ceiling_in_force" ] || return 1
  provider="$(runstate_get_field "$run_id" "provider" 2>/dev/null || true)"
  server_type="$(runstate_get_field "$run_id" "server_type" 2>/dev/null || true)"
  location="$(runstate_get_field "$run_id" "location" 2>/dev/null || true)"
  reference="$(runstate_get_field "$run_id" "build_dispatched_at" 2>/dev/null || true)"
  [ -n "$reference" ] && [ "$reference" != "null" ] || reference="$(runstate_get_field "$run_id" "opened_at" 2>/dev/null || true)"
  [ -n "$reference" ] || return 1
  elapsed_epoch="$(date -u -d "$reference" +%s 2>/dev/null)" || return 1
  now_epoch="$(date -u +%s)"
  elapsed_s=$(( now_epoch - elapsed_epoch ))
  [ "$elapsed_s" -lt 0 ] && elapsed_s=0
  billed_hours="$(cost_billed_hours "$elapsed_s")"
  next_hours=$(( billed_hours + 1 ))
  if ! shape="$(cost_lookup_shape "$provider" "$server_type" "$location")"; then
    echo "[WARN] sweep: no price-table entry for ${provider}/${server_type}/${location} -- the in-run ceiling cannot be checked for run '${run_id}'; treating as not exceeded" >&2
    return 1
  fi
  hourly_usd="$(echo "$shape" | jq -r '.hourly_usd')"
  projected="$(awk -v h="$next_hours" -v r="$hourly_usd" 'BEGIN { printf "%.6f", h * r }')"
  if awk -v p="$projected" -v c="$ceiling_in_force" 'BEGIN { exit !(p > c) }'; then
    echo "[FAIL] sweep: run '${run_id}' -- the in-run ceiling of \$${ceiling_in_force} would be exceeded by the next billed hour -- ${billed_hours} billed hour(s) elapsed, projected next-hour total \$${projected}" >&2
    return 0
  fi
  return 1
}

# sweep_build_done_sentinel_path <run_id> -- echoes the remote build-done sentinel's path: the
# real, fixed /root/offload-build.done under real mode, or a per-run scratch stand-in under
# DRY_RUN=1 -- the SAME SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT / `solver-offload-fetch-<run_id>`
# naming convention solver-offload-reap.sh's own --fetch mode uses for ITS scratch stand-ins, so
# a test that pre-seeds one location is pre-seeding exactly what both this check and a
# subsequent --fetch call (if this pass invokes one) will read.
sweep_build_done_sentinel_path() {
  local run_id="$1"
  if [ "$DRY_RUN" -eq 1 ]; then
    local scratch_root="${SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT:-$(mktemp -d)}/solver-offload-fetch-${run_id}"
    mkdir -p "$scratch_root"
    echo "${scratch_root}/offload-build.done"
  else
    echo "/root/offload-build.done"
  fi
}

while IFS= read -r run_id; do
  [ -n "$run_id" ] || continue
  # Defensive, silent candidate re-exclusion: runstate_list_open is already candidate-free
  # (Phase 1's own fix), but this is a second, cheap, independent check against a record written
  # by an older path or a future enumeration site -- never relied on as the only one.
  candidate="$(runstate_get_field "$run_id" "candidate" 2>/dev/null || true)"
  [ "$candidate" = "true" ] && continue

  OPEN_COUNT=$((OPEN_COUNT + 1))
  host_ip="$(runstate_get_field "$run_id" "host_ip" 2>/dev/null || true)"
  root_package="$(runstate_get_field "$run_id" "root_package" 2>/dev/null || true)"

  echo "=== run: ${run_id} ==="

  # ADDRESS UNKNOWN: no host_ip recorded. Never escalated to a provider listing.
  if [ -z "$host_ip" ] || [ "$host_ip" = "null" ]; then
    echo "[REPORT] run '${run_id}': address unknown (no host_ip recorded) -- left up, reported"
    offload_notify "normal" "Offload sweep: machine left up" "run ${run_id}: address unknown (no host_ip recorded)"
    if sweep_ceiling_exceeded "$run_id"; then
      echo "[REPORT] run '${run_id}': also over its ceiling and unreachable -- a machine nobody can reach still bills"
      if [ "$DESTROY_ENABLED" = "true" ]; then
        if bash "$REAP_SCRIPT" "$run_id"; then
          offload_notify "critical" "Offload sweep: machine destroyed" "run ${run_id}: over ceiling and address unknown -- destroyed via plain reap"
        else
          EXIT_CODE=1
          offload_notify "critical" "Offload sweep: destroy failed" "run ${run_id}: over ceiling and address unknown -- plain reap failed"
        fi
      else
        echo "[WOULD RUN] bash ${REAP_SCRIPT} ${run_id}"
      fi
    fi
    continue
  fi

  # root_package absent: no fetch is possible without it -- lands in the same bucket as address
  # unknown, checked BEFORE any live SSH call (cheaper, and this can override even a successful
  # sentinel read: no package means no fetch, regardless of what the remote says).
  if [ -z "$root_package" ] || [ "$root_package" = "null" ]; then
    echo "[REPORT] run '${run_id}': no root_package recorded -- no fetch is possible, left up, reported"
    offload_notify "normal" "Offload sweep: machine left up" "run ${run_id}: no root_package recorded, no fetch possible"
    if sweep_ceiling_exceeded "$run_id"; then
      if [ "$DESTROY_ENABLED" = "true" ]; then
        if bash "$REAP_SCRIPT" "$run_id"; then
          offload_notify "critical" "Offload sweep: machine destroyed" "run ${run_id}: over ceiling, no root_package -- destroyed via plain reap"
        else
          EXIT_CODE=1
          offload_notify "critical" "Offload sweep: destroy failed" "run ${run_id}: over ceiling, no root_package -- plain reap failed"
        fi
      else
        echo "[WOULD RUN] bash ${REAP_SCRIPT} ${run_id}"
      fi
    fi
    continue
  fi

  # BUILD ENDED vs STILL BUILDING: the one live call this pass makes for this record -- a
  # single sentinel check, never an SSH-authenticated provider_wait_ready round-trip.
  SENTINEL_PATH="$(sweep_build_done_sentinel_path "$run_id")"
  SENTINEL_CHECK="$(_remote_exec "$host_ip" "test -f ${SENTINEL_PATH} && echo SENTINEL_DONE || echo SENTINEL_WAIT")"
  SENTINEL_RC=$?
  if [ "$SENTINEL_RC" -ne 0 ] || [ -z "$SENTINEL_CHECK" ]; then
    echo "[REPORT] run '${run_id}': SSH to ${host_ip} failed -- unreachable, left up, reported"
    offload_notify "normal" "Offload sweep: machine left up" "run ${run_id}: SSH to ${host_ip} failed, unreachable"
    if sweep_ceiling_exceeded "$run_id"; then
      echo "[REPORT] run '${run_id}': also over its ceiling and unreachable -- a machine nobody can reach still bills"
      if [ "$DESTROY_ENABLED" = "true" ]; then
        if bash "$REAP_SCRIPT" "$run_id"; then
          offload_notify "critical" "Offload sweep: machine destroyed" "run ${run_id}: over ceiling and unreachable -- destroyed via plain reap"
        else
          EXIT_CODE=1
          offload_notify "critical" "Offload sweep: destroy failed" "run ${run_id}: over ceiling and unreachable -- plain reap failed"
        fi
      else
        echo "[WOULD RUN] bash ${REAP_SCRIPT} ${run_id}"
      fi
    fi
    continue
  fi

  if echo "$SENTINEL_CHECK" | grep -q "SENTINEL_DONE"; then
    echo "[REPORT] run '${run_id}': build ended"
    if [ "$DESTROY_ENABLED" = "true" ]; then
      if bash "$REAP_SCRIPT" --fetch "$run_id" --package "$root_package"; then
        offload_notify "critical" "Offload sweep: machine destroyed" "run ${run_id}: build ended, fetched and destroyed"
      else
        EXIT_CODE=1
        echo "[REPORT] run '${run_id}': fetch failed -- record left open, machine left up (a later pass reclassifies as over-ceiling once this run crosses, which escalates)"
        offload_notify "critical" "Offload sweep: fetch failed" "run ${run_id}: build ended but the fetch failed -- record left open"
      fi
    else
      echo "[WOULD RUN] bash ${REAP_SCRIPT} --fetch ${run_id} --package ${root_package}"
    fi
    continue
  fi

  # Sentinel absent: still building. Decide over-ceiling vs under-ceiling.
  if sweep_ceiling_exceeded "$run_id"; then
    echo "[REPORT] run '${run_id}': over its ceiling -- stopping the remote build"
    if [ "$DESTROY_ENABLED" = "true" ]; then
      # TARGETED STOP (Decision D1): the dispatch's own process group, through the handle
      # offload_dispatch_pgid_path names, NEVER a command-line match -- the whole-run dispatch
      # wrapper's own BUILD_CMD argv contains the substring 'lake build' once per batch, so a
      # pattern match hits the wrapper itself, not only the build it means to stop (see this
      # extension's own cloud-offload.md for the full incident this replaced).
      if ! offload_dispatch_stop "$host_ip" "$run_id"; then
        # NO-HANDLE CASE (Decision D3): every run dispatched before this landed carries no
        # /root/offload-dispatch-<run_id>.pgid file. Never a silent skip and never a fallback to
        # the pattern kill -- report by name, leave the top-level wrapper running, and proceed to
        # fetch-then-destroy regardless. Billing is unaffected (every branch here ends in a
        # destroy attempt); what is given up is only the few seconds of quiescence the stop was
        # meant to buy the fetch.
        echo "[REPORT] run '${run_id}': no dispatch handle recorded (dispatched before this host's driver started writing one) -- the top-level dispatch wrapper is left running; proceeding to fetch-then-destroy regardless"
      fi
      # Each active batch's own containment boundary (unit, else pgid file) -- deterministic
      # from run_id alone, so discoverable for a pre-handle run too, independent of whether the
      # dispatch-level stop above found anything.
      for batch_n in $(offload_active_batch_nums "$host_ip"); do
        offload_batch_stop "$host_ip" "$run_id" "$batch_n"
      done
      sleep 2
      if bash "$REAP_SCRIPT" --fetch "$run_id" --package "$root_package"; then
        offload_notify "critical" "Offload sweep: machine destroyed" "run ${run_id}: over its ceiling -- stopped, fetched and destroyed"
      else
        echo "[REPORT] run '${run_id}': fetch failed after stopping the build -- escalating to a plain destroy so billing stops regardless"
        if bash "$REAP_SCRIPT" "$run_id"; then
          offload_notify "critical" "Offload sweep: fetch failed, machine destroyed" "run ${run_id}: fetch failed after stopping the build; escalated to a plain destroy"
        else
          EXIT_CODE=1
          offload_notify "critical" "Offload sweep: fetch failed" "run ${run_id}: fetch failed and the escalated plain destroy also failed"
        fi
      fi
    else
      echo "[WOULD RUN] bash ${REAP_SCRIPT} --fetch ${run_id} --package ${root_package}"
    fi
  else
    echo "[REPORT] run '${run_id}': still building, under its ceiling -- left up"
    offload_notify "normal" "Offload sweep: machine left up" "run ${run_id}: still building, under its ceiling"
  fi
done < <(runstate_list_open)

if [ "$OPEN_COUNT" -eq 0 ]; then
  echo "[REPORT] no open run records"
fi

exit "$EXIT_CODE"

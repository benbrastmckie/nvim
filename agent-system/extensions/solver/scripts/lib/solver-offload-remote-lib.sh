#!/usr/bin/env bash
# solver-offload-remote-lib.sh - The ONLY three functions that touch SSH/network/transfer for
# the solver extension's cloud offload transport: `_remote_exec`, `_remote_copy_to`, and
# `_remote_copy_from`. Shared by `solver-offload-run.sh` (the resumable nine-step transport) and
# `solver-offload-reap.sh` (the standalone reaper's `--fetch` mode), so exactly one definition of
# this seam exists -- a caller never re-derives its own copy of the dry-run/real-mode split.
#
# DRY-RUN: all three redirect to local stand-ins under `DRY_RUN=1` -- a caller sourcing this
# library sets that variable in its OWN scope before calling any of the three; this file reads
# it but never sets or exports it itself. Real mode uses ssh/scp/rsync against the real server
# IP.
#
# This file ALSO carries the four handle-based stop primitives shared by the driver
# (`solver-offload-run.sh`) and the standing sweep (`solver-offload-sweep.sh`), so both reach
# for handles named the SAME way rather than each deriving its own naming scheme. Every handle
# name here is fully determined by `run_id` (plus, for a batch, its number) -- never carried in
# the run record -- because every caller already holds `run_id` and already opens the same ssh
# seam these functions use (see `context/project/solver/domain/cloud-offload.md`'s "Stop Handle
# Naming Convention" subsection):
#   offload_dispatch_pgid_path <run_id>                     -- the dispatch handle's own path
#   offload_dispatch_stop <host_ip> <run_id>                -- stops the dispatch group; returns
#                                                               1 (no kill issued) when no handle
#                                                               file exists
#   offload_batch_stop <host_ip> <run_id> <batch_num>       -- stops one batch's own containment
#                                                               boundary (unit, else pgid file)
#   offload_active_batch_nums <host_ip>                     -- discovers the currently active
#                                                               batch numbers from the remote's
#                                                               own measurement files
#
# NEVER a command-line match: none of the four greps or matches a process by its argv. This
# library follows the sibling-library discipline: sourced only, never executed directly; sets
# no shell options of its own; never calls `exit`.

# _remote_exec <host> <cmd...> -- runs a command on the remote host (or, under dry-run, locally
# via bash -- the host argument is accepted but unused in that branch).
_remote_exec() {
  local host="$1"; shift
  if [ "$DRY_RUN" -eq 1 ]; then
    bash -c "$*"
  else
    ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o BatchMode=yes "root@${host}" "$@"
  fi
}

# _remote_copy_to <host> <local_path> <remote_path> -- copies local->remote (or, under dry-run,
# a local-to-local `cp -a`, treating <remote_path> as just another local path).
_remote_copy_to() {
  local host="$1" local_path="$2" remote_path="$3"
  if [ "$DRY_RUN" -eq 1 ]; then
    mkdir -p "$(dirname "$remote_path")"
    cp -a "$local_path" "$remote_path"
  else
    scp -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -q "$local_path" "root@${host}:${remote_path}"
  fi
}

# _remote_copy_from <host> <remote_path> <local_path> -- copies remote->local with checksum
# verification (or, under dry-run, a local `rsync -a --checksum`).
_remote_copy_from() {
  local host="$1" remote_path="$2" local_path="$3"
  mkdir -p "$local_path"
  if [ "$DRY_RUN" -eq 1 ]; then
    rsync -a --checksum "${remote_path}/" "${local_path}/"
  else
    rsync -a --checksum -e "ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR" "root@${host}:${remote_path}/" "${local_path}/"
  fi
}

# offload_dispatch_pgid_path <run_id> -- echoes the top-level dispatch handle's own path: the
# real, deterministic /root/offload-dispatch-<run_id>.pgid under real mode, or a per-run scratch
# stand-in under DRY_RUN=1 -- the SAME SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT /
# solver-offload-fetch-<run_id> naming convention solver-offload-sweep.sh's own
# sweep_build_done_sentinel_path() already uses, so one seeding location serves every reader
# (a test pre-seeding this path is pre-seeding exactly what offload_dispatch_stop below reads).
offload_dispatch_pgid_path() {
  local run_id="$1"
  if [ "$DRY_RUN" -eq 1 ]; then
    local scratch_root="${SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT:-$(mktemp -d)}/solver-offload-fetch-${run_id}"
    mkdir -p "$scratch_root"
    echo "${scratch_root}/offload-dispatch.pgid"
  else
    echo "/root/offload-dispatch-${run_id}.pgid"
  fi
}

# offload_dispatch_stop <host_ip> <run_id> -- stops the top-level dispatch's own process group,
# through the handle `offload_dispatch_pgid_path` names, NEVER through a command-line match.
# Reads that path; on a non-empty value, issues `kill -- -<pgid>` and returns 0. On an absent or
# empty file, returns 1 WITHOUT killing anything and without any command-line match -- this is
# the no-handle signal the caller (the sweep, per Decision D3) branches on, never an error.
offload_dispatch_stop() {
  local host_ip="$1" run_id="$2" pgid_path pgid
  pgid_path="$(offload_dispatch_pgid_path "$run_id")"
  pgid="$(_remote_exec "$host_ip" "cat ${pgid_path} 2>/dev/null" 2>/dev/null)"
  if [ -n "$pgid" ]; then
    _remote_exec "$host_ip" "kill -- -${pgid} >/dev/null 2>&1 || true"
    return 0
  fi
  return 1
}

# offload_batch_stop <host_ip> <run_id> <batch_num> -- stops ONLY this one batch's own remote
# processes, through its own containment boundary: `systemctl stop` on its own unit (primary
# path), or `kill -- -<PGID>` against its own captured process-group id read from
# /root/offload-batch-<N>.pgid (fallback path). NEVER matches by command line. The mode is
# discovered HERE, per call, by asking the remote whether this batch's own unit was ever loaded
# -- callable from a caller (the --attach resume loop, or the sweep) that recovers neither
# CONTAINMENT_MODE nor the batch-assembly arrays at all. A batch with no declared limit was
# never wrapped in its own unit/process-group at all (the byte-identical-when-unlimited
# guarantee), so calling this on an unlimited batch is a silent no-op on both paths -- neither
# case is an error.
offload_batch_stop() {
  local host_ip="$1" run_id="$2" batch_num="$3" unit_name pgid
  unit_name="solver-offload-batch-${batch_num}-${run_id}"
  if _remote_exec "$host_ip" "systemctl list-units --all --no-legend '${unit_name}.service' 2>/dev/null | grep -q ."; then
    _remote_exec "$host_ip" "systemctl stop ${unit_name} >/dev/null 2>&1; systemctl reset-failed ${unit_name} >/dev/null 2>&1 || true"
  else
    pgid="$(_remote_exec "$host_ip" "cat /root/offload-batch-${batch_num}.pgid 2>/dev/null" 2>/dev/null)"
    if [ -n "$pgid" ]; then
      _remote_exec "$host_ip" "kill -- -${pgid} >/dev/null 2>&1 || true"
    fi
  fi
}

# offload_active_batch_nums <host_ip> -- discovers the currently active batch numbers purely
# from the remote's own measurement files (a batch is "active" when its own measure file carries
# `start_epoch=` but not yet `end_epoch=`). SELF-SUFFICIENT BY DESIGN: reads nothing from this
# process's own local variables, so it is correct whether called from a fresh dispatch's own poll
# loop, a later --attach'd process, or the sweep, none of which share local memory of what an
# earlier process's batch-assembly loop ever decided. Echoes the discovered numbers newline-
# separated; echoes nothing when none are active.
offload_active_batch_nums() {
  local host_ip="$1"
  _remote_exec "$host_ip" "for f in /root/offload-batch-*-measure.txt; do [ -f \"\$f\" ] || continue; grep -q '^end_epoch=' \"\$f\" 2>/dev/null && continue; basename \"\$f\" | sed -n 's/^offload-batch-\\([0-9][0-9]*\\)-measure\\.txt\$/\\1/p'; done" 2>/dev/null
}

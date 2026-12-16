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
# This file follows the sibling-library discipline: sourced only, never executed directly; sets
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

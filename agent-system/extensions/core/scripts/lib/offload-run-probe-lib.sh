#!/usr/bin/env bash
# offload-run-probe-lib.sh - Core-side, OPTIONAL reader answering "does this caller's session
# own an open, progressing offload run?" for the two consumers that need it:
# orchestrate-dispatch-watchdog.sh (bounded re-arm of its outer bound) and
# orchestrate-cycle-postflight.sh (naming a still-running rented machine in the conclusion).
#
# CORE MUST NOT DEPEND ON THE SOLVER EXTENSION BEING LOADED. This library resolves the solver
# extension's own runstate/cost libraries through a guarded `[ -f "$path" ]` candidate array,
# covering both the deployed flat mirror and the source-store layout. When neither path
# resolves, every function below emits nothing and returns 0 (success, empty result) -- never a
# failure, and never a behavior difference from "no offload run exists" as far as any caller can
# observe. This is the ONE place that read lives, sourced by both consumers (D3): two
# independent guarded reads in two scripts would be exactly the two-copies-can-drift shape the
# stale-handoff gate widening elsewhere in this task's own work was written to avoid.
#
# OWNER IDENTITY: derived by calling the solver library's own `runstate_owner_identity` --
# never reimplemented here. An empty identity owns nothing (matches that library's own
# documented rule): a caller with no `SOLVER_OFFLOAD_OWNER`/`CLAUDE_CODE_SESSION_ID` env value
# set gets an empty result from `offload_probe_open_runs_owned`, identically to "no runs exist".
#
# Sourced (never executed) -- modelled structurally on scripts/lib/suite-selection-lib.sh:
#   - Sets no shell options (no `set -e`, no `set -u`, no `set -o pipefail`) -- sourcing this
#     file must never change the calling shell's error-handling behavior.
#   - Never calls `exit` -- every function below always returns 0.
#   - Every internal variable/function is prefixed `_orp_` and is explicitly unset before each
#     function returns, so sourcing this file never leaks state into the calling shell's
#     environment. The externally-facing names (`offload_probe_available`,
#     `offload_probe_open_runs_owned`) are deliberately NOT unset -- this library's public
#     contract.

# _orp_resolve_runstate_lib -- echoes the resolved path to solver-offload-runstate-lib.sh, or
# nothing if neither candidate layout exists. Candidate order: same-directory first (the deployed
# flat mirror, where every extension's scripts/lib/*.sh lands side by side in one
# .claude/scripts/lib/ directory -- the common case for a caller running from a deployed tree),
# then the source-store sibling-extension layout (relative to THIS file's own location, three
# levels up from core's own scripts/lib/ to agent-system/extensions/, then into solver's own
# scripts/lib/ -- for a caller running from the source store directly, e.g. this library's own
# test suite).
_orp_resolve_runstate_lib() {
  local _orp_lib_dir _orp_candidate
  _orp_lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
  for _orp_candidate in \
    "${_orp_lib_dir}/solver-offload-runstate-lib.sh" \
    "${_orp_lib_dir}/../../../solver/scripts/lib/solver-offload-runstate-lib.sh"; do
    if [ -n "$_orp_candidate" ] && [ -f "$_orp_candidate" ]; then
      echo "$_orp_candidate"
      unset -v _orp_lib_dir _orp_candidate
      return 0
    fi
  done
  unset -v _orp_lib_dir _orp_candidate
  return 1
}

# _orp_resolve_cost_lib -- same candidate-array idiom, independently, for
# solver-offload-cost-lib.sh. An absent cost library degrades `hourly_usd` to `null` without
# suppressing the run entry itself (see offload_probe_open_runs_owned below).
_orp_resolve_cost_lib() {
  local _orp_lib_dir _orp_candidate
  _orp_lib_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
  for _orp_candidate in \
    "${_orp_lib_dir}/solver-offload-cost-lib.sh" \
    "${_orp_lib_dir}/../../../solver/scripts/lib/solver-offload-cost-lib.sh"; do
    if [ -n "$_orp_candidate" ] && [ -f "$_orp_candidate" ]; then
      echo "$_orp_candidate"
      unset -v _orp_lib_dir _orp_candidate
      return 0
    fi
  done
  unset -v _orp_lib_dir _orp_candidate
  return 1
}

# offload_probe_available -- returns 0 when the runstate library resolved (and was sourced
# successfully), 1 otherwise. Callers MUST check this (or simply call
# offload_probe_open_runs_owned unconditionally, which already degrades to silence+0 on its
# own) before trusting a non-empty result as meaningful.
offload_probe_available() {
  local _orp_path
  _orp_path="$(_orp_resolve_runstate_lib)" || { unset -v _orp_path; return 1; }
  if [ -z "$_orp_path" ]; then
    unset -v _orp_path
    return 1
  fi
  # shellcheck disable=SC1090
  . "$_orp_path" 2>/dev/null || { unset -v _orp_path; return 1; }
  unset -v _orp_path
  command -v runstate_list_open >/dev/null 2>&1
}

# offload_probe_open_runs_owned [staleness_window_sec] -- emits one compact JSON object per
# open run owned by this caller's identity, one per line:
#   {run_id, provider, server_type, last_updated, age_sec, progressing, hourly_usd}
# `progressing` is true when `age_sec` falls within `staleness_window_sec` (default 300).
# `hourly_usd` is a number from cost_lookup_shape's own `hourly_usd` field, or JSON null when
# the cost library did not resolve or the shape lookup missed. Emits nothing (not an error) and
# returns 0 whenever: the runstate library did not resolve, the caller's own identity is empty,
# no open run exists, or no open run is owned by this caller. A FOREIGN-owned run, a closed run,
# and an unstamped record with an empty caller identity are all silently excluded, never emitted.
offload_probe_open_runs_owned() {
  local _orp_window="${1:-300}"
  local _orp_runstate_path _orp_cost_path _orp_identity _orp_run_id
  local _orp_owner _orp_last_updated _orp_provider _orp_server_type _orp_location
  local _orp_now _orp_age _orp_progressing _orp_hourly _orp_shape

  _orp_runstate_path="$(_orp_resolve_runstate_lib)"
  if [ -z "$_orp_runstate_path" ]; then
    unset -v _orp_window _orp_runstate_path _orp_cost_path _orp_identity _orp_run_id \
      _orp_owner _orp_last_updated _orp_provider _orp_server_type _orp_location \
      _orp_now _orp_age _orp_progressing _orp_hourly _orp_shape
    return 0
  fi
  # shellcheck disable=SC1090
  . "$_orp_runstate_path" 2>/dev/null
  if ! command -v runstate_list_open >/dev/null 2>&1; then
    unset -v _orp_window _orp_runstate_path _orp_cost_path _orp_identity _orp_run_id \
      _orp_owner _orp_last_updated _orp_provider _orp_server_type _orp_location \
      _orp_now _orp_age _orp_progressing _orp_hourly _orp_shape
    return 0
  fi

  _orp_identity="$(runstate_owner_identity)"
  if [ -z "$_orp_identity" ]; then
    # An empty identity owns nothing -- matches the runstate library's own documented rule.
    unset -v _orp_window _orp_runstate_path _orp_cost_path _orp_identity _orp_run_id \
      _orp_owner _orp_last_updated _orp_provider _orp_server_type _orp_location \
      _orp_now _orp_age _orp_progressing _orp_hourly _orp_shape
    return 0
  fi

  _orp_cost_path="$(_orp_resolve_cost_lib)"
  if [ -n "$_orp_cost_path" ]; then
    # shellcheck disable=SC1090
    . "$_orp_cost_path" 2>/dev/null
  fi

  _orp_now="$(date -u +%s 2>/dev/null || echo 0)"

  while IFS= read -r _orp_run_id; do
    [ -n "$_orp_run_id" ] || continue
    _orp_owner="$(runstate_get_field "$_orp_run_id" owner 2>/dev/null)"
    [ -n "$_orp_owner" ] || continue
    [ "$_orp_owner" = "$_orp_identity" ] || continue

    _orp_last_updated="$(runstate_get_field "$_orp_run_id" last_updated 2>/dev/null)"
    _orp_provider="$(runstate_get_field "$_orp_run_id" provider 2>/dev/null)"
    _orp_server_type="$(runstate_get_field "$_orp_run_id" server_type 2>/dev/null)"
    _orp_location="$(runstate_get_field "$_orp_run_id" location 2>/dev/null)"

    _orp_age=""
    if [ -n "$_orp_last_updated" ]; then
      _orp_age=$(( _orp_now - $(date -u -d "$_orp_last_updated" +%s 2>/dev/null \
        || date -u -j -f "%Y-%m-%dT%H:%M:%SZ" "$_orp_last_updated" +%s 2>/dev/null \
        || echo "$_orp_now") ))
      [ "$_orp_age" -lt 0 ] 2>/dev/null && _orp_age=0
    fi

    _orp_progressing="false"
    if [ -n "$_orp_age" ] && [ "$_orp_age" -le "$_orp_window" ] 2>/dev/null; then
      _orp_progressing="true"
    fi

    _orp_hourly="null"
    if [ -n "$_orp_cost_path" ] && command -v cost_lookup_shape >/dev/null 2>&1 \
       && [ -n "$_orp_provider" ] && [ -n "$_orp_server_type" ] && [ -n "$_orp_location" ]; then
      _orp_shape="$(cost_lookup_shape "$_orp_provider" "$_orp_server_type" "$_orp_location" 2>/dev/null)"
      if [ -n "$_orp_shape" ]; then
        _orp_hourly="$(echo "$_orp_shape" | jq -r '.hourly_usd // "null"' 2>/dev/null)"
        [ -n "$_orp_hourly" ] || _orp_hourly="null"
      fi
    fi

    jq -n -c \
      --arg run_id "$_orp_run_id" --arg provider "$_orp_provider" \
      --arg server_type "$_orp_server_type" --arg last_updated "$_orp_last_updated" \
      --argjson age_sec "${_orp_age:-null}" --argjson progressing "$_orp_progressing" \
      --argjson hourly_usd "$_orp_hourly" \
      '{run_id: $run_id, provider: $provider, server_type: $server_type,
        last_updated: $last_updated, age_sec: $age_sec, progressing: $progressing,
        hourly_usd: $hourly_usd}'
  done < <(runstate_list_open 2>/dev/null)

  unset -v _orp_window _orp_runstate_path _orp_cost_path _orp_identity _orp_run_id \
    _orp_owner _orp_last_updated _orp_provider _orp_server_type _orp_location \
    _orp_now _orp_age _orp_progressing _orp_hourly _orp_shape
  return 0
}

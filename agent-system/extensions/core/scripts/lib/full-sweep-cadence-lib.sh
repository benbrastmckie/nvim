#!/usr/bin/env bash
# full-sweep-cadence-lib.sh - The compensating mechanism context/contracts/batch-gate-stage.md's
# "Decisions Carried as Contract" section named as NOT YET BUILT when it rejected --gate8-touched:
# "narrowing the suite signal absent a periodic full-sweep cadence would trade that signal away
# for a per-batch cost reduction with nothing yet built to compensate." This library builds that
# cadence, deliberately modelled as a sibling of scripts/lib/unmapped-fallback-lib.sh's own
# full-sweep-owed.jsonl shape (recorded_ts / discharged_ts-null-until-paid), never a divergent
# copy -- but WHOLE-TREE and repo-level rather than per-task: the question this ledger answers is
# "how long has it been since Gate 8's own suite-level signal last ran unnarrowed for this whole
# repository", not "does this one task's own touched path have a covering suite".
#
# THE LEDGER: <repo_root>/specs/.orchestration/full-sweep-cadence.jsonl, one JSON object per line:
#   {"recorded_ts": "<ISO8601>", "discharged_ts": null|"<ISO8601>", "scope": "narrowed",
#    "session_id": "..."}
# Append-only: a row is written only when a batch-gate close completes with Gate 8's own
# suite-level sweep NARROWED (i.e. --gate8-touched was supplied and actually narrowed the suite
# set) -- never when it ran full. A row is NEVER deleted; the only mutation ever applied to an
# existing row is the discharge stamp. `specs/.orchestration/` is already a directory-class
# member of runtime-file-patterns.sh's pattern set (see that file's own `**/.orchestration/`
# entry) -- no new runtime-file-pattern row is needed for this path.
#
# Exports FOUR functions:
#
#   full_sweep_cadence_bound_sec
#     stdout: the cadence bound in seconds, from ${FULL_SWEEP_CADENCE_MAX_AGE_SEC:-86400} (24
#     hours). DERIVATION: an `/orchestrate` invocation happens multiple times a day in ordinary
#     use, and Gate 8's own suite-level signal (the thing this cadence protects) is the batch's
#     one unconditional full-coverage check -- 24 hours bounds how stale that signal is allowed
#     to get before a narrowed close is refused, without forcing every single batch to pay full
#     depth. Env-overridable, same style as BATCH_GATE_BATTERY_TIMEOUT_SEC.
#
#   full_sweep_cadence_is_owed <repo_root>
#     stdout: "true" or "false". FAIL-SAFE TOWARD OWED: a missing ledger file, a malformed
#     (unparseable) line, or any internal error all resolve to "true" -- "owed" is the safe
#     default, since a repository that has never recorded ANY cadence state has correspondingly
#     never proven a full sweep ran recently either. "false" (clean) is returned ONLY when at
#     least one row exists, every row is well-formed, and the ledger's own newest row is either
#     discharged (scope resolved full and clean) within the bound, or there exists no OPEN row
#     older than the bound.
#
#   full_sweep_cadence_record_narrowed <repo_root> <session_id>
#     Appends one open row (discharged_ts: null) UNLESS an open row for THIS session_id already
#     exists (idempotent within one session -- a defensive guard; a real caller invokes this at
#     most once per invocation). Fail-open: mkdir -p's the directory; any failure degrades to a
#     silent no-op, never an abort.
#
#   full_sweep_cadence_discharge <repo_root> <discharge_ts>
#     Stamps discharged_ts on every currently-open row. stdout: the count of rows discharged.
#     Fail-open; a missing/empty ledger discharges 0 rows, never an error.
#
# Sourced (never executed): no shell options set, no `exit` ever called, internal names prefixed
# `_fscl_`.

_fscl_ledger_path() {
  local _fscl_repo_root="$1"
  printf '%s/specs/.orchestration/full-sweep-cadence.jsonl\n' "$_fscl_repo_root"
}

full_sweep_cadence_bound_sec() {
  printf '%s\n' "${FULL_SWEEP_CADENCE_MAX_AGE_SEC:-86400}"
  return 0
}

full_sweep_cadence_is_owed() {
  local _fscl_repo_root="${1:?full_sweep_cadence_is_owed: repo_root required}"
  local _fscl_file
  _fscl_file="$(_fscl_ledger_path "$_fscl_repo_root")"

  if [ ! -f "$_fscl_file" ]; then
    printf 'true\n'
    return 0
  fi

  # Validate every line parses; any malformed line fail-safes the whole predicate toward owed.
  if ! jq -s '.' "$_fscl_file" >/dev/null 2>&1; then
    printf 'true\n'
    return 0
  fi

  local _fscl_now_epoch _fscl_bound
  _fscl_now_epoch="$(date -u +%s 2>/dev/null)" || { printf 'true\n'; return 0; }
  _fscl_bound="$(full_sweep_cadence_bound_sec)"

  # Owed iff at least one OPEN row (discharged_ts == null) is older than the bound. A fresh open
  # row (just recorded this invocation) is NOT itself owed yet -- it only becomes owed once its
  # own age exceeds the bound, giving the repository the full cadence window before the next
  # narrowed close is refused.
  local _fscl_oldest_open_epoch
  _fscl_oldest_open_epoch="$(jq -s -r '
    [.[] | select(.discharged_ts == null) | .recorded_ts] | sort | .[0] // ""
  ' "$_fscl_file" 2>/dev/null)" || _fscl_oldest_open_epoch=""

  if [ -z "$_fscl_oldest_open_epoch" ]; then
    printf 'false\n'
    return 0
  fi

  local _fscl_oldest_epoch
  _fscl_oldest_epoch="$(date -u -d "$_fscl_oldest_open_epoch" +%s 2>/dev/null)" || {
    # An unparseable timestamp on an otherwise-well-formed row is itself a malformed-ledger case.
    printf 'true\n'
    return 0
  }

  local _fscl_age=$(( _fscl_now_epoch - _fscl_oldest_epoch ))
  if [ "$_fscl_age" -gt "$_fscl_bound" ]; then
    printf 'true\n'
  else
    printf 'false\n'
  fi
  return 0
}

full_sweep_cadence_record_narrowed() {
  local _fscl_repo_root="${1:?full_sweep_cadence_record_narrowed: repo_root required}"
  local _fscl_session_id="${2:?full_sweep_cadence_record_narrowed: session_id required}"
  {
    local _fscl_file _fscl_dir
    _fscl_file="$(_fscl_ledger_path "$_fscl_repo_root")"
    _fscl_dir="$(dirname "$_fscl_file")"
    mkdir -p "$_fscl_dir" 2>/dev/null || return 0

    if [ -f "$_fscl_file" ]; then
      local _fscl_open_for_session
      _fscl_open_for_session="$(jq -s --arg sid "$_fscl_session_id" \
        '[.[] | select(.discharged_ts == null and .session_id == $sid)] | length' \
        "$_fscl_file" 2>/dev/null)"
      case "$_fscl_open_for_session" in ''|*[!0-9]*) _fscl_open_for_session=0 ;; esac
      [ "$_fscl_open_for_session" -gt 0 ] && return 0
    fi

    local _fscl_ts
    _fscl_ts="$(date -u +%Y-%m-%dT%H:%M:%SZ 2>/dev/null)" || return 0
    local _fscl_row
    _fscl_row="$(jq -n -c --arg ts "$_fscl_ts" --arg sid "$_fscl_session_id" \
      '{recorded_ts: $ts, discharged_ts: null, scope: "narrowed", session_id: $sid}' 2>/dev/null)" || return 0
    [ -z "$_fscl_row" ] && return 0
    printf '%s\n' "$_fscl_row" >> "$_fscl_file" 2>/dev/null
  } 2>/dev/null
  return 0
}

full_sweep_cadence_discharge() {
  local _fscl_repo_root="${1:?full_sweep_cadence_discharge: repo_root required}"
  local _fscl_discharge_ts="${2:?full_sweep_cadence_discharge: discharge_ts required}"
  local _fscl_file
  _fscl_file="$(_fscl_ledger_path "$_fscl_repo_root")"

  if [ ! -f "$_fscl_file" ]; then
    printf '0\n'
    return 0
  fi

  local _fscl_open_before
  _fscl_open_before="$(jq -s '[.[] | select(.discharged_ts == null)] | length' "$_fscl_file" 2>/dev/null)"
  case "$_fscl_open_before" in ''|*[!0-9]*) _fscl_open_before=0 ;; esac
  if [ "$_fscl_open_before" -eq 0 ]; then
    printf '0\n'
    return 0
  fi

  if jq -c --arg ts "$_fscl_discharge_ts" \
    'if .discharged_ts == null then .discharged_ts = $ts else . end' \
    "$_fscl_file" > "${_fscl_file}.tmp" 2>/dev/null && mv "${_fscl_file}.tmp" "$_fscl_file" 2>/dev/null; then
    printf '%s\n' "$_fscl_open_before"
  else
    rm -f "${_fscl_file}.tmp" 2>/dev/null
    printf '0\n'
  fi
  return 0
}

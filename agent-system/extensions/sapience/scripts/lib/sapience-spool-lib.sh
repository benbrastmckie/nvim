#!/usr/bin/env bash
# sapience-spool-lib.sh - Durable local spool for a Sapience postflight note that failed to
# post through sapience-remember.sh, plus the primitives postflight-sapience-notes.sh uses to
# replay a spooled note on a later run.
#
# Filesystem and jq only -- no HTTP, no network call of any kind. The spool directory (caller-
# resolved; see postflight-sapience-notes.sh's own resolve_checkout_toplevel-based rooting) holds
# exactly four entries: a self-ignoring `.gitignore` ("*"), the `notes.jsonl` data file (one JSON
# object per line), and two lock files -- `.drain.lock` (non-blocking, held by the CALLER across
# its own network calls for the duration of one drain pass) and `.data.lock` (blocking, held only
# for the duration of one read-modify-write cycle inside this library). Directory mode 0700,
# every file inside it mode 0600. Every mutating rewrite goes through a temp file created in the
# SAME directory (so the final `mv` is an atomic same-filesystem rename) and preserves any
# unparseable line in `notes.jsonl` verbatim rather than dropping it.
#
# Entry fields (one JSON object per line): subject, value, predicate, ko_type, confidence,
# source_loc, plus the underscore-prefixed bookkeeping fields `_hash`, `_staged_at`, `_attempts`,
# `_last_error`, `_parked`, `_task`. NEVER a token, a project key, or any other credential --
# this library has no HTTP surface to misuse one on even if it were stored.
#
# _hash is the first 16 hex characters of sha256 over subject, predicate, and value joined by
# the byte 0x1f, with an absent/empty predicate read as "finding is" (sapience-remember.sh's own
# default) -- see spool_hash below. It is the sole dedupe key: spool_append is a no-op when an
# entry with the same hash is already queued (parked or not), and the postflight caller is
# expected to skip a live note whose hash is already queued for the same reason.
#
# CONTRACT (mirrors lib/common.sh's and lib/sapience-api-lib.sh's own contract):
#   - Sets no shell options of its own (no `set -e`/`-u`/`-o pipefail`) -- sourcing this file
#     must never change the calling script's error-handling behavior.
#   - Every internal helper is prefixed `_spool_`; every public function is prefixed `spool_`.
#     Every local variable is explicitly `local` and explicitly `unset` before the function
#     returns, so sourcing this file never leaks state into the calling shell's environment --
#     EXCEPT the two fixed file descriptors spool_drain_lock_try/_release manage on purpose (see
#     their own headers below): a drain lock must outlive the single function call that acquires
#     it, because the caller holds it open across its own network calls.
#   - Every mutating function (spool_append, spool_remove, spool_record_failure, spool_park) and
#     every read that must not race a concurrent rewrite (spool_has_hash, spool_list_replayable)
#     wraps its locked body in its OWN subshell keyed to a fixed descriptor (fd 8) on
#     `.data.lock` -- so a failure mid-rewrite cannot leave an open file descriptor or a
#     half-applied state in the CALLING shell, and the lock is released the instant the subshell
#     exits, success or failure alike.
#   - A miss, a not-found hash, or any filesystem/jq failure is signalled by a non-zero return,
#     never by a crash -- this library never calls `exit` in the caller's own shell (only inside
#     its own locked subshells, where `exit` ends the subshell, not the caller).
#
# Usage (postflight-sapience-notes.sh):
#   SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
#   if [ -f "${SCRIPT_DIR}/lib/sapience-spool-lib.sh" ]; then
#     # shellcheck disable=SC1091
#     source "${SCRIPT_DIR}/lib/sapience-spool-lib.sh"
#     SPOOL_LIB_AVAILABLE="true"
#   fi
#   spool_dir="${repo_toplevel}/specs/.sapience-spool"
#   spool_append "$spool_dir" "$subject" "$value" "$predicate" "$ko_type" "$confidence" \
#     "$source_loc" "$task_number" || echo "could not persist to spool" >&2
#   if spool_drain_lock_try "$spool_dir"; then
#     while IFS= read -r entry; do
#       ...
#     done < <(spool_list_replayable "$spool_dir")
#     spool_drain_lock_release
#   fi

# spool_hash <subject> <predicate> <value> -- echoes the 16-hex-character dedupe hash: the first
# 16 hex characters of sha256 over "<subject>\x1f<predicate>\x1f<value>", with an empty
# <predicate> read as "finding is". Piped from `jq -j` (not plain `jq`) so jq's own
# trailing-newline-after-output behavior cannot itself alter what gets hashed when <value> ends
# in a newline. Echoes empty string (never a non-zero exit) on a jq or sha256sum failure.
spool_hash() {
  local _sh_subject="${1:-}" _sh_predicate="${2:-}" _sh_value="${3:-}"
  [ -n "$_sh_predicate" ] || _sh_predicate="finding is"
  jq -j -n --arg s "$_sh_subject" --arg p "$_sh_predicate" --arg v "$_sh_value" \
    '$s + "\u001f" + $p + "\u001f" + $v' 2>/dev/null \
    | sha256sum 2>/dev/null | cut -c1-16
  unset _sh_subject _sh_predicate _sh_value
  return 0
}

# spool_init <dir> -- creates <dir> (mode 0700) and, for each of .gitignore ("*"), notes.jsonl,
# .data.lock, and .drain.lock that does not yet exist, creates it empty (mode 0600). Idempotent:
# a second call against an already-initialized spool touches nothing it does not have to.
# Returns 1 if <dir> itself could not be created or notes.jsonl could not be created; a failed
# chmod is never fatal (best-effort permission tightening, not a correctness requirement on
# every filesystem).
spool_init() {
  local _si_dir="${1:-}"
  [ -n "$_si_dir" ] || return 1
  mkdir -p "$_si_dir" 2>/dev/null || { unset _si_dir; return 1; }
  chmod 0700 "$_si_dir" 2>/dev/null || true
  if [ ! -f "${_si_dir}/.gitignore" ]; then
    printf '*\n' > "${_si_dir}/.gitignore" 2>/dev/null || true
    chmod 0600 "${_si_dir}/.gitignore" 2>/dev/null || true
  fi
  if [ ! -f "${_si_dir}/notes.jsonl" ]; then
    : > "${_si_dir}/notes.jsonl" 2>/dev/null || { unset _si_dir; return 1; }
    chmod 0600 "${_si_dir}/notes.jsonl" 2>/dev/null || true
  fi
  if [ ! -f "${_si_dir}/.data.lock" ]; then
    : > "${_si_dir}/.data.lock" 2>/dev/null || true
    chmod 0600 "${_si_dir}/.data.lock" 2>/dev/null || true
  fi
  if [ ! -f "${_si_dir}/.drain.lock" ]; then
    : > "${_si_dir}/.drain.lock" 2>/dev/null || true
    chmod 0600 "${_si_dir}/.drain.lock" 2>/dev/null || true
  fi
  unset _si_dir
  return 0
}

# _spool_atomic_replace <dir> <tmp_file> -- chmod 0600 then `mv` <tmp_file> (which MUST already
# live inside <dir>, so the rename is same-filesystem and atomic) onto <dir>/notes.jsonl. Returns
# the `mv` exit status.
_spool_atomic_replace() {
  local _sar_dir="$1" _sar_tmp="$2" _sar_rc
  chmod 0600 "$_sar_tmp" 2>/dev/null || true
  mv "$_sar_tmp" "${_sar_dir}/notes.jsonl" 2>/dev/null
  _sar_rc=$?
  unset _sar_dir _sar_tmp
  return $_sar_rc
}

# spool_has_hash <dir> <hash> -- returns 0 if an entry with ._hash == <hash> exists in
# notes.jsonl (parked or not), 1 otherwise. Held under a SHARED `.data.lock` so it cannot observe
# a half-written rewrite. An unparseable line is silently skipped, never fatal.
spool_has_hash() {
  local _shh_dir="${1:-}" _shh_hash="${2:-}" _shh_line _shh_rc
  spool_init "$_shh_dir" || { unset _shh_dir _shh_hash; return 1; }
  (
    exec 8>"${_shh_dir}/.data.lock" 2>/dev/null || exit 1
    flock -s 8 2>/dev/null || exit 1
    while IFS= read -r _shh_line || [ -n "$_shh_line" ]; do
      [ -z "$_shh_line" ] && continue
      if printf '%s' "$_shh_line" | jq -e --arg h "$_shh_hash" '(._hash // "") == $h' >/dev/null 2>&1; then
        exit 0
      fi
    done < "${_shh_dir}/notes.jsonl"
    exit 1
  )
  _shh_rc=$?
  unset _shh_dir _shh_hash _shh_line
  return $_shh_rc
}

# spool_append <dir> <subject> <value> <predicate> <ko_type> <confidence> <source_loc> <task> --
# appends a new entry unless its dedupe hash (spool_hash) is already queued, in which case this
# is a no-op returning 0 (NOT an error -- the note is already durably represented). Held under
# an EXCLUSIVE `.data.lock`. Returns 1 if the note could not be persisted (directory/lock/write
# failure, or <subject>/<value> hashing to an empty string).
spool_append() {
  local _sa_dir="${1:-}" _sa_subject="${2:-}" _sa_value="${3:-}" _sa_predicate="${4:-}"
  local _sa_ko_type="${5:-}" _sa_confidence="${6:-}" _sa_source_loc="${7:-}" _sa_task="${8:-}"
  local _sa_hash _sa_rc

  spool_init "$_sa_dir" || {
    unset _sa_dir _sa_subject _sa_value _sa_predicate _sa_ko_type _sa_confidence _sa_source_loc _sa_task
    return 1
  }
  _sa_hash="$(spool_hash "$_sa_subject" "$_sa_predicate" "$_sa_value")"
  if [ -z "$_sa_hash" ]; then
    unset _sa_dir _sa_subject _sa_value _sa_predicate _sa_ko_type _sa_confidence _sa_source_loc _sa_task _sa_hash
    return 1
  fi

  (
    exec 8>"${_sa_dir}/.data.lock" 2>/dev/null || exit 1
    flock -x 8 2>/dev/null || exit 1

    while IFS= read -r _sa_line || [ -n "$_sa_line" ]; do
      [ -z "$_sa_line" ] && continue
      if printf '%s' "$_sa_line" | jq -e --arg h "$_sa_hash" '(._hash // "") == $h' >/dev/null 2>&1; then
        exit 0
      fi
    done < "${_sa_dir}/notes.jsonl"

    _sa_now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
    _sa_entry="$(jq -cn \
      --arg subject "$_sa_subject" --arg value "$_sa_value" \
      --arg predicate "$_sa_predicate" --arg ko_type "$_sa_ko_type" \
      --arg confidence "$_sa_confidence" --arg source_loc "$_sa_source_loc" \
      --arg task "$_sa_task" --arg hash "$_sa_hash" --arg staged_at "$_sa_now" \
      '{
        subject: $subject,
        value: $value,
        predicate: (if $predicate == "" then "finding is" else $predicate end),
        ko_type: (if $ko_type == "" then "insight" else $ko_type end),
        confidence: (if $confidence == "" then 0.8 else ($confidence | tonumber) end)
      }
      + (if $source_loc != "" then {source_loc: $source_loc} else {} end)
      + {
          _hash: $hash,
          _staged_at: $staged_at,
          _attempts: 0,
          _last_error: "",
          _parked: false,
          _task: $task
        }' 2>/dev/null)"
    [ -n "$_sa_entry" ] || exit 1
    printf '%s\n' "$_sa_entry" >> "${_sa_dir}/notes.jsonl" || exit 1
    chmod 0600 "${_sa_dir}/notes.jsonl" 2>/dev/null || true
    exit 0
  )
  _sa_rc=$?
  unset _sa_dir _sa_subject _sa_value _sa_predicate _sa_ko_type _sa_confidence _sa_source_loc _sa_task _sa_hash
  return $_sa_rc
}

# spool_list_replayable <dir> -- echoes every entry with `._parked` false (absent reads as
# false), one compact JSON object per line, in the file's own order (oldest first -- the order
# spool_append/spool_record_failure's tail-move maintain). Held under a SHARED `.data.lock` for
# the duration of the scan. Never caps the count itself -- the caller applies its own per-run
# ceiling while iterating. Echoes nothing (not an error) on a missing/empty spool.
spool_list_replayable() {
  local _slr_dir="${1:-}" _slr_line
  spool_init "$_slr_dir" || { unset _slr_dir; return 0; }
  (
    exec 8>"${_slr_dir}/.data.lock" 2>/dev/null || exit 1
    flock -s 8 2>/dev/null || exit 1
    while IFS= read -r _slr_line || [ -n "$_slr_line" ]; do
      [ -z "$_slr_line" ] && continue
      printf '%s' "$_slr_line" | jq -ce 'select((._parked // false) == false)' 2>/dev/null
    done < "${_slr_dir}/notes.jsonl"
    exit 0
  )
  unset _slr_dir _slr_line
  return 0
}

# spool_remove <dir> <hash> -- removes the entry whose ._hash == <hash> from notes.jsonl, via a
# full rewrite that preserves every other line (including an unparseable one) verbatim and in
# its original relative order. Held under an EXCLUSIVE `.data.lock`. Returns 1 if no entry with
# that hash was found (the file is left untouched) or on any write failure.
spool_remove() {
  local _sr_dir="${1:-}" _sr_hash="${2:-}"
  local _sr_tmp _sr_line _sr_found _sr_rc
  spool_init "$_sr_dir" || { unset _sr_dir _sr_hash; return 1; }
  (
    exec 8>"${_sr_dir}/.data.lock" 2>/dev/null || exit 1
    flock -x 8 2>/dev/null || exit 1
    _sr_tmp="$(mktemp "${_sr_dir}/.notes.XXXXXX" 2>/dev/null)" || exit 1
    _sr_found=1
    while IFS= read -r _sr_line || [ -n "$_sr_line" ]; do
      [ -z "$_sr_line" ] && continue
      if [ "$_sr_found" -ne 0 ] && printf '%s' "$_sr_line" | jq -e --arg h "$_sr_hash" '(._hash // "") == $h' >/dev/null 2>&1; then
        _sr_found=0
        continue
      fi
      printf '%s\n' "$_sr_line" >> "$_sr_tmp"
    done < "${_sr_dir}/notes.jsonl"
    if [ "$_sr_found" -ne 0 ]; then
      rm -f "$_sr_tmp"
      exit 1
    fi
    _spool_atomic_replace "$_sr_dir" "$_sr_tmp"
  )
  _sr_rc=$?
  unset _sr_dir _sr_hash _sr_tmp _sr_line _sr_found
  return $_sr_rc
}

# spool_record_failure <dir> <hash> <error_message> -- finds the entry whose ._hash == <hash>,
# increments its ._attempts, sets ._last_error to <error_message>, and moves it to the TAIL of
# notes.jsonl (every other entry keeps its original relative order ahead of it) -- so one
# persistently-failing entry cannot block every other queued entry behind it on the next drain.
# Held under an EXCLUSIVE `.data.lock`. Returns 1 if no entry with that hash was found, or on any
# write failure.
spool_record_failure() {
  local _sf_dir="${1:-}" _sf_hash="${2:-}" _sf_error="${3:-}"
  local _sf_tmp _sf_line _sf_found _sf_matched _sf_rc
  spool_init "$_sf_dir" || { unset _sf_dir _sf_hash _sf_error; return 1; }
  (
    exec 8>"${_sf_dir}/.data.lock" 2>/dev/null || exit 1
    flock -x 8 2>/dev/null || exit 1
    _sf_tmp="$(mktemp "${_sf_dir}/.notes.XXXXXX" 2>/dev/null)" || exit 1
    _sf_found=1
    _sf_matched=""
    while IFS= read -r _sf_line || [ -n "$_sf_line" ]; do
      [ -z "$_sf_line" ] && continue
      if [ "$_sf_found" -ne 0 ] && printf '%s' "$_sf_line" | jq -e --arg h "$_sf_hash" '(._hash // "") == $h' >/dev/null 2>&1; then
        _sf_found=0
        _sf_matched="$(printf '%s' "$_sf_line" | jq -c --arg err "$_sf_error" \
          '(._attempts = ((._attempts // 0) + 1)) | (._last_error = $err)' 2>/dev/null)"
        continue
      fi
      printf '%s\n' "$_sf_line" >> "$_sf_tmp"
    done < "${_sf_dir}/notes.jsonl"
    if [ "$_sf_found" -ne 0 ] || [ -z "$_sf_matched" ]; then
      rm -f "$_sf_tmp"
      exit 1
    fi
    printf '%s\n' "$_sf_matched" >> "$_sf_tmp"
    _spool_atomic_replace "$_sf_dir" "$_sf_tmp"
  )
  _sf_rc=$?
  unset _sf_dir _sf_hash _sf_error _sf_tmp _sf_line _sf_found _sf_matched
  return $_sf_rc
}

# spool_park <dir> <hash> -- sets ._parked = true on the entry whose ._hash == <hash>, in place
# (no tail move -- a parked entry is already excluded from spool_list_replayable by its own
# filter, so its position in the file no longer affects drain order). Held under an EXCLUSIVE
# `.data.lock`. Returns 1 if no entry with that hash was found, or on any write failure.
spool_park() {
  local _sp_dir="${1:-}" _sp_hash="${2:-}"
  local _sp_tmp _sp_line _sp_found _sp_rc
  spool_init "$_sp_dir" || { unset _sp_dir _sp_hash; return 1; }
  (
    exec 8>"${_sp_dir}/.data.lock" 2>/dev/null || exit 1
    flock -x 8 2>/dev/null || exit 1
    _sp_tmp="$(mktemp "${_sp_dir}/.notes.XXXXXX" 2>/dev/null)" || exit 1
    _sp_found=1
    while IFS= read -r _sp_line || [ -n "$_sp_line" ]; do
      [ -z "$_sp_line" ] && continue
      if [ "$_sp_found" -ne 0 ] && printf '%s' "$_sp_line" | jq -e --arg h "$_sp_hash" '(._hash // "") == $h' >/dev/null 2>&1; then
        _sp_found=0
        printf '%s' "$_sp_line" | jq -c '._parked = true' 2>/dev/null >> "$_sp_tmp"
        continue
      fi
      printf '%s\n' "$_sp_line" >> "$_sp_tmp"
    done < "${_sp_dir}/notes.jsonl"
    if [ "$_sp_found" -ne 0 ]; then
      rm -f "$_sp_tmp"
      exit 1
    fi
    _spool_atomic_replace "$_sp_dir" "$_sp_tmp"
  )
  _sp_rc=$?
  unset _sp_dir _sp_hash _sp_tmp _sp_line _sp_found
  return $_sp_rc
}

# spool_drain_lock_try <dir> -- attempts a NON-BLOCKING exclusive lock on <dir>/.drain.lock using
# A FIXED DESCRIPTOR (fd 7) OPENED IN THE CALLING SHELL, deliberately NOT scoped to a subshell:
# this lock must stay held across the CALLER's own network calls (the whole drain pass in
# postflight-sapience-notes.sh), which this library has no visibility into and cannot wrap.
# Returns 0 if the lock was acquired (fd 7 is now open in the caller and MUST be released via
# spool_drain_lock_release when the drain pass ends, success or failure alike); returns 1 if the
# lock is already held elsewhere (fd 7 is NOT left open in that case) or on any error.
spool_drain_lock_try() {
  local _sdl_dir="${1:-}"
  spool_init "$_sdl_dir" || { unset _sdl_dir; return 1; }
  exec 7>"${_sdl_dir}/.drain.lock" 2>/dev/null || { unset _sdl_dir; return 1; }
  if flock -n -x 7 2>/dev/null; then
    unset _sdl_dir
    return 0
  fi
  exec 7>&- 2>/dev/null || true
  unset _sdl_dir
  return 1
}

# spool_drain_lock_release -- releases the fd-7 drain lock opened by spool_drain_lock_try. Safe
# to call even when no lock is currently held (closing an already-closed fd under 2>/dev/null is
# a silent no-op).
spool_drain_lock_release() {
  exec 7>&- 2>/dev/null || true
  return 0
}

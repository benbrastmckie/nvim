#!/usr/bin/env bash
# reap-tmp-sweep.sh - Two age-threshold-gated sweeps over /tmp that `claude-refresh.sh`'s
# existing passes do not reach:
#
#   scratchpad-reap   Dead Claude Code scratchpad session directories under
#                      /tmp/claude-$UID/-<project-slug>/<session-uuid>/.
#   litter-reap        Four enumerated, pattern-allow-listed agent-test litter families
#                      directly under /tmp.
#
# Both subcommands share this file (modeled on task-lock.sh's own `reap`/`session-reap` shape:
# one script, two independently-gated sweeps, two Pass Inventory rows) and the same helpers
# below: an overridable root resolver, an ownership test, an epoch-second age cut, and a
# batched sizer.
#
# WHY NOT claude-refresh.sh: this script is invoked from skill-refresh/SKILL.md Steps 4.7/4.8,
# never from claude-refresh.sh's own main(), and is therefore NOT reached by the hourly
# claude-refresh.timer cadence (whose shipped ExecStart always passes --dry-run to
# claude-refresh.sh alone). See the task's plan Decision D1 for the full placement reasoning:
# claude-refresh.timer's report-only hourly cadence never reclaims a byte, while the age-
# threshold-only skill-Step gate below (identical in class to task-lock.sh reap / Steps 4-4.6)
# deletes past threshold on a plain /refresh with no flag -- strictly more reclamation for
# litter that regenerates daily than an hourly report that never acts.
#
# STALENESS CRITERION (scratchpad-reap): the RECURSIVE MAXIMUM mtime found anywhere inside a
# session directory's subtree, never the session directory's own mtime. A live measurement
# during this script's own development found a 2.9-hour divergence in the DANGEROUS direction
# -- a session directory's own mtime read STALER than its freshest descendant content, which
# would cause a dir-mtime-only reaper to delete a recently-written session. The recursive-max
# key is mandatory, not an optional refinement.
#
# SESSION-EXCLUSION: the invoking session is excluded by its own $CLAUDE_CODE_SESSION_ID
# (Claude Code's own per-process session identifier -- distinct from this agent system's
# sess_{timestamp}_{random} ids, which never appear in the /tmp directory tree), matched by
# exact basename equality against each depth-2 session directory. An unset or empty
# $CLAUDE_CODE_SESSION_ID excludes nothing (treated as "no exclusion needed", not an error) --
# this is the systemd/non-interactive case, which never carries that variable.
#
# DISCRIMINATORS (scratchpad-reap, both required together -- either alone is insufficient):
#   (1) the depth-1 directory's basename matches `^-` (every scratchpad project-slug directory
#       is named from a slugified absolute path, which always begins with a literal `-`; a
#       depth-1 directory that is NOT a session-root, e.g. `bash-edit-diff`, never matches this).
#   (2) the depth-2 candidate directory contains a `scratchpad` subdirectory.
# A depth-2 directory failing either test is never a reap candidate.
#
# NO /proc LIVE-REFERENCE CHECK (scratchpad-reap, deliberate -- see the task's plan Decision D6):
# at a 48-hour default threshold, re-deriving claude-refresh.sh's take_tmp_fixture_live_refs()
# machinery here would duplicate a non-trivial /proc scan to protect against a case the
# threshold already covers by a wide margin. Every other age-threshold-only sweep in this
# codebase (task-lock.sh reap, reap-session-runtime-files.sh, task-lock.sh session-reap) makes
# the identical trade. Recorded as a follow-up should a real incident ever justify adding it.
#
# LITTER ALLOW-LIST (litter-reap, four families, enumerated -- never a wildcard):
#   skill-task-data.*.json, sf1-*-test-*, verify-touched-timings.*, lb-*
# `tmp.*` is DELIBERATELY excluded: claude-refresh.sh's run_tmp_fixture_pass() already sweeps it
# with a /proc cwd/fd live-reference check this sweep does not duplicate. A second, shorter-
# threshold, live-reference-unaware pass over the same glob could reap an entry the existing
# pass would have protected -- do not "fix" this omission by adding `tmp.*` here. The bare
# `sf1-*` namespace (without `-test-`) is likewise excluded: it spans an unrelated project's
# harness, including live working directories, and widening to it needs an explicit sibling list
# from a human, not a guess.
#
# IMPLEMENTATION HAZARDS (measured, do not rediscover):
#   - `du -s` on a glob of tens of thousands of entries fails via argument-list-too-long --
#     never a bare `du -s /tmp/*`. Sizing goes through `find -print0` piped into
#     `du --files0-from=-`, exactly like run_tmp_fixture_pass()'s own batching technique.
#   - `find -mtime +N` truncates to whole days and will not match a 30-hour-old entry. Every
#     age comparison here is epoch-second arithmetic from `find -printf '%T@'`, never `-mtime`
#     or `-mmin` day-granularity forms.
#
# THRESHOLDS:
#   SCRATCHPAD_SESSION_REAP_MIN (default 2880 = 48h) -- derived from the 48h staleness cut of
#     the incident that motivated this script, deliberately LONGER than TMP_FIXTURE_REAP_MIN
#     (1440): a leaked test fixture is never wanted again, but a scratchpad may hold
#     intermediate work from a session a user resumes the next morning.
#   TMP_LITTER_REAP_MIN (default 360 = 6h) -- derived from the longest plausible producer
#     runtime: the full shell-suite battery measures on the order of minutes sequential or
#     parallel (see context/standards/shell-script-testing.md's "Suite runtime" section), so 6h
#     is roughly 36x the slowest observed run that could still be holding one of these paths
#     open. Deliberately SHORTER than both SCRATCHPAD_SESSION_REAP_MIN and TMP_FIXTURE_REAP_MIN
#     -- this litter is worthless within hours, unlike a scratchpad.
#
# Usage:
#   reap-tmp-sweep.sh scratchpad-reap [--dry-run]
#   reap-tmp-sweep.sh litter-reap [--dry-run]
#
# Exit codes:
#   0 - always (whether or not anything qualified for reaping; reap reports, it never fails the
#       caller for "nothing to do")
#   2 - usage error

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/lib/common.sh"

# Overridable roots, so a test suite can point both sweeps at a synthetic fixture and never at
# the real /tmp. Unset means the real production root in each case.
TMP_SWEEP_CLAUDE_ROOT="${TMP_SWEEP_CLAUDE_ROOT:-/tmp/claude-$(id -u)}"
TMP_SWEEP_LITTER_ROOT="${TMP_SWEEP_LITTER_ROOT:-/tmp}"

SCRATCHPAD_SESSION_REAP_MIN="${SCRATCHPAD_SESSION_REAP_MIN:-2880}"
TMP_LITTER_REAP_MIN="${TMP_LITTER_REAP_MIN:-360}"

CURRENT_UID="$(id -u)"

# --- shared helper: current epoch seconds ---
_rts_now_epoch() {
  date -u +%s
}

# --- shared helper: ownership test against the invoking UID ---
# $1 - numeric uid (as reported by `find -printf '%U'`, never %u which renders the user NAME).
_rts_is_owned_by_current_uid() {
  [ "$1" = "$CURRENT_UID" ]
}

# --- shared helper: format a KB size the same way claude-refresh.sh's format_memory() does,
# so --dry-run output reads consistently with the rest of /refresh's surface. No bc dependency.
_rts_format_size_kb() {
  local kb="$1"
  if [ "$kb" -ge 1048576 ]; then
    local gb=$((kb / 1048576))
    local gb_frac=$(( (kb % 1048576) * 10 / 1048576 ))
    echo "${gb}.${gb_frac}GB"
  elif [ "$kb" -ge 1024 ]; then
    local mb=$((kb / 1024))
    local mb_frac=$(( (kb % 1024) * 10 / 1024 ))
    echo "${mb}.${mb_frac}MB"
  else
    echo "${kb}KB"
  fi
}

# --- shared helper: batched sizer ---
# Reads a NUL-delimited list of paths on stdin, echoes "<path>\t<kb>" one line per input path.
# Never a bare `du -s` over a glob -- see this file's header "IMPLEMENTATION HAZARDS" note.
# `du --files0-from=-` reports in the exact order its NUL-delimited input was given (the same
# ordering guarantee run_tmp_fixture_pass() in claude-refresh.sh already relies on), so this is
# consumed positionally by the caller with no per-path lookup.
_rts_batched_size_kb() {
  du -sk --files0-from=- 2>/dev/null || true
}

# --- shared helper: per-item report line ---
# $1 - rel/abs path to display, $2 - age in minutes, $3 - size in KB, $4 - "would reap"|"reaped"
_rts_report_item() {
  local path="$1" age_min="$2" size_kb="$3" verb="$4"
  printf '%s: %s age_min=%s size=%s\n' "$verb" "$path" "$age_min" "$(_rts_format_size_kb "$size_kb")"
}

usage() {
  echo "Usage: $0 scratchpad-reap [--dry-run]" >&2
  echo "       $0 litter-reap [--dry-run]" >&2
  exit 2
}

# =====================================================================
# scratchpad-reap
# =====================================================================
# Enumerates /tmp/claude-$UID/<project-slug>/<session-dir> candidates, applies both
# discriminators, excludes the invoking session by id, keys staleness on the recursive newest
# content mtime, and reports (--dry-run) or reports-then-deletes (default) every candidate past
# SCRATCHPAD_SESSION_REAP_MIN.
cmd_scratchpad_reap() {
  local dry_run=false
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --dry-run) dry_run=true; shift ;;
      *) usage ;;
    esac
  done

  echo ""
  echo "=== Scratchpad Session Sweep (/tmp/claude-\$UID) ==="
  echo ""

  if [ ! -d "$TMP_SWEEP_CLAUDE_ROOT" ]; then
    echo "no scratchpad root found at $TMP_SWEEP_CLAUDE_ROOT (0 session dir(s) scanned, threshold ${SCRATCHPAD_SESSION_REAP_MIN}min)"
    return 0
  fi

  local exclude_session="${CLAUDE_CODE_SESSION_ID:-}"

  local now_epoch
  now_epoch="$(_rts_now_epoch)"
  local reap_seconds=$((SCRATCHPAD_SESSION_REAP_MIN * 60))

  local total_count=0 reaped_count=0
  local -a candidate_paths=() candidate_ages=()

  local proj_dir proj_base sess_dir sess_base
  for proj_dir in "$TMP_SWEEP_CLAUDE_ROOT"/*/; do
    [ -d "$proj_dir" ] || continue
    proj_base="$(basename "$proj_dir")"
    case "$proj_base" in
      -*) : ;;      # discriminator (1): depth-1 name begins with '-'
      *) continue ;;
    esac

    for sess_dir in "$proj_dir"*/; do
      [ -d "$sess_dir" ] || continue
      sess_base="$(basename "$sess_dir")"
      [ -d "${sess_dir}scratchpad" ] || continue   # discriminator (2): has a scratchpad/ subdir

      total_count=$((total_count + 1))

      if [ -n "$exclude_session" ] && [ "$sess_base" = "$exclude_session" ]; then
        echo "SKIP: ${sess_dir%/} (invoking session, excluded by id)"
        continue
      fi

      # Ownership: a candidate not owned by the invoking UID is excluded. Read via the same
      # `find -printf '%U'` numeric-uid convention run_tmp_fixture_pass() uses (never %u).
      local owner_uid
      owner_uid="$(find "${sess_dir%/}" -maxdepth 0 -printf '%U' 2>/dev/null)" || owner_uid=""
      if [ -n "$owner_uid" ] && ! _rts_is_owned_by_current_uid "$owner_uid"; then
        continue
      fi

      # Staleness key: the MAXIMUM mtime found anywhere in the subtree, never the dir's own
      # mtime -- see this file's header "STALENESS CRITERION" note.
      local newest_mtime
      newest_mtime="$(find "${sess_dir%/}" -printf '%T@\n' 2>/dev/null | sort -rn | head -1)" || newest_mtime=""
      newest_mtime="${newest_mtime%%.*}"
      [[ "$newest_mtime" =~ ^[0-9]+$ ]] || continue

      local age_seconds=$((now_epoch - newest_mtime))
      [ "$age_seconds" -ge "$reap_seconds" ] || continue

      candidate_paths+=("${sess_dir%/}")
      candidate_ages+=($(( age_seconds / 60 )))
    done
  done

  local n_candidates="${#candidate_paths[@]}"

  if [ "$n_candidates" -eq 0 ]; then
    echo "no stale scratchpad session dir(s) found (${total_count} scanned, threshold ${SCRATCHPAD_SESSION_REAP_MIN}min)"
    return 0
  fi

  if $dry_run; then
    echo "[DRY RUN] Preview only -- nothing will be removed."
    echo ""
  fi

  local size_out
  size_out="$(printf '%s\0' "${candidate_paths[@]}" | _rts_batched_size_kb)"
  local -a candidate_size_kb=()
  local line kb
  while IFS=$'\t' read -r kb _rest; do
    [ -z "$kb" ] && continue
    [[ "$kb" =~ ^[0-9]+$ ]] || kb=0
    candidate_size_kb+=("$kb")
  done <<< "$size_out"
  while [ "${#candidate_size_kb[@]}" -lt "$n_candidates" ]; do
    candidate_size_kb+=("0")
  done

  local i
  for ((i = 0; i < n_candidates; i++)); do
    reaped_count=$((reaped_count + 1))
    if $dry_run; then
      _rts_report_item "${candidate_paths[$i]}" "${candidate_ages[$i]}" "${candidate_size_kb[$i]}" "would reap"
    else
      rm -rf "${candidate_paths[$i]}" 2>/dev/null || true
      _rts_report_item "${candidate_paths[$i]}" "${candidate_ages[$i]}" "${candidate_size_kb[$i]}" "reaped"
    fi
  done

  echo ""
  if $dry_run; then
    echo "would reap ${reaped_count} of ${total_count} scratchpad session dir(s) (threshold ${SCRATCHPAD_SESSION_REAP_MIN}min)"
  else
    echo "reaped ${reaped_count} of ${total_count} scratchpad session dir(s) (threshold ${SCRATCHPAD_SESSION_REAP_MIN}min)"
  fi
  return 0
}

# =====================================================================
# litter-reap
# =====================================================================
# Sweeps TMP_SWEEP_LITTER_ROOT (default /tmp) for the four enumerated allow-listed patterns,
# never a combined wildcard, de-duplicating a path matched by more than one pattern before
# reaping or reporting it. See this file's header "LITTER ALLOW-LIST" note for why `tmp.*` and
# bare `sf1-*` are deliberately NOT in this array.
_RTS_LITTER_PATTERNS=(
  'skill-task-data.*.json'
  'sf1-*-test-*'
  'verify-touched-timings.*'
  'lb-*'
)

cmd_litter_reap() {
  local dry_run=false
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --dry-run) dry_run=true; shift ;;
      *) usage ;;
    esac
  done

  echo ""
  echo "=== Agent-Test Litter Sweep (${TMP_SWEEP_LITTER_ROOT}) ==="
  echo ""

  if [ ! -d "$TMP_SWEEP_LITTER_ROOT" ]; then
    echo "no litter root found at $TMP_SWEEP_LITTER_ROOT (0 entries scanned, threshold ${TMP_LITTER_REAP_MIN}min)"
    return 0
  fi

  local now_epoch
  now_epoch="$(_rts_now_epoch)"
  local reap_seconds=$((TMP_LITTER_REAP_MIN * 60))

  local total_count=0
  local -A seen_path=()
  local -a candidate_paths=() candidate_ages=()

  local pattern find_out line owner_uid rest mtime_raw mtime path age_seconds
  for pattern in "${_RTS_LITTER_PATTERNS[@]}"; do
    find_out="$(find "$TMP_SWEEP_LITTER_ROOT" -maxdepth 1 -mindepth 1 -name "$pattern" -printf '%U|%T@|%p\n' 2>/dev/null)" || true
    [ -z "$find_out" ] && continue

    while IFS= read -r line; do
      [ -z "$line" ] && continue
      total_count=$((total_count + 1))

      owner_uid="${line%%|*}"
      rest="${line#*|}"
      mtime_raw="${rest%%|*}"
      path="${rest#*|}"

      [ -n "${seen_path[$path]+x}" ] && continue   # de-dup across patterns

      _rts_is_owned_by_current_uid "$owner_uid" || continue

      mtime="${mtime_raw%%.*}"
      [[ "$mtime" =~ ^[0-9]+$ ]] || continue
      age_seconds=$((now_epoch - mtime))
      [ "$age_seconds" -ge "$reap_seconds" ] || continue

      seen_path[$path]=1
      candidate_paths+=("$path")
      candidate_ages+=($(( age_seconds / 60 )))
    done <<< "$find_out"
  done

  local n_candidates="${#candidate_paths[@]}"

  if [ "$n_candidates" -eq 0 ]; then
    echo "no stale agent-test litter found (${total_count} entries scanned across 4 pattern(s), threshold ${TMP_LITTER_REAP_MIN}min)"
    return 0
  fi

  if $dry_run; then
    echo "[DRY RUN] Preview only -- nothing will be removed."
    echo ""
  fi

  local size_out
  size_out="$(printf '%s\0' "${candidate_paths[@]}" | _rts_batched_size_kb)"
  local -a candidate_size_kb=()
  local kb _rest2
  while IFS=$'\t' read -r kb _rest2; do
    [ -z "$kb" ] && continue
    [[ "$kb" =~ ^[0-9]+$ ]] || kb=0
    candidate_size_kb+=("$kb")
  done <<< "$size_out"
  while [ "${#candidate_size_kb[@]}" -lt "$n_candidates" ]; do
    candidate_size_kb+=("0")
  done

  local i reaped_count=0
  for ((i = 0; i < n_candidates; i++)); do
    reaped_count=$((reaped_count + 1))
    if $dry_run; then
      _rts_report_item "${candidate_paths[$i]}" "${candidate_ages[$i]}" "${candidate_size_kb[$i]}" "would reap"
    else
      rm -rf "${candidate_paths[$i]}" 2>/dev/null || true
      _rts_report_item "${candidate_paths[$i]}" "${candidate_ages[$i]}" "${candidate_size_kb[$i]}" "reaped"
    fi
  done

  echo ""
  if $dry_run; then
    echo "would reap ${reaped_count} of ${total_count} agent-test litter entries (threshold ${TMP_LITTER_REAP_MIN}min)"
  else
    echo "reaped ${reaped_count} of ${total_count} agent-test litter entries (threshold ${TMP_LITTER_REAP_MIN}min)"
  fi
  return 0
}

main() {
  local subcommand="${1:-}"
  [ -n "$subcommand" ] || usage
  shift

  case "$subcommand" in
    scratchpad-reap)
      cmd_scratchpad_reap "$@"
      ;;
    litter-reap)
      cmd_litter_reap "$@"
      ;;
    *)
      usage
      ;;
  esac
}

main "$@"

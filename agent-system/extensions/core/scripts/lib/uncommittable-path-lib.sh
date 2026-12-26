#!/usr/bin/env bash
# uncommittable-path-lib.sh - Single home of the repo-declared "touched, in this repository, and
# still never to be staged" predicate. Modelled structurally on
# scripts/lib/derived-artifact-probe-lib.sh: a header stating the contract, the fail-open
# posture, and the consumer list; sourced, never executed; sets no shell options a caller
# inherits; exports nothing a caller must guess at.
#
# WHY THIS EXISTS
# ----------------
# scripts/git-commit-phase.sh derives its pathspec solely from a progress file's
# `objectives[].files_touched`. A run-output artifact a gate rewrites on every run is truthfully
# touched (every run regenerates it), so it enters `files_touched` and is staged -- there was no
# channel for a plan to declare "this path is touched, lives in this repository, and must still
# never be committed" before this library existed. This is a DIFFERENT shape from a regenerated,
# checked-in derived surface declared via `derived_artifact_probes.derived_output_dirs` (that
# shape is content a gate consumes and must be kept fresh by staging it whenever it is stale --
# see the `stage_regenerated_derived_files_in_phase_commits` ruling, NOT reversed here): this
# library's declaration is for a run-OUTPUT artifact -- a measurement of the run that produced
# it, never itself consumed as input by anything downstream -- so the correct remedy is the
# opposite one: drop it from the commit, every time, with no deposit back into `file_scope`.
#
# Declaration point (see context/standards/repo-level-declarations.md for the full writeup): a
# consumer repo's own <repo_root>/.claude-extensions.json may carry a hand-authored, sibling
# top-level key, `uncommittable_paths`, an array of entries:
#
#   {
#     "component": "<name, for logging only -- never interpreted>",
#     "paths": ["<repo-root-relative file or directory prefix>", ...],
#     "reason": "<one line, surfaced in the warn line and issue row>"
#   }
#
# Two exported functions:
#
#   (a) uncommittable_entries <repo_root> - prints a compact JSON array of every VALIDATED entry
#       (component present as a string -- empty allowed, logging only; `paths` a non-empty array
#       of non-empty strings; `reason` a non-empty string). A malformed entry (missing/empty
#       `paths`, a non-array `paths`, a non-string/empty member of `paths`, or a missing/empty
#       `reason`) is DROPPED with one named WARNING line on stderr per dropped entry -- never
#       aborts the whole read.
#
#   (b) uncommittable_match <repo_root> <path> - tests <path> against every VALIDATED entry's
#       `paths` members via exact match or directory-prefix match (trailing slashes normalized
#       on both sides before comparison; no glob expansion; no ancestor-in-either-direction
#       matching -- deliberately narrower than the Phase-Commit Containment Self-Check's own
#       predicate in git-commit-phase.sh, because that one ADMITS a path into a commit on a
#       match and this one REFUSES one, so a looser match here would silently drop more than the
#       repository actually declared). On the first hit, prints one tab-joined line
#       "<component><TAB><reason>" and returns 0. Prints nothing and returns 1 on no hit, and
#       on every fail-open condition below (so a caller can always safely test the exit status
#       alone without parsing output first).
#
# FAIL-OPEN POSTURE (absolute, no exceptions): a missing .claude-extensions.json, a missing
# `jq`, an absent `uncommittable_paths` key, or an empty `[]` array all yield `[]` from
# uncommittable_entries and rc 1 (no match, nothing printed) from uncommittable_match, with NO
# stderr noise beyond the single explanatory line reserved for a genuinely malformed per-entry
# shape. This is the identical "unknown/absent must never read as a block" contract
# derived-artifact-probe-lib.sh already commits to -- here applied to a DROP decision rather
# than a BLOCK decision, but the absence-detection path is the same shape: with no declaration,
# a consumer of this library behaves byte-for-byte as if it did not exist.
#
# PRECEDENCE (consumer-site rule, not enforced here): git-commit-phase.sh places its
# Uncommittable-Path Classification BEFORE the Containment Self-Check's derived-output-prefix
# widening is even consulted for a classified path, so a path declared under BOTH this key and
# `derived_artifact_probes.derived_output_dirs` is dropped, never admitted. See that script's own
# header subsection for the full placement rationale; this library only answers the containment
# question, it never orders or gates anything.
#
# Consumers (MUST source this file, never re-implement any part of its algorithm):
#   - scripts/git-commit-phase.sh (Uncommittable-Path Classification, placed immediately after
#     the Repository Classification block and before the Phase-Commit Containment Self-Check)

# ─── _ucp_load_entries_json <repo_root> ─────────────────────────────────────────────────────────
# Internal helper, not part of the exported contract. Prints the raw (unvalidated)
# `uncommittable_paths` array from <repo_root>/.claude-extensions.json on success; prints "[]"
# and returns 0 for every absence/cannot-parse case (missing file, missing jq, invalid JSON,
# absent key, non-array value) -- this helper NEVER signals failure to its callers.
_ucp_load_entries_json() {
  local repo_root="$1"
  local state_file="${repo_root}/.claude-extensions.json"

  if [ ! -f "$state_file" ] || ! command -v jq >/dev/null 2>&1; then
    echo "[]"
    return 0
  fi

  local json
  json="$(cat "$state_file" 2>/dev/null)"
  if [ -z "$json" ] || ! echo "$json" | jq -e . >/dev/null 2>&1; then
    echo "[]"
    return 0
  fi

  local raw
  raw="$(echo "$json" | jq -c '.uncommittable_paths // [] | if (type == "array") then . else [] end' 2>/dev/null)"
  if [ -z "$raw" ]; then
    echo "[]"
    return 0
  fi
  echo "$raw"
  return 0
}

# uncommittable_entries <repo_root>
# Prints a compact JSON array of every validated {component, paths, reason} entry. Drops a
# malformed entry with a named WARNING on stderr. Always returns 0.
uncommittable_entries() {
  local repo_root="${1:?uncommittable_entries: repo_root required}"

  local raw_json
  raw_json="$(_ucp_load_entries_json "$repo_root")"

  local count
  count="$(echo "$raw_json" | jq 'length' 2>/dev/null)"
  case "$count" in ''|*[!0-9]*) count=0 ;; esac
  if [ "$count" -eq 0 ]; then
    echo "[]"
    return 0
  fi

  local validated="[]"
  local i entry component paths_json reason paths_ok entry_ok
  for ((i = 0; i < count; i++)); do
    entry="$(echo "$raw_json" | jq -c ".[$i]" 2>/dev/null)"
    [ -z "$entry" ] && entry="null"

    entry_ok=true
    component="$(echo "$entry" | jq -r '.component // ""' 2>/dev/null)"
    reason="$(echo "$entry" | jq -r '.reason // ""' 2>/dev/null)"
    paths_json="$(echo "$entry" | jq -c '.paths // null' 2>/dev/null)"

    [ -z "$reason" ] && entry_ok=false

    paths_ok=false
    if [ "$entry_ok" = "true" ]; then
      if echo "$paths_json" | jq -e '
            (type == "array")
            and (length > 0)
            and (all(.[]; type == "string" and (length > 0)))
          ' >/dev/null 2>&1; then
        paths_ok=true
      fi
    fi
    [ "$paths_ok" != "true" ] && entry_ok=false

    if [ "$entry_ok" = "true" ]; then
      validated="$(echo "$validated" | jq -c --arg c "$component" --arg r "$reason" --argjson p "$paths_json" \
        '. + [{component: $c, paths: $p, reason: $r}]' 2>/dev/null)"
      [ -z "$validated" ] && validated="[]"
    else
      echo "WARNING: uncommittable-path-lib.sh: dropping malformed uncommittable_paths entry at index ${i} (component='${component:-<empty>}') -- paths (non-empty array of non-empty strings) and reason (non-empty string) are both required." >&2
    fi
  done

  echo "$validated"
  return 0
}

# _ucp_normalize <path> -- strips every trailing slash (except reducing a bare "/" sequence to
# itself unchanged if it would otherwise become empty). Internal helper.
_ucp_normalize() {
  local p="$1"
  while [ "${p%/}" != "$p" ] && [ -n "${p%/}" ]; do
    p="${p%/}"
  done
  echo "$p"
}

# uncommittable_match <repo_root> <path>
# Tests <path> (normalized) against every VALIDATED entry's `paths` members (each normalized),
# via exact match or directory-prefix match only -- no glob, no ancestor-in-either-direction.
# On the first hit, prints "<component><TAB><reason>" and returns 0. Prints nothing and returns
# 1 on no hit or on any fail-open condition (missing declaration, unavailable jq, malformed
# entries only).
uncommittable_match() {
  local repo_root="${1:?uncommittable_match: repo_root required}"
  local path="${2:?uncommittable_match: path required}"
  path="$(_ucp_normalize "$path")"

  local entries_json
  entries_json="$(uncommittable_entries "$repo_root")"

  local count
  count="$(echo "$entries_json" | jq 'length' 2>/dev/null)"
  case "$count" in ''|*[!0-9]*) count=0 ;; esac
  if [ "$count" -eq 0 ]; then
    return 1
  fi

  local i component reason declared_paths_json pcount j declared
  for ((i = 0; i < count; i++)); do
    component="$(echo "$entries_json" | jq -r ".[$i].component" 2>/dev/null)"
    reason="$(echo "$entries_json" | jq -r ".[$i].reason" 2>/dev/null)"
    declared_paths_json="$(echo "$entries_json" | jq -c ".[$i].paths" 2>/dev/null)"

    pcount="$(echo "$declared_paths_json" | jq 'length' 2>/dev/null)"
    case "$pcount" in ''|*[!0-9]*) pcount=0 ;; esac
    for ((j = 0; j < pcount; j++)); do
      declared="$(echo "$declared_paths_json" | jq -r ".[$j]" 2>/dev/null)"
      declared="$(_ucp_normalize "$declared")"
      [ -z "$declared" ] && continue

      if [ "$path" = "$declared" ]; then
        printf '%s\t%s\n' "$component" "$reason"
        return 0
      fi
      case "$path" in
        "$declared"/*)
          printf '%s\t%s\n' "$component" "$reason"
          return 0
          ;;
      esac
    done
  done

  return 1
}

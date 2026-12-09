#!/usr/bin/env bash
# coupled-surface-lib.sh - Single source of truth for reading a repository's declared
# `coupled_generated_surfaces` entries from `.claude-extensions.json`.
#
# Promoted out of scripts/validate-artifact.sh's own inline `_cgs_*` block once a second
# consumer existed (scripts/slice-gate-forecast.sh, in the agent-system/extensions/git
# extension) -- context/standards/repo-level-declarations.md already names a second consumer as
# the recorded trigger to promote this reader out of its single-consumer script and into
# scripts/lib/. Behavior is preserved byte-for-byte from the inline version: same fail-open
# posture, same drop-malformed-entry-with-one-named-warning behavior, same function names.
#
# Sourced (never executed) -- modelled structurally on scripts/lib/suite-selection-lib.sh:
#   - Sets no shell options (no `set -e`, no `set -u`, no `set -o pipefail`) -- sourcing this
#     file must never change the calling shell's error-handling behavior.
#   - Never calls `exit` -- every function below always returns 0.
#   - Every internal variable is `local`, so sourcing this file never leaks state into the
#     calling shell's environment. The four public functions below (`_cgs_find_repo_root`,
#     `_cgs_resolve_repo_root`, `_cgs_load_entries_json`, `_cgs_entries`) are this library's
#     public contract and are deliberately NOT unset.
#
# Declaration point: `.claude-extensions.json`'s `coupled_generated_surfaces` array --
# context/standards/repo-level-declarations.md's "The coupled_generated_surfaces Entry Schema"
# section documents the full field contract. Fail-open, absolute: no `.claude-extensions.json`,
# no `jq`, an absent key, an empty array, or a malformed entry each yield `[]` / zero effect,
# with at most one named warning per dropped malformed entry -- never a block, never a crash.

# _cgs_find_repo_root <start_dir> -- walks upward from <start_dir> looking for
# .claude-extensions.json. Prints the containing directory on success; prints nothing (and
# still returns 0) when none is found before the filesystem root. Never aborts the caller.
_cgs_find_repo_root() {
  local dir
  dir="$(cd "${1:-.}" 2>/dev/null && pwd)" || return 0
  while [ -n "$dir" ]; do
    if [ -f "$dir/.claude-extensions.json" ]; then
      printf '%s\n' "$dir"
      return 0
    fi
    [ "$dir" = "/" ] && break
    dir="$(dirname "$dir")"
  done
  return 0
}

# _cgs_resolve_repo_root <artifact_path> -- tries the artifact path's own directory first, then
# falls back to $(pwd). Prints the resolved repo root, or nothing if neither search finds one
# (the caller's fail-open reader then sees no .claude-extensions.json and yields "[]").
_cgs_resolve_repo_root() {
  local artifact_dir="$1" found
  found="$(_cgs_find_repo_root "$artifact_dir")"
  if [ -n "$found" ]; then
    printf '%s\n' "$found"
    return 0
  fi
  _cgs_find_repo_root "$(pwd)"
}

# _cgs_load_entries_json <repo_root> -- prints the raw (unvalidated) `coupled_generated_surfaces`
# array from <repo_root>/.claude-extensions.json; prints "[]" for every absence/cannot-parse
# case (no repo_root, missing file, missing jq, invalid JSON, absent key, non-array value).
# Never signals failure to its caller.
_cgs_load_entries_json() {
  local repo_root="$1" state_file json raw
  state_file="${repo_root}/.claude-extensions.json"
  if [ -z "$repo_root" ] || [ ! -f "$state_file" ] || ! command -v jq >/dev/null 2>&1; then
    echo "[]"
    return 0
  fi
  json="$(cat "$state_file" 2>/dev/null)"
  if [ -z "$json" ] || ! echo "$json" | jq -e . >/dev/null 2>&1; then
    echo "[]"
    return 0
  fi
  raw="$(echo "$json" | jq -c '.coupled_generated_surfaces // [] | if (type == "array") then . else [] end' 2>/dev/null)"
  [ -z "$raw" ] && raw="[]"
  echo "$raw"
  return 0
}

# _cgs_entries <repo_root> -- prints a compact JSON array of every VALIDATED
# {trigger_glob, generated_paths, commit_blocking, note} entry (trigger_glob non-empty;
# generated_paths a non-empty-string array; commit_blocking coerced to boolean, default true
# when absent or mistyped; note defaulted to ""). A malformed entry (empty/missing
# trigger_glob, or generated_paths absent / not an array of non-empty strings) is DROPPED with
# one named WARNING on stderr per dropped entry -- a sibling valid entry still applies. Always
# returns 0.
_cgs_entries() {
  # Deliberately NOT a required-argument guard (`${1:?...}`): an empty repo_root is the
  # ORDINARY fail-open case (no `.claude-extensions.json` found by either search in
  # `_cgs_resolve_repo_root`, e.g. every isolated test fixture and sandbox root with no repo
  # marker up to filesystem root) -- `${1:?msg}` treats empty the same as unset and would abort
  # the calling script outright under `set -euo pipefail` on that ordinary case.
  # `_cgs_load_entries_json` below already handles an empty repo_root via its own
  # `[ -z "$repo_root" ]` test and yields "[]", exactly like every other absence case; this
  # guard must not pre-empt that with a crash.
  local repo_root="${1:-}"
  local raw_json count validated
  raw_json="$(_cgs_load_entries_json "$repo_root")"
  count="$(echo "$raw_json" | jq 'length' 2>/dev/null)"
  case "$count" in ''|*[!0-9]*) count=0 ;; esac
  if [ "$count" -eq 0 ]; then
    echo "[]"
    return 0
  fi
  validated="[]"
  local i entry trigger_glob gen_json gen_ok commit_blocking note entry_ok
  for ((i = 0; i < count; i++)); do
    entry="$(echo "$raw_json" | jq -c ".[$i]" 2>/dev/null)"
    [ -z "$entry" ] && entry="null"

    entry_ok=true
    trigger_glob="$(echo "$entry" | jq -r '.trigger_glob // ""' 2>/dev/null)"
    gen_json="$(echo "$entry" | jq -c '.generated_paths // null' 2>/dev/null)"
    commit_blocking="$(echo "$entry" | jq -r 'if (.commit_blocking | type) == "boolean" then .commit_blocking else true end' 2>/dev/null)"
    note="$(echo "$entry" | jq -r '.note // ""' 2>/dev/null)"

    [ -z "$trigger_glob" ] && entry_ok=false

    gen_ok=false
    if [ "$entry_ok" = "true" ]; then
      if echo "$gen_json" | jq -e 'type == "array" and (all(.[]; type == "string" and length > 0))' >/dev/null 2>&1; then
        gen_ok=true
      fi
    fi
    [ "$gen_ok" != "true" ] && entry_ok=false

    if [ "$entry_ok" = "true" ]; then
      validated="$(echo "$validated" | jq -c --arg g "$trigger_glob" --argjson gp "$gen_json" --argjson cb "$commit_blocking" --arg n "$note" \
        '. + [{trigger_glob: $g, generated_paths: $gp, commit_blocking: $cb, note: $n}]' 2>/dev/null)"
      [ -z "$validated" ] && validated="[]"
    else
      echo "WARNING: validate-artifact.sh: dropping malformed coupled_generated_surfaces entry at index ${i} (trigger_glob='${trigger_glob:-<empty>}') -- trigger_glob and generated_paths (non-empty array of non-empty strings) are both required." >&2
    fi
  done
  echo "$validated"
  return 0
}

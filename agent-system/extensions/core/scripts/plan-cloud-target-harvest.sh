#!/usr/bin/env bash
# plan-cloud-target-harvest.sh - Harvest a plan file's declared "Cloud Offload Target" entries,
# emitting a deduplicated, sorted JSON array of {"repo","package","target"} objects on stdout.
#
# This is a second instance of the plan-time-field-harvest pattern
# scripts/plan-file-scope-harvest.sh already establishes for the "Files to modify" field --
# see context/formats/plan-format.md's "Cloud Offload Target" per-phase field definition, which
# is this grammar's one owner; do not let this comment and that definition drift apart.
#
# Contract:
#   Usage:  plan-cloud-target-harvest.sh <plan-file-path>
#   stdout: a compact JSON array of {"repo","package","target"} objects, sorted and
#           deduplicated, e.g. [{"repo":"a","package":"b","target":"c"}]. `[]` when the plan
#           declares no "Cloud Offload Target" field anywhere -- this is the normal, common
#           case, and an exit-0 outcome, never an error.
#   Exit codes: 0 on success (including the empty-result case above); non-zero is reserved for
#           genuine usage errors (missing argument, unreadable/missing file) only.
#
# Grammar accepted (mirrors plan-format.md's "Cloud Offload Target" field definition verbatim):
#   - Block header: `**Cloud Offload Target**:` or `**Cloud Offload Target:**` (both accepted
#     punctuation forms), optionally prefixed by a single leading list marker
#     (`- **Cloud Offload Target**:`), mirroring "Files to modify"'s own two accepted header
#     shapes.
#   - Inside a block, each entry is one line of the form
#     `` - `<repo-dir> | <root-package> | <target-name>` `` -- a single backtick-delimited token
#     holding three pipe-separated components. The three components are trimmed of surrounding
#     whitespace. Any trailing text after the closing backtick is discarded, matching
#     "Files to modify"'s own trailing-description tolerance.
#   - An entry line whose backtick-delimited token does NOT split into exactly three non-empty
#     pipe-separated components is DROPPED with a loud `>&2` warning naming the raw entry --
#     malformed declarations must be visible, never silently half-parsed. This does not affect
#     the exit code: a plan whose every entry is malformed still exits 0 with `[]`, mirroring
#     plan-file-scope-harvest.sh's own deployed-tree and unexpanded-variable refusal contracts.
#   - The block ends at the first of: a `### ` heading, a new bolded field label line
#     (`**Field**:` / `**Field:**`, itself optionally list-marker-prefixed), or a blank line NOT
#     immediately followed by another entry line -- identical termination rule to
#     plan-file-scope-harvest.sh's own "Files to modify" block.
#
# Independence from "Files to modify": this script parses ONLY the "Cloud Offload Target"
# header; plan-file-scope-harvest.sh parses ONLY "Files to modify". A plan declaring both fields
# in the same phase is harvested correctly and independently by each script, with no
# cross-contamination in either direction -- see test-plan-cloud-target-harvest.sh's
# independence case.
#
# Never stats, resolves, or filesystem-validates a harvested repo/package/target. This script is
# a pure text extractor, exactly as plan-file-scope-harvest.sh is for "Files to modify".

set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $(basename "$0") <plan-file-path>" >&2
  exit 1
fi

PLAN_FILE="$1"

if [[ ! -f "$PLAN_FILE" ]]; then
  echo "ERROR: plan file not found or not a regular file: $PLAN_FILE" >&2
  exit 1
fi
if [[ ! -r "$PLAN_FILE" ]]; then
  echo "ERROR: plan file not readable: $PLAN_FILE" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required to emit the harvested JSON array and is not on PATH" >&2
  exit 1
fi

# awk state machine mirrors plan-file-scope-harvest.sh's extract_paths() shape, substituting the
# "Cloud Offload Target" header and emitting the raw backtick-delimited token (not yet split on
# "|") for the jq/bash stage below to validate and split.
extract_tokens() {
  awk '
    function strip_marker(l,    s) {
      s = l
      sub(/^[ \t]*-[ \t]+/, "", s)
      return s
    }
    function emit_entry(l,    rest, idx, token) {
      rest = l
      sub(/^[ \t]*-[ \t]*`/, "", rest)
      idx = index(rest, "`")
      if (idx > 0) {
        token = substr(rest, 1, idx - 1)
        if (token != "") print token
      }
    }
    BEGIN { in_block = 0 }
    {
      line = $0
      stripped = strip_marker(line)
      if (in_block == 0) {
        if (stripped ~ /^\*\*Cloud Offload Target\*\*:/ || stripped ~ /^\*\*Cloud Offload Target:\*\*/) {
          in_block = 1
        }
        next
      }
      if (line ~ /^### /) { in_block = 0; next }
      if (stripped ~ /^\*\*[A-Za-z]/) { in_block = 0; next }
      if (line ~ /^[ \t]*-[ \t]*`/) {
        emit_entry(line)
        next
      }
      if (line ~ /^[ \t]*$/) {
        if ((getline nextline) > 0) {
          if (nextline ~ /^### /) { in_block = 0; next }
          if (strip_marker(nextline) ~ /^\*\*[A-Za-z]/) { in_block = 0; next }
          if (nextline ~ /^[ \t]*-[ \t]*`/) {
            emit_entry(nextline)
            next
          }
          next
        }
        in_block = 0
        next
      }
      next
    }
  ' "$1"
}

ENTRIES_JSON="[]"
while IFS= read -r token; do
  [[ -z "$token" ]] && continue
  # Split on "|", trim surrounding whitespace from each of the three expected components.
  IFS='|' read -r raw_repo raw_package raw_target extra <<<"$token"
  repo="$(echo "${raw_repo:-}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  package="$(echo "${raw_package:-}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  target="$(echo "${raw_target:-}" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  if [[ -z "$repo" || -z "$package" || -z "$target" || -n "${extra:-}" ]]; then
    echo "WARNING: plan-cloud-target-harvest.sh dropped malformed Cloud Offload Target entry (expected exactly three non-empty pipe-separated components: '<repo-dir> | <root-package> | <target-name>'): '${token}'" >&2
    continue
  fi
  ENTRIES_JSON="$(jq -c --arg repo "$repo" --arg package "$package" --arg target "$target" \
    '. + [{"repo": $repo, "package": $package, "target": $target}]' <<<"$ENTRIES_JSON")"
done < <(extract_tokens "$PLAN_FILE")

jq -c 'unique' <<<"$ENTRIES_JSON"

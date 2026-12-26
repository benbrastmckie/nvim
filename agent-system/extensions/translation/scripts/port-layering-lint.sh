#!/usr/bin/env bash
# port-layering-lint.sh -- implements context/project/translation/standards/module-map-schema.md's
# two checks and nothing more: the per-edge upward-import rejection, and the per-module
# import_layers-versus-actual-layers set-equality check, reported separately.
#
# Usage: port-layering-lint.sh <module-map.json>
#
# Checks:
#   1. Upward-import rejection: for every module M and every T in M.imports, rank(T) > rank(M)
#      is a rejection, reported naming M, T, and both ranks (rank(M) and rank(T)).
#   2. import_layers consistency: for every module M, the set of layer names its actual imports
#      reach must equal M.import_layers exactly (as sets). Reported separately from check 1,
#      since it indicates a map-authoring inconsistency rather than a real layering violation.
#
# Output: one line per finding, prefixed "[port-layering-lint]", naming the module(s) involved.
# Ends with exactly one summary line.
#
# Exit codes:
#   0 -- no upward-import rejection and no import_layers mismatch.
#   1 -- the map parses and conforms to the shape, but at least one of the two checks fails.
#   2 -- validator-input error: missing/unreadable path, malformed JSON, or the map does not
#        conform to the shape at all (no "layers" array or no "modules" object).

set -uo pipefail

PROG="[port-layering-lint]"

if [ "$#" -ne 1 ]; then
  echo "$PROG ERROR: usage: port-layering-lint.sh <module-map.json>" >&2
  exit 2
fi

MAP_PATH="$1"

if [ ! -f "$MAP_PATH" ]; then
  echo "$PROG ERROR: no such file: $MAP_PATH" >&2
  exit 2
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "$PROG ERROR: 'jq' command not found -- this lint cannot run" >&2
  exit 2
fi

if ! jq -e . "$MAP_PATH" >/dev/null 2>&1; then
  echo "$PROG ERROR: $MAP_PATH is not valid JSON" >&2
  exit 2
fi

if ! jq -e 'has("layers") and (.layers | type == "array") and has("modules") and (.modules | type == "object")' "$MAP_PATH" >/dev/null 2>&1; then
  echo "$PROG ERROR: $MAP_PATH has no top-level \"layers\" array and \"modules\" object -- does not conform to the shape" >&2
  exit 2
fi

content_error=0
total_modules=0
total_edges_checked=0
upward_violations=0
import_layers_mismatches=0

module_names=$(jq -r '.modules | keys[]' "$MAP_PATH")

rank_of() {
  # rank_of LAYER_NAME -- echoes the index of LAYER_NAME in .layers, or empty if absent.
  jq -r --arg l "$1" '.layers | index($l)' "$MAP_PATH"
}

for module in $module_names; do
  total_modules=$((total_modules + 1))
  m_layer=$(jq -r --arg m "$module" '.modules[$m].layer' "$MAP_PATH")
  m_rank=$(rank_of "$m_layer")

  if [ "$m_rank" = "null" ] || [ -z "$m_rank" ]; then
    echo "$PROG FAIL: module '$module' declares layer '$m_layer' which is not in the layers array"
    content_error=1
    continue
  fi

  # ── Check 1: upward-import rejection, per edge ──────────────────────────────────────────
  imports=$(jq -r --arg m "$module" '.modules[$m].imports // [] | .[]' "$MAP_PATH")
  actual_layers_set=""
  while IFS= read -r target; do
    [ -z "$target" ] && continue
    total_edges_checked=$((total_edges_checked + 1))
    t_layer=$(jq -r --arg t "$target" '.modules[$t].layer // "<unknown>"' "$MAP_PATH")
    t_rank=$(rank_of "$t_layer")

    if [ "$t_rank" = "null" ] || [ -z "$t_rank" ]; then
      echo "$PROG FAIL: module '$module' imports '$target', which declares an unrecognized layer '$t_layer'"
      content_error=1
      continue
    fi

    actual_layers_set="$actual_layers_set
$t_layer"

    if [ "$t_rank" -gt "$m_rank" ]; then
      echo "$PROG FAIL: upward import -- module '$module' (layer '$m_layer', rank $m_rank) imports '$target' (layer '$t_layer', rank $t_rank)"
      upward_violations=$((upward_violations + 1))
      content_error=1
    fi
  done <<< "$imports"

  # ── Check 2: import_layers consistency, per module ──────────────────────────────────────
  declared_layers=$(jq -r --arg m "$module" '.modules[$m].import_layers // [] | sort | join(",")' "$MAP_PATH")
  actual_layers=$(echo "$actual_layers_set" | sed '/^$/d' | sort -u | paste -sd, -)
  if [ "$declared_layers" != "$actual_layers" ]; then
    echo "$PROG FAIL: import_layers mismatch -- module '$module' declares [$declared_layers] but actual imports reach [$actual_layers]"
    import_layers_mismatches=$((import_layers_mismatches + 1))
    content_error=1
  fi
done

echo "$PROG summary: modules=$total_modules edges=$total_edges_checked upward_violations=$upward_violations import_layers_mismatches=$import_layers_mismatches -- $([ "$content_error" -eq 0 ] && echo "all checks passed" || echo "see FAIL lines above")"

if [ "$content_error" -ne 0 ]; then
  exit 1
fi

exit 0

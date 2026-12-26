#!/usr/bin/env bash
# port-case-list-validate.sh -- validates one port equivalence case-list JSON file against
# context/contracts/port-equivalence-case-list.md.
#
# Usage: port-case-list-validate.sh <case-list.json>
#
# Checks, per suite entry:
#   1. len(carried) == carried_count
#   2. len(dropped) == dropped_count
#   3. carried_count + dropped_count == case_count
#   4. every dropped[].reason is one of the eight-kind enum
#   5. every carried[] entry names both "test" and "module" (non-empty)
#
# Output: one line per finding, each prefixed "[port-case-list-validate]", naming the offending
# suite by its own "suite" field. A failing arithmetic check is always reported as a named
# mismatch between two counts, never a bare unattributed number. Ends with exactly one summary
# line totaling across every suite examined.
#
# Exit codes:
#   0 -- every suite passes every check.
#   1 -- the file parses and conforms to the top-level shape, but at least one suite fails an
#        arithmetic check, names a dropped reason outside the enum, or has a malformed carried row.
#   2 -- validator-input error: missing/unreadable path, malformed JSON, or the top-level shape
#        itself does not conform (no "suites" array).

set -uo pipefail

PROG="[port-case-list-validate]"

DROPPED_REASON_ENUM=(
  "argument-grammar"
  "exit-codes"
  "message-strings"
  "unused-flags"
  "layer-reassignment"
  "no-owner-in-this-module"
  "suite-self-properties"
  "dependency-removed"
)

if [ "$#" -ne 1 ]; then
  echo "$PROG ERROR: usage: port-case-list-validate.sh <case-list.json>" >&2
  exit 2
fi

CASE_LIST_PATH="$1"

if [ ! -f "$CASE_LIST_PATH" ]; then
  echo "$PROG ERROR: no such file: $CASE_LIST_PATH" >&2
  exit 2
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "$PROG ERROR: 'jq' command not found -- this validator cannot run" >&2
  exit 2
fi

if ! jq -e . "$CASE_LIST_PATH" >/dev/null 2>&1; then
  echo "$PROG ERROR: $CASE_LIST_PATH is not valid JSON" >&2
  exit 2
fi

if ! jq -e 'has("suites") and (.suites | type == "array")' "$CASE_LIST_PATH" >/dev/null 2>&1; then
  echo "$PROG ERROR: $CASE_LIST_PATH has no top-level \"suites\" array -- does not conform to the shape" >&2
  exit 2
fi

reason_in_enum() {
  local candidate="$1"
  local known
  for known in "${DROPPED_REASON_ENUM[@]}"; do
    if [ "$candidate" = "$known" ]; then
      return 0
    fi
  done
  return 1
}

content_error=0
total_suites=0
total_carried=0
total_dropped=0

suite_count=$(jq '.suites | length' "$CASE_LIST_PATH")

for ((i = 0; i < suite_count; i++)); do
  total_suites=$((total_suites + 1))

  entry=$(jq -c ".suites[$i]" "$CASE_LIST_PATH")
  suite_name=$(echo "$entry" | jq -r '.suite // "<unnamed suite at index '"$i"'>"')
  case_count=$(echo "$entry" | jq -r '.case_count // 0')
  carried_count=$(echo "$entry" | jq -r '.carried_count // 0')
  dropped_count=$(echo "$entry" | jq -r '.dropped_count // 0')
  carried_len=$(echo "$entry" | jq '.carried // [] | length')
  dropped_len=$(echo "$entry" | jq '.dropped // [] | length')

  total_carried=$((total_carried + carried_len))
  total_dropped=$((total_dropped + dropped_len))

  # Check 1: len(carried) == carried_count
  if [ "$carried_len" -ne "$carried_count" ]; then
    echo "$PROG FAIL: suite '$suite_name' -- carried row count ($carried_len) does not match declared carried_count ($carried_count)"
    content_error=1
  fi

  # Check 2: len(dropped) == dropped_count
  if [ "$dropped_len" -ne "$dropped_count" ]; then
    echo "$PROG FAIL: suite '$suite_name' -- dropped row count ($dropped_len) does not match declared dropped_count ($dropped_count)"
    content_error=1
  fi

  # Check 3: carried_count + dropped_count == case_count
  subtotal=$((carried_count + dropped_count))
  if [ "$subtotal" -ne "$case_count" ]; then
    echo "$PROG FAIL: suite '$suite_name' -- carried_count + dropped_count ($subtotal) does not sum to case_count ($case_count)"
    content_error=1
  fi

  # Check 4: every dropped[].reason is in the enum
  while IFS= read -r reason; do
    [ -z "$reason" ] && continue
    if ! reason_in_enum "$reason"; then
      echo "$PROG FAIL: suite '$suite_name' -- dropped reason '$reason' is not one of the eight-kind enum"
      content_error=1
    fi
  done < <(echo "$entry" | jq -r '.dropped // [] | .[].reason // empty')

  # Check 5: every carried[] entry names both test and module, non-empty
  malformed_carried=$(echo "$entry" | jq -r '
    [.carried // [] | .[] | select((.test // "" | length == 0) or (.module // "" | length == 0)) | (.case // "<unnamed case>")] | join(", ")
  ')
  if [ -n "$malformed_carried" ]; then
    echo "$PROG FAIL: suite '$suite_name' -- carried case(s) missing test or module: $malformed_carried"
    content_error=1
  fi
done

echo "$PROG summary: suites=$total_suites carried=$total_carried dropped=$total_dropped -- $([ "$content_error" -eq 0 ] && echo "all checks passed" || echo "see FAIL lines above")"

if [ "$content_error" -ne 0 ]; then
  exit 1
fi

exit 0

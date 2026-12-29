#!/usr/bin/env bash
# test-lean-vacuous-census.sh -- regression suite for lean-vacuous-census.sh, the three-way
# classifier (untyped / typed_consumed / typed_orphan / unclassified) that replaces the hard-zero
# vacuous-definition grep.
#
# Fixtures (fixtures/vacuous/) cover, at minimum, the five cases the task's plan names:
#   Case 1 -- the measured `envAssumed` shape: typed and consumed by a reference in a sibling
#             file -> class typed_consumed, vacuous_blocking_count 0 (exit 0).
#   Case 2 -- `def X := True` (no ascription) -> class untyped, blocking (exit 1).
#   Case 3 -- a typed-but-unreferenced declaration -> class typed_orphan, blocking (exit 1).
#   Case 4 -- `trivial` appearing only in a comment or a string literal -> not counted at all
#             (no site emitted for it, and the file it lives in contributes nothing on its own).
#   Case 5 -- an anonymous `instance : T := trivial` the ascription detector cannot attribute to
#             a name -> class unclassified, blocking (exit 1, fail-closed).
#
# Each case is also checked against the fixture set run TOGETHER (Case 6), confirming the counts
# combine correctly and that Case 1's site is not misclassified merely because other blocking
# sites exist alongside it in the same census run.
#
# Follows the house convention used by test-lean-sorry-census.sh: pass()/fail()/info() helpers,
# PASSED/FAILED integer counters, exit 0 on all-pass and exit 1 on any-fail.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOOL_SRC="$SCRIPT_DIR/../lean-vacuous-census.sh"
FIXTURES="$SCRIPT_DIR/fixtures/vacuous"

PASSED=0
FAILED=0

pass() { echo "[PASS] $1"; PASSED=$((PASSED + 1)); }
fail() { echo "[FAIL] $1"; FAILED=$((FAILED + 1)); }
info() { echo "[INFO] $1"; }

if [ ! -f "$TOOL_SRC" ]; then
  echo "ERROR: expected lean-vacuous-census.sh at $TOOL_SRC" >&2
  exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "ERROR: python3 is required by lean-vacuous-census.sh and is not on PATH" >&2
  exit 1
fi

if [ ! -d "$FIXTURES" ]; then
  echo "ERROR: expected fixtures directory at $FIXTURES" >&2
  exit 1
fi

json_field() {
  # json_field <json> <jq-path> -- extracts one field via python3 (jq is not assumed present
  # for this suite; mirrors the plain-python-parse idiom used elsewhere in this test tree).
  python3 -c '
import json, sys
d = json.load(sys.stdin)
path = sys.argv[1]
for part in path.split("."):
    d = d[part]
print(d)
' "$2" <<<"$1"
}

# ---------------------------------------------------------------------
# Case 1: measured envAssumed shape -- typed_consumed, exit 0.
# ---------------------------------------------------------------------
OUT1="$(bash "$TOOL_SRC" "$FIXTURES/typed_consumed_declaration.lean" "$FIXTURES/typed_consumed_consumer.lean" --json)"
EXIT1=$?
BLOCKING1=$(json_field "$OUT1" "vacuous_blocking_count")
JUSTIFIED1=$(json_field "$OUT1" "vacuous_justified_count")
CLASS1=$(echo "$OUT1" | python3 -c '
import json, sys
d = json.load(sys.stdin)
site = next(s for s in d["sites"] if s["declaration"] == "envAssumed")
print(site["class"])
print(site["proposition"])
print(len(site["consumers"]))
')
CLASS1_VALUE="$(echo "$CLASS1" | sed -n '1p')"
PROP1_VALUE="$(echo "$CLASS1" | sed -n '2p')"
CONSUMERS1_COUNT="$(echo "$CLASS1" | sed -n '3p')"

if [ "$EXIT1" -eq 0 ] && [ "$CLASS1_VALUE" = "typed_consumed" ] && [ "$BLOCKING1" = "0" ] \
   && [ "$JUSTIFIED1" = "1" ] && [ "$PROP1_VALUE" = "(Sys).assumptions env" ] \
   && [ "$CONSUMERS1_COUNT" -ge 1 ]; then
  pass "Case 1: envAssumed classifies typed_consumed with its proposition and >=1 consumer, exit 0"
else
  fail "Case 1: expected typed_consumed/exit0/justified1/blocking0, got exit=$EXIT1 class=$CLASS1_VALUE blocking=$BLOCKING1 justified=$JUSTIFIED1 prop=$PROP1_VALUE consumers=$CONSUMERS1_COUNT"
fi

# ---------------------------------------------------------------------
# Case 2: def X := True (no ascription) -- untyped, blocking, exit 1.
# ---------------------------------------------------------------------
OUT2="$(bash "$TOOL_SRC" "$FIXTURES/untyped.lean" --json)"
EXIT2=$?
CLASS2="$(echo "$OUT2" | python3 -c 'import json,sys; print(json.load(sys.stdin)["sites"][0]["class"])')"
BLOCKING2=$(json_field "$OUT2" "vacuous_blocking_count")

if [ "$EXIT2" -eq 1 ] && [ "$CLASS2" = "untyped" ] && [ "$BLOCKING2" = "1" ]; then
  pass "Case 2: def X := True classifies untyped, exit 1"
else
  fail "Case 2: expected untyped/exit1/blocking1, got exit=$EXIT2 class=$CLASS2 blocking=$BLOCKING2"
fi

# ---------------------------------------------------------------------
# Case 3: typed-but-unreferenced -- typed_orphan, blocking, exit 1.
# ---------------------------------------------------------------------
OUT3="$(bash "$TOOL_SRC" "$FIXTURES/typed_orphan.lean" --json)"
EXIT3=$?
CLASS3="$(echo "$OUT3" | python3 -c 'import json,sys; print(json.load(sys.stdin)["sites"][0]["class"])')"
BLOCKING3=$(json_field "$OUT3" "vacuous_blocking_count")

if [ "$EXIT3" -eq 1 ] && [ "$CLASS3" = "typed_orphan" ] && [ "$BLOCKING3" = "1" ]; then
  pass "Case 3: typed-but-unreferenced declaration classifies typed_orphan, exit 1"
else
  fail "Case 3: expected typed_orphan/exit1/blocking1, got exit=$EXIT3 class=$CLASS3 blocking=$BLOCKING3"
fi

# ---------------------------------------------------------------------
# Case 4: trivial inside a comment or string literal -- not counted at all.
# ---------------------------------------------------------------------
OUT4="$(bash "$TOOL_SRC" "$FIXTURES/not_counted.lean" --json)"
EXIT4=$?
SITE_COUNT4="$(echo "$OUT4" | python3 -c 'import json,sys; print(len(json.load(sys.stdin)["sites"]))')"

if [ "$EXIT4" -eq 0 ] && [ "$SITE_COUNT4" = "0" ]; then
  pass "Case 4: trivial in a comment/string literal contributes zero sites, exit 0"
else
  fail "Case 4: expected zero sites/exit0, got exit=$EXIT4 site_count=$SITE_COUNT4"
fi

# ---------------------------------------------------------------------
# Case 5: anonymous instance -- unclassified, blocking (fail-closed), exit 1.
# ---------------------------------------------------------------------
OUT5="$(bash "$TOOL_SRC" "$FIXTURES/unclassified.lean" --json)"
EXIT5=$?
CLASS5="$(echo "$OUT5" | python3 -c 'import json,sys; print(json.load(sys.stdin)["sites"][0]["class"])')"
BLOCKING5=$(json_field "$OUT5" "vacuous_blocking_count")

if [ "$EXIT5" -eq 1 ] && [ "$CLASS5" = "unclassified" ] && [ "$BLOCKING5" = "1" ]; then
  pass "Case 5: anonymous instance classifies unclassified (fail-closed), exit 1"
else
  fail "Case 5: expected unclassified/exit1/blocking1, got exit=$EXIT5 class=$CLASS5 blocking=$BLOCKING5"
fi

# ---------------------------------------------------------------------
# Case 6: all fixtures together -- counts combine correctly (4 blocking: untyped, typed_orphan,
# unclassified, plus not_counted contributes 0; 1 justified: envAssumed), and Case 1's site is
# still correctly typed_consumed even alongside the blocking sites.
# ---------------------------------------------------------------------
OUT6="$(bash "$TOOL_SRC" "$FIXTURES"/*.lean --json)"
EXIT6=$?
BLOCKING6=$(json_field "$OUT6" "vacuous_blocking_count")
JUSTIFIED6=$(json_field "$OUT6" "vacuous_justified_count")
ENVASSUMED_CLASS6="$(echo "$OUT6" | python3 -c '
import json, sys
d = json.load(sys.stdin)
site = next(s for s in d["sites"] if s["declaration"] == "envAssumed")
print(site["class"])
')"

if [ "$EXIT6" -eq 1 ] && [ "$BLOCKING6" = "3" ] && [ "$JUSTIFIED6" = "1" ] \
   && [ "$ENVASSUMED_CLASS6" = "typed_consumed" ]; then
  pass "Case 6: combined fixture run reports blocking=3 justified=1, envAssumed still typed_consumed, exit 1"
else
  fail "Case 6: expected blocking3/justified1/typed_consumed/exit1, got exit=$EXIT6 blocking=$BLOCKING6 justified=$JUSTIFIED6 envAssumed_class=$ENVASSUMED_CLASS6"
fi

# ---------------------------------------------------------------------
# Case 7: usage/missing-target/empty-corpus exit codes (sanity -- mirrors
# lean-sorry-census.sh's own contract, confirming this script did not silently diverge from it).
# ---------------------------------------------------------------------
bash "$TOOL_SRC" >/dev/null 2>&1
EXIT7A=$?
WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT
bash "$TOOL_SRC" "$WORKDIR/does-not-exist.lean" >/dev/null 2>&1
EXIT7B=$?
mkdir -p "$WORKDIR/empty"
bash "$TOOL_SRC" "$WORKDIR/empty" >/dev/null 2>&1
EXIT7C=$?

if [ "$EXIT7A" -eq 64 ] && [ "$EXIT7B" -eq 65 ] && [ "$EXIT7C" -eq 66 ]; then
  pass "Case 7: usage(64)/missing-target(65)/empty-corpus(66) exit codes match the sorry-census contract"
else
  fail "Case 7: expected 64/65/66, got usage=$EXIT7A missing=$EXIT7B empty=$EXIT7C"
fi

echo ""
echo "Results: $PASSED passed, $FAILED failed"
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

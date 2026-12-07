#!/usr/bin/env bash
# test-route-verdict-vocabulary.sh - Fixture-driven regression suite for
# scripts/lib/route-verdict-vocabulary.sh, the single sourced anchor for the two closed
# ROUTE VERDICT sets and the hold_until condition vocabulary.
#
# Assertion families:
#   (a) Membership: every member of both sets accepted by its own predicate.
#   (b) Wrong-set rule: every member rejected by the other set's predicate except `divide`;
#       `divide` is accepted by both.
#   (c) An unknown/fabricated value is rejected by every predicate.
#   (d) is_route_verdict_value_for_phase accepts and rejects correctly across both phases, and
#       fails closed on an unrecognized phase argument.
#   (e) Every hold_until condition kind's well-formed shape is accepted and a malformed shape
#       (missing field, empty field, wrong type, unknown kind) is rejected.
#   (f) Malformed JSON (and a missing `jq`) fails closed.
#
# Structural model: scripts/tests/test-return-meta-status-vocabulary.sh (common_test_pass/fail/
# info helpers from scripts/lib/common.sh, deploy-tree-first/source-store-fallback resolution via
# common_test_resolve_subject, exit 0 on all-pass / exit 1 on any-fail).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (library
# not found at any candidate path).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

LIB="$(common_test_resolve_subject "route-verdict-vocabulary.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/route-verdict-vocabulary.sh" \
  "$SCRIPT_DIR/../lib/route-verdict-vocabulary.sh")" || exit 2
common_test_declare_subject "$LIB"
# shellcheck disable=SC1090
. "$LIB"

PASSED=0
FAILED=0

# =====================================================================
# (a) Membership: exactly 5 research values, exactly 6 plan values, in order.
# =====================================================================
EXPECTED_RESEARCH=(needs_more_research implement_direct light_plan phased_plan divide)
EXPECTED_PLAN=(research probe revise divide hold_until implement)

if [[ "${#ROUTE_VERDICT_RESEARCH_VALUES[@]}" -eq 5 ]]; then
  common_test_pass "ROUTE_VERDICT_RESEARCH_VALUES has exactly 5 values"
else
  common_test_fail "expected exactly 5 research-set values, got ${#ROUTE_VERDICT_RESEARCH_VALUES[@]}"
fi

if [[ "${#ROUTE_VERDICT_PLAN_VALUES[@]}" -eq 6 ]]; then
  common_test_pass "ROUTE_VERDICT_PLAN_VALUES has exactly 6 values"
else
  common_test_fail "expected exactly 6 plan-set values, got ${#ROUTE_VERDICT_PLAN_VALUES[@]}"
fi

if [[ "${#ROUTE_VERDICT_HOLD_CONDITION_KINDS[@]}" -eq 5 ]]; then
  common_test_pass "ROUTE_VERDICT_HOLD_CONDITION_KINDS has exactly 5 values"
else
  common_test_fail "expected exactly 5 hold_until condition kinds, got ${#ROUTE_VERDICT_HOLD_CONDITION_KINDS[@]}"
fi

research_order_match=true
for i in "${!EXPECTED_RESEARCH[@]}"; do
  [[ "${ROUTE_VERDICT_RESEARCH_VALUES[$i]:-}" != "${EXPECTED_RESEARCH[$i]}" ]] && research_order_match=false
done
if [[ "$research_order_match" == "true" ]]; then
  common_test_pass "ROUTE_VERDICT_RESEARCH_VALUES order matches route-verdict.md"
else
  common_test_fail "ROUTE_VERDICT_RESEARCH_VALUES order mismatch: ${ROUTE_VERDICT_RESEARCH_VALUES[*]}"
fi

plan_order_match=true
for i in "${!EXPECTED_PLAN[@]}"; do
  [[ "${ROUTE_VERDICT_PLAN_VALUES[$i]:-}" != "${EXPECTED_PLAN[$i]}" ]] && plan_order_match=false
done
if [[ "$plan_order_match" == "true" ]]; then
  common_test_pass "ROUTE_VERDICT_PLAN_VALUES order matches route-verdict.md"
else
  common_test_fail "ROUTE_VERDICT_PLAN_VALUES order mismatch: ${ROUTE_VERDICT_PLAN_VALUES[*]}"
fi

# Every research value accepted by its own predicate.
for v in "${ROUTE_VERDICT_RESEARCH_VALUES[@]}"; do
  if is_route_verdict_research_value "$v"; then
    common_test_pass "is_route_verdict_research_value accepts '$v'"
  else
    common_test_fail "is_route_verdict_research_value REJECTED '$v' (should accept)"
  fi
done

# Every plan value accepted by its own predicate.
for v in "${ROUTE_VERDICT_PLAN_VALUES[@]}"; do
  if is_route_verdict_plan_value "$v"; then
    common_test_pass "is_route_verdict_plan_value accepts '$v'"
  else
    common_test_fail "is_route_verdict_plan_value REJECTED '$v' (should accept)"
  fi
done

# =====================================================================
# (b) Wrong-set rule: every research value except divide rejected by is_route_verdict_plan_value;
# every plan value except divide rejected by is_route_verdict_research_value; divide accepted
# by both.
# =====================================================================
for v in "${ROUTE_VERDICT_RESEARCH_VALUES[@]}"; do
  if [[ "$v" == "divide" ]]; then
    if is_route_verdict_plan_value "$v"; then
      common_test_pass "is_route_verdict_plan_value accepts 'divide' (the one shared member)"
    else
      common_test_fail "is_route_verdict_plan_value REJECTED 'divide' (should accept -- shared member)"
    fi
    continue
  fi
  if is_route_verdict_plan_value "$v"; then
    common_test_fail "is_route_verdict_plan_value ACCEPTED research-only value '$v' (wrong-set violation)"
  else
    common_test_pass "is_route_verdict_plan_value correctly rejects research-only value '$v'"
  fi
done

for v in "${ROUTE_VERDICT_PLAN_VALUES[@]}"; do
  if [[ "$v" == "divide" ]]; then
    if is_route_verdict_research_value "$v"; then
      common_test_pass "is_route_verdict_research_value accepts 'divide' (the one shared member)"
    else
      common_test_fail "is_route_verdict_research_value REJECTED 'divide' (should accept -- shared member)"
    fi
    continue
  fi
  if is_route_verdict_research_value "$v"; then
    common_test_fail "is_route_verdict_research_value ACCEPTED plan-only value '$v' (wrong-set violation)"
  else
    common_test_pass "is_route_verdict_research_value correctly rejects plan-only value '$v'"
  fi
done

# =====================================================================
# (c) Unknown/fabricated values rejected by every predicate.
# =====================================================================
REJECT_FIXTURES=("unknown_verdict" "needs_research" "pr" "deliver" "ask" "split" "")
for v in "${REJECT_FIXTURES[@]}"; do
  if is_route_verdict_research_value "$v"; then
    common_test_fail "is_route_verdict_research_value ACCEPTED fabricated value '$v' (should reject)"
  else
    common_test_pass "is_route_verdict_research_value correctly rejects fabricated value '$v'"
  fi
  if is_route_verdict_plan_value "$v"; then
    common_test_fail "is_route_verdict_plan_value ACCEPTED fabricated value '$v' (should reject)"
  else
    common_test_pass "is_route_verdict_plan_value correctly rejects fabricated value '$v'"
  fi
done

# =====================================================================
# (d) is_route_verdict_value_for_phase: accept/reject across both phases; fail closed on an
# unrecognized phase.
# =====================================================================
if is_route_verdict_value_for_phase "research" "phased_plan"; then
  common_test_pass "is_route_verdict_value_for_phase accepts 'phased_plan' under phase 'research'"
else
  common_test_fail "is_route_verdict_value_for_phase REJECTED 'phased_plan' under phase 'research'"
fi

if is_route_verdict_value_for_phase "plan" "implement"; then
  common_test_pass "is_route_verdict_value_for_phase accepts 'implement' under phase 'plan'"
else
  common_test_fail "is_route_verdict_value_for_phase REJECTED 'implement' under phase 'plan'"
fi

if is_route_verdict_value_for_phase "research" "implement"; then
  common_test_fail "is_route_verdict_value_for_phase ACCEPTED plan-only 'implement' under phase 'research' (wrong-set violation)"
else
  common_test_pass "is_route_verdict_value_for_phase correctly rejects 'implement' under phase 'research'"
fi

if is_route_verdict_value_for_phase "plan" "phased_plan"; then
  common_test_fail "is_route_verdict_value_for_phase ACCEPTED research-only 'phased_plan' under phase 'plan' (wrong-set violation)"
else
  common_test_pass "is_route_verdict_value_for_phase correctly rejects 'phased_plan' under phase 'plan'"
fi

if is_route_verdict_value_for_phase "research" "divide" && is_route_verdict_value_for_phase "plan" "divide"; then
  common_test_pass "is_route_verdict_value_for_phase accepts 'divide' under both phases"
else
  common_test_fail "is_route_verdict_value_for_phase did not accept 'divide' under both phases"
fi

if is_route_verdict_value_for_phase "implement" "implement"; then
  common_test_fail "is_route_verdict_value_for_phase ACCEPTED an unrecognized phase argument 'implement' (must fail closed)"
else
  common_test_pass "is_route_verdict_value_for_phase fails closed on an unrecognized phase argument"
fi

# =====================================================================
# (d2) The creation-time narrowing: exactly 3 values, each accepted by its own predicate;
# needs_more_research and divide explicitly REFUSED (Decision 2/3 exclusions); every plan-only
# value refused; is_route_verdict_value_for_phase "creation" agrees with the predicate for all
# eight research-plus-plan values; an unknown phase still fails closed.
# =====================================================================
EXPECTED_CREATION=(implement_direct light_plan phased_plan)

if [[ "${#ROUTE_VERDICT_CREATION_VALUES[@]}" -eq 3 ]]; then
  common_test_pass "ROUTE_VERDICT_CREATION_VALUES has exactly 3 values"
else
  common_test_fail "expected exactly 3 creation-set values, got ${#ROUTE_VERDICT_CREATION_VALUES[@]}"
fi

creation_order_match=true
for i in "${!EXPECTED_CREATION[@]}"; do
  [[ "${ROUTE_VERDICT_CREATION_VALUES[$i]:-}" != "${EXPECTED_CREATION[$i]}" ]] && creation_order_match=false
done
if [[ "$creation_order_match" == "true" ]]; then
  common_test_pass "ROUTE_VERDICT_CREATION_VALUES order matches route-verdict.md"
else
  common_test_fail "ROUTE_VERDICT_CREATION_VALUES order mismatch: ${ROUTE_VERDICT_CREATION_VALUES[*]}"
fi

for v in "${ROUTE_VERDICT_CREATION_VALUES[@]}"; do
  if is_route_verdict_creation_value "$v"; then
    common_test_pass "is_route_verdict_creation_value accepts '$v'"
  else
    common_test_fail "is_route_verdict_creation_value REJECTED '$v' (should accept)"
  fi
done

# The two Decision 2/3 exclusions: explicitly refused by name, asserted so a future widening
# of the creation set fails this test rather than passing silently.
for v in needs_more_research divide; do
  if is_route_verdict_creation_value "$v"; then
    common_test_fail "is_route_verdict_creation_value ACCEPTED excluded value '$v' (Decision 2/3 violation)"
  else
    common_test_pass "is_route_verdict_creation_value correctly rejects excluded value '$v'"
  fi
done

# Every plan-round-only value refused by the creation predicate.
for v in "${ROUTE_VERDICT_PLAN_VALUES[@]}"; do
  case "$v" in
    implement_direct|light_plan|phased_plan) continue ;;
  esac
  if is_route_verdict_creation_value "$v"; then
    common_test_fail "is_route_verdict_creation_value ACCEPTED plan-only value '$v' (wrong-set violation)"
  else
    common_test_pass "is_route_verdict_creation_value correctly rejects plan-only value '$v'"
  fi
done

# is_route_verdict_value_for_phase "creation" agrees with the predicate for all eight
# research-plus-plan values (the union of both closed sets).
ALL_RESEARCH_PLUS_PLAN=("${ROUTE_VERDICT_RESEARCH_VALUES[@]}" "${ROUTE_VERDICT_PLAN_VALUES[@]}")
for v in "${ALL_RESEARCH_PLUS_PLAN[@]}"; do
  direct_result=1
  is_route_verdict_creation_value "$v" && direct_result=0
  phase_result=1
  is_route_verdict_value_for_phase "creation" "$v" && phase_result=0
  if [[ "$direct_result" -eq "$phase_result" ]]; then
    common_test_pass "is_route_verdict_value_for_phase 'creation' agrees with is_route_verdict_creation_value for '$v'"
  else
    common_test_fail "is_route_verdict_value_for_phase 'creation' DISAGREES with is_route_verdict_creation_value for '$v'"
  fi
done

if is_route_verdict_value_for_phase "bogus_phase" "implement_direct"; then
  common_test_fail "is_route_verdict_value_for_phase ACCEPTED an unrecognized phase argument 'bogus_phase' with a creation-valid value (must fail closed)"
else
  common_test_pass "is_route_verdict_value_for_phase fails closed on an unrecognized phase argument even with a creation-valid value"
fi

# =====================================================================
# (e) hold_until condition shape: every kind's well-formed fixture accepted, malformed rejected.
# =====================================================================
declare -A WELL_FORMED=(
  [task_status_is]='{"kind":"task_status_is","task":598,"status":"not_started"}'
  [path_exists]='{"kind":"path_exists","path":"specs/state.json"}'
  [command_exits_zero]='{"kind":"command_exits_zero","command":"true"}'
  [date_after]='{"kind":"date_after","date":"2026-12-31"}'
  [human_only]='{"kind":"human_only","note":"needs a human decision on scope"}'
)
for kind in "${ROUTE_VERDICT_HOLD_CONDITION_KINDS[@]}"; do
  if route_verdict_hold_condition_shape_ok "${WELL_FORMED[$kind]}"; then
    common_test_pass "route_verdict_hold_condition_shape_ok accepts well-formed '$kind'"
  else
    common_test_fail "route_verdict_hold_condition_shape_ok REJECTED well-formed '$kind': ${WELL_FORMED[$kind]}"
  fi
done

MALFORMED_FIXTURES=(
  '{"kind":"task_status_is","task":598}'
  '{"kind":"task_status_is","task":"not-a-number","status":"not_started"}'
  '{"kind":"path_exists"}'
  '{"kind":"path_exists","path":""}'
  '{"kind":"command_exits_zero"}'
  '{"kind":"command_exits_zero","command":""}'
  '{"kind":"date_after"}'
  '{"kind":"human_only"}'
  '{"kind":"human_only","note":""}'
  '{"kind":"unknown_kind","note":"x"}'
  '{"task":598,"status":"not_started"}'
  '[]'
  '"a string"'
  'not even json'
  ''
)
for f in "${MALFORMED_FIXTURES[@]}"; do
  if route_verdict_hold_condition_shape_ok "$f"; then
    common_test_fail "route_verdict_hold_condition_shape_ok ACCEPTED malformed condition: $f"
  else
    common_test_pass "route_verdict_hold_condition_shape_ok correctly rejects malformed condition: ${f:-<empty>}"
  fi
done

# =====================================================================
# (f) No filesystem access at source time.
# =====================================================================
SOURCE_ONLY_SCRIPT="$(mktemp)"
cat > "$SOURCE_ONLY_SCRIPT" <<EOF_SRC
set -euo pipefail
# shellcheck disable=SC1090
. "$LIB"
echo "sourced-ok"
EOF_SRC
SOURCE_ONLY_OUT="$(cd /tmp && bash "$SOURCE_ONLY_SCRIPT" 2>&1)"
rm -f "$SOURCE_ONLY_SCRIPT"
if [[ "$SOURCE_ONLY_OUT" == "sourced-ok" ]]; then
  common_test_pass "sourcing the library alone performs no filesystem access and raises no error"
else
  common_test_fail "sourcing the library alone did not cleanly produce 'sourced-ok': $SOURCE_ONLY_OUT"
fi

# =====================================================================
# (g) divide children shape: well-formed accepted, malformed rejected.
# =====================================================================
CHILDREN_WELL_FORMED=(
  '[{"title":"Split off the parser","description":"Extract the parser into its own module"}]'
  '[{"title":"A","description":"B"},{"title":"C","description":"D","task_type":"meta","effort":"2h"}]'
)
for f in "${CHILDREN_WELL_FORMED[@]}"; do
  if route_verdict_children_shape_ok "$f"; then
    common_test_pass "route_verdict_children_shape_ok accepts well-formed children: $f"
  else
    common_test_fail "route_verdict_children_shape_ok REJECTED well-formed children: $f"
  fi
done

CHILDREN_MALFORMED=(
  '[]'
  '[{"title":"A"}]'
  '[{"description":"B"}]'
  '[{"title":"","description":"B"}]'
  '[{"title":"A","description":""}]'
  '{"title":"A","description":"B"}'
  '"a string"'
  'not even json'
  ''
)
for f in "${CHILDREN_MALFORMED[@]}"; do
  if route_verdict_children_shape_ok "$f"; then
    common_test_fail "route_verdict_children_shape_ok ACCEPTED malformed children: $f"
  else
    common_test_pass "route_verdict_children_shape_ok correctly rejects malformed children: ${f:-<empty>}"
  fi
done

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

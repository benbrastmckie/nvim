#!/usr/bin/env bash
# test-task-readiness-lib.sh - Fixture-driven regression suite for
# scripts/lib/task-readiness-lib.sh's readiness predicate (build_ready_set() / task_is_ready() /
# build_ready_pool()), extracted from orchestrate-suggest-next-batch.sh so a second consumer
# (the lint's zero-ready-member and non-dependency-closed findings) can share it.
#
# Structural model: test-task-lookup-lib.sh's direct-source-and-call model
# (common_test_pass/common_test_fail, a mktemp -d workdir with a trap EXIT cleanup). The subject
# is resolved SOURCE-STORE ONLY (never deploy-tree-first), the same rationale that suite's own
# comment documents: a freshly-added predicate may not yet exist in a stale deployed tree. This
# library's own task-classification-lib.sh dependency (is_terminal_status()) is also resolved
# source-store-first and sourced before the subject, matching the caller contract documented in
# the subject's own header comment.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (library not found, or REPO_ROOT unresolvable).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

CLASSIFICATION_LIB="$(common_test_resolve_subject "task-classification-lib.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/lib/task-classification-lib.sh" \
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/task-classification-lib.sh")" || exit 2
common_test_declare_subject "$CLASSIFICATION_LIB"
# shellcheck disable=SC1090
source "$CLASSIFICATION_LIB"

LIB="$(common_test_resolve_subject "task-readiness-lib.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/lib/task-readiness-lib.sh" \
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/task-readiness-lib.sh")" || exit 2
common_test_declare_subject "$LIB"
# shellcheck disable=SC1090
source "$LIB"

PASSED=0
FAILED=0

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

STATE_FILE="$WORKDIR/state.json"

# =====================================================================
# Fixture state: exercises every branch of build_ready_set().
#   901 - completed (terminal) -- never ready, never a member of READY_SET
#   902 - not_started, no dependencies -- ready
#   903 - hold -- excluded by the status-exclusion set even though non-terminal
#   904 - implementing -- excluded
#   905 - blocked -- excluded
#   906 - partial -- excluded
#   907 - not_started, depends on 901 (completed) -- ready (dependency satisfied)
#   908 - not_started, depends on 902 (not_started) -- NOT ready (dependency non-completed)
#   909 - not_started, depends on 999 (absent from active_projects) -- ready (absent dep treated
#         as satisfied)
# =====================================================================
cat > "$STATE_FILE" <<'EOF'
{
  "active_projects": [
    {"project_number": 901, "status": "completed", "dependencies": []},
    {"project_number": 902, "status": "not_started", "dependencies": []},
    {"project_number": 903, "status": "hold", "dependencies": []},
    {"project_number": 904, "status": "implementing", "dependencies": []},
    {"project_number": 905, "status": "blocked", "dependencies": []},
    {"project_number": 906, "status": "partial", "dependencies": []},
    {"project_number": 907, "status": "not_started", "dependencies": [901]},
    {"project_number": 908, "status": "not_started", "dependencies": [902]},
    {"project_number": 909, "status": "not_started", "dependencies": [999]}
  ]
}
EOF

build_ready_set

# =====================================================================
# Fixture (a): a terminal member (901, completed) is never ready.
# =====================================================================
if ! task_is_ready 901; then
  common_test_pass "fixture (a): a terminal (completed) member is never ready"
else
  common_test_fail "fixture (a): expected 901 (completed) to be NOT ready"
fi

# =====================================================================
# Fixture (b): a plain not_started member with no dependencies is ready.
# =====================================================================
if task_is_ready 902; then
  common_test_pass "fixture (b): a not_started member with no dependencies is ready"
else
  common_test_fail "fixture (b): expected 902 (not_started, no deps) to be ready"
fi

# =====================================================================
# Fixture (c): hold/implementing/blocked/partial members are each excluded, even though none
# of them is terminal per is_terminal_status().
# =====================================================================
for pair in "903:hold" "904:implementing" "905:blocked" "906:partial"; do
  tn="${pair%%:*}"
  label="${pair##*:}"
  if ! task_is_ready "$tn"; then
    common_test_pass "fixture (c): a '${label}' member ($tn) is excluded from readiness"
  else
    common_test_fail "fixture (c): expected $tn ('${label}') to be NOT ready"
  fi
done

# =====================================================================
# Fixture (d): a dependency that is itself "completed" satisfies readiness.
# =====================================================================
if task_is_ready 907; then
  common_test_pass "fixture (d): a member whose sole dependency is completed is ready"
else
  common_test_fail "fixture (d): expected 907 (dep 901 completed) to be ready"
fi

# =====================================================================
# Fixture (e): a dependency that is non-completed (not_started) blocks readiness.
# =====================================================================
if ! task_is_ready 908; then
  common_test_pass "fixture (e): a member whose dependency is non-completed is NOT ready"
else
  common_test_fail "fixture (e): expected 908 (dep 902 not_started) to be NOT ready"
fi

# =====================================================================
# Fixture (f): a dependency absent from active_projects entirely is treated as satisfied.
# =====================================================================
if task_is_ready 909; then
  common_test_pass "fixture (f): a member whose dependency is absent from active_projects is ready (treated as satisfied)"
else
  common_test_fail "fixture (f): expected 909 (dep 999 absent) to be ready"
fi

# =====================================================================
# Fixture (g): an id with no active_projects entry at all is never ready (absent key never
# populates READY_SET).
# =====================================================================
if ! task_is_ready 999; then
  common_test_pass "fixture (g): a task_id absent from active_projects entirely is never ready"
else
  common_test_fail "fixture (g): expected 999 (no active_projects entry) to be NOT ready"
fi

# =====================================================================
# Fixture (h): build_ready_pool()'s flat ascending stream matches the expected ready set exactly
# (902, 907, 909), one per line, ascending.
# =====================================================================
expected_pool=$'902\n907\n909'
actual_pool="$(build_ready_pool)"
if [ "$actual_pool" = "$expected_pool" ]; then
  common_test_pass "fixture (h): build_ready_pool() emits the expected ready set, ascending"
else
  common_test_fail "fixture (h): expected pool '$expected_pool', got '$actual_pool'"
fi

# =====================================================================
# Fixture (i): idempotency -- calling build_ready_set() a second time reproduces the identical
# set (it always starts from an empty set, per the function's own documented contract).
# =====================================================================
build_ready_set
second_pool="$(printf '%s\n' "${!READY_SET[@]}" | sort -n)"
if [ "$second_pool" = "$expected_pool" ]; then
  common_test_pass "fixture (i): a repeated build_ready_set() call reproduces the identical ready set"
else
  common_test_fail "fixture (i): expected repeated-call pool '$expected_pool', got '$second_pool'"
fi

# =====================================================================
# Fixture (j): READY_REASON values -- additive, populated by the same build_ready_set() call
# above. Covers `terminal:<status>`, `status:<...>`, `ready`, `waiting:<predecessor>(<status>)`,
# and `absent`.
# =====================================================================
if [ "$(task_readiness_reason 901)" = "terminal:completed" ]; then
  common_test_pass "fixture (j): 901 (completed) reads terminal:completed"
else
  common_test_fail "fixture (j): 901 (completed) reads terminal:completed" "  got: $(task_readiness_reason 901)"
fi
if [ "$(task_readiness_reason 902)" = "ready" ]; then
  common_test_pass "fixture (j): 902 (not_started, no deps) reads ready"
else
  common_test_fail "fixture (j): 902 (not_started, no deps) reads ready" "  got: $(task_readiness_reason 902)"
fi
for pair in "903:hold" "904:implementing" "905:blocked" "906:partial"; do
  tn="${pair%%:*}"
  label="${pair##*:}"
  if [ "$(task_readiness_reason "$tn")" = "status:${label}" ]; then
    common_test_pass "fixture (j): $tn ('${label}') reads status:${label}"
  else
    common_test_fail "fixture (j): $tn ('${label}') reads status:${label}" "  got: $(task_readiness_reason "$tn")"
  fi
done
if [ "$(task_readiness_reason 907)" = "ready" ]; then
  common_test_pass "fixture (j): 907 (dep 901 completed) reads ready"
else
  common_test_fail "fixture (j): 907 (dep 901 completed) reads ready" "  got: $(task_readiness_reason 907)"
fi
if [ "$(task_readiness_reason 908)" = "waiting:902(not_started)" ]; then
  common_test_pass "fixture (j): 908 (dep 902 not_started) reads waiting:902(not_started)"
else
  common_test_fail "fixture (j): 908 (dep 902 not_started) reads waiting:902(not_started)" "  got: $(task_readiness_reason 908)"
fi
if [ "$(task_readiness_reason 909)" = "ready" ]; then
  common_test_pass "fixture (j): 909 (dep 999 absent, treated satisfied) reads ready"
else
  common_test_fail "fixture (j): 909 (dep 999 absent, treated satisfied) reads ready" "  got: $(task_readiness_reason 909)"
fi
if [ "$(task_readiness_reason 999)" = "absent" ]; then
  common_test_pass "fixture (j): 999 (no active_projects entry) reads absent"
else
  common_test_fail "fixture (j): 999 (no active_projects entry) reads absent" "  got: $(task_readiness_reason 999)"
fi

# =====================================================================
# Fixture (k): a member with TWO dependencies, the first satisfied and the second not, names the
# FIRST unsatisfied dependency (declaration order), not the satisfied one.
# =====================================================================
cat > "$STATE_FILE" <<'EOF'
{
  "active_projects": [
    {"project_number": 901, "status": "completed", "dependencies": []},
    {"project_number": 902, "status": "not_started", "dependencies": []},
    {"project_number": 910, "status": "not_started", "dependencies": [901, 902]}
  ]
}
EOF
build_ready_set
if [ "$(task_readiness_reason 910)" = "waiting:902(not_started)" ]; then
  common_test_pass "fixture (k): a two-dependency member names the FIRST unsatisfied dependency in declaration order"
else
  common_test_fail "fixture (k): a two-dependency member names the FIRST unsatisfied dependency in declaration order" "  got: $(task_readiness_reason 910)"
fi

# Restore the primary fixture state and READY_SET/READY_REASON for any later fixture.
cat > "$STATE_FILE" <<'EOF'
{
  "active_projects": [
    {"project_number": 901, "status": "completed", "dependencies": []},
    {"project_number": 902, "status": "not_started", "dependencies": []},
    {"project_number": 903, "status": "hold", "dependencies": []},
    {"project_number": 904, "status": "implementing", "dependencies": []},
    {"project_number": 905, "status": "blocked", "dependencies": []},
    {"project_number": 906, "status": "partial", "dependencies": []},
    {"project_number": 907, "status": "not_started", "dependencies": [901]},
    {"project_number": 908, "status": "not_started", "dependencies": [902]},
    {"project_number": 909, "status": "not_started", "dependencies": [999]}
  ]
}
EOF
build_ready_set

# =====================================================================
# Fixture (l): build_ready_pool()'s output contract is byte-identical to before this additive
# change -- re-asserted after the READY_REASON fixtures above to confirm no shared state leaked.
# =====================================================================
actual_pool_after="$(build_ready_pool)"
if [ "$actual_pool_after" = "$expected_pool" ]; then
  common_test_pass "fixture (l): build_ready_pool()'s output contract is unaffected by READY_REASON"
else
  common_test_fail "fixture (l): build_ready_pool()'s output contract is unaffected by READY_REASON" "  got '$actual_pool_after'"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

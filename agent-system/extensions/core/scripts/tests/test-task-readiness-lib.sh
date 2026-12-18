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
# Fixture (m): READY_PRIORITY_RANK / task_priority_rank() -- critical, high, medium, low, unset,
# an unrecognized value, mixed case, and a task absent from active_projects entirely. Also
# covers that the rank is populated for terminal and status-excluded entries (wider coverage
# than READY_SET, matching READY_REASON).
#   920 - not_started, priority critical   -> rank 0
#   921 - not_started, priority high       -> rank 1
#   922 - not_started, priority HIGH       -> rank 1 (case-insensitive)
#   923 - not_started, priority medium     -> rank 2
#   924 - not_started, priority (absent)   -> rank 3 (unset)
#   925 - not_started, priority nonsense   -> rank 3 (unrecognized sorts as unset, never low)
#   926 - not_started, priority low        -> rank 4
#   927 - completed (terminal), priority high -> rank 1 (still populated despite terminal continue)
#   928 - hold (status-excluded), priority critical -> rank 0 (still populated despite exclusion continue)
# =====================================================================
cat > "$STATE_FILE" <<'EOF'
{
  "active_projects": [
    {"project_number": 920, "status": "not_started", "dependencies": [], "priority": "critical"},
    {"project_number": 921, "status": "not_started", "dependencies": [], "priority": "high"},
    {"project_number": 922, "status": "not_started", "dependencies": [], "priority": "HIGH"},
    {"project_number": 923, "status": "not_started", "dependencies": [], "priority": "medium"},
    {"project_number": 924, "status": "not_started", "dependencies": []},
    {"project_number": 925, "status": "not_started", "dependencies": [], "priority": "nonsense"},
    {"project_number": 926, "status": "not_started", "dependencies": [], "priority": "low"},
    {"project_number": 927, "status": "completed", "dependencies": [], "priority": "high"},
    {"project_number": 928, "status": "hold", "dependencies": [], "priority": "critical"}
  ]
}
EOF
build_ready_set

for pair in "920:0" "921:1" "922:1" "923:2" "924:3" "925:3" "926:4" "927:1" "928:0"; do
  tn="${pair%%:*}"
  expected_rank="${pair##*:}"
  got_rank="$(task_priority_rank "$tn")"
  if [ "$got_rank" = "$expected_rank" ]; then
    common_test_pass "fixture (m): task_priority_rank($tn) == $expected_rank"
  else
    common_test_fail "fixture (m): task_priority_rank($tn) == $expected_rank" "  got: $got_rank"
  fi
done

# Absent task (no active_projects entry at all) reads the lowest rank (4) -- the same `absent`
# disposition task_readiness_reason() takes for a stale roadmap member.
if [ "$(task_priority_rank 999)" = "4" ]; then
  common_test_pass "fixture (m): task_priority_rank(999) (absent from active_projects) == 4 (lowest)"
else
  common_test_fail "fixture (m): task_priority_rank(999) (absent) == 4" "  got: $(task_priority_rank 999)"
fi

# Restore the primary fixture state and READY_SET/READY_REASON/READY_PRIORITY_RANK for any later
# fixture.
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
# Fixture (n): READY_SET membership and build_ready_pool()'s ascending one-number-per-line
# output are unchanged by the READY_PRIORITY_RANK addition -- re-asserted after the priority
# fixtures above to confirm no shared state leaked.
# =====================================================================
actual_pool_after_priority="$(build_ready_pool)"
if [ "$actual_pool_after_priority" = "$expected_pool" ]; then
  common_test_pass "fixture (n): READY_SET membership / build_ready_pool() output is unaffected by READY_PRIORITY_RANK"
else
  common_test_fail "fixture (n): READY_SET membership / build_ready_pool() output is unaffected by READY_PRIORITY_RANK" "  got '$actual_pool_after_priority'"
fi

# =====================================================================
# Fixture (o): roadmap_ext_blocked -- the schema-backed external-block field. A task carrying
# it is excluded from READY_SET and reads `status:ext_blocked`; a task with the field absent or
# false is unaffected; and the field never overrides a terminal or status exclusion that fires
# first (the reason ladder is terminal > status > ext-blocked > waiting).
#   930 - not_started, roadmap_ext_blocked true   -> excluded, status:ext_blocked
#   931 - not_started, roadmap_ext_blocked false  -> ready (field present but false)
#   932 - not_started, field absent               -> ready (unaffected)
#   933 - completed (terminal), ext_blocked true  -> terminal:completed (terminal wins)
#   934 - hold (status-excluded), ext_blocked true-> status:hold (status wins)
#   935 - not_started, dep 902 unsatisfied, ext_blocked true -> status:ext_blocked
#         (ext-blocked is tested BEFORE the dependency walk, so it outranks `waiting`)
# =====================================================================
cat > "$STATE_FILE" <<'EOF'
{
  "active_projects": [
    {"project_number": 902, "status": "not_started", "dependencies": []},
    {"project_number": 930, "status": "not_started", "dependencies": [], "roadmap_ext_blocked": true},
    {"project_number": 931, "status": "not_started", "dependencies": [], "roadmap_ext_blocked": false},
    {"project_number": 932, "status": "not_started", "dependencies": []},
    {"project_number": 933, "status": "completed", "dependencies": [], "roadmap_ext_blocked": true},
    {"project_number": 934, "status": "hold", "dependencies": [], "roadmap_ext_blocked": true},
    {"project_number": 935, "status": "not_started", "dependencies": [902], "roadmap_ext_blocked": true}
  ]
}
EOF
build_ready_set

if ! task_is_ready 930; then
  common_test_pass "fixture (o): a roadmap_ext_blocked member is excluded from READY_SET"
else
  common_test_fail "fixture (o): expected 930 (roadmap_ext_blocked true) to be NOT ready"
fi
if [ "$(task_readiness_reason 930)" = "status:ext_blocked" ]; then
  common_test_pass "fixture (o): 930 (roadmap_ext_blocked true) reads status:ext_blocked"
else
  common_test_fail "fixture (o): 930 reads status:ext_blocked" "  got: $(task_readiness_reason 930)"
fi
for tn in 931 932; do
  if task_is_ready "$tn"; then
    common_test_pass "fixture (o): $tn (roadmap_ext_blocked absent or false) is unaffected and ready"
  else
    common_test_fail "fixture (o): expected $tn (ext_blocked absent/false) to be ready" "  reason: $(task_readiness_reason "$tn")"
  fi
done
if [ "$(task_readiness_reason 933)" = "terminal:completed" ]; then
  common_test_pass "fixture (o): a terminal member carrying roadmap_ext_blocked still reads terminal:completed"
else
  common_test_fail "fixture (o): 933 reads terminal:completed" "  got: $(task_readiness_reason 933)"
fi
if [ "$(task_readiness_reason 934)" = "status:hold" ]; then
  common_test_pass "fixture (o): a held member carrying roadmap_ext_blocked still reads status:hold"
else
  common_test_fail "fixture (o): 934 reads status:hold" "  got: $(task_readiness_reason 934)"
fi
if [ "$(task_readiness_reason 935)" = "status:ext_blocked" ]; then
  common_test_pass "fixture (o): ext-blocked outranks an unsatisfied predecessor in the reason ladder"
else
  common_test_fail "fixture (o): 935 reads status:ext_blocked" "  got: $(task_readiness_reason 935)"
fi
expected_ext_pool=$'902\n931\n932'
actual_ext_pool="$(build_ready_pool)"
if [ "$actual_ext_pool" = "$expected_ext_pool" ]; then
  common_test_pass "fixture (o): build_ready_pool() omits every roadmap_ext_blocked member"
else
  common_test_fail "fixture (o): expected pool '$expected_ext_pool', got '$actual_ext_pool'"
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

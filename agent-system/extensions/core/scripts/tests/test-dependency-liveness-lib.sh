#!/usr/bin/env bash
# test-dependency-liveness-lib.sh - Fixture-driven regression suite for
# scripts/lib/dependency-liveness-lib.sh: the shared dependency-liveness predicate behind the
# derived [BLOCKED] marker (docs/architecture/task-status-model.md).
#
# Structural model: test-task-lookup-lib.sh's direct-source-and-call model
# (common_test_pass/common_test_fail/common_test_info, a mktemp -d workdir with a trap EXIT
# cleanup, SOURCE-STORE-ONLY resolution via common_test_resolve_subject).
#
# Coverage: dependency_liveness_classify_status() over every predecessor disposition this
# library itself can classify (completed, archived/not-found, non-completed terminal
# (abandoned|expanded), and every ordinary-live-wait status); dependency_liveness_check_task()
# over empty dependencies[], a single discharged dependency, a single blocking dependency, and
# multiple dependencies (first-blocking-wins); and a generate-todo.sh render assertion for both
# the blocked and the just-unblocked state.
#
# TWO DISPOSITIONS DELIBERATELY NOT COVERED HERE, per this library's own header comment's "NOT
# COVERED" section: "non-terminal in-batch" vs. "non-terminal out-of-batch" (a live-cycle-only,
# batch-membership distinction this library has no concept of at all) and the ephemeral
# `failed_tasks[]` "itself failed" signal (session-ephemeral, never durable, never visible to
# this library's state.json-only reads). Both remain exactly as covered by
# test-orchestrate-cycle-plan.sh's own pre-existing dependency-verdict fixtures, which this
# phase's refactor (compute_dependency_verdict() now delegates its terminal/completed
# distinction to this library) left passing unchanged.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

# task-ref-ok:begin category 6-adjacent: every "task #N" / bare task-number literal in this file
# (fixture project_numbers 9201-9299, "task #<dep>") is synthetic fixture data exercising this
# library's own task-number argument and the render's own "held by task #N" text -- never a
# citation of this repo's own ephemeral task tracker.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

LIB="$(common_test_resolve_subject "dependency-liveness-lib.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/lib/dependency-liveness-lib.sh" \
  "$REPO_ROOT/agent-system/extensions/core/scripts/lib/dependency-liveness-lib.sh")" || exit 2
common_test_declare_subject "$LIB"
# shellcheck disable=SC1090
source "$LIB"

PASSED=0
FAILED=0

WORKDIR="$(mktemp -d)"
trap 'rm -rf "$WORKDIR"' EXIT

write_state() {
  # Usage: write_state <file> <<'EOF' ... EOF
  cat > "$1"
}

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# dependency_liveness_classify_status(): per-status pure function, no state.json read.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "dependency_liveness_classify_status(): every predecessor disposition"

for st in completed COMPLETED Completed; do
  if dependency_liveness_classify_status "$st"; then
    common_test_pass "classify_status('$st'): discharged (exit 0), case-insensitive"
  else
    common_test_fail "classify_status('$st'): expected exit 0 (discharged), got $?"
  fi
done

if dependency_liveness_classify_status ""; then
  common_test_pass "classify_status(''): an empty/not-found status discharges the edge (archived-and-completed assumption)"
else
  common_test_fail "classify_status(''): expected exit 0 (discharged), got $?"
fi

for st in abandoned EXPANDED; do
  dependency_liveness_classify_status "$st"
  rc=$?
  if [ "$rc" -eq 2 ]; then
    common_test_pass "classify_status('$st'): permanent (exit 2), case-insensitive"
  else
    common_test_fail "classify_status('$st'): expected exit 2 (permanent), got $rc"
  fi
done

for st in not_started researching researched planning planned implementing pr_ready blocked partial hold; do
  dependency_liveness_classify_status "$st"
  rc=$?
  if [ "$rc" -eq 1 ]; then
    common_test_pass "classify_status('$st'): ordinary live wait (exit 1)"
  else
    common_test_fail "classify_status('$st'): expected exit 1 (live), got $rc"
  fi
done

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# dependency_liveness_check_task(): state.json-walking convenience wrapper.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "dependency_liveness_check_task(): empty dependencies[]"
state1="$WORKDIR/state1.json"
write_state "$state1" <<'EOF'
{"active_projects":[{"project_number":9201,"status":"not_started","dependencies":[]}]}
EOF
dependency_liveness_check_task 9201 "$state1"
if [ "$DEPENDENCY_LIVENESS_BLOCKED" = "false" ] && [ -z "$DEPENDENCY_LIVENESS_HOLDING_TASK" ]; then
  common_test_pass "check_task: empty dependencies[] -> not blocked, no holding task"
else
  common_test_fail "check_task: expected not blocked, got BLOCKED=$DEPENDENCY_LIVENESS_BLOCKED holding=$DEPENDENCY_LIVENESS_HOLDING_TASK"
fi

common_test_info "dependency_liveness_check_task(): absent dependencies[] field (no key at all)"
state2="$WORKDIR/state2.json"
write_state "$state2" <<'EOF'
{"active_projects":[{"project_number":9202,"status":"not_started"}]}
EOF
dependency_liveness_check_task 9202 "$state2"
if [ "$DEPENDENCY_LIVENESS_BLOCKED" = "false" ]; then
  common_test_pass "check_task: absent dependencies[] key -> not blocked"
else
  common_test_fail "check_task: expected not blocked, got BLOCKED=$DEPENDENCY_LIVENESS_BLOCKED"
fi

common_test_info "dependency_liveness_check_task(): a single COMPLETED dependency discharges"
state3="$WORKDIR/state3.json"
write_state "$state3" <<'EOF'
{"active_projects":[
  {"project_number":9203,"status":"completed"},
  {"project_number":9204,"status":"not_started","dependencies":[9203]}
]}
EOF
dependency_liveness_check_task 9204 "$state3"
if [ "$DEPENDENCY_LIVENESS_BLOCKED" = "false" ]; then
  common_test_pass "check_task: a completed dependency discharges the edge -> not blocked"
else
  common_test_fail "check_task: expected not blocked, got BLOCKED=$DEPENDENCY_LIVENESS_BLOCKED"
fi

common_test_info "dependency_liveness_check_task(): a single ARCHIVED (not found) dependency discharges"
state4="$WORKDIR/state4.json"
write_state "$state4" <<'EOF'
{"active_projects":[
  {"project_number":9206,"status":"not_started","dependencies":[9205]}
]}
EOF
dependency_liveness_check_task 9206 "$state4"
if [ "$DEPENDENCY_LIVENESS_BLOCKED" = "false" ]; then
  common_test_pass "check_task: a dependency absent from active_projects[] (archived) discharges the edge -> not blocked"
else
  common_test_fail "check_task: expected not blocked, got BLOCKED=$DEPENDENCY_LIVENESS_BLOCKED"
fi

common_test_info "dependency_liveness_check_task(): a single LIVE (non-terminal) dependency blocks"
state5="$WORKDIR/state5.json"
write_state "$state5" <<'EOF'
{"active_projects":[
  {"project_number":9207,"status":"implementing"},
  {"project_number":9208,"status":"not_started","dependencies":[9207]}
]}
EOF
dependency_liveness_check_task 9208 "$state5"
if [ "$DEPENDENCY_LIVENESS_BLOCKED" = "true" ] && [ "$DEPENDENCY_LIVENESS_HOLDING_TASK" = "9207" ] \
    && [ "$DEPENDENCY_LIVENESS_HOLDING_STATUS" = "implementing" ]; then
  common_test_pass "check_task: a live (implementing) dependency blocks, naming the holding task and its status"
else
  common_test_fail "check_task: expected BLOCKED=true holding=9207 status=implementing, got BLOCKED=$DEPENDENCY_LIVENESS_BLOCKED holding=$DEPENDENCY_LIVENESS_HOLDING_TASK status=$DEPENDENCY_LIVENESS_HOLDING_STATUS"
fi

common_test_info "dependency_liveness_check_task(): a single PERMANENT (abandoned) dependency blocks"
state6="$WORKDIR/state6.json"
write_state "$state6" <<'EOF'
{"active_projects":[
  {"project_number":9209,"status":"abandoned"},
  {"project_number":9210,"status":"not_started","dependencies":[9209]}
]}
EOF
dependency_liveness_check_task 9210 "$state6"
if [ "$DEPENDENCY_LIVENESS_BLOCKED" = "true" ] && [ "$DEPENDENCY_LIVENESS_HOLDING_TASK" = "9209" ] \
    && [ "$DEPENDENCY_LIVENESS_HOLDING_STATUS" = "abandoned" ]; then
  common_test_pass "check_task: a permanent (abandoned) dependency blocks, naming the holding task and its status"
else
  common_test_fail "check_task: expected BLOCKED=true holding=9209 status=abandoned, got BLOCKED=$DEPENDENCY_LIVENESS_BLOCKED holding=$DEPENDENCY_LIVENESS_HOLDING_TASK status=$DEPENDENCY_LIVENESS_HOLDING_STATUS"
fi

common_test_info "dependency_liveness_check_task(): multiple dependencies, one discharged one live -- blocks on the live one"
state7="$WORKDIR/state7.json"
write_state "$state7" <<'EOF'
{"active_projects":[
  {"project_number":9211,"status":"completed"},
  {"project_number":9212,"status":"researching"},
  {"project_number":9213,"status":"not_started","dependencies":[9211,9212]}
]}
EOF
dependency_liveness_check_task 9213 "$state7"
if [ "$DEPENDENCY_LIVENESS_BLOCKED" = "true" ] && [ "$DEPENDENCY_LIVENESS_HOLDING_TASK" = "9212" ]; then
  common_test_pass "check_task: multiple dependencies -- the discharged one is skipped, the live one is reported"
else
  common_test_fail "check_task: expected BLOCKED=true holding=9212, got BLOCKED=$DEPENDENCY_LIVENESS_BLOCKED holding=$DEPENDENCY_LIVENESS_HOLDING_TASK"
fi

common_test_info "dependency_liveness_check_task(): multiple dependencies, all discharged -- not blocked"
state8="$WORKDIR/state8.json"
write_state "$state8" <<'EOF'
{"active_projects":[
  {"project_number":9214,"status":"completed"},
  {"project_number":9216,"status":"not_started","dependencies":[9214,9215]}
]}
EOF
dependency_liveness_check_task 9216 "$state8"
if [ "$DEPENDENCY_LIVENESS_BLOCKED" = "false" ]; then
  common_test_pass "check_task: one completed, one archived (not found) -- both discharged, not blocked"
else
  common_test_fail "check_task: expected not blocked, got BLOCKED=$DEPENDENCY_LIVENESS_BLOCKED holding=$DEPENDENCY_LIVENESS_HOLDING_TASK"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# generate-todo.sh render assertions: the derived [BLOCKED] marker and its clearing property.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
GEN_TODO="$(common_test_resolve_subject "generate-todo.sh" "source-store" \
  "$REPO_ROOT/.claude/scripts/generate-todo.sh" \
  "$REPO_ROOT/agent-system/extensions/core/scripts/generate-todo.sh")" || exit 2
common_test_declare_subject "$GEN_TODO"

common_test_info "generate-todo.sh render: a dependency-gated task renders [BLOCKED] while state.json keeps its own resting status"
render_root="$WORKDIR/render"
mkdir -p "$render_root/.claude/scripts/lib" "$render_root/specs"
GEN_TODO_DIR="$(cd "$(dirname "$GEN_TODO")" && pwd)"
cp "$GEN_TODO" "$render_root/.claude/scripts/generate-todo.sh"
for f in common.sh status-vocabulary.sh dependency-liveness-lib.sh; do
  src="$GEN_TODO_DIR/lib/$f"
  [ -f "$src" ] && cp "$src" "$render_root/.claude/scripts/lib/$f"
done
# generate-task-order.sh is a hard dependency generate-todo.sh sources via
# "${SCRIPT_DIR}/generate-task-order.sh --print" -- without it generate-todo.sh degrades to a
# non-fatal warning and leaves TODO.md at its pre-run content (same caveat documented in
# test-update-task-status.sh's own setup). Copy it and deploy-root-guard.sh alongside.
for f in generate-task-order.sh deploy-root-guard.sh; do
  src="$GEN_TODO_DIR/$f"
  [ -f "$src" ] && cp "$src" "$render_root/.claude/scripts/$f"
done
chmod +x "$render_root/.claude/scripts/"*.sh 2>/dev/null

render_state="$render_root/specs/state.json"
write_state "$render_state" <<'EOF'
{
  "next_project_number": 9220,
  "active_projects": [
    {"project_number": 9217, "project_name": "render_pred", "status": "implementing", "task_type": "general", "title": "Predecessor", "description": "the predecessor the dependent waits on", "dependencies": [], "file_scope": []},
    {"project_number": 9218, "project_name": "render_dependent", "status": "not_started", "task_type": "general", "title": "Dependent", "description": "depends on the still-live predecessor", "dependencies": [9217], "file_scope": []}
  ]
}
EOF

( cd "$render_root" && REPO_ROOT="$render_root" bash .claude/scripts/generate-todo.sh >/dev/null 2>&1 )

if grep -q '### 9218\. Dependent' "$render_root/specs/TODO.md" 2>/dev/null \
    && grep -A5 '### 9218\. Dependent' "$render_root/specs/TODO.md" | grep -q '\*\*Status\*\*: \[BLOCKED\]'; then
  common_test_pass "render: the dependent renders [BLOCKED] in TODO.md while its predecessor is still live"
else
  common_test_fail "render: expected [BLOCKED] for the dependent task, TODO.md: $(cat "$render_root/specs/TODO.md" 2>/dev/null)"
fi
if jq -e '.active_projects[] | select(.project_number == 9218) | .status == "not_started"' "$render_state" >/dev/null 2>&1; then
  common_test_pass "render: state.json still records the dependent's own resting status (not_started) -- the derivation is never stored"
else
  common_test_fail "render: expected state.json status to remain not_started, got: $(jq -c '.active_projects[] | select(.project_number == 9218)' "$render_state")"
fi
if grep -A5 '### 9218\. Dependent' "$render_root/specs/TODO.md" | grep -q 'Dependency-blocked.*held by task #9217'; then
  common_test_pass "render: the legibility line names the holding predecessor (#9217)"
else
  common_test_fail "render: expected a Dependency-blocked line naming #9217, TODO.md: $(cat "$render_root/specs/TODO.md" 2>/dev/null)"
fi

common_test_info "generate-todo.sh render: the marker clears the moment the predecessor completes, with no write and no reconciler"
jq '(.active_projects[] | select(.project_number == 9217) | .status) = "completed"' "$render_state" \
  > "${render_state}.tmp" && mv "${render_state}.tmp" "$render_state"
( cd "$render_root" && REPO_ROOT="$render_root" bash .claude/scripts/generate-todo.sh >/dev/null 2>&1 )
if grep -A5 '### 9218\. Dependent' "$render_root/specs/TODO.md" | grep -q '\*\*Status\*\*: \[NOT STARTED\]'; then
  common_test_pass "render: once the predecessor completes, the NEXT render drops [BLOCKED] -- the dependent's own resting marker [NOT STARTED] shows through"
else
  common_test_fail "render: expected [NOT STARTED] once unblocked, TODO.md: $(cat "$render_root/specs/TODO.md" 2>/dev/null)"
fi
if ! grep -A5 '### 9218\. Dependent' "$render_root/specs/TODO.md" | grep -q 'Dependency-blocked'; then
  common_test_pass "render: the legibility line is gone once unblocked"
else
  common_test_fail "render: unexpected lingering Dependency-blocked line after unblocking"
fi

echo ""
echo "==================================================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "==================================================================="

# task-ref-ok:end

[ "$FAILED" -eq 0 ]

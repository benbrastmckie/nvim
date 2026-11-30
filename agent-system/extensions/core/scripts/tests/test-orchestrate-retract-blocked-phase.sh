#!/usr/bin/env bash
# test-orchestrate-retract-blocked-phase.sh - Fixture suite for
# orchestrate-retract-blocked-phase.sh: retracting a [BLOCKED] phase heading to [NOT STARTED]
# for one named task, after its pending user question has been answered.
#
# Structural model: a minimal sandbox tree under $WORKDIR/.claude/scripts/ (plus lib/) so
# deploy-root-guard.sh's `*/.claude` parent-directory check passes and every sibling script's
# own SCRIPT_DIR-anchored repo-root resolution lands inside the fixture, never the real repo --
# the same convention test-orchestrate-triage-classify.sh and test-orchestrate-cycle-plan.sh
# already use. Each fixture task directory carries no `.lock/holder.json`, so
# phase_heartbeat_pulse() takes its documented no-holder no-op path and never blocks.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (a
# required collaborator script was not found).

# task-ref-ok:begin category 6-adjacent: every "--task 900N"/"900N_c*" literal in this file is
# synthetic fixture data exercising orchestrate-retract-blocked-phase.sh's OWN --task input (an
# arbitrary integer identifying the task whose plan file is being retracted) -- never a citation
# of this repo's own ephemeral task tracker. The fixture task numbers (9001-9999) are arbitrary
# and carry no relationship to any real specs/{NNN}_{SLUG}/ task directory. Mirrors the identical
# task-ref-ok precedent in test-git-commit-phase.sh and test-git-commit-scoped.sh.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
CORE_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

PASSED=0
FAILED=0

require_file() {
  if [ ! -f "$1" ]; then
    echo "ERROR: expected $1" >&2
    exit 2
  fi
}

SUT_SRC="$CORE_DIR/orchestrate-retract-blocked-phase.sh"
require_file "$SUT_SRC"
for f in update-phase-status.sh deploy-root-guard.sh \
         lib/common.sh lib/task-lookup-lib.sh lib/phase-heading-patterns.sh \
         lib/phase-heartbeat-lib.sh; do
  require_file "$CORE_DIR/$f"
done

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required and is not on PATH" >&2
  exit 2
fi

common_test_workdir_init

mkdir -p "$WORKDIR/.claude/scripts/lib" "$WORKDIR/specs"
for f in orchestrate-retract-blocked-phase.sh update-phase-status.sh deploy-root-guard.sh; do
  cp "$CORE_DIR/$f" "$WORKDIR/.claude/scripts/$f"
done
for f in common.sh task-lookup-lib.sh phase-heading-patterns.sh phase-heartbeat-lib.sh; do
  cp "$CORE_DIR/lib/$f" "$WORKDIR/.claude/scripts/lib/$f"
done
chmod +x "$WORKDIR"/.claude/scripts/*.sh

SUT="$WORKDIR/.claude/scripts/orchestrate-retract-blocked-phase.sh"
STATE_FILE="$WORKDIR/specs/state.json"

write_state() {
  # Usage: write_state <<'EOF' ... EOF   (writes stdin to STATE_FILE)
  cat > "$STATE_FILE"
}

run_sut() {
  # Usage: run_sut [extra args...]
  # No case in this suite asserts on the SUT's stdout (every assertion reads LAST_EXIT,
  # LAST_STDERR, or the plan file on disk), so stdout is discarded rather than captured into an
  # unused variable.
  local stderr_file
  stderr_file="$(mktemp)"
  bash "$SUT" "$@" >/dev/null 2>"$stderr_file"
  LAST_EXIT=$?
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stderr_file"
}

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 1: one [BLOCKED] phase -> retracted to [NOT STARTED]; every other heading byte-identical.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 1: one [BLOCKED] phase is retracted to [NOT STARTED]"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9001, "project_name": "c1_one_blocked", "task_type": "general", "status": "blocked", "description": "one blocked phase", "dependencies": [], "file_scope": []}
  ]
}
EOF
rm -rf "$WORKDIR/specs/9001_c1_one_blocked"
mkdir -p "$WORKDIR/specs/9001_c1_one_blocked/plans"
cat > "$WORKDIR/specs/9001_c1_one_blocked/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: Setup [COMPLETED]

Body text for phase 1.

### Phase 2: The blocked one [BLOCKED]

Body text for phase 2.

### Phase 3: Later [NOT STARTED]

Body text for phase 3.
EOF
cp "$WORKDIR/specs/9001_c1_one_blocked/plans/01_plan.md" "$WORKDIR/case1-before.md"

run_sut --task 9001 --session sess_case1

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case 1: SUT exits 0"
else
  common_test_fail "Case 1: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if grep -qE '^### Phase 2: The blocked one \[NOT STARTED\]$' "$WORKDIR/specs/9001_c1_one_blocked/plans/01_plan.md"; then
  common_test_pass "Case 1: phase 2's heading now reads [NOT STARTED]"
else
  common_test_fail "Case 1: phase 2's heading was not retracted (file: $(cat "$WORKDIR/specs/9001_c1_one_blocked/plans/01_plan.md"))"
fi
if diff <(grep -E '^### Phase (1|3):' "$WORKDIR/case1-before.md") <(grep -E '^### Phase (1|3):' "$WORKDIR/specs/9001_c1_one_blocked/plans/01_plan.md") >/dev/null; then
  common_test_pass "Case 1: phases 1 and 3's headings are byte-identical to before"
else
  common_test_fail "Case 1: phase 1 or 3's heading unexpectedly changed"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 2: no [BLOCKED] phase -> no-op, exit 0, file byte-identical.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 2: no [BLOCKED] phase is a no-op (exit 0, file untouched)"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9002, "project_name": "c2_no_blocked", "task_type": "general", "status": "implementing", "description": "no blocked phase", "dependencies": [], "file_scope": []}
  ]
}
EOF
rm -rf "$WORKDIR/specs/9002_c2_no_blocked"
mkdir -p "$WORKDIR/specs/9002_c2_no_blocked/plans"
cat > "$WORKDIR/specs/9002_c2_no_blocked/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: Setup [COMPLETED]

### Phase 2: Not blocked [IN PROGRESS]
EOF
cp "$WORKDIR/specs/9002_c2_no_blocked/plans/01_plan.md" "$WORKDIR/case2-before.md"

run_sut --task 9002 --session sess_case2

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case 2: SUT exits 0 on a no-op"
else
  common_test_fail "Case 2: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDERR" | grep -q "no-op"; then
  common_test_pass "Case 2: the no-op is loudly traced on stderr"
else
  common_test_fail "Case 2: expected a loud no-op trace on stderr, got: $LAST_STDERR"
fi
if diff "$WORKDIR/case2-before.md" "$WORKDIR/specs/9002_c2_no_blocked/plans/01_plan.md" >/dev/null; then
  common_test_pass "Case 2: the plan file is byte-identical to before"
else
  common_test_fail "Case 2: the plan file unexpectedly changed on a no-op"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 3: two [BLOCKED] phases -> both retracted (never a guess at which one to prefer).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 3: two [BLOCKED] phases are BOTH retracted"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9003, "project_name": "c3_two_blocked", "task_type": "general", "status": "blocked", "description": "two blocked phases", "dependencies": [], "file_scope": []}
  ]
}
EOF
rm -rf "$WORKDIR/specs/9003_c3_two_blocked"
mkdir -p "$WORKDIR/specs/9003_c3_two_blocked/plans"
cat > "$WORKDIR/specs/9003_c3_two_blocked/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: First blocked [BLOCKED]

### Phase 2: Fine [COMPLETED]

### Phase 3: Second blocked [BLOCKED]
EOF

run_sut --task 9003 --session sess_case3

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case 3: SUT exits 0"
else
  common_test_fail "Case 3: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if grep -qE '^### Phase 1: First blocked \[NOT STARTED\]$' "$WORKDIR/specs/9003_c3_two_blocked/plans/01_plan.md" && \
   grep -qE '^### Phase 3: Second blocked \[NOT STARTED\]$' "$WORKDIR/specs/9003_c3_two_blocked/plans/01_plan.md"; then
  common_test_pass "Case 3: both phase 1 and phase 3 are retracted to [NOT STARTED]"
else
  common_test_fail "Case 3: expected both phases retracted, got: $(cat "$WORKDIR/specs/9003_c3_two_blocked/plans/01_plan.md")"
fi
if grep -qE '^### Phase 2: Fine \[COMPLETED\]$' "$WORKDIR/specs/9003_c3_two_blocked/plans/01_plan.md"; then
  common_test_pass "Case 3: the untouched phase 2 heading is unchanged"
else
  common_test_fail "Case 3: phase 2's heading unexpectedly changed"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 4: an unresolvable task (absent from state.json) -> exit 1, nothing written.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 4: an unresolvable task exits 1 and writes nothing"
write_state <<'EOF'
{
  "active_projects": []
}
EOF

run_sut --task 9999 --session sess_case4

if [ "$LAST_EXIT" -eq 1 ]; then
  common_test_pass "Case 4: SUT exits 1 for an unresolvable task"
else
  common_test_fail "Case 4: expected exit 1, got $LAST_EXIT ($LAST_STDERR)"
fi
shopt -s nullglob
unresolved_dirs=("$WORKDIR"/specs/9999_*)
shopt -u nullglob
if [ "${#unresolved_dirs[@]}" -eq 0 ]; then
  common_test_pass "Case 4: no task directory was created for the unresolvable task"
else
  common_test_fail "Case 4: a task directory was unexpectedly created for the unresolvable task"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 5: --dry-run -> exit 0, file byte-identical, reports what WOULD be retracted.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Case 5: --dry-run reports without writing"
write_state <<'EOF'
{
  "active_projects": [
    {"project_number": 9005, "project_name": "c5_dry_run", "task_type": "general", "status": "blocked", "description": "dry-run case", "dependencies": [], "file_scope": []}
  ]
}
EOF
rm -rf "$WORKDIR/specs/9005_c5_dry_run"
mkdir -p "$WORKDIR/specs/9005_c5_dry_run/plans"
cat > "$WORKDIR/specs/9005_c5_dry_run/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: The blocked one [BLOCKED]
EOF
cp "$WORKDIR/specs/9005_c5_dry_run/plans/01_plan.md" "$WORKDIR/case5-before.md"

run_sut --task 9005 --session sess_case5 --dry-run

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "Case 5: SUT exits 0 under --dry-run"
else
  common_test_fail "Case 5: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDERR" | grep -q "DRY-RUN"; then
  common_test_pass "Case 5: --dry-run reports what it would retract"
else
  common_test_fail "Case 5: expected a DRY-RUN report on stderr, got: $LAST_STDERR"
fi
if diff "$WORKDIR/case5-before.md" "$WORKDIR/specs/9005_c5_dry_run/plans/01_plan.md" >/dev/null; then
  common_test_pass "Case 5: the plan file is byte-identical to before under --dry-run"
else
  common_test_fail "Case 5: the plan file unexpectedly changed under --dry-run"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Case 6: static wiring assertion over the real SKILL.md -- Move 4 must call
# orchestrate-retract-blocked-phase.sh AFTER orchestrate-record-decision.sh and BEFORE the
# pending_ask_user clear, and the retraction script must never be referenced inside
# orchestrate-record-decision.sh itself (that script's own single-responsibility contract --
# see D2 in the implementation plan this suite closes). Modeled on
# test-stall-reprompt-wiring.sh, which exists precisely for the "signal with no consumer" class
# this guards against -- a purely static, grep-based check over the real prose/shell files, never
# driving either script end-to-end (that is this suite's own Cases 1-5's job for the retraction
# script, and test-orchestrate-record-decision.sh's job for the decision writer).
#
# Overridable targets (for the negative-control verification this suite's own authoring
# required): set SKILL_MD_PATH / RECORD_DECISION_SCRIPT_PATH to point at a scratch copy instead
# of the real file. Defaults to the real source-store paths.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
SKILL_MD_PATH="${SKILL_MD_PATH:-$CORE_DIR/../skills/skill-orchestrate/SKILL.md}"
RECORD_DECISION_SCRIPT_PATH="${RECORD_DECISION_SCRIPT_PATH:-$CORE_DIR/orchestrate-record-decision.sh}"
require_file "$SKILL_MD_PATH"
require_file "$RECORD_DECISION_SCRIPT_PATH"

common_test_info "Case 6: static wiring assertion -- Move 4 retraction call site"

if grep -q "orchestrate-retract-blocked-phase.sh" "$SKILL_MD_PATH"; then
  common_test_pass "wiring: SKILL.md references orchestrate-retract-blocked-phase.sh (this is the assertion that was previously impossible to write, because it was previously false)"
else
  common_test_fail "wiring: SKILL.md does not reference orchestrate-retract-blocked-phase.sh -- the Move 4 retraction call is missing"
fi

record_decision_line=$(grep -n "orchestrate-record-decision.sh" "$SKILL_MD_PATH" | head -1 | cut -d: -f1)
retract_line=$(grep -n "orchestrate-retract-blocked-phase.sh" "$SKILL_MD_PATH" | head -1 | cut -d: -f1)
clear_line=$(grep -n '\bClear\b' "$SKILL_MD_PATH" | head -1 | cut -d: -f1)

if [ -n "$record_decision_line" ] && [ -n "$retract_line" ] && [ -n "$clear_line" ] && \
   [ "$record_decision_line" -lt "$retract_line" ] && [ "$retract_line" -lt "$clear_line" ]; then
  common_test_pass "wiring: the retraction call sits after orchestrate-record-decision.sh and before the pending_ask_user clear"
else
  common_test_fail "wiring: expected record_decision < retract < clear line ordering, got record_decision=$record_decision_line retract=$retract_line clear=$clear_line"
fi

if grep -q "orchestrate-retract-blocked-phase.sh" "$RECORD_DECISION_SCRIPT_PATH"; then
  common_test_fail "wiring: orchestrate-record-decision.sh unexpectedly references orchestrate-retract-blocked-phase.sh -- the retraction must stay out of the decision writer's single-responsibility scope"
else
  common_test_pass "wiring: orchestrate-retract-blocked-phase.sh is never referenced inside orchestrate-record-decision.sh"
fi

echo ""
echo "Results: $PASSED passed, $FAILED failed"
if [ "$FAILED" -eq 0 ]; then
  RESULT_EXIT=0
else
  RESULT_EXIT=1
fi

# task-ref-ok:end

exit "$RESULT_EXIT"

# =====================================================================
# Negative-control note (not automated every run, per test-stall-reprompt-wiring.sh's own
# precedent): verified at authoring time that Case 6's first assertion FAILS (exit 1) when
# pointed at a scratch copy of SKILL.md with every orchestrate-retract-blocked-phase.sh line
# removed:
#
#   cp "$CORE_DIR/skills/skill-orchestrate/SKILL.md" /tmp/SKILL-scratch.md
#   sed -i '/orchestrate-retract-blocked-phase.sh/d' /tmp/SKILL-scratch.md
#   SKILL_MD_PATH=/tmp/SKILL-scratch.md bash test-orchestrate-retract-blocked-phase.sh
#   # => Case 6's first assertion FAILs; exit 1. Confirms the assertion is live, not vacuously
#   # true. The real SKILL.md is never touched by this verification.
# =====================================================================

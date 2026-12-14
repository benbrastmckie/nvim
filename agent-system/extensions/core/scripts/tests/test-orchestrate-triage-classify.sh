#!/usr/bin/env bash
# test-orchestrate-triage-classify.sh - Fixture-driven regression suite for
# orchestrate-triage-classify.sh. ORIGINALLY scoped to only the `partial`-status
# continuation-pointer predicate (see "THE DEFECT UNDER TEST" below); EXTENDED (see
# "Full status-to-group coverage" further down) to be the full status-to-group regression suite
# for both engines, covering every row of the classifier's header table except
# `researching`/`planning` (those two rows' mutation-check fixtures belong to, and are written and
# run against the pre-fix classifier by, the change that adds them — see that change's own commit
# body for the required RED evidence), and FURTHER EXTENDED (see "Discriminated blocked sub-cases"
# further down) to cover the six discriminated `blocked`-row sub-cases (discharged / discharged
# with handoff blockers / dependency outstanding / dependency abandoned or expanded / empty
# dependencies[] / discharged but missing previous_status) in place of the single, no-longer-
# accurate `fixture_blocked` divergence pair this suite originally carried.
#
# THE DEFECT UNDER TEST (original scope): the sole active .orchestrator-handoff.json writer (H9
# hard-mode wrap-up) emits a FLAT top-level `continuation_path` string. Before the fix, the
# classifier's `continuation_ok` jq expression checks ONLY the NESTED
# `continuation_context.handoff_path` — a key the active writer never produces. A real, actionable
# continuation therefore classifies as handoff_state "empty" instead of "continuation", stranding
# the task. This suite locks in the fix: accept EITHER form, per
# context/standards/shell-script-testing.md's mutation-check discipline (a suite that passes
# unchanged pre- and post-fix proves nothing).
#
# Sandbox shape: the classifier sources deploy-root-guard.sh, which hard-requires the script's
# parent directory to match `*/.claude` or `*/.opencode` and derives
# PROJECT_ROOT="$SCRIPT_DIR/../..". This suite copies both scripts into a synthetic
# $WORKDIR/.claude/scripts/ so PROJECT_ROOT resolves to $WORKDIR, with a sibling $WORKDIR/specs/
# holding a synthetic state.json and per-fixture .orchestrator-handoff.json files — no STATE_FILE
# override is needed (empirically confirmed at implementation time).
#
# Follows the core shell-test convention in context/standards/shell-script-testing.md:
# pass()/fail()/info() helpers, PASSED/FAILED integer counters, mktemp -d workdir with a trap
# EXIT cleanup, inline heredoc fixtures (no committed fixture tree), exit 0 iff FAILED == 0.
#
# Exit codes: 0 -- all cases PASS; 1 (or the last failing `bash` invocation's non-zero status,
# treated as a fixture failure) -- at least one case FAILED.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
TOOL_SRC="$SCRIPT_DIR/../orchestrate-triage-classify.sh"
GUARD_SRC="$SCRIPT_DIR/../deploy-root-guard.sh"
COMMON_SRC="$SCRIPT_DIR/../lib/common.sh"
CONT_LIB_SRC="$SCRIPT_DIR/../lib/continuation-pointer-lib.sh"
TASK_LOOKUP_LIB_SRC="$SCRIPT_DIR/../lib/task-lookup-lib.sh"
TRANSIENT_LIB_SRC="$SCRIPT_DIR/../lib/transient-blocker-lib.sh"

PASSED=0
FAILED=0


if [ ! -f "$TOOL_SRC" ]; then
  echo "ERROR: expected orchestrate-triage-classify.sh at $TOOL_SRC" >&2
  exit 1
fi

if [ ! -f "$GUARD_SRC" ]; then
  echo "ERROR: expected deploy-root-guard.sh at $GUARD_SRC" >&2
  exit 1
fi

if [ ! -f "$COMMON_SRC" ]; then
  echo "ERROR: expected lib/common.sh at $COMMON_SRC" >&2
  exit 1
fi

if [ ! -f "$CONT_LIB_SRC" ]; then
  echo "ERROR: expected lib/continuation-pointer-lib.sh at $CONT_LIB_SRC" >&2
  exit 1
fi

if [ ! -f "$TASK_LOOKUP_LIB_SRC" ]; then
  echo "ERROR: expected lib/task-lookup-lib.sh at $TASK_LOOKUP_LIB_SRC" >&2
  exit 1
fi

if [ ! -f "$TRANSIENT_LIB_SRC" ]; then
  echo "ERROR: expected lib/transient-blocker-lib.sh at $TRANSIENT_LIB_SRC" >&2
  exit 1
fi

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required by orchestrate-triage-classify.sh and this suite, and is not on PATH" >&2
  exit 1
fi

common_test_workdir_init

mkdir -p "$WORKDIR/.claude/scripts/lib" "$WORKDIR/specs"
cp "$TOOL_SRC" "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"
cp "$GUARD_SRC" "$WORKDIR/.claude/scripts/deploy-root-guard.sh"
cp "$COMMON_SRC" "$WORKDIR/.claude/scripts/lib/common.sh"
cp "$CONT_LIB_SRC" "$WORKDIR/.claude/scripts/lib/continuation-pointer-lib.sh"
cp "$TASK_LOOKUP_LIB_SRC" "$WORKDIR/.claude/scripts/lib/task-lookup-lib.sh"
cp "$TRANSIENT_LIB_SRC" "$WORKDIR/.claude/scripts/lib/transient-blocker-lib.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"
TOOL="$WORKDIR/.claude/scripts/orchestrate-triage-classify.sh"

# =====================================================================
# Scope Hypothesis (a): confirm the sandbox shape satisfies deploy-root-guard.sh and yields
# PROJECT_ROOT == $WORKDIR with no source change to the tool, before any fixture is built on
# top of it.
# =====================================================================

cat > "$WORKDIR/specs/state.json" <<'EOF'
{"active_projects":[{"project_number":999,"project_name":"sandbox_probe","status":"not_started"}]}
EOF

probe_out="$(bash "$TOOL" single 999 2>&1)"
probe_exit=$?
probe_group="$(echo "$probe_out" | jq -r '.group' 2>/dev/null)"

if [ "$probe_exit" -eq 0 ] && [ "$probe_group" = "research" ]; then
  common_test_pass "sandbox shape: \$WORKDIR/.claude/scripts/ satisfies deploy-root-guard.sh, PROJECT_ROOT == \$WORKDIR (no STATE_FILE override needed)"
else
  common_test_fail "sandbox shape: expected exit 0 and group=research for the not_started probe task (research-first default, no --effort), got exit=$probe_exit output=$probe_out"
  echo ""
  echo "Results: ${PASSED} passed, ${FAILED} failed"
  echo "ERROR: sandbox probe failed; aborting before building fixtures (per Rollback/Contingency: escalate rather than route around the friction)." >&2
  exit 1
fi

# =====================================================================
# Fixtures A-D: all four live as sibling `partial`-status projects in one shared state.json, so
# a single classifier invocation per engine covers all four in one pass.
# =====================================================================

mkdir -p "$WORKDIR/specs/101_fixture_a" "$WORKDIR/specs/102_fixture_b" \
         "$WORKDIR/specs/103_fixture_c" "$WORKDIR/specs/104_fixture_d"

cat > "$WORKDIR/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 101, "project_name": "fixture_a", "status": "partial"},
    {"project_number": 102, "project_name": "fixture_b", "status": "partial"},
    {"project_number": 103, "project_name": "fixture_c", "status": "partial"},
    {"project_number": 104, "project_name": "fixture_d", "status": "partial"}
  ]
}
EOF

# Fixture A (the mutation-check fixture, load-bearing): flat top-level continuation_path only,
# continuation_context explicitly null -- the exact shape the sole active H9 writer emits.
cat > "$WORKDIR/specs/101_fixture_a/.orchestrator-handoff.json" <<'EOF'
{
  "continuation_context": null,
  "continuation_path": "specs/101_fixture_a/handoffs/phase-2-handoff-TS.md",
  "blockers": []
}
EOF

# Fixture B (no-regression on the nested form): nested continuation_context.handoff_path
# populated, no top-level continuation_path key at all.
cat > "$WORKDIR/specs/102_fixture_b/.orchestrator-handoff.json" <<'EOF'
{
  "continuation_context": {"handoff_path": "specs/102_fixture_b/handoffs/phase-1-handoff-TS.md", "orchestrator_mode": true},
  "blockers": []
}
EOF

# Fixture C (anti-over-relaxation guard): both forms null, no blockers -- must stay "empty".
cat > "$WORKDIR/specs/103_fixture_c/.orchestrator-handoff.json" <<'EOF'
{
  "continuation_context": null,
  "continuation_path": null,
  "blockers": []
}
EOF

# Fixture D (blockers precedence preserved): continuation_path populated AND blockers non-empty
# -- continuation must still outrank blockers.
cat > "$WORKDIR/specs/104_fixture_d/.orchestrator-handoff.json" <<'EOF'
{
  "continuation_context": null,
  "continuation_path": "specs/104_fixture_d/handoffs/phase-3-handoff-TS.md",
  "blockers": ["some unresolved blocker"]
}
EOF

check_fixture() {
  # check_fixture <engine> <task_number> <expected_handoff_state> <expected_group> <label>
  local engine="$1" task="$2" expected_state="$3" expected_group="$4" label="$5"
  local out
  out="$(bash "$TOOL" "$engine" "$task" 2>&1)"
  local got_state got_group
  got_state="$(echo "$out" | jq -r '.handoff_state' 2>/dev/null)"
  got_group="$(echo "$out" | jq -r '.group' 2>/dev/null)"
  if [ "$got_state" = "$expected_state" ] && [ "$got_group" = "$expected_group" ]; then
    common_test_pass "$label (engine=$engine): handoff_state=$got_state group=$got_group"
  else
    common_test_fail "$label (engine=$engine): expected handoff_state=$expected_state group=$expected_group, got handoff_state=$got_state group=$got_group (raw: $out)"
  fi
}

# check_fixture_effort <effort|""> <engine> <task_number> <expected_handoff_state> <expected_group> <label>
# Effort-aware sibling of check_fixture, added as a separate wrapper rather than widening
# check_fixture's own signature at its ~40 existing call sites. Empty effort omits --effort
# entirely, matching the classifier's own "no flag" convention.
check_fixture_effort() {
  local effort="$1" engine="$2" task="$3" expected_state="$4" expected_group="$5" label="$6"
  local out
  if [ -n "$effort" ]; then
    out="$(bash "$TOOL" --effort "$effort" "$engine" "$task" 2>&1)"
  else
    out="$(bash "$TOOL" "$engine" "$task" 2>&1)"
  fi
  local got_state got_group
  got_state="$(echo "$out" | jq -r '.handoff_state' 2>/dev/null)"
  got_group="$(echo "$out" | jq -r '.group' 2>/dev/null)"
  if [ "$got_state" = "$expected_state" ] && [ "$got_group" = "$expected_group" ]; then
    common_test_pass "$label (effort=${effort:-none}, engine=$engine): handoff_state=$got_state group=$got_group"
  else
    common_test_fail "$label (effort=${effort:-none}, engine=$engine): expected handoff_state=$expected_state group=$expected_group, got handoff_state=$got_state group=$got_group (raw: $out)"
  fi
}

# --- Fixture A: single engine (this is the mutation-check assertion) ---
check_fixture "single" 101 "continuation" "implement" \
  "Fixture A (flat continuation_path only, the H9 writer's real shape)"

# --- Fixture A: mt engine, to confirm both engines agree on the converged 'partial + continuation' row ---
check_fixture "mt" 101 "continuation" "implement" \
  "Fixture A (flat continuation_path only) cross-engine agreement"

# --- Fixture B: nested form, no regression ---
check_fixture "single" 102 "continuation" "implement" \
  "Fixture B (nested continuation_context.handoff_path, pre-existing behavior)"
check_fixture "mt" 102 "continuation" "implement" \
  "Fixture B (nested continuation_context.handoff_path) cross-engine agreement"

# --- Fixture C: both forms null, still empty ---
check_fixture "single" 103 "empty" "implement" \
  "Fixture C (both forms null, anti-over-relaxation guard)"
check_fixture "mt" 103 "empty" "implement" \
  "Fixture C (both forms null) cross-engine agreement"

# --- Fixture D: continuation outranks blockers ---
check_fixture "single" 104 "continuation" "implement" \
  "Fixture D (continuation_path populated AND blockers non-empty; continuation must outrank blockers)"
check_fixture "mt" 104 "continuation" "implement" \
  "Fixture D (continuation outranks blockers) cross-engine agreement"

# =====================================================================
# Full status-to-group coverage (EXTENSION to this suite's original `partial`-only scope): every
# status-to-group row for both engines EXCEPT `researching`/`planning` (those two rows' fixtures
# are added, and demonstrated RED against the pre-fix classifier, by the change that maps them —
# not here). This gives a green baseline that would catch collateral damage from that later
# change. None of these fixtures carry a status of `partial`, so none needs an
# .orchestrator-handoff.json file — the classifier only reads a handoff for `partial` candidates.
# =====================================================================

cat > "$WORKDIR/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 105, "project_name": "fixture_not_started", "status": "not_started"},
    {"project_number": 106, "project_name": "fixture_researched", "status": "researched"},
    {"project_number": 107, "project_name": "fixture_planned", "status": "planned"},
    {"project_number": 108, "project_name": "fixture_implementing", "status": "implementing"},
    {"project_number": 109, "project_name": "fixture_terminal", "status": "completed"},
    {"project_number": 110, "project_name": "fixture_garbage_status", "status": "not_a_real_status"},
    {"project_number": 111, "project_name": "fixture_hold", "status": "hold", "hold_reason": "Awaiting upstream API decision", "held_at": "2026-01-01", "prior_status": "planned"}
  ]
}
EOF

# --- not_started: mt engine (pairs with the single-engine sandbox probe above) ---
# Research-first default (no --effort or --effort hard): not_started routes to research. Passing
# --effort fast preserves the prior plan-first behavior as an escape hatch -- the planner can
# still request research via needs_research if the description does not suffice. See the
# researching -> research mutation-check fixture (project 112) below for the always-research row.
check_fixture "mt" 105 "not_applicable" "research" \
  "not_started (mt engine, pairs with the single-engine sandbox probe) -- research-first default, no --effort"
check_fixture_effort "" "single" 105 "not_applicable" "research" \
  "not_started (single engine) -- research-first default, no --effort"
check_fixture_effort "fast" "single" 105 "not_applicable" "plan" \
  "not_started (single engine) -- --effort fast preserves plan-first"
check_fixture_effort "fast" "mt" 105 "not_applicable" "plan" \
  "not_started (mt engine) -- --effort fast preserves plan-first"
check_fixture_effort "hard" "single" 105 "not_applicable" "research" \
  "not_started (single engine) -- --effort hard is NOT --fast, stays research-first"

# --- researched -> plan, both engines (unaffected by --effort; a report already exists) ---
check_fixture "single" 106 "not_applicable" "plan" \
  "researched -> plan"
check_fixture "mt" 106 "not_applicable" "plan" \
  "researched -> plan cross-engine agreement"
check_fixture_effort "fast" "single" 106 "not_applicable" "plan" \
  "researched -> plan even under --effort fast (never re-researches)"

# --- planned -> implement, both engines ---
check_fixture "single" 107 "not_applicable" "implement" \
  "planned -> implement"
check_fixture "mt" 107 "not_applicable" "implement" \
  "planned -> implement cross-engine agreement"

# --- implementing -> implement, both engines ---
check_fixture "single" 108 "not_applicable" "implement" \
  "implementing -> implement"
check_fixture "mt" 108 "not_applicable" "implement" \
  "implementing -> implement cross-engine agreement"

# --- terminal status -> terminal, both engines ---
check_fixture "single" 109 "not_applicable" "terminal" \
  "terminal status (completed) -> terminal"
check_fixture "mt" 109 "not_applicable" "terminal" \
  "terminal status (completed) -> terminal cross-engine agreement"

# --- unrecognized/garbage status -> skip, both engines ---
check_fixture "single" 110 "not_applicable" "skip" \
  "unrecognized status string -> skip"
check_fixture "mt" 110 "not_applicable" "skip" \
  "unrecognized status string -> skip cross-engine agreement"

# --- hold -> dedicated 'hold' group (NOT skip, NOT needs_human), both engines ---
check_fixture "single" 111 "not_applicable" "hold" \
  "hold status -> dedicated hold group"
check_fixture "mt" 111 "not_applicable" "hold" \
  "hold status -> dedicated hold group cross-engine agreement"

hold_out="$(bash "$TOOL" single 111 2>&1)"
hold_reason_text="$(echo "$hold_out" | jq -r '.reason' 2>/dev/null)"
if echo "$hold_reason_text" | grep -q "Awaiting upstream API decision"; then
  common_test_pass "hold status reason contains the task's own hold_reason text"
else
  common_test_fail "hold status reason does not contain hold_reason text (got: $hold_reason_text)"
fi

# =====================================================================
# Discriminated blocked sub-cases (REPLACES the old single fixture_blocked divergence pair --
# `blocked` is no longer unconditional; see orchestrate-triage-classify.sh's own header table and
# justification paragraph for the full discriminator). All six sub-cases below share one
# state.json so cross-referenced dependency lookups resolve within a single classifier
# invocation. Per-candidate check_fixture calls below pass exactly ONE task number each -- the
# discharged fixture (120)'s dependency (121) is present in state.json but is NEVER itself passed
# as a classifier argument, which is exactly what distinguishes the correct state.json-lookup
# mechanism from an incorrect candidate-list-membership mechanism (a membership-based
# implementation would read dependency 121 as absent from the argument list and fail this case).
# =====================================================================

mkdir -p "$WORKDIR/specs/122_fixture_discharged_blockers"

cat > "$WORKDIR/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 120, "project_name": "fixture_discharged", "status": "blocked", "previous_status": "planned", "dependencies": [121]},
    {"project_number": 121, "project_name": "fixture_dep_completed", "status": "completed"},
    {"project_number": 122, "project_name": "fixture_discharged_blockers", "status": "blocked", "previous_status": "planned", "dependencies": [121]},
    {"project_number": 123, "project_name": "fixture_dep_outstanding", "status": "blocked", "previous_status": "planned", "dependencies": [124]},
    {"project_number": 124, "project_name": "fixture_dep_researching", "status": "researching"},
    {"project_number": 125, "project_name": "fixture_dep_abandoned", "status": "blocked", "previous_status": "planned", "dependencies": [126]},
    {"project_number": 126, "project_name": "fixture_dep_abandoned_target", "status": "abandoned"},
    {"project_number": 127, "project_name": "fixture_empty_deps", "status": "blocked", "previous_status": "planned", "dependencies": []},
    {"project_number": 128, "project_name": "fixture_missing_prev_status", "status": "blocked", "dependencies": [121]},
    {"project_number": 129, "project_name": "fixture_discharged_not_started", "status": "blocked", "previous_status": "not_started", "dependencies": [121]}
  ]
}
EOF

# Sub-case (b) needs a handoff carrying non-empty blockers -- directory name must match this
# candidate's OWN project_name (122_fixture_discharged_blockers), not its dependency's.
cat > "$WORKDIR/specs/122_fixture_discharged_blockers/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null, "blockers": ["some unresolved blocker"]}
EOF

# --- (a) discharged: sole dependency completed, previous_status set, no handoff -- routes via
# previous_status to the group it names, for BOTH engines. Dependency 121 is NOT passed as a
# classifier argument below -- see this block's header comment. ---
check_fixture "single" 120 "absent" "implement" \
  "blocked, discharged (dependency completed, previous_status=planned) -> implement"
check_fixture "mt" 120 "absent" "implement" \
  "blocked, discharged (dependency completed, previous_status=planned) -> implement cross-engine agreement"

# --- (a2) discharged, previous_status=not_started -- research-first default: routes to research,
# mirroring the live not_started row's own flip. --effort fast preserves plan-first here too.
# Dependency 121 is NOT passed as a classifier argument below, same mechanism-discrimination
# shape as (a) above. ---
check_fixture "single" 129 "absent" "research" \
  "blocked, discharged (dependency completed, previous_status=not_started) -> research (research-first default)"
check_fixture "mt" 129 "absent" "research" \
  "blocked, discharged (dependency completed, previous_status=not_started) -> research cross-engine agreement"
check_fixture_effort "fast" "single" 129 "absent" "plan" \
  "blocked, discharged (previous_status=not_started) -> plan under --effort fast, mirrors the live row"
check_fixture_effort "fast" "mt" 129 "absent" "plan" \
  "blocked, discharged (previous_status=not_started) -> plan under --effort fast cross-engine agreement"

# --- (b) discharged but handoff blockers present -- needs_human overrides discharge, BOTH engines ---
check_fixture "single" 122 "blockers" "needs_human" \
  "blocked, discharged but handoff blockers present -> needs_human"
check_fixture "mt" 122 "blockers" "needs_human" \
  "blocked, discharged but handoff blockers present -> needs_human cross-engine agreement"

# --- (c) dependency still outstanding (researching, not completed) -- unchanged divergent shape:
# skip (mt) / needs_human (single) ---
check_fixture "single" 123 "absent" "needs_human" \
  "blocked, dependency outstanding (researching) -> needs_human (single)"
check_fixture "mt" 123 "absent" "skip" \
  "blocked, dependency outstanding (researching) -> skip (mt)"

# --- (d) dependency reached a non-completed terminal status (abandoned) -- needs_human, BOTH
# engines, since this precondition can never be met (never the broader is_terminal discharge) ---
check_fixture "single" 125 "absent" "needs_human" \
  "blocked, dependency abandoned -> needs_human"
check_fixture "mt" 125 "absent" "needs_human" \
  "blocked, dependency abandoned -> needs_human cross-engine agreement"

# --- (e) empty dependencies[] -- must never vacuously discharge; converged, BOTH engines:
# needs_human (mt) / needs_human (single) ---
check_fixture "single" 127 "absent" "needs_human" \
  "blocked, empty dependencies[] -> needs_human (single, never vacuous discharge)"
check_fixture "mt" 127 "absent" "needs_human" \
  "blocked, empty dependencies[] -> needs_human (mt, converged, never vacuous discharge)"

# --- (f) discharged (dependency completed) but previous_status missing -- needs_human, BOTH
# engines, never guesses the discharge target phase ---
check_fixture "single" 128 "absent" "needs_human" \
  "blocked, discharged but previous_status missing -> needs_human (never guesses)"
check_fixture "mt" 128 "absent" "needs_human" \
  "blocked, discharged but previous_status missing -> needs_human cross-engine agreement"

# =====================================================================
# Mutation-check fixtures (per context/standards/shell-script-testing.md): researching -> research
# and planning -> plan, both engines. These are RUN AND CONFIRMED RED against the pre-fix
# classifier (`git show HEAD:` copy) BEFORE the jq arms are added -- see the phase's commit body
# for the captured RED output. Pre-fix, both statuses fall through to the classifier's final
# `else` arm and are emitted as group "skip" (reason: "transitional/unknown"), matching the
# now-removed header table row `| researching, planning, unknown | skip | skip |`.
# =====================================================================

cat > "$WORKDIR/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 112, "project_name": "fixture_researching", "status": "researching"},
    {"project_number": 113, "project_name": "fixture_planning", "status": "planning"}
  ]
}
EOF

check_fixture "single" 112 "not_applicable" "research" \
  "researching -> research (mutation-check fixture)"
check_fixture "mt" 112 "not_applicable" "research" \
  "researching -> research cross-engine agreement (mutation-check fixture)"
check_fixture "single" 113 "not_applicable" "plan" \
  "planning -> plan (mutation-check fixture)"
check_fixture "mt" 113 "not_applicable" "plan" \
  "planning -> plan cross-engine agreement (mutation-check fixture)"

# --effort fast must NOT skip a research phase the planner explicitly requested by returning
# needs_research (status researching): only the not_started rows read effort.
check_fixture_effort "fast" "single" 112 "not_applicable" "research" \
  "researching -> research even under --effort fast (planner-requested research never skipped)"
check_fixture_effort "fast" "mt" 112 "not_applicable" "research" \
  "researching -> research even under --effort fast cross-engine agreement"

# =====================================================================
# Invalid --effort value: exits 2 with a loud stderr line, matching the unknown-engine precedent.
# =====================================================================

invalid_out="$(bash "$TOOL" --effort bogus single 112 2>&1)"
invalid_exit=$?
if [ "$invalid_exit" -eq 2 ] && echo "$invalid_out" | grep -qF -- "--effort must be 'fast' or 'hard'"; then
  common_test_pass "--effort bogus -> exit 2 with loud stderr line"
else
  common_test_fail "--effort bogus -> expected exit 2 with '--effort must be fast or hard' message, got exit=$invalid_exit output=$invalid_out"
fi

# =====================================================================
# Archive fixture coverage (Phase 7): the classifier reads its sibling specs/archive/state.json
# (task-lookup-lib.sh, Phase 5), agreeing with orchestrate-cycle-plan.sh's own lookup_project
# rather than calling an archived task nonexistent. This suite had no archive surface at all
# before this section -- $WORKDIR/specs/archive/state.json alongside $WORKDIR/specs/state.json.
# =====================================================================

check_status_group() {
  # check_status_group <engine> <task_number> <expected_status> <expected_group> <label>
  local engine="$1" task="$2" expected_status="$3" expected_group="$4" label="$5"
  local out got_status got_group
  out="$(bash "$TOOL" "$engine" "$task" 2>&1)"
  got_status="$(echo "$out" | jq -r '.status' 2>/dev/null)"
  got_group="$(echo "$out" | jq -r '.group' 2>/dev/null)"
  if [ "$got_status" = "$expected_status" ] && [ "$got_group" = "$expected_group" ]; then
    common_test_pass "$label (engine=$engine): status=$got_status group=$got_group"
  else
    common_test_fail "$label (engine=$engine): expected status=$expected_status group=$expected_group, got status=$got_status group=$got_group (raw: $out)"
  fi
}

mkdir -p "$WORKDIR/specs/archive"

# Case 1: candidate present ONLY in archive/state.json's completed_projects -- must classify as
# terminal/completed, NOT the null-entry group:"skip" / "not found in state.json" branch.
cat > "$WORKDIR/specs/archive/state.json" <<'EOF'
{
  "completed_projects": [
    {"project_number": 901, "project_name": "archive_case1_completed", "status": "completed"}
  ],
  "archived_projects": [
    {"project_number": 902, "project_name": "archive_case2_orphan", "status": "orphan_archived"}
  ]
}
EOF
cat > "$WORKDIR/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 904, "project_name": "archive_case4_active_wins", "status": "researching", "dependencies": []}
  ]
}
EOF

check_status_group "single" 901 "completed" "terminal" \
  "archive-only candidate (completed_projects) classifies as terminal/completed, not skip"
check_status_group "mt" 901 "completed" "terminal" \
  "archive-only candidate (completed_projects) cross-engine agreement"

# Case 2: candidate present in archived_projects with an archive-only status (orphan_archived) --
# normalizes to completed (task-lookup-lib.sh's own normalization rule) and classifies terminal.
check_status_group "single" 902 "completed" "terminal" \
  "archived_projects candidate with orphan_archived status normalizes to completed, classifies terminal"
check_status_group "mt" 902 "completed" "terminal" \
  "archived_projects candidate with orphan_archived status cross-engine agreement"

# Case 3: candidate present in NEITHER store -- the null-entry skip branch is preserved verbatim
# (this is a regression guard, not new behavior).
case3_single="$(bash "$TOOL" single 903 2>&1)"
case3_group="$(echo "$case3_single" | jq -r '.group' 2>/dev/null)"
case3_reason="$(echo "$case3_single" | jq -r '.reason' 2>/dev/null)"
if [ "$case3_group" = "skip" ] && [[ "$case3_reason" == *"not found in state.json"* ]]; then
  common_test_pass "candidate in neither active_projects nor the archive still classifies as skip, not found in state.json (null-entry branch preserved)"
else
  common_test_fail "expected group=skip with a 'not found in state.json' reason for a candidate in neither store, got group=$case3_group reason='$case3_reason' (raw: $case3_single)"
fi

# Case 4: candidate present in BOTH stores -- governed by its ACTIVE entry (active wins). The
# archive also carries project_number 904 as completed; the live active_projects entry (status
# researching) must win.
cat > "$WORKDIR/specs/archive/state.json" <<'EOF'
{
  "completed_projects": [
    {"project_number": 901, "project_name": "archive_case1_completed", "status": "completed"},
    {"project_number": 904, "project_name": "archive_case4_active_wins", "status": "completed"}
  ],
  "archived_projects": [
    {"project_number": 902, "project_name": "archive_case2_orphan", "status": "orphan_archived"}
  ]
}
EOF
check_status_group "single" 904 "researching" "research" \
  "candidate present in both stores is governed by its active entry (active wins), not the archive"
check_status_group "mt" 904 "researching" "research" \
  "candidate present in both stores cross-engine agreement (active wins)"

# =====================================================================
# Case 5 (Phase 9 hardening): a real, long-lived repo's archive/state.json flattens to a JSON
# payload well past Linux's per-argument MAX_ARG_STRLEN (128 KiB) -- observed live against this
# repo's own ~1 MB specs/archive/state.json, which made BOTH jq calls that embedded the flattened
# archive via `--argjson archived "$archived_projects_json"` fail with "Argument list too long"
# (exit 126), silently degrading every /orchestrate cycle to the non-archive-aware inline
# fallback. Fixed by writing the flattened archive to a temp file and reading it back via
# `--slurpfile` (no argv-size ceiling) instead of embedding it inline. This fixture reproduces
# that scale: 2000 synthetic completed_projects entries, each carrying a realistic-length
# description field, comfortably exceeding 128 KiB once flattened. Regression guard: run this
# BEFORE the fix (`git stash` the orchestrate-triage-classify.sh change) and the case FAILS with
# "Argument list too long" on stderr; run it AFTER and it PASSES with a clean status/group.
# =====================================================================

filler="$(head -c 200 /dev/zero | tr '\0' 'x')"
jq -n -c --arg filler "$filler" \
  '{completed_projects: [range(0; 2000) | {project_number: (9000 + .), project_name: ("archive_case5_bulk_" + (. | tostring)), status: "completed", description: $filler}], archived_projects: []}' \
  > "$WORKDIR/specs/archive/state.json"
archive_bytes="$(wc -c < "$WORKDIR/specs/archive/state.json")"

cat > "$WORKDIR/specs/state.json" <<'EOF'
{
  "active_projects": []
}
EOF

case5_out="$(bash "$TOOL" single 9500 2>&1)"
case5_exit=$?
case5_status="$(echo "$case5_out" | jq -r '.status' 2>/dev/null)"
case5_group="$(echo "$case5_out" | jq -r '.group' 2>/dev/null)"
if [ "$case5_exit" -eq 0 ] && [ "$case5_status" = "completed" ] && [ "$case5_group" = "terminal" ]; then
  common_test_pass "Case 5: an archive well past MAX_ARG_STRLEN (${archive_bytes} bytes flattened) still classifies terminal/completed, not an 'Argument list too long' failure"
else
  common_test_fail "Case 5: expected exit=0 status=completed group=terminal against a ${archive_bytes}-byte archive, got exit=$case5_exit status=$case5_status group=$case5_group (raw: $case5_out)"
fi

case5_mt_out="$(bash "$TOOL" mt 9500 2>&1)"
case5_mt_exit=$?
case5_mt_status="$(echo "$case5_mt_out" | jq -r '.status' 2>/dev/null)"
case5_mt_group="$(echo "$case5_mt_out" | jq -r '.group' 2>/dev/null)"
if [ "$case5_mt_exit" -eq 0 ] && [ "$case5_mt_status" = "completed" ] && [ "$case5_mt_group" = "terminal" ]; then
  common_test_pass "Case 5: cross-engine agreement (mt) against the same oversized archive"
else
  common_test_fail "Case 5 (mt): expected exit=0 status=completed group=terminal, got exit=$case5_mt_exit status=$case5_mt_status group=$case5_mt_group (raw: $case5_mt_out)"
fi

# =====================================================================
# Plan-revision sentinel supersession: a fresh reason:"blocker" .plan-revised.json withdraws
# exactly the one blocker a partial-status handoff's blockers[] array still names, for
# triage-classification purposes only -- the handoff file itself is never rewritten by the aux
# revision path. See context/patterns/plan-revision-notification.md for the sentinel's field
# list. Fixture 1 below is the RED mutation-check case: demonstrated FAILING against the
# pre-fix classifier (recorded in that change's own commit body, not re-asserted here). Mtimes
# are controlled entirely via `touch -d @<epoch>` against literal epoch constants below -- never
# a `sleep` or a wall-clock read -- and `revised_at` is set literally in each fixture's JSON.
# =====================================================================

mkdir -p "$WORKDIR/specs/150_fixture_sentinel_red" "$WORKDIR/specs/151_fixture_sentinel_drift" \
         "$WORKDIR/specs/152_fixture_sentinel_stale" "$WORKDIR/specs/153_fixture_sentinel_absent" \
         "$WORKDIR/specs/154_fixture_sentinel_continuation" "$WORKDIR/specs/155_fixture_sentinel_two_blockers"

cat > "$WORKDIR/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 150, "project_name": "fixture_sentinel_red", "status": "partial"},
    {"project_number": 151, "project_name": "fixture_sentinel_drift", "status": "partial"},
    {"project_number": 152, "project_name": "fixture_sentinel_stale", "status": "partial"},
    {"project_number": 153, "project_name": "fixture_sentinel_absent", "status": "partial"},
    {"project_number": 154, "project_name": "fixture_sentinel_continuation", "status": "partial"},
    {"project_number": 155, "project_name": "fixture_sentinel_two_blockers", "status": "partial"}
  ]
}
EOF

HANDOFF_EPOCH=1700000000
SENTINEL_NEWER=1700000100
SENTINEL_OLDER=1699999900

# Fixture 1 (RED mutation-check, load-bearing): one handoff blocker, no continuation, a fresh
# reason:"blocker" sentinel newer than the handoff -> implement, handoff_state=superseded,
# blocker_count=1 (raw, unchanged), blocker_supersession=true.
cat > "$WORKDIR/specs/150_fixture_sentinel_red/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null, "blockers": ["stale blocker"]}
EOF
touch -d "@${HANDOFF_EPOCH}" "$WORKDIR/specs/150_fixture_sentinel_red/.orchestrator-handoff.json"
cat > "$WORKDIR/specs/150_fixture_sentinel_red/.plan-revised.json" <<EOF
{"revised_at": ${SENTINEL_NEWER}, "dispatch_seq": 1, "reason": "blocker", "plan_path": "specs/150_fixture_sentinel_red/plans/01_x.md", "summary": "withdrew the blocker"}
EOF

# Fixture 2 (negative: reason=drift): same freshness relationship, wrong reason -> needs_human.
cat > "$WORKDIR/specs/151_fixture_sentinel_drift/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null, "blockers": ["stale blocker"]}
EOF
touch -d "@${HANDOFF_EPOCH}" "$WORKDIR/specs/151_fixture_sentinel_drift/.orchestrator-handoff.json"
cat > "$WORKDIR/specs/151_fixture_sentinel_drift/.plan-revised.json" <<EOF
{"revised_at": ${SENTINEL_NEWER}, "dispatch_seq": 1, "reason": "drift", "plan_path": "specs/151_fixture_sentinel_drift/plans/01_x.md", "summary": "drift-only touch-up"}
EOF

# Fixture 3 (negative: stale sentinel): reason=blocker but revised_at OLDER than the handoff ->
# needs_human.
cat > "$WORKDIR/specs/152_fixture_sentinel_stale/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null, "blockers": ["stale blocker"]}
EOF
touch -d "@${HANDOFF_EPOCH}" "$WORKDIR/specs/152_fixture_sentinel_stale/.orchestrator-handoff.json"
cat > "$WORKDIR/specs/152_fixture_sentinel_stale/.plan-revised.json" <<EOF
{"revised_at": ${SENTINEL_OLDER}, "dispatch_seq": 1, "reason": "blocker", "plan_path": "specs/152_fixture_sentinel_stale/plans/01_x.md", "summary": "an older revision predating the current handoff"}
EOF

# Fixture 4 (negative: no sentinel file at all) -> needs_human.
cat > "$WORKDIR/specs/153_fixture_sentinel_absent/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null, "blockers": ["stale blocker"]}
EOF
touch -d "@${HANDOFF_EPOCH}" "$WORKDIR/specs/153_fixture_sentinel_absent/.orchestrator-handoff.json"

# Fixture 5 (precedence): a continuation pointer present AND a fresh blocker sentinel ->
# continuation still outranks everything, exactly as Fixture D above.
cat > "$WORKDIR/specs/154_fixture_sentinel_continuation/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": "specs/154_fixture_sentinel_continuation/handoffs/phase-1-handoff-TS.md", "blockers": ["stale blocker"]}
EOF
touch -d "@${HANDOFF_EPOCH}" "$WORKDIR/specs/154_fixture_sentinel_continuation/.orchestrator-handoff.json"
cat > "$WORKDIR/specs/154_fixture_sentinel_continuation/.plan-revised.json" <<EOF
{"revised_at": ${SENTINEL_NEWER}, "dispatch_seq": 1, "reason": "blocker", "plan_path": "specs/154_fixture_sentinel_continuation/plans/01_x.md", "summary": "withdrew the blocker"}
EOF

# Fixture 6 (documented multi-blocker non-goal): two blockers[] entries, one fresh blocker
# sentinel -> still needs_human (effective count = max(2-1,0) = 1 > 0).
cat > "$WORKDIR/specs/155_fixture_sentinel_two_blockers/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null, "blockers": ["blocker one", "blocker two"]}
EOF
touch -d "@${HANDOFF_EPOCH}" "$WORKDIR/specs/155_fixture_sentinel_two_blockers/.orchestrator-handoff.json"
cat > "$WORKDIR/specs/155_fixture_sentinel_two_blockers/.plan-revised.json" <<EOF
{"revised_at": ${SENTINEL_NEWER}, "dispatch_seq": 1, "reason": "blocker", "plan_path": "specs/155_fixture_sentinel_two_blockers/plans/01_x.md", "summary": "withdrew one of two blockers"}
EOF

check_fixture_full() {
  # check_fixture_full <engine> <task> <expected_handoff_state> <expected_group> <expected_bc> <expected_sup> <label>
  local engine="$1" task="$2" expected_state="$3" expected_group="$4" expected_bc="$5" expected_sup="$6" label="$7"
  local out
  out="$(bash "$TOOL" "$engine" "$task" 2>&1)"
  local got_state got_group got_bc got_sup
  got_state="$(echo "$out" | jq -r '.handoff_state' 2>/dev/null)"
  got_group="$(echo "$out" | jq -r '.group' 2>/dev/null)"
  got_bc="$(echo "$out" | jq -r '.blocker_count' 2>/dev/null)"
  got_sup="$(echo "$out" | jq -r '.blocker_supersession' 2>/dev/null)"
  if [ "$got_state" = "$expected_state" ] && [ "$got_group" = "$expected_group" ] && \
     [ "$got_bc" = "$expected_bc" ] && [ "$got_sup" = "$expected_sup" ]; then
    common_test_pass "$label (engine=$engine): handoff_state=$got_state group=$got_group blocker_count=$got_bc blocker_supersession=$got_sup"
  else
    common_test_fail "$label (engine=$engine): expected handoff_state=$expected_state group=$expected_group blocker_count=$expected_bc blocker_supersession=$expected_sup, got handoff_state=$got_state group=$got_group blocker_count=$got_bc blocker_supersession=$got_sup (raw: $out)"
  fi
}

check_fixture_full "single" 150 "superseded" "implement" "1" "true" \
  "Fixture 1 (RED mutation-check: fresh reason=blocker sentinel withdraws the one handoff blocker)"
check_fixture_full "mt" 150 "superseded" "implement" "1" "true" \
  "Fixture 1 (RED mutation-check) cross-engine agreement"

check_fixture_full "single" 151 "blockers" "needs_human" "1" "false" \
  "Fixture 2 (negative: reason=drift never supersedes)"
check_fixture_full "mt" 151 "blockers" "needs_human" "1" "false" \
  "Fixture 2 (negative: reason=drift) cross-engine agreement"

check_fixture_full "single" 152 "blockers" "needs_human" "1" "false" \
  "Fixture 3 (negative: a reason=blocker sentinel OLDER than the handoff never supersedes)"
check_fixture_full "mt" 152 "blockers" "needs_human" "1" "false" \
  "Fixture 3 (negative: stale sentinel) cross-engine agreement"

check_fixture_full "single" 153 "blockers" "needs_human" "1" "false" \
  "Fixture 4 (negative: no .plan-revised.json at all)"
check_fixture_full "mt" 153 "blockers" "needs_human" "1" "false" \
  "Fixture 4 (negative: no sentinel) cross-engine agreement"

check_fixture_full "single" 154 "continuation" "implement" "1" "true" \
  "Fixture 5 (precedence: a continuation pointer outranks a fresh blocker sentinel too)"
check_fixture_full "mt" 154 "continuation" "implement" "1" "true" \
  "Fixture 5 (precedence) cross-engine agreement"

check_fixture_full "single" 155 "blockers" "needs_human" "2" "true" \
  "Fixture 6 (documented multi-blocker non-goal: one fresh sentinel does not clear a two-blocker handoff)"
check_fixture_full "mt" 155 "blockers" "needs_human" "2" "true" \
  "Fixture 6 (multi-blocker non-goal) cross-engine agreement"

# =====================================================================
# clears_when discharge: a blockers[] entry may carry a bounded, enumerated, read-only predicate
# set (scripts/lib/transient-blocker-lib.sh) stating the condition whose satisfaction means that
# entry no longer holds. This block is the dispatch's own "VERIFY BY" demonstration: a
# discharged, an unlabelled, and a still-blocking case are all exercised in this SAME run (see
# fixtures (a)/(c)/(d) below). Helper projects 190 (completed) and 191 (implementing) exist
# purely so a task_status_is predicate has something real to read via task_lookup_entry --
# neither is itself a triage candidate in this block. LOAD-BEARING MUTATION CHECK, measured
# against the pre-change classifier (git show 0a1e70123:.../orchestrate-triage-classify.sh; full
# breakdown recorded in this phase's own commit body, never re-asserted here): fixtures (a), (b),
# and (g) fail on ROUTING (handoff_state/group) -- the pre-change classifier has no
# transient_cleared branch at all, so it reports blockers/needs_human where the fixed classifier
# reports transient_cleared/implement. Fixtures (i) and (j) pass on routing (continuation and
# supersession precedence are pre-existing, unchanged behavior) but fail on
# transient_discharged_count alone, which the pre-change classifier never emits (reads as the
# jq string "null", never "1"). Fixtures (c), (d), (e), (f), and (h) are the regression
# controls: routing is identical before and after (needs_human/blockers in every case), so they
# exercise the fail-closed/one-directional paths without depending on any new behavior.
# =====================================================================

mkdir -p "$WORKDIR/specs/160_fixture_transient_task_status_sat" \
         "$WORKDIR/specs/161_fixture_transient_path_absent_sat" \
         "$WORKDIR/specs/162_fixture_transient_no_clears_when" \
         "$WORKDIR/specs/163_fixture_transient_unsatisfied_task_status" \
         "$WORKDIR/specs/164_fixture_transient_unrecognized_kind" \
         "$WORKDIR/specs/165_fixture_transient_path_guard" \
         "$WORKDIR/specs/166_fixture_transient_two_discharged" \
         "$WORKDIR/specs/167_fixture_transient_partial_discharge" \
         "$WORKDIR/specs/168_fixture_transient_continuation" \
         "$WORKDIR/specs/169_fixture_transient_superseded"

cat > "$WORKDIR/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 190, "project_name": "fixture_transient_helper_completed", "status": "completed"},
    {"project_number": 191, "project_name": "fixture_transient_helper_implementing", "status": "implementing"},
    {"project_number": 160, "project_name": "fixture_transient_task_status_sat", "status": "partial"},
    {"project_number": 161, "project_name": "fixture_transient_path_absent_sat", "status": "partial"},
    {"project_number": 162, "project_name": "fixture_transient_no_clears_when", "status": "partial"},
    {"project_number": 163, "project_name": "fixture_transient_unsatisfied_task_status", "status": "partial"},
    {"project_number": 164, "project_name": "fixture_transient_unrecognized_kind", "status": "partial"},
    {"project_number": 165, "project_name": "fixture_transient_path_guard", "status": "partial"},
    {"project_number": 166, "project_name": "fixture_transient_two_discharged", "status": "partial"},
    {"project_number": 167, "project_name": "fixture_transient_partial_discharge", "status": "partial"},
    {"project_number": 168, "project_name": "fixture_transient_continuation", "status": "partial"},
    {"project_number": 169, "project_name": "fixture_transient_superseded", "status": "partial"}
  ]
}
EOF

# Fixture (a) (LOAD-BEARING): one blocker, a satisfied task_status_is predicate (helper project
# 190 really is "completed") -> implement, handoff_state=transient_cleared, blocker_count=1,
# transient_discharged_count=1.
cat > "$WORKDIR/specs/160_fixture_transient_task_status_sat/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null,
 "blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "task_status_is", "task": 190, "status": "completed"}]}]}
EOF

# Fixture (b) (LOAD-BEARING): one blocker, a satisfied path_absent predicate -> implement,
# transient_cleared, blocker_count=1, transient_discharged_count=1.
cat > "$WORKDIR/specs/161_fixture_transient_path_absent_sat/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null,
 "blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "path_absent", "path": "does/not/exist/anywhere"}]}]}
EOF

# Fixture (c) (the unlabelled / permanent case, and simultaneously the pre-change-handoff case):
# one blocker, no clears_when at all -> needs_human, blockers, blocker_count=1,
# transient_discharged_count=0.
cat > "$WORKDIR/specs/162_fixture_transient_no_clears_when/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null,
 "blockers": [{"phase": 1, "target": "x"}]}
EOF

# Fixture (d) (the still-blocking case): one blocker, an UNSATISFIED task_status_is predicate
# (helper project 191 is "implementing", not "completed") -> needs_human, blockers,
# blocker_count=1, transient_discharged_count=0.
cat > "$WORKDIR/specs/163_fixture_transient_unsatisfied_task_status/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null,
 "blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "task_status_is", "task": 191, "status": "completed"}]}]}
EOF

# Fixture (e) (fail-closed: unrecognized kind): -> needs_human, blockers, blocker_count=1,
# transient_discharged_count=0.
cat > "$WORKDIR/specs/164_fixture_transient_unrecognized_kind/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null,
 "blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "git_worktree_clean_at_path", "path": "x"}]}]}
EOF

# Fixture (f) (containment guard: an absolute path_absent path) -> needs_human, blockers,
# blocker_count=1, transient_discharged_count=0.
cat > "$WORKDIR/specs/165_fixture_transient_path_guard/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null,
 "blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "path_absent", "path": "/etc/definitely-not-a-real-path-xyz-735"}]}]}
EOF

# Fixture (g) (LOAD-BEARING: reach beyond supersession's one-at-a-time limit): two blockers, BOTH
# discharged (one via task_status_is, one via path_absent) -> implement, transient_cleared,
# blocker_count=2, transient_discharged_count=2.
cat > "$WORKDIR/specs/166_fixture_transient_two_discharged/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null,
 "blockers": [
   {"phase": 1, "target": "x", "clears_when": [{"kind": "task_status_is", "task": 190, "status": "completed"}]},
   {"phase": 2, "target": "y", "clears_when": [{"kind": "path_absent", "path": "does/not/exist/anywhere"}]}
 ]}
EOF

# Fixture (h) (the one-directional invariant: a partial discharge never over-clears): two
# blockers, one discharged and one NOT -> needs_human, blockers, blocker_count=2,
# transient_discharged_count=1.
cat > "$WORKDIR/specs/167_fixture_transient_partial_discharge/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null,
 "blockers": [
   {"phase": 1, "target": "x", "clears_when": [{"kind": "task_status_is", "task": 190, "status": "completed"}]},
   {"phase": 2, "target": "y", "clears_when": [{"kind": "task_status_is", "task": 191, "status": "completed"}]}
 ]}
EOF

# Fixture (i) (LOAD-BEARING: continuation still outranks everything): a discharged blocker
# alongside a continuation pointer -> implement, handoff_state=continuation, blocker_count=1,
# transient_discharged_count=1 (the discharge count is still computed and emitted even though the
# continuation branch wins the routing decision).
cat > "$WORKDIR/specs/168_fixture_transient_continuation/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": "specs/168_fixture_transient_continuation/handoffs/phase-1-handoff-TS.md",
 "blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "task_status_is", "task": 190, "status": "completed"}]}]}
EOF

# Fixture (j) (branch order: superseded wins over transient_cleared when both routes fire in the
# same cycle): a discharged blocker alongside a FRESH reason:"blocker" .plan-revised.json ->
# implement, handoff_state=superseded (NOT transient_cleared), blocker_count=1,
# transient_discharged_count=1.
cat > "$WORKDIR/specs/169_fixture_transient_superseded/.orchestrator-handoff.json" <<'EOF'
{"continuation_context": null, "continuation_path": null,
 "blockers": [{"phase": 1, "target": "x", "clears_when": [{"kind": "task_status_is", "task": 190, "status": "completed"}]}]}
EOF
touch -d "@${HANDOFF_EPOCH}" "$WORKDIR/specs/169_fixture_transient_superseded/.orchestrator-handoff.json"
cat > "$WORKDIR/specs/169_fixture_transient_superseded/.plan-revised.json" <<EOF
{"revised_at": ${SENTINEL_NEWER}, "dispatch_seq": 1, "reason": "blocker", "plan_path": "specs/169_fixture_transient_superseded/plans/01_x.md", "summary": "withdrew the blocker"}
EOF

# Sibling of check_fixture_full, not a widening of its ~40-call-site signature: additionally
# asserts transient_discharged_count.
check_fixture_transient() {
  # check_fixture_transient <engine> <task> <expected_handoff_state> <expected_group> <expected_bc> <expected_disc> <label>
  local engine="$1" task="$2" expected_state="$3" expected_group="$4" expected_bc="$5" expected_disc="$6" label="$7"
  local out
  out="$(bash "$TOOL" "$engine" "$task" 2>&1)"
  local got_state got_group got_bc got_disc
  got_state="$(echo "$out" | jq -r '.handoff_state' 2>/dev/null)"
  got_group="$(echo "$out" | jq -r '.group' 2>/dev/null)"
  got_bc="$(echo "$out" | jq -r '.blocker_count' 2>/dev/null)"
  got_disc="$(echo "$out" | jq -r '.transient_discharged_count' 2>/dev/null)"
  if [ "$got_state" = "$expected_state" ] && [ "$got_group" = "$expected_group" ] && \
     [ "$got_bc" = "$expected_bc" ] && [ "$got_disc" = "$expected_disc" ]; then
    common_test_pass "$label (engine=$engine): handoff_state=$got_state group=$got_group blocker_count=$got_bc transient_discharged_count=$got_disc"
  else
    common_test_fail "$label (engine=$engine): expected handoff_state=$expected_state group=$expected_group blocker_count=$expected_bc transient_discharged_count=$expected_disc, got handoff_state=$got_state group=$got_group blocker_count=$got_bc transient_discharged_count=$got_disc (raw: $out)"
  fi
}

check_fixture_transient "single" 160 "transient_cleared" "implement" "1" "1" \
  "Fixture (a) (LOAD-BEARING: satisfied task_status_is discharges the one blocker)"
check_fixture_transient "mt" 160 "transient_cleared" "implement" "1" "1" \
  "Fixture (a) cross-engine agreement"

check_fixture_transient "single" 161 "transient_cleared" "implement" "1" "1" \
  "Fixture (b) (LOAD-BEARING: satisfied path_absent discharges the one blocker)"
check_fixture_transient "mt" 161 "transient_cleared" "implement" "1" "1" \
  "Fixture (b) cross-engine agreement"

check_fixture_transient "single" 162 "blockers" "needs_human" "1" "0" \
  "Fixture (c) (unlabelled/permanent: no clears_when -> today's routing, unchanged)"
check_fixture_transient "mt" 162 "blockers" "needs_human" "1" "0" \
  "Fixture (c) cross-engine agreement"

check_fixture_transient "single" 163 "blockers" "needs_human" "1" "0" \
  "Fixture (d) (still-blocking: unsatisfied task_status_is -> needs_human, not transient_cleared)"
check_fixture_transient "mt" 163 "blockers" "needs_human" "1" "0" \
  "Fixture (d) cross-engine agreement"

check_fixture_transient "single" 164 "blockers" "needs_human" "1" "0" \
  "Fixture (e) (fail-closed: unrecognized predicate kind)"
check_fixture_transient "mt" 164 "blockers" "needs_human" "1" "0" \
  "Fixture (e) cross-engine agreement"

check_fixture_transient "single" 165 "blockers" "needs_human" "1" "0" \
  "Fixture (f) (containment guard: an absolute path_absent path is rejected, not evaluated)"
check_fixture_transient "mt" 165 "blockers" "needs_human" "1" "0" \
  "Fixture (f) cross-engine agreement"

check_fixture_transient "single" 166 "transient_cleared" "implement" "2" "2" \
  "Fixture (g) (LOAD-BEARING: two independently discharged blockers, beyond supersession's one-at-a-time reach)"
check_fixture_transient "mt" 166 "transient_cleared" "implement" "2" "2" \
  "Fixture (g) cross-engine agreement"

check_fixture_transient "single" 167 "blockers" "needs_human" "2" "1" \
  "Fixture (h) (one-directional invariant: a partial discharge of one of two blockers never over-clears)"
check_fixture_transient "mt" 167 "blockers" "needs_human" "2" "1" \
  "Fixture (h) cross-engine agreement"

check_fixture_transient "single" 168 "continuation" "implement" "1" "1" \
  "Fixture (i) (LOAD-BEARING: a continuation pointer still outranks a discharged blocker)"
check_fixture_transient "mt" 168 "continuation" "implement" "1" "1" \
  "Fixture (i) cross-engine agreement"

check_fixture_transient "single" 169 "superseded" "implement" "1" "1" \
  "Fixture (j) (branch order: a fresh plan-revision sentinel wins over clears_when discharge when both fire)"
check_fixture_transient "mt" 169 "superseded" "implement" "1" "1" \
  "Fixture (j) cross-engine agreement"

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

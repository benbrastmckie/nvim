#!/usr/bin/env bash
# test-orchestrate-predispatch-review.sh - Fixture suite for orchestrate-predispatch-review.sh,
# covering Phase 4's "never print an untested negative" fix for Classes C and D: an ADMITTED
# verdict that carries self_modifying:true or an idle_overlap_advisory used to render as a
# blanket "0 findings" line, even though the hazard was live and carried on the verdict all
# along. This suite stubs orchestrate-batch-admit.sh (the SUT's only subprocess collaborator) so
# each scenario is driven by a synthetic verdict, never the real admission predicate -- this
# script is a REPORT-ONLY consumer of that verdict and never re-derives it (see the SUT's own
# header, Non-Goals).
#
# Structural model: same WORKDIR sandbox shape as the other orchestrate-*.sh test suites (copy
# real collaborator scripts into a synthetic $WORKDIR/.claude/scripts/ tree so
# deploy-root-guard.sh's `*/.claude` parent-directory check passes).
#
# Fixture numbers are synthetic, referred to as "candidate #N" -- never "task N" -- per
# rules/no-task-references-in-deliverables.md.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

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

SUT_SRC="$CORE_DIR/orchestrate-predispatch-review.sh"
require_file "$SUT_SRC"
for f in orchestrate-predispatch-review.sh deploy-root-guard.sh state-write.sh; do
  require_file "$CORE_DIR/$f"
done
require_file "$CORE_DIR/lib/common.sh"
require_file "$CORE_DIR/lib/task-lookup-lib.sh"
# lib/file-scope-overlap.sh: NEW as of Class F/G -- the SUT now fails CLOSED (exit 2) if this
# library is unsourceable, so the sandbox must carry a real copy, not a stub.
require_file "$CORE_DIR/lib/file-scope-overlap.sh"
# task-lock.sh: NEW as of the Scenario 10 --repair fixture -- state-write.sh's mutex acquisition
# shells out to task-lock.sh scope-acquire/scope-release, which no earlier scenario in this suite
# exercised (every prior --repair-free scenario never reaches state-write.sh at all).
require_file "$CORE_DIR/task-lock.sh"
# lib/project-number-inuse.sh: state-write.sh unconditionally sources this library -- the
# sandbox must carry a real copy or the copied state-write.sh aborts on the source builtin.
require_file "$CORE_DIR/lib/project-number-inuse.sh"
# lib/phase-heading-patterns.sh: NEW as of Class K -- the SUT now sources this library
# unconditionally, so the sandbox must carry a real copy, not a stub.
require_file "$CORE_DIR/lib/phase-heading-patterns.sh"
# lib/route-verdict-vocabulary.sh: state-write.sh's --route-verdict-creation flag now sources
# this library lazily, inside its own handling block -- not reached by any scenario in this
# suite (none passes that flag), but the fixture dependency lint classifies the resolution loop
# as mandatory-if-reached regardless of runtime gating, so the sandbox carries a real copy.
require_file "$CORE_DIR/lib/route-verdict-vocabulary.sh"
# Drift guard for the five require_file lines above: this hand-maintained list has gone stale
# twice before (archived records fix_test_fixtures_missing_task_lookup_lib, then
# repair_stale_fixture_lib_dependency_lists). scripts/lint/lint-fixture-dependency-declaration.sh
# (gate 30 of verify-deploy.sh, built by archived record
# fixture_dependency_declaration_drift_lint) derives this suite's mandatory lib/ set from the
# scripts it copies and fails the gate on any omission -- a floor check (a derived name must be
# present), not a completeness proof. Do not hand-add a redundant suite-local derive-and-assert
# guard here; the lint already covers this suite.

if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required and is not on PATH" >&2
  exit 2
fi

common_test_workdir_init

setup_sandbox() {
  rm -rf "$WORKDIR"
  mkdir -p "$WORKDIR/.claude/scripts/lib" "$WORKDIR/specs/archive"
  for f in orchestrate-predispatch-review.sh deploy-root-guard.sh state-write.sh task-lock.sh; do
    cp "$CORE_DIR/$f" "$WORKDIR/.claude/scripts/$f"
  done
  cp "$CORE_DIR/lib/common.sh" "$WORKDIR/.claude/scripts/lib/common.sh"
  cp "$CORE_DIR/lib/task-lookup-lib.sh" "$WORKDIR/.claude/scripts/lib/task-lookup-lib.sh"
  cp "$CORE_DIR/lib/file-scope-overlap.sh" "$WORKDIR/.claude/scripts/lib/file-scope-overlap.sh"
  cp "$CORE_DIR/lib/project-number-inuse.sh" "$WORKDIR/.claude/scripts/lib/project-number-inuse.sh"
  cp "$CORE_DIR/lib/phase-heading-patterns.sh" "$WORKDIR/.claude/scripts/lib/phase-heading-patterns.sh"
  cp "$CORE_DIR/lib/batch-admission-lib.sh" "$WORKDIR/.claude/scripts/lib/batch-admission-lib.sh"
  cp "$CORE_DIR/lib/route-verdict-vocabulary.sh" "$WORKDIR/.claude/scripts/lib/route-verdict-vocabulary.sh"
  chmod +x "$WORKDIR"/.claude/scripts/*.sh
}

SUT="$WORKDIR/.claude/scripts/orchestrate-predispatch-review.sh"
STATE_FILE="$WORKDIR/specs/state.json"
ARCHIVE_STATE_FILE="$WORKDIR/specs/archive/state.json"

write_state() {
  # Usage: write_state <<'EOF' ... EOF
  cat > "$STATE_FILE"
}

write_archive_state() {
  # Usage: write_archive_state <<'EOF' ... EOF
  # Mirrors write_state, but targets specs/archive/state.json -- the path
  # task_lookup_archived_projects_json derives as "${state_file%state.json}archive/state.json".
  # Scenarios that do not call this leave no archive/state.json in the sandbox at all, exercising
  # task_lookup_archived_projects_json's documented "[]" on-absent-archive contract.
  mkdir -p "$(dirname "$ARCHIVE_STATE_FILE")"
  cat > "$ARCHIVE_STATE_FILE"
}

stub_admit() {
  # Usage: stub_admit <<'EOF' ... EOF   (each line is one NDJSON verdict object printed verbatim)
  cat > "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh" <<INNEREOF
#!/usr/bin/env bash
cat <<'VERDICTS'
$(cat)
VERDICTS
INNEREOF
  chmod +x "$WORKDIR/.claude/scripts/orchestrate-batch-admit.sh"
}

run_sut() {
  # Usage: run_sut [extra args...] -- <candidate_number...>
  local args=() nums=() in_nums=false
  for a in "$@"; do
    if [ "$a" = "--" ]; then in_nums=true; continue; fi
    if [ "$in_nums" = "true" ]; then nums+=("$a"); else args+=("$a"); fi
  done
  local stdout_file stderr_file
  stdout_file="$(mktemp)"; stderr_file="$(mktemp)"
  ( cd "$WORKDIR" && bash "$SUT" "${args[@]}" "${nums[@]}" >"$stdout_file" 2>"$stderr_file" )
  LAST_EXIT=$?
  LAST_STDOUT="$(cat "$stdout_file")"
  LAST_STDERR="$(cat "$stderr_file")"
  rm -f "$stdout_file" "$stderr_file"
}

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 1: solo admit self_modifying:true -- the primary false negative this phase fixes.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 1: solo admit carrying self_modifying:true renders as an admitted-hazard row, not 0 findings"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 2001, "project_name": "solo_sm", "task_type": "meta", "status": "not_started", "description": "solo self-modifying candidate #2001", "dependencies": [], "file_scope": ["agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh"]}]}
EOF
stub_admit <<'EOF'
{"decision":"admit","task_number":2001,"self_modifying":true}
EOF
run_sut -- 2001

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 1: SUT exits 0"
else
  common_test_fail "scenario 1: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "ADMITTED carrying self_modifying: true"; then
  common_test_pass "scenario 1: the admitted-hazard row is rendered"
else
  common_test_fail "scenario 1: expected an admitted-hazard row; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF '0 findings (no candidate'"'"'s file_scope names an orchestrator-critical path)'; then
  common_test_fail "scenario 1: the FALSE '0 findings' negative is still present"
else
  common_test_pass "scenario 1: the false '0 findings' negative is gone"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 2: admit carrying an idle_overlap_advisory -- Class D's identical false negative.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 2: admit carrying idle_overlap_advisory renders as an admitted row, not 0 findings"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 2002, "project_name": "idle_overlap", "task_type": "general", "status": "not_started", "description": "idle overlap advisory candidate #2002", "dependencies": [], "file_scope": ["lua/foo.lua"]}]}
EOF
stub_admit <<'EOF'
{"decision":"admit","task_number":2002,"self_modifying":false,"idle_overlap_advisory":{"colliding_task_number":2003,"colliding_task_status":"not_started","overlapping_path":"lua/foo.lua","collision_scope":"cross_batch","reason":"fixture"}}
EOF
run_sut -- 2002

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 2: SUT exits 0"
else
  common_test_fail "scenario 2: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "ADMITTED (no execution evidence)"; then
  common_test_pass "scenario 2: the admitted idle-overlap row is rendered"
else
  common_test_fail "scenario 2: expected an admitted idle-overlap row; got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 3: defer verdict of each class (C, D, E) -- the pre-existing, unchanged rendering.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 3: a defer verdict of each class still renders its Deferred row"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [
  {"project_number": 2010, "project_name": "defer_c", "task_type": "meta", "status": "not_started", "description": "defer self-modification #2010", "dependencies": [], "file_scope": ["agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh"]},
  {"project_number": 2011, "project_name": "defer_d", "task_type": "general", "status": "not_started", "description": "defer file_scope_collision #2011", "dependencies": [], "file_scope": ["lua/bar.lua"]},
  {"project_number": 2012, "project_name": "defer_e", "task_type": "general", "status": "not_started", "description": "defer session_active #2012", "dependencies": [], "file_scope": ["lua/baz.lua"]}
]}
EOF
stub_admit <<'EOF'
{"decision":"defer","task_number":2010,"self_modifying":true,"defer_reason":"self_modifying","critical_path":"agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh","critical_label":"orchestrate-cycle-plan.sh"}
{"decision":"defer","task_number":2011,"self_modifying":false,"defer_reason":"file_scope_collision","colliding_task_number":2013,"colliding_task_status":"not_started","overlapping_path":"lua/bar.lua","collision_scope":"cross_batch","corroborated_by":[]}
{"decision":"defer","task_number":2012,"self_modifying":false,"defer_reason":"session_active","session_id":"sess_live_1","colliding_task_number":2014,"overlapping_path":"lua/baz.lua","session_liveness_reason":"heartbeat within window"}
EOF
run_sut --session-id sess_test_caller -- 2010 2011 2012

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 3: SUT exits 0"
else
  common_test_fail "scenario 3: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "orchestrator-critical path agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh"; then
  common_test_pass "scenario 3: Class C defer row rendered"
else
  common_test_fail "scenario 3: expected a Class C defer row; got: $LAST_STDOUT"
fi
g3_colliding_num=2013
g3_d_marker="file_scope collision with out-of-batch task #${g3_colliding_num}"
if echo "$LAST_STDOUT" | grep -qF "$g3_d_marker"; then
  common_test_pass "scenario 3: Class D defer row rendered"
else
  common_test_fail "scenario 3: expected a Class D defer row; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF "live registered session sess_live_1"; then
  common_test_pass "scenario 3: Class E defer row rendered"
else
  common_test_fail "scenario 3: expected a Class E defer row; got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 4: an all-clean batch -- every class still prints an explicit, precise zero line.
# Doubles as the Class F/G "negative fixture": the sole candidate declares a concrete non-empty,
# non-glob file_scope, so both new sections must print their explicit negatives too.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 4: an all-clean batch prints an explicit zero line for every class, none omitted"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 2004, "project_name": "clean", "task_type": "general", "status": "not_started", "description": "all-clean candidate #2004", "dependencies": [], "file_scope": ["lua/qux.lua"]}]}
EOF
stub_admit <<'EOF'
{"decision":"admit","task_number":2004,"self_modifying":false}
EOF
run_sut --session-id sess_test_caller_2 -- 2004

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 4: SUT exits 0"
else
  common_test_fail "scenario 4: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
g4_missing=""
for marker in "-- Class A:" "-- Class B:" "-- Class C:" "-- Class D:" "-- Class E:" "-- Class F:" "-- Class G:"; do
  echo "$LAST_STDOUT" | grep -qF -- "$marker" || g4_missing="${g4_missing}${marker}; "
done
if [ -z "$g4_missing" ]; then
  common_test_pass "scenario 4: every class section header is present (none silently omitted)"
else
  common_test_fail "scenario 4: missing section header(s): $g4_missing"
fi
if echo "$LAST_STDOUT" | grep -qF "0 findings (no candidate carries the self-modification hazard, deferred or admitted)."; then
  common_test_pass "scenario 4: Class C's combined zero-line fires (nothing deferred AND nothing admitted)"
else
  common_test_fail "scenario 4: expected Class C's combined zero-line; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF "0 findings (no missing cross-batch serializing edges, deferred or admitted)."; then
  common_test_pass "scenario 4: Class D's combined zero-line fires"
else
  common_test_fail "scenario 4: expected Class D's combined zero-line; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF "0 deferred for session contention (this signal exists only on defer verdicts"; then
  common_test_pass "scenario 4: Class E's precise zero-line fires"
else
  common_test_fail "scenario 4: expected Class E's precise zero-line; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF "0 findings (every candidate declares a file_scope that is neither missing, literal null, nor an empty array)."; then
  common_test_pass "scenario 4: Class F's negative fires (candidate declares a concrete non-empty file_scope)"
else
  common_test_fail "scenario 4: expected Class F's negative; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF "0 findings (no candidate declares a glob-shaped file_scope entry)."; then
  common_test_pass "scenario 4: Class G's negative fires (candidate declares a non-glob-shaped entry)"
else
  common_test_fail "scenario 4: expected Class G's negative; got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 5: candidate depends on a task that was completed and then archived by /todo -- the
# false-positive this whole fix exists to close. The archived task is resolvable ONLY via
# specs/archive/state.json (task_lookup_archived_projects_json), never active_projects[].
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 5: dependency satisfied by an archived task renders archived_satisfied, never nonexistent"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 2020, "project_name": "depends_on_archived", "task_type": "general", "status": "not_started", "description": "candidate #2020", "dependencies": [2021], "file_scope": ["lua/quux.lua"]}]}
EOF
write_archive_state <<'EOF'
{"completed_projects": [{"project_number": 2021, "project_name": "archived_dep", "status": "completed"}], "archived_projects": []}
EOF
run_sut -- 2020

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 5: SUT exits 0"
else
  common_test_fail "scenario 5: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "#2020 depends on #2021: archived (satisfied)"; then
  common_test_pass "scenario 5: archived-satisfied edge is rendered under the informational label"
else
  common_test_fail "scenario 5: expected an archived (satisfied) row for #2020/#2021; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF "#2020 depends on #2021: nonexistent"; then
  common_test_fail "scenario 5: the archived dependency is falsely reported as nonexistent"
else
  common_test_pass "scenario 5: the archived dependency is never reported as nonexistent"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 6: candidate depends on a task number resolvable in neither active_projects[] nor the
# archive -- a genuinely absent target must still report loudly as nonexistent.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 6: a genuinely absent dependency still reports nonexistent"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 2022, "project_name": "depends_on_absent", "task_type": "general", "status": "not_started", "description": "candidate #2022", "dependencies": [2023], "file_scope": ["lua/corge.lua"]}]}
EOF
write_archive_state <<'EOF'
{"completed_projects": [{"project_number": 2021, "project_name": "archived_dep", "status": "completed"}], "archived_projects": []}
EOF
run_sut -- 2022

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 6: SUT exits 0"
else
  common_test_fail "scenario 6: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "#2022 depends on #2023: nonexistent"; then
  common_test_pass "scenario 6: the genuinely absent dependency still reports nonexistent"
else
  common_test_fail "scenario 6: expected a nonexistent row for #2022/#2023; got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 7: no specs/archive/state.json at all -- task_lookup_archived_projects_json's
# documented "[]" on-absent-archive contract; the SUT must still exit 0 and render Class A.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 7: no archive/state.json present -- SUT still exits 0 and renders Class A"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 2024, "project_name": "no_archive_file", "task_type": "general", "status": "not_started", "description": "candidate #2024", "dependencies": [], "file_scope": ["lua/grault.lua"]}]}
EOF
run_sut -- 2024

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 7: SUT exits 0 with no archive/state.json present"
else
  common_test_fail "scenario 7: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF -- "-- Class A: Dependency edge classification --"; then
  common_test_pass "scenario 7: Class A section still renders with no archive file present"
else
  common_test_fail "scenario 7: expected the Class A section header; got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 8: Class F -- missing/null/empty file_scope on a batch candidate. The null-value
# candidate must ALSO still fire the pre-existing Class B line (both lines print; neither
# suppresses the other, per this class's own header record).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 8: Class F fires for missing/null/empty file_scope candidates; the null-value candidate also still fires Class B"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 4, "active_projects": [
  {"project_number": 3001, "project_name": "cand_missing", "task_type": "general", "status": "not_started", "description": "candidate #3001", "dependencies": []},
  {"project_number": 3002, "project_name": "cand_null", "task_type": "general", "status": "not_started", "description": "candidate #3002", "dependencies": [], "file_scope": null},
  {"project_number": 3003, "project_name": "cand_empty", "task_type": "general", "status": "not_started", "description": "candidate #3003", "dependencies": [], "file_scope": []}
]}
EOF
stub_admit <<'EOF'
{"decision":"admit","task_number":3001,"self_modifying":false}
{"decision":"admit","task_number":3002,"self_modifying":false}
{"decision":"admit","task_number":3003,"self_modifying":false}
EOF
run_sut --session-id sess_test_caller_f -- 3001 3002 3003

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 8: SUT exits 0"
else
  common_test_fail "scenario 8: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "#3001 (cand_missing): file_scope is missing_key"; then
  common_test_pass "scenario 8: Class F missing_key line rendered for candidate #3001"
else
  common_test_fail "scenario 8: expected Class F missing_key line for #3001; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF "#3002 (cand_null): file_scope is null_value"; then
  common_test_pass "scenario 8: Class F null_value line rendered for candidate #3002"
else
  common_test_fail "scenario 8: expected Class F null_value line for #3002; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF "#3003 (cand_empty): file_scope is empty_array"; then
  common_test_pass "scenario 8: Class F empty_array line rendered for candidate #3003"
else
  common_test_fail "scenario 8: expected Class F empty_array line for #3003; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF '#3002: field "file_scope" is null'; then
  common_test_pass "scenario 8: candidate #3002 still fires the pre-existing Class B line alongside Class F (neither suppresses the other)"
else
  common_test_fail "scenario 8: expected the Class B line for #3002 to still fire; got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 9: Class G -- a glob-shaped file_scope entry on a batch candidate; a control candidate
# with a concrete entry must not fire.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 9: Class G fires for a glob-shaped file_scope entry; a concrete control candidate does not fire"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 3, "active_projects": [
  {"project_number": 3010, "project_name": "cand_glob", "task_type": "general", "status": "not_started", "description": "candidate #3010", "dependencies": [], "file_scope": ["*/agents/**"]},
  {"project_number": 3011, "project_name": "cand_plain", "task_type": "general", "status": "not_started", "description": "candidate #3011", "dependencies": [], "file_scope": ["lua/plain.lua"]}
]}
EOF
stub_admit <<'EOF'
{"decision":"admit","task_number":3010,"self_modifying":false}
{"decision":"admit","task_number":3011,"self_modifying":false}
EOF
run_sut --session-id sess_test_caller_g -- 3010 3011

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 9: SUT exits 0"
else
  common_test_fail "scenario 9: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "#3010: entry */agents/** is invisible to overlap-based collision detection"; then
  common_test_pass "scenario 9: Class G fires for candidate #3010's glob-shaped entry"
else
  common_test_fail "scenario 9: expected the Class G line for #3010; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF "#3011: entry"; then
  common_test_fail "scenario 9: expected NO Class G line for control candidate #3011; got: $LAST_STDOUT"
else
  common_test_pass "scenario 9: control candidate #3011 (concrete entry) does not fire Class G"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 10: --repair D4 non-manufacture -- a candidate with an ABSENT file_scope key, named in
# the same --repair invocation as a candidate with a REAL literal null, must be left completely
# untouched. This also pins the bugfix discovered during this task's own verification: the
# pre-existing write filter used plain `.file_scope == null` (matching absent AND literal-null
# alike) rather than `has("file_scope") and .file_scope == null`, so a candidate sharing an
# invocation with a genuinely-null sibling had `file_scope: []` silently manufactured onto it.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 10: --repair leaves an absent file_scope key untouched even when a co-invoked sibling has a real literal null (D4)"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 3, "active_projects": [
  {"project_number": 3020, "project_name": "cand_missing", "task_type": "general", "status": "not_started", "description": "candidate #3020", "dependencies": []},
  {"project_number": 3021, "project_name": "cand_null", "task_type": "general", "status": "not_started", "description": "candidate #3021", "dependencies": [], "file_scope": null}
]}
EOF
run_sut --repair --session-id sess_test_repair_d4 -- 3020 3021

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 10: --repair exits 0"
else
  common_test_fail "scenario 10: --repair exited $LAST_EXIT ($LAST_STDERR)"
fi
repair_p3020_has_key=$(jq -r '.active_projects[] | select(.project_number==3020) | has("file_scope")' "$STATE_FILE" 2>/dev/null)
repair_p3021_fs=$(jq -c '.active_projects[] | select(.project_number==3021) | .file_scope' "$STATE_FILE" 2>/dev/null)
if [ "$repair_p3020_has_key" = "false" ]; then
  common_test_pass "scenario 10: candidate #3020's absent file_scope key was NOT manufactured (D4 holds)"
else
  common_test_fail "scenario 10: expected candidate #3020 to still lack a file_scope key; has(\"file_scope\")=$repair_p3020_has_key"
fi
if [ "$repair_p3021_fs" = "[]" ]; then
  common_test_pass "scenario 10: candidate #3021's genuine literal null was correctly repaired to []"
else
  common_test_fail "scenario 10: expected candidate #3021's file_scope to become []; got: $repair_p3021_fs"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 11: Class J rendering -- an admit verdict carrying dirty_scope_advisory renders the
# new row, and the zero-count line does NOT appear.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 11: admit carrying dirty_scope_advisory renders as Class J, not the zero-count line"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 2004, "project_name": "dirty_scope", "task_type": "meta", "status": "not_started", "description": "dirty scope advisory candidate #2004", "dependencies": [], "file_scope": ["agent-system/extensions/core/scripts/orchestrate-batch-admit.sh"]}]}
EOF
stub_admit <<'EOF'
{"decision":"admit","task_number":2004,"self_modifying":false,"dirty_scope_advisory":{"dirty_paths":["agent-system/extensions/core/scripts/orchestrate-batch-admit.sh"],"reason":"fixture"}}
EOF
run_sut -- 2004

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 11: SUT exits 0"
else
  common_test_fail "scenario 11: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "#2004: own file_scope intersects the currently dirty working tree at agent-system/extensions/core/scripts/orchestrate-batch-admit.sh"; then
  common_test_pass "scenario 11: the Class J row is rendered"
else
  common_test_fail "scenario 11: expected a Class J row naming candidate #2004; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF "file_scope intersects the currently dirty working tree)."; then
  common_test_fail "scenario 11: the zero-count line is present despite a real finding"
else
  common_test_pass "scenario 11: the zero-count line correctly does not appear"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 12: Class K firing case -- a candidate whose newest plan artifact carries 11 conforming
# phase headings, exceeding PHASE_COUNT_ADVISORY_THRESHOLD(=10). No stub_admit call needed: Class
# K never consults orchestrate-batch-admit.sh, and its absence just drives Classes C/D/E/H/I/J to
# their own graceful SKIPPED degradation (same shape Scenarios 5/6/7/10 already rely on).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 12: Class K fires for an 11-phase plan, naming the candidate, the count, and /task --expand"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 4001, "project_name": "k_fires", "task_type": "general", "status": "implementing", "description": "candidate #4001", "dependencies": [], "file_scope": ["lua/k1.lua"]}]}
EOF
mkdir -p "$WORKDIR/specs/4001_k_fires/plans"
cat > "$WORKDIR/specs/4001_k_fires/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [NOT STARTED]
### Phase 2: Two [NOT STARTED]
### Phase 3: Three [NOT STARTED]
### Phase 4: Four [NOT STARTED]
### Phase 5: Five [NOT STARTED]
### Phase 6: Six [NOT STARTED]
### Phase 7: Seven [NOT STARTED]
### Phase 8: Eight [NOT STARTED]
### Phase 9: Nine [NOT STARTED]
### Phase 10: Ten [NOT STARTED]
### Phase 11: Eleven [NOT STARTED]
EOF
run_sut -- 4001

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 12: SUT exits 0"
else
  common_test_fail "scenario 12: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "#4001: plan has 11 phase(s), exceeding the advisory threshold of 10"; then
  common_test_pass "scenario 12: the Class K finding line names candidate #4001 and the count 11"
else
  common_test_fail "scenario 12: expected a Class K finding line for #4001/11; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF "/task --expand 4001"; then
  common_test_pass "scenario 12: the Class K finding line names /task --expand as the remedy"
else
  common_test_fail "scenario 12: expected /task --expand 4001 in the Class K finding; got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 13: Class K at-threshold silent case -- exactly 10 conforming phase headings (the
# measured boundary itself, not an arbitrarily small number) produces no finding.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 13: Class K does not fire for a plan at exactly the threshold (10 phases)"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 4002, "project_name": "k_at_threshold", "task_type": "general", "status": "implementing", "description": "candidate #4002", "dependencies": [], "file_scope": ["lua/k2.lua"]}]}
EOF
mkdir -p "$WORKDIR/specs/4002_k_at_threshold/plans"
cat > "$WORKDIR/specs/4002_k_at_threshold/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [NOT STARTED]
### Phase 2: Two [NOT STARTED]
### Phase 3: Three [NOT STARTED]
### Phase 4: Four [NOT STARTED]
### Phase 5: Five [NOT STARTED]
### Phase 6: Six [NOT STARTED]
### Phase 7: Seven [NOT STARTED]
### Phase 8: Eight [NOT STARTED]
### Phase 9: Nine [NOT STARTED]
### Phase 10: Ten [NOT STARTED]
EOF
run_sut -- 4002

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 13: SUT exits 0"
else
  common_test_fail "scenario 13: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "0 findings (no candidate's newest plan artifact exceeds 10 conforming phase headings)."; then
  common_test_pass "scenario 13: Class K's explicit negative line fires at exactly the threshold"
else
  common_test_fail "scenario 13: expected Class K's negative line; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF "#4002: plan has"; then
  common_test_fail "scenario 13: expected NO Class K finding line for candidate #4002; got: $LAST_STDOUT"
else
  common_test_pass "scenario 13: no Class K finding line names candidate #4002"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 14: Class K no-plan-artifact case -- a candidate with no plans/ directory at all. A
# research/plan-phase candidate's absent plan is not a defect.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 14: Class K does not fire, and does not error, for a candidate with no plan artifact"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 4003, "project_name": "k_no_plan", "task_type": "general", "status": "not_started", "description": "candidate #4003", "dependencies": [], "file_scope": ["lua/k3.lua"]}]}
EOF
run_sut -- 4003

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 14: SUT exits 0"
else
  common_test_fail "scenario 14: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "0 findings (no candidate's newest plan artifact exceeds 10 conforming phase headings)."; then
  common_test_pass "scenario 14: Class K's explicit negative line fires with no plan artifact present"
else
  common_test_fail "scenario 14: expected Class K's negative line; got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 15: Class K non-conforming-heading suppression case -- a plan whose conforming heading
# count alone would already exceed the threshold, but which also carries one non-conforming
# `### Phase` heading. The whole-file conformance gate must suppress the finding (INCONCLUSIVE)
# rather than warn on a possibly-undercounted total, and must warn on stderr instead.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 15: Class K suppresses the finding for a plan containing a non-conforming phase heading, and warns on stderr"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 4004, "project_name": "k_nonconforming", "task_type": "general", "status": "implementing", "description": "candidate #4004", "dependencies": [], "file_scope": ["lua/k4.lua"]}]}
EOF
mkdir -p "$WORKDIR/specs/4004_k_nonconforming/plans"
cat > "$WORKDIR/specs/4004_k_nonconforming/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [NOT STARTED]
### Phase 2: Two [NOT STARTED]
### Phase 3: Three [NOT STARTED]
### Phase 4: Four [NOT STARTED]
### Phase 5: Five [NOT STARTED]
### Phase 6: Six [NOT STARTED]
### Phase 7: Seven [NOT STARTED]
### Phase 8: Eight [NOT STARTED]
### Phase 9: Nine [NOT STARTED]
### Phase 10: Ten [NOT STARTED]
### Phase 11: Eleven [NOT STARTED]
### Phase 12a: Bad heading [NOT STARTED]
EOF
run_sut -- 4004

if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 15: SUT exits 0"
else
  common_test_fail "scenario 15: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "#4004: plan has"; then
  common_test_fail "scenario 15: expected NO Class K finding line for candidate #4004 (non-conforming heading must suppress, not warn); got: $LAST_STDOUT"
else
  common_test_pass "scenario 15: Class K suppresses the finding for candidate #4004's non-conforming plan"
fi
if echo "$LAST_STDERR" | grep -qF "non-conforming"; then
  common_test_pass "scenario 15: the non-conformance warning reaches stderr"
else
  common_test_fail "scenario 15: expected a non-conforming-heading warning on stderr; got: $LAST_STDERR"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 16: the shared whole-invocation verdict preamble (Phase 6) -- a refusing verdict (off
# the declared branch) is stated up front, before the Class A-K walk, which still runs
# afterward unchanged (D5: a preamble, never a twelfth class).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 16: whole-invocation verdict preamble -- a refusing verdict is stated up front"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 5001, "project_name": "preamble_refuse", "task_type": "meta", "status": "not_started", "description": "preamble refuse candidate #5001", "dependencies": [], "file_scope": []}]}
EOF
echo '{"extensions":{},"version":1,"integration_branch":"pdr-trunk"}' > "$WORKDIR/.claude-extensions.json"
( cd "$WORKDIR" && git init -q -b pdr-trunk && git config user.email t@t.invalid && git config user.name t \
    && git add -- specs/state.json .claude-extensions.json >/dev/null 2>&1 \
    && git commit -q -m seed >/dev/null 2>&1 && git checkout -q -b pdr-side >/dev/null 2>&1 )
run_sut -- 5001
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 16: SUT exits 0"
else
  common_test_fail "scenario 16: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "ADMISSION WOULD REFUSE (off_integration_branch)" \
   && echo "$LAST_STDOUT" | grep -qF "'pdr-side'" && echo "$LAST_STDOUT" | grep -qF "'pdr-trunk'"; then
  common_test_pass "scenario 16: the preamble states the refusal up front, naming both branches"
else
  common_test_fail "scenario 16: expected the refusal preamble; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF -- "-- Class A: Dependency edge classification --"; then
  common_test_pass "scenario 16: the Class A-K walk still runs after the preamble (D5: a preamble, not a 12th class)"
else
  common_test_fail "scenario 16: the Class A-K walk did not run after the preamble; got: $LAST_STDOUT"
fi
( cd "$WORKDIR" && git checkout -q pdr-trunk >/dev/null 2>&1 )

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 17: an admitting verdict carrying a dirty-tree warning renders the warning in the
# preamble, naming the dirty path, alongside the ordinary Class A-K walk.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 17: whole-invocation verdict preamble -- an admit-plus-warning verdict renders the warning"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 5002, "project_name": "preamble_warn", "task_type": "meta", "status": "not_started", "description": "preamble warn candidate #5002", "dependencies": [], "file_scope": []}]}
EOF
echo '{"extensions":{},"version":1,"integration_branch":"pdr2-trunk"}' > "$WORKDIR/.claude-extensions.json"
mkdir -p "$WORKDIR/leftover"
echo "x" > "$WORKDIR/leftover/dirty.txt"
( cd "$WORKDIR" && git init -q -b pdr2-trunk && git config user.email t@t.invalid && git config user.name t \
    && git add -- specs/state.json .claude-extensions.json leftover/dirty.txt >/dev/null 2>&1 \
    && git commit -q -m seed >/dev/null 2>&1 )
echo "changed" >> "$WORKDIR/leftover/dirty.txt"
run_sut -- 5002
if [ "$LAST_EXIT" -eq 0 ] && echo "$LAST_STDOUT" | grep -qF "leftover/dirty.txt" \
   && echo "$LAST_STDOUT" | grep -qi "WARNING:" \
   && echo "$LAST_STDOUT" | grep -qF -- "-- Class A: Dependency edge classification --"; then
  common_test_pass "scenario 17: the preamble renders the dirty-tree warning, naming the path, alongside the Class A-K walk"
else
  common_test_fail "scenario 17: expected an admit-plus-warning preamble; got: $LAST_STDOUT"
fi

EXTERNAL_PREREQ_LABEL_TEST="external prerequisite (declared, not gated; status not checked)"

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 18: Class L renders a well-formed external_prerequisites entry, distinct from any
# Class A dependency finding, with state.json byte-identical afterward (this class never writes).
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 18: Class L renders a well-formed external_prerequisites entry"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 6001, "project_name": "extprereq_present", "task_type": "meta", "status": "not_started", "description": "external prerequisite present candidate #6001", "dependencies": [], "file_scope": [], "external_prerequisites": [{"repo": "sapience-hackathon", "anchor": "offload-transport-proof", "note": "waiting on the real-control proof there"}]}]}
EOF
BEFORE_18_STATE="$(cat "$STATE_FILE")"
stub_admit <<'EOF'
{"decision":"admit","task_number":6001}
EOF
run_sut -- 6001
AFTER_18_STATE="$(cat "$STATE_FILE")"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 18: SUT exits 0"
else
  common_test_fail "scenario 18: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF -- "-- Class L: External prerequisite declaration advisory --" \
   && echo "$LAST_STDOUT" | grep -qF "#6001: ${EXTERNAL_PREREQ_LABEL_TEST}: sapience-hackathon / offload-transport-proof -- waiting on the real-control proof there"; then
  common_test_pass "scenario 18: Class L renders the entry with the pinned label, repo, anchor, and note"
else
  common_test_fail "scenario 18: expected the Class L finding line; got: $LAST_STDOUT"
fi
if echo "$LAST_STDOUT" | grep -qF -- "-- Class A: Dependency edge classification --" \
   && ! echo "$LAST_STDOUT" | grep -A2 -- "-- Class A: Dependency edge classification --" | grep -qF "${EXTERNAL_PREREQ_LABEL_TEST}"; then
  common_test_pass "scenario 18: the Class L finding is distinct from Class A's own dependency-edge findings"
else
  common_test_fail "scenario 18: expected the Class L line to never appear under Class A; got: $LAST_STDOUT"
fi
if [ "$BEFORE_18_STATE" = "$AFTER_18_STATE" ]; then
  common_test_pass "scenario 18: state.json is byte-identical after the run (Class L never writes)"
else
  common_test_fail "scenario 18: state.json changed during a Class L run"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 19: Class L prints the explicit "0 findings" line when no candidate declares the field
# -- the absent case, same exit status as scenario 18's present case.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 19: Class L's explicit negative when external_prerequisites is absent"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 6002, "project_name": "extprereq_absent", "task_type": "meta", "status": "not_started", "description": "external prerequisite absent candidate #6002", "dependencies": [], "file_scope": []}]}
EOF
stub_admit <<'EOF'
{"decision":"admit","task_number":6002}
EOF
run_sut -- 6002
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 19: SUT exits 0 (same status as scenario 18's present case)"
else
  common_test_fail "scenario 19: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "0 findings (no candidate declares an external_prerequisites entry)."; then
  common_test_pass "scenario 19: Class L's explicit '0 findings' line fires when the field is absent"
else
  common_test_fail "scenario 19: expected Class L's explicit negative; got: $LAST_STDOUT"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 20: Class L names a malformed external_prerequisites value (pointing to
# validate-state.sh Check 17) rather than crashing the shared review or silently printing nothing
# -- same exit status as scenarios 18/19, never the shared Class A/B/F/G program's exit 2.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 20: Class L names a malformed external_prerequisites value"
setup_sandbox
write_state <<'EOF'
{"next_project_number": 2, "active_projects": [{"project_number": 6003, "project_name": "extprereq_malformed", "task_type": "meta", "status": "not_started", "description": "external prerequisite malformed candidate #6003", "dependencies": [], "file_scope": [], "external_prerequisites": "sapience-hackathon"}]}
EOF
BEFORE_20_STATE="$(cat "$STATE_FILE")"
stub_admit <<'EOF'
{"decision":"admit","task_number":6003}
EOF
run_sut -- 6003
AFTER_20_STATE="$(cat "$STATE_FILE")"
if [ "$LAST_EXIT" -eq 0 ]; then
  common_test_pass "scenario 20: SUT exits 0 (same status as the present/absent cases, never exit 2)"
else
  common_test_fail "scenario 20: SUT exited $LAST_EXIT ($LAST_STDERR)"
fi
if echo "$LAST_STDOUT" | grep -qF "#6003: ${EXTERNAL_PREREQ_LABEL_TEST}: malformed external_prerequisites value -- see validate-state.sh Check 17"; then
  common_test_pass "scenario 20: Class L names the malformed value and points to validate-state.sh Check 17"
else
  common_test_fail "scenario 20: expected Class L's malformed-value line; got: $LAST_STDOUT"
fi
if [ "$BEFORE_20_STATE" = "$AFTER_20_STATE" ]; then
  common_test_pass "scenario 20: state.json is byte-identical after a malformed-value run"
else
  common_test_fail "scenario 20: state.json changed during a malformed Class L run"
fi

# ═══════════════════════════════════════════════════════════════════════════════════════════════
# Scenario 21: Class L degradation -- `repo` naming a nonexistent path, an unreadable directory,
# or a directory holding a truncated specs/state.json each render the SAME line apart from the
# `repo` substring, exit status unchanged. Designed consequence of the field's own contract:
# `repo` is rendered as an opaque label, never resolved, opened, or read as a path.
# ═══════════════════════════════════════════════════════════════════════════════════════════════
common_test_info "Scenario 21: Class L degradation (nonexistent path / unreadable dir / truncated state.json dir)"
NONEXISTENT_REPO_PATH="/nonexistent/sapience-hackathon-$$-${RANDOM}"
UNREADABLE_REPO_DIR="$(mktemp -d)"
chmod 000 "$UNREADABLE_REPO_DIR"
TRUNCATED_REPO_DIR="$(mktemp -d)"
mkdir -p "$TRUNCATED_REPO_DIR/specs"
printf '{"active_projects": [' > "$TRUNCATED_REPO_DIR/specs/state.json"

setup_sandbox
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": 6004, "project_name": "extprereq_degraded", "task_type": "meta", "status": "not_started", "description": "external prerequisite degraded candidate #6004", "dependencies": [], "file_scope": [], "external_prerequisites": [{"repo": "${NONEXISTENT_REPO_PATH}", "anchor": "a6004", "note": "n6004"}]}]}
EOF
stub_admit <<'EOF'
{"decision":"admit","task_number":6004}
EOF
run_sut -- 6004
rc_nonexistent=$LAST_EXIT
line_nonexistent="$(echo "$LAST_STDOUT" | grep -F "${EXTERNAL_PREREQ_LABEL_TEST}:" | sed "s|${NONEXISTENT_REPO_PATH}|<PATH>|")"

setup_sandbox
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": 6004, "project_name": "extprereq_degraded", "task_type": "meta", "status": "not_started", "description": "external prerequisite degraded candidate #6004", "dependencies": [], "file_scope": [], "external_prerequisites": [{"repo": "${UNREADABLE_REPO_DIR}", "anchor": "a6004", "note": "n6004"}]}]}
EOF
stub_admit <<'EOF'
{"decision":"admit","task_number":6004}
EOF
run_sut -- 6004
rc_unreadable=$LAST_EXIT
line_unreadable="$(echo "$LAST_STDOUT" | grep -F "${EXTERNAL_PREREQ_LABEL_TEST}:" | sed "s|${UNREADABLE_REPO_DIR}|<PATH>|")"

setup_sandbox
write_state <<EOF
{"next_project_number": 2, "active_projects": [{"project_number": 6004, "project_name": "extprereq_degraded", "task_type": "meta", "status": "not_started", "description": "external prerequisite degraded candidate #6004", "dependencies": [], "file_scope": [], "external_prerequisites": [{"repo": "${TRUNCATED_REPO_DIR}", "anchor": "a6004", "note": "n6004"}]}]}
EOF
stub_admit <<'EOF'
{"decision":"admit","task_number":6004}
EOF
run_sut -- 6004
rc_truncated=$LAST_EXIT
line_truncated="$(echo "$LAST_STDOUT" | grep -F "${EXTERNAL_PREREQ_LABEL_TEST}:" | sed "s|${TRUNCATED_REPO_DIR}|<PATH>|")"

chmod 755 "$UNREADABLE_REPO_DIR"; rm -rf "$UNREADABLE_REPO_DIR" "$TRUNCATED_REPO_DIR"

if [ "$rc_nonexistent" -eq 0 ] && [ "$rc_unreadable" -eq 0 ] && [ "$rc_truncated" -eq 0 ] \
    && [ -n "$line_nonexistent" ] \
    && [ "$line_nonexistent" = "$line_unreadable" ] && [ "$line_unreadable" = "$line_truncated" ]; then
  common_test_pass "scenario 21: degraded repo (nonexistent path / unreadable dir / truncated state.json dir) renders the identical line apart from the path, same exit status 0"
else
  common_test_fail "scenario 21: degradation case mismatch -- rc=$rc_nonexistent/$rc_unreadable/$rc_truncated nonexistent='$line_nonexistent' unreadable='$line_unreadable' truncated='$line_truncated'"
fi

echo ""
echo "==================================================================="
echo "Results: $PASSED passed, $FAILED failed"
echo "==================================================================="
[ "$FAILED" -eq 0 ]

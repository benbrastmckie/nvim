#!/usr/bin/env bash
# test-redeploy-checkpoint-promotion.sh - Fixture-driven regression suite for the Inter-Cycle
# Redeploy Checkpoint's post-deploy reconcile pass, scripts/lib/redeploy-checkpoint-lib.sh's
# run_post_deploy_reconcile_pass().
#
# WHAT THIS SUITE PROVES: before the widening fix, that function's candidate set is bounded to
# the current /orchestrate invocation's own `post_deploy_reconcile_json` (itself derived from
# `.task_numbers` -- see orchestrate-cycle-plan.sh's per-project `_dp_t` loop), so a project
# refused by the completion-deploy gate (update-task-status.sh's PHASE 0.5, exit 6) in a cycle
# that does not happen to name that project again is structurally invisible to this self-heal
# mechanism forever. After the fix, the SAME function also sweeps specs/state.json system-wide
# for any non-terminal project whose own .return-meta.json carries deploy_pending:true,
# lock-gates each such swept candidate, and replays reconcile-task-status.sh for it -- with no
# new deploy-trigger call site and no change to the gate itself (every promotion attempt still
# passes through that unconditional, check-only gate, which simply re-refuses on a genuinely
# stale tree).
#
# Structural model: test-postflight-deploy-gate.sh (mktemp -d WORKDIR with an EXIT-trap cleanup,
# pass()/fail()/info() counters, set -uo pipefail (Class B), exit 0 all-pass / 1 any-fail /
# 2 environment error, source-store-first resolution for the file(s) under test, deploy-tree-
# first resolution for the unchanged dependency chain, and the build_source_and_extensions
# fabricated-source-repo idiom for freshness control).
#
# RESOLUTION ORDER for the library under test: source-store-first, with an environment-variable
# override (REDEPLOY_CHECKPOINT_LIB) that takes priority over both. The override is what makes
# the fail-before/pass-after demonstration repeatable without ever committing a red suite: point
# it at a pristine (pre-widening) copy of the library and re-run this same suite.
#
# ISOLATION CONTRACT: every case runs against a complete, isolated fixture repo built fresh
# under mktemp -d WORKDIR -- a real dependency chain copied in, a private specs/state.json and
# task directories, and a private .claude-extensions.json/source-repo pair standing in for the
# deploy-freshness comparison. A STUB git-commit-scoped.sh (logs argv, exits 0) replaces the
# real script so this suite never commits anything. The suite never touches the real specs/
# tree, real state.json, or the real .claude-extensions.json.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error.

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

DEPLOY_SCRIPTS_SRC="$REPO_ROOT/.claude/scripts"
SOURCE_STORE_SCRIPTS="$REPO_ROOT/agent-system/extensions/core/scripts"

# --- Resolution for the library under test: env override > mode=source-store ---
if [[ -n "${REDEPLOY_CHECKPOINT_LIB:-}" ]]; then
  LIB_UNDER_TEST="$REDEPLOY_CHECKPOINT_LIB"
else
  LIB_UNDER_TEST="$(common_test_resolve_subject "redeploy-checkpoint-lib.sh" "source-store" \
    "$DEPLOY_SCRIPTS_SRC/lib/redeploy-checkpoint-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/redeploy-checkpoint-lib.sh")" || exit 2
fi
if [[ ! -f "$LIB_UNDER_TEST" ]]; then
  echo "ERROR: redeploy-checkpoint-lib.sh not found at $LIB_UNDER_TEST" >&2
  exit 2
fi
common_test_declare_subject "$LIB_UNDER_TEST"

# --- mode=source-store resolution for reconcile-task-status.sh, update-task-status.sh, and
#     lib/deploy-freshness-lib.sh (the files this suite exercises but does not itself modify) ---
RECONCILE_SRC="$(common_test_resolve_subject "reconcile-task-status.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/reconcile-task-status.sh" "$SOURCE_STORE_SCRIPTS/reconcile-task-status.sh")" || exit 2
common_test_declare_subject "$RECONCILE_SRC"

UTS_SRC="$(common_test_resolve_subject "update-task-status.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/update-task-status.sh" "$SOURCE_STORE_SCRIPTS/update-task-status.sh")" || exit 2
common_test_declare_subject "$UTS_SRC"

FRESHNESS_LIB_SRC="$(common_test_resolve_subject "deploy-freshness-lib.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/deploy-freshness-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/deploy-freshness-lib.sh")" || exit 2
common_test_declare_subject "$FRESHNESS_LIB_SRC"

# --- Deploy-tree-first resolution (unchanged dependencies) ---
if [[ ! -d "$DEPLOY_SCRIPTS_SRC" ]]; then
  echo "ERROR: deployed scripts tree not found at $DEPLOY_SCRIPTS_SRC -- this suite needs a" >&2
  echo "       real deployed .claude/scripts/ tree to copy the unchanged dependency chain from." >&2
  exit 2
fi
REQUIRED_SCRIPTS=(state-write.sh task-lock.sh generate-todo.sh generate-task-order.sh
                   update-plan-status.sh update-phase-status.sh deploy-root-guard.sh)
for req in "${REQUIRED_SCRIPTS[@]}"; do
  if [[ ! -f "$DEPLOY_SCRIPTS_SRC/$req" ]]; then
    echo "ERROR: required deployed script missing: $DEPLOY_SCRIPTS_SRC/$req" >&2
    exit 2
  fi
done
REQUIRED_LIBS=(common.sh phase-heading-patterns.sh status-vocabulary.sh file-scope-overlap.sh task-lookup-lib.sh project-number-inuse.sh dependency-liveness-lib.sh)
for req in "${REQUIRED_LIBS[@]}"; do
  if [[ ! -f "$DEPLOY_SCRIPTS_SRC/lib/$req" ]]; then
    echo "ERROR: required deployed library missing: $DEPLOY_SCRIPTS_SRC/lib/$req" >&2
    exit 2
  fi
done

PASSED=0
FAILED=0

common_test_workdir_init

common_test_info "Library under test: $LIB_UNDER_TEST"
common_test_info "reconcile-task-status.sh (source-store-first, unmodified by this suite): $RECONCILE_SRC"
common_test_info "update-task-status.sh (source-store-first, unmodified by this suite): $UTS_SRC"

# ─── build_fixture_repo <root>: isolated repo shape ─────────────────────────────────────────
# .claude/scripts/ with: the real reconcile-task-status.sh + update-task-status.sh +
# deploy-freshness-lib.sh (source-store-first), the real unchanged dependency chain
# (deploy-tree-first), and a STUB git-commit-scoped.sh that logs argv and exits 0.
build_fixture_repo() {
  local root="$1"
  mkdir -p "$root/.claude/scripts/lib" "$root/specs"
  cp "$RECONCILE_SRC" "$root/.claude/scripts/reconcile-task-status.sh"
  chmod +x "$root/.claude/scripts/reconcile-task-status.sh"
  cp "$UTS_SRC" "$root/.claude/scripts/update-task-status.sh"
  chmod +x "$root/.claude/scripts/update-task-status.sh"
  # route-verdict-vocabulary.sh is a BRAND-NEW library a later authoring task added:
  # update-task-status.sh (the source-store copy just overlaid above) now sources it
  # UNCONDITIONALLY at startup, so every fixture using that override needs the library present
  # too, or update-task-status.sh fails closed with its "shared library not found" exit 5.
  cp "$SCRIPT_DIR/../lib/route-verdict-vocabulary.sh" "$root/.claude/scripts/lib/route-verdict-vocabulary.sh"
  cp "$FRESHNESS_LIB_SRC" "$root/.claude/scripts/lib/deploy-freshness-lib.sh"
  for f in "${REQUIRED_SCRIPTS[@]}"; do
    cp "$DEPLOY_SCRIPTS_SRC/$f" "$root/.claude/scripts/$f"
    chmod +x "$root/.claude/scripts/$f"
  done
  for f in "${REQUIRED_LIBS[@]}"; do
    cp "$DEPLOY_SCRIPTS_SRC/lib/$f" "$root/.claude/scripts/lib/$f"
  done
  # Stub: the suite must never commit. Logs argv (space-joined) to GIT_COMMIT_SCOPED_STUB_LOG
  # when set, one line per invocation; always exits 0.
  cat > "$root/.claude/scripts/git-commit-scoped.sh" << 'STUBEOF'
#!/usr/bin/env bash
if [ -n "${GIT_COMMIT_SCOPED_STUB_LOG:-}" ]; then
  printf '%s\n' "$*" >> "$GIT_COMMIT_SCOPED_STUB_LOG"
fi
exit 0
STUBEOF
  chmod +x "$root/.claude/scripts/git-commit-scoped.sh"
}

# ─── build_source_and_extensions <root>: fabricated .claude-extensions.json plus a throwaway
# source-store stand-in repo with a committed "core" extension subdirectory. Returns (via
# globals) the source repo and its HEAD after the initial commit. Identical idiom to
# test-postflight-deploy-gate.sh's own helper of the same name. ────────────────────────────
SRC_REPO=""
SRC_HEAD_V1=""
build_source_and_extensions() {
  local root="$1"
  SRC_REPO="$root/source-repo"
  mkdir -p "$SRC_REPO/agent-system/extensions/core/scripts"
  git init -q "$SRC_REPO"
  git -C "$SRC_REPO" config user.email "test@example.com"
  git -C "$SRC_REPO" config user.name "Test"
  echo "v1" > "$SRC_REPO/agent-system/extensions/core/scripts/foo.sh"
  git -C "$SRC_REPO" add agent-system/extensions/core/scripts/foo.sh
  git -C "$SRC_REPO" commit -q -m "initial"
  SRC_HEAD_V1="$(git -C "$SRC_REPO" log -1 --format=%H -- "$SRC_REPO/agent-system/extensions")"
  cat > "$root/.claude-extensions.json" << EOF
{"version":"1.0.0","extensions":{"core":{"version":"1.0.0","source_dir":"${SRC_REPO}/agent-system/extensions/core","source_git_head":"${SRC_HEAD_V1}"}}}
EOF
}

# ─── add_task_entry <tasks_json_var_name> <num> <name> <status>: appends one active_projects
# entry (JSON) to the named shell variable holding a JSON array. ────────────────────────────
add_task_entry() {
  local -n _ate_arr="$1"
  local num="$2" name="$3" status="$4"
  _ate_arr="$(jq -n -c --argjson prev "$_ate_arr" --argjson n "$num" --arg name "$name" --arg s "$status" \
    '$prev + [{project_number:$n, project_name:$name, status:$s, task_type:"meta", next_artifact_number:2}]')"
}

# ─── write_state_json <root> <tasks_json> ────────────────────────────────────────────────────
write_state_json() {
  local root="$1" tasks_json="$2"
  jq -n -c --argjson tasks "$tasks_json" '{next_project_number: 99, active_projects: $tasks}' \
    > "$root/specs/state.json"
}

# ─── build_task_dir <root> <num> <name> [deploy_pending] [modified_files_json]: builds a
# complete "implementing, ready to promote" project directory -- plans/01_*.md with its single
# phase COMPLETED, summaries/01_*-summary.md, .orchestrator-handoff.json status=implemented,
# and .return-meta.json. deploy_pending defaults to "true"; modified_files_json defaults to an
# array overlapping agent-system/extensions/core/**. ─────────────────────────────────────────
build_task_dir() {
  local root="$1" num="$2" name="$3" deploy_pending="${4:-true}" modified_files_json="${5:-[\"agent-system/extensions/core/scripts/foo.sh\"]}"
  local padded task_dir
  padded=$(printf "%03d" "$num")
  task_dir="$root/specs/${padded}_${name}"
  mkdir -p "$task_dir/plans" "$task_dir/summaries"
  cat > "$task_dir/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Project

- **Status**: [IMPLEMENTING]

## Implementation Phases

### Phase 1: Only phase [COMPLETED]
PLANEOF
  cat > "$task_dir/summaries/01_fixture-summary.md" << 'SUMEOF'
# Implementation Summary: Fixture Project

- **Status**: [COMPLETED]
SUMEOF
  cat > "$task_dir/.orchestrator-handoff.json" << 'HANDOFFEOF'
{"status": "implemented", "phases_completed": 1, "phases_total": 1, "summary": "fixture", "blockers": []}
HANDOFFEOF
  cat > "$task_dir/.return-meta.json" << EOF
{"status": "implemented", "deploy_pending": ${deploy_pending}, "modified_files": ${modified_files_json}}
EOF
}

# ─── build_noartifact_task_dir <root> <num> <name>: a project directory with NO plans/
# summaries at all -- the negative-control shape for the demotion-risk case (a status with
# nothing to promote or demote via this sweep). ──────────────────────────────────────────────
build_noartifact_task_dir() {
  local root="$1" num="$2" name="$3"
  local padded task_dir
  padded=$(printf "%03d" "$num")
  task_dir="$root/specs/${padded}_${name}"
  mkdir -p "$task_dir"
}

# ─── write_fresh_foreign_lock <root> <num> <name>: fabricates a .lock/holder.json with a
# heartbeat_at of right now, from a foreign session -- task-lock.sh check must report
# "held-fresh" (exit 1) against it. ──────────────────────────────────────────────────────────
write_fresh_foreign_lock() {
  local root="$1" num="$2" name="$3"
  local padded task_dir now_ts
  padded=$(printf "%03d" "$num")
  task_dir="$root/specs/${padded}_${name}"
  mkdir -p "$task_dir/.lock"
  now_ts="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  jq -n --arg sid "sess_foreign_fresh" --argjson tn "$num" --arg op "implement" \
    --arg at "$now_ts" --arg hb "$now_ts" --arg cmd "/orchestrate (multi-task)" \
    '{session_id:$sid, task_number:$tn, operation:$op, acquired_at:$at, heartbeat_at:$hb, command:$cmd, pid:null, pid_source:null}' \
    > "$task_dir/.lock/holder.json"
}

# ─── drive_pass <fixture_root> <project_numbers_json> <post_deploy_json> <cycle> <out_prefix>:
# runs run_post_deploy_reconcile_pass() in an isolated subshell against the fixture, supplying
# exactly the globals it closes over (dry_run, cycle_count, session_id, SCRIPT_DIR, STATE_FILE,
# PROJECT_ROOT, post_deploy_reconcile_json, the mt_* family over an in-memory mt_json, and
# task_lookup_dir sourced from the fixture's own lib/task-lookup-lib.sh). Writes stdout to
# <out_prefix>.out, stderr to <out_prefix>.err, and the final mt_json to <out_prefix>.mt.json. ──
drive_pass() {
  local fixture_root="$1" task_numbers_json="$2" post_deploy_json="$3" cyc="$4" out_prefix="$5"
  (
    SCRIPT_DIR="$fixture_root/.claude/scripts"
    # shellcheck disable=SC2034  # read by run_post_deploy_reconcile_pass after it is sourced
    # below -- a closed-over global invisible to single-file static analysis, not dead code.
    STATE_FILE="$fixture_root/specs/state.json"
    # shellcheck disable=SC2034  # closed-over global, see STATE_FILE above
    PROJECT_ROOT="$fixture_root"
    dry_run=false
    # shellcheck disable=SC2034  # closed-over global, see STATE_FILE above
    cycle_count="$cyc"
    # shellcheck disable=SC2034  # closed-over global, see STATE_FILE above
    session_id="sess_test_redeploy_checkpoint"
    # shellcheck disable=SC2034  # closed-over global, see STATE_FILE above
    post_deploy_reconcile_json="$post_deploy_json"
    mt_state_file="$fixture_root/.mt-state.json"
    mt_json="$(jq -n -c --argjson tn "$task_numbers_json" \
      '{task_numbers: $tn, completed_tasks: [], post_deploy_reconcile_notices: [], cycle_modified_files: ["placeholder"], failed_tasks: []}')"

    # shellcheck disable=SC2329  # invoked indirectly by run_post_deploy_reconcile_pass once
    # sourced below, not a dead function -- mirrors orchestrate-cycle-plan.sh's own mt_* family.
    mt_save() { [ "$dry_run" = "true" ] && return 0; printf '%s\n' "$mt_json" > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"; }
    # shellcheck disable=SC2329  # see mt_save above
    mt_get() { local argc="$#"; local filter="${!argc}"; echo "$mt_json" | jq -r "${@:1:$((argc-1))}" "$filter"; }
    # shellcheck disable=SC2329  # see mt_save above
    mt_get_json() { local argc="$#"; local filter="${!argc}"; echo "$mt_json" | jq -c "${@:1:$((argc-1))}" "$filter"; }
    # shellcheck disable=SC2329  # see mt_save above
    mt_set() { local argc="$#"; local filter="${!argc}"; mt_json=$(echo "$mt_json" | jq -c "${@:1:$((argc-1))}" "$filter"); }

    # shellcheck disable=SC1090,SC1091
    . "$fixture_root/.claude/scripts/lib/task-lookup-lib.sh"
    # shellcheck disable=SC1090
    . "$LIB_UNDER_TEST"

    run_post_deploy_reconcile_pass

    printf '%s\n' "$mt_json" > "${out_prefix}.mt.json"
  ) >"${out_prefix}.out" 2>"${out_prefix}.err"
}

task_status_in() { # <root> <num>
  jq -r --argjson n "$2" '.active_projects[] | select(.project_number == $n) | .status' "$1/specs/state.json" 2>/dev/null
}
deploy_pending_in() { # <root> <num> <name>
  local padded
  padded=$(printf "%03d" "$2")
  jq -r '.deploy_pending // false' "$1/specs/${padded}_$3/.return-meta.json" 2>/dev/null
}

# =====================================================================
# Case A (characterization -- must stay green both before and after the widening fix):
# in-batch candidate (post_deploy_reconcile_json=[1]), FRESH tree -> project 1 promoted to
# completed, a notice recorded, .completed_tasks contains 1.
# =====================================================================
common_test_info "=== Case A: in-batch candidate, FRESH tree -> promoted ==="
CASE_A_ROOT="$WORKDIR/caseA"
build_fixture_repo "$CASE_A_ROOT"
build_source_and_extensions "$CASE_A_ROOT"
build_task_dir "$CASE_A_ROOT" 1 "fixture_one"
TASKS_A='[]'
add_task_entry TASKS_A 1 "fixture_one" "implementing"
write_state_json "$CASE_A_ROOT" "$TASKS_A"

drive_pass "$CASE_A_ROOT" '[1]' '[1]' 1 "$WORKDIR/caseA_out"

a_status="$(task_status_in "$CASE_A_ROOT" 1)"
if [[ "$a_status" == "completed" ]]; then
  common_test_pass "Case A: in-batch candidate promoted to completed"
else
  common_test_fail "Case A: expected status 'completed' for project 1, got '$a_status' (see $WORKDIR/caseA_out.err)"
fi
if [[ -f "$WORKDIR/caseA_out.mt.json" ]] && jq -e '.completed_tasks == [1]' "$WORKDIR/caseA_out.mt.json" >/dev/null 2>&1; then
  common_test_pass "Case A: .completed_tasks contains the promoted project number"
else
  common_test_fail "Case A: .completed_tasks did not contain exactly [1] (see $WORKDIR/caseA_out.mt.json)"
fi
if [[ -f "$WORKDIR/caseA_out.mt.json" ]] && jq -e '.post_deploy_reconcile_notices | length >= 1' "$WORKDIR/caseA_out.mt.json" >/dev/null 2>&1; then
  common_test_pass "Case A: a post_deploy_reconcile_notices entry was recorded"
else
  common_test_fail "Case A: no post_deploy_reconcile_notices entry recorded (see $WORKDIR/caseA_out.mt.json)"
fi

# =====================================================================
# Pre-fix probe (NOT asserted -- this is the "fails before" evidence for the fail-before/
# pass-after demonstration, captured via info() so it is visible in the dispatch log
# regardless of which library (pristine or widened) this run happens to be exercising):
# out-of-batch candidate (post_deploy_reconcile_json=[], .task_numbers=[1], project 2
# deploy-pending, FRESH tree) -> against the UNMODIFIED library, project 2's status and
# deploy_pending marker are both expected to remain unchanged (structurally invisible to the
# invocation-scoped loop). A later addition to this suite turns this into assertions.
# =====================================================================
common_test_info "=== Pre-fix probe: out-of-batch candidate, FRESH tree (not asserted here) ==="
PROBE_ROOT="$WORKDIR/probe"
build_fixture_repo "$PROBE_ROOT"
build_source_and_extensions "$PROBE_ROOT"
build_task_dir "$PROBE_ROOT" 2 "fixture_two"
TASKS_PROBE='[]'
add_task_entry TASKS_PROBE 1 "fixture_one" "implementing"
add_task_entry TASKS_PROBE 2 "fixture_two" "implementing"
write_state_json "$PROBE_ROOT" "$TASKS_PROBE"

drive_pass "$PROBE_ROOT" '[1]' '[]' 1 "$WORKDIR/probe_out"

probe_status="$(task_status_in "$PROBE_ROOT" 2)"
probe_dp="$(deploy_pending_in "$PROBE_ROOT" 2 "fixture_two")"
common_test_info "Pre-fix probe result: project 2 status='${probe_status}' deploy_pending='${probe_dp}' (candidate set was post_deploy_reconcile_json=[] -- project 2 was never a member, so the unmodified library has no code path that can reach it)"
common_test_info "Pre-fix probe verbatim stderr:"
while IFS= read -r line; do common_test_info "    $line"; done < "$WORKDIR/probe_out.err" 2>/dev/null

# =====================================================================
# Case B / Case E (acceptance #2 assertions, plus reporting-scope assertions over the SAME
# run): a batch of one in-batch candidate (project 1) and one out-of-batch, swept candidate
# (project 2, deploy-pending, FRESH tree, never named by .task_numbers) -> project 1 promotes
# as an ordinary batch member (scope "batch", lands in .completed_tasks), project 2 promotes
# via the system-wide sweep (scope "swept", does NOT land in .completed_tasks), and both
# appear in .post_deploy_reconcile_notices with their correct scope tags.
# =====================================================================
common_test_info "=== Case B / Case E: out-of-batch candidate promoted; reporting scope correct ==="
CASE_B_ROOT="$WORKDIR/caseB"
build_fixture_repo "$CASE_B_ROOT"
build_source_and_extensions "$CASE_B_ROOT"
build_task_dir "$CASE_B_ROOT" 1 "fixture_one"
build_task_dir "$CASE_B_ROOT" 2 "fixture_two"
TASKS_B='[]'
add_task_entry TASKS_B 1 "fixture_one" "implementing"
add_task_entry TASKS_B 2 "fixture_two" "implementing"
write_state_json "$CASE_B_ROOT" "$TASKS_B"

drive_pass "$CASE_B_ROOT" '[1]' '[1]' 1 "$WORKDIR/caseB_out"

b_status_2="$(task_status_in "$CASE_B_ROOT" 2)"
b_dp_2="$(deploy_pending_in "$CASE_B_ROOT" 2 "fixture_two")"
if [[ "$b_status_2" == "completed" ]]; then
  common_test_pass "Case B: out-of-batch (swept) candidate promoted to completed"
else
  common_test_fail "Case B: expected status 'completed' for swept project 2, got '$b_status_2' (see $WORKDIR/caseB_out.err)"
fi
if [[ "$b_dp_2" == "false" ]]; then
  common_test_pass "Case B: swept project 2's deploy_pending marker was cleared"
else
  common_test_fail "Case B: expected deploy_pending=false for swept project 2, got '$b_dp_2'"
fi
if jq -e '.post_deploy_reconcile_notices | any(.task == 2 and .outcome == "promoted" and .scope == "swept")' "$WORKDIR/caseB_out.mt.json" >/dev/null 2>&1; then
  common_test_pass "Case B: a notice with scope='swept' was recorded for the promoted swept candidate"
else
  common_test_fail "Case B: no scope='swept' promoted notice found for project 2 (see $WORKDIR/caseB_out.mt.json)"
fi
if jq -e '.completed_tasks == [1]' "$WORKDIR/caseB_out.mt.json" >/dev/null 2>&1; then
  common_test_pass "Case E: .completed_tasks contains only the in-batch promotion (project 1), not the swept one"
else
  common_test_fail "Case E: expected .completed_tasks == [1], got $(jq -c '.completed_tasks' "$WORKDIR/caseB_out.mt.json" 2>/dev/null)"
fi
if jq -e '.post_deploy_reconcile_notices | any(.task == 1 and .scope == "batch")' "$WORKDIR/caseB_out.mt.json" >/dev/null 2>&1; then
  common_test_pass "Case E: project 1's notice carries scope='batch'"
else
  common_test_fail "Case E: no scope='batch' notice found for project 1 (see $WORKDIR/caseB_out.mt.json)"
fi

# =====================================================================
# Case C (acceptance #4, the no-weakening proof against the WIDENED path): a single
# out-of-batch, swept candidate (project 2) on a tree whose recorded source_git_head is
# deliberately left behind after a further source-repo commit -- STALE. The sweep attempts
# the candidate exactly as Case B does, but update-task-status.sh's PHASE 0.5 gate refuses
# with exit 6: the fixture's state.json status must be byte-identical to before the run,
# deploy_pending must remain true, and the notice outcome must be "refused".
# =====================================================================
common_test_info "=== Case C: out-of-batch candidate, STALE tree -> refused, nothing changes ==="
CASE_C_ROOT="$WORKDIR/caseC"
build_fixture_repo "$CASE_C_ROOT"
build_source_and_extensions "$CASE_C_ROOT"
build_task_dir "$CASE_C_ROOT" 2 "fixture_two"
TASKS_C='[]'
add_task_entry TASKS_C 2 "fixture_two" "implementing"
write_state_json "$CASE_C_ROOT" "$TASKS_C"
# Advance the source repo without updating the recorded head -> stale (mirrors
# test-postflight-deploy-gate.sh's own Case 1 idiom).
echo "v2" > "$SRC_REPO/agent-system/extensions/core/scripts/foo.sh"
git -C "$SRC_REPO" add agent-system/extensions/core/scripts/foo.sh
git -C "$SRC_REPO" commit -q -m "v2"

c_status_before="$(task_status_in "$CASE_C_ROOT" 2)"

drive_pass "$CASE_C_ROOT" '[]' '[]' 1 "$WORKDIR/caseC_out"

c_status_after="$(task_status_in "$CASE_C_ROOT" 2)"
c_dp_after="$(deploy_pending_in "$CASE_C_ROOT" 2 "fixture_two")"
# Status (not whole-file byte identity) is the acceptance-#4 contract: reconcile-task-status.sh
# unconditionally link_artifact()s the summary into state.json's .artifacts BEFORE attempting
# the postflight promotion that the stale tree then refuses (pre-existing, unmodified behavior
# -- see reconcile-task-status.sh's `implementing` branch), so the whole file is not expected to
# stay byte-identical. The STATUS transition -- the actual thing the completion-deploy gate
# exists to refuse -- is. This mirrors test-postflight-deploy-gate.sh's own Case 1, which checks
# only `before_status == after_status`, never whole-file identity.
if [[ "$c_status_after" == "$c_status_before" && "$c_status_after" == "implementing" ]]; then
  common_test_pass "Case C: stale tree leaves project 2's status unchanged (implementing) -- no completion transition occurred"
else
  common_test_fail "Case C: expected status unchanged at 'implementing', before='$c_status_before' after='$c_status_after'"
fi
if [[ "$c_dp_after" == "true" ]]; then
  common_test_pass "Case C: deploy_pending remains true on project 2's .return-meta.json (not cleared)"
else
  common_test_fail "Case C: expected deploy_pending=true (unchanged), got '$c_dp_after'"
fi
if jq -e '.post_deploy_reconcile_notices | any(.task == 2 and .outcome == "refused" and .exit_code == 6)' "$WORKDIR/caseC_out.mt.json" >/dev/null 2>&1; then
  common_test_pass "Case C: a notice recorded outcome='refused' with exit_code=6 for project 2"
else
  common_test_fail "Case C: expected a refused/exit_code=6 notice for project 2 (see $WORKDIR/caseC_out.mt.json)"
fi

# =====================================================================
# Case D (lock guard): a swept candidate (project 2) whose task directory carries a FRESH
# .lock/holder.json from a foreign session -> skipped before any reconcile attempt is made;
# no notice recorded at all for it, status and deploy_pending both unchanged.
# =====================================================================
common_test_info "=== Case D: swept candidate under a fresh foreign lock -> skipped ==="
CASE_D_ROOT="$WORKDIR/caseD"
build_fixture_repo "$CASE_D_ROOT"
build_source_and_extensions "$CASE_D_ROOT"
build_task_dir "$CASE_D_ROOT" 2 "fixture_two"
TASKS_D='[]'
add_task_entry TASKS_D 2 "fixture_two" "implementing"
write_state_json "$CASE_D_ROOT" "$TASKS_D"
write_fresh_foreign_lock "$CASE_D_ROOT" 2 "fixture_two"

drive_pass "$CASE_D_ROOT" '[]' '[]' 1 "$WORKDIR/caseD_out"

d_status="$(task_status_in "$CASE_D_ROOT" 2)"
d_dp="$(deploy_pending_in "$CASE_D_ROOT" 2 "fixture_two")"
if [[ "$d_status" == "implementing" ]]; then
  common_test_pass "Case D: locked swept candidate's status is left unchanged"
else
  common_test_fail "Case D: expected status unchanged at 'implementing', got '$d_status'"
fi
if [[ "$d_dp" == "true" ]]; then
  common_test_pass "Case D: locked swept candidate's deploy_pending marker is left unchanged"
else
  common_test_fail "Case D: expected deploy_pending=true (unchanged), got '$d_dp'"
fi
if jq -e '[.post_deploy_reconcile_notices[] | select(.task == 2)] | length == 0' "$WORKDIR/caseD_out.mt.json" >/dev/null 2>&1; then
  common_test_pass "Case D: no post_deploy_reconcile_notices entry was recorded for the locked candidate"
else
  common_test_fail "Case D: an unexpected notice entry was recorded for the locked candidate (see $WORKDIR/caseD_out.mt.json)"
fi
d_expect_num=2
if grep -q "skipping system-wide-swept candidate task #${d_expect_num}" "$WORKDIR/caseD_out.err"; then
  common_test_pass "Case D: the named lock-skip stderr line fired"
else
  common_test_fail "Case D: expected lock-skip stderr line not found (see $WORKDIR/caseD_out.err)"
fi

# =====================================================================
# Case F (negative control, the demotion risk): a 'researching' project with NO artifact
# present in the fixture state.json. The sweep's own predicate (status in
# {implementing, partial}) structurally excludes it, so it can never become a candidate at
# all -- proving the widened sweep cannot reach reconcile-task-status.sh's demotion path.
# =====================================================================
common_test_info "=== Case F: negative control -- researching, no artifact -> never a candidate ==="
CASE_F_ROOT="$WORKDIR/caseF"
build_fixture_repo "$CASE_F_ROOT"
build_source_and_extensions "$CASE_F_ROOT"
build_noartifact_task_dir "$CASE_F_ROOT" 3 "fixture_three"
TASKS_F='[]'
add_task_entry TASKS_F 3 "fixture_three" "researching"
write_state_json "$CASE_F_ROOT" "$TASKS_F"

drive_pass "$CASE_F_ROOT" '[]' '[]' 1 "$WORKDIR/caseF_out"

f_status="$(task_status_in "$CASE_F_ROOT" 3)"
if [[ "$f_status" == "researching" ]]; then
  common_test_pass "Case F: a researching project with no artifact is never swept (status unchanged)"
else
  common_test_fail "Case F: expected status unchanged at 'researching', got '$f_status'"
fi
if jq -e '[.post_deploy_reconcile_notices[] | select(.task == 3)] | length == 0' "$WORKDIR/caseF_out.mt.json" >/dev/null 2>&1; then
  common_test_pass "Case F: no post_deploy_reconcile_notices entry was recorded for the researching project"
else
  common_test_fail "Case F: an unexpected notice entry was recorded for the researching project (see $WORKDIR/caseF_out.mt.json)"
fi

# =====================================================================
# Case G (the Class 1 widening this suite exists to pin): an in-batch candidate (project 1)
# whose task directory carries a `.return-meta.json`, a `plans/01_*.md`, AND an `issues.jsonl`
# -> the git-commit-scoped.sh stub's logged argv for the promotion commit names all three
# task-directory paths explicitly, alongside the pre-existing $STATE_FILE/TODO.md pair.
# =====================================================================
common_test_info "=== Case G: in-batch candidate with .return-meta.json + plan + issues.jsonl -> all three named in the commit pathspec ==="
CASE_G_ROOT="$WORKDIR/caseG"
build_fixture_repo "$CASE_G_ROOT"
build_source_and_extensions "$CASE_G_ROOT"
build_task_dir "$CASE_G_ROOT" 1 "fixture_one"
echo '{"ts":"2026-01-01T00:00:00Z"}' > "$CASE_G_ROOT/specs/001_fixture_one/issues.jsonl"
TASKS_G='[]'
add_task_entry TASKS_G 1 "fixture_one" "implementing"
write_state_json "$CASE_G_ROOT" "$TASKS_G"

export GIT_COMMIT_SCOPED_STUB_LOG="$WORKDIR/caseG_stub.log"
drive_pass "$CASE_G_ROOT" '[1]' '[1]' 1 "$WORKDIR/caseG_out"
unset GIT_COMMIT_SCOPED_STUB_LOG

g_status="$(task_status_in "$CASE_G_ROOT" 1)"
if [[ "$g_status" == "completed" ]]; then
  common_test_pass "Case G: in-batch candidate promoted to completed"
else
  common_test_fail "Case G: expected status 'completed' for project 1, got '$g_status' (see $WORKDIR/caseG_out.err)"
fi
if [[ -f "$WORKDIR/caseG_stub.log" ]] && grep -q "specs/001_fixture_one/.return-meta.json" "$WORKDIR/caseG_stub.log"; then
  common_test_pass "Case G: the commit pathspec names the task's .return-meta.json"
else
  common_test_fail "Case G: expected .return-meta.json in the logged commit pathspec (see $WORKDIR/caseG_stub.log)"
fi
if [[ -f "$WORKDIR/caseG_stub.log" ]] && grep -q "specs/001_fixture_one/plans/01_fixture-plan.md" "$WORKDIR/caseG_stub.log"; then
  common_test_pass "Case G: the commit pathspec names the task's plan file"
else
  common_test_fail "Case G: expected plans/01_fixture-plan.md in the logged commit pathspec (see $WORKDIR/caseG_stub.log)"
fi
if [[ -f "$WORKDIR/caseG_stub.log" ]] && grep -q "specs/001_fixture_one/issues.jsonl" "$WORKDIR/caseG_stub.log"; then
  common_test_pass "Case G: the commit pathspec names the task's issues.jsonl"
else
  common_test_fail "Case G: expected issues.jsonl in the logged commit pathspec (see $WORKDIR/caseG_stub.log)"
fi
if [[ -f "$WORKDIR/caseG_stub.log" ]] && grep -q "specs/state.json" "$WORKDIR/caseG_stub.log" && grep -q "TODO.md" "$WORKDIR/caseG_stub.log"; then
  common_test_pass "Case G: the commit pathspec still names \$STATE_FILE and TODO.md"
else
  common_test_fail "Case G: expected state.json and TODO.md in the logged commit pathspec (see $WORKDIR/caseG_stub.log)"
fi

# =====================================================================
# Case H (the file-absent degradation, issues.jsonl side): an in-batch candidate (project 1)
# whose task directory has a `.return-meta.json` and a `plans/01_*.md` but NO `issues.jsonl`
# -> the logged commit pathspec names the first two but never a nonexistent issues.jsonl path.
# A totally absent PLAN file is a separate, pre-existing fatal path (update-task-status.sh's
# postflight-implement plan-file write exits 3, "retryable", when no plans/*.md exists at all --
# unrelated to this widening and out of this phase's scope), so that combination is not
# exercised through this full-stack path; the plan-file-absent degradation is proven at the
# unit level instead (the pathspec builder's `find ... -print -quit` naturally yields nothing
# to append when plans/ does not exist, exactly as it does here for issues.jsonl).
# =====================================================================
common_test_info "=== Case H: in-batch candidate with .return-meta.json + plan but NO issues.jsonl -> issues.jsonl never named ==="
CASE_H_ROOT="$WORKDIR/caseH"
build_fixture_repo "$CASE_H_ROOT"
build_source_and_extensions "$CASE_H_ROOT"
build_task_dir "$CASE_H_ROOT" 1 "fixture_one"
TASKS_H='[]'
add_task_entry TASKS_H 1 "fixture_one" "implementing"
write_state_json "$CASE_H_ROOT" "$TASKS_H"

export GIT_COMMIT_SCOPED_STUB_LOG="$WORKDIR/caseH_stub.log"
drive_pass "$CASE_H_ROOT" '[1]' '[1]' 1 "$WORKDIR/caseH_out"
unset GIT_COMMIT_SCOPED_STUB_LOG

h_status="$(task_status_in "$CASE_H_ROOT" 1)"
if [[ "$h_status" == "completed" ]]; then
  common_test_pass "Case H: in-batch candidate promoted to completed"
else
  common_test_fail "Case H: expected status 'completed' for project 1, got '$h_status' (see $WORKDIR/caseH_out.err)"
fi
if [[ -f "$WORKDIR/caseH_stub.log" ]] && grep -q "specs/001_fixture_one/.return-meta.json" "$WORKDIR/caseH_stub.log"; then
  common_test_pass "Case H: the commit pathspec still names the task's .return-meta.json"
else
  common_test_fail "Case H: expected .return-meta.json in the logged commit pathspec (see $WORKDIR/caseH_stub.log)"
fi
if [[ -f "$WORKDIR/caseH_stub.log" ]] && grep -q "plans/01_fixture-plan.md" "$WORKDIR/caseH_stub.log"; then
  common_test_pass "Case H: the commit pathspec still names the task's plan file"
else
  common_test_fail "Case H: expected plans/01_fixture-plan.md in the logged commit pathspec (see $WORKDIR/caseH_stub.log)"
fi
if [[ -f "$WORKDIR/caseH_stub.log" ]] && grep -q "issues.jsonl" "$WORKDIR/caseH_stub.log"; then
  common_test_fail "Case H: a nonexistent issues.jsonl path leaked into the commit pathspec (see $WORKDIR/caseH_stub.log)"
else
  common_test_pass "Case H: no issues.jsonl path was passed through for a task with no issues.jsonl"
fi

echo ""
echo "Results: ${PASSED} passed, ${FAILED} failed"

if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0

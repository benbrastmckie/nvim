#!/usr/bin/env bash
# test-skill-base-lifecycle.sh - Fixture-driven regression suite for scripts/skill-base.sh's
# highest-blast-radius state-mutating lifecycle functions: skill_preflight_update,
# skill_postflight_update, skill_gate_completion_claim, skill_link_artifacts, skill_cleanup,
# skill_propagate_completion_summary.
#
# Of skill-base.sh's 17 top-level functions, only skill_corroborate_phase_counts had dedicated
# coverage prior to this suite (see test-corroborate-phase-counts.sh). This suite closes the
# largest remaining gap by covering the six functions named above; the other 10 remain
# uncovered residuals (see this suite's own header note below and the summary artifact this
# suite's authoring plan produces).
#
# Structural model: test-corroborate-phase-counts.sh (mktemp -d workdir with an EXIT-trap
# cleanup, deploy-tree-first / source-store-fallback candidate resolution, sourced -- not
# subprocessed -- skill-base.sh itself, pass()/fail()/info() helpers with integer counters, exit
# 0 all-pass / 1 any-fail / 2 environment error).
#
# ISOLATION CONTRACT (never touches the real specs/ tree, real state.json, or real task locks):
#   skill_gate_completion_claim and skill_cleanup are pure-logic/pure-filesystem functions tested
#   directly against a mktemp -d WORKDIR.
#   skill_link_artifacts is tested via a SKILL_REPO_ROOT override pointing at an isolated
#   mktemp -d fixture repo (skill_link_artifacts and skill_propagate_completion_summary route
#   every write through "${SKILL_REPO_ROOT}/.claude/scripts/state-write.sh" -- a
#   SKILL_REPO_ROOT-qualified path, not a bare relative one -- exactly the override this suite
#   relies on).
#   skill_preflight_update and skill_postflight_update hardcode the bare relative path
#   `.claude/scripts/update-task-status.sh` (NOT SKILL_REPO_ROOT-qualified, matching every real
#   SKILL.md call site's assumption that cwd == repo root under a live deploy). This suite
#   therefore builds a full isolated fixture repo under WORKDIR (a real .claude/scripts/ tree
#   copied from the deployed tree, plus a private specs/state.json and task directory) and `cd`s
#   into it before exercising those two functions, so the relative path resolves into the
#   fixture -- never into the real repo's .claude/ or specs/.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (a
# required library/script was not found at any candidate path).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
# REPO_ROOT resolution must work from BOTH invocation sites this suite supports: the
# source-store copy (agent-system/extensions/core/scripts/tests/) and the deployed copy
# (.claude/scripts/tests/), which sit at different depths below the repo root. A single
# fixed levels-up count cannot be correct for both depths at once, so resolve via the git
# worktree root first (depth-independent) and only fall back to the fixed-depth guess
# (matching the source-store depth) when SCRIPT_DIR is not inside a git work tree.
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

SKILL_BASE="$(common_test_resolve_subject "skill-base.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/skill-base.sh" \
  "$SCRIPT_DIR/../skill-base.sh")" || exit 2
common_test_declare_subject "$SKILL_BASE"

DEPLOY_SCRIPTS_SRC="$REPO_ROOT/.claude/scripts"
if [[ ! -d "$DEPLOY_SCRIPTS_SRC" ]]; then
  echo "ERROR: deployed scripts tree not found at $DEPLOY_SCRIPTS_SRC -- this suite needs a" >&2
  echo "       real deployed .claude/scripts/ tree to copy update-task-status.sh's dependency" >&2
  echo "       chain (state-write.sh, task-lock.sh, deploy-root-guard.sh, update-plan-status.sh," >&2
  echo "       update-phase-status.sh, lib/*.sh) from." >&2
  exit 2
fi
for req in update-task-status.sh state-write.sh task-lock.sh generate-todo.sh deploy-root-guard.sh \
           update-plan-status.sh update-phase-status.sh; do
  if [[ ! -f "$DEPLOY_SCRIPTS_SRC/$req" ]]; then
    echo "ERROR: required deployed script missing: $DEPLOY_SCRIPTS_SRC/$req" >&2
    exit 2
  fi
done

# shellcheck disable=SC1090
. "$SKILL_BASE"

# ─── Harness sanity check: the task_dir_override (_task_dir) parameter added to
# skill_postflight_update must be present in the SKILL_BASE actually sourced above, or the
# exit-6 deploy-pending annotation cases in Group 4 below would silently exercise stale code and
# either report a misleading [FAIL] or fail in a confusing "command not found" way. This runs
# first, before any case executes, and exits 2 (environment error) rather than emitting a [FAIL]
# line -- matching this suite's own exit-2 convention for "a required library/script was not
# found." A stale deployed copy names its own path so the failure is actionable, not a bare
# "command not found". ───────────────────────────────────────────────────────────────────────
if ! grep -q '_task_dir' "$SKILL_BASE"; then
  echo "ERROR: sourced skill-base.sh ($SKILL_BASE) does not contain the task_dir_override" >&2
  echo "       change (grep for '_task_dir' found nothing) -- this is a STALE copy that" >&2
  echo "       predates that change. The exit-6 deploy-pending annotation cases in Group 4" >&2
  echo "       below cannot produce meaningful evidence against a stale copy. Re-deploy, or" >&2
  echo "       run the dedicated source-store harness instead (see the implementation plan's" >&2
  echo "       Phase 4 'Verification under a stale deploy' section)." >&2
  exit 2
fi
if ! declare -F skill_postflight_update >/dev/null 2>&1; then
  echo "ERROR: skill_postflight_update is not a defined function after sourcing $SKILL_BASE" >&2
  exit 2
fi

PASSED=0
FAILED=0


common_test_workdir_init

ORIG_PWD="$(pwd)"

# Baseline of the real specs/ tree, captured BEFORE any group runs. The contamination guard at
# the end of this suite compares against this baseline (a delta check), not against an assumed
# "must be empty" absolute state -- the real specs/ tree is routinely non-clean during a live
# session (this suite's own dispatch writes real progress/handoff/events.jsonl entries as a side
# effect of ordinary hook-driven event logging on every real tool call), so an absolute
# emptiness check would false-positive on that ambient, pre-existing dirt.
BASELINE_SPECS_STATUS="$(cd "$REPO_ROOT" && git status --short specs/ 2>/dev/null)"

# ─── build_fixture_repo: a full isolated repo shape under $1, real deployed scripts copied in ──
build_fixture_repo() {
  local root="$1"
  mkdir -p "$root/.claude/scripts/lib" "$root/specs"
  # update-plan-status.sh and update-phase-status.sh are required for Group 4's implement-target
  # case below to reach update_plan_file()'s plan-file logic at all -- without them,
  # update-task-status.sh's plan_script executability check early-returns with "not found or not
  # executable" and the case would pass vacuously even if a per-phase marker defect were present.
  # plan-file-scope-harvest.sh is required for the Group 4a plan-postflight file_scope harvest
  # cases below -- skill_postflight_update's plan branch calls it via the same hardcoded bare
  # relative path (`.claude/scripts/plan-file-scope-harvest.sh`) noted in this function's own
  # header comment, so without a copy here that branch would silently no-op (harvester not found)
  # rather than genuinely exercising the harvest.
  for f in update-task-status.sh state-write.sh task-lock.sh generate-todo.sh deploy-root-guard.sh \
           update-plan-status.sh update-phase-status.sh plan-file-scope-harvest.sh; do
    cp "$DEPLOY_SCRIPTS_SRC/$f" "$root/.claude/scripts/$f"
    chmod +x "$root/.claude/scripts/$f"
  done
  cp "$DEPLOY_SCRIPTS_SRC"/lib/*.sh "$root/.claude/scripts/lib/" 2>/dev/null || true
  cat > "$root/specs/state.json" << 'EOF'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "fixture_task",
      "status": "researched",
      "task_type": "general",
      "next_artifact_number": 1
    }
  ]
}
EOF
}

# ─── build_deploy_gate_source_repo <root>: fabricated .claude-extensions.json plus a throwaway
# source-store stand-in repo with a committed "core" extension subdirectory, advanced past its
# recorded head so update-task-status.sh's deploy-freshness comparison reports STALE for the
# "core" extension. Adapted from test-postflight-deploy-gate.sh's build_source_and_extensions
# helper (pattern source only -- that file is neither modified nor sourced here; the technique
# is reimplemented locally, scoped to Group 4's exit-6 cases below). ───────────────────────────
build_deploy_gate_source_repo() {
  local root="$1"
  local src_repo="$root/source-repo"
  mkdir -p "$src_repo/agent-system/extensions/core/scripts"
  git init -q "$src_repo"
  git -C "$src_repo" config user.email "test@example.com"
  git -C "$src_repo" config user.name "Test"
  echo "v1" > "$src_repo/agent-system/extensions/core/scripts/foo.sh"
  git -C "$src_repo" add agent-system/extensions/core/scripts/foo.sh
  git -C "$src_repo" commit -q -m "initial"
  local head_v1
  head_v1="$(git -C "$src_repo" log -1 --format=%H -- agent-system/extensions)"
  cat > "$root/.claude-extensions.json" << EOF
{"version":"1.0.0","extensions":{"core":{"version":"1.0.0","source_dir":"${src_repo}/agent-system/extensions/core","source_git_head":"${head_v1}"}}}
EOF
  # Advance the source repo without updating the recorded head -> STALE.
  echo "v2" > "$src_repo/agent-system/extensions/core/scripts/foo.sh"
  git -C "$src_repo" add agent-system/extensions/core/scripts/foo.sh
  git -C "$src_repo" commit -q -m "v2"
}

# ─── write_deploy_gate_return_meta <root>: a .return-meta.json whose modified_files overlaps
# agent-system/extensions/**, so the completion-deploy gate's overlap+STALE predicate fires. ───
write_deploy_gate_return_meta() {
  local root="$1"
  # build_fixture_repo above creates only specs/state.json, not a task directory (unlike
  # build_source_and_extensions's caller, test-postflight-deploy-gate.sh's build_fixture_repo,
  # which pre-creates specs/001_fixture_task/plans/). Create it here before writing into it.
  mkdir -p "$root/specs/001_fixture_task"
  cat > "$root/specs/001_fixture_task/.return-meta.json" << 'EOF'
{"status": "implemented", "modified_files": ["agent-system/extensions/core/scripts/foo.sh"]}
EOF
}

# =====================================================================
# Group 1: skill_gate_completion_claim -- pure logic, no I/O. All three cases plus the
# non-integer-input sanitization guard.
# =====================================================================
common_test_info "=== skill_gate_completion_claim ==="

if skill_gate_completion_claim 900 3 3 "absent" "[test]" 2>/tmp/sgcc-out.$$; then
  common_test_pass "Case 2: phases_completed >= phases_total (3/3) -> ALLOW (return 0)"
else
  common_test_fail "Case 2: phases_completed >= phases_total (3/3) -> expected ALLOW, got REFUSE"
fi
rm -f /tmp/sgcc-out.$$

if skill_gate_completion_claim 901 2 3 "absent" "[test]" 2>/dev/null; then
  common_test_fail "Case 1: phases_completed < phases_total (2/3) -> expected REFUSE, got ALLOW"
else
  common_test_pass "Case 1: phases_completed < phases_total (2/3) -> REFUSE (return 1)"
fi

if skill_gate_completion_claim 902 0 0 "true" "[test]" 2>/dev/null; then
  common_test_pass "Case 3 corroborated: phases_total=0, plan_markers_verified=true -> ALLOW (return 0)"
else
  common_test_fail "Case 3 corroborated: phases_total=0, plan_markers_verified=true -> expected ALLOW, got REFUSE"
fi

if skill_gate_completion_claim 903 0 0 "false" "[test]" 2>/dev/null; then
  common_test_fail "Case 3 uncorroborated: phases_total=0, plan_markers_verified=false -> expected REFUSE, got ALLOW"
else
  common_test_pass "Case 3 uncorroborated: phases_total=0, plan_markers_verified=false -> REFUSE (return 1)"
fi

# Failing-input case: non-integer phases_completed/phases_total must sanitize to 0 (fail closed
# to Case 3), never crash the -ge/-gt arithmetic under set -e.
if skill_gate_completion_claim 904 "not-a-number" "also-not-a-number" "false" "[test]" 2>/dev/null; then
  common_test_fail "Non-integer inputs sanitize to 0/0, plan_markers_verified=false -> expected REFUSE, got ALLOW"
else
  common_test_pass "Non-integer inputs sanitize to 0/0 (fail closed to Case 3) without an arithmetic crash"
fi

# =====================================================================
# Group 2: skill_cleanup -- removes .postflight-pending and .postflight-loop-guard only; must not
# error when they are already absent (the || true guard's own contract). Per skill_cleanup()'s
# own header comment in skill-base.sh (the contract narrowed by commit 75ec7bfa6):
#   "Removes .postflight-pending and .postflight-loop-guard only. .return-meta.json is NOT
#   removed here: ... Ownership of .return-meta.json's deletion belongs to the calling command's
#   own last step that consumes it."
# A positive control below asserts .return-meta.json survives, so a future re-narrowing or
# re-widening of this contract surfaces here immediately instead of silently drifting.
# =====================================================================
common_test_info "=== skill_cleanup ==="

CLEANUP_TASK_DIR="$WORKDIR/specs/002_cleanup_fixture"
mkdir -p "$CLEANUP_TASK_DIR"
touch "$CLEANUP_TASK_DIR/.postflight-pending" \
      "$CLEANUP_TASK_DIR/.postflight-loop-guard" \
      "$CLEANUP_TASK_DIR/.return-meta.json"
( cd "$WORKDIR" && skill_cleanup "002" "cleanup_fixture" )
if [[ ! -f "$CLEANUP_TASK_DIR/.postflight-pending" ]] && \
   [[ ! -f "$CLEANUP_TASK_DIR/.postflight-loop-guard" ]]; then
  common_test_pass "skill_cleanup removes both lifecycle temp files (.postflight-pending, .postflight-loop-guard)"
else
  common_test_fail "skill_cleanup left at least one lifecycle temp file behind"
fi

# Positive control: .return-meta.json is NOT deleted by skill_cleanup -- ownership of its
# deletion belongs to the calling command's own last step (see the quoted contract above).
if [[ -f "$CLEANUP_TASK_DIR/.return-meta.json" ]]; then
  common_test_pass "Positive control: skill_cleanup does not delete .return-meta.json (ownership stays with the caller)"
else
  common_test_fail "Positive control: .return-meta.json was deleted by skill_cleanup -- contract regression"
fi

# Failing/degenerate-input case: calling again on an already-clean directory must not error
# (rm -f ... || true is exactly this contract).
if ( cd "$WORKDIR" && skill_cleanup "002" "cleanup_fixture" ); then
  common_test_pass "skill_cleanup on an already-clean directory is a silent no-op (no error)"
else
  common_test_fail "skill_cleanup on an already-clean directory unexpectedly returned nonzero"
fi

# =====================================================================
# Group 2a: skill_lifecycle_notify -- regression coverage for the empty-status loud-failure guard
# (a real defect: 12 call sites once passed an undefined $STATE_STATUS, which bash silently
# expands to "", and skill_lifecycle_notify forwarded that empty string to lifecycle-notify.sh's
# own silent no-op branch -- six-plus weeks of every lifecycle TTS/tab-color announcement
# vanishing with zero observable trace). The guard below must be loud (stderr warning) and MUST
# NOT change skill_lifecycle_notify's never-blocking, always-returns-0 contract. Hardcodes the
# bare relative path ".claude/scripts/lifecycle-notify.sh", matching skill_preflight_update's own
# real-cwd assumption above -- isolated via a `cd` into a fixture dir, never touching the real
# repo's .claude/.
# =====================================================================
common_test_info "=== skill_lifecycle_notify ==="

LIFECYCLE_FIXTURE_DIR="$WORKDIR/lifecycle_fixture"
mkdir -p "$LIFECYCLE_FIXTURE_DIR/.claude/scripts"

# Empty-status case: must warn on stderr, must NOT invoke the notify script, and must still
# return 0 (never-blocking contract preserved).
LIFECYCLE_EMPTY_MARKER="$LIFECYCLE_FIXTURE_DIR/empty-invoked.marker"
cat > "$LIFECYCLE_FIXTURE_DIR/.claude/scripts/lifecycle-notify.sh" << EOF
#!/usr/bin/env bash
touch "$LIFECYCLE_EMPTY_MARKER"
EOF
chmod +x "$LIFECYCLE_FIXTURE_DIR/.claude/scripts/lifecycle-notify.sh"

LIFECYCLE_EMPTY_STDERR="$WORKDIR/lifecycle-empty-stderr.$$"
if ( cd "$LIFECYCLE_FIXTURE_DIR" && skill_lifecycle_notify "" ) 2>"$LIFECYCLE_EMPTY_STDERR"; then
  if grep -qi "skill_lifecycle_notify" "$LIFECYCLE_EMPTY_STDERR"; then
    common_test_pass "skill_lifecycle_notify \"\" warns on stderr naming the function, and returns success"
  else
    common_test_fail "skill_lifecycle_notify \"\" returned success but the stderr warning did not name the function"
  fi
else
  common_test_fail "skill_lifecycle_notify \"\" unexpectedly returned nonzero (breaks the never-blocking contract)"
fi
if [[ -f "$LIFECYCLE_EMPTY_MARKER" ]]; then
  common_test_fail "skill_lifecycle_notify \"\" invoked lifecycle-notify.sh despite the empty-argument guard"
else
  common_test_pass "skill_lifecycle_notify \"\" does not invoke lifecycle-notify.sh (guard short-circuits before the call)"
fi
rm -f "$LIFECYCLE_EMPTY_STDERR"

# Non-empty-status case: the guard must not regress the existing, working backgrounded-invocation
# path. skill_lifecycle_notify backgrounds the call (`&`), so poll briefly for the marker rather
# than assuming synchronous completion.
LIFECYCLE_REAL_MARKER="$LIFECYCLE_FIXTURE_DIR/real-invoked.marker"
rm -f "$LIFECYCLE_REAL_MARKER"
cat > "$LIFECYCLE_FIXTURE_DIR/.claude/scripts/lifecycle-notify.sh" << EOF
#!/usr/bin/env bash
echo "\$1" > "$LIFECYCLE_REAL_MARKER"
EOF
chmod +x "$LIFECYCLE_FIXTURE_DIR/.claude/scripts/lifecycle-notify.sh"
( cd "$LIFECYCLE_FIXTURE_DIR" && skill_lifecycle_notify "researched" )
lifecycle_wait_iter=0
while [[ ! -f "$LIFECYCLE_REAL_MARKER" ]] && [[ "$lifecycle_wait_iter" -lt 20 ]]; do
  sleep 0.1
  lifecycle_wait_iter=$((lifecycle_wait_iter + 1))
done
if [[ -f "$LIFECYCLE_REAL_MARKER" ]] && [[ "$(cat "$LIFECYCLE_REAL_MARKER")" == "researched" ]]; then
  common_test_pass "skill_lifecycle_notify \"researched\" still invokes lifecycle-notify.sh with the status argument (non-empty path unregressed)"
else
  common_test_fail "skill_lifecycle_notify \"researched\" did not invoke lifecycle-notify.sh as expected"
fi

# =====================================================================
# Group 3: skill_link_artifacts -- routed through SKILL_REPO_ROOT-qualified state-write.sh calls
# plus a generate-todo.sh regen. Isolated via SKILL_REPO_ROOT override; never touches the real
# specs/ tree.
# =====================================================================
common_test_info "=== skill_link_artifacts ==="

LINK_ROOT="$WORKDIR/link-fixture"
build_fixture_repo "$LINK_ROOT"
mkdir -p "$LINK_ROOT/specs/001_fixture_task/summaries"
cat > "$LINK_ROOT/specs/001_fixture_task/summaries/01_fixture-summary.md" << 'EOF'
# Implementation Summary: Fixture Task

- **Status**: [COMPLETED]
EOF

SKILL_REPO_ROOT="$LINK_ROOT" skill_link_artifacts 1 \
  "specs/001_fixture_task/summaries/01_fixture-summary.md" "summary" "Fixture summary" \
  "'**Summary**'" "'**Description**'" "sess_test_link" 2>"$WORKDIR/link-stderr.log"
LINK_EXIT=$?

if [[ "$LINK_EXIT" -eq 0 ]]; then
  registered=$(jq -r '.active_projects[0].artifacts // [] | length' "$LINK_ROOT/specs/state.json" 2>/dev/null)
  if [[ "$registered" == "1" ]]; then
    common_test_pass "skill_link_artifacts registers exactly one artifact entry in state.json"
  else
    common_test_fail "skill_link_artifacts: expected 1 artifact entry, found '$registered' (see $WORKDIR/link-stderr.log)"
  fi
  path_written=$(jq -r '.active_projects[0].artifacts[0].path // ""' "$LINK_ROOT/specs/state.json" 2>/dev/null)
  if [[ "$path_written" == "specs/001_fixture_task/summaries/01_fixture-summary.md" ]]; then
    common_test_pass "skill_link_artifacts writes the exact artifact path"
  else
    common_test_fail "skill_link_artifacts: path mismatch, got '$path_written'"
  fi
else
  common_test_fail "skill_link_artifacts exited $LINK_EXIT (see $WORKDIR/link-stderr.log)"
fi

# Failing-input case: empty artifact_path is a documented no-op guard (the `[ -n "$artifact_path" ]`
# gate) -- must not attempt a write or error.
BEFORE_COUNT=$(jq -r '.active_projects[0].artifacts // [] | length' "$LINK_ROOT/specs/state.json" 2>/dev/null)
SKILL_REPO_ROOT="$LINK_ROOT" skill_link_artifacts 1 "" "summary" "" "'**Summary**'" "'**Description**'" "sess_test_link" 2>/dev/null
AFTER_COUNT=$(jq -r '.active_projects[0].artifacts // [] | length' "$LINK_ROOT/specs/state.json" 2>/dev/null)
if [[ "$BEFORE_COUNT" == "$AFTER_COUNT" ]]; then
  common_test_pass "skill_link_artifacts with an empty artifact_path is a no-op (artifact count unchanged: $BEFORE_COUNT)"
else
  common_test_fail "skill_link_artifacts with an empty artifact_path unexpectedly changed artifact count ($BEFORE_COUNT -> $AFTER_COUNT)"
fi

# =====================================================================
# Group 3a: skill_propagate_completion_summary -- routed through SKILL_REPO_ROOT-qualified
# state-write.sh calls, same isolation mechanism as Group 3 above. Covers the still-live
# write-when-non-empty, meta-suppression, and empty/"[]" guard behavior documented in
# skill-base.sh's own header comment for this function. Zero dependency on
# roadmap-integration.sh or any other retired roadmap machinery -- this suite calls the
# function directly with literal arguments.
# =====================================================================
common_test_info "=== skill_propagate_completion_summary ==="

PROP_ROOT="$WORKDIR/propagate-fixture"
build_fixture_repo "$PROP_ROOT"

# Case A: non-meta, both completion_summary and roadmap_items land.
SKILL_REPO_ROOT="$PROP_ROOT" skill_propagate_completion_summary 1 \
  "Fixture completion summary A" '["Close fixture roadmap item A"]' "general" "sess_test_propagate" \
  2>"$WORKDIR/propagate-a-stderr.log"
PROPAGATE_A_EXIT=$?

if [[ "$PROPAGATE_A_EXIT" -eq 0 ]]; then
  summary_written=$(jq -r '.active_projects[0].completion_summary // ""' "$PROP_ROOT/specs/state.json" 2>/dev/null)
  if [[ "$summary_written" == "Fixture completion summary A" ]]; then
    common_test_pass "skill_propagate_completion_summary (non-meta): writes the exact completion_summary string"
  else
    common_test_fail "skill_propagate_completion_summary (non-meta): completion_summary mismatch, got '$summary_written' (see $WORKDIR/propagate-a-stderr.log)"
  fi
  items_written=$(jq -c '.active_projects[0].roadmap_items // null' "$PROP_ROOT/specs/state.json" 2>/dev/null)
  if [[ "$items_written" == '["Close fixture roadmap item A"]' ]]; then
    common_test_pass "skill_propagate_completion_summary (non-meta): writes roadmap_items verbatim (content and length)"
  else
    common_test_fail "skill_propagate_completion_summary (non-meta): roadmap_items mismatch, got '$items_written' (see $WORKDIR/propagate-a-stderr.log)"
  fi
else
  common_test_fail "skill_propagate_completion_summary (non-meta) exited $PROPAGATE_A_EXIT (see $WORKDIR/propagate-a-stderr.log)"
fi

# Case B: meta suppression. Same completion_summary and same non-empty roadmap_items as Case A,
# but task_type="meta" as the 4th positional argument -- proves the gate holds on the literal
# argument, independent of the fixture's own stored task_type (which build_fixture_repo sets to
# "general" and this case never touches).
PROP_ROOT_META="$WORKDIR/propagate-fixture-meta"
build_fixture_repo "$PROP_ROOT_META"
SKILL_REPO_ROOT="$PROP_ROOT_META" skill_propagate_completion_summary 1 \
  "Fixture completion summary B" '["Close fixture roadmap item B"]' "meta" "sess_test_propagate" \
  2>"$WORKDIR/propagate-b-stderr.log"
PROPAGATE_B_EXIT=$?

if [[ "$PROPAGATE_B_EXIT" -eq 0 ]]; then
  summary_written=$(jq -r '.active_projects[0].completion_summary // ""' "$PROP_ROOT_META/specs/state.json" 2>/dev/null)
  if [[ "$summary_written" == "Fixture completion summary B" ]]; then
    common_test_pass "skill_propagate_completion_summary (meta): completion_summary is written despite task_type=meta"
  else
    common_test_fail "skill_propagate_completion_summary (meta): completion_summary mismatch, got '$summary_written' (see $WORKDIR/propagate-b-stderr.log)"
  fi
  has_items=$(jq -r '.active_projects[0] | has("roadmap_items")' "$PROP_ROOT_META/specs/state.json" 2>/dev/null)
  if [[ "$has_items" == "false" ]]; then
    common_test_pass "skill_propagate_completion_summary (meta): roadmap_items key is absent (task_type=meta suppresses the write regardless of fixture task_type)"
  else
    common_test_fail "skill_propagate_completion_summary (meta): roadmap_items key unexpectedly present (has(\"roadmap_items\")=$has_items, see $WORKDIR/propagate-b-stderr.log)"
  fi
else
  common_test_fail "skill_propagate_completion_summary (meta) exited $PROPAGATE_B_EXIT (see $WORKDIR/propagate-b-stderr.log)"
fi

# Case C: empty-guard regression. Non-meta calls with roadmap_items="[]" and roadmap_items=""
# must both write completion_summary and both leave roadmap_items absent.
PROP_ROOT_EMPTYARR="$WORKDIR/propagate-fixture-emptyarr"
build_fixture_repo "$PROP_ROOT_EMPTYARR"
SKILL_REPO_ROOT="$PROP_ROOT_EMPTYARR" skill_propagate_completion_summary 1 \
  "Fixture completion summary C1" '[]' "general" "sess_test_propagate" \
  2>"$WORKDIR/propagate-c1-stderr.log"
PROPAGATE_C1_EXIT=$?

if [[ "$PROPAGATE_C1_EXIT" -eq 0 ]]; then
  summary_written=$(jq -r '.active_projects[0].completion_summary // ""' "$PROP_ROOT_EMPTYARR/specs/state.json" 2>/dev/null)
  has_items=$(jq -r '.active_projects[0] | has("roadmap_items")' "$PROP_ROOT_EMPTYARR/specs/state.json" 2>/dev/null)
  if [[ "$summary_written" == "Fixture completion summary C1" && "$has_items" == "false" ]]; then
    common_test_pass "skill_propagate_completion_summary (non-meta, roadmap_items=[]): completion_summary written, roadmap_items stays absent"
  else
    common_test_fail "skill_propagate_completion_summary (non-meta, roadmap_items=[]): expected summary written + roadmap_items absent, got summary='$summary_written' has_items=$has_items (see $WORKDIR/propagate-c1-stderr.log)"
  fi
else
  common_test_fail "skill_propagate_completion_summary (non-meta, roadmap_items=[]) exited $PROPAGATE_C1_EXIT (see $WORKDIR/propagate-c1-stderr.log)"
fi

PROP_ROOT_EMPTYSTR="$WORKDIR/propagate-fixture-emptystr"
build_fixture_repo "$PROP_ROOT_EMPTYSTR"
SKILL_REPO_ROOT="$PROP_ROOT_EMPTYSTR" skill_propagate_completion_summary 1 \
  "Fixture completion summary C2" "" "general" "sess_test_propagate" \
  2>"$WORKDIR/propagate-c2-stderr.log"
PROPAGATE_C2_EXIT=$?

if [[ "$PROPAGATE_C2_EXIT" -eq 0 ]]; then
  summary_written=$(jq -r '.active_projects[0].completion_summary // ""' "$PROP_ROOT_EMPTYSTR/specs/state.json" 2>/dev/null)
  has_items=$(jq -r '.active_projects[0] | has("roadmap_items")' "$PROP_ROOT_EMPTYSTR/specs/state.json" 2>/dev/null)
  if [[ "$summary_written" == "Fixture completion summary C2" && "$has_items" == "false" ]]; then
    common_test_pass "skill_propagate_completion_summary (non-meta, roadmap_items=\"\"): completion_summary written, roadmap_items stays absent"
  else
    common_test_fail "skill_propagate_completion_summary (non-meta, roadmap_items=\"\"): expected summary written + roadmap_items absent, got summary='$summary_written' has_items=$has_items (see $WORKDIR/propagate-c2-stderr.log)"
  fi
else
  common_test_fail "skill_propagate_completion_summary (non-meta, roadmap_items=\"\") exited $PROPAGATE_C2_EXIT (see $WORKDIR/propagate-c2-stderr.log)"
fi

# =====================================================================
# Group 4: skill_preflight_update / skill_postflight_update -- hardcode the bare relative path
# .claude/scripts/update-task-status.sh, so this group cd's into a full fixture repo.
# =====================================================================
common_test_info "=== skill_preflight_update / skill_postflight_update ==="

LIFECYCLE_ROOT="$WORKDIR/lifecycle-fixture"
build_fixture_repo "$LIFECYCLE_ROOT"

cd "$LIFECYCLE_ROOT" || { common_test_fail "could not cd into lifecycle fixture repo"; }

skill_preflight_update 1 "plan" "sess_test_preflight" 2>"$WORKDIR/preflight-stderr.log"
PREFLIGHT_EXIT=$?
if [[ "$PREFLIGHT_EXIT" -eq 0 ]]; then
  new_status=$(jq -r '.active_projects[0].status' "$LIFECYCLE_ROOT/specs/state.json" 2>/dev/null)
  if [[ "$new_status" == "planning" ]]; then
    common_test_pass "skill_preflight_update transitions researched -> planning for a plan preflight"
  else
    common_test_fail "skill_preflight_update: expected status 'planning', got '$new_status' (see $WORKDIR/preflight-stderr.log)"
  fi
else
  common_test_fail "skill_preflight_update exited $PREFLIGHT_EXIT (see $WORKDIR/preflight-stderr.log)"
fi

skill_postflight_update 1 "plan" "sess_test_preflight" "planned" 2>"$WORKDIR/postflight-stderr.log"
POSTFLIGHT_EXIT=$?
if [[ "$POSTFLIGHT_EXIT" -eq 0 ]]; then
  new_status=$(jq -r '.active_projects[0].status' "$LIFECYCLE_ROOT/specs/state.json" 2>/dev/null)
  if [[ "$new_status" == "planned" ]]; then
    common_test_pass "skill_postflight_update transitions planning -> planned on a successful plan postflight"
  else
    common_test_fail "skill_postflight_update: expected status 'planned', got '$new_status' (see $WORKDIR/postflight-stderr.log)"
  fi
else
  common_test_fail "skill_postflight_update exited $POSTFLIGHT_EXIT (see $WORKDIR/postflight-stderr.log)"
fi

# Failing/degenerate-input case: a non-success status must SKIP the update-task-status.sh call
# entirely (the case "$status" in researched|planned|implemented) guard) and never touch
# state.json -- status stays exactly as it was left by the prior postflight above.
BEFORE_STATUS=$(jq -r '.active_projects[0].status' "$LIFECYCLE_ROOT/specs/state.json" 2>/dev/null)
skill_postflight_update 1 "plan" "sess_test_preflight" "blocked" 2>/dev/null
AFTER_STATUS=$(jq -r '.active_projects[0].status' "$LIFECYCLE_ROOT/specs/state.json" 2>/dev/null)
if [[ "$BEFORE_STATUS" == "$AFTER_STATUS" ]]; then
  common_test_pass "skill_postflight_update with a non-success status ('blocked') skips the status write (unchanged: $AFTER_STATUS)"
else
  common_test_fail "skill_postflight_update with a non-success status unexpectedly changed state.json ($BEFORE_STATUS -> $AFTER_STATUS)"
fi

cd "$ORIG_PWD" || true

# =====================================================================
# Group 4a: skill_postflight_update's plan-branch file_scope harvest. skill_postflight_update is
# the ACTUALLY-LIVE plan-postflight path (called from orchestrate-cycle-postflight.sh and
# orchestrate-stage5-postflight.sh -- orchestrator-postflight.sh's own "research and plan only"
# Stage 7 branch has no live callers, see that script's own header note), so this is the site
# that matters for real /orchestrate plan-postflight runs, distinct from and in addition to
# orchestrator-postflight.sh's own branch.
# =====================================================================
common_test_info "=== skill_postflight_update (plan-branch file_scope harvest) ==="

HARVEST_ROOT="$WORKDIR/harvest-fixture"
build_fixture_repo "$HARVEST_ROOT"
mkdir -p "$HARVEST_ROOT/specs/001_fixture_task/plans"
cat > "$HARVEST_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
### Phase 1: Example [NOT STARTED]

**Files to modify**:
- `scripts/harvested-one.sh` - added by the harvest test fixture
- `scripts/harvested-two.sh`

**Verification**:
- ok
PLANEOF

cd "$HARVEST_ROOT" || { common_test_fail "could not cd into harvest fixture repo"; }
skill_postflight_update 1 "plan" "sess_test_harvest" "planned" "" "specs/001_fixture_task" \
  2>"$WORKDIR/harvest-postflight-stderr.log"
HARVEST_POSTFLIGHT_EXIT=$?
HARVEST_FILE_SCOPE="$(jq -c '.active_projects[0].file_scope' "$HARVEST_ROOT/specs/state.json" 2>/dev/null)"
if [[ "$HARVEST_POSTFLIGHT_EXIT" -eq 0 ]]; then
  common_test_pass "skill_postflight_update (plan, with a real plan file): exits 0"
else
  common_test_fail "skill_postflight_update (plan, with a real plan file) exited $HARVEST_POSTFLIGHT_EXIT (see $WORKDIR/harvest-postflight-stderr.log)"
fi
if [[ "$(echo "$HARVEST_FILE_SCOPE" | jq -c 'sort')" == '["scripts/harvested-one.sh","scripts/harvested-two.sh"]' ]]; then
  common_test_pass "skill_postflight_update (plan): file_scope harvested from the plan's Files to modify field ($HARVEST_FILE_SCOPE)"
else
  common_test_fail "skill_postflight_update (plan): expected file_scope [\"scripts/harvested-one.sh\",\"scripts/harvested-two.sh\"], got '$HARVEST_FILE_SCOPE' (see $WORKDIR/harvest-postflight-stderr.log)"
fi
# The harvested widening (null -> two paths, delta 2) must surface through THIS live caller's
# own stderr, proving the notice reaches an operator via skill_postflight_update itself, not
# only through a direct update-task-status.sh invocation (see test-update-task-status.sh's
# Case 11 for that narrower coverage).
if grep -q '\[file-scope\].*2 new path' "$WORKDIR/harvest-postflight-stderr.log"; then
  common_test_pass "skill_postflight_update (plan): [file-scope] notice naming a count of 2 surfaces on the live plan-postflight path"
else
  common_test_fail "skill_postflight_update (plan): expected a [file-scope] notice naming a count of 2 (see $WORKDIR/harvest-postflight-stderr.log)"
fi
cd "$ORIG_PWD" || true

# --- Degenerate case: no plans/ directory at all -- file_scope stays absent/null, never [] ----
NOPLAN_ROOT="$WORKDIR/harvest-noplan-fixture"
build_fixture_repo "$NOPLAN_ROOT"
cd "$NOPLAN_ROOT" || { common_test_fail "could not cd into no-plan harvest fixture repo"; }
skill_postflight_update 1 "plan" "sess_test_harvest_noplan" "planned" "" "specs/001_fixture_task" \
  2>"$WORKDIR/harvest-noplan-postflight-stderr.log"
NOPLAN_FILE_SCOPE="$(jq -c '.active_projects[0].file_scope' "$NOPLAN_ROOT/specs/state.json" 2>/dev/null)"
if [[ "$NOPLAN_FILE_SCOPE" == "null" ]]; then
  common_test_pass "skill_postflight_update (plan, no plans/ dir): file_scope stays absent (null), no bogus [] written"
else
  common_test_fail "skill_postflight_update (plan, no plans/ dir): expected file_scope null, got '$NOPLAN_FILE_SCOPE' (see $WORKDIR/harvest-noplan-postflight-stderr.log)"
fi
cd "$ORIG_PWD" || true

# --- End-to-end reconciliation proof: a mixed-entry plan (real source paths, one deployed-tree
# .claude/** path, and the __WHOLE_TREE__ sentinel) harvests through the SAME live
# skill_postflight_update plan-branch call site above, proving the merged file_scope equals the
# plan's authoritative real paths plus the sentinel -- with the deployed-tree path absent --
# not merely that the harvest exits 0. plan-file-scope-harvest.sh's own deployed-tree refusal
# must have reached this fixture's copy of the harvester for this to pass, which requires a
# redeploy ahead of this suite's own run (build_fixture_repo copies from the DEPLOYED tree,
# $DEPLOY_SCRIPTS_SRC, unconditionally -- see that function's own header note). ---------------
MIXED_ROOT="$WORKDIR/harvest-mixed-fixture"
build_fixture_repo "$MIXED_ROOT"
mkdir -p "$MIXED_ROOT/specs/001_fixture_task/plans"
cat > "$MIXED_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'MIXEDPLANEOF'
### Phase 1: Example [NOT STARTED]

**Files to modify**:
- `scripts/harvested-one.sh` - a legitimate source-store path
- `scripts/harvested-two.sh` - a second legitimate source-store path
- `.claude/scripts/stray.sh` - a deployed-tree path, must be refused by the harvester
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration

**Verification**:
- ok
MIXEDPLANEOF

cd "$MIXED_ROOT" || { common_test_fail "could not cd into mixed harvest fixture repo"; }
skill_postflight_update 1 "plan" "sess_test_harvest_mixed" "planned" "" "specs/001_fixture_task" \
  2>"$WORKDIR/harvest-mixed-postflight-stderr.log"
MIXED_POSTFLIGHT_EXIT=$?
MIXED_FILE_SCOPE="$(jq -c '.active_projects[0].file_scope' "$MIXED_ROOT/specs/state.json" 2>/dev/null)"
cd "$ORIG_PWD" || true

if [[ "$MIXED_POSTFLIGHT_EXIT" -eq 0 ]]; then
  common_test_pass "skill_postflight_update (plan, mixed-entry fixture): exits 0 -- a harvester refusal is never an error"
else
  common_test_fail "skill_postflight_update (plan, mixed-entry fixture) exited $MIXED_POSTFLIGHT_EXIT (see $WORKDIR/harvest-mixed-postflight-stderr.log)"
fi

if [[ "$(echo "$MIXED_FILE_SCOPE" | jq -c 'sort')" == '["__WHOLE_TREE__","scripts/harvested-one.sh","scripts/harvested-two.sh"]' ]]; then
  common_test_pass "skill_postflight_update (plan, mixed-entry fixture): merged file_scope equals the plan's real paths plus the sentinel, with the deployed-tree path absent ($MIXED_FILE_SCOPE)"
else
  common_test_fail "skill_postflight_update (plan, mixed-entry fixture): expected [\"__WHOLE_TREE__\",\"scripts/harvested-one.sh\",\"scripts/harvested-two.sh\"], got '$MIXED_FILE_SCOPE' (see $WORKDIR/harvest-mixed-postflight-stderr.log)"
fi

# NOTE: skill-base.sh's own plan-branch harvest call site deliberately redirects the
# harvester's stderr to /dev/null (`bash .claude/scripts/plan-file-scope-harvest.sh "$_plan_file"
# 2>/dev/null`) -- a design choice this task does not change (the plan edits the harvester, not
# either call site, so both dual-copy sites inherit the new behavior unedited). The refusal
# warning therefore does NOT reach an operator through skill_postflight_update itself; it is
# asserted directly against the harvester instead, against the SAME fixture plan file, as the
# achievable half of this proof -- the stderr-propagation half is already separately pinned by
# test-plan-file-scope-harvest.sh's own Cases 24/25.
MIXED_DIRECT_STDERR="$(bash "$MIXED_ROOT/.claude/scripts/plan-file-scope-harvest.sh" "$MIXED_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" 2>&1 1>/dev/null)"
if echo "$MIXED_DIRECT_STDERR" | grep -q "refused '.claude/scripts/stray.sh'"; then
  common_test_pass "skill_postflight_update (plan, mixed-entry fixture): the harvester itself emits the deployed-tree refusal warning for this same fixture plan (not propagated through skill_postflight_update's own 2>/dev/null call site, by design)"
else
  common_test_fail "skill_postflight_update (plan, mixed-entry fixture): expected the harvester's own refusal warning on stderr for a direct invocation; got: $MIXED_DIRECT_STDERR"
fi

# =====================================================================
# Group 4c: skill_postflight_update's implement-branch file_scope forwarding -- the
# proposed_file_scope field git-commit-phase.sh deposits mid-dispatch at containment-drop time,
# forwarded here exactly as research's own agent-authored proposal already is (see Group 4a
# above). Named "4c" rather than "4b" because that letter is already taken by the per-dispatch
# deploy-freshness group immediately below, which is unrelated to file_scope.
#
# SOURCE-STORE-FIRST resolution for BOTH skill-base.sh (the elif arm under test) and
# update-task-status.sh (Phase 3's widened --file-scope-add gate), the same deliberate reversal
# Group 5/6 below document in full: both files are being changed IN THE SOURCE STORE by this
# authoring task, and the deployed copies are regenerated only by a later, separate operator
# action (<leader>al "Reload All", or deploy-headless.sh) this task does not perform. A
# deploy-first resolution for either file would silently exercise OLD, unfixed code and report a
# misleading result -- either a vacuous pass with no notice (stale skill-base.sh lacking the
# implement arm), or a hard failure from the still-restricted deployed --file-scope-add gate
# rejecting operation=implement outright before any write (stale update-task-status.sh). Each
# case sources skill-base.sh fresh inside its OWN subshell and overlays the fixture's own
# .claude/scripts/update-task-status.sh with the source-store copy, never touching the
# suite-level SKILL_BASE-sourced functions Groups 1-4 above and 4a rely on.
# =====================================================================
common_test_info "=== skill_postflight_update (implement-branch file_scope forwarding) ==="

IMPLEMENT_ARM_SKILL_BASE="$(common_test_resolve_subject "skill-base.sh (source-store-first, for the implement-arm file_scope forwarding group)" "source-store" \
  "$REPO_ROOT/.claude/scripts/skill-base.sh" \
  "$SCRIPT_DIR/../skill-base.sh")" || exit 2
common_test_declare_subject "$IMPLEMENT_ARM_SKILL_BASE"
common_test_info "Group 4c exercises: $IMPLEMENT_ARM_SKILL_BASE"

SOURCE_STORE_UTS="$SCRIPT_DIR/../update-task-status.sh"
if [[ ! -f "$SOURCE_STORE_UTS" ]]; then
  echo "ERROR: source-store override file missing: $SOURCE_STORE_UTS" >&2
  exit 2
fi

# --- build_implement_arm_fixture <root>: build_fixture_repo's shape, plus the source-store
# override of update-task-status.sh (Phase 3's widened --file-scope-add gate) and a minimal
# all-phases-[COMPLETED] plan file, so postflight/implement's own (unrelated-to-file-scope)
# plan-completion stamp succeeds rather than refusing for a missing-plan-directory reason --
# mirrors test-update-task-status.sh Case 11h's identical fixture requirement. ---
build_implement_arm_fixture() {
  local root="$1"
  build_fixture_repo "$root"
  cp "$SOURCE_STORE_UTS" "$root/.claude/scripts/update-task-status.sh"
  chmod +x "$root/.claude/scripts/update-task-status.sh"
  # route-verdict-vocabulary.sh is a BRAND-NEW library this same authoring task added: the
  # source-store update-task-status.sh just overlaid above now sources it UNCONDITIONALLY at
  # startup (not only when --route-verdict is passed), so every fixture using that override --
  # this one included, even though it never passes --route-verdict -- needs the library present
  # too, or update-task-status.sh fails closed with its "shared library not found" exit 5.
  cp "$SCRIPT_DIR/../lib/route-verdict-vocabulary.sh" "$root/.claude/scripts/lib/route-verdict-vocabulary.sh"
  mkdir -p "$root/specs/001_fixture_task/plans"
  cat > "$root/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [IMPLEMENTING]

## Implementation Phases

### Phase 1: First phase [COMPLETED]
PLANEOF
}

# --- positive case: proposed_file_scope deposited into .return-meta.json reaches
# active_projects[].file_scope through the live implement-postflight path, and the existing
# [file-scope] notice surfaces on stderr. ---
IMPL_FS_ROOT="$WORKDIR/implement-arm-fixture"
build_implement_arm_fixture "$IMPL_FS_ROOT"
cat > "$IMPL_FS_ROOT/specs/001_fixture_task/.return-meta.json" << 'EOF'
{"status":"in_progress","artifacts":[],"proposed_file_scope":["scripts/dropped-one.sh","scripts/dropped-two.sh"]}
EOF

(
  cd "$IMPL_FS_ROOT" || exit 2
  # shellcheck disable=SC1090
  . "$IMPLEMENT_ARM_SKILL_BASE"
  skill_postflight_update 1 "implement" "sess_test_implement_fs" "implemented" "" "specs/001_fixture_task"
) 2>"$WORKDIR/implement-arm-stderr.log"
IMPL_FS_EXIT=$?
IMPL_FS_FILE_SCOPE="$(jq -c '.active_projects[0].file_scope' "$IMPL_FS_ROOT/specs/state.json" 2>/dev/null)"

if [[ "$IMPL_FS_EXIT" -eq 0 ]]; then
  common_test_pass "skill_postflight_update (implement, with proposed_file_scope): exits 0"
else
  common_test_fail "skill_postflight_update (implement, with proposed_file_scope) exited $IMPL_FS_EXIT (see $WORKDIR/implement-arm-stderr.log)"
fi
if [[ "$(echo "$IMPL_FS_FILE_SCOPE" | jq -c 'sort')" == '["scripts/dropped-one.sh","scripts/dropped-two.sh"]' ]]; then
  common_test_pass "skill_postflight_update (implement): file_scope widened from .return-meta.json's proposed_file_scope ($IMPL_FS_FILE_SCOPE)"
else
  common_test_fail "skill_postflight_update (implement): expected file_scope [\"scripts/dropped-one.sh\",\"scripts/dropped-two.sh\"], got '$IMPL_FS_FILE_SCOPE' (see $WORKDIR/implement-arm-stderr.log)"
fi
if grep -q '\[file-scope\].*2 new path' "$WORKDIR/implement-arm-stderr.log"; then
  common_test_pass "skill_postflight_update (implement): [file-scope] notice naming a count of 2 surfaces on the live implement-postflight path"
else
  common_test_fail "skill_postflight_update (implement): expected a [file-scope] notice naming a count of 2 (see $WORKDIR/implement-arm-stderr.log)"
fi

# --- degenerate sub-case A: .return-meta.json with no proposed_file_scope field -- file_scope
# stays absent/null, never [], and no [file-scope] notice fires (mirrors Group 4a's own
# "no plans/ dir" degenerate case). ---
IMPL_FS_NOFIELD_ROOT="$WORKDIR/implement-arm-nofield-fixture"
build_implement_arm_fixture "$IMPL_FS_NOFIELD_ROOT"
cat > "$IMPL_FS_NOFIELD_ROOT/specs/001_fixture_task/.return-meta.json" << 'EOF'
{"status":"in_progress","artifacts":[]}
EOF

(
  cd "$IMPL_FS_NOFIELD_ROOT" || exit 2
  # shellcheck disable=SC1090
  . "$IMPLEMENT_ARM_SKILL_BASE"
  skill_postflight_update 1 "implement" "sess_test_implement_fs_nofield" "implemented" "" "specs/001_fixture_task"
) 2>"$WORKDIR/implement-arm-nofield-stderr.log"
IMPL_FS_NOFIELD_FILE_SCOPE="$(jq -c '.active_projects[0].file_scope' "$IMPL_FS_NOFIELD_ROOT/specs/state.json" 2>/dev/null)"

if [[ "$IMPL_FS_NOFIELD_FILE_SCOPE" == "null" ]]; then
  common_test_pass "skill_postflight_update (implement, no proposed_file_scope field): file_scope stays absent (null), no bogus [] written"
else
  common_test_fail "skill_postflight_update (implement, no proposed_file_scope field): expected file_scope null, got '$IMPL_FS_NOFIELD_FILE_SCOPE' (see $WORKDIR/implement-arm-nofield-stderr.log)"
fi
if grep -q '\[file-scope\]' "$WORKDIR/implement-arm-nofield-stderr.log"; then
  common_test_fail "skill_postflight_update (implement, no proposed_file_scope field): a [file-scope] notice fired unexpectedly (see $WORKDIR/implement-arm-nofield-stderr.log)"
else
  common_test_pass "skill_postflight_update (implement, no proposed_file_scope field): no [file-scope] notice fires"
fi

# --- degenerate sub-case B: no .return-meta.json at all -- same no-op contract. ---
IMPL_FS_NOFILE_ROOT="$WORKDIR/implement-arm-nofile-fixture"
build_implement_arm_fixture "$IMPL_FS_NOFILE_ROOT"
# Deliberately no .return-meta.json written for this fixture.

(
  cd "$IMPL_FS_NOFILE_ROOT" || exit 2
  # shellcheck disable=SC1090
  . "$IMPLEMENT_ARM_SKILL_BASE"
  skill_postflight_update 1 "implement" "sess_test_implement_fs_nofile" "implemented" "" "specs/001_fixture_task"
) 2>"$WORKDIR/implement-arm-nofile-stderr.log"
IMPL_FS_NOFILE_FILE_SCOPE="$(jq -c '.active_projects[0].file_scope' "$IMPL_FS_NOFILE_ROOT/specs/state.json" 2>/dev/null)"

if [[ "$IMPL_FS_NOFILE_FILE_SCOPE" == "null" ]]; then
  common_test_pass "skill_postflight_update (implement, no .return-meta.json at all): file_scope stays absent (null), no bogus [] written"
else
  common_test_fail "skill_postflight_update (implement, no .return-meta.json at all): expected file_scope null, got '$IMPL_FS_NOFILE_FILE_SCOPE' (see $WORKDIR/implement-arm-nofile-stderr.log)"
fi
if grep -q '\[file-scope\]' "$WORKDIR/implement-arm-nofile-stderr.log"; then
  common_test_fail "skill_postflight_update (implement, no .return-meta.json at all): a [file-scope] notice fired unexpectedly (see $WORKDIR/implement-arm-nofile-stderr.log)"
else
  common_test_pass "skill_postflight_update (implement, no .return-meta.json at all): no [file-scope] notice fires"
fi

# =====================================================================
# Group 4d: skill_postflight_update's route-verdict read-and-pass (the researched|planned|
# implemented arm's `next` read, and the needs_research arm's identical read). SOURCE-STORE-
# FIRST for the SAME two reasons Group 4c states above: skill-base.sh's read-and-pass logic and
# update-task-status.sh's --route-verdict/--dispatch-seq flags are both being added IN THE
# SOURCE STORE by this same authoring task. Reuses IMPLEMENT_ARM_SKILL_BASE and SOURCE_STORE_UTS
# already resolved by Group 4c above -- the override target is identical.
# =====================================================================
common_test_info "=== skill_postflight_update (route-verdict read-and-pass) ==="

# --- build_route_verdict_fixture <root>: build_fixture_repo's shape, plus the source-store
# override of update-task-status.sh (the --route-verdict/--dispatch-seq flags this same task
# added) and the route-verdict-vocabulary.sh library override that flag's validation sources --
# neither exists in the deployed tree yet (deploy happens in a later phase). No plan file is
# needed here, unlike build_implement_arm_fixture: research/plan postflight carries no
# plan-completion stamp. ---
build_route_verdict_fixture() {
  local root="$1"
  build_fixture_repo "$root"
  cp "$SOURCE_STORE_UTS" "$root/.claude/scripts/update-task-status.sh"
  chmod +x "$root/.claude/scripts/update-task-status.sh"
  cp "$SCRIPT_DIR/../lib/route-verdict-vocabulary.sh" "$root/.claude/scripts/lib/route-verdict-vocabulary.sh"
  # build_fixture_repo creates only specs/state.json, not a task directory (unlike
  # build_implement_arm_fixture, which needs specs/001_fixture_task/plans/ for the
  # plan-completion stamp) -- this group's .return-meta.json write still needs the bare
  # task directory to exist.
  mkdir -p "$root/specs/001_fixture_task"
}

# --- positive case: `next` deposited into .return-meta.json reaches
# active_projects[].route_verdict/route_verdict_history through the live research-postflight
# path, via the "researched|planned|implemented" arm (operation="research"). ---
RV_ROOT="$WORKDIR/route-verdict-fixture"
build_route_verdict_fixture "$RV_ROOT"
cat > "$RV_ROOT/specs/001_fixture_task/.return-meta.json" << 'EOF'
{"status":"researched","dispatch_seq":5,"artifacts":[],"next":{"verdict":"phased_plan","rationale":"needs phases","evidence":["x"]}}
EOF

(
  cd "$RV_ROOT" || exit 2
  # shellcheck disable=SC1090
  . "$IMPLEMENT_ARM_SKILL_BASE"
  skill_postflight_update 1 "research" "sess_test_route_verdict" "researched" "" "specs/001_fixture_task"
) 2>"$WORKDIR/route-verdict-stderr.log"
RV_EXIT=$?
RV_ROUTE_VERDICT="$(jq -c '.active_projects[0].route_verdict' "$RV_ROOT/specs/state.json" 2>/dev/null)"
RV_HISTORY="$(jq -c '.active_projects[0].route_verdict_history' "$RV_ROOT/specs/state.json" 2>/dev/null)"

if [[ "$RV_EXIT" -eq 0 ]]; then
  common_test_pass "skill_postflight_update (research, with next): exits 0"
else
  common_test_fail "skill_postflight_update (research, with next) exited $RV_EXIT (see $WORKDIR/route-verdict-stderr.log)"
fi
if [[ "$RV_ROUTE_VERDICT" == '{"verdict":"phased_plan","rationale":"needs phases","evidence":["x"]}' ]]; then
  common_test_pass "skill_postflight_update (research): route_verdict forwarded from .return-meta.json's next key"
else
  common_test_fail "skill_postflight_update (research): expected the phased_plan object, got '$RV_ROUTE_VERDICT' (see $WORKDIR/route-verdict-stderr.log)"
fi
if [[ "$(echo "$RV_HISTORY" | jq -r '.[0].dispatch_seq')" == "5" ]] && [[ "$(echo "$RV_HISTORY" | jq -r '.[0].phase')" == "research" ]]; then
  common_test_pass "skill_postflight_update (research): route_verdict_history entry carries dispatch_seq (from .return-meta.json's own dispatch_seq) and phase=research"
else
  common_test_fail "skill_postflight_update (research): expected a history entry with dispatch_seq=5, phase=research, got: $RV_HISTORY"
fi

# --- degenerate sub-case: .return-meta.json with no `next` field -- route_verdict stays
# absent/null, never a bogus object, and update-task-status.sh is called with no
# --route-verdict/--dispatch-seq flags (mirrors the file_scope group's identical degenerate
# case). ---
RV_NOFIELD_ROOT="$WORKDIR/route-verdict-nofield-fixture"
build_route_verdict_fixture "$RV_NOFIELD_ROOT"
cat > "$RV_NOFIELD_ROOT/specs/001_fixture_task/.return-meta.json" << 'EOF'
{"status":"researched","dispatch_seq":6,"artifacts":[]}
EOF

(
  cd "$RV_NOFIELD_ROOT" || exit 2
  # shellcheck disable=SC1090
  . "$IMPLEMENT_ARM_SKILL_BASE"
  skill_postflight_update 1 "research" "sess_test_route_verdict_nofield" "researched" "" "specs/001_fixture_task"
) 2>"$WORKDIR/route-verdict-nofield-stderr.log"
RV_NOFIELD_ROUTE_VERDICT="$(jq -c '.active_projects[0].route_verdict' "$RV_NOFIELD_ROOT/specs/state.json" 2>/dev/null)"

if [[ "$RV_NOFIELD_ROUTE_VERDICT" == "null" ]]; then
  common_test_pass "skill_postflight_update (research, no next field): route_verdict stays absent (null), no bogus object written"
else
  common_test_fail "skill_postflight_update (research, no next field): expected route_verdict null, got '$RV_NOFIELD_ROUTE_VERDICT' (see $WORKDIR/route-verdict-nofield-stderr.log)"
fi

# --- needs_research arm: a planner declining to plan carries BOTH research_questions and next
# on the same .return-meta.json -- both must persist from the same write, operation="plan". ---
RV_NR_ROOT="$WORKDIR/route-verdict-needs-research-fixture"
build_route_verdict_fixture "$RV_NR_ROOT"
cat > "$RV_NR_ROOT/specs/001_fixture_task/.return-meta.json" << 'EOF'
{"status":"needs_research","dispatch_seq":8,"artifacts":[],"research_questions":["Is the vendor SDK still maintained?"],"next":{"verdict":"research","rationale":"premise unsettled","evidence":["stale description"]}}
EOF

(
  cd "$RV_NR_ROOT" || exit 2
  # shellcheck disable=SC1090
  . "$IMPLEMENT_ARM_SKILL_BASE"
  skill_postflight_update 1 "plan" "sess_test_route_verdict_nr" "needs_research" "" "specs/001_fixture_task"
) 2>"$WORKDIR/route-verdict-nr-stderr.log"
RV_NR_EXIT=$?
RV_NR_ROUTE_VERDICT="$(jq -c '.active_projects[0].route_verdict' "$RV_NR_ROOT/specs/state.json" 2>/dev/null)"
RV_NR_RQ="$(jq -c '.active_projects[0].research_questions' "$RV_NR_ROOT/specs/state.json" 2>/dev/null)"

if [[ "$RV_NR_EXIT" -eq 0 ]]; then
  common_test_pass "skill_postflight_update (needs_research, with next): exits 0"
else
  common_test_fail "skill_postflight_update (needs_research, with next) exited $RV_NR_EXIT (see $WORKDIR/route-verdict-nr-stderr.log)"
fi
if [[ "$RV_NR_ROUTE_VERDICT" == '{"verdict":"research","rationale":"premise unsettled","evidence":["stale description"]}' ]]; then
  common_test_pass "skill_postflight_update (needs_research): route_verdict forwarded alongside research_questions"
else
  common_test_fail "skill_postflight_update (needs_research): expected the research-verdict object, got '$RV_NR_ROUTE_VERDICT' (see $WORKDIR/route-verdict-nr-stderr.log)"
fi
if [[ "$RV_NR_RQ" == '["Is the vendor SDK still maintained?"]' ]]; then
  common_test_pass "skill_postflight_update (needs_research): research_questions still persisted from the SAME write (no mutual clobber)"
else
  common_test_fail "skill_postflight_update (needs_research): expected research_questions persisted, got '$RV_NR_RQ'"
fi

# =====================================================================
# Group 4e: skill_postflight_update's write-time route-verdict validation (this authoring
# task's own fix, _skill_route_verdict_precheck) -- an off-set verdict value (not a member of
# its own round's closed set, route-verdict-vocabulary.sh) must be refused HERE, non-fatally,
# before it ever reaches update-task-status.sh's own fatal wrong-set gate, so a refusal never
# costs the researching -> researched status transition traveling in the same postflight call.
# Reuses IMPLEMENT_ARM_SKILL_BASE / build_route_verdict_fixture already established by Groups
# 4c/4d above (source-store-first: this fix lives in skill-base.sh in the source store, not yet
# redeployed).
#
# Red-first evidence (not re-asserted here, to keep this suite green-at-rest): before
# _skill_route_verdict_precheck existed, this exact off-set fixture's skill_postflight_update
# call exited non-zero and left state.json's status at its pre-call value ("researching") --
# captured manually ahead of the fix landing; see this task's own phase verification notes.
# =====================================================================
common_test_info "=== skill_postflight_update (write-time route-verdict validation) ==="

# --- off-set case: next.verdict="full_plan" is not a member of ROUTE_VERDICT_RESEARCH_VALUES
# (the incident's own reproduction). The fixture's status starts at "researching" (overridden
# from build_fixture_repo's default "researched") so this case genuinely exercises the
# researching -> researched transition, matching the real incident. The status transition must
# land anyway, and no route_verdict/route_verdict_history entry for the bad value may exist. ---
OFFSET_ROOT="$WORKDIR/route-verdict-offset-fixture"
build_route_verdict_fixture "$OFFSET_ROOT"
_offset_state_tmp="$(mktemp)"
jq '.active_projects[0].status = "researching"' "$OFFSET_ROOT/specs/state.json" > "$_offset_state_tmp" \
  && mv "$_offset_state_tmp" "$OFFSET_ROOT/specs/state.json"
cat > "$OFFSET_ROOT/specs/001_fixture_task/.return-meta.json" << 'EOF'
{"status":"researched","dispatch_seq":11,"artifacts":[],"next":{"verdict":"full_plan","rationale":"needs a full plan","evidence":["x"]}}
EOF

(
  cd "$OFFSET_ROOT" || exit 2
  # shellcheck disable=SC1090
  . "$IMPLEMENT_ARM_SKILL_BASE"
  skill_postflight_update 1 "research" "sess_test_route_verdict_offset" "researched" "" "specs/001_fixture_task"
) 2>"$WORKDIR/route-verdict-offset-stderr.log"
OFFSET_EXIT=$?
OFFSET_STATUS="$(jq -r '.active_projects[0].status' "$OFFSET_ROOT/specs/state.json" 2>/dev/null)"
OFFSET_ROUTE_VERDICT="$(jq -c '.active_projects[0].route_verdict' "$OFFSET_ROOT/specs/state.json" 2>/dev/null)"
OFFSET_HISTORY="$(jq -c '.active_projects[0].route_verdict_history // []' "$OFFSET_ROOT/specs/state.json" 2>/dev/null)"
OFFSET_STDERR="$(cat "$WORKDIR/route-verdict-offset-stderr.log")"

if [[ "$OFFSET_EXIT" -eq 0 ]]; then
  common_test_pass "skill_postflight_update (research, off-set verdict 'full_plan'): exits 0 -- a refused verdict is never a hard error"
else
  common_test_fail "skill_postflight_update (research, off-set verdict 'full_plan') exited $OFFSET_EXIT (see $WORKDIR/route-verdict-offset-stderr.log)"
fi
if [[ "$OFFSET_STATUS" == "researched" ]]; then
  common_test_pass "skill_postflight_update (research, off-set verdict): the researching -> researched status transition lands despite the refused verdict"
else
  common_test_fail "skill_postflight_update (research, off-set verdict): expected status 'researched', got '$OFFSET_STATUS' -- a refused verdict must never cost the status transition (see $WORKDIR/route-verdict-offset-stderr.log)"
fi
if [[ "$OFFSET_ROUTE_VERDICT" == "null" ]]; then
  common_test_pass "skill_postflight_update (research, off-set verdict): no route_verdict entry written for the bad value"
else
  common_test_fail "skill_postflight_update (research, off-set verdict): expected route_verdict null, got '$OFFSET_ROUTE_VERDICT'"
fi
if [[ "$(echo "$OFFSET_HISTORY" | jq 'length')" == "0" ]]; then
  common_test_pass "skill_postflight_update (research, off-set verdict): no route_verdict_history entry written for the bad value"
else
  common_test_fail "skill_postflight_update (research, off-set verdict): expected an empty route_verdict_history, got '$OFFSET_HISTORY'"
fi
if echo "$OFFSET_STDERR" | grep -q "WARNING: \[skill-base\]" \
  && echo "$OFFSET_STDERR" | grep -qi "wrong-set" \
  && echo "$OFFSET_STDERR" | grep -q "skill-base.sh"; then
  common_test_pass "skill_postflight_update (research, off-set verdict): WARNING names the wrong-set rule and the writing surface (skill-base.sh)"
else
  common_test_fail "skill_postflight_update (research, off-set verdict): expected a WARNING naming the wrong-set rule and skill-base.sh as the writing surface, got: $OFFSET_STDERR"
fi

# --- on-set companion case: next.verdict="light_plan" IS a member of ROUTE_VERDICT_RESEARCH_VALUES
# -- exercised on the research arm (NOT a target_status="plan" arm: light_plan is a
# research-round-only value, so pairing it with the plan-round set would itself be off-set and
# defeat this case's purpose as a non-regression proof that a VALID verdict still forwards). ---
ONSET_ROOT="$WORKDIR/route-verdict-onset-fixture"
build_route_verdict_fixture "$ONSET_ROOT"
cat > "$ONSET_ROOT/specs/001_fixture_task/.return-meta.json" << 'EOF'
{"status":"researched","dispatch_seq":12,"artifacts":[],"next":{"verdict":"light_plan","rationale":"small, well-scoped change","evidence":["x"]}}
EOF

(
  cd "$ONSET_ROOT" || exit 2
  # shellcheck disable=SC1090
  . "$IMPLEMENT_ARM_SKILL_BASE"
  skill_postflight_update 1 "research" "sess_test_route_verdict_onset" "researched" "" "specs/001_fixture_task"
) 2>"$WORKDIR/route-verdict-onset-stderr.log"
ONSET_EXIT=$?
ONSET_STATUS="$(jq -r '.active_projects[0].status' "$ONSET_ROOT/specs/state.json" 2>/dev/null)"
ONSET_ROUTE_VERDICT="$(jq -c '.active_projects[0].route_verdict' "$ONSET_ROOT/specs/state.json" 2>/dev/null)"

if [[ "$ONSET_EXIT" -eq 0 ]]; then
  common_test_pass "skill_postflight_update (research, on-set verdict 'light_plan'): exits 0"
else
  common_test_fail "skill_postflight_update (research, on-set verdict 'light_plan') exited $ONSET_EXIT (see $WORKDIR/route-verdict-onset-stderr.log)"
fi
if [[ "$ONSET_STATUS" == "researched" ]]; then
  common_test_pass "skill_postflight_update (research, on-set verdict): status transition lands"
else
  common_test_fail "skill_postflight_update (research, on-set verdict): expected status 'researched', got '$ONSET_STATUS'"
fi
if [[ "$ONSET_ROUTE_VERDICT" == '{"verdict":"light_plan","rationale":"small, well-scoped change","evidence":["x"]}' ]]; then
  common_test_pass "skill_postflight_update (research, on-set verdict): a valid verdict is still forwarded and recorded"
else
  common_test_fail "skill_postflight_update (research, on-set verdict): expected the light_plan object, got '$ONSET_ROUTE_VERDICT'"
fi

# =====================================================================
# Group 4b: per-dispatch deploy-freshness surface inside skill_preflight_update (see
# skill-base.sh's own deploy-freshness-lib.sh sourcing block and skill_deploy_freshness_stale_names
# helper). Three cases: WARN-and-parity (stale extension present, everything else on the same
# call still runs), silence (no .claude-extensions.json at all -- the CANNOTVERIFY shape must
# never read as an alarm), and no-abort-on-missing-library (a fresh bash -c subprocess, since the
# library is already defined process-wide in THIS suite's own shell from the top-of-file source
# and removing a fixture's on-disk copy cannot undefine an already-defined shell function).
# =====================================================================
common_test_info "=== skill_preflight_update (deploy-freshness surface) ==="

# --- Case: WARN present, naming the stale extension, AND the rest of the call still runs
# (status write + reaches the same trailing lifecycle-event code as the clean path) ------------
FRESHNESS_WARN_ROOT="$WORKDIR/freshness-warn-fixture"
build_fixture_repo "$FRESHNESS_WARN_ROOT"
build_deploy_gate_source_repo "$FRESHNESS_WARN_ROOT"

# NOTE: SKILL_REPO_ROOT is exported ONCE, process-wide, when skill-base.sh was sourced at the
# top of this file (its own BASH_SOURCE-derived default) and is NOT updated by a bare `cd` --
# only the hardcoded-relative-path calls inside skill_preflight_update (documented at this
# suite's own top) resolve via cwd. skill_deploy_freshness_stale_names deliberately reads
# $SKILL_REPO_ROOT (never a relative path, by skill-base.sh's own design), so it must be
# overridden per-call here exactly like Group 3's skill_link_artifacts calls above -- omitting
# this override would silently check the REAL repo's own .claude-extensions.json instead of the
# fixture's fabricated one.
cd "$FRESHNESS_WARN_ROOT" || common_test_fail "could not cd into freshness-warn fixture repo"
SKILL_REPO_ROOT="$FRESHNESS_WARN_ROOT" skill_preflight_update 1 "plan" "sess_test_freshness_warn" 2>"$WORKDIR/freshness-warn-stderr.log"
FRESHNESS_WARN_EXIT=$?
FRESHNESS_WARN_STDERR="$(cat "$WORKDIR/freshness-warn-stderr.log")"
cd "$ORIG_PWD" || true

if [[ "$FRESHNESS_WARN_EXIT" -eq 0 ]]; then
  common_test_pass "skill_preflight_update (stale 'core' extension): still returns 0"
else
  common_test_fail "skill_preflight_update (stale 'core' extension): unexpectedly exited $FRESHNESS_WARN_EXIT"
fi
if printf '%s' "$FRESHNESS_WARN_STDERR" | grep -qi "deployed .claude/ tree is STALE.*extension(s): core"; then
  common_test_pass "skill_preflight_update (stale 'core' extension): emits the named WARN block on stderr"
else
  common_test_fail "skill_preflight_update (stale 'core' extension): expected a WARN naming 'core', got: $FRESHNESS_WARN_STDERR"
fi
FRESHNESS_WARN_STATUS="$(jq -r '.active_projects[0].status' "$FRESHNESS_WARN_ROOT/specs/state.json" 2>/dev/null)"
if [[ "$FRESHNESS_WARN_STATUS" == "planning" ]]; then
  common_test_pass "skill_preflight_update (stale 'core' extension): status write still ran (researched -> planning) alongside the WARN"
else
  common_test_fail "skill_preflight_update (stale 'core' extension): expected status write to still reach 'planning', got '$FRESHNESS_WARN_STATUS'"
fi
# _events_append_observable's own stderr WARNING is one-time-per-process (a module-level
# _EVENTS_APPEND_OBSERVABLE_WARNED guard -- see skill-base.sh's own comment on that function), so
# it will already have fired silently-once during the EARLIER Group 4 preflight/postflight cases
# in this same suite process; asserting on stderr text here would false-negative. Its
# unconditional sentinel-log append (gated only on "kind" being non-empty, never on the
# one-time-warned flag) is the reliable proxy that execution actually reached this trailing call.
if [[ -f "$FRESHNESS_WARN_ROOT/.claude/tmp/events-append-observable.log" ]]; then
  common_test_pass "skill_preflight_update (stale 'core' extension): execution still reaches the trailing lifecycle-event call (same as the clean path)"
else
  common_test_fail "skill_preflight_update (stale 'core' extension): did not reach the trailing lifecycle-event call -- the WARN may have short-circuited the rest of the function"
fi

# --- Case: silence when there is no .claude-extensions.json at all (CANNOTVERIFY must never
# read as an alarm) -------------------------------------------------------------------------
FRESHNESS_NOEXT_ROOT="$WORKDIR/freshness-noext-fixture"
build_fixture_repo "$FRESHNESS_NOEXT_ROOT"
# build_fixture_repo deliberately never writes a .claude-extensions.json; confirm that hypothesis
# rather than assuming it, since a silent future change to that helper would invalidate this case.
if [[ -f "$FRESHNESS_NOEXT_ROOT/.claude-extensions.json" ]]; then
  common_test_fail "freshness silence case: fixture setup assumption broken -- build_fixture_repo now writes .claude-extensions.json"
fi

cd "$FRESHNESS_NOEXT_ROOT" || common_test_fail "could not cd into freshness-noext fixture repo"
SKILL_REPO_ROOT="$FRESHNESS_NOEXT_ROOT" skill_preflight_update 1 "plan" "sess_test_freshness_noext" 2>"$WORKDIR/freshness-noext-stderr.log"
FRESHNESS_NOEXT_EXIT=$?
FRESHNESS_NOEXT_STDERR="$(cat "$WORKDIR/freshness-noext-stderr.log")"
cd "$ORIG_PWD" || true

if [[ "$FRESHNESS_NOEXT_EXIT" -eq 0 ]] && ! printf '%s' "$FRESHNESS_NOEXT_STDERR" | grep -qi "deployed .claude/ tree is STALE"; then
  common_test_pass "skill_preflight_update (no .claude-extensions.json): silent on the freshness surface, still returns 0 (CANNOTVERIFY never reads as an alarm)"
else
  common_test_fail "skill_preflight_update (no .claude-extensions.json): expected silence and exit 0, got rc=$FRESHNESS_NOEXT_EXIT stderr=$FRESHNESS_NOEXT_STDERR"
fi

# --- Case: no-abort when the library is not resolvable at either candidate path. Must run in a
# FRESH bash -c subprocess: this suite's own top-of-file `. "$SKILL_BASE"` already defined
# deploy_freshness_stale_names process-wide, so removing a fixture's on-disk copy cannot
# undefine it within the SAME shell. -----------------------------------------------------------
FRESHNESS_NOLIB_ROOT="$WORKDIR/freshness-nolib-fixture"
mkdir -p "$FRESHNESS_NOLIB_ROOT/.claude/scripts" "$FRESHNESS_NOLIB_ROOT/specs"
cp "$SKILL_BASE" "$FRESHNESS_NOLIB_ROOT/.claude/scripts/skill-base.sh"
echo '{"active_projects": []}' > "$FRESHNESS_NOLIB_ROOT/specs/state.json"
# Deliberately no .claude/scripts/lib/ directory at all -- both of skill-base.sh's own candidate
# paths (SKILL_REPO_ROOT-qualified and BASH_SOURCE-relative) resolve underneath this same fixture
# root, so omitting lib/ entirely fails both, reproducing "library not resolvable at either
# candidate path."

NOLIB_STDOUT_FILE="$WORKDIR/freshness-nolib-stdout.log"
if SKILL_REPO_ROOT="$FRESHNESS_NOLIB_ROOT" bash -c '
  set -euo pipefail
  cd "$SKILL_REPO_ROOT"
  # shellcheck disable=SC1091
  source "$SKILL_REPO_ROOT/.claude/scripts/skill-base.sh"
  skill_preflight_update 9999 research sess_test_nolib
  echo "SUBPROCESS_REACHED_END"
' >"$NOLIB_STDOUT_FILE" 2>"$WORKDIR/freshness-nolib-stderr.log"; then
  NOLIB_RC=0
else
  NOLIB_RC=$?
fi
if [[ "$NOLIB_RC" -eq 0 ]] && grep -q "SUBPROCESS_REACHED_END" "$NOLIB_STDOUT_FILE"; then
  common_test_pass "skill_preflight_update under set -e with the freshness library unresolvable at either candidate path: does not abort the caller"
else
  common_test_fail "skill_preflight_update under set -e with the freshness library unresolvable: caller aborted (rc=$NOLIB_RC); see $WORKDIR/freshness-nolib-stderr.log"
fi

# --- Assert no code path added for this surface writes specs/.freshness-warn-streak.json (that
# counter is a consecutive-COMMAND-invocation count owned exclusively by check-deploy-freshness.sh;
# skill_preflight_update must never touch it). Checked across every fixture root used in this
# group, including the WARN case (which is the one most likely to accidentally touch it). ------
STREAK_TOUCHED=false
for _fr in "$FRESHNESS_WARN_ROOT" "$FRESHNESS_NOEXT_ROOT" "$FRESHNESS_NOLIB_ROOT"; do
  if [[ -f "$_fr/specs/.freshness-warn-streak.json" ]]; then
    STREAK_TOUCHED=true
  fi
done
if [[ "$STREAK_TOUCHED" == "false" ]]; then
  common_test_pass "skill_preflight_update's deploy-freshness surface never writes specs/.freshness-warn-streak.json"
else
  common_test_fail "skill_preflight_update's deploy-freshness surface unexpectedly wrote specs/.freshness-warn-streak.json in at least one fixture"
fi

# =====================================================================
# Group 4 (exit-6 deploy-pending annotation): skill_postflight_update's task_dir_override
# parameter (this task's own fix) must reach the exit-6 deploy-pending annotation block without
# relying on the ambient TASK_DIR variable, which /orchestrate's own postflight call sites never
# set. Each case builds its own isolated fixture root (overlap+STALE deploy-gate technique
# adapted from test-postflight-deploy-gate.sh's Case 1 -- that file is not modified), cd's into
# it (skill_postflight_update hardcodes the bare relative path, same discipline as the plain
# Group 4 cases above), and restores $ORIG_PWD afterward. No SKILL_REPO_ROOT override is used.
# =====================================================================
common_test_info "=== skill_postflight_update (exit-6 deploy-pending annotation) ==="

# --- Primary case: 6th positional supplied, TASK_DIR unset (the /orchestrate condition) ---
DEPLOY_GATE_ROOT="$WORKDIR/deploy-gate-fixture"
build_fixture_repo "$DEPLOY_GATE_ROOT"
build_deploy_gate_source_repo "$DEPLOY_GATE_ROOT"
write_deploy_gate_return_meta "$DEPLOY_GATE_ROOT"

cd "$DEPLOY_GATE_ROOT" || { common_test_fail "could not cd into deploy-gate fixture repo (primary case)"; }
unset TASK_DIR
skill_postflight_update 1 "implement" "sess_test_deploygate_primary" "implemented" "" \
  "specs/001_fixture_task" 2>"$WORKDIR/deploygate-primary-stderr.log"
DG_PRIMARY_EXIT=$?
cd "$ORIG_PWD" || true

if [[ "$DG_PRIMARY_EXIT" -eq 6 ]]; then
  common_test_pass "Primary case: exit-6 deploy-pending refusal reached (6th arg supplied, TASK_DIR unset)"
else
  common_test_fail "Primary case: expected exit 6, got $DG_PRIMARY_EXIT (see $WORKDIR/deploygate-primary-stderr.log)"
fi
DG_PRIMARY_PENDING="$(jq -r '.deploy_pending // "MISSING"' "$DEPLOY_GATE_ROOT/specs/001_fixture_task/.return-meta.json" 2>/dev/null)"
if [[ "$DG_PRIMARY_PENDING" == "true" ]]; then
  common_test_pass "Primary case: .return-meta.json gains deploy_pending == true"
else
  common_test_fail "Primary case: expected deploy_pending == true, got '$DG_PRIMARY_PENDING'"
fi
DG_PRIMARY_REASON="$(jq -r '.deploy_pending_reason // "MISSING"' "$DEPLOY_GATE_ROOT/specs/001_fixture_task/.return-meta.json" 2>/dev/null)"
if [[ -n "$DG_PRIMARY_REASON" && "$DG_PRIMARY_REASON" != "MISSING" && "$DG_PRIMARY_REASON" != "null" ]]; then
  common_test_pass "Primary case: deploy_pending_reason is a non-null, non-empty string"
else
  common_test_fail "Primary case: deploy_pending_reason missing/null/empty (got '$DG_PRIMARY_REASON')"
fi

# --- Regression-guard case: 6th arg omitted, TASK_DIR exported (the legacy skill-context path) ---
DEPLOY_GATE_ROOT2="$WORKDIR/deploy-gate-fixture-legacy"
build_fixture_repo "$DEPLOY_GATE_ROOT2"
build_deploy_gate_source_repo "$DEPLOY_GATE_ROOT2"
write_deploy_gate_return_meta "$DEPLOY_GATE_ROOT2"

cd "$DEPLOY_GATE_ROOT2" || { common_test_fail "could not cd into deploy-gate fixture repo (legacy case)"; }
export TASK_DIR="specs/001_fixture_task"
skill_postflight_update 1 "implement" "sess_test_deploygate_legacy" "implemented" \
  2>"$WORKDIR/deploygate-legacy-stderr.log"
DG_LEGACY_EXIT=$?
unset TASK_DIR
cd "$ORIG_PWD" || true

if [[ "$DG_LEGACY_EXIT" -eq 6 ]]; then
  common_test_pass "Regression-guard case: exit-6 reached with 6th arg omitted, TASK_DIR exported (legacy path)"
else
  common_test_fail "Regression-guard case: expected exit 6, got $DG_LEGACY_EXIT (see $WORKDIR/deploygate-legacy-stderr.log)"
fi
DG_LEGACY_PENDING="$(jq -r '.deploy_pending // "MISSING"' "$DEPLOY_GATE_ROOT2/specs/001_fixture_task/.return-meta.json" 2>/dev/null)"
if [[ "$DG_LEGACY_PENDING" == "true" ]]; then
  common_test_pass "Regression-guard case: the default \${6:-\${TASK_DIR:-}} default still reaches the annotation block"
else
  common_test_fail "Regression-guard case: expected deploy_pending == true, got '$DG_LEGACY_PENDING'"
fi

# --- Non-blocking case: neither the 6th argument nor TASK_DIR is set -- still returns 6, never
# errors or crashes (the annotation block stays best-effort). ---
DEPLOY_GATE_ROOT3="$WORKDIR/deploy-gate-fixture-noannotation"
build_fixture_repo "$DEPLOY_GATE_ROOT3"
build_deploy_gate_source_repo "$DEPLOY_GATE_ROOT3"
write_deploy_gate_return_meta "$DEPLOY_GATE_ROOT3"

cd "$DEPLOY_GATE_ROOT3" || { common_test_fail "could not cd into deploy-gate fixture repo (non-blocking case)"; }
unset TASK_DIR
skill_postflight_update 1 "implement" "sess_test_deploygate_noannotation" "implemented" \
  2>"$WORKDIR/deploygate-noannotation-stderr.log"
DG_NOANNOTATION_EXIT=$?
cd "$ORIG_PWD" || true

if [[ "$DG_NOANNOTATION_EXIT" -eq 6 ]]; then
  common_test_pass "Non-blocking case: still returns 6 with neither the 6th argument nor TASK_DIR set (no crash)"
else
  common_test_fail "Non-blocking case: expected exit 6, got $DG_NOANNOTATION_EXIT (see $WORKDIR/deploygate-noannotation-stderr.log)"
fi

# =====================================================================
# Group 4 (implement-target case): skill_preflight_update against target_status="implement" with
# a fixture that actually contains a plan file -- the coverage gap this suite's authoring plan
# names explicitly. Every prior Group 4 case above passes only "plan", which never reaches
# update_plan_file()'s plan-file logic at all (that function early-returns unless
# target_status == "implement"), so this is the first case in this suite that can regress the
# preflight phase auto-advance convenience that plan deletes. Uses its own fixture root, isolated
# from the "plan"-target cases above.
# =====================================================================
common_test_info "=== skill_preflight_update (target_status=implement, with a real plan file) ==="

IMPLEMENT_ROOT="$WORKDIR/lifecycle-implement-fixture"
build_fixture_repo "$IMPLEMENT_ROOT"
# Routed through the fixture's own copy of state-write.sh (the sanctioned state.json writer)
# rather than a hand-rolled `jq ... > tmp && mv` sequence -- see
# scripts/lint/lint-state-writer-boundary.sh's boundary contract, which this suite is not
# exempt from (unlike test-update-task-status.sh's deliberate corrupt-state fixture).
"$IMPLEMENT_ROOT/.claude/scripts/state-write.sh" '.active_projects[0].status = "planned"' \
  --session-id "sess_test_implement_setup"
mkdir -p "$IMPLEMENT_ROOT/specs/001_fixture_task/plans"
cat > "$IMPLEMENT_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md" << 'PLANEOF'
# Implementation Plan: Fixture Task

- **Status**: [NOT STARTED]

## Implementation Phases

### Phase 1: First phase [NOT STARTED]

### Phase 2: Second phase [NOT STARTED]
PLANEOF
IMPLEMENT_PLAN="$IMPLEMENT_ROOT/specs/001_fixture_task/plans/01_fixture-plan.md"
BEFORE_IMPLEMENT_HEADINGS="$(grep -E '^### Phase ' "$IMPLEMENT_PLAN")"

cd "$IMPLEMENT_ROOT" || { common_test_fail "could not cd into implement-target fixture repo"; }
skill_preflight_update 1 "implement" "sess_test_implement" 2>"$WORKDIR/implement-preflight-stderr.log"
IMPLEMENT_PREFLIGHT_EXIT=$?
cd "$ORIG_PWD" || true

AFTER_IMPLEMENT_HEADINGS="$(grep -E '^### Phase ' "$IMPLEMENT_PLAN")"

if [[ "$BEFORE_IMPLEMENT_HEADINGS" == "$AFTER_IMPLEMENT_HEADINGS" ]]; then
  common_test_pass "skill_preflight_update (implement) leaves plan phase headings byte-identical (no dispatch, no advance)"
else
  common_test_fail "skill_preflight_update (implement) changed phase headings unexpectedly -- before:
$BEFORE_IMPLEMENT_HEADINGS
-- after:
$AFTER_IMPLEMENT_HEADINGS"
fi

if grep -q '\[IN PROGRESS\]' "$IMPLEMENT_PLAN"; then
  common_test_fail "skill_preflight_update (implement) left a phase heading marked [IN PROGRESS] -- the deleted auto-advance regressed"
else
  common_test_pass "no phase heading contains [IN PROGRESS] after skill_preflight_update (implement)"
fi

# Positive control (required): proves the wrapper actually reached update_plan_file()'s
# plan-file logic -- without this, the assertions above would pass even if
# update-plan-status.sh/update-phase-status.sh were still missing from build_fixture_repo's copy
# loop and the plan-file write never happened at all.
if [[ "$IMPLEMENT_PREFLIGHT_EXIT" -eq 0 ]]; then
  new_implement_status=$(jq -r '.active_projects[0].status' "$IMPLEMENT_ROOT/specs/state.json" 2>/dev/null)
  if [[ "$new_implement_status" == "implementing" ]]; then
    common_test_pass "Positive control: skill_preflight_update (implement) moved state.json status to 'implementing'"
  else
    common_test_fail "Positive control: expected state.json status 'implementing', got '$new_implement_status' (see $WORKDIR/implement-preflight-stderr.log)"
  fi
else
  common_test_fail "skill_preflight_update (implement) exited $IMPLEMENT_PREFLIGHT_EXIT (see $WORKDIR/implement-preflight-stderr.log)"
fi
if grep -qE '^- \*\*Status\*\*: \[IMPLEMENTING\]' "$IMPLEMENT_PLAN"; then
  common_test_pass "Positive control: plan-level Status line flipped to [IMPLEMENTING] (update_plan_file() was entered, plan file was found)"
else
  common_test_fail "Positive control: plan-level Status line did not flip to [IMPLEMENTING] -- the byte-identity assertions above would be vacuous"
fi

# =====================================================================
# Group 5: skill_get_extension_dir / skill_run_extension_hook -- the extension lifecycle hook
# mechanism's resolver and invocation functions.
#
# SOURCE-STORE-FIRST resolution, deliberately the REVERSE of this suite's own default
# (deployed-tree-first, source-store-fallback) candidate order used for SKILL_BASE above. The
# functions under test here are being changed IN THE SOURCE STORE by the authoring task; the
# deployed copy at .claude/scripts/skill-base.sh is regenerated only by a separate, later
# operator action (<leader>al "Reload All", or deploy-headless.sh) that this task deliberately
# does not perform. A deploy-first resolution would therefore silently exercise the OLD,
# unchanged deployed code and report a misleading PASS here -- exactly the hazard this suite's
# own stale-deploy harness guard above (the "_task_dir" grep, which exits 2 rather than letting a
# stale copy report a false PASS) already exists to prevent, just applied in the opposite
# direction. Each case below sources its chosen copy inside its OWN subshell (never at suite
# level), so the suite-level SKILL_BASE-sourced functions used by every other group above remain
# completely untouched.
# =====================================================================
common_test_info "=== skill_get_extension_dir / skill_run_extension_hook (source-store-first) ==="

HOOK_SKILL_BASE="$(common_test_resolve_subject "skill-base.sh (source-store-first, for the hook mechanism group)" "source-store" \
  "$REPO_ROOT/.claude/scripts/skill-base.sh" \
  "$SCRIPT_DIR/../skill-base.sh")" || exit 2
common_test_declare_subject "$HOOK_SKILL_BASE"
common_test_info "Group 5 exercises: $HOOK_SKILL_BASE"

# ─── fixture: a real object-schema .claude-extensions.json joined with per-extension manifests ──
HOOK_ROOT="$WORKDIR/hook-fixture"
mkdir -p "$HOOK_ROOT/.claude/extensions/fixtureext" "$HOOK_ROOT/.claude/extensions/inactiveext" \
  "$HOOK_ROOT/.claude/scripts"
cat > "$HOOK_ROOT/.claude-extensions.json" << 'EOF'
{"version":"1.0.0","extensions":{"fixtureext":{"status":"active"},"inactiveext":{"status":"inactive"}}}
EOF
cat > "$HOOK_ROOT/.claude/extensions/fixtureext/manifest.json" << 'EOF'
{
  "task_type": "hookfixturetype",
  "hooks": {
    "preflight": "hook-sentinel.sh",
    "postflight": "scripts/hook-sentinel.sh",
    "context_injection": "scripts/hook-badrc.sh",
    "verification": "scripts/does-not-exist.sh"
  }
}
EOF
cat > "$HOOK_ROOT/.claude/extensions/inactiveext/manifest.json" << 'EOF'
{"task_type": "inactivetype", "hooks": {}}
EOF
cat > "$HOOK_ROOT/.claude/scripts/hook-sentinel.sh" << EOF
#!/usr/bin/env bash
echo "sentinel" > "$WORKDIR/hook-sentinel-fired"
exit 0
EOF
cat > "$HOOK_ROOT/.claude/scripts/hook-badrc.sh" << 'EOF'
#!/usr/bin/env bash
exit 7
EOF
chmod +x "$HOOK_ROOT/.claude/scripts/hook-sentinel.sh" "$HOOK_ROOT/.claude/scripts/hook-badrc.sh"

HOOK_NOEXT_ROOT="$WORKDIR/hook-noext-fixture"
mkdir -p "$HOOK_NOEXT_ROOT"

# ─── subshell helpers: source HOOK_SKILL_BASE fresh inside the subshell each time, never at suite
# level, so these cases can never leak their resolution order into any later group. ────────────
run_resolver_case() {
  local fixture_root="$1" task_type="$2"
  (
    cd "$fixture_root" || exit 2
    # shellcheck disable=SC1090
    . "$HOOK_SKILL_BASE"
    skill_get_extension_dir "$task_type"
  )
}

run_hook_case() {
  local fixture_root="$1"; shift
  (
    cd "$fixture_root" || exit 2
    # shellcheck disable=SC1090
    . "$HOOK_SKILL_BASE"
    skill_run_extension_hook "$@" >"$WORKDIR/hook-case-stdout.log" 2>"$WORKDIR/hook-case-stderr.log"
    func_rc=$?
    printf 'RC=%s;STATUS=%s;NAME=%s;PATH=%s;FUNC_RC=%s\n' \
      "${SKILL_HOOK_LAST_RC}" "${SKILL_HOOK_LAST_STATUS}" "${SKILL_HOOK_LAST_NAME}" \
      "${SKILL_HOOK_LAST_PATH}" "$func_rc"
  )
}

# --- resolver hit ---------------------------------------------------------------------------
RESOLVER_HIT=$(run_resolver_case "$HOOK_ROOT" "hookfixturetype")
if [[ "$RESOLVER_HIT" == ".claude/extensions/fixtureext" ]]; then
  common_test_pass "skill_get_extension_dir resolves a matching active task_type to its extension dir"
else
  common_test_fail "skill_get_extension_dir (hit): expected '.claude/extensions/fixtureext', got '$RESOLVER_HIT'"
fi

# --- resolver miss: unknown task_type -------------------------------------------------------
RESOLVER_MISS=$(run_resolver_case "$HOOK_ROOT" "no-such-type")
if [[ -z "$RESOLVER_MISS" ]]; then
  common_test_pass "skill_get_extension_dir returns empty for an unknown task_type"
else
  common_test_fail "skill_get_extension_dir (miss): expected empty, got '$RESOLVER_MISS'"
fi

# --- resolver miss: extension present but status != active ---------------------------------
RESOLVER_INACTIVE=$(run_resolver_case "$HOOK_ROOT" "inactivetype")
if [[ -z "$RESOLVER_INACTIVE" ]]; then
  common_test_pass "skill_get_extension_dir does not match an extension whose status is not active"
else
  common_test_fail "skill_get_extension_dir (inactive): expected empty, got '$RESOLVER_INACTIVE'"
fi

# --- resolver safety: no .claude-extensions.json at all -------------------------------------
RESOLVER_NOEXT=$(run_resolver_case "$HOOK_NOEXT_ROOT" "hookfixturetype")
RESOLVER_NOEXT_RC=$?
if [[ -z "$RESOLVER_NOEXT" && "$RESOLVER_NOEXT_RC" -eq 0 ]]; then
  common_test_pass "skill_get_extension_dir with no .claude-extensions.json at all returns empty and exits 0"
else
  common_test_fail "skill_get_extension_dir (no extensions.json): expected empty/exit 0, got '$RESOLVER_NOEXT' / rc=$RESOLVER_NOEXT_RC"
fi

# --- hook fires: bare filename form ---------------------------------------------------------
rm -f "$WORKDIR/hook-sentinel-fired"
HOOK_FIRE=$(run_hook_case "$HOOK_ROOT" "preflight" 1 hookfixturetype specs/001_x sess_test implement)
if [[ -f "$WORKDIR/hook-sentinel-fired" ]] && [[ "$HOOK_FIRE" == "RC=0;STATUS=ran;NAME=preflight;PATH=.claude/scripts/hook-sentinel.sh;FUNC_RC=0" ]]; then
  common_test_pass "skill_run_extension_hook fires a declared hook (bare filename form), RC=0, STATUS=ran"
else
  common_test_fail "skill_run_extension_hook (hook fires, bare form): sentinel-written=$( [[ -f "$WORKDIR/hook-sentinel-fired" ]] && echo yes || echo no), got '$HOOK_FIRE'"
fi

# --- prefixed-path tolerance: scripts/<name>.sh form resolves identically -------------------
rm -f "$WORKDIR/hook-sentinel-fired"
HOOK_FIRE_PREFIXED=$(run_hook_case "$HOOK_ROOT" "postflight" 1 hookfixturetype specs/001_x sess_test implement)
if [[ -f "$WORKDIR/hook-sentinel-fired" ]] && [[ "$HOOK_FIRE_PREFIXED" == "RC=0;STATUS=ran;NAME=postflight;PATH=.claude/scripts/hook-sentinel.sh;FUNC_RC=0" ]]; then
  common_test_pass "skill_run_extension_hook resolves the scripts/-prefixed manifest form identically (nix/nvim's actual form)"
else
  common_test_fail "skill_run_extension_hook (prefixed-path tolerance): sentinel-written=$( [[ -f "$WORKDIR/hook-sentinel-fired" ]] && echo yes || echo no), got '$HOOK_FIRE_PREFIXED'"
fi

# --- rc observable: non-zero hook exit, function still returns 0 ---------------------------
HOOK_BADRC=$(run_hook_case "$HOOK_ROOT" "context_injection" 1 hookfixturetype specs/001_x sess_test implement)
if [[ "$HOOK_BADRC" == "RC=7;STATUS=ran;NAME=context_injection;PATH=.claude/scripts/hook-badrc.sh;FUNC_RC=0" ]]; then
  common_test_pass "skill_run_extension_hook makes a non-zero hook exit observable (RC=7) while the function itself still returns 0"
else
  common_test_fail "skill_run_extension_hook (rc observable): got '$HOOK_BADRC'"
fi
if grep -q "WARNING.*exited non-zero" "$WORKDIR/hook-case-stdout.log" 2>/dev/null; then
  common_test_pass "skill_run_extension_hook prints the existing non-blocking WARNING on a non-zero exit"
else
  common_test_fail "skill_run_extension_hook (rc observable): expected non-blocking WARNING on stdout, got: $(cat "$WORKDIR/hook-case-stdout.log" 2>/dev/null)"
fi

# --- loud skip + reset discipline: a declared hook resolving to a missing/non-executable script
# emits the NOTE on stderr and still returns 0 -- run immediately after the non-zero case above
# so this ALSO proves a subsequent skipped invocation does not leak the prior run's RC=7. -----
HOOK_LOUDSKIP=$(run_hook_case "$HOOK_ROOT" "verification" 1 hookfixturetype specs/001_x sess_test implement)
if [[ "$HOOK_LOUDSKIP" == "RC=;STATUS=skipped_not_executable;NAME=verification;PATH=.claude/scripts/does-not-exist.sh;FUNC_RC=0" ]]; then
  common_test_pass "skill_run_extension_hook resets RC/STATUS on a subsequent skipped invocation (no leak of the prior RC=7); STATUS=skipped_not_executable"
else
  common_test_fail "skill_run_extension_hook (loud skip / reset discipline): got '$HOOK_LOUDSKIP'"
fi
if grep -q "^NOTE:.*hook skipped" "$WORKDIR/hook-case-stderr.log" 2>/dev/null; then
  common_test_pass "skill_run_extension_hook emits a loud one-line NOTE on stderr for a missing/non-executable resolved hook"
else
  common_test_fail "skill_run_extension_hook (loud skip): expected a NOTE on stderr, got: $(cat "$WORKDIR/hook-case-stderr.log" 2>/dev/null)"
fi

# =====================================================================
# Group 6: skill_read_artifact_number -- direct per-mode resolution matrix. SOURCE-STORE-FIRST
# resolution (ARTIFACT_SKILL_BASE below), the same deliberate reversal Group 5 above already
# documents in full: this function is being changed IN THE SOURCE STORE by the authoring task,
# and the deployed copy at .claude/scripts/skill-base.sh is regenerated only by a later,
# separate operator action this task does not perform. A deploy-first resolution would silently
# exercise the OLD, unfixed code and report a misleading PASS. Each case sources its chosen copy
# fresh inside its OWN subshell (never at suite level), so the suite-level SKILL_BASE-sourced
# functions used by every other group above remain completely untouched.
# =====================================================================
common_test_info "=== skill_read_artifact_number (source-store-first) ==="

ARTIFACT_SKILL_BASE="$(common_test_resolve_subject "skill-base.sh (source-store-first, for the artifact-round group)" "source-store" \
  "$REPO_ROOT/.claude/scripts/skill-base.sh" \
  "$SCRIPT_DIR/../skill-base.sh")" || exit 2
common_test_declare_subject "$ARTIFACT_SKILL_BASE"
common_test_info "Group 6 exercises: $ARTIFACT_SKILL_BASE"

# ─── subshell helper: source ARTIFACT_SKILL_BASE fresh each time, cd into the fixture root so
# the function's bare-relative `specs/state.json` read and its TASK_DIR-or-reconstructed scan
# root both resolve inside the fixture, never against the real repo. Echoes
# "ARTIFACT_NUMBER ARTIFACT_PADDED" on stdout. ──────────────────────────────────────────────────
run_artifact_case() {
  local fixture_root="$1" task_num="$2" padded="$3" project="$4" mode="$5" task_dir_override="${6:-}"
  (
    cd "$fixture_root" || exit 2
    # shellcheck disable=SC1090
    . "$ARTIFACT_SKILL_BASE"
    if [ -n "$task_dir_override" ]; then
      TASK_DIR="$task_dir_override"
    fi
    skill_read_artifact_number "$task_num" "$padded" "$project" "reports/" "$mode"
    printf '%s %s\n' "$ARTIFACT_NUMBER" "$ARTIFACT_PADDED"
  )
}

# --- absent field, reports/01_*.md present -> 2 / 1 -----------------------------------------
ARN_ROOT_A="$WORKDIR/artifact-fixture-a"
mkdir -p "$ARN_ROOT_A/specs/001_artifact_fixture/reports"
printf '# fixture report\n' > "$ARN_ROOT_A/specs/001_artifact_fixture/reports/01_x.md"
cat > "$ARN_ROOT_A/specs/state.json" << 'EOF'
{"active_projects": [{"project_number": 1, "project_name": "artifact_fixture", "status": "implementing"}]}
EOF
ARN_A_CURRENT="$(run_artifact_case "$ARN_ROOT_A" 1 "001" "artifact_fixture" "current")"
ARN_A_PREV="$(run_artifact_case "$ARN_ROOT_A" 1 "001" "artifact_fixture" "prev")"
if [[ "$ARN_A_CURRENT" == "2 02" ]]; then
  common_test_pass "skill_read_artifact_number (absent field, 01 present, current): ARTIFACT_NUMBER=2, ARTIFACT_PADDED=02"
else
  common_test_fail "skill_read_artifact_number (absent field, 01 present, current): got '$ARN_A_CURRENT', expected '2 02'"
fi
if [[ "$ARN_A_PREV" == "1 01" ]]; then
  common_test_pass "skill_read_artifact_number (absent field, 01 present, prev): ARTIFACT_NUMBER=1, ARTIFACT_PADDED=01"
else
  common_test_fail "skill_read_artifact_number (absent field, 01 present, prev): got '$ARN_A_PREV', expected '1 01'"
fi

# --- absent field, empty task directory -> 1 / 1 (no behaviour change for a fresh task) -----
ARN_ROOT_B="$WORKDIR/artifact-fixture-b"
mkdir -p "$ARN_ROOT_B/specs/002_empty_fixture"
cat > "$ARN_ROOT_B/specs/state.json" << 'EOF'
{"active_projects": [{"project_number": 2, "project_name": "empty_fixture", "status": "researched"}]}
EOF
ARN_B_CURRENT="$(run_artifact_case "$ARN_ROOT_B" 2 "002" "empty_fixture" "current")"
ARN_B_PREV="$(run_artifact_case "$ARN_ROOT_B" 2 "002" "empty_fixture" "prev")"
if [[ "$ARN_B_CURRENT" == "1 01" && "$ARN_B_PREV" == "1 01" ]]; then
  common_test_pass "skill_read_artifact_number (absent field, empty task dir): both modes resolve 1 / 01"
else
  common_test_fail "skill_read_artifact_number (absent field, empty task dir): got current='$ARN_B_CURRENT' prev='$ARN_B_PREV', expected '1 01' / '1 01'"
fi

# --- counter-present regression pin: next_artifact_number=2, reports/01_*.md present ---------
# -- identical to the behaviour before this task's change, pinned here at unit level.
ARN_ROOT_C="$WORKDIR/artifact-fixture-c"
mkdir -p "$ARN_ROOT_C/specs/003_counter_fixture/reports"
printf '# fixture report\n' > "$ARN_ROOT_C/specs/003_counter_fixture/reports/01_x.md"
cat > "$ARN_ROOT_C/specs/state.json" << 'EOF'
{"active_projects": [{"project_number": 3, "project_name": "counter_fixture", "status": "implementing", "next_artifact_number": 2}]}
EOF
ARN_C_CURRENT="$(run_artifact_case "$ARN_ROOT_C" 3 "003" "counter_fixture" "current")"
ARN_C_PREV="$(run_artifact_case "$ARN_ROOT_C" 3 "003" "counter_fixture" "prev")"
if [[ "$ARN_C_CURRENT" == "2 02" && "$ARN_C_PREV" == "1 01" ]]; then
  common_test_pass "skill_read_artifact_number (counter-present pin: next=2, 01 present): current=2/02, prev=1/01 unchanged"
else
  common_test_fail "skill_read_artifact_number (counter-present pin): got current='$ARN_C_CURRENT' prev='$ARN_C_PREV', expected '2 02' / '1 01'"
fi

# --- max-prefix, not count: absent field, reports/01_*.md and reports/03_*.md (a gap) -> 4 / 3
ARN_ROOT_D="$WORKDIR/artifact-fixture-d"
mkdir -p "$ARN_ROOT_D/specs/004_gap_fixture/reports"
printf '# fixture report\n' > "$ARN_ROOT_D/specs/004_gap_fixture/reports/01_x.md"
printf '# fixture report gap\n' > "$ARN_ROOT_D/specs/004_gap_fixture/reports/03_x.md"
cat > "$ARN_ROOT_D/specs/state.json" << 'EOF'
{"active_projects": [{"project_number": 4, "project_name": "gap_fixture", "status": "implementing"}]}
EOF
ARN_D_CURRENT="$(run_artifact_case "$ARN_ROOT_D" 4 "004" "gap_fixture" "current")"
ARN_D_PREV="$(run_artifact_case "$ARN_ROOT_D" 4 "004" "gap_fixture" "prev")"
if [[ "$ARN_D_CURRENT" == "4 04" && "$ARN_D_PREV" == "3 03" ]]; then
  common_test_pass "skill_read_artifact_number (gap: 01,03 present): current=4/04, prev=3/03 (max-prefix+1, not file count)"
else
  common_test_fail "skill_read_artifact_number (gap): got current='$ARN_D_CURRENT' prev='$ARN_D_PREV', expected '4 04' / '3 03'"
fi

# --- self-healing counter: next_artifact_number=1 (behind disk), reports/02_*.md present -> 3 / 2
ARN_ROOT_E="$WORKDIR/artifact-fixture-e"
mkdir -p "$ARN_ROOT_E/specs/005_behind_fixture/reports"
printf '# fixture report round 2\n' > "$ARN_ROOT_E/specs/005_behind_fixture/reports/02_x.md"
cat > "$ARN_ROOT_E/specs/state.json" << 'EOF'
{"active_projects": [{"project_number": 5, "project_name": "behind_fixture", "status": "implementing", "next_artifact_number": 1}]}
EOF
ARN_E_CURRENT="$(run_artifact_case "$ARN_ROOT_E" 5 "005" "behind_fixture" "current")"
ARN_E_PREV="$(run_artifact_case "$ARN_ROOT_E" 5 "005" "behind_fixture" "prev")"
if [[ "$ARN_E_CURRENT" == "3 03" && "$ARN_E_PREV" == "2 02" ]]; then
  common_test_pass "skill_read_artifact_number (counter behind disk: next=1, 02 present): current=3/03, prev=2/02 (self-healing)"
else
  common_test_fail "skill_read_artifact_number (counter behind disk): got current='$ARN_E_CURRENT' prev='$ARN_E_PREV', expected '3 03' / '2 02'"
fi

# --- archive-aware: ambient TASK_DIR honoured as the scan root rather than the reconstructed
# active-only path. No active specs/{padded}_{project}/ directory exists at all; the task's
# record lives only in specs/archive/state.json, and its artifacts live under
# specs/archive/{NNN}_{slug}/reports/.
ARN_ROOT_F="$WORKDIR/artifact-fixture-f"
mkdir -p "$ARN_ROOT_F/specs/archive/006_archived_fixture/reports"
printf '# fixture report (archived)\n' > "$ARN_ROOT_F/specs/archive/006_archived_fixture/reports/01_x.md"
cat > "$ARN_ROOT_F/specs/state.json" << 'EOF'
{"active_projects": []}
EOF
cat > "$ARN_ROOT_F/specs/archive/state.json" << 'EOF'
{"archived_projects": [{"project_number": 6, "project_name": "archived_fixture", "status": "completed"}]}
EOF
ARN_F_CURRENT="$(run_artifact_case "$ARN_ROOT_F" 6 "006" "archived_fixture" "current" "specs/archive/006_archived_fixture")"
if [[ "$ARN_F_CURRENT" == "2 02" ]]; then
  common_test_pass "skill_read_artifact_number (archive-aware): honours ambient TASK_DIR (specs/archive/...) as the scan root, resolving 2/02 against the archived report, not an active-only reconstruction"
else
  common_test_fail "skill_read_artifact_number (archive-aware): got '$ARN_F_CURRENT', expected '2 02'"
fi

# =====================================================================
# Group 7: skill_read_metadata's state-claim-staleness comparator (STATE_CLAIM_STALE)
# =====================================================================
# Resolved source-store-first, same rationale as the skill_read_artifact_number group above:
# this comparator was added to the source-store copy and has not yet been redeployed, so a
# deploy-tree-first resolution would silently exercise the OLD (pre-comparator) code and report
# a misleading PASS. See context/contracts/state-claim-freshness.md for the full field/comparator
# contract this group exercises.
common_test_info "=== skill_read_metadata: state_claim_reads / STATE_CLAIM_STALE comparator ==="

STATE_CLAIM_SKILL_BASE="$(common_test_resolve_subject "skill-base.sh (source-store-first, for the state_claim_reads group)" "source-store" \
  "$REPO_ROOT/.claude/scripts/skill-base.sh" \
  "$SCRIPT_DIR/../skill-base.sh")" || exit 2
common_test_declare_subject "$STATE_CLAIM_SKILL_BASE"
common_test_info "Group 7 exercises: $STATE_CLAIM_SKILL_BASE"

# ─── fixture builder: build_fixture_repo's shape, plus system-defect-record.sh's own dependency
# chain (events-append.sh, events-query.sh, the recursion-guard critical-paths data file, and a
# minimal agent-system/extensions/core/agents/ tree so --dispatched-agent resolution succeeds)
# copied in -- the "stale" case below exercises that chain for real, not a stub.
#
# system-defect-record.sh specifically is copied source-store-first (same rationale as
# STATE_CLAIM_SKILL_BASE above): its own STATE_CLAIM_STALE enum entry was added to the
# source-store copy and has not yet been redeployed, so copying the deployed (stale) copy here
# would make every call below REFUSE with "invalid --defect-class" and silently report a
# misleading PASS for the wrong reason. events-append.sh/events-query.sh are unmodified by this
# task, so the deploy-tree copy is fine for those two. ───────────────────────────────────────
build_state_claim_fixture() {
  local root="$1"
  build_fixture_repo "$root"
  mkdir -p "$root/.claude/context/reference" "$root/agent-system/extensions/core/agents"
  cp "$SCRIPT_DIR/../system-defect-record.sh" "$root/.claude/scripts/system-defect-record.sh"
  chmod +x "$root/.claude/scripts/system-defect-record.sh"
  for f in events-append.sh events-query.sh; do
    cp "$DEPLOY_SCRIPTS_SRC/$f" "$root/.claude/scripts/$f"
    chmod +x "$root/.claude/scripts/$f"
  done
  cp "$REPO_ROOT/.claude/context/reference/orchestrator-critical-paths.json" \
     "$root/.claude/context/reference/orchestrator-critical-paths.json"
  printf '# fixture agent stub\n' > "$root/agent-system/extensions/core/agents/general-implementation-agent.md"
  mkdir -p "$root/specs/001_fixture_task"
}

# subshell helper: source STATE_CLAIM_SKILL_BASE fresh, cd into the fixture root so the bare
# relative `specs/state.json` read (both the comparator's own live-mtime stat and
# system-defect-record.sh's STATE_FILE) and the `.claude/scripts/system-defect-record.sh` call
# resolve inside the fixture, never against the real repo. Echoes SUBAGENT_STATUS on stdout;
# stderr is redirected to $2 for the caller to inspect separately. ──────────────────────────────
run_state_claim_case() {
  local fixture_root="$1" stderr_capture="$2"
  (
    cd "$fixture_root" || exit 2
    # shellcheck disable=SC1090
    . "$STATE_CLAIM_SKILL_BASE"
    skill_read_metadata "001" "fixture_task" 2>"$stderr_capture"
    printf '%s\n' "$SUBAGENT_STATUS"
  )
}

# --- Case 1: absent state_claim_reads field -> silent (no warning, SUBAGENT_STATUS passes
# through unchanged) ---
SCR_ROOT_A="$WORKDIR/state-claim-fixture-a"
build_state_claim_fixture "$SCR_ROOT_A"
cat > "$SCR_ROOT_A/specs/001_fixture_task/.return-meta.json" << 'EOF'
{"status":"implemented","artifacts":[{"type":"summary","path":"specs/001_fixture_task/summaries/01_x.md"}]}
EOF
SCR_A_STDERR="$WORKDIR/state-claim-a.stderr"
SCR_A_STATUS="$(run_state_claim_case "$SCR_ROOT_A" "$SCR_A_STDERR")"
if [[ "$SCR_A_STATUS" == "implemented" ]] && ! grep -q "STATE_CLAIM_STALE" "$SCR_A_STDERR"; then
  common_test_pass "skill_read_metadata: absent state_claim_reads is silent (no STATE_CLAIM_STALE warning), SUBAGENT_STATUS passes through unchanged"
else
  common_test_fail "skill_read_metadata: absent state_claim_reads -- expected silent passthrough, got SUBAGENT_STATUS='$SCR_A_STATUS'" "$(cat "$SCR_A_STDERR")"
fi

# --- Case 2: a fresh entry (read_mtime == live mtime) -> silent ---
SCR_ROOT_B="$WORKDIR/state-claim-fixture-b"
build_state_claim_fixture "$SCR_ROOT_B"
SCR_B_LIVE_MTIME=$(stat -c %Y "$SCR_ROOT_B/specs/state.json" 2>/dev/null || stat -f %m "$SCR_ROOT_B/specs/state.json" 2>/dev/null || echo 0)
cat > "$SCR_ROOT_B/specs/001_fixture_task/.return-meta.json" <<EOF
{"status":"implemented","artifacts":[{"type":"summary","path":"specs/001_fixture_task/summaries/01_x.md"}],"state_claim_reads":[{"path":"specs/state.json","read_mtime":$SCR_B_LIVE_MTIME,"read_at":"2026-01-01T00:00:00Z","claim":"the fixture project is still at status researching"}]}
EOF
SCR_B_STDERR="$WORKDIR/state-claim-b.stderr"
SCR_B_STATUS="$(run_state_claim_case "$SCR_ROOT_B" "$SCR_B_STDERR")"
if [[ "$SCR_B_STATUS" == "implemented" ]] && ! grep -q "STATE_CLAIM_STALE" "$SCR_B_STDERR"; then
  common_test_pass "skill_read_metadata: a fresh state_claim_reads entry (read_mtime == live mtime) is silent"
else
  common_test_fail "skill_read_metadata: fresh entry -- expected silent, got SUBAGENT_STATUS='$SCR_B_STATUS'" "$(cat "$SCR_B_STDERR")"
fi

# --- Case 3: a stale entry (read_mtime predates live mtime) -> STATE_CLAIM_STALE warning plus a
# durable defect record, while SUBAGENT_STATUS (what postflight reads) is left untouched ---
SCR_ROOT_C="$WORKDIR/state-claim-fixture-c"
build_state_claim_fixture "$SCR_ROOT_C"
SCR_C_LIVE_MTIME=$(stat -c %Y "$SCR_ROOT_C/specs/state.json" 2>/dev/null || stat -f %m "$SCR_ROOT_C/specs/state.json" 2>/dev/null || echo 0)
SCR_C_STALE_MTIME=$((SCR_C_LIVE_MTIME - 3600))
cat > "$SCR_ROOT_C/specs/001_fixture_task/.return-meta.json" <<EOF
{"status":"implemented","artifacts":[{"type":"summary","path":"specs/001_fixture_task/summaries/01_x.md"}],"metadata":{"agent_type":"general-implementation-agent"},"state_claim_reads":[{"path":"specs/state.json","read_mtime":$SCR_C_STALE_MTIME,"read_at":"2026-01-01T00:00:00Z","claim":"the fixture project is still at status researching"}]}
EOF
SCR_C_STDERR="$WORKDIR/state-claim-c.stderr"
SCR_C_STATUS="$(run_state_claim_case "$SCR_ROOT_C" "$SCR_C_STDERR")"
SCR_C_RECORDED="$(cd "$SCR_ROOT_C" && jq -c 'select(.event_type=="system_defect" and .detail.defect_class=="STATE_CLAIM_STALE")' specs/events.jsonl 2>/dev/null)"
if [[ "$SCR_C_STATUS" == "implemented" ]] && grep -q "STATE_CLAIM_STALE" "$SCR_C_STDERR" && [[ -n "$SCR_C_RECORDED" ]]; then
  common_test_pass "skill_read_metadata: a stale state_claim_reads entry for specs/state.json produces a STATE_CLAIM_STALE warning and a durable defect record, while SUBAGENT_STATUS is untouched"
else
  common_test_fail "skill_read_metadata: stale entry -- expected warning+record with SUBAGENT_STATUS untouched, got SUBAGENT_STATUS='$SCR_C_STATUS', recorded='$SCR_C_RECORDED'" "$(cat "$SCR_C_STDERR")"
fi

# --- Case 4: an entry naming a path other than specs/state.json is carried through unexamined
# -- no warning, no record, regardless of how stale its read_mtime is ---
SCR_ROOT_D="$WORKDIR/state-claim-fixture-d"
build_state_claim_fixture "$SCR_ROOT_D"
cat > "$SCR_ROOT_D/specs/001_fixture_task/.return-meta.json" << 'EOF'
{"status":"implemented","artifacts":[{"type":"summary","path":"specs/001_fixture_task/summaries/01_x.md"}],"metadata":{"agent_type":"general-implementation-agent"},"state_claim_reads":[{"path":"specs/some-other-file.json","read_mtime":0,"read_at":"2020-01-01T00:00:00Z","claim":"an assertion about a different file"}]}
EOF
SCR_D_STDERR="$WORKDIR/state-claim-d.stderr"
SCR_D_STATUS="$(run_state_claim_case "$SCR_ROOT_D" "$SCR_D_STDERR")"
SCR_D_RECORDED="$(cd "$SCR_ROOT_D" && jq -c 'select(.event_type=="system_defect" and .detail.defect_class=="STATE_CLAIM_STALE")' specs/events.jsonl 2>/dev/null)"
if [[ "$SCR_D_STATUS" == "implemented" ]] && ! grep -q "STATE_CLAIM_STALE" "$SCR_D_STDERR" && [[ -z "$SCR_D_RECORDED" ]]; then
  common_test_pass "skill_read_metadata: a state_claim_reads entry naming a path other than specs/state.json is carried through unexamined -- no warning, no record"
else
  common_test_fail "skill_read_metadata: non-state.json path entry -- expected silent passthrough, got SUBAGENT_STATUS='$SCR_D_STATUS', recorded='$SCR_D_RECORDED'" "$(cat "$SCR_D_STDERR")"
fi

# =====================================================================
# Real-tree contamination guard: this suite must never leave a NEW mark on the actual repo's
# specs/ tree relative to the pre-suite baseline, no matter which group ran. Delta check, not an
# absolute-emptiness check -- see the BASELINE_SPECS_STATUS comment above for why.
# =====================================================================
common_test_info "=== contamination guard ==="
FINAL_SPECS_STATUS="$(cd "$REPO_ROOT" && git status --short specs/ 2>/dev/null)"
if [[ "$FINAL_SPECS_STATUS" == "$BASELINE_SPECS_STATUS" ]]; then
  common_test_pass "real specs/ tree status is unchanged relative to this suite's pre-run baseline"
else
  common_test_fail "real specs/ tree status changed during this suite (baseline vs. final differ) -- baseline:
$BASELINE_SPECS_STATUS
-- final:
$FINAL_SPECS_STATUS"
fi

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: $PASSED passed, $FAILED failed"
echo ""
echo "Residual (uncovered by this suite, out of scope per this suite's own authoring plan):"
echo "  _events_append_observable,"
echo "  skill_validate_input, skill_create_postflight_marker, skill_context_injection,"
echo "  skill_validate_artifact,"
echo "  skill_corroborate_phase_counts (already covered by test-corroborate-phase-counts.sh)."
echo "  skill_propagate_completion_summary is now covered by Group 3a above (write-when-"
echo "  non-empty, meta suppression, and the empty/[] guard)."
echo "  skill_validate_task_artifacts is now covered by test-gate-out-repair-reporting.sh"
echo "  (its SKILL_VALIDATE_* aggregation globals and command-gate-out.sh's report/events leg)."
echo "  skill_get_extension_dir and skill_run_extension_hook are now covered by Group 5 above"
echo "  (source-store-first resolver/hook-mechanism coverage against the real object schema)."
echo "  skill_read_artifact_number is now covered by Group 6 above (source-store-first"
echo "  per-mode resolution matrix: absent field, empty task dir, counter-present pin, sequence"
echo "  gap, behind-counter self-heal, and the archive-aware TASK_DIR scan root)."
echo "  skill_read_metadata's state_claim_reads / STATE_CLAIM_STALE comparator is now covered by"
echo "  Group 7 above (source-store-first: absent field, fresh entry, stale entry with a real"
echo "  warning-plus-record round trip through system-defect-record.sh, and a non-state.json"
echo "  path entry carried through unexamined)."

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0

#!/usr/bin/env bash
# test-force-phases.sh - Regression suite for A2 (phase-forcing flags on /orchestrate):
# parse-command-args.sh's FORCE_PHASES_FLAG accumulation, status-vocabulary.sh's rank helpers,
# skill_postflight_update's monotonic-max clamp (positional 7), and
# orchestrate-stage5-postflight.sh's artifact-round advance (force_invoked, positional 20).
#
# Structural model: reuses test-skill-base-lifecycle.sh's STRUCTURAL conventions verbatim
# (mktemp -d WORKDIR with an EXIT-trap cleanup, sourced -- not subprocessed -- library files,
# pass()/fail()/info() helpers with integer counters, an isolated fixture repo under WORKDIR,
# exit 0 all-pass / 1 any-fail / 2 environment error). This is a NEW, separate test file
# (test-skill-base-lifecycle.sh is owned by a sibling task landing concurrently) -- not an
# extension of that suite.
#
# CANDIDATE-RESOLUTION MODE (deliberate, and the reason this suite cannot just copy the
# sibling's deploy-tree-first calls verbatim): this repository's .claude/ tree is a gitignored,
# disposable deploy artifact regenerated from agent-system/extensions/**. Every relevant loader in
# this codebase (including the sibling suite above) resolves DEPLOY-TREE-FIRST, source-store
# fallback -- correct for a suite validating what actually runs in production. This suite instead
# tests a PRE-DEPLOY SOURCE-STORE EDIT, a different question: did A2 land correctly in the four
# files this task edits? Resolving deploy-tree-first here would make this suite silently
# vacuous -- it would validate the OLD, undeployed-against copy and report a false green on a
# source-store regression. So for exactly the four files this task edits --
# scripts/skill-base.sh, scripts/lib/status-vocabulary.sh,
# scripts/orchestrate-stage5-postflight.sh, and scripts/parse-command-args.sh -- resolution below
# uses common_test_resolve_subject (lib/common.sh) with mode=source-store, a hard
# correctness requirement never overridden by CORE_TEST_SUBJECT_MODE. Every OTHER fixture
# dependency
# (update-task-status.sh, state-write.sh, task-lock.sh, generate-todo.sh, deploy-root-guard.sh,
# update-plan-status.sh, update-phase-status.sh, and the rest of lib/*.sh) keeps the existing
# deploy-tree provenance -- those are not under test here, and inverting their resolution too
# would just substitute one untested assumption for another.
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error (a
# required library/script was not found at any candidate path, OR the harness-sanity case
# detected a wrong-copy load -- see that case below for why it is exit 2, not exit 1).

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
# Same depth-independent REPO_ROOT resolution the sibling suite uses (git worktree root first,
# fixed-depth fallback second) -- this suite lives at the identical depth under both the
# source-store and deployed trees, so the same fallback arithmetic applies unchanged.
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

SOURCE_STORE_SCRIPTS="$REPO_ROOT/agent-system/extensions/core/scripts"
DEPLOY_SCRIPTS_SRC="$REPO_ROOT/.claude/scripts"

# resolve_inverted (source-store first, deploy fallback) is replaced by
# common_test_resolve_subject's mode=source-store below: this suite's own harness-sanity check
# (further down) already requires a source-store-only resolution and exits 2 on anything else,
# so mode=source-store's strict no-fallback semantics are equivalent in observable behavior --
# a missing source-store copy fails loudly either way, never silently substituting the deployed
# copy for these task-edited files.

SKILL_BASE="$(common_test_resolve_subject "skill-base.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/skill-base.sh" "$SOURCE_STORE_SCRIPTS/skill-base.sh")" || exit 2
STATUS_VOCAB="$(common_test_resolve_subject "lib/status-vocabulary.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/status-vocabulary.sh" "$SOURCE_STORE_SCRIPTS/lib/status-vocabulary.sh")" || exit 2
STAGE5_POSTFLIGHT="$(common_test_resolve_subject "orchestrate-stage5-postflight.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/orchestrate-stage5-postflight.sh" "$SOURCE_STORE_SCRIPTS/orchestrate-stage5-postflight.sh")" || exit 2
PARSE_ARGS="$(common_test_resolve_subject "parse-command-args.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/parse-command-args.sh" "$SOURCE_STORE_SCRIPTS/parse-command-args.sh")" || exit 2
common_test_declare_subject "$SKILL_BASE"
common_test_declare_subject "$STATUS_VOCAB"
common_test_declare_subject "$STAGE5_POSTFLIGHT"
common_test_declare_subject "$PARSE_ARGS"

if [[ ! -d "$DEPLOY_SCRIPTS_SRC" ]]; then
  echo "ERROR: deployed scripts tree not found at $DEPLOY_SCRIPTS_SRC -- this suite needs a" >&2
  echo "       real deployed .claude/scripts/ tree to copy the non-task-edited dependency" >&2
  echo "       chain (state-write.sh, task-lock.sh, update-task-status.sh, lib/*.sh) from." >&2
  exit 2
fi
for req in update-task-status.sh state-write.sh task-lock.sh generate-todo.sh deploy-root-guard.sh \
           update-plan-status.sh update-phase-status.sh; do
  if [[ ! -f "$DEPLOY_SCRIPTS_SRC/$req" ]]; then
    echo "ERROR: required deployed script missing: $DEPLOY_SCRIPTS_SRC/$req" >&2
    exit 2
  fi
done

PASSED=0
FAILED=0


common_test_workdir_init

# ─── build the isolated fixture repo: deployed dependency chain, THEN overlay the four ────────
# task-edited files with the source-store copy common_test_resolve_subject
# (mode=source-store) resolved above.
mkdir -p "$WORKDIR/.claude/scripts/lib" "$WORKDIR/specs" "$WORKDIR/specs/.orchestration"
for f in update-task-status.sh state-write.sh task-lock.sh generate-todo.sh deploy-root-guard.sh \
         update-plan-status.sh update-phase-status.sh; do
  cp "$DEPLOY_SCRIPTS_SRC/$f" "$WORKDIR/.claude/scripts/$f"
  chmod +x "$WORKDIR/.claude/scripts/$f"
done
cp "$DEPLOY_SCRIPTS_SRC"/lib/*.sh "$WORKDIR/.claude/scripts/lib/" 2>/dev/null || true
cp "$SKILL_BASE" "$WORKDIR/.claude/scripts/skill-base.sh"
cp "$STATUS_VOCAB" "$WORKDIR/.claude/scripts/lib/status-vocabulary.sh"
cp "$STAGE5_POSTFLIGHT" "$WORKDIR/.claude/scripts/orchestrate-stage5-postflight.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-stage5-postflight.sh"
cp "$PARSE_ARGS" "$WORKDIR/.claude/scripts/parse-command-args.sh"

cat > "$WORKDIR/specs/state.json" << 'EOF'
{
  "next_project_number": 2,
  "active_projects": [
    {
      "project_number": 1,
      "project_name": "fixture_task",
      "status": "planned",
      "task_type": "general",
      "next_artifact_number": 2
    }
  ]
}
EOF

ORIG_PWD="$(pwd)"

# =====================================================================
# Harness sanity -- MUST run first; gates every case below. A failure here means this suite
# would otherwise silently report on the WRONG code (the stale-deploy hazard this task's plan
# documents at length), which is a different and more dangerous condition than a genuine
# assertion failure -- hence exit 2 (environment error), never exit 1 (test failure), on any
# miss in this section.
# =====================================================================
common_test_info "=== harness sanity (resolved-copy provenance) ==="

for pair in "skill-base.sh:$SKILL_BASE" "lib/status-vocabulary.sh:$STATUS_VOCAB" \
            "orchestrate-stage5-postflight.sh:$STAGE5_POSTFLIGHT" \
            "parse-command-args.sh:$PARSE_ARGS"; do
  desc="${pair%%:*}"
  resolved="${pair#*:}"
  echo "[INFO] resolved $desc -> $resolved"
  case "$resolved" in
    "$SOURCE_STORE_SCRIPTS"/*)
      common_test_pass "$desc resolved under agent-system/extensions/core/ (source-store copy)"
      ;;
    *)
      echo "ERROR: $desc resolved to a non-source-store path ($resolved) -- this suite would silently test the wrong copy. Refusing to continue." >&2
      exit 2
      ;;
  esac
done

# shellcheck disable=SC1090
. "$SKILL_BASE"
if declare -F status_vocabulary_would_regress >/dev/null 2>&1; then
  common_test_fail "status_vocabulary_would_regress is defined at top-level scope before any clamp call -- unexpected (it should only become defined once skill_postflight_update's monotonic-max branch sources it); harmless if so, but worth recording since it changes what the next case actually proves"
else
  common_test_info "status_vocabulary_would_regress not yet defined (expected -- skill_postflight_update sources it lazily, only under status_clamp_mode=monotonic-max)"
fi
# shellcheck disable=SC1090
. "$STATUS_VOCAB"
if declare -F status_vocabulary_would_regress >/dev/null 2>&1; then
  common_test_pass "status_vocabulary_would_regress is a defined function once lib/status-vocabulary.sh is sourced directly"
else
  echo "ERROR: status_vocabulary_would_regress is not defined after sourcing $STATUS_VOCAB -- this is the signature of the partial-fix stale-deploy failure mode, not a logic bug. Refusing to continue." >&2
  exit 2
fi

# =====================================================================
# Parser: FORCE_PHASES_FLAG accumulation and canonicalization
# =====================================================================
common_test_info "=== parser: FORCE_PHASES_FLAG ==="

# shellcheck disable=SC1090
. "$PARSE_ARGS" "42 --research --plan" >/dev/null 2>&1
if [[ "$FORCE_PHASES_FLAG" == "research,plan" ]]; then
  common_test_pass "--research --plan yields FORCE_PHASES_FLAG=research,plan"
else
  common_test_fail "--research --plan yielded FORCE_PHASES_FLAG='$FORCE_PHASES_FLAG' (expected research,plan)"
fi

# shellcheck disable=SC1090
. "$PARSE_ARGS" "42 --plan --research" >/dev/null 2>&1
if [[ "$FORCE_PHASES_FLAG" == "research,plan" ]]; then
  common_test_pass "--plan --research yields the identical FORCE_PHASES_FLAG=research,plan (canonical-order, not token-order)"
else
  common_test_fail "--plan --research yielded FORCE_PHASES_FLAG='$FORCE_PHASES_FLAG' (expected research,plan)"
fi

# shellcheck disable=SC1090
. "$PARSE_ARGS" "42 focus on the LSP config" >/dev/null 2>&1
if [[ "$FORCE_PHASES_FLAG" == "" && "$FOCUS_PROMPT" == "focus on the LSP config" ]]; then
  common_test_pass "no forcing flags yields FORCE_PHASES_FLAG='' and an intact FOCUS_PROMPT"
else
  common_test_fail "no forcing flags: FORCE_PHASES_FLAG='$FORCE_PHASES_FLAG' FOCUS_PROMPT='$FOCUS_PROMPT' (expected '' / 'focus on the LSP config')"
fi

# =====================================================================
# Parser: per-invocation solver flags (OFFLOAD_CEILING_FLAG, SOLVE_LOCAL_FLAG)
#
# Both are PROBE-PINNED rather than read off the source: the documented
# `--offload-ceiling` override had a populated placeholder downstream but no parse arm
# here at all, so its value never reached any consumer and its unrecognized text leaked
# into FOCUS_PROMPT. A case that only reads the file would have reported that as fine.
# =====================================================================
common_test_info "=== parser: OFFLOAD_CEILING_FLAG / SOLVE_LOCAL_FLAG ==="

# shellcheck disable=SC1090
. "$PARSE_ARGS" "806 --offload-ceiling 2.50" >/dev/null 2>&1
if [[ "$OFFLOAD_CEILING_FLAG" == "2.50" && "$FOCUS_PROMPT" == "" ]]; then
  common_test_pass "--offload-ceiling 2.50 populates OFFLOAD_CEILING_FLAG and consumes the number (empty FOCUS_PROMPT)"
else
  common_test_fail "--offload-ceiling 2.50: OFFLOAD_CEILING_FLAG='$OFFLOAD_CEILING_FLAG' FOCUS_PROMPT='$FOCUS_PROMPT' (expected 2.50 / '')"
fi

# shellcheck disable=SC1090
. "$PARSE_ARGS" "806 --solve-local" >/dev/null 2>&1
if [[ "$SOLVE_LOCAL_FLAG" == "true" && "$LOCAL_FLAG" == "false" && "$FOCUS_PROMPT" == "" ]]; then
  common_test_pass "--solve-local sets SOLVE_LOCAL_FLAG only, leaves LOCAL_FLAG false, and strips cleanly"
else
  common_test_fail "--solve-local: SOLVE_LOCAL_FLAG='$SOLVE_LOCAL_FLAG' LOCAL_FLAG='$LOCAL_FLAG' FOCUS_PROMPT='$FOCUS_PROMPT' (expected true / false / '')"
fi

# shellcheck disable=SC1090
. "$PARSE_ARGS" "806" >/dev/null 2>&1
if [[ "$OFFLOAD_CEILING_FLAG" == "" && "$SOLVE_LOCAL_FLAG" == "false" ]]; then
  common_test_pass "neither solver flag given: OFFLOAD_CEILING_FLAG='' (standing policy governs) and SOLVE_LOCAL_FLAG=false"
else
  common_test_fail "no solver flags: OFFLOAD_CEILING_FLAG='$OFFLOAD_CEILING_FLAG' SOLVE_LOCAL_FLAG='$SOLVE_LOCAL_FLAG' (expected '' / false)"
fi

# Regression guard for the flag-name collision that rules out `--local-solve` as a name:
# the pre-existing `--local` detection and strip are both unanchored, so `--local-solve`
# sets LOCAL_FLAG and leaks `-solve` into FOCUS_PROMPT. That is TODAY'S behavior and this
# case pins it unchanged -- it is the evidence that `--solve-local` (which contains no
# `--local` substring) is the safe name, not an aspiration that it might be.
# shellcheck disable=SC1090
. "$PARSE_ARGS" "806 --local-solve" >/dev/null 2>&1
if [[ "$SOLVE_LOCAL_FLAG" == "false" && "$LOCAL_FLAG" == "true" && "$FOCUS_PROMPT" == "-solve" ]]; then
  common_test_pass "--local-solve still behaves exactly as today (LOCAL_FLAG=true, '-solve' leaks) -- the collision that rules that name out"
else
  common_test_fail "--local-solve: SOLVE_LOCAL_FLAG='$SOLVE_LOCAL_FLAG' LOCAL_FLAG='$LOCAL_FLAG' FOCUS_PROMPT='$FOCUS_PROMPT' (expected false / true / '-solve')"
fi

# shellcheck disable=SC1090
. "$PARSE_ARGS" "806 --offload-ceiling 2.50 --solve-local fix the encoding" >/dev/null 2>&1
if [[ "$OFFLOAD_CEILING_FLAG" == "2.50" && "$SOLVE_LOCAL_FLAG" == "true" && "$FOCUS_PROMPT" == "fix the encoding" ]]; then
  common_test_pass "both solver flags together leave the genuine focus text intact in FOCUS_PROMPT"
else
  common_test_fail "both flags + focus text: OFFLOAD_CEILING_FLAG='$OFFLOAD_CEILING_FLAG' SOLVE_LOCAL_FLAG='$SOLVE_LOCAL_FLAG' FOCUS_PROMPT='$FOCUS_PROMPT'"
fi

# =====================================================================
# Rank: status_vocabulary_would_regress (the four Phase 2 cases)
# =====================================================================
common_test_info "=== rank: status_vocabulary_would_regress ==="

if status_vocabulary_would_regress planned researched; then
  common_test_pass "planned -> researched: regresses (returns 0)"
else
  common_test_fail "planned -> researched: expected regression (0), got non-regression"
fi

if status_vocabulary_would_regress researched planned; then
  common_test_fail "researched -> planned: expected non-regression (1), got regression"
else
  common_test_pass "researched -> planned: does not regress (returns 1)"
fi

if status_vocabulary_would_regress planned planned; then
  common_test_pass "planned -> planned: equal rank counts as a regression for monotonic-max purposes (returns 0)"
else
  common_test_fail "planned -> planned: expected regression (0), got non-regression"
fi

if status_vocabulary_would_regress blocked researched; then
  common_test_fail "blocked -> researched: expected non-regression (1, unranked side), got regression"
else
  common_test_pass "blocked -> researched: unranked side means the clamp does not apply (returns 1)"
fi

if status_vocabulary_would_regress hold researched; then
  common_test_fail "hold -> researched: expected non-regression (1, unranked side -- hold is deliberately omitted from STATUS_VOCABULARY_LIFECYCLE_RANK alongside blocked/partial/abandoned/expanded), got regression"
else
  common_test_pass "hold -> researched: unranked side means the clamp does not apply (returns 1)"
fi

# =====================================================================
# Clamp: skill_postflight_update's monotonic-max mode (positional 7)
# =====================================================================
common_test_info "=== clamp: skill_postflight_update monotonic-max ==="

cd "$WORKDIR" || exit 1
export SKILL_REPO_ROOT="$WORKDIR"

CLAMP_OUT="$(skill_postflight_update 1 research sess_test_clamp researched "" "" monotonic-max 2>&1)"
CLAMP_RC=$?
CLAMP_STATUS="$(jq -r '.active_projects[0].status' specs/state.json)"
if [[ "$CLAMP_RC" -eq 0 && "$CLAMP_STATUS" == "planned" ]] && echo "$CLAMP_OUT" | grep -q '\[monotonic-max\]'; then
  common_test_pass "monotonic-max clamp: forced research->researched against current=planned leaves status at planned, rc=0, and prints the [monotonic-max] notice"
else
  common_test_fail "monotonic-max clamp: rc=$CLAMP_RC status=$CLAMP_STATUS output=$CLAMP_OUT (expected rc=0, status=planned, [monotonic-max] notice present)"
fi

# =====================================================================
# Clamp opt-out: the identical call WITHOUT the 7th argument transitions normally
# =====================================================================
common_test_info "=== clamp opt-out (default unchanged) ==="

skill_postflight_update 1 research sess_test_optout researched >/dev/null 2>&1
OPTOUT_STATUS="$(jq -r '.active_projects[0].status' specs/state.json)"
if [[ "$OPTOUT_STATUS" == "researched" ]]; then
  common_test_pass "clamp opt-out: the same call WITHOUT status_clamp_mode transitions the status (researched) -- default is unchanged"
else
  common_test_fail "clamp opt-out: expected status=researched, got '$OPTOUT_STATUS'"
fi

# Reset fixture status back to planned for the arity-preservation cases below.
# Routed through the fixture's own copy of state-write.sh (the sanctioned state.json
# writer) rather than a hand-rolled `jq ... > tmp && mv` sequence -- see
# scripts/lint/lint-state-writer-boundary.sh's boundary contract, which this suite is not
# exempt from (unlike test-update-task-status.sh's deliberate corrupt-state fixture).
"$WORKDIR/.claude/scripts/state-write.sh" '.active_projects[0].status = "planned"' \
  --session-id "sess_test_arity_setup"

# =====================================================================
# Arity preservation: a 4-argument and a 5-argument call still behave exactly as before
# =====================================================================
common_test_info "=== arity preservation ==="

skill_postflight_update 1 plan sess_test_4arg planned >/dev/null 2>&1
ARITY4_STATUS="$(jq -r '.active_projects[0].status' specs/state.json)"
if [[ "$ARITY4_STATUS" == "planned" ]]; then
  common_test_pass "4-argument call (no phase_check_mode, no clamp) still transitions to the target status normally"
else
  common_test_fail "4-argument call: expected status=planned, got '$ARITY4_STATUS'"
fi

# Deliberately "research" here, not "implement": update-task-status.sh's update_plan_file()
# only touches a plan file when target_status == "implement" (and this fixture has none), so
# "research" isolates the arity/phase_check_mode question from that unrelated plan-file path.
skill_postflight_update 1 research sess_test_5arg researched warn >/dev/null 2>&1
ARITY5_RC=$?
ARITY5_STATUS="$(jq -r '.active_projects[0].status' specs/state.json)"
if [[ "$ARITY5_RC" -eq 0 && "$ARITY5_STATUS" == "researched" ]]; then
  common_test_pass "5-argument call (phase_check_mode=warn, no clamp) transitions normally under the unchanged code path (rc=0, status=researched)"
else
  common_test_fail "5-argument call: rc=$ARITY5_RC status=$ARITY5_STATUS (expected rc=0, status=researched)"
fi

cd "$ORIG_PWD" || exit 1
unset SKILL_REPO_ROOT

# =====================================================================
# Artifact advance: orchestrate-stage5-postflight.sh's force_invoked-gated round advance
# =====================================================================
common_test_info "=== artifact advance: orchestrate-stage5-postflight.sh ==="

run_stage5() {
  local dispatch_status="$1" force_invoked="$2" session_id="$3"
  ( cd "$WORKDIR" && bash .claude/scripts/orchestrate-stage5-postflight.sh \
      1 "$session_id" general "specs/001_fixture_task" "$dispatch_status" \
      1 1 true "" "" "" \
      "[test]" "test:site" "test/attributed-path" "" \
      9999999999 "specs/001_fixture_task/.orchestrator-loop-guard.json" \
      "specs/001_fixture_task/.orchestrator-loop-guard.json" 0 "$force_invoked" )
}
mkdir -p "$WORKDIR/specs/001_fixture_task"

"$WORKDIR/.claude/scripts/state-write.sh" '.active_projects[0].next_artifact_number = 2' \
  --session-id "sess_test_advance_setup"
BEFORE_RESEARCHED=$(jq -r '.active_projects[0].next_artifact_number' "$WORKDIR/specs/state.json")
run_stage5 researched false sess_test_advance_r >/dev/null 2>&1
AFTER_RESEARCHED=$(jq -r '.active_projects[0].next_artifact_number' "$WORKDIR/specs/state.json")
if [[ "$AFTER_RESEARCHED" -eq $((BEFORE_RESEARCHED + 1)) ]]; then
  common_test_pass "researched dispatch (unforced) unconditionally advances next_artifact_number ($BEFORE_RESEARCHED -> $AFTER_RESEARCHED)"
else
  common_test_fail "researched dispatch: next_artifact_number $BEFORE_RESEARCHED -> $AFTER_RESEARCHED (expected +1)"
fi

"$WORKDIR/.claude/scripts/state-write.sh" '.active_projects[0].status = "planned"' \
  --session-id "sess_test_advance_pu_setup"
BEFORE_UNFORCED=$(jq -r '.active_projects[0].next_artifact_number' "$WORKDIR/specs/state.json")
run_stage5 planned false sess_test_advance_pu >/dev/null 2>&1
AFTER_UNFORCED=$(jq -r '.active_projects[0].next_artifact_number' "$WORKDIR/specs/state.json")
if [[ "$AFTER_UNFORCED" -eq "$BEFORE_UNFORCED" ]]; then
  common_test_pass "planned dispatch with force_invoked=false does NOT advance next_artifact_number (stays $BEFORE_UNFORCED)"
else
  common_test_fail "planned dispatch, force_invoked=false: next_artifact_number $BEFORE_UNFORCED -> $AFTER_UNFORCED (expected no change)"
fi

"$WORKDIR/.claude/scripts/state-write.sh" '.active_projects[0].status = "planned"' \
  --session-id "sess_test_advance_pf_setup"
BEFORE_FORCED=$(jq -r '.active_projects[0].next_artifact_number' "$WORKDIR/specs/state.json")
run_stage5 planned true sess_test_advance_pf >/dev/null 2>&1
AFTER_FORCED=$(jq -r '.active_projects[0].next_artifact_number' "$WORKDIR/specs/state.json")
if [[ "$AFTER_FORCED" -eq $((BEFORE_FORCED + 1)) ]]; then
  common_test_pass "planned dispatch with force_invoked=true DOES advance next_artifact_number ($BEFORE_FORCED -> $AFTER_FORCED)"
else
  common_test_fail "planned dispatch, force_invoked=true: next_artifact_number $BEFORE_FORCED -> $AFTER_FORCED (expected +1)"
fi

# =====================================================================
# Stop-after-the-last-forced-phase (observed live incident regression): a task whose forced-phase
# queue was seeded and exhausted THIS RUN must be excluded from dispatch for the rest of the run
# -- never routed by status -- whether or not a later call in the same run repeats the flag.
# Exercises orchestrate-cycle-plan.sh, the BATCH multi-task engine -- a FIFTH file this task's own
# plan edits alongside the four resolved above, so it is resolved with the SAME source-store-first
# inversion (never silently testing the stale deploy copy); every genuinely non-task-edited
# batch-engine collaborator below keeps this suite's existing deploy-tree provenance.
# =====================================================================
common_test_info "=== stop-after-last-forced-phase (orchestrate-cycle-plan.sh, observed live incident) ==="

CYCLE_PLAN="$(common_test_resolve_subject "orchestrate-cycle-plan.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/orchestrate-cycle-plan.sh" "$SOURCE_STORE_SCRIPTS/orchestrate-cycle-plan.sh")" || exit 2
common_test_declare_subject "$CYCLE_PLAN"
echo "[INFO] resolved orchestrate-cycle-plan.sh -> $CYCLE_PLAN"
case "$CYCLE_PLAN" in
  "$SOURCE_STORE_SCRIPTS"/*)
    common_test_pass "orchestrate-cycle-plan.sh resolved under agent-system/extensions/core/ (source-store copy)"
    ;;
  *)
    echo "ERROR: orchestrate-cycle-plan.sh resolved to a non-source-store path ($CYCLE_PLAN) -- this suite would silently test the wrong copy. Refusing to continue." >&2
    exit 2
    ;;
esac

cp "$CYCLE_PLAN" "$WORKDIR/.claude/scripts/orchestrate-cycle-plan.sh"
chmod +x "$WORKDIR/.claude/scripts/orchestrate-cycle-plan.sh"
# territory-contention-lib.sh, task-classification-lib.sh, and redeploy-checkpoint-lib.sh:
# orchestrate-cycle-plan.sh now `source`s all three libs (the script-corpus decomposition task's
# Phase 4, 5, and 6 extractions). They need the SAME source-store-first inversion as CYCLE_PLAN
# itself -- the line-106 deploy-tree lib/*.sh copy above predates all three files' existence and
# would otherwise silently leave the fixture without them, breaking every case below that reaches
# orchestrate-cycle-plan.sh's sourced functions.
TERRITORY_LIB="$(common_test_resolve_subject "lib/territory-contention-lib.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/territory-contention-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/territory-contention-lib.sh")" || exit 2
common_test_declare_subject "$TERRITORY_LIB"
cp "$TERRITORY_LIB" "$WORKDIR/.claude/scripts/lib/territory-contention-lib.sh"
TASK_CLASSIFICATION_LIB="$(common_test_resolve_subject "lib/task-classification-lib.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/task-classification-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/task-classification-lib.sh")" || exit 2
common_test_declare_subject "$TASK_CLASSIFICATION_LIB"
cp "$TASK_CLASSIFICATION_LIB" "$WORKDIR/.claude/scripts/lib/task-classification-lib.sh"
REDEPLOY_CHECKPOINT_LIB="$(common_test_resolve_subject "lib/redeploy-checkpoint-lib.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/redeploy-checkpoint-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/redeploy-checkpoint-lib.sh")" || exit 2
common_test_declare_subject "$REDEPLOY_CHECKPOINT_LIB"
cp "$REDEPLOY_CHECKPOINT_LIB" "$WORKDIR/.claude/scripts/lib/redeploy-checkpoint-lib.sh"
# batch-gate-marker-lib.sh: orchestrate-cycle-plan.sh now also sources this one (the gate-
# ceiling-fit work's Phase 4), needing the same source-store-first inversion as the three libs
# immediately above, for the same reason -- its own existence postdates this fixture's original
# deploy-tree lib/*.sh copy.
BATCH_GATE_MARKER_LIB="$(common_test_resolve_subject "lib/batch-gate-marker-lib.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/batch-gate-marker-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/batch-gate-marker-lib.sh")" || exit 2
common_test_declare_subject "$BATCH_GATE_MARKER_LIB"
cp "$BATCH_GATE_MARKER_LIB" "$WORKDIR/.claude/scripts/lib/batch-gate-marker-lib.sh"
# dependency-liveness-lib.sh: orchestrate-cycle-plan.sh now also sources this one (the derived-
# BLOCKED work), needing the same source-store-first inversion as the libs immediately above,
# for the same reason -- its own existence postdates this fixture's original deploy-tree lib/*.sh
# copy.
DEPENDENCY_LIVENESS_LIB="$(common_test_resolve_subject "lib/dependency-liveness-lib.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/dependency-liveness-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/dependency-liveness-lib.sh")" || exit 2
common_test_declare_subject "$DEPENDENCY_LIVENESS_LIB"
cp "$DEPENDENCY_LIVENESS_LIB" "$WORKDIR/.claude/scripts/lib/dependency-liveness-lib.sh"
# batch-admission-lib.sh: orchestrate-cycle-plan.sh hard-sources this one too (orchestration
# admission), so it gets the same source-store-first inversion as the four libs above -- a
# deploy tree that does not carry the file yet would otherwise leave the fixture without it.
BATCH_ADMISSION_LIB="$(common_test_resolve_subject "lib/batch-admission-lib.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/batch-admission-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/batch-admission-lib.sh")" || exit 2
common_test_declare_subject "$BATCH_ADMISSION_LIB"
cp "$BATCH_ADMISSION_LIB" "$WORKDIR/.claude/scripts/lib/batch-admission-lib.sh"
# transient-blocker-lib.sh: orchestrate-cycle-plan.sh now hard-sources this one too (the
# blocker-research discharge guard), needing the same source-store-first inversion as the five
# libs above -- a deploy tree that does not carry the file yet would otherwise leave the fixture
# without it.
TRANSIENT_BLOCKER_LIB="$(common_test_resolve_subject "lib/transient-blocker-lib.sh" "source-store" \
  "$DEPLOY_SCRIPTS_SRC/lib/transient-blocker-lib.sh" "$SOURCE_STORE_SCRIPTS/lib/transient-blocker-lib.sh")" || exit 2
common_test_declare_subject "$TRANSIENT_BLOCKER_LIB"
cp "$TRANSIENT_BLOCKER_LIB" "$WORKDIR/.claude/scripts/lib/transient-blocker-lib.sh"
# Non-task-edited batch-engine collaborators: existing deploy-tree provenance, unchanged.
for f in orchestrate-batch-admit.sh orchestrate-triage-classify.sh orchestrate-build-dispatch.sh \
         orchestrate-loop-guard-init.sh orchestrate-build-aux-dispatch.sh command-route-agent.sh; do
  cp "$DEPLOY_SCRIPTS_SRC/$f" "$WORKDIR/.claude/scripts/$f"
  chmod +x "$WORKDIR/.claude/scripts/$f"
done
mkdir -p "$WORKDIR/.claude/context/reference"
cp "$REPO_ROOT/.claude/context/reference/orchestrator-critical-paths.json" \
   "$WORKDIR/.claude/context/reference/orchestrator-critical-paths.json"

CYCLE_PLAN_SUT="$WORKDIR/.claude/scripts/orchestrate-cycle-plan.sh"
run_cycle_plan() {
  bash "$CYCLE_PLAN_SUT" "$@" --state-file "$WORKDIR/specs/state.json"
}

# A fresh candidate (#2), independent of #1's mutations above, starting at "planned" so that an
# ORDINARY (unforced) classification would route it to "implement" -- distinguishing the
# exclusion below from an ordinary status-derived dispatch.
"$WORKDIR/.claude/scripts/state-write.sh" \
  '.active_projects += [{"project_number": 2, "project_name": "fixture_task_fphase", "status": "planned", "task_type": "general", "dependencies": [], "file_scope": [], "next_artifact_number": 1}] | .next_project_number = 3' \
  --audit-override "test fixture setup (audit-evidence gate)" \
  --session-id "sess_test_fphase_setup"
mkdir -p "$WORKDIR/specs/002_fixture_task_fphase/reports"

FPHASE_SESSION="sess_test_fphase"
FPHASE_MT_STATE="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-${FPHASE_SESSION}.json"
rm -f "$FPHASE_MT_STATE"
find "$WORKDIR/specs" -maxdepth 2 -type d -name '.lock' -exec rm -rf {} + 2>/dev/null || true

# Cycle 1: forced research dispatches (LIVE). "research dispatched and postflighted" is
# simulated by directly writing the post-postflight status (researched) once the dispatch itself
# is confirmed below -- this suite's domain is the batch engine's OWN persistence
# (force_phases_remaining/forced_round_seeded/dispatch bookkeeping), not
# orchestrate-cycle-postflight.sh's separate artifact/status-write mechanics, out of scope here.
fphase_cycle1_out=$(run_cycle_plan --session "$FPHASE_SESSION" --no-plan-cache --force-phases research 2)
fphase_cycle1_exit=$?
if [ "$fphase_cycle1_exit" -eq 0 ] && \
   [ "$(echo "$fphase_cycle1_out" | jq -r '.dispatch | map(select(.task == 2 and .phase == "research")) | length')" = "1" ]; then
  common_test_pass "cycle 1: forced research round dispatches candidate #2 (exit 0)"
else
  common_test_fail "cycle 1: expected a forced research dispatch for candidate #2 (exit $fphase_cycle1_exit): $fphase_cycle1_out"
fi
fphase_dispatch_files_before=$(find "$WORKDIR/specs/002_fixture_task_fphase/.dispatch" -type f 2>/dev/null | wc -l | tr -d ' ')

"$WORKDIR/.claude/scripts/state-write.sh" \
  '(.active_projects[] | select(.project_number == 2) | .status) = "researched"' \
  --session-id "sess_test_fphase_postflight"

fphase_cycle_before=$(jq -r --arg t "2" '.cycle_counts[$t] // 0' "$FPHASE_MT_STATE" 2>/dev/null)

# Case (1): a SECOND live call, SAME session, WITH the flag repeated.
fphase_cycle2_out=$(run_cycle_plan --session "$FPHASE_SESSION" --no-plan-cache --force-phases research 2)
fphase_cycle2_exit=$?
fphase_status_after_2=$(jq -r '.active_projects[] | select(.project_number == 2) | .status' "$WORKDIR/specs/state.json")
fphase_cycle_after_2=$(jq -r --arg t "2" '.cycle_counts[$t] // 0' "$FPHASE_MT_STATE" 2>/dev/null)
fphase_dispatch_files_after_2=$(find "$WORKDIR/specs/002_fixture_task_fphase/.dispatch" -type f 2>/dev/null | wc -l | tr -d ' ')
if [ "$fphase_cycle2_exit" -eq 0 ] && \
   [ "$(echo "$fphase_cycle2_out" | jq -r '.dispatch | map(select(.task == 2)) | length')" = "0" ]; then
  common_test_pass "case 1 (repeated flag): zero dispatch rows for candidate #2"
else
  common_test_fail "case 1 (repeated flag): expected zero dispatch rows (exit $fphase_cycle2_exit): $fphase_cycle2_out"
fi
if [ "$fphase_status_after_2" = "researched" ]; then
  common_test_pass "case 1: status stays 'researched' (no regression)"
else
  common_test_fail "case 1: status changed to '$fphase_status_after_2'"
fi
if [ "$fphase_dispatch_files_after_2" = "$fphase_dispatch_files_before" ]; then
  common_test_pass "case 1: no new dispatch file written"
else
  common_test_fail "case 1: dispatch file count changed ($fphase_dispatch_files_before -> $fphase_dispatch_files_after_2)"
fi
if [ "$fphase_cycle_after_2" = "$fphase_cycle_before" ]; then
  common_test_pass "case 1: cycle_counts unchanged ($fphase_cycle_after_2)"
else
  common_test_fail "case 1: cycle_counts changed ($fphase_cycle_before -> $fphase_cycle_after_2)"
fi

# Case (2): a live call WITHOUT the flag -- must ALSO be excluded (proves the exclusion is
# driven by the persisted forced_round_seeded marker for THIS run, not by the flag's own
# presence/absence on any individual call).
fphase_cycle3_out=$(run_cycle_plan --session "$FPHASE_SESSION" --no-plan-cache 2)
fphase_cycle3_exit=$?
fphase_status_after_3=$(jq -r '.active_projects[] | select(.project_number == 2) | .status' "$WORKDIR/specs/state.json")
fphase_cycle_after_3=$(jq -r --arg t "2" '.cycle_counts[$t] // 0' "$FPHASE_MT_STATE" 2>/dev/null)
fphase_dispatch_files_after_3=$(find "$WORKDIR/specs/002_fixture_task_fphase/.dispatch" -type f 2>/dev/null | wc -l | tr -d ' ')
if [ "$fphase_cycle3_exit" -eq 0 ] && \
   [ "$(echo "$fphase_cycle3_out" | jq -r '.dispatch | map(select(.task == 2)) | length')" = "0" ]; then
  common_test_pass "case 2 (flag omitted): zero dispatch rows for candidate #2"
else
  common_test_fail "case 2 (flag omitted): expected zero dispatch rows (exit $fphase_cycle3_exit): $fphase_cycle3_out"
fi
if [ "$fphase_status_after_3" = "researched" ]; then
  common_test_pass "case 2: status stays 'researched' (no regression)"
else
  common_test_fail "case 2: status changed to '$fphase_status_after_3'"
fi
if [ "$fphase_dispatch_files_after_3" = "$fphase_dispatch_files_before" ]; then
  common_test_pass "case 2: no new dispatch file written"
else
  common_test_fail "case 2: dispatch file count changed ($fphase_dispatch_files_before -> $fphase_dispatch_files_after_3)"
fi
if [ "$fphase_cycle_after_3" = "$fphase_cycle_before" ]; then
  common_test_pass "case 2: cycle_counts unchanged ($fphase_cycle_after_3)"
else
  common_test_fail "case 2: cycle_counts changed ($fphase_cycle_before -> $fphase_cycle_after_3)"
fi
if [ "$(echo "$fphase_cycle3_out" | jq -r '.blocked | map(select(.task == 2 and (.reason | contains("forced round complete")))) | length')" = "1" ]; then
  common_test_pass "case 2: a forced_round_complete blocked[] row is present"
else
  common_test_fail "case 2: expected a forced_round_complete blocked[] row, got: $fphase_cycle3_out"
fi

# Counter-case: an UNFORCED multi-phase session still advances research -> plan -> implement
# (this fix must never touch ordinary, unforced routing).
"$WORKDIR/.claude/scripts/state-write.sh" \
  '.active_projects += [{"project_number": 3, "project_name": "fixture_task_unforced", "status": "not_started", "task_type": "general", "dependencies": [], "file_scope": [], "next_artifact_number": 1}] | .next_project_number = 4' \
  --audit-override "test fixture setup (audit-evidence gate)" \
  --session-id "sess_test_unforced_setup"
mkdir -p "$WORKDIR/specs/003_fixture_task_unforced/reports"
UNFORCED_SESSION="sess_test_unforced"
rm -f "$WORKDIR/specs/.orchestration/.orchestrator-multi-state-${UNFORCED_SESSION}.json"

unforced_cycle1_out=$(run_cycle_plan --session "$UNFORCED_SESSION" --no-plan-cache 3)
unforced_phase_1=$(echo "$unforced_cycle1_out" | jq -r '.dispatch | map(select(.task == 3)) | .[0].phase // ""')
if [ "$unforced_phase_1" = "research" ]; then
  common_test_pass "unforced counter-case: cycle 1 (not_started) advances to research"
else
  common_test_fail "unforced counter-case: cycle 1 expected phase=research, got '$unforced_phase_1': $unforced_cycle1_out"
fi

"$WORKDIR/.claude/scripts/state-write.sh" \
  '(.active_projects[] | select(.project_number == 3) | .status) = "researched"' \
  --session-id "sess_test_unforced_postflight_1"
unforced_cycle2_out=$(run_cycle_plan --session "$UNFORCED_SESSION" --no-plan-cache 3)
unforced_phase_2=$(echo "$unforced_cycle2_out" | jq -r '.dispatch | map(select(.task == 3)) | .[0].phase // ""')
if [ "$unforced_phase_2" = "plan" ]; then
  common_test_pass "unforced counter-case: cycle 2 (researched) advances to plan"
else
  common_test_fail "unforced counter-case: cycle 2 expected phase=plan, got '$unforced_phase_2': $unforced_cycle2_out"
fi

"$WORKDIR/.claude/scripts/state-write.sh" \
  '(.active_projects[] | select(.project_number == 3) | .status) = "planned"' \
  --session-id "sess_test_unforced_postflight_2"
unforced_cycle3_out=$(run_cycle_plan --session "$UNFORCED_SESSION" --no-plan-cache 3)
unforced_phase_3=$(echo "$unforced_cycle3_out" | jq -r '.dispatch | map(select(.task == 3)) | .[0].phase // ""')
if [ "$unforced_phase_3" = "implement" ]; then
  common_test_pass "unforced counter-case: cycle 3 (planned) advances to implement"
else
  common_test_fail "unforced counter-case: cycle 3 expected phase=implement, got '$unforced_phase_3': $unforced_cycle3_out"
fi

# Narrowing-fix case: forced --implement, a `partial` outcome, natural route STAYS
# "implement" -- the contrasting worked example docs/architecture/orchestrate-state-machine.md
# now documents beside the pre-existing --research-only case above. Candidate #4, starting
# "planned" so an ORDINARY (unforced) classification would say "implement" too, same as the
# forced phase -- the forcing flag and the natural route agree from the start, which is exactly
# the condition under which this task's participation must NOT be cut off when the forced queue
# empties mid-run.
"$WORKDIR/.claude/scripts/state-write.sh" \
  '.active_projects += [{"project_number": 4, "project_name": "fixture_task_fphase_implement", "status": "planned", "task_type": "general", "dependencies": [], "file_scope": [], "next_artifact_number": 1}] | .next_project_number = 5' \
  --audit-override "test fixture setup (audit-evidence gate)" \
  --session-id "sess_test_fphase_implement_setup"
mkdir -p "$WORKDIR/specs/004_fixture_task_fphase_implement/reports" "$WORKDIR/specs/004_fixture_task_fphase_implement/plans"
# A real plan artifact is required here: section (f)'s Phase 5 "no plan artifact; run --plan
# first" gate runs for ANY forced implement (forced_this_cycle[$t]==true), independent of this
# task's own narrowing fix -- without it, cycle 1's forced dispatch itself would be blocked
# before ever reaching the force_phases_remaining pop, so force_phases_remaining[4] would still
# be non-empty in cycle 2 and this case would never exercise the elif branch under test at all.
cat > "$WORKDIR/specs/004_fixture_task_fphase_implement/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [NOT STARTED]
### Phase 2: Two [NOT STARTED]
EOF
FPHASE_IMPL_SESSION="sess_test_fphase_implement"
FPHASE_IMPL_MT_STATE="$WORKDIR/specs/.orchestration/.orchestrator-multi-state-${FPHASE_IMPL_SESSION}.json"
rm -f "$FPHASE_IMPL_MT_STATE"

# Cycle 1: forced implement dispatches candidate #4 (LIVE).
fphase_impl_cycle1_out=$(run_cycle_plan --session "$FPHASE_IMPL_SESSION" --no-plan-cache --force-phases implement 4)
fphase_impl_cycle1_exit=$?
if [ "$fphase_impl_cycle1_exit" -eq 0 ] && \
   [ "$(echo "$fphase_impl_cycle1_out" | jq -r '.dispatch | map(select(.task == 4 and .phase == "implement")) | length')" = "1" ]; then
  common_test_pass "narrowing-fix: cycle 1 forced implement round dispatches candidate #4 (exit 0)"
else
  common_test_fail "narrowing-fix: cycle 1 expected a forced implement dispatch for candidate #4 (exit $fphase_impl_cycle1_exit): $fphase_impl_cycle1_out"
fi

# Simulate the dispatched phase returning `partial` (e.g. a context-exhaustion handoff) --
# status-derived classification of "partial" maps to triage_group="implement" (the SAME phase
# this run's --force-phases names), per orchestrate-cycle-plan.sh's own `planned|implementing|
# partial) triage_group[$t]="implement"` arm.
"$WORKDIR/.claude/scripts/state-write.sh" \
  '(.active_projects[] | select(.project_number == 4) | .status) = "partial"' \
  --session-id "sess_test_fphase_implement_postflight"

# Also simulate the phase's own real progress: Phase 1 actually landed (closed [COMPLETED])
# before the dispatch went partial on Phase 2. This is REQUIRED for this fixture, independent of
# the narrowing fix under test: an ordinary (non-hard-mode) implement dispatch's composed body
# carries no phase-progress content at all (see cycle_plan_dispatch_hash()'s own EXCEPTION
# comment), so cycle 1 and cycle 2's dispatch files would otherwise hash BYTE-IDENTICAL and trip
# the UNRELATED identical-dispatch convergence guard (Fix 2) at streak=2, halting candidate #4
# before this fix's own elif branch ever gets a chance to matter. Marking real plan-file progress
# here arms that guard's own documented freeze backstop (last_dispatch_phases_completed strictly
# increasing between two hash-identical compositions), which is the realistic state a genuine
# partial-after-forced-implement dispatch would actually leave behind.
cat > "$WORKDIR/specs/004_fixture_task_fphase_implement/plans/01_plan.md" <<'EOF'
# Plan

### Phase 1: One [COMPLETED]
### Phase 2: Two [NOT STARTED]
EOF

# Cycle 2: SAME run, --force-phases implement REPEATED (the realistic calling convention: the
# orchestrating loop re-passes the same run-level flag on every internal cycle of one run,
# unlike the deliberately flag-omitted case 2 above, which tests a different, diverging
# scenario). force_phases_remaining[4] is already [] (popped in cycle 1) and
# forced_round_seeded[4] is true -- under the OLD, unnarrowed code this would unconditionally
# hit forced_round_complete and block candidate #4 a second time; under the fix, triage_group[4]
# ("implement") IS a member of this cycle's canonical_force_phases_json (["implement"]), so the
# effective_group assignment loop falls through to ordinary routing instead, and candidate #4
# dispatches again.
fphase_impl_cycle2_out=$(run_cycle_plan --session "$FPHASE_IMPL_SESSION" --no-plan-cache --force-phases implement 4)
fphase_impl_cycle2_exit=$?
if [ "$fphase_impl_cycle2_exit" -eq 0 ] && \
   [ "$(echo "$fphase_impl_cycle2_out" | jq -r '.dispatch | map(select(.task == 4 and .phase == "implement")) | length')" = "1" ]; then
  common_test_pass "narrowing-fix: cycle 2 (partial, natural route matches forced phase) dispatches candidate #4 again instead of terminating"
else
  common_test_fail "narrowing-fix: cycle 2 expected a SECOND implement dispatch for candidate #4 (exit $fphase_impl_cycle2_exit): $fphase_impl_cycle2_out"
fi
if [ "$(echo "$fphase_impl_cycle2_out" | jq -r '.blocked | map(select(.task == 4 and (.reason | contains("forced round complete")))) | length')" = "0" ]; then
  common_test_pass "narrowing-fix: cycle 2 produces no forced_round_complete blocked[] row for candidate #4"
else
  common_test_fail "narrowing-fix: cycle 2 unexpectedly produced a forced_round_complete blocked[] row for candidate #4: $fphase_impl_cycle2_out"
fi

# =====================================================================
# STAGE 0 hold admission: a held candidate is ALWAYS admitted into
# commands/orchestrate.md's STAGE 0 validated_tasks loop, with or without an explicit forcing
# flag -- never skipped, and never excluded from the batch -- so orchestrate-cycle-plan.sh's own
# hold) triage arm always gets a chance to decide this task's fate every cycle: an explicit
# forcing flag is the human lifting the hold for exactly one dispatch; with no forcing flag, the
# engine's own hold arm instead pushes the one-acceptance AskUserQuestion admission path
# (docs/architecture/task-status-model.md's Hold Liftability section). Excluding a held task
# here (an earlier revision of this fixture asserted exactly that) would make the one-acceptance
# path unreachable for the ordinary case: the task would never reach the engine at all. Extracted
# directly from the source-store markdown command file (never the deployed copy, matching this
# suite's own source-store-first inversion rationale at its header) and run in isolation against
# a synthetic specs/state.json -- the command file is markdown with embedded bash, not a sourced
# script, so this is the only way to exercise its STAGE 0 logic without invoking the full
# /orchestrate flow. NOTE on fixture numbering (matching test-orchestrate-cycle-plan.sh's own
# convention): the project_number below is synthetic fixture data for this suite only --
# messages say "candidate #N", never "task N".
# =====================================================================
common_test_info "=== STAGE 0 hold admission (commands/orchestrate.md) ==="
ORCH_MD="$SOURCE_STORE_SCRIPTS/../commands/orchestrate.md"
if [[ ! -f "$ORCH_MD" ]]; then
  echo "ERROR: expected commands/orchestrate.md at $ORCH_MD" >&2
  exit 2
fi
STAGE0_SNIPPET=$(awk '/^validated_tasks=\(\); skipped_tasks=\(\)$/{flag=1} flag{print} flag && /^done$/{exit}' "$ORCH_MD")
if [[ -z "$STAGE0_SNIPPET" ]]; then
  echo "ERROR: could not extract the STAGE 0 validated_tasks loop from $ORCH_MD (anchor text drifted?)" >&2
  exit 2
fi
if ! echo "$STAGE0_SNIPPET" | grep -q "hold)"; then
  echo "ERROR: extracted STAGE 0 snippet has no hold) arm -- extraction anchor or source file is wrong" >&2
  exit 2
fi

STAGE0_WORKDIR="$(mktemp -d)"
mkdir -p "$STAGE0_WORKDIR/specs"
cat > "$STAGE0_WORKDIR/specs/state.json" << 'EOF'
{
  "active_projects": [
    {"project_number": 42, "project_name": "held_fixture", "status": "hold", "hold_reason": "waiting on vendor decision"}
  ]
}
EOF

run_stage0() {
  # $1 = FORCE_PHASES_FLAG value ("" or "implement")
  (
    cd "$STAGE0_WORKDIR" || exit 2
    # shellcheck disable=SC2034  # consumed by `eval "$STAGE0_SNIPPET"` below, invisible to static analysis
    TASK_NUMBERS=(42)
    FORCE_PHASES_FLAG="$1"
    eval "$STAGE0_SNIPPET"
    printf 'validated_tasks=%s\n' "${validated_tasks[*]:-}"
    printf 'skipped_tasks=%s\n' "${skipped_tasks[*]:-}"
  )
}

stage0_unforced_out="$(run_stage0 "")"
stage0_unforced_validated=$(echo "$stage0_unforced_out" | grep '^validated_tasks=' | cut -d= -f2-)
stage0_unforced_skipped=$(echo "$stage0_unforced_out" | grep '^skipped_tasks=' | cut -d= -f2-)
if [[ "$stage0_unforced_validated" == "42" ]] && [[ -z "$stage0_unforced_skipped" ]]; then
  common_test_pass "STAGE 0, no forcing flag: held candidate #42 is ADMITTED into validated_tasks (never skipped) so the engine's own hold triage can reach it"
else
  common_test_fail "STAGE 0, no forcing flag: expected validated_tasks='42' and empty skipped_tasks, got validated='$stage0_unforced_validated' skipped='$stage0_unforced_skipped'"
fi

stage0_forced_out="$(run_stage0 "implement")"
stage0_forced_validated=$(echo "$stage0_forced_out" | grep '^validated_tasks=' | cut -d= -f2-)
if [[ "$stage0_forced_validated" == "42" ]]; then
  common_test_pass "STAGE 0, --force-phases set: held candidate #42 IS admitted into validated_tasks"
else
  common_test_fail "STAGE 0, --force-phases set: expected validated_tasks='42', got '$stage0_forced_validated'"
fi

rm -rf "$STAGE0_WORKDIR"

# =====================================================================
# Summary
# =====================================================================
echo ""
echo "Results: $PASSED passed, $FAILED failed"

if [[ "$FAILED" -gt 0 ]]; then
  exit 1
fi
exit 0

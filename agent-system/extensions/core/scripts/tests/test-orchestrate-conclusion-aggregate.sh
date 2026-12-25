#!/usr/bin/env bash
# test-orchestrate-conclusion-aggregate.sh - Regression suite for
# orchestrate-conclusion-aggregate.sh, proving the load-bearing claims mechanically: resolution
# filtering, win separation, cross-task grouping into one proposal per recurring class, citation
# presence, unknown-class tallying, no-contribution tracking, and -- the acceptance-critical
# case -- per-channel approval isolation (no channel fires on another channel's approval).
#
# Structural model: scripts/tests/test-issue-record.sh (set -uo pipefail, pass()/fail()/info()
# helpers, PASSED/FAILED integer counters, exit 0 all-pass / 1 any-fail / 2 environment error,
# deploy-tree-first / source-store-fallback script resolution, mktemp -d scratch project root
# with a scratch specs/state.json and real scratch task directories).
#
# Exit codes: 0 -- all cases PASS; 1 -- at least one case FAILED; 2 -- environment error
# (orchestrate-conclusion-aggregate.sh not found at any candidate path).

# task-ref-ok:begin inline, category 3: command-usage examples -- the script under test's own
# --tasks flag takes concrete integer project/task numbers, used literally throughout this
# suite's invocations and scratch state.json fixtures.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
REPO_ROOT="$(common_test_repo_root "$SCRIPT_DIR")"

SCRIPT_UNDER_TEST="$(common_test_resolve_subject "orchestrate-conclusion-aggregate.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/orchestrate-conclusion-aggregate.sh" \
  "$SCRIPT_DIR/../orchestrate-conclusion-aggregate.sh")" || exit 2
common_test_declare_subject "$SCRIPT_UNDER_TEST"
GUARD_SCRIPT="$(common_test_resolve_subject "deploy-root-guard.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/deploy-root-guard.sh" \
  "$SCRIPT_DIR/../deploy-root-guard.sh")" || exit 2
common_test_declare_subject "$GUARD_SCRIPT"
COMMON_SCRIPT="$(common_test_resolve_subject "lib/common.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/common.sh" \
  "$SCRIPT_DIR/../lib/common.sh")" || exit 2
common_test_declare_subject "$COMMON_SCRIPT"
TASK_LOOKUP_SCRIPT="$(common_test_resolve_subject "lib/task-lookup-lib.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/task-lookup-lib.sh" \
  "$SCRIPT_DIR/../lib/task-lookup-lib.sh")" || exit 2
common_test_declare_subject "$TASK_LOOKUP_SCRIPT"
CLASS_FOLD_SCRIPT="$(common_test_resolve_subject "lib/class-fold.jq" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/class-fold.jq" \
  "$SCRIPT_DIR/../lib/class-fold.jq")" || exit 2
common_test_declare_subject "$CLASS_FOLD_SCRIPT"
# Phase 9 cross-cutting fixtures (case i, commit-scope) additionally need git-commit-scoped.sh
# and its own runtime dependency task-lock.sh -- resolved the same mode=deploy-tree-first way as
# every other candidate above. Absence is tolerated here (guarded later, near case i) rather
# than an environment-error exit, matching this pair's existing optional-dependency contract.
GIT_COMMIT_SCOPED_SCRIPT="$(common_test_resolve_subject "git-commit-scoped.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/git-commit-scoped.sh" \
  "$SCRIPT_DIR/../git-commit-scoped.sh" 2>/dev/null)" || GIT_COMMIT_SCOPED_SCRIPT=""
[[ -n "$GIT_COMMIT_SCOPED_SCRIPT" ]] && common_test_declare_subject "$GIT_COMMIT_SCOPED_SCRIPT"
TASK_LOCK_SCRIPT="$(common_test_resolve_subject "task-lock.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/task-lock.sh" \
  "$SCRIPT_DIR/../task-lock.sh" 2>/dev/null)" || TASK_LOCK_SCRIPT=""
[[ -n "$TASK_LOCK_SCRIPT" ]] && common_test_declare_subject "$TASK_LOCK_SCRIPT"
# check-staged-citations.sh and its two pattern libraries: git-commit-scoped.sh's own V15-gate
# dependency, resolved the same optional, deploy-tree-first way -- without them, a real commit
# in the case (i) fixture below would refuse with exit 11 rather than landing.
CHECK_STAGED_CITATIONS_SCRIPT="$(common_test_resolve_subject "check-staged-citations.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/check-staged-citations.sh" \
  "$SCRIPT_DIR/../check-staged-citations.sh" 2>/dev/null)" || CHECK_STAGED_CITATIONS_SCRIPT=""
[[ -n "$CHECK_STAGED_CITATIONS_SCRIPT" ]] && common_test_declare_subject "$CHECK_STAGED_CITATIONS_SCRIPT"
TASK_REF_PATTERNS_SCRIPT="$(common_test_resolve_subject "lib/task-reference-patterns.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/task-reference-patterns.sh" \
  "$SCRIPT_DIR/../lib/task-reference-patterns.sh" 2>/dev/null)" || TASK_REF_PATTERNS_SCRIPT=""
[[ -n "$TASK_REF_PATTERNS_SCRIPT" ]] && common_test_declare_subject "$TASK_REF_PATTERNS_SCRIPT"
RECORD_VERSION_PATTERNS_SCRIPT="$(common_test_resolve_subject "lib/record-version-patterns.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/record-version-patterns.sh" \
  "$SCRIPT_DIR/../lib/record-version-patterns.sh" 2>/dev/null)" || RECORD_VERSION_PATTERNS_SCRIPT=""
[[ -n "$RECORD_VERSION_PATTERNS_SCRIPT" ]] && common_test_declare_subject "$RECORD_VERSION_PATTERNS_SCRIPT"
# scribe-prose-patterns.sh: git-commit-scoped.sh's own V16-gate dependency (the commit-MESSAGE
# content check, distinct from V15's diff-content check above) -- without it, a real commit in
# the case (i) fixture below would refuse with exit 12 rather than landing.
SCRIBE_PROSE_PATTERNS_SCRIPT="$(common_test_resolve_subject "lib/scribe-prose-patterns.sh" "deploy-tree-first" \
  "$REPO_ROOT/.claude/scripts/lib/scribe-prose-patterns.sh" \
  "$SCRIPT_DIR/../lib/scribe-prose-patterns.sh" 2>/dev/null)" || SCRIBE_PROSE_PATTERNS_SCRIPT=""
[[ -n "$SCRIBE_PROSE_PATTERNS_SCRIPT" ]] && common_test_declare_subject "$SCRIBE_PROSE_PATTERNS_SCRIPT"

PASSED=0
FAILED=0


TOP_WORKDIR="$(mktemp -d)"
cleanup() { [ -n "${TOP_WORKDIR:-}" ] && [ -d "$TOP_WORKDIR" ] && rm -rf "$TOP_WORKDIR"; }
trap cleanup EXIT

# --- build_scratch -- builds an isolated <scratch>/.claude/scripts/{...} + <scratch>/specs/
#     tree with five active projects (1..5), echoes the scratch root on stdout. ---
build_scratch() {
  local scratch
  scratch="$(mktemp -d -p "$TOP_WORKDIR")"
  mkdir -p "$scratch/.claude/scripts/lib" \
    "$scratch/specs/001_task_a" "$scratch/specs/002_task_b" "$scratch/specs/003_task_c" \
    "$scratch/specs/004_task_empty" "$scratch/specs/005_task_missing"
  cp "$SCRIPT_UNDER_TEST" "$scratch/.claude/scripts/orchestrate-conclusion-aggregate.sh"
  cp "$GUARD_SCRIPT" "$scratch/.claude/scripts/deploy-root-guard.sh"
  cp "$COMMON_SCRIPT" "$scratch/.claude/scripts/lib/common.sh"
  cp "$TASK_LOOKUP_SCRIPT" "$scratch/.claude/scripts/lib/task-lookup-lib.sh"
  cp "$CLASS_FOLD_SCRIPT" "$scratch/.claude/scripts/lib/class-fold.jq"
  chmod +x "$scratch/.claude/scripts/orchestrate-conclusion-aggregate.sh"
  cat > "$scratch/specs/state.json" <<'EOF'
{
  "active_projects": [
    {"project_number": 1, "project_name": "task_a", "status": "implementing"},
    {"project_number": 2, "project_name": "task_b", "status": "implementing"},
    {"project_number": 3, "project_name": "task_c", "status": "implementing"},
    {"project_number": 4, "project_name": "task_empty", "status": "implementing"},
    {"project_number": 5, "project_name": "task_missing", "status": "implementing"}
  ]
}
EOF
  # project 4's issues.jsonl exists but is empty; project 5's does not exist at all.
  : > "$scratch/specs/004_task_empty/issues.jsonl"
  echo "$scratch"
}

# run_agg <scratch> [args...] -- invokes orchestrate-conclusion-aggregate.sh from the scratch's
# .claude tree.
run_agg() {
  local scratch="$1"; shift
  bash "$scratch/.claude/scripts/orchestrate-conclusion-aggregate.sh" "$@"
}

# write_entry <issues_file> <kind> <class> <severity> <resolution_or_null> <suggested_channel_or_null>
# <what_happened> -- appends one well-formed issues.jsonl line directly (bypassing issue-record.sh,
# which this suite does not depend on).
write_entry() {
  local file="$1" kind="$2" class="$3" severity="$4" resolution="$5" suggested="$6" what="$7"
  jq -c -n \
    --arg entry_id "iss_$(date -u +%s%N)_$RANDOM" \
    --arg kind "$kind" --arg class "$class" --arg severity "$severity" \
    --arg resolution "$resolution" --arg suggested "$suggested" --arg what "$what" \
    '{
      entry_id: $entry_id, timestamp: "2026-01-01T00:00:00Z", kind: $kind, class: $class,
      severity: $severity, phase: null, dispatch_seq: null, what_happened: $what,
      evidence_path: null, estimated_cost: null,
      resolution: (if $resolution == "null" then null else $resolution end),
      suggested_channel: (if $suggested == "null" then null else $suggested end),
      tags: {}, task_dir: "unused", session_id: null
    }' >> "$file"
}

SID="sess_test_$$_aggregate"

# =====================================================================================
# Case (a): resolution filtering -- an open entry and a worked_around entry appear in
# proposals[]; a fixed_inline non-win entry does not.
# =====================================================================================
{
  scratch="$(build_scratch)"
  f1="$scratch/specs/001_task_a/issues.jsonl"
  write_entry "$f1" issue "tooling bug or gap" minor open null fix_now "open entry"
  write_entry "$f1" issue "tooling bug or gap" minor worked_around null fix_now "worked-around entry"
  write_entry "$f1" issue "tooling bug or gap" minor fixed_inline null fix_now "fixed entry"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1")"
  cites=$(echo "$out" | jq '[.proposals[] | select(.class=="tooling bug or gap") | .citations[]] | length')
  if [ "$cites" = "2" ]; then
    common_test_pass "(a) resolution-filtering: open+worked_around entries counted, fixed_inline excluded (citations=2)"
  else
    common_test_fail "(a) resolution-filtering: expected 2 citations, got $cites -- $out"
  fi
}

# =====================================================================================
# Case (b): win separation -- a kind:"win" entry appears in wins[] and in no proposal.
# =====================================================================================
{
  scratch="$(build_scratch)"
  f1="$scratch/specs/001_task_a/issues.jsonl"
  write_entry "$f1" win "orchestration defect" none null null null "a win"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1")"
  win_count=$(echo "$out" | jq '.wins | length')
  prop_count=$(echo "$out" | jq '[.proposals[] | select(.class=="orchestration defect")] | length')
  if [ "$win_count" = "1" ] && [ "$prop_count" = "0" ]; then
    common_test_pass "(b) win-separation: win entry in wins[], no proposal generated"
  else
    common_test_fail "(b) win-separation: win_count=$win_count prop_count=$prop_count -- $out"
  fi
}

# =====================================================================================
# Case (c): cross-task grouping -- three scratch tasks each recording the same class
# produce exactly ONE proposal carrying THREE citations, not three proposals.
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "gate collision" minor open null fix_now "task 1 gate collision"
  write_entry "$scratch/specs/002_task_b/issues.jsonl" issue "gate collision" costly worked_around null agent_system "task 2 gate collision"
  write_entry "$scratch/specs/003_task_c/issues.jsonl" issue "gate collision" minor open null fix_now "task 3 gate collision"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1 2 3")"
  prop_count=$(echo "$out" | jq '[.proposals[] | select(.class=="gate collision")] | length')
  cite_count=$(echo "$out" | jq '[.proposals[] | select(.class=="gate collision") | .citations[]] | length')
  sev_max=$(echo "$out" | jq -r '.proposals[] | select(.class=="gate collision") | .severity_max')
  if [ "$prop_count" = "1" ] && [ "$cite_count" = "3" ] && [ "$sev_max" = "costly" ]; then
    common_test_pass "(c) cross-task-grouping: one proposal, three citations, severity_max=costly"
  else
    common_test_fail "(c) cross-task-grouping: prop_count=$prop_count cite_count=$cite_count sev_max=$sev_max -- $out"
  fi
}

# =====================================================================================
# Case (d): citation presence -- every emitted proposal carries a non-empty citations[]
# with both a task number and an entry_id.
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "environment" minor open null null "env issue"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1")"
  ok=$(echo "$out" | jq '[.proposals[] | (.citations | length > 0) and (.citations[0] | has("task") and has("entry_id"))] | all')
  if [ "$ok" = "true" ]; then
    common_test_pass "(d) citation-presence: every proposal carries non-empty citations with task+entry_id"
  else
    common_test_fail "(d) citation-presence: $out"
  fi
}

# =====================================================================================
# Case (e): unknown-class tally -- an entry with a class outside the seed enum is
# counted in unknown_classes[].
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "a brand new unseeded class" minor open null null "novel class"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1")"
  count=$(echo "$out" | jq '[.unknown_classes[] | select(.class=="a brand new unseeded class")] | length')
  if [ "$count" = "1" ]; then
    common_test_pass "(e) unknown-class-tally: novel class counted in unknown_classes[]"
  else
    common_test_fail "(e) unknown-class-tally: $out"
  fi
}

# =====================================================================================
# Case (f): no_contribution_tasks[] -- a touched task with no issues.jsonl (project 5)
# and one with an empty file (project 4) both appear; a task with content does not.
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "environment" minor open null null "has content"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1 4 5")"
  nc="$(echo "$out" | jq -c '.no_contribution_tasks | sort')"
  if [ "$nc" = "[4,5]" ]; then
    common_test_pass "(f) no-contribution-tasks: empty-file task and missing-file task both listed, content task excluded"
  else
    common_test_fail "(f) no-contribution-tasks: expected [4,5], got $nc -- $out"
  fi
}

# =====================================================================================
# Case (g) [ACCEPTANCE-CRITICAL]: per-channel approval isolation. Recording "yes" for
# channel (a) only must leave (b) and (c) not-approved; repeated for (b) and (c) alone.
# An unrecorded channel, a "no" answer, and a malformed ledger all read as not-approved.
# =====================================================================================
{
  scratch="$(build_scratch)"
  gsid="${SID}_g"

  # Channel (a) only.
  run_agg "$scratch" --record-approval --session "$gsid" --channel a --answer yes >/dev/null 2>&1
  a_ok=1; b_ok=1; c_ok=1
  run_agg "$scratch" --check-approval --session "$gsid" --channel a >/dev/null 2>&1; a_ok=$?
  run_agg "$scratch" --check-approval --session "$gsid" --channel b >/dev/null 2>&1; b_ok=$?
  run_agg "$scratch" --check-approval --session "$gsid" --channel c >/dev/null 2>&1; c_ok=$?
  case_g1=false
  if [ "$a_ok" -eq 0 ] && [ "$b_ok" -ne 0 ] && [ "$c_ok" -ne 0 ]; then case_g1=true; fi

  # Channel (b) only, fresh session.
  gsid2="${SID}_g2"
  run_agg "$scratch" --record-approval --session "$gsid2" --channel b --answer yes >/dev/null 2>&1
  run_agg "$scratch" --check-approval --session "$gsid2" --channel a >/dev/null 2>&1; a2_ok=$?
  run_agg "$scratch" --check-approval --session "$gsid2" --channel b >/dev/null 2>&1; b2_ok=$?
  run_agg "$scratch" --check-approval --session "$gsid2" --channel c >/dev/null 2>&1; c2_ok=$?
  case_g2=false
  if [ "$a2_ok" -ne 0 ] && [ "$b2_ok" -eq 0 ] && [ "$c2_ok" -ne 0 ]; then case_g2=true; fi

  # Channel (c) only, fresh session.
  gsid3="${SID}_g3"
  run_agg "$scratch" --record-approval --session "$gsid3" --channel c --answer yes >/dev/null 2>&1
  run_agg "$scratch" --check-approval --session "$gsid3" --channel a >/dev/null 2>&1; a3_ok=$?
  run_agg "$scratch" --check-approval --session "$gsid3" --channel b >/dev/null 2>&1; b3_ok=$?
  run_agg "$scratch" --check-approval --session "$gsid3" --channel c >/dev/null 2>&1; c3_ok=$?
  case_g3=false
  if [ "$a3_ok" -ne 0 ] && [ "$b3_ok" -ne 0 ] && [ "$c3_ok" -eq 0 ]; then case_g3=true; fi

  # Unrecorded channel on a brand-new session reads not-approved.
  gsid4="${SID}_g4"
  run_agg "$scratch" --check-approval --session "$gsid4" --channel a >/dev/null 2>&1; unrec_ok=$?
  case_g4=false
  [ "$unrec_ok" -ne 0 ] && case_g4=true

  # A "no" answer reads not-approved.
  gsid5="${SID}_g5"
  run_agg "$scratch" --record-approval --session "$gsid5" --channel a --answer no >/dev/null 2>&1
  run_agg "$scratch" --check-approval --session "$gsid5" --channel a >/dev/null 2>&1; no_ok=$?
  case_g5=false
  [ "$no_ok" -ne 0 ] && case_g5=true

  # A malformed ledger reads not-approved.
  gsid6="${SID}_g6"
  mkdir -p "$scratch/specs/.orchestration"
  echo "{ not valid json" > "$scratch/specs/.orchestration/.conclusion-approval-${gsid6}.json"
  run_agg "$scratch" --check-approval --session "$gsid6" --channel a >/dev/null 2>&1; malformed_ok=$?
  case_g6=false
  [ "$malformed_ok" -ne 0 ] && case_g6=true

  if [ "$case_g1" = "true" ] && [ "$case_g2" = "true" ] && [ "$case_g3" = "true" ] \
    && [ "$case_g4" = "true" ] && [ "$case_g5" = "true" ] && [ "$case_g6" = "true" ]; then
    common_test_pass "(g) [ACCEPTANCE-CRITICAL] per-channel approval isolation: a-only/b-only/c-only/unrecorded/no/malformed all behave correctly"
  else
    common_test_fail "(g) per-channel approval isolation: g1=$case_g1 g2=$case_g2 g3=$case_g3 g4=$case_g4 g5=$case_g5 g6=$case_g6"
  fi
}

# =====================================================================================
# Case (g-edges) [ACCEPTANCE-CRITICAL]: the "edges" approval key (Step 7's next-batch
# edge-write gate, NOT a fourth channel) is cross-isolated from a/b/c in BOTH directions,
# and shares the identical fail-closed posture (unrecorded/no/malformed) case (g) already
# proves for a/b/c. An invalid --channel value is still rejected with the documented exit
# status for both --record-approval (1) and --check-approval (2).
# =====================================================================================
{
  scratch="$(build_scratch)"

  # "edges" yes leaves a/b/c not-approved.
  gesid="${SID}_ge1"
  run_agg "$scratch" --record-approval --session "$gesid" --channel edges --answer yes >/dev/null 2>&1
  run_agg "$scratch" --check-approval --session "$gesid" --channel edges >/dev/null 2>&1; edges_ok=$?
  run_agg "$scratch" --check-approval --session "$gesid" --channel a >/dev/null 2>&1; ea_ok=$?
  run_agg "$scratch" --check-approval --session "$gesid" --channel b >/dev/null 2>&1; eb_ok=$?
  run_agg "$scratch" --check-approval --session "$gesid" --channel c >/dev/null 2>&1; ec_ok=$?
  case_ge1=false
  if [ "$edges_ok" -eq 0 ] && [ "$ea_ok" -ne 0 ] && [ "$eb_ok" -ne 0 ] && [ "$ec_ok" -ne 0 ]; then
    case_ge1=true
  fi

  # Channel (a) yes leaves "edges" not-approved (the OPPOSITE direction), fresh session.
  gesid2="${SID}_ge2"
  run_agg "$scratch" --record-approval --session "$gesid2" --channel a --answer yes >/dev/null 2>&1
  run_agg "$scratch" --check-approval --session "$gesid2" --channel edges >/dev/null 2>&1; edges2_ok=$?
  case_ge2=false
  [ "$edges2_ok" -ne 0 ] && case_ge2=true

  # Unrecorded "edges" on a brand-new session reads not-approved.
  gesid3="${SID}_ge3"
  run_agg "$scratch" --check-approval --session "$gesid3" --channel edges >/dev/null 2>&1; edges3_ok=$?
  case_ge3=false
  [ "$edges3_ok" -ne 0 ] && case_ge3=true

  # A "no" answer for "edges" reads not-approved.
  gesid4="${SID}_ge4"
  run_agg "$scratch" --record-approval --session "$gesid4" --channel edges --answer no >/dev/null 2>&1
  run_agg "$scratch" --check-approval --session "$gesid4" --channel edges >/dev/null 2>&1; edges4_ok=$?
  case_ge4=false
  [ "$edges4_ok" -ne 0 ] && case_ge4=true

  # A malformed ledger reads "edges" as not-approved too.
  gesid5="${SID}_ge5"
  mkdir -p "$scratch/specs/.orchestration"
  echo "{ not valid json" > "$scratch/specs/.orchestration/.conclusion-approval-${gesid5}.json"
  run_agg "$scratch" --check-approval --session "$gesid5" --channel edges >/dev/null 2>&1; edges5_ok=$?
  case_ge5=false
  [ "$edges5_ok" -ne 0 ] && case_ge5=true

  # An invalid --channel value is still rejected, with the documented exit status, for both
  # --record-approval (1) and --check-approval (2).
  gesid6="${SID}_ge6"
  run_agg "$scratch" --record-approval --session "$gesid6" --channel bogus --answer yes >/dev/null 2>&1
  invalid_record_rc=$?
  run_agg "$scratch" --check-approval --session "$gesid6" --channel bogus >/dev/null 2>&1
  invalid_check_rc=$?
  case_ge6=false
  if [ "$invalid_record_rc" -eq 1 ] && [ "$invalid_check_rc" -eq 2 ]; then
    case_ge6=true
  fi

  if [ "$case_ge1" = "true" ] && [ "$case_ge2" = "true" ] && [ "$case_ge3" = "true" ] \
    && [ "$case_ge4" = "true" ] && [ "$case_ge5" = "true" ] && [ "$case_ge6" = "true" ]; then
    common_test_pass "(g-edges) [ACCEPTANCE-CRITICAL] the edges approval key is cross-isolated from a/b/c in both directions, shares the fail-closed posture, and an invalid --channel value is still rejected with the documented exit status"
  else
    common_test_fail "(g-edges) edges cross-key isolation: ge1=$case_ge1 ge2=$case_ge2 ge3=$case_ge3 ge4=$case_ge4 ge5=$case_ge5 ge6=$case_ge6 (invalid_record_rc=$invalid_record_rc invalid_check_rc=$invalid_check_rc)"
  fi
}

# =====================================================================================
# Case (h): --help exits 0 from the deployed copy but refuses from the source store
# (deploy-root-guard applies to every flag, including --help).
# =====================================================================================
{
  scratch="$(build_scratch)"
  deployed_exit=0
  run_agg "$scratch" --help >/dev/null 2>&1 || deployed_exit=$?
  src_exit=0
  # Deliberately NOT $SCRIPT_UNDER_TEST (deploy-tree-first resolution -- once this script is
  # registered and deployed, that candidate would already point at the deployed copy, defeating
  # this case). The real source-store path is hardcoded here so this case always exercises a
  # genuine source-store invocation regardless of this repo's current deploy state.
  SRC_STORE_SCRIPT="$REPO_ROOT/agent-system/extensions/core/scripts/orchestrate-conclusion-aggregate.sh"
  if [[ -f "$SRC_STORE_SCRIPT" ]]; then
    bash "$SRC_STORE_SCRIPT" --help >/dev/null 2>&1 || src_exit=$?
  else
    common_test_info "(h) source-store copy not found at $SRC_STORE_SCRIPT -- skipping the source-store half of this case"
    src_exit=1
  fi
  if [ "$deployed_exit" -eq 0 ] && [ "$src_exit" -ne 0 ]; then
    common_test_pass "(h) deploy-root-guard: --help succeeds deployed, refuses from the source store"
  else
    common_test_fail "(h) deploy-root-guard: deployed_exit=$deployed_exit src_exit=$src_exit"
  fi
}

# =====================================================================================
# Case (i) [Phase 9, commit-scope fixture]: in an isolated scratch git repo, two distinct
# per-channel pathspec classes are staged and committed through git-commit-scoped.sh in two
# SEPARATE invocations; asserts from `git log`/`git show --stat` that the two commits are
# separate and each contains only its own channel's paths -- per-channel staging scope
# distinguishable in the result, as the acceptance criterion requires. Does not edit
# git-commit-scoped.sh itself (another task's territory); only exercises it.
# =====================================================================================
{
  if [[ -z "$GIT_COMMIT_SCOPED_SCRIPT" ]] || [[ -z "$TASK_LOCK_SCRIPT" ]] || [[ -z "$CHECK_STAGED_CITATIONS_SCRIPT" ]] || [[ -z "$TASK_REF_PATTERNS_SCRIPT" ]] || [[ -z "$RECORD_VERSION_PATTERNS_SCRIPT" ]] || [[ -z "$SCRIBE_PROSE_PATTERNS_SCRIPT" ]]; then
    common_test_info "(i) commit-scope fixture: git-commit-scoped.sh, task-lock.sh, check-staged-citations.sh (plus its two pattern libraries), or scribe-prose-patterns.sh not found -- skipping (environment limitation, not a case failure)"
  else
    cs_repo="$(mktemp -d -p "$TOP_WORKDIR")"
    git -C "$cs_repo" init -q
    git -C "$cs_repo" config user.email "test@example.com"
    git -C "$cs_repo" config user.name "Test Suite"
    mkdir -p "$cs_repo/.claude/scripts/lib"
    cp "$GIT_COMMIT_SCOPED_SCRIPT" "$cs_repo/.claude/scripts/git-commit-scoped.sh"
    cp "$TASK_LOCK_SCRIPT" "$cs_repo/.claude/scripts/task-lock.sh"
    cp "$GUARD_SCRIPT" "$cs_repo/.claude/scripts/deploy-root-guard.sh"
    cp "$COMMON_SCRIPT" "$cs_repo/.claude/scripts/lib/common.sh"
    cp "$TASK_LOOKUP_SCRIPT" "$cs_repo/.claude/scripts/lib/task-lookup-lib.sh"
    cp "$CHECK_STAGED_CITATIONS_SCRIPT" "$cs_repo/.claude/scripts/check-staged-citations.sh"
    cp "$TASK_REF_PATTERNS_SCRIPT" "$cs_repo/.claude/scripts/lib/task-reference-patterns.sh"
    cp "$RECORD_VERSION_PATTERNS_SCRIPT" "$cs_repo/.claude/scripts/lib/record-version-patterns.sh"
    cp "$SCRIBE_PROSE_PATTERNS_SCRIPT" "$cs_repo/.claude/scripts/lib/scribe-prose-patterns.sh"
    chmod +x "$cs_repo/.claude/scripts/git-commit-scoped.sh" "$cs_repo/.claude/scripts/task-lock.sh" "$cs_repo/.claude/scripts/deploy-root-guard.sh" "$cs_repo/.claude/scripts/check-staged-citations.sh"

    # Two disjoint per-channel pathspec classes: channel (a)-shaped fix paths, and the
    # channel (c)-shaped follow-up-task paths (specs/state.json + specs/TODO.md).
    mkdir -p "$cs_repo/agent-system/extensions/core/scripts"
    echo "line1" > "$cs_repo/agent-system/extensions/core/scripts/channel-a-fix.sh"
    echo '{"active_projects":[]}' > "$cs_repo/specs_state_seed.json"
    git -C "$cs_repo" add agent-system/extensions/core/scripts/channel-a-fix.sh specs_state_seed.json
    git -C "$cs_repo" commit -q -m "seed"

    echo "line2" >> "$cs_repo/agent-system/extensions/core/scripts/channel-a-fix.sh"
    mkdir -p "$cs_repo/specs"
    echo '{"active_projects":[]}' > "$cs_repo/specs/state.json"
    echo "# TODO" > "$cs_repo/specs/TODO.md"

    (cd "$cs_repo" && bash "$cs_repo/.claude/scripts/git-commit-scoped.sh" \
      --message "sync: channel (a) fix commit" --session "sess_commitscope_a" \
      -- agent-system/extensions/core/scripts/channel-a-fix.sh >/dev/null 2>&1)
    (cd "$cs_repo" && bash "$cs_repo/.claude/scripts/git-commit-scoped.sh" \
      --message "sync: channel (c) follow-up commit" --session "sess_commitscope_c" \
      -- specs/state.json specs/TODO.md >/dev/null 2>&1)

    commit_count=$(git -C "$cs_repo" log --oneline | wc -l | tr -d ' ')
    a_commit_files=$(git -C "$cs_repo" show --name-only --format= HEAD~1 2>/dev/null)
    c_commit_files=$(git -C "$cs_repo" show --name-only --format= HEAD 2>/dev/null)

    if [ "$commit_count" = "3" ] \
      && echo "$a_commit_files" | grep -q "channel-a-fix.sh" \
      && ! echo "$a_commit_files" | grep -q "specs/state.json" \
      && echo "$c_commit_files" | grep -q "specs/state.json" \
      && echo "$c_commit_files" | grep -q "specs/TODO.md" \
      && ! echo "$c_commit_files" | grep -q "channel-a-fix.sh"; then
      common_test_pass "(i) commit-scope: two separate commits, each containing only its own channel's paths"
    else
      common_test_fail "(i) commit-scope: commit_count=$commit_count a_files=[$a_commit_files] c_files=[$c_commit_files]"
    fi
  fi
}

# =====================================================================================
# Case (j) [Phase 9, anti-bypass fixture]: meta-builder-agent.md's FORBIDDEN list still names
# its task-creation-only and no-AskUserQuestion constraints (unchanged), AND conclusion-stage.md
# no longer contains the deleted channel-(b) dispatch body: no `collected_answers.confirmed` and
# no channel-(b) "creates TASKS" dispatch wording anywhere in the file.
# =====================================================================================
{
  mb_agent="$REPO_ROOT/agent-system/extensions/core/agents/meta-builder-agent.md"
  concl="$REPO_ROOT/agent-system/extensions/core/context/contracts/conclusion-stage.md"
  if [[ ! -f "$mb_agent" ]] || [[ ! -f "$concl" ]]; then
    common_test_fail "(j) anti-bypass: required source file(s) not found ($mb_agent / $concl)"
  else
    mb_ok=false
    concl_ok=false
    if grep -qE 'Write any files outside' "$mb_agent" \
      && grep -qE 'Call.*AskUserQuestion' "$mb_agent"; then
      mb_ok=true
    fi
    if ! grep -qi 'creates TASKS' "$concl" \
      && ! grep -q 'collected_answers.confirmed' "$concl"; then
      concl_ok=true
    fi
    if [ "$mb_ok" = "true" ] && [ "$concl_ok" = "true" ]; then
      common_test_pass "(j) anti-bypass: meta-builder-agent.md's FORBIDDEN clauses still hold, and conclusion-stage.md no longer contains the deleted channel-(b) dispatch body"
    else
      common_test_fail "(j) anti-bypass: mb_ok=$mb_ok concl_ok=$concl_ok"
    fi
  fi
}

# =====================================================================================
# Case (k) [Phase 9, gate-intactness fixture]: Step 4a in conclusion-stage.md still references
# --check-approval with channel a and no other letter (the prose half of the invariant case (g)
# above proves mechanically), AND the one recording step, Step 4b, references events-append.sh
# for both channels and contains no --check-approval at all (it records evidence
# unconditionally, never gated). No second recording step, "### Step 4c", exists.
# =====================================================================================
{
  concl="$REPO_ROOT/agent-system/extensions/core/context/contracts/conclusion-stage.md"
  if [[ ! -f "$concl" ]]; then
    common_test_fail "(k) gate-intactness: $concl not found"
  else
    # Each step's block spans multiple lines -- check membership across the captured block,
    # never a single-line literal match.
    step_4a=$(awk '/^### Step 4a/{flag=1} /^### Step 4b/{flag=0} flag' "$concl")
    step_4b=$(awk '/^### Step 4b/{flag=1} /^### Step 5/{flag=0} flag' "$concl")

    a_ok=false; b_ok=false; c_ok=false
    if echo "$step_4a" | grep -q -- "--check-approval" \
      && echo "$step_4a" | grep -qE -- '--channel a\b' \
      && ! echo "$step_4a" | grep -qE -- '--channel (b|c)\b'; then
      a_ok=true
    fi
    if echo "$step_4b" | grep -q -- "events-append.sh" \
      && ! echo "$step_4b" | grep -q -- "--check-approval"; then
      b_ok=true
    fi
    # The merged step records both channels with the channel as a variable, and nothing
    # resembling a second recording heading survives.
    if echo "$step_4b" | grep -qF -- '--arg channel "$channel"' \
      && ! grep -q '^### Step 4c' "$concl"; then
      c_ok=true
    fi

    if [ "$a_ok" = "true" ] && [ "$b_ok" = "true" ] && [ "$c_ok" = "true" ]; then
      common_test_pass "(k) gate-intactness: Step 4a references --check-approval with channel a only; the one recording step references events-append.sh for both channels and contains no --check-approval; no Step 4c heading"
    else
      common_test_fail "(k) gate-intactness: a_ok=$a_ok b_ok=$b_ok c_ok=$c_ok"
    fi
  fi
}

# =====================================================================================
# Case (l): null-resolution admission -- a kind:"issue" entry with resolution:null reaches
# proposals[] (the exact defect this suite failed to catch live), implicit_open_count counts
# only the null-resolution non-win entries, and the kind:"win" exemption still holds with a
# null resolution (not regressed as collateral of widening the filter).
# =====================================================================================
{
  scratch="$(build_scratch)"
  f1="$scratch/specs/001_task_a/issues.jsonl"
  write_entry "$f1" issue "tooling bug or gap" costly null null fix_now "implicit-open entry (null resolution)"
  write_entry "$f1" issue "tooling bug or gap" costly open null fix_now "explicit-open entry"
  write_entry "$f1" win "orchestration defect" none null null "a win with null resolution"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1")"
  cites=$(echo "$out" | jq '[.proposals[] | select(.class=="tooling bug or gap") | .citations[]] | length')
  implicit_count=$(echo "$out" | jq '.implicit_open_count')
  win_count=$(echo "$out" | jq '.wins | length')
  win_prop_count=$(echo "$out" | jq '[.proposals[] | select(.class=="orchestration defect")] | length')
  if [ "$cites" = "2" ] && [ "$implicit_count" = "1" ] && [ "$win_count" = "1" ] && [ "$win_prop_count" = "0" ]; then
    common_test_pass "(l) null-resolution admission: null-resolution issue entry reaches proposals[] (citations=2), implicit_open_count=1, win exemption intact with null resolution (wins=1, win proposals=0)"
  else
    common_test_fail "(l) null-resolution admission: cites=$cites implicit_count=$implicit_count win_count=$win_count win_prop_count=$win_prop_count -- $out"
  fi
}

# =====================================================================================
# Case (m): citation render cap -- a class carrying more than 10 entries renders exactly 10
# citations plus a remainder marker naming the exact withheld count; group_by(.class) and the
# null-resolution predicate stay byte-identical (proved indirectly: the class is still grouped
# into exactly one proposal and the null-resolution entry is still admitted).
# =====================================================================================
{
  scratch="$(build_scratch)"
  f1="$scratch/specs/001_task_a/issues.jsonl"
  i=1
  while [ "$i" -le 13 ]; do
    write_entry "$f1" issue "scope excursion" minor open null fix_now "scope excursion #$i"
    i=$((i + 1))
  done
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1")"
  prop_count=$(echo "$out" | jq '[.proposals[] | select(.class=="scope excursion")] | length')
  cite_count=$(echo "$out" | jq '[.proposals[] | select(.class=="scope excursion") | .citations[]] | length')
  remainder=$(echo "$out" | jq '.proposals[] | select(.class=="scope excursion") | .citations_remainder')
  if [ "$prop_count" = "1" ] && [ "$cite_count" = "10" ] && [ "$remainder" = "3" ]; then
    common_test_pass "(m) over-cap: 13 entries render exactly 10 citations plus citations_remainder=3"
  else
    common_test_fail "(m) over-cap: prop_count=$prop_count cite_count=$cite_count remainder=$remainder -- $out"
  fi
}

# =====================================================================================
# Case (n): under-cap -- a class carrying 10 or fewer entries renders them all with
# citations_remainder=0 (no marker).
# =====================================================================================
{
  scratch="$(build_scratch)"
  f1="$scratch/specs/001_task_a/issues.jsonl"
  i=1
  while [ "$i" -le 4 ]; do
    write_entry "$f1" issue "environment" minor open null fix_now "environment issue #$i"
    i=$((i + 1))
  done
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1")"
  cite_count=$(echo "$out" | jq '[.proposals[] | select(.class=="environment") | .citations[]] | length')
  remainder=$(echo "$out" | jq '.proposals[] | select(.class=="environment") | .citations_remainder')
  if [ "$cite_count" = "4" ] && [ "$remainder" = "0" ]; then
    common_test_pass "(n) under-cap: 4 entries all rendered, citations_remainder=0 (no marker)"
  else
    common_test_fail "(n) under-cap: cite_count=$cite_count remainder=$remainder -- $out"
  fi
}

# =====================================================================================
# Case (o): grouping-time normalization -- COVERAGE_GAP in one task's log and
# coverage-gap in another's fold to the same canonical key and group into ONE proposal
# carrying both citations, with class_variants listing both raw spellings.
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "COVERAGE_GAP" minor open null fix_now "task 1 coverage gap"
  write_entry "$scratch/specs/002_task_b/issues.jsonl" issue "coverage-gap" minor open null fix_now "task 2 coverage gap"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1 2")"
  prop_count=$(echo "$out" | jq '[.proposals[] | select((.class_variants // []) | any(. == "COVERAGE_GAP"))] | length')
  cite_count=$(echo "$out" | jq '[.proposals[] | select((.class_variants // []) | any(. == "COVERAGE_GAP")) | .citations[]] | length')
  variants=$(echo "$out" | jq -c '[.proposals[] | select((.class_variants // []) | any(. == "COVERAGE_GAP")) | .class_variants][0] | sort')
  if [ "$prop_count" = "1" ] && [ "$cite_count" = "2" ] && [ "$variants" = '["COVERAGE_GAP","coverage-gap"]' ]; then
    common_test_pass "(o) grouping-time-normalization: COVERAGE_GAP and coverage-gap fold into ONE proposal with two citations and both raw spellings in class_variants"
  else
    common_test_fail "(o) grouping-time-normalization: prop_count=$prop_count cite_count=$cite_count variants=$variants -- $out"
  fi
}

# =====================================================================================
# Case (p): a repeated --tasks flag is REJECTED -- non-zero exit, stderr names the
# single-string form, and stdout carries no JSON document at all (specifically never a
# `proposals: []` document).
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "environment" minor open null fix_now "env"
  err_file="$(mktemp -p "$TOP_WORKDIR")"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1" --tasks "2" 2>"$err_file")"
  rc=$?
  err="$(cat "$err_file" 2>/dev/null)"
  stdout_is_json=false
  if [ -n "$out" ] && echo "$out" | jq -e . >/dev/null 2>&1; then stdout_is_json=true; fi
  if [ "$rc" -ne 0 ] && echo "$err" | grep -q -- '--tasks "N N N"' && [ "$stdout_is_json" = "false" ]; then
    common_test_pass "(p) repeated-tasks-rejection: non-zero exit, stderr names the single-string form, stdout carries no JSON document"
  else
    common_test_fail "(p) repeated-tasks-rejection: rc=$rc stdout_is_json=$stdout_is_json err=[$err] out=[$out]"
  fi
}

# =====================================================================================
# Case (q): a canonical scope excursion entry produces NO row in unknown_classes[] --
# the 18th seed class validates against the seed enum.
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "scope excursion" minor open null fix_now "a scope excursion"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1")"
  count=$(echo "$out" | jq '[.unknown_classes[] | select(.class=="scope excursion")] | length')
  if [ "$count" = "0" ]; then
    common_test_pass "(q) seed-validation: scope excursion produces no row in unknown_classes[]"
  else
    common_test_fail "(q) seed-validation: $out"
  fi
}

# =====================================================================================
# Case (r) [HARD CONSTRAINT]: stored class values in fixture issues.jsonl files are
# BYTE-IDENTICAL before and after an aggregate run -- grouping-time normalization is a
# read-time transformation only and never rewrites a stored line.
# =====================================================================================
{
  scratch="$(build_scratch)"
  f1="$scratch/specs/001_task_a/issues.jsonl"
  f2="$scratch/specs/002_task_b/issues.jsonl"
  write_entry "$f1" issue "COVERAGE_GAP" minor open null fix_now "task 1"
  write_entry "$f2" issue "coverage-gap" minor open null fix_now "task 2"
  sum_before_1=$(md5sum "$f1" | awk '{print $1}')
  sum_before_2=$(md5sum "$f2" | awk '{print $1}')
  run_agg "$scratch" --aggregate --session "$SID" --tasks "1 2" >/dev/null 2>&1
  sum_after_1=$(md5sum "$f1" | awk '{print $1}')
  sum_after_2=$(md5sum "$f2" | awk '{print $1}')
  if [ "$sum_before_1" = "$sum_after_1" ] && [ "$sum_before_2" = "$sum_after_2" ]; then
    common_test_pass "(r) [HARD CONSTRAINT] byte-identity: stored issues.jsonl class values unchanged before/after an aggregate run"
  else
    common_test_fail "(r) byte-identity: f1 before=$sum_before_1 after=$sum_after_1; f2 before=$sum_before_2 after=$sum_after_2"
  fi
}

# =====================================================================================
# Case (s): an entry whose class is outside the seed enum under any folding still
# appears in BOTH proposals[] and unknown_classes[] (never dropped); two folding-
# equivalent spellings of that same unrecognized class produce exactly ONE
# unknown_classes[] row, not two (never double-counted).
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "NOVEL_UNSEEDED_CLASS" minor open null fix_now "task 1 novel"
  write_entry "$scratch/specs/002_task_b/issues.jsonl" issue "novel-unseeded-class" minor open null fix_now "task 2 novel"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1 2")"
  prop_count=$(echo "$out" | jq '[.proposals[] | select((.class_variants // []) | any(. == "NOVEL_UNSEEDED_CLASS"))] | length')
  unk_rows=$(echo "$out" | jq '[.unknown_classes[] | select((.variants // []) | any(. == "NOVEL_UNSEEDED_CLASS"))] | length')
  unk_count=$(echo "$out" | jq '[.unknown_classes[] | select((.variants // []) | any(. == "NOVEL_UNSEEDED_CLASS"))][0].count')
  if [ "$prop_count" = "1" ] && [ "$unk_rows" = "1" ] && [ "$unk_count" = "2" ]; then
    common_test_pass "(s) unknown-class-never-dropped-never-double-counted: folding-equivalent unrecognized spellings appear in proposals[] and exactly ONE unknown_classes[] row with count=2"
  else
    common_test_fail "(s) unknown-class: prop_count=$prop_count unk_rows=$unk_rows unk_count=$unk_count -- $out"
  fi
}

# =====================================================================================
# Case (t): scope excursion and scope omission do NOT collapse -- pins D1's line against
# a future over-eager normalizer merging two genuinely distinct scope concepts.
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "scope excursion" minor open null fix_now "an excursion"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "scope omission" minor open null fix_now "an omission"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1")"
  excursion_count=$(echo "$out" | jq '[.proposals[] | select(.class=="scope excursion")] | length')
  omission_count=$(echo "$out" | jq '[.proposals[] | select(.class=="scope omission")] | length')
  total_count=$(echo "$out" | jq '[.proposals[] | select(.class=="scope excursion" or .class=="scope omission")] | length')
  if [ "$excursion_count" = "1" ] && [ "$omission_count" = "1" ] && [ "$total_count" = "2" ]; then
    common_test_pass "(t) no-over-merge: scope excursion and scope omission remain two separate proposals"
  else
    common_test_fail "(t) no-over-merge: excursion_count=$excursion_count omission_count=$omission_count total_count=$total_count -- $out"
  fi
}

# =====================================================================================
# Case (u) [Phase 1]: the class-fold.jq module loads from this script's own lib/ directory, and
# canon_class folds case and separators identically to the removed inline def's behaviour --
# COVERAGE_GAP and coverage-gap still group into one proposal after the extraction.
# =====================================================================================
{
  CLASS_FOLD_LIB_DIR_FOR_PROBE="$(dirname "$CLASS_FOLD_SCRIPT")"
  module_load_ok=1
  jq -n -L "$CLASS_FOLD_LIB_DIR_FOR_PROBE" 'import "class-fold" as cf; "probe-ok"' >/dev/null 2>&1
  module_load_ok=$?

  scratch="$(build_scratch)"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "COVERAGE_GAP" minor open null fix_now "task 1"
  write_entry "$scratch/specs/002_task_b/issues.jsonl" issue "coverage-gap" minor open null fix_now "task 2"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1 2")"
  prop_count=$(echo "$out" | jq '[.proposals[] | select(.class_variants // [] | any(. == "COVERAGE_GAP"))] | length')
  cite_count=$(echo "$out" | jq '[.proposals[] | select(.class_variants // [] | any(. == "COVERAGE_GAP")) | .citations[]] | length')
  if [ "$module_load_ok" -eq 0 ] && [ "$prop_count" = "1" ] && [ "$cite_count" = "2" ]; then
    common_test_pass "(u) class-fold.jq module loads from lib/, and canon_class folds COVERAGE_GAP/coverage-gap into one proposal (fold equivalence to the removed inline def)"
  else
    common_test_fail "(u) class-fold.jq module: module_load_ok=$module_load_ok prop_count=$prop_count cite_count=$cite_count -- $out"
  fi
}

# =====================================================================================
# Case (v) [Phase 3, positive]: the curated gate-collision alias family -- "gate collision",
# "verification/gate collision", and "verification gate collision" -- groups as ONE proposal
# carrying all three citations, via class-fold.jq's class_aliases table (not a merge algorithm).
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "gate collision" minor open null fix_now "task 1"
  write_entry "$scratch/specs/002_task_b/issues.jsonl" issue "verification/gate collision" minor open null fix_now "task 2"
  write_entry "$scratch/specs/003_task_c/issues.jsonl" issue "verification gate collision" minor open null fix_now "task 3"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1 2 3")"
  prop_count=$(echo "$out" | jq '[.proposals[] | select(.class_variants // [] | any(. == "gate collision"))] | length')
  cite_count=$(echo "$out" | jq '[.proposals[] | select(.class_variants // [] | any(. == "gate collision")) | .citations[]] | length')
  variants=$(echo "$out" | jq -c '[.proposals[] | select(.class_variants // [] | any(. == "gate collision"))][0].class_variants | sort')
  if [ "$prop_count" = "1" ] && [ "$cite_count" = "3" ] \
    && [ "$variants" = '["gate collision","verification gate collision","verification/gate collision"]' ]; then
    common_test_pass "(v) [Phase 3] curated-alias-family: gate collision / verification/gate collision / verification gate collision group as ONE proposal with three citations"
  else
    common_test_fail "(v) curated-alias-family: prop_count=$prop_count cite_count=$cite_count variants=$variants -- $out"
  fi
}

# =====================================================================================
# Case (w) [Phase 3, negative]: two genuinely distinct `scope` variants -- "scope widened" and
# "scope hypothesis miss" -- are NOT aliased together; the curated table only touches the
# gate-collision family, so the tail stays untouched.
# =====================================================================================
{
  scratch="$(build_scratch)"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "scope widened" minor open null fix_now "task 1"
  write_entry "$scratch/specs/001_task_a/issues.jsonl" issue "scope hypothesis miss" minor open null fix_now "task 1 again"
  out="$(run_agg "$scratch" --aggregate --session "$SID" --tasks "1")"
  widened_count=$(echo "$out" | jq '[.proposals[] | select(.class=="scope widened")] | length')
  miss_count=$(echo "$out" | jq '[.proposals[] | select(.class=="scope hypothesis miss")] | length')
  total_count=$(echo "$out" | jq '[.proposals[] | select(.class=="scope widened" or .class=="scope hypothesis miss")] | length')
  if [ "$widened_count" = "1" ] && [ "$miss_count" = "1" ] && [ "$total_count" = "2" ]; then
    common_test_pass "(w) [Phase 3, negative] no-over-merge: scope widened and scope hypothesis miss remain two separate proposals (the curated table is family-scoped, not a tail merge)"
  else
    common_test_fail "(w) no-over-merge: widened_count=$widened_count miss_count=$miss_count total_count=$total_count -- $out"
  fi
}

echo ""
echo "=== Results: $PASSED passed, $FAILED failed ==="
if [ "$FAILED" -gt 0 ]; then
  exit 1
fi
exit 0
# task-ref-ok:end
